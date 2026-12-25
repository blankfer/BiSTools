-- BiSTools / Tools / Wire.lua - THE HIDDEN LINE BETWEEN TWO PHONES (NS.Wire, 24 Dec 2026).
--
-- Arn, of his two accounts: "they arent in the same guild and wont be in the same party so they will need to find a way to communicate".
-- Measured that evening, both characters in towns of their own, no group, no guild: a hidden whisper to a whole name and a Battle.net line to a
-- friend's game both arrive, both ways, within a second. This file is those two roads and nothing else; what the lines mean is Link.lua's and Call.lua's.
--   W.On(letter, fn)            fn(rest, who): who = { name = "Name Surname" or nil, key, bn = the game to answer }
--   W.Send(to, words, keep)     to = who, or { name =, tag = a Battle.net friend's }. -> true, or nil and "closed" | "offline" | "no road" | "not sent"
--                               keep = it may wait: a boss fight closes chat for addons, it goes after (W.KEEP lines at most)
-- Nobody sees any of it in chat - but the game answers a line to somebody who is not online with "No player named ...". For W.HUSH s after a line of
-- OURS that one sentence with that one name is kept out of the chat window, and is our answer: they are not there.
-- LEAN: two events, only while the `calls` tool is on. No ticker, no OnUpdate.
local _, NS = ...
local W = { on = {}, line = {}, heard = {}, lost = {} }
NS.Wire = W
W.PREFIX = "BiSPhone"
W.MOST = 250                 -- letters in a line (the game takes 255)
W.KEEP = 20
W.FLOOD, W.FLOOD_S = 30, 10  -- lines heard from one player in so many seconds; more is not listened to
W.HUSH = 5
W.AGAIN = 2                  -- s: the game said "too fast"

local function plain(v) if v == nil or (issecretvalue and issecretvalue(v)) then return nil end return v end
local function G(n) return rawget(_G, n) end
local function ask(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a, b = pcall(fn, ...)
  if ok then return plain(a), plain(b) end
end
local function now() return ask(G("GetTime")) or 0 end
local function after(s, fn) local C = G("C_Timer") if C and C.After then C.After(s, fn) return true end end
function W.Closed() local C = G("C_ChatInfo") return ask(C and C.InChatMessagingLockdown) == true end

--- A name as the game writes it: "totemguy storm" = "Totemguy Storm"; nil = no name.
function W.Name(s)
  s = type(s) == "string" and s:gsub("%-[^%-]*$", ""):match("^%s*(.-)%s*$") or ""
  if #s < 2 or #s > 40 or not s:find("^[%a\128-\255'%- ]+$") then return nil end
  return (s:lower():gsub("^%l", string.upper):gsub("( )(%l)", function(a, b) return a .. b:upper() end))
end
function W.Key(name) return (name:gsub("%-[^%-]*$", "")):lower() end
function W.Me() return NS.Status.UnitName("player") end
--- Words from another phone: nothing in them draws, colours or links.
function W.Clean(s, most)
  s = tostring(s or ""):gsub("|", ""):gsub("%c", " ")
  if most and #s > most then
    local cut = most
    while cut > 1 and (s:byte(cut + 1) or 0) >= 128 and (s:byte(cut + 1) or 0) < 192 do cut = cut - 1 end      -- (never through a letter)
    s = s:sub(1, cut)
  end
  return s
end

-- THE TWO ROADS -------------------------------------------------------------------------------------------------------------------------
--- A Battle.net friend's game of now: its number, and who they play; nil = not in the game.
function W.Game(tag)
  local B = G("C_BattleNet")
  local id = tag and B and NS.Messages.BNid(tag)
  local a = id and ask(B.GetAccountInfoByID, id)
  local g = type(a) == "table" and plain(a.gameAccountInfo)
  if type(g) ~= "table" or plain(g.isOnline) ~= true or not plain(g.playerGuid) then return nil end
  return plain(g.gameAccountID), plain(g.playerGuid)
end
--- Is this tag a Battle.net friend's? ONLY A FRIEND CAN BE WRITTEN TO. Arn's two games are two licences of ONE account (25 Dec 2026): the game
--- gives his own tag for the other character, and a line to that tag went nowhere: "linked, not online now" with both of them on.
function W.Friend(tag) return tag ~= nil and NS.Messages.BNid(tag) ~= nil end
--- The Battle.net account that plays this character now: its tag, and may it be written to? The game says the first name only, so that is what must agree.
function W.Tag(guid, name)
  local B = G("C_BattleNet")
  local a = type(guid) == "string" and guid ~= "" and B and ask(B.GetAccountInfoByGUID, guid)
  local g = type(a) == "table" and plain(a.gameAccountInfo)
  if type(g) ~= "table" then return nil end
  local who = plain(g.characterName)
  if type(who) ~= "string" or type(name) ~= "string" or who:match("^%S+"):lower() ~= (name:match("^%S+") or ""):lower() then return nil end
  local tag = plain(a.battleTag)
  return tag, W.Friend(tag)
end
--- Does the game behind this number play a character of that name? (The first name is all it says; no answer = we do not know better.)
function W.Plays(id, name)
  local B = G("C_BattleNet")
  local g = B and ask(B.GetGameAccountInfoByID, id)
  local who = type(g) == "table" and plain(g.characterName)
  if type(who) ~= "string" or who == "" then return true end
  return type(name) == "string" and who:match("^%S+"):lower() == (name:match("^%S+") or ""):lower()
end
local function result(ok, r)                                 -- true | "slow" | "offline" | nil
  if not ok then return nil end
  r = plain(r)
  if r == nil or r == true or r == 0 then return true end
  if r == 3 or r == 8 then return "slow" end
  if r == 11 then return "closed" end
  return r == 12 and "offline" or nil
end
local function road(to, words)
  local tag = W.Friend(to.tag) and to.tag or nil             -- (your own other game: by its name, like anybody)
  if to.bn or tag then
    local id = to.bn or W.Game(tag)
    local B = G("C_BattleNet")
    if id and B and B.SendGameData then return result(pcall(B.SendGameData, id, W.PREFIX, words)) end
    if not to.name then return "offline" end
    if tag and B then return "offline" end                -- (their game is not on: a whisper to an old name would only make a line in the chat)
  end
  if not to.name then return nil end
  local l = NS.Status.Lists()[W.Key(to.name)]
  if l and not l.on then return "offline" end                -- (your friends or guild list says so)
  local C = G("C_ChatInfo")
  if not (C and C.SendAddonMessage) then return nil end
  if not (l and l.on) then W.Hush(to.name) end
  return result(pcall(C.SendAddonMessage, W.PREFIX, words, "WHISPER", to.name))
end
local WHY = { offline = "offline", closed = "closed", slow = "not sent" }
local function wait(to, words)
  if #W.line >= W.KEEP then table.remove(W.line, 1) end
  W.line[#W.line + 1] = { to = to, words = words }
end
function W.Send(to, words, keep)
  if not W.live or type(to) ~= "table" or type(words) ~= "string" or #words > W.MOST then return nil, "no road" end
  if W.Closed() then if keep then wait(to, words) return true, "later" end return nil, "closed" end
  if keep and #W.line > 0 then wait(to, words) W.Flush() return true, "later" end      -- (in the order they were said)
  local r = road(to, words)
  if r == true then return true end
  if keep and (r == "slow" or r == "closed") then wait(to, words) if r == "slow" then W.Soon() end return true, "later" end
  return nil, WHY[r or ""] or "not sent"
end
function W.Soon()
  if W.due then return end
  W.due = after(W.AGAIN, function() W.due = nil W.Flush() end)
end
--- What waited. One the game will not have now stops it, in order; one whose reader is gone is dropped.
function W.Flush()
  while #W.line > 0 and not W.Closed() do
    local x = W.line[1]
    local r = road(x.to, x.words)
    if r == "slow" then return W.Soon() end
    if r == "closed" then return end
    table.remove(W.line, 1)
  end
end

-- "NO PLAYER NAMED ..." -----------------------------------------------------------------------------------------------------------------
local function named(text)
  local says = G("ERR_CHAT_PLAYER_NOT_FOUND_S")
  text = plain(text)
  if type(text) ~= "string" or type(says) ~= "string" then return nil end
  local a, b = says:match("^(.-)%%s(.*)$")
  if not a or #text <= #a + #b or text:sub(1, #a) ~= a or b ~= "" and text:sub(-#b) ~= b then return nil end
  return W.Key(text:sub(#a + 1, #text - #b))
end
--- The chat window's question for every system line while one of ours is out: true = not shown.
function W.Filter(_, _, text)
  local key = named(text)
  local t = key and W.lost[key]
  if not t or now() - t > W.HUSH then return false end
  if W.Gone then W.Gone(key) end                             -- (asked once a chat window: Gone is told the same again)
  return true
end
local function filter(on)
  local U = G("ChatFrameUtil")
  local fn = on and (U and U.AddMessageEventFilter or G("ChatFrame_AddMessageEventFilter")) or not on and (U and U.RemoveMessageEventFilter or G("ChatFrame_RemoveMessageEventFilter"))
  if fn then pcall(fn, "CHAT_MSG_SYSTEM", W.Filter) end
end
function W.Hush(name)
  W.lost[W.Key(name)] = now()
  if not W.hushed then W.hushed = true filter(true) end
  after(W.HUSH + 0.5, function()
    for k, t in pairs(W.lost) do if now() - t > W.HUSH then W.lost[k] = nil end end
    if W.hushed and not next(W.lost) then W.hushed = nil filter(false) end
  end)
end

-- HEARING -------------------------------------------------------------------------------------------------------------------------------
function W.On(letter, fn) W.on[letter] = fn end
--- One line in. Never from this very character; a hidden one is nobody's.
function W.Hear(prefix, words, from, bn)
  prefix, words, from, bn = plain(prefix), plain(words), plain(from), plain(bn)
  if prefix ~= W.PREFIX or type(words) ~= "string" then return nil end
  local letter, rest = words:match("^1(%a)(.*)$")
  if not (letter and W.on[letter]) then return nil end
  local who
  if bn then who = { bn = bn, key = "bn:" .. tostring(bn) }
  elseif type(from) == "string" and from ~= "" then
    who = { name = (from:gsub("%-[^%-]*$", "")) }
    who.key = W.Key(who.name)
    if who.key == W.Key(W.Me() or "") then return nil end
  else return nil end
  local h, t = W.heard[who.key], now()
  if not h or t - h.at > W.FLOOD_S then
    if not h then W.heard = W.Count(W.heard) < 200 and W.heard or {} end
    h = { at = t, n = 0 } W.heard[who.key] = h
  end
  h.n = h.n + 1
  if h.n > W.FLOOD then return nil, "flood" end
  local ok, e = pcall(W.on[letter], rest, who)
  if not ok then local eh = G("geterrorhandler") if eh then pcall(eh(), e) end end
  return letter
end
function W.Count(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end
W.EVENTS = { "CHAT_MSG_ADDON", "BN_CHAT_MSG_ADDON", "PLAYER_REGEN_ENABLED", "ENCOUNTER_END" }
function W.Listen(on)
  if not W.ev then
    W.ev = CreateFrame("Frame")
    W.ev:SetScript("OnEvent", function(_, event, prefix, words, channel, from)
      if event == "CHAT_MSG_ADDON" then if plain(channel) == "WHISPER" then W.Hear(prefix, words, from) end
      elseif event == "BN_CHAT_MSG_ADDON" then W.Hear(prefix, words, nil, from)
      elseif #W.line > 0 then W.Soon() end                   -- (the fight is over: what waited)
    end)
  end
  W.live = on and true or false
  if on then
    local C, B = G("C_ChatInfo"), G("C_BattleNet")
    if C and C.RegisterAddonMessagePrefix then pcall(C.RegisterAddonMessagePrefix, W.PREFIX) end
    if B and B.RegisterAddonMessagePrefix then pcall(B.RegisterAddonMessagePrefix, W.PREFIX) end
  else W.line = {} end
  for _, e in ipairs(W.EVENTS) do pcall(on and W.ev.RegisterEvent or W.ev.UnregisterEvent, W.ev, e) end
end
