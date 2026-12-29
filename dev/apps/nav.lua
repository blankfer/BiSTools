-- dev/apps/nav.lua - the Nav app (23 Dec 2026): the search over a small Questie book (names read a slice a frame; "onk" = Ankh; only
-- sellers of my side), GatherMate2's extra spots, loops, a whole trip (seen, got, empty, skip, round again), circles, the ground
-- line's camera sums against the numbers measured live, the pin and the soft-target setting put back, the map window, and the cost.
return function(H)
  local ok, NS, R, W, fireAll = H.ok, H.NS, H.R, H.W, H.fireAll
  local N, Q, Hud, Map = NS.Nav, NS.NavFind, NS.NavHud, NS.NavMap
  local E = _G
  local p = H.Page("nav").page
  local names = { "GetLibQuestieDB", "CreateVector2D", "C_Map", "C_TaxiMap", "UnitPosition", "UnitFactionGroup", "GetPlayerFacing", "GetServerTime", "UnitGUID", "C_Item", "C_CVar",
    "GetCVar", "SetCVar", "IsMounted", "GetUnitSpeed", "InCombatLockdown", "PathlabAPI", "C_Navigation", "C_SuperTrack", "UiMapPoint", "GetCameraZoom", "IsMouselooking", "LibStub",
    "UnitClass", "GetCursorPosition", "issecretvalue", "debugprofilestop", "C_MapExplorationInfo", "UIParent" }
  local keep = {}
  for _, n in ipairs(names) do keep[n] = rawget(E, n) end
  local db = N.DB()
  db.skip, db.lately, db.hud, db.arrows = {}, {}, false, true        -- (the chevrons first; the two lines at their own place)

  -- THE CLIENT. Three zones, 1000 x 1000 yards a map ( n falls as y grows, w falls as x grows ), Plague at the origin.
  local ZONE = { [1423] = { "Eastern Plaguelands", 0, 0, 0 }, [1458] = { "Undercity", 0, 5000, 0 }, [1454] = { "Orgrimmar", 1, 0, 0 }, [1453] = { "Stormwind City", 0, 9000, 0 } }
  local AREA = { [139] = "Eastern Plaguelands", [1497] = "Undercity", [1637] = "Orgrimmar", [1519] = "Stormwind City", [2017] = "Stratholme" }
  local vec = {} vec.__index = vec
  function vec:GetXY() return self.x, self.y end
  local function V(x, y) return setmetatable({ x = x, y = y }, vec) end
  E.CreateVector2D = V
  local me = { n = -500, w = -500, inst = 0, face = 0 }
  local wp, tracked, quest
  E.C_Map = {
    GetWorldPosFromMapPos = function(m, v) local z = ZONE[m] if not z then return nil end return z[2], V(z[3] - v.y * 1000, z[4] - v.x * 1000) end,
    GetMapInfo = function(m) return ZONE[m] and { name = ZONE[m][1], mapID = m, mapType = 3 } or nil end,
    GetAreaInfo = function(a) return AREA[a] end,
    GetMapChildrenInfo = function(top) if top ~= 947 then return nil end local o = {} for id, z in pairs(ZONE) do o[#o + 1] = { mapID = id, name = z[1], mapType = 3 } end
      o[#o + 1] = { mapID = 23, name = "Eastern Plaguelands", mapType = 3 } return o end,
    GetBestMapForUnit = function() return 1423 end,
    CanSetUserWaypointOnMap = function(m) return ZONE[m] ~= nil end,
    SetUserWaypoint = function(pt) if type(pt) ~= "table" or not pt.uiMapID then error("SetUserWaypoint wants a point") end wp = pt end,
    GetUserWaypoint = function() return wp end,
    ClearUserWaypoint = function() wp = nil tracked = false end,
    GetMapArtLayers = function() return { { layerWidth = 1002, layerHeight = 668, tileWidth = 256, tileHeight = 256 } } end,
    GetMapArtLayerTextures = function() return { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12 } end,
  }
  E.C_MapExplorationInfo = { GetExploredMapTextures = function() return { { textureWidth = 300, textureHeight = 200, offsetX = 10, offsetY = 20, fileDataIDs = { 21, 22 } } } end }
  E.UiMapPoint = { CreateFromCoordinates = function(m, x, y) return { uiMapID = m, position = V(x, y) } end }
  E.C_SuperTrack = { SetSuperTrackedUserWaypoint = function(v) tracked = v and true or false if tracked then quest = nil end end, IsSuperTrackingUserWaypoint = function() return tracked or false end,
    GetSuperTrackedQuestID = function() return quest end, SetSuperTrackedQuestID = function(q) quest = q end }
  E.C_TaxiMap = { GetTaxiNodesForMap = function(m) return m == 1423 and { { name = "Light's Hope Chapel, Eastern Plaguelands", position = V(0.8, 0.6) } } or nil end }
  E.UnitPosition = function() if me.hidden then return nil end return me.n, me.w, 0, me.inst end
  E.GetPlayerFacing = function() if me.hidden then return nil end return me.face end
  E.UnitFactionGroup = function() return "Horde", "Horde" end
  E.UnitClass = function() return "Shaman", "SHAMAN", 7 end
  E.GetServerTime = function() return 1000000 + math.floor(W.now) end
  E.InCombatLockdown = function() return W.combat end
  local mounted, speed, guid, bags = false, 0, nil, {}
  E.IsMounted = function() return mounted end
  E.GetUnitSpeed = function() return speed end
  E.UnitGUID = function(u) if u == "softinteract" then return guid end return keep.UnitGUID and keep.UnitGUID(u) end
  E.C_Item = setmetatable({ GetItemCount = function(id) return bags[id] or 0 end }, { __index = keep.C_Item })
  local cv = { SoftTargetInteract = "1" }
  E.C_CVar = { GetCVar = function(k) return cv[k] end, SetCVar = function(k, v) if W.combat then error("a fight") end cv[k] = tostring(v) return true end }
  E.PathlabAPI = nil
  local ms = 0
  E.debugprofilestop = function() ms = ms + 0.02 return ms end

  -- QUESTIE'S BOOK
  local function epl(...) return { [139] = { ... } } end
  local BOOK = {
    Item = { [12804] = { name = "Powerful Mojo" }, [13500] = { name = "Blood of Heroes", objectDrops = { 176213 } }, [17030] = { name = "Ankh", vendors = { 1, 2, 3 } },
      [14047] = { name = "Runecloth" }, [500] = { name = "Bloodhide Boots [PH]" } },
    Npc = {
      [1] = { name = "Hannah Akeley", spawns = { [1497] = { { 82, 15 } } }, friendlyToFaction = "H", subName = "Reagent Supplier", npcFlags = 4 },
      [2] = { name = "Kyra Boucher", spawns = { [1519] = { { 50, 50 } } }, friendlyToFaction = "A", subName = "Reagents", npcFlags = 4 },
      [3] = { name = "Horthus", spawns = { [1637] = { { 45, 56 } } }, friendlyToFaction = "AH", subName = "Reagents Vendor", npcFlags = 4 },
      [4] = { name = "Kardris Dreamseeker", spawns = { [1637] = { { 38, 36 } } }, friendlyToFaction = "H", subName = "Shaman Trainer", npcFlags = 16 },
      [5] = { name = "Karus", spawns = { [1637] = { { 49, 69 } } }, friendlyToFaction = "H", subName = "Banker", npcFlags = 256 },
      [6] = { name = "Plaguebat", spawns = epl({ 20, 20 }, { 25, 20 }), npcFlags = 0 },
      [7] = { name = "Seer Onku", npcFlags = 0 },
    },
    Object = { [176213] = { name = "Blood of Heroes", spawns = { [139] = { { 50, 45 }, { 50, 40 }, { 60, 40 }, { 60, 50 }, { 56, 46 }, { 90, 90 } }, [2017] = { { 10, 10 } } } },
      [9] = { name = "Mailbox", spawns = { [1637] = { { 50, 70 } } } }, [10] = { name = "Mailbox", spawns = { [1519] = { { 50, 70 } } } } },
  }
  local reads, lib = 0, {}
  for t, d in pairs(BOOK) do
    local ids = {}
    for id in pairs(d) do ids[#ids + 1] = id end
    table.sort(ids)
    lib[t] = { Get = function(id, f) reads = reads + 1 return d[id] and d[id][f] end, GetAllIds = function() return ids end }
  end
  E.GetLibQuestieDB = nil
  local function rows() local out = {} for _, r in ipairs(p.rows(1)) do out[#out + 1] = r end return out end
  local function row(text) for _, r in ipairs(rows()) do if r.text == text then return r end end end
  Q.lib, Q.book, Q.zones, Q.zoneBy, Q.areas, Q.rects, Q.towns = nil, nil, nil, nil, nil, nil, nil
  N.Words("blood of heroes")
  -- WITHOUT QUESTIE: what the game itself knows still works, what is missing is said
  local more = "Items, people, mailboxes"
  ok(row("No place by that name") and row(more) and row(more).act.fn == NS.Data.Open, "no Questie: it says what it needs, no error")
  N.Words("light's hope") local first = rows()[2]
  ok(first and first.act and first.act.word == "GO" and row(more) and not row("Reading the names"), "a town is found without it, with its GO", first and first.text)
  first.act.fn() ok(N.trip and N.trip.title == "Light's Hope Chapel", "and the arrow goes there", N.trip and N.trip.title) N.Stop() N.trip = nil
  N.Words("undercity") ok(rows()[1].text == "Undercity" and rows()[2].act.word == "GO", "a city too", rows()[1].text)
  N.Words("bank") ok(row("No place by that name") and row(more), "a bank needs names: said, nothing made up")
  N.Words("") ok(not row("Bank") and not row("Mailbox") and row("Dungeon entrances") and row(more), "nothing typed: only what it can find is offered")
  N.DB().lately = {} N.Words("blood of heroes")
  E.GetLibQuestieDB = function(v, who) if v ~= 7 or who ~= "BiSTools" then error("contract") end return lib end
  ok(not row(more), "with Questie: not a word about it")

  -- THE NAMES, a slice a frame
  ok(row("Reading the names") and Q.reading and not Q.Ready(), "the first search reads the names, and says so")
  local reader = Q.reader
  while Q.reading do reader:GetScript("OnUpdate")(reader, 0.01) end
  ok(Q.Ready() and #Q.book.nm == 14, "read: every name but the test ones", #Q.book.nm)
  local keepBook = Q.book
  Q.book = nil
  local slow = 0
  E.debugprofilestop = function() slow = slow + 3 return slow end
  local keepN = Q.MS
  local many = {}
  for i = 1, 200 do many[i] = i + 5000 end
  local keepIds = lib.Item.GetAllIds
  lib.Item.GetAllIds = function() return many end
  ok(Q.Read(4) == false and Q.book.read <= 50, "a slow computer: it stops after its share of the frame", Q.book.read)
  lib.Item.GetAllIds = keepIds
  Q.book, Q.MS = keepBook, keepN
  E.debugprofilestop = function() ms = ms + 0.02 return ms end

  -- THE SEARCH
  local function first(w) local l = Q.Things(w) return l[1] end
  ok(Q.Clean("I need an onk, please!") == "onk" and Q.Clean("where is the") == "the", "spoken words: only the thing is left", Q.Clean("I need an onk, please!"))
  local a = first("I need an onk")
  ok(a and a.title == "Ankh" and a.guess, "\"I need an onk\" = Ankh", a and a.title)
  ok(#a.sellers == 2 and a.sellers[1].title == "Hannah Akeley" and a.sellers[2].title == "Horthus", "sold by my side and neutral ones, this continent first", a.sellers[1] and a.sellers[1].title)
  ok(a.sellers[1].d and not a.sellers[2].d, "(the other continent has no yards)")
  ok(first("blod of heros").title == "Blood of Heroes", "a letter wrong in two words")
  ok(first("bank").people[1].title == "Karus" and first("bamk").people[1].title == "Karus", "the bank, also typed wrong")
  ok(#first("mailbox").spots == 1 and first("mailbox").spots[1].m == 1454, "mailboxes: not the ones in Stormwind")
  ok(first("trainer").people[1].title == "Kardris Dreamseeker", "my class trainer")
  -- the nearest of a trade without a search (the town card asks at every paint)
  local kS, walked, kI = Q.Search, 0, me.inst ok(Q.Near("bank") == nil and Q.First("bank").title == "Karus", "over the sea: the search finds the way") me.inst = 1 Q.Search = function(...) walked = walked + 1 return kS(...) end
  ok(Q.First("bank").title == "Karus" and Q.First("bank").d == first("bank").people[1].d and Q.First("bank").kind == "place" and #Q.First("bank").spots == 1, "the nearest bank, the same one the page shows")
  me.inst = 0 local kn, kw, sw = me.n, me.w, Q.Spot(1453, 0.5, 0.5) me.n, me.w = sw.n, sw.w      -- (in the middle of Stormwind)
  ok(Q.Near("vendor").title == "Hannah Akeley" and Q.Near("box") == nil, "the other side's sellers and mailboxes: never", Q.Near("vendor") and Q.Near("vendor").title) me.inst, me.n, me.w = 1, kn, kw
  ok(Q.First("mailbox").spots[1].m == 1454 and Q.First("vendor") and Q.First("vendor").npc, "a mailbox, any vendor") walked = 0 Q.First("bank") Q.First("vendor") Q.First("mailbox") ok(walked == 0, "no names walked", walked)
  ok(Q.First("onk").title == "Ankh" and walked == 1, "anything else: the search") Q.Search, me.inst = kS, kI
  ok(first("shaman trainer").people[1].title == "Kardris Dreamseeker" and first("undercity").spots[1].m == 1458, "a trainer by trade, a city")
  ok(first("chapel") and first("chapel").title == "Light's Hope Chapel", "a town by its flight point", first("chapel") and first("chapel").title)
  do                                                       -- (Arn, 26 Dec: Camp Mojache stood under "Ashenvale, other continent": the game's list for one zone holds all of them)
    local kT, kZ, kR, kS = E.C_TaxiMap, Q.zones, Q.Rect, Q.towns
    Q.zones = { { id = 1, name = "Ashenvale" }, { id = 2, name = "Badlands" }, { id = 3, name = "Feralas" }, { id = 4, name = "The Hinterlands" } }
    Q.Rect = function(m) return { inst = m == 2 and 0 or 1, n = m * 10000, w = 0, dn = -1000, dw = -1000 } end
    local all = { { name = "Camp Mojache, Feralas", at = { [1] = { 0.2, 3 }, [2] = { 0.5, 0.5 }, [3] = { 0.75, 0.44 } } }, { name = "Zoram'gar Outpost, Ashenvale", at = { [1] = { 0.1, 0.3 }, [3] = { 0.4, -5 } } },
      { name = "Old Post, Nowhere", at = { [1] = { 0.5, 9 }, [3] = { 0.5, 0.5 } } }, { name = "Far Post, Nowhere", at = { [1] = { 0.5, 9 } } } }
    E.C_TaxiMap = { GetTaxiNodesForMap = function(m) local out = {} for _, t in ipairs(all) do local p = t.at[m] if p then out[#out + 1] = { name = t.name, position = V(p[1], p[2]) } end end return out end }
    Q.towns = nil
    local by = {} for _, t in ipairs(Q.Towns()) do ok(not by[t.name], "each town once: " .. t.name) by[t.name] = t end
    ok(by["Camp Mojache"].zone == "Feralas" and by["Camp Mojache"].spot.m == 3 and by["Camp Mojache"].spot.y == 0.44, "Camp Mojache is in Feralas, where its name says, not in the first zone that lists it", by["Camp Mojache"].zone)
    ok(by["Zoram'gar Outpost"].zone == "Ashenvale", "a later zone does not take it away", by["Zoram'gar Outpost"].zone)
    ok(by["Old Post"].zone == "Feralas", "no zone of that name: the map it lies on", by["Old Post"].zone)
    ok(by["Far Post"].zone == "Ashenvale", "on none: better than nothing", by["Far Post"] and by["Far Post"].zone)
    local kI2, kn2, kw2 = me.inst, me.n, me.w me.inst, me.n, me.w = 1, 29000, 0
    for i, t in ipairs(Q.Towns()) do if t.name == "Camp Mojache" then local x = Q.Thing({ kind = "town", id = i, name = t.name }) ok(x.sub == "Feralas" and x.spots[1].d and x.spots[1].d < 1000, "on your continent: how far, in yards", x.spots[1].d) end end
    local z = Q.Thing({ kind = "zone", id = 1, name = "Ashenvale" }) ok(z.spots[1].d ~= nil, "a zone of your continent: yards too", z.spots[1].d)
    me.inst, me.n, me.w = kI2, kn2, kw2
    E.C_TaxiMap, Q.zones, Q.Rect, Q.towns = kT, kZ, kR, kS
  end
  ok(#Q.Things("runecloth") == 0 and Q.none == "Runecloth", "a thing nobody knows a place for: named, not \"nothing\"")
  ok(#Q.Things("zzzz") == 0 and Q.none == nil and #Q.Things("") == 0, "nothing: nothing")
  ok(Q.AreaMap(139) == 1423, "two maps of one name: Forever's own")
  local blood = first("blood of heroes")
  ok(#blood.spots == 6 and blood.ids[176213] and blood.inside[1] == "Stratholme", "its spots, its number, and the dungeon it is in too", #blood.spots)
  ok(blood.spots[1].x == 0.5 and blood.spots[1].y == 0.45 and math.abs(blood.spots[1].d - 50) < 0.01, "nearest first, in yards", blood.spots[1].d)

  -- GATHERMATE2: one it has already (5 yd off), one new
  local GM = { nodeIDs = { Treasure = { ["Blood of Heroes"] = 77 } }, DecodeLoc = function(_, c) return math.floor(c / 1000) / 1000, (c % 1000) / 1000 end,
    GetNodesForZone = function(_, z, kind) local t = z == 1423 and kind == "Treasure" and { [505450] = 77, [300300] = 77, [310310] = 5 } or {} return pairs(t) end }
  E.LibStub = setmetatable({ GetLibrary = function(_, n) if n == "AceAddon-3.0" then return { GetAddon = function(_, x) return x == "GatherMate2" and GM or nil end } end return keep.LibStub and keep.LibStub(n, true) end },
    { __index = keep.LibStub, __call = function(_, ...) return keep.LibStub(...) end })
  ok(#first("blood of heroes").spots == 7, "GatherMate2's own find is added, the one Questie knows is not twice", #first("blood of heroes").spots)
  local mineOnly = 0 for _, q in ipairs(first("blood of heroes").spots) do if math.abs(q.x - 0.3) < 0.001 and math.abs(q.y - 0.3) < 0.001 then mineOnly = mineOnly + 1 end end
  ok(mineOnly == 1, "the new one, not the twin, not another node")
  E.LibStub = keep.LibStub

  -- LOOPS
  local sq = {}
  for i, c in ipairs({ { 0, 0 }, { 100, 100 }, { 0, 100 }, { 100, 0 } }) do sq[i] = { n = c[1], w = c[2], inst = 0 } end
  local loop, len = Q.Loop(sq)
  ok(#loop == 4 and math.abs(len - 400) < 0.01, "a square is walked round, never across", len)
  local best = Q.Loop(blood.spots, 5)
  local far = false
  for _, s in ipairs(best) do if s.x == 0.9 then far = true end end
  ok(#best == 5 and not far, "the best loop leaves the far one out")
  ok(Q.Loop({ sq[1], sq[2] }) == nil, "two spots are no loop")
  math.randomseed(7)
  local lot = {}
  for i = 1, 90 do lot[i] = { n = math.random() * 1000, w = math.random() * 1000, inst = 0, m = 1423, x = 0, y = 0 } end
  local all, allLen = Q.Loop(lot)
  local seen = {}
  for _, s in ipairs(all) do seen[s] = true end
  local nseen = 0 for _ in pairs(seen) do nseen = nseen + 1 end
  ok(#all == 90 and nseen == 90 and allLen < 9000, "a whole zone: every spot once, and no zigzag", allLen)

  -- THE PAGE
  N.Words("blood of heroes")
  ok(row("Nearest") and row("Nearest").right == "50 yd" and row("Best loop, 6 spots") and row("Stratholme"), "found: nearest, best loop, and what is inside a dungeon")
  ok(not row("Whole zone, 6 spots"), "(few spots: the best loop is the whole zone)")
  local loops, realLoop = 0, Q.Loop
  Q.Loop = function(...) loops = loops + 1 return realLoop(...) end
  for _ = 1, 10 do p.rows(1) end
  ok(loops == 0, "BUDGET: painted again, no loop is summed again", loops)
  N.AddCircle(blood.key, 1423, 0.9, 0.9, 30) loops = 0 p.rows(1) ok(loops == 1 and row("Best loop, 5 spots"), "a circle: once more", loops)
  N.DropCircle(blood.key, 1423, 1) Q.Loop = realLoop
  N.Words("") ok(row("Bank") and row("Mailbox") and (p.hero(1) or {}).art ~= "nav", "nothing typed: the places everybody needs")

  -- A TRIP. The clock and the look by hand.
  W.combat = false
  local function look(s) for _ = 1, math.max(1, math.floor((s or 0.1) / 0.1 + 0.5)) do W.now = W.now + 0.1 N.Tick() end end
  local function at(x, y) me.n, me.w = -y * 1000, -x * 1000 end
  local born = 0                                            -- (every node its own GUID, as the client's)
  local function see(id) born = born + 1 guid = id and ("GameObject-0-4000-0-1-%d-%05d"):format(id, born) or nil N.OnEvent(N.ev, "PLAYER_SOFT_INTERACT_CHANGED") end
  ok(not N.trip and (not N.ev or not N.ev:GetScript("OnUpdate")), "no trip: nothing runs")
  ok(N.Go(blood) and N.trip.at.y == 0.45 and N.ev:GetScript("OnUpdate") and N.ev.events.BAG_UPDATE_DELAYED, "GO: to the nearest, and it listens")
  ok(cv.SoftTargetInteract == "3" and db.cv.SoftTargetInteract == "1", "the soft target on, mine kept")
  ok(db.lately[1] == "Blood of Heroes", "remembered")
  -- 0.45 is north of 0.50, I look north: straight ahead
  ok(math.abs(N.Turn()) < 0.001, "facing it: the arrow is straight up", N.Turn())
  me.face = math.pi / 2 ok(math.abs(N.Turn() + math.pi / 2) < 0.001, "facing west: it is to my right (-)", N.Turn()) me.face = 0
  do                                                        -- (Arn, 23 Dec: "a 3d model thats rotating so we know what we are looking for")
    local M0, t = NS.NavModels, N.trip
    ok(M0[176213] == 203722 and M0[1731] == 219514, "Blood of Heroes and copper have their models")
    local id, ids = t.at.id, t.ids
    NS.NavModels = { [5] = 55, [6] = 66, [N.MAILBOX] = 77 }
    t.ids = { [6] = true, [5] = true, [4] = true }
    t.at.id = 6 ok(N.Look().file == 66, "the one at this stop")
    t.at.id = nil ok(N.Look().file == 55, "a spot without a number: one of its kind, always the same", N.Look().file)
    t.ids = { [4] = true } local l = N.Look() ok(not l or not l.file and l.icon, "no model of it: its picture, or nothing")
    t.kind = "place" t.at.id = 6 l = N.Look() ok(not l or not l.file, "a place: a person's number is not a thing's")
    t.thing.box = true t.at.id = nil ok(N.Look().file == 77, "a mailbox") t.thing.box = nil
    t.thing.npc = 3323 ok(N.Look().npc == 3323, "a person")
    t.body = true ok(N.Look() == nil, "on the way to my body: nothing to look for") t.body, t.thing.npc = nil, nil
    t.kind, t.ids, t.at.id, NS.NavModels = "node", ids, id, M0
  end
  speed = 10 ok(math.abs(N.Eta() - 5) < 0.01, "50 yards at 10 a second", N.Eta())
  local h = p.hero(1)
  ok(h.art == "nav" and h.big == "50 yd" and h.small == "Blood of Heroes" and not h.dim, "the arrow's page", h.big)
  local function key(w) for _, k in ipairs(p.keys(1)) do if k.word == w then return k end end end
  ok(p.big(1).word == "NOTHING THERE" and not key("SKIP") and key("END") and key("MAP") and key("HUD ON") and p.find(1) == nil, "its keys, and no search line on the way")
  -- nothing there
  at(0.5, 0.438) look(1.0) ok(N.trip.at.y == 0.45 and N.trip.empty == 0, "12 yards off: too far to say")
  at(0.5, 0.4395) look(0.2) ok(N.trip.at.y == 0.45, "10 and a half: a moment for the client to name it")
  look(0.2) ok(N.trip.empty == 1 and N.trip.state == "go" and N.trip.at.x == 0.5 and N.trip.at.y == 0.4, "nothing named: on to the next at once, never stopped", N.trip.at.x .. "," .. N.trip.at.y)
  ok(p.hero(1).small == "Not there. Next one.", "and the phone says why the arrow turned", p.hero(1).small)
  -- it was there after all (the data's spot lay some yards off)
  at(0.5, 0.445) see(176213) ok(N.trip.at.y == 0.45 and N.trip.state == "seen" and N.trip.empty == 0 and p.hero(1).small == "Here it is", "named a moment later: taken back", N.trip.at.y)
  ok(db.sights[#db.sights] == "5", "how far off it was, written down", db.sights[#db.sights])
  see(nil) look(1.5) ok(N.trip.at.y == 0.4 and N.trip.empty == 1, "gone again: somebody was faster", N.trip.at.y .. " " .. N.trip.empty)
  W.now = W.now + 2 ok(p.hero(1).small == "Blood of Heroes", "said for a moment only")
  W.now = W.now + N.BACK see(176213) ok(N.trip.at.y == 0.45 and N.trip.empty == 1 and N.trip.state == "seen", "much later: a new one, the count stays", N.trip.at.y) see(nil) look(1.5)
  -- one there: seen, picked up
  at(0.5, 0.42) see(176213) ok(N.trip.state == "seen" and p.hero(1).small == "Here it is", "seen 20 yards off")
  at(0.5, 0.401) look(4) ok(N.trip.state == "seen", "standing at it, still there: never empty")
  bags[13500] = 1 N.OnEvent(N.ev, "BAG_UPDATE_DELAYED")
  ok(N.trip.got == 1 and N.trip.state == "got", "in the bags: got it")
  look(1.0) ok(N.trip.state == "got", "(the same one still under the cursor counts once)")
  N.OnEvent(N.ev, "PLAYER_SOFT_INTERACT_CHANGED")
  look(0.8) see(nil) ok(N.trip.state == "go" and N.trip.at.x == 0.56, "and on", N.trip.at.x)
  -- another thing in reach is not mine
  see(181620) ok(N.trip.state == "go", "a chest is not a Blood of Heroes") see(nil)
  -- on the way: one of another spot
  at(0.6, 0.41) see(176213) ok(N.trip.at.x == 0.6 and N.trip.at.y == 0.4 and N.trip.state == "seen", "one seen at another spot on the way: that one first", N.trip.at.x .. "," .. N.trip.at.y)
  see(nil) look(1.5) ok(N.trip.state == "go" and N.trip.at.x == 0.6, "lost from sight from afar: still going there")
  -- a fight
  do                                                        -- (Arn, 23 Dec: "it wont update to the next node in combat")
    local t, was, e0 = N.trip, N.trip.at, N.trip.empty
    at(0.6, 0.401) me.n, me.w = was.n + 5, was.w W.combat = true
    look(0.5) ok(t.at == was, "in a fight: a longer look") look(0.4) ok(t.at ~= was and t.empty == e0 + 1, "then on to the next, in the middle of the fight", t.empty)
    me.n, me.w = was.n + 5, was.w see(176213) ok(t.at == was and t.state == "seen" and t.empty == e0 and db.sights[#db.sights] == "5 fight", "named late: taken back, and written down", db.sights[#db.sights])
    at(0.6, 0.41) see(nil) look(1.5) at(0.6, 0.401) W.combat = false ok(t.at == was and t.state == "go" and t.empty == e0, "(as before it)", t.state)
  end
  local e0 = N.trip.empty mounted = true look(0.4) ok(N.trip.empty == e0 + 1 and N.trip.at.x ~= 0.6, "riding: the same, no waiting", N.trip.at.x) mounted = false
  -- skip them all: round again to the one looked at longest ago
  for _ = 1, 3 do N.On() W.now = W.now + 2 end
  ok(N.trip.at.x == 0.5 and N.trip.at.y == 0.45, "all looked at: the one longest ago", N.trip.at.x .. "," .. N.trip.at.y)
  -- a hidden position
  me.hidden = true look(1) ok(N.Turn() == nil and p.hero(1).dim and p.hero(1).small == "no position in here", "in a dungeon: faint, and it says so") me.hidden = nil
  N.Stop()
  ok(not N.trip and cv.SoftTargetInteract == "1" and not db.cv and not N.ev:GetScript("OnUpdate") and not N.ev.events.BAG_UPDATE_DELAYED, "END: my setting back, deaf")
  ok(N.said == "1 picked up, 2 empty" and row("1 picked up, 2 empty"), "and what came of it", N.said)
  do                                                        -- (begun in a fight: the client's eyes cannot be opened, so nothing is called empty)
    W.combat = true N.looked = {} N.Go(blood) local was = N.trip.at me.n, me.w = was.n + 5, was.w look(5)
    ok(N.trip.at == was and N.trip.empty == 0, "a trip begun in a fight: nothing is called empty") W.combat = false N.OnEvent(N.ev, "PLAYER_REGEN_ENABLED")
    look(0.5) ok(N.trip.empty == 1, "after it: judged") N.Stop(nil, true) N.looked = {}
  end
  -- ended in a fight: the setting waits
  N.Go(blood) W.combat = true N.Stop() ok(cv.SoftTargetInteract == "3" and N.ev.events.PLAYER_REGEN_ENABLED, "ended in a fight: the setting waits for its end")
  W.combat = false N.OnEvent(N.ev, "PLAYER_REGEN_ENABLED") ok(cv.SoftTargetInteract == "1" and not N.ev.events.PLAYER_REGEN_ENABLED, "then back, and deaf")
  -- a reload in the middle
  N.looked = {} N.Go(blood) R:Get("nav"):OnLogin(db) ok(cv.SoftTargetInteract == "1" and not db.cv, "a /reload on a trip: my setting back") N.Stop(nil, true)

  -- IN A FIGHT, on the real phone (Arn, 23 Dec: "let me click the move on to next if i am in combat pls")
  do
    local Dk, on = H.Dk, R:Enabled("deck")
    BiSTheme.DECK_LOGIN = true R:SetEnabled("deck", true)
    N.looked = {} at(0.5, 0.5) N.Go(blood) Dk.Show() Dk.Open("BiSTools:tool-nav") W.combat = true Dk.Fight(true)
    local function piece(kind, word) for _, w in ipairs(Dk.frame.pieces) do if w:IsShown() and w.kind == kind and (not word or w.a.said == word) then return w end end end
    local s0, big = N.trip.at, piece("big")
    ok(big and not Dk.Waits(big) and Dk.frame.strata == Dk.STRATA, "Nav stays in front in a fight", tostring(Dk.frame.strata) .. " " .. tostring(big and Dk.Waits(big)) .. " " .. tostring(big and big.tip))
    big:GetScript("OnClick")(big, "LeftButton") ok(N.trip.at ~= s0 and N.trip.empty == 1, "NOTHING THERE pressed in a fight: on to the next")
    do                                                      -- (his window, 229 x 365, on a loop: every key is there)
      N.looked = {} N.Go(blood, { loop = "best" }) W.combat = false Dk.Fight(false) Dk.WinOut("BiSTools:tool-nav")
      local sw = Dk.winSurfs["BiSTools:tool-nav"] sw.W, sw.H = 229, 365 sw.frame:SetSize(229, 365) Dk.WinPaint("BiSTools:tool-nav", true)
      local seen, low = {}, 0
      for _, w in ipairs(sw.frame.pieces) do if w:IsShown() and (w.kind == "key" or w.kind == "big" or w.kind == "hero") then seen[w.a.said or w.kind] = w end end
      ok((seen["HUD OFF"] or seen["HUD ON"]) and seen.REVERSE and seen.MAP and seen.END and seen["NOTHING THERE"], "four keys and the big one, in the small window")
      -- its SETTINGS, the same window (Arn, 23 Dec, his picture: two switches of three)
      sw.tab = 2 Dk.WinPaint("BiSTools:tool-nav", true) ok(sw.roll, "(a picture on top)") sw.roll.k, sw.roll.to = 1, 1      -- (rolled up, as in his)
      Dk.WinPaint("BiSTools:tool-nav", true) local got = {}
      for _, w in ipairs(sw.frame.pieces) do if w:IsShown() and w.kind == "row" then got[#got + 1] = w.a.said end end
      local said = table.concat(got, ", ")
      ok(said:find("Line on the ground, Arrows on the ground, Sounds, Reticle, Show it", 1, true), "Nav's own switches and the reticle's first are in sight in his small window, the rest is a turn of the wheel", said)
      local all, heads = {}, 0
      for _, r in ipairs(Dk.defs["BiSTools:tool-nav"].page.rows(2)) do if r.head then heads = heads + 1 else all[#all + 1] = r.text end end
      ok(heads == 2 and #all == 12 and #R:Get("nav").options == 13, "its switches under two headings, the reticle and the memory; Cultivation is only for who has it", table.concat(all, ", ")) sw.tab = 1
      Dk.WinClose("BiSTools:tool-nav") N.looked = {} N.Go(blood) Dk.Show() Dk.Open("BiSTools:tool-nav") W.combat = true Dk.Fight(true) s0 = N.trip.at big = piece("big")
    end
    ok(not Dk.Waits(piece("key", "END")) and not Dk.Waits(piece("key", "MAP")), "END too, and its map (a plain window of ours)")
    local e = piece("key", "END") e:GetScript("OnClick")(e, "LeftButton") ok(not N.trip and Dk.frame.strata == Dk.FIGHT_STRATA, "ended: the phone is under the bars again")
    W.combat = false Dk.Fight(false) N.OnEvent(N.ev, "PLAYER_REGEN_ENABLED") Dk.page = "home" Dk.Hide() R:SetEnabled("deck", on)
  end
  -- YOUR EARS (Arn, 23 Dec: "any chance for sound effect?")
  do
    local S, n0 = N.SOUNDS, 0
    for _, id in pairs(S) do ok(id ~= 3081, "never the whisper bell: chat addons mute it") end
    local function heard() local t = {} for i = n0 + 1, #W.sounds do t[#t + 1] = W.sounds[i] end n0 = #W.sounds return table.concat(t, " ") end
    N.looked = {} at(0.5, 0.5) N.Go(blood) heard()
    N.Nothing() ok(heard() == tostring(S.empty), "an empty spot: a tick") N.On() ok(heard() == "", "SKIP is silent")
    me.n, me.w = N.trip.at.n + 15, N.trip.at.w see(176213) ok(heard() == tostring(S.seen), "really there: the bell")
    local g = guid see(nil) look(2) ok(N.trip.state == "go", "out of sight", N.trip.state) guid = g N.See() ok(N.trip.state == "seen" and heard() == "", "the same one again: once", N.trip.state)
    N.On("got") ok(heard() == tostring(S.got), "picked up: the chime") see(nil) N.Stop(nil, true)
    local opt for _, o in ipairs(R:Get("nav").options) do if o.label == "sounds" then opt = o end end
    opt.set(N.DB(), false) ok(opt.get(N.DB()) == false, "a switch") N.looked = {} N.Go(blood) heard() N.Nothing() ok(heard() == "", "off: not a sound") N.Stop(nil, true)
    opt.set(N.DB(), true) ok(opt.get(N.DB()) and heard() == tostring(S.seen), "on again: you hear the bell")
  end
  -- NOTHING THERE: seen from afar (mobs on it)
  N.looked = {} at(0.5, 0.5) N.Go(blood) local stopA = N.trip.at
  p.big(1).fn() ok(N.trip.empty == 1 and N.trip.at ~= stopA and N.trip.state == "go", "NOTHING THERE: counted, and on to the next", N.trip.empty)
  stopA = N.trip.at W.combat = true BiSTools_NavNothing() W.combat = false ok(N.trip.at ~= stopA and N.trip.empty == 2, "the key does it too, also in a fight")
  R:SetEnabled("nav", false) ok(not N.trip and pcall(BiSTools_NavNothing) and p.big(1) == nil, "switched off: the key does nothing") R:SetEnabled("nav", true)
  N.Go(a.sellers[1]) stopA = N.trip.at ok(p.big(1) == nil and not N.Nothing() and N.trip.at == stopA, "a seller: no such button") N.Stop(nil, true)
  -- one spot only, and I stay on it: empty once, and it goes on looking
  N.looked = {} N.Go(blood, { spots = { blood.spots[1] } }) me.n, me.w = blood.spots[1].n + 3, blood.spots[1].w
  look(0.4) ok(N.trip.state == "empty" and N.trip.empty == 1 and p.hero(1).small:find("Not here"), "one spot: it says so and stays", N.trip.state)
  look(8) ok(N.trip.empty == 1, "counted once", N.trip.empty) see(176213) look(2) ok(N.trip.state == "seen", "it came back while I stood there", N.trip.state) see(nil) N.Stop(nil, true)
  -- named already when it becomes the stop: no event tells of it
  N.looked = {} me.n, me.w = blood.spots[1].n + 3, blood.spots[1].w born = born + 1 guid = ("GameObject-0-4000-0-1-176213-%05d"):format(born)
  N.Go(blood) look(0.6) ok(N.trip.state == "seen" and N.trip.empty == 0, "asked before it is called empty", N.trip.state) guid = nil N.Stop(nil, true)

  -- THE OTHER WAY ROUND (Arn, 23 Dec: "i reloaded ... its making me double back can we put a button that routes us the other way")
  do
    local function k(w) for _, x in ipairs(p.keys(1)) do if x.word == w then return x end end end
    local before = {} for at0, x in pairs(N.looked) do before[at0] = x end
    N.looked = {} at(0.5, 0.5) N.Go(blood) ok(not k("REVERSE") and not N.Reverse(), "no loop: no such key") N.Go(blood, { loop = "best" })
    local t = N.trip local o, first = t.order, t.at
    local function pos() for i, q in ipairs(o) do if q == t.at then return i end end end
    local i1 = pos() ok(t.i == i1 and k("REVERSE") and k("REVERSE").fight, "a loop has it, in a fight too")
    k("REVERSE").fn() ok(pos() == (i1 - 2) % 6 + 1 and t.i == pos(), "the stop before it", pos())
    k("REVERSE").fn() ok(t.at == first, "again: as it was")
    N.On("got") W.now = W.now + 2 look(0.1) N.On("got") W.now = W.now + 2 look(0.1) ok(pos() == (i1 + 1) % 6 + 1, "two done, on the way to the third", pos())
    N.Reverse() ok(pos() == (i1 - 2) % 6 + 1, "turned round: past the two just looked at", pos())
    N.On("got") W.now = W.now + 2 look(0.1) ok(pos() == (i1 - 3) % 6 + 1, "and on that way", pos())
    N.looked = {} local far = o[(i1 + 2) % 6 + 1] me.n, me.w = far.n, far.w N.Start() ok(N.Next() == far and N.Next() == o[(i1 + 1) % 6 + 1], "started anew while turned round: the nearest, then backwards")
    N.Go(blood, { loop = "best" }) N.looked = {} at(0.5, 0.5) N.Go(blood, { loop = "best" }) N.On("got") W.now = W.now + 2 look(0.1)
    -- a /reload: what was looked at is still known
    ok(db.looked == N.looked and next(db.looked), "kept") N.Stop(nil, true)
    me.n, me.w = first.n, first.w db.looked.old, db.looked.odd = 1, "x"
    R:Get("nav"):OnLogin(db) ok(next(N.looked) and not N.looked.old and not N.looked.odd, "after a /reload: still known, the old ones gone")
    N.Go(blood, { loop = "best" }) ok(N.trip.at ~= first and not N.looked[("%d:%.4f:%.4f"):format(N.trip.at.m, N.trip.at.x, N.trip.at.y)], "the loop starts at one not looked at, though I stand on another")
    local T1 = select(2, next(N.looked)) for _, q in ipairs(N.trip.order) do N.looked[("%d:%.4f:%.4f"):format(q.m, q.x, q.y)] = T1 end
    local ti = N.trip.i N.Reverse() ok(N.trip and N.trip.i == (ti - 2) % 6 + 1, "all looked at: simply the one before", N.trip and N.trip.i)
    N.Stop(nil, true) N.Go(blood, { loop = "best" }) ok(N.trip.at == first, "all looked at: the nearest", N.trip.i) N.Stop(nil, true)
    N.looked = before at(0.5, 0.5)
  end

  -- IT CARRIES ON AFTER A /RELOAD (Arn, 23 Dec: "yes build it so the trip carries on after reload")
  do
    local before = {} for k0, x in pairs(N.looked) do before[k0] = x end
    local tool = R:Get("nav")
    local function reload(wait, change)                     -- (what the client does: the table to disk and back, everything in memory gone)
      R:Fire("OnLogout")
      local function copy(v) if type(v) == "table" then local o = {} for a0, b0 in pairs(v) do o[a0] = copy(b0) end return o end
        if type(v) == "function" or type(v) == "userdata" then error("cannot be saved") end return v end
      local kept = copy(db.trip) local gone = N.trip and N.trip.thing.spots
      N.trip = nil N.Listen(false) if NS.NavHud then NS.NavHud.On(false) end
      db.trip = kept if change and kept then change(kept) end
      tool:OnLogin(db) ok(db.trip == nil, "read once") W.runAfters(wait or 1.1) return gone
    end
    N.looked = {} at(0.5, 0.5) N.Go(blood, { loop = "best" }) N.trip.note = "for me" N.Reverse()
    N.On("got") W.now = W.now + 2 look(0.1) N.On("empty")
    local t0 = N.trip local i, x, y = t0.i, t0.at.x, t0.at.y
    local old = reload()
    local t = N.trip
    ok(t and t ~= t0 and t.loop == "best" and t.dir == -1 and t.i == i and t.at.x == x and t.at.y == y, "the same loop, way round and stop", t and t.i .. " " .. i)
    ok(t.got == 1 and t.empty == 1 and t.note == "for me" and t.title == "Blood of Heroes" and t.thing.spots ~= old and #t.thing.spots == #blood.spots, "its counts, its note, every spot of the thing")
    ok(cv.SoftTargetInteract == "3" and N.ev:GetScript("OnUpdate"), "the client's eyes open, and it listens")
    me.n, me.w = t.at.n + 3, t.at.w see(176213) ok(t.state == "seen", "it knows the blood when it sees it") at(0.5, 0.5) see(nil) look(2)
    N.On("got") local done = N.trip.at reload() ok(N.trip.at.x ~= done.x or N.trip.at.y ~= done.y, "picked up as I reloaded: the one after it")
    N.Go(blood) N.On() x, y = N.trip.at.x, N.trip.at.y reload() ok(N.trip.at.x == x and N.trip.at.y == y and not N.trip.order, "no loop: the same spot")
    N.Go(blood, { spots = { blood.spots[2], blood.spots[3] } }) reload() ok(#N.trip.spots == 2 and #N.trip.thing.spots == #blood.spots, "only some of its spots: those")
    reload(nil, function(k) k.at = k.at - N.RELOAD end) ok(not N.trip, "a trip of long ago is over")
    N.Go(blood) reload(nil, function(k) k.who = "Player-1-other" end) ok(not N.trip, "nor another character's")
    N.Go(blood) reload(0.2) ok(not N.trip, "(not before the client is ready)") N.Go(a.sellers[1]) W.runAfters(2) ok(N.trip.kind ~= "node", "I went somewhere else meanwhile: that stays") N.Stop(nil, true)
    N.Go(blood) R:Fire("OnLogout") local k = db.trip N.Stop(nil, true) R:SetEnabled("nav", false) ok(not N.Resume(k), "switched off: no trip") R:SetEnabled("nav", true)
    N.said = nil ok(not N.Resume({ spots = { "x", 5 } }) and not N.trip and not N.said, "a broken save: nothing, and no error")
    R:Fire("OnLogout") ok(db.trip == nil, "no trip: nothing written")
    N.looked = before at(0.5, 0.5)
  end

  -- YOU DIED (Arn, 23 Dec: "not sure if when i die it points me to my body or the last node")
  do
    local ghost, body, bodyMap, asked = false, nil, 1423, {}
    local kg, kd = rawget(E, "UnitIsGhost"), rawget(E, "C_DeathInfo")
    E.UnitIsGhost = function(u) if type(u) ~= "string" then error("UnitIsGhost") end return ghost end
    E.C_DeathInfo = { GetCorpseMapPosition = function(m) if type(m) ~= "number" then error("map") end asked[#asked + 1] = m return m == bodyMap and body or nil end }
    NS.NavLuck.Forget() N.looked = {} at(0.5, 0.5) N.Go(blood, { loop = "best" }) N.On() local stop, i, empty = N.trip.at, N.trip.i, N.trip.empty
    look(0.4) ok(N.trip.at == stop and #asked == 0, "alive: nobody asks for a body")
    ghost = true look(0.2) ok(N.trip.at == stop and not N.trip.body, "a ghost, and the game does not say where the body is: the stop stays")
    body = V(0.3, 0.7) look(0.1)
    ok(N.trip.body and N.trip.at.x == 0.3 and N.trip.at.y == 0.7 and p.hero(1).small == "Your body" and p.kicker() == "YOU DIED", "a ghost: to my body, and it says so", p.hero(1).small)
    ok(p.big(1) == nil and not key("SKIP") and key("END") and not N.Nothing(), "nothing to skip on the way there")
    at(0.3, 0.7) see(176213) look(3) see(nil) ok(N.trip.body and N.trip.empty == empty and N.trip.state == "go", "stood on it: no node is counted")
    ghost = false look(0.1) ok(not N.trip.body and N.trip.at == stop and N.trip.i == i and p.hero(1).small == "Blood of Heroes", "alive again: the stop I was going to")
    N.On("got") ghost = true look(0.1) ok(N.trip.body, "died as it was picked up") ghost = false look(0.1) ok(N.trip.at ~= stop and N.trip.i == i + 1, "alive: on to the next, not back to it", N.trip.i)
    -- the graveyard is another zone's: the body is on the stop's map
    bodyMap = N.trip.goal.m local kb = E.C_Map.GetBestMapForUnit E.C_Map.GetBestMapForUnit = function() return 1454 end
    ghost = true asked = {} look(0.1) ok(N.trip.body and asked[1] == 1454 and asked[2] == bodyMap, "a graveyard in the next zone: found all the same") E.C_Map.GetBestMapForUnit = kb
    ghost = false look(0.1) N.trip.state = "here" ghost = true look(0.1) ok(not N.trip.body and N.trip.state == "here", "arrived, and died there: the trip was over") N.trip.state = "go"
    E.C_DeathInfo = nil ghost = false look(0.1) ghost = true look(0.3) ok(not N.trip.body, "no such call in the client: as before, no error") ghost = false
    N.Stop(nil, true) E.UnitIsGhost, E.C_DeathInfo = kg, kd N.looked = {} me.n, me.w = blood.spots[1].n + 3, blood.spots[1].w
  end

  -- A PERSON: you arrive once
  me.inst = 0 at(0.5, 0.5)
  local seller = a.sellers[1]
  N.Go(seller) ok(cv.SoftTargetInteract == "1", "a seller needs no soft target")
  local keepAt = { me.n, me.w } me.n, me.w = seller.spots[1].n + 3, seller.spots[1].w
  local ears = #W.sounds
  look(0.1) look(0.3) ok(#W.sounds == ears + 1 and W.sounds[#W.sounds] == N.SOUNDS.here, "there: one ping")
  ok(N.trip.state == "here" and p.hero(1).big == "Arrived" and key("DONE"), "at the seller: arrived")
  me.n, me.w = keepAt[1], keepAt[2] look(0.1) ok(not N.trip, "walked away: over")

  -- A LOOP, and CIRCLES
  N.Go(blood, { loop = "best" })
  ok(N.trip.order and #N.trip.order == 6 and p.boxes(1)[2][2] == N.trip.i .. " of 6", "a loop: stop n of m")
  local was = N.trip.at
  -- one named at a stop further round: there first, and the loop goes on from it
  do
    local t = N.trip
    local j = (t.i + 2) % #t.order + 1
    local far = t.order[j]
    me.n, me.w = far.n + 12, far.w see(176213)
    ok(t.at == far and t.i == j and t.state == "seen", "a loop: one seen at a later stop, that one first", t.i .. " " .. j)
    bags[13500] = (bags[13500] or 0) + 1 N.OnEvent(N.ev, "BAG_UPDATE_DELAYED") look(1.8) see(nil)
    ok(t.at == t.order[j % #t.order + 1] and t.state == "go", "and on to the one after it", t.i)
    was = t.at at(0.5, 0.5)
  end
  N.AddCircle("other", 1423, 0.5, 0.45, 100) ok(N.trip.at == was and #N.trip.order == 6, "a circle of another thing changes nothing")
  N.AddCircle(blood.key, 1423, 0.5, 0.42, 60)
  ok(#N.trip.order == 4 and N.trip.at.x >= 0.55, "a circle over two spots: the loop runs without them, at once", #N.trip.order)
  ok(#(N.Kept(blood.key, blood.spots)) == 4 and select(2, N.Kept(blood.key, blood.spots)) == 2, "left out of everything of that thing")
  N.AddCircle(blood.key, 1423, 0.6, 0.5, 900) ok(not N.trip and N.said:find("circles"), "all of it circled: the trip ends, and says why")
  N.Words("blood of heroes") ok(row("Your circles cover every spot"), "the page says so too")
  ok(N.DropCircle(blood.key, 1423, 2) and #N.Circles(blood.key, 1423) == 1 and not N.DropCircle(blood.key, 1423, 5), "one taken back")
  ok(N.DropCircle(blood.key, 1423, 1) and db.skip[blood.key] == nil, "the last one: nothing kept")

  -- THE MAP WINDOW
  local cx, cy = 0, 0
  E.GetCursorPosition = function() return cx, cy end
  ok(Map.Open(blood) and Map.map == 1423 and Map.frame:IsShown(), "the window opens on the zone I stand in")
  ok(math.abs(Map.W / Map.H - 1.43) < 0.01, "1.43:1")
  local art = Map.frame.art
  art.GetLeft, art.GetBottom, art.GetEffectiveScale = function() return 100 end, function() return 50 end, function() return 1 end
  local function mouse(x, y) cx, cy = 100 + x * Map.AW, 50 + (1 - y) * Map.AH end
  local function shown(l) local k = 0 for _, t in ipairs(l) do if t:IsShown() then k = k + 1 end end return k end
  ok(shown(art.dots) == 6 and shown(art.lines) == 6 and shown(art.pieces) == 14, "its spots, the loop, the zone's picture", shown(art.dots) .. "/" .. shown(art.lines) .. "/" .. shown(art.pieces))
  mouse(0.5, 0.42) Map.Down() mouse(0.56, 0.42) Map.Move()
  ok(Map.drag and math.abs(Map.drag.r - 60) < 0.5 and shown(art.rings) == 1, "dragging: the circle grows with the mouse", Map.drag and Map.drag.r)
  Map.Up("LeftButton")
  local c = N.Circles(blood.key, 1423)[1]
  ok(c and math.abs(c.x - 0.5) < 0.001 and math.abs(c.r - 60) < 0.5 and Map.words:find("2 left out"), "let go: saved, and two spots are out", Map.words)
  ok(shown(art.lines) == 4, "the loop goes round it")
  mouse(0.2, 0.2) Map.Down() mouse(0.205, 0.2) Map.Move() Map.Up("LeftButton") ok(#N.Circles(blood.key, 1423) == 1, "a click on open ground: nothing")
  mouse(0.52, 0.42) Map.Down() Map.Up("LeftButton") ok(#N.Circles(blood.key, 1423) == 0, "a click on the circle: gone")
  mouse(0.9, 0.9) Map.Down() mouse(1.4, 0.9) Map.Move() Map.Up("LeftButton") ok(#N.Circles(blood.key, 1423) == 0, "off the map before it grew: nothing")
  mouse(0.5, 0.42) Map.Down() mouse(0.56, 0.42) Map.Move() Map.frame:Hide() Map.frame:GetScript("OnHide")(Map.frame) ok(not Map.drag, "closed while dragging: let go")
  Map.Open(blood) Map.Go("all") ok(N.trip and N.trip.loop == "all", "WHOLE ZONE starts it") N.Stop(nil, true)
  Map.Close()

  -- THE CAMERA SUMS: a camera made up, the pin where it would be, solved back
  local bad = 0
  for _, tilt in ipairs({ 0.1, 0.35, 0.7, 1.2 }) do for _, off in ipairs({ -0.6, 0, 0.4 }) do for _, flat in ipairs({ 12, 80, 600 }) do
    local zoom, wide = 22, 3440 / 1440
    local x, y = Hud.Show(flat * math.cos(off), -flat * math.sin(off), math.cos(tilt), math.sin(tilt), zoom)
    local t2, o2 = Hud.Solve(0.5 + x / wide, 0.5 + y, flat, zoom, wide)
    if not (t2 and math.abs(t2 - tilt) < 1e-6 and math.abs(o2 - off) < 1e-6) then bad = bad + 1 end
  end end end
  ok(bad == 0, "from the pin on the screen back to the camera, 36 ways", bad)
  ok(Hud.Show(-40, 0, math.cos(0.3), math.sin(0.3), 20) == nil, "behind the camera: not drawn")

  -- THE LINE ON THE GROUND
  local sw, sh = 1720, 720
  E.UIParent = CreateFrame("Frame")
  UIParent.GetWidth, UIParent.GetHeight, UIParent.GetEffectiveScale = function() return sw end, function() return sh end, function() return 1 end
  E.GetCameraZoom = function() return 20 end
  E.IsMouselooking = function() return false end
  local pin = { valid = true }
  E.C_Navigation = { HasValidScreenPosition = function() return pin.valid end, WasClampedToScreen = function() return pin.clamp or false end,
    GetFrame = function() return { GetCenter = function() return pin.x, pin.y end, GetEffectiveScale = function() return 1 end } end }
  local function drawPin(tilt)
    local g = N.trip.at
    local rel = math.atan2(g.w - me.w, g.n - me.n) - me.face
    local flat = math.sqrt((g.n - me.n) ^ 2 + (g.w - me.w) ^ 2)
    local x, y = Hud.Show(flat * math.cos(rel), -flat * math.sin(rel), math.cos(tilt), math.sin(tilt), 20)
    pin.x, pin.y = sw / 2 + x * sh, sh / 2 + y * sh
  end
  local mine = E.UiMapPoint.CreateFromCoordinates(1454, 0.3, 0.3)
  wp, tracked, quest = mine, false, 4242
  N.looked = {} at(0.5, 0.5)
  ok(N.Hud(true) and not Hud.on, "HUD on without a trip: nothing drawn")
  N.Go(blood)
  ok(Hud.on and wp ~= mine and wp.uiMapID == 1423 and tracked and db.pin.m == 1454 and db.pin.quest == 4242, "the trip's pin, mine kept")
  local f = Hud.frame
  local offs = 0
  local function strict(t)
    t.SetVertexOffset = function(self, i, x, y) if type(i) ~= "number" or i < 1 or i > 4 or type(x) ~= "number" or type(y) ~= "number" or x ~= x or y ~= y then error("SetVertexOffset") end offs = offs + 1 self.at = self.at or {} self.at[i] = { x, y } end
  end
  for _, q in ipairs(f.ring) do strict(q) end for _, q in ipairs(f.chev) do strict(q) end
  local function frame() W.now = W.now + 0.016 f:GetScript("OnUpdate")(f, 0.016) end
  local function chevs() local k = 0 for _, q in ipairs(f.chev) do if q:IsShown() then k = k + 1 end end return k end
  pin.valid = false frame() ok(chevs() == 0 and not f.ring:IsShown(), "the pin never seen yet: no guess")
  pin.valid = true drawPin(0.4) frame()
  ok(chevs() >= 8 and chevs() <= 12 and f.ring:IsShown() and f.word:IsShown(), "50 yards: a dozen chevrons, the ring, the name", chevs())
  -- the rim (Arn, 23 Dec: "nothing in the middle"): its box, and every piece of it off the middle
  local r = { { 1e9, -1e9 }, { 1e9, 1e9 }, { -1e9, 0 } }
  for _, q in ipairs(f.ring) do for v = 1, 4 do local x, y = q.at[v][1], q.at[v][2]
    r[1][1], r[2][2], r[3][1], r[1][2] = math.min(r[1][1], x), math.min(r[2][2], y), math.max(r[3][1], x), math.max(r[1][2], y) end end
  local mx, midX, midY, hole, turned = r[1][1], (r[1][1] + r[3][1]) / 2, (r[1][2] + r[2][2]) / 2, 1e9, 0
  for _, q in ipairs(f.ring) do
    local a = q.at
    turned = turned + (((a[2][1] - a[1][1]) * (a[4][2] - a[1][2]) - (a[2][2] - a[1][2]) * (a[4][1] - a[1][1])) > 0 and 1 or 0)
    for v = 1, 4 do hole = math.min(hole, math.sqrt(((a[v][1] - midX) / (r[3][1] - midX)) ^ 2 + ((a[v][2] - midY) / (r[1][2] - midY)) ^ 2)) end
  end
  ok(#f.ring == Hud.SIDES and hole > 0.6, "a rim, and nothing in it", hole)
  ok(turned == #f.ring, "no piece of it is laid inside out", turned)
  ok(math.abs((r[1][1] + r[3][1] + 1) / 2 - sw / 2) < 1 and r[1][2] > r[2][2] and r[1][1] < r[3][1], "the ring straight ahead, its far side higher up", mx)
  ok(math.abs((r[1][2] + 1 + r[2][2]) / 2 - pin.y) < 12, "at the pin", r[1][2] .. "/" .. pin.y)
  local c1 = f.chev[1].at
  ok(c1[1][2] < r[2][2] and c1[1][2] > 0, "the first chevron is nearer than the ring")
  ok(f.chev[1].at[3][1] - f.chev[1].at[1][1] > f.chev[8].at[3][1] - f.chev[8].at[1][1], "the far ones are smaller")
  -- they run towards the spot
  local y1 = f.chev[4].at[1][2] frame() ok(f.chev[4].at[1][2] > y1, "and run towards it")
  -- turned away from it: the pin at the edge of the screen says nothing
  pin.clamp = true local t0 = Hud.tilt frame() ok(Hud.tilt == t0, "a pin held at the screen's edge is not read") pin.clamp = nil
  frame() local said = #db.log pin.valid = false for _ = 1, 80 do frame() end
  ok(f.ring[1].alpha == 1 and #db.log == said + 1 and db.log[#db.log]:find("none"), "the pin lost, the camera still: the line is still right, and it is written down once", f.ring[1].alpha)
  E.IsMouselooking = function() return true end for _ = 1, 80 do frame() end ok(f.ring[1].alpha == Hud.FAINT, "the camera turned for a second without a pin: faint", f.ring[1].alpha)
  E.IsMouselooking = function() return false end pin.valid = true frame() ok(f.ring[1].alpha == 1, "the pin back: sure again")
  pin.valid = false for _ = 1, 16 * 63 do frame() end ok(f.ring[1].alpha == Hud.FAINT, "a quarter of a minute without it: faint") pin.valid = true frame()
  -- THE CAMERA DRAGGED ROUND WITH THE LEFT BUTTON (23 Dec, live: 54 degrees off and the line still pointed the old way)
  local down, foci, keepDown, keepFoci = false, {}, rawget(E, "IsMouseButtonDown"), rawget(E, "GetMouseFoci")
  E.IsMouseButtonDown = function(b) return b == "LeftButton" and down end E.GetMouseFoci = function() return foci end
  down = true for _ = 1, 40 do frame() end ok(f.ring:IsShown(), "dragged with the pin in sight: solved, the line stays")
  down = false frame() pin.valid = false frame() down = true for _ = 1, 8 do frame() end down = false frame() ok(f.ring:IsShown(), "a click on the world: nothing happens")
  foci[1] = {} down = true for _ = 1, 40 do frame() end ok(f.ring:IsShown(), "a window dragged: not the camera") down = false frame() foci[1] = rawget(E, "WorldFrame")
  down = true for _ = 1, 40 do frame() end ok(not f.ring:IsShown() and not f.word:IsShown() and not f.chev[1]:IsShown(), "dragged with no pin: no line beats a wrong one")
  down = false for _ = 1, 40 do frame() end ok(not f.ring:IsShown(), "and none after it, nobody knows which way it looks")
  E.IsMouselooking = function() return true end frame() ok(f.ring:IsShown() and Hud.off == 0, "the right button puts it behind me: the line is back") E.IsMouselooking = function() return false end
  down = true for _ = 1, 40 do frame() end down = false pin.valid = true frame() ok(f.ring:IsShown() and not Hud.loose, "or the pin does")
  E.IsMouseButtonDown, E.GetMouseFoci = keepDown, keepFoci
  local see = Hud.SEE Hud.SEE = 10 frame() ok(not f.ring:IsShown() and not f.word:IsShown() and f.chev[1]:IsShown(), "far off: no ring, no name in the sky, the arrows alone") Hud.SEE = see frame() ok(f.ring:IsShown(), "near: the ring")
  -- PathLab's way: round a corner
  local G = { goal = nil }
  E.PathlabAPI = { version = 3, SetWorldGoal = function(m, n, w2, title, o) if o.hold and not o.owner then error("hold needs an owner") end G.goal = { m, n, w2, title, o.owner } return true, 5 end,
    ClearGoal = function(id) if id == 5 then G.goal = nil end return true end, GetGoal = function() return G.goal and { id = 77, map = G.far and 1 or G.goal[1], x = G.goal[2], y = G.goal[3], seconds = G.secs or 33 } end,
    GetRoute = function() if not G.goal then return nil end return { { map = 0, kind = "walk", points = { { x = me.n, y = me.w }, { x = me.n, y = me.w - 30 }, { x = G.goal[2], y = me.w - 30 }, { x = G.goal[2], y = G.goal[3] } } } } end,
    Subscribe = function(cb) G.cb = cb return function() G.cb = nil end end }
  N.Aim(N.trip.at)
  ok(G.goal and G.goal[4] == "Blood of Heroes" and G.goal[5] == N.OWNER and G.cb, "PathLab has it: asked through its door")
  local left, straight = N.Left()
  ok(math.abs(left - 110) < 0.1 and math.abs(straight - 50) < 0.1 and N.Eta() == 33, "the way round is longer, and the time is PathLab's", left)
  G.far = true ok(N.Eta() ~= 33, "a goal of PathLab's on another continent is not ours") G.far = nil
  G.secs = 3 ok(N.Eta() > 10, "quicker than a horse as the crow flies: a hearthstone or a flight is in it, not our time", N.Eta()) G.secs = nil
  ok(N.Turn() < -1.4, "the arrow follows the way, not the wall", N.Turn())
  drawPin(0.4) frame() ok(chevs() > 12, "the line goes round the corner", chevs())
  -- THE MOUSE TURNS THE CAMERA, not me: the line stays on the ground where it was
  local keepTilt = 0.4
  local function drawTurned(yaw)
    local g = N.trip.at
    local rel, flat2 = math.atan2(g.w - me.w, g.n - me.n) - yaw, math.sqrt((g.n - me.n) ^ 2 + (g.w - me.w) ^ 2)
    local x, y = Hud.Show(flat2 * math.cos(rel), -flat2 * math.sin(rel), math.cos(keepTilt), math.sin(keepTilt), 20)
    pin.x, pin.y = sw / 2 + x * sh, sh / 2 + y * sh
  end
  drawTurned(0.3) frame() ok(math.abs(Hud.off - 0.3) < 1e-6 and f.ring[Hud.SIDES * 3 / 4].at[1][1] > sw / 2 + 20, "the camera a bit to the left: the ring to the right", Hud.off)
  E.IsMouselooking = function() return true end pin.valid = false frame() ok(Hud.off == 0, "right button held, no pin: the camera is behind me again")
  E.IsMouselooking = function() return false end pin.valid = true drawPin(0.4) frame() ok(math.abs(Hud.off) < 1e-6, "straight again")
  -- WHERE EVERYTHING LIES: the four corners of the ring and of each chevron, read back from the screen to the ground
  local function ground(px2, py2)                            -- (a point of the screen -> yards ahead, yards right, on flat ground)
    local X, Y = (px2 - sw / 2) / sh / Hud.LENS, (py2 - sh / 2) / sh / Hud.LENS
    local ct, st = math.cos(Hud.tilt), math.sin(Hud.tilt)
    local fw = (Hud.EYE * ct + Y * (20 + Hud.EYE * st)) / (st - Y * ct)
    return fw, X * (20 + fw * ct + Hud.EYE * st)
  end
  local function corner(q, i) local dx, dy = (i > 2) and 1 or 0, (i % 2 == 1) and 1 or 0 return ground(q.at[i][1] + dx, q.at[i][2] + dy) end
  local function near(a1, b1, tol) return math.abs(a1 - b1) < (tol or 0.02) end
  for i = 1, Hud.SIDES do                                  -- (every piece of the rim: its two corners outside 3 yards from the spot, the inner ones a rim less)
    for v = 1, 4 do
      local fw, rt = corner(f.ring[i], v)
      local want = v <= 2 and Hud.RING or Hud.RING - Hud.RIM
      ok(near(math.sqrt((fw - 50) ^ 2 + rt ^ 2), want), "the rim lies on the ground round the spot", i .. "/" .. v .. ": " .. fw .. ", " .. rt)
    end
  end
  -- (PathLab's corner above: 30 yards to my right... the way goes west -30 = east = right, then north)
  local onWay, longest = true, 0
  for i = 1, chevs() do
    local q = f.chev[i]
    local af, ar = corner(q, 1) local bf, br = corner(q, 2) local cf, cr = corner(q, 3) local df, dr = corner(q, 4)
    local mf, mr = (af + bf + cf + df) / 4, (ar + br + cr + dr) / 4
    if not ((near(mf, 0, 0.05) and mr > 2.9 and mr < 30.05) or (near(mr, 30, 0.05) and mf > -0.05 and mf < 50)) then onWay = false end
    longest = math.max(longest, math.abs(math.sqrt((af - bf) ^ 2 + (ar - br) ^ 2) - Hud.LONG), math.abs(math.sqrt((af - cf) ^ 2 + (ar - cr) ^ 2) - Hud.WIDE))
    local upF, upR = (af + cf - bf - df) / 2, (ar + cr - br - dr) / 2
    if near(mf, 0, 0.05) and mr < 29 then if not (near(upF, 0, 0.05) and upR > 1.6) then onWay = false end elseif mf > 1 then if not (upF > 1.6 and near(upR, 0, 0.05)) then onWay = false end end
  end
  ok(onWay and longest < 0.05, "every chevron lies on the way, points along it, and is as big as it should be", longest)
  local dim = 1 for _ = 1, 100 do frame() dim = math.min(dim, f.chev[1].alpha) end
  ok(f.chev[3].alpha > f.chev[10].alpha and dim < 0.3, "one is born faint at my feet, and they fade far off", dim)
  N.trip.state = "empty" frame() ok(chevs() == 0 and f.ring:IsShown() and f.word.text == "Not here" and f.ring[1].inkOf == "dim", "nothing there: the ring goes grey and says so, no line")
  N.trip.state = "seen" frame() ok(chevs() > 0 and f.ring[1].inkOf == "good", "one there: teal, and the line stays") N.trip.state = "go" frame()
  me.inst = 1 frame() ok(chevs() == 0 and not f.ring:IsShown() and not f.word:IsShown(), "another continent: nothing drawn") me.inst = 0
  me.hidden = true ok(pcall(frame) and not f.ring:IsShown(), "no position: nothing drawn, no error") me.hidden = nil frame()
  me.face = math.pi pin.valid = false for _ = 1, 3 do frame() end ok(not f.ring:IsShown() or f.ring[Hud.SIDES].at[1][2] < 0 , "behind me: not on the screen") me.face = 0 pin.valid = true frame()
  -- TWO FAINT LINES (Arn: the chevrons "get in the way of whats in the ground"): the default, the middle clear
  do
    db.arrows = nil
    for _, q in ipairs(f.lane) do strict(q) end
    local function lanes() local k = 0 for _, q in ipairs(f.lane) do if q:IsShown() then k = k + 1 end end return k end
    local keepWay = N.Way
    N.Way = function() return { { me.n, me.w }, { me.n + 50, me.w } }, true end
    frame()
    ok(chevs() == 0 and lanes() >= 28 and lanes() <= 34 and f.ring:IsShown(), "two lines and the ring, no chevron", lanes())
    do                                                     -- (Arn, 24 Dec, a tower's ramp: its laps drawn over each other)
      local ramp = { { me.n, me.w }, { me.n + 12, me.w } }
      for i = 1, 40 do local a = i * math.pi / 8 ramp[#ramp + 1] = { me.n + 12 + 4 * math.sin(a), me.w + 4 - 4 * math.cos(a) } end
      local flatWay = N.Way N.Way = function() return ramp, true end
      local w1 = Hud.Winds(ramp) ok(w1 and w1 > 20 and w1 < 12 + 2 * math.pi * 4, "a ramp that winds: less than one lap", w1) local other = {} for i, q in ipairs(ramp) do other[i] = { q[1], -q[2] } end ok(math.abs(Hud.Winds(other) - w1) < 0.01, "the other way round the same")
      frame() local k = lanes() ok(k > 0 and k <= 2 * (w1 / Hud.STEP + 1), "no lap on top of a lap", k)
      ok(not f.ring:IsShown() and not f.word:IsShown(), "and no ring on my floor for what is up there")
      db.arrows = true frame() ok(chevs() > 0 and chevs() <= w1 / Hud.GAP + 1, "the arrows end there too", chevs()) db.arrows = nil
      ok(Hud.Winds({ { 0, 0 }, { 10, 0 }, { 10, 10 }, { 20, 10 }, { 20, 0 }, { 30, 0 } }) == nil and Hud.Winds({ { 0, 0 }, { 20, 0 }, { 20, 2 }, { 0, 2 } }) == nil, "a zigzag or a hairpin is no ramp")
      N.Way = flatWay frame() ok(f.ring:IsShown(), "a plain way: the ring again")
    end
    local bad, strongest, ends = nil, 0, 0
    for i = 1, lanes() do
      local q, side = f.lane[i], i % 2 == 1 and -1 or 1
      for c = 1, 4 do
        local fw, rt = corner(q, c)
        if math.abs(math.abs(rt) - Hud.LANE) > Hud.THICK / 2 + 0.01 or rt * side < 0 or fw < Hud.FROM - 0.05 or fw > 47.05 then bad = i .. "/" .. c .. " " .. fw .. "," .. rt end
        ends = math.max(ends, fw)
      end
      if i > 2 then local a1, b1 = select(1, corner(q, 2)), select(1, corner(f.lane[i - 2], 1)) if math.abs(a1 - b1) > 0.05 then bad = "a gap at " .. i end end
      strongest = math.max(strongest, q.alpha)
    end
    ok(not bad, "left and right of the way, a yard and a half off it, no gap, nothing between them", bad)
    ok(math.abs(ends - 47) < 0.05 and strongest <= Hud.SOFT + Hud.GLOW + 0.001 and strongest > 0.2, "to the ring's edge, and faint", strongest)
    local far, close = f.lane[lanes()].alpha, 0 for i = 3, 10 do close = math.max(close, f.lane[i].alpha) end ok(far < close * 0.6, "fainter far off", far .. " / " .. close)
    local top = {} for _ = 1, 130 do frame() local bi, ba = 0, 0 for i = 5, 20 do if f.lane[i].alpha > ba then bi, ba = i, f.lane[i].alpha end end top[bi] = true end
    local k = 0 for _ in pairs(top) do k = k + 1 end ok(k >= 5, "a soft light runs along them, towards the spot", k)
    local thin = 0
    for i = 1, lanes() do local _, r1 = corner(f.lane[i], 1) local _, r3 = corner(f.lane[i], 3) thin = math.max(thin, math.abs(math.abs(r3 - r1) - Hud.THICK)) end
    ok(thin < 0.02, "each line as thick as it should be", thin)
    -- I walk a yard and a half: the cuts lie where they lay on the ground (or the lines would seem to slide along with me)
    do
      local goalN, was = me.n + 50, {}
      N.Way = function() return { { me.n, me.w }, { goalN, me.w } }, true end frame()
      for i = 5, lanes(), 2 do was[#was + 1] = me.n + (corner(f.lane[i], 1)) end
      me.n = me.n + 1.5 frame()
      local slid = 0
      for _, x in ipairs(was) do
        if x > me.n + 9 and x < goalN - 6 then
          local near2 = 9 for i = 1, lanes(), 2 do near2 = math.min(near2, math.abs(me.n + (corner(f.lane[i], 1)) - x)) end
          slid = math.max(slid, near2)
        end
      end
      me.n = me.n - 1.5
      ok(#was > 10 and slid < 0.1, "they stand still on the ground while I walk", slid)
    end
    -- round a corner: every piece keeps its distance, none crosses the middle
    N.Way = function() return { { me.n, me.w }, { me.n + 20, me.w }, { me.n + 20, me.w - 30 }, { me.n + 50, me.w - 30 } }, true end frame()
    bad = nil
    local function off(fw, rt)                               -- (how far from the way: right is -w)
      local d = 1e9
      for _, g in ipairs({ { 0, 0, 20, 0 }, { 20, 0, 20, 30 }, { 20, 30, 50, 30 } }) do
        local x, y = math.max(math.min(fw, g[3]), g[1]), math.max(math.min(rt, g[4]), g[2]) d = math.min(d, math.sqrt((fw - x) ^ 2 + (rt - y) ^ 2)) end
      return d
    end
    for i = 1, lanes() do for c = 1, 4 do local fw, rt = corner(f.lane[i], c) local d = off(fw, rt) if d < 0.7 or d > 2.3 then bad = i .. " " .. d end end end
    ok(not bad and lanes() >= 30, "round two corners: beside the way all along", bad)
    N.Way = function() return { { me.n, me.w }, { me.n, me.w }, { me.n + 50, me.w } }, true end ok(pcall(frame) and lanes() > 20, "two points on one spot: no error")
    N.Way = function() return { { me.n, me.w }, { me.n + 4, me.w } }, true end frame() ok(lanes() == 0, "at the ring: no line")
    N.Way = keepWay
    N.trip.state = "empty" frame() ok(lanes() == 0, "nothing there: no line") N.trip.state = "go"
    me.inst = 1 frame() ok(lanes() == 0, "another continent: none") me.inst = 0 frame()
    offs = 0 for _ = 1, 60 do frame() end ok(offs <= 60 * (40 + Hud.SIDES) * 4 and Hud.SIDES <= 16, "never more than 40 pieces and the rim a frame", offs)
    local Cost2 = dofile("../_bisdev/dev/cost.lua")
    if Cost2 and Cost2.Count then local calls, by = Cost2.Count(function() for _ = 1, 60 do frame() end end) ok(calls <= 60 * 25, "BUDGET: the two lines ask the client at most 25 things a frame", calls .. " " .. Cost2.Top(by)) end
    -- NOTHING MOVED: nothing is laid again, the light runs on (25 Dec 2026, Arn: "check for more wasted cpu")
    do
      N.trip.state = "go" frame() N.wayAt = W.now + 60           -- (its way is not asked anew meanwhile)
      local keepWay2, still = N.Way, { { me.n, me.w }, { me.n + 50, me.w } }
      N.Way = function() still[1][1], still[1][2] = me.n, me.w return still, true end
      frame() frame()
      local function light() local s = "" for i = 1, lanes() do s = s .. ("%.3f "):format(f.lane[i].alpha or -1) end return s end
      offs = 0
      local was, seen = light(), 0
      for _ = 1, 60 do frame() local l = light() if l ~= was then seen, was = seen + 1, l end end
      ok(offs == 0, "standing still: not one corner is laid again in a second", offs)
      ok(seen >= 12 and seen <= 21, "and the light still runs along the lines", seen)
      local function moves(why, go, back) go() offs = 0 frame() ok(offs > 0, "it is drawn again: " .. why, offs) back() frame() end
      moves("a step", function() me.n = me.n + 0.05 end, function() me.n = me.n - 0.05 end)
      -- slow is not still: measured against the drawing, so many tiny steps add up
      offs = 0 for _ = 1, 30 do me.n = me.n + 0.002 frame() end ok(offs > 0, "creeping: drawn again in the end", offs) me.n = me.n - 0.06 frame()
      moves("another state", function() N.trip.state = "seen" end, function() N.trip.state = "go" end)
      moves("another way", function() still = { { me.n, me.w }, { me.n + 20, me.w }, { me.n + 40, me.w + 20 } } end, function() still = { { me.n, me.w }, { me.n + 50, me.w } } end)
      frame() offs = 0 Hud.Blank() frame() ok(offs > 0 and lanes() > 20, "taken away and back: all of it stands again", lanes())
      N.Way = keepWay2
    end
    db.arrows = true frame() ok(lanes() == 0 and chevs() > 0, "arrows asked for: the chevrons") 
    offs = 0 frame() frame() ok(offs > 0, "chevrons run: laid every frame, also when I stand", offs)
  end
  -- the cost: a second of the line, and a second of looks
  local Cost = dofile("../_bisdev/dev/cost.lua")

  offs = 0 for _ = 1, 60 do frame() end
  ok(offs <= 60 * (16 + Hud.SIDES) * 4, "a second at 60 frames: never more than 16 arrows and the rim laid", offs)
  if Cost and Cost.Count then
    local calls, by = Cost.Count(function() for _ = 1, 60 do frame() end end)

    ok(calls <= 60 * 25, "BUDGET: the line on the ground asks the client at most 25 things a frame", calls .. " " .. Cost.Top(by))
    N.Hud(false)
    calls, by = Cost.Count(function() for _ = 1, 10 do W.now = W.now + 0.1 N.Tick() end end)
    ok(calls <= 120, "BUDGET: a second of a trip with the line off", calls .. " " .. Cost.Top(by))
    N.Hud(true)
  end
  -- A GHOST WITH PATHLAB (Arn, 23 Dec: "path addon correctly navigates around mountains can you see why"): it leads to your body by itself,
  -- whatever goal we gave it. Our line went straight through the mountain to the node, because that way was "to somewhere else".
  do
    local kg, kd, kr, ghost = rawget(E, "UnitIsGhost"), rawget(E, "C_DeathInfo"), E.PathlabAPI.GetRoute, true
    local bx, by = 0.3, 0.7
    E.PathlabAPI.GetRoute = function() if not ghost then return kr() end return { { map = 0, kind = "walk", points = { { x = me.n, y = me.w }, { x = me.n - 60, y = me.w }, { x = -by * 1000, y = -bx * 1000 } } } } end
    N.way = nil local _, real = N.Way() ok(not real, "PathLab's way to the body is not the way to a node")
    E.UnitIsGhost, E.C_DeathInfo = function() return ghost end, { GetCorpseMapPosition = function() return V(bx, by) end }
    look(0.1) local way, real2 = N.Way()
    ok(N.trip.body and real2 and #way == 3 and way[2][1] == me.n - 60 and G.goal[4] == "Your body", "a ghost: our line is PathLab's way round, to the body", #way)
    ghost = false look(0.1) way, real2 = N.Way() ok(not N.trip.body and real2 and G.goal[4] == "Blood of Heroes", "alive: PathLab has the node again")
    E.UnitIsGhost, E.C_DeathInfo, E.PathlabAPI.GetRoute = kg, kd, kr N.way = nil
  end
  -- off, and everything back
  G.goal = nil N.Hud(false) ok(G.goal and G.goal[5] == N.OWNER, "HUD off: PathLab gets the goal again, it let go with the pin") ok(not Hud.on and wp and wp.uiMapID == 1454 and wp.position.x == 0.3 and tracked == false and quest == 4242 and not db.pin, "HUD off: my own waypoint and quest back, the trip goes on")
  ok(N.trip ~= nil and not f:IsShown(), "(the arrow alone)")
  N.Hud(true) N.Stop() ok(wp.uiMapID == 1454 and not G.goal and not G.cb and not Hud.on, "END: pin, PathLab's goal and our ear on it all away")
  -- a /reload with the line on: the pin comes back at login
  N.Go(blood) ok(wp.uiMapID == 1423, "(on again)") R:Get("nav"):OnLogin(db) ok(wp.uiMapID == 1454 and not db.pin, "a /reload on a trip: my waypoint back") N.Stop(nil, true)

  -- a mob: its spots, NEXT is mine
  E.PathlabAPI = nil
  at(0.2, 0.3) local bat = first("plaguebat") N.Hud(false) N.Go(bat)
  at(0.2, 0.2) look(3) ok(N.trip.state == "spot" and key("NEXT") and N.trip.empty == 0, "at a mob's spot: I say when to go on", N.trip.state)
  N.On() ok(N.trip.at.x == 0.25, "NEXT") N.Stop(nil, true)
  -- MORE THAN 14 SPOTS, IN TWO ZONES: the page's loops, by zone, the map's pages
  local big = { key = "big", title = "Dreamfoil", kind = "node", ids = {}, sellers = {}, mobs = { bat }, inside = { "Stratholme" }, spots = {} }
  for i = 0, 19 do big.spots[#big.spots + 1] = Q.Spot(1458, 0.1 + (i % 5) * 0.1, 0.1 + math.floor(i / 5) * 0.1) end
  for i = 0, 15 do big.spots[#big.spots + 1] = Q.Spot(1423, 0.1 + (i % 4) * 0.1, 0.1 + math.floor(i / 4) * 0.1) end
  Q.Sort(big.spots)
  local function show(list) N.words, N.found = "x", { words = "x", ready = true, at = W.now, list = list } return rows() end
  local function texts(l) local o = {} for i, r2 in ipairs(l) do o[i] = (r2.head and "#" or "") .. r2.text end return table.concat(o, "|") end
  big.score = 100
  local l = show({ big })
  ok(texts(l) == "#Dreamfoil|Nearest|Best loop, 14 spots|Whole zone, 16 spots|#By zone|Undercity|Eastern Plaguelands|#Dropped by|Plaguebat|#Inside|Stratholme", "one thing's page, my own zone's loop first", texts(l))
  ok(l[3].sub == "Eastern Plaguelands" and l[4].sub == "Eastern Plaguelands" and l[6].right == "20" and l[7].right == "16" and l[1].right == nil, "(its zones and counts)")
  ok(l[3].right:find("min") and tonumber(l[4].right:match("%d+")) >= tonumber(l[3].right:match("%d+")), "minutes for each, riding", l[3].right .. " / " .. l[4].right)
  l[4].act.fn() ok(N.trip.loop == "all" and #N.trip.order == 16 and N.trip.at.m == 1423, "GO on the whole zone: all 16", N.trip.order and #N.trip.order)
  ok(H.Page("nav").badge() == 16 and #p.boxes(1) == 4 and p.boxes(1)[3][1] == "GOT", "four boxes, the stops on the icon")
  N.Stop(nil, true)
  N.Go(big, { spots = Q.ByZone(big.spots)[2].spots, loop = "best" }) ok(#N.trip.order == 14, "best loop: 14") N.Stop(nil, true)
  N.Go(big, { spots = { big.spots[1], big.spots[2] }, loop = "best" }) ok(N.trip and not N.trip.order and not N.trip.loop and #p.boxes(1) == 3, "two spots: no loop, just the nearest") N.Stop(nil, true)
  N.AddCircle("big", 1423, big.spots[1].x, big.spots[1].y, 20) l = show({ big }) ok(l[1].right == "1 circled out" and l[4].text == "Whole zone, 15 spots", "circled out: said, and counted", l[1].right) N.DropCircle("big", 1423, 1)
  -- several things of the name
  bat.score, bat.d = 82, nil big.score = 60 seller.score, a.score = 81, 80
  l = show({ bat, big, a, seller })
  ok(texts(l) == "#Which one?|Plaguebat|Dreamfoil|Ankh|Hannah Akeley" and l[2].sub == "a mob" and l[3].sub == "36 spots" and l[4].sub == "sold" and l[5].sub == "Reagent Supplier", "several: which one?", texts(l) .. " " .. tostring(l[2].sub) .. tostring(l[3].sub) .. tostring(l[4].sub) .. tostring(l[5].sub))
  ok(l[2].right and l[4].right and l[5].right and key("CLEAR") and not key("MAP"), "how far each is, and CLEAR")
  l[3].act.fn() ok(texts(rows()):find("^#Dreamfoil|Nearest") and key("BACK") and key("MAP"), "looked into: its places, BACK and MAP")
  key("BACK").fn() ok(rows()[1].text == "Which one?", "BACK")
  bat.score = 100 l = show({ bat, big }) ok(texts(l):find("|#Also|Dreamfoil", 1, true) and key("MAP"), "a sure hit first, the rest under Also", texts(l))
  a.score, a.guess = 68, true l = show({ a }) ok(l[1].text == "Did you mean Ankh?" and l[1].head and texts(l):find("#Sold by|Hannah Akeley|Horthus", 1, true) and l[3].right and l[3].sub == "Reagent Supplier, Undercity" and l[4].right == "other continent", "a guess asks", texts(l))
  l = show({}) ok(l[1].text == "Nothing by that name" and l[2].text == "Try fewer letters", "nothing by that name") N.found.none = "Runecloth" l = rows() ok(l[1].text == "Runecloth" and l[2].text == "Nobody knows a place for it", "known, but no place")
  N.Words("") for i = 1, 9 do N.Remember({ title = "T" .. i }) end ok(#db.lately == N.LATELY and db.lately[1] == "T9" and rows()[1].text == "Lately", "the last six, newest first", #db.lately)
  speed, N.speed = 0, nil ok(N.Speed() == N.RUN, "standing, on foot") mounted = true ok(N.Speed() == N.RIDE, "standing, mounted")
  speed = 14 N.Speed() speed = 0 ok(N.Speed() == 14, "standing on my mount: as fast as it just was") mounted = false ok(N.Speed() == N.RUN, "off it: not its speed")
  -- (Arn's shot, 24 Dec: down from the wind rider, on foot, 6,415 yards were "1 min")
  local taxi = rawget(_G, "UnitOnTaxi") rawset(_G, "UnitOnTaxi", function() return true end) speed = 18 ok(N.Speed() == 18, "in the air: as fast as the bird") rawset(_G, "UnitOnTaxi", function() return false end)
  speed = 0 ok(N.Speed() == N.RUN, "landed: the bird's speed is not mine", N.Speed()) speed = 70 N.Speed() speed = 0 ok(N.Speed() == N.RUN, "nor one no horse has") rawset(_G, "UnitOnTaxi", taxi) speed = 10
  -- the map's zones, the dot that is me, and what each dot says
  E.GetCursorPosition = function() return cx, cy end
  at(0.25, 0.75) Map.Open(big) ok(Map.map == 1423 and shown(art.dots) == 16 and Map.frame.title:GetText() == "Dreamfoil  -  Eastern Plaguelands", "its map: my zone's 16")
  ok(Map.frame.me:IsShown() and math.abs(Map.frame.me.anchor[4] - 0.25 * Map.AW) < 0.01 and math.abs(Map.frame.me.anchor[5] + 0.75 * Map.AH) < 0.01, "me on it", Map.frame.me.anchor[4])
  Map.drag = { x = 0, y = 0, r = 50 } Map.Zone(1) ok(Map.map == 1458 and shown(art.dots) == 20 and not Map.frame.me:IsShown() and not Map.drag, "the next zone: its 20, and I am not on it")
  Map.Zone(1) ok(Map.map == 1423, "round again") Map.Zone(-1) ok(Map.map == 1458, "and back") Map.Zone(-1)
  local spot = big.spots[1]
  N.AddCircle("big", 1423, spot.x, spot.y, 20)
  local red, gold = 0, 0 for i = 1, 16 do local r3 = BiSTheme.rgb("red") if math.abs(art.dots[i].color[1] - r3) < 0.001 and math.abs(art.dots[i].color[2] - select(2, BiSTheme.rgb("red"))) < 0.001 then red = red + 1 else gold = gold + 1 end end
  ok(red == 1 and gold == 15, "the circled spot is red", red)
  ok(math.abs(art.rings[1].w - 40 * Map.AW / 1000) < 0.01 and math.abs(art.rings[1].anchor[4] - spot.x * Map.AW) < 0.01, "the circle as big as it is on the ground", art.rings[1].w)
  ok(math.abs(art.pieces[1].w - 256 * Map.AW / 1002) < 0.01 and math.abs(art.pieces[1].h - 256 * Map.AH / 668) < 0.01 and art.pieces[1].file == 1, "the zone's picture fills the window")
  N.DropCircle("big", 1423, 1) Map.Go("best") ok(#N.trip.order == 14 and shown(art.lines) == 14, "BEST LOOP: drawn and started") N.Stop(nil, true)
  local function push(b) b:GetScript("OnClick")(b, "LeftButton") end
  push(Map.frame.next) ok(Map.map == 1458, ">") push(Map.frame.prev) ok(Map.map == 1423, "<")
  N.AddCircle("big", 1423, 0.8, 0.8, 30) push(Map.frame.undo) ok(#N.Circles("big", 1423) == 0, "UNDO") push(Map.frame.undo)
  push(Map.frame.whole) ok(N.trip.loop == "all" and #N.trip.order == 16, "WHOLE ZONE") N.Stop(nil, true)
  push(Map.frame.close) ok(not Map.frame:IsShown(), "closed")
  -- every answer hidden: nothing breaks
  N.Go(blood) E.issecretvalue = function() return true end
  local fine = pcall(function() look(1) N.OnEvent(N.ev, "PLAYER_SOFT_INTERACT_CHANGED") N.OnEvent(N.ev, "BAG_UPDATE_DELAYED") p.hero(1) p.boxes(1) p.rows(1) N.Turn() end)
  E.issecretvalue = keep.issecretvalue ok(fine, "every answer hidden: no error") N.Stop(nil, true)
  -- OVER THE SEA (Arn, 23 Dec, in Orgrimmar: "it should navigate me to the nearest boat or zeppelin"): the lib's own docks and clock
  do
    local L = E.LibBiSComm
    ZONE[1411] = { "Durotar", 1, 3000, 0 } ZONE[1420] = { "Tirisfal Glades", 0, 3000, 0 } ZONE[1434] = { "Stranglethorn Vale", 0, -30000, 0 } ZONE[1413] = { "The Barrens", 1, 2000, 0 }
    ZONE[1437] = { "Wetlands", 0, 0, 100 } ZONE[1445] = { "Dustwallow Marsh", 1, 0, 100 }
    Q.zones, Q.zoneBy, Q.areas, Q.rects = nil, nil, nil, nil
    local function stand(m, x, y) local z = ZONE[m] me.n, me.w, me.inst = z[3] - y * 1000, z[4] - x * 1000, z[2] end
    local rides, moving, keepMoving = L.rides, false, E.IsPlayerMoving
    L.rides = {} E.IsPlayerMoving = function() return moving end E.PathlabAPI = nil mounted = false N.Hud(false) N.looked = {}
    stand(1454, 0.5, 0.5) W.now = W.now + 1000
    local b = { key = "over", title = "Blood of Heroes", kind = "node", item = 13500, ids = { [176213] = true }, sellers = {}, mobs = {}, spots = {} }
    for i = 0, 15 do b.spots[#b.spots + 1] = Q.Spot(1423, 0.1 + (i % 4) * 0.1, 0.1 + math.floor(i / 4) * 0.1) end
    Q.Sort(b.spots) ok(b.spots[1].over and b.spots[1].by == "zeppelin" and not b.spots[1].d, "a spot over the sea: how far with its ride", b.spots[1].over)
    for i = 2, 16 do ok(b.spots[i].over >= b.spots[i - 1].over, "the shortest way first") end
    b.score = 100 N.words, N.found = "x", { words = "x", ready = true, at = W.now, list = { b } } ok(rows()[2].text == "Nearest" and rows()[2].right == "by zeppelin", "the page says so", rows()[2].right)
    N.Words("")
    N.Go(b, { loop = "all" })
    local t = N.trip
    ok(t.at.dock and t.at.dock.id == "org_uc" and t.goal.m == 1423 and N.Title() == "Zeppelin to Undercity", "from Orgrimmar: to the Undercity zeppelin, not Theramore's boat nor Grom'gol", t.at.dock and t.at.dock.id)
    ok(p.hero(1).small == "Zeppelin to Undercity" and p.hero(1).big:find("yd") and N.Turn() and #p.boxes(1) == 2 and p.boxes(1)[2][2] == "?", "the arrow points there; nobody timed it", p.hero(1).small)
    ok(not key("SKIP") and key("MAP") and key("END"), "no SKIP on the way to a ride")
    guid = "GameObject-0-1-1-1-176213-0000000001" N.See() ok(t.state == "go", "(nothing to find at a dock)") guid = nil
    local s = t.at.dock
    stand(1411, s.x / 100 + 0.02, s.y / 100) look(1) ok(t.state == "go", "20 yards off a measured dock: not there")
    stand(1411, s.x / 100, s.y / 100) look(1) ok(t.state == "dock" and t.at.dock and t.empty == 0 and p.hero(1).big == "Wait here" and not N.Turn(), "at the dock: wait here", t.state)
    L.rides[L:RideKey(s)] = { at = "org_uc", t = E.GetServerTime() - 20, seen = E.GetServerTime() }
    ok(p.hero(1).big == "0:40" and p.hero(1).small == "it leaves" and p.boxes(1)[2][1] == "LEAVES", "it is docked: when it leaves", p.hero(1).big)
    L.rides[L:RideKey(s)].t = E.GetServerTime() - 300 ok(p.hero(1).big == "0:56" and p.hero(1).small == "until it is here" and p.boxes(1)[2][1] == "DOCKS", "it is away: when it comes", p.hero(1).big)
    L.rides[L:RideKey(s)].seen = E.GetServerTime() - 7 * 3600 ok(p.hero(1).big == "Wait here", "a clock from before a restart: not said") L.rides = {}
    stand(1411, s.x / 100 + 0.02, s.y / 100) look(1) ok(t.state == "dock", "a few steps: still at the dock")
    stand(1411, s.x / 100 + 0.05, s.y / 100) look(1) ok(t.state == "ride" and p.hero(1).big == "On board" and p.hero(1).small == "to Undercity", "carried off standing still: on board", t.state)
    H.Paint("nav", 1)
    moving = true look(3) ok(t.state == "ride", "a few steps on deck") moving = false look(1) moving = true look(3) ok(t.state == "ride", "and again") look(8) ok(t.state == "go" and N.Turn(), "really walking: back to the way", t.state)
    stand(1411, s.x / 100, s.y / 100) look(1) stand(1411, s.x / 100 + 0.05, s.y / 100) look(1) ok(t.state == "go", "walked off the dock: the arrow back") moving = false
    N.Dock(t, 5, W.now) N.Dock(t, 40, W.now) ok(t.state == "ride", "(on board)")
    stand(1420, 0.607, 0.588) look(1) ok(not t.at.dock and t.at == t.goal and t.at.m == 1423 and t.state == "go" and N.Title() == "Blood of Heroes" and #p.boxes(1) == 4, "landed: on to the loop by itself")
    local bd = 1e9 for _, q in ipairs(t.order) do bd = math.min(bd, Q.Far(q)) end ok(math.abs(Q.Far(t.at) - bd) < 0.01, "at its nearest stop")
    -- with a way of PathLab's: the tower's foot is not its top
    stand(1411, s.x / 100, s.y / 100) N.Aim(N.Next()) local way = N.Way N.Way = function() return { { me.n, me.w }, { me.n + 50, me.w }, { me.n, me.w } }, true end
    look(1) ok(t.state == "go", "under the tower: still to climb", t.state) N.Way = way look(1) ok(t.state == "dock", "on top: there")
    N.Stop(nil, true)
    -- two rides: Undercity, Orgrimmar, Thunder Bluff's dock, Zephras Isle
    ZONE[1412] = { "Mulgore", 1, -3000, 0 } ZONE[2521] = { "Zephras Isle", 7, 0, 0 } Q.zones, Q.zoneBy, Q.areas, Q.rects = nil, nil, nil, nil
    stand(1420, 0.5, 0.5) local isle = { key = "isle", title = "Valanaar", kind = "place", spots = { Q.Spot(2521, 0.5, 0.5), Q.Spot(1454, 0.5, 0.5) } } Q.Sort(isle.spots)
    local near, isl = isle.spots[1], isle.spots[2]
    ok(near.m == 1454 and isl.m == 2521 and isl.over > near.over + Q.RIDE, "one ride before two", isl.over)
    local uo, om = L.rideById.uc_org, L.rideById.sky_mul
    local want = Q.Yards(Q.Spot(uo.map, uo.x / 100, uo.y / 100), me.n, me.w) + 2 * Q.RIDE
    local land, dock2, down = Q.Spot(1411, L.rideById.org_uc.x / 100, L.rideById.org_uc.y / 100), Q.Spot(om.map, om.x / 100, om.y / 100), Q.Spot(2521, 0.58, 0.805)
    want = want + Q.Yards(dock2, land.n, land.w) + Q.Yards(isl, down.n, down.w)
    ok(math.abs(isl.over - want) < 0.01, "its yards: both walks and both rides", isl.over .. " / " .. want)
    N.Go({ key = "isle", title = "Valanaar", kind = "place", spots = { isl } }) ok(N.trip.at.dock and N.trip.at.dock.id == "uc_org", "first the zeppelin to Orgrimmar", N.trip.at.dock and N.trip.at.dock.id)
    stand(1411, 0.508, 0.137) look(1) ok(N.trip.at.dock and N.trip.at.dock.id == "sky_mul", "landed: on to the Skycutter", N.trip.at.dock and N.trip.at.dock.id)
    N.Stop(nil, true) ZONE[1412], ZONE[2521] = nil, nil
    -- the other side: its own docks; no docks: as before
    E.UnitFactionGroup = function() return "Alliance", "Alliance" end stand(1445, 0.7, 0.5) N.Go(b) ok(N.trip.at.dock and N.trip.at.dock.id == "thera", "Alliance: Theramore's boat", N.trip.at.dock and N.trip.at.dock.id)
    stand(1445, 0.746, 0.565) look(1) ok(N.trip.state == "dock", "a pier off a map's pin: 30 yards is there") N.Stop(nil, true)
    E.UnitFactionGroup = function() return "Horde", "Horde" end
    do -- THE SHIP LIES FAR FROM ITS PIN (Arn, 24 Dec: "on the boat so it still wants me to go stand on the dock")
      ZONE[1446] = { "Tanaris", 1, -8000, -4000 } ZONE[2548] = { "The Riverglades", 0, -6000, 0 } Q.zones, Q.zoneBy, Q.areas, Q.rects = nil, nil, nil, nil
      local stand0, here, keepHere = stand, nil, Q.Here local function stand(m, x, y) stand0(m, x, y) here = { m, x, y } end Q.Here = function() return here[1], here[2], here[3] end
      local s, o, keepRiding, keepLast = L.rideById.tan_rg, L.rideById.rg_tan, L.riding, L._rideLast L.riding = nil
      local g = Q.Spot(2548, 0.5, 0.5) local pin = Q.Spot(1446, s.x / 100, s.y / 100) local dx = 0.001 while Q.Yards(Q.Spot(1446, s.x / 100 + dx, s.y / 100), pin.n, pin.w) < 121 do dx = dx + 0.0005 end
      local function trip() N.Go({ key = "rg", title = "Glades", kind = "place", spots = { Q.Spot(2548, 0.5, 0.5) } }) return N.trip end
      stand(1446, s.x / 100 + dx, s.y / 100) moving = false local t = trip()
      ok(t.at.dock and t.at.dock.id == "tan_rg" and Q.Far(t.at) > 115, "to the wharfmaster's pin", Q.Far(t.at)) look(4) ok(t.state == "go" and not N.DB().berths, "nobody knows yet that this is the ship", t.state)
      stand(1446, s.x / 100 + dx + 0.02, s.y / 100) L.riding = { from = s, dep = 100, t0 = W.now } look(1.2)
      ok(t.state == "ride" and p.hero(1).big == "On board" and not N.Turn(), "it carries you off: on board", t.state)
      local b = N.DB().berths and N.DB().berths.tan_rg ok(b and b[1] == 1446 and math.abs(b[2] - (s.x / 100 + dx)) < 1e-6, "and where you stood until then is where it lies", b and b[2])
      moving = true look(5) ok(t.state == "ride", "a walk on the deck") look(6) ok(t.state == "go", "ten seconds: you walk, the clock was wrong") moving = false look(3) ok(t.state == "go", "that ride is not believed again", t.state)
      -- the other end
      stand(2548, o.x / 100, o.y / 100 + 0.01) look(1.2) ok(N.trip == t and not t.at.dock, "landed: on to the place") L.riding, L._rideLast = nil, o look(1.2) ok(N.DB().berths.rg_tan and N.DB().berths.rg_tan[1] == 2548, "where it stopped: its other end") N.Stop(nil, true)
      -- next time
      stand(1446, s.x / 100 + dx, s.y / 100) t = trip() ok(t.at.dock.id == "tan_rg" and Q.Far(t.at) < 1, "the next time: to the ship itself", Q.Far(t.at)) look(1) ok(t.state == "dock", "standing on it: wait here") N.Stop(nil, true)
      -- never from a loading screen, from far away, or over a spot Arn measured
      N.DB().berths = nil t = trip() look(4) L.riding = { from = s, t0 = W.now } look(1.2) ok(not N.DB().berths, "a loading screen says nothing of the place") L.riding = nil look(1.2)
      stand(1446, 0.3, 0.8) look(4) L.riding = { from = s, dep = 1, t0 = W.now } look(1.2) ok(not N.DB().berths, "a mile from the pier is no berth") L.riding = nil look(1.2)
      stand(1446, s.x / 100 + dx, s.y / 100) look(4) local src = s.src s.src = "MEASURED" L.riding = { from = s, dep = 1, t0 = W.now } look(1.2) ok(not N.DB().berths, "a measured one stays") s.src = src N.Stop(nil, true)
      Q.Here = keepHere L.riding, L._rideLast, N.DB().berths, ZONE[1446], ZONE[2548] = keepRiding, keepLast, nil, nil, nil Q.zones, Q.zoneBy, Q.areas, Q.rects = nil, nil, nil, nil
    end
    E.LibBiSComm = nil stand(1454, 0.5, 0.5) N.Go(b) ok(not N.trip.at.dock and p.hero(1).small == "another continent", "no lib: it says another continent") N.Stop(nil, true) E.LibBiSComm = L
    -- a place, then a dungeon's door: the trip is over, no error
    stand(1454, 0.5, 0.5) N.Go({ key = "k", title = "K", kind = "place", spots = { Q.Spot(1454, 0.5, 0.5) } }) look(1) ok(N.trip.state == "here", "there") me.inst = 389 look(1) ok(not N.trip, "gone in: done")
    -- ANOTHER ONE IS NEARER NOW, AND ONE THAT IS OPENED
    do
      local kT, kP, kW, kG = Q.Trade, Q.Person, N.Way, rawget(E, "UnitGUID")
      local function at(yd, id) local s = Q.Spot(1454, 0.5, 0.5) s.x, s.n, s.id = s.x + yd / 1e5, s.n + yd, id return s end
      stand(1454, 0.5, 0.5) local home = me.n
      local A, B, C = at(18, 1), at(60, 2), at(400, 3) local sea = at(1, 9) sea.inst = 77 local list, longWay = { sea, A, B, C }, nil
      Q.Trade = function(f) return (f == "box" or f == "vendor") and list or nil end Q.Person = function(id) return { key = "n" .. id, title = "P" .. id, sub = "s", npc = id } end
      N.Way = function() local t = N.trip local l = { { me.n, me.w }, { t.at.n, t.at.w } } if longWay == t.at.id then table.insert(l, 2, { me.n, me.w + 178 }) return l, true end return l, false end
      local function box(s) return { key = "service:box", title = "Mailbox", kind = "place", box = true, flag = "box", spots = s or { A } } end
      N.looked = {} local b1 = box() N.Go(b1) look(3) ok(N.trip.goal == A, "the nearest: it stays")
      longWay = 1 look(3) ok(N.trip.goal == B and N.trip.thing == b1 and b1.spots[1] == B, "a wall: the way round is long, another one is nearer", N.trip.goal.id)
      look(5) ok(N.trip.goal == B, "and not back to the one behind the wall") me.n = home + 30 look(3) ok(N.trip.goal == B, "nor from beside it: its way is still long")
      me.n = home + 380 look(3) ok(N.trip.goal == C, "you moved: the one that is near there", N.trip.goal.id)
      me.n = home + 226 look(3) ok(N.trip.goal == C, "a few yards are not worth a turn") me.n = home + 215 look(3) ok(N.trip.goal == B, "more are") longWay = nil
      N.Keep() ok(N.DB().trip.flag == "box" and N.DB().trip.goal == N.DB().trip.spots[1], "written down for a /reload") local kept = N.DB().trip N.DB().trip = nil N.Stop(nil, true)
      ok(N.Resume(kept) and N.trip.thing.flag == "box", "and taken up as that") N.Stop(nil, true)
      -- the long way was seen from there: from elsewhere it may be shorter by what you moved
      me.n, list, longWay = home, { A, C }, 1 N.Go(box()) look(3) ok(N.trip.goal == A, "long, and still the shorter one") me.n = home + 150 look(3) ok(N.trip.goal == C, "", N.trip.goal.id) longWay, me.n = nil, home + 60 look(3) ok(N.trip.goal == A, "back where it may be short: it is tried again", N.trip.goal.id)
      list = { sea, A, B, C } N.Stop(nil, true)
      -- it waits a moment after a turn, and looks once a second
      me.n = home N.Go(box({ C })) look(1.8) ok(N.trip.goal == C, "a moment for the way") look(0.4) ok(N.trip.goal == A, "then")
      local asks, real = 0, Q.Trade Q.Trade = function(f) asks = asks + 1 return real(f) end look(12) ok(asks >= 9 and asks <= 13, "once a second", asks) Q.Trade = real N.Stop(nil, true)
      -- skipped, or in a circle of yours: not that one
      N.Go(box({ A, B, C })) N.Nothing() ok(N.trip.goal == B) look(5) ok(N.trip.goal == B and #N.trip.spots == 3, "skipped: it does not turn back to it", N.trip.goal.id) N.Stop(nil, true) N.looked = {}
      local kO = N.Out N.Out = function(_, p) return p == A end N.Go(box({ C })) look(3) ok(N.trip.goal == B, "nor into your circle") N.Out = kO N.Stop(nil, true)
      -- people: the name goes along; a certain person stays that person
      local v = { key = "n3", title = "P3", kind = "place", npc = 3, flag = "vendor", spots = { C } } N.Go(v) look(3) ok(N.trip.thing == v and v.npc == 1 and N.trip.title == "P1" and N.trip.key == "n1", "another vendor: his name", N.trip.title)
      N.Go({ key = "n3", title = "P3", kind = "place", npc = 3, spots = { C } }) look(3) ok(N.trip.goal == C, "him and nobody else")
      -- opened
      local g E.UnitGUID = function(u) if u == "npc" then return g end return "Player-1-2" end
      N.OnEvent(nil, "MERCHANT_SHOW") g = "Creature-0-1-1-1-4-00AB" N.OnEvent(nil, "GOSSIP_SHOW") ok(N.trip, "somebody else's shop: on the way still") g = "Creature-0-1-1-1-3-00AB" local w1 = N.trip N.OnEvent(nil, "GOSSIP_SHOW") ok(not N.trip and w1.state == "here" and N.said == "P3: you are there", "him: done", N.said)
      N.Go(box()) N.OnEvent(nil, "MERCHANT_SHOW") N.OnEvent(nil, "GOSSIP_SHOW") ok(N.trip, "a shop is no mailbox") N.OnEvent(nil, "MAIL_SHOW") ok(not N.trip, "a mailbox, any: the trip is over") N.OnEvent(nil, "MAIL_SHOW") ok(not N.trip)
      local s1 = box() s1.flag = nil N.Go(s1) N.OnEvent(nil, "MAIL_SHOW") ok(not N.trip, "one found by typing too")
      local can = false local kC = rawget(E, "CanMerchantRepair") E.CanMerchantRepair = function() return can end
      N.Go({ key = "n1", title = "P1", kind = "place", npc = 1, flag = "repair", spots = { A } }) N.OnEvent(nil, "MERCHANT_SHOW") ok(N.trip, "a shop that does not repair: on") can = true N.OnEvent(nil, "MERCHANT_SHOW") ok(not N.trip, "one that does: done") E.CanMerchantRepair = kC
      N.Go({ key = "k", title = "K", kind = "node", ids = { [1] = true }, flag = "box", spots = { C } }) N.OnEvent(nil, "MAIL_SHOW") ok(N.trip, "looking for a herb: mail is mail") N.trip.kind, N.trip.body = "place", true N.OnEvent(nil, "MAIL_SHOW") ok(N.trip, "a ghost: to the body") N.Stop(nil, true)
      Q.Trade, Q.Person, N.Way, E.UnitGUID, me.n, N.said, N.looked = kT, kP, kW, kG, home, nil, {}
    end
    for _, m in ipairs({ 1411, 1420, 1434, 1413, 1437, 1445 }) do ZONE[m] = nil end
    Q.zones, Q.zoneBy, Q.areas, Q.rects = nil, nil, nil, nil L.rides, E.IsPlayerMoving, me.inst, N.looked = rides, keepMoving, 0, {}
  end
  -- SEVERAL THINGS ON ONE TRIP (25 Dec 2026, Arn: "he wants to track multiple herbs in a zone")
  do
    local Cost = dofile("../_bisdev/dev/cost.lua")
    -- the book again, with a trade in it: dreamfoil and sansam in the Plaguelands (one place both), silversage only 600 yards off in Undercity, lotus too hard
    local far, ob = {}, BOOK.Object
    BOOK.Item[13463] = { name = "Dreamfoil", objectDrops = { 176584 } }
    BOOK.Item[13464] = { name = "Golden Sansam", objectDrops = { 176583 } }
    BOOK.Item[13465] = { name = "Mountain Silversage", objectDrops = { 176586 } }
    BOOK.Item[13468] = { name = "Black Lotus", objectDrops = { 176589 } }
    BOOK.Item[10620] = { name = "Thorium Ore", objectDrops = { 324, 175404 } }
    BOOK.Item[700] = { name = "Hammer and Anvil" }
    BOOK.Item[701] = { name = "Herb Pouch" }
    ob[176584] = { name = "Dreamfoil", spawns = { [139] = { { 10, 10 }, { 10, 20 }, { 10, 30 }, { 30, 30 } } } }
    ob[176583] = { name = "Golden Sansam", spawns = { [139] = { { 20, 10 }, { 20, 30 }, { 30, 30.5 }, { 30, 20 } } } }
    ob[176586] = { name = "Mountain Silversage", spawns = { [1497] = { { 50, 50 } } } }
    ob[176589] = { name = "Black Lotus", spawns = { [139] = { { 30, 10 } } } }
    ob[324] = { name = "Small Thorium Vein", spawns = { [139] = { { 80, 80 } } } }
    ob[175404] = { name = "Rich Thorium Vein", spawns = { [139] = { { 85, 80 } } } }
    lib.Item.GetAllIds = function() return { 10620, 12804, 13463, 13464, 13465, 13468, 13500, 14047, 17030, 500, 700, 701 } end
    lib.Object.GetAllIds = function() return { 9, 10, 324, 175404, 176213, 176583, 176584, 176586, 176589 } end
    Q.book, N.list, N.words, N.found, N.looked, db.lately, db.skip = nil, nil, nil, nil, {}, {}, {}
    Q.Start() while Q.reading do Q.reader:GetScript("OnUpdate")(Q.reader, 0.01) end
    local skill = 300
    local kP, kI = rawget(E, "GetProfessions"), rawget(E, "GetProfessionInfo")
    local function trained(n) skill = n
      E.GetProfessions = function() if n then return 4 end end
      E.GetProfessionInfo = function(i) if i ~= 4 then error("no such profession") end return "Herbalism", 1, skill, 300, 0, 0, 182, 0 end end
    trained(280)
    at(0.1, 0.05)
    local function work() local n = 0 while #Q.jobs > 0 do n = n + 1 Q.worker:GetScript("OnUpdate")(Q.worker, 0.02) if n > 5000 then error("never done") end end return n end
    local function key(w) for _, k in ipairs(p.keys(1)) do if k.word == w then return k end end end
    local function see(id_) born = born + 1 guid = id_ and ("GameObject-0-4000-0-1-%d-%05d"):format(id_, born) or nil N.OnEvent(N.ev, "PLAYER_SOFT_INTERACT_CHANGED") end
    local function titles(th) local o = {} for i, x in ipairs(th and th.parts or {}) do o[i] = x.title end return table.concat(o, "|") end

    -- typed
    local l = Q.Things("dreamfoil, golden sansam")
    ok(#l == 1 and titles(l[1]) == "Dreamfoil|Golden Sansam" and l[1].kind == "node", "a comma: two things, one trip", titles(l[1]))
    ok(#l[1].spots == 7, "their spots together, the place both grow once", #l[1].spots)
    local both = 0 for _, s in ipairs(l[1].spots) do if #s.of == 2 then both = both + 1 end end
    ok(both == 1 and l[1].ids[176584] and l[1].ids[176583], "that one knows it is both's", both)
    ok(titles(Q.Things("dreamfoil and sansam")[1]) == "Dreamfoil|Golden Sansam" and titles(Q.Things("I need dreamfoil & some sansam please")[1]) == "Dreamfoil|Golden Sansam", "\"and\" too, spoken")
    ok(titles(Q.Things("dreamfol, dreamfoil, sansam")[1]) == "Dreamfoil|Golden Sansam", "typed wrong, typed twice: once")
    ok(not (Q.Things("hammer and anvil")[1] or {}).parts and Q.none == "Hammer and Anvil", "a name with \"and\" in it is one thing", Q.none)
    ok(not (Q.Things("dreamfoil")[1] or {}).parts and not Q.Things("I need an onk, please!")[1].parts, "one thing is one thing")
    local lost = Q.Things("dreamfoil, runecloth")[1]
    ok(titles(lost) == "Dreamfoil" and lost.lost[1] == "runecloth", "one that lies nowhere: named, the rest goes", titles(lost))
    ok(#Q.Things("runecloth, zzzz") == 0, "none of them: nothing")

    -- a trade's word
    local h = Q.Things("herbs")[1]
    ok(titles(h) == "Golden Sansam|Dreamfoil" and h.title == "Herbs" and h.trade == "herb" and h.skill == 280, "herbs = those of this zone I can pick", titles(h))
    ok(table.concat(h.above, "|") == "Black Lotus", "what is too hard is named", table.concat(h.above, "|"))
    ok(titles(Q.Things("all the herbs in this zone")[1]) == titles(h) and not (Q.Things("herb pouch")[1] or {}).trade, "said longer; a pouch is no herb")
    trained(260) h = Q.Things("herbs")[1] ok(titles(h) == "Golden Sansam" and #h.above == 2, "exactly the skill it asks: yes; under it: no", titles(h))
    trained(300) ok(#Q.Things("herb")[1].above == 0 and #Q.Things("herb")[1].parts == 3, "300: all of them")
    trained(nil) h = Q.Things("herbs")[1] ok(h.skill == nil and #h.parts == 3 and #h.above == 0, "the skill is not known: all, and it says so")
    ok(Q.Things("ore")[1].title == "Ore" and #Q.Things("ore")[1].spots == 2, "ore")
    E.GetProfessions = function() return nil, 4 end E.GetProfessionInfo = function() return "Mining", 1, 250, 300, 0, 0, 186, 10 end
    ok(Q.Things("ore")[1].skill == 260 and #Q.Things("ore")[1].spots == 1, "with what my race adds; a rich vein asks more than its ore", #Q.Things("ore")[1].spots)
    E.issecretvalue = function(v) return v == 250 end ok(Q.Skill(186) == nil, "a hidden skill is not known") E.issecretvalue = keep.issecretvalue
    trained(280)
    E.C_Map.GetBestMapForUnit = function() return 999 end E.C_Map.GetMapInfo = (function(k) return function(m) if m == 999 then return { name = "a cave", mapID = 999, parentMapID = 1423, mapType = 5 } end return k(m) end end)(E.C_Map.GetMapInfo)
    ok(Q.Zone() == 1423 and #Q.Things("herbs")[1].parts == 2, "in a cave: the zone round it", Q.Zone()) E.C_Map.GetBestMapForUnit = function() return 1423 end

    -- the page: one found, ADD, the next
    N.Words("") ok(row("Herbs") and not row("Ore"), "nothing typed: my own trade is one press")
    row("Herbs").act.fn() ok(row("Herbs") and row("Herbs").right == "skill 280" and row("1 above your skill") and not row("By zone"), "herbs: the skill it goes by", row("Herbs") and row("Herbs").right)
    ok(not key("ADD"), "(a trade is a list already)") N.Clear()
    N.Words("dreamfoil") ok(key("ADD") and p.find(1).hint == "what do you need?", "one found: ADD")
    key("ADD").fn() ok(N.words == nil and N.list[1] == "Dreamfoil" and p.find(1).hint == "and what else?" and p.find(1).get() == "", "on the list, the line is empty for the next")
    ok(not row("On the list") and row("Dreamfoil") and row("Nearest") and not key("ADD") and key("CLEAR"), "one thing on it: its page as ever") work()
    N.Words("sansam") ok(row("Golden Sansam") and key("ADD"), "the next one") key("ADD").fn()
    ok(N.Asked() == "Dreamfoil, Golden Sansam" and row("One trip") and row("Dreamfoil").right == "4" and row("Golden Sansam").right == "4", "both, and how many of each", N.Asked())
    ok(row("Nearest").sub == "Dreamfoil, Eastern Plaguelands", "the nearest says what it is", row("Nearest").sub)
    ok(row("Best loop, 7 spots").right == "-" and #Q.jobs == 1, "its loop is summed over some frames", #Q.jobs)
    p.rows(1) p.rows(1) ok(#Q.jobs == 1, "asked again: once") work()
    ok(row("Best loop, 7 spots").right ~= "-" and not Q.worker:GetScript("OnUpdate"), "then its time, and nothing runs", row("Best loop, 7 spots").right)
    N.Words("silversage") key("ADD").fn() ok(row("Mountain Silversage").right == "none" and row("Mountain Silversage").side.word == "OUT" and row("By zone"), "one that is not in this zone says so")
    row("Mountain Silversage").side.fn() ok(N.Asked() == "Dreamfoil, Golden Sansam", "OUT", N.Asked())
    N.Words("runecloth, dreamfoil, blood of heroes") ok(key("ADD"), "several typed, with a list there: they can go on it") N.Words("dreamfoil") ok(not key("ADD"), "on the list already: no ADD")
    key("CLEAR").fn() ok(N.words == nil and N.list and N.Asked() ~= "", "CLEAR: first the words") key("CLEAR").fn() ok(N.list == nil and N.Asked() == "", "then the list")
    N.Words("dreamfoil, zzzz") ok(row("zzzz") and row("zzzz").right == "?", "a word nobody knows stands there") row("zzzz").side.fn() ok(N.Asked() == "Dreamfoil", "and goes", N.Asked())
    N.Clear() N.Words("dream") N.Words("sil") local r = row("Mountain Silversage") ok(r == nil or r.side == nil or r.side.word == "ADD", "a result has ADD beside it") N.Words("")

    -- THE TRIP
    local function start(words, opts) N.Clear() N.Clear() N.Words(words) N.looked = {} at(0.1, 0.05) local t = N.Found()[1] local o = {} for k, v in pairs(opts or {}) do o[k] = v end N.Go(t, o) return N.trip end
    local t = start("dreamfoil, golden sansam", { loop = "best" })
    local go1 = t.at
    ok(t.waits and not t.order and go1.y == 0.1 and go1.x == 0.1, "GO: at once to the nearest, the loop is still being summed") work()
    ok(t.order and #t.order == 7 and not t.waits and t.at == go1 and t.order[t.i] == go1, "then round it, the same stop first", t.i)
    ok(db.lately[1] == "Dreamfoil, Golden Sansam", "remembered as one line", db.lately[1])
    ok(p.hero(1).small == "Dreamfoil" and N.Title() == "Dreamfoil", "the arrow says which one", p.hero(1).small)
    do local M0 = NS.NavModels NS.NavModels = { [176584] = 11, [176583] = 22 } ok(N.Look().file == 11, "and shows it", N.Look().file)
      local s0 for _, s in ipairs(t.order) do if s.of[1] ~= t.at.of[1] then s0 = s end end local g0 = t.goal t.goal, t.at = s0, s0 ok(N.Look().file == 22 and N.Title() == "Golden Sansam", "another stop: the other one") t.goal, t.at = g0, g0 NS.NavModels = M0 end
    ok(key("LIST") and key("REVERSE") and key("END") and p.big(1).word == "NOTHING THERE", "the keys of a trip, and LIST")
    -- picked up: its own count
    local stop = t.at me.n, me.w = stop.n + 5, stop.w see(176584) ok(t.state == "seen" and t.at == stop and p.hero(1).small == "Here: Dreamfoil", "there it is", p.hero(1).small)
    bags[13463] = 2 N.OnEvent(N.ev, "BAG_UPDATE_DELAYED") ok(t.got == 1 and t.had["113463"] == 1 and not t.had["113464"], "counted for itself") N.OnEvent(N.ev, "BAG_UPDATE_DELAYED") ok(t.got == 1, "once")
    look(2) see(nil) look(0.1) local second = t.at ok(second ~= stop and second == t.order[t.i], "and on to the next")
    -- another one of the list, seen near the way
    local other for _, s in ipairs(t.order) do if s ~= second and s ~= stop and s.of[1] ~= second.of[1] and #s.of == 1 then other = s end end
    local id = other.of[1] == "113463" and 176584 or 176583
    me.n, me.w = other.n + 10, other.w see(id) ok(t.at == other and t.aside and t.state == "seen" and N.Title() == t.thing.by[other.of[1]].title, "one of the list that is not this stop's: that one first", N.Title())
    local it = id == 176584 and 13463 or 13464 bags[it] = (bags[it] or 0) + 1 N.OnEvent(N.ev, "BAG_UPDATE_DELAYED") ok(t.had["1" .. it] == (it == 13463 and 2 or 1), "counted as what it is", t.had["1" .. it])
    look(2) see(nil) look(0.1) ok(t.at == second, "then the stop I was on the way to")
    local visited = {} for _ = 1, 6 do visited[t.at] = (visited[t.at] or 0) + 1 N.On() end
    ok(not visited[other], "and round the loop not to it again") ok(next(t.skips) == nil, "(once only)")
    -- one of the list nobody knew of, right here
    while t.at.of[1] ~= "113463" or #t.at.of > 1 do N.On() end at(0.6, 0.9) second = t.at see(176583) ok(t.at.wild and t.state == "seen" and N.Title() == "Golden Sansam", "one nobody knew of") see(nil) look(1.5) ok(t.at == second and t.state == "go", "picked by somebody: back to the way", t.state)
    see(181620) ok(t.state == "go", "a chest is none of them") see(nil)
    -- NOTHING THERE and REVERSE
    W.now = W.now + 61 local i0, e0 = t.i, t.empty N.Nothing() ok(t.empty == e0 + 1 and t.i == i0 % 7 + 1 and p.hero(1).small == "Not there. Next one.", "NOTHING THERE as ever", t.i)
    i0 = t.i N.Reverse() ok(t.dir == -1 and t.order[t.i] == t.at, "REVERSE", t.i) N.Reverse()

    -- OUT in the middle: my place in the loop stays
    for _, way in ipairs({ 1, -1 }) do
      t = start("dreamfoil, golden sansam", { loop = "best" }) work() if way == -1 then N.Reverse() end
      N.On() while not (#t.at.of == 1 and t.at.of[1] == "113463") do N.On() end
      local was, order, twin = t.at, {}, nil for i, s in ipairs(t.order) do order[i] = s if #s.of == 2 then twin = s end end
      -- the ones that stay, in the way's own order from here on
      local want, i = {}, t.i for _ = 1, 6 do i = (i - 1 + way) % 7 + 1 for _, k in ipairs(order[i].of) do if k == "113463" then want[#want + 1] = order[i] end end end
      key("LIST").fn() ok((p.hero(1) or {}).art ~= "nav" and #p.boxes(1) == 0 and not p.big(1) and row("Dreamfoil").side.word == "OUT" and row("Back").mark == "<", "LIST: what is on it")
      row("Golden Sansam").side.fn()
      ok(t.at == was and #t.order == 4 and t.order[t.i] == was and #twin.of == 1, "one off the list: still on the way to the same stop", t.i)
      ok(N.Asked() == "Dreamfoil" and db.lately[1] == "Dreamfoil" and db.lately[2] ~= "Dreamfoil, Golden Sansam", "\"Lately\" has it as I left it", db.lately[1])
      ok(not row("Dreamfoil").side and not N.Off("Dreamfoil"), "the last one stays: END ends a trip") row("Back").act.fn() ok(p.hero(1).art == "nav", "back to the arrow")
      for k = 1, 3 do N.On() ok(t.at == want[k], "then the rest, in the order they had " .. way, k) end
      N.Stop(nil, true)
      -- the stop itself goes
      t = start("dreamfoil, golden sansam", { loop = "best" }) work() if way == -1 then N.Reverse() end
      N.On() while not (#t.at.of == 1 and t.at.of[1] == "113464") do N.On() end
      i, order = t.i, {} for k, s in ipairs(t.order) do order[k] = s end
      local nxt repeat i = (i - 1 + way) % 7 + 1 for _, k in ipairs(order[i].of) do if k == "113463" then nxt = order[i] end end until nxt
      N.Off("Golden Sansam") ok(t.at == nxt and t.order[t.i] == nxt, "its stop goes with it: on to the next that stays " .. way, t.i) N.Stop(nil, true)
    end
    t = start("dreamfoil, golden sansam", { loop = "best" }) N.Off("Golden Sansam") work() ok(t.order and #t.order == 4 and not t.waits, "off while the loop is still summed", t.order and #t.order) N.Stop(nil, true)
    -- LIST put away by itself: the trip over, and in a fight the arrow
    t = start("dreamfoil, golden sansam") ok(not t.order and not t.waits and N.Next() ~= nil, "GO on Nearest: no loop") key("LIST").fn() W.combat = true ok(p.hero(1).art == "nav" and key("END"), "in a fight the arrow") W.combat = false N.Stop(nil, true) p.rows(1) start("dreamfoil, golden sansam") ok(p.hero(1).art == "nav", "the next trip starts with it") N.Stop(nil, true)

    -- circles: any of the things' own, and one drawn for the list is every one's
    N.Clear() N.Clear() N.Words("dreamfoil, golden sansam") local set = N.Found()[1]
    N.AddCircle("113463", 1423, 0.1, 0.15, 60) ok(#N.Kept(set.key, set.spots) == 5, "Dreamfoil's own circle holds for Dreamfoil", #N.Kept(set.key, set.spots))
    N.AddCircle("113463", 1423, 0.3, 0.3, 20) ok(#N.Kept(set.key, set.spots) == 5, "where both grow the other one still counts") N.DropCircle("113463", 1423, 2) N.DropCircle("113463", 1423, 1)
    t = start("dreamfoil, golden sansam", { loop = "best" }) work() local out = t.at N.AddCircle(set.key, 1423, out.x, out.y, 5) ok(t.waits and t.at ~= out and #t.order == 6, "a circle over my stop: on to the next, the old loop meanwhile", #t.order) work()
    ok(#t.order == 6 and not t.waits and t.order[t.i] == t.at, "and its new loop", t.i) ok(#N.Circles("113463", 1423) == 1 and #N.Circles("113464", 1423) == 1 and #N.Circles(set.key, 1423) == 1, "drawn for the list = for each, shown once")
    ok(N.DropCircle(set.key, 1423, 1) and next(db.skip) == nil, "and gone from each") work() ok(#t.order == 7, "all of them again", #t.order)
    N.AddCircle(set.key, 1423, 0.2, 0.2, 600) ok(not N.trip and N.said == "Your circles cover every spot", "all covered: said", N.said) N.DropCircle(set.key, 1423, 1)

    -- a /reload in the middle
    t = start("dreamfoil, golden sansam", { loop = "best" }) work() N.Reverse() N.On() N.On("got") look(2) t.had["113463"] = 3
    local at0, i1, order = { t.at.x, t.at.y }, t.i, {} for i, s in ipairs(t.order) do order[i] = s.x .. ":" .. s.y end
    R:Fire("OnLogout") local function copy(v) if type(v) == "table" then local o = {} for a0, b0 in pairs(v) do o[a0] = copy(b0) end return o end if type(v) == "function" then error("cannot be saved") end return v end
    local function reload() if not db.trip then R:Fire("OnLogout") end local kept = copy(db.trip) N.trip = nil N.Listen(false) db.trip = kept R:Get("nav"):OnLogin(db) W.runAfters(1.1) t = N.trip end
    reload()
    local same = t and #t.order == #order for i, s in ipairs(t and t.order or {}) do same = same and order[i] == s.x .. ":" .. s.y end
    ok(same and #Q.jobs == 0 and t.i == i1 and t.dir == -1 and t.at.x == at0[1] and t.at.y == at0[2], "after a /reload: the same loop, stop and way, nothing summed again", t and t.i)
    ok(titles(t.thing) == "Dreamfoil|Golden Sansam" and t.had["113463"] == 3 and t.loop == "best" and t.at.of, "its things and their counts") N.On() ok(t.order[t.i] == t.at, "and on") 
    do -- (one zone's spots of a list that is in two, and an aside stop)
      N.Stop(nil, true) local th = Q.Things("dreamfoil, sansam, silversage")[1] local z for _, x in ipairs(Q.ByZone(th.spots)) do if x.map == 1423 then z = x end end
      at(0.1, 0.05) N.looked = {} N.Go(th, { spots = z.spots, loop = "all" }) work() ok(#N.trip.from == 7 and #th.spots == 8) reload() ok(#t.from == 7 and #t.thing.spots == 8 and #t.order == 7, "after a /reload: this zone's alone, the list whole", #t.from)
      t = N.trip while #t.at.of > 1 or t.at.of[1] ~= "113463" do N.On() end local s0, s1 = t.at.x .. ":" .. t.at.y, nil for _, s in ipairs(t.order) do if #s.of == 1 and s.of[1] == "113464" then s1 = s end end
      at(s1.x, s1.y) see(176583) ok(t.aside) guid = nil reload() ok(t.aside and t.at.x == s1.x and t.at.y == s1.y, "one gone to first: still that one") N.On() ok(t.at.x .. ":" .. t.at.y == s0, "then the way again", t.at.x .. ":" .. t.at.y) N.Reverse() t.had["113463"] = 3 t.got = 3 end
    N.Stop()
    ok(N.sums and N.sums:find("Dreamfoil: 3") and rows()[1].tip == N.sums, "the end says what each gave", N.sums)
    ok(not N.Resume({ who = 1, parts = { { key = "x", title = "X", ids = {} } }, spots = { "1423:0.1:0.1:113463" } }) and not N.trip, "a broken save: nothing")

    -- "Lately": the whole list, one press
    N.Clear() N.Clear() N.found, db.lately = nil, { "Dreamfoil, Golden Sansam", "Blood of Heroes" } row("Dreamfoil, Golden Sansam").act.fn() ok(N.list and #N.list == 2 and N.words == nil and row("One trip"), "Lately brings the list back") N.Clear()
    row("Blood of Heroes").act.fn() ok(N.words == "Blood of Heroes" and not N.list, "one thing as ever") N.Clear()
    -- my skill went up, or nobody knows it; a vein by its own name
    N.found = nil N.Words("herbs") ok(row("At your skill") and row("1 above your skill")) trained(300) W.now = W.now + N.KEEP + 1 ok(row("Black Lotus") and row("Herbs").right == "skill 300", "a skill that rose: looked up anew") trained(nil) W.now = W.now + N.KEEP + 1 ok(row("All there is here") and not row("Herbs").right, "a skill nobody knows: all, and it says so") trained(280) N.Clear()
    do local searched, real = 0, Q.Search Q.Search = function(...) searched = searched + 1 return real(...) end Q.book.nodes = nil Q.Things("Dreamfoil, Golden Sansam, Mountain Silversage") ok(searched == 0, "BUDGET: whole names need no search each", searched) Q.Search = real end
    ok(titles(Q.Things("rich thorium vein, dreamfoil")[1]) == "Rich Thorium Vein|Dreamfoil" and #Q.Things("rich thorium vein, dreamfoil")[1].spots == 5 and Q.Things("rich thorium vein, dreamfoil")[1].ids[175404], "a thing on the ground by its own name")
    -- found once: painting it again and again builds nothing anew
    N.Words("dreamfoil, golden sansam") local f1 = N.Found()[1] reads = 0 W.now = W.now + N.KEEP + 1 at(0.2, 0.35) local f2 = N.Found()[1] ok(f1 == f2 and reads == 0 and f2.spots[1].y == 0.3 and f2.spots[1].x == 0.2, "later, elsewhere: sorted anew, nothing read again", reads) N.Clear()

    -- none here; GatherMate2's herbs of this zone alone; what stands at a cell's edge
    trained(100) N.Words("herbs") ok(row("None here at your skill") and row("None here at your skill").sub == "Eastern Plaguelands" and row("Herbs").right == "skill 100" and not key("MAP"), "herbs, and none I can pick: said, with the zone and my skill")
    E.C_Map.GetBestMapForUnit = function() return 1454 end N.Clear() N.found = nil N.Words("herbs") ok(row("None here"), "none at all") E.C_Map.GetBestMapForUnit = function() return 1423 end trained(280) N.Clear()
    do
      local asked = {}
      local G2 = { nodeIDs = { ["Herb Gathering"] = { Dreamfoil = 40 } }, DecodeLoc = GM.DecodeLoc, GetNodesForZone = function(_, z, kind) asked[z] = true return pairs(kind == "Herb Gathering" and (z == 1423 and { [700100] = 40 } or z == 1458 and { [400400] = 40 }) or {}) end }
      E.LibStub = setmetatable({ GetLibrary = function(_, n) if n == "AceAddon-3.0" then return { GetAddon = function(_, x) return x == "GatherMate2" and G2 or nil end } end return keep.LibStub and keep.LibStub(n, true) end },
        { __index = keep.LibStub, __call = function(_, ...) return keep.LibStub(...) end })
      local g = Q.Things("herbs")[1] ok(#g.spots == 8 and not asked[1458], "GatherMate2's own finds too, and only this zone is asked", #g.spots)
      ok(#Q.Things("dreamfoil, sansam")[1].spots == 9, "(a list is every zone)", #Q.Things("dreamfoil, sansam")[1].spots) E.LibStub = keep.LibStub
      local function s(n, w, m) return { n = n, w = w, m = m or 1, x = 0, y = 0, inst = 0 } end
      local E2 = Q.SAME ok(#Q.Mix({ { key = "1", spots = { s(E2 - 0.5, E2 - 0.5), s(E2 - 0.5, 5 * E2) } }, { key = "2", spots = { s(E2 + 0.5, E2 + 0.5), s(E2 + 0.5, 5 * E2, 2) } } }) == 3, "two in neighbouring squares are one stop; on two maps they are not")
      ok(#Q.Mix({ { key = "1", spots = { s(0, 0), s(3, 0) } }, { key = "2", spots = { s(1, 0) } } }) == 2, "two of the same thing stay two") end

    -- picked in passing before the client named it: it counts, my stop stays, and the loop does not go to it again
    t = start("dreamfoil, golden sansam", { loop = "best" }) work()
    do local stop0 = t.at while #t.at.of > 1 or t.at.of[1] ~= "113463" do N.On() stop0 = t.at end
      local s1 for _, s in ipairs(t.order) do if #s.of == 1 and s.of[1] == "113464" and not s1 then s1 = s end end
      stop0.n, stop0.w = s1.n + 25, s1.w me.n, me.w = s1.n + 3, s1.w local g0 = t.got local snd = #W.sounds
      bags[13464] = (bags[13464] or 0) + 1 N.OnEvent(N.ev, "BAG_UPDATE_DELAYED") ok(t.got == g0 + 1 and t.had["113464"] == 1 and t.at == stop0 and t.state == "go" and #W.sounds == snd + 1, "in the bags without a word: counted, heard, my stop stays", t.got)
      local seen2 = false for _ = 1, 6 do N.On() seen2 = seen2 or t.at == s1 end ok(not seen2, "and it is not gone to again")
      me.n, me.w = -9000, -9000 bags[13464] = bags[13464] + 1 N.OnEvent(N.ev, "BAG_UPDATE_DELAYED") ok(t.got == g0 + 1, "one that came out of the mail far away is no pick") bags[13464] = nil N.Stop(nil, true) N.found = nil end      -- (its spot was moved)
    -- called empty, then named after all: taken back
    t = start("dreamfoil, golden sansam", { loop = "best" }) work()
    do local s0 = t.at N.Nothing() ok(t.empty == 1 and t.at ~= s0) me.n, me.w = s0.n + 3, s0.w see(176584) ok(t.at == s0 and t.empty == 0 and t.state == "seen" and not t.aside, "named late: taken back, as with one thing", t.empty) see(nil) N.Stop(nil, true) end
    -- the picture where there is no model
    do local M0, C0 = NS.NavModels, E.C_Item t = start("dreamfoil, golden sansam") NS.NavModels = {} E.C_Item = setmetatable({ GetItemIconByID = function(i) return i * 10 end }, { __index = C0 }) ok(N.Look() and N.Look().icon == 134630, "no model: its own picture", N.Look() and N.Look().icon) NS.NavModels, E.C_Item = M0, C0
      key("LIST").fn() ok(row("Dreamfoil").right == "next" and not row("Golden Sansam").right, "LIST: which is next") t.had["113464"] = 2 ok(row("Golden Sansam").right == "got 2", "and what each gave") row("Back").act.fn() 
      -- no loop: a circle elsewhere leaves my stop alone; its map follows what I take off
      local s0 = t.at N.AddCircle(t.key, 1423, 0.3, 0.2, 5) ok(t.at == s0 and #t.spots == 6, "a circle somewhere else: my stop stays", #t.spots) N.DropCircle(t.key, 1423, 1)
      NS.NavMap.Open(t.thing) N.Off("Golden Sansam") ok(NS.NavMap.thing == t.thing and #t.thing.spots == 4, "the map shows what is left") NS.NavMap.frame:Hide() N.Stop(nil, true) end
    -- a stop only my eyes know, and its thing goes
    t = start("dreamfoil, golden sansam", { loop = "best" }) work() do while #t.at.of > 1 or t.at.of[1] ~= "113463" do N.On() end local s0 = t.at at(0.6, 0.9) see(176583) ok(t.at.wild) N.Off("Golden Sansam") ok(t.at == s0, "off the list while I look at one: back to my way") see(nil) N.Stop(nil, true) end
    -- "Herbs" stays under Lately when one is taken off; a line I still write on is let go
    N.Clear() N.Clear() db.lately = {} N.Words("herbs") N.Go(N.Found()[1]) N.Off("Dreamfoil") ok(db.lately[1] == "Golden Sansam" and db.lately[2] == "Herbs", "\"Herbs\" is for the next zone too", db.lately[2]) N.Stop(nil, true) N.Clear()
    do local D, free = BiSTheme.Deck, 0 local L0 = D.lines D.lines = { { ClearFocus = function() free = free + 1 end }, {} } N.Words("dreamfoil") key("ADD").fn() ok(free == 1, "ADD lets the line go") key("CLEAR").fn() ok(free == 2 and N.list == nil, "CLEAR too") D.lines = L0 end
    N.Words("dreamfoil, sansam, zzzz") N.Found() row("Dreamfoil").side.fn() ok(N.Asked() == "Golden Sansam, zzzz", "the unknown word stays until it is taken off", N.Asked()) N.Clear()

    -- THE COST: every herb of a zone, summed a few ms a frame
    math.randomseed(5) local many = {}
    for i = 1, 600 do many[i] = { m = 1423, x = 0, y = 0, inst = 0, n = math.random() * 1000, w = math.random() * 1000, of = { tostring(i % 9) } } end
    local done, sum, steps, most = nil, nil, 0, 0
    do local one = Q.Loop(many) local copy_ = {} for i, s in ipairs(many) do copy_[i] = s end
      Q.Soon("t", function() return Q.Loop(copy_) end, function(o, len) done, sum = o, len end)
      local inside = false local kd = E.debugprofilestop
      E.debugprofilestop = function() ms = ms + 0.02 if inside then most = most + 1 end return ms end
      local worst = 0 while #Q.jobs > 0 do steps, most, inside = steps + 1, 0, true Q.worker:GetScript("OnUpdate")(Q.worker, 0.02) inside = false worst = math.max(worst, most) end E.debugprofilestop = kd
      ok(steps > 5 and worst <= Q.MS / 0.02 + 3, "600 spots: in slices of " .. Q.MS .. " ms", steps .. " frames, " .. worst)
      ok(#done == 600 and math.abs(sum - Q.Length(one)) < 0.01, "the same loop as in one go", sum) end
    do local small, all = Q.Loop(many, 42, 40), {} ok(#small == 42 and Q.Kinds(small) == 9, "the best loop of nine things comes by all nine", Q.Kinds(small)) end
    local errs, kE = {}, E.geterrorhandler E.geterrorhandler = function() return function(e) errs[#errs + 1] = e end end
    Q.Soon("bad", function() error("oops") end, function() end) Q.worker:GetScript("OnUpdate")(Q.worker, 0.02) ok(#errs == 1 and #Q.jobs == 0 and not Q.worker:GetScript("OnUpdate"), "a sum that breaks: told, dropped, nothing runs on") E.geterrorhandler = kE
    t = start("dreamfoil, golden sansam", { loop = "best" }) work()
    local calls, by = Cost.Count(function() for _ = 1, 10 do W.now = W.now + 0.1 N.Tick() end end) ok(calls <= 120, "BUDGET: a second of a trip for several things, as for one", calls .. " " .. Cost.Top(by))
    calls, by = Cost.Count(function() for _ = 1, 60 do if Q.worker:GetScript("OnUpdate") then error("runs") end end end) ok(calls == 0, "BUDGET: nothing to sum = no frame script", calls)
    H.Paint("nav", 1) key("LIST").fn() H.Paint("nav", 1) N.Stop(nil, true) H.Paint("nav", 1) ok(NS.NavMap.Open(N.Found()[1]) ~= false and pcall(NS.NavMap.Paint), "the map of a list") work() ok(NS.NavMap.words:find("loop"), "and its loop once it is summed", NS.NavMap.words) NS.NavMap.frame:Hide()
    E.GetProfessions, E.GetProfessionInfo = kP, kI
    N.Clear() N.Clear() N.found, N.looked, N.sums, N.said, Q.jobs = nil, {}, nil, nil, {} at(0.5, 0.5) guid = nil bags[13463], bags[13464] = nil, nil
  end
  -- painted, on the way and searching
  at(0.5, 0.5) N.Go(blood, { loop = "best" }) H.Paint("nav", 1) N.Stop(nil, true)
  N.Words("ankh") H.Paint("nav", 1) N.Words("")
  ok(pcall(function() local t = R:Get("nav") t:OnSlash(db, "end") t:OnSlash(db, "ankh") end) and N.words == "ankh", "/bist nav ankh") N.Words("")
  H.Dk.Hide()

  Q.lib, Q.book, Q.zones, Q.zoneBy, Q.areas, Q.rects, Q.towns = nil, nil, nil, nil, nil, nil, nil
  N.found, N.said, N.looked = nil, nil, {} NS.NavLuck.Forget()
  for _, n in ipairs(names) do E[n] = keep[n] end
end
