-- dev/apps/consumes.lua - the consumes app (Arn's pick A, 15 Dec 2026): your class + spec's list, each row on you / missing / low,
-- USE on a missing one you carry, SPEC / AUTO, the last look in a fight, the card in a raid, secrets.
return function(H)
  local ok, NS, R, W, Dk = H.ok, H.NS, H.R, H.W, H.Dk
  local C, CD = NS.Consumes, NS.ConsumesData
  local def = H.Page("consumes")
  local p = def.page
  local db = R:DBFor(R:Get("consumes"))
  local G = _G
  local keep = { cls = G.UnitClass, guid = G.UnitGUID, lvl = G.UnitLevel, raid = G.IsInRaid, inst = G.IsInInstance, tabs = G.GetNumTalentTabs,
    nt = G.GetNumTalents, ti = G.GetTalentInfo, gis = G.GetItemSpell, gic = G.GetItemCount, we = G.GetWeaponEnchantInfo, ua = G.C_UnitAuras,
    ci = G.C_Item, is = G.issecretvalue, gt = G.GetTime, combat = W.combat, spec = db.spec }
  local clock = 1000
  local cls, points = "SHAMAN", { 0, 5, 31 }
  local spells, auras, bags, weapon, fed, lvl, raid = {}, {}, {}, nil, nil, 60, false
  local ench = 2625                                   -- (the enchant on the main hand: Lesser Mana Oil)
  G.GetTime = function() return clock end
  G.UnitClass = function() return cls:lower(), cls end
  G.UnitGUID = function() return "Player-1-00000001" end
  G.UnitLevel = function() return lvl end
  G.IsInRaid = function() return raid end
  G.IsInInstance = function() return false, "none" end
  G.GetNumTalentTabs = function() return 3 end
  G.GetNumTalents = function() return 1 end
  G.GetTalentInfo = function(t) return "talent", nil, 1, 1, points[t], 5 end
  G.C_Item = { GetItemSpell = function(id) local s = spells[id] if s then return "spell", s end end,
    GetItemCount = function(id) return bags[id] or 0 end, RequestLoadItemDataByID = function() end }
  G.GetWeaponEnchantInfo = function() if weapon then return true, weapon * 1000, 0, ench, false end return false end
  G.C_UnitAuras = {
    GetPlayerAuraBySpellID = function(sid) if W.combat then return nil end local left = auras[sid] return left and { expirationTime = clock + left, spellId = sid } or nil end,
    GetAuraDataBySpellName = function(_, n) if W.combat then return nil end return n == "Well Fed" and fed and { expirationTime = clock + fed } or nil end,
  }
  local function id(k) return CD.I[k][1] end
  for k in pairs(CD.I) do spells[id(k)] = id(k) + 1000000 end
  local function on(k, left) auras[id(k) + 1000000] = left end
  local function find(words) for _, r in ipairs(p.rows(1)) do if not r.head and r.text:find(words, 1, true) then return r end end end
  local function fresh() clock = clock + 1 C.kept = nil end
  db.spec = nil
  C.spells, C.kept, C.plainLook = {}, nil, nil

  -- every list the bot has, every item known
  local n = 0
  for key, list in pairs(CD.LISTS) do
    n = n + 1
    for _, row in ipairs(list) do
      for _, k in ipairs(row[3]) do ok(CD.I[k] ~= nil, ("%s: item %s is in the book"):format(key, k)) end
    end
  end
  ok(n == 18, "all 18 class and spec lists (the bot's menu)", n)
  for tok, picks in pairs(CD.PICKS) do
    for _, sp in ipairs(picks) do ok(CD.LISTS[CD.CLASS[tok] .. "|" .. sp], "a list for " .. tok .. " " .. sp) end
  end
  for _, tok in ipairs({ "ROGUE", "HUNTER", "MAGE", "WARLOCK" }) do ok(CD.LISTS[CD.CLASS[tok]], "one list for " .. tok) end

  -- the spec from the talents: Resto (31 points in the third tab)
  ok(C.Title(db) == "Shaman - Resto" and select(2, C.Spec(db)) == "talents", "a shaman with 31 points in Restoration: Resto", C.Title(db))
  points = { 31, 5, 0 }
  ok(C.Spec(db) == "Elemental", "31 in the first tab: Elemental")
  points = { 0, 0, 0 }
  ok(C.Spec(db) == "Resto" and select(2, C.Spec(db)) == "guess", "no points: the class's first list, said to be a guess")
  points = { 0, 5, 31 }
  do -- FOREVER (28 Dec 2026): GetTalentInfo answers nothing, the class tree does; a new player got the first list
    local S, T, tabs = G.C_SpecializationInfo, G.C_Traits, G.GetNumTalentTabs
    local spent, asked = { [71] = 3, [72] = 0, [73] = 14 }, 0
    G.GetNumTalentTabs = function() return 0 end
    G.C_SpecializationInfo = { GetActiveSpecGroup = function() return 2 end, GetCombatConfigIDForSpecGroup = function(g) return g == 2 and 55 or nil end }
    G.C_Traits = { GetConfigInfo = function(c) return c == 55 and { treeIDs = { 9 } } or nil end,
      GetGroupDisplayInfoByTreeID = function(t) asked = asked + 1 return t == 9 and { { groupID = 73, orderIndex = 3 }, { groupID = 71, orderIndex = 1 }, { groupID = 72, orderIndex = 2 } } or nil end,
      GetGroupCurrencyInfo = function(c, ids) local o = {} for _, i in ipairs(ids) do o[#o + 1] = { traitNodeGroupID = i, currencyInfos = { { spent = spent[i] } } } end return o end }
    C.points = nil
    ok(C.Spec(db) == "Resto" and select(2, C.Spec(db)) == "talents", "Forever: 14 points in the third group, by its place and not by the list's order", C.Spec(db))
    ok(asked == 1, "two asks in a row look once", asked)
    spent = { [71] = 20, [72] = 0, [73] = 14 }
    clock = clock + C.POINTS_FOR + 1
    ok(C.Spec(db) == "Elemental", "and a changed talent is seen a moment later")
    spent = { [71] = 0, [72] = 0, [73] = 0 } C.points = nil
    ok(select(2, C.Spec(db)) == "guess", "level 9, no points: a guess, said so")
    spent = { [71] = 5, [72] = 5, [73] = 0 } C.points = nil
    ok(C.TalentSpec("SHAMAN") == nil, "a tie: not known")
    spent = { [71] = 0, [72] = 0, [73] = 14 } C.points = nil
    ok(NS.Jobs.ROLE[C.TalentSpec("SHAMAN")] == "HEALER", "so Jobs goes as a healer")
    -- the list for somebody else's buttons (API version 30, for BiS Healing's consumes row)
    local L = BiSToolsAPI.Consumes()
    local list = C.List(db)
    ok(BiSToolsAPI.version >= 30 and #L == #list and L.spec == "Resto" and L.guess == false, "API: my list, row for row", L and #L)
    local same, cheaper = true, false
    for i, row in ipairs(list) do
      if L[i].ids[1] ~= C.Item(row[3][1]) or L[i].kind ~= row[2] or L[i].need ~= C.Need(row) or not L[i].name then same = false end
      if #L[i].ids > #row[3] then cheaper = true end
    end
    ok(same and cheaper, "each with its items best first, the cheaper ones after, and a night's amount")
    L[1].ids[1] = 0
    ok(BiSToolsAPI.Consumes()[1].ids[1] ~= 0, "a copy: nobody changes our list")
    do -- what you carry, what is on you, and the ways it can go wrong
      bags[id("mana")] = 8 on("wisdom", 6120) fresh()
      L = BiSToolsAPI.Consumes()
      local twice, sums, flask, carried = false, true, nil, 0
      for _, r in ipairs(L) do
        local met, sum = {}, 0
        for _, i in ipairs(r.ids) do if met[i] then twice = true end met[i] = true sum = sum + (bags[i] or 0) end
        if r.have ~= sum then sums = false end
        carried = carried + r.have
        if met[id("wisdom")] then flask = r end
      end
      ok(not twice and sums and carried >= 8, "no item twice in a row, and how many you carry of it", carried)
      ok(flask and flask.on == "on" and math.abs(flask.left - 6120) < 3, "the flask on you, with its time", flask and flask.left)
      bags[id("mana")] = nil on("wisdom", nil) fresh()
      local lookFn = C.Look
      C.Look = function() error("a bad day") end
      local none, why = BiSToolsAPI.Consumes()
      ok(none == nil and why == "broke", "ours breaks: they get nothing, not our error", why)
      C.Look = lookFn
      spent = { [71] = 0, [72] = 0, [73] = 0 } C.points = nil
      ok(BiSToolsAPI.Consumes().guess == true, "your spec only guessed: said so")
      -- the groups stand by their place, whatever their numbers; two in one place by number
      spent = { [71] = 20, [72] = 0, [73] = 0 } C.points = nil
      local T2, shownFn, spentFn = G.C_Traits, G.C_Traits.GetGroupDisplayInfoByTreeID, G.C_Traits.GetGroupCurrencyInfo
      T2.GetGroupDisplayInfoByTreeID = function() return { { groupID = 71, orderIndex = 3 }, { groupID = 72, orderIndex = 2 }, { groupID = 73, orderIndex = 1 } } end
      ok(C.Points()[3] == 20 and C.TalentSpec("SHAMAN") == "Resto", "the third place holds the smallest number: still the third", table.concat(C.Points(), " "))
      T2.GetGroupDisplayInfoByTreeID = function() return { { groupID = 73, orderIndex = 1 }, { groupID = 72, orderIndex = 1 }, { groupID = 71, orderIndex = 1 } } end
      ok(C.Points()[1] == 20, "no places told: by number", table.concat(C.Points(), " "))
      T2.GetGroupDisplayInfoByTreeID = shownFn
      local isFn = G.issecretvalue
      G.issecretvalue = function(v) return v == 999 end
      spent = { [71] = 999, [72] = 0, [73] = 14 }
      ok(C.Points()[1] == 0 and C.Points()[3] == 14, "a number the game hides is not counted", C.Points()[1])
      G.issecretvalue, spent = isFn, { [71] = 0, [72] = 0, [73] = 14 }
      -- the tree answers nothing: the old clients' way still does
      G.GetNumTalentTabs = function() return 3 end
      T2.GetGroupDisplayInfoByTreeID = function() return {} end C.points = nil
      ok(C.TalentSpec("SHAMAN") == "Resto", "an empty tree: the old way", C.TalentSpec("SHAMAN"))
      T2.GetGroupDisplayInfoByTreeID, T2.GetGroupCurrencyInfo = shownFn, function() return nil end C.points = nil
      ok(C.TalentSpec("SHAMAN") == "Resto", "no points told: the old way", C.TalentSpec("SHAMAN"))
      T2.GetGroupCurrencyInfo = spentFn
      -- a look that carries a later time than now is not kept
      C.points = { at = clock + 500, p = { 40, 0, 0 } }
      ok(C.TalentSpec("SHAMAN") == "Resto", "a look from another clock: looked again", C.TalentSpec("SHAMAN"))
    end
    G.C_SpecializationInfo, G.C_Traits, G.GetNumTalentTabs, C.points = S, T, tabs, nil
  end

  -- nothing on, nothing carried: every row a red cross
  fresh()
  local look = C.Look(db)
  local _, _, off = C.Tally(look)
  ok(off == #look.list and #look.list == 10, "nothing on you, nothing in your bags: all 10 missing", off)
  local flask = find("Flask of Distilled Wisdom")
  ok(flask and flask.state == "off" and flask.right == "MISSING" and flask.ink == "red" and not flask.act, "the flask: red cross, MISSING, no USE (none carried)")
  -- THE PAINTED ICONS (Arn, 22 Dec: "werent we going to put icons on these consumes the ones we painted")
  ok(flask.pic == "Interface\\AddOns\\BiSTools\\Media\\Icons\\" .. id("wisdom"), "the flask: its painted icon", flask.pic)
  local plain = find("Gizzard Gum")
  do -- not painted: the game's own picture of it, never a red cross that looks like a broken one (25 Dec)
    local I = rawget(_G, "C_Item") or {}
    local real, none = I.GetItemIconByID, false
    _G.C_Item = I
    I.GetItemIconByID = function(i) if none == "?" then return 134400 elseif none then return nil end return 100000 + i end
    plain = find("Gizzard Gum")
    ok(plain and plain.pic == 100000 + id("gizzard"), "a consumable not painted: the game's own icon", plain and plain.pic)
    ok(find("Flask of Distilled Wisdom").pic == flask.pic, "ours goes before it")
    none = "?" ok(find("Gizzard Gum").pic == C.ICON.off, "the game has only its question mark: the mark")
    none = true ok(find("Gizzard Gum").pic == C.ICON.off, "nobody has one: the mark")
    I.GetItemIconByID = real
  end
  -- ANY LEVEL (Arn, 22 Dec: "mageblood will show all levels of the elixir"); Mongoose for crit
  ok(find("Mageblood Elixir, any level") and find("Cleric's Elixir, any level"), "missing: Mageblood and Cleric's said without a level")
  ok(find("Mongoose, Sages or Whale (crit)").pic:find("Icons\\" .. id("mongoose"), 1, true), "the crit row: Mongoose first, its painted icon")
  -- FOOD COUNTS ITS 10 SECONDS (Arn, 21 Dec: "an indicator that I'm eating food and the 10 seconds I need to wait for the buff")
  bags[id("tea")] = 2 fresh()
  local tea = find("Sage's Tea")
  ok(tea.act and tea.act.word == "USE" and tea.act.eat == 10 and C.EAT == 10, "food missing, carried: USE, and its chip counts the 10 s of eating", tea.act and tostring(tea.act.eat))
  bags[id("tea")] = nil fresh()
  local heads = {}
  for _, r in ipairs(p.rows(1)) do if r.head then heads[#heads + 1] = r.text end end
  ok(table.concat(heads, ",") == "FLASK & ELIXIRS,FOOD & EXTRAS,WEAPON,IN YOUR BAGS", "grouped as sketch A", table.concat(heads, ","))
  ok(find("Major Mana Potion").right == "NONE" and find("Major Mana Potion").ink == "red", "a potion: NONE in your bags, red")

  -- on you, low, carried
  on("wisdom", 6120) on("mageblood", 80) on("cleric", 2280)
  bags[id("mana")], bags[id("whale")], bags[id("manaoil")] = 8, 4, 2
  fed, weapon = 720, 1440
  fresh()
  flask = find("Flask of Distilled Wisdom")
  ok(flask.state == "on" and flask.right == "1 h 42 m" and flask.ink == "good", "the flask on you: green tick, its time", flask.right)
  local mb = find("Mageblood Elixir")
  ok(mb.state == "low" and mb.right == "1 m 20 s" and mb.ink == "gold", "under 2 minutes: orange, its seconds", mb.right)
  local crit = find("Mongoose, Sages or Whale")
  ok(crit.state == "off" and crit.right == "IN BAGS 4" and crit.ink == "gold" and crit.act and crit.act.item == "item:" .. id("whale"), "Mongoose, Sages or Whale: not on you, carried: IN BAGS 4, amber, USE the one you carry", crit.right)
  ok(Dk.IsSecure(crit.act), "USE is a secure button")
  ok(crit.act.eat == nil, "an elixir: no eating countdown on its chip")
  ok(find("Sage's Tea").state == "on" and find("Sage's Tea").right == "12 m", "any Well Fed counts for the food")
  ok(find("Lesser Mana Oil").state == "on" and find("Lesser Mana Oil").right == "24 m", "the oil on the weapon: its time")
  ok(find("Major Mana Potion").right == "x8" and find("Major Mana Potion").state == "on", "a potion carried: x8, green")
  on("whale", 1800)
  fresh()
  ok(find("Mongoose, Sages or Whale").state == "on" and not find("Mongoose, Sages or Whale").act, "either one on: green, no USE")
  -- an oil running low: USE puts it on the weapon in one press
  weapon = 50
  fresh()
  local oil = find("Lesser Mana Oil")
  ok(oil.state == "low" and oil.act and oil.act.macro == "/use item:" .. id("manaoil") .. "\n/use 16", "the oil low: USE = the oil, then the main hand", oil.act and oil.act.macro)
  weapon = 1440
  fresh()
  -- ONE CLICK = THE OIL ON THE WEAPON (Arn, 15 Dec): USE stays on the oil's row whenever you carry one
  oil = find("Lesser Mana Oil")
  ok(oil.state == "on" and oil.act and oil.act.macro == "/use item:" .. id("manaoil") .. "\n/use 16", "the oil on, 24 m left, carried: USE still there", oil.right)
  ench = 5                                            -- Flametongue 1 (a shaman's own imbue) - not the oil
  fresh()
  oil = find("Lesser Mana Oil")
  ok(oil.state == "off" and oil.right:find("IN BAGS", 1, true) and oil.act and oil.tip:find("Another enchant", 1, true), "an imbue on the weapon: the oil IN BAGS, USE puts it over", oil.right)
  -- AN OIL BESIDE AN IMBUE (Arn's shot, 21 Dec: Lesser Mana Oil 30 min and Windfury 49 min on one dagger; the enchant answer
  -- names the imbue only): the weapon's own tooltip lists the oil - on, its time from there
  local tips, keepTI = nil, G.C_TooltipInfo
  G.C_TooltipInfo = { GetInventoryItem = function(u, slot) if u == "player" and slot == 16 and tips then
    local out = { lines = {} } for i, s in ipairs(tips) do out.lines[i] = { leftText = s } end return out end end }
  tips = { "Gift of the Elven Magi", "Soulbound", "Enchanted: Insight", "|cff00ff00Lesser Mana Oil (30 min)|r", "Windfury 4 (49 min)" }
  fresh()
  oil = find("Lesser Mana Oil")
  ok(oil.state == "on" and oil.right == "30 m" and not oil.tip:find("Another enchant", 1, true), "an oil beside an imbue: the tooltip says it is on, 30 m", oil.right)
  tips = { "Gift of the Elven Magi", "Lesser Mana Oil (1 min)", "Windfury 4 (49 min)" }
  fresh() ok(find("Lesser Mana Oil").state == "low", "under 2 minutes there: orange")
  tips = { "Gift of the Elven Magi", "Lesser Mana Oil Extra (30 min)", "Windfury 4 (49 min)" }
  fresh() ok(find("Lesser Mana Oil").state == "off", "only the oil's own name counts, not a longer one")
  tips = { "Gift of the Elven Magi", "Windfury 4 (49 min)" }
  fresh() ok(find("Lesser Mana Oil").state == "off", "only the imbue in the tooltip: the oil missing")
  G.C_TooltipInfo = keepTI
  local known = CD.ENCH.manaoil                       -- (a row none of whose items' enchant ids we know: any enchant counts)
  CD.ENCH.manaoil = nil
  fresh()
  ok(find("Lesser Mana Oil").state == "on", "an item with no enchant id on file: any enchant counts")
  CD.ENCH.manaoil = known
  ench = nil                                          -- (a client that does not say which: any enchant counts, as before)
  fresh()
  ok(find("Lesser Mana Oil").state == "on", "no enchant id told: on")
  ench = 2624                                         -- Minor Mana Oil: only with the setting
  fresh()
  ok(find("Lesser Mana Oil").state == "off", "a Minor Mana Oil on, the setting off: not counted")
  db.cheap = true
  fresh()
  ok(find("Minor Mana Oil") and find("Minor Mana Oil").state == "on", "the setting on: the Minor Mana Oil counts, named")
  db.cheap, ench = nil, 2625
  local bagsWas = bags[id("manaoil")]
  bags[id("manaoil")] = 0
  fresh()
  ok(find("Lesser Mana Oil").state == "on" and not find("Lesser Mana Oil").act, "no oil carried: no USE")
  bags[id("manaoil")] = bagsWas
  fresh()
  local kreegsWas = bags[id("kreegs")]
  bags[id("kreegs")] = 4 fresh()
  local b = p.boxes(1)
  local on2, low2, off2, bags2 = C.Tally(C.Look(db))
  local red, amber = 0, 0
  for _, r in ipairs(p.rows(1)) do if r.right == "MISSING" then red = red + 1 elseif type(r.right) == "string" and r.right:find("^IN BAGS %d") then amber = amber + 1 end end
  ok(b[1][2] == on2 and b[2][2] == low2 and b[3][2] == bags2 and b[4][2] == off2 - bags2 and b[4][3] == "red", "the boxes: on you, low, in your bags, missing")
  ok(bags2 > 0 and amber == bags2 and off2 - bags2 >= red and red > 0, "what you carry is never called missing: the boxes and the rows agree", amber .. " " .. bags2 .. " " .. red)
  do
    local seen, ys = 0, {}
    for _, o in ipairs(BiSTheme.DeckLayout({ kind = "page", boxes = 4, tabs = 2, rows = 12, keys = 3, say = true, apps = 12 }, 260, 462, {})) do
      if o.kind == "box" then seen = seen + 1 ys[o.y] = true end
    end
    local lines = 0 for _ in pairs(ys) do lines = lines + 1 end
    ok(seen == 4 and lines == 1, "four boxes, side by side on his phone", seen .. " in " .. lines)
  end
  bags[id("kreegs")] = kreegsWas fresh()

  -- CHEAPER ONES COUNT (Arn, 15 Dec: "setting allow some of the cheaper ones" - a Lesser Mageblood Elixir on him)
  on("mageblood", nil) auras[CD.I.lessmageblood[1] + 1000000] = 2700
  spells[CD.I.lessmageblood[1]] = CD.I.lessmageblood[1] + 1000000
  fresh()
  -- (since 22 Dec, Arn: "mageblood will show all levels of the elixir": Mageblood counts at ANY level, the setting off too)
  local lm = find("Lesser Mageblood")
  ok(lm and lm.state == "on" and lm.right == "45 m" and lm.tip:find("Greater Mageblood Elixir", 1, true), "the setting off: a Lesser Mageblood counts all the same (any level), the row names it", lm and lm.right)
  ok(lm.pic:find("Icons\\" .. id("mageblood"), 1, true), "a Lesser on (not painted): the row's own painted Mageblood icon")
  local opt = R:Get("consumes").options[1]
  ok(opt.label == "cheaper ones count" and opt.get(db) == false, "the setting, off to start")
  opt.set(db, true)
  bags[13443] = 5
  fresh()
  ok(find("Major Mana Potion") and find("Major Mana Potion").right == "x13", "Major 8 + Superior 5 = x13")
  bags[id("mana")] = 0
  fresh()
  ok(find("Superior Mana Potion") and find("Superior Mana Potion").right == "x5", "only the Superior left: the row names it")
  db.cheap = nil                                      -- (changed behind its back, the same second: the look is not the old one)
  ok(find("Superior Mana Potion") == nil and find("Major Mana Potion").right == "NONE", "the same second, the setting off: looked again")
  opt.set(db, false)
  fresh()
  ok(find("Major Mana Potion").right == "NONE" and find("Lesser Mageblood").state == "on", "off again: only the list's own count (Mageblood any level still)")
  bags[id("mana")], bags[13443] = 8, nil
  auras[CD.I.lessmageblood[1] + 1000000] = nil
  on("mageblood", 80)
  fresh()

  -- SPEC / AUTO
  ok(#p.keys(1) == 2 and p.keys(1)[1].word == "SPEC" and p.keys(1)[2].word == "AH", "SPEC (and AH: something low), while the talents decide")
  p.keys(1)[1].fn()
  ok(C.Spec(db) == "Enhancement" and db.spec["Player-1-00000001"] == "Enhancement" and p.kicker() == "Shaman - Enhancement, your pick" and not p.say(1), "SPEC: the next list, kept for this character, said once", p.kicker())
  ok(p.keys(1)[2] and p.keys(1)[2].word == "AUTO", "then AUTO")
  p.keys(1)[2].fn()
  ok(C.Spec(db) == "Resto" and db.spec["Player-1-00000001"] == nil, "AUTO: back to the talents")
  H.S("consumes spec ele")
  ok(C.Spec(db) == "Elemental", "/bist consumes spec ele")
  H.S("consumes spec auto")
  ok(C.Spec(db) == "Resto", "/bist consumes spec auto")

  -- in a fight: the last look, dimmed, still counting down
  fresh()
  C.Look(db)
  W.combat = true
  clock = clock + 30
  C.kept = nil
  flask = find("Flask of Distilled Wisdom")
  ok(flask.ink == "dim" and flask.state == "on" and flask.right == "1 h 41 m" and p.say(1):find("fight", 1, true), "in a fight: the last look, dimmed, the time still running", flask.right)
  ok(not find("Mongoose, Sages or Whale").act, "no USE in a fight")
  weapon = 50                                         -- (the weapon's enchant still answers in a fight: low, an oil carried)
  C.kept = nil
  ok(find("Lesser Mana Oil").state == "low" and not find("Lesser Mana Oil").act, "the oil low in a fight: orange, but no USE")
  weapon = 1440
  ok(def.card.prio() == nil, "no card in a fight")
  W.combat = keep.combat

  -- the card: top level, in a raid, something missing
  on("cleric", nil)
  fresh()
  ok(def.card.prio() == nil, "not in a raid: no card")
  raid = true
  ok(def.card.prio() == 6 and def.card.lines()[3] == "4 not on you" and def.card.lines().hot and #def.card.lines().list == 3, "in a raid with 4 missing (cleric, Kreeg's, the gum, the rune): the card says so, three named", def.card.lines()[3])
  lvl = 59
  ok(def.card.prio() == nil, "under the top level: no card")
  lvl, raid = 60, false

  -- a class with one list, a class with none known yet
  cls = "MAGE"
  fresh()
  ok(C.Title(db) == "Mage" and #p.keys(1) == 1 and p.keys(1)[1].word == "AH" and find("Flask of Supreme Power"), "a mage: one list, no SPEC key")
  cls = "NOPE"
  fresh()
  ok(#p.rows(1) == 0 and p.text(1):find("class", 1, true), "no class yet: says so")
  cls = "SHAMAN"

  -- AH: LOOK IT UP AT THE AUCTION HOUSE (Arn, 22 Dec: "a button there to search auction house like flipper"). Nothing spends gold.
  local ahKeep = { tsm = rawget(G, "TSM_API"), ahf = rawget(G, "AuctionHouseFrame"), ins = rawget(G, "ChatEdit_InsertLink"),
    focus = rawget(G, "GetCurrentKeyBoardFocus"), chat = rawget(G, "ChatEdit_GetActiveWindow"), af = rawget(G, "AuctionFrame"),
    bn = rawget(G, "BrowseName"), abs = rawget(G, "AuctionFrameBrowse_Search"), cah = rawget(G, "C_AuctionHouse"),
    pab = rawget(G, "PlaceAuctionBid"), sa = rawget(G, "StartAuction"), cheap = db.cheap }
  local spent = 0
  local function nope() spent = spent + 1 end
  G.C_AuctionHouse = { PlaceBid = nope, StartCommoditiesPurchase = nope, ConfirmCommoditiesPurchase = nope, PostItem = nope, PostCommodity = nope }
  G.PlaceAuctionBid, G.StartAuction = nope, nope
  local links = {}
  G.ChatEdit_InsertLink = function(l) links[#links + 1] = l return false end      -- (the chat box shut: the game's answer is false)
  G.TSM_API, G.AuctionHouseFrame, G.GetCurrentKeyBoardFocus, G.ChatEdit_GetActiveWindow = nil, nil, nil, nil
  local function key(word) for _, k in ipairs(p.keys(1)) do if k.word == word then return k end end end
  local function chips() local n = 0 for _, r in ipairs(p.rows(1)) do if r.act and r.act.word == "AH" and r.verb == "AH" then n = n + 1 end end return n end
  local function chip(words) local r = find(words) return r and r.act and r.act.word == "AH" and r.verb == "AH" and r.act or nil end
  local function rowOf(k) for _, r in ipairs(C.List(db)) do if r[3][1] == k then return r end end end
  C.said, C.ahNext = nil, 0
  fresh()

  -- the words: one item = its name, exact; every level = the words they share; nothing worth searching = each by its name
  local w, ex = C.AHWords({ "mageblood", "lessmageblood", "minormageblood" })
  ok(w == "Mageblood Elixir" and ex == false, "every mageblood level: 'Mageblood Elixir', not exact", w)
  ok(C.AHWords({ "cleric", "clericmid", "lesscleric" }) == "Cleric's Elixir", "every cleric's level: 'Cleric's Elixir'", C.AHWords({ "cleric", "clericmid", "lesscleric" }))
  w, ex = C.AHWords({ "wisdom" })
  ok(w == "Flask of Distilled Wisdom" and ex == true, "one item: its name, exact", w)
  ok(C.AHWords({ "sages", "whale" }) == nil, "Sages and Whale share only 'Elixir of': too common")
  ok(C.AHWords({ "darkrune", "demonic" }) == nil, "the runes share one word: 'Rune' alone would find Runecloth")
  local critRow = rowOf("mongoose")                   -- (22 Dec, Arn: Mongoose first in the crit row)
  local items = C.AHItems(critRow, false)
  ok(#items == #critRow[3] and items[1].words == "Elixir of the Mongoose" and items[1].exact and items[2].words == "Elixir of Sages" and items[3].words == "Elixir of the Whale",
    "the crit row: each elixir by its own name, exact", #items)
  ok(C.AHItems(rowOf("mageblood"), true)[1].words == "Mageblood" and C.AHItems(rowOf("mageblood"), false)[1].exact == false,
    "the mageblood row: the one word 'Mageblood', every size, setting on or off (Arn, 22 Dec: \"only search mageblood\")")
  local wanted = C.Wanted(db)
  ok(#wanted >= 4, "rows missing or low to look up", #wanted)

  -- the auction house shut: no chips, the key says so
  ok(chips() == 0, "the auction house shut: no AH chip on any row")
  G.AuctionHouseFrame = { IsShown = function() return false end }                 -- (the game's window made, not shown)
  fresh()
  ok(chips() == 0 and key("AH"), "its window made but hidden: still shut; the AH key is there (something missing)")
  key("AH").fn()
  ok(p.say(1) == "OPEN THE AUCTION HOUSE FIRST" and #links == 0, "AH with the auction house shut: says so on the last line", p.say(1))
  clock = clock + C.SAID_FOR + 1 C.kept = nil
  ok(p.say(1) ~= "OPEN THE AUCTION HOUSE FIRST", "the words go after a few seconds")

  -- the game's own window: the words in its search bar, then its search
  local typed, searched, shown = nil, 0, true
  G.AuctionHouseFrame = { IsShown = function() return shown end,
    SearchBar = { SearchBox = { SetText = function(_, t) typed = t end }, StartSearch = function() searched = searched + 1 end } }
  fresh()
  ok(chips() == #wanted, "the auction house open: an AH chip on every row missing or low you do not carry", chips())
  chip("Kreeg's").fn()
  ok(typed == "Kreeg's Stout Beatdown" and searched == 1 and #links == 0, "a row's AH: its name in the game's search bar, searched", typed)
  ok(p.say(1) == "LOOKED UP: KREEG'S STOUT BEATDOWN", "and says so", p.say(1))
  key("AH").fn()
  ok(typed == C.AHItems(wanted[1], false)[1].words and searched == 2 and p.say(1):find("1 OF " .. #wanted, 1, true), "the AH key: the first missing", p.say(1))
  key("AH").fn()
  ok(typed == C.AHItems(wanted[2], false)[1].words and p.say(1):find("2 OF " .. #wanted, 1, true), "again: the next one", typed)
  db.cheap = true fresh()
  chip("Mageblood").fn()
  ok(typed == "Mageblood", "the mageblood row: every size in one search, the game's window too", typed)
  db.cheap = nil fresh()
  -- the old window (UNVERIFIED on Forever): its name box, its search
  shown = false
  local oldTyped, oldSearched = nil, 0
  G.AuctionFrame = { IsShown = function() return true end }
  G.BrowseName = { SetText = function(_, t) oldTyped = t end }
  G.AuctionFrameBrowse_Search = function() oldSearched = oldSearched + 1 end
  chip("Kreeg's").fn()
  ok(oldTyped == "Kreeg's Stout Beatdown" and oldSearched == 1, "the old window: its name box, its search", oldTyped)
  G.AuctionFrame, G.BrowseName, G.AuctionFrameBrowse_Search = ahKeep.af, ahKeep.bn, ahKeep.abs

  -- TSM's window, no search box to type in: the item's link (TSM's own shift-click: its Browse tab searches that item)
  local tsmUp = true
  G.TSM_API = { IsUIVisible = function(ui) if ui ~= "AUCTION" and ui ~= "CRAFTING" then error("Invalid uiName") end return tsmUp end }
  fresh()
  ok(chips() == #wanted, "TSM's auction window up: the chips")
  chip("Kreeg's").fn()
  ok(links[#links] == "item:" .. id("kreegs") and #links == 1, "TSM, no box: the link", links[#links])
  -- TSM's empty search box, the one you type in, inside a TSM window: everything at once, then its Enter
  local win, pageF = {}, {}
  G[tostring(win)] = win
  pageF.GetParent = function() return win end
  win.GetParent = function() return nil end
  local boxText, changed, entered, boxName, numeric = "", nil, 0, nil, false
  local scripts = { OnTextChanged = function(self, user) changed = { self, user } end, OnEnterPressed = function() entered = entered + 1 end }
  local box = { GetObjectType = function() return "EditBox" end, IsVisible = function() return true end, IsMultiLine = function() return false end,
    IsNumeric = function() return numeric end, GetName = function() return boxName end, GetText = function() return boxText end,
    SetText = function(_, t) boxText = t end, GetParent = function() return pageF end, GetScript = function(_, name) return scripts[name] end }
  local focus = box
  G.GetCurrentKeyBoardFocus = function() return focus end
  G.ChatEdit_GetActiveWindow = function() return nil end
  local want = {}
  for _, r in ipairs(wanted) do for _, it in ipairs(C.AHItems(r, false)) do want[#want + 1] = it.words .. (it.exact and "/exact" or "") end end
  key("AH").fn()
  ok(boxText == table.concat(want, ";") and boxText:find("/exact", 1, true), "TSM's box: every missing one, ';' between, exact names", boxText)
  ok(changed and changed[1] == box and changed[2] == true and entered == 1 and #links == 1, "handed over as typed, then its Enter; no link")
  ok(p.say(1) == "SEARCHING " .. #want .. " AT ONCE", "says how many", p.say(1))
  db.cheap = true fresh()
  boxText = ""
  key("AH").fn()
  ok(boxText:find("Mageblood;", 1, true) and not boxText:find("Mageblood Elixir", 1, true), "every mageblood size: the word 'Mageblood', not exact (Arn, 22 Dec)", boxText)
  db.cheap = nil fresh()
  -- THE BOX KEPT (22 Dec, live: after a search TSM's box is not the one you type in any more): typed over, focused or not
  focus, boxText = nil, "Greater Mageblood Elixir/exact"
  chip("Mageblood").fn()
  ok(boxText == "Mageblood" and entered == 3 and p.say(1) == "LOOKED UP: MAGEBLOOD", "the box searched before: used again, its old words replaced", boxText)
  box.IsVisible = function() return false end
  ok(NS.AH.TSMBox() == nil and NS.AH.box == nil, "that box gone from sight: forgotten") box.IsVisible = function() return true end
  -- words for every size and no box yet: a link would find one size only - says to click TSM's box
  local nLinks = #links
  chip("Mageblood").fn()
  ok(#links == nLinks and p.say(1) == "CLICK TSM'S SEARCH BOX, THEN AH", "every size, no box yet: no link, asks for a click", p.say(1))
  focus, boxText = box, ""
  -- never typed over: a box with words in it, a box outside TSM, the chat box, a named box, a number box, no box
  local function viaLink(why)
    local n = #links
    chip("Kreeg's").fn()
    ok(#links == n + 1 and links[#links] == "item:" .. id("kreegs"), why .. ": the link instead", boxText)
  end
  NS.AH.box = nil
  boxText = "linen" viaLink("a box with words in it") ok(boxText == "linen", "its words left alone")
  boxText = ""
  G[tostring(win)] = nil viaLink("a box outside a TSM window") ok(boxText == "", "left empty") G[tostring(win)] = win
  NS.AH.box = nil
  G.ChatEdit_GetActiveWindow = function() return box end viaLink("the chat box") G.ChatEdit_GetActiveWindow = function() return nil end
  boxName = "ChatFrame1EditBox" viaLink("a named box") boxName = nil
  numeric = true viaLink("a number box") numeric = false
  focus = nil viaLink("no box being typed in") focus = box
  NS.AH.box = nil
  ok(boxText == "", "none of them typed in")
  -- SEVERAL WITH NO BOX KNOWN (26 Dec, Arn's shot: one of two looked up): the link goes first, its words show which box is TSM's, then the whole list
  do
    local keepEnum, keepTimer, later = rawget(G, "EnumerateFrames"), G.C_Timer, nil
    local bad = { IsForbidden = function() return true end, GetObjectType = function() error("forbidden") end }
    local other = setmetatable({ GetText = function() return "linen" end }, { __index = box })
    local walk, slow = { bad, {}, other, box }, false
    G.EnumerateFrames = function(f) if slow then return nil end if not f then return walk[1] end for i, x in ipairs(walk) do if x == f then return walk[i + 1] end end end
    G.C_Timer = { After = function(_, fn) later = fn end }
    local list = { { id = 12359, words = "Thorium Bar", exact = true }, { id = 12363, words = "Arcane Crystal", exact = true } }
    local put = G.ChatEdit_InsertLink
    G.ChatEdit_InsertLink = function(l) links[#links + 1] = l boxText = "Thorium Bar/exact" return true end
    focus, NS.AH.box, boxText = nil, nil, ""
    local n = #links
    local o, how, c = NS.AH.Search(list)
    ok(o and how == "tsm" and c == 2 and #links == n + 1 and boxText == "Thorium Bar/exact;Arcane Crystal/exact", "both at once", boxText)
    boxText = "Thorium Bar/exact" o, how, c = NS.AH.Search(list) ok(how == "tsm" and #links == n + 1 and boxText:find(";", 1, true), "again: the box is known, no link")
    NS.AH.box, boxText = nil, "Arcane Crystal/exact" o, how = NS.AH.Search(list) ok(how == "tsm" and #links == n + 1, "a line looked up before: its words are enough to know the box")
    NS.AH.box, boxText, slow = nil, "", true o, how, c = NS.AH.Search(list) ok(how == "link" and c == 1 and later, "the words not there yet: one for now") slow = false later() ok(boxText:find("Crystal", 1, true), "and all of them a moment later", boxText)
    NS.AH.box, boxText = nil, "" ok(NS.AH.Spoken() == nil, "an empty box says nothing")
    boxText = "x/exact" G[tostring(win)] = nil ok(NS.AH.Spoken() == nil, "nor one outside TSM") G[tostring(win)] = win
    G.EnumerateFrames, G.C_Timer, G.ChatEdit_InsertLink = keepEnum, keepTimer, put
    focus, NS.AH.box, boxText = box, nil, ""
  end
  -- a box with no Enter to press: the words wait there
  scripts.OnEnterPressed = nil
  chip("Kreeg's").fn()
  ok(boxText == "Kreeg's Stout Beatdown/exact" and p.say(1):find("PRESS ENTER", 1, true), "no Enter to press: typed, says press Enter", p.say(1))
  -- TSM's window shut, the game's too
  tsmUp = false shown = false
  fresh()
  ok(chips() == 0, "both shut: no chips")
  G.TSM_API.IsUIVisible = function() error("Invalid usage of colon operator") end
  ok(pcall(key("AH").fn) and p.say(1) == "OPEN THE AUCTION HOUSE FIRST", "TSM answering with an error: shut, nothing thrown")
  -- the flipper's FIND, the same helper (21 Dec): the link, and the name in the game's bar
  shown, typed = true, nil
  local n0 = #links
  NS.Flipper.FindAtAH(4304)
  ok(typed == "Thick Leather" and links[n0 + 1] == "item:4304", "the flipper's FIND still: link + name", typed)
  -- in a fight: no chips
  W.combat = true C.kept = nil
  ok(chips() == 0, "in a fight: no AH chips")
  W.combat = keep.combat
  ok(spent == 0, "nothing bought, bid or posted")
  H.Paint("consumes", 1)
  G[tostring(win)] = nil
  G.TSM_API, G.AuctionHouseFrame, G.ChatEdit_InsertLink, G.GetCurrentKeyBoardFocus = ahKeep.tsm, ahKeep.ahf, ahKeep.ins, ahKeep.focus
  G.ChatEdit_GetActiveWindow, G.C_AuctionHouse, G.PlaceAuctionBid, G.StartAuction = ahKeep.chat, ahKeep.cah, ahKeep.pab, ahKeep.sa
  db.cheap, C.said, C.ahNext = ahKeep.cheap, nil, 0
  fresh()

  -- WHERE (Arn, 22 Dec: "maybe we can read what they read ... syndicator"): Syndicator's public API, shaped as it answers
  local bk = { syn = rawget(G, "Syndicator") }
  local syn, ready, asked = {}, true, 0
  local function char(name, realm, b, bank, mail) return { character = name, realmNormalized = realm, className = "SHAMAN", race = "Tauren", sex = 2,
    bags = b, bank = bank, mail = mail, equipped = 0, void = 0, auctions = 0 } end
  G.Syndicator = { API = {
    IsReady = function() return ready end,
    GetCurrentCharacter = function() return "Chainheal Ryangosling-forever" end,
    GetInventoryInfoByItemID = function(itemID, sameRealm, sameFaction)
      asked = asked + 1
      if syn[itemID] == "error" then error("Bad item") end
      local r = { characters = {}, guilds = {}, warband = { 0 } }
      for _, c in ipairs(syn[itemID] or {}) do r.characters[#r.characters + 1] = c end
      return r
    end,
  } }
  syn[id("kreegs")] = { char("Chainheal Ryangosling", "forever", 0, 0, 1) }
  syn[id("cleric")] = { char("Chainheal Ryangosling", "forever", 0, 4, 0), char("Innervate Alt", "forever", 2, 1, 0) }
  syn[id("mageblood")] = { char("Chainheal Ryangosling", "forever", 0, 2, 0) }
  C.whereKept = {}
  fresh()
  local kr, cl, mbr = find("Kreeg's"), find("Cleric's Elixir"), find("Mageblood")
  ok(kr.right == "IN MAIL 1" and kr.ink == "gold" and kr.tip:find("Syndicator: mail 1", 1, true), "missing, 1 in your mail: IN MAIL 1, amber", kr.right)
  ok(cl.right == "IN BANK 4" and cl.ink == "gold" and cl.tip:find("bank 4, alts: 3", 1, true), "missing, 4 in your bank: IN BANK 4; the alt's 3 in the tip", cl.tip)
  ok(mbr.right == "1 m 20 s  IN BANK 2" and mbr.ink == "gold", "low, 2 in the bank: its time and where", mbr.right)
  ok(find("Gizzard Gum").right == "MISSING" and find("Gizzard Gum").ink == "red", "nowhere: still red MISSING")
  local n0 = asked
  p.rows(1) p.rows(1)
  ok(asked == n0, "asked once a second: the same second asks Syndicator nothing more", asked - n0)
  local bankN, mailN = C.ShortIn(db)
  ok(bankN == 6 and mailN == 1, "the GET line knows before the bank opens: 4 cleric + 2 mageblood in the bank, 1 Kreeg's in the mail", bankN)
  local getRow = find("FROM BANK")
  ok(getRow and getRow.text == "GET 6 FROM BANK" and getRow.right == "1 NIGHT" and getRow.act.word == "GET", "the bank shut: GET 6 FROM BANK", getRow and getRow.text)
  ok(find("IN MAIL - OPEN YOUR MAILBOX") and find("IN MAIL - OPEN YOUR MAILBOX").text == "1 IN MAIL - OPEN YOUR MAILBOX", "and the mail line")
  ok(not key("GET"), "no GET key while the bank is shut")
  syn[id("cleric")][1].bank = 14 C.whereKept = {}
  ok(C.ShortIn(db) == 12, "only what is short counts: 10 of the 14 cleric + 2 mageblood", C.ShortIn(db))
  syn[id("cleric")][1].bank = 4 C.whereKept = {}
  getRow.act.fn()
  ok(p.say(1) == "OPEN YOUR BANK FIRST", "GET with the bank shut: says so", p.say(1))
  -- this character by its whole name (Forever: no realm)
  G.Syndicator.API.GetCurrentCharacter = function() return "Chainheal Ryangosling" end
  syn[id("cleric")] = { char("Chainheal Ryangosling", "", 0, 4, 0) }
  fresh() C.whereKept = {}
  ok(find("Cleric's Elixir").right == "IN BANK 4", "no realm: matched by the whole name")
  -- not ready, an error, nil, not there: the page as before
  ready = false fresh() C.whereKept = {}
  ok(find("Cleric's Elixir").right == "MISSING" and find("Cleric's Elixir").ink == "red" and not find("FROM BANK"), "Syndicator not ready: as before")
  ready = true syn[id("cleric")] = "error" fresh() C.whereKept = {}
  ok(pcall(p.rows, 1) and find("Cleric's Elixir").right == "MISSING", "Syndicator throwing: as before")
  G.Syndicator.API.GetInventoryInfoByItemID = function() return nil end
  fresh() C.whereKept = {}
  ok(find("Cleric's Elixir").right == "MISSING", "Syndicator answering nil: as before")
  G.Syndicator = nil fresh() C.whereKept = {}
  ok(find("Kreeg's").right == "MISSING" and not find("FROM BANK"), "no Syndicator: as before")

  -- GET CONSUMES (Arn, 22 Dec: "it gets the consume from my bank to my bags with a counter for it 10 of each 20 each etc")
  -- the client, as it behaves: a move lands only when the server says (a moment later); a split needs a free hand and leaves the
  -- slot locked till then; onto a full slot it would swap (counted, refused); a quiver refuses an elixir
  bk.cc, bk.cb, bk.en, bk.k, bk.nbs = rawget(G, "C_Container"), rawget(G, "C_Bank"), rawget(G, "Enum"), rawget(G, "Constants"), rawget(G, "NUM_BAG_SLOTS")
  bk.gci, bk.clr, bk.count = rawget(G, "GetCursorInfo"), rawget(G, "ClearCursor"), G.C_Item.GetItemCount
  local box, size, family = {}, { [0] = 16, [1] = 4, [2] = 4, [3] = 0, [4] = 0, [6] = 8, [7] = 8 }, { [2] = 1 }
  local hand, swaps, lag, refuse, lagBag, dropped = nil, 0, 0.1, false, 0, 0
  local function at(b, sl) box[b] = box[b] or {} return box[b][sl] end
  local function put(b, sl, i, n) box[b] = box[b] or {} box[b][sl] = (n and n > 0) and { id = i, n = n } or nil end
  local function inBags(i) local n = 0 for b = 0, 4 do for sl = 1, size[b] or 0 do local x = at(b, sl) if x and x.id == i then n = n + x.n end end end return n end
  local function inBank(i) local n = 0 for _, b in ipairs({ 6, 7 }) do for sl = 1, size[b] do local x = at(b, sl) if x and x.id == i then n = n + x.n end end end return n end
  G.NUM_BAG_SLOTS = 4
  G.Enum = setmetatable({ BankType = { Character = 0 } }, { __index = bk.en })
  local tabs = { 6, 7 }
  G.C_Bank = { FetchPurchasedBankTabIDs = function(kind) if kind == 0 then return tabs end end }
  G.C_Container = {
    GetContainerNumSlots = function(b) return size[b] or 0 end,
    GetContainerNumFreeSlots = function(b) local f = 0 for sl = 1, size[b] or 0 do if not at(b, sl) then f = f + 1 end end return f, family[b] or 0 end,
    GetContainerItemID = function(b, sl) local x = at(b, sl) return x and x.id or nil end,
    GetContainerItemInfo = function(b, sl) local x = at(b, sl) if not x then return nil end
      return { itemID = x.id, stackCount = x.n, isLocked = x.locked or false, hyperlink = "item:" .. x.id, quality = 1 } end,
    SplitContainerItem = function(b, sl, n)
      local x = at(b, sl)
      if hand or not x or x.locked or n < 1 or n >= x.n then return end
      x.locked, hand = true, { b = b, s = sl, id = x.id, n = n }
    end,
    PickupContainerItem = function(b, sl)
      local x = at(b, sl)
      if not hand then if x and not x.locked then x.locked, hand = true, { b = b, s = sl, id = x.id, n = x.n } end return end
      -- (onto a stack of the same thing with room: they become one; onto anything else it would swap)
      local joins = x and x.id == hand.id and not x.locked and x.n + hand.n <= 20
      if x and not joins then swaps = swaps + 1 return end
      if (family[b] or 0) ~= 0 or refuse == true then return end
      if type(refuse) == "number" and refuse > 0 then refuse = refuse - 1 return end
      local h = hand
      hand = nil
      G.C_Timer.After(lag, function()
        local src = at(h.b, h.s)
        if src then src.n, src.locked = src.n - h.n, false if src.n <= 0 then put(h.b, h.s, nil) end end
        -- (the bag's own update may come after the bank's: till then the slot looks empty, and a second item sent there is lost to a swap)
        local function lands()
          local y = at(b, sl)
          if y and joins and y.id == h.id and y.n + h.n <= 20 then y.n = y.n + h.n elseif y then dropped = dropped + 1 else put(b, sl, h.id, h.n) end
        end
        if lagBag > 0 then G.C_Timer.After(lagBag, lands) else lands() end
      end)
    end,
  }
  G.GetCursorInfo = function() if hand then return "item", hand.id end end
  G.ClearCursor = function() if hand then local x = at(hand.b, hand.s) if x then x.locked = false end hand = nil end end
  G.C_Item.GetItemCount = function(i) return inBags(i) end
  local function bankGo(dt, n) for _ = 1, n or 1 do W.runAfters(dt or 0.3) end end
  local function reset()
    box, hand, swaps, lag, refuse, lagBag, dropped = {}, nil, 0, 0.1, false, 0, 0
    put(0, 1, id("mana"), 8)
    put(6, 1, id("cleric"), 15) put(6, 2, id("wisdom"), 1) put(7, 3, id("mana"), 4)
    C.getting, db.get = nil, nil
  end
  reset()
  ok(table.concat(C.BankBags(), ",") == "6,7", "the bank: the tabs you bought (C_Bank)")
  tabs = {} ok(table.concat(C.BankBags(), ",") == "6,7,8,9,10,11", "no tabs told: after the bags and the reagent bag, six (TSM's way)")
  tabs = { 2, 6 } ok(table.concat(C.BankBags(), ",") == "6", "never one of your bags")
  tabs = { 6, 7 }
  ok(not key("GET") and C.bankOpen == false, "the bank shut: no GET key")
  H.fireAll("BANKFRAME_OPENED")
  fresh()
  ok(C.bankOpen and key("GET") and find("GET FROM BANK"), "the bank open: GET key and the GET line")
  -- the counter
  getRow = find("GET FROM BANK")
  ok(getRow.right == "1 NIGHT" and C.Target(rowOf("cleric"), db) == 10, "one night: 10 elixirs")
  getRow.more.fn() fresh()
  ok(find("GET FROM BANK").right == "2 NIGHTS" and C.Target(rowOf("cleric"), db) == 20 and C.Target(rowOf("wisdom"), db) == 2, "+: two nights")
  find("GET FROM BANK").more.fn() find("GET FROM BANK").more.fn() fresh()
  ok(find("GET FROM BANK").right == "10 EACH" and C.Target(rowOf("wisdom"), db) == 10, "+ +: 10 each")
  for _ = 1, 5 do find("GET FROM BANK").more.fn() end
  ok(C.GetPick(db) == #C.GETS, "+ stops at the last")
  for _ = 1, 9 do find("GET FROM BANK").less.fn() end
  ok(C.GetPick(db) == 1 and db.get == nil, "- back to one night (nothing kept)")
  -- one night: 1 flask, 10 cleric (of 15: a split), 2 mana (8 carried; of 4: a split)
  key("GET").fn()
  ok(hand == nil and inBags(id("wisdom")) == 0 and C.getting and C.getting.pending, "the first move: off the cursor, not landed yet")
  ok(key("STOP") and find("GETTING", 1), "while it runs: STOP")
  bankGo(0.3, 20)
  ok(inBags(id("wisdom")) == 1 and inBags(id("cleric")) == 10 and inBags(id("mana")) == 10, "in the bags: 1 flask, 10 cleric, 10 mana", inBags(id("cleric")))
  ok(inBank(id("cleric")) == 5 and inBank(id("mana")) == 2 and inBank(id("wisdom")) == 0, "left in the bank: 5 cleric, 2 mana")
  ok(swaps == 0 and hand == nil and not C.getting and p.say(1) == "GOT 13 FROM THE BANK", "no swap, nothing on the cursor, says GOT 13", p.say(1))
  key("GET").fn()
  ok(p.say(1) == "NOTHING OF IT IN THE BANK" and not C.getting, "again: nothing more to get", p.say(1))
  -- a slow server: the next move waits for the last to land (no double move)
  reset() lag = 0.9
  key("GET").fn()
  bankGo(0.3, 2)
  ok(at(6, 1).n == 15 and not at(6, 1).locked and inBags(id("wisdom")) == 0, "slow: the cleric not touched while the flask is in the air")
  bankGo(0.3, 30)
  ok(inBags(id("cleric")) == 10 and inBags(id("wisdom")) == 1 and swaps == 0, "slow: all of it in the end")
  -- the bank shut half way
  reset()
  key("GET").fn()
  H.fireAll("BANKFRAME_CLOSED")
  bankGo(0.3, 3)
  ok(not C.getting and p.say(1):find("BANK CLOSED", 1, true) and inBags(id("cleric")) == 0, "the bank shut half way: stops, says so", p.say(1))
  H.fireAll("BANKFRAME_OPENED")
  -- bags full (the quiver takes no elixir)
  reset()
  for sl = 1, 16 do put(0, sl, 1, 1) end
  for sl = 1, 4 do put(1, sl, 1, 1) end
  key("GET").fn()
  ok(p.say(1) == "BAGS FULL - GOT 0" and not C.getting and swaps == 0 and hand == nil and not at(6, 2).locked, "bags full (a quiver left): stops, nothing held", p.say(1))
  -- the bank updates first, the bag a moment after (Arn's own, 22 Dec): nothing is aimed at a slot that is about to fill
  reset() lagBag = 0.6
  key("GET").fn() bankGo(0.3, 40)
  ok(dropped == 0 and inBags(id("cleric")) == 10 and inBags(id("wisdom")) == 1 and inBags(id("mana")) == 10 and p.say(1) == "GOT 13 FROM THE BANK", "the bag slower than the bank: each in its own slot", dropped .. " " .. p.say(1))
  -- a move the game drops once or twice: tried again, no second press needed
  reset() refuse = 2
  key("GET").fn() bankGo(0.3, 60)
  ok(inBags(id("cleric")) == 10 and inBags(id("wisdom")) == 1 and p.say(1) == "GOT 13 FROM THE BANK" and swaps == 0, "dropped twice: tried again, all of it in the end", p.say(1))
  -- three in a ROW stop it: one dropped at every item does not
  reset() refuse = 1
  key("GET").fn()
  for _ = 1, 90 do
    local before = C.getting and C.getting.moved
    bankGo(0.3, 1)
    if C.getting and C.getting.moved ~= before then refuse = 1 end
  end
  ok(inBags(id("cleric")) == 10 and inBags(id("mana")) == 10 and p.say(1) == "GOT 13 FROM THE BANK", "one dropped at every item: still all of it", p.say(1))
  -- the split came to the cursor late: put back, then tried again
  reset() refuse = 1
  key("GET").fn() hand = { b = 6, s = 2, id = id("wisdom"), n = 1 }
  bankGo(0.3, 60)
  ok(p.say(1) == "GOT 13 FROM THE BANK" and hand == nil, "something left on the cursor by a dropped move: let go, then again", p.say(1))
  -- a move that never lands
  reset() refuse = true
  key("GET").fn()
  bankGo(0.3, 30) ok(C.getting, "still trying")
  bankGo(0.3, 20)
  ok(not C.getting and p.say(1):find("DID NOT MOVE", 1, true) and hand == nil and not at(6, 2).locked, "refused: given up, the cursor clean", p.say(1))
  -- the cursor holding something, a locked stack, a fight
  reset() hand = { b = 0, s = 1, id = id("mana"), n = 8 }
  key("GET").fn()
  ok(p.say(1) == "PUT DOWN WHAT YOUR CURSOR HOLDS" and not C.getting, "the cursor holding something: says so")
  reset() at(6, 1).locked = true at(6, 2).locked = true at(7, 3).locked = true
  key("GET").fn()
  ok(p.say(1) == "NOTHING OF IT IN THE BANK" and inBags(id("cleric")) == 0, "every stack locked: not taken")
  reset() W.combat = true
  C.GetConsumes(db)
  ok(p.say(1) == "NOT IN A FIGHT" and not C.getting, "in a fight: no")
  W.combat = keep.combat
  reset()
  key("GET").fn()
  W.combat = true bankGo(0.3, 2) W.combat = keep.combat
  ok(not C.getting and p.say(1):find("FIGHT", 1, true), "a fight half way: stops")
  -- PUT AWAY (Arn, 22 Dec: "need a put to put them away in the bank when done maybe a shift click on get")
  local maxWas = G.C_Item.GetItemMaxStackSizeByID
  G.C_Item.GetItemMaxStackSizeByID = function() return 20 end
  local function putReset()
    box, hand, swaps, lag, refuse, lagBag, dropped = {}, nil, 0, 0.1, false, 0, 0
    put(0, 1, id("cleric"), 10) put(0, 2, id("mana"), 15) put(0, 3, id("wisdom"), 1) put(0, 4, 99999, 3)
    put(6, 1, id("mana"), 12) put(6, 2, id("cleric"), 5) put(6, 3, 88888, 20)
    C.getting = nil
  end
  putReset()
  W.shift = true
  ok(key("PUT") and not key("GET") and find("GET FROM BANK").act.word == "PUT", "shift held: the key says PUT")
  key("PUT").fn()
  ok(C.getting and C.getting.put and find("PUTTING AWAY", 1), "shift-click GET: putting away")
  W.shift = false
  bankGo(0.3, 60)
  ok(inBags(id("cleric")) == 0 and inBags(id("mana")) == 0 and inBags(id("wisdom")) == 0 and inBags(99999) == 3, "your whole list is out of your bags, nothing else is")
  ok(inBank(id("cleric")) == 15 and inBank(id("mana")) == 27 and inBank(id("wisdom")) == 1 and inBank(88888) == 20, "all of it in the bank")
  ok(at(6, 2).n == 15 and at(6, 1).n == 20 and swaps == 0 and dropped == 0 and hand == nil, "a stack begun there is filled first, then a new one", at(6, 1).n .. " " .. at(6, 2).n)
  ok(p.say(1) == "PUT AWAY 26 IN THE BANK", "says how many", p.say(1))
  W.shift = true key("PUT").fn() W.shift = false
  ok(p.say(1) == "NOTHING OF IT IN YOUR BAGS" and not C.getting, "again: nothing left", p.say(1))
  putReset() lagBag = 0.6 refuse = 2 C.GetConsumes(db, true) bankGo(0.3, 90)
  ok(inBank(id("mana")) == 27 and inBank(id("cleric")) == 15 and swaps == 0 and dropped == 0 and p.say(1) == "PUT AWAY 26 IN THE BANK", "a slow bank and two dropped moves: all the same", p.say(1))
  putReset() at(6, 1).locked = true C.GetConsumes(db, true) bankGo(0.3, 60)
  ok(inBank(id("mana")) == 27 and at(6, 1).n == 12 and swaps == 0 and dropped == 0 and p.say(1) == "PUT AWAY 26 IN THE BANK", "a stack in the bank still locked: another slot", p.say(1))
  putReset() for _, b in ipairs({ 6, 7 }) do for sl = 1, size[b] do if not at(b, sl) then put(b, sl, 77777, 1) end end end
  C.GetConsumes(db, true) bankGo(0.3, 60)
  ok(p.say(1):find("^BANK FULL %- PUT AWAY %d+$") and inBags(id("wisdom")) == 1 and swaps == 0 and hand == nil and not at(0, 3).locked, "the bank full: stops, says so, nothing held", p.say(1))
  putReset() C.GetConsumes(db, true) H.fireAll("BANKFRAME_CLOSED") bankGo(0.3, 3)
  ok(not C.getting and p.say(1):find("BANK CLOSED - PUT AWAY", 1, true), "the bank shut half way: stops", p.say(1))
  H.fireAll("BANKFRAME_OPENED")
  -- (a hunter's arrows stay: a quiver emptied before the next fight is no help)
  do
    local listWas = C.List
    C.List = function() return { { "ammo", "bag", { "arrow", "shot" } }, { "potion", "bag", { "mana" } } } end
    putReset() put(0, 5, id("arrow"), 200) C.GetConsumes(db, true) bankGo(0.3, 60)
    ok(inBags(id("arrow")) == 200 and inBags(id("mana")) == 0, "a hunter's arrows stay with him")
    C.List = listWas
  end
  G.C_Item.GetItemMaxStackSizeByID = maxWas
  -- STOP
  reset()
  key("GET").fn()
  key("STOP").fn()
  ok(not C.getting and p.say(1):find("STOPPED", 1, true), "STOP stops")
  bankGo(0.3, 5)
  ok(inBags(id("cleric")) == 0, "and nothing more is moved")
  -- cheaper ones count: a Lesser Mageblood in the bank fills the mageblood row
  reset() put(7, 4, CD.I.lessmageblood[1], 12) db.cheap = true
  key("GET").fn() bankGo(0.3, 20)
  ok(inBags(CD.I.lessmageblood[1]) == 10, "the setting on: the Lesser counts and is taken")
  db.cheap = nil
  -- one look of a GET, counted (it runs on a timer: lean and mean)
  reset()
  local Cost = dofile("../_bisdev/dev/cost.lua")
  key("GET").fn()
  W.runAfters(0.15)                                   -- (the flask lands; the next look not due yet)
  local nStep, byStep = Cost.Count(function() C.GetStep() end)
  ok(nStep <= 150, "one look of a GET asks the client at most 150 things", nStep .. " " .. Cost.Top(byStep, 4))
  C.getting = nil
  bankGo(1, 3)
  -- put it back
  H.fireAll("BANKFRAME_CLOSED")
  G.Syndicator, G.C_Container, G.C_Bank, G.Enum, G.Constants, G.NUM_BAG_SLOTS = bk.syn, bk.cc, bk.cb, bk.en, bk.k, bk.nbs
  G.GetCursorInfo, G.ClearCursor, G.C_Item.GetItemCount = bk.gci, bk.clr, bk.count
  C.getting, C.whereKept, db.get = nil, {}, nil
  fresh()

  -- secrets: nothing throws, a hidden answer is "?" not "missing"
  local meta = { __index = function() error("secret") end, __eq = function() error("secret") end, __concat = function() error("secret") end,
    __lt = function() error("secret") end, __le = function() error("secret") end }
  local S = setmetatable({}, meta)
  G.issecretvalue = function(v) return type(v) == "table" and getmetatable(v) == meta end
  G.C_UnitAuras.GetPlayerAuraBySpellID = function() return S end
  G.GetWeaponEnchantInfo = function() return S, S, S, S, S, S end
  G.C_Item.GetItemCount = function() return S end
  C.plainLook = nil
  fresh()
  ok(pcall(p.rows, 1) and pcall(p.boxes, 1) and pcall(def.card.lines), "secret answers: nothing throws")
  ok(find("Flask of Distilled Wisdom").right == "?", "a hidden buff: ?, not missing")
  H.Paint("consumes", 1)

  -- put it all back
  G.UnitClass, G.UnitGUID, G.UnitLevel, G.IsInRaid, G.IsInInstance = keep.cls, keep.guid, keep.lvl, keep.raid, keep.inst
  G.GetNumTalentTabs, G.GetNumTalents, G.GetTalentInfo, G.GetItemSpell, G.GetItemCount = keep.tabs, keep.nt, keep.ti, keep.gis, keep.gic
  G.GetWeaponEnchantInfo, G.C_UnitAuras, G.C_Item, G.issecretvalue, G.GetTime = keep.we, keep.ua, keep.ci, keep.is, keep.gt
  W.combat, db.spec = keep.combat, keep.spec
  C.spells, C.kept, C.plainLook = {}, nil, nil
end
