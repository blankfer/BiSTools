-- dev/apps/pvp.lua - the PvP cards (Arn's pick C, 22 Dec 2026): lifetime numbers from the game's statistics, a whole game recorded
-- (in, won, out: honor, marks, rep, rank), a /reload inside the game, a game left early, the goal in wins, QUEUE (target, then the
-- battlemaster's line picked), a battlemaster learned elsewhere, the queue on the card, every answer hidden.
-- The client's shapes, as measured live 21 Dec: statistics answer strings ("--" = never), GetCategoryNumAchievements three numbers,
-- faction 2800 is a major faction, GetInstanceInfo's map is its 8th answer, a queue's map name.
return function(H)
  local ok, NS, R, W, fireAll = H.ok, H.NS, H.R, H.W, H.fireAll
  local P = NS.PvP
  local def = H.Page("pvp")
  local p = def.page
  local db = P.DB()
  local G = _G
  local names = { "C_Reputation", "C_CurrencyInfo", "C_MajorFactions", "C_GossipInfo", "GetStatistic", "UnitFactionGroup", "IsInInstance",
    "GetInstanceInfo", "GetServerTime", "GetBattlefieldArenaFaction", "GetMaxBattlefieldID", "GetBattlefieldStatus",
    "GetBattlefieldTimeWaited", "GetZoneText", "UnitName", "GetBindingKey", "issecretvalue", "GetQuestID", "AcceptQuest",
    "IsQuestCompletable", "CompleteQuest", "GetQuestReward", "GetNumQuestChoices", "GetNumActiveQuests", "GetNumAvailableQuests",
    "SelectAvailableQuest", "SelectActiveQuest", "GetActiveTitle", "NITdatabase", "IsInGroup", "UnitIsGroupLeader", "IsInRaid", "GetUnitName" }
  local keep = { item = G.C_Item, games = db.games, cur = db.cur, masters = db.masters, said = P.said, want = P.want }
  for _, n in ipairs(names) do keep[n] = rawget(G, n) end

  local side = "Horde"
  local reps = { [889] = { name = "Warsong Outriders", reaction = 4, currentStanding = 606, currentReactionThreshold = 0, nextReactionThreshold = 3000 },
    [510] = { name = "The Defilers", reaction = 4, currentStanding = 1803, currentReactionThreshold = 0, nextReactionThreshold = 3000 },
    [729] = { name = "Frostwolf Clan", reaction = 8, currentStanding = 42999, currentReactionThreshold = 42000, nextReactionThreshold = 43000 },
    [2798] = { name = "Darkspear Raiders", reaction = 4, currentStanding = 739, currentReactionThreshold = 0, nextReactionThreshold = 3000 } }
  G.C_Reputation = { GetFactionDataByID = function(id) local r = reps[id] if not r then return nil end local c = {} for k, v in pairs(r) do c[k] = v end return c end }
  local honor = 9051
  G.C_CurrencyInfo = { GetCurrencyInfo = function(id) return id == 1792 and { quantity = honor, maxQuantity = 25000 } or nil end }
  local rank = { renownLevel = 6, renownReputationEarned = 535, renownLevelThreshold = 1650, currentWeekProgressiveMaxLevel = 11 }
  G.C_MajorFactions = { GetMajorFactionProgressionInfo = function(id) if id ~= 2800 then return nil end local c = {} for k, v in pairs(rank) do c[k] = v end return c end }
  local bags = { [20558] = 9 }
  G.C_Item = setmetatable({ GetItemCount = function(id) return bags[id] or 0 end }, { __index = keep.item })
  local stats = { [839] = "65", [840] = "41", [52] = "11", [105] = "5", [55] = "15", [51] = "9", [53] = "30", [49] = "23", [64179] = "9", [64176] = "4" }
  G.GetStatistic = function(id) return stats[id] or "--" end
  G.UnitFactionGroup = function() return side, side end
  local inside, map = false, nil
  G.IsInInstance = function() return inside, inside and "pvp" or "none" end
  G.GetInstanceInfo = function() return "Warsong Gulch", "pvp", 0, "", 10, 0, false, map, 10 end
  local clock = 1000000
  G.GetServerTime = function() return clock end
  G.GetBattlefieldArenaFaction = function() return 0 end
  local slots = { { "none" }, { "none" }, { "none" } }
  G.GetMaxBattlefieldID = function() return 3 end
  G.GetBattlefieldStatus = function(i) local s = slots[i] return s[1], s[2] end
  G.GetBattlefieldTimeWaited = function(i) return slots[i][3] or 0 end
  local zone = "Orgrimmar"
  G.GetZoneText = function() return zone end
  local npc, target
  local myName
  G.UnitName = function(u) if u == "npc" then return npc end if u == "target" then return target end if u == "player" and myName then return myName[1], myName[2] end return keep.UnitName(u) end
  G.GetBindingKey = function(b) return b == "INTERACTTARGET" and "NUMPADMULTIPLY" or nil end
  db.games, db.cur, db.masters, P.said, P.want = nil, nil, nil, nil, nil
  local function rows() return p.rows(1) end
  local function card(name)
    local out, on = {}, false
    for _, r in ipairs(rows()) do
      if r.head then on = r.text == name if on then out.head = r end
      elseif on then out[#out + 1] = r end
    end
    return out
  end

  -- THE CARDS, before any game is recorded: the game's own lifetime numbers
  local boxes = p.boxes(1)
  ok(boxes[1][2] == "63%" and boxes[2][2] == "9,051" and boxes[3][2] == "6", "the top: 63% won all your life, your honor, your rank", boxes[1][2], boxes[2][2])
  ok(p.kicker() == "65 GAMES  ·  63% WON", "the line on top: games and won", p.kicker())
  local wsg = card("Warsong Gulch")
  ok(wsg.head and #wsg == 2 and wsg[1].text == "45% won  ·  11 games", "Warsong Gulch: 45% won, 11 games (statistics 52 / 105)", wsg[1] and wsg[1].text)
  ok(wsg[2].text == "Warsong Outriders  NEUTRAL" and wsg[2].right == "606 / 3,000" and wsg[2].sub:find("win one here to guess", 1, true), "its faction, how far, and no guess before a win is recorded", wsg[2].sub)
  local av = card("Alterac Valley")
  ok(av[1].text == "77% won  ·  30 games" and av[2].sub == "EXALTED" and av[2].ink == "good", "Alterac Valley: 77%, Frostwolf EXALTED", av[2].sub)
  ok(card("Darkspear Islands")[2].text == "Darkspear Raiders  NEUTRAL", "Darkspear Islands: its own faction")
  -- QUEUE: in Orgrimmar each card targets its battlemaster
  ok(wsg[1].act and wsg[1].act.word == "QUEUE" and wsg[1].act.macro == "/targetexact Brakgul Deathbringer", "QUEUE on Warsong Gulch targets Brakgul Deathbringer")
  ok(card("Darkspear Islands")[1].act.macro == "/targetexact Gruga Bloodblade" and av[1].act.macro == "/targetexact Kartra Bloodsnarl", "every card its own battlemaster")
  ok(wsg[1].act.tip:find("NUMPAD *", 1, true), "the tip says which key talks (yours: Numpad *)", wsg[1].act.tip)
  ok(wsg[1].act.ok() == true and p.say() == "TARGETED - NOW PRESS NUMPAD *", "pressed: it says to press your Interact key", p.say())
  -- the talk opens: the battleground's line is picked for you - only for that battlemaster, only after QUEUE
  local picked
  G.C_GossipInfo = { GetOptions = function() return { { gossipOptionID = 41, name = "Goodbye" }, { gossipOptionID = 42, name = "I would like to go to the battleground." } } end,
    SelectOption = function(id) picked = id end }
  npc = "Karus"
  fireAll("GOSSIP_SHOW")
  ok(picked == nil, "the banker's window: nothing picked")
  R:SetEnabled("pvp", true)
  npc = "Brakgul Deathbringer"
  fireAll("GOSSIP_SHOW")
  ok(picked == 42 and p.say() == nil, "his window: the battleground's line is picked", picked)
  picked = nil
  fireAll("GOSSIP_SHOW")
  ok(picked == nil, "talking to him again later: nothing picked by itself")
  W.runAfters(1)
  wsg[1].act.ok()
  W.now = W.now + P.WANT_FOR + 1
  fireAll("GOSSIP_SHOW")
  ok(picked == nil, "QUEUE pressed long ago: nothing picked")
  -- the queue on the card
  slots[2] = { "queued", "Warsong Gulch", 130000 }
  slots[3] = { "queued", "Darkspear Island" }
  ok(card("Warsong Gulch").head.right == "QUEUED 2:10" and card("Darkspear Islands").head.right == "QUEUED 0:00", "queued: on the card, with the wait (a cut-short name still found)", card("Warsong Gulch").head.right)
  slots[2] = { "confirm", "Warsong Gulch" }
  ok(card("Warsong Gulch").head.right == "READY!", "the queue pops: READY!")
  slots[2], slots[3] = { "none" }, { "none" }
  -- a battlemaster learned somewhere else: Thunder Bluff
  zone = "Thunder Bluff"
  ok(card("Arathi Basin")[1].act == nil, "a city with no battlemaster known: no QUEUE")
  npc = "Martin Lindsey"
  local E = Enum and Enum.PlayerInteractionType
  fireAll("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", E and E.BattleMaster or 23)
  slots[1] = { "queued", "Arathi Basin" }
  fireAll("UPDATE_BATTLEFIELD_STATUS", 1)
  ok(db.masters and db.masters["Thunder Bluff"] and db.masters["Thunder Bluff"].ab == "Martin Lindsey", "queued right after his window: learned as Arathi Basin's")
  ok(card("Arathi Basin")[1].act.macro == "/targetexact Martin Lindsey", "and the card's QUEUE targets him now")
  npc = "Thunder Bluff Banker"
  fireAll("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", 3)
  W.now = W.now + 10
  slots[2] = { "queued", "Warsong Gulch" }
  fireAll("UPDATE_BATTLEFIELD_STATUS", 2)
  ok(db.masters["Thunder Bluff"].wsg == nil, "a queue long after a battlemaster, a banker's window: nobody learned")
  slots[1], slots[2] = { "none" }, { "none" }
  zone = "Orgrimmar"

  -- A WHOLE GAME: in, won, out
  inside, map = true, 489
  fireAll("PLAYER_ENTERING_WORLD")
  ok(db.cur and db.cur.key == "wsg" and db.cur.snap.honor == 9051, "into Warsong Gulch: the game starts, what you had is kept")
  honor, bags[20558] = 9731, 12
  reps[889].currentStanding = 722
  rank.renownReputationEarned = 635
  clock = clock + 900
  fireAll("PLAYER_ENTERING_WORLD")
  ok(db.cur and db.cur.at == 1000000, "a /reload inside: the same game")
  fireAll("PVP_MATCH_COMPLETE", 0, 1335)
  inside = false
  fireAll("PLAYER_ENTERING_WORLD")
  local g = db.games and db.games[1]
  ok(g and g.key == "wsg" and g.won == true and g.secs == 1335 and g.honor == 680 and g.marks == 3 and g.rep == 116 and g.rank == 100 and db.cur == nil,
    "out: the game kept - won, 22 min, 680 honor, 3 marks, 116 rep, 100 rank points", g and g.honor, g and g.rep)
  wsg = card("Warsong Gulch")
  ok(wsg[1].right == "|cff8fe3a8W|r" and wsg[1].sub == "680 honor a win", "the card: your last games and honor a win", wsg[1].sub)
  ok(wsg[2].sub == "~20 wins to Friendly, ~356 to Exalted", "the goal: rep left / 116 a win (Warsong Gulch pays nothing for a loss)", wsg[2].sub)
  -- THE RANK CARD: before AB/DSI games, WSG best (100 points in 1335 s), AV last with no rank points
  local rk = card("PvP Rank")
  ok(rk.head.right == "RANK 6" and rk[1].text == "635 / 1,650 points" and rk[1].right == "cap rank 11", "the rank card: points to the next rank, this week's cap", rk[1].text)
  ok(rk[1].sub == "~11 games of Warsong Gulch to rank 7", "how many games of the best battleground to the next rank (1015 left / 100 a game)", rk[1].sub)
  ok(rk[2].text == "1  Warsong Gulch" and rk[2].right == "~270 an hour" and rk[2].ink == "good", "best first: Warsong Gulch, points an hour", rk[2].right)
  ok(rk[#rk].text == "-  Alterac Valley" and rk[#rk].right == "no rank points", "Alterac Valley last: no rank points (Arn)")
  ok(rk[3].right == "no games yet" and rk[4].right == "no games yet", "the others: no games yet")
  -- a loss that pays rep: the goal counts games, at your win rate
  inside, map = true, 489
  fireAll("PLAYER_ENTERING_WORLD")
  reps[889].currentStanding = 762
  fireAll("PVP_MATCH_COMPLETE", 1, 400)
  inside = false
  fireAll("PLAYER_ENTERING_WORLD")
  ok(db.games[1].won == false and db.games[1].rep == 40, "a loss: kept as lost, with its rep")
  ok(card("Warsong Gulch")[2].sub:find("^~%d+ games to Friendly"), "a loss pays too: the goal is in games", card("Warsong Gulch")[2].sub)
  -- left before the end: kept as left, never as a win
  inside, map = true, 30
  fireAll("PLAYER_ENTERING_WORLD")
  clock = clock + 120
  inside = false
  fireAll("PLAYER_ENTERING_WORLD")
  ok(db.games[1].key == "av" and db.games[1].left and not db.games[1].won and db.games[1].secs == 120, "left before the end: kept as left, 2 minutes")
  ok(card("Alterac Valley")[1].sub == nil, "Alterac Valley: no win yet, no honor line")
  -- kept to P.KEEP
  for i = 1, P.KEEP + 5 do table.insert(db.games, { key = "ab", won = i % 2 == 0 }) end
  inside, map = true, 529
  fireAll("PLAYER_ENTERING_WORLD")
  inside = false
  fireAll("PLAYER_ENTERING_WORLD")
  ok(#db.games == P.KEEP, "at most " .. P.KEEP .. " games kept", #db.games)

  -- THE ALTERAC VALLEY HAND-INS: 45 scraps = two hand-ins to Smith Regzar, from one talk
  zone = "Alterac Valley"
  ok(#card("Alterac Valley") == 2, "carrying nothing for a hand-in: no TURN IN rows")
  bags[17422], bags[17306] = 45, 1
  local avc = card("Alterac Valley")
  local scr, bl
  for _, r in ipairs(avc) do
    if r.text == "45 Armor Scraps" then scr = r end
    if r.text == "1 Stormpike Soldier's Blood" then bl = r end
  end
  ok(scr and scr.right == "x2" and scr.sub == "to Smith Regzar" and scr.act.word == "TURN IN" and scr.act.macro == "/targetexact Smith Regzar", "45 scraps: TURN IN to Smith Regzar, twice over", scr and scr.right)
  ok(bl and bl.act.macro == "/targetexact Primalist Thurloga", "the blood: to Primalist Thurloga")
  local log = {}
  local function fire(e) fireAll(e) end
  G.C_GossipInfo = { GetActiveQuests = function() return {} end,
    GetAvailableQuests = function() return bags[17422] >= 20 and { { questID = 6741, title = "More Booty!", repeatable = true } } or {} end,
    SelectAvailableQuest = function(id) log[#log + 1] = "pick " .. id end, SelectActiveQuest = function(id) log[#log + 1] = "act " .. id end,
    GetOptions = function() return {} end, SelectOption = function() end }
  G.IsQuestCompletable = function() return bags[17422] >= 20 end
  G.CompleteQuest = function() log[#log + 1] = "complete" end
  G.GetNumQuestChoices = function() return 0, 0 end
  G.GetQuestReward = function() log[#log + 1] = "reward" bags[17422] = bags[17422] - 20 end
  local accepted
  G.AcceptQuest = function() accepted = true end
  G.GetQuestID = function() return 6741 end
  -- a window before any press: never touched
  npc = "Smith Regzar"
  fire("GOSSIP_SHOW")
  ok(#log == 0, "talking to him with no TURN IN pressed: nothing touched")
  ok(scr.act.ok() == true and p.say() == "TARGETED - NOW PRESS NUMPAD *", "TURN IN pressed: press Interact to talk", p.say())
  -- someone else's window: never touched
  npc = "Frostwolf Bowman"
  fire("GOSSIP_SHOW")
  ok(#log == 0, "another NPC's window: nothing touched")
  npc = "Smith Regzar"
  fire("GOSSIP_SHOW") fire("QUEST_PROGRESS") fire("QUEST_COMPLETE")
  fire("GOSSIP_SHOW") fire("QUEST_PROGRESS") fire("QUEST_COMPLETE")
  fire("GOSSIP_SHOW")
  ok(table.concat(log, ",") == "pick 6741,complete,reward,pick 6741,complete,reward" and bags[17422] == 5, "one talk: both hand-ins, the window coming back between", table.concat(log, ","))
  ok(p.say() == "TURNED IN 2" and P.turn == nil, "then it stops and says how many", p.say())
  fire("GOSSIP_SHOW")
  ok(#log == 6, "after: his window is left alone again")
  local five
  for _, r in ipairs(card("Alterac Valley")) do if r.text == "5 Armor Scraps" then five = r end end
  ok(five == nil, "5 scraps left: short of a hand-in (20), no TURN IN")
  -- another finished quest in his window is not ours to turn in
  scr.act.ok()
  G.C_GossipInfo.GetActiveQuests = function() return { { questID = 5555, title = "Some Other Quest", isComplete = true } } end
  fire("GOSSIP_SHOW")
  ok(#log == 6 and p.say() == "NOTHING TO TURN IN HERE", "a finished quest that is not a hand-in: left for you", table.concat(log, ","))
  G.C_GossipInfo.GetActiveQuests = function() return {} end
  -- a quest that is not his hand-in is never accepted; a reward to choose waits for you; a press long ago does nothing
  scr.act.ok()
  G.GetQuestID = function() return 9999 end
  fire("QUEST_DETAIL")
  ok(not accepted, "a quest that is not a hand-in: never accepted")
  G.GetQuestID = function() return 6741 end
  fire("QUEST_DETAIL")
  ok(accepted, "his hand-in shown first: accepted")
  G.GetNumQuestChoices = function() return 3, 0 end
  fire("QUEST_COMPLETE")
  ok(#log == 6 and p.say() == "PICK YOUR REWARD", "a reward to choose: it waits for you", p.say())
  G.GetNumQuestChoices = function() return 0, 0 end
  bags[17422] = 25
  W.now = W.now + P.WANT_FOR + 1
  fire("GOSSIP_SHOW")
  ok(#log == 6, "a press long ago: nothing touched")
  -- not enough after all: it stops and says so
  scr.act.ok()
  G.IsQuestCompletable = function() return false end
  fire("QUEST_PROGRESS")
  ok(p.say() == "NOT ENOUGH TO HAND IN" and P.turn == nil, "short of items at the hand-in: it stops and says so")
  bags[17422], bags[17306] = nil, nil
  zone = "Orgrimmar"
  -- NOVA INSTANCE TRACKER'S GAMES (Arn, 22 Dec: "why cant we get the data from here"): read, never written, the same game once
  local me = "Chainheal Ryangosling"                           -- (Nova's: plain letters and a plain space)
  myName = { "Chainheal", "Ryangosling" }                      -- (live 22 Dec: UnitName("player") = "Chainheal", "Ryangosling" - 9 letters, then the rest)
  local function rec(r) return setmetatable(r, { __newindex = function() error("Nova's save was written to", 2) end }) end
  local wsgRep = function(n) return { ["Warsong Outriders"] = n, ["Horde"] = 5 } end
  G.NITdatabase = { global = { PvP = { instances = setmetatable({
    rec{ isPvp = true, instanceID = 489, playerName = me, enteredTime = 1000030, leftTime = 1001300, winningFaction = 0, faction = 0, honor = 680, rep = wsgRep(116) },
    rec{ isPvp = true, instanceID = 489, playerName = me, enteredTime = 900000, leftTime = 902100, winningFaction = 0, faction = 0, honor = 629, rep = wsgRep(115) },
    rec{ isPvp = true, instanceID = 489, playerName = me, enteredTime = 899000, leftTime = 899800, winningFaction = 1, faction = 0, honor = 15, rep = {} },
    rec{ isPvp = true, instanceID = 489, playerName = me, enteredTime = 898000, leftTime = 898300, faction = 0 },
    rec{ isPvp = true, instanceID = 489, playerName = "Someone Else", enteredTime = 897000, leftTime = 898000, winningFaction = 0, faction = 0, honor = 600 },
    rec{ isPvp = nil, instanceID = 33, playerName = me, enteredTime = 896000, leftTime = 897000 },
  }, { __newindex = function() error("Nova's list was written to", 2) end }) } } }
  local nova = P.Nova()
  ok(#nova == 4 and nova[2].won == true and nova[2].secs == 2100 and nova[2].honor == 629 and nova[2].rep == 115, "Nova's games: your battlegrounds only, won / time / honor / that faction's rep", #nova)
  ok(nova[3].won == false and nova[3].rep == nil and nova[4].won == nil and nova[4].left, "a loss is a loss; no winner = left")
  ok(P.Nova() == nova, "asked again with nothing new: not read again")
  local av2 = P.Averages("wsg")
  ok(av2.n == 5 and av2.nova == 3 and av2.wins == 2, "with ours: 5 Warsong Gulch games, the one we both saw counted once", av2.n, av2.nova)
  ok(card("Warsong Gulch")[1].tip:find("(3 from Nova Instance Tracker)", 1, true), "the tip says where they came from", card("Warsong Gulch")[1].tip)
  ok(BiSTheme.Deck.Bare(card("Warsong Gulch")[1].right) == "L W W L L", "the last five: ours (lost, won) then theirs (won, lost, left), newest first", card("Warsong Gulch")[1].right)
  ok(card("Warsong Gulch")[1].right:find("|cff8fe3a8W|r", 1, true) and card("Warsong Gulch")[1].right:find("|cffff8a80L|r", 1, true) and card("Warsong Gulch")[1].ink == "ink",
    "W green, L red, as the mock-up (Arn, 22 Dec); the row's own words plain", card("Warsong Gulch")[1].right)
  do                                                   -- one rounded box a card (Arn, 22 Dec)
    local c = card("Warsong Gulch")
    local same = c.head.card == "wsg"
    for _, r in ipairs(c) do same = same and r.card == "wsg" end
    ok(same and card("Arathi Basin").head.card == "ab" and card("PvP Rank").head.card == "rank", "each card's rows share its box: a heading and the rows under it")
  end
  -- THE GAME YOU ARE IN IS NOT A LOSS (Arn, 22 Dec: "i won one but it did not update?": the red L was the next game, still going)
  do
    local keepGames, D = db.games, BiSTheme.Deck
    db.games = {} for i, x in ipairs(keepGames) do db.games[i] = x end
    clock = clock + 5000
    local list = G.NITdatabase.global.PvP.instances
    local now = { isPvp = true, instanceID = 489, playerName = me, enteredTime = clock + 20, leftTime = nil, faction = 0 }
    local theirs = { now } for i, x in ipairs(list) do theirs[i + 1] = x end
    G.NITdatabase = { global = { PvP = { instances = theirs } } }
    local function strip() return D.Bare(card("Warsong Gulch")[1].right) end
    local before = P.Averages("wsg")
    local oneMore = before.n
    ok(strip() == "L L W W L" and oneMore == 6, "(a game with no winner and you not in it: you left)", strip())
    inside, map = true, 489
    slots[1] = { "active", "Warsong Gulch" }
    fireAll("PLAYER_ENTERING_WORLD")
    ok(P.Averages("wsg").n == oneMore - 1 and strip() == "L W W L L", "in it: not among your games, no red L in front", strip())
    ok(card("Warsong Gulch").head.right == "IN IT" and card("Warsong Gulch")[1].text:find("11 games", 1, true), "IN IT, the count as it was", card("Warsong Gulch")[1].text)
    -- it ends: the card says so while you still stand on the scoreboard, before the game's statistic moves
    local painted, keepDirty, keepShown = 0, D.Dirty, D.frame.IsShown
    D.Dirty, D.frame.IsShown = function() painted = painted + 1 end, function() return true end
    fireAll("PVP_MATCH_COMPLETE", 0, 700)
    D.Dirty, D.frame.IsShown = keepDirty, keepShown
    ok(painted == 1, "over: the phone paints again", painted)
    ok(card("Warsong Gulch").head.right == "WON" and strip() == "W L W W L", "WON, and the W in front at once", strip())
    ok(card("Warsong Gulch")[1].text == "50% won  \194\183  12 games", "one more played, one more won", card("Warsong Gulch")[1].text)
    ok(select(1, P.Life()) == 66 and select(2, P.Life()) == 42 and select(1, P.Life(P.ByKey("ab"))) == 15 and select(1, P.Life(P.ByKey("dsi"))) == 9, "the total too, the other battlegrounds not")
    stats[52], stats[105] = "12", "6"
    ok(card("Warsong Gulch")[1].text:find("12 games", 1, true), "the statistic catches up: not counted twice", card("Warsong Gulch")[1].text)
    -- Nova writes the end down later: read again although the list is no longer
    now.winningFaction, now.leftTime, now.honor = 0, clock + 700, 640
    ok(P.Nova()[1].won == true and P.Nova()[1].honor == 640, "Nova's newest game finished: read again")
    inside = false slots[1] = { "none" }
    fireAll("PLAYER_ENTERING_WORLD")
    ok(strip() == "W L W W L" and P.Averages("wsg").n == oneMore and db.games[1].won == true, "out: kept once", strip())
    -- the end was missed (no event): Nova's winner stands, and is kept
    db.games[1].won, db.games[1].left = nil, true
    ok(strip():sub(1, 1) == "W" and db.games[1].won == true and not db.games[1].left, "we missed the end, Nova saw it: won")
    -- a lost one; the winner only told by the old question
    table.remove(db.games, 1) table.remove(theirs, 1) P.novaCache = nil
    local keepW = rawget(G, "GetBattlefieldWinner")
    G.GetBattlefieldWinner = function() return 1 end
    inside = true fireAll("PLAYER_ENTERING_WORLD") slots[1] = { "active", "Warsong Gulch" }
    fireAll("PVP_MATCH_COMPLETE", nil, 300)
    ok(card("Warsong Gulch").head.right == "LOST" and strip():sub(1, 1) == "L" and card("Warsong Gulch")[1].text == "46% won  \194\183  13 games", "lost: LOST, one more game, no win", card("Warsong Gulch")[1].text)
    G.GetBattlefieldWinner = keepW
    inside = false slots[1] = { "none" } fireAll("PLAYER_ENTERING_WORLD")
    table.remove(db.games, 1)
    stats[52], stats[105], db.games = "11", "5", keepGames
    P.novaCache = nil
  end
  G.NITdatabase = { global = "broken" }
  ok(#P.Nova() == 0 and P.Averages("wsg").n == 2, "Nova's save some other shape: ignored, ours stand")
  G.NITdatabase = nil
  -- ASK THE LEADER (Arn, 22 Dec: "if i click que can it let a party leader know that i want to que for this", "if they have the
  -- addon installed"): a groupmate's QUEUE is ASK, one comm line, a leader with BiS Tools sees it
  local sent, handlers, alerts = {}, {}, {}
  local peers = {}
  local keepLib, keepAlert, keepHooked = NS.Comm.Lib, NS.Alert, P.hooked
  local fake = { Enabled = function() return true end, Peer = function(_, n) return peers[n] end,
    Send = function(_, mod, cmd, a1) sent[#sent + 1] = mod .. "|" .. cmd .. "|" .. tostring(a1) return true end,
    RegisterHandler = function(_, mod, cmd, fn) handlers[mod .. "|" .. cmd] = fn end }
  NS.Comm.Lib = function() return fake end
  NS.Alert = function(text) alerts[#alerts + 1] = text end
  P.hooked = nil
  local leadMe = false
  G.IsInGroup = function() return true end
  G.IsInRaid = function() return false end
  G.UnitIsGroupLeader = function(u) if u == "player" then return leadMe end return u == "party2" end
  G.GetUnitName = function(u) if u == "party2" then return "Lead Person" end return nil end
  local ab = card("Arathi Basin")[1].act
  ok(ab and ab.word == "ASK" and ab.tip:find("Lead Person", 1, true), "in a group, not its leader: QUEUE is ASK, naming the leader", ab and ab.word)
  ab.fn()
  ok(#sent == 0 and p.say() == "LEAD PERSON HAS NO BIS TOOLS - ASK IN CHAT", "a leader without BiS Tools: nothing sent, the page says so", p.say())
  peers["Lead Person"] = { addons = { BiSTools = "1.0" } }
  ab.fn()
  ok(sent[1] == "PVP|WANT|ab" and p.say() == "ASKED LEAD PERSON FOR ARATHI BASIN", "with BiS Tools: one comm line, said", sent[1])
  ab.fn()
  ok(#sent == 1, "pressed again at once: not sent twice")
  W.now = W.now + P.ASK_GAP + 1
  ab.fn()
  ok(#sent == 2, "10 s later: asked again")
  peers["Lead Person"] = { addons = { BiSHealing = "1.0" } }
  W.now = W.now + P.ASK_GAP + 1
  ab.fn()
  ok(#sent == 2, "a leader with another BiS addon but not BiS Tools: not sent")
  -- the leader's side
  P.Hook()
  local hear = handlers["PVP|WANT"]
  ok(hear ~= nil, "the app listens for asks")
  hear("Chain Heal", "ab")
  ok(P.wants == nil or P.wants.ab == nil, "not the leader: an ask is not taken")
  leadMe = true
  ok(card("Arathi Basin")[1].act.word == "QUEUE", "the leader: QUEUE, as alone")
  hear("Chain Heal", "zz") hear(nil, "ab")
  ok(P.wants == nil or next(P.wants) == nil, "an unknown battleground or no sender: ignored")
  hear("Chain Heal", "ab")
  ok(card("Arathi Basin").head.right == "Chain Heal WANTS IT" and card("Arathi Basin").head.ink == "gold" and alerts[1] == "Chain Heal wants to queue Arathi Basin",
    "the leader: the call-out line and the card say who wants it", card("Arathi Basin").head.right)
  W.now = W.now + P.WANT_SHOW + 1
  ok(card("Arathi Basin").head.right == "", "two minutes later: gone from the card", card("Arathi Basin").head.right)
  R:SetEnabled("pvp", false)
  hear("Chain Heal", "wsg")
  ok(P.wants.wsg == nil, "the app off: deaf")
  R:SetEnabled("pvp", true)
  NS.Comm.Lib, NS.Alert, P.hooked, P.wants, P.asked, P.said = keepLib, keepAlert, keepHooked, nil, nil, nil
  G.IsInGroup, G.IsInRaid, G.UnitIsGroupLeader, G.GetUnitName = keep.IsInGroup, keep.IsInRaid, keep.UnitIsGroupLeader, keep.GetUnitName
  -- the Alliance: their factions
  side = "Alliance"
  reps[890] = { name = "Silverwing Sentinels", reaction = 5, currentStanding = 3500, currentReactionThreshold = 3000, nextReactionThreshold = 9000 }
  ok(card("Warsong Gulch")[2].text == "Silverwing Sentinels  FRIENDLY" and card("Warsong Gulch")[2].right == "500 / 6,000", "Alliance: Silverwing, counted inside the level")
  side = "Horde"
  -- every answer hidden: nothing throws, nothing made up
  G.issecretvalue = function() return true end
  local fine, err = pcall(function() p.rows(1) p.boxes(1) p.kicker() end)
  G.issecretvalue = keep.issecretvalue
  ok(fine, "every answer hidden: the cards still paint", err)
  ok(#rows() > 0, "the page paints")

  R:SetEnabled("pvp", false)
  for _, n in ipairs(names) do G[n] = keep[n] end
  G.C_Item = keep.item
  db.games, db.cur, db.masters, P.said, P.want = keep.games, keep.cur, keep.masters, keep.said, keep.want
end
