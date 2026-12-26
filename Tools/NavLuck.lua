-- BiSTools / Tools / NavLuck.lua - WHAT GREW WHERE (NS.NavLuck, 26 Dec 2026): Nav remembers every herb and vein spot, and how often something stood there.
--
-- Arn, 26 Dec: "it keeps a record of successfull node harvest, so in the future we can say there is a possability of there being a node here 40% and
-- also when we come across a node and its empty".
--
-- And: he has no herbalism, he walks to them and sees them. So SEEN is worth as much as picked; PICKED is a count of its own.
--
-- THE NUMBER is the share of your LOOKS at a spot when it was there. Nothing else: no respawn time is known on Forever, none is made up.
-- A LOOK COUNTS BOTH WAYS OR NOT AT ALL. A visit that could only ever have said "there" would push every number up. So:
--   picked, on a trip for it         a harvest, and a look: it was there (at a spot Nav or this book knew before; finding a new one is no look)
--   picked, any other time           a harvest: the spot is known from then on. No look: passing it bare without a trip is not noticed either
--   seen, not picked (not your trade, somebody was faster, you rode on)      a look: it was there. By the client's eye (soft interact) or its nameplate, its
--                                    number in the GUID. One plant is one sight however often it comes and goes, and there is one in L.STAY s at a place
--   empty                            close to the spot (L.Reach), L.WAIT s with the client's eyes open and not a thing named, nor a plate of it up
--   NOTHING THERE pressed            your own word, from as far as you can see a plant (L.FAR); from farther off it only means "skip this one"
-- NO VERDICT: dead, in a fight, on a flight, in an instance; soft interact off, or its answer hidden; before the client ever named a node to us at all
--   (db.sights); not your trade, or your skill too low, and the client never yet named such a one to you (db.shown): perhaps it never would. The first sight
--   of one is the proof that it does, from then on its silence is worth as much as anybody's; the first L.OPEN s of a trip or after a loading screen;
--   something else named there (it names ONE thing at a time) - another plant or vein is counted as "can't tell" (r.u), and a spot with more of those than
--   looks says no number: silver shares its spots with tin.
-- ONE VISIT IS ONE LOOK: nothing counts again for L.STAY s. After it was there (you took it, or somebody will) nothing counts for L.QUIET s, neither way:
--   that is OUR patience, not a claim about when it grows back. "Empty", and then it shows after all on the same visit = it was there.
-- NOT SEEN BY US: how high you stand. A spot on the hill over your cave is "close" too. And phases: the client does not say.
--
-- HOW A HARVEST IS TOLD: the loot window names what it came from (GetLootSourceInfo: its GUID, the object's number in it). One GUID = one harvest, however
--   often you strike the vein. Should the client not say, Nav's own way on a trip (its GUID, then the bags) counts: L.Got.
-- THE BOOK: db.spots[map] = { place, ... }, for all your characters. A place = { x, y (0-1 of the map), k = { [object] = picked }, v = { [object] = seen
--   only }, n looks it was there, e looks it was not, u can't tell, a / b = n / e with the old ones fading (as of w), f first written, t last there, l last
--   look, o that one was empty, q picked and not seen since, g the shortest time from a pick to the next sight (for whoever learns from it; nothing here
--   uses it) }. Nothing about anybody else, no names. L.MOST places at most, the least known and oldest go first. db.spotsNow = the number that grows with
--   every change: who reads the book (Shell's library, API NodeSpots) compares it and need not ask again.
-- LEAN: off a trip two events of the loot window and nothing else; on one it is a guest of Nav's own look (N.Tick): the few spots around are picked out
--   once every L.MOVE yards, and the client is asked only beside one.
local _, NS = ...
local N, Q, M, R = NS.Nav, NS.NavFind, NS.NavMarks, NS.Registry
local L = { on = false, known = {}, order = {} }
NS.NavLuck = L

L.SAME = Q.SAME               -- yards: you stand some off it, and the data's spot is rounded: this close is one place
L.WAIT, L.OPEN = N.WAIT, 2    -- s of silence at a spot; s the client's eyes have to be open before their silence means a thing
L.FAR = 100                   -- yards from which your own "nothing there" is believed (how far a plant is drawn: a guess)
L.STAY, L.QUIET = N.AGAIN, 1800
L.HALF = 60 * 86400           -- s after which a look weighs half
L.MIN, L.THIN = 3, 1          -- looks before a number is said, and how much of them must be left
L.MOST = 1000                 -- places in the book
L.WIDE, L.MOVE = 150, 100     -- yards: the spots around, and how far you go before they are picked out again
L.GUIDS = 40
local OBJECT = 3

local ask = Q.ask
local floor, max, min = math.floor, math.max, math.min
local function G(k) return rawget(_G, k) end
local function wall() return tonumber((ask(G("GetServerTime")))) or ask(G("GetTime")) or 0 end
local function up(v, by) v = (v or 0) + by return v > 0 and v or nil end      -- (a nought is not written)

---------------------------------------------------------------------------------------------------------------------------------
-- THE BOOK
---------------------------------------------------------------------------------------------------------------------------------
function L.Book()
  local db = N.DB()
  if type(db.spots) ~= "table" then db.spots = {} end
  return db.spots
end
function L.Wants() return N.DB().learn ~= false end
--- The number of the last change. (Never less than the clock: a book begun anew does not come by an old number again.)
function L.Now() return N.DB().spotsNow or 0 end
local function changed() local db = N.DB() db.spotsNow = max((db.spotsNow or 0) + 1, floor(wall())) end
local function holds(r, ids) for id in pairs(r.k) do if ids[id] then return true end end return false end
local function times(r, id) return (r.k[id] or 0) + (r.v and r.v[id] or 0) end
local function sum(l) local s = 0 for _, v in pairs(l or {}) do s = s + v end return s end
local function world(rect, r) return rect.n + r.y * rect.dn, rect.w + r.x * rect.dw end
--- The place of one of these things nearest to a point of the world, L.SAME yards at most.
function L.Place(map, n, w, ids)
  local rect, best, bd = Q.Rect(map), nil, nil
  for _, r in ipairs(rect and L.Book()[map] or {}) do
    if holds(r, ids) then
      local a, b = world(rect, r)
      local d = math.sqrt((a - n) ^ 2 + (b - w) ^ 2)
      if d <= L.SAME and (not bd or d < bd) then best, bd = r, d end
    end
  end
  return best
end
local function fine(v) return floor(v * 10000 + 0.5) / 10000 end
local function on(map, n, w) local r = Q.Rect(map) return (w - r.w) / r.dw, (n - r.n) / r.dn end
local function weight(r, T1) return 0.5 ^ (max(0, T1 - (r.w or T1)) / L.HALF) end
--- How well a place is known, the old ones less.
local function worth(r, T1) return (sum(r.k) + sum(r.v) + (r.n or 0) + (r.e or 0)) * 0.5 ^ (max(0, T1 - max(r.t or 0, r.l or 0)) / L.HALF) end
--- Full: the least known go, a tenth at once (so that it is not sorted at every new one).
function L.Trim()
  local book, all, T1 = L.Book(), {}, wall()
  for map, l in pairs(book) do for _, r in ipairs(l) do all[#all + 1] = { r = r, map = map, v = worth(r, T1) } end end
  L.count = #all
  if #all < L.MOST then return end
  table.sort(all, function(a, b) return a.v > b.v end)
  local keep, stay, maps = floor(L.MOST * 0.9), {}, {}
  for i = 1, keep do stay[all[i].r] = true end
  for map in pairs(book) do maps[#maps + 1] = map end
  for _, map in ipairs(maps) do
    local out = {}
    for _, r in ipairs(book[map]) do if stay[r] then out[#out + 1] = r end end
    book[map] = #out > 0 and out or nil
  end
  L.count = keep
  changed()
end
local function new(map, n, w, id)
  if not L.count or L.count >= L.MOST then L.Trim() end      -- (before the new one is in: it is the least known of all)
  L.count = L.count + 1
  local book, x, y = L.Book(), on(map, n, w)
  local r = { x = fine(x), y = fine(y), k = { [id] = 0 }, f = wall() }
  book[map] = book[map] or {}
  table.insert(book[map], r)
  return r
end
--- One look at a place: "there" | "bare" | "other" (something else stood there: can't tell). Answers whether it counted.
function L.Look(r, how, T1)
  local since = r.l and T1 - r.l or nil
  if how == "there" and r.o and since and since < L.STAY then      -- (the "empty" of this visit was wrong, or too early)
    r.e, r.b, r.o = up(r.e, -1), up(r.b, -1), nil
  elseif since and since < L.STAY or r.t and T1 - r.t < L.QUIET then return false end
  r.l, r.o = T1, how == "bare" and 1 or nil
  changed()
  if how == "other" then r.u = up(r.u, 1) return true end
  local f = weight(r, T1)
  local a, b = (r.a or 0) * f, (r.b or 0) * f
  if how == "there" then r.n, a = up(r.n, 1), a + 1 else r.e, b = up(r.e, 1), b + 1 end
  r.a, r.b, r.w = a > 0 and floor(a * 100 + 0.5) / 100 or nil, b > 0 and floor(b * 100 + 0.5) / 100 or nil, T1
  return true
end
--- It stands there, this very one.
local function stood(r, id, T1)
  r.k[id] = r.k[id] or 0
  if r.q then r.g, r.q = min(r.g or 1e9, T1 - r.q), nil end
  r.t = T1
  changed()
end
--- A GUID we know (the last L.GUIDS of them): the same one is never counted twice.
local function remember(g, r, how, counted)
  if not L.known[g] then
    L.order[#L.order + 1] = g
    if #L.order > L.GUIDS then L.known[table.remove(L.order, 1)] = nil end
  end
  L.known[g] = { r = r, how = how, counted = counted }
end

---------------------------------------------------------------------------------------------------------------------------------
-- THE CHANCE
---------------------------------------------------------------------------------------------------------------------------------
--- How likely one of these things stands at this spot: 0-1 (nil = too few looks to say), the looks it stands on, the harvests, the sights without one.
--- One look that never happened is added on either side: three of three is 80%, never 100. A place that had other things too (veins share theirs) counts for
--- as much of it as was these.
function L.Chance(p, ids)
  local rect, T1 = Q.Rect(p.m), wall()
  local a, b, looks, picks, seen, other = 0, 0, 0, 0, 0, 0
  for _, r in ipairs(rect and L.Book()[p.m] or {}) do
    if holds(r, ids) then
      local n, w = world(rect, r)
      if Q.Yards(p, n, w) <= L.SAME then
        local all, ours = 0, 0
        for id, k in pairs(r.k) do
          all = all + times(r, id)
          if ids[id] then ours, picks, seen = ours + times(r, id), picks + k, seen + times(r, id) - k end
        end
        local part, f = all > 0 and ours / all or 0, weight(r, T1)
        a, b = a + (r.a or 0) * f * part, b + ((r.b or 0) + (r.a or 0) * (1 - part)) * f
        looks, other = looks + (r.n or 0) + (r.e or 0), other + (r.u or 0)
      end
    end
  end
  if looks < L.MIN or a + b < L.THIN or other > looks then return nil, looks, picks, seen end
  return (a + 1) / (a + b + 2), looks, picks, seen
end
--- As it is said: in fives, and never nought or a hundred.
function L.Percent(v) return max(5, min(95, floor(v * 20 + 0.5) * 5)) end
--- The line under the arrow on the way to a spot: "Dreamfoil 40%, 5 looks"; nil = nothing to add to its name.
function L.Words(t)
  local p = L.on and t and t.kind == "node" and t.goal
  if not p or t.body or t.at and t.at.dock then return nil end
  local kind = t
  if t.thing.parts then
    kind = p.of and #p.of == 1 and t.thing.by[p.of[1]]       -- (two things at one stop: whose number would it be?)
    if not kind then return nil end
  end
  local s, name, turn = L.said, N.Title(), L.Now()
  if not (s and s.p == p and s.turn == turn and s.name == name) then
    local v, looks, picks, seen = L.Chance(p, kind.ids)
    local n = picks > 0 and picks or seen
    s = { p = p, turn = turn, name = name }
    if v then s.words = ("%s %d%%, %d looks"):format(name, L.Percent(v), looks)
    elseif n > 0 then s.words = name .. (picks > 0 and ", picked here " or ", seen here ") .. (n == 1 and "once" or n == 2 and "twice" or n .. " times") end
    L.said = s
  end
  return s.words
end

---------------------------------------------------------------------------------------------------------------------------------
-- ON A TRIP
---------------------------------------------------------------------------------------------------------------------------------
--- What of the trip a spot is of: { { ids, item }, ... }.
local function kinds(t, p)
  if not t.thing.parts then return { t } end
  local out = {}
  for _, k in ipairs(p.of or {}) do out[#out + 1] = t.thing.by[k] end
  return out
end
--- Which of a thing's numbers stands for a spot: the data's own, else the lowest.
local function number(kind, p)
  if p.id and kind.ids[p.id] then return p.id end
  local low
  for o in pairs(kind.ids) do if not low or o < low then low = o end end
  return low
end
--- Whose trade a thing is: "herb" | "ore" | nil.
local function trade(kind) for o in pairs(kind.ids) do local x = M.Trade(o, kind.item) if x then return x end end end
--- Is your skill enough for it? No trade of yours, or not told = no. What needs none (a chest) = yes.
--- `id` = which one it is; nil = not known: the hardest of them.
local function able(kind, id, skills)
  local line, need = trade(kind), id and M.Need(id)
  if not line then return true end
  if not need then for o in pairs(kind.ids) do if M.Need(o) then need = max(need or 0, M.Need(o)) end end end
  if not need then for _, x in ipairs(Q.TRADES[line]) do if x[1] == kind.item then need = x[2] end end end
  if skills[line] == nil then skills[line] = Q.Skill(Q.TRADES[line].line) or false end
  return skills[line] and skills[line] >= (need or 1) or false
end
--- Or it was once named to somebody who could not pick it: then it is to all.
local function shown(line) local l = N.DB().shown return line and type(l) == "table" and l[line] and true or false end
--- The spots around: Nav's of this trip, and the ones only this book knows.
local function around(t, n, w, inst)
  local k = L.near
  if k and k.thing == t.thing and k.inst == inst and (k.n - n) ^ 2 + (k.w - w) ^ 2 < L.MOVE ^ 2 then return k end
  if k and k.inst ~= inst then L.open = nil end              -- (a loading screen: the client looks round anew)
  k = { thing = t.thing, inst = inst, n = n, w = w }
  local skills = {}
  local function add(p, kind) k[#k + 1] = { p = p, kind = kind, ids = kind.ids, trade = trade(kind), can = able(kind, p.id and kind.ids[p.id] and p.id, skills) } end
  local function close(a, b) return math.abs(a - n) <= L.WIDE and math.abs(b - w) <= L.WIDE end
  for _, p in ipairs(t.thing.spots or t.from or {}) do
    if p.inst == inst and close(p.n, p.w) then for _, kind in ipairs(kinds(t, p)) do add(p, kind) end end
  end
  local theirs = #k
  for map, l in pairs(L.Book()) do
    local rect = Q.Rect(map)
    for _, r in ipairs(rect and rect.inst == inst and l or {}) do
      local a, b = world(rect, r)
      if close(a, b) then
        for _, kind in ipairs(t.thing.parts or { t }) do
          local there = not holds(r, kind.ids)
          for i = 1, theirs do there = there or k[i].ids == kind.ids and Q.Yards(k[i].p, a, b) <= L.SAME end
          if not there then add(Q.Spot(map, r.x, r.y), kind) end
        end
      end
    end
  end
  L.near = k
  return k
end
--- How close to a spot the client's silence is worth something, in yards; nil = its eyes are shut, or it has never yet named a node to us.
function L.Reach()
  local C, seen = G("C_CVar"), N.DB().sights
  local get = C and C.GetCVar or G("GetCVar")
  if tostring(ask(get, "SoftTargetInteract")) ~= "3" or type(seen) ~= "table" or #seen == 0 then return nil end
  return min(N.LOOK, (tonumber((ask(get, "SoftTargetInteractRange"))) or 10) - 2)      -- (the data's spot is some yards off the plant)
end
--- Dead, up in the air or in an instance: no eyes at all, not even yours.
local function away() return ask(G("UnitIsDeadOrGhost"), "player") ~= false or ask(G("UnitOnTaxi"), "player") == true or ask(G("IsInInstance")) and true or false end
--- What the client would use now: "none" | "hidden" | "thing", and the number of an object.
local function soft()
  local fn = G("UnitGUID")
  if type(fn) ~= "function" then return "hidden" end
  local ok, g = pcall(fn, "softinteract")
  if not ok or issecretvalue and issecretvalue(g) then return "hidden" end
  if g == nil then return "none" end
  return "thing", M.Id(g)
end

--- One that was seen is out of sight, or the trip is over: not picked, but it was there.
function L.Settle()
  local s = L.sight
  L.sight = nil
  local p = s and (s.p or s.here)
  if not p then return end                                   -- (nobody knew the place and you never stood at it: where it was is not known)
  local T1, r = wall(), L.Place(p.m, p.n, p.w, s.kind.ids)
  local before = r or s.p                                    -- (a new find is no look: L.Pick)
  r = r or new(p.m, p.n, p.w, s.id)
  local counted = before and L.Look(r, "there", T1) or false
  local fresh = not r.t or T1 - r.t >= L.STAY
  stood(r, s.id, T1)
  if fresh then
    r.v = r.v or {}
    r.v[s.id] = (r.v[s.id] or 0) + 1
  end
  remember(s.g, r, fresh and "seen" or "again", counted)
end
--- What of the trip stands in sight now: Nav's own word (the client's eye), else a nameplate the reticle hangs on. The one we have goes first.
local function standing(t)
  local g, s = t.seen, L.sight
  if g then return g end
  for _, m in pairs(M.near) do if m.guid and t.ids[m.id] and (not g or s and s.g == m.guid) then g = m.guid end end
  return g
end
--- One in sight: the spot of its kind you came nearest to while it was (N.SIGHT yards at most); where nobody knows one: where you stood with it in reach.
local function sight(t, g, near, n, w)
  local s = L.sight
  if not s then
    local id = M.Id(g)
    for _, kind in ipairs(id and (t.thing.parts or { t }) or {}) do
      if kind.ids[id] and not s then
        s = { g = g, id = id, kind = kind }
        local line = trade(kind)
        if line and not shown(line) and not able(kind, id, {}) then
          local db = N.DB()
          db.shown = type(db.shown) == "table" and db.shown or {}
          db.shown[line] = 1
        end
      end
    end
    L.sight = s
    if not s then return end
  end
  for i = 1, #near do
    local c = near[i]
    local d = c.ids == s.kind.ids and Q.Yards(c.p, n, w)
    if d and d <= N.SIGHT and (not s.d or d < s.d) then s.p, s.d = c.p, d end
  end
  if not s.p and not s.here and ask(G("UnitIsInInteractRange"), "softinteract") == true then s.here = Q.Spot(Q.Here()) end
end
--- With each look of Nav's on a trip to a node.
function L.Walk(t, T0)
  if not L.on then return end
  local n, w, inst = Q.Me()
  local g = standing(t)
  if L.sight and L.sight.g ~= g then L.Settle() end
  local old = L.stands                                       -- (one we know, and it stood there until now: the quiet time begins when you lose it)
  if old and old ~= g and L.known[old] then L.known[old].r.t = wall() end
  L.stands = g and L.known[g] and g or nil
  if not n then return end
  local near = around(t, n, w, inst)
  if g and not L.known[g] then sight(t, g, near, n, w) end
  if not L.eyesAt or math.abs(T0 - L.eyesAt) >= 1 then       -- (once a second is enough: the setting is Nav's)
    L.eyesAt, L.eyes = T0, L.Reach()
    if not L.eyes then L.open = nil end
  end
  if not L.eyes then return end
  L.open = L.open or T0
  if T0 - L.open < L.OPEN then return end
  local what, id
  for i = 1, #near do
    local c = near[i]
    local d = Q.Yards(c.p, n, w)
    if d > L.eyes then
      c.how = nil
      if d > 2 * N.LOOK then c.done = nil end
    elseif not c.done and (c.can or shown(c.trade)) then
      if not what then
        what, id = soft()
        if g or away() or ask(G("InCombatLockdown")) then what, id = "hidden", nil end
      end
      local how = what == "none" and "bare" or id and not c.ids[id] and M.Trade(id) and "other" or nil
      if how ~= c.how then c.how, c.since = how, T0 end
      if how and T0 - c.since >= L.WAIT - 0.001 then
        c.done = true
        local r = L.Place(c.p.m, c.p.n, c.p.w, c.ids) or how == "bare" and new(c.p.m, c.p.n, c.p.w, number(c.kind, c.p))
        if r then L.Look(r, how, wall()) end
      end
    end
  end
end
--- NOTHING THERE, pressed: your own eyes. (Also in a fight: that is what the key is for.)
function L.Word(t)
  local p = t.goal
  local d = L.on and p and not t.seen and Q.Far(p)
  if not d or d > L.FAR or away() then return end
  for _, kind in ipairs(kinds(t, p)) do
    local r = L.Place(p.m, p.n, p.w, kind.ids) or not p.wild and new(p.m, p.n, p.w, number(kind, p))
    if r then L.Look(r, "bare", wall()) end
  end
end
--- The trip is over, or you log out.
function L.Over() L.Settle() L.near, L.open, L.eyesAt, L.eyes, L.stands = nil, nil, nil, nil, nil end

---------------------------------------------------------------------------------------------------------------------------------
-- A HARVEST
---------------------------------------------------------------------------------------------------------------------------------
--- This very one is yours; you stand at it.
function L.Pick(g, id)
  local was = L.known[g]
  if was and was.how == "picked" then return false end
  local n, w, inst = Q.Me()
  local map = n and Q.Zone()
  local rect = map and Q.Rect(map)
  if not rect or rect.inst ~= inst or ask(G("IsInInstance")) then return false end
  local T1, t = wall(), N.trip
  if L.sight and L.sight.g == g then L.sight = nil end
  if was then                                                -- (lost from sight for a moment, written down as seen: now it is a harvest)
    local r = was.r
    if was.how == "seen" and r.v then r.v[id] = up(r.v[id], -1) if not next(r.v) then r.v = nil end end
    if was.counted then r.n, r.a, r.l, r.t = up(r.n, -1), up(r.a, -1), nil, nil end      -- (counted anew below, where you really stand)
  end
  local kind, spot, bd                                       -- what of the trip it is, and which of its spots
  if t and t.kind == "node" then
    for _, x in ipairs(t.thing.parts or { t }) do if x.ids[id] then kind = kind or x end end
    for _, c in ipairs(kind and around(t, n, w, inst) or {}) do
      local d = c.ids == kind.ids and Q.Yards(c.p, n, w)
      if d and d <= L.SAME and (not bd or d < bd) then spot, bd = c.p, d end
    end
  end
  map = spot and spot.m or map
  local r = L.Place(map, n, w, kind and kind.ids or { [id] = true })
  local before = r or spot                                   -- (known before you came: had it been bare, that would have been written down too)
  if r then
    local x, y = on(map, n, w)
    local by = 1 / min(sum(r.k) + 2, 10)                     -- (you never stand on it, but round it: the middle of all the times)
    r.x, r.y = fine(r.x + (x - r.x) * by), fine(r.y + (y - r.y) * by)
  else r = new(map, n, w, id) end
  local counted = kind and before and (able(kind, id, {}) or shown(trade(kind))) and L.Look(r, "there", T1) or false
  stood(r, id, T1)
  r.k[id], r.q = r.k[id] + 1, T1
  remember(g, r, "picked", counted)
  return true
end
--- The loot window: a plant's or a vein's?
function L.Loot()
  if not L.on or ask(G("IsFishingLoot")) == true then return end
  local from, t = G("GetLootSourceInfo"), N.trip
  for i = 1, min(tonumber((ask(G("GetNumLootItems")))) or 0, 20) do
    local g = ask(from, i)                                   -- (what lies in one slot of a plant came from that plant alone)
    local id = M.Id(g)
    if id and not (L.known[g] and L.known[g].how == "picked") then
      local link = ask(G("GetLootSlotLink"), i)
      local item = type(link) == "string" and tonumber((link:match("item:(%d+)"))) or nil
      if M.Trade(id, item) or t and t.kind == "node" and t.ids[id] then
        L.told = ask(G("GetTime"))
        L.Pick(g, id)
      end
    end
  end
end
--- Nav saw it come into the bags. (The loot window has said so already, as a rule; what it said is worth more than what was under the eye.)
function L.Got(g)
  local id = L.on and M.Id(g)
  local T0 = ask(G("GetTime"))
  if not id or L.told and T0 and math.abs(T0 - L.told) < 10 then return end
  L.Pick(g, id)
end

---------------------------------------------------------------------------------------------------------------------------------
-- EARS, SWITCH, AND WHAT IS HANDED OUT
---------------------------------------------------------------------------------------------------------------------------------
L.EVENTS = { "LOOT_READY", "LOOT_OPENED" }                   -- (a quick auto loot is over before the second)
--- With Nav's own switch (N.Ears), and only while this one is on too.
function L.Listen(yes)
  yes = yes and L.Wants() or false
  if not yes and L.on then L.Over() end
  L.on = yes
  if yes and not L.ev then
    L.ev = CreateFrame("Frame")
    L.ev:SetScript("OnEvent", function() L.Loot() end)
  end
  for _, e in ipairs(L.ev and L.EVENTS or {}) do pcall(yes and L.ev.RegisterEvent or L.ev.UnregisterEvent, L.ev, e) end
end
function L.Set(yes)
  if yes then N.DB().learn = nil else N.DB().learn = false end
  L.Listen(yes and R:Enabled("nav"))
  N.Dirty(true)
end
function L.Forget()
  N.DB().spots = nil
  L.known, L.order, L.sight, L.near, L.said, L.count, L.stands = {}, {}, nil, nil, nil, nil, nil
  changed()
  N.Dirty(true)
end
--- Copies as flat rows, one a place and object, for whoever thinks with it (API version 23): of one map, of one object's number, or all. And the number of
--- the last change.
function L.Rows(map, node)
  local out = {}
  for m, l in pairs(L.Book()) do
    if not map or m == map then
      local rect = Q.Rect(m)
      for _, r in ipairs(l) do
        for id, k in pairs(r.k) do
          local seen = r.v and r.v[id] or 0
          if (not node or id == node) and k + seen + (r.e or 0) > 0 then
            local v, looks
            if rect then v, looks = L.Chance({ m = m, n = rect.n + r.y * rect.dn, w = rect.w + r.x * rect.dw }, { [id] = true }) end
            out[#out + 1] = { map = m, x = r.x, y = r.y, node = id, name = Q.Get(OBJECT, id, "name"), picked = k, seen = seen, empty = r.e or 0, first = r.f,
              last = max(r.t or 0, r.l or 0), there = r.t, looks = looks, chance = v, gap = r.g }
          end
        end
      end
    end
  end
  table.sort(out, function(a, b)
    if a.map ~= b.map then return a.map < b.map end
    if a.x ~= b.x then return a.x < b.x end
    if a.y ~= b.y then return a.y < b.y end
    return a.node < b.node
  end)
  return out, L.Now()
end

do
  local opts = R:Get("nav").options
  opts[#opts + 1] = { kind = "toggle", group = "Memory", label = "remember spots",
    help = "Every herb and vein you see on a trip or pick is remembered by its place, and so is a place where nothing stood when you came by. No trade needed. After a few visits Nav says how often it was there. It stays on this PC, and nobody else is told.",
    get = L.Wants, set = function(_, v) L.Set(v and true or false) end }
  local forget
  forget = { kind = "button", group = "Memory", label = "forget all spots", help = "All of them, for good: press, then press again within five seconds.", button = "forget",
    when = function() return next(L.Book()) ~= nil end,
    action = function()                                      -- (months of it are gone with one slip of the finger: asked once more, on the key itself)
      local T0, C = ask(G("GetTime")) or 0, G("C_Timer")
      if L.sure and T0 - L.sure < 5 then L.sure, forget.button = nil, "forget" L.Forget() return end
      L.sure, forget.button = T0, "sure?"
      if C and C.After then C.After(5, function() if L.sure == T0 then L.sure, forget.button = nil, "forget" N.Dirty() end end) end
      N.Dirty(true)
    end }
  opts[#opts + 1] = forget
end
