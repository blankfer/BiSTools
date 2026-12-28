-- BiSTools / Tools / Consumes.lua - the `consumes` tool (NS.Consumes, 15 Dec 2026): YOUR RAID CONSUMABLES, ON YOU OR NOT.
--
-- Arn, 15 Dec, the guild bot's /consume list in front of him: "i want a bis tools app, show all these consumes it selects it based
-- on you class and spec, in the app if i have the consume green check mark highlight red x missing orange less than 2 min left".
-- His pick A of https://claude.ai/artifact/EHHVxGR7ymqSM64uLsfWsB: one list in the phone (Tools/Apps/Consumes.lua).
--
-- THE LIST: ConsumesData.lua, the bot's own lists. Your class from UnitClass; your spec = the talent tab you spent the most
-- points in (C.TalentSpec), unless you picked one (db.spec[your GUID] - an alt, a second role, the feral bear).
-- EACH ROW (C.State): a buff = the item's own spell on you (C_Item.GetItemSpell -> GetPlayerAuraBySpellID; by the item's name
-- when its spell is not known yet), food = any Well Fed, a weapon = the main / off hand's temporary enchant, the rest = in your bags.
--   on   green tick: on you (or carried, for the bag rows)        low   orange: under C.LOW seconds left
--   off  red cross: not on you / none in your bags               ?     the game will not say (a fight) - the last look, dimmed
-- LEAN: nothing runs by itself - no event, no ticker. The phone asks at most once a second while the page or a card shows; one
-- look is kept for the same second (C.Look). In a fight your own buffs are hidden: the last plain look is shown, dimmed.
local _, NS = ...
local R, CD = NS.Registry, NS.ConsumesData
local C = {}
NS.Consumes = C

C.LOW = 120                                   -- seconds left that count as "low" (Arn: "orange less than 2 min left")
C.LEVEL = 60                                  -- the card comes at the top level only, in a raid
C.WELL_FED = "Well Fed"
C.EAT = 10                                    -- seconds of eating before Well Fed comes (the USE chip counts them)
C.ICON = { on = "Interface\\RaidFrame\\ReadyCheck-Ready", off = "Interface\\RaidFrame\\ReadyCheck-NotReady",
  low = "Interface\\RaidFrame\\ReadyCheck-Waiting" }     -- the game's own ready-check marks
C.INK = { on = "good", low = "gold", off = "red", ["?"] = "dim" }

local function plain(v)
  if issecretvalue and issecretvalue(v) then return nil end
  return v
