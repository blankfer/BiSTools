-- BiSTools / Tools / Messages.lua - the `messages` tool (NS.Messages, 23 Dec 2026): EVERY WHISPER IN ONE PLACE.
--
-- Arn, 23 Dec: "let's do the message app to be a whisper catch all" - "I want to be able to whisper back from phone" - "two people with
-- the phone app show as different better messages like how Apple used to be blue chat and green chat bubbles".
--
--   a whisper (a player's, a Battle.net friend's) -> its person's conversation; the page is Tools/Apps/Messages.lua
--   GREEN = an ordinary player. BLUE = they have the phone too. The WORDS are the same normal whisper either way, so they are in both
--   chat windows and nobody misses one; between two phones a small addon line beside it says the rest:
--     1M<h> I whispered you the line <h>, are you a phone?   1D<h> it is on my phone (= I am one)   1R read
--     1S how I am and where, 1Q how are you: Tools/Status.lua
--     1T typing   1t stopped   1L<h>:<code> a reaction to the line <h> (no code = taken back)          <h> = M.Hash(words)
-- NOTHING IS SENT WITHOUT YOUR PRESS except those small lines, and those only to somebody you are whispering with. "Read" is told only
--   when you switched it on. The words stay in BiSToolsDB on this PC: 7 days (or 30, or till you log out), M.LINES a person.
-- A BOSS FIGHT HIDES THEM: while chat is locked the words and the name of a whisper are secret (SecretInChatMessagingLockdown). They are
--   counted ("2 wrote while you fought"), never touched; the chat window shows them. Nothing can be sent then either.
-- WHAT YOUR APPS CAN DO WITH A LINE (an enchant asked for -> the shop with that order; candles -> the way to the seller) is the engine's,
--   Tools/Engine.lua: its button stands under that line and on the card. This file names no other app. Other addons: API.md.
-- LEAN: whisper events, only while the tool is on. No ticker, no OnUpdate. CHAT_MSG_SYSTEM only for M.WAIT s after a press of yours.
local _, NS = ...
local R = NS.Registry
local M = { draft = {}, typing = {}, told = {}, heard = {}, missed = 0 }
NS.Messages = M

M.PREFIX = "BiSMsg"
M.PEOPLE, M.LINES = 40, 60
M.MOST = 250                 -- letters a whisper may have (the game takes 255)
M.WAIT = 5                   -- s: how long "no such player" is about what you just sent
M.TYPES, M.SHOWN = 5, 8      -- s: typing is told this often, and shown this long
M.FLOOD, M.FLOOD_S = 20, 10  -- small lines heard from one player in so many seconds; more is not listened to
M.OFFER_S, M.OFFER_L = 10800, 8   -- a line offers something for so long, and only among the last so many
M.CARD_S = 15
M.REACT = { { "HEART", "loves it" }, { "LIKE", "likes it" }, { "HAHA", "ha ha!" }, { "WOW", "wow!" } }
M.QUICK = { { "YES", "Yes, inv me!" }, { "5 MIN", "Give me 5 min" }, { "NO", "Sorry, not right now" } }

