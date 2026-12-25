-- BiSTools / Tools / ConsumesData.lua - THE RAID CONSUMABLES BY CLASS AND SPEC (15 Dec 2026).
--
-- Arn, 15 Dec, after the guild bot's /consume ("Raid night: Shaman - Resto"): "get the list of all the classes and all the specs
-- and i want a bis tools app, show all these consumes it selects it based on you class and spec". The SAME lists as the bot: the
-- pinned class consumables posts (IconContest consumes-posts.txt, from Wowhead's Forever class guides), one row per thing to have,
-- alternatives in one row ("Sages / Whale": either counts). How many for a night = the bot's own amounts (consume.py QTY: one
-- ~3 hour raid, ~10 wipes; elixirs and food fall off when you die).
--
-- Item ids: the bot's TSM price list for Forever (15 Dec). Not on the AH there, so the ids are Classic's own - UNVERIFIED on
-- Forever: Juju Power/Might, Elixir of Superior Defense, R.O.I.D.S., Ground Scorpok Assay, Gizzard Gum, Cerebral Cortex Compound,
-- Lung Juice Cocktail, Kreeg's Stout Beatdown, Demonic Rune, Instant Poison VI, Deadly Poison IV, Brilliant Wizard Oil.
-- Every item keeps its name too: a count asks by name when the id is not the client's.
--
-- kind: what "have it" means
--   buff    the item's own spell is on you (flask, elixir, chili, drink, the extras)
--   fed     Well Fed on you (any food), or the item's own spell
--   weapon  a temporary enchant on the main hand (any: the game says "an enchant, this long", not which)
--   offhand the same on the off hand
--   bag     you carry one (potions, runes, charges, ammo)
local _, NS = ...
local CD = {}
NS.ConsumesData = CD

CD.I = {
  titans = { 13510, "Flask of the Titans" }, wisdom = { 13511, "Flask of Distilled Wisdom" }, power = { 13512, "Flask of Supreme Power" },
  precision = { 274275, "Flask of Natural Precision" }, aggression = { 274274, "Flask of Natural Aggression" },
  mongoose = { 13452, "Elixir of the Mongoose" }, jujupower = { 12451, "Juju Power" }, jujumight = { 12460, "Juju Might" },
  phalanx = { 250329, "Elixir of the Phalanx" }, minorforce = { 247755, "Elixir of Minor Force" }, arthas = { 9088, "Gift of Arthas" },
  strength = { 9206, "Elixir of Greater Strength" }, mageblood = { 250341, "Greater Mageblood Elixir" },
  cleric = { 250333, "Greater Cleric's Elixir" }, arcane = { 13454, "Greater Arcane Elixir" },
  sages = { 250338, "Elixir of Sages" }, whale = { 250348, "Elixir of the Whale" }, owl = { 250337, "Elixir of the Owl" },
  grizzly = { 250351, "Elixir of the Grizzly" }, firepower = { 6373, "Elixir of Fire Power" }, frostpower = { 17708, "Elixir of Frost Power" },
  shadowpower = { 9264, "Elixir of Shadow Power" }, naturepower = { 250343, "Elixir of Nature Power" }, holypower = { 21546, "Elixir of Holy Power" },
  dumplings = { 20452, "Smoked Desert Dumplings" }, stag = { 250071, "Steaming Stag Steak" }, chili = { 12217, "Dragonbreath Chili" },
  linguine = { 250081, "Clam Linguine" }, turtle = { 250068, "Savory Turtle Stew" }, swiftstrike = { 250072, "Swiftstrike Steak" },
  lobster = { 13933, "Lobster Stew" }, salmon = { 13935, "Baked Salmon" }, tea = { 249870, "Sage's Tea" }, smoothie = { 249876, "Wicked Smoothie" },
  hachee = { 250067, "Bat Hachee" }, kreegs = { 18284, "Kreeg's Stout Beatdown" }, rumsey = { 21151, "Rumsey Rum Black Label" },
  sharpen = { 12404, "Dense Sharpening Stone" }, weight = { 12643, "Dense Weightstone" }, manaoil = { 20747, "Lesser Mana Oil" },
  wizardoil = { 20750, "Wizard Oil" }, brilliant = { 20749, "Brilliant Wizard Oil" }, shadowoil = { 3824, "Shadow Oil" },
  instant = { 8928, "Instant Poison VI" }, deadly = { 8985, "Deadly Poison IV" },
  rage = { 13442, "Mighty Rage Potion" }, stoneshield = { 13455, "Greater Stoneshield Potion" }, frenzy = { 250943, "Major Frenzy Potion" },
  dragonfire = { 250953, "Dragonfire Potion" }, smog = { 250951, "Caustic Smog Potion" }, mana = { 13444, "Major Mana Potion" },
  spellblast = { 250937, "Major Spellblasting Potion" }, purging = { 250954, "Potion of Elemental Purging" },
  darkrune = { 20520, "Dark Rune" }, demonic = { 12662, "Demonic Rune" }, thistle = { 7676, "Thistle Tea" },
  sapper = { 10646, "Goblin Sapper Charge" }, firestone = { 13701, "Major Firestone" },
  roids = { 8410, "R.O.I.D.S." }, scorpok = { 8412, "Ground Scorpok Assay" }, gizzard = { 8424, "Gizzard Gum" },
  cortex = { 8423, "Cerebral Cortex Compound" }, lungjuice = { 8411, "Lung Juice Cocktail" },
  imbueflame = { 277500, "Scroll of Imbue Greater Flame" }, imbueprec = { 277502, "Scroll of Imbue Precision" },
  arrow = { 274387, "Swiftfeather Arrow" }, shot = { 274388, "Swiftstrike Shot" },
}

