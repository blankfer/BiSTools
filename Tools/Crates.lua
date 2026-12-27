-- BiSTools / Tools / Crates.lua - THE SEALED CRATES HAND THEMSELVES IN (NS.Crates, 27 Dec 2026; part of the `recipes` tool).
--
-- Arn, after handing in two rounds of Waylaid Crates by hand: "that turn it takes like 1 millon clicks thats what i wanted to automate
-- for auto turn ins". You talk to the trade hub's taker (Dokimi in the Barrens; the Alliance's in Redridge), it does the rest.
--
-- WHAT THE GAME HAS (its own quest cache, 27 Dec): fifteen quests called "A Sealed Crate", 91895 - 91909, one for each kind of sealed crate
--   (items 248765 - 248779). Each takes ONE crate, is over at once and may be done again. So: whatever stands in an NPC's window with one of
--   these ids is ours, whoever the NPC is, and nothing else is ever touched.
-- WHICH QUEST TAKES WHICH CRATE IS NOT ASKED (the first evening, 27 Dec: "same order" was wrong - 91899 takes 248765, 91900 takes 248766, 91902
--   takes 248768 - and it handed in nothing). Dokimi lists only what you carry a crate for: what stands there is taken. One that will not go on is left out.
-- ONE HAND-IN = pick the quest you carry a crate for, "Continue", "Complete". Then the window comes back for the next one; should it close
--   instead, the pill says how many are left and one more talk does the next.
-- IT NEVER GOES ROUND FOR NOTHING: it hands in no more than you carried when you began talking, and opens no more pages than twice that.
-- IT STAYS OUT in a fight, with Shift held, when a reward is to be chosen or gold to be paid, and when the switch is off. It buys nothing and spends no favor.
-- FILLING a crate is a cast: the game wants your own press for each (the FILL key on the page: CT.Fill says which crate is next).
local _, NS = ...
local Rc = NS.Recipes
local CT = { FIRST = 91895, LAST = 91909, ITEM = 248765, BEAT = 0.1, SLOW = 2, IDLE = 12, LOG = 60 }
NS.Crates = CT

