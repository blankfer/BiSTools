-- dev/apps/wallearn.lua - WHAT EARNS A WALLPAPER (Tools/WallEarn.lua, 24 Dec 2026): what the game remembers, its counters, skills, and our own count.
return function(H)
  local ok, NS, R, E = H.ok, H.NS, H.R, _G
  local W, WL, D = NS.WallEarn, NS.Walls, BiSTheme.Deck
  local names, keep = { "GetStatistic", "GetTime", "C_Timer", "C_QuestLog", "C_Spell", "C_Item", "IsPlayerSpell", "IsSpellKnown", "GetProfessions", "GetProfessionInfo", "UnitName", "UnitInParty", "UnitInRaid", "UnitIsPlayer",
    "GetNumLootItems", "GetLootSlotLink", "issecretvalue", "GetAchievementInfo" }, {}
  for _, n in ipairs(names) do keep[n] = rawget(E, n) end
  local on, notify = R:Enabled("deck"), D.Notify
  R:SetEnabled("deck", true)
  local clock, stats, quests, spells, bags, later, notes = 400000, {}, {}, {}, {}, {}, {}
  local me, target, party, loot, skills = "Ann", nil, {}, {}, {}
  local SPELL = { [2008] = "Ancestral Spirit", [10881] = "Ancestral Spirit", [1126] = "Mark", [2366] = "Herb Gathering", [2575] = "Mining", [403] = "Lightning Bolt" }
  E.issecretvalue = function(v) return v == "SECRET" end E.GetTime = function() return clock end
  E.C_Timer = { After = function(s, fn) if s == WL.LOOK then later[#later + 1] = fn end end, NewTicker = keep.C_Timer and keep.C_Timer.NewTicker }
  E.GetStatistic = function(id) return stats[id] or "--" end
  E.C_QuestLog = setmetatable({ IsQuestFlaggedCompleted = function(id) return quests[id] or false end }, { __index = keep.C_QuestLog })
  E.C_Spell = setmetatable({ GetSpellName = function(id) return SPELL[id] end }, { __index = keep.C_Spell })
  E.C_Item = setmetatable({ GetItemCount = function(id) return bags[id] or 0 end }, { __index = keep.C_Item })
  E.IsPlayerSpell = function(id) return spells[id] or false end E.IsSpellKnown = function() return false end E.GetAchievementInfo = nil
  E.GetProfessions = function() return nil, nil, nil, nil, 5 end E.GetProfessionInfo = function(i) if i == 5 then return "Cooking", 1, skills[185] or 0, 300, 1, 1, 185 end end
  E.UnitName = function(u) if u == "player" then return me end if u == "target" then return target end end
  E.UnitInParty = function(n) return party[n] or false end E.UnitInRaid = function() return nil end E.UnitIsPlayer = function() return target ~= "Guard" end
  E.GetNumLootItems = function() return #loot end E.GetLootSlotLink = function(i) return loot[i] end
  D.Notify = function(n) notes[#notes + 1] = n return "card" end
  local db = WL.DB() db.had, db.n, db.parts = nil, nil, nil
  W.names, W.kind, W.buffed, W.buffs, W.partAt, WL.due = nil, {}, {}, 0, nil, nil
  local function got(key) WL.asked, W.partAt = {}, nil return WL.Got(key) end
  local function look() local t = later later = {} for _, fn in ipairs(t) do fn() end end

  for k, r in pairs(W.RULES) do local yes, far = got(k) ok(yes == false and r.how and (far == nil or far:find(" of ")), k .. ": not yours, and it says what earns it", tostring(far)) end
  for _, k in ipairs(WL.ORDER) do ok(WL.RULES[k], "a rule for " .. k) end local n = 0 for _ in pairs(WL.RULES) do n = n + 1 end ok(n == #WL.ORDER, "and every rule is in the list", n)

  -- WHAT THE GAME REMEMBERS
  quests[8258] = true ok(got("shaman"), "a quest you did long ago") quests[8258] = nil quests[7647] = "SECRET" ok(not got("paladin"), "a hidden answer: no") quests[7647] = nil
  spells[768] = true ok(got("druid"), "Cat Form known") spells[768] = nil
  -- ITS COUNTERS, all your characters together
  stats[1518] = "312" ok(select(2, got("water")) == "312 of 500", "312 fish") me = "Bob" stats[1518] = "150" ok(select(2, got("water")) == "462 of 500", "and the other one's 150", select(2, got("water")))
  stats[1518] = "188" ok(got("water") and db.n.water.Ann == 312, "500 together") stats[1518] = "--" ok(got("water"), "a character that cannot say keeps its last number") me = "Ann"
  stats[198] = "999,999" ok(select(2, got("heal")) == "999,999 of 1,000,000", "a number written for a reader", select(2, got("heal"))) stats[198] = "1,000,000" ok(got("heal"), "a million") stats[198] = "SECRET" ok(got("heal"), "hidden: what it was")
  -- SKILLS
  skills[185] = 299 ok(select(2, got("feast")) == "299 of 300" and not got("craft"), "cooking 299") skills[185] = 300 ok(got("feast") and not got("craft"), "300; it is no craft")
  -- a trade's painting: a part at 75, 150, 225 and 300, and only its own trade's
  skills[185] = 74 ok(not got("pcook"), "74: not a cook yet") for i, n in ipairs({ 75, 150, 225, 300 }) do skills[185] = n - 1 got("pcook") ok(not WL.RULES.pcook.has(i), "one short of " .. n) skills[185] = n got("pcook") ok(WL.RULES.pcook.has(i) and not (i < 4 and WL.RULES.pcook.has(i + 1)), "a part at " .. n) end
  skills[185] = 1 ok(select(2, got("pcook")) == "4 of 4" and not got("pfish") and W.PartName("pcook", 4) == "Artisan" and W.PartName("pfish", 1) == "Apprentice", "a new cook on another character: the feast stays whole; no fisher")
  do local LINE = { pherb = 182, pmine = 186, pleather = 165, pench = 333, psmith = 164, palch = 171, ptail = 197, peng = 202, pcook = 185, pfish = 356 } local gpi = E.GetProfessionInfo for key, line in pairs(LINE) do db.parts = nil E.GetProfessionInfo = function(i) if i == 5 then return "x", 1, 160, 300, 1, 1, line end end
    local n = 0 for k in pairs(LINE) do if got(k) then n = n + 1 end end ok(n == 1 and select(2, got(key)) == "2 of 4", key .. ": its own trade, two parts at 160", n) end E.GetProfessionInfo = gpi db.parts = nil end
  E.GetProfessions = nil ok(not got("feast"), "a client without them") 
  -- FIGHTING OTHER PLAYERS: Forever's own counters and achievements
  for key, t in pairs({ hk = { 588, 1000 }, kb = { 1487, 250 }, flag = { 395, 25 }, base = { 64348, 50 }, tower = { 394, 25 }, noman = { 381, 100 }, duel = { 319, 50 }, dead = { 1501, 100 } }) do
    stats[t[1]] = tostring(t[2] - 1) ok(not got(key), key .. ": one short") stats[t[1]] = tostring(t[2]) ok(got(key), key .. ": " .. t[2]) stats[t[1]] = nil end
  local feats = {} E.GetAchievementInfo = function(id) return id, "n", 10, feats[id] or false end
  for key, ids in pairs({ snow = { 62046, 64026 }, canoe = { 62049, 64029 } }) do for _, id in ipairs(ids) do ok(not got(key), key .. ": not exalted") feats[id] = true ok(got(key), key .. ": " .. id) feats[id] = nil end end
  feats[62046] = "SECRET" ok(not got("snow"), "a hidden answer: no") feats[62046] = nil
  for i, id in ipairs({ 62041, 62042, 62043, 62044, 62045 }) do feats[id] = true ok(select(2, got("rank")) == i .. " of 5" and WL.RULES.rank.has(i), "a rank, a piece of armour", i) end
  for i = 1, 5 do db.parts.rank = nil feats = { [64020 + i] = true } ok(got("rank") and WL.RULES.rank.has(i) and not WL.RULES.rank.has(i % 5 + 1), "the other set of the same ones", i) end feats, db.parts.rank = {}, nil E.GetAchievementInfo = nil

  -- OUR OWN COUNT
  local function cast(id, who, guid) W.ev:GetScript("OnEvent")(W.ev, "UNIT_SPELLCAST_SENT", "player", who, guid or "g", id) W.ev:GetScript("OnEvent")(W.ev, "UNIT_SPELLCAST_SUCCEEDED", "player", guid or "g", id) end
  cast(2008, "Cid") cast(10881, "Cid") ok(W.Count("rez") == 2, "two back on their feet, any rank", W.Count("rez")) cast(403, "Cid") cast(2366) cast(2575) ok(W.Count("herbs") == 1 and W.Count("mine") == 1 and W.Count("rez") == 2, "a herb, a vein, and a bolt that is nothing")
  W.ev:GetScript("OnEvent")(W.ev, "UNIT_SPELLCAST_SUCCEEDED", "party1", "x", 2008) ok(W.Count("rez") == 2, "somebody else's is not yours")
  cast(1126, "Stranger") cast(1126, "Stranger") ok(W.Count("buff") == 1, "a stranger, once", W.Count("buff")) party.Friend = true cast(1126, "Friend") cast(1126, "Ann") cast(1126, "") cast(1126, "SECRET") target = "Guard" cast(1126, "Guard") ok(W.Count("buff") == 1, "your group, yourself, nobody, a hidden name, a guard: no", W.Count("buff"))
  W.Sent("Two", "a", 1126) W.Done("b", 1126) ok(W.Count("buff") == 1, "one that did not go off") cast("SECRET", "Three") ok(W.Count("buff") == 1, "a hidden spell")
  for i = 1, W.ONCE + 5 do W.buffed["n" .. i] = true end W.buffs = W.ONCE cast(1126, "New") ok(W.Count("buff") == 2 and W.buffs == 1, "the list of names stays short")
  later = {} db.n.rez = 49 cast(2008, "Cid") ok(#later == 1 and got("rez"), "the fiftieth: a look at once", #later) WL.due = nil
  local C0 = db.n.rez R:SetEnabled("deck", false) cast(2008, "Cid") ok(db.n.rez == C0, "the phone off: nothing is counted") R:SetEnabled("deck", true)
  -- loot
  loot = { "|Hitem:6291:0|h[x]|h", "|cff1eff00|Hitem:13878::::|h[53 Pound Yellowtail]|h|r" } W.ev:GetScript("OnEvent")(W.ev, "LOOT_READY") W.ev:GetScript("OnEvent")(W.ev, "LOOT_OPENED") ok(W.Count("bigfish") == 1 and W.Count("lotus") == 0 and got("bigfish"), "a 53 pound fish, once")
  loot = { "SECRET", "item:13468" } W.ev:GetScript("OnEvent")(W.ev, "LOOT_READY") ok(got("lotus"), "a Black Lotus") local asked = 0 E.GetNumLootItems = function() asked = asked + 1 return 0 end W.ev:GetScript("OnEvent")(W.ev, "LOOT_READY") ok(asked == 0, "both earned: a loot window is not looked at any more")

  -- A PAINTING THAT GROWS
  ok(not got("totems"), "no totem") spells[8071] = true ok(got("totems") and select(2, got("totems")) == "1 of 4" and WL.RULES.totems.has(1) and not WL.RULES.totems.has(2), "earth: it is yours, one of four")
  spells[8071] = nil bags[5177] = 1 ok(select(2, got("totems")) == "2 of 4" and WL.RULES.totems.has(1) and WL.RULES.totems.has(3), "the water totem in your bags; earth stays though this one never learned it", select(2, got("totems")))
  spells[2457], spells[71] = true, true ok(select(2, got("stances")) == "2 of 3", "two stances")
  for key, ids in pairs({ forms = { 5487, 1066, 768, 783 }, demons = { 688, 697, 712, 691 } }) do for i, id in ipairs(ids) do spells[id] = true ok(select(2, got(key)) == i .. " of 4" and WL.RULES[key].has(i) and W.PartName(key, i), key .. ": " .. id) spells[id] = nil end end
  db.had, notes = nil, {} WL.due = nil WL.Look() ok(#notes == 0, "the first look only learns")
  do ok(db.had["totems#1"], "and which parts") spells[3599] = true W.partAt = nil WL.Look() ok(#notes == 1 and notes[1].title == "Your painting grew" and notes[1].line:find("fire"), "a new totem: a word", #notes) W.partAt = nil WL.Look() ok(#notes == 1, "once") end
  -- once earned, for good; and not asked at every paint
  db.had = db.had or {} db.had.mage = true ok(got("mage"), "earned on another character: yours") db.had.mage = nil
  WL.asked = {} local calls = 0 E.C_QuestLog = { IsQuestFlaggedCompleted = function() calls = calls + 1 return false end } for _ = 1, 20 do WL.Got("rogue") end ok(calls == 2, "twenty paints: asked once", calls) clock = clock + W.ASK WL.Got("rogue") ok(calls == 4, "and again after a while", calls)
  E.C_QuestLog = nil E.GetStatistic = nil E.IsPlayerSpell = nil ok(not got("rogue") and not got("fly"), "a client without any of it: no, and no error")
  local Cost = dofile("../_bisdev/dev/cost.lua") if Cost and Cost.Count then local c = Cost.Count(function() for _ = 1, 50 do W.Done("g", 403) end end) ok(c <= 55, "BUDGET: fifty casts that count for nothing", c) end
  ok(not W.ev:GetScript("OnUpdate"), "no ticker")

  db.had, db.n, db.parts = nil, nil, nil W.names, W.kind, W.partAt, WL.asked, WL.due = nil, {}, nil, {}, nil D.Notify = notify R:SetEnabled("deck", on)
  for _, k in ipairs(names) do E[k] = keep[k] end
end
