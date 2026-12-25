-- BiSTools / Tools / NavQuests.lua - QUESTS TO HAND IN (NS.NavQuests, 24 Dec 2026; Arn, six finished Craftsman's Writs in his log: "need helper
-- to navigate me to these" - "maybe in nav a quest turn in").
--
-- WHICH: every quest of your log the game calls ready (Tq.Finished; the town card asks it too).
-- WHERE, the first that knows: QuestieDB (its "finishedBy": people, and things on the ground), the game's own next point (C_QuestLog.GetNextWaypoint,
--   UNVERIFIED live), where you handed the same quest in before (db.takers: kept only when Questie does not know). A writ has a customer of its own,
--   anywhere in the world: six writs were six places on both continents.
-- ONE PERSON = ONE STOP, whatever number of quests. GO on one = that one. GO TO ALL = the round: the nearest by the best road (rides and a ready way
--   home counted in, NavHome.lua), the next as soon as all of this person's are handed in. Put down somewhere else (a hearth, a summon) = it
--   looks again which is nearest. SKIP = not this one. END, or going anywhere else with Nav, ends it. A /reload does not.
-- We never talk to anybody and hand nothing in. LEAN: one event while Nav is on (a quest handed in), three more on a round; no ticker.
local _, NS = ...
local Q = NS.NavFind
local Tq = { LOG = 100, KEEP = 5, LOOK = 0.5, BETTER = 0.7, TAKERS = 200, takers = {} }
NS.NavQuests = Tq
local ask = Q.ask
local NPC, OBJECT = 2, 3                                    -- (NavFind's kinds)

local function G(n) return rawget(_G, n) end
local function now() return ask(G("GetTime")) or 0 end
local function dirty() if NS.Nav then NS.Nav.Dirty(true) end end
local function later(s, fn) local T = G("C_Timer") if T and T.After then T.After(s, fn) else fn() end end

--- { { id, title }, ... }: finished, not handed in.
function Tq.Finished()
  local L, out = G("C_QuestLog"), {}
  if not (L and L.GetInfo) then return out end
  for i = 1, math.min(Tq.LOG, tonumber((ask(L.GetNumQuestLogEntries))) or 0) do
    local q = ask(L.GetInfo, i)
    if type(q) == "table" then
      local id, title, head = ask(function() return q.questID, q.title, q.isHeader end)
      id = not head and tonumber(id)
      if id and id > 0 and (ask(L.ReadyForTurnIn, id) == true or ask(L.IsComplete, id) == true) then out[#out + 1] = { id = id, title = type(title) == "string" and title or "Quest" } end
    end
  end
  return out
end
--- "Craftsman's Writ: Soul Pouch" -> "Soul Pouch" (the list says it is a quest).
function Tq.Short(title) return title:match("^.-Writ:%s*(.+)$") or title end

local function takers() local db = NS.Nav.DB() db.takers = type(db.takers) == "table" and db.takers or {} return db.takers end
--- Who takes it, by Questie: { { kind, id }, ... }, your side's.
function Tq.Takers(id)
  local t = Tq.takers[id]
  if t then return t end
  t = {}
  local f = Q.Quest(id, "finishedBy")
  if type(f) == "table" then
    for _, npc in ipairs(type(f[1]) == "table" and f[1] or {}) do
      if type(Q.Get(NPC, npc, "friendlyToFaction")) ~= "string" or Q.Mine(npc) then t[#t + 1] = { NPC, npc } end
    end
    for _, o in ipairs(type(f[2]) == "table" and f[2] or {}) do t[#t + 1] = { OBJECT, o } end
  end
  if Q.Lib() then Tq.takers[id] = t end
  return t
end
--- Where one is handed in: a Nav thing, or nil (and the name of who takes it, when only that is known).
function Tq.Place(id)
  local name
  for _, k in ipairs(Tq.Takers(id)) do
    local spots = Q.Spots(k[1], k[2])
    local n = Q.Get(k[1], k[2], "name")
    name = name or type(n) == "string" and n or nil
    if #spots > 0 then
      return { key = "hand" .. k[1] .. ":" .. k[2], title = type(n) == "string" and n or "Hand in", kind = "place", hand = true, npc = k[1] == NPC and k[2] or nil, obj = k[1] == OBJECT and k[2] or nil, spots = spots }
    end
  end
  local m, x, y
  local L = G("C_QuestLog")
  m, x, y = ask(L and L.GetNextWaypoint, id)
  if type(m) ~= "number" or type(x) ~= "number" or type(y) ~= "number" then
    local k = takers()[id]
    if type(k) == "table" then m, x, y, name = k[1], k[2], k[3], k[4] or name else m = nil end
  end
  local p = m and Q.Spot(m, x, y)
  if p then return { key = "hand:" .. id, title = name or "Hand in", kind = "place", hand = true, spots = { p } } end
  return nil, name
end

--- The stops, nearest first: { key, title, thing, quests = { title, ... }, cost }, and the quests nobody has a place for.
function Tq.List(fresh)
  local k = Tq.kept
  if k and not fresh and now() - k.at < Tq.KEEP and now() >= k.at then return k.list, k.lost end
  local by, list, lost = {}, {}, {}
  for _, q in ipairs(Tq.Finished()) do
    local thing, name = Tq.Place(q.id)
    if thing then
      local s = by[thing.key]
      if not s then
        Q.Sort(thing.spots)
        s = { key = thing.key, title = thing.title, thing = thing, quests = {}, cost = NS.NavHome.Cost(thing.spots[1]) }
        by[s.key] = s
        list[#list + 1] = s
      end
      s.quests[#s.quests + 1] = q.title
    else lost[#lost + 1] = { title = q.title, name = name } end
  end
  table.sort(list, function(a, b)
    if (a.cost ~= nil) ~= (b.cost ~= nil) then return a.cost ~= nil end
    if a.cost and a.cost ~= b.cost then return a.cost < b.cost end
    return a.key < b.key
  end)
  Tq.kept = { at = now(), list = list, lost = lost }
  return list, lost
end
--- What the search answers for "quests", "turn in", "hand in".
function Tq.Thing() return { key = "service:quests", title = "Quests to hand in", kind = "list", quests = true } end

---------------------------------------------------------------------------------------------------------------------------------
-- THE WAY
---------------------------------------------------------------------------------------------------------------------------------
local function names(s)
  local out = {}
  for i, t in ipairs(s.quests) do out[i] = Tq.Short(t) end
  return #out > 3 and #out .. " quests" or table.concat(out, ", ")
end
Tq.Names = names
--- To this one. Answers false when Nav has no spot for it (your circles).
function Tq.Go(s, round)
  Tq.trip, Tq.key, Tq.round = s.thing, s.key, round or nil
  if not NS.Nav.Go(s.thing) then Tq.trip, Tq.key, Tq.round = nil, nil, nil return false end
  local more = 0
  if round then for _, o in ipairs((Tq.List())) do if o.key ~= s.key and not round.skip[o.key] then more = more + 1 end end end
  NS.Nav.trip.note = "Hand in " .. names(s) .. (more > 0 and (". %d more after this"):format(more) or "")
  Tq.Listen(true)
  return true
end
--- The next of the round: the cheapest not skipped; none left = over.
function Tq.On()
  local r = Tq.round
  if not r then return false end
  for _, s in ipairs((Tq.List(true))) do
    if not r.skip[s.key] then
      if Tq.Go(s, r) then return true end
      r.skip[s.key] = true
      Tq.round = r
    end
  end
  return Tq.End(r.done > 0 and "All handed in" or "Nothing to hand in")
end
function Tq.Round() Tq.round = { skip = {}, done = 0 } return Tq.On() end
function Tq.Skip()
  local r = Tq.round
  if not r then return false end
  if Tq.key then r.skip[Tq.key] = true end
  r.left = true
  return Tq.On()
end
function Tq.End(words)
  if Tq.round and Tq.round.left and words then words = "Done, but for the ones you skipped" end
  local mine = NS.Nav.trip and NS.Nav.trip.thing == Tq.trip
  Tq.trip, Tq.key, Tq.round = nil, nil, nil
  Tq.Listen(true)
  if mine then NS.Nav.Stop(words) else NS.Nav.said = words or NS.Nav.said end
  dirty()
  return false
end
--- Nav stopped that trip (END, another place): the round is over with it. (On the way to the next stop Tq.trip is that one already.)
function Tq.Over(thing)
  if thing ~= Tq.trip then return end
  Tq.trip, Tq.key, Tq.round = nil, nil, nil
  Tq.Listen(true)
end
--- Taken up after a /reload (Nav resumed the trip): the same round.
function Tq.Take(round)
  local t = NS.Nav.trip
  if not (t and t.thing.hand) then return end
  Tq.trip, Tq.key = t.thing, t.key
  Tq.round = type(round) == "table" and { skip = type(round.skip) == "table" and round.skip or {}, done = tonumber(round.done) or 0, left = round.left } or nil
  Tq.Listen(true)
end

--- The log changed: is this stop done?
function Tq.Look()
  Tq.due = nil
  Tq.kept = nil
  if not Tq.trip then return dirty() end
  for _, s in ipairs((Tq.List(true))) do if s.key == Tq.key then return dirty() end end
  if not Tq.round then return Tq.End("Handed in") end
  Tq.round.done = Tq.round.done + 1
  Tq.On()
end
--- You are somewhere else all of a sudden: is another one much nearer now?
function Tq.Again()
  Tq.moved = nil
  local t, r = NS.Nav.trip, Tq.round
  if not (r and t and t.thing == Tq.trip) or t.state == "here" or t.body or NS.NavFly.Up() then return end
  local best, mine
  for _, s in ipairs((Tq.List(true))) do
    if s.key == Tq.key then mine = s elseif not best and not r.skip[s.key] then best = s end
  end
  if best and best.cost and mine and (not mine.cost or best.cost < mine.cost * Tq.BETTER) then Tq.Go(best, r) end
end
function Tq.Learn(id)
  if type(id) ~= "number" then return end
  for _, k in ipairs(Tq.Takers(id)) do if #(Q.Spots(k[1], k[2])) > 0 then return end end
  if not Q.Lib() then return end                            -- (not switched on: it may well know)
  local m, x, y = Q.Here()
  if not m then return end
  local l, many = takers(), 0
  for _ in pairs(l) do many = many + 1 end
  if many >= Tq.TAKERS and not l[id] then return end
  local name = ask(G("UnitName"), "questnpc") or ask(G("UnitName"), "npc")
  l[id] = { m, x, y, type(name) == "string" and name or nil }
end
function Tq.OnEvent(_, ev, id)
  if ev == "QUEST_TURNED_IN" then Tq.Learn(ask(function() return id end)) end
  if ev == "QUEST_TURNED_IN" or ev == "QUEST_REMOVED" then
    if not Tq.due then Tq.due = true later(Tq.LOOK, Tq.Look) end
  elseif not Tq.moved then Tq.moved = true later(1, Tq.Again) end
end
function Tq.Listen(on)
  if not Tq.ev then
    if not on then return end
    Tq.ev = CreateFrame("Frame")
    Tq.ev:SetScript("OnEvent", Tq.OnEvent)
  end
  Tq.ev:UnregisterAllEvents()
  if on then pcall(Tq.ev.RegisterEvent, Tq.ev, "QUEST_TURNED_IN") end
  if on and Tq.trip then pcall(Tq.ev.RegisterEvent, Tq.ev, "QUEST_REMOVED") end
  if on and Tq.round then for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA" }) do pcall(Tq.ev.RegisterEvent, Tq.ev, e) end end
end
