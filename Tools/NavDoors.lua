-- BiSTools / Tools / NavDoors.lua - THE WAY TO A DUNGEON (NS.NavDoors, 23 Dec 2026; Arn: "can we add dungeon entrance to the nav?").
--
-- NOTHING IS SHIPPED: where a door is comes, while the game runs, from addons you have:
--   Dungeon Journal (ForeverDungeonJournal, /dj): every dungeon's door and how to get in ("Take the elevator down"), wing by wing.
--   QuestieDB (Support "ZoneDB"): the classic raids, and the second way into some dungeons. ONLY places JobsWords.lua names: its list is
--     every expansion's, and its Hyjal Summit is the Burning Crusade one in Tanaris (Dr.NOT).
--   your own feet: a door no addon knows (Barrow Deeps, Hyjal Summit) is kept once two of your visits agree (Dr.Saw).
-- THE NAMES people type ("brd", "sm lib", "strat ud") are JobsWords.lua's: one list for the phone that rings and for Nav.
-- LEAN: the list is made at the first search and kept; the learning is three events, no ticker.
local _, NS = ...
local Q = NS.NavFind
local Dr = {}
NS.NavDoors = Dr
local ask = Q.ask

Dr.SAME = 250                -- yards: Questie's spot this close to the journal's is the same door
Dr.AGREE = 100               -- yards: two visits this close saw the same door
Dr.FRESH = 120               -- s: how old the last step outside may be
Dr.SEEN = 6                  -- visits kept of a door not sure yet
Dr.HERE = 15                 -- yards: at a door (the addons' pins are not to the yard)
Dr.NOT = { ["hyjal summit"] = true }
-- another addon's name -> ours
Dr.ALSO = { ["temple of atal'hakkar"] = { "sunken temple" }, ["blackrock spire"] = { "lower blackrock spire", "upper blackrock spire" },
  ["temple of ahn'qiraj"] = { "ahn'qiraj temple" }, ["stockade"] = { "stormwind stockade" } }
local WING = { gy = "graveyard", ud = "undead", dead = "undead", live = "living" }

local function low(s) return (tostring(s):lower():gsub("^the%s+", "")) end
Dr.Low = low

--- Every dungeon and raid: { name, low, words, min, max, near, raid, doors = { { p = spot, wings = { }, note } }, more = { spot } }.
function Dr.All()
  if Dr.list then return Dr.list, Dr.by end
  local list, by = {}, {}
  local function add(name, from)
    local r = { name = name, low = low(name), words = from and from.words or {}, min = from and from.min, max = from and from.max, near = from and from.near,
      raid = from and from.kind == "raid", doors = {}, more = {} }
    list[#list + 1] = r
    by[r.low] = by[r.low] or r
    return r
  end
  for _, p in ipairs(NS.JobsWords and NS.JobsWords.places or {}) do if p.kind == "dungeon" or p.kind == "raid" then add(p.name, p) end end
  local function ours(name)
    local k = low(name)
    if by[k] then return { by[k] } end
    local out = {}
    for _, o in ipairs(Dr.ALSO[k] or {}) do out[#out + 1] = by[o] end
    return out
  end
  -- the journal
  local ns = rawget(_G, "ForeverDungeonJournal_NS")
  local db = type(ns) == "table" and type(ns.DB) == "table" and ns.DB or {}
  local names = {}
  for name in pairs(db) do if type(name) == "string" then names[#names + 1] = name end end
  table.sort(names)
  for _, name in ipairs(names) do
    local e = type(db[name]) == "table" and db[name].entrance
    local p = type(e) == "table" and tonumber(e.x) and tonumber(e.y) and Q.Spot(e.mapID, e.x, e.y)
    if p then
      local r, wing = ours(name)[1], nil
      if not r then
        local base, w = name:match("^(.-):%s+(.+)$")
        r = base and ours(base)[1]
        wing = r and w or nil
      end
      r = r or add(name)                                    -- (a dungeon we have no words for yet: found by its name)
      p.note = type(e.detail) == "string" and e.detail ~= "" and e.detail or nil
      local same
      for _, d in ipairs(r.doors) do if d.p.m == p.m and d.p.x == p.x and d.p.y == p.y then same = d end end
      if not same then same = { p = p, wings = {} } r.doors[#r.doors + 1] = same end
      if wing then same.wings[#same.wings + 1] = wing end
    end
  end
  -- Questie: the places we name, nothing else
  local lib = Q.Lib()
  local z = lib and type(lib.Support) == "table" and ask(lib.Support.Get, "ZoneDB")
  local dun = type(z) == "table" and type(z.private) == "table" and z.private.dungeons
  local ids = {}
  for id in pairs(type(dun) == "table" and dun or {}) do ids[#ids + 1] = id end
  table.sort(ids, function(a, b) return tostring(a) < tostring(b) end)
  for _, id in ipairs(ids) do
    local d = dun[id]
    if type(d) == "table" and type(d[1]) == "string" and not Dr.NOT[low(d[1])] then
      for _, r in ipairs(ours(d[1])) do
        for _, s in ipairs(type(d[4]) == "table" and d[4] or {}) do
          local map = Q.AreaMap(s[1])
          local p = map and tonumber(s[2]) and tonumber(s[3]) and Q.Spot(map, s[2] / 100, s[3] / 100)
          local function twin(o) if p and o.inst == p.inst and Q.Yards(o, p.n, p.w) < Dr.SAME then p = nil end end
          for _, o in ipairs(r.doors) do
            twin(o.p)
            if #o.wings > 0 then p = nil end                 -- (told wing by wing: Questie's are the portals INSIDE Dire Maul's ruins)
          end
          for _, o in ipairs(r.more) do twin(o) end
          if p then r.more[#r.more + 1] = p end
        end
      end
    end
  end
  -- your own feet
  for k, o in pairs(NS.Nav and NS.Nav.DB().doors or {}) do
    local r = type(o) == "table" and o.sure and (by[k] or add(o.name))
    if r and #r.doors + #r.more == 0 then r.doors[1] = { p = Q.Spot(o.m, o.x, o.y), wings = {} } end
  end
  if #(Q.Zones()) > 0 then Dr.list, Dr.by = list, by end                       -- (asked before the game has its maps: again the next time)
  return list, by
end
function Dr.Known(r) return #r.doors + #r.more > 0 end

--- "Dungeon, level 52 to 60"
function Dr.Sub(r)
  local what = r.raid and "Raid" or "Dungeon"
  if r.min and r.max and r.min ~= r.max then return ("%s, level %d to %d"):format(what, r.min, r.max) end
  if r.min or r.near then return ("%s, level %s%d"):format(what, r.near and "about " or "", r.min or r.near) end
  return what
end
--- Does it fit your level? (nil = we do not know its level)
function Dr.Fits(r)
  local l = ask(rawget(_G, "UnitLevel"), "player")
  if type(l) ~= "number" then return nil end
  if r.near then return math.abs(l - r.near) <= 4 end
  if not r.min then return nil end
  return l >= r.min - 2 and l <= r.max + 2
end

local function place(r, d, title)
  local t = { key = "door:" .. r.low .. (d and d.wings[1] and ":" .. low(d.wings[1]) or ""), title = title or r.name, kind = "place", door = true, sub = Dr.Sub(r), spots = {} }
  if d then t.spots[1] = d.p end
  return t
end
local function wings(r, d) return #d.wings > 0 and r.name .. ": " .. table.concat(d.wings, ", ") or r.name end
--- A dungeon as Nav's thing; `q` = the words typed: they may name one wing.
function Dr.Thing(r, q)
  if not Dr.Known(r) then return { key = "door:" .. r.low, title = r.name, kind = "place", door = true, sub = Dr.Sub(r), spots = {}, nodoor = true } end
  local doors = r.doors
  if #doors > 1 then
    local one, n = nil, 0
    for _, d in ipairs(doors) do
      local hit
      for w in tostring(q or ""):gmatch("%S+") do
        w = WING[w] or w
        for _, x in ipairs(d.wings) do if #w >= 3 and low(x):sub(1, #w) == w then hit = true end end
      end
      if hit then one, n = d, n + 1 end
    end
    if n == 1 then return place(r, one, wings(r, one)) end
    local t = { key = "door:" .. r.low, title = r.name, kind = "list", door = true, sub = Dr.Sub(r), people = {} }
    for _, d in ipairs(doors) do t.people[#t.people + 1] = place(r, d, wings(r, d)) end
    return Dr.Near(t)
  end
  local t = place(r, doors[1])
  for _, p in ipairs(r.more) do t.spots[#t.spots + 1] = p end                  -- (another way in: the nearer one first)
  Q.Sort(t.spots)
  return t
end
--- A list of doors, nearest first.
function Dr.Near(t)
  for _, p in ipairs(t.people) do Q.Sort(p.spots) end
  table.sort(t.people, function(a, b)
    local x, y = a.spots[1], b.spots[1]
    local dx, dy = x.d or 1e8 + (x.over or 1e8), y.d or 1e8 + (y.over or 1e8)
    if dx ~= dy then return dx < dy end
    return a.title < b.title
  end)
  return t
end
--- The doors for your level, nearest first ("dungeon"); nil = none known.
function Dr.Around()
  local t = { key = "doors", title = "For your level", kind = "list", people = {} }
  for _, r in ipairs((Dr.All())) do
    if Dr.Known(r) and Dr.Fits(r) then
      if #r.doors > 1 then for _, d in ipairs(r.doors) do t.people[#t.people + 1] = place(r, d, wings(r, d)) end
      else t.people[#t.people + 1] = Dr.Thing(r) end
    end
  end
  return #t.people > 0 and Dr.Near(t) or nil
end

--- What the words typed fit: hits for Q.Search.
function Dr.Hits(q, toks, hits)
  for _, r in ipairs((Dr.All())) do
    local s, guess
    for _, w in ipairs(r.words) do if w == q then s = 106 end end
    if not s then
      local a = Q.Score(r.low, low(q), toks)
      s = a and a > 46 and a + 5 or nil
      for _, d in ipairs(r.doors) do
        for _, w in ipairs(d.wings) do
          local b = Q.Score(r.low .. " " .. low(w), low(q), toks)
          if b and b > 41 and b + 5 > (s or 0) then s = b + 5 end
        end
      end
      if not s and #q >= 6 and Q.Edits(low(q), r.low, 2) <= (#q >= 8 and 2 or 1) then s, guess = 75, true end
    end
    if s then hits[#hits + 1] = { name = r.name, kind = "door", id = r.low, q = q, score = s + (Dr.Fits(r) and 1 or 0), guess = guess } end
  end
end
--- A dungeon by its name (nil = no door known).
function Dr.Of(name)
  local _, by = Dr.All()
  local r = by[low(name)]
  return r and Dr.Known(r) and Dr.Thing(r) or nil
end

--------------------------------------------------------------------
-- YOUR OWN FEET: a door no addon knows
--------------------------------------------------------------------
-- The last step outside before a dungeon, and the first one after it. One alone may lie (summoned in, hearthed out): two that agree,
-- at least one of them on the way IN, are the door. Never as a ghost (the graveyard is no door).
local function dead() return ask(rawget(_G, "UnitIsDeadOrGhost"), "player") and true or false end
local function here()
  local n, w, inst = Q.Me()
  local C = rawget(_G, "C_Map")
  local m = n and ask(C and C.GetBestMapForUnit, "player")
  local r = m and Q.Rect(m)
  if not r or r.inst ~= inst or r.dn == 0 or r.dw == 0 then return nil end
  return { m = m, x = (w - r.w) / r.dw, y = (n - r.n) / r.dn, n = n, w = w, inst = inst }
end
local function inside()
  local yes, kind = ask(rawget(_G, "IsInInstance"))
  if not yes or not (kind == "party" or kind == "raid") then return nil, yes end
  local name = ask(rawget(_G, "GetInstanceInfo"))
  return type(name) == "string" and name ~= "" and name or nil, yes
end
--- One visit saw the door of `name` at `p`; how = "in" / "out".
function Dr.Saw(name, p, how)
  local _, by = Dr.All()
  local k = low(name)
  local r = by[k]
  if not p or r and Dr.Known(r) then return false end
  for _, o in ipairs(Dr.ALSO[k] or {}) do if by[o] and Dr.Known(by[o]) then return false end end
  local db = NS.Nav.DB()
  db.doors = db.doors or {}
  local d = db.doors[k] or { name = name, seen = {} }
  db.doors[k] = d
  for _, o in ipairs(d.seen) do
    if (how == "in" or o.how == "in") and o.inst == p.inst and Q.Yards(o, p.n, p.w) <= Dr.AGREE then
      local a = how == "in" and p or o                      -- (the step before the portal is nearer than the one after it)
      d.m, d.x, d.y, d.sure, d.seen = a.m, a.x, a.y, true, nil
      Dr.list = nil
      if NS.Nav then NS.Nav.found = nil end
      return true
    end
  end
  p.how = how
  table.insert(d.seen, p)
  while #d.seen > Dr.SEEN do table.remove(d.seen, 1) end
  return false
end
local function now() return GetTime and GetTime() or 0 end
function Dr.OnEvent(_, ev, login, reload)
  if ev ~= "PLAYER_ENTERING_WORLD" then                      -- (leaving: where you stand, while the game still says it)
    local _, any = inside()
    local p = not any and not dead() and here()
    if p then Dr.last = { p = p, at = now() } end
    return
  end
  local name, any = inside()
  if name then
    local l = Dr.last
    if l and not (login or reload) and now() - l.at < Dr.FRESH then Dr.Saw(name, l.p, "in") end
    Dr.was, Dr.last = name, nil
    return
  end
  local was = Dr.was
  Dr.was, Dr.last = nil, nil
  if was and not any and not (login or reload) and not dead() then Dr.Saw(was, here(), "out") end
end
Dr.EVENTS = { "PLAYER_LEAVING_WORLD", "LOADING_SCREEN_ENABLED", "PLAYER_ENTERING_WORLD" }
function Dr.Listen(on)
  if not Dr.ev then
    Dr.ev = CreateFrame("Frame")
    Dr.ev:SetScript("OnEvent", Dr.OnEvent)
  end
  for _, e in ipairs(Dr.EVENTS) do pcall(on and Dr.ev.RegisterEvent or Dr.ev.UnregisterEvent, Dr.ev, e) end
  if on then Dr.was = inside() end
end
