-- BiSTools / Tools / JobsWords.lua - the words of the `jobs` tool (NS.JobsWords, 23 Dec 2026): how people ask for a hand in chat.
--
-- Read off 14 guild lines and 1,668 different public lines of WoW Forever (names, guilds and prices never kept). Every word is lower
-- case and counts only as a whole word (" ab " is Arathi Basin, "about" is not). `guard` = short or everyday words with a rule:
--   "strong" = only beside a sure opener (lfm, lf2m, need 1 more) or a role;  "beside" = only with one of `beside` in the line;
--   "never" = not a place;  notBefore / notAfter = next to these it is plain English ("dm me", "the strat for this boss").
-- Places: min / max = levels a group usually takes (near = the one level our notes give), none = not known, never guessed.
-- To teach it a new word: put it here and a line that should (or must not) ring into dev/jobs_cases.lua.
local _, NS = ...
local V = {}
NS.JobsWords = V

V.places = {
  { name = "Ragefire Chasm", kind = "dungeon", map = 389, min = 13, max = 18, size = 5, words = { "rfc", "ragefire", "ragefire chasm" } },
  { name = "Wailing Caverns", kind = "dungeon", map = 43, min = 17, max = 24, size = 5, words = { "wc", "wailing caverns", "wailing cavern" } },
  { name = "Deadmines", kind = "dungeon", map = 36, min = 17, max = 26, size = 5, words = { "deadmines", "dead mines", "vc", "van cleef", "dm" } },
  { name = "Shadowfang Keep", kind = "dungeon", map = 33, min = 22, max = 30, size = 5, words = { "sfk", "shadowfang", "shadowfang keep" } },
  { name = "Blackfathom Deeps", kind = "dungeon", map = 48, min = 24, max = 32, size = 5, words = { "bfd", "blackfathom", "blackfathom deeps" } },
  { name = "Stormwind Stockade", kind = "dungeon", map = 34, min = 24, max = 32, size = 5, words = { "stocks", "stockade", "stockades" } },
  { name = "Gnomeregan", kind = "dungeon", map = 90, min = 29, max = 38, size = 5, words = { "gnomer", "gnomeregan" } },
  { name = "Razorfen Kraul", kind = "dungeon", map = 47, min = 29, max = 38, size = 5, words = { "rfk", "kraul", "razorfen kraul" } },
  { name = "Scarlet Monastery", kind = "dungeon", map = 189, min = 28, max = 45, size = 5,
    words = { "scarlet", "scarlet monastery", "sm", "sm gy", "sm lib", "sm arm", "sm armory", "sm cath" } },
  { name = "Razorfen Downs", kind = "dungeon", map = 129, min = 37, max = 46, size = 5, words = { "rfd", "razorfen downs" } },
  { name = "Uldaman", kind = "dungeon", map = 70, min = 41, max = 51, size = 5, words = { "uldaman", "ulda", "uld" } },
  { name = "Zul'Farrak", kind = "dungeon", map = 209, min = 44, max = 54, size = 5, words = { "zul'farrak", "zulfarrak", "zul farrak", "zf" } },
  { name = "Maraudon", kind = "dungeon", map = 349, min = 46, max = 55, size = 5, words = { "maraudon", "mara" } },
  { name = "Sunken Temple", kind = "dungeon", map = 109, min = 50, max = 60, size = 5, words = { "st", "sunken temple", "sunken" } },
  { name = "Blackrock Depths", kind = "dungeon", map = 230, min = 52, max = 60, size = 5, words = { "brd", "blackrock depths", "brd arena", "ring of law" } },
  { name = "Lower Blackrock Spire", kind = "dungeon", map = 229, min = 55, max = 60, size = 5, words = { "lbrs", "lower blackrock spire" } },
  { name = "Upper Blackrock Spire", kind = "dungeon", map = 229, min = 55, max = 60, size = 10, words = { "ubrs", "upper blackrock spire", "rend run" } },
  { name = "Dire Maul", kind = "dungeon", map = 429, min = 55, max = 60, size = 5,
    words = { "dire maul", "diremaul", "dme", "dmw", "dmn", "dm east", "dm west", "dm north", "dm tribute", "dm" } },
  { name = "Scholomance", kind = "dungeon", map = 289, min = 58, max = 60, size = 5, words = { "scholo", "scholomance" } },
  { name = "Stratholme", kind = "dungeon", map = 329, min = 58, max = 60, size = 5,
    words = { "strath", "stratholme", "strat", "strats", "both strats", "both strat", "strat live", "strat ud", "strat undead", "strat dead" } },
  { name = "The Hall of Thanes", kind = "dungeon", map = 3065, near = 13, size = 5, words = { "hall of thanes", "halls of thanes", "thanes" } },
  { name = "Ruins of Lordaeron", kind = "dungeon", map = 2999, near = 18, size = 5, words = { "rol", "ruins of lordaeron" } },
  { name = "Excavation Site: Wetlands", kind = "dungeon", map = 2998, near = 30, size = 5, words = { "excavation site", "excavation", "whelgar", "whelgars" } },
  { name = "City of Dalaran", kind = "dungeon", map = 2959, near = 31, size = 5, words = { "city of dalaran", "dalaran", "dala" } },
  { name = "The Drowned City", kind = "dungeon", map = 2970, near = 38, size = 5, words = { "drowned city", "drowned" } },
  { name = "Krol'dok Stronghold", kind = "dungeon", map = 3039, near = 43, size = 5, words = { "krol'dok", "kroldok" } },
  { name = "Blackmaw Hold", kind = "dungeon", map = 2974, size = 5, words = { "bmh", "blackmaw", "blackmaw hold" } },
  { name = "The Shaper's Terrace", kind = "dungeon", map = 3001, size = 5, words = { "shapers", "shapers t", "shaper's terrace", "shapers terrace" } },
  { name = "Alcaz Prison", kind = "dungeon", map = 2994, size = 5, words = { "alcaz", "alcaz prison" } },
  { name = "Barrow Deeps", kind = "raid", min = 60, max = 60, size = 10, words = { "barrow deeps", "barrows", "barrow", "bd" } },
  { name = "Hyjal Summit", kind = "raid", min = 60, max = 60, size = 20, words = { "hyjal summit", "hyjal", "mh" } },
  { name = "Onyxia's Lair", kind = "raid", map = 249, min = 60, max = 60, size = 20, words = { "onyxia", "ony" } },
  { name = "Molten Core", kind = "raid", map = 409, min = 60, max = 60, words = { "mc", "molten core" } },
  { name = "Blackwing Lair", kind = "raid", map = 469, min = 60, max = 60, words = { "bwl", "blackwing lair" } },
  { name = "Zul'Gurub", kind = "raid", map = 309, min = 60, max = 60, words = { "zg", "zul'gurub", "zulgurub" } },
  { name = "Ruins of Ahn'Qiraj", kind = "raid", map = 509, min = 60, max = 60, words = { "aq20" } },
  { name = "Ahn'Qiraj Temple", kind = "raid", map = 531, min = 60, max = 60, words = { "aq40" } },
  { name = "Naxxramas", kind = "raid", map = 533, min = 60, max = 60, words = { "naxx", "naxxramas" } },
  { name = "Warsong Gulch", kind = "bg", min = 10, max = 60, size = 10, words = { "wsg", "warsong", "warsong gulch" } },
  { name = "Arathi Basin", kind = "bg", min = 20, max = 60, size = 15, words = { "ab", "arathi", "arathi basin" } },
  { name = "Alterac Valley", kind = "bg", min = 51, max = 60, size = 40, words = { "av", "alterac valley" } },
  { name = "Darkspear Islands", kind = "bg", map = 2997, size = 15, words = { "darkspear", "dsi", "di", "ds", "darkspear islands" } },
  { name = "Battlegrounds", kind = "bg", min = 10, max = 60, words = { "bg", "bgs", "battlegrounds", "premade", "battleground" } },
  { name = "Orgrimmar", kind = "zone", words = { "org", "orgrimmar", "ogrimmar", "ogr", "og", "orf" } },
  { name = "Undercity", kind = "zone", words = { "uc", "undercity" } },
  { name = "Thunder Bluff", kind = "zone", words = { "tb", "thunder bluff", "thunderbluff", "tbluff" } },
  { name = "Stormwind", kind = "zone", words = { "stormwind", "sw" } },
  { name = "Ironforge", kind = "zone", words = { "ironforge", "if" } },
  { name = "Darnassus", kind = "zone", words = { "darnassus", "darn" } },
  { name = "Moonglade", kind = "zone", words = { "moonglade" } },
  { name = "Winterspring", kind = "zone", words = { "everlook", "winterspring" } },
  { name = "Kargath", kind = "zone", words = { "kargath" } },
  { name = "Tarren Mill", kind = "zone", words = { "tarren mill" } },
  { name = "Hyjal", kind = "zone", words = { "hyjal", "mnt hyjal", "mount hyjal" } },
  { name = "The Barrens", kind = "zone", words = { "barrens" } },
  { name = "Silverpine Forest", kind = "zone", words = { "silverpine" } },
}
V.guard = {
  ab = { rule = "strong" },
  av = { rule = "strong" },
  bd = { rule = "strong" },
  bg = { notBefore = { "music", "color" }, rule = "strong" },
  bot = { rule = "never" },
  bots = { rule = "never" },
  darkspear = { notBefore = { "troll", "trolls", "tribe" }, rule = "strong" },
  di = { beside = { "ab", "bg", "bgs", "wsg", "av" }, rule = "beside" },
  dm = { high = "Dire Maul", low = "Deadmines", notAfter = { "just", "pls", "please", "or", "a" }, notBefore = { "me", "if", "for", "us", "now", "him", "her" }, rule = "strong", split = 40 },
  drowned = { rule = "strong" },
  ds = { beside = { "ab", "bg", "bgs", "wsg", "av" }, rule = "beside" },
  excavation = { rule = "strong" },
  hyjal = { notAfter = { "to", "mnt", "mount" }, notBefore = { "summon", "summ", "tree" }, rule = "strong" },
  ["if"] = { beside = { "port to", "portal to", "summon to" }, rule = "beside" },
  live = { rule = "never" },
  mara = { rule = "strong" },
  mc = { notBefore = { "the", "him", "her", "that", "donalds" }, rule = "strong" },
  mh = { notAfter = { "my", "a", "new" }, notBefore = { "and", "weapon", "or", "enchant" }, rule = "strong" },
  og = { beside = { "port", "portal", "summon" }, rule = "beside" },
  ony = { notAfter = { "drop", "dropped", "drops", "for" }, notBefore = { "buff", "bufff", "buffs", "head", "bag", "plsss", "attune" }, rule = "strong" },
  onyxia = { notAfter = { "is", "drop" }, notBefore = { "buff", "head", "bag" }, rule = "strong" },
  orf = { beside = { "port", "portal" }, rule = "beside" },
  org = { beside = { "port", "portal", "summon", "teleport", "in", "lf", "wtb", "any" }, rule = "beside" },
  premade = { rule = "strong" },
  rol = { rule = "strong" },
  scarlet = { notBefore = { "chestpiece", "boots", "leggings", "crusade", "enclave" }, rule = "strong" },
  sm = { rule = "strong" },
  st = { notBefore = { "patrick", "louis" }, rule = "strong" },
  stocks = { rule = "strong" },
  strat = { notAfter = { "the", "a", "good", "what", "what's", "whats", "this", "that", "our", "new", "boss" }, notBefore = { "for", "is", "was", "on", "here", "to" }, rule = "strong" },
  strats = { notAfter = { "the", "any", "good", "what", "our", "new", "boss", "different", "other" }, notBefore = { "for", "is", "are", "on", "here", "to", "work" }, rule = "strong" },
  sw = { beside = { "port", "portal", "summon" }, rule = "beside" },
  vc = { notAfter = { "in", "on", "join", "the" }, rule = "strong" },
  wc = { notBefore = { "3", "iii" }, rule = "strong" },
  zf = { rule = "strong" },
  zg = { rule = "strong" },
}
local roles = {
  ANY = {
    "1 more", "all roles", "any role", "any1", "anybody", "anyone", "last spot", "more", "need all", "one more", "people", "ppl",
  },
  DAMAGER = {
    "boomie", "boomkin", "caster dps", "caster", "casters", "dps", "ele sham", "enh sham", "enh", "feral", "mdps", "melee dps", "melee", "pumper",
    "pumpers", "ranged dps", "ranged", "rdps", "ret pally", "ret", "shadow priest", "spriest", "sps",
  },
  HEALER = {
    "disc priest", "heal", "healer", "healers", "heals", "healz", "holy paladin", "holy pally", "holy preist", "holy priest", "hpal", "hpally",
    "resto druid", "resto sham", "resto shaman", "resto", "rsham",
  },
  TANK = {
    "bear tank", "bear", "main tank", "off tank", "ot", "prot paladin", "prot pally", "prot war", "prot warrior", "prot", "tank", "tanks",
  },
}
local classes = {
  DRUID = {
    "druid", "druids",
  },
  HUNTER = {
    "hunt", "huntard", "hunter",
  },
  MAGE = {
    "mage", "mages",
  },
  PALADIN = {
    "pala", "paladin", "pally",
  },
  PRIEST = {
    "preist", "priest", "priests",
  },
  ROGUE = {
    "rogue", "rogues",
  },
  SHAMAN = {
    "sham", "shaman", "shammy",
  },
  WARLOCK = {
    "lock", "locks", "warlock",
  },
  WARRIOR = {
    "war", "warr", "warrior",
  },
}
V.roles, V.classes = {}, {}
for k, l in pairs(roles) do for _, x in ipairs(l) do V.roles[x] = k end end
for k, l in pairs(classes) do for _, x in ipairs(l) do V.classes[x] = k end end
-- what opens an ask: strong = forming a group (needs a place), weak = needs a place and a role, or a service; invite = open to all
V.looking = {}
V.looking.strong = {
  "lfm", "lf more", "lf ppl", "need more", "need ppl", "need people", "last spot", "need one more",
}
V.looking.strongPatterns = {
  " lf(%d%d?)m? ", " lf (%d%d?) ?m ", " lf (%d%d?) more ", " need (%d%d?) more ",
}
V.looking.strongWithRole = {
  " lf (%d%d?) (%a+) ", " need (%d%d?) (%a+) ", " lf (%d%d?) more (%a+) ", " need (%d%d?) more (%a+) ",
}
V.looking.weak = {
  "lf", "lfc", "lf a", "looking for", "looking for a", "need", "needs", "wtb", "any", "anyone", "any1", "anybody", "can someone", "someone", "who can",
  "need a", "can anyone", "can any", "could someone", "iso",
}
V.looking.invite = {
  "anyone for", "anyone else for", "anyone want", "anyone want to", "anyone need", "group anyone", "who wants", "who wants to", "come help",
  "msg for inv for", "inv for", "any1 for", "anyone wanna", "anyone up for", "anyone down for", "anyone down to", "who's down", "whos down",
  "wanna run", "want to run", "anyone interested in",
}
-- the opposite: selling, offering, looking for a group of one's own
V.offering = { buyPattern = "^%s*wtb%s*%[[^%[]" }
V.offering.anywhere = {
  "wts", "lfw", "lfg", "selling", "for sale", "offering", "giving", "free ports", "free portals", "free mage", "crafting", "service", "services",
  "open in", "opening in", "opening all", "tips appreciated", "tips welcome", "tips are", "tip what", "pay what", "your mats", "wtt", "cheaper than",
  "recruiting", "is recruiting", "recruit", "our roster", "our ranks", "our raid team", "guild lfm", "guild looking", "looking for a guild",
  "looking for members", "i can heal", "i can make", "i can do", "can heal", "i'm a", "im a", "open at", "lfg?", "lf guild", "lf a guild", "i can tank",
  "i can dps", "i can craft", "i can port", "i can enchant", "i'll tank", "i'll heal", "ill tank", "ill heal", "can tank", "can dps", "i could tank",
  "i could heal", "dps here", "healer here", "heals here", "tank here",
}
V.offering.beforeService = {
  "anyone need", "anyone needs", "anyone want", "anyone wants", "who wants", "if you need", "if anyone needs", "any1 need", "any1 want", "who needs",
  "if anyone wants", "anyone else need",
}
V.offering.ifPatterns = {
  " if .*need", " if .*want", "^ if ",
}
V.offering.selfPatterns = {
  "^%s*(%a+) lf ", "^%s*(%a+ %a+) lf ", "^%s*%d* ?(%a+) lfg", "^%s*(%a+) looking for",
}
V.offering.selfTail = {
  "group", "grp", "guild", "run", "q", "q's", "premade",
}
-- chatter, loot, plans for another day, and the job is gone
V.talk = {
  "anyone know", "does anyone", "has anyone", "is anyone", "anyone else", "anyone elses", "anyone notice", "anyone got", "anyone have",
  "anyone getting", "anyone 60", "anyone doing", "how much", "how do", "how long", "how many", "how is", "what is", "what are", "what's", "whats",
  "why", "when does", "brb", "where is", "where do", "is it worth", "rolled", "roll need", "rolling need", "need on", "needed it", "to drop", "dropped",
  "drops", "earlier", "we need help", "no need", "who need", "you need", "u need", "everyone needs", "needs to", "need to", "buying", "finally", "gz",
  "ty for", "thanks for", "thx for", "nvm", "runs", "buff", "for free", "anyone knows", "did anyone", "anyone seen", "anyone still", "how was",
  "what level", "when is", "need a sec", "need a min", "need a minute", "dc'd", "drop rate", "last night", "yesterday", "dont need", "don't need",
  "do not need", "didnt need", "didn't need", "nobody needs", "who needs", "they need", "he needs", "she needs", "i need a new", "grats", "full now",
  "filled", "found one", "got one", "just finished", "done with",
}
V.loot = {
  "gear", "trinket", "ring", "weapon", "helm", "boots", "drop", "from",
}
V.later = {
  "monday", "tuesdays", "thursday", "saturdays", "sunday", "weekend", "weekends", "tomorrow", "sat", "tues", "weds", "tuesday", "wednesday", "friday",
  "saturday", "next week",
}
V.taken = {
  "full", "nvm", "gtg", "filled", "nevermind", "never mind", "got one", "found one", "all set", "we're good", "were good", "ty all", "sorted",
}
V.noService = {
  "ony buff", "layer", "sleeping bag",
}
-- what somebody can do: a class or a profession. need = an everyday word (J.Read asks for more beside it), item = a thing's name
V.services = {}
local function can(who, plain, need, item)
  for i, l in ipairs({ plain, need, item }) do for _, x in ipairs(l) do V.services[x] = { kind = who.class and "service" or "craft", class = who.class, prof = who.prof, need = i == 2 or nil, item = i == 3 or nil } end end
