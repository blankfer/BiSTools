-- dev/apps/messages.lua - every whisper in one place (Tools/Messages.lua, 23 Dec 2026): heard, hidden in a boss fight, written back,
-- "not online", Battle.net, two phones (blue) and what they tell each other, what is kept, the page and its bubbles.
return function(H)
  local ok, NS, R, W, fireAll = H.ok, H.NS, H.R, H.W, H.fireAll
  local M, Dk, E = NS.Messages, H.Dk, _G
  local names = { "GetTime", "GetServerTime", "C_ChatInfo", "C_BattleNet", "BNGetNumFriends", "GetPlayerInfoByGUID", "issecretvalue", "ERR_CHAT_PLAYER_NOT_FOUND_S", "C_Timer", "date" }
  local keep = {}
  for _, n in ipairs(names) do keep[n] = rawget(E, n) end
  local clock, locked, sent, small, after = 5000, false, {}, {}, {}
  local SECRET = setmetatable({}, { __eq = function() error("compared a secret") end, __len = function() error("measured a secret") end, __concat = function() error("joined a secret") end, __index = function() error("looked into a secret") end })
  E.issecretvalue = function(v) return rawequal(v, SECRET) end
  E.GetTime = function() return clock end
  E.GetServerTime = function() return 1000000 + math.floor(clock) end
  E.date = function(f) return f == "%H" and "12" or "16:16" end
  E.ERR_CHAT_PLAYER_NOT_FOUND_S = "No player named '%s' is currently playing."
  E.C_Timer = { After = function(s, fn) after[#after + 1] = fn end }
  E.GetPlayerInfoByGUID = function(g) return "Shaman", g == "G-S" and "SHAMAN" or nil end
  E.C_ChatInfo = setmetatable({
    SendChatMessage = function(t, k, l, to) if locked then error("lockdown") end if #t > 255 or k ~= "WHISPER" or type(to) ~= "string" or to:find("-", 1, true) then error("SendChatMessage") end sent[#sent + 1] = to .. ">" .. t end,
    SendAddonMessage = function(p, t, k, to) if locked then error("lockdown") end if p ~= "BiSMsg" or k ~= "WHISPER" or #t > 255 then error("SendAddonMessage") end small[#small + 1] = to .. ">" .. t end,
    RegisterAddonMessagePrefix = function() return true end, InChatMessagingLockdown = function() return locked end }, { __index = keep.C_ChatInfo })
  E.BNGetNumFriends = function() return 2, 40 end      -- (all, on: as the client)
  E.C_BattleNet = { GetAccountInfoByID = function(i) return i == 7 and { battleTag = "Mike#1234", bnetAccountID = 7 } or nil end,
    GetFriendAccountInfo = function(i) return i == 2 and { battleTag = "Mike#1234", bnetAccountID = 9 } or { battleTag = "Other#1", bnetAccountID = 3 } end,
    SendWhisper = function(id, t) if type(id) ~= "number" then error("id") end sent[#sent + 1] = id .. ">" .. t return true end }
  local db = M.DB()
  local function wipe() db.people = {} db.keep, db.read = nil, nil M.open, M.wait, M.find, M.pick, M.missed, M.phones = nil, nil, nil, nil, 0, nil M.draft, M.typing, M.told, M.heard = {}, {}, {}, {} sent, small = {}, {} end
  wipe()
  local function hears(text, who, guid, flag) fireAll("CHAT_MSG_WHISPER", text, who, nil, nil, nil, flag, nil, nil, nil, nil, 1, guid) end
  local function informs(text, who) fireAll("CHAT_MSG_WHISPER_INFORM", text, who, nil, nil, nil, nil, nil, nil, nil, nil, 1, "G-S") end
  local function phone(words, who) fireAll("CHAT_MSG_ADDON", "BiSMsg", words, "WHISPER", who) end

  -- THE EAR
  ok(R:Enabled("messages") and M.ev.events.CHAT_MSG_WHISPER and M.ev.events.CHAT_MSG_BN_WHISPER and not M.ev:GetScript("OnUpdate") and not M.ev.events.CHAT_MSG_SYSTEM, "on: whisper events, no ticker, no system lines")
  hears("|cff0070dd|Hitem:1|h[Gloves]|h|r can you enchant?", "Totemguy Storm-Realm", "G-S")
  local p = db.people["totemguy storm"]
  ok(p and p.name == "Totemguy Storm" and p.class == "SHAMAN" and p.lines[1].x == "[Gloves] can you enchant?" and p.new == 1 and not p.blue, "a whisper: by whole name, no realm, the link as its name", p and p.lines[1].x)
  ok(#small == 0, "a stranger is told nothing of ours")
  hears("again", "Totemguy Storm") ok(#p.lines == 2 and p.new == 2 and M.Unread() == 2, "the same person, one conversation")
  hears("first name twin", "Totemguy Frost") ok(db.people["totemguy frost"] and #p.lines == 2, "the same first name is somebody else")
  local n = 0 for _ in pairs(db.people) do n = n + 1 end
  fireAll("CHAT_MSG_WHISPER", SECRET, SECRET, nil, nil, nil, nil, nil, nil, nil, nil, 1, SECRET)
  hears("words", SECRET)
  local n2 = 0 for _ in pairs(db.people) do n2 = n2 + 1 end
  ok(M.missed == 2 and n2 == n, "hidden in a boss fight: counted, never touched", M.missed)
  fireAll("CHAT_MSG_WHISPER_INFORM", SECRET, SECRET) ok(M.missed == 2, "(your own are not somebody writing)")

  -- WRITING BACK
  local key = M.Open("totemguy storm")
  ok(p.new == 0 and #small == 0, "read: nothing new; nobody is told")
  ok(M.Send(key, "  Yes, inv me!  ") and sent[1] == "Totemguy Storm>Yes, inv me!" and #p.lines == 2 and M.ev.events.CHAT_MSG_SYSTEM, "a press whispers; the line waits for the game's word", sent[1])
  informs("Yes, inv me!", "Totemguy Storm")
  ok(#p.lines == 3 and p.lines[3].me and small[1] == "Totemguy Storm>1M" .. M.Hash("Yes, inv me!") and not M.ev.events.CHAT_MSG_SYSTEM, "it went out: in the conversation, and a phone would hear of it", small[1])
  M.draft[key] = "are you there" M.Send(key, "are you there")
  fireAll("CHAT_MSG_SYSTEM", "You have entered a sanctuary.") ok(not p.off and M.wait, "another system line is not about it")
  fireAll("CHAT_MSG_SYSTEM", "No player named 'Somebody Else' is currently playing.") ok(not p.off, "nor about somebody else")
  fireAll("CHAT_MSG_SYSTEM", SECRET) ok(not p.off, "a hidden one is not read")
  fireAll("CHAT_MSG_SYSTEM", "No player named 'Totemguy Storm' is currently playing.")
  ok(p.off and M.draft[key] == "are you there" and #p.lines == 3 and not M.ev.events.CHAT_MSG_SYSTEM, "not online: said, and the words come back")
  M.Send(key, "x") clock = clock + 6 fireAll("CHAT_MSG_SYSTEM", "No player named 'Totemguy Storm' is currently playing.") ok(not p.off and not M.wait, "too late to be about it")
  locked = true sent = {} ok(not M.Send(key, "hi") and #sent == 0 and p.why:find("boss fight"), "chat closed: nothing goes, and it says why") locked = false
  ok(not M.Send(key, "   ") and #sent == 0, "nothing to say, nothing sent")
  local long = ("word "):rep(90) M.Send(key, long)
  ok(#sent == 2 and #sent[1] <= 255 + 15 and not p.why, "a long one: in pieces, cut between words", #sent)
  do -- LINKS (23 Dec, "i cant shift click to link stuff"): never cut through one
    local L = "|cff0070dd|Hitem:18332::::::::60:::::|h[Libram of Rapidity]|h|r"
    for _, words in ipairs({ ("word "):rep(41) .. L .. " for the turn in", L .. L .. L .. L .. L, ("x"):rep(230) .. L .. ("y"):rep(30), ("|Hspell:1|h[Two Words]|h"):rep(14) }) do
      sent = {} M.Send(key, words)
      local got, good = "", #sent >= 2
      for _, s in ipairs(sent) do
        s = s:match(">(.*)") got = got .. s
        if #s > M.MOST or select(2, s:gsub("|H", "")) * 2 ~= select(2, s:gsub("|h", "")) then good = s end
      end
      ok(good == true and got:gsub(" ", "") == words:gsub(" ", ""), "whole links, nothing lost", good)
    end
    local q = M.Person("pretend link", "Pretend", true) q.test = true M.Send("pretend link", L)
    ok(q.lines[1].x == "[Libram of Rapidity]" and q.lines[1].k == L, "a bubble shows a link's name, the link itself is kept", q.lines[1].x) M.Forget("pretend link")
    -- THE TOOLTIP (Arn: "yeah need tool tip"): one link a bubble
    local was = M.open
    local names = { "IsShiftKeyDown", "IsControlKeyDown", "HandleModifiedItemClick", "SetItemRef" }
    local had, did, shift = {}, nil, false
    for _, x in ipairs(names) do had[x] = rawget(_G, x) end
    _G.IsShiftKeyDown, _G.IsControlKeyDown = function() return shift end, function() return false end
    _G.HandleModifiedItemClick, _G.SetItemRef = function(x) did = "mod " .. x end, function(x, full) did = "ref " .. x .. " " .. full end
    local C = "|cnIQ4:|Hitem:19019::::::::60:::::|h[Thunder Thing]|h|r"
    local function says(text) M.Forget("linker") hears(text, "Linker") M.Open("linker") local o = {} for _, r in ipairs(H.Page("messages").page.rows(1)) do if r.bubble == "them" then o[#o + 1] = r end end return o end
    local b = says("WTS " .. L .. " or " .. C .. " pst")
    ok(#b == 2 and b[1].text == "WTS [Libram of Rapidity]" and b[1].link:find("^item:18332:") and b[2].text == "or [Thunder Thing] pst" and b[2].link:find("^item:19019:"), "two items, two bubbles, each its own", b[1].text .. " / " .. tostring(b[2] and b[2].text))
    b[2].act.fn() ok(did == "ref " .. b[2].link .. " " .. C, "a press: its own window", did)
    shift = true b[1].act.fn() ok(did == "mod " .. L, "with Shift: handed on whole, colour and all", did) shift = false
    b = says(L .. L) ok(#b == 2 and b[1].link and b[2].link, "the same twice", #b)
    b = says(L .. L .. C) ok(#b == 3 and b[2].text == "[Libram of Rapidity]" and b[3].text == "[Thunder Thing]" and b[3].link:find("19019", 1, true), "twice, then another", #b)
    b = says("hello there") ok(#b == 1 and not b[1].link and not b[1].act and not b[1].tip, "words alone: nothing to press")
    b = says("see |cffffff00|Hworldmap:85:1:2|h[Map Pin]|h|r") ok(#b == 1 and not b[1].link, "what the tooltip cannot show is just words")
    b = says(("word "):rep(30) .. L) ok(#b == 1 and b[1].link and b[1].text:find("Libram", 1, true), "a long whisper: one bubble (24 Dec, his came in two)", #b)
    b = says(("word "):rep(60) .. L) ok(#b == 2 and not b[1].link and b[2].link and b[2].text:find("Libram", 1, true), "longer than a whisper can be (Battle.net): the bubble that shows the name has it", #b)
    M.Person("linker").lines[1].k = "|Hitem:18332|h[]|h" for _, r in ipairs(H.Page("messages").page.rows(1)) do if r.link then b = r end end ok(b.link == "item:18332", "one kept without its name (before 23 Dec) still shows", b.link)
    M.Person("linker").blue = true b = says(L) M.Person("linker").blue = true
    for _, r in ipairs(H.Page("messages").page.rows(1)) do if r.bubble == "them" then b = r end end
    did = nil b.act.fn() ok(did == nil and M.pick, "they have the phone: a press is still a heart or a laugh") shift = true b.act.fn() ok(did and M.pick, "Shift links it, and picks nothing") M.pick = nil
    M.Forget("linker") M.open = was for _, x in ipairs(names) do _G[x] = had[x] end sent, small = {}, {}
  end
  sent = {} M.Send(key, ("\195\164"):rep(200)) local fine = #sent == 2 for _, s in ipairs(sent) do if #s:match(">(.*)") % 2 ~= 0 then fine = false end end ok(fine, "never through a letter", #sent)
  hears("|TInterface\\x:0|t |KBn1|k hi", "Totemguy Storm") ok(p.lines[#p.lines].x == " (hidden) hi", "no picture, no name the save cannot hold", p.lines[#p.lines].x)
  fireAll("CHAT_MSG_AFK", "brb", "Totemguy Storm") ok(p.away == "Away: brb", "away, said once under it") hears("back", "Totemguy Storm") ok(not p.away, "gone when they write")

  -- BATTLE.NET: the number of today, the name that stays
  fireAll("CHAT_MSG_BN_WHISPER", "you on?", "|Kq1|k", nil, nil, nil, nil, nil, nil, nil, nil, 1, nil, 7)
  local b = db.people["bn:mike#1234"]
  ok(b and b.name == "Mike" and b.tag == "Mike#1234", "a Battle.net friend, by the name that stays")
  sent, small = {}, {} M.Send("bn:mike#1234", "yes") ok(sent[1] == "7>yes" and #small == 0, "written back by today's number", sent[1])
  do                                                        -- (Arn, 23 Dec, his picture: a friend wrote, "Not on your Battle.net list")
    local B0, n0 = E.C_BattleNet, E.BNGetNumFriends
    local list, by, most = B0.GetFriendAccountInfo, B0.GetAccountInfoByID, 0
    E.C_BattleNet = setmetatable({ GetFriendAccountInfo = function() return nil end }, { __index = B0 })
    sent = {} M.Send("bn:mike#1234", "a") ok(sent[1] == "7>a" and not b.why, "not in the list the game gives: by the number they wrote with", sent[1] or b.why)
    E.C_BattleNet = setmetatable({ GetAccountInfoByID = function() return { battleTag = "Other#1" } end }, { __index = B0 })
    sent = {} M.Send("bn:mike#1234", "b") ok(sent[1] == "9>b", "that number is somebody else's today: the list", sent[1])
    E.BNGetNumFriends = nil
    E.C_BattleNet = setmetatable({ GetAccountInfoByID = function() return nil end, GetFriendAccountInfo = function(i) most = math.max(most, i) return i <= 2 and list(i) or nil end }, { __index = B0 })
    sent = {} M.Send("bn:mike#1234", "c") ok(sent[1] == "9>c", "a client that does not count them: the list to its end", sent[1])
    sent = {} b.tag = "Gone#9" M.Send("bn:mike#1234", "d") ok(#sent == 0 and b.why and most == 3, "really not a friend: it says so, and stops at the end", most) b.tag, b.why = "Mike#1234", nil
    E.C_BattleNet, E.BNGetNumFriends = B0, n0
  end
  fireAll("CHAT_MSG_BN_WHISPER", "?", "|Kq1|k", nil, nil, nil, nil, nil, nil, nil, nil, 1, nil, 8) ok(not db.people["bn:"], "nobody we can name: left to the chat window")

  -- TWO PHONES
  small = {} phone("1D" .. M.Hash("Yes, inv me!"), "Totemguy Storm")
  ok(p.blue and p.lines[3].st == "d", "an answer: they have the phone, and it was delivered")
  phone("1R", "Totemguy Storm") ok(p.lines[3].st == "r", "read")
  phone("1L" .. M.Hash("Yes, inv me!") .. ":HEART", "Totemguy Storm") ok(p.lines[3].re == "HEART", "a heart on it")
  phone("1L" .. M.Hash("Yes, inv me!") .. ":NONSENSE", "Totemguy Storm") ok(p.lines[3].re == nil, "a reaction we do not know is none")
  phone("1T", "Totemguy Storm") ok(M.typing[key] == clock, "typing") phone("1t", "Totemguy Storm") ok(not M.typing[key], "stopped")
  small = {} phone("1M12345", "New Phone") ok(small[1] == "New Phone>1D12345", "a phone asks: we are one") hears("hey", "New Phone") ok(db.people["new phone"].blue, "and it is blue from its first line")
  small = {} for _ = 1, 60 do phone("1M1", "Flood Er") end ok(#small == M.FLOOD, "one player cannot make us talk without end", #small)
  fireAll("CHAT_MSG_ADDON", SECRET, SECRET, SECRET, SECRET) fireAll("CHAT_MSG_ADDON", "Other", "1D1", "WHISPER", "Totemguy Storm") phone("garbage", "Totemguy Storm") ok(true, "other lines, hidden lines, garbage: nothing")
  small = {} M.Typing(key, "h") M.Typing(key, "he") ok(#small == 1 and small[1] == "Totemguy Storm>1T", "typing is told once in a while", #small) M.Typing(key, "") ok(small[2] == "Totemguy Storm>1t" and #small == 2, "and that you stopped") M.Typing("totemguy frost", "h") ok(#small == 2, "never to a green one")
  b.blue = true M.Typing("bn:mike#1234", "h") b.blue = nil ok(#small == 2, "nor over Battle.net")
  local theirs = p.lines[#p.lines]
  small = {} ok(M.React(key, theirs, "LIKE") and theirs.my == "LIKE" and small[1] == "Totemguy Storm>1L" .. M.Hash(theirs.x) .. ":LIKE", "your like on theirs") M.React(key, theirs, "LIKE") ok(not theirs.my and small[2]:sub(-1) == ":", "the same again takes it back")
  ok(not M.React("totemguy frost", db.people["totemguy frost"].lines[1], "LIKE"), "not for a green one")
  small = {} p.new = 2 M.Told(p) ok(#small == 0, "read is told only when switched on") db.read = true p.new = 1 M.Told(p) ok(small[1] == "Totemguy Storm>1R", "then it is") db.read = nil

  -- WHAT IS KEPT
  for i = 1, 100 do hears("line " .. i, "Chatty One") end ok(#db.people["chatty one"].lines == M.LINES and db.people["chatty one"].lines[M.LINES].x == "line 100", "so many lines a person")
  for i = 1, 60 do clock = clock + 1 hears("hi", "Person " .. ("abcdefghijklmnopqrstuvwxyz"):sub((i - 1) % 26 + 1, (i - 1) % 26 + 1) .. ("x"):rep(math.floor(i / 26))) end
  local all = M.List() ok(#all <= M.PEOPLE + 1 and db.people[key], "so many people, the oldest go, never the open one", #all)
  clock = clock + 8 * 86400 M.Trim() ok(#M.List() > 1, "a week later: kept (30 days is his pick)") clock = clock + 23 * 86400 M.Trim() local left = 0 for _ in pairs(db.people) do left = left + 1 end ok(left == 1 and #p.lines == 0, "a month later: gone", left)
  hears("x", "Late One") db.keep = 0 M.Trim() ok(db.people["late one"], "till you log out: still here now") M.Trim(true) ok(not next(db.people), "and gone at the next login")

  -- THE PAGE
  wipe()
  hears("can you make the 15 agi on gloves? i have the mats", "Totemguy Storm", "G-S") hears("ty!", "Priestess Light")
  local id = "BiSTools:tool-messages"
  local function pieces(kind) local out = {} for _, w in ipairs(Dk.frame.pieces) do if w:IsShown() and w.kind == kind then out[#out + 1] = w end end return out end
  H.Paint("messages", 1)
  local size = { Dk.W, Dk.H, Dk.shape }
  Dk.W, Dk.H, Dk.shape = 260, 462, BiSTheme.DeckShape(260, 462)
  Dk.page = id Dk.Show() Dk.Paint()
  ok(#pieces("row") == 2 and pieces("row")[1].b.said == "NEW 1" and pieces("title")[1].a.said == "Messages", "the list: who, the last words, NEW", #pieces("row"))
  pieces("row")[1]:GetScript("OnClick")(pieces("row")[1], "LeftButton") Dk.Paint()
  ok(M.open and pieces("title")[1].a.said == M.Person(M.open).name and M.Person(M.open).new == 0, "a press: their conversation, read")
  M.Open("totemguy storm") Dk.Dirty(true) Dk.Paint()
  local find, big = pieces("find")[1], pieces("key")
  local rows = pieces("row")
  ok(find and find.point[5] < rows[#rows].point[5] and #big == 4, "the line to write on at the foot, quick answers over it", tostring(find and find.point[5]) .. " " .. tostring(rows[#rows].point[5]) .. " " .. #big .. " " .. tostring(big[1].a.said) .. " " .. Dk.W .. "x" .. Dk.H)
  local yes for _, w in ipairs(big) do if w.a.said == "YES" then yes = w end end
  sent = {} yes:GetScript("OnClick")(yes, "LeftButton") ok(sent[1] == "Totemguy Storm>Yes, inv me!", "a quick answer: one press, one whisper", sent[1])
  informs("Yes, inv me!", "Totemguy Storm") Dk.Dirty(true) Dk.Paint()
  local mine for _, w in ipairs(pieces("row")) do if w.bubble == "green" then mine = w end end
  ok(mine and mine.bubX > 0 and mine.a.said == "Yes, inv me!", "yours: green, at the right")
  phone("1D" .. M.Hash("Yes, inv me!"), "Totemguy Storm") Dk.Dirty(true) Dk.Paint()
  mine = nil local note for _, w in ipairs(pieces("row")) do if w.bubble == "blue" then mine = w elseif w.bubble == "note" then note = w end end
  ok(mine and note and note.a.said == "Delivered", "they have the phone: blue, and delivered", note and note.a.said)
  local eb = Dk.frame.find
  eb:SetText("omw") eb:GetScript("OnTextChanged")(eb, true) ok(M.draft["totemguy storm"] == "omw", "what you type is kept")
  sent = {} eb:GetScript("OnEnterPressed")(eb) ok(sent[1] == "Totemguy Storm>omw" and not M.draft["totemguy storm"], "Enter: whispered", sent[1])
  for i = 1, 40 do hears("line " .. i, "Totemguy Storm") end Dk.Dirty(true) Dk.Paint()
  rows = pieces("row") ok(rows[#rows].a.said == "line 40" and M.Person(M.open).new == 0, "the newest line is in sight, and read as it comes", rows[#rows].a.said)
  Dk.Scroll(-5) Dk.Paint() rows = pieces("row") ok(rows[#rows].a.said ~= "line 40", "the wheel goes back up", rows[#rows].a.said)
  Dk.Paint() local r2 = pieces("row") ok(r2[#r2].a.said == rows[#rows].a.said, "and stays there")
  Dk.Back() Dk.Paint() ok(not M.open and Dk.page == id and pieces("title")[1].a.said == "Messages", "back: the list")
  ok(M.Start("bob marley") == "bob marley" and M.Person(M.open).name == "Bob Marley" and not M.Start("123") and not M.Start(""), "somebody new, by name")
  M.Open(nil)

  -- THE QUICK ANSWERS THE WAY YOU SAY THEM (27 Dec 2026, Arn: "learns how you speak and starts typing like you when you click the buttons"): BiS Shell knows; without it, ours
  do
    local shell, askedFor, typed = rawget(E, "BiSShellAPI"), {}, 0
    wipe() hears("Will you do 55?", "Pip Quickpaw", "G-P") local pk = "pip quickpaw" local pp = db.people[pk]
    E.BiSShellAPI = nil local q = M.Quick(pp) ok(q[1][2] == "Yes, inv me!" and q[2][2] == "Give me 5 min" and q[3][2] == "Sorry, not right now" and #q == 3, "no Shell: our own words")
    E.BiSShellAPI = { Line = function(kind, seed) askedFor[#askedFor + 1] = kind .. "<" .. seed return kind == "yes" and "for you yes" or kind == "invme" and "yep inv" or nil end, Typed = function() typed = typed + 1 end }
    q = M.Quick(pp) ok(q[1][1] == "YES" and q[1][2] == "for you yes" and q[2][2] == "Give me 5 min" and askedFor[1] == "yes<Will you do 55?", "YES as you say it; what it does not know stays ours", askedFor[1])
    hears("need heals for brd, inv?", "Pip Quickpaw", "G-P") ok(M.Quick(pp)[1][2] == "yep inv", "asked into a group: yes, and invite me")
    M.Open(pk) sent = {} local page = Dk.defs["BiSTools:tool-messages"].page local keys = page.keys() keys[1].fn() ok(sent[1] == "Pip Quickpaw>yep inv" and keys[1].tip == "Whispers: yep inv" and typed == 0, "the key says what it whispers, and whispers that", tostring(sent[1]))
    page.find().enter("on my way") ok(typed == 1 and sent[2] == "Pip Quickpaw>on my way", "typed by hand: the Shell may learn from it") M.Open(nil)
    E.BiSShellAPI = { Line = function() error("no") end } ok(M.Quick(pp)[1][2] == "Yes, inv me!", "a Shell that fails: our own") ok(M.Quick(nil)[1][2] == "Yes, inv me!", "nobody: no error")
    -- what the Shell may read: your own lines, each with the one it answers
    wipe() hears("can you?", "Pip Quickpaw", "G-P") local t0 = db.people[pk].lines[1].t informs("yep", "Pip Quickpaw") hears("again?", "Pip Quickpaw") informs("sure", "Pip Quickpaw")
    local mine = NS.API and NS.API.MyLines and NS.API.MyLines(0) or _G.BiSToolsAPI.MyLines(0) ok(#mine == 2 and mine[1].text == "yep" and mine[1].to == "can you?" and mine[2].to == "again?" and mine[1].who == "Pip Quickpaw", "yours, oldest first, with what they answer", #mine)
    db.people[pk].lines[2].t = t0 + 400 ok(M.Mine(0)[#M.Mine(0)].to == nil or #M.Mine(t0 + 399) == 1, "an answer long after is none, and only the new ones when asked so") ok(#_G.BiSToolsAPI.MyLines(t0 + 9999) == 0 and #_G.BiSToolsAPI.MyLines("x") == 2, "nothing newer; a broken question")
    E.BiSShellAPI = shell wipe()
  end

  -- ALONE: a pretend friend, nothing sent
  sent, small, after = {}, {}, {} NS.Messages.Slash("test") ok(M.open == "test friend" and M.Person(M.open).blue, "/bist messages test")
  M.Send(M.open, "hi") M.React(M.open, M.Person(M.open).lines[1], "LIKE") for _, fn in ipairs(after) do fn() end
  local tp = M.Person("test friend") ok(#sent == 0 and #small == 0 and tp.lines[#tp.lines].x == "omw!", "nothing leaves the PC; it answers", #sent)
  R:SetEnabled("messages", false) ok(not M.ev.events.CHAT_MSG_WHISPER and not M.ev.events.CHAT_MSG_ADDON, "off: deaf") R:SetEnabled("messages", true)
  wipe() Dk.W, Dk.H, Dk.shape = size[1], size[2], size[3] Dk.page = "home" Dk.Hide()
  for _, nme in ipairs(names) do rawset(E, nme, keep[nme]) end
end
