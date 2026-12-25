--[[
  BiSTools :: Core/Studio.lua - THE STUDIO'S SHOT LIST (12 Dec 2026).

  Arn: "a level 1 character that always has only our addons on and I click a button and either we do all or only the
  ones that changed" - fresh pictures for the CurseForge gallery, and Claude sees each window in the real client. BiS
  Studio (a private addon in _bisdev/studio, never published) runs the list; this file only says WHAT to shoot and how
  to set each window up. Asked through BiSToolsAPI.StudioShots() (version 9) - the contract is _bisdev/studio/README.md.

  The shots are the big windows of the CurseForge page (dev/cf-desc.md): the death recap, BiS> bosses, the Codex and
  the Codex after dark, disenchanting, the imbue + totem combo list.

  A STAGE IS PRETEND, AND ONLY FOR THE EYES. Each window is shown a made-up moment by swapping what it READS to draw - a
  module's field or function (ST.Swap keeps the real one), never a SavedVariables table: a real event mid-run lands where
  it always does. The two places a window reads its numbers straight off its saved table (the recap's faces/details
  switch, the combo's fights) get a see-through stand-in: the pretend key on it, every other key read from and written
  to the real table. A window is drawn by its own paint code with the pretend inputs - never by firing game events into
  the handlers. Nothing secure is written: the boss phone's rows keep their real macros (BF.Write is never called),
  the disenchant rows' pretend items carry a GUID no bag slot has, so a stray click is cancelled by their own PreClick.
  ST.Clear() hides what a stage opened (last opened first), puts every swapped value back, repaints a window that was
  already up, and is safe twice and after a failed stage. A stage proves how a window LOOKS, never that the real event
  triggers it.

  Each shot: { id, title, caption, files (what draws it - the PC's "did this change?" check), wait (seconds for the
  models, names and icons to come in), Stage() -> the frame to crop to (or nil, why), Clear() }.
]]
local _, NS = ...

local ST = {}
NS.Studio = ST

ST.WAIT = 2.5                 -- a 3D model asked of the client draws in about a second; asked again 0.6 s later if not

local function fighting() return (InCombatLockdown and InCombatLockdown()) and true or false end

-- ------------------------------------------------------------------ the swaps and the windows, and the way back

ST.kept, ST.shown = {}, {}

--- t[k] = v for the picture; the FIRST real value is kept for Clear (a second stage never keeps a pretend one).
function ST.Swap(t, k, v)
  for _, e in ipairs(ST.kept) do
    if e.t == t and e.k == k then t[k] = v return end
  end
  ST.kept[#ST.kept + 1] = { t = t, k = k, v = t[k] }
  t[k] = v
end

--- The real value behind a swap (a wrapper wraps the real function, never an earlier wrapper).
function ST.Real(t, k)
  for _, e in ipairs(ST.kept) do
    if e.t == t and e.k == k then return e.v end
  end
  return t[k]
end

--- A window about to be shown for the picture: Clear hides it again - or, if it was up before, repaints it real.
function ST.Track(f, repaint)
  if not f then return end
  for _, s in ipairs(ST.shown) do if s.f == f then return end end
  ST.shown[#ST.shown + 1] = { f = f, was = f:IsShown() and true or false, repaint = repaint }
end

function ST.Clear()
  local shown, kept = ST.shown, ST.kept
  ST.shown, ST.kept = {}, {}
  for i = #shown, 1, -1 do                       -- last opened first (the full screen gives the book back as it shuts)
    local s = shown[i]
    if not s.was then if s.hide then pcall(s.hide) else pcall(s.f.Hide, s.f) end end   -- (hide: its own way of going)
  end
  for i = #kept, 1, -1 do
    local e = kept[i]
    e.t[e.k] = e.v
  end
  for _, s in ipairs(shown) do
    if s.was and s.repaint and s.f:IsShown() then pcall(s.repaint) end
    if s.back then pcall(s.back) end                 -- (back: brought back as it was, after every swap is put back)
  end
end

--- A see-through stand-in for a saved table: `pretend`'s keys read from it, every other key read from and WRITTEN to
--- the real table (a setting changed mid-run is saved where it always is).
function ST.Over(real, pretend)
  return setmetatable(pretend, { __index = real, __newindex = real })
end

-- ------------------------------------------------------------------ the death recap: a Deadmines wipe

ST.RECAP_HP = 1240
--- Ten hits, newest first (as the game's death recap lists them): Edwin VanCleef and two of his crew.
function ST.Hits()
  local van, pirate, shaper = "Creature-0-0-36-0-639-0000BIS001", "Creature-0-0-36-0-657-0000BIS002",
    "Creature-0-0-36-0-1732-0000BIS003"
  local function hit(guid, name, spell, amount, t, hp, crit, overkill)
    return { guid = guid, name = name, spell = spell, amount = amount, t = t, hp = hp, crit = crit or false,
             overkill = overkill, school = spell == "melee" and 1 or 16 }
  end
  return {
    hit(van, "Edwin VanCleef", "melee", 214, 106.0, 176, false, 38),
    hit(shaper, "Defias Squallshaper", "Frostbolt", 148, 105.4, 324),
    hit(van, "Edwin VanCleef", "melee", 196, 104.9, 520, true),
    hit(pirate, "Defias Pirate", "melee", 61, 104.5, 581),
    hit(van, "Edwin VanCleef", "melee", 102, 103.8, 683),
    hit(shaper, "Defias Squallshaper", "Frostbolt", 139, 103.1, 822),
    hit(pirate, "Defias Pirate", "melee", 58, 102.6, 880),
    hit(van, "Edwin VanCleef", "melee", 117, 101.9, 997),
    hit(pirate, "Defias Pirate", "melee", 64, 101.2, 1061),
    hit(shaper, "Defias Squallshaper", "Frostbolt", 151, 100.4, 1212, true),
  }
end

function ST.Recap()
  local RC = NS.Recap
  if not (RC and RC.Build and RC.Summary and RC.DB) then return nil, "no recap" end
  local real = ST.Real(RC, "db") or RC.DB()
  local view = ST.Over(real, { detail = false })        -- the faces, whichever page you left it on
  ST.Swap(RC, "db", view)                               -- (kept BEFORE the build: RC.Build writes RC.db itself)
  local f = RC.Build(view)
  ST.Track(f, function() RC.Paint(RC.last) RC.Fold(f.folded) end)
  ST.Swap(RC, "last", RC.Summary(ST.Hits(), ST.RECAP_HP))
  ST.Swap(f, "peek", nil)                               -- opened as by hand: it stays open
  RC.Paint(RC.last)
  RC.Fold(false)
  f:Show()
  return f
end

-- ------------------------------------------------------------------ BiS> bosses: the Deadmines, half way

ST.BOSS_MAP = 36
-- the Deadmines' bosses by name -> their npc id (the Codex's shipped ids), so the screen never waits on a name
ST.BOSS_FACES = { ["Rhahk'Zor"] = 644, ["Sneed"] = 642, ["Miner Johnson"] = 3586, ["Gilnid"] = 1763, ["Captain Greenskin"] = 647,
                  ["Mr. Smite"] = 646, ["Cookie"] = 645, ["Edwin VanCleef"] = 639 }

function ST.Bosses()
  local BF = NS.Bosses
  if not (BF and BF.Build and NS.BossData and NS.BossData[ST.BOSS_MAP]) then return nil, "no boss finder" end
  if fighting() then return nil, "in a fight" end       -- (its rows are secure buttons: never shown in one)
  local f = BF.Build()                                  -- built FIRST: a first build hides it, and its OnHide drops BF.focus
  ST.BossPose()
  ST.Track(f, function() BF.Paint() end)
  f:Show()
  BF.Paint()
  return f
end
--- The Deadmines half way, posed on the boss finder (what both the old phone and the app read).
function ST.BossPose()
  local BF, D = NS.Bosses, NS.BossData
  local data = D and D[ST.BOSS_MAP]
  if not (BF and data) then return nil, "no boss finder" end
  local b = data.bosses
  local run = { map = ST.BOSS_MAP, at = (time and time()) or 0, down = {}, marked = {} }
  for i = 1, 4 do run.down[b[i].id] = true end         -- Rhahk'Zor, Sneed, Miner Johnson, Gilnid: down
  local focus = b[5]                                    -- Captain Greenskin: in sight
  for k, v in pairs({ key = "in:" .. ST.BOSS_MAP, map = ST.BOSS_MAP, data = data, spot = false, bosses = b, outName = false,
                      run = run, near = { [focus.name] = true }, found = {}, quests = {}, tab = "boss", page = 1,
                      allAt = 1, findAt = 1, focus = focus, screenFor = false, showing = false, missAt = false,
                      said = b[4].name .. " down - 4 of " .. #b, saidInk = "good" }) do
    ST.Swap(BF, k, v or nil)
  end
  ST.Swap(BF, "list", nil) ST.Swap(BF, "byName", nil) ST.Swap(BF, "mark", nil)
  local realNpc = ST.Real(BF, "NpcOf")
  ST.Swap(BF, "NpcOf", function(e)
    local npc = e and ST.BOSS_FACES[e.name]
    if npc then
      local C = NS.Codex
      local s = C and C.DATA and C.DATA.creatures and C.DATA.creatures[npc]
      return npc, s and s.display or nil
    end
    return realNpc(e)
  end)
  BF.Index()
  BF.Assign()                                           -- the marks only (BF.Write would aim the secure rows: never here)
  return true
end

-- ------------------------------------------------------------------ the Codex: what a few nights in the book look like

-- met, level, rank, type, items seen to drop (the item ids are the bosses' real drops; their names are the client's)
-- and spells seen cast. ONYXIA, not Ragnaros (12 Dec 2026): Forever has no Molten Core - the client never answers for
-- its items (asked live: 17063 nil, no GET_ITEM_INFO_RECEIVED) and the page showed "item 17063". Her drops are her
-- Forever loot table's likeliest (FojjiCore DungeonJournal Raids.lua: 279032 61.5%, 279033 59.5%, 279031 56.8%, 18205
-- Eskhandar's Collar), her spells from the same table (18435 Flame Breath, 18500 Wing Buffet).
ST.CREATURES = {
  [10184] = { name = "Onyxia", met = 3, level = 63, rank = "worldboss", type = "Dragonkin",
              seen = { [279032] = 2, [279033] = 1, [279031] = 1, [18205] = 1 }, cast = { 18435, 18500 } },
  [639] = { name = "Edwin VanCleef", met = 9, level = 21, rank = "elite", type = "Humanoid",
            seen = { [5191] = 3, [5193] = 2, [5202] = 1 } },
}

local function pretendBook()
  local C = NS.Codex
  local real = ST.Real(C, "Creature")
  ST.Swap(C, "Creature", function(npc)
    local c = real(npc)
    local p = ST.CREATURES[npc]
    if c and p then
      c.name = c.name or p.name                        -- the client's own name when the book has it
      c.met, c.level, c.rank, c.type = math.max(c.met or 0, p.met), p.level, p.rank, p.type
      c.seen = {}
      for item, n in pairs(p.seen) do c.seen[item] = n end
      local had = {}
      for _, id in ipairs(c.spells or {}) do had[id] = true end
      c.spells = c.spells or {}
      for _, id in ipairs(p.cast or {}) do if not had[id] then c.spells[#c.spells + 1] = id end end
    end
    return c
  end)
end

local function bookPlace(view, dungeon, sel)
  local X = NS.Codex.UI
  for _, k in ipairs({ "view", "dungeon", "plate", "sel", "letter", "search", "offset", "list" }) do ST.Swap(X, k, X[k]) end
  X.view, X.dungeon, X.sel = view, dungeon, sel
end

function ST.Codex()
  local C = NS.Codex
  local X = C and C.UI
  if not (X and X.Show and C.DB and C.DB()) then return nil, "no codex" end
  local f = X.Build()
  pretendBook()
  bookPlace("dungeon", "ony", 10184)
  ST.Track(f, function() X.Paint() end)
  local ok, why = X.Show(10184)
  if not ok then return nil, why or "the book would not open" end
  return f
end

function ST.Drive()
  local C = NS.Codex
  local X, DR = C and C.UI, C and C.Drive
  if not (DR and DR.Open and C.DB and C.DB()) then return nil, "no codex" end
  if fighting() then return nil, "in a fight" end
  local back = DR.Build()                               -- built FIRST: the build starts DR.history, Clear must give that back
  pretendBook()
  bookPlace("dungeon", "dm", 639)
  ST.Swap(DR, "history", { 10184 })                     -- the mirror: the page before was Onyxia
  ST.Swap(DR, "page", nil)
  ST.Track(back, function() DR.Paint() end)
  if not DR.Open() then return nil, "the full screen would not open" end
  return DR.room
end

-- ------------------------------------------------------------------ disenchanting: a bag after a dungeon

ST.SKILL = 150
ST.FAKE_GUID = "Item-studio-pretend"                    -- no bag slot ever has it: P.PreClick cancels any click
--- { name, quality, item level, kind, icon, enchanted }, in the window's own order (ready first, then by name).
ST.BAG = {
  { "Bandit Cinch of the Monkey", 2, 33, "free", "Interface\\Icons\\INV_Belt_03", false },
  { "Bandit Cinch of the Monkey", 2, 33, "free", "Interface\\Icons\\INV_Belt_03", true },
  { "Cape of the Brotherhood", 3, 24, "bound", "Interface\\Icons\\INV_Misc_Cape_10", false },
  { "Glimmering Mail Bracers", 2, 30, "free", "Interface\\Icons\\INV_Bracer_04", false },
  { "Ranger Boots of the Owl", 2, 40, "free", "Interface\\Icons\\INV_Boots_05", false },
  { "Twin-bladed Axe of the Bear", 2, 36, "free", "Interface\\Icons\\INV_Axe_04", false },
  { "Gothic Plate Helmet of the Bear", 2, 55, "free", "Interface\\Icons\\INV_Helmet_08", false },
}
-- this session's dust and essences: Strange Dust, Lesser and Greater Magic Essence, a Small Glimmering Shard
ST.HAUL = { [10940] = 14, [10938] = 5, [10939] = 2, [10978] = 1 }

function ST.Bag()
  local P = NS.Proc
  local out = {}
  for _, b in ipairs(ST.BAG) do
    local need = P.Need(b[3])
    out[#out + 1] = { guid = ST.FAKE_GUID, name = b[1], quality = b[2], ilvl = b[3], need = need, kind = b[4], icon = b[5],
                      enchanted = b[6], link = "[" .. b[1] .. "]", above = need > ST.SKILL, ignored = false }
  end
  out[1].warn = true                                    -- two of one name, one enchanted: warned once, on the first
  return out, 0
end

function ST.Proc()
  local P = NS.Proc
  if not (P and P.Build and P.Paint) then return nil, "no processing" end
  if fighting() then return nil, "in a fight" end       -- (its rows are secure buttons)
  local f = P.Build()
  ST.Swap(P, "Items", ST.Bag)
  ST.Swap(P, "Skill", function() return ST.SKILL end)
  local haul = {}
  for id, n in pairs(ST.HAUL) do haul[id] = n end
  ST.Swap(P, "haul", haul)
  ST.Swap(P, "offset", 0)
  ST.Track(f, function() P.Paint() P.PaintHaul() end)
  f:Show()
  P.Paint()
  P.PaintHaul()
  return f
end

-- ------------------------------------------------------------------ the imbue + totem combo: a week of fights

-- { imbue, totems, fights, dps }: the list ranks by the level-adjusted dps; three fights or more stand first
ST.COMBOS = {
  { "Windfury Weapon", { "Flametongue Totem", "Grace of Air Totem", "Strength of Earth Totem" }, 6, 186 },
  { "Flametongue Weapon", { "Flametongue Totem", "Strength of Earth Totem", "Windfury Totem" }, 4, 171 },
  { "Windfury Weapon", { "Grace of Air Totem", "Searing Totem", "Strength of Earth Totem" }, 3, 164 },
  { "Rockbiter Weapon", { "Flametongue Totem", "Strength of Earth Totem", "Windfury Totem" }, 3, 149 },
  { "Frostbrand Weapon", { "Flametongue Totem", "Grace of Air Totem", "Strength of Earth Totem" }, 2, 140 },
}
ST.MOBS = { "Scarlet Myrmidon", "Stonevault Brawler", "Bloodsail Swashbuckler", "Shadowforge Ambusher", "Scarlet Defender" }
ST.GEAR = { crit = 7.4, ap = 412, speed = 3.6, lo = 118, hi = 176 }

--- The pretend fights, oldest first, in the recorder's own shape (made fresh each time, never kept).
function ST.Fights()
  local CB = NS.Combo
  local out, k = {}, 0
  local at = ((time and time()) or 0) - 7 * 86400
  for ci, c in ipairs(ST.COMBOS) do
    local set = {}
    for _, t in ipairs(c[2]) do set[t] = true end
    for n = 1, c[3] do
      k = k + 1
      local dur = 22 + (k * 7) % 19
      local active = dur - 2
      local dps = c[4] + ((n % 3) - 1) * 9
      local swings = math.floor(active / 3.6 + 0.5)
      local wfShare = c[1] == "Windfury Weapon" and 0.24 or 0
      out[#out + 1] = {
        at = at + k * 3600, mob = ST.MOBS[(k - 1) % #ST.MOBS + 1], dur = dur, active = active, dmg = dps * active,
        imbue = c[1], totems = c[2], combo = CB.Label(c[1], set), gap = (ci + n) % 3 - 1, swings = swings,
        wf = wfShare, ft = c[1] == "Flametongue Weapon" and 0.18 or 0.06,
        procs = { extra1 = c[1] == "Windfury Weapon" and math.floor(swings * 0.2) or 0, extra2 = 0, more = 0,
                  fire = math.floor(swings * 0.3), frost = c[1] == "Frostbrand Weapon" and math.floor(swings * 0.1) or 0 },
        spells = { { name = "Melee", share = 0.58 }, { name = c[1] == "Windfury Weapon" and "Windfury Attack" or "Flametongue Attack", share = 0.24 },
                   { name = "Stormstrike", share = 0.12 } },
      }
    end
  end
  return out
end

function ST.Combo()
  local CB = NS.Combo
  if not (CB and CB.Build and CB.Paint) then return nil, "no combo" end
  local R = NS.Registry
  local real = ST.Real(CB, "db") or (R:Get("combo") and R:DBFor(R:Get("combo")))
  if not real then return nil, "no combo" end
  local f = CB.Build()
  ST.Swap(CB, "db", ST.Over(real, { fights = ST.Fights(), scope = "solo" }))
  ST.Swap(CB, "sel", nil)
  ST.Swap(CB, "forgetArm", nil)
  local know = {}
  for _, list in pairs(CB.TRY) do for _, n in ipairs(list) do know[n] = true end end
  ST.Swap(CB, "Knows", function(name) return know[name] or false end)   -- TRY NEXT: a shaman who knows them all
  local gear = {}
  for k, v in pairs(ST.GEAR) do gear[k] = v end
  ST.Swap(CB, "Gear", function() return gear end)
  ST.Track(f, function() CB.Layout() CB.Paint() end)
  CB.Layout()
  f:Show()
  CB.Paint()
  return f
end

-- ------------------------------------------------------------------ consumes: what a press is doing (21 Dec 2026)
-- Arn, in a battleground: "you do the change i hit play and you can simulate and ss". BiSTheme DeckAct's states on the
-- Consumes page, posed: the page reads a pretend look (C.Look), the chip a pretend run / cooldown (D.actRun, D.actShow,
-- D.ActCool) set so the shot lands mid-way - no OnUpdate of ours, nothing saved, no event heard. Probes: for Claude only.
ST.CONSUMES_WAIT = 2
function ST.ConsumesLook(first)
  local C = NS.Consumes
  local tool = NS.Registry:Get("consumes")
  if not tool then return nil end
  local db = NS.Registry:DBFor(tool)
  local list = C.List(db)
  if not list then return nil end
  if first then                                        -- (the rows the picture is about at the top: under the painted header a phone shows about 4)
    local front, back = {}, {}
    for _, row in ipairs(list) do if first(row) then front[#front + 1] = row else back[#back + 1] = row end end
    for _, row in ipairs(back) do front[#front + 1] = row end
    list = front
  end
  local look = { list = list, at = 0, t = GetTime and GetTime() or 0, fight = false, cheap = false }
  for i, row in ipairs(list) do
    local k, kind = row[3][1], row[2]
    local s = { item = k, group = row[1], n = 3 }
    if kind == "bag" then s.st, s.n = "on", 6
    elseif row[1] == "flask" then s.st, s.left = "on", 5400
    elseif kind == "weapon" or kind == "offhand" then s.st, s.left, s.use = "low", 70, k
    else s.st, s.use = "off", k end
    look[i] = s
  end
  return look
end
function ST.Consumes(how)
  local C, D = NS.Consumes, BiSTheme and BiSTheme.Deck
  if not (C and D and D.Open and D.ActKey) then return nil, "no deck kit with DeckAct" end
  if fighting() then return nil, "in a fight" end
  local look = ST.ConsumesLook(how == "oil" and function(r) return r[2] == "weapon" or r[2] == "offhand" end
    or how == "eat" and function(r) return r[2] == "fed" end
    -- (the GCD shot: the rows with a USE first - the painted header leaves the list four rows on the phone, 21 Dec)
    or function(r) return r[2] ~= "bag" and r[1] ~= "flask" and r[2] ~= "weapon" and r[2] ~= "offhand" end)
  if not look then return nil, "no consumes list for this class" end
  ST.Swap(C, "Look", function() return look end)
  local now = GetTime and GetTime() or 0
  local at = now + ST.CONSUMES_WAIT                    -- when the picture is taken
  local function keyOf(want)
    for i, row in ipairs(look.list) do
      local s = look[i]
      if s.use and want(row) then local id = C.Item(s.use) return id and ("i" .. id) end
    end
  end
  if how == "gcd" then
    ST.Swap(D, "ActCool", function(sec) if D.ActKey(sec) then return now, ST.CONSUMES_WAIT * 2 end end)   -- half swept at the shot
    ST.Swap(D, "actShow", { key = keyOf(function(r) return r[1] == "elixir" end), word = "DONE", ink = "good", till = at + 60 })
  elseif how == "oil" then
    ST.Swap(D, "actRun", { kind = "cast", key = keyOf(function(r) return r[2] == "weapon" or r[2] == "offhand" end), from = at - 1.5, to = at + 1.5 })
  elseif how == "eat" then
    ST.Swap(D, "actRun", { kind = "eat", key = keyOf(function(r) return r[2] == "fed" end), from = at - 3, to = at + 7 })
  end
  return ST.DeckShow("BiSTools:tool-consumes")
end

--- THE DECK ON ONE APP'S PAGE, for a picture: nothing saved, no switch touched. The app shown as on (its def's state
--- swapped), the deck drawing into a COPY of its saved table (open, folded, habits ...) with D.Save a no-op, the page SET
--- (not D.Open: an open is counted in the save's habits).
--- `asIs` = any page (home, the settings), nothing said to be on that is not (StudioPhone.lua).
function ST.Copy(v, seen)
  if type(v) ~= "table" then return v end
  seen = seen or {}
  if seen[v] then return seen[v] end
  local o = {}
  seen[v] = o
  for k, x in pairs(v) do o[ST.Copy(k, seen)] = ST.Copy(x, seen) end
  return o
end
function ST.DeckShow(id, folded, asIs)
  local D = BiSTheme and BiSTheme.Deck
  local def = D and D.defs and D.defs[id]
  if not (def or asIs) then return nil, "no " .. id .. " in the deck" end
  if not asIs then ST.Swap(def, "state", function() return "on" end) end
  ST.Swap(D, "store", ST.Copy(D.Store()))
  ST.Swap(D, "Save", function() end)
  ST.Swap(D, "page", id)
  -- THE DECK GOES AWAY ITS OWN WAY (21 Dec: a plain Hide of the phone is Escape to the deck - it folded to its header, and the
  -- header stayed after the run): D.Hide while the copy is still in, then, every swap put back, the deck as it was.
  local entry
  for _, s in ipairs(ST.shown) do if s.deck then entry = s end end
  if not entry then
    local wasPhone = (D.frame and D.frame:IsShown()) and true or false
    local wasHead = (D.foot and D.foot:IsShown()) and true or false
    entry = { f = D.frame or D.foot or UIParent, was = false, deck = true, hide = function() D.Hide() end,
      back = function() if wasPhone then D.Show() elseif wasHead then D.Fold() end end }
    ST.shown[#ST.shown + 1] = entry
  end
  if folded then                                         -- (folded to its header: the app that wants you on it)
    ST.Swap(D.Store(), "headPos", nil)                   -- (the first-time spot: where the phone's top is)
    D.Show() D.Fold()
    entry.f = D.foot
    D.HeadPaint()
    return D.foot
  end
  D.Show()
  entry.f = D.frame
  D.Phone(D.Dirty, true)
  return D.frame
end

-- ------------------------------------------------------------------ the Bosses APP: the boss on its painted banner
-- (21 Dec 2026, the redo, step 1: the painted slot on a real page - the Deadmines half way, as the old phone's shot.) A probe.
function ST.BossesDeck(folded)
  local BF = NS.Bosses
  if not (BF and BiSTheme and BiSTheme.Deck and BiSTheme.Deck.defs) then return nil, "no deck" end
  if fighting() then return nil, "in a fight" end
  local fine, why = ST.BossPose()
  if not fine then return nil, why end
  local R = NS.Registry
  local real = ST.Real(R, "Enabled")                      -- (the app's page asks the switch: read as on, never written)
  ST.Swap(R, "Enabled", function(self, key) if key == "bosses" then return true end return real(self, key) end)
  return ST.DeckShow("BiSTools:bosses", folded)
end

-- ------------------------------------------------------------------ the list

ST.SHOTS = {
  { id = "recap", title = "Death recap",
    caption = "The death recap: who killed you, in 3D, with the two who helped either side - what each hit you with, how much, and their share.",
    files = { "Tools/Recap.lua" }, wait = ST.WAIT, Stage = ST.Recap },
  { id = "deck-header", title = "The deck folded to its header", probe = true,
    caption = "The deck folded to its header: the app that wants you (Bosses in the Deadmines), its number boxes, OPEN.",
    files = { "Libs/BiSTheme/Deck.lua" }, wait = 2, Stage = function() return ST.BossesDeck(true) end },
  { id = "bosses-deck", title = "The Bosses app: the boss on its painted banner", probe = true,
    caption = "The Bosses app in the Deadmines: the next boss in 3D on the dungeon's painted loading screen.",
    files = { "Tools/DeckPages.lua", "Tools/BossBanners.lua", "Libs/BiSTheme/Deck.lua" }, wait = 2, Stage = function() return ST.BossesDeck() end },
  { id = "bosses", title = "BiS> bosses: every boss in the place",
    caption = "BiS> bosses half way through the Deadmines: the next boss on the screen, every boss in the game's order with its raid mark, the ones already down ticked off.",
    files = { "Tools/Bosses.lua" }, wait = ST.WAIT, Stage = ST.Bosses },
  { id = "codex", title = "The Codex: a creature's page",
    caption = "The Codex, a picture book of every creature: Onyxia in 3D, her level and rank, her abilities in the game's own words and what you have seen her drop.",
    files = { "Tools/CodexWindow.lua", "Tools/Codex.lua", "Tools/CodexData.lua" }, wait = ST.WAIT + 0.5, Stage = ST.Codex },
  { id = "codex-full", title = "The Codex after dark",
    caption = "The Codex after dark: the creature in your headlights on a wet road, what it drops clipped to the sun visor, the gauges and the radio's A to Z on the dash.",
    files = { "Tools/CodexDrive.lua", "Tools/CodexWindow.lua", "Tools/Codex.lua", "Tools/CodexData.lua" }, wait = ST.WAIT + 0.5, Stage = ST.Drive },
  { id = "disenchant", title = "Disenchanting, like a cockpit",
    caption = "Disenchanting in one window: your skill on the tape at the left, one row per item in its quality's colour, soulbound and same-name warnings, and this session's dust and essences.",
    files = { "Tools/Processing.lua" }, wait = 1.5, Stage = ST.Proc },
  { id = "combo", title = "Imbue + totem combo",
    caption = "Which imbue and totems hit hardest: every combo you have fought with as icons, best first, with its fights and damage per second, the numbers in boxes and the combo to try next.",
    files = { "Tools/Combo.lua" }, wait = 1, Stage = ST.Combo },
  { id = "consumes-gcd", title = "Consumes: the cooldown on every USE", probe = true,
    caption = "Consumes: an elixir just used says DONE, every USE chip swept by the cooldown.",
    files = { "Tools/Apps/Consumes.lua", "Libs/BiSTheme/DeckAct.lua" }, wait = ST.CONSUMES_WAIT, Stage = function() return ST.Consumes("gcd") end },
  { id = "consumes-oil", title = "Consumes: the oil going on", probe = true,
    caption = "Consumes: the weapon oil's chip half full, the seconds of its cast left on it.",
    files = { "Tools/Apps/Consumes.lua", "Libs/BiSTheme/DeckAct.lua" }, wait = ST.CONSUMES_WAIT, Stage = function() return ST.Consumes("oil") end },
  { id = "consumes-eat", title = "Consumes: eating, 7 seconds to Well Fed", probe = true,
    caption = "Consumes: the food's chip counting EAT 7 down to Well Fed.",
    files = { "Tools/Apps/Consumes.lua", "Libs/BiSTheme/DeckAct.lua" }, wait = ST.CONSUMES_WAIT, Stage = function() return ST.Consumes("eat") end },
}

--- The list for BiS Studio: copies of the words, the real functions (each Clear is ST.Clear).
function ST.Shots()
  local out = {}
  for _, s in ipairs(ST.SHOTS) do
    local files = {}
    for i, f in ipairs(s.files) do files[i] = f end
    out[#out + 1] = { id = s.id, title = s.title, caption = s.caption, files = files, wait = s.wait, probe = s.probe,
                      Stage = s.Stage, Clear = ST.Clear }
  end
  if ST.Phone then for _, s in ipairs(ST.Phone.Shots()) do out[#out + 1] = s end end      -- (every page of the phone)
  return out
end
