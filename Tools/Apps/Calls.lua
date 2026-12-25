-- BiSTools / Tools / Apps / Calls.lua - PHONE, the app (24 Dec 2026): who you can ring, who rang, and your other phone. The calling is Tools/Call.lua's,
-- the linking Tools/Link.lua's; the call itself stands in the black pill, whatever page is open.
local _, NS = ...
local DP, R = NS.DeckPages, NS.Registry
if not (DP and DP.App) then return end
local C, L, W, M, St, Fc = NS.Call, NS.Link, NS.Wire, NS.Messages, NS.Status, NS.Faces
local PIC = "Interface\\Icons\\INV_Letter_15"
local PEOPLE, LINKED = 1, 3
local GUESSES = 6                                            -- names under the line at most
local MOST = 60                                              -- people in the list at most (type a name for the rest)

local function plain(v) if v == nil or (issecretvalue and issecretvalue(v)) then return nil end return v end
local function ask(n, ...) local fn = type(n) == "function" and n or type(n) == "string" and rawget(_G, n) if type(fn) ~= "function" then return nil end local ok, v = pcall(fn, ...) return ok and plain(v) or nil end
local function deck() return BiSTheme and BiSTheme.Deck end
local function ago(t)
  local s = math.max(0, (ask("GetServerTime") or 0) - (t or 0))
  return s < 60 and "now" or s < 3600 and ("%d min"):format(s / 60) or s < 86400 and ("%d h"):format(s / 3600) or ("%d d"):format(s / 86400)
end
local function dial(p) return { word = "CALL", tip = C.HasVoice() and "Rings their phone; you talk in the party's voice" or "Rings their phone. Voice is off in the game's settings", fn = function() C.Dial{ name = p.name, tag = p.tag } end } end
local function head(p) return Fc.Of(W.Key(p.name), { name = p.name, guid = p.guid, tag = p.tag }) end

