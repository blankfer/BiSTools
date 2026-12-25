-- BiSTools / Tools / NavFind.lua - WHERE A THING IS (NS.NavFind, 23 Dec 2026): the Nav app's search and its map sums.
--
-- Arn, 23 Dec: "I type in Blood of Heroes, and it'll give me some options like nearest one, best loop ... I want to be able to do
-- towns, reagent vendors ... I need an onk, and then it'll find the vendor that sells that's my faction or neutral".
--
-- NOTHING IS SHIPPED: every place is read while the game runs from addons you have.
--   QuestieDB (its own door for other addons, GetLibQuestieDB, contract 7): items -> the things on the ground, mobs and sellers they
--     come from; NPCs with their trade, their faction and their spots; objects and their spots (0-100 of a zone's map).
--   GatherMate2: herbs, ore and your own finds, where a node has the same name.
--   the game: zone names, flight points (towns), how big a map is in yards.
-- THE NAMES are read once, the first time you search: some 47,000, Q.MS ms a frame (a bar says how far). Search forgives: "onk" is
--   dictated Ankh - a word's consonants (Q.Bones) and a letter or two wrong (Q.Edits) count when nothing fits better.
-- YARDS: a zone's map is a flat rectangle of the world, so two of its corners (C_Map.GetWorldPosFromMapPos) place every spot on it.
--   World numbers are the client's own pair: n = north, w = west (UnitPosition's first two answers).
local _, NS = ...
local Q = {}
NS.NavFind = Q

Q.CONTRACT = 7
Q.MS = 4                     -- ms a frame while the names are read
Q.SHOW = 8                   -- hits shown
Q.LOOP = 14                  -- stops of the best loop
Q.SAME = 14                  -- yards: two addons' spots this close are one
Q.MOBS, Q.MOBS_ASK = 6, 80   -- mobs shown for a drop; mobs asked for their spots at most
local ITEM, NPC, OBJECT = 1, 2, 3
local TABLE = { "Item", "Npc", "Object" }