end
can({ prof = "Alchemy" },
  {
    "alch", "alchemist", "transmute", "xmute",
  },
  { "flask" },
  {  })
can({ prof = "Blacksmithing" },
  {
    "armorsmith", "blacksmith", "weaponsmith",
  },
  { "bs", "smith" },
  { "arcanite rod", "elemental sharpening stone", "lionheart", "mithril spurs", "sharpening stone", "truesilver rod" })
can({ prof = "Cooking" },
  {},
  { "cook" },
  {  })
can({ prof = "Enchanting" },
  {
    "+4 stats", "30sp", "chanter", "crusader", "crusder", "encgant", "ench", "enchant", "enchanter", "enchanting", "enchants", "enchnater",
    "fiery weapon", "greater stats", "lifestealing", "lotus claw", "spell power", "spellblasting", "spellpower", "to boots", "to bracers", "to chest",
    "to cloak", "to gloves", "to neck", "to shield",
  },
  { "fiery", "unholy" },
  {  })
can({ prof = "Engineering" },
  {
    "engi", "engineer",
  },
  { "scope" },
  {  })
can({ prof = "Leatherworking" },
  {
    "armor kit", "leather worker", "leatherworker",
  },
  { "lw" },
  { "devilsaur", "hide of the wild", "living crown", "timbermaw tunic" })
