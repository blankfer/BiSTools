-- BiSTools / Tools / Asks.lua - THE ENGINE UNDER THE PHONE (NS.Engine, 23 Dec 2026): words -> THINGS -> what your apps can DO with them.
--
-- Arn, 23 Dec: "someone asking for an enchant will have a button to open the shop with that order in there" - "people whisper during
-- raid, can you get me some candles, in the message app I'll have a button to nav to the nearest place to get them and how many" -
-- "ideally we build it like an engine where even stuff that we never thought of will kind of organically pop up".
--
-- TWO HALVES THAT DO NOT KNOW EACH OTHER:
--   A.Reader{ key, read = fn(ctx, add) }      finds things in words: add{ kind = "item", id, name, n (how many), key }
--   A.Doer{ key, kinds = { "item" }, order, does = fn(thing, ctx) }   -> nil, or { text, sub, word, card, tip, fn(again) }
-- So a new reader feeds every doer there is, and a new app's doer gets every thing any reader finds. Nothing here names an app.
--   ctx = { raw (links and all), low (plain, small letters), name, class, from = "whisper", asks = they want something (true/false) }
--   KINDS so far: item { id, name, n } - enchant { spells } - place { name, go = a Nav thing } - invite {}. A new kind needs nothing here.
-- WHO USES IT: A.Look(ctx) -> { { key, text, sub, word, card, tip, fn }, ... }, best first. Messages today; any line of words can be next.
-- NOTHING HAPPENS BY ITSELF: a doer only offers, its fn runs in your press. Each half is called protected: a broken one is skipped.
-- LEAN: runs once for a line (the asker keeps the answer), never in a fight, no event, no timer.
local _, NS = ...
local A = { readers = {}, doers = {} }
NS.Engine = A

A.MOST = 4                   -- offers a line