-- THE CHEAPER ONES (Arn, 15 Dec, a Lesser Mageblood Elixir on him: "setting allow some of the cheaper ones"): with the setting
-- on, these count too - one or two steps down, out of Forever's own AH list (the bot's TSM names, 15 Dec). Best first.
for k, v in pairs({
  lessmageblood = { 250340, "Lesser Mageblood Elixir" }, minormageblood = { 250339, "Minor Mageblood Elixir" },
  clericmid = { 250332, "Cleric's Elixir" }, lesscleric = { 250331, "Lesser Cleric's Elixir" },
  arcanemid = { 9155, "Arcane Elixir" }, greateragility = { 9187, "Elixir of Greater Agility" }, strengthmid = { 250349, "Elixir of Strength" },
  supermana = { 13443, "Superior Mana Potion" }, greatermana = { 6149, "Greater Mana Potion" },
  superblast = { 250936, "Superior Spellblasting Potion" }, greaterblast = { 250935, "Greater Spellblasting Potion" },
  superfrenzy = { 250942, "Superior Frenzy Potion" }, greaterfrenzy = { 250941, "Greater Frenzy Potion" },
  greatrage = { 5633, "Great Rage Potion" }, lessstoneshield = { 4623, "Lesser Stoneshield Potion" },
  minormanaoil = { 20745, "Minor Mana Oil" }, lesswizardoil = { 20746, "Lesser Wizard Oil" },
  solidsharpen = { 7964, "Solid Sharpening Stone" }, solidweight = { 7965, "Solid Weightstone" },
}) do CD.I[k] = v end
-- WHICH ENCHANT IS ON THE WEAPON (Arn, 15 Dec: "need the oil to apply to my weapon when i click it"): a shaman's own
-- imbue (Flametongue, Rockbiter...) is a weapon enchant too, so "an enchant is on" is not "the oil is on". The enchant
-- ids of each weapon item, from the client's own SpellItemEnchantment table (wago.tools, build 1.60.1.70862), whose
-- names are the items' ("Lesser Mana Oil" = 2625; the stones are "Sharpened +8" / "Weighted +8" ...).
CD.ENCH = {
  manaoil = 2625, minormanaoil = 2624, wizardoil = 2627, lesswizardoil = 2626, brilliant = 2628, shadowoil = 25,
  sharpen = 1643, solidsharpen = 483, weight = 1703, solidweight = 484, instant = 625, deadly = 627,
}
CD.CHEAPER = {
  mageblood = { "lessmageblood", "minormageblood" }, cleric = { "clericmid", "lesscleric" }, arcane = { "arcanemid" },
  mongoose = { "greateragility" }, strength = { "strengthmid" }, mana = { "supermana", "greatermana" },
  spellblast = { "superblast", "greaterblast" }, frenzy = { "superfrenzy", "greaterfrenzy" }, rage = { "greatrage" },
  stoneshield = { "lessstoneshield" }, manaoil = { "minormanaoil" }, wizardoil = { "lesswizardoil" },
  sharpen = { "solidsharpen" }, weight = { "solidweight" },
}

-- the bot's amounts for one night (consume.py QTY / ONE / FEW)
CD.NEED = { flask = 1, elixir = 10, food = 20, drink = 10, weapon = 6, potion = 10, extra = 10, ammo = 2000 }
CD.ONE = { roids = true, scorpok = true, cortex = true, gizzard = true, lungjuice = true }
CD.FEW = { sapper = 5 }

