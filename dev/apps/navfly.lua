-- dev/apps/navfly.lua - flights (Tools/NavFly.lua, 24 Dec 2026): offered when they save minutes, before a cooldown you would wait for; FLY = the
-- arrow to the flight master, the goal back once you are in the air; a flight he does not offer is not offered again.
return function(H)
  local ok, NS, R, E = H.ok, H.NS, H.R, _G
  local N, Q, Hm, Fl, Tq, LV = NS.Nav, NS.NavFind, NS.NavHome, NS.NavFly, NS.NavQuests, NS.Live
  local p = H.Page("nav").page
  local names = { "GetTime", "C_Timer", "C_TaxiMap", "C_Item", "C_Container", "C_Spell", "IsPlayerSpell", "IsSpellKnown", "GetBindLocation", "UnitOnTaxi", "UnitIsGhost", "UnitFactionGroup", "issecretvalue", "PathlabAPI", "InCombatLockdown",
    "GetPlayerFacing", "PlaySound", "NumTaxiNodes", "TaxiNodeName", "TaxiNodeGetType", "IsPlayerMoving" }
  local keep, Q0 = {}, {}
  for _, n in ipairs(names) do keep[n] = rawget(E, n) end
  for _, k in ipairs({ "Me", "Rect", "MapName", "Towns", "Zones", "Docks", "Trade", "Lib", "Ready" }) do Q0[k] = Q[k] end
  local db = N.DB() local inns, hud = db.inns, db.hud db.inns, db.hud = nil, false
  local was = R:Enabled("nav") R:SetEnabled("nav", true) N.Stop(nil, true) N.looked, N.words = {}, nil

  -- maps 1000 x 1000 in a row to the west: 1 Barrens at 0, 2 Durotar at -3000, 3 Winterspring at -9000; 9 = over the sea
  local clock, me, air = 9000, { n = -500, w = -500, inst = 1 }, false
  local RECT = { { 1, 0 }, { 1, -3000 }, { 1, -9000 }, [9] = { 0, 0 } }
  E.GetTime = function() return clock end E.issecretvalue = function(v) return v == "secret" end E.PathlabAPI = nil E.C_Timer = { After = function() end }
  E.InCombatLockdown = function() return false end E.PlaySound = function() return true end E.UnitIsGhost = function() return false end E.GetPlayerFacing = function() return 0 end E.IsPlayerMoving = function() return true end
  E.UnitOnTaxi = function() return air end E.UnitFactionGroup = function() return "Horde" end
  Q.Me = function() return me.n, me.w, me.inst end Q.Rect = function(m) local r = RECT[m] return r and { inst = r[1], n = 0, w = r[2], dn = -1000, dw = -1000 } or nil end
  Q.MapName = function(m) return ({ "Barrens", "Durotar", "Winterspring", [9] = "Steppes" })[m] end Q.Zones = function() return { { id = 1 }, { id = 2 }, { id = 3 }, { id = 9 } }, {} end
  Q.Lib = function() return {} end Q.Ready = function() return true end Q.Trade = function() return {} end Q.Towns = function() return { { name = "Orgrimmar", spot = Q.Spot(2, 0.5, 0.5) } } end
  Q.Docks = function() local a, b = Q.Spot(2, 0.5, 0.1), Q.Spot(9, 0.1, 0.1) a.dock = { kind = "zeppelin", toName = "the Steppes" } return { { stop = a.dock, at = a, to = b } } end
  local NODES = { [1] = { { 1, "Crossroads, The Barrens", 0.5, 0.6 }, { 5, "Ratchet, The Barrens", 0.9, 0.5, 0 }, { 7, "Theramore, Dustwallow", 0.5, 0.5, 2 } }, [2] = { { 2, "Orgrimmar, Durotar", 0.5, 0.5 }, { 1, "Crossroads, The Barrens", 0.1, 0.1 } },
    [3] = { { 3, "Everlook, Winterspring", 0.6, 0.4, 0, true } }, [9] = { { 9, "Flame Crest, Steppes", 0.6, 0.4 } } }
  local asked = 0
  E.C_TaxiMap = { GetTaxiNodesForMap = function(m) asked = asked + 1 local out = {} for _, x in ipairs(NODES[m] or {}) do out[#out + 1] = { nodeID = x[1], name = x[2], position = { x = x[3], y = x[4] }, faction = x[5] or 1, isUndiscovered = x[6] or false } end return out end }
  local items, known, cd = {}, {}, {}
  E.C_Item = setmetatable({ GetItemCount = function(i) return items[i] or 0 end }, { __index = keep.C_Item }) E.C_Container = setmetatable({ GetItemCooldown = function() return 0, 0, 1 end }, { __index = keep.C_Container })
  E.C_Spell = setmetatable({ GetSpellName = function() return "Astral Recall" end, GetSpellCooldown = function(s) return { startTime = cd[s] and cd[s][1] or 0, duration = cd[s] and cd[s][2] or 0 } end }, { __index = keep.C_Spell })
  E.IsPlayerSpell = function(s) return known[s] == true end E.IsSpellKnown = E.IsPlayerSpell E.GetBindLocation = function() return "Orgrimmar" end
  local function fresh() Hm.kept, Fl.kept = nil, nil end
  local function at(m, x, y) local s = Q.Spot(m, x, y) me.n, me.w, me.inst = s.n, s.w, s.inst clock = clock + 6 Hm.kept = nil end
  local function key(word) for _, k in ipairs(p.keys()) do if k.word == word then return k end end end
  local goal = Q.Spot(3, 0.6, 0.5) goal.id = 13
  local function go() N.Go({ key = "zel", title = "Zelizax", kind = "place", npc = 13, spots = { goal } }) end

  -- WHICH, HOW LONG
  fresh() at(1, 0.5, 0.5)
  local l = Fl.Points() ok(#l == 4, "yours: found, your side's or neutral; one on two maps counts once", #l) asked = 0 Fl.Points() ok(asked == 0, "kept") clock = clock + Fl.KEEP Fl.Points() ok(asked == 4, "asked again after a while", asked)
  ok(math.abs(Fl.Time(2729) - 152) < 3, "Orgrimmar to the Crossroads: some two and a half minutes", Fl.Time(2729))
  local f, c = Fl.Best(goal) ok(f.a.name == "Crossroads" and f.b.name == "Orgrimmar", "Arn at the Crossroads: to Orgrimmar", f and f.b.name)
  ok(math.abs(c - (100 + (Fl.Time(Q.Yards(f.b.p, f.a.p.n, f.a.p.w)) + Fl.TALK) * Hm.PACE + Q.Yards(goal, f.b.p.n, f.b.p.w))) < 1 and c < Hm.Road(goal), "the ride there, the air, the ride on", c)
  local x = Hm.For(goal) ok(#x == 1 and x[1].way.key == "fly" and Hm.Words(x[1]):find("^Flight to Orgrimmar saves about %d+ min$"), "said", x[1] and Hm.Words(x[1]))
  NODES[3][1][6] = false fresh() ok(Fl.Best(goal).b.name == "Everlook", "Everlook found: straight there") NODES[3][1][6] = "secret" fresh() ok(Fl.Best(goal).b.name == "Orgrimmar", "a hidden answer is no yes") NODES[3][1][6] = true fresh()
  ok(#Hm.For(Q.Spot(1, 0.5, 0.9)) == 0, "down the road: no flight") at(2, 0.5, 0.45) ok(Fl.Best(goal) == nil or #Hm.For(goal) == 0, "from Orgrimmar nothing is nearer: none") at(1, 0.5, 0.5)
  f = Fl.Best(Q.Spot(9, 0.5, 0.5)) ok(f and f.b.name == "Orgrimmar", "over the sea: to the city with the zeppelin", f and f.b.name)

  -- AGAINST THE COOLDOWNS
  known[556] = true cd[556] = { clock - 60, 900 } fresh() x = Hm.For(goal) ok(#x == 1 and x[1].way.key == "fly", "Recall in 14 minutes, a flight now: the flight alone", #x .. x[1].way.key)
  cd[556] = { clock - 750, 900 } fresh() x = Hm.For(goal) ok(#x == 1 and x[1].way.key == "fly", "Recall in two and a half minutes would still beat riding, the flight beats it: the flight alone", #x)
  cd = {} items[6948] = 1 fresh() x = Hm.For(goal) ok(#x == 2 and x[1].way.key == "recall" and x[2].way.key == "fly", "Recall ready: both, and his own spell before the stone", x[1].way.key .. " " .. (x[2] and x[2].way.key or "-")) known, items = {}, {} fresh()

  -- FLY
  go() ok(key("FLY") and key("FLY").fn and not key("FLY").item and key("END"), "FLY among the keys") ok(key("FLY").best and not key("END").best, "the quickest way glows") ok(p.hero().reels == true, "a number of yards: the wheel's secret is in it", p.hero().big)
  -- THE REELS (Arn: "use some of the images we made ... the potions herbs ranks")
  do
    local list, bad = BiSTheme.Deck.REELS(), nil
    for _, p in ipairs(list) do
      local f = io.open((p[1]:gsub("^Interface\\AddOns\\BiSTools\\", ""):gsub("\\", "/")) .. ".blp", "rb")
      if not f then bad = p[1] else f:close() end
      if p[2] and not (p[2] >= 0 and p[2] < p[3] and p[3] <= 1 and p[4] >= 0 and p[4] < p[5] and p[5] <= 1) then bad = p[1] .. " cut" end
    end
    ok(#list == 8 and not bad, "the reels: eight pictures, each one there", bad or #list)
    local was = _G.UnitFactionGroup
    _G.UnitFactionGroup = function() return "Alliance" end local a = BiSTheme.Deck.REELS()[8][1] _G.UnitFactionGroup = function() return "Horde" end local h = BiSTheme.Deck.REELS()[8][1] _G.UnitFactionGroup = was
    ok(a:find("ally%-14") and h:find("horde%-14"), "your own side's rank", a .. h)
  end H.Paint("nav", 1) key("FLY").fn()
  ok(N.trip.at.dock.fly and N.trip.goal == goal and N.Title() == "Flight to Orgrimmar" and Q.Far(N.trip.at) == 100, "the arrow goes to the flight master, the goal stays", N.Title())
  ok(not key("FLY") and key("RIDE") and p.say() == "Fly to Orgrimmar first" and p.boxes()[2][1] == "FLIGHT" and p.boxes()[2][2] == "~3 min", "RIDE instead, how long it flies", p.boxes()[2][2]) H.Paint("nav", 1)
  at(1, 0.5, 0.595) N.Tick() ok(N.trip.state == "dock" and p.hero().big == "Fly" and p.hero().small == "to Orgrimmar" and LV.TripLook().word == "Fly", "there: fly", N.trip.state) ok(p.hero().reels == nil, "no number there: no reels") H.Paint("nav", 1)
  at(1, 0.5, 0.5) N.Tick() ok(N.trip.state == "go" and N.trip.at.dock.fly, "walked off: the arrow again")
  key("RIDE").fn() ok(N.trip.at == goal and key("FLY"), "RIDE: straight there after all") key("FLY").fn()
  air = true at(1, 0.9, 0.5) N.Tick() ok(N.trip.at == goal and N.trip.state == "go" and not key("FLY") and not key("RIDE") and p.kicker() == "IN THE AIR", "off: the goal has the arrow, nothing to press", N.Title()) H.Paint("nav", 1)
  at(3, 0.6, 0.5) N.Tick() ok(N.trip and N.trip.state == "go", "over it is not at it") at(2, 0.5, 0.5) air = false N.Tick() ok(N.trip.at == goal and p.kicker() == "ON THE WAY" and not key("FLY"), "landed: on by horse")
  -- put somewhere else on the way to him
  at(1, 0.5, 0.5) key("FLY").fn() N.Tick() at(3, 0.1, 0.5) N.Tick() ok(N.trip.at == goal, "hearthed instead: the goal again")
  -- his map
  at(1, 0.5, 0.5) key("FLY").fn() local open = { { "Crossroads, The Barrens", "CURRENT" }, { "Orgrimmar, Durotar", "REACHABLE" } }
  E.NumTaxiNodes = function() return #open end E.TaxiNodeName = function(i) return open[i][1] end E.TaxiNodeGetType = function(i) return open[i][2] end
  N.OnEvent(nil, "TAXIMAP_OPENED") ok(N.trip and N.trip.at.dock.fly.b.name == "Orgrimmar", "he flies there: nothing changes")
  open[2] = { "Ratchet, The Barrens", "REACHABLE" } N.OnEvent(nil, "TAXIMAP_OPENED") ok(N.trip.at == goal or N.trip.at.dock.fly.b.name ~= "Orgrimmar", "he does not: not that one") ok(Fl.no["Orgrimmar, Durotar"], "remembered") Fl.no = {}
  fresh() N.Aim(goal) N.Fly() open = { { "Crossroads, The Barrens", "CURRENT" }, { "Somewhere", "NONE" } } N.OnEvent(nil, "TAXIMAP_OPENED") ok(N.trip.at.dock and N.trip.at.dock.fly.b.name == "Orgrimmar" and next(Fl.no) == nil, "a map that says nothing changes nothing")
  -- a round is not sorted anew while the zones fly by
  local again, list = 0, Tq.List Tq.List = function(...) again = again + 1 return list(...) end Tq.round, Tq.trip = { skip = {}, done = 0 }, N.trip.thing air = true Tq.Again() ok(again == 0, "in the air the round stays as it is", again) air = false Tq.Again() ok(again == 1) Tq.List = list Tq.round, Tq.trip = nil, nil
  -- from the list
  N.Stop() fresh() N.found = { words = "zel", ready = Q.Ready(), at = clock, list = { { key = "zel", title = "Zelizax", kind = "place", npc = 13, spots = { goal }, score = 100 } } } N.words = "zel"
  local row for _, r in ipairs(p.rows(1)) do if r.text == "Flight" then row = r end end ok(row and row.act.word == "GO" and row.sub:find("^to Orgrimmar, saves"), "among the quicker ways of a place", row and row.sub) H.Paint("nav", 1)
  row.act.fn() ok(N.trip and N.trip.title == "Zelizax" and N.trip.at.dock and N.trip.at.dock.fly, "GO: the trip, by the flight master")
  -- what a paint costs
  local many, best = 0, Fl.Best Fl.Best = function(...) many = many + 1 return best(...) end for _ = 1, 40 do p.rows(1) p.keys() p.say() p.boxes() end ok(many <= 1, "forty paints: weighed once", many) Fl.Best = best

  N.Stop(nil, true) H.Dk.Hide() db.inns, db.hud, db.trip = inns, hud, nil N.looked, N.said, N.words, N.found = {}, nil, nil, nil
  for k2, v in pairs(Q0) do Q[k2] = v end Hm.kept, Fl.kept, Fl.no, Tq.kept = nil, nil, {}, nil
  for _, n in ipairs(names) do E[n] = keep[n] end
  R:SetEnabled("nav", was)
end
