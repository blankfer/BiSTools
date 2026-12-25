-- BiSTools / Tools / WallEarn.lua - WHAT EARNS A WALLPAPER (NS.WallEarn, 24 Dec 2026). Arn: "I like the achievements and having to earn them, maybe we
-- can do them for some class quests ... some just get rewards from doing little things maybe picking herbs, profession stuff, fishing, catching a big
-- fish, resurrecting people, buffing people" - "Shaman totems, warrior stances". His picks: a mix (most say how, a few are secret), yours everywhere
-- (earned on one character = yours on all of them), the middle numbers.
-- FOUR WAYS TO KNOW, best first:
--   the game's own memory    a finished quest, a known spell, an achievement: what you did long ago counts
--   the game's own counters  GetStatistic: fish, flights, hugs, camps, deaths, healing, disenchants (summed over your characters as each one looks)
--   a skill                  GetProfessions: cooking or a craft at 300; a profession's painting grows at 75, 150, 225 and 300
--   our own count            your own casts and your own loot, from the day this is on: resurrections, buffs, herbs, veins, a big fish, a Black Lotus
-- LEAN: a cast costs two table looks; everything else is asked at a loading screen, at a quest handed in, or when the list is in front of you
-- (never twice in E.ASK seconds). No ticker, nothing in the combat log.
local ADDON, NS = ...
local E = { ASK = 5, FULL = 300, ONCE = 400 }                -- (ONCE = how many buffed names are remembered, this session only, so one friend is one)
NS.WallEarn = E

local function plain(v) if v == nil or (issecretvalue and issecretvalue(v)) then return nil end return v end
local function G(n) return rawget(_G, n) end
local function ask(fn, ...)
  if type(fn) ~= "function" then return nil end
  local t = { pcall(fn, ...) }
  if not t[1] then return nil end
  return plain(t[2]), plain(t[3]), plain(t[4]), plain(t[5]), plain(t[6]), plain(t[7]), plain(t[8])
end
local function now() return ask(G("GetTime")) or 0 end
local function db()
  local d = NS.Walls and NS.Walls.DB()
  if not d then return nil end
  for _, k in ipairs({ "n", "parts" }) do d[k] = type(d[k]) == "table" and d[k] or {} end
  return d
end

-- WHAT THE GAME REMEMBERS -----------------------------------------------------------------------------------------------------------------
function E.Quest(ids)
  local f = C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted
  for _, id in ipairs(ids) do if ask(f, id) == true then return true end end
  return false
end
function E.Spell(ids)
  for _, id in ipairs(ids) do if ask(G("IsPlayerSpell"), id) == true or ask(G("IsSpellKnown"), id) == true then return true end end
  return false
end
--- An achievement (Arn: "let's not forget PvP achievements and stats"): Forever has two sets of the same one, either will do.
function E.Feat(ids)
  for _, id in ipairs(ids) do if select(4, ask(G("GetAchievementInfo"), id)) == true then return true end end
  return false
end
local function item(id) return (tonumber((ask(C_Item and C_Item.GetItemCount or G("GetItemCount"), id, true))) or 0) > 0 end
--- One of these skill lines at 300?
function E.Skill(lines)
  local best = 0
  local t = { pcall(G("GetProfessions") or error) }
  for i = 2, 7 do                                            -- (some of the answers are nil: never ipairs)
    local p = t[1] and plain(t[i])
    if p then
      local r = { pcall(G("GetProfessionInfo") or error, p) }
      if r[1] and lines[plain(r[8]) or 0] then best = math.max(best, tonumber(plain(r[4])) or 0) end
    end
  end
  return best
end
--- A number the game writes for a reader ("1,234").
function E.Num(id)
  local v = ask(G("GetStatistic"), id)
  return tonumber((tostring(v or ""):gsub("%D", ""))) or 0
