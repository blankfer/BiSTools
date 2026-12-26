-- BiSTools / Tools / Nav.lua - the `nav` tool (NS.Nav, 23 Dec 2026): TYPE WHAT YOU WANT, THE PHONE TAKES YOU THERE.
--
-- Arn, 23 Dec: "instead of having 4 applications that kind of do the same thing, I want to make an iPhone navigation app ... I'll
-- follow the arrow to the nearest one. If there's nothing there, it'll auto navigate me to the next one". Picked from the sketches
-- (https://claude.ai/artifact/SsYWpD1z53Ebe1Q7Mc57pt): "B phone 2" - chevrons on the ground, one huge arrow on the phone.
--   Tools/NavFind.lua  where a thing is (Questie's and GatherMate2's data, read live), loops
--   Tools/Nav.lua      the trip: which spot is next, is anything there, SKIP, circles you drew
--   Tools/NavHud.lua   the line on the ground (off = the phone alone, and nothing runs for it)
--   Tools/NavMap.lua   the map you draw circles on
--   Tools/NavLuck.lua  what grew where: how often something stood at a spot
--   Tools/Apps/Nav.lua the phone's page
--
-- IS IT THERE? (measured live 23 Dec, dev addon BiSNavProbe: "softinteract" named a Blood of Heroes, GameObject 176213, 12 yd from
--   Questie's spot.) Near a spot the client's soft target says what could be used: its GUID carries the object's number. Seen = the
--   ring goes teal; in your bags (or gone after you used it) = got it; N.LOOK yd from the spot, still moving, and nothing named for
--   N.WAIT s = empty, and the arrow swings on at once (Arn, 23 Dec: "so when i get to the node i dont have to get there and stand for a
--   few seconds"; "around 11 yards its save to start to detemin if it is there or not"). The data's spots are some yards off: one that
--   shows up within N.BACK s after all is taken back (N.See). A spot looked at is left alone N.AGAIN s. Never decided in a fight.
--   It needs the client's own soft interact target on (SoftTargetInteract 3): switched on for a trip to a node, your own value put
--   back at its end (db.cv - also after a /reload in the middle).
-- THE WAY: PathLab's (its public door PathlabAPI: walls, cliffs, roads; its line on the minimap too) when you have it, else straight.
-- ANY MAILBOX WILL DO (Arn, 23 Dec: "if i move to a new location with one close it should rerout me to the nearest"; N.Nearer): on the way to one of a
--   trade (thing.flag, thing.box) a look every N.EVERY_NEAR s whether another one is N.BETTER yards nearer: the way that is left against the
--   straight line to it - and one whose real way we have seen is never nearer than that way less what we moved since (no swinging to and fro
--   between two with a wall between). OPEN ONE, any one, and the trip is over (N.Opened).
-- CIRCLES (Arn: "open a window to add exclusion zones for an item by item ... draw a circle around it and the navigation ignores that
--   area"): db.skip[thing][map] = { { x, y, r }, ... }, x / y 0-1 of the map, r in yards. Spots inside are never a stop.
-- SEVERAL THINGS ON ONE TRIP (25 Dec 2026, Arn: "my cousin wants to track herbs but not just one he wants to track multiple herbs in a zone"): a
--   thing with `parts` (NavFind's Q.Set). Its stops know whose they are (p.of), so the way says which one comes next (N.Of), each counts for itself
--   (trip.had), and one may go in the middle of it (N.Off): the stops that were only its own go, the rest keep their order and you your place. One of
--   the list seen that is not this stop's = that one first, then this stop after all (N.Aside). Every circle of any of them holds for it, and one
--   drawn for the list is drawn for each. The list itself = names (N.list), typed or added one by one; "Lately" has it as one line.
-- LEAN: nothing runs without a trip; on one, N.EVERY s a look (a position, a sum); events only while one is on.
local _, NS = ...
local R = NS.Registry
local Q = NS.NavFind
local N = {}
NS.Nav = N

N.EVERY = 0.1
N.CLOSE = 9                  -- yards: you stand at it
N.LOOK, N.WAIT = 11, 0.3     -- yards from which the client would name it (Arn, riding, 23 Dec), and s to let it
N.WAIT_FIGHT = 0.8           -- s in a fight: mobs and their bodies want the client's eye too
N.BACK = 15                  -- s: "not there" may still be taken back
N.SIGHTS = 40                -- how far from the data's spot I was when it was named, for me to read (db.sights)
N.HERE = 7                   -- yards: at a person or a place, you are there
N.SIGHT = 30                 -- yards: a node seen this near a spot is that spot's
N.GONE = 1.2                 -- s a node you were at is out of sight before it counts as used up
N.SHOW = 1.6                 -- s "Got it" stays before the next one; "Not there" is said while the arrow already turns
N.AGAIN = 600                -- s before a spot looked at is worth another look
N.AIM = 14                   -- yards ahead on the way the arrow points at
N.RUN, N.RIDE, N.FAST = 7, 11.2, 22      -- yards a second, when you stand still
N.LATELY = 6
N.EVERY_NEAR, N.SETTLE, N.BETTER = 1, 2, 15               -- s, s after a turn (PathLab is still thinking), yards
N.OWNER = "BiS>OS Nav"

local ask = Q.ask
local function now() return ask(rawget(_G, "GetTime")) or 0 end
local function wall() return tonumber((ask(rawget(_G, "GetServerTime")))) or now() end
local function fighting() return ask(rawget(_G, "InCombatLockdown")) and true or false end

function N.DB()
  local tool = R:Get("nav")
  local db = tool and R:DBFor(tool) or {}
  db.skip = db.skip or {}
  db.lately = db.lately or {}
  return db
end
local function dirty(at_once)
  local D = BiSTheme and BiSTheme.Deck
  if D and D.Dirty then D.Dirty(at_once) end
  if NS.NavMarks then NS.NavMarks.Check() end                -- (the reticle: the trip or the list changed)
end
N.Dirty = dirty

---------------------------------------------------------------------------------------------------------------------------------
-- CIRCLES
---------------------------------------------------------------------------------------------------------------------------------
--- (A list's key is its things' keys, "113463+113464".)
local function each(key)
  local out = {}
  for k in tostring(key):gmatch("[^+]+") do out[#out + 1] = k end
  return out
end
local function has(p, keys)                                -- (is this spot one of these things'?)
  for _, k in ipairs(p.of or {}) do for _, o in ipairs(keys) do if k == o then return true end end end
  return false
end
function N.Circles(key, map)
  local db = N.DB()
  if not key:find("+", 1, true) then return db.skip[key] and db.skip[key][map] or {} end
  local out, seen = {}, {}
  for _, k in ipairs(each(key)) do
    for _, c in ipairs(db.skip[k] and db.skip[k][map] or {}) do
      local id = c.x .. ":" .. c.y .. ":" .. c.r
      if not seen[id] then seen[id] = true out[#out + 1] = c end
    end
  end
  return out
end
function N.AddCircle(key, map, x, y, r)
  local db, l = N.DB(), nil
  for _, k in ipairs(each(key)) do
    db.skip[k] = db.skip[k] or {}
    l = db.skip[k][map] or {}
    db.skip[k][map] = l
    l[#l + 1] = { x = x, y = y, r = r }
  end
  N.Redo(key)
  return l[#l]
end
function N.DropCircle(key, map, i)
  local db, c = N.DB(), N.Circles(key, map)[i]
  if not c then return false end
  for _, k in ipairs(each(key)) do
    local l = db.skip[k] and db.skip[k][map]
    for j = l and #l or 0, 1, -1 do
      if l[j] == c or l[j].x == c.x and l[j].y == c.y and l[j].r == c.r then table.remove(l, j) break end
    end
    if l and #l == 0 then db.skip[k][map] = nil end
    if db.skip[k] and not next(db.skip[k]) then db.skip[k] = nil end
  end
  N.Redo(key)
  return true
end
--- Is a spot inside a circle of this thing? (One that is several things': of all of them.)
function N.Out(key, p)
  if p.of and #p.of > 1 then
    for _, k in ipairs(p.of) do if not N.Out(k, { m = p.m, n = p.n, w = p.w }) then return false end end
    return true
  end
  for _, c in ipairs(N.Circles(p.of and p.of[1] or key, p.m)) do
    local o = Q.Spot(p.m, c.x, c.y)
    if o and Q.Yards(o, p.n, p.w) <= c.r then return true end
  end
  return false
end
--- The spots that count, and how many are left out.
function N.Kept(key, spots)
  local any = false
  for _, k in ipairs(each(key)) do any = any or N.DB().skip[k] ~= nil end
  if not any then return spots, 0 end
  local out = {}
  for _, p in ipairs(spots) do if not N.Out(key, p) then out[#out + 1] = p end end
  return out, #spots - #out
end

---------------------------------------------------------------------------------------------------------------------------------
-- THE LOOP OF A LIST (long sums: Q.Soon does them a few ms a frame, meanwhile the trip goes to the nearest)
---------------------------------------------------------------------------------------------------------------------------------
N.turn = 0                                                 -- (a circle drawn, a thing taken off: every loop is summed anew)
--- A zone's loop: { k = its stops, order, len } - order and len are nil until it is summed (`busy`).
function N.Round(thing, spots, loop)
  local id = ("%s:%d:%d"):format(loop, spots[1] and spots[1].m or 0, #spots)
  thing.rounds = thing.rounds or {}
  local o = thing.rounds[id]
  if o and o.turn == N.turn then return o end
  o = { turn = N.turn, k = loop == "all" and #spots or math.min(#spots, Q.LOOPS, Q.LOOP * Q.Kinds(spots)) }
  thing.rounds[id] = o
  if o.k >= 3 then
    o.busy = true
    Q.Soon(tostring(thing) .. id .. ":" .. N.turn, function() return Q.Loop(spots, o.k, Q.STARTS) end, function(order, len)
      o.order, o.len, o.busy = order, len, nil
      local t = N.trip
      if t and t.waits == o then N.Swap(t, order) end
      if NS.NavMap and NS.NavMap.Paint then NS.NavMap.Paint() end
      N.Dirty(true)
    end)
  end
  return o
end
--- How many stops a zone's loop has.
function N.Stops(thing, spots, loop)
  if thing.parts then return N.Round(thing, spots, loop).k end
  return loop == "all" and #spots or math.min(Q.LOOP, #spots)
end

---------------------------------------------------------------------------------------------------------------------------------
-- THE TRIP
---------------------------------------------------------------------------------------------------------------------------------
local function spotKey(p) return ("%d:%.4f:%.4f"):format(p.m, p.x, p.y) end
--- Which of a list this is about: the one that is seen, else whose stop it is. Its things, the first one first; nil = no list.
function N.Of(t)
  local th = t and t.thing
  if not (th and th.parts) then return nil end
  local out = {}
  for _, k in ipairs(t.seenOf or t.goal and t.goal.of or {}) do out[#out + 1] = th.by[k] end
  return out
end
N.looked = {}                                              -- spot -> when
local function fresh(p) local t = N.looked[spotKey(p)] return t and wall() - t < N.AGAIN end

--- How far a spot is: yards, over the sea with its rides, or very far.
local function reach(p, n, w, inst, lands)
  if n and p.inst == inst then return Q.Yards(p, n, w) end
  return lands and Q.Over(p, lands) or 1e7
end
local function landings(spots, inst)                       -- (only when a spot is over the sea)
  for _, p in ipairs(spots) do if p.inst ~= inst then return Q.Landings() end end
end
--- A loop starts at its nearest stop not looked at lately (a /reload in the middle of it: not back to where you just were).
function N.Start()
  local t = N.trip
  local n, w, inst = Q.Me()
  local lands, bd, old = landings(t.order, inst), nil, nil
  for i, p in ipairs(t.order) do
    local d, f = reach(p, n, w, inst, lands), fresh(p) and true or false
    if not bd or (old and not f) or (old == f and d < bd) then bd, old, t.i = d, f, i - (t.dir or 1) end
  end
end
--- The next stop: round the loop, or the nearest not looked at lately (all looked at: the one longest ago).
function N.Next()
  local t = N.trip
  if not t then return nil end
  if t.order then
    if #t.order == 0 then return nil end
    t.i = (t.i - 1 + (t.dir or 1)) % #t.order + 1
    for _ = 2, #t.order do                                   -- (one of the list that was in reach before its turn: done already)
      if not (t.skips and t.skips[t.order[t.i]]) then break end
      t.skips[t.order[t.i]] = nil
      t.i = (t.i - 1 + (t.dir or 1)) % #t.order + 1
    end
    return t.order[t.i]
  end
  local n, w, inst = Q.Me()
  local best, bd, old, ot
  local lands = landings(t.spots, inst)
  for _, p in ipairs(t.spots) do
    local d = reach(p, n, w, inst, lands)
    if not fresh(p) then if not bd or d < bd then best, bd = p, d end
    elseif p ~= t.goal then
      local at = N.looked[spotKey(p)]
      if not ot or at < ot then old, ot = p, at end
    end
  end
  return best or old or t.spots[1]
end

--- THE LOOP THE OTHER WAY ROUND (Arn, 23 Dec: "its making me double back can we put a button that routes us the other way"): from the stop
--- we go to, backwards, past the ones looked at lately (just behind you). Pressed again = the first way, and the same stop.
function N.Reverse()
  local t = N.trip
  if not (t and t.order and #t.order > 1 and t.at) or t.body or t.at.dock or t.state == "here" then return false end
  if t.aside then t.i = t.i + (t.dir or 1) end
  t.dir = -(t.dir or 1)
  local to
  for _ = 1, #t.order do
    local p = N.Next()
    if not fresh(p) then to = p break end
  end
  N.Aim(to or N.Next())                                    -- (all looked at: once round is where we were, so simply the one before)
  return true
end

function N.Speed()
  local v, up = ask(rawget(_G, "GetUnitSpeed"), "player"), ask(rawget(_G, "IsMounted")) and true or false
  local bird = ask(rawget(_G, "UnitOnTaxi"), "player") or type(v) == "number" and v > N.FAST
  if bird and type(v) == "number" and v > 1 then return v end      -- (true in the air, never kept: Arn's shot, 24 Dec, landed on foot, 6,415 yards were "1 min")
  if type(v) == "number" and v > 1 then N.speed, N.rode = v, up end
  -- (standing: the last speed, if I am still on the same legs. 23 Dec: on foot in Orgrimmar, and 88 yards were "7 s" at my mount's speed)
  return N.speed and N.rode == up and N.speed or (up and N.RIDE or N.RUN)
end

-- PathLab, asked through its own door only
local function lab() local P = rawget(_G, "PathlabAPI") return type(P) == "table" and (tonumber(P.version) or 0) >= 3 and P or nil end
function N.Lab() return lab() and true or false end
local function labGoal(p, title)
  local P = lab()
  if not P then return end
  local ok, fine, id = pcall(P.SetWorldGoal, p.inst, p.n, p.w, title, { owner = N.OWNER, hold = true })
  N.goal = ok and fine and id or nil
  if N.goal and not N.unsub and P.Subscribe then
    local good, off = pcall(P.Subscribe, function(what) if what == "route" then N.way = nil end end)
    N.unsub = good and off or nil
  end
end
local function labOff()
  local P = lab()
  if P and N.goal then pcall(P.ClearGoal, N.goal) end
  if N.unsub then pcall(N.unsub) end
  N.goal, N.unsub, N.way = nil, nil, nil
end
--- The way as points { n, w } from you to the stop; and is it a real way (PathLab's) or a straight line?
function N.Way()
  local t = N.trip
  if not (t and t.at) then return nil end
  local n, w, inst = Q.Me()
  if not n or inst ~= t.at.inst then return nil end
  local T0 = now()
  if N.way and T0 - N.wayAt < 0.5 then N.way[1][1], N.way[1][2] = n, w return N.way, N.real end
  local out, real = { { n, w } }, false
  local P = N.goal and lab()
  if P then
    local ok, legs = pcall(P.GetRoute)
    local leg = ok and type(legs) == "table" and legs[1]
    local last
    if type(leg) == "table" and leg.map == inst and leg.kind == "walk" then
      for i, q in ipairs(leg.points or {}) do
        local a, b = tonumber(q.x), tonumber(q.y)
        if a and b and i > 1 then out[#out + 1] = { a, b } last = out[#out] end
      end
    end
    -- (a way that ends somewhere else is the way to the last goal: not ours yet - unless a zeppelin or a road follows it)
    if last and (legs[2] or Q.Yards(t.at, last[1], last[2]) < 40) then real = true else out = { out[1] } end
  end
  if not real then out[2] = { t.at.n, t.at.w } end
  N.way, N.wayAt, N.real = out, T0, real
  return out, real
end
--- Yards left, by the way; and in a straight line.
function N.Left()
  local t = N.trip
  local d = t and t.at and Q.Far(t.at)
  if not d then return nil end
  local way, real = N.Way()
  if not real then return d, d end
  local s = 0
  for i = 2, #way do s = s + math.sqrt((way[i][1] - way[i - 1][1]) ^ 2 + (way[i][2] - way[i - 1][2]) ^ 2) end
  return math.max(s, d), d
end
function N.Eta()
  local left = N.Left()
  if not left then return nil end
  local P = N.goal and lab()
  if P and P.GetGoal then
    local ok, g = pcall(P.GetGoal)
    -- (by its place, not its number: PathLab follows the HUD's pin and makes that a goal of its own, seen live 23 Dec)
    local at = N.trip.at
    if ok and type(g) == "table" and g.map == at.inst and type(g.x) == "number" and type(g.y) == "number" and Q.Yards(at, g.x, g.y) < 40 and type(g.seconds) == "number"
      -- (quicker than any horse in a straight line = with a hearthstone or a flight in it: that is said beside it, and comes when you press one.
      -- Arn's shots, 24 Dec: 12 min, then 8, standing still)
      and g.seconds >= Q.Yards(at, (Q.Me()), (select(2, Q.Me()))) / math.max(N.RIDE, N.Speed()) then return g.seconds end
  end
  return left / N.Speed()
end
--- The point `ahead` yards along the way.
function N.Along(way, ahead)
  for i = 2, #way do
    local a, b = way[i - 1], way[i]
    local d = math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
    if d >= ahead then local k = d > 0 and ahead / d or 0 return a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k end
    ahead = ahead - d
  end
  local l = way[#way]
  return l[1], l[2]
end
local function around(a) return (a + math.pi) % (2 * math.pi) - math.pi end
--- Which way to turn: radians, + = left; nil = nothing to point at.
function N.Turn()
  local t = N.trip
  if not (t and t.at) or t.state == "here" or t.state == "dock" or t.state == "ride" then return nil end
  local n, w = Q.Me()
  local face = ask(rawget(_G, "GetPlayerFacing"))
  local way = N.Way()
  if not (n and way and type(face) == "number") then return nil end
  local a, b = N.Along(way, N.AIM)
  if math.abs(a - n) + math.abs(b - w) < 0.5 then return nil end
  return around(math.atan2(b - w, a - n) - face)
end
--- What it looks like, for the picture that turns under the arrow (Arn, 23 Dec: "a 3d model thats rotating so we know what we are looking
--- for"): the model of the thing at this stop, else of any of its kind; a creature by its number; and the item's picture for a thing
--- nobody has a model of. nil = nothing to show (a town).
N.MAILBOX = 143982
function N.Look()
  local t = N.trip
  if not t or t.body then return nil end
  local M, id, file = NS.NavModels or {}, t.at and t.at.id, nil
  local one = N.Of(t)
  one = one and one[1]
  if t.kind == "node" then
    local ids = one and one.ids or t.ids
    file = (not one or ids[id]) and M[id] or nil
    if not file then
      local low
      for o in pairs(ids) do if M[o] and (not low or o < low) then low = o end end
      file = low and M[low]
    end
  elseif t.thing.box or t.thing.obj then file = M[id] or t.thing.box and M[N.MAILBOX] or nil end
  local npc = t.thing.npc
  local C = rawget(_G, "C_Item")
  local item = one and one.item or t.item
  local icon = item and ask(C and C.GetItemIconByID or rawget(_G, "GetItemIcon"), item) or nil
  return (file or npc or icon) and { file = file, npc = npc, icon = icon } or nil
end

-- the client's soft interact target, for a trip to a node
local CV = { SoftTargetInteract = "3", SoftTargetInteractArc = "2" }        -- (2 = also beside and behind you: riding past counts)
local function getCV(k) local C = rawget(_G, "C_CVar") return ask(C and C.GetCVar or rawget(_G, "GetCVar"), k) end
local function setCV(k, v) local C = rawget(_G, "C_CVar") return pcall(C and C.SetCVar or rawget(_G, "SetCVar") or error, k, v) end
-- and for the reticle (26 Dec 2026, NavMarks.lua): the thing gets its plate, and from farther off. At least this much: somebody's own bigger number stays.
local MORE = { SoftTargetIconGameObject = 1, SoftTargetInteractRange = 30 }
local function same(a, b) return a ~= nil and (tostring(a) == tostring(b) or tonumber(a) ~= nil and tonumber(a) == tonumber(b)) end
local function ear()
  if not N.ev then
    N.ev = CreateFrame("Frame")
    N.ev:SetScript("OnEvent", N.OnEvent)
  end
  return N.ev
end
--- `on` = a trip to a node; what the reticle looks for keeps them open too. What was there is kept in db.cv, and comes back only while the setting
--- is still ours: changed since = somebody else's, theirs stays. Another addon that marks nodes needs the same ones: then they stay as they are.
function N.Eyes(on, login)
  local db, M = N.DB(), NS.NavMarks
  if fighting() then                                         -- (a fight: at its end)
    N.eyesLater = { on }
    pcall(ear().RegisterEvent, N.ev, "PLAYER_REGEN_ENABLED")
    return
  end
  N.eyesLater = nil
  local marks = M and M.live and not login
  local others = db.cv and M and M.Other()
  local function one(k, ours, enough, want)
    local cur = getCV(k)
    if cur == nil then return end
    if want then
      if not enough(cur) then
        db.cv = db.cv or {}
        db.cv[k] = tostring(cur)
        setCV(k, tostring(ours))
      end
    elseif db.cv and db.cv[k] ~= nil then
      if same(cur, ours) and not others then setCV(k, db.cv[k]) end
      db.cv[k] = nil
    end
  end
  for k, v in pairs(CV) do one(k, v, function(c) return same(c, v) end, on or marks) end
  for k, v in pairs(MORE) do one(k, v, function(c) return (tonumber(c) or 0) >= v end, marks) end
  if db.cv and next(db.cv) == nil then db.cv = nil end
end
--- Logging out or a /reload: your own settings back now. `db.cv` stays written: should the client not have kept it, the next login does it (N.Eyes there
--- sees whether they are still ours).
function N.EyesShut()
  local db = N.DB()
  if not db.cv or fighting() or NS.NavMarks and NS.NavMarks.Other() then return end
  for k, was in pairs(db.cv) do if same(getCV(k), CV[k] or MORE[k]) then setCV(k, was) end end
end

local function count(item)
  local C = rawget(_G, "C_Item")
  return item and tonumber((ask(C and C.GetItemCount or rawget(_G, "GetItemCount"), item))) or 0
end

--- "Not there. Next one." for a moment, while the arrow already points at the next.
function N.Said(t)
  if t.no and t.state == "go" and now() - t.no.at < N.SHOW then return "Not there. Next one." end
end
--- What the way leads to now: the thing, or the ride that goes there.
local KIND = { zeppelin = "Zeppelin", boat = "Boat", tram = "Tram", fly = "Flight" }
function N.Title()
  local t = N.trip
  local s = t and t.at and t.at.dock
  if t and t.body then return "Your body" end
  local of = not s and N.Of(t)
  if of and of[1] then return of[1].title .. (of[2] and " or " .. of[2].title or "") end
  return s and ("%s to %s"):format(KIND[s.kind] or "Ride", s.toName) or t and t.title
end
--- The ride at the dock we go to: seconds, does it leave (true) or arrive, is the clock still good? nil = nobody timed it yet.
function N.Ride()
  local t, lib = N.trip, rawget(_G, "LibBiSComm")
  local s = t and t.at and t.at.dock
  if s and s.fly then return nil end
  if s and NS.Rides then NS.Rides.Theirs() end
  local r = s and lib and lib.RideSched and ask(lib.RideSched, lib, s)
  if type(r) ~= "table" or type(r.left) ~= "number" then return nil end
  local sure = lib.RideSure and ask(lib.RideSure, lib, r, s)
  if sure == 0 then return nil end
  return r.left, r.docked and true or false, (sure or 0) >= 50
end
--- Point everything at a stop.
function N.Aim(p)
  local t = N.trip
  if not t then return end
  t.goal, t.inst = p, select(3, Q.Me())
  if p and t.inst and p.inst ~= t.inst then p = select(2, Q.Over(p)) or p end     -- (over the sea: to the dock first)
  return N.Point(p)
end
function N.Point(p)
  local t = N.trip
  t.wing = nil
  t.at, t.state, t.near, t.seen, t.lost, t.nextAt, t.walk, t.body = p, "go", nil, nil, nil, nil, nil, nil
  t.seenOf, t.aside = nil, nil
  N.way, t.aimAt = nil, now()
  if not p then N.Stop("No spot left") return end
  if NS.NavHud then NS.NavHud.Goal(p) end                   -- (its pin first: PathLab's own goal is the last word)
  labGoal(p, N.Title())
  dirty(true)
end

--- FLY (Tools/NavFly.lua): the arrow to the flight master first. The goal stays; in the air it has the arrow again.
function N.Fly(fly)
  local t = N.trip
  if not (t and t.goal) or t.body then return false end
  if not fly then for _, x in ipairs(NS.NavHome.For(t.goal)) do fly = fly or x.way.fly end end
  if not fly then return false end
  local p = {}
  for k, v in pairs(fly.a.p) do p[k] = v end
  p.dock = { kind = "fly", fly = fly, toName = fly.b.name, src = "MEASURED" }
  N.Point(p)
  if N.DB().hud and NS.NavHud then NS.NavHud.On(true) end
  return true
end
--- On the way to the flight master: off with him, or somewhere else all of a sudden (a hearthstone, a summon) = the goal again.
N.JUMP = 400
function N.Wing(t, d)
  if NS.NavFly.Up() or t.wing and d > t.wing + N.JUMP then NS.NavHome.kept, t.wing = nil, nil N.Aim(t.goal) return end
  t.wing = d
  local s = d <= N.AT_DOCK and "dock" or d > N.AT_DOCK + N.OFF and "go" or t.state
  if s ~= t.state then t.state = s if s == "dock" then N.Sound("here") end dirty(true) end
end
--- His map is open: he does not fly there after all = the next best, or none.
function N.Taxi(t)
  if NS.NavFly.Offers(t.at.dock.fly) ~= false then return end
  NS.NavHome.kept = nil
  if not N.Fly() then N.Aim(t.goal) end
end

-- YOUR BODY (Arn, 23 Dec: "not sure if when i die it points me to my body or the last node" - it was the node): a ghost on a trip is
-- led to its body; alive again, the trip goes on where it was.
--- Where your body lies, as a spot. nil = you are no ghost, or the game does not say (a body in another zone is on that zone's map).
function N.Body()
  if ask(rawget(_G, "UnitIsGhost"), "player") ~= true then return nil end
  local D, C, t = rawget(_G, "C_DeathInfo"), rawget(_G, "C_Map"), N.trip
  if not (D and D.GetCorpseMapPosition) then return nil end
  local function on(m)
    local v = m and ask(D.GetCorpseMapPosition, m)
    local x, y
    if type(v) == "table" then x, y = tonumber(v.x), tonumber(v.y) end
    if x and y and (x > 0 or y > 0) and x < 1 and y < 1 then return Q.Spot(m, x, y) end
  end
  return on(ask(C and C.GetBestMapForUnit, "player")) or on(t and t.goal and t.goal.m)
end
--- Answers whether the trip waits for your body.
function N.Ghost(t)
  if t.body then
    if ask(rawget(_G, "UnitIsGhost"), "player") == true then return true end
    N.Aim(t.after and N.Next() or t.goal or N.Next())       -- (alive: the same stop again, or the next one if that was done)
    return true
  end
  if t.state == "here" then return false end
  local p = N.Body()
  if not p then return false end
  t.after = t.nextAt ~= nil
  t.at, t.body, t.state, t.near, t.seen, t.lost, t.nextAt, t.walk, t.no = p, true, "go", nil, nil, nil, nil, nil, nil
  N.way = nil
  if NS.NavHud then NS.NavHud.Goal(p) end
  labGoal(p, N.Title())
  dirty(true)
  return true
end

--- A list's loop is summed: the trip goes round it from here on, the stop we go to stays if it is one of it.
function N.Swap(t, order)
  t.waits = nil
  if not order then t.loop = nil return end
  t.order, t.spots = order, order
  local here
  for i, p in ipairs(order) do if p == t.goal then here = i end end
  if here then t.i = t.aside and here - (t.dir or 1) or here return end
  N.Start()
  if t.state == "go" and not t.body and not t.aside then N.Aim(N.Next()) end
end
--- One of the list, seen, that is not this stop's: that one first. This stop comes after it, and round the loop it is not gone to again.
function N.Aside(t, p)
  if t.order and not t.aside then t.i = t.i - (t.dir or 1) end
  t.skips = t.skips or {}
  t.skips[p] = true
  N.Aim(p)
  t.aside = true
end
--- One picked up counts for itself too.
local function mine(t, part)
  if part then t.had[part.key] = (t.had[part.key] or 0) + 1 end
end

--- GO: a thing, and which of its spots: opts = { spots, loop = an order, name, order = its stops, known already }.
function N.Go(thing, opts)
  opts = opts or {}
  local spots, out = N.Kept(thing.key, opts.spots or thing.spots or {})
  if #spots == 0 then
    N.said = out > 0 and "Your circles cover every spot" or "No spot to go to"
    dirty(true)
    return false
  end
  if N.trip then N.Stop(nil, true) end
  local order, waits = opts.order, nil
  if opts.loop and thing.parts and not order then
    waits = N.Round(thing, spots, opts.loop)
    order, waits = waits.order, waits.busy and waits or nil
  elseif opts.loop and not order then order = Q.Loop(spots, opts.loop ~= "all" and Q.LOOP or nil) end
  if not order and not waits then opts.loop = nil end
  N.trip = { thing = thing, key = thing.key, title = thing.title, kind = thing.kind, item = thing.item, ids = thing.ids or {}, spots = order or spots,
    from = opts.spots or thing.spots, order = order, loop = opts.loop, got = 0, empty = 0, i = 0, bag = count(thing.item), waits = waits }
  if thing.parts then
    N.trip.had, N.trip.bags = {}, {}
    for _, p in ipairs(thing.parts) do N.trip.bags[p.key] = count(p.item) end
  end
  if order then N.Start() end
  N.said = nil
  N.DB().looked = N.looked                                 -- (kept: a /reload does not forget where you were)
  N.Listen(true)
  if thing.kind == "node" then N.Eyes(true) end
  if not thing.hand then N.Remember(thing) end              -- (a round of six names would push out all you typed)
  N.Aim(N.Next())
  if N.DB().hud and NS.NavHud then NS.NavHud.On(true) end
  return true
end
-- A /RELOAD IN THE MIDDLE OF IT (Arn, 23 Dec: "yes build it so the trip carries on after reload"): written down as the client goes, taken up
-- a moment after it is back: the same spots, loop, way round, stop and counts. Only the same character, only within N.RELOAD s (a trip
-- of yesterday is over). COST: nothing between the two.
N.RELOAD, N.RESUME = 180, 1                                -- s: how old a trip may be; s after the login (bags, the map and PathLab are there)
local function pack(l)
  local out = {}
  for i, p in ipairs(l) do out[i] = ("%d:%.5f:%.5f"):format(p.m, p.x, p.y) .. (p.of and ":" .. table.concat(p.of, "+") or "") end
  return out
end
local function unpackSpots(l)
  local out = {}
  for _, s in ipairs(type(l) == "table" and l or {}) do
    local m, x, y, of = tostring(s):match("^(%d+):([%d.]+):([%d.]+):?([%d+]*)$")
    local p = m and Q.Spot(tonumber(m), tonumber(x), tonumber(y)) or nil
    if p and of ~= "" then p.of = each(of) end
    out[#out + 1] = p
  end
  return out
end
function N.Keep()
  local t, db = N.trip, N.DB()
  db.trip = nil
  if not (t and t.goal and t.from) or t.state == "here" then return end
  local th = t.thing
  local all = th.spots or t.from
  db.trip = { at = wall(), who = ask(rawget(_G, "UnitGUID"), "player"), key = th.key, title = th.title, kind = th.kind, item = th.item, ids = th.ids, npc = th.npc, box = th.box, flag = th.flag, door = th.door,
    spots = pack(all), from = t.from ~= all and pack(t.from) or nil, goal = pack({ t.goal })[1],
    loop = t.loop, dir = t.dir, got = t.got, empty = t.empty, done = t.nextAt and true or nil, note = t.note or t.goal.note,
    hand = th.hand, obj = th.obj, round = th.hand and NS.NavQuests.round or nil }
  if not th.parts then return end
  local k, at, parts = db.trip, {}, {}                       -- (a list: its things, what each counted, its stops in their order as numbers of `spots`)
  for i, p in ipairs(all) do at[p] = i end
  for i, p in ipairs(th.parts) do parts[i] = { key = p.key, title = p.title, item = p.item, ids = p.ids } end
  k.parts, k.had, k.i, k.aside = parts, t.had, t.i, t.aside
  for _, x in ipairs({ "order", "from" }) do
    local l = x == "order" and t.order or x == "from" and t.from ~= all and t.from or nil
    k[x] = nil
    for i, p in ipairs(l or {}) do k[x] = k[x] or {} k[x][i] = at[p] end
  end
end
--- A list taken up again: the same loop, the same place in it.
local function resumeList(k, all)
  local parts, by = {}, {}
  for i, p in ipairs(k.parts) do parts[i] = { key = p.key, title = p.title, item = p.item, ids = p.ids, kind = "node", spots = {} } by[p.key] = true end
  for _, p in ipairs(all) do for _, x in ipairs(p.of or { "" }) do if not by[x] then return false end end end
  local function these(l)
    if type(l) ~= "table" then return nil end
    local out = {}
    for i, x in ipairs(l) do out[i] = all[x] end
    return #out > 0 and out or nil
  end
  local order = these(k.order)
  if not N.Go(Q.Set(parts, k.title, all), { spots = these(k.from), loop = k.loop, order = order }) then return false end
  local t = N.trip
  t.dir, t.got, t.empty, t.note, t.had = k.dir, tonumber(k.got) or 0, tonumber(k.empty) or 0, k.note, type(k.had) == "table" and k.had or {}
  if order then t.i = tonumber(k.i) or t.i end
  local to
  for _, p in ipairs(all) do if pack({ p })[1] == k.goal then to = p end end
  if k.done or not to then N.Aim(N.Next()) else N.Aim(to) t.aside = k.aside end
  return true
end
--- Take up the trip written down (`k`); answers whether it goes on.
function N.Resume(k)
  if N.trip or not R:Enabled("nav") then return false end
  local all = unpackSpots(k.spots)
  if #all == 0 then return false end
  if type(k.parts) == "table" then return resumeList(k, all) end
  local from = k.from and unpackSpots(k.from) or all
  if not N.Go({ key = k.key, title = k.title, kind = k.kind, item = k.item, ids = k.ids, npc = k.npc, box = k.box, flag = k.flag, door = k.door, hand = k.hand, obj = k.obj, spots = all }, { spots = from, loop = k.loop }) then return false end
  local t = N.trip
  if k.hand and NS.NavQuests then NS.NavQuests.Take(k.round) end
  t.dir, t.got, t.empty, t.note = k.dir, tonumber(k.got) or 0, tonumber(k.empty) or 0, k.note
  if t.order then N.Start() end                             -- (its way round is known only now)
  local to
  for i, p in ipairs(t.order or t.spots) do
    if pack({ p })[1] == k.goal then to = p if t.order then t.i = i end break end
  end
  N.Aim(to and not k.done and to or N.Next())               -- (picked up as you reloaded: the one after it)
  return true
end
--- How long the loop of a zone is (kept: the page asks at every paint, and 93 spots are some 30 ms of sums).
function N.LoopYards(key, z, k)
  local id = ("%s:%d:%d:%d"):format(key, z.map, k or 0, #z.spots)
  N.lens = N.lens or {}
  if not N.lens[id] then N.lens[id] = select(2, Q.Loop(z.spots, k)) or 0 end
  return N.lens[id]
end
--- The circles changed: the trip's stops again.
function N.Redo(key)
  N.lens = nil
  local t = N.trip
  N.turn = N.turn + 1
  if t and t.key == key and t.thing.parts then
    local spots, keep, order = N.Kept(key, t.from), {}, {}
    if #spots == 0 then N.Stop("Your circles cover every spot") return end
    for _, p in ipairs(spots) do keep[p] = true end
    if t.loop then                                           -- (its loop is summed anew: until then the old one without what is gone)
      local o = N.Round(t.thing, spots, t.loop)
      for _, p in ipairs(t.order or {}) do if keep[p] then order[#order + 1] = p end end
      t.order = o.order or #order > 0 and order or nil
      t.waits = o.busy and o or nil
    end
    t.spots = t.order or spots
    if t.order then N.Start() end
    if t.goal and N.Out(key, t.goal) or t.order then N.Aim(N.Next()) end
  elseif t and t.key == key then
    local spots = N.Kept(key, t.from)
    if #spots == 0 then N.Stop("Your circles cover every spot") return end
    if t.loop then
      t.order = Q.Loop(spots, t.loop ~= "all" and Q.LOOP or nil)
      t.spots = t.order or spots
    else t.spots = spots end
    if t.order then N.Start() end
    if t.goal and N.Out(key, t.goal) or t.order then N.Aim(N.Next()) end
  end
  if NS.NavMap and NS.NavMap.Paint then NS.NavMap.Paint() end
  dirty(true)
end
function N.Stop(words, quiet)
  local t = N.trip
  N.trip = nil
  if NS.NavLuck then NS.NavLuck.Over() end
  N.Listen(false)
  labOff()
  if NS.NavHud then NS.NavHud.On(false) end
  if NS.NavMarks then NS.NavMarks.Check() end
  N.Eyes(false)
  if t and t.thing.hand and NS.NavQuests then NS.NavQuests.Over(t.thing) end
  if words then N.said = words elseif t and not quiet and (t.got > 0 or t.empty > 0) then N.said = ("%d picked up, %d empty"):format(t.got, t.empty) end
  N.sums = nil
  if t and t.had and N.said then
    local l = {}
    for _, p in ipairs(t.thing.parts) do if t.had[p.key] then l[#l + 1] = p.title .. ": " .. t.had[p.key] end end
    N.sums = #l > 0 and table.concat(l, "\n") or nil
  end
  if not quiet then dirty(true) end
end
--- YOUR EARS (Arn, 23 Dec: "any chance for sound effect?"): the game's own sounds, one per thing that happens, on the effects channel (its
--- volume and mute are yours). seen = the raid warning (it was the
--- whisper bell, 3081: "i dont think the found sound is working"; why he did not hear it is not known - EllesmereUI Chat and Prat can mute that file,
--- but neither is set to on his main); got = a quest done; empty = a tick; here = a map ping.
N.SOUNDS = { seen = 8959, got = 878, empty = 856, here = 3175 }
function N.Sound(what)
  if N.DB().sound == false or not (PlaySound and N.SOUNDS[what]) then return false end
  return (pcall(PlaySound, N.SOUNDS[what], "SFX"))
end
--- On to the next stop. how = "got" | "empty" | nil (SKIP, or a mob's spot).
function N.On(how)
  local t = N.trip
  if not (t and t.at) or t.body then return end
  local k, T1 = spotKey(t.goal or t.at), wall()
  local again = N.looked[k] and T1 - N.looked[k] < 60        -- (one spot, and I stand on it: empty once, not every two seconds)
  N.looked[k] = T1
  if how == "got" then t.got = t.got + 1 elseif how == "empty" and not again then t.empty = t.empty + 1 end
  if how == "got" or how == "empty" and not again then N.Sound(how) end
  if how == "empty" then
    local p, nxt = t.at, N.Next()
    if nxt and nxt ~= p then
      N.Aim(nxt)
      if N.trip == t then t.no = { p = p, at = now() } end
      return
    end
  end
  if how then
    t.state, t.nextAt = how, now() + N.SHOW                 -- (say so, then go on)
    if how == "got" and NS.NavMarks then NS.NavMarks.Picked() end
    dirty(true)
  else N.Aim(N.Next()) end
end

--- "Okay, confirmed, there is nothing there, move on to the next one" (Arn, 23 Dec: mobs stood on the spot, and he saw from afar that
--- it was bare): the big button on the phone, and a key of your own (BiS> Keybinds) for a fight, when the phone takes no clicks.
function N.Nothing()
  local t = N.trip
  if not (t and t.at) or t.state == "here" or t.at.dock or t.body then return false end
  if t.kind ~= "node" then if t.kind == "place" and #t.spots < 2 then return false end N.On() return true end
  if t.state == "got" or t.state == "empty" then return false end      -- (it is going on already)
  if NS.NavLuck then NS.NavLuck.Word(t) end
  N.On("empty")
  return true
end
function BiSTools_NavNothing() if R:Enabled("nav") then N.Nothing() end end
_G.BINDING_NAME_BISTOOLS_NAVNOTHING = "Nav: next spot"

--- What the client would interact with: our object? Its GUID.
function N.Sight()
  local t = N.trip
  if not t then return nil end
  local g = ask(rawget(_G, "UnitGUID"), "softinteract")
  if type(g) ~= "string" then return nil end
  local kind, id = g:match("^(%a+)%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")
  if kind == "GameObject" and t.ids[tonumber(id)] then return g, tonumber(id) end
  return nil
end
--- It was named: how far from the data's spot I was.
function N.Saw(d)
  if not d then return end
  local db = N.DB()
  local l = db.sights or {}
  db.sights = l
  l[#l + 1] = ("%.0f%s"):format(d, (ask(rawget(_G, "IsMounted")) and " riding" or "") .. (fighting() and " fight" or ""))
  while #l > N.SIGHTS do table.remove(l, 1) end
end
--- It sees one: is it this stop's, or one on the way to it?
function N.See()
  local t = N.trip
  if not t or t.kind ~= "node" or not t.at or t.at.dock or t.body or t.state == "got" or t.state == "empty" then return end
  local g, id = N.Sight()
  if g and g ~= t.used then
    t.lost = nil
    if t.seen ~= g and t.thing.parts then return N.SeeList(t, g, id) end
    if t.seen ~= g then
      t.seen = g
      local n, w, inst = Q.Me()
      local mine = n and Q.Yards(t.at, n, w)
      if n then
        local best, bd
        for i, p in ipairs(t.spots) do
          local d = p.inst == inst and Q.Yards(p, n, w)
          if d and d <= N.SIGHT and (not bd or d < bd) then best, bd = i, d end
        end
        N.Saw(bd)
        -- (another spot's: that one first; or the one just called empty: it was there after all)
        local no = best and t.no and t.spots[best] == t.no.p and now() - t.no.at <= N.BACK and t.no or nil
        if best and t.spots[best] ~= t.at and (mine > N.SIGHT or no) then
          if no then t.empty, t.no, N.looked[spotKey(no.p)] = math.max(0, t.empty - 1), nil, nil end
          -- (the loop goes on from there: its place in the ORDER, not in the list of spots)
          for i, p in ipairs(t.order or {}) do if p == t.spots[best] then t.i = i break end end
          N.Aim(t.spots[best])
          t.seen = g
        end
      end
      t.state = "seen"
      if t.rang ~= g then t.rang = g N.Sound("seen") end     -- (the same one lost and found again rings once)
      dirty(true)
    end
  elseif t.seen and not g then t.lost = t.lost or now() end
end
--- The same for a list: the spot must be one of THAT thing; and one of another thing than this stop's is gone to first, however near this stop is.
function N.SeeList(t, g, id)
  local of = {}
  for _, p in ipairs(t.thing.parts) do if p.ids[id] then of[#of + 1] = p.key end end
  local n, w, inst = Q.Me()
  if n then
    local far, stray, best, bd = Q.Yards(t.at, n, w), not has(t.at, of), nil, nil
    for _, p in ipairs(t.thing.spots) do
      local d = p.inst == inst and has(p, of) and Q.Yards(p, n, w)
      if d and d <= N.SIGHT and (not bd or d < bd) then best, bd = p, d end
    end
    N.Saw(bd)
    local no = best and t.no and best == t.no.p and now() - t.no.at <= N.BACK and t.no or nil
    if best and best ~= t.at and (far > N.SIGHT or no or stray) then
      if no then t.empty, t.no, N.looked[spotKey(no.p)] = math.max(0, t.empty - 1), nil, nil end
      local i
      for j, p in ipairs(t.order or {}) do if p == best then i = j break end end
      if i and (no or not stray) and not t.aside then t.i = i N.Aim(best) else N.Aside(t, best) end
    elseif not best and stray then                           -- (nobody knew of this one: it is about where I stand)
      local p = Q.Spot(Q.Here())
      if p then p.of, p.wild = of, true N.Aside(t, p) end
    end
  end
  t.seen, t.seenOf, t.state = g, of, "seen"
  if t.rang ~= g then t.rang = g N.Sound("seen") end
  dirty(true)
end
--- Something of a list in the bags: each has its own count.
local function bagsList(t)
  local up
  for _, p in ipairs(t.thing.parts) do
    local c = count(p.item)
    if c > (t.bags[p.key] or 0) and not (up and has({ of = t.seenOf }, { up.key })) then up = p end
    t.bags[p.key] = c
  end
  if not up or not t.at or t.at.dock or t.state == "got" then return end
  local d = Q.Far(t.at)
  if not (t.seen or d and d <= N.SIGHT) then return end
  mine(t, up)
  if not t.seen and not has(t.at, { up.key }) then           -- (picked in passing, never named: it counts, and this stop is still to come)
    t.got = t.got + 1
    local n, w, inst = Q.Me()
    local best, bd
    for _, p in ipairs(n and t.thing.spots or {}) do
      local y = p.inst == inst and has(p, { up.key }) and Q.Yards(p, n, w)
      if y and y <= N.SIGHT and (not bd or y < bd) then best, bd = p, y end
    end
    if best then t.skips = t.skips or {} t.skips[best], N.looked[spotKey(best)] = true, wall() end
    N.Sound("got")
    dirty(true)
    return
  end
  t.used, t.seen = t.seen, nil
  if NS.NavLuck then NS.NavLuck.Got(t.used) end
  N.On("got")
end
function N.Bags()
  local t = N.trip
  if t and t.thing.parts then return bagsList(t) end
  if not (t and t.item) then return end
  local c = count(t.item)
  local up = c > t.bag
  t.bag = c
  if up and t.kind == "node" and t.at and not t.at.dock and t.state ~= "got" then
    local d = Q.Far(t.at)
    if t.seen or (d and d <= N.SIGHT) then
      t.used, t.seen = t.seen, nil
      if NS.NavLuck then NS.NavLuck.Got(t.used) end
      N.On("got")
    end
  end
end
--- At a dock: wait, on board, or walked off. (A tower's top is over its foot: with PathLab's way the walk must be done too.)
N.AT_DOCK, N.AT_PIER, N.UP, N.OFF, N.DECK = 12, 35, 30, 13, 8     -- (a pier nobody measured is a pin off a map: wider)
-- WHERE THE SHIP REALLY LIES (Arn, 24 Dec, on the deck at Steamwheedle Port, 121 yards from the wharfmaster's pin: "on the boat so it still wants me
-- to go stand on the dock"). LibBiSComm sees a ship carry you off (lib.riding): you are on board, wherever the pin is. And where you stood until
-- then is where it lies: kept (db.berths[stop id]), the arrow goes there the next time; the same at the other end, when it has stopped.
N.BERTH, N.BOB = 250, 3                                     -- yards: farther from its pin is no berth; a ship in the water is never quite still
function N.Berth(t, T0)
  local lib = rawget(_G, "LibBiSComm")
  local r = type(lib) == "table" and lib.riding or nil
  if not (t.at.dock or t.on) or t.at.dock and t.at.dock.fly or T0 - (t.berthAt or 0) < 1 then return end
  t.berthAt = T0
  local m, x, y = Q.Here()
  local p = m and Q.Spot(m, x, y)
  local function keep(s, q)
    local pin = s and s.src ~= "MEASURED" and s.map > 0 and Q.Spot(s.map, s.x / 100, s.y / 100)
    if not (pin and q and q.inst == pin.inst and Q.Yards(pin, q.n, q.w) <= N.BERTH) then return end
    local db = N.DB()
    db.berths = type(db.berths) == "table" and db.berths or {}
    db.berths[s.id] = { q.m, q.x, q.y }
  end
  if r and r ~= t.on then
    if r.dep then keep(r.from, t.stood) end                  -- (dep = it was seen leaving; a loading screen alone says nothing of the place)
    t.on = r
  elseif t.on and not r then
    local far = lib.ridePartner and lib.ridePartner[t.on.from.id]
    if far and lib._rideLast == far then keep(far, p) end
    t.on = nil
  end
  local was = t.stoodAt
  if p and was and was.inst == p.inst and Q.Yards(was, p.n, p.w) <= N.BOB and ask(rawget(_G, "IsPlayerMoving")) ~= true then t.stood = p end
  t.stoodAt = p
end
function N.Dock(t, d, T0)
  local moving = ask(rawget(_G, "IsPlayerMoving")) == true
  local sails = t.on and t.on ~= t.off and t.on.from.id == t.at.dock.id
  local s, near = t.state, t.at.dock.src == "MEASURED" and N.AT_DOCK or N.AT_PIER
  if d <= near then
    local _, real = N.Way()
    if s ~= "go" or not real or N.Left() <= N.UP then s = "dock" end
    t.walk = nil
  elseif s ~= "ride" and sails then s, t.walk = "ride", nil
  elseif s == "dock" and d > near + N.OFF then s = moving and "go" or "ride"
  elseif s == "ride" then                                    -- (a few steps on the deck are not a walk away)
    t.walk = moving and (t.walk or T0) or nil
    if t.walk and T0 - t.walk > N.DECK then s, t.off = "go", t.on end      -- (and that ride is not believed again)
  end
  if s ~= t.state then t.state = s dirty(true) end
end
--- Another one of the trade is nearer now? Then that one.
function N.Nearer(t, T0)
  local flag = t.thing.flag or t.thing.box and "box"
  if not flag or T0 - (t.aimAt or 0) < N.SETTLE or T0 - (t.nearAt or 0) < N.EVERY_NEAR then return end
  t.nearAt = T0
  local n, w, inst = Q.Me()
  local left = N.Left()
  if not (n and left) then return end
  t.paid = t.paid or {}
  if select(2, N.Way()) then t.paid[spotKey(t.at)] = { left, n, w } end
  local best, bd
  for _, p in ipairs(Q.Trade(flag) or {}) do
    if p.inst == inst then
      local d = Q.Yards(p, n, w)
      if d + N.BETTER < left and spotKey(p) ~= spotKey(t.at) and not fresh(p) and not N.Out(t.key, p) then      -- (skipped, in a circle: not that one)
        local k = t.paid[spotKey(p)]
        if k then d = math.max(d, k[1] - math.sqrt((n - k[2]) ^ 2 + (w - k[3]) ^ 2)) end
        if d + N.BETTER < left and (not bd or d < bd) then best, bd = p, d end
      end
    end
  end
  if not best then return end
  local th = t.thing
  if th.npc and best.id then          -- (somebody else: his name, his looks; the thing stays the same table - who asked for the trip knows it by that)
    local who = Q.Person(best.id)
    th.key, th.title, th.sub, th.npc = who.key, who.title, who.sub, who.npc
    t.key, t.title = th.key, th.title
  end
  if #t.spots == 1 then th.spots = { best } t.spots, t.from = th.spots, th.spots end
  N.Aim(best)
end
--- You opened one (Arn, 23 Dec: "if its routing me to a mailbox and i open a mailbox it should see that that navigation is not needed anymore"):
--- any of the trade, or the very person.
N.OPENS = { MAIL_SHOW = "box", MERCHANT_SHOW = "vendor", BANKFRAME_OPENED = "bank", AUCTION_HOUSE_SHOW = "auction", TAXIMAP_OPENED = "flight", PET_STABLE_SHOW = "stable", TRAINER_SHOW = "", GOSSIP_SHOW = "" }
function N.Opened(ev)
  local t = N.trip
  if ev == "TAXIMAP_OPENED" and t and t.at and t.at.dock and t.at.dock.fly then return N.Taxi(t) end
  if not (t and t.at) or t.kind ~= "place" or t.body then return end
  local th = t.thing
  local flag = th.flag or th.box and "box"
  local yes = flag == N.OPENS[ev] or ev == "MERCHANT_SHOW" and flag == "repair" and ask(rawget(_G, "CanMerchantRepair")) == true
  if not yes and th.npc then
    local g = ask(rawget(_G, "UnitGUID"), "npc")
    yes = type(g) == "string" and tonumber(g:match("%-(%d+)%-%x+$")) == th.npc
  end
  if not yes then return end
  if th.hand then if t.state ~= "here" then N.Arrive(t) end return end      -- (talking to him: on until it is handed in)
  if NS.Live and t.state ~= "here" then NS.Live.There(t.title) end
  t.state = "here"                                          -- (the town's round reads it: you got there)
  N.Stop(t.title .. ": you are there")
end
--- One look, N.EVERY s, only on a trip.
function N.Arrive(t)
  t.state = "here"
  N.Sound("here")
  labOff()
  if NS.NavHud then NS.NavHud.On(false) end
  dirty(true)
end
function N.Tick()
  local t = N.trip
  if not (t and t.at) or N.Ghost(t) then return end
  local T0 = now()
  if t.kind == "node" and NS.NavLuck then NS.NavLuck.Walk(t, T0) end
  if t.nextAt then if T0 >= t.nextAt then N.Aim(N.Next()) end return end
  N.Berth(t, T0)
  local hand = t.thing.hand                                  -- (a quest to hand in: over when it is handed in, not when you stand there)
  local inst = select(3, Q.Me())
  if not inst and t.thing.door and ask(rawget(_G, "IsInInstance")) then N.Stop() return end      -- (through the door)
  if inst and inst ~= t.inst then                            -- (landed, hearthed, summoned: the way from here)
    if t.state == "here" and not hand then N.Stop() return end
    if t.order then N.Start() end
    N.Aim(N.Next())
    return
  end
  local d = Q.Far(t.at)
  if not d then return end
  if t.at.dock and t.at.dock.fly then return N.Wing(t, d) end
  if NS.NavFly.Up() then return end                          -- (over it is not at it: a flight ends no stop)
  if t.at.dock then return N.Dock(t, d, T0) end
  if t.kind == "place" then
    if t.state ~= "here" and d <= (t.thing.door and NS.NavDoors.HERE or N.HERE) then
      N.Arrive(t)
    elseif t.state == "here" and d > 60 then
      if hand then                                           -- (went off without handing it in: the arrow again)
        N.Aim(t.goal)
        if N.DB().hud and NS.NavHud then NS.NavHud.On(true) end
      else N.Stop() end
    elseif t.state == "go" then N.Nearer(t, T0) end
    return
  end
  if t.kind ~= "node" then                                  -- (a mob's spot: you are there, NEXT is yours)
    local at = d <= N.CLOSE and "spot" or t.state == "spot" and d > 40 and "go" or t.state
    if at ~= t.state then t.state = at dirty(true) end
    return
  end
  if t.seen then N.See() end
  if t.seen then
    if t.lost and T0 - t.lost >= N.GONE then
      -- out of sight: used up if you stood at it (an item's goes by the bags, N.Bags; this is one that gives something else)
      local g, one = t.seen, N.Of(t)
      one = one and one[1]
      local item = t.item or one and one.item
      t.seen, t.lost, t.seenOf = nil, nil, nil
      if d <= N.CLOSE then
        t.used = g
        if not item then mine(t, one) end
        N.On(item and "empty" or "got")
      elseif t.at.wild then N.On()                           -- (only its sight said where: gone, so on)
      else t.state = "go" t.near = nil dirty(true) end
    end
    return
  end
  -- (in a fight too: Arn, 23 Dec, mobs on him at a bare spot, "it wont update to the next node in combat". Only with the client's eyes
  -- really open: a trip begun in a fight cannot open them before its end. Wrong after all = N.BACK, like anywhere.)
  local fight = fighting()
  if d <= N.LOOK and not (fight and tostring(getCV("SoftTargetInteract")) ~= CV.SoftTargetInteract) then
    t.near = t.near or T0
    if T0 - t.near >= (fight and N.WAIT_FIGHT or N.WAIT) - 0.001 then
      N.See()                                                -- (named before this was the stop: no event tells of it now)
      if not t.seen and N.trip == t then N.On("empty") end
    end
  else t.near = nil end
end

N.EVENTS = { "PLAYER_SOFT_INTERACT_CHANGED", "BAG_UPDATE_DELAYED", "PLAYER_REGEN_ENABLED", "MAIL_SHOW", "MERCHANT_SHOW", "BANKFRAME_OPENED", "AUCTION_HOUSE_SHOW", "TAXIMAP_OPENED", "PET_STABLE_SHOW", "TRAINER_SHOW", "GOSSIP_SHOW" }
function N.OnEvent(_, ev)
  if ev == "PLAYER_SOFT_INTERACT_CHANGED" then N.See()
  elseif ev == "BAG_UPDATE_DELAYED" then N.Bags()
  elseif N.OPENS[ev] then N.Opened(ev)
  elseif ev == "PLAYER_REGEN_ENABLED" then
    if N.eyesLater then N.Eyes(N.eyesLater[1]) end
    if not N.trip and not N.eyesLater then N.ev:UnregisterEvent("PLAYER_REGEN_ENABLED") end
  end
end
function N.Listen(on)
  if NS.Live then NS.Live.Trip(on) end                       -- (the phone's pill: the way while this app is not in front)
  ear()
  for _, e in ipairs(N.EVENTS) do
    if on then pcall(N.ev.RegisterEvent, N.ev, e)
    elseif not (e == "PLAYER_REGEN_ENABLED" and fighting()) then pcall(N.ev.UnregisterEvent, N.ev, e) end
  end
  local acc = 0
  N.ev:SetScript("OnUpdate", on and function(_, el)
    acc = acc + (el or 0)
    if acc < N.EVERY then return end
    acc = 0
    N.Tick()
  end or nil)
end

---------------------------------------------------------------------------------------------------------------------------------
-- THE SEARCH AS THE PAGE SEES IT
---------------------------------------------------------------------------------------------------------------------------------
function N.Remember(thing)
  local l = N.DB().lately
  for i = #l, 1, -1 do if l[i] == thing.title then table.remove(l, i) end end
  table.insert(l, 1, thing.title)
  while #l > N.LATELY do table.remove(l) end
end
--- THE LIST: what goes on the next trip together, as names. nil = none. The typed line is for the next one.
--- Put something on it: a name, or several of a line of "Lately".
function N.Add(words)
  N.list = N.list or {}
  for w in (tostring(words) .. ","):gmatch("%s*([^,]+),") do
    local there
    for _, x in ipairs(N.list) do there = there or x:lower() == w:lower() end
    if not there then N.list[#N.list + 1] = w end
  end
  N.words, N.said = nil, nil
  if NS.NavMarks then NS.NavMarks.Check() end
end
function N.Listed(name)
  for _, x in ipairs(N.list or {}) do if x:lower() == name:lower() then return true end end
  return false
end
--- What the page is about: the words typed, else the list.
function N.Asked() return N.words or N.list and table.concat(N.list, ", ") or "" end
--- CLEAR: the words first, then the list.
function N.Clear()
  if N.words then return N.Words("") end
  N.list, N.said = nil, nil
  if NS.NavMarks then NS.NavMarks.Check() end
end
--- One off the list, by its name; also in the middle of the trip: what was only its own goes, the rest keep their order and I my place.
function N.Off(name)
  local t = N.trip
  local th = t and t.thing or N.Found()[1]
  if not (th and th.parts) then return false end
  local was, left, names, gone = th.title, {}, {}, nil
  for _, p in ipairs(th.parts) do
    if p.title == name then gone = p.key else left[#left + 1] = p names[#names + 1] = p.title end
  end
  for _, w in ipairs(th.lost or {}) do if w ~= name and not t then names[#names + 1] = w end end
  if #left == 0 and t then return false end
  N.list, N.words, N.found = #names > 0 and names or nil, nil, nil
  if not (t and gone) then dirty(true) return true end
  local seen = {}
  local function without(l)
    local out = {}
    for _, p in ipairs(l) do
      if seen[p] == nil then
        local of = {}
        for _, k in ipairs(p.of or {}) do if k ~= gone then of[#of + 1] = k end end
        seen[p] = #of > 0
        if #of > 0 then p.of = of end
      end
      if seen[p] then out[#out + 1] = p end
    end
    return out
  end
  local spots, from = without(th.spots), without(t.from)
  if t.order then                                            -- (the place in the loop: just before the next one that stays)
    local i, dir = 0, t.dir or 1
    for j = 1, math.min(#t.order, t.i) do if seen[t.order[j]] then i = i + 1 end end
    if dir == -1 and not (t.order[t.i] and seen[t.order[t.i]]) then i = i + 1 end
    t.i = i
    t.order = without(t.order)
  end
  local new = Q.Set(left, nil, spots)
  t.thing, t.key, t.title, t.ids, t.from = new, new.key, new.title, new.ids, from
  t.spots = t.order or N.Kept(new.key, from)
  N.turn = N.turn + 1
  if t.waits then t.waits = N.Round(new, N.Kept(new.key, from), t.loop) end
  if NS.NavMap and NS.NavMap.thing == th then NS.NavMap.thing = new NS.NavMap.Paint() end
  local l = N.DB().lately                                    -- ("Lately" has it as I left it; "Herbs" stays, that is for another zone too)
  for i = #l, 1, -1 do if l[i] == was and was:find(",", 1, true) then table.remove(l, i) end end
  N.Remember(new)
  if #t.spots == 0 then N.Stop("No spot left") return true end
  local ours = t.goal and seen[t.goal]
  if t.goal and t.goal.wild then ours = has(t.goal, each(new.key)) end
  if t.body then t.after = t.after or not ours
  elseif not ours and not t.nextAt then N.Aim(N.Next()) end
  dirty(true)
  return true
end
--- What is found for the words typed (kept until they change, the names are read, or N.KEEP s went by: you moved).
N.KEEP = 20
function N.Found()
  local words = N.Asked()
  if words == "" then N.found = nil return {} end
  if not Q.Ready() then Q.Start(function() N.found = nil dirty(true) end, function() dirty() end) end
  local f = N.found
  if f and f.words == words and f.ready == Q.Ready() and now() - f.at < N.KEEP then return f.list end
  local set = f and f.words == words and f.ready == Q.Ready() and f.list[1]
  if set and set.parts and (not set.trade or set.map == Q.Zone() and set.skill == Q.Skill(Q.TRADES[set.trade].line)) then      -- (a list: the same spots, from where I am now)
    Q.Sort(set.spots)
    f.at = now()
    return f.list
  end
  N.found = { words = words, ready = Q.Ready(), at = now(), list = Q.Things(words) }
  N.found.none = Q.none
  return N.found.list
end
function N.Words(v) N.words = v ~= "" and v or nil N.pick, N.said = nil, nil end
function N.Hud(on)
  local db = N.DB()
  if on == nil then on = not db.hud end
  db.hud = on and true or false
  if NS.NavHud then NS.NavHud.On(db.hud and N.trip ~= nil and N.trip.state ~= "here") end
  if N.trip and N.trip.at and N.trip.state ~= "here" then labGoal(N.trip.at, N.Title()) end      -- (PathLab let its goal go with the pin)
  dirty(true)
  return db.hud
end

--- What Nav listens to while it is switched on: doors you walk through, quests you hand in, the inn you bind to, what you pick.
function N.Ears(on) for _, k in ipairs({ "NavDoors", "NavQuests", "NavHome", "NavLuck" }) do if NS[k] then NS[k].Listen(on) end end end

R:Register({
  name = "nav",
  desc = "type what you want and the phone takes you there: items on the ground, sellers, trainers, towns, and loops to farm",
  usage = "/bist nav [what you want, or several: dreamfoil, golden sansam | hud | end]",
  defaults = { hud = true },
  defaultOff = true,
  options = {
    { kind = "toggle", label = "line on the ground", help = "Two faint lines on the ground that lead to the next spot. Off: only the phone's arrow, and nothing is drawn.",
      get = function(db) return db.hud ~= false end, set = function(_, v) N.Hud(v and true or false) end },
    { kind = "toggle", label = "arrows on the ground", help = "Bold arrows in the middle of the way instead of the two faint lines beside it.",
      get = function(db) return db.arrows and true or false end, set = function(db, v) db.arrows = v and true or nil end },
    { kind = "toggle", label = "sounds", help = "A raid warning when it is really there, a chime when you pick it up, a tick when a spot is empty, a ping when you arrive. They follow the game's effects volume.",
      get = function(db) return db.sound ~= false end, set = function(db, v) if v then db.sound = nil N.Sound("seen") else db.sound = false end end },
  },
  OnLogin = function()
    local db, T1 = N.DB(), wall()
    N.looked = {}
    for k, at in pairs(type(db.looked) == "table" and db.looked or {}) do
      if type(at) == "number" and at <= T1 and T1 - at < N.AGAIN then N.looked[k] = at end
    end
    db.looked = N.looked
    -- (a /reload in the middle of a trip: your own setting and waypoint back)
    N.Eyes(false, true)
    N.Ears(true)
    if NS.NavHud then NS.NavHud.PinOff() end
    local k, C = db.trip, rawget(_G, "C_Timer")
    db.trip = nil
    if type(k) == "table" and type(k.at) == "number" and T1 - k.at >= 0 and T1 - k.at < N.RELOAD and k.who == ask(rawget(_G, "UnitGUID"), "player") and C then
      C.After(N.RESUME, function() N.Resume(k) end)
    end
  end,
  OnLogout = function() if NS.NavLuck then NS.NavLuck.Over() end N.Keep() N.EyesShut() end,
  OnEnable = function() N.Ears(true) end,
  OnDisable = function() if N.trip then N.Stop(nil, true) end if NS.NavMarks then NS.NavMarks.Check() end if NS.NavMap then NS.NavMap.Close() end N.Ears(false) end,
  OnSlash = function(_, _, args)
    local a = tostring(args or ""):gsub("^%s+", ""):gsub("%s+$", "")
    local low = a:lower()
    if low == "hud" then return NS.Print("nav: the line on the ground is %s", N.Hud() and "on" or "off") end
    if low == "end" or low == "stop" then if N.trip then N.Stop() end return NS.Print("nav: ended") end
    if low == "skip" then return N.On() end
    if a ~= "" then N.Words(a) end
    if not (NS.DeckPages and NS.DeckPages.OpenApp("nav")) then NS.Print("nav: switch the phone on first (/bist on deck)") end
  end,
})
