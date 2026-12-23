-- BiSTools / Tools / PvP.lua - the `pvp` tool (NS.PvP, 21 Dec 2026): YOUR BATTLEGROUNDS IN THE PHONE.
--
-- Arn, 21 Dec: build "Forever PvP Gear"'s game log as an app (we learn from it, never copy it), "use the data in the statistics",
-- "i want to say i want to get exalted with this faction and itll tell me using data how many more games", guild queue times,
-- then picked C of https://claude.ai/artifact/7dDKi176xTQNJbtTLadh9X (one card per battleground) with a QUEUE button ("stand next
-- to them and click the button it targets them and presses the interact key"), a RestedXP-style turn-in ("click a button it talks
-- to the quest giver and turns it in"), and an Alterac Valley hand-in key to spam. His facts: marks come BY MAIL after about 30;
-- Alterac Valley gives no Rank Points any more.
--
-- What the research found (scratchpad battlemasters-research.md, 21 Dec): talking to an NPC is the player's own act - no addon
-- button can target AND talk in one press. So the key is two taps: the first targets (a secure /targetexact), the second is the
-- game's own Interact (the same key, its binding swapped once the target is right). Inside an open NPC window everything is free:
-- picking the line, turning quests in, taking a reward with no choice - that is how RestedXP turns in three quests from one talk.
--
-- STEP 1 (this file, so far): the probe, before anything is built on a guess (playbook 6b, question 3).
--   /bist pvp probe            what the game says: honor, marks, each battleground's faction, your rank, the game's statistics
--   /bist pvp watch            for 2 minutes, every NPC window that opens and closes is printed (name, npc id, what kind)
--   /bist pvp key F8 <name>    F8 targets <name>; once they are your target, F8 is the game's Interact. /bist pvp key off
--   /bist pvp turnin           for 2 minutes, an NPC window you open turns in every finished quest it can (no reward choice)
-- LEAN: nothing runs by itself. watch and turnin listen for 2 minutes and stop; the key listens only for your target changing.
local _, NS = ...
local R = NS.Registry
local P = {}
NS.PvP = P

-- the four battlegrounds (map ids from the research: 489 and 30 CONFIRMED in a save, 529 and 2997 UNVERIFIED); factions per side
P.BG = {
  { key = "wsg", name = "Warsong Gulch", map = 489, mark = 20558, Horde = 889, Alliance = 890 },
  { key = "ab", name = "Arathi Basin", map = 529, mark = 20559, Horde = 510, Alliance = 509 },
  { key = "av", name = "Alterac Valley", map = 30, mark = 20560, Horde = 729, Alliance = 730 },
  { key = "dsi", name = "Darkspear Islands", map = 2997, mark = 274895, Horde = 2798, Alliance = 2799 },
}
P.HONOR, P.RANK = 1792, 2800                            -- the honor currency; the PvP rank is a "major faction"
P.SCRAPS = 17422                                        -- Armor Scraps, the AV hand-in the turn-in probe counts
P.LISTEN = 120                                          -- seconds watch / turnin stay on
P.STATS_MAX = 24                                        -- the most statistic lines the probe prints
P.STAT_WORDS = { "Gulch", "Basin", "Alterac", "Darkspear", "attleground", "onorable", "illing blow" }
P.REACTION = { "Hated", "Hostile", "Unfriendly", "Neutral", "Friendly", "Honored", "Revered", "Exalted" }

local function plain(v)
  if issecretvalue and issecretvalue(v) then return nil end
  return v
