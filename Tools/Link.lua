-- BiSTools / Tools / Link.lua - TWO PHONES THAT ARE ONE PERSON'S (NS.Link, 24 Dec 2026).
--
-- Arn: "i have 2 accounts that play on the same time anyway we can link phones so i get notifications on both?" His picks on
-- https://claude.ai/artifact/4vtYsjCqXzAzRSMLpudxQM: only what needs me (whispers, calls, jobs, full bags), as a card with the character's name.
--   L.Ask(name)     my phone asks theirs; a card there says ACCEPT or IGNORE. IGNORE is silent: nobody is told they were ignored.
--   L.Tell{ id, kind, title, line, number }, L.Over(id)      what crosses that is no note of the phone's list (a job that rings)
--   L.List() -> { { token, name, here }, ... }     L.Cut(token) = the link is gone, on both
-- A note stands on both; put away on one, it is gone on both. WHO wrote and how many cross, never what they wrote.
-- WHAT IS SAID (Wire.lua is the road; a line is "1" + a letter + this):
--   A guid                         link our phones?            Y token:guid      yes, and this is our word from now on
--   H token:name  /  h token:name  I am here  /  so am I       B token           I log out         U token   no link any more      P token   still here?
--   N token:id~kind~title~line~number    a note                X token:id        my note is over   Z token:id   I put yours away
--   S token:words                  another addon's line to itself over there (L.Pass / L.Hears: Shell's `ssh`; what it says is its own affair)
-- THE TOKEN is the key: made by the phone that says yes, told to the asker only, looked up on every line. A line with a token we do not have is
-- nobody's, and gets no answer. A Y counts only from the one we asked, in the last L.ASK s. Nobody can ask who is not a friend, in the guild or in
-- the group, unless the LINKED page is open in front of you (as bluetooth does it).
-- LEAN: nothing runs. Three lines at a login, then one when a note comes or goes.
local _, NS = ...
local W = NS.Wire
local L = { asked = {}, live = {}, told = {} }
NS.Link = L
L.MOST, L.ASK, L.WAITS, L.FAR = 3, 60, 5, 8                  -- links, s an ask is open, notes told at a hello, notes of one phone here
L.HELLO = { 5, 15 }                                          -- s after a login
L.KINDS = { messages = "ring", jobs = "ring", calls = "ring", bags = "card" }

local function plain(v) if v == nil or (issecretvalue and issecretvalue(v)) then return nil end return v end
local function G(n) return rawget(_G, n) end
local function ask(fn, ...) if type(fn) ~= "function" then return nil end local ok, v = pcall(fn, ...) return ok and plain(v) or nil end
local function now() return ask(G("GetTime")) or 0 end
local function after(s, fn) local C = G("C_Timer") if C and C.After then C.After(s, fn) end end
local function deck() local T = G("BiSTheme") local D = T and T.Deck return D and D.Notify and D or nil end
local function dirty() local D = deck() if D then D.Dirty(true) end end
function L.DB()
  local R = NS.Registry
  local tool = R:Get("calls")
  local db = tool and R:DBFor(tool) or {}
  db.links = type(db.links) == "table" and db.links or {}
  return db
end
local function count() return W.Count(L.DB().links) end
local function guid() return ask(G("UnitGUID"), "player") or "" end
local function to(l) return { name = l.name, tag = l.tag } end
local function say(token, letter, rest, keep)
  local l = L.DB().links[token]
  if not l then return nil end
  return W.Send(to(l), "1" .. letter .. token .. (rest and ":" .. rest or ""), keep)