local function plain(v) if v == nil or (issecretvalue and issecretvalue(v)) then return nil end return v end
local function ask(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a = pcall(fn, ...)
  if ok then return plain(a) end
end
local function call(fn, ...)
  local ok, v = pcall(fn, ...)
  if ok then return v end
  if geterrorhandler then pcall(geterrorhandler(), v) end
end
local function put(list, def)
  for i, d in ipairs(list) do if d.key == def.key then list[i] = def return true end end
  list[#list + 1] = def
  return true
end
function A.Reader(def)
  if type(def) ~= "table" or type(def.key) ~= "string" or type(def.read) ~= "function" then return nil, "key and read" end
  return put(A.readers, def)
end
function A.Doer(def)
  if type(def) ~= "table" or type(def.key) ~= "string" or type(def.does) ~= "function" or type(def.kinds) ~= "table" then return nil, "key, kinds and does" end
  put(A.doers, def)
  table.sort(A.doers, function(a, b) if (a.order or 50) ~= (b.order or 50) then return (a.order or 50) < (b.order or 50) end return a.key < b.key end)
  return true
end

--- Is one of these words in it? "|" between them, whole words, "*" at the end = any ending.
function A.Hit(low, words)
  for w in words:gmatch("[^|]+") do
    local open = w:sub(-1) == "*"
    if open then w = w:sub(1, -2) end
    local at, to = low:find("%f[%w]" .. w .. (open and "" or "%f[%W]"))
    if at then return at, to end
  end
end
local WANTS = "can you|could you|can u|could u|can i|would you|will you|please|pls|plz|need*|get me|grab*|bring|buy|pick up|got any|have any|have some|have a|any chance|spare|wtb|lf|want|looking for|do you|you got|may i"
function A.Things(ctx)
  ctx.low = ctx.low or tostring(ctx.raw or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|H.-|h", ""):gsub("|[hr]", ""):lower()
  if ctx.asks == nil then ctx.asks = (A.Hit(ctx.low, WANTS) or ctx.low:find("?", 1, true)) and true or false end
  local out, seen = {}, {}
  local function add(t)
    if type(t) ~= "table" or type(t.kind) ~= "string" then return end
    t.key = t.kind .. ":" .. tostring(t.key or t.id or t.name or "")
    if not seen[t.key] then seen[t.key] = true out[#out + 1] = t end
  end
  for _, r in ipairs(A.readers) do call(r.read, ctx, add) end
  return out
end
--- What your apps can do with these words, the best first.
function A.Look(ctx)
  local out = {}
  if ask(rawget(_G, "InCombatLockdown")) then return out end
  for _, t in ipairs(A.Things(ctx)) do
    for _, d in ipairs(A.doers) do
      for _, k in ipairs(d.kinds) do
        if k == t.kind or k == "*" then
          local o = call(d.does, t, ctx)
          if type(o) == "table" and type(o.text) == "string" and o.text ~= "" then
            local can = type(o.fn) == "function"
            out[#out + 1] = { key = d.key .. "/" .. t.key, by = d.key, order = (can and 0 or 1000) + (d.order or 50), i = #out, text = o.text, sub = type(o.sub) == "string" and o.sub or nil, tip = type(o.tip) == "string" and o.tip or nil,
              word = can and tostring(o.word or "OPEN") or nil, card = can and tostring(o.card or o.word or "OPEN") or nil, fn = can and o.fn or nil }
          end
          break
        end
      end
    end
  end
  table.sort(out, function(a, b) if a.order ~= b.order then return a.order < b.order end return a.i < b.i end)
  for i = #out, A.MOST + 1, -1 do out[i] = nil end
  return out
end

---------------------------------------------------------------------------------------------------------------------------------
-- THE READERS WE HAVE
---------------------------------------------------------------------------------------------------------------------------------
-- What a raid asks for by a short word. The number is only believed when the game's own name for it has `is` in it.
A.STOCK = {
  { "holy candle*", 17028, "candle" }, { "candle*", 17029, "candle" }, { "ankh*|onk|onks|ankt", 17030, "ankh" }, { "arcane powder*|mage powder*", 17020, "powder" }, { "flash powder*", 5140, "powder" },
  { "thornroot*", 17026, "thornroot" }, { "wild berr*", 17021, "berr" }, { "symbol* of divinity|divinity symbol*", 17033, "symbol" }, { "symbol* of kings|kings symbol*|symbol*", 21177, "symbol" },
  { "portal rune*|rune* of portal*", 17032, "rune" }, { "teleport rune*|rune* of teleport*", 17031, "rune" }, { "demonic figurine*|figurine*", 16583, "figurine" }, { "infernal stone*", 5565, "stone" },
}
function A.ItemName(id)
  local n = ask(C_Item and C_Item.GetItemNameByID, id)
  if type(n) ~= "string" or n == "" then n = NS.NavFind and NS.NavFind.Get(1, id, "name") end
  return type(n) == "string" and n ~= "" and n or nil
end
--- How many they said, by the words round the thing: "20 candles", "candles x20", "2 stacks of candles". nil = they did not say.
function A.Count(low, at, to)
  local before, behind = low:sub(1, at - 1), low:sub(to + 1)
  local s = before:match("(%d*)%s*stacks?%s+[of%s]*%a*%s*$")
  if s then return (tonumber(s) or 1) * 20 end
  local n = tonumber(before:match("(%d+)%s*x?%s*$") or before:match("(%d+)%s*x?%s+%a+%s+$") or behind:match("^%a*%s*x%s?(%d+)") or behind:match("^%a*%s+(%d+)%f[^%d]%s*[%?%.!]*$"))
  return n and n >= 1 and n <= 999 and n or nil
end
A.Reader({ key = "items", read = function(ctx, add)
  local linked
  for id, name in ctx.raw:gmatch("|Hitem:(%d+)[^|]*|h%[?([^|%]]*)") do
    linked = true
    id = tonumber(id)
    name = A.ItemName(id) or name
    local at, to = ctx.low:find(name:lower(), 1, true)
    if name ~= "" then add({ kind = "item", id = id, name = name, n = at and A.Count(ctx.low:gsub("[%[%]]", " "), at, to) }) end
  end
  if linked or not ctx.asks then return end
  local low, took = ctx.low, {}
  for _, s in ipairs(A.STOCK) do
    local at, to = A.Hit(low, s[1])
    if at and not took[s[3]] then
      local name = A.ItemName(s[2])
      if name and name:lower():find(s[3], 1, true) then took[s[3]] = true add({ kind = "item", id = s[2], name = name, n = A.Count(low, at, to) }) end
    end
  end
  -- any other item by its whole name, once Nav has read the names (two words at least: "bread" is said for other reasons)
  local Q = NS.NavFind
  if next(took) or not (Q and Q.Ready()) then return end
  local words, said = {}, {}
  for w in low:gmatch("[%w']+") do words[#words + 1] = w end
  for i = 1, #words do
    local s = words[i]
    for k = i + 1, math.min(#words, i + 5) do s = s .. " " .. words[k] said[s] = true if s:sub(-1) == "s" then said[s:sub(1, -2)] = true end end
  end
  local b, best = Q.book, nil
  for i = 1, #b.nm do if said[b.nm[i]] and b.kd[i] == 1 and (not best or #b.nm[i] > #b.nm[best]) then best = i end end
  if best then
    local at, to = low:find(b.nm[best], 1, true)
    add({ kind = "item", id = b.id[best], name = A.ItemName(b.id[best]) or b.nm[best], n = at and A.Count(low, at, to) })
  end
end })

-- Where they are, or want you: "meet me in org", "come to light's hope".
A.SHORT = { org = "orgrimmar", og = "orgrimmar", uc = "undercity", tb = "thunder bluff", sw = "stormwind", darn = "darnassus", xroads = "crossroads", crossroads = "crossroads", bb = "booty bay", gadget = "gadgetzan", lhc = "light's hope", kargath = "kargath" }
local CUE = "meet*|come*|i'm|im|we're|were|at|in|to|by|near|where*"
A.Reader({ key = "places", read = function(ctx, add)
  local low, Q = ctx.low, NS.NavFind
  if not Q or not A.Hit(low, "meet*|come|coming|i'm at|i'm in|im at|im in|we're at|we're in|we are at|we are in|i am in|i am at|waiting|over here in|get to|head to|go to|fly to") then return end
  local best
  local function try(name, make)
    local n = name:lower():gsub("^the ", "")
    local at = #n >= 4 and low:find(n, 1, true)
    if not at then local two = n:match("^(%S+ %S+) ") at = two and #two >= 8 and low:find(two, 1, true) end      -- ("light's hope" chapel)
    if not at then for s, full in pairs(A.SHORT) do if n:find(full, 1, true) == 1 and low:find("%f[%w]" .. s .. "%f[%W]") then at = low:find("%f[%w]" .. s .. "%f[%W]") break end end end
    if at and A.Hit(low:sub(1, at - 1), CUE) and (not best or #n > #best.n) then best = { n = n, name = name, hit = make } end
  end
  for i, t in ipairs(Q.Towns()) do try(t.name, { kind = "town", id = i, name = t.name }) end
  if not best then for _, z in ipairs((Q.Zones())) do try(z.name, { kind = "zone", id = z.id, name = z.name }) end end
  local go = best and Q.Thing(best.hit)
  if go then add({ kind = "place", name = best.name, go = go }) end
end })

A.Reader({ key = "invite", read = function(ctx, add)
  local low = ctx.low
  if A.Hit(low, "want inv*|want an inv*|send you|sent you|sent inv*|inviting") then return end
  if A.Hit(low, "inv|invite me|inv me|invite pls|invite please|can i join|can i come|room for") or low:match("^%s*invite%s*[%?!%.]*$") then add({ kind = "invite" }) end
end })

---------------------------------------------------------------------------------------------------------------------------------
-- TWO DOERS THAT BELONG TO NO APP PAGE (the others stand with their app: Apps/Shop.lua, Apps/Nav.lua)
---------------------------------------------------------------------------------------------------------------------------------
A.Doer({ key = "party", kinds = { "invite" }, order = 10, does = function(_, ctx)
  local P, R = NS.Party, NS.Registry
  if not (P and P.InviteNames and ctx.name) or ctx.bnet then return nil end
  return { text = "Wants an invite", word = "INVITE", tip = "Into your group", fn = function() P.InviteNames(P.db or R:DBFor(R:Get("party")), { ctx.name }, true) end }
end })
--- "20 of them, you carry 5"
function A.HowMany(t)
  local have = tonumber((ask(C_Item and C_Item.GetItemCount or rawget(_G, "GetItemCount"), t.id))) or 0
  return (t.n and "They want " .. t.n or "They did not say how many") .. (have > 0 and ", you carry " .. have or ""), have
end
