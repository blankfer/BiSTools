-- BiSTools / Tools / NavHome.lua - THE WAYS HOME (NS.NavHome, 24 Dec 2026; Arn: "need ... the options to use hearthstone teleport astral
-- recall if class appropriate").
--
-- A way = one press that puts you somewhere else: your Hearthstone, a shaman's Astral Recall, a mage's Teleports, a druid's Moonglade. Only
-- what this character has and knows. Nav offers one when it saves you Hm.MIN yards or more (Hm.For): the way that is left from here against
-- the way from where it lands, its cast and the wait for its cooldown counted in. YOUR click uses it (a secure key), out of a fight, never us.
-- WHERE YOUR INN IS: the game says only its name (GetBindLocation). The place = where you stood when you bound yourself there
--   (HEARTHSTONE_BOUND), or where a Hearthstone last put you, else the flight point or city of that name (Q.Towns, Q.Zones).
-- Spell numbers read off Forever's own SpellName table (1.60.1.71619). LEAN: two events; a third (your own casts) only while nobody knows the inn.
local _, NS = ...
local Q = NS.NavFind
local Hm = { HEARTH = 6948, RECALL = 556, CAST = { [8690] = true, [556] = true }, RUNE = 17031 }
NS.NavHome = Hm
local ask = Q.ask

Hm.SLOW = 300                -- yards the cast and the loading are worth
Hm.MIN = 600                 -- yards it must save to be offered (about a minute on a horse)
Hm.MOST = 2                  -- offered at once
Hm.KEEP = 5                  -- s an answer is kept (a page asks at every paint)
Hm.LAND = 40                 -- s after the cast in which a new place is where it put you
Hm.PACE = 11.2               -- yards a second
-- spell, the map it lands on, does it eat a rune
Hm.SPELLS = { { 3567, 1454, true }, { 3563, 1458, true }, { 3566, 1456, true }, { 3561, 1453, true }, { 3562, 1455, true }, { 3565, 1457, true }, { 18960, 1450 } }

local function G(n) return rawget(_G, n) end
local function now() return ask(G("GetTime")) or 0 end
local function knows(s) return ask(G("IsPlayerSpell"), s) == true or ask(G("IsSpellKnown"), s) == true end
local function count(id) local C = G("C_Item") return tonumber((ask(C and C.GetItemCount or G("GetItemCount"), id))) or 0 end
local function spellName(s) local C = G("C_Spell") local n = ask(C and C.GetSpellName, s) return type(n) == "string" and n or nil end

---------------------------------------------------------------------------------------------------------------------------------
-- YOUR INN
---------------------------------------------------------------------------------------------------------------------------------
local function low(s) return (tostring(s):lower():gsub("^the%s+", "")) end
local function inns() local db = NS.Nav.DB() db.inns = type(db.inns) == "table" and db.inns or {} return db.inns end
--- Its name, and its place (nil = nobody knows it yet).
function Hm.Inn()
  local name = ask(G("GetBindLocation"))
  if type(name) ~= "string" or name == "" then return nil end
  local k = inns()[name]
  local p = type(k) == "table" and Q.Spot(k[1], k[2], k[3])
  if p then return name, p end
  local want = low(name)
  for _, t in ipairs(Q.Towns()) do if low(t.name) == want then return name, t.spot end end
  local _, by = Q.Zones()
  return name, by[name] and Q.Spot(by[name], 0.5, 0.5) or nil
end
--- Here is where it is (bound just now, or put down by the stone).
function Hm.Mark()
  local name = ask(G("GetBindLocation"))
  local m, x, y = Q.Here()
  if type(name) ~= "string" or name == "" or not m then return false end
  inns()[name] = { m, x, y }
  Hm.kept = nil
  Hm.Listen(true)
  return true
end

---------------------------------------------------------------------------------------------------------------------------------
-- WHAT YOU HAVE
---------------------------------------------------------------------------------------------------------------------------------
--- Seconds until it can be used again (the global cooldown is no wait).
function Hm.Left(way)
  local s, d
  if way.item then
    local C = G("C_Container")
    s, d = ask(C and C.GetItemCooldown or G("GetItemCooldown"), way.item)
  else
    local C = G("C_Spell")
    local c = ask(C and C.GetSpellCooldown, way.id)
    if type(c) == "table" then s, d = ask(function() return c.startTime, c.duration end) end
  end
  if type(s) ~= "number" or type(d) ~= "number" or s <= 0 or d <= 2 then return 0 end
  return math.max(0, s + d - now())
end
--- Every way of this character: { word (on a key), name, to (where, in words), p (the place), item | spell + id, left, no (why not) }.
function Hm.Ways()
  local out = {}
  local function add(w) w.left = Hm.Left(w) out[#out + 1] = w end
  local inn, at = Hm.Inn()
  if inn and count(Hm.HEARTH) > 0 then add{ key = "hearth", word = "HEARTH", name = "Hearthstone", item = Hm.HEARTH, to = inn, p = at } end
  if inn and knows(Hm.RECALL) then local n = spellName(Hm.RECALL) if n then add{ key = "recall", word = "RECALL", name = n, id = Hm.RECALL, spell = n, to = inn, p = at } end end
  local free, runes
  for _, s in ipairs(Hm.SPELLS) do
    local n = knows(s[1]) and spellName(s[1])
    if n then
      if s[3] and free == nil then free, runes = NS.Town and NS.Town.Free() or false, count(Hm.RUNE) end
      add{ key = "s" .. s[1], word = "TELEPORT", name = n, id = s[1], spell = n, to = Q.MapName(s[2]) or n:match(":%s*(.+)$") or n, p = Q.Spot(s[2], 0.5, 0.5), no = s[3] and not free and runes == 0 and "No Rune of Teleportation" or nil }
    end
  end
  return out
end

---------------------------------------------------------------------------------------------------------------------------------
-- IS IT QUICKER?
---------------------------------------------------------------------------------------------------------------------------------
--- How far a place is from somewhere (you, when nobody says) on the ground, in yards, zeppelins and boats counted in; nil = no way known.
function Hm.Road(p, from)
  local n, w, inst
  if from then n, w, inst = from.n, from.w, from.inst else n, w, inst = Q.Me() end
  if not n then return nil end
  if p.inst == inst then return Q.Yards(p, n, w) end
  return (Q.Over(p, Q.Landings(n, w, inst)))
end
--- The same with a flight where that is quicker.
function Hm.Far(p, from)
  local d = Hm.Road(p, from)
  local _, c = NS.NavFly.Best(p, from)
  return c and (not d or c < d) and c or d
end
--- The ways that beat riding there from here, best first: { way, saves = seconds (nil = nobody knows how far it is from here) }.
function Hm.For(p)
  if not p then return {} end
  local k = Hm.kept
  if k and k.p == p and now() - k.at < Hm.KEEP and now() >= k.at then return k.list end
  local here, list = nil, {}
  if NS.NavFly.Up() then return list end                    -- (in the air: nothing to press)
  here = Hm.Road(p)
  local fly, fc = NS.NavFly.Best(p)
  if fly and (not here or here - fc >= Hm.MIN) then
    list[1] = { way = { key = "fly", word = "FLY", name = "Flight", to = fly.b.name, left = 0, fly = fly }, cost = fc, saves = here and (here - fc) / Hm.PACE or nil }
  end
  for _, way in ipairs(Hm.Ways()) do
    local c = way.p and not way.no and Hm.Far(p, way.p)
    if c then
      c = c + Hm.SLOW + way.left * Hm.PACE
      if not here or here - c >= Hm.MIN then list[#list + 1] = { way = way, cost = c, saves = here and (here - c) / Hm.PACE or nil } end
    end
  end
  -- (what you can do now before what you would wait for. As good as each other: the shaman's own before the stone, his is back sooner)
  table.sort(list, function(a, b) if (a.way.left == 0) ~= (b.way.left == 0) then return a.way.left == 0 end if a.cost ~= b.cost then return a.cost < b.cost end return a.way.key > b.way.key end)
  -- (two that put you down at the same inn: the first will do; one you would wait for is no news once something ready beats it)
  local out, been, ready = {}, {}, false
  for _, x in ipairs(list) do
    local w = x.way
    if #out < Hm.MOST and (w.fly or not been[w.to]) and not (ready and w.left > 0) then
      if not w.fly then been[w.to] = true end
      ready = ready or w.left == 0
      out[#out + 1] = x
    end
  end
  Hm.kept = { p = p, at = now(), list = out }
  return out
end
--- How far it is by the best road there is, a way home that is ready included.
function Hm.Cost(p)
  local d = Hm.Far(p)
  for _, x in ipairs(Hm.For(p)) do if x.way.left == 0 and (not d or x.cost < d) then d = x.cost end end
  return d
end

---------------------------------------------------------------------------------------------------------------------------------
-- IN WORDS, AND AS A KEY
---------------------------------------------------------------------------------------------------------------------------------
function Hm.Time(s) s = math.max(0, s or 0) return s < 60 and "a minute" or ("%d min"):format(math.floor(s / 60 + 0.5)) end
--- "Hearthstone to Orgrimmar saves about 6 min" / "... in 12 min"
function Hm.Words(x)
  local w = x.way
  return ("%s to %s"):format(w.name:match("^(.-):") or w.name, w.to) .. (w.left > 0 and " is ready in " .. Hm.Time(w.left) or x.saves and " saves about " .. Hm.Time(x.saves) or "")
end
--- The button for it (a cast: a secure one), nil while it cannot be used.
function Hm.Act(way, word)
  if way.left > 0 or way.no then return nil end
  if way.fly then
    return { word = word or way.word, fn = function() NS.Nav.Fly(way.fly) end,
      tip = ("The arrow takes you to the flight master (%s). Fly to %s there: about %s in the air"):format(way.fly.a.name, way.to, Hm.Time(way.fly.secs)) }
  end
  return { word = word or way.word, item = way.item, spell = way.spell, peek = true, tip = way.name .. ", to " .. way.to .. ". Your click casts it" }
end

---------------------------------------------------------------------------------------------------------------------------------
-- LEARNING THE INN
---------------------------------------------------------------------------------------------------------------------------------
function Hm.OnEvent(_, ev, unit, _, spell)
  if ev == "HEARTHSTONE_BOUND" then
    Hm.kept = nil
    Hm.Mark()
  elseif ev == "UNIT_SPELLCAST_SUCCEEDED" then
    if ask(function() return unit == "player" and Hm.CAST[spell] end) then Hm.cast = now() end
  elseif Hm.cast then
    local fresh = now() - Hm.cast <= Hm.LAND
    Hm.cast = nil
    local T = G("C_Timer")
    if fresh and T and T.After then T.After(2, Hm.Mark) end
  end
end
function Hm.Listen(on)
  if not Hm.ev then
    if not on then return end
    Hm.ev = CreateFrame("Frame")
    Hm.ev:SetScript("OnEvent", Hm.OnEvent)
  end
  Hm.ev:UnregisterAllEvents()
  if not on then return end
  pcall(Hm.ev.RegisterEvent, Hm.ev, "HEARTHSTONE_BOUND")
  local name, p = Hm.Inn()
  if name and not p then
    pcall(Hm.ev.RegisterUnitEvent, Hm.ev, "UNIT_SPELLCAST_SUCCEEDED", "player")
    for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA" }) do pcall(Hm.ev.RegisterEvent, Hm.ev, e) end
  end
end
