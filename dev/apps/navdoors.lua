-- dev/apps/navdoors.lua - the way to a dungeon (23 Dec 2026): the journal's doors with their words, Questie's raids and second ways in
-- (never its Hyjal Summit), short names, wings, the doors for your level, a trip that ends through the door, and a door learned by two
-- visits that agree - not by a hearthstone, a summon or a ghost.
return function(H)
  local ok, NS, R, W = H.ok, H.NS, H.R, H.W
  local N, Q, Dr = NS.Nav, NS.NavFind, NS.NavDoors
  local E = _G
  local p = H.Page("nav").page
  local names = { "GetLibQuestieDB", "CreateVector2D", "C_Map", "C_TaxiMap", "UnitPosition", "UnitFactionGroup", "UnitLevel", "ForeverDungeonJournal_NS", "IsInInstance", "GetInstanceInfo",
    "UnitIsDeadOrGhost", "GetPlayerFacing", "LibBiSComm", "PathlabAPI", "issecretvalue" }
  local keep = {}
  for _, n in ipairs(names) do keep[n] = rawget(E, n) end
  local wasOn = R:Enabled("nav") R:SetEnabled("nav", true)
  local db = N.DB()
  local keepDb = { db.doors, db.lately, db.hud }
  db.doors, db.lately, db.hud = nil, {}, false
  -- five zones, 10,000 yards a map: 0.01 = 100 yards
  local ZONE = { [1427] = { "Searing Gorge", 0, 0, 0 }, [1428] = { "Burning Steppes", 0, -10000, 0 }, [1420] = { "Tirisfal Glades", 0, 50000, 0 }, [1444] = { "Feralas", 1, 0, 0 },
    [1446] = { "Tanaris", 1, -20000, 0 } }
  local AREA = { [51] = "Searing Gorge", [46] = "Burning Steppes", [440] = "Tanaris", [357] = "Feralas", [2557] = "Dire Maul", [796] = "Scarlet Monastery" }
  local function V(x, y) return { x = x, y = y } end
  E.CreateVector2D = V
  local me = { m = 1427, n = -5000, w = -5000, inst = 0 }
  E.C_Map = {
    GetWorldPosFromMapPos = function(m, v) local z = ZONE[m] if not z then return nil end return z[2], V(z[3] - v.y * 10000, z[4] - v.x * 10000) end,
    GetMapInfo = function(m) return ZONE[m] and { name = ZONE[m][1], mapID = m, mapType = 3 } or nil end,
    GetAreaInfo = function(a) return AREA[a] end,
    GetMapChildrenInfo = function(top) if top ~= 947 then return nil end local o = {} for id, z in pairs(ZONE) do o[#o + 1] = { mapID = id, name = z[1], mapType = 3 } end return o end,
    GetBestMapForUnit = function() return me.m end,
    CanSetUserWaypointOnMap = function() return false end,
  }
  E.C_TaxiMap, E.PathlabAPI, E.LibBiSComm = nil, nil, nil
  E.UnitPosition = function() if me.inside then return nil end return me.n, me.w, 0, me.inst end
  E.IsInInstance = function() return me.inside ~= nil, me.inside and (me.kind or "party") or "none" end
  E.GetInstanceInfo = function() return me.inside or "Eastern Kingdoms", me.inside and "party" or "none" end
  E.UnitIsDeadOrGhost = function() return me.dead or false end
  E.UnitFactionGroup = function() return "Horde", "Horde" end
  local level = 60
  E.UnitLevel = function() return level end
  local function stand(m, x, y) local z = ZONE[m] me.m, me.inst, me.n, me.w = m, z[2], z[3] - y * 10000, z[4] - x * 10000 end
  local function door(m, x, y, d) return { entrance = { mapID = m, x = x, y = y, detail = d or "" } } end
  E.ForeverDungeonJournal_NS = { DB = {
    ["Blackrock Depths"] = door(1427, 0.348, 0.840, "Take the chain down"), ["Upper Blackrock Spire"] = door(1427, 0.348, 0.840, "Climb to the ledge"),
    ["Dire Maul: East"] = door(1444, 0.59, 0.45, "In the ruins"), ["Dire Maul: West"] = door(1444, 0.59, 0.45, "In the ruins"),
    ["Scarlet Monastery: Library"] = door(1420, 0.853, 0.324, "The portal on the right"), ["Scarlet Monastery: Graveyard"] = door(1420, 0.848, 0.304, "The portal on the left"),
    ["Scarlet Monastery: Armory"] = door(1420, 0.826, 0.338), ["Scarlet Monastery: Cathedral"] = door(1420, 0.826, 0.338),
    ["Excavation Site: Wetlands"] = door(1428, 0.1, 0.1), ["Brand New Hole"] = door(1428, 0.2, 0.2), ["The Stockade"] = door(1428, 0.3, 0.3), ["No Door"] = {}, ["Broken"] = { entrance = { mapID = 5, x = "a" } },
  } }
  local dun = { [1584] = { "Blackrock Depths", nil, 51, { { 51, 34.8, 85.3 }, { 46, 29.4, 38.3 } } }, [2717] = { "Molten Core", nil, 46, { { 51, 34.8, 85.3 } } }, [3606] = { "Hyjal Summit", nil, 440, { { 440, 65.7, 49.8 } } },
    [3457] = { "Karazhan", nil, 41, { { 46, 46.9, 74.7 } } }, [3428] = { "Temple of Ahn'Qiraj", nil, 440, { { 440, 28.6, 92.3 } } }, [2557] = { "Dire Maul", nil, 357, { { 357, 62.5, 24.9 }, { 357, 60.3, 30.2 }, { 357, 60.3, 30.2 } } }, [3790] = { "Auchenai Crypts", nil, 3519, { { 3519, 36, 65 } } }, [9] = "odd" }
  local OBJ = { [1] = { name = "Odd Crate", spawns = { [2557] = { { 10, 10 } }, [796] = { { 5, 5 } } } } }
  local ITEM = { [700] = { name = "Odd Thing", objectDrops = { 1 } } }
  local function tab(d) local ids = {} for id in pairs(d) do ids[#ids + 1] = id end return { Get = function(id, f) return d[id] and d[id][f] end, GetAllIds = function() return ids end } end
  local lib = { Item = tab(ITEM), Npc = tab({}), Object = tab(OBJ), Support = { Get = function(k) if k ~= "ZoneDB" then error("which") end return { private = { dungeons = dun } } end } }
  E.GetLibQuestieDB = function() return lib end
  local function wipeQ() Q.lib, Q.book, Q.zones, Q.zoneBy, Q.areas, Q.rects, Q.towns, Dr.list, Dr.by, N.found = nil, nil, nil, nil, nil, nil, nil, nil, nil, nil end
  wipeQ() Q.Read(1e9)
  local function first(w) return Q.Things(w)[1] end
  local function rows() return p.rows(1) end
  local function row(text) for _, r in ipairs(rows()) do if r.text == text then return r end end end

  -- WHERE A DOOR IS
  stand(1427, 0.35, 0.80)
  local brd = first("brd")
  ok(brd and brd.title == "Blackrock Depths" and brd.kind == "place" and brd.sub == "Dungeon, level 52 to 60", "brd: the dungeon, and for whom", brd and brd.sub)
  ok(#brd.spots == 2 and brd.spots[1].m == 1427 and brd.spots[1].y == 0.84 and brd.spots[2].m == 1428, "its door and the way in from the Steppes; Questie's twin of the first is not a third", #brd.spots)
  stand(1428, 0.3, 0.3) ok(first("brd").spots[1].m == 1428, "stood on the other side: that way first") stand(1427, 0.35, 0.80)
  ok(first("molten core").spots[1].m == 1427 and first("mc").sub == "Raid, level 60", "a raid from Questie", first("mc") and first("mc").sub)
  ok(first("aq40").spots[1].m == 1446, "Questie's name for it is not ours")
  ok(first("stockades").title == "Stormwind Stockade" and first("excavation").title == "Excavation Site: Wetlands", "a colon in a name is no wing")
  ok(first("brand new hole").title == "Brand New Hole" and first("brand new hole").sub == "Dungeon", "a dungeon we have no words for: by its name")
  ok(#Q.Things("karazhan") == 0 and #Q.Things("auchenai crypts") == 0, "other expansions' places: not on Forever")
  ok(first("blackrok depths").guess and first("blackrok depths").title == "Blackrock Depths", "a letter wrong: did you mean")
  -- WINGS
  ok(first("dire maul").kind == "place" and #first("dire maul").spots == 1 and first("dire maul").spots[1].note == "In the ruins", "wings behind one door = one place")
  stand(1420, 0.8, 0.3)
  local sm = first("sm")
  ok(sm.kind == "list" and #sm.people == 3 and sm.people[1].title == "Scarlet Monastery: Armory, Cathedral" and sm.people[1].door, "three doors: a choice, nearest first", sm.people and sm.people[1].title)
  ok(first("sm lib").kind == "place" and first("sm lib").title == "Scarlet Monastery: Library" and first("sm gy").title == "Scarlet Monastery: Graveyard", "a wing named: straight to its door", first("sm lib").title)
  ok(first("monastery library").title == "Scarlet Monastery: Library", "a wing written out")
  -- FOR YOUR LEVEL
  stand(1427, 0.35, 0.80)
  local a = first("dungeon")
  local got = {} for _, t in ipairs(a.people) do got[t.title] = t end
  ok(a.kind == "list" and got["Blackrock Depths"] and got["Molten Core"] and not got["Stormwind Stockade"] and not got["Brand New Hole"] and not got["Scarlet Monastery: Library"], "dungeon: the ones for level 60", #a.people)
  ok(a.people[1].spots[1].d and not a.people[#a.people].spots[1].d, "this continent first")
  level = 35 a = first("dungeons") got = {} for _, t in ipairs(a.people) do got[t.title] = t end
  ok(got["Scarlet Monastery: Library"] and got["Scarlet Monastery: Graveyard"] and not got["Blackrock Depths"], "level 35: the Monastery, wing by wing") level = 60
  ok(first("dungeon").people ~= nil and #Q.Things("feralas") >= 1 and first("feralas").key == "zone1444", "a zone is still a zone")

  -- THE PAGE AND THE TRIP
  N.Words("brd")
  local r = row("Dungeon, level 52 to 60")
  ok(r and r.right == "400 yd" and r.sub == "Searing Gorge" and r.act.word == "GO", "the page: how far, where, GO", r and r.right)
  ok(p.say(1) == "Take the chain down", "and how to get in", p.say(1))
  r.act.fn()
  ok(N.trip and N.trip.title == "Blackrock Depths" and N.trip.at.m == 1427 and p.say(1) == "Take the chain down", "GO: on the way, still told how to get in")
  N.Keep() ok(db.trip.door and db.trip.note == "Take the chain down", "a /reload keeps both")
  local k = db.trip N.Stop(nil, true) N.Resume(k) ok(N.trip and N.trip.thing.door and p.say(1) == "Take the chain down", "taken up again") db.trip = nil
  stand(1427, 0.348, 0.8387) N.Tick() ok(N.trip.state == "here", "13 yards off the pin: at the door", N.trip.state)
  N.trip.state = "go" stand(1427, 0.348, 0.83) N.Tick() ok(N.trip.state == "go", "100 yards: not yet")
  me.inside = "Blackrock Depths" N.Tick() ok(not N.trip, "through the door: the trip is over") me.inside = nil
  N.Go({ key = "x", title = "X", kind = "place", spots = { Q.Spot(1427, 0.5, 0.5) } }) me.inside = "Molten Core" N.Tick() ok(N.trip, "(any other trip waits outside)") me.inside = nil N.Stop(nil, true)
  -- a thing inside a dungeon: its door
  N.Words("odd thing")
  ok(row("Dire Maul").act.word == "GO" and row("Dire Maul").sub == "GO takes you to its door", "inside a dungeon: GO to its door")
  row("Scarlet Monastery").act.fn() ok(row("Scarlet Monastery: Library") and row("Scarlet Monastery: Library").act.word == "GO", "three doors: which one")
  for _, key in ipairs(p.keys(1)) do if key.word == "BACK" then key.fn() end end

  -- A DOOR NOBODY KNOWS
  N.Words("hyjal summit")
  ok(row("No addon knows its door yet") and not row("Hyjal Summit").act, "Hyjal Summit: said so, never Questie's spot in Tanaris")
  local ev = Dr.OnEvent
  local function walkIn(name, m, x, y) stand(m, x, y) ev(nil, "PLAYER_LEAVING_WORLD") me.inside = name ev(nil, "PLAYER_ENTERING_WORLD", false, false) end
  local function walkOut(m, x, y) ev(nil, "PLAYER_LEAVING_WORLD") me.inside = nil stand(m, x, y) ev(nil, "PLAYER_ENTERING_WORLD", false, false) end
  walkIn("Hyjal Summit", 1444, 0.700, 0.200) ok(row("No addon knows its door yet"), "one visit may lie (a summon): not yet")
  walkOut(1427, 0.5, 0.5) ok(not db.doors["hyjal summit"].sure, "hearthed out: that is no door")
  walkIn("Hyjal Summit", 1444, 0.702, 0.201) ok(db.doors["hyjal summit"].sure and math.abs(db.doors["hyjal summit"].x - 0.702) < 1e-6, "walked in twice at one spot: the door")
  local hs = first("hyjal") ok(hs.title == "Hyjal Summit" and hs.spots[1].m == 1444 and math.abs(hs.spots[1].y - 0.201) < 1e-6, "found from now on", hs.title)
  walkOut(1444, 0.7, 0.2)
  -- in and out of one door agree; two times out alone never (the inn)
  walkIn("The Deep Thing", 1446, 0.4, 0.4) walkOut(1446, 0.4, 0.405) ok(db.doors["deep thing"].sure and first("deep thing").spots[1].y == db.doors["deep thing"].y, "in and out agree: known after one run")
  me.inside = "Barrow Deeps" ev(nil, "PLAYER_ENTERING_WORLD", false, true) walkOut(1444, 0.1, 0.1) me.inside = "Barrow Deeps" ev(nil, "PLAYER_ENTERING_WORLD", false, true) walkOut(1444, 0.1, 0.1)
  ok(db.doors["barrow deeps"] and not db.doors["barrow deeps"].sure, "twice hearthed to one inn: no door")
  local n = #db.doors["barrow deeps"].seen
  me.dead = true walkIn("Barrow Deeps", 1444, 0.1, 0.1) walkOut(1444, 0.1, 0.1) me.dead = false ok(#db.doors["barrow deeps"].seen == n, "a ghost teaches nothing")
  stand(1444, 0.1, 0.1) ev(nil, "PLAYER_LEAVING_WORLD") W.now = W.now + Dr.FRESH + 1 me.inside = "Barrow Deeps" ev(nil, "PLAYER_ENTERING_WORLD", false, false) ok(#db.doors["barrow deeps"].seen == n, "an old step outside: not it")
  me.inside = nil Dr.was = nil
  me.kind = "pvp" walkIn("Warsong Gulch", 1444, 0.1, 0.1) ok(not db.doors["warsong gulch"], "a battleground is no dungeon") me.inside, me.kind = nil, nil
  walkIn("Blackrock Depths", 1444, 0.3, 0.3) walkOut(1444, 0.3, 0.3) ok(not db.doors["blackrock depths"], "a door the addons know is never overwritten")
  for i = 1, 10 do Dr.Saw("Far Hole", { m = 1444, x = i / 10, y = 0.5, n = i * 1000, w = 0, inst = 1 }, "in") end ok(#db.doors["far hole"].seen == Dr.SEEN, "never a long list")
  -- the events, on and off with the tool
  local reg = {} local keepEv = Dr.ev Dr.ev = { RegisterEvent = function(_, e) reg[e] = true end, UnregisterEvent = function(_, e) reg[e] = nil end }
  Dr.Listen(true) ok(reg.PLAYER_LEAVING_WORLD and reg.PLAYER_ENTERING_WORLD, "listening") Dr.Listen(false) ok(next(reg) == nil, "and off") Dr.ev = keepEv
  -- neither addon has a word; everything secret
  N.Words("") E.ForeverDungeonJournal_NS, db.doors = nil, nil wipeQ() Q.Read(1e9)
  ok(#first("dire maul").spots == 2 and first("dire maul").sub:find("^Dungeon"), "no journal: Questie's, each once", #first("dire maul").spots)
  lib.Support = nil wipeQ() Q.Read(1e9)
  ok(#Q.Things("dungeon") == 0 and first("brd").nodoor, "no journal, no list: no error, no door")
  E.issecretvalue = function() return true end wipeQ()
  ok(pcall(function() Dr.All() Dr.Around() walkIn("Barrow Deeps", 1444, 0.1, 0.1) walkOut(1444, 0.1, 0.1) end), "every answer secret: nothing throws") me.inside = nil
  E.issecretvalue = keep.issecretvalue

  if N.trip then N.Stop(nil, true) end
  R:SetEnabled("nav", wasOn)
  Dr.was, Dr.last, N.said = nil, nil, nil
  for _, m in ipairs(names) do E[m] = keep[m] end
  wipeQ()
  db.doors, db.lately, db.hud, db.trip = keepDb[1], keepDb[2], keepDb[3], nil
end