end
local function ask(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a, b, c, d, e, f = pcall(fn, ...)
  if not ok then return nil end
  return plain(a), plain(b), plain(c), plain(d), plain(e), plain(f)
end
local function field(t, k) if type(t) ~= "table" then return nil end return plain(t[k]) end
P.ask, P.field = ask, field

function P.Side() return ask(rawget(_G, "UnitFactionGroup"), "player") end
function P.Count(item)
  local n = ask(C_Item and C_Item.GetItemCount, item)
  return tonumber(n) or 0
end
--- your standing with a faction: { name, reaction (1-8), standing, low, high } or nil. Forever answers a table (the census: the
--- old GetFactionInfoByID is NOT on it); an older client answers the old list (name, about, reaction, low, high, standing).
function P.Rep(id)
  local d, _, c, lo, hi, st = ask((C_Reputation and C_Reputation.GetFactionDataByID) or rawget(_G, "GetFactionInfoByID"), id)
  if type(d) == "string" then return { name = d, reaction = c, standing = st, low = lo, high = hi } end
  if type(d) ~= "table" then return nil end
  return { name = field(d, "name"), reaction = field(d, "reaction"), standing = field(d, "currentStanding"),
    low = field(d, "currentReactionThreshold"), high = field(d, "nextReactionThreshold") }
end
--- the npc id out of a creature GUID ("Creature-0-...-<npc>-<spawn>")
function P.NpcId(guid)
  if type(guid) ~= "string" then return nil end
  return tonumber(guid:match("^%a+%-%d+%-%d+%-%d+%-%d+%-(%d+)%-%x+$"))
end
function P.Npc()
  return ask(rawget(_G, "UnitName"), "npc"), P.NpcId(ask(rawget(_G, "UnitGUID"), "npc"))
end

---------------------------------------------------------------------------------------------------------------------------------
-- the probe
---------------------------------------------------------------------------------------------------------------------------------
--- (22 Dec, Arn's first run: "pvp probe:" and then nothing - something threw and the client hid it. Each part now runs on its own
--- and a part that breaks says so, with the game's words, so one bad answer never hides the rest.)
function P.Probe()
  local out = {}
  local function say(fmt, ...) out[#out + 1] = fmt:format(...) end
  local parts = {}
  local function part(name, fn) parts[#parts + 1] = { name, fn } end
  local side = P.Side() or "?"
  part("keys", function()
  local E = Enum and Enum.PlayerInteractionType or {}
  local cv = ask(C_CVar and C_CVar.GetCVar, "SoftTargetInteract")
  say("side %s; battlemaster window kind %s, auctioneer %s; soft interact %s; Interact key %s", side, tostring(plain(E.BattleMaster)),
    tostring(plain(E.Auctioneer)), tostring(cv), tostring(ask(rawget(_G, "GetBindingKey"), "INTERACTTARGET")))
  end)
  part("honor", function()
  local h = ask(C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo, P.HONOR)
  say("honor %s of %s", tostring(field(h, "quantity") or "?"), tostring(field(h, "maxQuantity") or "?"))
  end)
  for _, b in ipairs(P.BG) do
    part(b.name, function()
    local r = P.Rep(b[side] or b.Horde)
    local rep = r and ("%s %s %s (%s-%s)"):format(tostring(r.name), P.REACTION[r.reaction or 0] or tostring(r.reaction),
      tostring(r.standing), tostring(r.low), tostring(r.high)) or "no answer"
    say("%s: %s marks in bags; %s", b.name, tostring(P.Count(b.mark)), rep)
    end)
  end
  part("rank", function()
  -- (22 Dec live: asked as a plain faction, 2800 answers nothing - its renown it is, a "major faction")
  local mf = C_MajorFactions
  local rk = ask(mf and mf.GetMajorFactionProgressionInfo, P.RANK)
  local rd = ask(mf and mf.GetMajorFactionData, P.RANK)
  say("rank: level %s, points %s of %s, week %s, cap this week %s; %s", tostring(field(rk, "renownLevel") or field(rd, "renownLevel")),
    tostring(field(rk, "renownReputationEarned") or field(rd, "renownReputationEarned")),
    tostring(field(rk, "renownLevelThreshold") or field(rd, "renownLevelThreshold")), tostring(field(rk, "weekNumber")),
    tostring(field(rk, "currentWeekProgressiveMaxLevel")), tostring(field(rd, "name") or "no name"))
  end)
  part("stats", function()
  local n = 0
  local cats = ask(rawget(_G, "GetStatisticsCategoryList"))
  for _, c in ipairs(type(cats) == "table" and cats or {}) do
    local num = tonumber((ask(rawget(_G, "GetCategoryNumAchievements"), c))) or 0   -- (one value: it answers three)
    for i = 1, num do
      local id, name = ask(rawget(_G, "GetAchievementInfo"), c, i)
      if id and type(name) == "string" and n < P.STATS_MAX then
        for _, w in ipairs(P.STAT_WORDS) do
          if name:find(w, 1, true) then
            n = n + 1
            say("stat %s %s = %s", tostring(id), name, tostring(ask(rawget(_G, "GetStatistic"), id)))
            break
          end
        end
      end
    end
  end
  if n == 0 then say("stats: none found (%s categories)", tostring(type(cats) == "table" and #cats or "no")) end
  end)
  for _, pt in ipairs(parts) do
    local fine, err = pcall(pt[2])
    if not fine then say("%s: BROKE - %s", pt[1], tostring(err)) end
  end
  return out
end

---------------------------------------------------------------------------------------------------------------------------------
-- watch: every NPC window, for P.LISTEN seconds
---------------------------------------------------------------------------------------------------------------------------------
P.WATCH = { "GOSSIP_SHOW", "GOSSIP_CLOSED", "BATTLEFIELDS_SHOW", "PLAYER_INTERACTION_MANAGER_FRAME_SHOW", "QUEST_GREETING",
  "QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_COMPLETE", "QUEST_FINISHED", "UPDATE_BATTLEFIELD_STATUS" }
local function listen(name, events, fn)
  local f = P[name] or CreateFrame("Frame")
  P[name] = f
  f:UnregisterAllEvents()
  f:SetScript("OnEvent", fn)
  for _, e in ipairs(events) do pcall(f.RegisterEvent, f, e) end
  P.token = (P.token or 0) + 1
  local mine = P.token
  f.token = mine
  if C_Timer and C_Timer.After then
    C_Timer.After(P.LISTEN, function()
      if f.token == mine then f:UnregisterAllEvents() NS.Print("pvp %s: off (2 minutes are up)", name) end
    end)
  end
end
function P.Seen(event, a)
  local name, npc = P.Npc()
  local extra = ""
  if event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" then
    local E = Enum and Enum.PlayerInteractionType or {}
    extra = a == plain(E.BattleMaster) and " = BATTLEMASTER" or a == plain(E.Auctioneer) and " = AUCTIONEER" or (" kind " .. tostring(a))
  elseif event == "UPDATE_BATTLEFIELD_STATUS" then
    local st, map = ask(rawget(_G, "GetBattlefieldStatus"), tonumber(a) or 1)
    extra = (" %s %s"):format(tostring(st), tostring(map))
  end
  return ("%s: %s (%s)%s"):format(event, tostring(name or "-"), tostring(npc or "-"), extra)
end
function P.Watch()
  listen("watch", P.WATCH, function(_, e, a) NS.Print("pvp watch %s", P.Seen(e, a)) end)
  NS.Print("pvp watch: on for 2 minutes - talk to a battlemaster, queue, talk to a quest giver")
end

---------------------------------------------------------------------------------------------------------------------------------
-- turnin: inside an NPC window you opened, every finished quest it can (one with a reward choice waits for you)
---------------------------------------------------------------------------------------------------------------------------------
P.TURNIN = { "GOSSIP_SHOW", "QUEST_GREETING", "QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_COMPLETE", "QUEST_FINISHED" }
function P.TurnStep(event)
  local G = _G
  if event == "GOSSIP_SHOW" then
    local list = ask(C_GossipInfo and C_GossipInfo.GetActiveQuests)
    for _, q in ipairs(type(list) == "table" and list or {}) do
      if field(q, "isComplete") and field(q, "questID") then pcall(C_GossipInfo.SelectActiveQuest, q.questID) return "picked " .. tostring(field(q, "title")) end
    end
    local av = ask(C_GossipInfo and C_GossipInfo.GetAvailableQuests)
    for _, q in ipairs(type(av) == "table" and av or {}) do
      if field(q, "repeatable") and field(q, "questID") then pcall(C_GossipInfo.SelectAvailableQuest, q.questID) return "picked again " .. tostring(field(q, "title")) end
    end
    return "nothing finished here"
  elseif event == "QUEST_GREETING" then
    for i = 1, tonumber((ask(rawget(G, "GetNumActiveQuests")))) or 0 do
      local title, done = ask(rawget(G, "GetActiveTitle"), i)
      if done then pcall(G.SelectActiveQuest, i) return "picked " .. tostring(title) end
    end
    return "nothing finished here"
  elseif event == "QUEST_DETAIL" then
    return "a quest to accept: yours to click"
  elseif event == "QUEST_PROGRESS" then
    if ask(rawget(G, "IsQuestCompletable")) then pcall(G.CompleteQuest) return "handed in" end
    return "not finished yet"
  elseif event == "QUEST_COMPLETE" then
    local n = tonumber((ask(rawget(G, "GetNumQuestChoices")))) or 0
    if n <= 1 then pcall(G.GetQuestReward, 1) return "turned in" end
    return n .. " rewards to choose: yours to click"
  end
  return ""
end
function P.TurnIn()
  listen("turnin", P.TURNIN, function(_, e)
    local did = P.TurnStep(e)
    local av = P.Rep((P.BG[3])[P.Side() or "Horde"] or 729)
    NS.Print("pvp turnin %s: %s (scraps %d, %s rep %s)", e, did, P.Count(P.SCRAPS), "AV", tostring(av and av.standing))
  end)
  NS.Print("pvp turnin: on for 2 minutes - talk to a quest giver (Smith Regzar with your scraps)")
end

---------------------------------------------------------------------------------------------------------------------------------
-- the key: first tap targets, second tap is the game's Interact
---------------------------------------------------------------------------------------------------------------------------------
function P.KeyAim()
  local k = P.key
  if not (k and k.btn) or InCombatLockdown() then return end
  local t = ask(rawget(_G, "UnitName"), "target")
  ClearOverrideBindings(k.btn)
  if t and t == k.who then
    SetOverrideBinding(k.btn, true, k.bind, "INTERACTTARGET")
    k.mode = "talk"
  else
    SetOverrideBindingClick(k.btn, true, k.bind, "BiSToolsPvPKey")
    k.mode = "target"
  end
end
function P.Key(args)
  if InCombatLockdown() then NS.Print("pvp key: not in a fight") return end
  local bind, who = tostring(args or ""):match("^(%S+)%s+(.+)$")
  if args == "off" or not bind then
    if P.key and P.key.btn then ClearOverrideBindings(P.key.btn) P.key.ev:UnregisterAllEvents() end
    P.key = nil
    NS.Print(args == "off" and "pvp key: off" or "pvp key: /bist pvp key F8 Brakgul Deathbringer")
    return
  end
  local k = P.key or {}
  P.key = k
  k.bind, k.who = bind:upper(), who
  k.btn = k.btn or CreateFrame("Button", "BiSToolsPvPKey", UIParent, "SecureActionButtonTemplate")
  k.btn:RegisterForClicks("AnyDown", "AnyUp")
  k.btn:SetAttribute("type", "macro")
  k.btn:SetAttribute("macrotext", "/targetexact " .. who)
  k.ev = k.ev or CreateFrame("Frame")
  k.ev:UnregisterAllEvents()
  k.ev:RegisterEvent("PLAYER_TARGET_CHANGED")
  k.ev:RegisterEvent("PLAYER_REGEN_ENABLED")
  k.ev:SetScript("OnEvent", function() P.KeyAim() NS.Print("pvp key: %s now %s", k.bind, k.mode == "talk" and "TALKS" or "TARGETS") end)
  P.KeyAim()
  NS.Print("pvp key: %s targets %s; once they are your target, %s talks", k.bind, who, k.bind)
end

---------------------------------------------------------------------------------------------------------------------------------
-- STEP 2: THE CARDS (Arn, 22 Dec: "yes build the cards"). One card per battleground: your lifetime games from the game's own
-- statistics (ids CONFIRMED live 21 Dec), your faction and how many wins to its next level, what each game paid (recorded here),
-- and QUEUE: a press targets that battleground's battlemaster, your next tap of Interact talks, and their line is picked for you.
---------------------------------------------------------------------------------------------------------------------------------
P.STATS = { wsg = { 52, 105 }, ab = { 55, 51 }, av = { 53, 49 }, dsi = { 64179, 64176 } }   -- { battles, victories }
P.PLAYED, P.WON = 839, 840
-- the battlemasters by zone (Orgrimmar CONFIRMED live 21 Dec, pvp watch); a battlemaster you queue at anywhere else is learned
P.MASTERS = { Orgrimmar = { wsg = "Brakgul Deathbringer", ab = "Deze Snowbane", av = "Kartra Bloodsnarl", dsi = "Gruga Bloodblade" } }
P.EXALTED = 42000                                       -- standing counts from Neutral = 0 (Frostwolf answered 42999 in 42000-43000)
P.KEEP = 200                                            -- the most games kept
P.WANT_FOR = 30                                         -- seconds after QUEUE that the battlemaster's line is picked for you
P.LEARN_GAP = 5                                         -- a queue that starts this soon after a battlemaster's window = theirs
P.NO_RANK = { av = true }                               -- (Arn, 21 Dec: Alterac Valley gives no Rank Points any more)

function P.DB() return R:DBFor(R:Get("pvp")) end
function P.ByKey(k) for _, b in ipairs(P.BG) do if b.key == k then return b end end end
function P.ByMap(map) for _, b in ipairs(P.BG) do if b.map == map then return b end end end
--- a queue's map name -> the battleground ("Darkspear Island" came cut short once: either name inside the other counts)
function P.ByName(name)
  if type(name) ~= "string" or name == "" then return nil end
  local n = name:lower()
  for _, b in ipairs(P.BG) do
    local m = b.name:lower()
    if m:find(n, 1, true) or n:find(m, 1, true) then return b end
  end
end
--- a statistic as a number ("--" = never = 0)
function P.Stat(id) return tonumber((ask(rawget(_G, "GetStatistic"), id))) or 0 end
--- lifetime battles, victories. A match that is over while you still stand in it counts already, whenever the game's own
--- statistic catches up (never twice: what you had when you went in, and one).
function P.Life(b)
  local s = b and P.STATS[b.key] or { P.PLAYED, P.WON }
  local played, won = P.Stat(s[1]), P.Stat(s[2])
  local cur = P.DB().cur
  local was = cur and cur.won ~= nil and type(cur.life) == "table" and cur.life[b and b.key == cur.key and "here" or not b and "all" or 0]
  if was then played, won = math.max(played, was[1] + 1), math.max(won, was[2] + (cur.won and 1 or 0)) end
  return played, won
end
local function dirty() local D = BiSTheme and BiSTheme.Deck if D and D.Dirty and D.frame and D.frame:IsShown() then D.Dirty() end end
--- the rank: level, points, points to the next level, this week's cap
function P.Rank()
  local mf = C_MajorFactions
  local rk = ask(mf and mf.GetMajorFactionProgressionInfo, P.RANK)
  return field(rk, "renownLevel"), field(rk, "renownReputationEarned"), field(rk, "renownLevelThreshold"), field(rk, "currentWeekProgressiveMaxLevel")
end
function P.Honor()
  local h = ask(C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo, P.HONOR)
  return field(h, "quantity"), field(h, "maxQuantity")
end
function P.Faction(b) return P.Rep(b[P.Side() or "Horde"] or b.Horde) end
--- what you have now, to take the difference after a game
function P.Snap()
  local s = { marks = {}, rep = {} }
  s.honor = P.Honor()
  s.level, s.earned, s.thr = P.Rank()
  for _, b in ipairs(P.BG) do
    s.marks[b.key] = P.Count(b.mark)
    local r = P.Faction(b)
    s.rep[b.key] = r and r.standing
  end
  return s
end
local function minus(a, b) if type(a) == "number" and type(b) == "number" then return a - b end return nil end

--- the game you are in starts (or carries on after a /reload); outside a battleground the one that was going ends
function P.Enter()
  local db = P.DB()
  local _, kind = ask(rawget(_G, "IsInInstance"))
  local map
  if kind == "pvp" and type(GetInstanceInfo) == "function" then
    local fine, a1, a2, a3, a4, a5, a6, a7, a8 = pcall(GetInstanceInfo)   -- (the map is its 8th answer: ask() keeps six)
    map = fine and plain(a8) or nil
  end
  if kind ~= "pvp" then
    if db.cur then P.Finish() end
    return
  end
  if db.cur and db.cur.map == map then return end          -- (a /reload inside: the same game)
  if db.cur then P.Finish() end
  local b = P.ByMap(map)
  db.cur = { map = map, key = b and b.key, at = ask(rawget(_G, "GetServerTime")), snap = P.Snap(), life = { here = b and { P.Life(b) } or nil, all = { P.Life() } } }
  dirty()
end
--- the game you are in, in a word: IN IT, then WON or LOST
function P.Now(key)
  local cur = P.DB().cur
  if not cur or cur.key ~= key or cur.won == nil then return "IN IT" end
  return cur.won and "WON" or "LOST"
end
--- PVP_MATCH_COMPLETE (winner, duration): won or lost, and how long
function P.Complete(winner, secs)
  local cur = P.DB().cur
  if not cur then return end
  local team = ask(rawget(_G, "GetBattlefieldArenaFaction"))
  winner = plain(winner)
  if winner == nil then winner = ask(rawget(_G, "GetBattlefieldWinner")) end
  if winner ~= nil and team ~= nil then cur.won = winner == team end
  cur.secs = tonumber(plain(secs))
  dirty()                                                   -- (the card says it now, not when you are out)
end
--- the game ends: what it paid, kept newest first
function P.Finish()
  local db = P.DB()
  local cur = db.cur
  db.cur = nil
  if not (cur and cur.key and cur.snap) then return nil end
  local now, was = P.Snap(), cur.snap
  local g = { key = cur.key, at = cur.at, won = cur.won, secs = cur.secs, left = cur.won == nil or nil }
  if not g.secs and cur.at then g.secs = minus(ask(rawget(_G, "GetServerTime")), cur.at) end
  g.honor = minus(now.honor, was.honor)
  g.marks = minus(now.marks[cur.key], was.marks[cur.key])
  g.rep = minus(now.rep[cur.key], was.rep[cur.key])
  if now.level and was.level and now.earned and was.earned then
    g.rank = now.level == was.level and now.earned - was.earned or ((was.thr or was.earned) - was.earned + now.earned)
  end
  db.games = db.games or {}
  table.insert(db.games, 1, g)
  while #db.games > P.KEEP do table.remove(db.games) end
  dirty()
  return g
end
--- GAMES NOVA INSTANCE TRACKER KEPT (Arn, 22 Dec: "why cant we get the data from here"): if that addon is loaded, its own saved
--- list (NITdatabase.global[realm].instances - seen on disk 22 Dec: 66 battlegrounds, the same count as the game's statistics) is
--- READ, never written: each of YOUR battlegrounds there = { key, at, secs, won, honor, rep (that battleground's faction, by name) }.
--- No rank points and no marks there. A game we recorded ourselves within P.SAME s of one of theirs is the same game: ours wins.
P.SAME = 300
--- the same player? (22 Dec, live: Nova saved "Chainheal Ryangosling"; Forever's UnitName("player") answers "Chainheal" and
--- "Ryangosling" as its SECOND answer, the realm's place - printed together they looked whole. So: both parts, letters only.)
function P.Letters(s) return type(s) == "string" and s:gsub("[^%a]", ""):lower() or nil end
function P.Me()
  local whole = ask(rawget(_G, "GetUnitName"), "player", false)      -- (the house rule: the whole name; UnitName is the first only)
  if type(whole) == "string" and whole:find(" ", 1, true) then return whole end
  local n, rest = ask(rawget(_G, "UnitName"), "player")
  if type(n) ~= "string" then return nil end
  return (type(rest) == "string" and rest ~= "") and (n .. " " .. rest) or n
end
function P.Nova()
  local nit = rawget(_G, "NITdatabase")
  local global = type(nit) == "table" and nit.global
  if type(global) ~= "table" then return {} end
  local me = P.Letters(P.Me())
  local n, last = 0, ""
  for _, realm in pairs(global) do
    local list = type(realm) == "table" and realm.instances
    -- (the newest one's end too: Nova writes a game down as you walk in, and its winner, honor and end later)
    if type(list) == "table" then
      n = n + #list
      local f = list[1]
      if type(f) == "table" then last = last .. "," .. table.concat({ tostring(f.enteredTime), tostring(f.leftTime), tostring(f.winningFaction), tostring(f.honor) }, ":") end
    end
  end
  local c = P.novaCache
  if c and c.n == n and c.last == last and c.me == me then return c.games end
  local out = {}
  for _, realm in pairs(global) do
    local list = type(realm) == "table" and realm.instances
    for _, g in ipairs(type(list) == "table" and list or {}) do
      local b = type(g) == "table" and g.isPvp and (g.playerName == nil or P.Letters(g.playerName) == me) and P.ByMap(tonumber(g.instanceID))
      if b then
        local r = P.Faction(b)
        local rep = r and r.name and type(g.rep) == "table" and tonumber(g.rep[r.name]) or nil
        local at, left = tonumber(g.enteredTime), tonumber(g.leftTime)
        local won
        if g.winningFaction ~= nil and g.faction ~= nil then won = g.winningFaction == g.faction end
        out[#out + 1] = { key = b.key, at = at, secs = at and left and left > at and left - at or nil, won = won, left = won == nil or nil,
          honor = tonumber(g.honor), rep = rep, nova = true }
      end
    end
  end
  table.sort(out, function(x, y) return (x.at or 0) > (y.at or 0) end)
  P.novaCache = { n = n, last = last, me = me, games = out }
  return out
end
--- every game we know of, newest first: ours, and Nova's that are not ours too. THE ONE YOU ARE IN is not one of them: Nova has it
--- from the moment you walk in, with no winner, and the card called it lost (Arn, 22 Dec: "i won one but it did not update?" - the
--- red L was the next game, still going). It counts once you are out; its result shows as soon as it is over (P.Averages).
function P.Games()
  local ours, cur = P.DB().games or {}, P.DB().cur
  local nova = P.Nova()
  if #nova == 0 then return ours end
  local out = {}
  for _, g in ipairs(ours) do out[#out + 1] = g end
  for _, g in ipairs(nova) do
    local same = cur and cur.key == g.key and cur.at and g.at and g.at >= cur.at - P.SAME
    for _, o in ipairs(ours) do
      if o.key == g.key and o.at and g.at and math.abs(o.at - g.at) <= P.SAME then
        if o.won == nil and g.won ~= nil then o.won, o.left = g.won, nil end      -- (we missed the end, Nova saw it)
        same = true
        break
      end
    end
    if not same then out[#out + 1] = g end
  end
  table.sort(out, function(x, y) return (x.at or 0) > (y.at or 0) end)
  return out
end
--- your recorded games at one battleground: { n, wins, losses, rep a win, rep a loss, honor a win, honor a game, last results }
function P.Averages(key)
  local a = { n = 0, wins = 0, losses = 0, repW = 0, repL = 0, honW = 0, hon = 0, last = {} }
  local rw, rl, hw, h, nh = 0, 0, 0, 0, 0
  a.nova = 0
  local cur = P.DB().cur
  if cur and cur.key == key and cur.won ~= nil then a.last[1] = cur.won and "W" or "L" end      -- (over, you are still inside)
  for _, g in ipairs(P.Games()) do
    if g.key == key then
      a.n = a.n + 1
      if g.nova then a.nova = a.nova + 1 end
      if #a.last < 5 then a.last[#a.last + 1] = g.won and "W" or "L" end
      if g.won then a.wins = a.wins + 1 rw = rw + (g.rep or 0) hw = hw + (g.honor or 0)
      else a.losses = a.losses + 1 rl = rl + (g.rep or 0) end
      if g.honor then h = h + g.honor nh = nh + 1 end
    end
  end
  a.repW = a.wins > 0 and rw / a.wins or nil
  a.repL = a.losses > 0 and rl / a.losses or nil
  a.honW = a.wins > 0 and hw / a.wins or nil
  a.hon = nh > 0 and h / nh or nil
  return a
end
--- how far to the faction's next level and to Exalted, in wins (or games, where a loss pays too), from your own games
function P.Goal(b)
  local r = P.Faction(b)
  if not (r and r.standing) then return nil end
  local out = { name = r.name, reaction = r.reaction, standing = r.standing, low = r.low, high = r.high }
  if (r.reaction or 0) >= 8 or r.standing >= P.EXALTED then out.done = true return out end
  out.next = (r.high or P.EXALTED) - r.standing
  out.exalted = P.EXALTED - r.standing
  local a = P.Averages(b.key)
  if not a.repW or a.repW <= 0 then return out end         -- (no win recorded here yet: nothing to guess from)
  local played, won = P.Life(b)
  local wr = played > 0 and won / played or 0.5
  if (a.repL or 0) > 0 then
    local per = wr * a.repW + (1 - wr) * a.repL
    out.games, out.gamesEx, out.per = math.ceil(out.next / per), math.ceil(out.exalted / per), per
  else
    out.wins, out.winsEx, out.per = math.ceil(out.next / a.repW), math.ceil(out.exalted / a.repW), a.repW
  end
  return out
end
--- THE RANK CARD (Arn, 22 Dec: "A rank card too, best bg to do to max our rank points"): rank points an hour at each battleground,
--- from your own recorded games (a game and its minutes, won or lost, left early too - time spent is time spent), best first.
--- Alterac Valley pays none (Arn). A battleground with no game recorded yet comes last, saying so.
function P.RankBest()
  local out = {}
  for _, b in ipairs(P.BG) do
    local pts, secs, n, wins = 0, 0, 0, 0
    for _, g in ipairs(P.DB().games or {}) do
      if g.key == b.key and g.rank and g.secs and g.secs > 0 then
        pts, secs, n = pts + g.rank, secs + g.secs, n + 1
        if g.won then wins = wins + 1 end
      end
    end
    local e = { key = b.key, name = b.name, n = n, none = P.NO_RANK[b.key] or nil }
    if n > 0 then e.hour, e.game = pts / secs * 3600, pts / n end
    out[#out + 1] = e
  end
  table.sort(out, function(x, y)
    if (x.none or false) ~= (y.none or false) then return not x.none end
    if (x.hour ~= nil) ~= (y.hour ~= nil) then return x.hour ~= nil end
    if x.hour and y.hour and x.hour ~= y.hour then return x.hour > y.hour end
    return x.name < y.name
  end)
  return out
end
--- your queues now: [key] = { status, waited (s) }
function P.Queues()
  local out = {}
  for i = 1, tonumber((ask(rawget(_G, "GetMaxBattlefieldID")))) or 3 do
    local st, name = ask(rawget(_G, "GetBattlefieldStatus"), i)
    local b = P.ByName(name)
    if b and st and st ~= "none" then
      local ms = tonumber((ask(rawget(_G, "GetBattlefieldTimeWaited"), i)))
      out[b.key] = { status = st, waited = ms and math.floor(ms / 1000) or nil, slot = i }
    end
  end
  return out
end
--- the battlemaster for a battleground where you stand (learned first, then the ones we know)
function P.Master(key)
  local zone = ask(rawget(_G, "GetZoneText")) or ""
  local db = P.DB()
  local learned = db.masters and db.masters[zone]
  return (learned and learned[key]) or (P.MASTERS[zone] and P.MASTERS[zone][key]), zone
end
--- QUEUE was pressed: for P.WANT_FOR seconds the battlemaster's line is picked for you; the F8 key (if set) aims at them too
function P.Want(key, who)
  P.want = { key = key, who = who, till = GetTime() + P.WANT_FOR }
  P.AimKey(who)
  P.said = "TARGETED - NOW PRESS " .. P.InteractWord()
  return true
end
function P.InteractWord()
  local k = ask(rawget(_G, "GetBindingKey"), "INTERACTTARGET")
  if P.key and P.key.bind then return P.key.bind end
  if not k then return "INTERACT" end
  return (k:gsub("NUMPADMULTIPLY", "NUMPAD *"):gsub("NUMPAD", "NUMPAD "):gsub("  ", " "))
end
--- the battlemaster's window opened after QUEUE: pick the battleground line (free inside an open window)
function P.PickLine()
  local w = P.want
  if not (w and GetTime() <= w.till) then return nil end
  local who = ask(rawget(_G, "UnitName"), "npc")
  if who ~= w.who then return nil end
  local opts = ask(C_GossipInfo and C_GossipInfo.GetOptions)
  if type(opts) ~= "table" then return nil end
  local pick
  for _, o in ipairs(opts) do
    local n = (field(o, "name") or ""):lower()
    if n:find("battle", 1, true) or n:find("queue", 1, true) then pick = o break end
  end
  if not pick and #opts == 1 then pick = opts[1] end
  local id = pick and field(pick, "gossipOptionID")
  if not id then return nil end
  pcall(C_GossipInfo.SelectOption, id)
  P.want, P.said = nil, nil
  return id
end
--- learn a battlemaster: a queue that starts right after their window opened is theirs
function P.Learn(queues)
  local m = P.lastMaster
  local was = P.queued or {}
  P.queued = {}
  for k in pairs(queues) do P.queued[k] = true end
  if not (m and GetTime() - m.at <= P.LEARN_GAP and m.name and m.zone) then return end
  for k in pairs(queues) do
    if not was[k] then
      local db = P.DB()
      db.masters = db.masters or {}
      db.masters[m.zone] = db.masters[m.zone] or {}
      db.masters[m.zone][k] = m.name
    end
  end
end

---------------------------------------------------------------------------------------------------------------------------------
-- STEP 3: THE ALTERAC VALLEY HAND-INS (Arn, 22 Dec: "build the av turn in button next"; earlier: "in Av there are people you turn in
-- items to for reputation, I want to spam a button and it keep turning them in"). Who takes what = the Forever quest data (names,
-- items, quest ids: UNVERIFIED live; Blizzard changed AV rep 25 Nov, so what each pays is measured, never written here). A TURN IN
-- press targets the first hand-in you carry enough for; your Interact talks; inside their window every hand-in is turned in, again
-- and again while the window comes back and you still carry enough (that is free - RestedXP's way). Only their own quests, only
-- for P.WANT_FOR seconds after the press, only with no reward to choose.
---------------------------------------------------------------------------------------------------------------------------------
P.HANDIN = {
  Horde = {
    { who = "Smith Regzar", item = 17422, need = 20, what = "Armor Scraps", quests = { 7224, 6741 } },
    { who = "Primalist Thurloga", item = 17306, need = 1, what = "Stormpike Soldier's Blood", quests = { 7385, 6801 } },
    { who = "Wing Commander Guse", item = 17326, need = 1, what = "Stormpike Soldier's Flesh", quests = { 6825 } },
    { who = "Wing Commander Jeztor", item = 17327, need = 1, what = "Stormpike Lieutenant's Flesh", quests = { 6826 } },
    { who = "Wing Commander Mulverick", item = 17328, need = 1, what = "Stormpike Commander's Flesh", quests = { 6827 } },
    { who = "Frostwolf Wolf Rider Commander", item = 17642, need = 1, what = "Alterac Ram Hide", quests = { 7002 } },
    { who = "Frostwolf Quartermaster", item = 17542, need = 10, what = "Coldtooth Supplies", quests = { 5893 } },
    { who = "Frostwolf Quartermaster", item = 17522, need = 10, what = "Irondeep Supplies", quests = { 6985 } },
  },
  Alliance = {
    { who = "Murgot Deepforge", item = 17422, need = 20, what = "Armor Scraps", quests = { 7223, 6781 } },
    { who = "Arch Druid Renferal", item = 17423, need = 1, what = "Storm Crystal", quests = { 7386, 6881 } },
    { who = "Wing Commander Slidore", item = 17502, need = 1, what = "Frostwolf Soldier's Medal", quests = { 6942 } },
    { who = "Wing Commander Vipore", item = 17503, need = 1, what = "Frostwolf Lieutenant's Medal", quests = { 6941 } },
    { who = "Wing Commander Ichman", item = 17504, need = 1, what = "Frostwolf Commander's Medal", quests = { 6943 } },
    { who = "Stormpike Ram Rider Commander", item = 17643, need = 1, what = "Frostwolf Hide", quests = { 7026 } },
    { who = "Stormpike Quartermaster", item = 17522, need = 10, what = "Irondeep Supplies", quests = { 5892 } },
    { who = "Stormpike Quartermaster", item = 17542, need = 10, what = "Coldtooth Supplies", quests = { 6982 } },
  },
}
--- the hand-ins you carry enough for: { who, item, need, what, have, times }
function P.HandIns()
  local out = {}
  for _, h in ipairs(P.HANDIN[P.Side() or "Horde"] or {}) do
    local have = P.Count(h.item)
    if have >= h.need then
      out[#out + 1] = { who = h.who, item = h.item, need = h.need, what = h.what, have = have, times = math.floor(have / h.need), quests = h.quests }
    end
  end
  return out
end
--- is this quest one of that NPC's hand-ins?
function P.TheirQuest(who, id)
  for _, h in ipairs(P.HANDIN[P.Side() or "Horde"] or {}) do
    if h.who == who then for _, q in ipairs(h.quests) do if q == id then return true end end end
  end
  return false
end
--- the F8 key (if set) aims where a press just aimed
function P.AimKey(who)
  if P.key and P.key.btn and not InCombatLockdown() then
    P.key.who = who
    P.key.btn:SetAttribute("macrotext", "/targetexact " .. who)
  end
end
--- TURN IN was pressed: for P.WANT_FOR seconds that NPC's window turns their hand-ins in
function P.WantTurn(who)
  P.turn = { who = who, till = GetTime() + P.WANT_FOR, done = 0 }
  P.AimKey(who)
  P.said = "TARGETED - NOW PRESS " .. P.InteractWord()
  return true
end
--- one step inside the hand-in NPC's window; answers what it did (nil = not ours to touch)
function P.HandStep(event)
  local w = P.turn
  if not (w and GetTime() <= w.till) then return nil end
  local G = _G
  local who = ask(rawget(G, "UnitName"), "npc")
  if who ~= w.who then return nil end
  w.till = GetTime() + P.WANT_FOR                        -- (each step keeps it going)
  if event == "GOSSIP_SHOW" then
    local C = C_GossipInfo
    local act = ask(C and C.GetActiveQuests)
    for _, q in ipairs(type(act) == "table" and act or {}) do
      local id = field(q, "questID")
      if id and field(q, "isComplete") and P.TheirQuest(who, id) then pcall(C.SelectActiveQuest, id) return "picked" end
    end
    local av = ask(C and C.GetAvailableQuests)
    for _, q in ipairs(type(av) == "table" and av or {}) do
      local id = field(q, "questID")
      if id and P.TheirQuest(who, id) then pcall(C.SelectAvailableQuest, id) return "picked" end
    end
    P.turn = nil
    P.said = w.done > 0 and ("TURNED IN %d"):format(w.done) or "NOTHING TO TURN IN HERE"
    return "done"
  elseif event == "QUEST_GREETING" then
    for i = 1, tonumber((ask(rawget(G, "GetNumActiveQuests")))) or 0 do
      local _, done = ask(rawget(G, "GetActiveTitle"), i)
      if done then pcall(G.SelectActiveQuest, i) return "picked" end
    end
    if (tonumber((ask(rawget(G, "GetNumAvailableQuests")))) or 0) > 0 then pcall(G.SelectAvailableQuest, 1) return "picked" end
    P.turn = nil
    P.said = w.done > 0 and ("TURNED IN %d"):format(w.done) or "NOTHING TO TURN IN HERE"
    return "done"
  elseif event == "QUEST_DETAIL" then
    local id = ask(rawget(G, "GetQuestID"))
    if id and P.TheirQuest(who, id) then pcall(G.AcceptQuest) return "accepted" end
    return nil
  elseif event == "QUEST_PROGRESS" then
    if ask(rawget(G, "IsQuestCompletable")) then pcall(G.CompleteQuest) return "handed in" end
    P.turn = nil
    P.said = "NOT ENOUGH TO HAND IN"
    return "short"
  elseif event == "QUEST_COMPLETE" then
    local n = tonumber((ask(rawget(G, "GetNumQuestChoices")))) or 0
    if n <= 1 then
      pcall(G.GetQuestReward, 1)
      w.done = w.done + 1
      P.said = ("TURNED IN %d"):format(w.done)
      return "turned in"
    end
    P.said = "PICK YOUR REWARD"
    return "choice"
  end
  return nil
end

---------------------------------------------------------------------------------------------------------------------------------
-- ASK THE LEADER (Arn, 22 Dec: "if i click que can it let a party leader know that i want to que for this" - "if they have the
-- addon installed"). In a group and not its leader, a card's QUEUE is ASK: one LibBiSComm line to the group (never chat), heard
-- only by a leader with BiS Tools and its PvP app on - their call-out line says who wants which battleground and the card shows
-- it. A leader without BiS Tools gets nothing: your page says so. Once per P.ASK_GAP s a battleground.
---------------------------------------------------------------------------------------------------------------------------------
P.MOD, P.ASK_GAP, P.WANT_SHOW = "PVP", 10, 120
function P.Lib()
  local l = NS.Comm and NS.Comm.Lib and NS.Comm.Lib()
  if l and l.Enabled and l:Enabled() then return l end
end
--- the group's leader's whole name; nil = no group, or you lead it
function P.Leader()
  if not ask(rawget(_G, "IsInGroup")) or ask(rawget(_G, "UnitIsGroupLeader"), "player") then return nil end
  local raid = ask(rawget(_G, "IsInRaid"))
  for i = 1, raid and 40 or 4 do
    local u = (raid and "raid" or "party") .. i
    if ask(rawget(_G, "UnitIsGroupLeader"), u) then
      return ask(rawget(_G, "GetUnitName"), u, false) or ask(rawget(_G, "UnitName"), u)
    end
  end
end
--- does that player run BiS Tools? (the comm lib's peers say which BiS addons each one has)
function P.HasTools(name)
  local l = P.Lib()
  local p = name and l and l.Peer and l:Peer(name)
  return type(p) == "table" and type(p.addons) == "table" and p.addons.BiSTools ~= nil or false
end
function P.AskLeader(key)
  local b, who = P.ByKey(key), P.Leader()
  if not (b and who) then return false end
  if not P.HasTools(who) then P.said = (who .. " has no BiS Tools - ask in chat"):upper() return false end
  local now = GetTime()
  P.asked = P.asked or {}
  if P.asked[key] and now - P.asked[key] < P.ASK_GAP then return true end
  P.asked[key] = now
  P.Lib():Send(P.MOD, "WANT", key)
  P.said = ("asked %s for %s"):format(who, b.name):upper()
  return true
end
--- a groupmate's ask arrives: only a leader takes it
function P.OnWant(sender, key)
  local b = P.ByKey(key)
  if not (b and type(sender) == "string") or not ask(rawget(_G, "UnitIsGroupLeader"), "player") then return false end
  P.wants = P.wants or {}
  P.wants[key] = { who = sender, at = GetTime() }
  P.said = ("%s wants %s"):format(sender, b.name):upper()
  if NS.Alert then pcall(NS.Alert, ("%s wants to queue %s"):format(sender, b.name)) end
  return true
end
--- who asked for this battleground lately (for the card)
function P.Wanted(key)
  local w = P.wants and P.wants[key]
  if w and GetTime() - w.at <= P.WANT_SHOW then return w.who end
end
function P.Hook()
  local l = NS.Comm and NS.Comm.Lib and NS.Comm.Lib()
  if P.hooked or not (l and l.RegisterHandler) then return false end
  l:RegisterHandler(P.MOD, "WANT", function(sender, key) if R:Enabled("pvp") then P.OnWant(sender, key) end end)
  P.hooked = true
  return true
end

P.EVENTS = { "PLAYER_ENTERING_WORLD", "PVP_MATCH_COMPLETE", "GOSSIP_SHOW", "PLAYER_INTERACTION_MANAGER_FRAME_SHOW", "UPDATE_BATTLEFIELD_STATUS",
  "QUEST_GREETING", "QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_COMPLETE" }
P.ev = CreateFrame("Frame")
P.ev:SetScript("OnEvent", function(_, e, a, b)
  if e == "PLAYER_ENTERING_WORLD" then P.Enter()
  elseif e == "PVP_MATCH_COMPLETE" then P.Complete(a, b)
  elseif e == "GOSSIP_SHOW" then if not P.HandStep(e) then P.PickLine() end
  elseif e == "QUEST_GREETING" or e == "QUEST_DETAIL" or e == "QUEST_PROGRESS" or e == "QUEST_COMPLETE" then P.HandStep(e)
  elseif e == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" then
    local E = Enum and Enum.PlayerInteractionType or {}
    if a ~= nil and a == (plain(E.BattleMaster) or 23) then   -- (23 = the battlemaster's window, measured live 21 Dec)
      P.lastMaster = { name = ask(rawget(_G, "UnitName"), "npc"), zone = ask(rawget(_G, "GetZoneText")), at = GetTime() }
    end
  elseif e == "UPDATE_BATTLEFIELD_STATUS" then P.Learn(P.Queues())
  end
end)
function P.Listen(on)
  P.ev:UnregisterAllEvents()
  if on then for _, e in ipairs(P.EVENTS) do pcall(P.ev.RegisterEvent, P.ev, e) end end
end

R:Register({
  name = "pvp",
  desc = "your battlegrounds: every game, your factions and how many more games to the next goal",
  usage = "/bist pvp probe | watch | turnin | key <KEY> <name> | key off",
  defaults = {},
  defaultOff = true,
  slashWhenOff = true,                                  -- (the probe works before the app is turned on)
  OnLogin = function() P.Listen(true) P.Hook() end,
  OnEnable = function() P.Listen(true) P.Hook() P.Enter() end,
  OnDisable = function() P.Listen(false) end,
  OnSlash = function(_, _, args)
    args = tostring(args or "")
    local cmd, rest = args:match("^(%S*)%s*(.*)$")
    cmd = (cmd or ""):lower()
    if cmd == "probe" or cmd == "" then
      NS.Print("pvp probe:")
      local fine, lines = pcall(P.Probe)
      if not fine then NS.Print("  BROKE - %s", tostring(lines)) return end
      for _, line in ipairs(lines) do NS.Print("  %s", tostring(line)) end
    elseif cmd == "watch" then P.Watch()
    elseif cmd == "turnin" then P.TurnIn()
    elseif cmd == "key" then P.Key(rest)
    else NS.Print("pvp: /bist pvp probe | watch | turnin | key F8 <name> | key off") end
  end,
})