-- one row: { group, kind, { item keys, either counts }, label = words when there are alternatives }
-- group: "flask" "elixir" "food" "drink" "weapon" "potion" "extra" "ammo" (the bot's labels, for the amount and the heading)
local function F(...) return { "flask", "buff", { ... } } end
-- ANY LEVEL (Arn, 22 Dec: "we are not doing greater ... mageblood will show all levels of the elixir"): these rows count every
-- level, best first, with or without the "cheaper ones count" setting; missing, the row says the elixir without a level.
CD.ANY = { mageblood = "Mageblood Elixir, any level", cleric = "Cleric's Elixir, any level" }
-- THE PAINTED ICONS (the icon sheet, 21 Dec: one Ghibli painting of 16 of the game's own icons, cut back; Media/Icons/<item id>.blp)
CD.PAINTED = { [13510] = true, [13511] = true, [13512] = true, [13452] = true, [250341] = true, [13454] = true, [250338] = true,
  [20452] = true, [12217] = true, [249870] = true, [20749] = true, [20747] = true, [12404] = true, [13442] = true, [13444] = true, [20520] = true }
-- THE AH WORD of an any-level row (Arn, 22 Dec, TSM showing only Greater: "only search mageblood" - "so i get all the sizes")
CD.SEARCH = { mageblood = "Mageblood", cleric = "Cleric's Elixir" }
local function E(k, ...) return { "elixir", "buff", { k, ... }, any = CD.ANY[k], word = CD.SEARCH[k] } end
local function FOOD(...) return { "food", "fed", { ... } } end
local CHILI = { "food", "buff", { "chili" } }
local function DRINK(k) return { "drink", "buff", { k } } end
local function W(...) return { "weapon", "weapon", { ... } } end
local function P(...) return { "potion", "bag", { ... } } end
local function X(k) return { "extra", CD.ONE[k] and "buff" or "bag", { k } } end
local CRIT = { "elixir", "buff", { "sages", "whale", "owl", "mongoose", "grizzly" }, label = "A 2% crit elixir (cheapest)" }
local RUNE = { "potion", "bag", { "darkrune", "demonic" }, label = "Dark or Demonic Rune" }

-- "Class|Spec" (the bot's PICKS words); the classes with one list have no spec
CD.LISTS = {
  ["Warrior|Fury / Arms"] = { F("titans"), E("mongoose"), E("jujupower"), E("jujumight"), E("phalanx"), E("minorforce"),
    FOOD("dumplings", "stag"), CHILI, W("sharpen", "weight"), P("rage"), X("roids"), X("sapper") },
  ["Warrior|Tank"] = { F("precision", "titans"), E("phalanx"), E("jujupower"), E("mongoose"), E("jujumight"), E("arthas"),
    FOOD("linguine", "turtle"), CHILI, W("sharpen", "weight"), P("stoneshield"), P("rage") },
  ["Rogue"] = { F("precision", "titans"), E("mongoose"), E("jujupower"), E("jujumight"), FOOD("swiftstrike"), CHILI,
    { "weapon", "weapon", { "instant" }, label = "Instant Poison VI (main hand)" }, { "weapon", "offhand", { "deadly" }, label = "Deadly Poison IV (off hand)" },
    P("frenzy"), P("dragonfire", "smog"), X("thistle"), X("scorpok"), X("sapper") },
  ["Hunter"] = { F("aggression", "precision", "wisdom"), E("mongoose"), E("jujumight"), E("mageblood"), FOOD("swiftstrike"), CHILI,
    W("manaoil", "sharpen"), P("frenzy"), P("mana"), RUNE, { "ammo", "bag", { "arrow", "shot" }, label = "Swiftfeather Arrow or Swiftstrike Shot" } },
  ["Mage"] = { F("power"), E("arcane"), CRIT, E("mageblood"), { "elixir", "buff", { "firepower", "frostpower" }, label = "Fire or Frost Power" },
    FOOD("lobster", "salmon"), W("wizardoil"), P("spellblast"), P("mana"), RUNE,
    { "extra", "bag", { "imbueflame", "imbueprec" }, label = "Scroll of Imbue (Fire: Greater Flame, Frost: Precision)" } },
  ["Warlock"] = { F("power"), E("arcane"), E("shadowpower"), E("firepower"), E("owl"), FOOD("salmon", "lobster"), W("wizardoil"),
    P("firestone"), P("spellblast"), RUNE },
  ["Priest|Holy / Disc"] = { F("wisdom", "aggression"), E("cleric"), E("mageblood"), E("whale"), FOOD("tea"), DRINK("kreegs"),
    W("manaoil"), P("mana"), RUNE },
  ["Priest|Shadow"] = { F("power"), E("arcane"), E("shadowpower"), E("owl"), E("mageblood"), FOOD("lobster", "salmon"), W("wizardoil"),
    P("spellblast"), P("mana"), RUNE },
  ["Druid|Resto"] = { F("wisdom"), E("mageblood"), E("cleric"), { "elixir", "buff", { "sages", "whale" }, label = "Sages or Whale (cheapest crit)" },
    FOOD("tea", "smoothie"), DRINK("kreegs"), W("manaoil"), P("mana"), RUNE },
  ["Druid|Feral (cat)"] = { E("mongoose"), E("jujupower"), E("jujumight"), E("mageblood"), FOOD("swiftstrike"), W("weight", "sharpen"),
    P("rage", "mana"), X("thistle") },
  ["Druid|Bear"] = { F("titans", "precision"), E("phalanx"), E("mongoose"), E("jujupower"), E("jujumight"), FOOD("linguine", "turtle"), W("weight") },
  ["Druid|Balance"] = { F("power"), E("arcane"), E("naturepower"), CRIT, FOOD("salmon", "lobster"), W("wizardoil"), P("spellblast"), P("mana") },
  -- (Arn, 22 Dec: "the sage or whale can be replaced by mongoose because we are looking for crit and cheaper")
  ["Shaman|Resto"] = { F("wisdom"), E("mageblood"), E("cleric"), { "elixir", "buff", { "mongoose", "sages", "whale" }, label = "Mongoose, Sages or Whale (crit)" },
    FOOD("tea"), DRINK("kreegs"), { "extra", "buff", { "gizzard", "cortex" }, label = "Gizzard Gum or Cerebral Cortex Compound" },
    W("manaoil"), P("mana"), RUNE },
  ["Shaman|Enhancement"] = { F("power"), E("mongoose"), { "elixir", "buff", { "strength", "jujupower" }, label = "Greater Strength or Juju Power" },
    E("arcane"), E("phalanx"), E("mageblood"), E("naturepower"), FOOD("hachee"), CHILI, W("shadowoil"), P("mana"), RUNE, X("roids") },
  ["Shaman|Elemental"] = { F("power"), E("arcane"), E("naturepower"), E("firepower"), CRIT, E("mageblood"), FOOD("salmon", "lobster"),
    W("wizardoil"), P("spellblast"), P("mana") },
  ["Paladin|Holy"] = { F("wisdom"), E("cleric"), E("mageblood"), E("owl"), FOOD("tea"), W("manaoil"), P("mana"), RUNE },
  ["Paladin|Retribution"] = { F("power"), E("holypower"), E("arcane"), E("mongoose"), E("phalanx"), E("jujupower"), E("jujumight"),
    FOOD("lobster", "salmon"), CHILI, DRINK("rumsey"), W("shadowoil", "brilliant"), P("spellblast"), X("roids") },
  ["Paladin|Protection"] = { F("titans", "precision", "power"), E("arcane"), E("holypower"), E("phalanx"), E("mageblood"), E("mongoose"),
    FOOD("linguine"), CHILI, DRINK("rumsey"), X("lungjuice") },
}

-- the specs of each class, in the order of its talent tabs (the tab with the most points picks; Arms and Fury share a list,
-- Discipline and Holy too; a Feral druid is the cat until picked otherwise)
CD.SPECS = {
  WARRIOR = { "Fury / Arms", "Fury / Arms", "Tank" }, PALADIN = { "Holy", "Protection", "Retribution" },
  PRIEST = { "Holy / Disc", "Holy / Disc", "Shadow" }, DRUID = { "Balance", "Feral (cat)", "Resto" },
  SHAMAN = { "Elemental", "Enhancement", "Resto" },
}
-- every spec a class can pick (the bot's menu, in its order)
CD.PICKS = {
  WARRIOR = { "Fury / Arms", "Tank" }, PRIEST = { "Holy / Disc", "Shadow" }, DRUID = { "Resto", "Feral (cat)", "Bear", "Balance" },
  SHAMAN = { "Resto", "Enhancement", "Elemental" }, PALADIN = { "Holy", "Retribution", "Protection" },
}
CD.CLASS = { WARRIOR = "Warrior", PALADIN = "Paladin", HUNTER = "Hunter", ROGUE = "Rogue", PRIEST = "Priest", SHAMAN = "Shaman",
  MAGE = "Mage", WARLOCK = "Warlock", DRUID = "Druid" }
