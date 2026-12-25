-- dev/apps/navquests.lua - quests to hand in and the ways home (Tools/NavQuests.lua, Tools/NavHome.lua, 24 Dec 2026): one stop a person, the
-- round, a stop over when its quests are handed in (not when you stand there), the hearth offered only when it is quicker and yours to cast.
return function(H)
  local ok, NS, R, E = H.ok, H.NS, H.R, _G
  local N, Q, Hm, Tq = NS.Nav, NS.NavFind, NS.NavHome, NS.NavQuests
  local p = H.Page("nav").page
  local names = { "GetTime", "C_Timer", "C_QuestLog", "C_Map", "C_Item", "C_Container", "C_Spell", "IsPlayerSpell", "IsSpellKnown", "GetBindLocation", "UnitPosition", "UnitName", "UnitGUID", "UnitIsGhost", "issecretvalue", "PathlabAPI", "InCombatLockdown", "PlaySound", "C_CVar", "GetPlayerFacing" }
  local keep, Q0, N0 = {}, {}, { looked = N.looked, said = N.said }
  for _, n in ipairs(names) do keep[n] = rawget(E, n) end
  for _, k in ipairs({ "Lib", "Ready", "Get", "Quest", "Spots", "Mine", "Me", "Rect", "MapName", "Towns", "Zones", "Docks", "Trade" }) do Q0[k] = Q[k] end
  local town = NS.Town.Free
  local db = N.DB() local inns, takers = db.inns, db.takers db.inns, db.takers, db.hud = nil, nil, false
  local was = R:Enabled("nav") R:SetEnabled("nav", true)
  N.Stop(nil, true) N.looked, N.words = {}, nil

  -- THE WORLD: map m = 1000 x 1000 yards; continent 1: maps 1 to 4 in a row, west to east 0 .. -9000; continent 0: map 9
  local clock, later, me = 5000, {}, { n = -500, w = -500, inst = 1 }
  local RECT = { [1] = { 1, 0, 0 }, [2] = { 1, 0, -3000 }, [3] = { 1, 0, -9000 }, [1454] = { 1, 0, -8000 }, [1450] = { 1, 0, -20000 }, [9] = { 0, 0, 0 } }
  E.GetTime = function() return clock end E.issecretvalue = function(v) return v == "secret" end E.PathlabAPI = nil
  E.C_Timer = { After = function(s, fn) later[#later + 1] = { clock + s, fn } end }
  local function pass(s) local till = clock + s while clock < till - 1e-6 do clock = clock + 0.25
    local due = {} for i = #later, 1, -1 do if later[i][1] <= clock then due[#due + 1] = table.remove(later, i)[2] end end for _, fn in ipairs(due) do fn() end end end
  E.InCombatLockdown = function() return false end E.PlaySound = function() return true end E.UnitIsGhost = function() return false end E.GetPlayerFacing = function() return 0 end
  Q.Me = function() if me.hidden then return nil end return me.n, me.w, me.inst end
  Q.Rect = function(m) local r = RECT[m] return r and { inst = r[1], n = r[2], w = r[3], dn = -1000, dw = -1000 } or nil end
  Q.MapName = function(m) return ({ "Barrens", "Tanaris", "Winterspring", [9] = "Burning Steppes", [1454] = "Orgrimmar", [1450] = "Moonglade" })[m] end
  Q.Towns = function() return { { name = "Crossroads", spot = Q.Spot(1, 0.9, 0.5) }, { name = "Everlook", spot = Q.Spot(3, 0.6, 0.4) } } end
  Q.Zones = function() return {}, { Orgrimmar = 1454 } end
  Q.Trade = function() return {} end
  local dock = {} Q.Docks = function() local a, b = Q.Spot(1454, 0.5, 0.1), Q.Spot(9, 0.1, 0.1) a.dock = { kind = "zeppelin", toName = "the Steppes" } return { { stop = a.dock, at = a, to = b } } end
  local stand = me.w local function at(m, x, y) local s = Q.Spot(m, x, y) me.n, me.w, me.inst = s.n, s.w, s.inst clock = clock + 6 end

  -- THE BOOK
  local PEOPLE = { [2] = { [10] = { "Dokimi", { 1, 0.5, 0.3 }, "H" }, [11] = { "Bibbly", { 2, 0.5, 0.5 }, "AH" }, [12] = { "Ugkragg", { 9, 0.3, 0.3 }, "AH" }, [13] = { "Zelizax", { 3, 0.6, 0.5 }, "AH" }, [14] = { "Alliance Man", { 1, 0.5, 0.5 }, "A" }, [15] = { "Nobody Knows", nil, "H" } },
    [3] = { [20] = { "Hot Crate", { 3, 0.6, 0.6 } } } }
  local ENDS = { [100] = { { 10 } }, [101] = { { 14, 10 } }, [102] = { { 11 } }, [103] = { { 12 } }, [104] = { { 13 } }, [105] = { nil, { 20 } }, [106] = { { 15 } } }
  local reads = 0
  Q.Lib = function() return {} end Q.Ready = function() return true end
  Q.Quest = function(id, f) reads = reads + 1 return f == "finishedBy" and ENDS[id] or nil end
  Q.Get = function(k, id, f) local x = PEOPLE[k] and PEOPLE[k][id] return x and (f == "name" and x[1] or f == "friendlyToFaction" and x[3]) or nil end
  Q.Mine = function(id) local x = PEOPLE[2][id] return x and x[3]:find("H", 1, true) ~= nil or false end
  Q.Spots = function(k, id) local x = PEOPLE[k] and PEOPLE[k][id] if not (x and x[2]) then return {} end local s = Q.Spot(x[2][1], x[2][2], x[2][3]) s.id = id return { s } end
  Tq.takers, Tq.kept, Hm.kept = {}, nil, nil

  -- YOUR LOG
  local log, way = {}, {}
  E.C_QuestLog = { GetNumQuestLogEntries = function() return #log end, GetInfo = function(i) return log[i] end, ReadyForTurnIn = function(id) return id ~= 999 end, IsComplete = function() return false end, GetNextWaypoint = function(id) if way[id] then return unpack(way[id]) end end }
  local function have(...) log = { { title = "Crafting", isHeader = true, questID = 0 }, { title = "Not done", questID = 999 } } for _, q in ipairs({ ... }) do log[#log + 1] = { questID = q, title = "Craftsman's Writ: Thing " .. q } end Tq.kept = nil end
  local function gone(id) for i, q in ipairs(log) do if q.questID == id then table.remove(log, i) end end Tq.OnEvent(nil, "QUEST_TURNED_IN", id) pass(1) end
  local function rows() return p.rows(1) end
  local function row(words) for _, r in ipairs(rows()) do if r.text == words then return r end end end
  local function key(word) for _, k in ipairs(p.keys()) do if k.word == word then return k end end end

  -- WHAT YOU CARRY AND KNOW
  local items, cd, known, scd, bind = {}, {}, {}, {}, "The Crossroads"
  E.C_Item = setmetatable({ GetItemCount = function(i) return items[i] or 0 end, GetItemIconByID = function() return 1 end }, { __index = keep.C_Item })
  E.C_Container = setmetatable({ GetItemCooldown = function(i) local c = cd[i] if c then return c[1], c[2], 1 end return 0, 0, 1 end }, { __index = keep.C_Container })
  E.C_Spell = setmetatable({ GetSpellName = function(s) return ({ [556] = "Astral Recall", [3567] = "Teleport: Orgrimmar", [18960] = "Teleport: Moonglade" })[s] end, GetSpellCooldown = function(s) local c = scd[s] return { startTime = c and c[1] or 0, duration = c and c[2] or 0 } end }, { __index = keep.C_Spell })
  E.IsPlayerSpell = function(s) return known[s] == true end E.IsSpellKnown = E.IsPlayerSpell E.GetBindLocation = function() return bind end
  NS.Town.Free = function() return false end

  -- WHICH, WHERE
  at(1, 0.5, 0.5) have()
  ok(#Tq.Finished() == 0 and #Tq.List() == 0, "one not done, a headline: nothing to hand in")
  ok(row("6 to hand in") == nil and row("Nothing to hand in") == nil, "nothing finished: no line on the first page")
  have(100, 101, 102, 103, 104, 105, 106)
  local list, lost = Tq.List()
  ok(#list == 5 and #lost == 1 and lost[1].name == "Nobody Knows", "a stop a person, one nobody has a place for", #list .. " " .. #lost)
  ok(list[1].title == "Dokimi" and #list[1].quests == 2, "two quests of one person: one stop; the other side's man is not asked", list[1].title .. #list[1].quests)
  ok(list[2].title == "Bibbly" and list[3].title == "Zelizax" and list[4].title == "Hot Crate" and list[5].title == "Ugkragg", "nearest first, a thing on the ground too, over the sea last", list[3].title)
  ok(list[4].thing.obj == 20 and not list[4].thing.npc and list[1].thing.npc == 10, "who and what they are")
  local r0 = reads Tq.List() Tq.List(true) ok(reads == r0, "Questie is asked once a quest", reads - r0)
  way[106] = { 2, 0.1, 0.1 } ok(#Tq.List(true) == 6 and select(2, Tq.List())[1] == nil, "the game's own point, when Questie has no place") way[106] = { "secret", 1, 1 } ok(#select(2, Tq.List(true)) == 1, "a hidden answer is none") way = {}
  -- learned from your own feet: only what nobody knows
  E.C_Map = setmetatable({ GetBestMapForUnit = function() return 1 end }, { __index = keep.C_Map }) E.UnitName = function(u) return u == "npc" and "Old Man" or nil end
  Tq.Learn(100) ok(next(db.takers or {}) == nil, "Questie knows it: not kept") Tq.Learn(106) local k = db.takers[106]
  ok(k and k[1] == 1 and math.abs(k[2] - 0.5) < 0.001 and math.abs(k[3] - 0.5) < 0.001 and k[4] == "Old Man", "handed in where nobody knew: kept", k and k[2]) ok(#Tq.List(true) == 6 and Tq.List()[1].title == "Old Man", "and known the next time") db.takers = nil

  -- THE PAGE
  Tq.kept = nil N.words = nil
  local first = row("7 to hand in") ok(first and first.act.peek, "the first page says how many wait") first.act.fn()
  ok(rows()[1].text == "Hand in" and rows()[1].right == "5 places" and row("Dokimi").sub == "Thing 100, Thing 101, Barrens" and row("Dokimi").act.word == "GO", "a line a person: where, and which quests", row("Dokimi") and row("Dokimi").sub)
  ok(row("Thing 106").sub == "Nobody Knows takes it, nobody says where", "honest about the one without a place", row("Thing 106").sub)
  ok(p.big().word == "GO TO ALL 5", "the round", p.big() and p.big().word)
  do local l, r = Q.Lib, Q.Ready Q.Lib, Q.Ready = function() end, function() return false end
    for _, k in ipairs(p.keys()) do if k.word == "BACK" then k.fn() break end end N.Words("quests to hand in")
    ok(p.big() and p.big().word:find("^GO TO ALL"), "without Questie too: the game's own points and your own feet") Q.Lib, Q.Ready = l, r N.Words("") N.words = nil row("7 to hand in").act.fn() end
  H.Paint("nav", 1)
  key("BACK").fn()
  for _, w in ipairs({ "quests", "turn in", "hand in", "quest turn in", "writs" }) do N.Words(w) ok(rows()[1].text == "Hand in", "typed: " .. w, rows()[1].text) end
  N.Words("inn") ok(rows()[1].text ~= "Hand in", "the inn is still the inn") N.Words("")
  local n = 0 for _, r in ipairs(rows()) do if r.text == "Quests to hand in" then n = n + 1 end end ok(n == 0, "never twice on the first page")

  -- THE ROUND
  first = row("7 to hand in") first.act.fn() p.big().fn()
  ok(N.trip and N.trip.title == "Dokimi" and Tq.round and N.trip.note == "Hand in Thing 100, Thing 101. 4 more after this", "off to the nearest", N.trip and N.trip.note)
  ok(#N.DB().lately == 0 or N.DB().lately[1] ~= "Dokimi", "not among what you typed lately")
  ok(key("SKIP") and key("END") and not key("DONE"), "SKIP and END") local many = 0 for _, x in ipairs(p.keys()) do if x.word == "SKIP" then many = many + 1 end end ok(many == 1, "one SKIP")
  H.Paint("nav", 1)
  at(1, 0.5, 0.3) N.Tick() ok(N.trip.state == "here" and key("END") and not key("DONE"), "you stand there: not over yet")
  local g E.UnitGUID = function(u) if u == "npc" then return g end return "Player-1-2" end g = "Creature-0-1-1-1-10-00AB"
  N.OnEvent(nil, "GOSSIP_SHOW") ok(N.trip and N.trip.title == "Dokimi", "talking to him ends nothing")
  gone(100) ok(N.trip.title == "Dokimi" and N.trip.note, "one of his two: still his") gone(101) ok(N.trip.title == "Bibbly" and Tq.round.done == 1, "both: on to the next by itself", N.trip and N.trip.title)
  at(2, 0.5, 0.495) N.Tick() ok(N.trip.state == "here", "there") at(2, 0.5, 0.2) N.Tick() ok(N.trip and N.trip.state == "go" and N.trip.title == "Bibbly", "went off without handing it in: the arrow again")
  N.Keep() local saved = db.trip N.trip = nil Tq.trip, Tq.key, Tq.round = nil, nil, nil
  ok(N.Resume(saved) and N.trip.title == "Bibbly" and Tq.round and Tq.round.done == 1 and N.trip.thing.hand, "a /reload: the same round")
  key("SKIP").fn() ok(N.trip.title == "Zelizax", "SKIP: the next one", N.trip.title) gone(104) ok(N.trip.title == "Hot Crate", "a thing on the ground", N.trip.title) gone(105)
  ok(N.trip.title == "Ugkragg" and N.trip.at.dock, "over the sea: to the zeppelin first") gone(103) ok(not N.trip and not Tq.round and N.said == "Done, but for the ones you skipped", "all but the skipped one", N.said)
  have(102) N.said = nil Tq.Round() gone(102) ok(not N.trip and N.said == "All handed in", "the last one", N.said) ok(Tq.ev.events.QUEST_TURNED_IN and not Tq.ev.events.QUEST_REMOVED and not Tq.ev.events.PLAYER_ENTERING_WORLD, "off a round: one event")
  have(100, 102) Tq.Round() key("END").fn() ok(not N.trip and not Tq.round, "END ends the round") gone(100) ok(not N.trip, "and nothing starts by itself")
  have(100, 102) Tq.Round() N.Go({ key = "z", title = "Mailbox", kind = "place", box = true, spots = { Q.Spot(1, 0.1, 0.1) } }) ok(N.trip.title == "Mailbox" and not Tq.round, "off to a mailbox: the round is over") gone(100) ok(N.trip.title == "Mailbox", "nobody takes the arrow away") N.Stop(nil, true)
  have(102, 104) at(1, 0.5, 0.5) Tq.Round() ok(N.trip.title == "Bibbly") at(3, 0.5, 0.5) Tq.OnEvent(nil, "ZONE_CHANGED_NEW_AREA") pass(2) ok(N.trip.title == "Zelizax", "put down elsewhere: the nearest from there", N.trip.title) N.Stop()
  have(102, 103) at(1, 0.5, 0.5) Tq.Round() at(2, 0.5, 0.5) N.Tick() ok(N.trip.state == "here") at(9, 0.9, 0.9) N.Tick() ok(N.trip and N.trip.state == "go" and N.trip.title == "Bibbly", "summoned over the sea with it still in your log: the arrow goes on") N.Stop()
  -- one alone
  have(100, 102) at(1, 0.5, 0.5) N.said = nil Tq.Go(Tq.List()[2]) ok(N.trip.title == "Bibbly" and not Tq.round and not key("SKIP"), "GO on one: that one") gone(102) ok(not N.trip and N.said == "Handed in", "and then it is done", N.said)

  -- THE WAYS HOME
  have(102) at(3, 0.5, 0.5) Hm.kept = nil local far = Q.Spot(1, 0.8, 0.5)
  ok(#Hm.Ways() == 0 and #Hm.For(far) == 0, "nothing in the bags, nothing learned: nothing offered") items[6948] = 1
  local w = Hm.Ways()[1] ok(w.key == "hearth" and w.to == "The Crossroads" and w.p.m == 1 and w.left == 0, "the inn by its flight point, with or without a \"the\"")
  Hm.kept = nil local x = Hm.For(far)[1] ok(x and x.saves and math.abs(x.saves - (8700 - 100 - Hm.SLOW) / Hm.PACE) < 1, "how much it saves", x and x.saves)
  ok(Hm.Words(x) == "Hearthstone to The Crossroads saves about 12 min", "in words", Hm.Words(x))
  local a = Hm.Act(x.way) ok(a.item == 6948 and a.word == "HEARTH" and BiSTheme.Deck.IsSecure(a) and not a.fn, "a secure key: your click")
  Hm.kept = nil ok(#Hm.For(Q.Spot(3, 0.4, 0.5)) == 0, "a place close by: no hearth")
  cd[6948] = { clock - 60, 360 } Hm.kept = nil x = Hm.For(far)[1] ok(x and x.way.left == 300 and not Hm.Act(x.way) and Hm.Words(x) == "Hearthstone to The Crossroads is ready in 5 min", "five minutes to wait and still quicker: said, no key", x and Hm.Words(x))
  cd[6948] = { clock - 60, 3600 } Hm.kept = nil ok(#Hm.For(far) == 0, "an hour to wait: riding is quicker") known[556] = true Hm.kept = nil x = Hm.For(far) ok(#x == 1 and x[1].way.key == "recall" and Hm.Act(x[1].way).spell == "Astral Recall" and Hm.Act(x[1].way).word == "RECALL", "a shaman's own", #x)
  scd[556] = { clock, 1.5 } ok(Hm.Left({ id = 556 }) == 0, "the global cooldown is no wait") scd[556] = { "secret", 900 } ok(Hm.Left({ id = 556 }) == 0, "a hidden cooldown: the game will say") scd = {}
  cd = {} Hm.kept = nil ok(#Hm.For(far) == 1, "both to the same inn: one") known[556] = nil
  known[3567] = true Hm.kept = nil local tele for _, y in ipairs(Hm.Ways()) do if y.word == "TELEPORT" then tele = y end end ok(tele.no and tele.to == "Orgrimmar" and not Hm.Act(tele), "a mage without a rune: not offered") items[17031] = 1
  at(1, 0.5, 0.5) Hm.kept = nil x = Hm.For(Q.Spot(3, 0.6, 0.5)) ok(x[1] and x[1].way.spell == "Teleport: Orgrimmar", "with one: Teleport", x[1] and x[1].way.name)
  Hm.kept = nil x = Hm.For(Q.Spot(9, 0.3, 0.3)) ok(x[1] and x[1].way.to == "Orgrimmar", "over the sea: the city with the zeppelin") me.hidden = true Hm.kept = nil x = Hm.For(far) ok(x[1] and x[1].way.key == "hearth" and not x[1].saves and Hm.Words(x[1]) == "Hearthstone to The Crossroads", "in a dungeon: still offered, no guess about minutes", x[1] and Hm.Words(x[1])) me.hidden = nil
  known, items[17031] = {}, nil
  -- on the page and on the way
  have(100, 102) at(3, 0.5, 0.5) Hm.kept = nil N.words = nil Tq.Round() ok(N.trip.title == "Dokimi", "the hearth counted in: the one beside the inn first", N.trip.title)
  ok(key("HEARTH") and key("HEARTH").item == 6948 and p.say():find("HEARTH", 1, true) == nil and p.say():find("Hearthstone to The Crossroads saves about", 1, true), "HEARTH among the keys, and why", p.say())
  H.Paint("nav", 1) at(1, 0.9, 0.5) Hm.kept = nil ok(not key("HEARTH") and p.say() == "Hand in Thing 100. 1 more after this", "used it: gone", p.say()) N.Stop()
  at(3, 0.5, 0.5) Tq.kept, Hm.kept = nil, nil row("2 to hand in").act.fn() ok(row("Quicker") and row("Hearthstone").act.word == "USE", "on the list too") H.Paint("nav", 1) key("BACK").fn()
  -- where the inn is
  bind = "Bloodhoof" ok(Hm.Inn() == "Bloodhoof" and select(2, Hm.Inn()) == nil and #Hm.For(far) == 0, "an inn nobody knows the place of: not promised") Hm.kept = nil ok(#Hm.For(far) == 0) Hm.Listen(true) ok(Hm.ev.events.ZONE_CHANGED, "it learns by the next cast")
  at(1, 0.7, 0.2) Hm.OnEvent(nil, "UNIT_SPELLCAST_SUCCEEDED", "player", "x", 8690) Hm.OnEvent(nil, "ZONE_CHANGED") pass(3) ok(db.inns.Bloodhoof and math.abs(db.inns.Bloodhoof[2] - 0.7) < 0.001 and not Hm.ev.events.ZONE_CHANGED, "put down by the stone: that is where it is")
  at(1, 0.2, 0.2) Hm.OnEvent(nil, "HEARTHSTONE_BOUND") ok(math.abs(db.inns.Bloodhoof[2] - 0.2) < 0.001 and select(2, Hm.Inn()).m == 1, "bound here: here") bind = "Orgrimmar" ok(select(2, Hm.Inn()).m == 1454, "a city by its map")
  -- other addons
  local A = BiSToolsAPI have(100, 102) at(1, 0.5, 0.5) local l = A.QuestsToHandIn() ok(#l == 2 and l[1].name == "Dokimi" and l[1].map == 1 and l[1].quests[1]:find("Thing 100", 1, true) and l[1].fn == nil, "the door for others: the list") ok(A.HandIn() == true and N.trip.title == "Dokimi", "and the round") N.Stop()
  R:SetEnabled("nav", false) ok(A.HandIn() == nil and next(Tq.ev.events) == nil and next(Hm.ev.events) == nil, "Nav off: it hears nothing") R:SetEnabled("nav", true) ok(Tq.ev.events.QUEST_TURNED_IN and Hm.ev.events.HEARTHSTONE_BOUND, "on: it does")
  -- what a paint costs
  have(100, 102, 103, 104) at(3, 0.5, 0.5) items[6948] = 1 bind = "The Crossroads" Hm.kept = nil Tq.Round() local asks, real = 0, Hm.Ways Hm.Ways = function() asks = asks + 1 return real() end for _ = 1, 40 do p.rows(1) p.keys() p.say() end ok(asks <= 1, "forty paints: the ways are worked out once", asks) clock = clock + Hm.KEEP p.keys() ok(asks <= 2 and asks > 0, "and again after a while", asks) Hm.Ways = real N.Stop()

  N.Stop(nil, true) H.Dk.Hide() NS.Town.Free = town db.inns, db.takers, db.trip = inns, takers, nil N.looked, N.said, N.words, N.found = {}, nil, nil, nil
  for k2, v in pairs(Q0) do Q[k2] = v end Tq.takers, Tq.kept, Hm.kept, Hm.cast = {}, nil, nil, nil
  for _, n2 in ipairs(names) do E[n2] = keep[n2] end
  R:SetEnabled("nav", was)
end