local function plain(v) if v == nil or (issecretvalue and issecretvalue(v)) then return nil end return v end
local function G(n) return rawget(_G, n) end
local function ask(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a, b, c, d, e = pcall(fn, ...)
  if ok then return plain(a), plain(b), plain(c), plain(d), plain(e) end
end
local function num(v) return type(v) == "number" and v or nil end
local function now() return num(ask(G("GetTime"))) or 0 end
local function deck() local T = G("BiSTheme") return T and T.Deck end
local function count(item) local C = G("C_Item") return num(ask(C and C.GetItemCount or G("GetItemCount"), item)) or 0 end
local function many(n) return n .. (n == 1 and " crate" or " crates") end

function CT.Ours(quest) return num(quest) ~= nil and quest >= CT.FIRST and quest <= CT.LAST end
--- How many sealed crates you carry.
function CT.Sealed()
  local n = 0
  for item = CT.ITEM, CT.ITEM + CT.LAST - CT.FIRST do n = n + count(item) end
  return n
end
function CT.On() return Rc.DB().noHand ~= true end
function CT.May() return CT.On() and not ask(G("InCombatLockdown")) and not ask(G("IsShiftKeyDown")) end

--- What the window did, the last CT.LOG lines (kept: nobody had seen Dokimi's window from the inside before).
local function note(words)
  local db = Rc.DB()
  local l = type(db.crateLog) == "table" and db.crateLog or {}
  db.crateLog = l
  l[#l + 1] = ("%.1f %s"):format(now(), words)
  while #l > CT.LOG do table.remove(l, 1) end
end

---------------------------------------------------------------------------------------------------------------------------------
-- ONE ROUND: from the first crate to the last (or until CT.IDLE s went by without one)
---------------------------------------------------------------------------------------------------------------------------------
function CT.Left()
  local r = CT.run
  -- (your bags may still count the one that just went; another addon may have handed one in before us)
  return r and math.max(0, math.min(r.had - r.got, CT.Sealed())) or 0
end
local function look()
  local n = CT.run and CT.Left()
  return n and n > 0 and { word = many(n), sub = now() - CT.run.at > CT.SLOW and "talk again" or "handing in", short = tostring(n), ink = "gold" } or nil
end
local function begin()
  CT.run = { had = CT.Sealed(), picks = 0, skip = {}, got = 0, favor = Rc.Favor() or 0, at = now() }
  note(("begins with %d, favor %d"):format(CT.Left(), CT.run.favor))
  local D = deck()
  if D and D.Live and NS.DeckPages and NS.DeckPages.IsOn() then
    D.LiveDone("crates")                                     -- (put away the last time: this is another round)
    D.Live{ id = "crates", order = 26, app = "BiSTools:tool-recipes", look = look, tip = function() return "Sealed crates\nClick: your recipes" end }
  end
  return CT.run
end
--- The round is over: how many, and the favor they brought (read now: it comes a moment after the crate went).
function CT.Finish()
  local r = CT.run
  if not r then return end
  local favor = math.max(0, (Rc.Favor() or r.favor) - r.favor)
  CT.run = nil
  note(("over: %d in, favor +%d"):format(r.got, favor))
  local D = deck()
  if D and D.LiveDone then D.LiveDone("crates", r.got > 0 and { word = "+" .. favor .. " favor", sub = many(r.got) .. " in", short = "+" .. favor, ink = "good" } or nil) end
  if r.got > 0 then NS.Print("%s handed in, +%d Merchant's Favor", many(r.got), favor) end
  if D and D.Dirty then D.Dirty() end
end
--- Something happened: the round lives CT.IDLE s more, a finished one a moment (the last favor is still on its way).
local function beat(done)
  local r = CT.run
  if not r then return end
  local mark = {}
  r.mark, r.at = mark, now()
  C_Timer.After(CT.Left() > 0 and not done and CT.IDLE or 1, function() if CT.run == r and r.mark == mark then CT.Finish() end end)
end

---------------------------------------------------------------------------------------------------------------------------------
-- THE WINDOW
---------------------------------------------------------------------------------------------------------------------------------
--- The quests in the NPC's window: { { id, pick() } }. Both kinds of window, both kinds of quest.
function CT.Offers(ev)
  local out, C = {}, G("C_GossipInfo")
  local function add(id, ready, fn, arg) if ready and CT.Ours(id) then out[#out + 1] = { id = id, pick = function() return pcall(fn, arg) end } end end
  if ev == "GOSSIP_SHOW" and C then
    for _, w in ipairs({ { C.GetActiveQuests, C.SelectActiveQuest, true }, { C.GetAvailableQuests, C.SelectAvailableQuest } }) do
      local l = ask(w[1])
      for _, q in ipairs(type(l) == "table" and l or {}) do
        local id = num(plain(q.questID))
        add(id, not w[3] or plain(q.isComplete), w[2], id)
      end
    end
  elseif ev == "QUEST_GREETING" then
    for i = 1, num(ask(G("GetNumActiveQuests"))) or 0 do
      local _, done = ask(G("GetActiveTitle"), i)
      add(num(ask(G("GetActiveQuestID"), i)), done, G("SelectActiveQuest"), i)
    end
    for i = 1, num(ask(G("GetNumAvailableQuests"))) or 0 do
      local _, _, _, _, id = ask(G("GetAvailableQuestInfo"), i)
      add(num(id), true, G("SelectAvailableQuest"), i)
    end
  end
  return out
end
--- The list of quests stands there: the next one you still have a crate for. Answers the quest picked.
function CT.Pick(ev)
  local offers = CT.Offers(ev)
  if #offers == 0 or not CT.May() then return nil end
  local r = CT.run or CT.Sealed() > 0 and begin()
  if not r then return nil end
  for _, o in ipairs(CT.Left() > 0 and r.picks < 2 * r.had and offers or {}) do
    if not r.skip[o.id] then
      r.picks = r.picks + 1
      note("picks " .. o.id .. " of " .. #offers)
      o.pick()
      beat()
      return o.id
    end
  end
  local ids = {}
  for i, o in ipairs(offers) do ids[i] = o.id end
  note("stops at " .. table.concat(ids, " ") .. ", left " .. CT.Left())
  beat(true)
end
--- A quest's own page. Answers what it did.
function CT.Page(ev)
  local id = num(ask(G("GetQuestID")))
  if not CT.Ours(id) or not CT.May() then return nil end
  local r = CT.run or CT.Sealed() > 0 and begin()
  if not r or CT.Left() < 1 then return nil end
  local did
  if ev == "QUEST_DETAIL" then
    did = "takes it"
    pcall(G("AcceptQuest"))
  elseif ev == "QUEST_PROGRESS" then
    if not ask(G("IsQuestCompletable")) then r.skip[id] = true note("page " .. id .. ": not ready") return nil end
    did = "goes on"
    pcall(G("CompleteQuest"))
  else
    local n, gold = num(ask(G("GetNumQuestChoices"))) or 0, num(ask(G("GetQuestMoneyToGet"))) or 0
    if n > 1 or gold > 0 then note(("page %d: %d to choose, %d to pay"):format(id, n, gold)) return nil end
    did = "in"
    r.got = r.got + 1
    pcall(G("GetQuestReward"), n)
  end
  note(ev .. " " .. id .. ": " .. did)
  beat()
  return did
end

---------------------------------------------------------------------------------------------------------------------------------
-- FILLING: the empty crates you carry the goods for
---------------------------------------------------------------------------------------------------------------------------------
--- { { id, n = how many of it can be filled, favor } ... }, the most favor first. What one crate takes is gone for the next.
function CT.Fill()
  local out, bag = {}, {}
  local list = {}
  for _, c in ipairs(NS.RecipesData.CRATES) do list[#list + 1] = c end
  table.sort(list, function(a, b) if a[3] ~= b[3] then return a[3] > b[3] end return a[1] < b[1] end)
  local level = num(ask(G("UnitLevel"), "player")) or 60
  for _, c in ipairs(list) do
    local empty, n = c[2] <= level and count(c[1]) or 0, 0
    for i = 4, #c do
      local id, takes = c[i][1], c[i][2]
      if empty > 0 then
        bag[id] = bag[id] or count(id)
        local k = math.min(empty, math.floor(bag[id] / takes))
        bag[id], empty, n = bag[id] - k * takes, empty - k, n + k
      end
    end
    if n > 0 then out[#out + 1] = { id = c[1], n = n, favor = c[3] } end
  end
  return out
end
--- The page's card: what to fill with a press each, what is ready for the taker. Nothing of either = no card.
function CT.Rows(out)
  local fill, sealed = CT.Fill(), CT.Sealed()
  if #fill == 0 and sealed == 0 then return end
  local favor = 0
  for _, f in ipairs(fill) do favor = favor + f.n * f.favor end
  out[#out + 1] = { head = true, text = "Your crates", right = favor > 0 and "+" .. favor .. " favor" or "", card = "crates", cardInk = "gold" }
  for i, f in ipairs(fill) do
    local name = NS.Flipper.Name(f.id):gsub("^Waylaid Crate: ", "")
    out[#out + 1] = { text = name, right = "x" .. f.n, ink = "gold", sub = i == 1 and "one press fills one" or nil,
      act = i == 1 and { word = "FILL", macro = "/use item:" .. f.id, tip = "Fills one crate from your bags. Press it again for the next: the game wants a press for each." } or nil }
  end
  if sealed > 0 then
    out[#out + 1] = { text = many(sealed) .. " sealed", ink = "green", sub = CT.On() and "talk to the taker, the rest goes by itself" or "handing in by itself is off",
      tip = "Dokimi, at the camp outside the Crossroads (the Alliance's camp is in Redridge). Hold Shift while you talk to do it by hand." }
  end
end

---------------------------------------------------------------------------------------------------------------------------------
-- EVENTS (on with the recipes tool)
---------------------------------------------------------------------------------------------------------------------------------
CT.LISTS = { GOSSIP_SHOW = true, QUEST_GREETING = true }
CT.EVENTS = { "GOSSIP_SHOW", "QUEST_GREETING", "QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_COMPLETE", "BAG_UPDATE_DELAYED" }
function CT.OnEvent(_, ev)
  if ev == "BAG_UPDATE_DELAYED" then
    local D = deck()
    if D and D.Showing and D.Showing("BiSTools:tool-recipes") then D.Dirty() end
  else
    -- a beat later: another addon that hands in by itself went first, and your bags have heard of the last one. (A window's own "closed" is no
    -- reason to stop: the list closes AFTER the quest's page has come.)
    local token = {}
    CT.token = token
    C_Timer.After(CT.BEAT, function()
      if CT.token ~= token then return end
      CT.token = nil
      if CT.LISTS[ev] then CT.Pick(ev) else CT.Page(ev) end
    end)
  end
end
function CT.Listen(on)
  if not CT.ev then
    CT.ev = CreateFrame("Frame")
    CT.ev:SetScript("OnEvent", CT.OnEvent)
  end
  for _, e in ipairs(CT.EVENTS) do pcall(on and CT.ev.RegisterEvent or CT.ev.UnregisterEvent, CT.ev, e) end
  if not on and CT.run then CT.Finish() end
end