end
--- The same counter of all your characters: each one's last number is kept.
function E.Sum(key, n)
  local d = db()
  if not d then return n end
  local t = type(d.n[key]) == "table" and d.n[key] or {}
  d.n[key] = t
  local me = ask(G("UnitName"), "player") or "?"
  if n > (t[me] or 0) then t[me] = n end
  local all = 0
  for _, v in pairs(t) do all = all + (tonumber(v) or 0) end
  return all
end
function E.Count(key) local d = db() return d and tonumber(d.n[key]) or 0 end

local function said(n) return (tostring(n):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")) end
local function upto(n, need) if n >= need then return true end return false, said(n) .. " of " .. said(need) end
local function stat(key, id, need, how, hint) return { how = how, hint = hint, got = function() return upto(E.Sum(key, E.Num(id)), need) end } end
local function own(key, need, how, hint) return { need = need, how = how, hint = hint, got = function() return upto(E.Count(key), need) end } end
local function feat(how, ids) return { how = how, got = function() return E.Feat(ids) end } end
--- Exalted with one of the eight home cities (Orgrimmar, Thunder Bluff, Undercity, Darkspear; Stormwind, Ironforge, Darnassus, Gnomeregan).
E.CITIES = { 76, 81, 68, 530, 72, 47, 69, 54 }
function E.Exalted(ids)
  for _, id in ipairs(ids) do
    local r = ask(C_Reputation and C_Reputation.GetFactionDataByID, id)
    local n = type(r) == "table" and plain(r.reaction) or select(3, ask(G("GetFactionInfoByID"), id))
    if (tonumber(n) or 0) >= 8 then return true end
  end
  return false
end
--- Do you wear something epic? (quality 4 or better)
function E.Epic()
  for slot = 1, 18 do if (tonumber((ask(G("GetInventoryItemQuality"), "player", slot))) or 0) >= 4 then return true end end
  return false
end
-- YOUR HONOR RANK, 1 to 14: the game keeps it as the renown of a hidden faction (its own rank window, pvprankframe.lua, reads it there); an achievement
-- says it too for five of them, also after a season began again.
E.HONOR = 2800
E.RANKFEATS = { [3] = { 62041, 64021 }, [7] = { 62042, 64022 }, [10] = { 62043, 64023 }, [13] = { 62044, 64024 }, [14] = { 62045, 64025 } }
function E.Rank()
  local r = ask(C_MajorFactions and C_MajorFactions.GetMajorFactionProgressionInfo, E.HONOR)
  local n = type(r) == "table" and tonumber(plain(r.renownLevel)) or 0
  for at, ids in pairs(E.RANKFEATS) do if at > n and E.Feat(ids) then n = at end end
  return n
end
--- The game's own word for it, in your language: "Grunt", "Corporal"; nil when it does not say.
function E.RankName(n, side)
  local first = Enum and Enum.PvPRanks and tonumber(Enum.PvPRanks.Rank_1) or 5
  local s = ask(G("GetText"), "PVP_RANK_" .. (first + n - 1) .. "_" .. (side == "Alliance" and 1 or 0), ask(G("UnitSex"), "player"))
  return type(s) == "string" and s ~= "" and not s:find("^PVP_RANK") and s or nil
end
local function when(how, fn) return { how = how, got = fn } end
local function quest(how, quests, spells) return { how = how, got = function() return E.Quest(quests) or E.Spell(spells or {}) end } end

local COOK, CRAFT = { [185] = true }, { [171] = true, [164] = true, [333] = true, [202] = true, [165] = true, [197] = true }
local function skill(key, lines, how) return { how = how, got = function() local n = E.Skill(lines) if n >= E.FULL then return true end return false, n .. " of " .. E.FULL end } end

-- THE PARTS OF A PAINTING THAT GROWS: { spells, items, fn }: one of them known or carried, or fn says so = that part is there (and stays, on every
-- character)
local function tier(line) local l, t = { [line] = true }, {} for i, n in ipairs({ 75, 150, 225, 300 }) do t[i] = { {}, {}, function() return E.Skill(l) >= n end } end return t end
E.PARTS = {
  totems = { { { 8071, 2484, 8075 }, { 5175 } }, { { 3599, 8227, 1535 }, { 5176 } }, { { 5394, 8166, 5675 }, { 5177 } }, { { 8177, 8512, 10595 }, { 5178 } } },
  stances = { { { 2457 } }, { { 71 } }, { { 2458 } } },
  forms = { { { 5487, 9634 } }, { { 1066 } }, { { 768 } }, { { 783 } } },
  demons = { { { 688 } }, { { 697 } }, { { 712 } }, { { 691 } } },
}
local WORDS = { totems = { "earth", "fire", "water", "air" }, stances = { "Battle", "Defensive", "Berserker" }, forms = { "the bear", "the seal", "the cat", "travel form" },
  demons = { "the imp", "the voidwalker", "the succubus", "the felhunter" } }
local TIERS = { "Apprentice", "Journeyman", "Expert", "Artisan" }
local TRADES = { pherb = { 182, "Herbalism" }, pmine = { 186, "Mining" }, pleather = { 165, "Leatherworking" }, pench = { 333, "Enchanting" }, psmith = { 164, "Blacksmithing" },
  palch = { 171, "Alchemy" }, ptail = { 197, "Tailoring" }, peng = { 202, "Engineering" }, pcook = { 185, "Cooking" }, pfish = { 356, "Fishing" } }
for key, t in pairs(TRADES) do E.PARTS[key], WORDS[key] = tier(t[1]), TIERS end
function E.Look(key)
  local d, at = db(), now()
  E.partAt = E.partAt or {}
  local have = d and (type(d.parts[key]) == "table" and d.parts[key] or {}) or {}
  if d then d.parts[key] = have end
  if not E.partAt[key] or at - E.partAt[key] >= E.ASK then
    E.partAt[key] = at
    for i, p in ipairs(E.PARTS[key]) do
      if not have[i] then
        local yes = E.Spell(p[1])
        for _, id in ipairs(p[2] or {}) do yes = yes or item(id) end
        if p[3] then yes = yes or p[3]() end
        have[i] = yes or nil
      end
    end
  end
  local n = 0
  for i = 1, #E.PARTS[key] do if have[i] then n = n + 1 end end
  return n, have
end
local function grows(key, how)
  return { how = how, parts = key, has = function(i) local _, have = E.Look(key) return have[i] == true end,
    got = function() local n = E.Look(key) return n > 0, n .. " of " .. #E.PARTS[key] end }
end
function E.PartName(key, i) return WORDS[key][i] end

E.RULES = {
  totems = grows("totems", "A totem quest: earth, fire, water, air"),
  stances = grows("stances", "A stance: battle, defensive, berserker"),
  -- one for each class (ids: BiSMemories' ClassQuest.lua and its report; some of them not yet seen in the game)
  shaman = quest("The Darkreaver Menace", { 8258, 97169, 7668 }),
  paladin = quest("Your charger's quest", { 7647, 97185 }, { 23214 }),
  warlock = quest("Dreadsteed of Xoroth", { 7631 }, { 23161 }),
  druid = quest("Cat Form or Aquatic Form", { 98397, 98362, 98393, 98340, 5061, 31 }, { 768, 1066 }),
  mage = quest("Fragmented Magic", { 9364 }, { 28272 }),
  priest = quest("Blood of Morphaz", { 8257 }),
  warrior = quest("Whirlwind Weapon", { 1792 }),
  rogue = quest("The Talisman of Kazdor", { 80411, 80455 }),
  hunter = quest("Your first pet", { 6081 }, { 1515 }),
  -- fishing, gathering, making
  bigfish = own("bigfish", 1, "A fish of 50 pounds or more"),
  water = stat("water", 1518, 500, "500 fish"),
  lotus = own("lotus", 1, "Pick a Black Lotus", "The rarest flower. One is enough."),
  herbs = own("herbs", 300, "Pick 300 herbs"),
  mine = own("mine", 300, "Mine 300 times"),
  feast = skill("feast", COOK, "Artisan cook (300)"),
  craft = skill("craft", CRAFT, "Artisan in any craft (300)"),
  dust = stat("dust", 181, 200, "Disenchant 200 things"),
  -- being kind, and just playing
  rez = own("rez", 50, "Bring 50 people back to life"),
  buff = own("buff", 250, "Buff 250 people outside your group", "Be good to people you do not know."),
  heal = stat("heal", 198, 1000000, "A million healing"),
  hug = stat("hug", 1042, 25, "25 hugs", "Somebody here needs one. So do 24 more."),
  camp = stat("camp", 64222, 25, "Camp 25 times"),
  fly = stat("fly", 349, 200, "200 flights"),
  ghost = stat("ghost", 60, 100, "Die 100 times", "Keep falling. Keep getting up."),
  -- fighting other players (Arn: "PvP achievements and stats more gritty")
  hk = stat("hk", 588, 1000, "1,000 honorable kills"),
  kb = stat("kb", 1487, 250, "250 killing blows"),
  flag = stat("flag", 395, 25, "Capture 25 flags in Warsong Gulch"),
  base = stat("base", 64348, 50, "Assault 50 bases in Arathi Basin"),
  tower = stat("tower", 394, 25, "Capture 25 towers in Alterac Valley"),
  snow = feat("Exalted in Alterac Valley", { 62046, 64026 }),
  canoe = feat("Exalted in the Darkspear Islands", { 62049, 64029 }),
  noman = stat("noman", 381, 100, "100 honorable kills out in the world"),
  duel = stat("duel", 319, 50, "Win 50 duels"),
  dead = stat("dead", 1501, 100, "Killed by other players 100 times", "They know your name by now."),
  -- the big moments
  sixty = when("Reach level 60", function() return (tonumber((ask(G("UnitLevel"), "player"))) or 0) >= 60 end),
  mount = when("Ride your first mount", function() return ask(G("IsMounted")) == true or E.Num(339) > 0 or E.Spell({ 33388, 33391 }) end),
  epic = when("Wear your first epic", function() return E.Epic() or E.Num(342) > 0 end),
  exalt = when("Exalted with a home city", function() return E.Exalted(E.CITIES) end),
  spelunk = feat("Master Spelunker: every dungeon", { 62033, 64018 }),
  eye = stat("eye", 1098, 5, "Kill Onyxia 5 times"),
  rag = own("rag", 1, "Kill Ragnaros"),
  flagone = stat("flag", 395, 1, "Your first flag in Warsong Gulch"),
  chain = when("Learn Chain Heal", function() return E.Spell({ 1064, 10622, 10623 }) end),
  forms = grows("forms", "A form: bear, aquatic, cat, travel"),
  demons = grows("demons", "A demon: imp, voidwalker, succubus, felhunter"),
}
for i = 1, 14 do E.RULES["rank" .. i] = { how = "Honor rank " .. i, got = function() return upto(E.Rank(), i) end } end
for key, t in pairs(TRADES) do E.RULES[key] = grows(key, t[2] .. ": 75, 150, 225, 300") end

-- OUR OWN COUNT --------------------------------------------------------------------------------------------------------------------------
-- (rank 1 of each: every rank has its name)
E.CASTS = {
  rez = { 2008, 2006, 7328, 20484, 50769 },
  buff = { 1126, 467, 1243, 14752, 976, 1459, 19740, 19742, 20217, 1038, 546, 131, 5697, 132 },
  herbs = { 2366 }, mine = { 2575 },
}
E.FISH = { [13878] = true, [13879] = true, [13880] = true, [13887] = true, [13914] = true, [13915] = true, [13916] = true, [13917] = true }
E.LOTUS = 13468
E.RAGNAROS = 672                                             -- (his encounter id: the kill is said by the game, there is no counter for him)
E.kind, E.buffed, E.buffs = {}, {}, 0
local function name(id) return ask(C_Spell and C_Spell.GetSpellName or G("GetSpellInfo"), id) end
--- What this cast counts for: "rez", "buff", "herbs", "mine", or false. Asked once a spell.
function E.KindOf(id)
  local k = E.kind[id]
  if k ~= nil then return k end
  if not E.names then
    E.names = {}
    for what, ids in pairs(E.CASTS) do for _, i in ipairs(ids) do local n = name(i) if n then E.names[n] = what end end end
  end
  local n = name(id)
  if not n then return false end                             -- (not loaded yet: ask again next time)
  k = E.names[n] or false
  E.kind[id] = k
  return k
end
function E.Add(key)
  local d = db()
  if not d then return end
  d.n[key] = E.Count(key) + 1
  if d.n[key] == E.RULES[key].need and NS.Walls.Soon then NS.Walls.Soon() end
end
--- The cast goes out: who it is for is only said here.
function E.Sent(target, cast, id)
  id = plain(id)
  if not id or E.KindOf(id) ~= "buff" then return end
  target, cast = plain(target), plain(cast)
  E.out = nil
  if type(target) ~= "string" or target == "" or not cast then return end
  if target == ask(G("UnitName"), "player") or ask(G("UnitInParty"), target) or ask(G("UnitInRaid"), target) then return end
  if ask(G("UnitName"), "target") == target and ask(G("UnitIsPlayer"), "target") == false then return end      -- (a guard)
  E.out = { cast = cast, who = target }
end
function E.Done(cast, id)
  id = plain(id)
  local k = id and E.KindOf(id)
  if not k then return end
  if k ~= "buff" then return E.Add(k) end
  local o = E.out
  if not o or o.cast ~= plain(cast) then return end
  E.out = nil
  if E.buffed[o.who] then return end
  if E.buffs >= E.ONCE then E.buffed, E.buffs = {}, 0 end
  E.buffed[o.who], E.buffs = true, E.buffs + 1
  E.Add("buff")
end
--- A loot window: only what this is about, and only while it is not earned yet.
function E.Loot()
  if E.Count("bigfish") > 0 and E.Count("lotus") > 0 then return end
  local n = tonumber((ask(G("GetNumLootItems")))) or 0
  for i = 1, n do
    local link = ask(G("GetLootSlotLink"), i)
    local id = type(link) == "string" and tonumber(link:match("item:(%d+)"))
    if id == E.LOTUS and E.Count("lotus") == 0 then E.Add("lotus")
    elseif id and E.FISH[id] and E.Count("bigfish") == 0 then E.Add("bigfish") end
  end
end

E.ev = CreateFrame("Frame")
for _, e in ipairs({ "UNIT_SPELLCAST_SENT", "UNIT_SPELLCAST_SUCCEEDED" }) do
  if not (E.ev.RegisterUnitEvent and pcall(E.ev.RegisterUnitEvent, E.ev, e, "player")) then pcall(E.ev.RegisterEvent, E.ev, e) end
end
for _, e in ipairs({ "LOOT_READY", "LOOT_OPENED", "QUEST_TURNED_IN", "ENCOUNTER_END", "MAJOR_FACTION_RENOWN_LEVEL_CHANGED" }) do pcall(E.ev.RegisterEvent, E.ev, e) end
E.ev:SetScript("OnEvent", function(_, e, a, b, c, d, won)
  if not NS.DB() or not (NS.Walls and NS.Walls.On()) then return end
  if e == "UNIT_SPELLCAST_SUCCEEDED" then if a == "player" then E.Done(b, c) end
  elseif e == "UNIT_SPELLCAST_SENT" then if a == "player" then E.Sent(b, c, d) end
  elseif e == "QUEST_TURNED_IN" or e == "MAJOR_FACTION_RENOWN_LEVEL_CHANGED" then NS.Walls.Soon()
  elseif e == "ENCOUNTER_END" then if plain(a) == E.RAGNAROS and plain(won) == 1 then E.Add("rag") end
  else E.Loot() end
end)