can({ class = "MAGE" },
  {
    "55 water", "mage food", "mage water", "magewater", "portal", "portals", "ports", "teleport",
  },
  { "port", "tp", "water" },
  {  })
can({ class = "ROGUE" },
  {
    "lock box", "lockbox", "lockboxes", "lockpick", "lockpicker", "lockpickers", "lockpicking", "picklock", "picklocker",
  },
  { "unlock" },
  {  })
can({ prof = "Tailoring" },
  {
    "loom", "tailopr", "tailor", "tailors",
  },
  { "bag", "bags" },
  { "bottomless bag", "manaflare", "mooncloth" })
can({ class = "WARLOCK" },
  {
    "healthstone", "soulstone", "summ", "summons",
  },
  { "summon" },
  {  })
V.help = { questPattern = "%[%[(%d+)([%+d]?)%]", words = { "help me kill", "help with", "help killing", "help me with", "need help with", "give me a hand" } }
-- an ask over two lines ("need 2 dps for uhhhh" - "RoL", 7 s later, by somebody else): seconds, and how long the second may be
V.pair = { maxWords = 2, window = 30 }
-- a bare yes to a one man job, from somebody else
V.yes = { "sure", "me", "omw", "on my way", "yes", "ya", "yeah", "yep", "i can", "i got you", "inv", "inv me", "coming", "ill come", "i'll come", "ill go", "i'll go", "i can go", "i can come" }