end
function L.List()
  local out = {}
  for token, l in pairs(L.DB().links) do out[#out + 1] = { token = token, name = l.name, guid = l.guid, here = L.live[token] and true or false } end
  table.sort(out, function(a, b) if a.name ~= b.name then return a.name < b.name end return a.token < b.token end)
  return out
end
local function tagOf(id, name) local tag, pal = W.Tag(id, name) return pal and tag or nil end      -- (your own account's is no road: Wire.lua)
--- May this one ask me at all?
function L.Knows(name, id)
  if not name then return false end
  local l = NS.Status.Lists()[W.Key(name)]
  if l or NS.Status.Group(W.Key(name)) or W.Tag(id, name) then return true end
  return false
end

-- ASKING ---------------------------------------------------------------------------------------------------------------------------------
--- What the page says of the last ask: words, ink.
function L.Said()
  local s = L.said
  if s and s.till and now() > s.till then L.said, s = nil, nil end
  if not s then return nil end
  return s.words, s.ink
end
local function tell(words, ink, secs) L.said = { words = words, ink = ink, till = secs and now() + secs } dirty() end
function L.Ask(words)
  local name = W.Name(words)
  if not name or not name:find(" ", 1, true) then tell("Type the whole name, first and last", "warn", 20) return nil, "name" end
  if W.Key(name) == W.Key(W.Me() or "") then tell("That is you", "warn", 20) return nil, "me" end
  for _, l in ipairs(L.List()) do if W.Key(l.name) == W.Key(name) and l.here then tell("Linked already", "good", 20) return nil, "linked" end end
  if count() >= L.MOST then tell("Three phones at most. Unlink one first", "warn", 20) return nil, "full" end
  local ok, why = W.Send({ name = name }, "1A" .. guid())
  if not ok then tell(why == "offline" and name .. " is not online" or why == "closed" and "Not in a boss fight" or "It did not go out", "warn", 20) return nil, why end
  local a = { at = now(), name = name }
  L.asked = { [W.Key(name)] = a }                            -- (one at a time)
  tell("Asking " .. name .. ". Press ACCEPT over there", "gold", L.ASK + 5)
  after(L.ASK, function() if L.asked[W.Key(name)] == a then L.asked = {} tell("No answer. Is BiS>OS on over there, and Phone switched on?", "warn", 60) end end)
  return true
end
local function token()
  local t = {}
  for i = 1, 14 do t[i] = string.char(97 + math.random(0, 25)) end
  return table.concat(t)
end
local function made(tok, name, id)
  local links, key = L.DB().links, W.Key(name)
  for k, l in pairs(links) do if W.Key(l.name) == key then links[k], L.live[k], L.told[k] = nil, nil, nil end end      -- (the same two again: the new word)
  links[tok] = { name = name, tag = tagOf(id, name), guid = id, at = ask(G("GetServerTime")) or 0 }
  L.live[tok] = now()
  if NS.Call then NS.Call.linkName = nil end                -- (the line on the page is empty again)
  tell("Linked with " .. name, "good", 30)
end
--- ACCEPT, in your click.
function L.Accept(name, id)
  local links = L.DB().links
  local again
  for _, l in pairs(links) do if W.Key(l.name) == W.Key(name) then again = true end end
  if not again and count() >= L.MOST then return "Three phones at most" end
  local tok = token()
  if not W.Send({ name = name }, "1Y" .. tok .. ":" .. guid()) then return "It did not go out" end
  made(tok, name, id)
  return "Linked"
end
W.On("A", function(id, who)
  local D = deck()
  id = id:match("^Player%-[%w%-]+$")
  if not (D and who.name and id) or not (L.Open and L.Open()) and not L.Knows(who.name, id) then return end
  D.Ring{ id = "linkask", kind = "calls", kindName = "Phone", head = "LINK PHONES", title = who.name, need = "Whispers, calls, jobs, full bags", note = "Who and how many, never the words", face = NS.Faces and NS.Faces.Of(W.Key(who.name), { name = who.name, guid = id }) or nil, letter = who.name:sub(1, 1), secs = 40, renew = true,
    yes = { word = "ACCEPT", fn = function() return L.Accept(who.name, id) end }, no = { word = "IGNORE" } }
end)
W.On("Y", function(rest, who)
  local tok, id = rest:match("^(%l+):(Player%-[%w%-]+)$")
  local a = who.name and L.asked[who.key]
  if not (tok and #tok >= 10 and #tok <= 20 and a) or now() - a.at > L.ASK then return end
  L.asked = {}
  made(tok, who.name, id)
  L.Waiting(tok)
end)

-- HERE, AND GONE -------------------------------------------------------------------------------------------------------------------------
--- What the other phone told, off this one (its phone is gone, or starts over).
local function sweep(tok)
  local D = deck()
  if not D then return end
  local gone, pre = {}, "far:" .. tok .. ":"
  for _, n in ipairs((D.NotifyList())) do if tostring(n.id):sub(1, #pre) == pre then gone[#gone + 1] = n.id end end
  L.deaf = tok
  for _, id in ipairs(gone) do D.NotifyDone(id, "drop") end
  L.deaf = nil
end
function L.Hello()
  for tok in pairs(L.DB().links) do if not L.live[tok] then say(tok, "H", W.Me() or "", true) end end
end
local function here(rest, who)
  local tok, name = rest:match("^(%l+):(.*)$")
  local l = tok and L.DB().links[tok]
  if not l then return nil end
  name = who.name or W.Name(name)
  if name then                                               -- (they came with another character: its head is not known)
    if W.Key(name) ~= W.Key(l.name) then l.guid = nil end
    l.name = name
  end
  L.live[tok], L.told[tok] = now(), nil
  return tok
end
W.On("H", function(rest, who)
  local tok = here(rest, who)
  if not tok then return end
  sweep(tok)
  say(tok, "h", W.Me() or "", true)
  L.Waiting(tok) dirty()
end)
W.On("h", function(rest, who) local tok = here(rest, who) if tok then L.Waiting(tok) dirty() end end)
W.On("B", function(tok) if L.DB().links[tok] then L.live[tok], L.told[tok] = nil, nil sweep(tok) dirty() end end)
function L.Bye() for tok in pairs(L.live) do say(tok, "B") end L.live, L.told = {}, {} end
--- IS IT STILL THERE (a game that crashed says no goodbye)? Asked by the sign at the phone's top, so only while the phone is open, every L.EYE s.
L.EYE, L.OLD = 20, 300
function L.Look()
  local t = now()
  if L.eye and t - L.eye < L.EYE then return end
  L.eye = t
  if not W.live or W.Closed() or ask(G("InCombatLockdown")) then return end
  for tok, l in pairs(L.DB().links) do
    if W.Friend(l.tag) then
      local on = W.Game(l.tag) ~= nil
      if on then
        l.miss = nil
        if not L.live[tok] then say(tok, "H", W.Me() or "") end      -- (their game is on: find each other)
      elseif L.live[tok] then
        if l.miss then l.miss, L.live[tok], L.told[tok] = nil, nil, nil sweep(tok) dirty() else l.miss = true end      -- (twice: a loading screen is no goodbye)
      end
    elseif L.live[tok] and t - L.live[tok] > L.OLD then
      L.live[tok] = t
      say(tok, "P")                                          -- (nobody answers it; "No player named ..." = L.Gone)
    end
  end
end
W.On("P", function(tok) if L.DB().links[tok] then L.live[tok] = now() end end)
--- The sign's words: whose phone this one is linked with, nil = none that is there.
function L.Sign()
  if not W.live then return nil end
  L.Look()
  local names = {}
  for _, l in ipairs(L.List()) do if l.here then names[#names + 1] = l.name end end
  return #names > 0 and "Linked with " .. table.concat(names, "\n") or nil
end
local function drop(tok) L.live[tok] = nil sweep(tok) L.DB().links[tok], L.told[tok] = nil, nil dirty() end
function L.Cut(tok)
  local l = L.DB().links[tok]
  if not l then return false end
  say(tok, "U", nil, true)
  drop(tok)
  tell("Unlinked from " .. l.name, "ink2", 20)
  return true
end
W.On("U", function(tok) if L.DB().links[tok] then drop(tok) end end)
--- "No player named ...": the wire heard it.
function L.Gone(key)
  if L.asked[key] then tell(L.asked[key].name .. " is not online", "warn", 20) L.asked = {} end
  for tok, l in pairs(L.DB().links) do if not W.Friend(l.tag) and L.live[tok] and W.Key(l.name) == key then L.live[tok], L.told[tok] = nil, nil sweep(tok) dirty() end end
end

-- MY NOTES, OVER THERE -------------------------------------------------------------------------------------------------------------------
local function piece(s, most) return (W.Clean(type(s) ~= "table" and type(s) ~= "function" and plain(s) or "", most):gsub("~", "-")) end
local function one(tok, n)
  if not (L.live[tok] and L.KINDS[n.kind or ""]) then return end
  local id = piece(n.id, 40)
  local words = table.concat({ id, n.kind, piece(n.title, 60), piece(n.line, 90), piece(n.number, 16) }, "~")
  local t = L.told[tok] or {}
  L.told[tok] = t
  if t[id] == words then return end                          -- (the same words again are no news)
  if say(tok, "N", words, true) then t[id] = words end
end
--- `but` = the key of somebody whose phone need not hear it (it is they who ring).
function L.Tell(n, but)
  for tok in pairs(L.live) do
    local l = L.DB().links[tok]
    if tok ~= L.deaf and l and (not but or W.Key(l.name) ~= but) then one(tok, n) end
  end
end
function L.Over(id)
  id = piece(id, 40)
  for tok in pairs(L.live) do
    local t = L.told[tok]
    if t and t[id] then
      t[id] = nil
      if tok ~= L.deaf then say(tok, "X", id, true) end
    end
  end
end
--- After a hello: what waits here now.
function L.Waiting(tok)
  local D, n = deck(), 0
  if not D then return end
  for _, x in ipairs((D.NotifyList())) do
    if n < L.WAITS and L.KINDS[x.kind or ""] and not tostring(x.id):find("^far:") then n = n + 1 one(tok, x) end
  end
end
local function tap(what, a)
  if not W.live or not next(L.live) then return end
  if what == "note" then if not tostring(a.id):find("^far:") then L.Tell(a, tostring(a.id):match("^msg:(.+)$")) end return end      -- (never back to the one who wrote)
  local tok, id = tostring(a):match("^far:(%l+):(.*)$")
  if not tok then return L.Over(a) end
  if tok ~= L.deaf then say(tok, "Z", id, true) end          -- (put away here = put away over there)
end

-- THEIRS, HERE ---------------------------------------------------------------------------------------------------------------------------
local function first(name) return name:match("^%S+") or name end
W.On("N", function(rest)
  local D = deck()
  local tok, words = rest:match("^(%l+):(.*)$")
  local l = tok and L.DB().links[tok]
  if not (D and l) then return end
  local id, kind, title, line, number = W.Clean(words):match("^([^~]+)~(%l+)~([^~]+)~([^~]*)~([^~]*)$")
  local how = id and L.KINDS[kind]
  if not how then return end
  L.live[tok] = L.live[tok] or now()
  local far, n, old = "far:" .. tok .. ":" .. id, 0, false
  for _, x in ipairs((D.NotifyList())) do
    if x.id == far then old = true elseif tostring(x.id):find("^far:" .. tok) then n = n + 1 end
  end
  if n >= L.FAR and not old then return end
  local under = first(l.name) .. (line ~= "" and ": " .. line or "")
  local rang = how == "ring" and D.Ring{ id = "note:" .. far, kind = "far", kindName = "Your other phone", small = true, renew = true, title = title, need = under, number = number ~= "" and number or nil, letter = l.name:sub(1, 1) }
  D.Notify{ kind = "far", id = far, title = title, line = under, number = number ~= "" and number or nil, letter = l.name:sub(1, 1), quiet = rang and true or nil, again = how == "ring" or nil,
    yes = { word = "OK", fn = function() end }, once = true, alive = function() return L.live[tok] ~= nil end }
end)
W.On("X", function(rest)
  local tok, id = rest:match("^(%l+):(.+)$")
  local D = deck()
  if not (D and tok and L.DB().links[tok]) then return end
  L.deaf = tok
  D.NotifyDone("far:" .. tok .. ":" .. id, "drop")
  L.deaf = nil
end)
W.On("Z", function(rest)
  local tok, id = rest:match("^(%l+):(.+)$")
  local D, t = deck(), tok and L.told[tok]
  if not (D and t and t[id] and L.DB().links[tok]) then return end      -- (only what we told that phone)
  t[id] = nil
  L.deaf = tok
  D.NotifyDone(id, "away")
  L.deaf = nil
end)

-- ANOTHER ADDON'S OWN LINE (26 Dec 2026, Arn: "extremely badass if i can ssh into it in game, ssh from my alt") ------------------------
L.ROOM = 220                                                 -- letters of one
--- To the linked phone of that name -> true, or nil and "no link" | "offline" | "closed" | "long" | "not sent".
function L.Pass(name, words)
  if type(name) ~= "string" or type(words) ~= "string" then return nil, "no link" end
  if #words > L.ROOM then return nil, "long" end
  for tok, l in pairs(L.DB().links) do
    if W.Key(l.name) == W.Key(name) then
      if not L.live[tok] then return nil, "offline" end
      return say(tok, "S", words)
    end
  end
  return nil, "no link"
end
function L.Hears(fn) L.ear = type(fn) == "function" and fn or nil end
W.On("S", function(rest)
  local tok, words = rest:match("^(%l+):(.+)$")
  local l = tok and L.DB().links[tok]
  if not l then return end
  L.live[tok] = L.live[tok] or now()
  if L.ear then L.ear(l.name, words) end
end)

function L.Switch(on)
  local K = deck()
  if K and K.StatusMark and K.ART and K.ART.link then
    K.StatusMark("link", on and { art = K.ART.link, ink = "good", tip = L.Sign, fn = function() if L.Page then L.Page() end end } or nil)
  end
  if on and not L.tapped then
    local D = deck()
    if D and D.NoteTap then
      L.tapped = true
      D.NoteTap(tap)
      D.Kind{ key = "far", name = "Your other phone", about = "What waits on a phone linked with this one.", level = "card", dungeon = true }
    end
  end
  if not on then L.Bye() L.asked, L.said = {}, nil return end
  for _, s in ipairs(L.HELLO) do after(s, function() if W.live then L.Hello() end end) end
end