--- Everybody who is there and whose phone lets you through: your own other phone, who has the phone, your group, friends, guild.
function C.People(words)
  local out, seen, key, me = {}, {}, nil, W.Key(W.Me() or "")
  words = type(words) == "string" and words:lower() or ""
  local t = ask("GetTime") or 0
  if C.all and C.allFor == words and t - C.allAt < 3 then return C.all end      -- (the page looks once a second)
  local function add(p, rank, sub)
    key = W.Key(p.name)
    if key == me or seen[key] or words ~= "" and not key:find(words, 1, true) then return end
    seen[key] = true
    out[#out + 1] = { name = p.name, tag = p.tag, guid = p.guid, rank = rank, sub = sub }
  end
  local lists, db = St.Lists(), M.DB()
  for _, l in ipairs(L.List()) do if l.here then add(l, 1, "your other phone") end end
  local function blue(k) local p = db.people and db.people[k] return p and p.blue end
  for i = 1, 4 do local n = St.UnitName("party" .. i) if n and ask("UnitIsPlayer", "party" .. i) ~= false then add({ name = n, guid = ask("UnitGUID", "party" .. i) }, 2, "in your group") end end
  for k, l in pairs(lists) do
    if l.on then local name = W.Name(k) if name then add({ name = name, guid = l.guid }, blue(k) and 3 or 5, blue(k) and "has the phone" or l.place) end end
  end
  for k, p in pairs(db.people or {}) do if p.tag and W.Game(p.tag) then add({ name = p.name or k, tag = p.tag }, 4, "Battle.net") end end
  table.sort(out, function(a, b) if a.rank ~= b.rank then return a.rank < b.rank end return a.name < b.name end)
  while #out > MOST do out[#out] = nil end
  C.all, C.allFor, C.allAt = out, words, t
  return out
end

local function people()
  local out = {}
  for _, p in ipairs(C.People(C.find)) do
    out[#out + 1] = { text = p.name, sub = p.sub, pic = PIC, face = head(p), verb = "CALL", tel = true, act = dial(p) }
  end
  local name = C.find and W.Name(C.find)
  if #out == 0 then
    out[1] = name and { text = name, sub = "not in your lists", verb = "CALL", tel = true, act = dial{ name = name } }
      or { text = "None of your friends, guild or group is online.", ink = "dim" }
  end
  return out
end
local HOW = { missed = { "missed", "red" }, no = { "you said no", "dim" }, ["in"] = { "rang you", "ink2" }, out = { "you rang", "ink2" } }
local function recent()
  local out = {}
  for _, c in ipairs(C.DB().recent) do
    local h = HOW[c.how] or HOW.out
    out[#out + 1] = { text = c.name, sub = c.secs and h[1] .. ", " .. C.Clock(c.secs) or h[1], tint = c.how == "missed" and "red" or nil, right = ago(c.at), ink = "dim", verb = "CALL", tel = true, act = dial(c),
      gone = function() for i, x in ipairs(C.DB().recent) do if x == c then table.remove(C.DB().recent, i) break end end end }
  end
  if #out == 0 then out[1] = { text = "Your calls stand here, the missed ones in red.", ink = "dim" } end
  return out
end
--- Whom you may mean by what stands in the line (Arn, 24 Dec: "any autofill on this?"): who is there, then your party list and who you wrote with.
--- Nothing typed = your group and your party list only.
function C.Guess(words)
  words = type(words) == "string" and words:lower():match("^%s*(.-)%s*$") or ""
  local out, seen, lists = {}, { [W.Key(W.Me() or "")] = true }, St.Lists()
  for _, l in ipairs(L.List()) do seen[W.Key(l.name)] = true end
  local function add(name, sub, guid)
    name = W.Name(name)
    local key = name and W.Key(name)
    if not key or not name:find(" ", 1, true) or seen[key] or words ~= "" and not key:find(words, 1, true) then return end
    if lists[key] and not lists[key].on then return end      -- (their phone is not there to answer)
    seen[key] = true
    out[#out + 1] = { name = name, sub = sub, guid = guid }
  end
  for _, p in ipairs(C.People(words)) do if not p.tag and (words ~= "" or p.rank <= 2) then add(p.name, p.sub, p.guid) end end
  local P = NS.Party
  for _, n in ipairs(P and P.db and P.List(P.db) or {}) do add(type(n) == "table" and n.name or n, "on your party list") end
  if words ~= "" then for k, p in pairs(M.DB().people or {}) do if not p.tag and not p.gm and not p.test then add(p.name or k, "you wrote with them") end end end
  while #out > GUESSES do out[#out] = nil end
  return out
end
--- Enter, or LINK: the one that fits; more than one = you press the one you mean.
function C.LinkTo(words)
  words = type(words) == "string" and words:match("^%s*(.-)%s*$") or ""
  if words == "" then return false end
  local g = C.Guess(words)
  local name = #g == 1 and g[1].name or words
  for _, x in ipairs(g) do if W.Key(x.name) == words:lower() then name = x.name end end
  if name == words and #g > 1 then L.said = { words = "Press the one you mean", ink = "gold", till = (ask("GetTime") or 0) + 20 } return false end
  if not L.Ask(name) then return false end
  C.linkName = nil
  return true
end
local function sure(l) local c = C.cutting return c and c.token == l.token and (ask("GetTime") or 0) < c.till or false end      -- (a link is never cut by one stray click)
local function phones()
  local out = {}
  local words, ink = L.Said()
  if words then out[1] = { text = words, ink = ink, card = "said", flush = true } end
  for _, l in ipairs(L.List()) do
    out[#out + 1] = { text = l.name, sub = l.here and "linked, and here" or "linked, not online now", dot = l.here and "good" or nil, pic = PIC, face = Fc.Of(W.Key(l.name), { name = l.name, guid = l.guid }), card = "phones",
      verb = sure(l) and "SURE?" or "UNLINK", ink = sure(l) and "red" or nil,
      act = { word = "UNLINK", chip = true, tip = sure(l) and "Press again: unlinked, on both phones" or "On both phones. Asks first", fn = function()
        if sure(l) then C.cutting = nil L.Cut(l.token) else C.cutting = { token = l.token, till = (ask("GetTime") or 0) + 5 } end
      end } }
  end
  if #L.List() > 0 and C.Deaf() then
    out[#out + 1] = { text = "This game is silent when you", sub = "look at the other one: no ring", card = "deaf", verb = "TURN ON",
      act = { word = "TURN ON", chip = true, tip = "The game's own setting: Sound in Background", fn = function() C.Undeaf() end } }
  end
  local typed = C.linkName and C.linkName ~= ""
  local guess = (typed or #L.List() == 0) and C.Guess(C.linkName) or {}
  if #guess > 0 then
    out[#out + 1] = { head = true, text = "Is it one of these?", card = "guess" }
    for _, p in ipairs(guess) do
      out[#out + 1] = { text = p.name, sub = p.sub, pic = PIC, face = head(p), card = "guess", verb = "LINK", act = { word = "LINK", tip = "Asks their phone", fn = function() if L.Ask(p.name) then C.linkName = nil end end } }
    end
  end
  if #L.List() == 0 and not typed then
    out[#out + 1] = { text = "Play on two accounts? What needs you on one shows on both.", card = "how", flush = true }
    out[#out + 1] = { text = "1. Open this page on both phones", card = "how", flush = true, ink = "ink2" }
    out[#out + 1] = { text = "2. Here: press the other one, or type its name", card = "how", flush = true, ink = "ink2" }
    out[#out + 1] = { text = "3. Over there: ACCEPT", card = "how", flush = true, ink = "ink2" }
  end
  return out
end
--- Is the LINKED page in front of you? Then anybody may ask to link (as bluetooth does it).
function L.Page()
  local D, id = deck(), DP.AppId("calls")
  local d = D and id and D.defs[id]
  if not d then return false end
  d.tab = LINKED
  return DP.OpenApp("calls")
end
function L.Open()
  local D, id = deck(), DP.AppId("calls")
  local d = D and id and D.defs[id]
  return d and D.Showing(id) and (d.tab or 1) == LINKED or false
end

DP.App.calls = function()
  return {
    name = "Phone",
    art = "Interface\\Icons\\INV_Misc_Bell_01",
    badge = function() local n = 0 for _, c in ipairs(C.DB().recent) do if c.how == "missed" and c.at > (C.DB().seen or 0) then n = n + 1 end end return n > 0 and n or nil end,
    page = {
      tick = true,
      tour = { { text = "The green telephone rings somebody's phone. You talk in the game's party voice, your microphone is off until you press it.", note = "Friends, guild and your group can ring you." } },
      kicker = function()
        if not C.On() then return "off" end
        return C.now and "ON THE PHONE" or C.Said() or C.HasVoice() and "voice is ready" or "voice is off in the game"
      end,
      tabs = function() return { "PEOPLE", "RECENT", "LINKED" } end,
      find = function(tab)
        if tab == LINKED then
          return { low = true, max = 40, hint = "the other one's name", get = function() return C.linkName or "" end, set = function(v) C.linkName = v end, enter = function(v) C.LinkTo(v) end }
        end
        if (tab or PEOPLE) ~= PEOPLE then return nil end
        return { hint = "a name", get = function() return C.find or "" end, set = function(v) C.find = v ~= "" and v or nil end,
          enter = function(v) local hit = v ~= "" and C.People(v)[1] or nil if hit then C.Dial(hit) elseif W.Name(v) then C.Dial{ name = W.Name(v) } end C.find = nil end }
      end,
      rows = function(tab)
        if tab == LINKED then return phones() end
        if tab == 2 then C.DB().seen = ask("GetServerTime") or 0 return recent() end
        return people()
      end,
      big = function() if C.now and C.now.state ~= "in" then return { word = "HANG UP", tip = C.now.name, fn = function() C.Hang() end } end end,
      keys = function(tab)
        if tab == LINKED then return { { word = "LINK", tip = "Asks the phone whose name stands in the line", fn = function() C.LinkTo(C.linkName) end } } end
        return {}
      end,
    },
  }
end