local function plain(v) if v == nil or (issecretvalue and issecretvalue(v)) then return nil end return v end
local function G(n) return rawget(_G, n) end
local function ask(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a, b = pcall(fn, ...)
  if ok then return plain(a), plain(b) end
end
local function now() return ask(G("GetTime")) or 0 end
local function wall() return tonumber((ask(G("GetServerTime")))) or 0 end
local function deck() local T = G("BiSTheme") return T and T.Deck end
local function dirty() local D = deck() if D and D.Dirty then D.Dirty() end end
local function closed() local C = G("C_ChatInfo") return ask(C and C.InChatMessagingLockdown) == true end

-- (each quick answer: its key's word, plain, and the kind it is for BiS Shell, which knows how you say it: Core/AgentVoice.lua there. Arn, 27 Dec 2026: "an engine
-- that learns how you speak and starts typing like you when you click the buttons")
M.KIND = { YES = "yes", ["5 MIN"] = "wait", NO = "refuse" }
M.GROUP = { "inv", "invite", "group", "grp", "lfm", "lf", "heal", "heals", "healer", "tank", "dps", "run", "raid", "dungeon", "join", "party", "spot" }
--- You typed the line that goes out now: BiS Shell may learn from it how you talk.
function M.Typed() local api = G("BiSShellAPI") if type(api) == "table" and type(api.Typed) == "function" then ask(api.Typed) end end
--- { { word, what goes out } }: for this person, to what they wrote last.
function M.Quick(p)
  local api, out, last = G("BiSShellAPI"), {}, ""
  for i = #(p and p.lines or {}), 1, -1 do if not p.lines[i].me then last = tostring(p.lines[i].x or "") break end end
  local t, group = " " .. last:lower():gsub("[^%w]+", " ") .. " ", false
  for _, w in ipairs(M.GROUP) do group = group or t:find(" " .. w .. " ", 1, true) ~= nil end
  for i, q in ipairs(M.QUICK) do
    local kind = M.KIND[q[1]]
    if kind == "yes" and group then kind = "invme" end
    local said = type(api) == "table" and type(api.Line) == "function" and ask(api.Line, kind, last)
    out[i] = { q[1], type(said) == "string" and said ~= "" and said or q[2] }
  end
  return out
end
--- Every whisper you sent after `since`, oldest first, with the line it answers (within five minutes).
function M.Mine(since)
  local out = {}
  for _, p in pairs(M.DB().people) do
    local before
    for _, l in ipairs(not p.test and p.lines or {}) do
      if not l.me then before = l
      elseif (l.t or 0) > since then out[#out + 1] = { text = l.x, at = l.t, who = p.name, to = before and l.t - before.t <= 300 and before.x or nil } end
    end
  end
  table.sort(out, function(a, b) return (a.at or 0) < (b.at or 0) end)
  return out
end
function M.DB()
  local tool = R:Get("messages")
  local db = tool and R:DBFor(tool) or {}
  if type(db.people) ~= "table" then db.people = {} end
  return db
end
function M.Bare(name) return type(name) == "string" and (name:gsub("%-[^%-]*$", "")) or nil end      -- (no realm: Forever refuses a whisper with one)
function M.Key(name) return M.Bare(name):lower() end
--- The words without colours, links as their names, no pictures; the game's own hidden names (|K) cannot be kept.
function M.Clean(s)
  s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn.-:", ""):gsub("|r", ""):gsub("|H.-|h(.-)|h", "%1"):gsub("|T.-|t", ""):gsub("|A.-|a", ""):gsub("|K.-|k", "(hidden)"):gsub("|n", " ")
  return (s:gsub("||", "|"))
end
--- The links in a line as they came, colour and all, one behind the other (nil = none): what a bubble's tooltip and a click need.
function M.Links(s)
  local out, at = nil, 1
  while true do
    local a, b = s:find("|H%a+:%d+[^|]*|h.-|h", at)
    if not a then return out end
    local head = s:sub(1, a - 1)
    local ink = head:match("|c%x%x%x%x%x%x%x%x$") or head:match("|cn[^:|]*:$")
    out = (out or "") .. (ink or "") .. s:sub(a, b) .. (ink and "|r" or "")
    at = b + 1
  end
end
--- A line's short name between two phones: the same words give the same four letters.
function M.Hash(s)
  local h = 5381
  for i = 1, #s do h = (h * 33 + s:byte(i)) % 1048576 end
  return ("%05x"):format(h)
end

---------------------------------------------------------------------------------------------------------------------------------
-- WHAT IS KEPT
---------------------------------------------------------------------------------------------------------------------------------
--- Days they are kept: 30 (his pick), 7, or 0 (till you log out).
function M.Days(db) local d = tonumber((db or M.DB()).keep) return d == 7 and 7 or d == 0 and 0 or 30 end
--- Everybody, the newest first: { key, p }.
function M.List(words)
  local out = {}
  for key, p in pairs(M.DB().people) do
    local fits = not words or words == "" or key:find(words:lower(), 1, true)
    if words and words ~= "" and not fits then for _, l in ipairs(p.lines) do if l.x:lower():find(words:lower(), 1, true) then fits = true break end end end
    if fits then out[#out + 1] = { key = key, p = p } end
  end
  table.sort(out, function(a, b) if (a.p.at or 0) ~= (b.p.at or 0) then return (a.p.at or 0) > (b.p.at or 0) end return a.key < b.key end)
  return out
end
--- an addon answered for you ("<Deadly Boss Mods> Bob is busy fighting"): you did not read it, and you did not answer
local function byAddon(text) return text:find("^<[%a ]+> ") ~= nil end
function M.Trim(login)
  local db = M.DB()
  local days, t = M.Days(db), wall()
  if login and days == 0 then db.people = {} return end
  for key, p in pairs(db.people) do
    if type(p) ~= "table" or type(p.lines) ~= "table" then db.people[key] = nil
    else
      if days > 0 then while p.lines[1] and t - (p.lines[1].t or 0) > days * 86400 do table.remove(p.lines, 1) end end
      while #p.lines > M.LINES do table.remove(p.lines, 1) end
      if login and (p.new or 0) > 0 then                     -- (what you answered before 2 Jan 2027 still stood as unread)
        local after = 0
        for i = #p.lines, 1, -1 do if p.lines[i].me and not byAddon(p.lines[i].x) then break end if not p.lines[i].me then after = after + 1 end end
        p.new = math.min(p.new, after)
      end
      if #p.lines == 0 and key ~= M.open then db.people[key] = nil end
    end
  end
  local list = M.List()
  for i = M.PEOPLE + 1, #list do if list[i].key ~= M.open then db.people[list[i].key] = nil end end
end
function M.Person(key, name, new)
  local all = M.DB().people
  if not all[key] and new then all[key] = { name = name, lines = {}, at = wall(), new = 0 } end
  return all[key]
end
function M.Unread()
  local n, who = 0, nil
  for _, e in ipairs(M.List()) do if (e.p.new or 0) > 0 then n = n + e.p.new who = who or e end end
  return n, who
end
--- Is this conversation in front of your eyes?
function M.Watching(key)
  local D = deck()
  return key == M.open and D and D.Showing and not D.fight and D.Showing("BiSTools:tool-messages") or false
end
local function put(key, p, text, mine, links)
  local l = { t = wall(), x = text, me = mine or nil, k = links }
  p.lines[#p.lines + 1] = l
  p.at = l.t
  M.typing[key] = nil
  if not mine then if M.Watching(key) then M.Told(p) else p.new = (p.new or 0) + 1 local shown = M.Card(key, p, l) if NS.Notices then NS.Notices.Whisper(key, p, shown) end end end
  if mine then
    p.off = nil
    -- (YOU ANSWERED, SO YOU READ IT, wherever you typed it: the game's chat, Shell's shop, the card. 2 Jan 2027: only opening it here counted, and every login brought them back.)
    if (p.new or 0) > 0 and not byAddon(text) then M.Told(p) end
  end
  M.Trim()
  dirty()
  return l
end

---------------------------------------------------------------------------------------------------------------------------------
-- WHAT THE OTHER APPS OFFER ON A LINE, AND THE CARD
---------------------------------------------------------------------------------------------------------------------------------
--- What your apps can do with one line of theirs: a list of { key, by, text, sub, word, card, tip, press }. Asked once a line, again when you open it.
function M.Offers(p, l)
  local A, D = NS.Engine, deck()
  if not A or l.me or wall() - (l.t or 0) > M.OFFER_S or (D and D.fight) then return {} end
  M.read = M.read or setmetatable({}, { __mode = "k" })
  local out = M.read[l]
  if out then return out end
  out = A.Look({ raw = l.x .. (l.k or ""), low = l.x:lower(), name = p.name, class = p.class, bnet = p.tag and true or nil, from = "whisper" })
  M.read[l] = out
  for _, o in ipairs(out) do
    o.press = o.fn and function()
      if p.test and o.by == "party" then p.why = "A pretend friend: nobody is invited" dirty() return p.why end
      local again = l.did and l.did[o.key] or false
      l.did = l.did or {}
      l.did[o.key] = true
      local fine, words = pcall(o.fn, again)
      if not fine and geterrorhandler then pcall(geterrorhandler(), words) end
      dirty()
      return fine and type(words) == "string" and words or nil
    end or nil
  end
  return out
end
--- line -> its offers, for one conversation: each app's newest line only.
function M.Offered(p)
  local out, seen = {}, {}
  for i = #p.lines, math.max(1, #p.lines - M.OFFER_L + 1), -1 do
    local l = p.lines[i]
    for _, o in ipairs(M.Offers(p, l)) do
      if seen[o.by] == nil or seen[o.by] == l then seen[o.by] = l out[l] = out[l] or {} table.insert(out[l], o) end
    end
  end
  return out
end
--- Somebody wrote and you are not looking: a card with the words and your quick answers (his pick; the game makes the sound). The list of people in
--- front of you shows it by itself (Arn: "if in the ... app come in regular in the app"): then "in the app", no card.
function M.Card(key, p, l)
  local D = deck()
  if not (D and D.Ring) or D.fight or D.RingLeft("messages") then return nil end
  if not M.open and D.Showing and D.Showing("BiSTools:tool-messages") then return "in the app" end
  local row, quick = {}, M.Quick(p)
  for _, o in ipairs(M.Offers(p, l)) do if o.press and #row == 0 then row[1] = { word = tostring(o.card or o.word), main = true, fn = o.press } end end      -- (the best one)
  row[#row + 1] = { word = "READ", main = #row == 0, fn = function() M.Open(key) NS.DeckPages.OpenApp("messages") end }
  for i = 1, #row == 1 and 3 or 2 do
    local q = quick[i]
    row[#row + 1] = { word = q[1], fn = function() local ok, why = M.Send(key, q[2]) if ok then M.Told(p) return "You: " .. q[2] end return why end }
  end
  return D.Ring({ id = "msg:" .. key, kind = "messages", kindName = "Messages", head = (p.new or 0) > 1 and p.new .. " messages" or "Message", title = p.name, need = l.x,
    note = p.blue and "has the phone" or p.tag and "Battle.net" or nil, ink = p.blue and "accent" or "good", secs = M.CARD_S, rings = 0, renew = true, row = row })
end

---------------------------------------------------------------------------------------------------------------------------------
-- TWO PHONES
---------------------------------------------------------------------------------------------------------------------------------
local function small(name, words)
  local C = G("C_ChatInfo")
  if not (C and C.SendAddonMessage) or closed() then return false end
  return (pcall(C.SendAddonMessage, M.PREFIX, words, "WHISPER", name))
end
M.Small = small
local function lineOf(p, h, mine)                            -- (the newest with those words; the words can differ by a link's colour)
  for i = #p.lines, 1, -1 do local l = p.lines[i] if (l.me or false) == mine and M.Hash(l.x) == h then return l end end
end
--- A small line from another phone.
function M.HearSmall(prefix, words, _, who)
  prefix, words, who = plain(prefix), plain(words), plain(who)
  if prefix ~= M.PREFIX or type(words) ~= "string" or type(who) ~= "string" or #words > 40 then return nil end
  local key, t = M.Key(who), now()
  local f = M.heard[key]
  if not f or t - f.at > M.FLOOD_S then f = { at = t, n = 0 } M.heard[key] = f end
  f.n = f.n + 1
  if f.n > M.FLOOD then return nil end
  local kind, rest = words:match("^1(%a)(.*)$")
  if not kind then return nil end
  if kind == "M" then small(M.Bare(who), "1D" .. rest) end   -- (heard before its whisper, sometimes: answered all the same)
  local p = M.Person(key)
  if not p then if kind == "M" then M.phones = M.phones or {} M.phones[key] = true end return kind end
  p.blue = true
  if kind == "D" then local l = lineOf(p, rest, true) if l and not l.st then l.st = "d" end
  elseif kind == "R" then for _, l in ipairs(p.lines) do if l.me and l.st == "d" then l.st = "r" end end
  elseif kind == "S" or kind == "Q" then NS.Status.Hear(kind, key, rest)
  elseif kind == "T" then M.typing[key] = t
  elseif kind == "t" then M.typing[key] = nil
  elseif kind == "L" then
    local h, code = rest:match("^(%x+):(%a*)$")
    local l = h and lineOf(p, h, true)
    if l then l.re = nil for _, r in ipairs(M.REACT) do if r[1] == code then l.re = code end end end
  end
  dirty()
  return kind
end
--- You looked: nothing is new, and - only when you switched it on - their phone hears it.
function M.Told(p)
  p.new, p.shut = 0, nil
  local D = deck()
  local id = "msg:" .. (p.tag and "bn:" .. p.tag:lower() or M.Key(p.name))
  if D and D.RingDrop then D.RingDrop(id) end
  if D and D.NotifyDone then D.NotifyDone(id, "drop") end
  if p.blue and not p.tag and M.DB().read and not p.test then small(p.name, "1R") end
end
--- You type to them.
function M.Typing(key, words)
  M.draft[key] = words ~= "" and words or nil
  local p = M.Person(key)
  if not (p and p.blue) or p.tag or p.test then return end
  if words == "" then if M.told[key] then M.told[key] = nil small(p.name, "1t") end return end
  if now() - (M.told[key] or -99) < M.TYPES then return end
  M.told[key] = now()
  small(p.name, "1T")
end
--- Your reaction to a line of theirs (the same again takes it back). Only a phone can show it.
function M.React(key, l, code)
  local p = M.Person(key)
  if not (p and p.blue and l and not l.me) then return false end
  l.my = l.my ~= code and code or nil
  if not p.test then small(p.name, "1L" .. M.Hash(l.x) .. ":" .. (l.my or "")) end
  dirty()
  return true
end

---------------------------------------------------------------------------------------------------------------------------------
-- WRITING BACK
---------------------------------------------------------------------------------------------------------------------------------
--- A Battle.net friend's number of today, by the name that stays. First the number they last wrote with, if the game still says it is
--- them (23 Dec, live: a friend wrote, and the answer said "Not on your Battle.net list"); then the list, whether or not the game counts it.
M.FRIENDS = 400                                            -- the longest list looked through
function M.BNid(tag, last)
  local B = G("C_BattleNet")
  if not B then return nil end
  local a = type(last) == "number" and ask(B.GetAccountInfoByID, last)
  if type(a) == "table" and plain(a.battleTag) == tag then return last end
  if not B.GetFriendAccountInfo then return nil end
  local n = tonumber((ask(G("BNGetNumFriends")))) or 0
  for i = 1, n > 0 and n or M.FRIENDS do
    a = ask(B.GetFriendAccountInfo, i)
    if type(a) == "table" and plain(a.battleTag) == tag then return plain(a.bnetAccountID) end
    if type(a) ~= "table" and n == 0 then return nil end
  end
end
--- Where to cut so that no link is cut through (23 Dec: shift-click puts links in the line; half a link and the game sends nothing).
local function whole(s, cut)
  local at = 1
  while true do
    local a, b = s:find("|c.-|h.-|h|r", at)
    if not a then a, b = s:find("|H.-|h.-|h", at) end
    if not a or a > cut then return cut end
    if b > cut then return a > 1 and a - 1 or b end
    at = b + 1
  end
end
--- The words in pieces the game takes, cut between words.
function M.Pieces(s)
  local out = {}
  while #s > M.MOST do
    local cut = whole(s, s:sub(1, M.MOST):match("^.*()%s") or M.MOST)
    while cut > 1 and (s:byte(cut + 1) or 0) >= 128 and (s:byte(cut + 1) or 0) < 192 do cut = cut - 1 end      -- (never through a letter)
    out[#out + 1] = s:sub(1, cut):match("^%s*(.-)%s*$")
    s = s:sub(cut + 1)
  end
  s = s:match("^%s*(.-)%s*$")
  if s ~= "" then out[#out + 1] = s end
  return out
end
--- Whisper them: only ever from your own press. The line shows when the game says it went out. nil, why = it did not go.
function M.Send(key, text)
  local p = M.Person(key)
  text = type(text) == "string" and text:match("^%s*(.-)%s*$") or ""
  if not p or text == "" then return nil, "nothing to send" end
  if p.test then
    put(key, p, M.Clean(text), true, M.Links(text)).st = "d"
    M.draft[key] = nil
    M.TestAnswer(key)
    return true
  end
  if closed() then p.why = "Chat is closed in a boss fight" dirty() return nil, p.why end
  p.why, p.off = nil, nil
  local sent = false
  if p.tag then
    local id, B = M.BNid(p.tag, p.bn), G("C_BattleNet")
    if not id then p.why = "Not on your Battle.net list" dirty() return nil, p.why end
    for _, s in ipairs(M.Pieces(text)) do
      if B.SendWhisper then sent = pcall(B.SendWhisper, id, s) else sent = pcall(G("BNSendWhisper"), id, s) end
    end
  else
    local C = G("C_ChatInfo")
    local fn = C and C.SendChatMessage or G("SendChatMessage")
    M.wait = { key = key, text = text, at = now() }
    M.System(true)
    for _, s in ipairs(M.Pieces(text)) do sent = type(fn) == "function" and pcall(fn, s, "WHISPER", nil, p.name) end
  end
  if not sent then p.why = "It did not go out" dirty() return nil, p.why end
  M.draft[key], M.told[key] = nil, nil
  dirty()
  return true
end
--- "No player named ..." right after your press: your words come back to the line.
function M.NotFound(text)
  local w = M.wait
  text = plain(text)
  if not w then return M.System(false) end
  if now() - w.at > M.WAIT then M.wait = nil return M.System(false) end
  local p, says = M.Person(w.key), G("ERR_CHAT_PLAYER_NOT_FOUND_S")
  if not (p and type(text) == "string" and type(says) == "string") then return false end
  local a, b = says:match("^(.-)%%s(.*)$")
  if not a or text:sub(1, #a) ~= a or text:sub(-#b) ~= b and b ~= "" then return false end
  if text:sub(#a + 1, #text - #b):lower() ~= p.name:lower() then return false end
  p.off = true
  M.draft[w.key] = M.draft[w.key] or w.text
  M.wait = nil
  M.System(false)
  dirty()
  return true
end

---------------------------------------------------------------------------------------------------------------------------------
-- HEARING
---------------------------------------------------------------------------------------------------------------------------------
local function classOf(guid)
  if type(guid) ~= "string" or guid == "" then return nil end
  local _, class = ask(G("GetPlayerInfoByGUID"), guid)
  return class
end
--- A whisper, in or out. Answers the person's key; nil, "hidden" in a boss fight.
function M.Hear(event, text, who, flag, guid, bn)
  local out = event:find("INFORM", 1, true) ~= nil
  text, who, flag, guid, bn = plain(text), plain(who), plain(flag), plain(guid), plain(bn)
  if type(text) ~= "string" or type(who) ~= "string" or who == "" then
    if not out then M.missed, M.missedAt = M.missed + 1, wall() if NS.Notices then NS.Notices.Hidden(M.missed) end dirty() end
    return nil, "hidden"
  end
  local key, name, tag
  if event:find("BN_WHISPER", 1, true) then
    local B = G("C_BattleNet")
    local a = type(bn) == "number" and B and ask(B.GetAccountInfoByID, bn)
    tag = type(a) == "table" and plain(a.battleTag) or nil
    if type(tag) ~= "string" or tag == "" then return nil, "nobody" end      -- (a name of the game's own, that no save can hold)
    key, name = "bn:" .. tag:lower(), tag:match("^[^#]+") or tag
  else name = M.Bare(who) key = name:lower() end
  local p = M.Person(key, name, true)
  if tag then p.bn = bn end                                -- (asked again before it is used: tomorrow it may be somebody else's)
  p.name, p.tag, p.gm = name, tag, flag == "GM" or p.gm or nil
  p.class = classOf(guid) or p.class
  if not tag and type(guid) == "string" and guid:find("^Player%-") then if p.guid ~= guid then p.guid, p.look = guid, nil end end      -- (whose head: Faces.lua)
  if M.phones and M.phones[key] then p.blue = true end
  if not out then p.away, p.off = nil, nil end
  local clean = M.Clean(text)
  put(key, p, clean, out, M.Links(text))                   -- (an exact link says more than its words)
  if out and not tag then
    if M.wait and M.wait.key == key then M.wait = nil M.System(false) end
    small(name, "1M" .. M.Hash(clean))
  end
  if not out then NS.Status.Tell(key) end                  -- (they write to me: they see how I am)
  return key
end
--- "Away" and "Busy" answer a whisper by themselves.
function M.Away(event, text, who)
  text, who = plain(text), plain(who)
  if type(text) ~= "string" or type(who) ~= "string" then return end
  local p = M.Person(M.Key(who))
  if p then p.away = (event == "CHAT_MSG_DND" and "Busy" or "Away") .. (text ~= "" and ": " .. M.Clean(text) or "") dirty() end
end
--- The page of one person; nil = the list. Answers its key.
function M.Open(key)
  M.open, M.pick, M.read, M.probe = key, nil, nil, nil
  local p = key and M.Person(key)
  if p then M.Told(p) NS.Status.Ask(key) end
  if not key then M.missed = 0 local D = deck() if D and D.NotifyDone then D.NotifyDone("msg:?", "drop") end end
  dirty()
  return key
end
--- Somebody new, by name: letters as the game writes them ("totemguy storm" = Totemguy Storm).
function M.Start(name)
  name = type(name) == "string" and name:match("^%s*(.-)%s*$") or ""
  if name == "" or name:find("[%d%p]") and not name:find("^[%a\128-\255'%- ]+$") then return nil end
  name = name:lower():gsub("^%l", string.upper):gsub("( )(%l)", function(a, b) return a .. b:upper() end)
  local key = M.Key(name)
  M.Person(key, name, true)
  return M.Open(key)
end
function M.Forget(key) M.DB().people[key] = nil M.draft[key] = nil if M.open == key then M.open = nil end dirty() end

---------------------------------------------------------------------------------------------------------------------------------
-- A PRETEND FRIEND, to see it alone: nothing is sent
---------------------------------------------------------------------------------------------------------------------------------
M.TESTER = "Test Friend"
function M.Test()
  local key = M.Key(M.TESTER)
  M.DB().people[key] = nil
  local p = M.Person(key, M.TESTER, true)
  p.test, p.blue, p.class = true, true, "SHAMAN"
  local t = wall()
  p.lines = { { t = t - 1500, x = "hey, you an enchanter?" }, { t = t - 1480, x = "Yes, what do you need?", me = true, st = "r" }, { t = t - 60, x = "can you make the 15 agi on gloves? i have the mats, i am in org by the bank" } }
  p.new = 1
  NS.Status.theirs[key] = { code = "c", place = "m1458", at = now() }
  return key, M.Card(key, p, p.lines[3])
end
function M.TestAnswer(key)
  local after = G("C_Timer") and C_Timer.After
  if not after then return end
  after(1, function() if M.Person(key) then M.typing[key] = now() dirty() end end)
  after(3, function()
    local p = M.Person(key)
    if not p then return end
    for i = #p.lines, 1, -1 do local l = p.lines[i] if l.me then l.st, l.re = "r", "LIKE" break end end
    put(key, p, "omw!")
  end)
end

---------------------------------------------------------------------------------------------------------------------------------
M.EVENTS = { "CHAT_MSG_WHISPER", "CHAT_MSG_WHISPER_INFORM", "CHAT_MSG_BN_WHISPER", "CHAT_MSG_BN_WHISPER_INFORM", "CHAT_MSG_AFK", "CHAT_MSG_DND", "CHAT_MSG_ADDON" }
function M.System(on) if M.ev then pcall(on and M.ev.RegisterEvent or M.ev.UnregisterEvent, M.ev, "CHAT_MSG_SYSTEM") end end
function M.Listen(on)
  if not M.ev then
    M.ev = CreateFrame("Frame")
    M.ev:SetScript("OnEvent", function(_, event, a, b, c, d, _, flag, _, _, _, _, _, guid, bn)
      if event == "CHAT_MSG_ADDON" then M.HearSmall(a, b, c, d)
      elseif event == "CHAT_MSG_SYSTEM" then M.NotFound(a)
      elseif event == "CHAT_MSG_AFK" or event == "CHAT_MSG_DND" then M.Away(event, a, b)
      else M.Hear(event, a, b, flag, guid, bn) end
    end)
  end
  local C = G("C_ChatInfo")
  if on and C and C.RegisterAddonMessagePrefix then pcall(C.RegisterAddonMessagePrefix, M.PREFIX) end
  for _, e in ipairs(M.EVENTS) do pcall(on and M.ev.RegisterEvent or M.ev.UnregisterEvent, M.ev, e) end
  NS.Status.Listen(on)
  if not on then M.System(false) M.open, M.wait, M.typing = nil, nil, {} end
end

function M.Slash(args)
  local word = tostring(args or ""):match("^%s*(.-)%s*$")
  local key, up
  if word:lower() == "test" then
    key, up = M.Test()
    if up and up ~= "in the app" then return end             -- (the card is up: READ is on it)
  elseif word:lower() == "faces" then M.Open(nil) M.probe = true      -- (every stand-in head: Faces.lua)
  elseif word ~= "" then key = M.Start(word) end
  if key then M.Open(key) end
  if not (NS.DeckPages and NS.DeckPages.OpenApp("messages")) then NS.Print("messages: /bist msg, a name, or test. The app itself needs the phone: /bist on deck") end
end

R:Register({
  name = "messages", short = "msg",
  desc = "every whisper in one place, on your phone: by person, and you write back from there",
  usage = "/bist msg [name | test | faces]",
  defaults = {},
  defaultOff = true,
  options = {
    { kind = "seg", label = "keep them for", ask = false, values = { "7 d", "30 d", "no" },
      help = "How long your whispers stay in the phone. They are only on this PC, in the addon's own save. no = gone when you come back.",
      get = function(db) local d = M.Days(db) return d == 7 and "7 d" or d == 0 and "no" or "30 d" end,
      set = function(db, v) db.keep = v == "7 d" and 7 or v == "no" and 0 or nil M.Trim() end },
    { kind = "toggle", label = "tell them i read it", help = "Somebody else with the phone sees \"Read\" under what they wrote once you opened it. Off: only \"Delivered\".",
      get = function(db) return db.read == true end, set = function(db, v) db.read = v and true or nil end },
    { kind = "toggle", label = "show how i am", help = "Somebody with the phone you are writing with sees it: in a fight, away, busy. Off: your phone says nothing. (The game's own friends and guild lists still do.)",
      get = function(db) return db.how ~= false end, set = function(db, v) if v then db.how = nil else db.how = false end end },
    { kind = "seg", label = "and where", values = { "known", "all", "no" }, help = "Who of them sees the zone you are in. known = your friends list, your guild and your group.",
      get = function(db) return db.where or "known" end, set = function(db, v) db.where = v ~= "known" and v or nil end },
    { kind = "toggle", label = "real faces", help = "Their head in 3D beside their name: their own when they are near you or in your group, else one of their race. Off: the round picture of their class. Never in a fight.",
      get = function(db) return db.faces ~= false end, set = function(db, v) if v then db.faces = nil else db.faces = false end end },
  },
  OnLogin = function(_, db)
    -- (ONE SETTING, 25 Dec 2026: "card when they write" was a second switch over Settings > Notifications > Whispers; an old "off" goes there)
    local D = deck()
    if db and db.quiet and D and D.SetNotifyLevel then D.SetNotifyLevel("messages", "list") db.quiet = nil end
    M.Trim(true) M.Listen(true)
  end,
  OnEnable = function() M.Listen(true) end,
  OnDisable = function() M.Listen(false) local D = deck() if D and D.RingClear and D.ringFrame then D.RingClear("messages") end end,
  OnSlash = function(_, _, args) M.Slash(args) end,
})