end
local function ask(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a, b, c, d, e, f = pcall(fn, ...)
  if not ok then return nil end
  return a, b, c, d, e, f
end
local function now() return (GetTime and GetTime()) or 0 end
function C.Fighting() return InCombatLockdown and InCombatLockdown() and true or false end

--------------------------------------------------------------------
-- who you are
--------------------------------------------------------------------
function C.ClassToken()
  local _, tok = ask(UnitClass, "player")
  tok = plain(tok)
  return type(tok) == "string" and CD.CLASS[tok] and tok or nil
end

--- WHAT FOREVER SAYS (28 Dec 2026): the points in the three groups of your class tree, left to right, read as the game's own talent
--- window reads them (BiS Healing's Spec.lua, seen working). GetTalentInfo answers nothing there: every new player got the class's
--- first list, and Jobs offered every healer as damage. nil = the game does not say.
function C.Points()
  local S, T = C_SpecializationInfo, C_Traits
  if not (S and T) then return nil end
  local group = plain(ask(S.GetActiveSpecGroup))
  local config = group and plain(ask(S.GetCombatConfigIDForSpecGroup, group))
  local info = config and ask(T.GetConfigInfo, config)
  local tree = type(info) == "table" and type(info.treeIDs) == "table" and plain(info.treeIDs[1])
  local shown = tree and ask(T.GetGroupDisplayInfoByTreeID, tree)
  if type(shown) ~= "table" or #shown == 0 then return nil end
  local rows, ids, by = {}, {}, {}
  for _, d in ipairs(shown) do
    local id = plain(d.groupID)
    if id then rows[#rows + 1] = { id = id, at = plain(d.orderIndex) or 0 } end
  end
  table.sort(rows, function(a, b) if a.at ~= b.at then return a.at < b.at end return a.id < b.id end)
  local out = {}
  for i, r in ipairs(rows) do ids[i], by[r.id], out[i] = r.id, i, 0 end
  local spent = ask(T.GetGroupCurrencyInfo, config, ids)
  if type(spent) ~= "table" then return nil end
  for _, g in ipairs(spent) do
    local i, c = by[plain(g.traitNodeGroupID) or 0], type(g.currencyInfos) == "table" and g.currencyInfos[1]
    local n = type(c) == "table" and plain(c.spent)
    if i and type(n) == "number" then out[i] = n end
  end
  return out
end
C.POINTS_FOR = 2                                    -- seconds one look at the talents is good for

--- The spec your talents say: the tab with the most points (a tie or none = nil).
function C.TalentSpec(tok)
  local specs = CD.SPECS[tok or ""]
  if not specs then return nil end
  local best, bestN, tie = nil, 0, false
  local k = C.points
  if not (k and now() - k.at < C.POINTS_FOR and now() >= k.at) then k = { at = now(), p = C.Points() } C.points = k end
  if k.p then
    for t = 1, #specs do
      local n = k.p[t] or 0
      if n > bestN then best, bestN, tie = t, n, false elseif n == bestN and n > 0 then tie = true end
    end
    return best and not tie and specs[best] or nil
  end
  -- the older clients' way: GetTalentInfo's 5th answer is the rank
  for t = 1, math.min(#specs, plain(ask(GetNumTalentTabs)) or 0) do
    local n = 0
    for i = 1, plain(ask(GetNumTalents, t)) or 0 do
      local a, _, _, _, rank = ask(GetTalentInfo, t, i)
      if type(a) == "table" then rank = a.rank end
      rank = plain(rank)
      if type(rank) == "number" then n = n + rank end
    end
    if n > bestN then best, bestN, tie = t, n, false elseif n == bestN and n > 0 then tie = true end
  end
  if not best or tie then return nil end
  return specs[best]
end

local function me()
  local g = plain(ask(UnitGUID, "player"))
  return type(g) == "string" and g or "player"
end
--- Your spec: the one you picked, else your talents', else the class's first. nil for a class with one list.
function C.Spec(db)
  local tok = C.ClassToken()
  local picks = CD.PICKS[tok or ""]
  if not picks then return nil end
  local mine = db and type(db.spec) == "table" and db.spec[me()]
  for _, p in ipairs(picks) do if p == mine then return p, "picked" end end
  local t = C.TalentSpec(tok)
  if t then return t, "talents" end
  return picks[1], "guess"
end
--- Pick a spec (nil = back to your talents). Answers the spec now.
function C.SetSpec(db, spec)
  db.spec = type(db.spec) == "table" and db.spec or {}
  db.spec[me()] = spec
  C.kept = nil
  return C.Spec(db)
end
--- The next of your class's specs (the phone's SPEC key).
function C.NextSpec(db)
  local picks = CD.PICKS[C.ClassToken() or ""]
  if not picks then return nil end
  local cur, at = C.Spec(db), 0
  for i, p in ipairs(picks) do if p == cur then at = i end end
  return C.SetSpec(db, picks[at % #picks + 1])
end

--- "Shaman · Resto" words, and the list's key.
function C.Title(db)
  local tok = C.ClassToken()
  if not tok then return nil end
  local spec = C.Spec(db)
  return CD.CLASS[tok] .. (spec and (" - " .. spec) or ""), CD.CLASS[tok] .. (spec and ("|" .. spec) or "")
end
function C.List(db)
  local _, key = C.Title(db)
  return key and CD.LISTS[key] or nil
end

--------------------------------------------------------------------
-- what the game says about one item
--------------------------------------------------------------------
function C.Item(k) local e = CD.I[k] return e and e[1], e and e[2] end

--- How many you carry: by id, else by name (an id that is not this client's).
function C.Count(k)
  local id, name = C.Item(k)
  local f = (C_Item and C_Item.GetItemCount) or GetItemCount
  local n = plain(ask(f, id))
  if (type(n) ~= "number" or n == 0) and name then
    local m = plain(ask(f, name))
    if type(m) == "number" and m > 0 then n = m end
  end
  return type(n) == "number" and n or 0
end

C.spells = {}
--- The item's use spell id (kept once known); asks the client to load the item when it does not know it yet.
function C.Spell(k)
  if C.spells[k] then return C.spells[k] end
  local id = C.Item(k)
  local _, sid = ask((C_Item and C_Item.GetItemSpell) or GetItemSpell, id)
  sid = plain(sid)
  if type(sid) == "number" then C.spells[k] = sid return sid end
  if id and C_Item and C_Item.RequestLoadItemDataByID then ask(C_Item.RequestLoadItemDataByID, id) end
  return nil
end

--- An aura answer -> "missing", { left = s }, or nil (the client will not say).
local function aura(a)
  if a == nil then return "missing" end
  if type(a) ~= "table" or plain(a) == nil then return nil end
  local exp = plain(a.expirationTime)
  if type(exp) ~= "number" then return nil end
  return { left = exp > 0 and (exp - now()) or math.huge }
end
-- In a fight your own buffs are hidden, and the client may answer "none" rather than a secret (the windfury lamp, 18 Nov:
-- "reads by name/id out of a fight and NOT in one") - so a fight is "cannot say", never "missing".
function C.Buff(k)
  if C.Fighting() then return nil end
  local sid = C.Spell(k)
  if sid and C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID then
    local ok, a = pcall(C_UnitAuras.GetPlayerAuraBySpellID, sid)
    if ok then return aura(a) end
    return nil
  end
  local _, name = C.Item(k)                      -- its spell not known yet: an aura called like the item
  if name and C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName then
    local ok, a = pcall(C_UnitAuras.GetAuraDataBySpellName, "player", name, "HELPFUL")
    if ok then return aura(a) end
  end
  return nil
end
function C.Fed()
  if C.Fighting() then return nil end
  local f = C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName
  if not f then return nil end
  local ok, a = pcall(f, "player", C.WELL_FED, "HELPFUL")
  if not ok then return nil end
  return aura(a)
end
--- The weapon's temporary enchant: "missing", { left }, or nil. off = the off hand.
function C.Weapon(off)
  if type(GetWeaponEnchantInfo) ~= "function" then return nil end
  local ok, mh, mhExp, _, mhId, oh, ohExp, _, ohId = pcall(GetWeaponEnchantInfo)
  if not ok then return nil end
  local has, exp, id = plain(off and oh or mh), plain(off and ohExp or mhExp), plain(off and ohId or mhId)
  if has == nil then return nil end
  if not has then return "missing" end
  return { left = type(exp) == "number" and exp / 1000 or math.huge, ench = type(id) == "number" and id or nil }
end

--- AN OIL BESIDE AN IMBUE (Arn's shot, 21 Dec: "there is an oil buff still think i dont have on" - Lesser Mana Oil 30 min AND
--- Windfury 49 min on one dagger): Forever lets both sit on a weapon, and GetWeaponEnchantInfo names only one (the imbue). The
--- weapon's own tooltip lists both - "Lesser Mana Oil (30 min)". Asked only when the enchant told is not the row's.
--- Seconds left of the line named `name` on the main (off = off) hand, or nil.
function C.WeaponLine(off, name)
  local TI = C_TooltipInfo
  if not (TI and TI.GetInventoryItem and type(name) == "string" and name ~= "") then return nil end
  local d = plain(ask(TI.GetInventoryItem, "player", off and 17 or 16))
  if type(d) ~= "table" or type(d.lines) ~= "table" then return nil end
  for _, l in ipairs(d.lines) do
    local words = plain(type(l) == "table" and l.leftText or nil)
    if type(words) == "string" then
      words = words:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
      local time = words:sub(1, #name) == name and words:sub(#name + 1):match("^%s*%((.-)%)%s*$")
      if time then
        local n = tonumber(time:match("(%d+)"))
        if n then
          if time:find("hour", 1, true) or time:find("hr", 1, true) then return n * 3600 end
          if time:find("min", 1, true) then return n * 60 end
          return n
        end
      end
    end
  end
  return nil
end

--------------------------------------------------------------------
-- one row
--------------------------------------------------------------------
--- One row's state: { st = "on"|"low"|"off"|"?", left = seconds, n = how many you carry (all of them together),
--- item = the key to show, use = the key you could use now (missing or low, carried; a weapon's: any time you carry it),
--- other = the enchant id on the weapon when it is not one of the row's (a shaman's imbue) }.
--- The row's items, best first: its own, then (setting "cheaper ones count") each one's cheaper versions.
function C.Keys(row, cheap)
  if not cheap and not row.any then return row[3] end
  local out = {}
  for _, k in ipairs(row[3]) do out[#out + 1] = k end
  for _, k in ipairs(row[3]) do
    for _, c in ipairs(CD.CHEAPER[k] or {}) do out[#out + 1] = c end
  end
  return out
end
--- the row's painted icon (Media/Icons): the one shown first, else any of the row's that was painted; nil = the ready-check mark
function C.Painted(row, s)
  for _, k in ipairs({ s and s.item or false, unpack(row[3]) }) do
    local id = k and C.Item(k)
    if id and CD.PAINTED[id] then return "Interface\\AddOns\\BiSTools\\Media\\Icons\\" .. id end
  end
end
--- What stands on the row: ours, else the game's own picture of the item, else (nobody has one) the mark. The mark alone looked like a picture
--- that is broken (25 Dec 2026, a red cross for Kreeg's Stout on our own store page); how it stands is in the words.
C.NO_ICON = 134400                                         -- (the game's question mark: it has none)
function C.Pic(row, s)
  local ours = C.Painted(row, s)
  if ours then return ours end
  local I = rawget(_G, "C_Item")
  local fn = type(I) == "table" and I.GetItemIconByID or rawget(_G, "GetItemIcon")
  for _, k in ipairs({ s and s.item or false, unpack(row[3]) }) do
    local id = k and C.Item(k)
    local icon = id and fn and ask(fn, id)
    if type(icon) == "number" and icon > 0 and icon ~= C.NO_ICON then return icon end
  end
  return s and C.ICON[s.st] or nil
end
function C.State(row, cheap)
  local group, kind = row[1], row[2]
  local keys = C.Keys(row, cheap)
  local s = { n = 0 }
  local carried                                  -- the best one you carry (USE takes it); n = all of them together
  for _, k in ipairs(keys) do
    local n = C.Count(k)
    if n > 0 then
      s.n = s.n + n
      carried = carried or k
    end
  end
  if kind == "bag" then
    s.st, s.item = s.n > 0 and "on" or "off", carried or keys[1]
    return s
  end
  local best, unknown, on
  if kind == "weapon" or kind == "offhand" then
    best = C.Weapon(kind == "offhand")
    unknown = best == nil
    best = type(best) == "table" and best or nil
    if best and best.ench then                   -- which enchant: one of the row's = that one; another (an imbue) = not on
      local known, mine = false, nil
      for _, k in ipairs(keys) do
        if CD.ENCH[k] then known = true end
        if CD.ENCH[k] == best.ench then mine = k end
      end
      if not mine and known then                 -- another enchant told: an oil beside an imbue is in the tooltip (C.WeaponLine)
        for _, k in ipairs(keys) do
          local _, name = C.Item(k)
          local left = C.WeaponLine(kind == "offhand", name)
          if left then mine, best = k, { left = left, ench = best.ench } break end
        end
      end
      if mine then on = mine elseif known then best, s.other = nil, best.ench end
    end
  else
    for _, k in ipairs(keys) do
      local a = C.Buff(k)
      if a == nil then unknown = true
      elseif type(a) == "table" and (not best or a.left > best.left) then best, on = a, k end
    end
    if kind == "fed" and not best then
      local f = C.Fed()
      if f == nil then unknown = true elseif type(f) == "table" then best = f end
    end
  end
  s.item = on or carried or keys[1]
  if best then
    s.left = best.left
    s.st = best.left < C.LOW and "low" or "on"
  elseif unknown then
    s.st = "?"
  else
    s.st = "off"
  end
  if (s.st == "off" or s.st == "low") and carried then s.use = carried end
  if (kind == "weapon" or kind == "offhand") and s.st ~= "?" and carried then s.use = carried end   -- (an oil: any time, Arn)
  s.group = group
  return s
end

--- Every row of your list with its state, kept for the same second. In a fight: the last plain look, every row "stale".
function C.Look(db)
  local list = C.List(db)
  if not list then return {} end
  local t = now()
  local cheap = db and db.cheap == true or false
  if C.kept and C.kept.list == list and C.kept.at == math.floor(t) and C.kept.cheap == cheap then return C.kept end
  local fight = C.Fighting()
  local out = { list = list, at = math.floor(t), fight = fight, cheap = cheap }
  local last = C.plainLook and C.plainLook.list == list and C.plainLook or nil
  for i, row in ipairs(list) do
    local s = C.State(row, cheap)
    if s.st == "?" and last and last[i] and last[i].st ~= "?" then
      local was = last[i]
      s = { st = was.st, left = was.left and (was.left - (t - last.t)) or nil, n = s.n, item = was.item, group = was.group, stale = true }
    end
    out[i] = s
  end
  out.t = t
  if not fight then C.plainLook = out end
  C.kept = out
  return out
end
--- How many are on, low, missing (a stale row counts as what it was).
--- (4th: of those not on you, how many you carry - Arn, 22 Dec: "says missing 20 when i had 20")
function C.Tally(look)
  local on, low, off, bags = 0, 0, 0, 0
  for _, s in ipairs(look) do
    if s.st == "on" then on = on + 1 elseif s.st == "low" then low = low + 1 elseif s.st == "off" then off = off + 1 if s.n > 0 then bags = bags + 1 end end
  end
  return on, low, off, bags
end
--- The card's moment: the top level, in a raid (group or place), something missing or low, out of a fight.
function C.Due()
  if C.Fighting() then return false end
  local lvl = plain(ask(UnitLevel, "player"))
  if type(lvl) ~= "number" or lvl < C.LEVEL then return false end
  local raid = plain(ask(IsInRaid))
  local _, kind = ask(IsInInstance)
  return raid == true or plain(kind) == "raid"
end

--- "1 h 42 m" / "12 m" / "1 m 20 s" / "45 s".
function C.Left(s)
  if not s or s == math.huge then return "ON" end
  s = math.max(0, math.floor(s))
  if s >= 3600 then return ("%d h %d m"):format(math.floor(s / 3600), math.floor(s % 3600 / 60)) end
  if s >= 600 then return ("%d m"):format(math.floor(s / 60)) end
  if s >= 60 then return ("%d m %d s"):format(math.floor(s / 60), s % 60) end
  return s .. " s"
end

--------------------------------------------------------------------
-- look it up at the auction house (Arn, 22 Dec: "a button there to search auction house like flipper"; NS.AH does the window)
--------------------------------------------------------------------
-- words too common to search by alone ("Elixir of" would find a hundred things)
C.PLAIN = { elixir = true, of = true, the = true, potion = true, flask = true, oil = true, greater = true, lesser = true, minor = true,
  major = true, superior = true, a = true }
C.SAID_FOR = 6                                -- seconds a press's words stay on the page's last line
C.ahNext = 0                                  -- the AH key's walk through the list, where only one goes at a time

--- What to search for some items: one = its name, exact; several = the words all their names share, in a row ("Mageblood Elixir"
--- finds every level), not exact; nil when they share no two words worth searching by.
function C.AHWords(keys)
  local names = {}
  for _, k in ipairs(keys) do local _, n = C.Item(k) if n then names[#names + 1] = n end end
  if #names == 0 then return nil end
  if #names == 1 then return names[1], true end
  local first = {}
  for w in names[1]:gmatch("%S+") do first[#first + 1] = w end
  local best, bestN
  for i = 1, #first do
    for j = i, #first do
      local worth = false
      for x = i, j do if not C.PLAIN[first[x]:lower()] then worth = true end end
      local phrase = table.concat(first, " ", i, j)
      local all = worth and j > i                -- (two words at least: "Rune" alone would find Runecloth too)
      for m = 2, #names do
        if all and not (" " .. names[m]:lower() .. " "):find(" " .. phrase:lower() .. " ", 1, true) then all = false end
      end
      if all and (not bestN or j - i + 1 > bestN) then best, bestN = phrase, j - i + 1 end
    end
  end
  return best, false
end
--- A row's search: { { id, words, exact } } - the words its items share, else each item by its name.
function C.AHItems(row, cheap)
  local keys = C.Keys(row, cheap)
  if row.word then return { { id = C.Item(keys[1]), words = row.word, exact = false } } end      -- (every size: Minor, Lesser, Greater)
  local words, exact = C.AHWords(keys)
  if words then return { { id = C.Item(keys[1]), words = words, exact = exact } } end
  local out = {}
  for _, k in ipairs(keys) do
    local id, n = C.Item(k)
    if n then out[#out + 1] = { id = id, words = n, exact = true } end
  end
  return out
end
--- The rows missing or running low (the list's own rows, in order).
function C.Wanted(db)
  local look, out = C.Look(db), {}
  for i, row in ipairs(look.list or {}) do
    local st = look[i] and look[i].st
    if st == "off" or st == "low" then out[#out + 1] = row end
  end
  return out
end
function C.Say(words) C.said = { words, at = now() } end
function C.Said() return C.said and now() - C.said.at < C.SAID_FOR and C.said[1] or nil end

--- Look a row up at the auction house (nil = every row missing or low). Answers ok, how, n (NS.AH.Search) and says it on the page.
--- TSM's own search box takes them all at once ("a;b;c"); where only one goes, each press of the key looks up the next.
function C.FindAtAH(db, row)
  local AH = NS.AH
  local rows = row and { row } or C.Wanted(db)
  if #rows == 0 then C.Say("NOTHING MISSING") return false, "none", 0 end
  if not AH.Open() then C.Say("OPEN THE AUCTION HOUSE FIRST") return false, "shut", 0 end
  local cheap = db and db.cheap == true or false
  local list, at, of = {}, nil, nil
  if AH.TSMBox() or #rows == 1 then
    for _, r in ipairs(rows) do for _, it in ipairs(C.AHItems(r, cheap)) do list[#list + 1] = it end end
  else
    at, of = C.ahNext % #rows + 1, #rows
    C.ahNext = C.ahNext + 1
    list[1] = C.AHItems(rows[at], cheap)[1]
  end
  local ok, how, n = AH.Search(list)
  if not ok then C.Say(how == "shut" and "OPEN THE AUCTION HOUSE FIRST" or how == "click" and "CLICK TSM'S SEARCH BOX, THEN AH" or "NOTHING TO LOOK UP") return ok, how, n end
  local what = (list[1].words or "?"):upper()
  if how == "typed" then C.Say("IN TSM'S SEARCH: PRESS ENTER")
  elseif n > 1 then C.Say("SEARCHING " .. n .. " AT ONCE")
  elseif at then C.Say(("LOOKED UP %d OF %d: %s (AH AGAIN = NEXT)"):format(at, of, what))
  else C.Say("LOOKED UP: " .. what) end
  return ok, how, n
end

R:Register({
  name = "consumes",
  desc = "your raid consumables for your class and spec: on you, missing, or running low",
  usage = "/bist consumes [spec <name> | spec auto]",
  defaults = {},
  defaultOff = true,                                   -- (a save from before 1.0 never had it: off there too)
  options = {
    { kind = "toggle", label = "cheaper ones count", help = "A cheaper version counts as having it: Lesser Mageblood for Greater Mageblood, Superior Mana Potion for Major, Cleric's Elixir for Greater Cleric's... The row names the one you have.",
      get = function(db) return db.cheap == true end, set = function(db, on) db.cheap = on and true or nil C.kept = nil end },
  },
  OnSlash = function(_, db, args)
    args = tostring(args or "")
    local want = args:match("^spec%s+(.+)$")
    if want == "auto" then
      C.SetSpec(db, nil)
    elseif want then
      local picks = CD.PICKS[C.ClassToken() or ""] or {}
      local hit
      for _, p in ipairs(picks) do if p:lower():find(want:lower(), 1, true) then hit = p end end
      if not hit then return NS.Print("consumes: your class has %s", #picks > 0 and table.concat(picks, ", ") or "one list") end
      C.SetSpec(db, hit)
    end
    local title = C.Title(db)
    if not title then return NS.Print("consumes: no list for your class") end
    local look = C.Look(db)
    local on, low, off, bags = C.Tally(look)
    NS.Print("consumes: %s - %d on you, %d low, %d in your bags, %d missing%s", title, on, low, bags, off - bags, look.fight and " (the last look before the fight)" or "")
    for i, row in ipairs(look.list or {}) do
      local s = look[i]
      if s.st ~= "on" then
        local _, name = C.Item(s.item)
        NS.Print("  %s: %s", row.label or name or "?", s.st == "low" and C.Left(s.left) or s.st == "off" and (s.n > 0 and ("in your bags: " .. s.n) or "missing") or "?")
      end
    end
  end,
})
