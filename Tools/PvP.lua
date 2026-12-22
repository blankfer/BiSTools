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

R:Register({
  name = "pvp",
  desc = "your battlegrounds: every game, your factions and how many more games to the next goal",
  usage = "/bist pvp probe | watch | turnin | key <KEY> <name> | key off",
  defaults = {},
  defaultOff = true,
  slashWhenOff = true,                                  -- (the probe works before the app is turned on)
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
