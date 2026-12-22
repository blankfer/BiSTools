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
  ok(plain and plain.pic == C.ICON.off, "a consumable not painted yet: the game's ready-check cross", plain and plain.pic)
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
  ok(crit.state == "off" and crit.right == "MISSING  x4" and crit.act and crit.act.item == "item:" .. id("whale"), "Mongoose, Sages or Whale: missing, carried: USE the one you carry", crit.right)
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
  ok(oil.state == "off" and oil.right:find("MISSING", 1, true) and oil.act and oil.tip:find("Another enchant", 1, true), "an imbue on the weapon: the oil MISSING, USE puts it over", oil.right)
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
  local b = p.boxes(1)
  local on2, low2, off2 = C.Tally(C.Look(db))
  ok(b[1][2] == on2 and b[2][2] == off2 and b[3][2] == low2 and b[2][3] == "red", "the boxes: on you, missing, low")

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
  ok(#p.keys(1) == 1 and p.keys(1)[1].word == "SPEC", "SPEC only, while the talents decide")
  p.keys(1)[1].fn()
  ok(C.Spec(db) == "Enhancement" and db.spec["Player-1-00000001"] == "Enhancement" and p.kicker() == "Shaman - Enhancement", "SPEC: the next list, kept for this character")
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
  ok(def.card.prio() == 6 and def.card.lines()[3] == "4 missing" and def.card.lines().hot and #def.card.lines().list == 3, "in a raid with 4 missing (cleric, Kreeg's, the gum, the rune): the card says so, three named", def.card.lines()[3])
  lvl = 59
  ok(def.card.prio() == nil, "under the top level: no card")
  lvl, raid = 60, false

  -- a class with one list, a class with none known yet
  cls = "MAGE"
  fresh()
  ok(C.Title(db) == "Mage" and #p.keys(1) == 0 and find("Flask of Supreme Power"), "a mage: one list, no SPEC key")
  cls = "NOPE"
  fresh()
  ok(#p.rows(1) == 0 and p.text(1):find("class", 1, true), "no class yet: says so")
  cls = "SHAMAN"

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
