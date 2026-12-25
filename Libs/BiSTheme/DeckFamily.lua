--[[ BiSTheme / DeckFamily.lua - APPS FOLDED INTO ONE WORD (24 Dec 2026).
  Arn: "There is a lot of redundancy , we must consolidate, Steve Jobs would not stand for this" - "yes fam to 15".
  A FAMILY is one word on the home page for a few apps: Maps = Nav, Rides, Farm, Map. It opens on the part you used last; inside, the
  title row holds the parts' names (the one you are in is big), a click goes to another. No bar at the foot: a line is precious.
    D.Family{ owner =, key =, name = "Maps" (or fn), order =, about =, of = { "<def id>" or { "<def id>", "Word" }, ... } }
  - a part stays an app of its own: its id, switch, settings, card, window, saved things. Only home and the title row know the family.
  - a part that is off, hidden by hand or not there is not in the title row; none left = no word on home. One left = its own title.
  - the search line still finds each part by its own name; the Apps page lists the parts (they have the switches), never the family.
  - a part of yours that was pinned when it was folded: the family is pinned (once; after that the pin is yours).
  - another addon's app joins with `within = "Maps"` (DeckAPI.lua): it stands after ours, when the player pressed ADD.
  After Deck.lua in the TOC. ]]
BiSTheme = BiSTheme or {}
local T = BiSTheme
local D = T.Deck
if not D or not T.DECK_READY then return end
local MINOR = 2
if (T.DECKFAMILY_MINOR or 0) >= MINOR then return end
T.DECKFAMILY_MINOR = MINOR

local function low(s) return tostring(s or ""):lower() end

function D.Family(o)
  if type(o) ~= "table" or type(o.of) ~= "table" then return nil, "of" end
  local def = { owner = o.owner, key = o.key, order = o.order, about = o.about, family = o.of }
  def.name = type(o.name) == "function" and D.Call(def, "name", o.name) or o.name
  if type(def.name) ~= "string" then return nil, "name" end
  def.state = function() return #D.FamilyParts(def) > 0 and "on" or "off" end
  -- (its number: what its parts have to say, together)
  def.badge = function()
    local n = 0
    for _, p in ipairs(D.FamilyParts(def)) do
      local v = p.def.badge and D.Call(p.def, "badge", p.def.badge)
      if type(v) == "number" then n = n + v end
    end
    return n > 0 and n or nil
  end
  return D.Register(def)
end

--- Which family an app is in: def, or nil. (Worked out once; D.Register forgets it.)
function D.FamilyOf(id)
  if not D.familyMap then
    local map, by = {}, {}
    for _, d in pairs(D.defs) do
      if d.family then
        by[low(d.name)] = d
        for _, x in ipairs(d.family) do map[type(x) == "table" and x[1] or x] = d end
      end
    end
    for pid, d in pairs(D.defs) do if d.within and not d.family and not map[pid] then map[pid] = by[low(d.within)] end end
    D.familyMap = map
  end
  return D.familyMap[id]
end

--- The parts that are there now, in their order: { { def =, word = }, ... }
function D.FamilyParts(fam)
  local out = {}
  local function add(id, word)
    local d = D.defs[id]
    if d and not d.hidden and not d.parked and (d.page or d.open) and D.Shown(d, D.State(d)) then out[#out + 1] = { def = d, word = word or d.name or d.key } end
  end
  for _, x in ipairs(fam.family) do if type(x) == "table" then add(x[1], x[2]) else add(x) end end
  local guests = {}
  for id, d in pairs(D.defs) do if d.within and D.FamilyOf(id) == fam then guests[#guests + 1] = id end end
  table.sort(guests)
  for _, id in ipairs(guests) do local own = false for _, p in ipairs(out) do own = own or p.def.id == id end if not own then add(id) end end
  return out
end

--- The part a family opens on: the last one you used, while it is there; else its first.
function D.FamilyAt(fam)
  local st, parts = D.Store(), D.FamilyParts(fam)
  local at = type(st.familyAt) == "table" and st.familyAt[fam.id]
  -- (one that is out on the screen is not in the phone: the word would open nothing you can see. Arn, 24 Dec: "maps dont open anyhting"
  -- - Rides, his last one, was out)
  local first, there
  for _, p in ipairs(parts) do
    local id = p.def.id
    if not (D.IsOut and D.IsOut(id)) then
      if id == at then return at end
      first = first or id
    end
    there = there or id == at and at
  end
  return first or there or parts[1] and parts[1].def.id or nil
end
--- An app was opened: its family remembers it.
function D.FamilyKeep(id)
  local fam = D.FamilyOf(id)
  if not fam then return end
  local st = D.Store()
  st.familyAt = type(st.familyAt) == "table" and st.familyAt or {}
  st.familyAt[fam.id] = id
end
--- Has it a part called just like it (PvP in PvP)? Then the search line shows that one only.
function D.FamilySame(fam)
  for _, p in ipairs(D.FamilyParts(fam)) do if low(p.def.name) == low(fam.name) then return true end end
  return false
end
--- Another part, from the title row: like a tab, so "<" still goes where you came from.
function D.FamilyGo(id)
  local trail = D.trail
  D.trail = {}
  local ok = D.Open(id)
  D.trail = trail
  return ok
end

--- What was pinned before it was folded pins its family, once.
function D.FamilyPins()
  local st, top = D.Store(), D.TopList()
  st.familyPin = type(st.familyPin) == "table" and st.familyPin or {}
  for id, d in pairs(D.defs) do
    if d.family and not st.familyPin[id] then
      local parts = D.FamilyParts(d)
      if #parts > 0 then
        st.familyPin[id] = true
        for _, p in ipairs(parts) do if top[p.def.id] then top[id] = true end end
      end
    end
  end
end

--- The title row of a part (D.Model): the words, and what its own title and kicker still have to say, under them.
function D.FamilyModel(m, def)
  if m.face or D.surf ~= D.mainSurf then return end
  local fam = D.FamilyOf(def.id)
  local parts = fam and D.FamilyParts(fam) or {}
  if #parts < 2 then return end
  local at
  for i, p in ipairs(parts) do if p.def.id == def.id then at = i end end
  if not at then return end
  m.parts, m.partAt = parts, at
  local word, title, kick = low(parts[at].word), low(m.title), low(m.kicker)
  -- (a title of its own - the dungeon you are in, a creature - goes under the words; one that only says the name again does not)
  local function same(s) return s == low(fam.name) or s == low(def.name) or s:sub(1, #word) == word or word:sub(1, #s) == s end
  if not same((title:gsub("^bis>", ""))) then m.kicker = m.title
  elseif not kick:find(" ", 1, true) and same(kick) then m.kicker = "" end                -- ("NAVIGATION" under Nav)
  m.title = parts[at].word
end
