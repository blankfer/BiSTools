-- the see-through map's app (Tools/Apps/Map.lua)
return function(H)
  local NS, ok, R, Dk = H.NS, H.ok, H.R, H.Dk
  local O = NS.Overlay
  local tool = R:Get("map")
  local def = H.Page("map")
  local p = def.page
  local db = R:DBFor(tool)
  local CM = _G.C_Map
  local keep = { n = _G.GetNumGroupMembers, raid = _G.IsInRaid, gun = _G.GetUnitName, pos = CM.GetPlayerMapPosition, map = CM.GetMapInfo, best = CM.GetBestMapForUnit,
    is = _G.issecretvalue, iu = _G.UnitIsUnit, saved = {}, odb = O.db }
  for k, v in pairs(db) do keep.saved[k] = v end
  CM.GetBestMapForUnit = function() return 1411 end
  local spots = { player = { 0.451, 0.602 }, party1 = { 0.5, 0.25 } }
  CM.GetPlayerMapPosition = function(_, u) local s = spots[u] return s and { GetXY = function() return s[1], s[2] end } or nil end
  CM.GetMapInfo = function(id) return ({ [1411] = { name = "Durotar" }, [1412] = { name = "Mulgore" } })[id] end
  ok(p.title() == "Durotar" and p.boxes(1)[1][2] == "45.1" and p.boxes(1)[2][2] == "60.2", "map: where you are", p.title())
  -- the big key
  if O.frame then O.Show(db, false) end
  ok(p.big(1).word == "SHOW THE MAP" and #p.boxes(1) == 3, "away: SHOW THE MAP")
  Dk.Press(def, p.big(1))()
  ok(O.frame:IsShown() and p.big(1).word == "HIDE THE MAP", "one press: it is shown")
  Dk.Press(def, p.big(1))()
  ok(not O.frame:IsShown(), "and away again")
  -- its switches: behind SETTINGS and on the map's own tab, under the same words; not a third time on the page
  ok(#p.tabs() == 2 and p.tabs()[2] == "SETTINGS", "one page, and its settings")
  local opts = {} for _, o in ipairs(tool.options) do opts[NS.DeckPages.OptionWords("map", o)] = o end
  for _, r in ipairs(O.MenuRows()) do if r.kind ~= "action" and r.label ~= "Show all of the map" then ok(opts[r.label], "the tab's menu and the settings say the same: " .. r.label) end end
  db.group, db.locked = nil, nil
  opts["Show group"].set(db, false) ok(db.group == false and opts["Show group"].get(db) == false, "Show group off") opts["Show group"].set(db, true) ok(db.group == nil and opts["Show group"].get(db), "and on")
  opts["Lock the map"].set(db, true) ok(db.locked == true) opts["Lock the map"].set(db, false) ok(db.locked == nil, "locked, and not")
  db.pos = { 5, -5 }
  p.keys(1)[1].fn()
  ok(db.pos == nil, "TO ITS CORNER is /bist map reset")
  db.trail = false
  ok(#p.keys(1) == 1, "no trail: nothing to wipe")
  db.trail, db.trails = true, { ["1411"] = { { 0.1, 0.1 } } }
  p.keys(1)[2].fn()
  ok(p.keys(1)[2].word == "SURE?" and #db.trails["1411"] == 1, "WIPE TRAIL asks first")
  p.keys(1)[2].fn()
  ok(#db.trails["1411"] == 0, "twice: wiped")
  -- people: your group only since 7 Dec 2026 (LibBiSComm minor 22 stopped guildmates sharing their spot)
  _G.GetNumGroupMembers = function() return 1 end
  ok(#p.rows(1) == 0 and p.text(1):find("In a group", 1, true), "nobody: it says so")
  _G.GetNumGroupMembers = function() return 3 end
  _G.IsInRaid = function() return false end
  _G.UnitIsUnit = function() return false end
  _G.GetUnitName = function(u) return u == "party1" and "Chain Healz" or "Gnarly Gnar" end
  local r = p.rows(1)
  ok(#r == 2 and r[1].text == "Chain Healz" and r[1].right == "50.0, 25.0" and r[2].text == "Gnarly Gnar" and r[2].right == "elsewhere" and r[2].done,
    "your map first, then the rest of your group", tostring(r[1] and r[1].text) .. " " .. tostring(r[2] and r[2].text) .. " " .. #r)
  ok(r[1].ink == "good" and r[2].ink == "dim" and p.boxes(1)[3][2] == 2 and p.text(1) == nil, "on your map in green; counted")
  for _, row in ipairs(r) do ok(row.kind ~= "guild" and not tostring(row.sub):find("guild", 1, true), "no guildmate row: " .. row.text) end
  -- hidden: a name, a spot
  local secret = setmetatable({}, { __concat = function() error("secret") end, __mul = function() error("secret") end, __lt = function() error("secret") end, __index = function() error("secret") end })
  _G.issecretvalue = function(v) return rawequal(v, secret) end
  _G.GetUnitName = function() return secret end
  spots.player, spots.party1 = { secret, secret }, { secret, secret }
  ok(p.boxes(1)[1][2] == "-" and p.say(1):find("hidden", 1, true), "a hidden position is said")
  H.Paint("map", 1)
  _G.GetNumGroupMembers, _G.IsInRaid, _G.GetUnitName, _G.issecretvalue, _G.UnitIsUnit = keep.n, keep.raid, keep.gun, keep.is, keep.iu
  CM.GetPlayerMapPosition, CM.GetMapInfo, CM.GetBestMapForUnit = keep.pos, keep.map, keep.best
  for k in pairs(db) do db[k] = nil end
  for k, v in pairs(keep.saved) do db[k] = v end
  O.db = keep.odb
end
