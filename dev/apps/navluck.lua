-- dev/apps/navluck.lua - what grew where (Tools/NavLuck.lua, 26 Dec 2026): what counts as picked, seen, empty and as a look, and above all what does NOT;
-- the merging of spots, the number and what it stands on, the old ones fading, the words on the page, the switch, forgetting, the cap, the API's rows,
-- and the cost. Trips are real ones: Nav's own look every tenth of a second, a client that answers only what the real one would.
return function(H)
  local ok, NS, R, W = H.ok, H.NS, H.R, H.W
  local N, Q, M, L = NS.Nav, NS.NavFind, NS.NavMarks, NS.NavLuck
  local Cost, API = dofile("../_bisdev/dev/cost.lua"), BiSToolsAPI
  local E, p = _G, H.Page("nav").page
  local db, wasOn = N.DB(), R:Enabled("nav")
  R:SetEnabled("nav", true)
  local names = { "GetLibQuestieDB", "CreateVector2D", "C_Map", "C_TaxiMap", "UnitPosition", "UnitFactionGroup", "GetPlayerFacing", "GetServerTime", "UnitGUID", "C_Item", "C_CVar", "IsMounted",
    "GetUnitSpeed", "InCombatLockdown", "PathlabAPI", "C_SuperTrack", "UiMapPoint", "UnitClass", "issecretvalue", "debugprofilestop", "GetProfessions", "GetProfessionInfo", "GetNumLootItems",
    "GetLootSlotLink", "GetLootSourceInfo", "IsFishingLoot", "UnitIsDeadOrGhost", "UnitIsGhost", "UnitOnTaxi", "IsInInstance", "C_NamePlate", "UnitIsInInteractRange" }
  local keep, was = {}, {}
  for _, n in ipairs(names) do keep[n] = rawget(E, n) end
  for _, k in ipairs({ "hud", "marks", "cv", "skip", "lately", "sights", "spots", "spotsNow", "learn", "looked", "sound", "shown" }) do was[k] = db[k] end

  -- THE CLIENT: a zone of 1000 yards, me anywhere in it; a second one far off; an inside
  local SECRET = setmetatable({}, { __eq = function() error("secret") end, __lt = function() error("secret") end, __tostring = function() error("secret") end })
  E.issecretvalue = function(v) return rawequal(v, SECRET) end
  local ZONE = { [1423] = { "Eastern Plaguelands", 0, 0, 0 }, [1422] = { "Western Plaguelands", 0, 0, 1000 }, [1411] = { "Durotar", 1, 0, 0 } }
  local AREA = { [139] = "Eastern Plaguelands" }
  local vec = {} vec.__index = vec
  function vec:GetXY() return self.x, self.y end
  local function V(x, y) return setmetatable({ x = x, y = y }, vec) end
  E.CreateVector2D = V
  local me, here = { n = -900, w = -900, inst = 0 }, 1423
  E.C_Map = {
    GetWorldPosFromMapPos = function(m, v) local z = ZONE[m] if not z then return nil end return z[2], V(z[3] - v.y * 1000, z[4] - v.x * 1000) end,
    GetMapInfo = function(m) return ZONE[m] and { name = ZONE[m][1], mapID = m, mapType = 3 } or nil end, GetAreaInfo = function(a) return AREA[a] end,
    GetMapChildrenInfo = function(top) if top ~= 947 then return nil end local o = {} for id, z in pairs(ZONE) do o[#o + 1] = { mapID = id, name = z[1], mapType = 3 } end return o end,
    GetBestMapForUnit = function() return here end, CanSetUserWaypointOnMap = function() return true end, SetUserWaypoint = function() end, GetUserWaypoint = function() end, ClearUserWaypoint = function() end,
  }
  E.UiMapPoint = { CreateFromCoordinates = function(m, x, y) return { uiMapID = m, position = V(x, y) } end }
  E.C_SuperTrack, E.C_TaxiMap, E.PathlabAPI, E.C_NamePlate = { SetSuperTrackedUserWaypoint = function() end }, {}, nil, {}
  E.UnitPosition = function() if me.hidden then return nil end return me.n, me.w, 0, me.inst end
  E.GetPlayerFacing, E.IsMounted, E.GetUnitSpeed = function() return 0 end, function() return false end, function() return 0 end
  E.UnitFactionGroup, E.UnitClass = function() return "Horde", "Horde" end, function() return "Shaman", "SHAMAN", 7 end
  local T = 3000000
  E.GetServerTime = function() return math.floor(T + W.now) end
  E.InCombatLockdown = function() return W.combat end
  local dead, taxi, inside, guid, bags, cv = false, false, false, nil, {}, {}
  E.UnitIsDeadOrGhost, E.UnitIsGhost, E.UnitOnTaxi, E.IsInInstance = function() return dead end, function() return false end, function() return taxi end, function() return inside, inside and "party" or "none" end
  E.UnitGUID = function(u) if u == "softinteract" then return guid end if u == "player" then return "Player-1-1" end end
  E.C_Item = setmetatable({ GetItemCount = function(id) return bags[id] or 0 end }, { __index = keep.C_Item })
  E.C_CVar = { GetCVar = function(k) return cv[k] end, SetCVar = function(k, v) if W.combat then error("a fight") end cv[k] = tostring(v) return true end }
  local reach = false E.UnitIsInInteractRange = function(u) if type(u) ~= "string" then error("a unit") end return reach end
  local ms = 0 E.debugprofilestop = function() ms = ms + 0.02 return ms end
  local trades = { [182] = 300, [186] = 300 }
  E.GetProfessions = function() return 1, 2 end
  E.GetProfessionInfo = function(i) local line = i == 1 and 182 or 186 return "a trade", 1, trades[line], 300, 0, 0, trades[line] and line or nil, 0 end
  -- the loot window: { { item, guid }, ... }
  local loot, fishing = {}, false
  E.GetNumLootItems, E.IsFishingLoot = function() return #loot end, function() return fishing end
  E.GetLootSlotLink = function(i) return loot[i] and loot[i][1] and ("|cffffffff|Hitem:%d::::|h[x]|h|r"):format(loot[i][1]) or nil end
  E.GetLootSourceInfo = function(i) if type(i) ~= "number" or not loot[i] then error("a slot") end return loot[i][2], 1 end

  -- THE BOOK. Dreamfoil 176584 at (50,40) (50,30) (50,20) and one far off; silversage; a vein that is Rich Thorium for one spot and Small for another; a chest
  local ob = { [176584] = { name = "Dreamfoil", spawns = { [139] = { { 50, 40 }, { 50, 30 }, { 50, 20 }, { 5, 5 } } } }, [176586] = { name = "Mountain Silversage", spawns = { [139] = { { 50, 41 }, { 80, 80 } } } },
    [175404] = { name = "Rich Thorium Vein", spawns = { [139] = { { 20, 50 } } } }, [324] = { name = "Small Thorium Vein", spawns = { [139] = { { 20, 60 } } } }, [176213] = { name = "Blood of Heroes", spawns = { [139] = { { 70, 50 }, { 70, 60 } } } } }
  local BOOK = { Item = { [13463] = { name = "Dreamfoil", objectDrops = { 176584 } }, [13465] = { name = "Mountain Silversage", objectDrops = { 176586 } }, [10620] = { name = "Thorium Ore", objectDrops = { 175404, 324 } },
    [13500] = { name = "Blood of Heroes", objectDrops = { 176213 } } }, Npc = {}, Object = ob }
  local lib = {}
  for t, d in pairs(BOOK) do
    local ids = {} for id in pairs(d) do ids[#ids + 1] = id end table.sort(ids)
    lib[t] = { Get = function(id, f) return d[id] and d[id][f] end, GetAllIds = function() return ids end }
  end
  E.GetLibQuestieDB = function() return lib end
  Q.lib, Q.book, Q.zones, Q.zoneBy, Q.areas, Q.rects, Q.towns, Q.jobs = nil, nil, nil, nil, nil, nil, nil, {}
  N.list, N.words, N.found, N.looked, N.said = nil, nil, nil, {}, nil
  Q.Start() while Q.reading do Q.reader:GetScript("OnUpdate")(Q.reader, 0.01) end
  db.skip, db.lately, db.hud, db.marks, db.cv, db.sound = {}, {}, false, { on = false }, nil, false

  -- helpers
  local born = 0
  local function plant(id) born = born + 1 return ("GameObject-0-4000-0-1-%d-%010X"):format(id, born) end
  local function look(s) for _ = 1, math.max(1, math.floor((s or 0.1) / 0.1 + 0.5)) do W.now = W.now + 0.1 N.Tick() end end
  local function at(x, y) me.n, me.w = -y * 1000, -x * 1000 end      -- (a yard = 0.001)
  local function see(g) guid = g N.OnEvent(N.ev, "PLAYER_SOFT_INTERACT_CHANGED") end
  local function open(...) loot = { ... } L.ev:GetScript("OnEvent")(L.ev, "LOOT_READY") L.ev:GetScript("OnEvent")(L.ev, "LOOT_OPENED") loot = {} end
  local function thing(w) return Q.Things(w)[1] end
  local function book() local n = 0 for _, l in pairs(L.Book()) do n = n + #l end return n end
  local function row(node, y) for _, r in ipairs((API.NodeSpots(nil, node))) do if not y or math.abs(r.y - y) < 0.02 then return r end end end
  local function said(r) return r and ("picked %d seen %d empty %d looks %d"):format(r.picked, r.seen, r.empty, r.looks) or "no row" end
  local dream, thorium, blood = thing("dreamfoil"), thing("thorium ore"), thing("blood of heroes")
  local herbs = Q.Set({ Q.Node("dreamfoil"), Q.Node("mountain silversage") })
  --- A clean start: an empty book, the client's eyes proven, far from everything, and a trip.
  local function start(th, opts)
    N.Stop(nil, true) L.Forget() guid, W.combat, dead, taxi, inside, me.hidden, me.inst = nil, false, false, false, false, nil, 0
    N.looked, L.known, L.order, L.told = {}, {}, {}, nil db.sights, db.shown, bags, reach = { "5" }, nil, {}, false
    for k, v in pairs({ SoftTargetInteract = "1", SoftTargetInteractArc = "0", SoftTargetInteractRange = "10" }) do cv[k] = v end
    trades[182], trades[186], T = 300, 300, T + 100000
    if not th then return end
    at(0.5, 0.5) N.Go(th, opts) look(L.OPEN + 0.5)
    return N.trip
  end
  --- Come by a spot from outside, stand s seconds, go off again.
  local function pass(x, y, s, off) at(x, y + 0.05) look(0.2) at(x, y + (off or 0.004)) look(s or 0.6) at(x, y + 0.05) look(0.2) end
  local function later(s) T = T + s end

  ok(L.on and L.ev.events.LOOT_READY and L.ev.events.LOOT_OPENED, "Nav on: it hears the loot window")

  -- A HARVEST ------------------------------------------------------------------------------------------------------------------------
  do
    start() at(0.3, 0.3)
    local g = plant(176584)
    open({ 13463, g }, { 13467, g }) local r = row(176584)
    ok(book() == 1 and r and r.picked == 1 and r.looks == 0 and r.map == 1423 and r.x == 0.3 and r.y == 0.3 and r.name == "Dreamfoil", "picked without a trip: written down once, two slots and two events; and it is no look", said(r))
    ok(r.chance == nil and r.first == r.last and r.there == r.last, "one harvest: no number")
    open({ 13463, g }) ok(row(176584).picked == 1, "the same one opened again: still one")
    later(60) at(0.309, 0.3) open({ 13463, plant(176584) }) ok(book() == 1 and row(176584).picked == 2, "another one 9 yards from where I stood: the same place")
    local x = row(176584).x ok(x > 0.3 and x < 0.309, "whose middle moves a little", x)
    at(0.33, 0.3) open({ 13463, plant(176584) }) ok(book() == 2, "30 yards off: another place", book())
    at(0.3, 0.3) open({ 13465, plant(176586) }) ok(book() == 3, "another plant right beside it: its own place", book())
    -- what is not one
    local n = book()
    at(0.6, 0.6)
    open({ 13463, "Creature-0-4000-0-1-176584-0000000001" }) open({ 5, plant(181620) }) open({ 13463, nil }) open({ 13463, SECRET }) open() ok(book() == n, "a creature's, a chest's, one nobody or a secret names: nothing", book())
    fishing = true open({ 3820, plant(35591) }) fishing = false ok(book() == n, "Stranglekelp on the hook is no plant", book())
    open({ 3820, plant(999001) }) ok(book() == n + 1 and row(999001), "a herb out of something we have no number for: a plant all the same")
    inside = true open({ 13463, plant(176584) }) inside = false me.hidden = true open({ 13463, plant(176584) }) me.hidden = nil ok(book() == n + 1, "in an instance, or no place told: nothing")
    E.GetLootSourceInfo, keep.src = nil, E.GetLootSourceInfo ok(pcall(open, { 13463, plant(176584) }) and book() == n + 1, "a client without the call: no error") E.GetLootSourceInfo = keep.src
  end

  -- EMPTY ----------------------------------------------------------------------------------------------------------------------------
  do
    local t = start(dream)
    ok(t.goal.y == 0.4 and book() == 0, "(on the way, nothing written)")
    pass(0.5, 0.4) local r = row(176584, 0.4)
    ok(book() == 1 and r and r.empty == 1 and r.looks == 1 and r.picked == 0 and not r.there and r.x == 0.5 and r.y == 0.4, "stood at Nav's spot, nothing there: empty, at the data's place", said(r))
    pass(0.5, 0.4) look(3) pass(0.5, 0.4) ok(row(176584, 0.4).empty == 1, "back and forth: one visit", said(row(176584, 0.4)))
    later(L.STAY + 1) pass(0.5, 0.4) ok(row(176584, 0.4).empty == 2, "the next round of the loop: another", said(row(176584, 0.4)))
    start(dream) at(0.5, 0.45) look(0.2) at(0.5, 0.404) look(1) later(L.STAY + 5) look(1) ok(row(176584, 0.4).empty == 1, "standing there for a quarter of an hour: one visit all the same", said(row(176584, 0.4)))
    -- too far, too short
    start(dream) pass(0.5, 0.4, 3, 0.0095) ok(book() == 0, "9.5 yards off with the client's short range (10): too far to say") pass(0.5, 0.4, 0.2) ok(book() == 0, "two tenths of a second: too short")
    start(dream) cv.SoftTargetInteractRange = "30" look(1) pass(0.5, 0.4, 0.6, 0.0105) ok(book() == 1, "the reticle has it look farther: 10.5 yards are enough") pass(0.5, 0.3, 3, 0.0115) ok(book() == 1, "never from beyond Nav's own reach")
    -- moments in which it says nothing
    for _, c in ipairs({ { "dead", function(v) dead = v end }, { "in a fight", function(v) W.combat = v end }, { "on a flight", function(v) taxi = v end }, { "in an instance", function(v) inside = v end },
        { "an answer that is hidden", function(v) guid = v and SECRET or nil end }, { "the eyes shut", function(v) cv.SoftTargetInteract = v and "1" or "3" end } }) do
      start(dream) c[2](true) look(1.1) pass(0.5, 0.4, 2) local n = book() c[2](false)
      ok(n == 0, c[1] .. ": nothing is called empty", n)
    end
    start(dream) db.sights = nil look(1.1) pass(0.5, 0.4, 2) ok(book() == 0, "a client that never named a node to us: its silence is worth nothing") db.sights = { "4" } look(1.1 + L.OPEN) pass(0.5, 0.3) ok(book() == 1, "it has: now it is")
    start() at(0.5, 0.404) N.Go(dream) look(1.5) ok(book() == 0, "begun right at a spot: the client has to look round first") look(1.5) ok(book() == 1, "then it counts")
    start(dream) at(0.5, 0.45) cv.SoftTargetInteract = "1" look(1.1) cv.SoftTargetInteract = "3" at(0.5, 0.404) look(1.5) ok(book() == 0, "its eyes only just open again: not yet") look(2.5) ok(book() == 1, "now")
    start(dream) me.inst = 1 look(0.2) me.inst = 0 at(0.5, 0.404) look(1.5) ok(book() == 0, "a loading screen: it has to look round anew") look(1.5) ok(book() == 1, "now")
    -- something else under the eye
    start(dream) at(0.5, 0.45) look(0.2) guid = "Creature-0-4000-0-1-1234-0000000001" pass(0.5, 0.4, 2) ok(book() == 0, "a mob under the client's eye: it names one thing at a time, so nothing is known") guid = nil
    start(dream) M.near.x = { id = 176584, guid = plant(176584) } pass(0.5, 0.4, 2) ok(book() == 0, "(nothing called empty meanwhile)") M.near.x = nil look(1) ok(row(176584).empty == 0 and row(176584).seen == 1 and row(176584).looks == 1, "only its nameplate is up: it is there, whatever the eye says", said(row(176584)))
    -- skill
    start(dream) trades[182] = 200 N.Stop(nil, true) L.Forget() N.Go(dream) look(3) pass(0.5, 0.4, 2) ok(book() == 0, "skill 200 for a plant that asks 270: would it be named at all? nothing said")
    trades[182] = nil N.Stop(nil, true) N.looked = {} N.Go(dream) look(3) pass(0.5, 0.4, 2) ok(book() == 0, "not my trade: nothing said") trades[182] = 300
    start(thorium) trades[186] = 250 N.Stop(nil, true) L.Forget() N.looked = {} at(0.2, 0.8) N.Go(thorium) look(3) pass(0.2, 0.6) pass(0.2, 0.5) ok(row(324) and row(324).empty == 1 and not row(175404) and book() == 1, "mining 250: the small vein's spot counts, the rich one's does not", book())
    start(blood) trades[182], trades[186] = nil, nil pass(0.7, 0.5) ok(row(176213) and row(176213).empty == 1, "what asks for no trade: anybody's")
    -- a mob's trip, a place: not its business
    start() local ghost = { key = "m", title = "A mob", kind = "mob", spots = { Q.Spot(1423, 0.5, 0.4) } } local walks, real = 0, L.Walk L.Walk = function(...) walks = walks + 1 return real(...) end N.Go(ghost) look(1) L.Walk = real ok(N.trip and N.trip.kind == "mob" and walks == 0 and book() == 0, "a trip to a mob: not asked at all", walks)
  end

  -- PICKED, AND THE QUIET AFTER IT ------------------------------------------------------------------------------------------------------
  do
    local t = start(dream) local g = plant(176584)
    at(0.5, 0.42) see(g) look(0.3) at(0.5, 0.403) look(0.5) open({ 13463, g }) bags[13463] = 1 N.OnEvent(N.ev, "BAG_UPDATE_DELAYED") look(0.5) see(nil) look(3)
    local r = row(176584, 0.4) ok(r and r.picked == 1 and r.seen == 0 and r.empty == 0 and r.looks == 1 and t.got == 1, "seen, picked, told by the loot window and by the bags: one harvest, one look", said(r))
    at(0.5, 0.45) look(0.2) pass(0.5, 0.4, 2) later(L.STAY + 5) pass(0.5, 0.4, 2) r = row(176584, 0.4) ok(r.empty == 0 and r.looks == 1, "bare ten minutes later: I took it myself, that is no empty", said(r))
    local g2 = plant(176584) at(0.5, 0.42) see(g2) look(0.2) at(0.5, 0.403) open({ 13463, g2 }) see(nil) look(2) r = row(176584, 0.4)
    ok(r.picked == 2 and r.looks == 1 and r.gap and r.gap > L.STAY and r.gap < L.STAY + 60, "in the quiet time a new one is a harvest, but no look either: both ways or not at all", said(r) .. " " .. tostring(r.gap))
    later(L.QUIET + 5) pass(0.5, 0.4, 2) ok(row(176584, 0.4).empty == 1, "after it: empty counts again", said(row(176584, 0.4)))
    -- the client's loot window tells nothing: Nav's way
    start(dream) E.GetLootSourceInfo = function() end g = plant(176584) at(0.5, 0.42) see(g) at(0.5, 0.403) look(0.3) open({ 13463, g }) bags[13463] = 1 N.OnEvent(N.ev, "BAG_UPDATE_DELAYED") see(nil) look(2) E.GetLootSourceInfo = keep.src
    r = row(176584, 0.4) ok(r and r.picked == 1 and r.looks == 1 and r.seen == 0, "the loot window names nothing: the bags and the client's eye do", said(r))
    start(herbs) E.GetLootSourceInfo = function() end g = plant(176586) at(0.8, 0.82) N.Aim(N.trip.spots[1]) at(0.8, 0.803) see(g) look(0.3) bags[13465] = 1 N.OnEvent(N.ev, "BAG_UPDATE_DELAYED") see(nil) look(1) E.GetLootSourceInfo = keep.src
    r = row(176586) ok(r and r.picked == 1, "the same on a trip for several things", said(r))
    W.now = W.now + 15 L.Got(g) ok(row(176586).picked == 1, "the same vein struck again, a quarter of a minute later: one harvest", said(row(176586)))
    start(dream) trades[182] = nil at(0.5, 0.403) open({ 13463, plant(176584) }) trades[182] = 300 r = row(176584) ok(r and r.picked == 1 and r.looks == 0, "my skill not told: a harvest, and no look (its bare sister would not have been one)", said(r))
    -- the loot window knows better than the eye
    start(dream) g, g2 = plant(176584), plant(176584) at(0.5, 0.403) see(g) look(0.2) open({ 13463, g2 }) bags[13463] = 1 N.OnEvent(N.ev, "BAG_UPDATE_DELAYED") look(0.2) ok(row(176584).picked == 1, "two side by side: the one the loot came from, not also the one under the eye", said(row(176584)))
    -- a harvest on the way of something else
    start(dream) at(0.8, 0.8) open({ 13465, plant(176586) }) r = row(176586) ok(r and r.picked == 1 and r.looks == 0, "another plant in passing: picked, no look", said(r))
    -- where no data knew one: found = known, but finding it says nothing about how often
    start(dream) at(0.65, 0.65) g = plant(176584) see(g) look(0.3) open({ 13463, g }) see(nil) look(2) r = row(176584) ok(r and r.picked == 1 and r.looks == 0 and r.x == 0.65, "a spot nobody knew: found, not looked at", said(r))
    N.Stop(nil, true) later(L.QUIET + 5) at(0.5, 0.5) N.looked = {} N.Go(dream) look(3) pass(0.65, 0.65, 2) r = row(176584, 0.65) ok(r.empty == 1 and r.looks == 1, "passed on a later trip: my own book's spot can be empty too", said(r))
  end

  -- SEEN, NOT PICKED -----------------------------------------------------------------------------------------------------------------------
  do
    start(dream) local g = plant(176584) at(0.5, 0.42) see(g) look(1) see(nil) look(2) local r = row(176584, 0.4)
    ok(r and r.seen == 1 and r.picked == 0 and r.empty == 0 and r.looks == 1, "seen, gone before I got there: it WAS there", said(r))
    at(0.5, 0.404) look(2) r = row(176584, 0.4) ok(r.empty == 0 and r.looks == 1, "and standing at the bare spot after that is the same visit", said(r))
    see(g) look(0.5) see(nil) look(2) ok(row(176584, 0.4).seen == 1, "the same one flickering: once", said(row(176584, 0.4)))
    -- seen, lost for a moment, then picked after all
    start(dream) g = plant(176584) at(0.5, 0.415) see(g) look(0.3) see(nil) look(2) ok(row(176584).seen == 1) at(0.5, 0.403) see(g) look(0.2) open({ 13463, g }) see(nil) look(2) r = row(176584) ok(r.seen == 0 and r.picked == 1 and r.looks == 1 and book() == 1, "lost from sight, then picked: a harvest, not both", said(r))
    start(dream) g = plant(176584) at(0.5, 0.42) see(g) look(0.3) see(nil) look(2) ok(row(176584, 0.4).looks == 1) at(0.5, 0.425) see(g) look(0.2) open({ 13463, g }) see(nil) look(2)
    ok(row(176584, 0.425) and row(176584, 0.425).picked == 1 and #API.NodeSpots() == 1 and select(2, L.Chance(Q.Spot(1423, 0.5, 0.4), { [176584] = true })) == 0, "it stood 25 yards from the stop it was taken for: that one's look is taken back", #API.NodeSpots())
    -- "empty" a moment too early
    start(dream) at(0.5, 0.45) look(0.2) at(0.5, 0.404) look(0.6) ok(row(176584).empty == 1) g = plant(176584) see(g) look(0.3) open({ 13463, g }) see(nil) look(2) r = row(176584) ok(r.empty == 0 and r.looks == 1 and r.picked == 1, "named a moment late: the empty is taken back", said(r))
    start(dream) pass(0.5, 0.4) later(300) g = plant(176584) at(0.5, 0.42) see(g) look(0.3) see(nil) look(2) r = row(176584) ok(r.empty == 0 and r.looks == 1 and r.seen == 1, "minutes later, the same visit: it is there after all, so never an empty", said(r))
    start(dream) pass(0.5, 0.4) later(L.STAY + 5) at(0.5, 0.42) see(plant(176584)) look(0.3) see(nil) look(2) r = row(176584) ok(r.empty == 1 and r.looks == 2 and r.seen == 1, "on the next visit: one empty, one there", said(r))
    -- the end of the trip, and a logout
    start(dream) at(0.5, 0.42) see(plant(176584)) look(0.3) N.Stop(nil, true) ok(row(176584).seen == 1, "the trip ended while it was in sight: seen") start(dream) at(0.5, 0.42) see(plant(176584)) look(0.3) R:Get("nav"):OnLogout() ok(row(176584).seen == 1, "a logout too") db.trip = nil
    start(dream) at(0.5, 0.45) see(plant(176584)) look(0.5) see(nil) look(2) ok(book() == 0, "seen 50 yards from the nearest spot: not that one's")
    -- seen far from any spot Nav knows: where it stood is not known
    start(dream) at(0.8, 0.3) see(plant(176584)) look(0.5) see(nil) look(2) ok(N.trip and book() == 0, "seen 300 yards from every known spot: not written to the stop I am on the way to", said(row(176584)))
  end

  -- NO HERBALIST (Arn, 26 Dec: "im not an hebalist so i have never gotten a herb"): he walks to them and sees them ------------------------------------
  do
    local function none() start() trades[182] = nil at(0.5, 0.5) N.Go(dream) look(3) end
    none() pass(0.5, 0.4, 3) pass(0.5, 0.3, 3) ok(book() == 0 and not db.shown, "the client never yet named one to me: its silence is no empty")
    local g = plant(176584) at(0.5, 0.42) see(g) look(0.5) at(0.5, 0.403) look(3) at(0.5, 0.45) see(nil) look(3) local r = row(176584, 0.4)
    ok(r and r.seen == 1 and r.picked == 0 and r.empty == 0 and r.looks == 1 and r.there, "walked up to it, stood there, left: it was there, and nothing else", said(r))
    pass(0.5, 0.4, 3) r = row(176584, 0.4) ok(r.empty == 0 and r.looks == 1, "back at once: not empty (somebody else may have had it)", said(r))
    pass(0.5, 0.3, 1) ok(row(176584, 0.3) and row(176584, 0.3).empty == 1, "it named one, so it would name this one: now a bare spot is an empty for me too")
    trades[186] = nil N.Go(thorium) look(3) pass(0.2, 0.5, 1) ok(not row(175404), "that was a herb: of veins nothing is proven") trades[186] = 300
    -- five times in a few minutes
    none() for _ = 1, 5 do at(0.5, 0.42) see(g) look(0.5) at(0.5, 0.48) see(nil) look(2) later(60) end r = row(176584, 0.4) ok(r.seen == 1 and r.looks == 1 and r.empty == 0, "the same one seen five times in five minutes: one", said(r))
    none() for _ = 1, 5 do at(0.5, 0.42) see(g) look(0.5) at(0.5, 0.48) see(nil) look(2) later(60) L.known, L.order = {}, {} end r = row(176584, 0.4) ok(r.seen == 1 and r.looks == 1, "with a /reload after each: still one", said(r))
    -- standing there for an hour, its name coming and going
    none() at(0.5, 0.42) see(g) look(0.5) see(nil) look(2) see(g) look(1) later(3600) look(0.5) at(0.5, 0.403) look(0.2) see(nil) look(3) r = row(176584, 0.4) ok(r.empty == 0 and r.seen == 1 and r.looks == 1, "an hour beside it, then it loses it from sight: no empty", said(r))
    -- three visits
    none() for _ = 1, 3 do at(0.5, 0.42) see(plant(176584)) look(0.5) at(0.5, 0.48) see(nil) look(2) later(L.QUIET + 60) end r = row(176584, 0.4) ok(r.seen == 3 and r.looks == 3 and L.Percent(r.chance) == 80, "seen on three visits, never picked: 80%", said(r))
    pass(0.5, 0.4, 1) r = row(176584, 0.4) ok(r.empty == 1 and L.Percent(r.chance) == 65, "bare on the fourth: less", tostring(r.chance))
    at(0.9, 0.9) look(16) for _, s in ipairs(dream.spots) do if s.y == 0.4 then N.Aim(s) end end ok(p.hero(1).small == "Dreamfoil 65%, 4 looks", "and the page says so", p.hero(1).small)
    none() at(0.5, 0.42) see(g) look(0.5) at(0.9, 0.9) see(nil) look(18) for _, s in ipairs(dream.spots) do if s.y == 0.4 then N.Aim(s) end end ok(p.hero(1).small == "Dreamfoil, seen here once", "after one", p.hero(1).small)
    -- too little skill is the same; a plate without the client's eye is a sight and a proof as well
    start() trades[182] = 200 at(0.5, 0.5) N.Go(dream) look(3) M.near.x = { id = 176584, guid = g } at(0.5, 0.42) look(1) M.near.x = nil at(0.5, 0.48) look(1) ok(row(176584) and row(176584).seen == 1 and row(176584).looks == 1 and db.shown.herb, "skill 200 of 270, its nameplate only: seen", said(row(176584)))
    -- a neighbour of the stop I go to is seen: its own spot, not the stop's
    start(dream) for _, s in ipairs(dream.spots) do if s.y == 0.4 then N.Aim(s) end end at(0.5, 0.375) see(g) look(0.3) at(0.5, 0.31) look(0.3) see(nil) look(2) ok(row(176584, 0.3) and row(176584, 0.3).seen == 1 and not row(176584, 0.4), "seen between two spots, walked up to the other one: that one's", #API.NodeSpots())
    -- where nobody knew one
    none() at(0.7, 0.7) see(g) look(1) reach = true at(0.72, 0.7) look(0.3) reach = false see(nil) look(2) r = row(176584) ok(r and r.x == 0.72 and r.seen == 1 and r.looks == 0 and db.shown.herb, "one nobody knew of, and I went up to it: known from now on, no look", said(r))
  end

  -- MY OWN WORD ----------------------------------------------------------------------------------------------------------------------------
  do
    start(dream) at(0.5, 0.46) p.big(1).fn() ok(row(176584, 0.4) and row(176584, 0.4).empty == 1, "NOTHING THERE from 60 yards: I see it is bare")
    start(dream) at(0.5, 0.55) p.big(1).fn() ok(book() == 0, "from 150 yards it only means: skip this one") start(dream) W.combat = true at(0.5, 0.43) BiSTools_NavNothing() W.combat = false ok(book() == 1, "the key in a fight: my word all the same")
    start(dream) at(0.5, 0.42) see(plant(176584)) look(0.2) N.Nothing() ok(book() == 0) look(0.3) local r = row(176584, 0.4) ok(r and r.empty == 0 and r.seen == 1, "pressed while the client names it: it is there", said(r))
    start() trades[182] = 200 at(0.5, 0.5) N.Go(dream) at(0.5, 0.42) see(plant(176584)) look(0.2) N.Nothing() look(0.3) trades[182] = 300 r = row(176584, 0.4) ok(r and r.empty == 0 and r.seen == 1, "nor for one I cannot pick", said(r))
    start(dream) at(0.65, 0.65) local wild = Q.Spot(1423, 0.65, 0.65) wild.wild = true N.trip.at, N.trip.goal = wild, wild L.Word(N.trip) ok(book() == 0, "a spot that is only where I stood when I saw one: no place to call empty")
    start(dream) dead = true at(0.5, 0.43) N.Nothing() dead = false ok(book() == 0, "dead: no") start() trades[182] = 100 at(0.5, 0.46) N.Go(dream) N.Nothing() ok(book() == 1, "my eyes need no skill") trades[182] = 300
  end

  -- VEINS SHARE THEIR SPOTS; SEVERAL THINGS ON A TRIP ------------------------------------------------------------------------------------------
  do
    start(thorium) for _ = 1, 4 do guid = plant(1734) pass(0.2, 0.5, 1) guid = nil pass(0.2, 0.5, 0.2) later(L.STAY + 5) end ok(book() == 0, "another vein stands there, and nothing known yet: nothing written")
    pass(0.2, 0.5) later(L.STAY + 5) pass(0.2, 0.5) later(L.STAY + 5) pass(0.2, 0.5) ok(row(175404).empty == 3 and row(175404).chance, "three times bare: a number")
    for _ = 1, 4 do later(L.STAY + 5) guid = plant(1734) pass(0.2, 0.5, 1) guid = nil end ok(row(175404).empty == 3 and row(175404).chance == nil, "four times another vein stood there: can't tell more often than not, so no number", said(row(175404)))
    local t = start(herbs) at(0.5, 0.45) look(0.2) at(0.5, 0.402) look(1) local a, b = row(176584, 0.4), row(176586, 0.4)
    ok(#t.thing.parts == 2 and a and b and a.empty == 1 and b.empty == 1, "two things at one stop, both gone: each its own empty", said(a) .. ", " .. said(b))
    start(herbs) local g = plant(176584) at(0.5, 0.42) see(g) look(0.3) at(0.5, 0.402) look(0.3) open({ 13463, g }) see(nil) look(0.2) a, b = row(176584), row(176586) ok(a and a.picked == 1 and a.looks == 1 and (not b or b.picked == 0), "one of them picked: it alone", said(a) .. ", " .. said(b))
  end

  -- THE NUMBER --------------------------------------------------------------------------------------------------------------------------------
  do
    start() local spot, ids = Q.Spot(1423, 0.5, 0.4), { [176584] = true }
    local function fill(n, e) L.Forget() local T1 = E.GetServerTime() L.Book()[1423] = { { x = 0.5, y = 0.4, k = { [176584] = n }, n = n > 0 and n or nil, e = e > 0 and e or nil, a = n, b = e, w = T1, t = T1, l = T1, f = T1 } } end
    ok(L.Chance(spot, ids) == nil, "never been there: no number") fill(1, 1) ok(L.Chance(spot, ids) == nil, "two looks: no number")
    fill(0, 3) ok(L.Percent(L.Chance(spot, ids)) == 20, "never in three looks: 20%, not nought", L.Chance(spot, ids)) fill(3, 0) ok(L.Percent(L.Chance(spot, ids)) == 80, "three of three: 80%, not a hundred", L.Chance(spot, ids))
    fill(400, 0) ok(L.Percent(L.Chance(spot, ids)) == 95, "four hundred of them: still not a hundred") fill(0, 400) ok(L.Percent(L.Chance(spot, ids)) == 5, "nor nought")
    fill(6, 9) local v, n = L.Chance(spot, ids) ok(L.Percent(v) == 40 and n == 15, "6 of 15 = 40%", v)
    ok(L.Chance(Q.Spot(1423, 0.5, 0.413), ids) and not L.Chance(Q.Spot(1423, 0.5, 0.42), ids) and not L.Chance(spot, { [1] = true }), "for this spot and this plant only")
    -- a place two of a kind share: of nine looks when something stood there, one was this
    fill(9, 0) L.Book()[1423][1].k = { [324] = 8, [175404] = 1 } local rare, both = L.Chance(spot, { [175404] = true }), L.Chance(spot, { [324] = true, [175404] = true }) ok(rare < 0.2 and both > 0.9, "one of nine was the rich one", rare .. " " .. both)
    -- the old ones fade
    fill(10, 0) local r = L.Book()[1423][1] local fresh = L.Chance(spot, ids) later(180 * 86400) local old = L.Chance(spot, ids) ok(old < fresh and old > 0.5, "half a year on, the ten of then say less", fresh .. " " .. old)
    for _ = 1, 3 do later(L.STAY + L.QUIET) L.Look(r, "bare", E.GetServerTime()) end ok(r.n == 10 and r.e == 3 and L.Chance(spot, ids) < 0.4, "and three empties of today weigh more", L.Chance(spot, ids))
    fill(3, 0) later(180 * 86400) ok(L.Chance(spot, ids) == nil, "three looks of half a year ago: nothing to say any more")

    -- THE PAGE
    local t = start(dream) ok(p.hero(1).small == "Dreamfoil", "a spot I know nothing of: its name alone", p.hero(1).small)
    fill(2, 3) ok(p.hero(1).small == "Dreamfoil 45%, 5 looks", "the line under the arrow", p.hero(1).small)
    L.Forget() L.Book()[1423] = { { x = 0.5, y = 0.4, k = { [176584] = 1 } } } ok(p.hero(1).small == "Dreamfoil, picked here once", "too few looks, but a harvest: that", p.hero(1).small)
    L.Forget() L.Book()[1423] = { { x = 0.5, y = 0.4, k = { [176584] = 4 } } } ok(p.hero(1).small == "Dreamfoil, picked here 4 times", "how often", p.hero(1).small)
    fill(2, 3) p.hero(1) local chances, real = 0, L.Chance L.Chance = function(...) chances = chances + 1 return real(...) end for _ = 1, 20 do p.hero(1) end L.Chance = real ok(chances == 0, "painted again: not summed again", chances)
    at(0.5, 0.42) see(plant(176584)) ok(p.hero(1).small == "Here it is", "in sight: no chances any more", p.hero(1).small) see(nil)
    N.Go(herbs) local two, one for _, s in ipairs(herbs.spots) do if #s.of == 2 then two = s elseif s.y == 0.3 then one = s end end
    L.Book()[1423][2] = { x = 0.5, y = 0.3, k = { [176584] = 2 }, n = 2, e = 3, a = 2, b = 3, w = E.GetServerTime() }
    N.Aim(two) ok(L.Chance(two, ids) and L.Words(N.trip) == nil, "two things at one stop: no number for either") N.Aim(one) ok((L.Words(N.trip) or ""):find("45%%, 5 looks"), "one of the list at its stop: its number", L.Words(N.trip))
    -- how long it can get: it is made smaller to fit, never cut (13 to 10; 0.44 of its size a letter, on the narrow phone)
    ok(#"Mountain Silversage 95%, 100 looks" * 10 * 0.44 <= 220 - 12, "the longest line fits the narrow phone") H.Paint("nav", 1)
  end

  -- THE SWITCH, FORGETTING ----------------------------------------------------------------------------------------------------------------------
  do
    local opt, forget for _, o in ipairs(R:Get("nav").options) do if o.label == "remember spots" then opt = o elseif o.label == "forget all spots" then forget = o end end
    start(dream) pass(0.5, 0.4) ok(book() == 1 and opt.get(db) == true and forget.when(), "on by itself")
    opt.set(db, false) ok(opt.get(db) == false and not L.on and not L.ev.events.LOOT_READY and not L.ev.events.LOOT_OPENED, "off: it hears nothing")
    open({ 13463, plant(176584) }) pass(0.5, 0.3, 2) at(0.5, 0.23) N.Nothing() ok(book() == 1 and not p.hero(1).small:find("%%") and not L.Words(N.trip), "and writes and says nothing; what was there stays")
    R:SetEnabled("nav", false) R:SetEnabled("nav", true) ok(not L.on and not L.ev.events.LOOT_READY, "Nav off and on: this one stays off")
    R:SetEnabled("nav", false) opt.set(db, true) ok(not L.on, "on again while Nav is off: still deaf") R:SetEnabled("nav", true) ok(L.on and L.ev.events.LOOT_READY, "with Nav: on") R:SetEnabled("nav", false) ok(not L.on and not L.ev.events.LOOT_READY, "Nav off: off") R:SetEnabled("nav", true)
    local n0 = API.NodeSpotsChanged()
    W.now = W.now + 10 forget.action(db) ok(book() == 1 and forget.button == "sure?", "FORGET: asks once more, on the key") W.now = W.now + 6 forget.action(db) ok(book() == 1, "six seconds later: that was the first press again")
    W.now = W.now + 1 forget.action(db) ok(book() == 0 and forget.button == "forget" and not forget.when() and API.NodeSpotsChanged() > n0, "twice: all gone, and whoever reads it is told") W.now = W.now + 10
    start() at(0.3, 0.3) local g = plant(176584) open({ 13463, g }) L.Forget() open({ 13463, g }) ok(book() == 1, "forgotten is forgotten: the GUIDs too", book())
  end

  -- THE API ----------------------------------------------------------------------------------------------------------------------------------------
  do
    start() at(0.3, 0.3) open({ 13463, plant(176584) }) at(0.31, 0.7) open({ 10620, plant(324) }) here = 1422 me.n, me.w = -500, 500 open({ 13463, plant(176584) }) here = 1423
    ok(API.version >= 23, "version 23") local all, now = API.NodeSpots() ok(#all == 3 and now == API.NodeSpotsChanged() and #API.NodeSpots(1423) == 2 and #API.NodeSpots(nil, 176584) == 2 and #API.NodeSpots(1422, 176584) == 1 and #API.NodeSpots(1422, 324) == 0, "all, of a map, of an object, of both", #all)
    local r = all[1] ok(r.map == 1422 and r.x == 0.5 and r.y == 0.5 and r.node == 176584 and r.name == "Dreamfoil" and r.picked == 1 and r.seen == 0 and r.empty == 0 and r.first and r.last and r.looks == 0 and r.chance == nil, "a flat row", said(r))
    local flat = true for _, x in ipairs(all) do for _, v in pairs(x) do if type(v) == "table" or type(v) == "function" then flat = false end end end ok(flat, "nothing nested in it")
    r.picked, r.x = 99, 9 all[2] = nil ok(API.NodeSpots()[1].picked == 1 and #API.NodeSpots() == 3, "a copy")
    ok(API.NodeSpotsChanged() == now, "asking changes nothing") at(0.3, 0.3) open({ 13463, plant(176584) }) ok(API.NodeSpotsChanged() > now, "a harvest does")
    N.Go(dream) look(3) now = API.NodeSpotsChanged() pass(0.5, 0.4) ok(API.NodeSpotsChanged() > now, "an empty too") N.Stop(nil, true)
    local text = {} local function walk(v) if type(v) == "table" then for k, x in pairs(v) do walk(k) walk(x) end elseif type(v) == "string" then text[#text + 1] = v end end walk(db.spots) for i = #text, 1, -1 do if #text[i] <= 2 then table.remove(text, i) end end
    ok(#text == 0, "in the save: numbers and short keys, not one name", table.concat(text, " "))
    E.GetLibQuestieDB, Q.lib = nil, nil ok(API.NodeSpots()[1].name == nil, "without Questie: no name, the row all the same") E.GetLibQuestieDB = function() return lib end
  end

  -- THE CAP -----------------------------------------------------------------------------------------------------------------------------------------
  do
    start() local most, T1 = L.MOST, E.GetServerTime() L.MOST = 50 local l = {}
    for i = 1, 50 do l[i] = { x = i / 100, y = 0.9, k = { [176584] = i % 5 == 2 and 9 or 1 }, t = i % 5 == 4 and T1 or T1 - 3 * L.HALF, f = 1 } end L.Book()[1423] = l
    at(0.5, 0.1) open({ 13463, plant(176584) }) local known, new, fresh = 0, 0, nil for _, r in ipairs(L.Book()[1423]) do local i = math.floor(r.x * 100 + 0.5) if r.y == 0.1 then fresh = true elseif i % 5 == 2 then known = known + 1 elseif i % 5 == 4 then new = new + 1 end end
    ok(book() == 46 and known == 10 and new == 10 and fresh, "one too many: a tenth goes, the well known, the recent and the new one stay", book()) L.MOST = most
    for _ = 1, 60 do open({ 13463, plant(176584) }) end local n = 0 for _ in pairs(L.known) do n = n + 1 end ok(#L.order == L.GUIDS and n == L.GUIDS, "of all the GUIDs of a day only the last are kept", n)
  end

  -- WHAT IT COSTS -----------------------------------------------------------------------------------------------------------------------------------
  do
    start() local l = {} for i = 1, 900 do l[i] = { x = (i % 30) / 30, y = math.floor(i / 30) / 30, k = { [176584] = 1 }, t = 1, f = 1 } end L.Book()[1423] = l
    local n, by = Cost.Count(function() for _ = 1, 300 do W.now = W.now + 1 end end) ok(n == 0 and not L.ev:GetScript("OnUpdate"), "BUDGET: no trip = nothing runs", n)
    -- on a trip, away from any spot: what Nav's own look costs, and ours on top
    at(0.9, 0.98) N.Go(dream) look(3) local function second() for _ = 1, 10 do W.now = W.now + 0.1 N.Tick() end end
    L.on = false local base = Cost.Count(second) L.on = true n, by = Cost.Count(second) ok(n - base <= 60, "BUDGET: a second of a trip with 900 places in the book", (n - base) .. " " .. Cost.Top(by))
    local rects = 0 local real = Q.Spot Q.Spot = function(...) rects = rects + 1 return real(...) end look(2) ok(rects == 0, "the book is not walked again until I have gone a way", rects) Q.Spot = real
    n, by = Cost.Count(function() for _ = 1, 40 do L.ev:GetScript("OnEvent")(L.ev, "LOOT_READY") end end) ok(n <= 40 * 10, "BUDGET: 40 empty loot windows, ten calls each and eight of them only ask whether an answer is hidden", n .. " " .. Cost.Top(by))
  end

  N.Stop(nil, true)
  for k in pairs({ hud = 1, marks = 1, cv = 1, skip = 1, lately = 1, sights = 1, spots = 1, spotsNow = 1, learn = 1, looked = 1, sound = 1, shown = 1 }) do db[k] = was[k] end
  for _, n in ipairs(names) do E[n] = keep[n] end
  L.known, L.order, L.said, L.count, L.told = {}, {}, nil, nil, nil
  Q.lib, Q.book, Q.zones, Q.zoneBy, Q.areas, Q.rects, Q.towns, Q.jobs = nil, nil, nil, nil, nil, nil, nil, {}
  N.found, N.said, N.looked, N.list, N.words = nil, nil, {}, nil, nil
  W.combat = false
  R:SetEnabled("nav", wasOn)
end
