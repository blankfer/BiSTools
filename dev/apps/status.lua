-- dev/apps/status.lua - how somebody is, for Messages (Tools/Status.lua, 23 Dec 2026): what my phone tells and to whom, what theirs told,
-- the game's own lists, the page's line and the dot.
return function(H)
  local ok, NS, R, fireAll = H.ok, H.NS, H.R, H.fireAll
  local M, St, Dk, E = NS.Messages, NS.Status, H.Dk, _G
  local names = { "GetTime", "GetServerTime", "C_ChatInfo", "C_BattleNet", "BNGetNumFriends", "issecretvalue", "C_Timer", "C_Map", "GetInstanceInfo", "GetRealZoneText", "UnitIsDeadOrGhost", "UnitIsDND",
    "UnitIsAFK", "InCombatLockdown", "IsInGuild", "GetNumGuildMembers", "GetGuildRosterInfo", "C_GuildInfo", "C_FriendList", "UnitName", "GetPlayerInfoByGUID" }
  local keep = {}
  for _, n in ipairs(names) do keep[n] = rawget(E, n) end
  local clock, locked, small, after = 9000, false, {}, {}
  local me = { map = 1420 }
  local SECRET = setmetatable({}, { __eq = function() error("compared a secret") end, __index = function() error("looked into a secret") end, __concat = function() error("joined a secret") end })
  E.issecretvalue = function(v) return rawequal(v, SECRET) end
  E.GetTime = function() return clock end
  E.GetServerTime = function() return 1000000 + math.floor(clock) end
  E.C_Timer = { After = function(s, fn) after[#after + 1] = { at = clock + s, fn = fn } end }
  local function pass(s)
    clock = clock + s
    local due = after after = {}
    for _, a in ipairs(due) do if a.at <= clock then a.fn() else after[#after + 1] = a end end
  end
  E.C_ChatInfo = setmetatable({ SendAddonMessage = function(p, t, k, to) if locked then error("lockdown") end if p ~= "BiSMsg" or k ~= "WHISPER" or #t > 255 then error("SendAddonMessage") end small[#small + 1] = to .. ">" .. t end,
    SendChatMessage = function() end, RegisterAddonMessagePrefix = function() return true end, InChatMessagingLockdown = function() return locked end }, { __index = keep.C_ChatInfo })
  E.GetPlayerInfoByGUID = function() return nil end
  E.C_Map = setmetatable({ GetBestMapForUnit = function() return me.map end, GetMapInfo = function(i) return i == 1420 and { name = "Tirisfal Glades" } or i == 1458 and { name = "Undercity" } or nil end }, { __index = keep.C_Map })
  E.GetInstanceInfo = function() if me.inst then return "Scholomance", "party", 1, "", 5, 0, false, me.inst end return "Eastern Kingdoms", "none", 0, "", 0, 0, false, 0 end
  local knows = true
  E.GetRealZoneText = function(id) if id and knows then return id == 289 and "Scholomance" or id == 409 and "Molten Core" or "" end return me.inst and "Scholomance" or "Tirisfal Glades" end
  E.UnitIsDeadOrGhost = function() return me.dead or false end
  E.UnitIsDND = function() return me.dnd or false end
  E.UnitIsAFK = function() return me.afk or false end
  E.InCombatLockdown = function() return false end
  E.UnitName = function(u) return me.group and u == "party1" and me.group or nil end
  local roster, friends, asked, read = {}, {}, 0, 0
  E.IsInGuild = function() return true end
  E.C_GuildInfo = { GuildRoster = function() asked = asked + 1 end }
  E.GetNumGuildMembers = function() read = read + 1 return #roster, 40 end      -- (as the client: all of them, and how many are on; live, 24 Dec: that went into tonumber as its base)
  E.GetGuildRosterInfo = function(i) local g = roster[i] return g[1], "Raider", 3, 60, "Shaman", g[3], "", "", g[2], g[4] or 0, "SHAMAN" end
  E.C_FriendList = { GetNumFriends = function() return #friends end, GetFriendInfoByIndex = function(i) return friends[i] end }
  local db = M.DB()
  local function wipe() db.people, db.how, db.where = {}, nil, nil M.open, M.wait, M.phones = nil, nil, nil M.heard, M.draft, M.typing, M.told = {}, {}, {}, {}
    St.theirs, St.told, St.asks, St.asked, St.bn, St.list, St.rosterAt, St.soon, St.fight = {}, {}, {}, {}, {}, nil, nil, nil, false small, after = {}, {} end
  wipe()
  local function hears(text, who) fireAll("CHAT_MSG_WHISPER", text, who, nil, nil, nil, nil, nil, nil, nil, nil, 1, nil) end
  local function phone(words, who) fireAll("CHAT_MSG_ADDON", "BiSMsg", words, "WHISPER", who) end
  local function look() St.list = nil end
  local function lastTo(who) for i = #small, 1, -1 do local a, b = small[i]:match("^(.-)>(1S.*)$") if a == who then return b end end end

  St.ev.RegisterUnitEvent = function(self, e, u) if u == "player" then self:RegisterEvent(e) end end
  local wasOn = R:Enabled("messages")
  R:SetEnabled("messages", false) R:SetEnabled("messages", true)

  -- WHAT MY PHONE TELLS, AND TO WHOM
  ok(St.ev.events.PLAYER_REGEN_DISABLED and St.ev.events.PLAYER_FLAGS_CHANGED and not St.ev:GetScript("OnUpdate"), "on: a few rare events, no ticker")
  roster = { { "Totemguy Storm-Realm", true, "Undercity" } }
  hears("hi", "Green One") ok(#small == 0, "somebody without the phone: told nothing")
  phone("1Q", "Stranger Danger") ok(#small == 0, "a stranger's phone asks: no answer, we never spoke")
  phone("1M123", "Totemguy Storm") small = {} hears("yo", "Totemguy Storm")
  ok(lastTo("Totemguy Storm") == "1Sf:m1420", "a guild mate with the phone writes: how I am, and where", lastTo("Totemguy Storm"))
  phone("1M123", "Nice Stranger") small = {} hears("yo", "Nice Stranger")
  ok(lastTo("Nice Stranger") == "1Sf:", "somebody I do not know: how I am, never where", lastTo("Nice Stranger"))
  db.where = "all" pass(6) St.told["nice stranger"].words = nil St.Tell("nice stranger") ok(lastTo("Nice Stranger") == "1Sf:m1420", "everybody, if I say so")
  db.where = "no" pass(6) St.Tell("totemguy storm") ok(lastTo("Totemguy Storm") == "1Sf:", "nobody, if I say so") db.where = nil
  me.group = "Nice Stranger" ok(St.Trusts("nice stranger"), "my group sees where I am") me.group = nil
  roster = {} friends = { { name = "Nice Stranger", connected = true } } look() ok(St.Trusts("nice stranger") and not St.Trusts("totemguy storm"), "a friend does") friends = {} roster = { { "Totemguy Storm", true, "Undercity" } } look()
  pass(6) small = {}
  fireAll("PLAYER_REGEN_DISABLED")
  ok(lastTo("Totemguy Storm") == "1Sc:m1420" and lastTo("Nice Stranger") == "1Sc:" and #small == 2, "a fight: at once, everybody I am writing with", #small)
  fireAll("PLAYER_REGEN_ENABLED") pass(1.1) ok(#small == 2, "over a moment later: not a second line yet", #small)
  pass(6) pass(6) ok(lastTo("Totemguy Storm") == "1Sf:m1420" and #small == 4, "but it is told: the last word always goes", #small)
  fireAll("PLAYER_REGEN_ENABLED") pass(2) pass(6) ok(#small == 4, "nothing new: nothing sent", #small)
  me.afk = true fireAll("PLAYER_FLAGS_CHANGED") pass(2) ok(lastTo("Totemguy Storm") == "1Sa:m1420", "away") pass(6)
  me.dnd = true fireAll("PLAYER_FLAGS_CHANGED") pass(2) ok(lastTo("Totemguy Storm") == "1Sb:m1420", "busy") pass(6)
  me.dead = true fireAll("PLAYER_DEAD") pass(2) ok(lastTo("Totemguy Storm") == "1Sd:m1420", "dead") me.dead, me.afk, me.dnd = nil, nil, nil pass(6)
  me.inst = 289 fireAll("PLAYER_ENTERING_WORLD") pass(2) ok(lastTo("Totemguy Storm") == "1Sf:i289", "in a dungeon: which one", lastTo("Totemguy Storm")) me.inst = nil pass(6)
  locked = true small = {} fireAll("PLAYER_REGEN_DISABLED") ok(#small == 0, "chat locked: nothing goes") locked = false fireAll("PLAYER_REGEN_ENABLED") pass(2) ok(lastTo("Totemguy Storm") == "1Sf:m1420", "after it, it does")
  pass(6) db.how = false small = {} fireAll("PLAYER_REGEN_DISABLED") ok(#small == 0, "switched off: my phone says nothing") db.how = nil fireAll("PLAYER_REGEN_ENABLED") pass(2)
  pass(901) small = {} fireAll("PLAYER_REGEN_DISABLED") ok(#small == 0, "a conversation a quarter of an hour old: no longer told", #small)
  phone("1Q", "Totemguy Storm") ok(lastTo("Totemguy Storm") == "1Sc:m1420", "they open it again and ask: told") pass(6) small = {} phone("1Q", "Totemguy Storm") ok(#small == 1, "asked again: said again, the same or not")
  pass(6) small = {} for _ = 1, 15 do phone("1Q", "Totemguy Storm") end ok(#small == 1, "asked without end: one answer", #small) fireAll("PLAYER_REGEN_ENABLED") pass(6) pass(6)
  me.map = SECRET ok(St.Here() == "", "a hidden map: no place") me.map = 1420
  for i = 1, 8 do local n = "Phone " .. ("abcdefgh"):sub(i, i) phone("1M1", n) hears("x", n) end pass(6) small = {} fireAll("PLAYER_REGEN_DISABLED") ok(#small == St.MOST, "never more than so many at once", #small) St.fight = false

  -- ASKING
  wipe() roster = { { "Totemguy Storm", true, "Undercity" } } phone("1M1", "Totemguy Storm") hears("yo", "Totemguy Storm") small = {}
  M.Open("totemguy storm") ok(small[#small] == "Totemguy Storm>1Q", "opened: how are they?", small[#small]) small = {} M.Open(nil) M.Open("totemguy storm") ok(#small == 0, "not at every look")
  pass(1000) roster = { { "Totemguy Storm", false, "Undercity" } } look() M.Open("totemguy storm") ok(#small == 0, "offline: not asked (the game would say so in the chat)")
  pass(1000) roster = {} look() M.Open("totemguy storm") ok(#small == 0, "nobody knows whether they are there, long silent: not asked") M.Open(nil)

  -- WHAT THE PAGE SAYS
  local key, p = "totemguy storm", db.people["totemguy storm"]
  local function line() return (St.Line(key, p)) end
  ok(line() == nil, "nobody knows: nothing said")
  phone("1Sc:m1420", "Totemguy Storm") ok(line() == "In a fight, Tirisfal Glades" and select(2, St.Line(key, p)) == "red", "in a fight, and where", line())
  phone("1Sa:", "Totemguy Storm") ok(line() == "Away", "away, no place told", line())
  phone("1Sf:i409", "Totemguy Storm") ok(line() == "Online, Molten Core", "in a dungeon", line())
  knows = false ok(line() == "Online, a dungeon", "a client that answers with where I am: not passed on as theirs", line()) knows = true
  phone("1Sz:m1420", "Totemguy Storm") phone("1Sf:garbage", "Totemguy Storm") phone("1S", "Totemguy Storm") ok(line() == "Online, Molten Core", "garbage: nothing")
  roster = { { "Totemguy Storm", false, "Undercity" } } look() ok(line() == "Online, Molten Core", "just heard: a list that says offline is old") pass(200) look() ok(line() == "Offline", "silent since, and the list says offline", line())
  phone("1Sf:m1420", "Totemguy Storm") roster = {} pass(901) ok(line() == nil, "what they said a quarter of an hour ago: no longer")
  p.away = "Busy: raid" ok(line() == "Busy", "the game's own busy answer") p.away = "Away" ok(line() == "Away", "and its away") p.off = true ok(line() == "Offline", "the game said no such player is online")
  hears("im back", "Totemguy Storm") ok(not p.off and line() == nil, "they write: not offline any more", line())
  -- without the phone: the game's lists
  roster = { { "Green One", true, "Undercity", 1 }, { "Busy One", true, "Undercity", 2 } } friends = { { name = "Some Friend", connected = true, dnd = true, area = "Undercity" } } look()
  for _, n in ipairs({ "Green One", "Busy One", "Some Friend" }) do hears("x", n) end
  ok(St.Line("green one", db.people["green one"]) == "Away, Undercity" and St.Line("busy one", db.people["busy one"]) == "Busy, Undercity" and St.Line("some friend", db.people["some friend"]) == "Busy, Undercity", "a guild mate and a friend without the phone: the game's own lists")
  read, asked = 0, 0 St.rosterAt = nil look() for _ = 1, 50 do St.Line("green one", db.people["green one"]) end ok(read == 1 and asked == 1, "fifty looks: the list read once", read) pass(11) St.Lists() ok(read == 2 and asked == 1, "again after a while; the guild's asked for less often", asked)
  roster = { { SECRET, true, SECRET, SECRET } } friends = { SECRET } look() ok(pcall(St.Lists), "hidden lists: no error") roster, friends = {}, {} look()
  -- Battle.net
  local acc = { battleTag = "Mike#1234", bnetAccountID = 7, isAFK = false, isDND = false, gameAccountInfo = { isOnline = true, areaName = "Orgrimmar", isGameAFK = true } }
  E.BNGetNumFriends = function() return 0 end
  E.C_BattleNet = { GetAccountInfoByID = function(i) return i == 7 and acc or nil end }
  fireAll("CHAT_MSG_BN_WHISPER", "hey", "|Kq1|k", nil, nil, nil, nil, nil, nil, nil, nil, 1, nil, 7)
  local b = db.people["bn:mike#1234"]
  local function bn() St.bn = {} return (St.Line("bn:mike#1234", b)) end
  ok(bn() == "Away, Orgrimmar", "a Battle.net friend: away, and where", bn())
  acc.isDND = true ok(bn() == "Busy, Orgrimmar", "busy") acc.gameAccountInfo = { isOnline = true, richPresence = "Diablo IV" } acc.isDND = false ok(bn() == "Online, Diablo IV", "in another game: which", bn())
  acc.gameAccountInfo = { isOnline = false } ok(bn() == "Offline", "offline") acc.gameAccountInfo = SECRET ok(bn() == nil, "hidden: nothing") small = {} M.Open("bn:mike#1234") ok(#small == 0, "never asked over an addon line") M.Open(nil)

  -- IN THE PHONE
  wipe() phone("1M1", "Totemguy Storm") hears("yo", "Totemguy Storm") phone("1Sc:m1420", "Totemguy Storm")
  local id = "BiSTools:tool-messages"
  local function pieces(kind) local out = {} for _, w in ipairs(Dk.frame.pieces) do if w:IsShown() and w.kind == kind then out[#out + 1] = w end end return out end
  H.Paint("messages", 1)
  local size = { Dk.W, Dk.H, Dk.shape }
  Dk.W, Dk.H, Dk.shape = 260, 462, BiSTheme.DeckShape(260, 462)
  Dk.page = id Dk.Show() Dk.Paint()
  local row = pieces("row")[1]
  ok(row.how and row.how:IsShown() and (row.tip or ""):find("In a fight, Tirisfal Glades", 1, true), "the list: a light on their picture, the words when you point at it", tostring(row.tip))
  M.Open("totemguy storm") Dk.Dirty(true) Dk.Paint()
  ok(pieces("kicker")[1].a.said:lower() == "in a fight, tirisfal glades", "their page: the line under the name", pieces("kicker")[1].a.said)
  local lit = 0 for _, w in ipairs(Dk.frame.pieces) do if w:IsShown() and w.how and w.how:IsShown() then lit = lit + 1 end end ok(lit == 0, "no light left behind on the bubbles", lit)
  ok(BiSToolsAPI.PersonStatus("Totemguy Storm") == "fight" and select(2, BiSToolsAPI.PersonStatus("Totemguy Storm")) == "Tirisfal Glades" and BiSToolsAPI.PersonStatus("Nobody") == nil and BiSToolsAPI.PersonStatus(nil) == nil, "other addons may ask")
  small = {} NS.Messages.Slash("test") ok(St.Line("test friend", M.Person("test friend")) ~= nil and #small == 0, "/bist msg test: the pretend friend is in a fight, nothing sent")
  R:SetEnabled("messages", false) ok(not St.ev.events.PLAYER_REGEN_DISABLED and not St.ev.events.PLAYER_FLAGS_CHANGED and BiSToolsAPI.PersonStatus("Totemguy Storm") == nil, "off: deaf") R:SetEnabled("messages", true)
  R:SetEnabled("messages", wasOn)
  wipe() Dk.W, Dk.H, Dk.shape = size[1], size[2], size[3] Dk.page = "home" Dk.Hide()
  for _, nme in ipairs(names) do rawset(E, nme, keep[nme]) end
end
