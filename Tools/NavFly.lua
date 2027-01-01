-- BiSTools / Tools / NavFly.lua - FLIGHTS (NS.NavFly = Fl, 24 Dec 2026; Arn at the Crossroads, 5,136 yards from Winterspring: "from here it should
-- suggest the windrider to org" - "3 min flight timer is shorter than the 15 min cooldown").
--
-- A flight = ride to a flight master, fly, ride on from the flight point where you land. It is one of the ways of NavHome (Hm.For), weighed in the
-- same coin: minutes. FLY sends the arrow to the flight master; taking off gives it the goal back. You pick the flight on the game's own map.
-- WHICH POINTS ARE YOURS: the game's list for each zone map (isUndiscovered). What the flight master's own map does not offer is not offered
-- again until the next login (Fl.no). HOW LONG: nobody tells. Fl.LIFT + yards / Fl.SPEED in a straight line, fitted to 164 flights Arn's
-- two accounts really took (BiS Shell timed them): half of them within a fifth.
local _, NS = ...
local Q = NS.NavFind
local Fl = { no = {} }
NS.NavFly = Fl
local ask, plain, xy = Q.ask, Q.plain, Q.xy

Fl.SPEED, Fl.LIFT = 20, 16   -- yards a second as the crow flies, s for the way up and down
Fl.TALK = 10                 -- s at the flight master
Fl.NEAR = 3                  -- flight masters near you that are weighed
Fl.KEEP = 60                 -- s the list of points is kept
Fl.SHORT = 1000              -- yards: shorter than this nobody flies

local function G(n) return rawget(_G, n) end
local function now() return ask(G("GetTime")) or 0 end

--- In the air right now?
function Fl.Up() return ask(G("UnitOnTaxi"), "player") == true end
function Fl.Time(yards) return Fl.LIFT + yards / Fl.SPEED end
--- Your flight points: { id, full = "Orgrimmar, Durotar", name = "Orgrimmar", p = its place }.
function Fl.Points()
  local k = Fl.kept
  if k and now() - k.at < Fl.KEEP and now() >= k.at then return k.list end
  local C, out, seen = G("C_TaxiMap"), {}, {}
  local side = ask(G("UnitFactionGroup"), "player")
  local mine = side == "Horde" and 1 or side == "Alliance" and 2 or -1
  for _, z in ipairs((Q.Zones())) do
    local l = ask(C and C.GetTaxiNodesForMap, z.id)
    for _, t in ipairs(type(l) == "table" and l or {}) do
      if type(t) == "table" then
        local full, id, f = plain(t.name), plain(t.nodeID), plain(t.faction)
        local x, y = xy(t.position)
        if type(full) == "string" and id and plain(t.isUndiscovered) == false and (f == 0 or f == mine) and type(x) == "number" and type(y) == "number" then
          local was, fit = seen[id], Q.Fits(full, z, x, y)
          local p = (not was or fit > was.fit) and Q.Spot(z.id, x, y)
          if p and was then was.p, was.fit = p, fit
          elseif p then
            was = { id = id, full = full, name = full:match("^([^,]+)") or full, p = p, fit = fit }
            seen[id], out[#out + 1] = was, was
          end
        end
      end
    end
  end
  Fl.kept = { at = now(), list = out }
  return out
end

--- Where a flight should bring you, on the continent you are on: the goal itself, else the docks that lead to it: { spot, yards that are left there }.
local function targets(p, inst)
  if p.inst == inst then return { { p, 0 } } end
  local out = {}
  for _, k in ipairs(Q.Docks()) do
    if k.at.inst == inst then
      local d = NS.NavHome.Road(p, k.to)
      if d then out[#out + 1] = { k.at, d + Q.RIDE } end
    end
  end
  return out
end
--- The best flight to a place: { a, b (flight points), secs in the air }, and what it costs in ridden yards. nil = none.
function Fl.Best(p, from)
  local n, w, inst
  if from then n, w, inst = from.n, from.w, from.inst else n, w, inst = Q.Me() end
  if not n then return nil end
  local near, all = {}, {}
  for _, t in ipairs(Fl.Points()) do
    if t.p.inst == inst then
      all[#all + 1] = t
      near[#near + 1] = { t = t, d = Q.Yards(t.p, n, w) }
    end
  end
  if #all < 2 then return nil end
  table.sort(near, function(a, b) if a.d ~= b.d then return a.d < b.d end return a.t.id < b.t.id end)
  local goals, pace = targets(p, inst), NS.NavHome.PACE
  if #goals == 0 then return nil end
  local best, cost
  for _, b in ipairs(all) do
    local rest
    for _, g in ipairs(goals) do local d = Q.Yards(g[1], b.p.n, b.p.w) + g[2] if not rest or d < rest then rest = d end end
    for i = 1, math.min(Fl.NEAR, #near) do
      local a = near[i].t
      local air = a ~= b and not Fl.no[b.full] and Q.Yards(b.p, a.p.n, a.p.w) or 0
      if air >= Fl.SHORT then
        local secs = Fl.Time(air)
        local c = near[i].d + (secs + Fl.TALK) * pace + rest
        if not cost or c < cost then best, cost = { a = a, b = b, secs = secs }, c end
      end
    end
  end
  return best, cost
end

--- The flight master's map is open: does he fly there? Answers false when he does not (remembered), nil when the map says nothing we can read.
function Fl.Offers(fly)
  local many = ask(G("NumTaxiNodes"))
  if type(many) ~= "number" or many < 1 then return nil end
  local here, there, any
  for i = 1, many do
    local name, kind = ask(G("TaxiNodeName"), i), ask(G("TaxiNodeGetType"), i)
    if type(name) == "string" and type(kind) == "string" then
      if kind == "CURRENT" then here = name end
      if kind == "REACHABLE" then any = true if name == fly.b.full then there = true end end
    end
  end
  if there then return true end
  if not (any and here) then return nil end
  Fl.no[fly.b.full] = true
  return false
end