local function plain(v) if issecretvalue and issecretvalue(v) then return nil end return v end
local function ask(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a, b, c, d = pcall(fn, ...)
  if not ok then return nil end
  return plain(a), plain(b), plain(c), plain(d)
end
Q.ask, Q.plain = ask, plain

---------------------------------------------------------------------------------------------------------------------------------
-- MAPS
---------------------------------------------------------------------------------------------------------------------------------
local function xy(v) if type(v) ~= "table" then return nil end if v.GetXY then return ask(v.GetXY, v) end return plain(v.x), plain(v.y) end
Q.xy = xy
--- A zone's rectangle in the world: { inst, n, w, dn, dw } (nil = the game does not place it).
function Q.Rect(map)
  Q.rects = Q.rects or {}
  if Q.rects[map] ~= nil then return Q.rects[map] or nil end
  local V, C = rawget(_G, "CreateVector2D"), rawget(_G, "C_Map")
  local f = C and C.GetWorldPosFromMapPos
  if not (V and f) then return nil end
  local i1, a = ask(f, map, V(0, 0))
  local i2, b = ask(f, map, V(1, 1))
  local n0, w0 = xy(a)
  local n1, w1 = xy(b)
  if not (i1 and i1 == i2 and type(n0) == "number" and type(w0) == "number" and type(n1) == "number" and type(w1) == "number") then Q.rects[map] = false return nil end
  Q.rects[map] = { inst = i1, n = n0, w = w0, dn = n1 - n0, dw = w1 - w0 }
  return Q.rects[map]
end
--- A spot on a map (0-1) as a place in the world; nil when the game does not know that map.
function Q.Spot(map, x, y)
  local r = map and Q.Rect(map)
  if not r then return nil end
  return { m = map, x = x, y = y, inst = r.inst, n = r.n + y * r.dn, w = r.w + x * r.dw }
end
--- Where you stand: north, west, the continent (nil in a dungeon: the game hides it there).
function Q.Me()
  local n, w, _, inst = ask(rawget(_G, "UnitPosition"), "player")
  if type(n) ~= "number" or type(w) ~= "number" then return nil end
  return n, w, inst
end
--- Where you stand as a spot of a map: map, x, y (0-1); nil in a dungeon.
function Q.Here()
  local C = rawget(_G, "C_Map")
  local m = ask(C and C.GetBestMapForUnit, "player")
  local r = m and Q.Rect(m)
  local n, w = Q.Me()
  if not (r and n) or r.dn == 0 or r.dw == 0 then return nil end
  return m, (w - r.w) / r.dw, (n - r.n) / r.dn
end
function Q.Yards(a, n, w) return math.sqrt((a.n - n) ^ 2 + (a.w - w) ^ 2) end
--- How far a place is from you; nil = another continent, or not known.
function Q.Far(p)
  local n, w, inst = Q.Me()
  if not n or p.inst ~= inst then return nil end
  return Q.Yards(p, n, w)
end
local function mapName(id) local C = rawget(_G, "C_Map") local i = ask(C and C.GetMapInfo, id) return type(i) == "table" and plain(i.name) or nil end
Q.MapName = mapName
--- Every zone and city: list of { id, name }, and by name. (Forever's own maps are 1411-1470: they win over an old one of that name.)
function Q.Zones()
  if Q.zones then return Q.zones, Q.zoneBy end
  local C = rawget(_G, "C_Map")
  local all = {}
  for _, top in ipairs({ 947, 946, 1414, 1415 }) do
    local l = ask(C and C.GetMapChildrenInfo, top, nil, true)
    for _, i in ipairs(type(l) == "table" and l or {}) do if type(i) == "table" then all[#all + 1] = i end end
  end
  local by = {}
  for _, i in ipairs(all) do
    if i.mapType == 3 and type(i.name) == "string" and type(i.mapID) == "number" then
      local was = by[i.name]
      local function good(id) return id >= 1411 and id <= 1470 end
      if not was or (good(i.mapID) and not good(was)) then by[i.name] = i.mapID end
    end
  end
  local out = {}
  for name, id in pairs(by) do out[#out + 1] = { id = id, name = name } end
  if #out == 0 then return out, by end                       -- (asked too early: again the next time)
  table.sort(out, function(a, b) return a.name < b.name end)
  Q.zones, Q.zoneBy = out, by
  return out, by
end
--- Questie's zone number -> the map it is on (nil = a dungeon, or a place with no map), and the zone's name.
function Q.AreaMap(area)
  Q.areas = Q.areas or {}
  local a = Q.areas[area]
  if not a then
    local C = rawget(_G, "C_Map")
    local name = ask(C and C.GetAreaInfo, area)
    local _, by = Q.Zones()
    a = { name = type(name) == "string" and name or nil }
    a.map = a.name and by[a.name] or nil
    if next(by) then Q.areas[area] = a end
  end
  return a.map, a.name
end
-- the other side's capitals: their mailboxes are not for you
Q.THEIRS = { Horde = { [1453] = true, [1455] = true, [1457] = true }, Alliance = { [1454] = true, [1456] = true, [1458] = true } }

---------------------------------------------------------------------------------------------------------------------------------
-- QUESTIE'S BOOK
---------------------------------------------------------------------------------------------------------------------------------
function Q.Lib()
  if Q.lib then return Q.lib end
  local get = rawget(_G, "GetLibQuestieDB")
  if type(get) ~= "function" then return nil end
  local ok, lib = pcall(get, Q.CONTRACT, "BiSTools", function() end)
  if ok and type(lib) == "table" and lib.Item and lib.Npc and lib.Object then Q.lib = lib end
  return Q.lib
end
function Q.Get(kind, id, field)
  local lib = Q.Lib()
  local t = lib and lib[TABLE[kind]]
  return t and ask(t.Get, id, field) or nil
end
local function mine(npc)
  local f = Q.Get(NPC, npc, "friendlyToFaction")
  local side = ask(rawget(_G, "UnitFactionGroup"), "player")
  local l = side == "Horde" and "H" or side == "Alliance" and "A" or nil
  return type(f) == "string" and l ~= nil and f:find(l, 1, true) ~= nil
end
Q.Mine = mine
--- A thing's spots in the world, and the names of places it is INSIDE (a dungeon: no map to steer on).
function Q.Spots(kind, id, out, inside)
  out, inside = out or {}, inside or {}
  local s = Q.Get(kind, id, "spawns")
  for area, list in pairs(type(s) == "table" and s or {}) do
    local map, name = Q.AreaMap(area)
    local r = map and Q.Rect(map)
    for _, p in ipairs(type(list) == "table" and list or {}) do
      local x, y = tonumber(p[1]), tonumber(p[2])
      if r and x and y and x >= 0 and y >= 0 then
        local q = Q.Spot(map, x / 100, y / 100)
        q.id = id
        out[#out + 1] = q
      elseif name and not map then inside[name] = true end
    end
  end
  return out, inside
end

-- THE NAMES, once
local FLAGS = { bank = 256, auction = 4096, repair = 16384, inn = 128, flight = 8, stable = 8192, vendor = 4, trainer = 16 }
local function has(flags, bitv) return math.floor(flags / bitv) % 2 == 1 end
local function anyFlag(f) for _, b in pairs(FLAGS) do if has(f, b) then return true end end return false end
local function clockMs() return ask(rawget(_G, "debugprofilestop")) or 0 end
--- Reads for one frame. Answers true when it is all read.
function Q.Read(ms)
  local lib = Q.Lib()
  if not lib then return true end
  local b = Q.book
  if not b then b = { nm = {}, kd = {}, id = {}, svc = {}, box = {}, kind = 1, at = 0, read = 0 } Q.book = b end
  if b.done then return true end
  local t0, budget = clockMs(), ms or Q.MS
  while b.kind <= 3 do
    b.ids = b.ids or ask(lib[TABLE[b.kind]].GetAllIds) or {}
    if not b.total then
      b.total = 0
      for k = 1, 3 do b.total = b.total + #(ask(lib[TABLE[k]].GetAllIds) or {}) end
    end
    while b.at < #b.ids do
      b.at, b.read = b.at + 1, b.read + 1
      local id = b.ids[b.at]
      local name = Q.Get(b.kind, id, "name")
      if type(name) == "string" and name ~= "" then
        local low = name:lower()
        if not (low:find("[ph]", 1, true) or low:find("deprecated", 1, true) or low:find("(old)", 1, true)) then
          local n = #b.nm + 1
          b.nm[n], b.kd[n], b.id[n] = low, b.kind, id
          if b.kind == NPC then
            local f, sub = Q.Get(NPC, id, "npcFlags"), Q.Get(NPC, id, "subName")
            f = tonumber(f) or 0
            if anyFlag(f) or (type(sub) == "string" and sub:find("Trainer", 1, true)) then
              b.svc[#b.svc + 1] = { id = id, f = f, sub = type(sub) == "string" and sub or nil, low = type(sub) == "string" and sub:lower() or nil }
            end
          elseif b.kind == OBJECT and low == "mailbox" then b.box[#b.box + 1] = id end
        end
      end
      if b.read % 25 == 0 and clockMs() - t0 >= budget then return false end
    end
    b.kind, b.at, b.ids = b.kind + 1, 0, nil
  end
  b.done = true
  return true
end
--- Start reading (nothing when it is read, or there is no Questie). `done` is called at the end.
function Q.Start(done, step)
  if Q.reading or (Q.book and Q.book.done) or not Q.Lib() then return false end
  Q.reading = Q.reader or CreateFrame("Frame")
  Q.reader = Q.reading
  local n = 0
  Q.reader:SetScript("OnUpdate", function(self)
    n = n + 1
    local over = Q.Read()
    if step and n % 15 == 0 and not over then step() end
    if over then self:SetScript("OnUpdate", nil) Q.reading = nil if done then done() end end
  end)
  return true
end
function Q.Ready() return Q.book and Q.book.done and true or false end
function Q.Share() local b = Q.book return b and b.total and b.total > 0 and b.read / b.total or 0 end

---------------------------------------------------------------------------------------------------------------------------------
-- WORDS
---------------------------------------------------------------------------------------------------------------------------------
local LEAD, TAIL = {}, {}
for w in ("i need want an a the to find me where is are nearest closest go take get some for my buy show can you we lets navigate"):gmatch("%S+") do LEAD[w] = true end
for w in ("please spots nearby now"):gmatch("%S+") do TAIL[w] = true end
--- "I need an onk" -> "onk"
function Q.Clean(words)
  local t = {}
  for w in tostring(words or ""):lower():gsub("[%.,!%?\"]", " "):gmatch("%S+") do t[#t + 1] = w end
  while #t > 1 and LEAD[t[1]] do table.remove(t, 1) end
  while #t > 1 and TAIL[t[#t]] do table.remove(t) end
  return table.concat(t, " "), t
end
--- A word's bones: how it sounds without its vowels ("onk" and "ankh" are both "_nk").
function Q.Bones(s)
  s = s:lower():gsub("[^a-z]", "")
  local first = s:sub(1, 1):find("[aeiou]") and "_" or ""
  s = s:gsub("ph", "f"):gsub("ck", "k"):gsub("qu", "k"):gsub("c", "k"):gsub("z", "s"):gsub("x", "ks")
  s = s:sub(1, 1):gsub("[aeiou]", "") .. s:sub(2):gsub("[aeiouyh]", "")
  s = s:gsub("(.)%1+", "%1")
  return first .. s
end
--- How many letters apart two words are (stops past `most`).
function Q.Edits(a, b, most)
  if math.abs(#a - #b) > most then return most + 1 end
  local p = {}
  for j = 0, #b do p[j] = j end
  for i = 1, #a do
    local q, low = { [0] = i }, i
    local ca = a:byte(i)
    for j = 1, #b do
      local v = math.min(p[j] + 1, q[j - 1] + 1, p[j - 1] + (ca == b:byte(j) and 0 or 1))
      q[j] = v
      if v < low then low = v end
    end
    if low > most then return most + 1 end
    p = q
  end
  return p[#b]
end
--- How well a name fits the words (nil = not at all).
function Q.Score(name, q, toks)
  if name == q then return 100 end
  local at = name:find(q, 1, true)
  if at == 1 then return 82 - math.min(20, (#name - #q) * 0.5) end
  if at and name:sub(at - 1, at - 1) == " " then return 64 - math.min(14, (#name - #q) * 0.4) end
  if at then return #q >= 5 and 46 or nil end               -- (in the middle of a word: "onk" is no monkey)
  if #toks > 1 then
    for _, t in ipairs(toks) do if not name:find(t, 1, true) then return nil end end
    return 42
  end
  return nil
end

-- the places everybody asks for: { words, what it says, which people (a flag), or things of a name }
Q.SERVICES = {
  { "bank banker", "Bank", flag = "bank" }, { "auction ah auctioneer", "Auction house", flag = "auction" },
  { "mailbox mail post", "Mailbox", box = true }, { "repair repairs repairer anvil", "Repair", flag = "repair" },
  { "inn innkeeper hearth", "Innkeeper", flag = "inn" }, { "flight fly taxi wind", "Flight master", flag = "flight" },
  { "stable stables", "Stable master", flag = "stable" }, { "reagent reagents", "Reagents", sub = "reagent" },
  { "trainer", "Your class trainer", class = true }, { "vendor vendors merchant shop", "Vendor", flag = "vendor" },
  { "dungeon dungeons entrance entrances instance raid raids", "Dungeon entrances", doors = true },   -- (NavDoors.lua)
  { "quest quests turn turnin hand handin writ writs", "Quests to hand in", quests = true },             -- (NavQuests.lua)
}
local function service(q, toks)
  for i, s in ipairs(Q.SERVICES) do
    for w in s[1]:gmatch("%S+") do
      if q == w or (toks[1] == w and (toks[2] == "vendor" or toks[2] == "house" or toks[2] == "master" or toks[2] == "keeper" or toks[2] == "supplier" or s.quests and (toks[2] == "in" or toks[2] == "turn" or toks[2] == "hand" or toks[2] == "to"))) then return i, 104 end
      if #q >= 3 and w:sub(1, #q) == q then return i, 70 end
      if #q >= 4 and #w >= 4 and Q.Edits(q, w, 1) <= 1 then return i, 71 end
    end
  end
end
--- Towns by their flight points: { { name, spot } }
function Q.Towns()
  if Q.towns then return Q.towns end
  local C = rawget(_G, "C_TaxiMap")
  local out, seen = {}, {}
  for _, z in ipairs((Q.Zones())) do
    local l = ask(C and C.GetTaxiNodesForMap, z.id)
    for _, t in ipairs(type(l) == "table" and l or {}) do
      local name = type(t) == "table" and plain(t.name)
      local x, y = xy(t.position)
      if type(name) == "string" and type(x) == "number" and type(y) == "number" and not seen[name] then
        seen[name] = true
        out[#out + 1] = { name = name:match("^([^,]+)") or name, zone = z.name, spot = Q.Spot(z.id, x, y) }
      end
    end
  end
  if #out > 0 then Q.towns = out end
  return out
end

--- THE SEARCH: hits, best first: { name, kind = "service" | "sub" | "zone" | "town" | ITEM..OBJECT, id, score }.
function Q.Search(words)
  local q, toks = Q.Clean(words)
  if q == "" then return {} end
  local hits, b = {}, Q.book
  local si, ss = service(q, toks)
  if si then hits[#hits + 1] = { name = Q.SERVICES[si][2], kind = "service", id = si, score = ss } end
  for _, z in ipairs((Q.Zones())) do
    local s = Q.Score(z.name:lower(), q, toks)
    if s and s > 46 then hits[#hits + 1] = { name = z.name, kind = "zone", id = z.id, score = s + 3 } end
  end
  if NS.NavDoors then NS.NavDoors.Hits(q, toks, hits) end
  for i, t in ipairs(Q.Towns()) do
    local s = Q.Score(t.name:lower(), q, toks)
    if s and s > 46 then hits[#hits + 1] = { name = t.name, kind = "town", id = i, score = s + 4 } end
  end
  if b then
    -- people by their trade ("skinning trainer", "fishing supplies")
    if #q >= 4 and #toks > 1 then
      local seen, stems = {}, {}
      for i, t in ipairs(toks) do stems[i] = #t > 6 and t:sub(1, 6) or t end
      for _, v in ipairs(b.svc) do
        if v.low and not seen[v.low] then
          local all = true
          for _, t in ipairs(stems) do if not v.low:find(t, 1, true) then all = false break end end
          if all then seen[v.low] = true hits[#hits + 1] = { name = v.sub, kind = "sub", id = v.low, score = v.low == q and 88 or 66 - #v.low * 0.2 } end
        end
      end
    end
    local best, nm = 0, b.nm
    for i = 1, #nm do
      local s = Q.Score(nm[i], q, toks)
      if s then
        s = s + (b.kd[i] == ITEM and 2 or b.kd[i] == OBJECT and 1 or 0)
        if s > best then best = s end
        hits[#hits + 1] = { low = nm[i], kind = b.kd[i], id = b.id[i], score = s }
      end
    end
    if best < 78 and not (ss and ss > 90) and #q >= 3 then
      -- no name starts with it: a word said or typed a little wrong ("onk" also starts a word of "seer onku")
      local bones, most = Q.Bones(q), #q >= 8 and 2 or #q >= 4 and 1 or 0
      local vowel = q:find("^[aeiou]") and true or false
      for i = 1, #nm do
        local n = nm[i]
        if #n >= #q - 2 and #n <= #q + 3 and (n:byte(1) == q:byte(1) or (vowel and n:find("^[aeiou]"))) then
          local s
          local d = Q.Edits(q, n, 3)
          if d <= most then s = 70 - d * 2 elseif Q.Bones(n) == bones then s = 68 - d end
          if s then hits[#hits + 1] = { low = n, kind = b.kd[i], id = b.id[i], score = s + (b.kd[i] == ITEM and 2 or 0), guess = true } end
        end
      end
    end
  end
  table.sort(hits, function(x, y)
    if x.score ~= y.score then return x.score > y.score end
    if #(x.low or x.name) ~= #(y.low or y.name) then return #(x.low or x.name) < #(y.low or y.name) end
    return tostring(x.kind) .. ":" .. tostring(x.id) < tostring(y.kind) .. ":" .. tostring(y.id)
  end)
  return hits
end

---------------------------------------------------------------------------------------------------------------------------------
-- A HIT AS A THING WITH PLACES
---------------------------------------------------------------------------------------------------------------------------------
-- OVER THE SEA (Arn, 23 Dec, Blood of Heroes typed in Orgrimmar: "it should navigate me to the nearest boat or zeppelin"). The docks are
-- LibBiSComm's (RIDE_STOPS, most measured by Arn); which side may use one is ours:
Q.SIDE = { orgtower = "Horde", uctower = "Horde", ggtower = "Horde", skywatch = "Horde", menethil_s = "Alliance", menethil_n = "Alliance", theramore = "Alliance",
  auberdine_s = "Alliance", auberdine_n = "Alliance", rutheran = "Alliance", stormwind = "Alliance" }
Q.RIDE = 2000                -- yards a ride is worth: some 5 minutes of waiting and flying
--- Every dock I can use to leave a continent: { stop, at (its place), to (where it lands) }.
function Q.Docks()
  local lib, out = rawget(_G, "LibBiSComm"), {}
  local side = ask(rawget(_G, "UnitFactionGroup"), "player")
  local db = NS.Nav and NS.Nav.DB() or {}
  for _, s in ipairs(type(lib) == "table" and lib.RIDE_STOPS or {}) do
    local o = lib.ridePartner and lib.ridePartner[s.id]
    local a, b = o and s.map > 0 and Q.Spot(s.map, s.x / 100, s.y / 100), o and o.map > 0 and Q.Spot(o.map, o.x / 100, o.y / 100)
    if a and b and a.inst ~= b.inst and (Q.SIDE[s.group] or side) == side and (Q.SIDE[o.group] or side) == side then
      local own = type(db.berths) == "table" and db.berths[s.id]      -- (where the ship lay when you stood on it: Nav.lua N.Berth)
      a = own and Q.Spot(own[1], own[2], own[3]) or a
      a.dock = s
      out[#out + 1] = { stop = s, at = a, to = b }
    end
  end
  return out
end
--- Where I can land, cheapest first found (Dijkstra over the docks): { to, cost in yards, first = the dock to leave from }. From somewhere else: n, w, inst.
function Q.Landings(n, w, inst)
  if not n then n, w, inst = Q.Me() end
  local out = {}
  local left = n and Q.Docks() or {}
  for _, k in ipairs(left) do if k.at.inst == inst then k.cost, k.first = Q.Yards(k.at, n, w) + Q.RIDE, k end end
  while true do
    local bi
    for i, k in ipairs(left) do if k.cost and (not bi or k.cost < left[bi].cost) then bi = i end end
    if not bi then break end
    local k = table.remove(left, bi)
    if k.to.inst ~= inst then
      out[#out + 1] = k
      for _, o in ipairs(left) do                            -- (from there to the next dock)
        if o.at.inst == k.to.inst then
          local c = k.cost + Q.Yards(o.at, k.to.n, k.to.w) + Q.RIDE
          if not o.cost or c < o.cost then o.cost, o.first = c, k.first end
        end
      end
    end
  end
  return out
end
--- A place over the sea: how far with the rides, and the dock to go to first (a spot; .dock = the stop). nil = no way known.
function Q.Over(p, lands)
  local best, first
  for _, k in ipairs(lands or Q.Landings()) do
    if k.to.inst == p.inst then
      local c = k.cost + Q.Yards(p, k.to.n, k.to.w)
      if not best or c < best then best, first = c, k.first end
    end
  end
  return best, first and first.at
end
--- Nearest first; over the sea after that, by the way with its rides; no way known last.
function Q.Sort(spots)
  local n, w, inst = Q.Me()
  local lands
  for _, p in ipairs(spots) do
    p.over, p.by = nil, nil
    if n and p.inst ~= inst then
      lands = lands or Q.Landings()
      local first
      p.over, first = Q.Over(p, lands)
      p.by = first and first.dock.kind
    end
  end
  for _, p in ipairs(spots) do p.d = n and p.inst == inst and Q.Yards(p, n, w) or nil end
  table.sort(spots, function(a, b)
    if (a.d ~= nil) ~= (b.d ~= nil) then return a.d ~= nil end
    if a.d and a.d ~= b.d then return a.d < b.d end
    if (a.over ~= nil) ~= (b.over ~= nil) then return a.over ~= nil end
    if a.over and a.over ~= b.over then return a.over < b.over end
    if a.m ~= b.m then return a.m < b.m end
    return a.x < b.x
  end)
  return spots
end
--- GatherMate2's spots of a node by its name, the ones Questie does not have.
function Q.Gather(names, spots)
  local LS = rawget(_G, "LibStub")
  local ace = LS and ask(LS.GetLibrary or function(_, n, q) return LS(n, q) end, LS, "AceAddon-3.0", true)
  local GM = type(ace) == "table" and ace.GetAddon and ask(ace.GetAddon, ace, "GatherMate2", true)
  if type(GM) ~= "table" or type(GM.nodeIDs) ~= "table" or not GM.GetNodesForZone then return 0 end
  local added, cell = 0, {}
  local function key(p, a, b) return p.m .. ":" .. (math.floor(p.n / Q.SAME) + a) .. ":" .. (math.floor(p.w / Q.SAME) + b) end
  for _, p in ipairs(spots) do cell[key(p, 0, 0)] = p end
  for kind, ids in pairs(GM.nodeIDs) do
    for name in pairs(names) do
      local want = type(ids) == "table" and ids[name]
      if want then
        for _, z in ipairs((Q.Zones())) do
          pcall(function()
            for coord, node in GM:GetNodesForZone(z.id, kind, true) do
              if node == want then
                local p = Q.Spot(z.id, GM:DecodeLoc(coord))
                local near
                for a = -1, 1 do for b = -1, 1 do
                  local o = p and cell[key(p, a, b)]
                  if o and Q.Yards(o, p.n, p.w) < Q.SAME then near = true end
                end end
                if p and not near then spots[#spots + 1] = p cell[key(p, 0, 0)] = p added = added + 1 end
              end
            end
          end)
        end
      end
    end
  end
  return added
end
local function person(id, sub)
  return { key = "n" .. id, title = Q.Get(NPC, id, "name") or "?", sub = sub or Q.Get(NPC, id, "subName"), npc = id, kind = mine(id) and "place" or "mob", spots = (Q.Spots(NPC, id)) }
end
Q.Person = person
function Q.Name(npc) return Q.Get(NPC, npc, "name") end
--- What a quest's page says (Questie's fourth table).
function Q.Quest(id, field) local lib = Q.Lib() local t = lib and lib.Quest return t and ask(t.Get, id, field) or nil end
--- Does this person stand on that map (for your side)?
function Q.On(npc, map)
  if not mine(npc) then return false end
  for _, p in ipairs((Q.Spots(NPC, npc))) do if p.m == map then return true end end
  return false
end
--- One list of people, nearest first (each with his own nearest spot).
local function people(ids)
  local out = {}
  for _, id in ipairs(ids) do
    local t = person(id)
    if #t.spots > 0 then Q.Sort(t.spots) t.d, t.over = t.spots[1].d, t.spots[1].over out[#out + 1] = t end
  end
  table.sort(out, function(a, b) if (a.d ~= nil) ~= (b.d ~= nil) then return a.d ~= nil end if a.d and a.d ~= b.d then return a.d < b.d end
    if not a.d and a.over ~= b.over then return (a.over or 1e9) < (b.over or 1e9) end return a.title < b.title end)
  return out
end
--- Who of your side sells it, nearest first (no names needed: Questie knows an item by its number).
Q.SELL = 60
function Q.Sellers(item)
  local ids = {}
  for _, v in ipairs(Q.Get(ITEM, item, "vendors") or {}) do if #ids < Q.SELL and mine(v) then ids[#ids + 1] = v end end
  return people(ids)
end
--- What a hit is, with its places: { key, title, kind = "node" | "mob" | "place" | "list", spots, ids (objects), item, sellers, mobs, inside }.
--- nil = no place known.
function Q.Thing(h)
  local t = { title = h.name, key = tostring(h.kind) .. tostring(h.id) }
  if h.kind == "door" then
    local _, by = NS.NavDoors.All()
    return by[h.id] and NS.NavDoors.Thing(by[h.id], h.q)
  elseif h.kind == "zone" then
    t.kind, t.spots = "place", { Q.Spot(h.id, 0.5, 0.5) }
    t.sub = "the middle of the zone"
  elseif h.kind == "town" then
    local x = Q.Towns()[h.id]
    t.kind, t.spots, t.sub = "place", { x and x.spot }, x and x.zone
  elseif h.kind == "service" or h.kind == "sub" then
    local s, ids = Q.SERVICES[h.id], {}
    if s and s.doors then return NS.NavDoors and NS.NavDoors.Around() end
    if s and s.quests then return NS.NavQuests and NS.NavQuests.Thing() end
    local b = Q.book
    if not b then return nil end
    if s and s.box then
      t.kind, t.spots, t.box = "place", {}, true
      local no = Q.THEIRS[ask(rawget(_G, "UnitFactionGroup"), "player") or ""] or {}
      for _, id in ipairs(b.box) do for _, p in ipairs((Q.Spots(OBJECT, id))) do if not no[p.m] then t.spots[#t.spots + 1] = p end end end
      Q.Sort(t.spots)
    else
      local class = s and s.class and ask(rawget(_G, "UnitClass"), "player")
      local want = class and (class:lower() .. " trainer") or s and s.sub or h.kind == "sub" and h.id
      for _, v in ipairs(b.svc) do
        local yes
        if s and s.flag then yes = has(v.f, FLAGS[s.flag])
        elseif h.kind == "sub" then yes = v.low == want
        else yes = v.low and want and v.low:find(want, 1, true) end
        if yes and mine(v.id) then ids[#ids + 1] = v.id end
      end
      t.kind, t.people = "list", people(ids)
      if #t.people == 0 then return nil end
      return t
    end
  elseif h.kind == ITEM then
    t.title, t.item, t.ids = Q.Get(ITEM, h.id, "name") or h.low, h.id, {}
    t.kind, t.spots = "node", {}
    local inside, names = {}, {}
    for _, o in ipairs(Q.Get(ITEM, h.id, "objectDrops") or {}) do
      Q.Spots(OBJECT, o, t.spots, inside)
      t.ids[o] = true
      local n = Q.Get(OBJECT, o, "name")
      if type(n) == "string" then names[n] = true end
    end
    Q.Gather(names, t.spots)
    local ids = {}
    for _, v in ipairs(Q.Get(ITEM, h.id, "vendors") or {}) do if mine(v) then ids[#ids + 1] = v end end
    t.sellers = people(ids)
    ids = {}
    for i, v in ipairs(Q.Get(ITEM, h.id, "npcDrops") or {}) do if i <= Q.MOBS_ASK then ids[#ids + 1] = v end end
    t.mobs = people(ids)
    for _, id in ipairs(ids) do Q.Spots(NPC, id, {}, inside) end
    t.inside = {}
    for n in pairs(inside) do t.inside[#t.inside + 1] = n end
    table.sort(t.inside)
    Q.Sort(t.spots)
    if #t.spots + #t.sellers + #t.mobs + #t.inside == 0 then return nil end
    return t
  elseif h.kind == NPC then
    t = person(h.id)
    Q.Sort(t.spots)
  elseif h.kind == OBJECT then
    t.title, t.kind, t.ids = Q.Get(OBJECT, h.id, "name") or h.low, "node", {}
    t.spots = {}
    local b, inside = Q.book, {}                             -- (every object of that name: an ore has several numbers)
    for i = 1, #b.nm do
      if b.kd[i] == OBJECT and b.nm[i] == h.low then t.ids[b.id[i]] = true Q.Spots(OBJECT, b.id[i], t.spots, inside) end
    end
    Q.Gather({ [t.title] = true }, t.spots)
    Q.Sort(t.spots)
  end
  if not t.spots or #t.spots == 0 then return nil end
  return t
end
--- The first `most` hits that have a place, each name once.
function Q.Things(words, most)
  local out, seen, asked = {}, {}, 0
  Q.none = nil                                              -- (the name that fits, when nobody knows where it is)
  for _, h in ipairs(Q.Search(words)) do
    local low = h.low or h.name:lower()
    if h.score and #out > 0 and out[1].score >= 95 and h.score < 60 then break end
    if not seen[low] and asked < 40 then
      asked = asked + 1
      local t = Q.Thing(h)
      if t then
        seen[low] = true
        t.score, t.guess = h.score, h.guess
        out[#out + 1] = t
        if #out >= (most or Q.SHOW) then break end
      elseif h.score >= 80 and type(h.kind) == "number" and not Q.none then Q.none = Q.Get(h.kind, h.id, "name") end
    end
  end
  return out
end

--- The nearest one of your side with this trade (a flag of FLAGS, or "box" = a mailbox) as a place, without a search through the names:
--- its spots are read once and kept. nil = nobody on this continent.
--- (Q.Trade = all of those spots, a person's with his number in .id.)
function Q.Trade(flag)
  local b = Q.book
  if not (b and b.done) then return nil end
  b.near = b.near or {}
  local l = b.near[flag]
  if not l then
    l = {}
    if flag == "box" then
      local no = Q.THEIRS[ask(rawget(_G, "UnitFactionGroup"), "player") or ""] or {}
      for _, id in ipairs(b.box) do for _, p in ipairs((Q.Spots(OBJECT, id))) do if not no[p.m] then l[#l + 1] = p end end end
    else
      for _, v in ipairs(b.svc) do if has(v.f, FLAGS[flag]) and mine(v.id) then Q.Spots(NPC, v.id, l) end end
    end
    b.near[flag] = l
  end
  return l
end
function Q.Near(flag)
  local l = Q.Trade(flag)
  local n, w, inst = Q.Me()
  local best, d
  for _, p in ipairs(n and l or {}) do
    if p.inst == inst then local y = Q.Yards(p, n, w) if not d or y < d then best, d = p, y end end
  end
  if not best then return nil end
  if flag == "box" then return { key = "service:box", title = "Mailbox", kind = "place", box = true, flag = "box", spots = { best }, d = d } end
  local t = person(best.id)
  t.spots, t.d, t.flag = { best }, d, flag
  return t
end
--- The one place to go for these words: a trade's nearest person, not the list of them (that is for the page to show).
function Q.First(words)
  local q, toks = Q.Clean(words)
  local i, score = service(q, toks)
  local s = score == 104 and Q.SERVICES[i]
  local near = s and (s.flag or s.box) and Q.Near(s.flag or "box")
  if near then return near end
  local t = Q.Things(words, 1)[1]
  return t and t.kind == "list" and t.people and t.people[1] or t
end

---------------------------------------------------------------------------------------------------------------------------------
-- LOOPS
---------------------------------------------------------------------------------------------------------------------------------
function Q.Length(list, open)
  local s = 0
  for i = 1, #list - (open and 1 or 0) do
    local a, b = list[i], list[i % #list + 1]
    s = s + Q.Yards(a, b.n, b.w)
  end
  return s
end
--- Uncross a loop: any stretch that is shorter walked the other way round is turned (a few rounds are enough).
function Q.Untangle(l)
  local n = #l
  if n < 4 then return l end
  for _ = 1, 8 do
    local better = false
    for i = 1, n - 2 do
      for j = i + 2, n - (i == 1 and 1 or 0) do
        local a, b, c, d = l[i], l[i + 1], l[j], l[j % n + 1]
        if Q.Yards(a, c.n, c.w) + Q.Yards(b, d.n, d.w) < Q.Yards(a, b.n, b.w) + Q.Yards(c, d.n, d.w) - 0.01 then
          local x, y = i + 1, j
          while x < y do l[x], l[y] = l[y], l[x] x, y = x + 1, y - 1 end
          better = true
        end
      end
    end
    if not better then break end
  end
  return l
end
--- From one spot always to the nearest not taken yet, `k` stops.
local function chain(spots, from, k)
  local out, used, at = { spots[from] }, { [from] = true }, spots[from]
  while #out < k do
    local bi, bd
    for i, p in ipairs(spots) do
      if not used[i] then local d = Q.Yards(p, at.n, at.w) if not bd or d < bd then bi, bd = i, d end end
    end
    if not bi then break end
    used[bi] = true
    at = spots[bi]
    out[#out + 1] = at
  end
  return out
end
--- The tightest round trip of `k` spots on one map (all of them when `k` is nil).
function Q.Loop(spots, k)
  k = math.min(k or #spots, #spots)
  if k < 3 then return nil end
  local best, bl
  for i = 1, k == #spots and 1 or #spots do
    local c = chain(spots, i, k)
    local len = Q.Length(c)
    if not bl or len < bl then best, bl = c, len end
  end
  Q.Untangle(best)
  return best, Q.Length(best)
end
--- Spots by zone, the most first: { { map, name, spots, d (the nearest) } }
function Q.ByZone(spots)
  local by, out = {}, {}
  for _, p in ipairs(spots) do
    local z = by[p.m]
    if not z then z = { map = p.m, name = mapName(p.m) or "?", spots = {} } by[p.m] = z out[#out + 1] = z end
    z.spots[#z.spots + 1] = p
    if p.d and (not z.d or p.d < z.d) then z.d = p.d end
  end
  table.sort(out, function(a, b) if #a.spots ~= #b.spots then return #a.spots > #b.spots end return a.name < b.name end)
  return out
end
