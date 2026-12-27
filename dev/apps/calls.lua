-- dev/apps/calls.lua - linked phones and calls (Tools/Wire.lua, Link.lua, Call.lua, Apps/Calls.lua; 24 Dec 2026).
-- TWO WHOLE CLIENTS talk to each other here: the three real files, loaded once a client, over a pretend game that is as strict as Forever was on
-- 24 Dec: a hidden whisper to nobody prints "No player named ...", nothing goes in lockdown, voice needs a login and a party, one invite at a time.
return function(H)
  local ok, NS, R = H.ok, H.NS, H.R
  local clock, queue, world = 5000, {}, {}
  local function later(s, fn) queue[#queue + 1] = { at = clock + s, n = #queue, fn = fn } end
  local function pass(s)
    local stop = clock + s
    while true do
      local best
      for i, q in ipairs(queue) do if q.at <= stop and (not best or q.at < queue[best].at) then best = i end end
      if not best then break end
      local q = table.remove(queue, best)
      clock = math.max(clock, q.at)
      q.fn()
    end
    clock = stop
  end
  local sent = 0
  local function same(a, b) return a.group and a.group == b.group end
  local function client(name, guid, tag)
    local E, c = {}, { name = name, guid = guid, tag = tag, on = true, printed = {}, rings = {}, notes = {}, taps = {}, lists = {}, bn = {}, frames = {}, filters = {}, muted = false, service = 1, opened = {} }
    E._G = E
    for _, n in ipairs({ "type", "pcall", "ipairs", "pairs", "tostring", "tonumber", "select", "error", "next", "setmetatable", "unpack", "string", "table", "math" }) do E[n] = _G[n] end
    E.rawget = rawget
    c.fire = function(e, ...) for _, f in ipairs(c.frames) do if f.ev[e] then f.fn(f, e, ...) end end end
    E.CreateFrame = function() local f = { ev = {} } c.frames[#c.frames + 1] = f
      function f:SetScript(_, fn) self.fn = fn end function f:RegisterEvent(e) self.ev[e] = true end function f:UnregisterEvent(e) self.ev[e] = nil end return f end
    E.GetTime = function() return clock end E.GetServerTime = function() return 1000000 + math.floor(clock) end
    E.C_Timer = { After = later }
    E.issecretvalue = function() return false end
    E.InCombatLockdown = function() return c.fight or false end
    E.UnitGUID = function() return guid end
    E.ERR_CHAT_PLAYER_NOT_FOUND_S = "No player named '%s' is currently playing."
    E.ChatFrameUtil = { AddMessageEventFilter = function(_, fn) c.filters[fn] = true end, RemoveMessageEventFilter = function(_, fn) c.filters[fn] = nil end }
    local function system(text) for fn in pairs(c.filters) do if fn(nil, nil, text) then return end end c.printed[#c.printed + 1] = text end
    E.C_ChatInfo = { InChatMessagingLockdown = function() return c.locked or false end, RegisterAddonMessagePrefix = function() return true end,
      SendAddonMessage = function(p, words, how, to)
        if c.locked then return 11 end
        if p ~= "BiSPhone" or how ~= "WHISPER" or #words > 255 then error("SendAddonMessage") end
        sent = sent + 1
        local t for _, x in ipairs(world) do if x.name:lower() == to:lower() and x.on then t = x end end
        if not t then later(0.2, function() system(E.ERR_CHAT_PLAYER_NOT_FOUND_S:format(to)) end) return 0 end
        later(0.1, function() if t.on then t.fire("CHAT_MSG_ADDON", p, words, "WHISPER", c.name) end end)
        return 0
      end }
    local function pal(match) for i, x in ipairs(world) do if x ~= c and c.bn[x.tag] and match(x, i) then
      return { battleTag = x.tag, bnetAccountID = i, gameAccountInfo = { isOnline = x.on, playerGuid = x.guid, gameAccountID = 100 + i, characterName = x.name:match("^%S+") } } end end end
    E.C_BattleNet = { RegisterAddonMessagePrefix = function() end, GetAccountInfoByID = function(id) return pal(function(_, i) return i == id end) end, GetAccountInfoByGUID = function(g)
        for i, x in ipairs(world) do if x ~= c and x.guid == g and x.on and x.tag == c.tag then      -- (your own other licence: the game gives YOUR account, and that is no friend; measured 25 Dec)
          return { battleTag = x.tag, bnetAccountID = 900, gameAccountInfo = { isOnline = true, playerGuid = x.guid, gameAccountID = 100 + i, characterName = x.name:match("^%S+") } } end end
        return pal(function(x) return x.guid == g and x.on end) end,
      GetGameAccountInfoByID = function(id) local a = pal(function(_, i) return 100 + i == id end) return a and a.gameAccountInfo end,
      SendGameData = function(id, p, words) if c.locked then return 11 end local x = world[id - 100] sent = sent + 1 local me for i, y in ipairs(world) do if y == c then me = i end end
        if not x.on then return 12 end later(0.1, function() x.fire("BN_CHAT_MSG_ADDON", p, words, "WHISPER", 100 + me) end) return 0 end }
    -- the group
    E.IsInGroup = function() return c.group ~= nil end E.IsInRaid = function() return c.group and c.group.raid or false end
    E.GetNumGroupMembers = function() return c.group and #c.group or 0 end
    local function roster(g) for _, x in ipairs(world) do if x.group == g or x.was == g then x.was = nil later(0.1, function() x.fire("GROUP_ROSTER_UPDATE") end) end end end
    E.C_PartyInfo = {
      InviteUnit = function(to)
        c.invites = (c.invites or 0) + 1
        for _, x in ipairs(world) do if x.name == to and x.on and not x.group and (not c.group or c.group[1] == c and #c.group < 5) then
          x.asked = c later(0.1, function() x.fire("PARTY_INVITE_REQUEST", name, false, false, false, false, false, guid) end) end end
      end,
      LeaveParty = function() local g = c.group if not g then return end for i, x in ipairs(g) do if x == c then table.remove(g, i) break end end c.group, c.was = nil, g
        if #g == 1 then g[1].group, g[1].was = nil, g end roster(g) end }
    E.AcceptGroup = function() local by = c.asked if not by then error("no invite") end c.asked, c.accepted = nil, (c.accepted or 0) + 1 local g = by.group or { by } by.group = g g[#g + 1] = c c.group = g roster(g) end
    E.StaticPopup_Hide = function(w) if w ~= "PARTY_INVITE" then error("popup") end c.hid = true end
    -- voice
    E.C_VoiceChat = { IsEnabled = function() return c.novoice ~= true end, CanPlayerUseVoiceChat = function() return true end, IsParentalDisabled = function() return false end, IsLoggedIn = function() return c.logged or false end,
      GetActiveVoiceProviderID = function() return c.service end, RestoreActiveVoiceProvider = function() end, IsMuted = function() return c.muted end, SetMuted = function(v) if type(v) ~= "boolean" then error("SetMuted") end c.muted = v if not v then c.open = true end end,
      GetCommunicationMode = function() return c.mode or 1 end, Login = function(k) if k ~= 5 then error("kind") end later(2, function() c.logged = true c.fire("VOICE_CHAT_LOGIN", 0) end) end,
      Logout = function() c.logged, c.room = false, nil c.fire("VOICE_CHAT_LOGOUT", 0) end, GetActiveChannelID = function() return c.room end, GetChannel = function(id) return id == c.room and { channelType = c.roomKind or 5 } or nil end,
      LeaveChannel = function(id) if c.room == id then c.room = nil c.fire("VOICE_CHAT_CHANNEL_REMOVED", id) end end,
      RequestJoinChannelByChannelType = function(k) if k ~= 5 or c.novoiceroom then return end later(1, function() if c.logged and c.group then c.room = 77 c.fire("VOICE_CHAT_CHANNEL_JOINED", 0, 77, 5) end end) end }
    -- the phone: what the kit answers, no more
    local D = { NOTE = {} }
    c.D = D
    function D.Dirty() end
    D.ART = { link = "link" } function D.StatusMark(id, o) if o and type(o.tip) ~= "function" then error("mark") end D.sign = o return o ~= nil end
    function D.Ring(o)
      if type(o.title) ~= "string" or o.title == "" or not o.id then return nil, "words" end
      if c.fight then return nil, "fight" end
      if c.quiet and o.kind == "calls" then return nil, "quiet" end
      if D.ring and D.ring.id == o.id and not o.renew then return nil, "twice" end
      c.rings[#c.rings + 1] = o D.ring = o return true
    end
    function D.RingDrop(id) if D.ring and D.ring.id == id then D.ring = nil return true end return false end
    function c.press(yes) local o = D.ring if yes then local w = o.yes.fn() if D.ring == o then D.ring = nil if o.gone then o.gone("yes") end end return w end D.ring = nil if o.gone then o.gone("no") end end
    function c.answer(word) local o = D.ring for _, x in ipairs(o.row) do if x.word == word then D.ring = nil return x.fn() end end error("no answer " .. word) end
    function c.missed() local o = D.ring D.ring = nil o.gone("missed") end
    c.tones = {}
    function D.Tone(k) if k ~= "ring" and k ~= "dial" and k ~= "job" then error("Tone") end c.tones[#c.tones + 1] = k D.tone = k return true end
    function D.ToneStop() D.tone = nil end
    function D.Talk(o) if type(o.hang) ~= "function" or not o.name then error("Talk") end D.talk = o return true end
    function D.TalkDone() D.talk = nil return true end
    function D.Kind(k) c.kinds = c.kinds or {} c.kinds[k.key] = k end
    function D.NoteTap(fn) c.taps[#c.taps + 1] = fn end
    function D.Notify(n) for i, x in ipairs(c.notes) do if x.id == n.id then table.remove(c.notes, i) break end end table.insert(c.notes, 1, n) for _, t in ipairs(c.taps) do t("note", n) end return "card" end
    function D.NotifyDone(id, how) for i, x in ipairs(c.notes) do if x.id == id then table.remove(c.notes, i) D.RingDrop("note:" .. id) for _, t in ipairs(c.taps) do t("done", id, how) end return true end end return false end
    function D.NotifyList() return c.notes, {} end
    E.BiSTheme = { Deck = D }
    -- the addon's own
    local N = { DB = function() return {} end, Print = function(f, ...) c.printed[#c.printed + 1] = f:format(...) end, DeckPages = { OpenApp = function(k) c.opened[#c.opened + 1] = k return true end } }
    local db = {}
    N.Registry = { Enabled = function() return true end, Get = function() return {} end, DBFor = function() return db end, Register = function(_, t) c.tool = t end }
    N.Status = { UnitName = function() return name end, Lists = function() local out = {} for k, v in pairs(c.lists) do out[k] = v end return out end,
      Group = function(key) if c.group then for _, x in ipairs(c.group) do if x ~= c and x.name:lower() == key and not c.hidden then return true end end end return false end }
    N.Messages = { BNid = function(t) for i, x in ipairs(world) do if x.tag == t and c.bn[t] then return i end end end, Start = function(n) c.wrote = n end }
    N.Party = { Leads = function() return not c.group or c.group[1] == c end }
    c.NS, c.db, c.E = N, db, E
    for _, f in ipairs({ "Wire", "Link", "Call" }) do local chunk = assert(loadfile("Tools/" .. f .. ".lua")) setfenv(chunk, E) chunk("BiSTools", N) end
    c.W, c.L, c.C = N.Wire, N.Link, N.Call
    world[#world + 1] = c
    return c
  end
  local function friends(a, b) a.lists[b.name:lower()] = { on = b.on, guid = b.guid } b.lists[a.name:lower()] = { on = a.on, guid = a.guid } end
  local a = client("Alpha Test", "Player-1-AAAA", "Al#1") local b = client("Beta Test", "Player-1-BBBB", "Be#2")
  local function last(c) return c.rings[#c.rings] end
  local function note(c, pat) for _, n in ipairs(c.notes) do if tostring(n.id):find(pat) then return n end end end
  local function events(c) local n = 0 for _, f in ipairs(c.frames) do for _ in pairs(f.ev) do n = n + 1 end end return n end

  -- OFF: NOTHING LISTENS
  ok(events(a) == 0 and a.tool.name == "calls" and a.tool.defaultOff == true, "off: no event, a new tool, off by itself")
  local r, why = a.C.Dial{ name = "Beta Test" } ok(not r and why == "Phone is off", "off: no call", why)
  a.tool.OnEnable() a.tool.OnLogin() b.tool.OnLogin()
  ok(events(a) == 4 and #a.taps == 1, "on, and on again at the login: once", events(a))
  pass(20)

  -- THE WIRE
  ok(a.W.Name("beta test") == "Beta Test" and a.W.Name("x9") == nil and a.W.Name("a") == nil, "a name as the game writes it")
  ok(a.W.Clean("|cffff0000hi|r there") == "cffff0000hir there" and #a.W.Clean(("\195\188"):rep(20), 9) == 8, "words from afar: no codes, no letter cut in two")
  local got = {} b.W.On("T", function(rest, who) got[#got + 1] = rest .. "<" .. who.key end)
  ok(a.W.Send({ name = "Beta Test" }, "1Thello") and #got == 0, "sent") pass(1) ok(got[1] == "hello<alpha test", "and heard", got[1])
  for _ = 1, 40 do a.W.Send({ name = "Beta Test" }, "1Tx") end pass(1) ok(#got == 30, "a flood: so many and no more", #got) pass(11)
  a.locked = true r, why = a.W.Send({ name = "Beta Test" }, "1Tno") ok(not r and why == "closed", "a boss fight: closed", why)
  ok(select(2, a.W.Send({ name = "Beta Test" }, "1Tone", true)) == "later" and a.W.Send({ name = "Beta Test" }, "1Ttwo", true), "or it waits") a.locked = false
  got = {} a.fire("ENCOUNTER_END") pass(4) ok(got[1] == "one<alpha test" and got[2] == "two<alpha test" and #a.W.line == 0, "and goes after, in order", got[1])
  b.on = false a.W.Send({ name = "Beta Test" }, "1Tx") pass(1) ok(#a.printed == 0, "nobody there: the game's line is not in your chat", a.printed[1])
  pass(8) ok(not next(a.filters), "and no filter stays") b.on = true
  a.lists["beta test"] = { on = false } sent = 0 r, why = a.W.Send({ name = "Beta Test" }, "1Tx") ok(why == "offline" and sent == 0, "your list says offline: not even tried", why) a.lists = {}

  -- LINKING: two phones of one person, strangers to the game
  b.W.Send({ name = "Alpha Test" }, "1Yabcdefghijklmn:Player-1-BBBB") pass(1) ok(#a.L.List() == 0, "a yes to a question I never asked: no link")
  ok(not a.L.Ask("beta") and a.L.Said() == "Type the whole name, first and last", "half a name") ok(not a.L.Ask("alpha test") and a.L.Said() == "That is you", "yourself")
  ok(a.L.Ask("beta test") and a.L.Said():find("^Asking Beta Test"), "asked", a.L.Said()) pass(1)
  ok(#b.rings == 0, "a stranger, and their LINKED page is not open: no card, no answer") pass(70) ok(a.L.Said():find("^No answer"), "no answer, and what to look at", a.L.Said())
  local open = true b.L.Open = function() return open end
  a.L.Ask("beta test") pass(1) ok(last(b) and last(b).head == "LINK PHONES" and last(b).title == "Alpha Test" and last(b).yes.word == "ACCEPT" and last(b).no.word == "IGNORE", "the page open: asked")
  sent = 0 b.press(false) pass(1) ok(sent == 0 and #b.L.List() == 0, "IGNORE is silent") pass(70)
  a.L.Ask("beta test") pass(1) ok(b.press(true) == "Linked", "ACCEPT") pass(1)
  ok(#a.L.List() == 1 and a.L.List()[1].name == "Beta Test" and a.L.List()[1].here and b.L.List()[1].name == "Alpha Test" and a.L.List()[1].token == b.L.List()[1].token, "linked, both know the same word") open = false
  local tok = a.L.List()[1].token
  ok(not a.L.Ask("Beta Test") and a.L.Said() == "Linked already", "twice: no")
  do -- another addon's line, over the real road (API version 25)
    local got, taps = {}, #b.taps
    b.L.Hears(function(n, w) got[#got + 1] = n .. "=" .. w end)
    ok(a.L.Pass("Beta Test", "V111:one:two") == true, "sent") pass(1) ok(got[1] == "Alpha Test=V111:one:two" and #b.taps == taps, "heard over there, by name, whole; no message shown", got[1])
    b.W.Send({ name = "Alpha Test" }, "1Sabcdefghijklmn:x") a.L.Hears(function() got[#got + 1] = "bad" end) pass(1) ok(#got == 1, "not from somebody who does not know the token")
    b.L.Hears(nil) a.L.Pass("Beta Test", "x") pass(1) ok(#got == 1, "nobody listens: nothing") a.L.Hears(nil)
  end
  a.db.links[tok].tag, b.db.links[tok].tag = nil, nil

  -- THE SIGN AT THE PHONE'S TOP, and it never lies
  ok(a.L.Sign() == "Linked with Beta Test", "the sign says whose phone", a.L.Sign())
  b.on = false pass(a.L.OLD + 1) a.L.Sign() pass(1) ok(a.L.Sign() == nil and not a.L.List()[1].here and #a.printed == 0, "their game crashed, no goodbye: out by itself", a.printed[1])
  b.on = true b.L.live = {} b.L.Switch(true) pass(6) ok(a.L.Sign() == "Linked with Beta Test" and b.L.Sign() == "Linked with Alpha Test", "they start it again: linked by itself, nothing to press")
  sent = 0 for _ = 1, 9 do a.L.Sign() pass(1) end ok(sent <= 1, "looking costs no lines", sent)

  -- WHAT CROSSES
  a.D.Notify{ kind = "messages", id = "msg:some friend", title = "Some Friend", line = "1 message" } pass(1)
  local n = note(b, "^far:") ok(n and n.title == "Some Friend" and n.line == "Alpha: 1 message" and last(b).title == "Some Friend" and last(b).small, "a whisper there: a card here, with the character", n and n.line)
  ok(#a.notes == 1, "and it does not come back as an echo", #a.notes)
  a.D.Notify{ kind = "repair", id = "repair", title = "Repair" } pass(1) ok(#b.notes == 1, "worn gear stays at home")
  a.D.Notify{ kind = "messages", id = "msg:beta test", title = "Beta Test", line = "1 message" } pass(1) ok(#b.notes == 1, "what you wrote yourself does not come back to you", #b.notes)
  a.D.Notify{ kind = "bags", id = "bags", title = "Bags ~ full |cff", line = "2 free" } pass(1) ok(note(b, "bags$").title == "Bags - full cff", "nothing in the words can break them", note(b, "bags$").title)
  sent = 0 a.D.Notify{ kind = "bags", id = "bags", title = "Bags ~ full |cff", line = "2 free" } pass(1) ok(sent == 0, "the same again: no line", sent)
  a.D.NotifyDone("bags", "drop") pass(1) ok(not note(b, "bags$"), "over there: gone here")
  b.D.NotifyDone(note(b, "some friend$").id, "away") pass(1) ok(not note(a, "^msg:some friend"), "put away here: gone there")
  a.D.Notify{ kind = "bags", id = "bags", title = "Bags", line = "1 free" } pass(1) ok(note(b, "bags$"), "")
  a.W.Send({ name = "Beta Test" }, "1Nwrongwordhere:x~bags~Buy gold~now~") a.W.Send({ name = "Beta Test" }, "1Uwrongwordhere") pass(1) ok(#b.notes == 1 and #b.L.List() == 1, "a line with a word we do not know: nobody's")
  a.W.Send({ name = "Beta Test" }, "1N" .. tok .. ":x~repair~Buy gold~now~") pass(1) ok(#b.notes == 1, "a kind that does not cross")
  b.D.Notify{ kind = "bags", id = "bags", title = "Bags", line = "0 free" } pass(1) ok(note(a, "^far:") and #a.notes == 4, "the other way too", #a.notes)
  a.tool.OnLogout() pass(1) ok(not note(b, "^far:") and not b.L.List()[1].here, "logged out: its notes go, the link stays")
  a.L.live, a.L.told = {}, {} for i = #a.notes, 1, -1 do if tostring(a.notes[i].id):find("^far:") then table.remove(a.notes, i) end end
  a.name = "Other Alt" a.E.UnitGUID = function() return "Player-1-CCCC" end a.NS.Status.UnitName = function() return a.name end
  a.L.Hello() pass(1) ok(b.L.List()[1].here and note(b, "bags$") and a.L.List()[1].here and note(a, "^far:"), "back: what waits is told, both ways")
  b.L.Cut(tok) pass(1) ok(#a.L.List() == 0 and #b.L.List() == 0 and not note(a, "^far:") and not note(b, "^far:"), "unlinked on both, nothing of it stays")
  a.name = "Alpha Test" a.E.UnitGUID = function() return a.guid end
  a.notes, b.notes = {}, {}
  -- by Battle.net: another character, same link
  a.bn["Be#2"], b.bn["Al#1"] = true, true
  a.L.Ask("beta test") pass(1) ok(last(b).head == "LINK PHONES", "a Battle.net friend may ask with the page shut") b.press(true) pass(1)
  ok(a.db.links[a.L.List()[1].token].tag == "Be#2" and b.db.links[b.L.List()[1].token].tag == "Al#1", "and the link knows the account")
  b.on = false pass(21) a.L.Sign() ok(a.L.Sign(), "one look that finds nobody: a loading screen") pass(21) a.L.Sign() ok(not a.L.Sign(), "two: gone")
  b.on = true pass(21) a.L.Sign() pass(1) ok(a.L.Sign() and b.L.Sign(), "back: found, though nobody said hello")
  b.name = "Beta Bank" b.NS.Status.UnitName = function() return b.name end b.L.live = {} b.L.Hello() pass(1)
  ok(a.L.List()[1].here, "they come with another character: still linked") b.name = "Beta Test"
  a.L.Cut(a.L.List()[1].token) pass(1) a.bn, b.bn = {}, {} a.rings, b.rings, a.notes, b.notes = {}, {}, {}, {} a.D.ring, b.D.ring = nil, nil
  ok(#b.L.List() == 0, "cut by Battle.net too")

  -- TWO GAMES OF ONE ACCOUNT (Arn, 25 Dec: linked, both on, and each said "not online now"; no note ever crossed)
  do
    local p, q = client("Main One", "Player-1-EEEE", "Me#9"), client("Second One", "Player-1-FFFF", "Me#9")
    p.tool.OnLogin() q.tool.OnLogin() pass(20)
    p.L.Ask("second one") pass(1) ok(last(q) and last(q).head == "LINK PHONES", "your own other game may ask with the page shut") q.press(true) pass(1)
    local t = p.L.List()[1].token
    ok(p.db.links[t].tag == nil and q.db.links[t].tag == nil and p.L.List()[1].guid == "Player-1-FFFF", "your own account is no road", p.db.links[t].tag)
    p.db.links[t].tag, q.db.links[t].tag = "Me#9", "Me#9"      -- (a link made before today has it in the save)
    for _ = 1, 5 do pass(21) p.L.Sign() q.L.Sign() end pass(1)
    ok(p.L.Sign() == "Linked with Second One" and q.L.Sign() == "Linked with Main One", "both on: both say so, for as long as you look", p.L.Sign())
    q.D.Notify{ kind = "messages", id = "msg:a friend", title = "A Friend", line = "1 message" } pass(1)
    local n = note(p, "^far:") ok(n and n.title == "A Friend" and n.line == "Second: 1 message" and last(p).title == "A Friend", "a whisper there: the card here", n and n.line)
    p.D.NotifyDone(n.id, "away") pass(1) ok(#q.notes == 0, "put away here: gone there")
    q.tool.OnLogout() pass(1) q.L.live, q.L.told = {}, {} ok(not p.L.List()[1].here, "logged out")
    p.tool.OnLogout() pass(1) p.L.live = {} p.L.Hello() pass(1) ok(p.L.List()[1].here and q.L.List()[1].here and #p.printed == 0, "and the next login finds it again")
    q.on = false pass(p.L.OLD + 1) p.L.Sign() pass(1) ok(not p.L.List()[1].here and #p.printed == 0, "its game crashed: gone by itself, the old tag or not") q.on = true q.L.live = {} q.L.Hello() pass(1)
    ok(p.C.Dial{ name = "Second One", tag = "Me#9" }, "ringing it, with the old tag") pass(1) ok(last(q).call and p.D.talk.sub() == "Ringing", "it rings") p.C.Hang() pass(1)
    q.name = "Third One" q.NS.Status.UnitName = function() return q.name end q.L.live = {} q.L.Hello() pass(1) ok(p.L.List()[1].name == "Third One" and p.L.List()[1].guid == nil, "another character over there: its name, not the old one's head")
    p.tool.OnDisable() q.tool.OnDisable() pass(30) table.remove(world) table.remove(world)
  end

  -- A CALL
  local function fresh() for _, c in ipairs(world) do c.rings, c.notes, c.group, c.room, c.logged, c.muted, c.open, c.invites, c.accepted, c.C.now, c.C.rang, c.D.ring, c.D.talk, c.asked, c.db.recent = {}, {}, nil, nil, false, false, nil, nil, nil, nil, {}, nil, nil, nil, {} end pass(40) end
  fresh() friends(a, b)
  ok(a.C.Dial{ name = "Beta Test" } and a.D.talk and a.D.talk.name == "Beta Test" and a.D.talk.sub() == "Calling", "CALL: the pill says so") pass(1)
  ok(last(b).call == true and last(b).title == "Alpha Test" and last(b).yes and last(b).no and a.D.talk.sub() == "Ringing" and not a.D.talk.key(), "it rings: the telephones, and mine knows it", a.D.talk.sub())
  ok(a.D.tone == "dial" and #a.tones == 1 and #b.tones == 0, "in your ear: it rings over there") pass(4) ok(#a.tones == 2, "again and again", #a.tones)
  r, why = a.C.Dial{ name = "Other One" } ok(why == "You are on the phone", "one at a time", why)
  b.press(true) ok(b.D.talk and b.D.talk.sub() == "Connecting", "ACCEPT: the pill goes on", b.D.talk and b.D.talk.sub()) pass(1) ok(a.D.tone == nil, "picked up: no more tone") do local n = #a.tones pass(5) ok(#a.tones == n, "nor later", #a.tones) end
  ok(a.group and a.group == b.group and a.invites == 1 and b.accepted == 1 and b.hid, "the game's invite, that one accepted by the phone")
  ok(a.C.now.state == "talk" and b.C.now.state == "talk", "in one group: we talk") pass(6)
  ok(a.room == 77 and b.room == 77 and a.muted and b.muted and not a.open and not b.open, "voice came, both microphones never open")
  ok(a.D.talk.key() == "UNMUTE" and a.D.talk.sub():find("your mic is off"), "and it says so", a.D.talk.sub())
  a.D.talk.press() ok(not a.muted and a.D.talk.key() == "MUTE" and a.D.talk.sub():find("they hear you"), "UNMUTE", a.D.talk.sub()) a.mode = 0 ok(a.D.talk.sub():find("hold your talk key"), "with a talk key: says so", a.D.talk.sub()) a.mode = nil
  a.fight, a.hidden = true, true a.fire("GROUP_ROSTER_UPDATE") ok(a.C.now, "a fight hides the names: nobody hangs up for that") a.fight, a.hidden = nil, nil
  a.D.talk.hang() ok(not a.D.talk and a.muted, "red telephone: my microphone shut at once") pass(1)
  ok(not b.C.now and not b.D.talk and last(b).title == "Alpha Test" and last(b).need:find("^Call over"), "over there it ends too", last(b).need) pass(3)
  ok(not a.room and not a.logged and not a.muted and not b.logged and not b.muted, "voice as it was before, on both")
  ok(a.group and last(a).row[1].word == "STAY" and last(a).row[2].word == "LEAVE GROUP", "the group stays until you say so") a.answer("LEAVE GROUP") pass(1) ok(not a.group and not b.group, "LEAVE GROUP")
  ok(a.db.recent[1].how == "out" and a.db.recent[1].secs and b.db.recent[1].how == "in", "both lists have it") pass(30) ok(events(a) == 4, "and nothing listens any more", events(a))

  -- NO, NOBODY, NOT NOW
  fresh() a.C.Dial{ name = "Beta Test" } pass(1) b.press(false) pass(1) ok(not a.C.now and last(a).need == "Beta can't talk now" and b.db.recent[1].how == "no" and #b.notes == 0 and a.D.tone == nil and last(a).hush == false, "DECLINE", last(a).need)
  fresh() a.C.Dial{ name = "Beta Test" } pass(1) pass(19) b.missed() pass(5) ok(last(a).need == "No answer" and b.db.recent[1].how == "missed" and note(b, "^missed:").yes.word == "CALL", "nobody picks up: a missed call", last(a).need)
  fresh() a.C.Dial{ name = "Beta Test" } pass(1) a.C.Hang() pass(1) ok(not b.D.ring and not b.C.now and b.db.recent[1].how == "missed", "I hang up first: their phone stops")
  fresh() b.fight = true a.C.Dial{ name = "Beta Test" } pass(4) ok(last(a).need == "Their phone did not answer" and last(a).row[1].word == "WHISPER" and #b.rings == 0 and b.db.recent[1].how == "missed", "they fight: we are only told that it did not answer", last(a).need) b.fight = nil
  a.answer("WHISPER") ok(a.wrote == "Beta Test" and a.opened[#a.opened] == "messages", "WHISPER = a conversation")
  fresh() b.quiet = true a.C.Dial{ name = "Beta Test" } pass(4) ok(#b.rings == 0 and last(a).row[2].word == "INVITE", "silenced: the same words") b.quiet = nil a.answer("INVITE") pass(1) ok(a.invites == 1 and not b.accepted, "INVITE = the game's own box over there, the phone presses nothing")
  fresh() a.lists, b.lists = {}, {} a.C.Dial{ name = "Beta Test" } pass(4) ok(#b.rings == 0 and #b.db.recent == 0 and last(a).need == "Their phone did not answer", "a stranger: nothing rings, nothing is told") friends(a, b)
  fresh() b.on = false a.lists = {} a.C.Dial{ name = "Beta Test" } pass(1) ok(last(a).need == "Not online" and #a.printed == 0, "not there: said at once", last(a).need) b.on = true friends(a, b)
  fresh() a.locked = true r, why = a.C.Dial{ name = "Beta Test" } ok(why == "Not in a boss fight" and not a.C.now, "a boss fight") a.locked = false
  r, why = a.C.Dial{ name = "alpha test" } ok(why == "That is you", "yourself")
  fresh() for i = 1, 3 do a.C.Dial{ name = "Beta Test" } pass(1) if b.D.ring then b.missed() end a.C.Hang() pass(1) end ok(#b.rings == 2 and #b.db.recent == 3, "one caller rings twice in ten minutes, then only the list knows", #b.rings)

  -- GROUPS
  local z = client("Gamma Test", "Player-1-DDDD", "Ga#3") z.tool.OnLogin() pass(20)
  fresh() b.group = { b, z } z.group = b.group a.C.Dial{ name = "Beta Test" } pass(1) b.press(true) pass(2) ok(b.invites == 1 and not a.invites and a.group == b.group and #a.group == 3 and a.C.now.state == "talk", "they lead a group: they bring me in")
  a.C.Hang() ok(not (last(a) and last(a).row), "a group that was there before: not mine to break up") pass(1)
  fresh() a.group, b.group = { a, z }, { b } b.group[2] = { name = "Some One" } a.C.Dial{ name = "Beta Test" } pass(1) b.press(true) pass(1) ok(last(a).need == "You are both in a group already" and last(b).need == last(a).need and not a.C.now and not b.C.now and not a.invites, "two groups", last(a).need)
  fresh() a.group = { z, a } r, why = a.C.Dial{ name = "Beta Test" } ok(why == "Your group's leader has to invite" and not a.C.now, "in a group I do not lead", why)
  fresh() a.group = { a, b } b.group = a.group a.C.Dial{ name = "Beta Test" } pass(1) b.press(true) pass(1) ok(a.C.now.state == "talk" and not a.invites, "in one group already: straight to it") a.group = nil a.fire("GROUP_ROSTER_UPDATE") ok(not a.C.now, "you leave the group: the call is over")
  fresh() a.group = { a, b, raid = true } b.group = a.group a.C.Dial{ name = "Beta Test" } pass(1) b.press(true) pass(8) ok(a.C.now.state == "talk" and not a.room and a.C.now.voice == "none" and a.D.talk.sub():find("no voice") and not a.muted, "a raid: no voice, nothing of yours touched", a.D.talk.sub()) a.C.Hang()

  -- VOICE THAT WAS THERE, AND VOICE THAT IS NOT
  fresh() a.novoice = true a.C.Dial{ name = "Beta Test" } pass(1) b.press(true) pass(8) ok(a.C.now.voice == "none" and not a.D.talk.key() and b.room == 77, "voice switched off: the call goes on without") a.C.Hang() a.novoice = nil
  fresh() a.novoiceroom = true a.C.Dial{ name = "Beta Test" } pass(1) b.press(true) pass(20) ok(a.C.now.voice == "none", "no room comes: said, not waited for") a.C.Hang() pass(3) ok(not a.logged, "") a.novoiceroom = nil
  fresh() a.logged, a.room, a.muted, a.group = true, 77, false, { a, b } b.group = a.group a.C.Dial{ name = "Beta Test" } pass(1) b.press(true) pass(8) ok(a.C.now.voice == "in" and not a.muted, "you were talking in the party already: nothing changes") a.C.Hang() pass(3) ok(a.room == 77 and a.logged and not a.muted, "and it stays yours")
  fresh() a.logged, a.room, a.roomKind = true, 12, 4 a.C.Dial{ name = "Beta Test" } pass(1) b.press(true) pass(8) ok(a.room == 12 and a.C.now.voice == "none", "in another room: left alone") a.C.Hang() pass(3) ok(a.room == 12, "") a.roomKind = nil
  fresh() a.C.Dial{ name = "Beta Test" } pass(1) b.press(true) pass(2.5) a.C.Hang() pass(6) ok(not a.room and not a.logged and not a.muted, "hung up while voice was on its way: no room stays open")
  fresh() a.logged = true a.C.Dial{ name = "Beta Test" } pass(1) b.press(true) pass(0.6) ok(a.C.now.voice == "wait", "") a.C.Hang() pass(8) ok(not a.room and a.logged and not a.muted, "logged in all along: the room that comes too late is left, the login stays")
  fresh() a.C.Dial{ name = "Beta Test" } pass(1) b.press(true) pass(8) a.D.talk.press() a.C.Bye() ok(not a.C.now and not a.room and not a.logged and not a.muted, "/reload in a call: no room, no open microphone") ok(#a.db.recent == 1 and a.db.recent[1].how == "out" and a.db.recent[1].secs > 5, "and it stands in the list", #a.db.recent) pass(1) ok(not b.C.now, "and they hear the end")
  fresh() a.C.Dial{ name = "Beta Test" } pass(1) b.press(true) pass(8) b.room, b.logged = nil, false b.fire("VOICE_CHAT_LOGOUT", 0) ok(b.C.now and b.C.now.voice == "none", "the other phone on this PC took the voice: the call stays") a.C.Hang() pass(5)

  fresh() a.C.Dial{ name = "Beta Test" } pass(1) b.C.Bye() ok(b.db.recent[1] and b.db.recent[1].how == "missed" and not b.db.recent[1].secs, "/reload while it rings: a missed call") pass(1) a.C.Hang() pass(3)

  -- EACH OTHER AT ONCE, AND BY BATTLE.NET
  fresh() a.C.Dial{ name = "Beta Test" } b.C.Dial{ name = "Alpha Test" } pass(3) ok(a.C.now and b.C.now and a.C.now.id == b.C.now.id and a.C.now.state == "talk" and #a.rings == 0 and #b.rings == 0 and a.group == b.group, "both press CALL: one call, no phone rings") a.C.Hang()
  fresh() a.lists, b.lists = {}, {} a.bn["Be#2"], b.bn["Al#1"] = true, true a.C.Dial{ tag = "Be#2" } ok(a.D.talk.name == "Be", "a Battle.net friend") pass(1) ok(last(b).title == "Alpha Test", "rings with my character") b.press(true) pass(2) ok(a.D.talk.name == "Beta Test" and a.group == b.group and a.C.now.state == "talk", "and I learn who they play", a.D.talk.name) a.C.Hang() pass(3)
  -- lines nobody should believe
  fresh() a.C.Dial{ name = "Beta Test" } pass(1) z.W.Send({ name = "Alpha Test" }, "1a" .. a.C.now.id .. ":i:Gamma Test") pass(1) ok(a.C.now.state == "ring" and not a.invites, "somebody else says yes: no") b.asked = z b.press(true) b.fire("PARTY_INVITE_REQUEST", "Gamma Test") ok(not b.accepted, "somebody else invites just then: yours to answer") a.C.Hang() pass(3)
  -- the linked phone rings too
  fresh() friends(a, z) z.L.Open = function() return true end b.L.Ask("gamma test") pass(1) z.press(true) pass(1) friends(a, b) z.rings = {}
  a.C.Dial{ name = "Beta Test" } pass(1) ok(z.D.ring and z.D.ring.title == "Alpha Test" and z.D.ring.need == "Beta: is calling", "my other phone says who calls", z.D.ring and z.D.ring.need) b.press(true) pass(1) ok(not z.D.ring and not note(z, "^far:"), "picked up: quiet there") a.C.Hang() pass(3)
  -- the command, and OFF
  fresh() a.printed = {} a.tool:OnSlash(nil, "beta test") ok(a.C.now and #a.printed == 0, "/bist call beta test") a.tool:OnSlash(nil, "end") ok(not a.C.now and a.printed[1] == "phone: hung up", "/bist call end") a.tool:OnSlash(nil, "") ok(a.opened[#a.opened] == "calls", "/bist call = the app")
  a.C.Dial{ name = "Beta Test" } a.tool.OnDisable() ok(not a.C.now and not a.D.talk, "switched off in a call: hung up") ok(a.D.sign == nil and b.D.sign, "and no sign") pass(30) ok(events(a) == 0, "off: nothing listens", events(a))

  -- THE REAL PAGE
  local C, L, Dk, M = NS.Call, NS.Link, H.Dk, NS.Messages
  do -- another addon's own line (API version 25: Shell's `ssh`)
    local API, db, tok, W = BiSToolsAPI, L.DB(), "abcdefghijklmn", NS.Wire
    local keepLinks, keepLive, keepSend, went, heard = db.links, L.live, W.Send, nil, {}
    db.links, L.live = { [tok] = { name = "Second Me" } }, {}
    W.Send = function(_, words) went = words return true end
    ok(select(2, API.LinkSend("Nobody", "x")) == "no link" and select(2, API.LinkSend("Second Me", "x")) == "offline" and not went, "nobody linked, or not there: said, nothing sent")
    L.live[tok] = 1
    ok(API.LinkSend("second me", "hello") and went == "1S" .. tok .. ":hello", "to the linked one", went)
    ok(select(2, API.LinkSend("Second Me", ("x"):rep(221))) == "long" and not API.LinkSend(nil, 5), "too long, or no words: no")
    ok(#("1S" .. tok .. ":") + L.ROOM <= W.MOST, "the longest fits one line of the road")
    API.LinkHear(function(name, words) heard[#heard + 1] = name .. "=" .. words end)
    db.links, L.live, W.Send = keepLinks, keepLive, keepSend API.LinkHear(nil)
  end
  local def = H.Page("calls")
  local keepL, keepU, keepT = NS.Status.Lists, NS.Status.UnitName, rawget(_G, "GetServerTime")
  _G.GetServerTime = function() return 1000000 end
  NS.Status.Lists = function() return { ["friend one"] = { on = true, place = "Orgrimmar" }, ["away one"] = { on = false }, ["me myself"] = { on = true } } end
  NS.Status.UnitName = function(u) return u == "player" and "Me Myself" or nil end
  C.all = nil
  local rows = def.page.rows(1)
  ok(#rows == 1 and rows[1].text == "Friend One" and rows[1].tel and rows[1].sub == "Orgrimmar", "PEOPLE: who is there, not me, not who is away", #rows)
  C.find = "someone new" ok(def.page.rows(1)[1].text == "Someone New", "a name nobody knows: still to ring") C.find = nil
  local db = C.DB() db.recent = { { name = "Friend One", at = GetServerTime(), how = "missed" } } db.seen = nil
  ok(def.badge() == 1 and def.page.rows(2)[1].sub == "missed" and def.badge() == nil, "RECENT: a missed one, seen") def.page.rows(2)[1].gone() ok(#C.DB().recent == 0, "right-click: off the list")
  local words = {} for _, x in ipairs(def.page.rows(3)) do words[#words + 1] = x.text end ok(table.concat(words, "|"):find("two accounts"), "LINKED: how it goes")
  db.links = { abcdefghijklmn = { name = "Second Me" } } rows = def.page.rows(3) ok(rows[1].text == "Second Me" and rows[1].verb == "UNLINK", "and the phone that is linked") rows[1].act.fn() ok(#L.List() == 1 and def.page.rows(3)[1].verb == "SURE?", "UNLINK asks first") def.page.rows(3)[1].act.fn() ok(#L.List() == 0, "and the second press does it") L.said = nil
  for tab = 1, 3 do H.Paint("calls", tab) end def.tab = 1
  do -- its sounds (25 Dec), and a game that is silent in the background
    local tone, cv, keepCV = BiSTheme.Deck.ART.tone, "0", rawget(_G, "C_CVar")
    local function there(p) local f = io.open((p:gsub("^Interface\\AddOns\\BiSTools\\", ""):gsub("\\", "/")), "rb") local four = f and f:read(4) if f then f:close() end return four == "OggS" end
    local opt for _, o in ipairs(R:Get("calls").options) do if o.label == "ringtone" then opt = o end end
    local played, keepTone = {}, BiSTheme.Deck.Tone
    BiSTheme.Deck.Tone = function(k) played[#played + 1] = tone[k]() return true end
    ok(opt.get(db) == "harp" and there(tone.dial) and there(tone.job), "the caller's tone and the chime are really in the addon")
    for _, v in ipairs(opt.values) do opt.set(db, v) ok(opt.get(db) == v and there(tone.ring()), "ringtone " .. v .. ": its file is there", tone.ring()) end
    ok(#played == 3 and played[2]:find("RingBell"), "a press plays it", played[2]) db.tone = "gone" ok(opt.get(db) == "harp" and there(tone.ring()), "a tone nobody knows: the harp") db.tone = nil
    BiSTheme.Deck.Tone = keepTone
    _G.C_CVar = { GetCVar = function(k) return k == C.CVAR and cv or nil end, SetCVar = function(k, v) if k ~= C.CVAR or type(v) ~= "string" then error("SetCVar") end cv = v end }
    local function deaf() for _, x in ipairs(def.page.rows(3)) do if x.verb == "TURN ON" then return x end end end
    ok(not deaf(), "one phone: nobody's business") db.links = { abcdefghijklmn = { name = "Second Me", guid = "Player-1-2" } }
    ok(deaf(), "two games, and this one is silent in the background: said") H.Paint("calls", 3) def.tab = 1 deaf().act.fn() ok(cv == "1" and not deaf(), "TURN ON does it", cv)
    db.links, _G.C_CVar = {}, keepCV
  end
  -- the line helps (Arn: "any autofill on this?")
  local keepAsk, asked, P = L.Ask, nil, NS.Party
  local keepP, keepPeople = P.db, M.DB().people
  P.db = { names = { "Friend Two", "Me Myself", "Away One" } } M.DB().people = { ["old pal"] = { name = "Old Pal", lines = {} }, ["mike"] = { name = "Mike", tag = "Mike#1", lines = {} } }
  L.Ask = function(n) asked = n return true end
  local function said() local t = {} for _, x in ipairs(C.Guess(C.linkName)) do t[#t + 1] = x.name end return table.concat(t, "|") end
  C.all, C.linkName = nil, nil ok(said() == "Friend Two", "nothing typed: group and party list, not me, not who is offline", said())
  C.linkName = "fri" ok(said() == "Friend One|Friend Two", "three letters", said()) C.linkName = "TWO" ok(said() == "Friend Two", "the last name does too", said()) C.linkName = "old" ok(said() == "Old Pal", "who you wrote with", said())
  C.linkName = "fri" ok(not C.LinkTo("fri") and not asked and L.Said() == "Press the one you mean", "Enter on two: which one?", L.Said())
  local row for _, x in ipairs(def.page.rows(3)) do if x.text == "Friend One" then row = x end end ok(row.verb == "LINK", "") row.act.fn() ok(asked == "Friend One" and C.linkName == nil, "a press on the name", asked)
  ok(C.LinkTo("old") and asked == "Old Pal", "Enter on one: that one", asked) ok(C.LinkTo("New Person") and asked == "New Person", "a name nobody knows: as typed", asked) ok(not C.LinkTo(""), "nothing: nothing")
  C.linkName = "fri" H.Paint("calls", 3) def.tab = 1
  L.Ask, P.db, M.DB().people, C.linkName, L.said, C.all = keepAsk, keepP, keepPeople, nil, nil, nil
  ok(not L.Open(), "the page is shut: strangers may not ask")
  M.Open(M.Key("Friend One")) M.Person(M.Key("Friend One"), "Friend One", true) M.Open(M.Key("Friend One"))
  local tel = H.Page("messages").page.tel() ok(tel and tel.tip == "Call Friend One", "the green telephone in a conversation", tel and tel.tip) R:SetEnabled("calls", false) ok(not H.Page("messages").page.tel(), "not with Phone off") R:SetEnabled("calls", true)
  M.Forget(M.Key("Friend One"))
  local api = BiSToolsAPI
  ok(api.version >= 19 and select(2, api.Call("x9")) == "no name" and select(2, api.Call("me myself")) == "That is you" and api.OnThePhone() == nil and #api.LinkedPhones() == 0, "the public door")
  C.now = { name = "Friend One", state = "ring" } ok(select(2, api.OnThePhone()) == "ringing" and not H.Page("messages").page.tel(), "who is on the line") C.now = nil
  NS.Status.Lists, NS.Status.UnitName, C.all = keepL, keepU, nil
  _G.GetServerTime = keepT
end
