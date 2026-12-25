-- BiSTools / Tools / Data.lua - THE DATA WE ASK OTHER ADDONS FOR (NS.Data, 23 Dec 2026), and the phone's SETTINGS > Data page.
--
-- Arn, 23 Dec: "somebody that freshly installed this add-on probably won't have the gather ... the quest database, so either we include
-- those databases ... or we tell people you need to have these installed and updated for the newest data" -> tell them (his "Yes").
-- NOTHING OF THEIRS IS SHIPPED OR COPIED: it is read while the game runs. The page says which are here, what each one adds, and where
-- to get one. On CurseForge they are our optional dependencies (dev/release.ps1, $Relations): a new one goes in both lists.
local _, NS = ...
local X = {}
NS.Data = X

local function plain(v) if v == nil or (issecretvalue and issecretvalue(v)) then return nil end return v end
local function A(name) local C = rawget(_G, "C_AddOns") return C and C[name] or rawget(_G, name) end
local function ask(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a, b, c, d, e = pcall(fn, ...)
  if ok then return plain(a), plain(b), plain(c), plain(d), plain(e) end
end

-- { its folder, its name in the CurseForge app, what it adds (short), the whole of it, works = does it answer us? }
X.LIST = {
  { "QuestieDB", "QuestieDB", "Nav: where things are", "Items, sellers, trainers and mobs, with their spots. Nav and the \"get me candles\" button need it. It comes with Questie, and works without Questie too.",
    works = function() return NS.NavFind and NS.NavFind.Lib() ~= nil end },
  { "GatherMate2", "GatherMate2", "Nav: herbs and ore", "Your own finds and, with its data pack, thousands of herb and ore spots. Nav needs QuestieDB beside it, for the names." },
  { "GatherMate2_Data", "GatherMate2_Data", "Nav: more herbs and ore", "The ready-made spots. After installing it: GatherMate2's options, Import Data." },
  { "TradeSkillMaster", "TradeSkillMaster", "Prices", "Flipper, Gold, Recipes and Mail know what things sell for. Its own desktop app keeps the prices fresh.", instead = "Auctionator", works = function() return NS.Flipper and NS.Flipper.HasTSM() end },
  { "Auctionator", "Auctionator", "Prices, instead of TSM", "The last price it saw at the auction house. Gold counts gear at the vendor price then, unless you sold one like it before.", instead = "TradeSkillMaster",
    works = function() return NS.Flipper and NS.Flipper.HasScan() end },
  { "Journalator_Statistics", "Journalator", "Flipper: your own sales", "What you paid, how many you sold and how many came back. It needs Auctionator beside it.", works = function() return NS.Flipper and NS.Flipper.HasJournal() end },
  { "Pathlab", "PathLab", "Nav: the way round", "The way round walls and cliffs. Without it the arrow is a straight line." },
  { "ForeverDungeonJournal", "DungeonJournal", "Boss loot and dungeon doors", "A guess at a dungeon you have not run yet, and where its door is and how to get in." },
  { "ForeverTransport", "ForeverTransport", "Rides: when they dock", "One more clock for zeppelins and boats: the last time it saw each of them dock. Your own sightings and your guild's stay, the newest counts.",
    works = function() return NS.Rides and NS.Rides.TheirBook() ~= nil end },
  { "NovaInstanceTracker", "Nova Instance Tracker", "PvP: your old games", "Battlegrounds you played before you had this." },
  { "Syndicator", "Syndicator", "Consumes: bank and mail", "What is in your bank, your mail and on your other characters." },
}
--- "on" | "odd" (loaded, but it does not answer: one of us is out of date) | "next" (ticked in the game's list, it comes with a /reload) | "off"
--- (installed, switched off) | "none"; and true when a loaded one is ticked off (gone after a /reload). Arn's pictures of 25 Dec 2026: QuestieDB said
--- ON here while Nav asked for it: ticked, not loaded.
function X.State(s)
  if ask(A("IsAddOnLoaded"), s[1]) then
    if s.works then local ok, v = pcall(s.works) if not (ok and v) then return "odd" end end
    return "on", select(5, ask(A("GetAddOnInfo"), s[1])) == "DISABLED"
  end
  local name, _, _, loadable, why = ask(A("GetAddOnInfo"), s[1])
  if not name or why == "MISSING" then return "none" end
  if why == "DEMAND_LOADED" or loadable and ask(A("IsAddOnLoadOnDemand"), s[1]) then return "on" end      -- (it waits until its own addon wants it)
  if loadable then return "next" end
  return "off"
end
--- One that is not here, but another does its job (TradeSkillMaster / Auctionator): nothing is missing.
function X.Spare(s)
  if not s.instead or X.State(s) ~= "none" then return false end
  for _, o in ipairs(X.LIST) do if o[1] == s.instead then return (X.State(o)) == "on" end end
  return false
end
function X.Missing() local n = 0 for _, s in ipairs(X.LIST) do if X.State(s) ~= "on" and not X.Spare(s) then n = n + 1 end end return n end
--- Switch one on that is installed: it loads at the next /reload.
X.turned = {}
function X.TurnOn(s)
  if type(A("EnableAddOn")) ~= "function" or not pcall(A("EnableAddOn"), s[1]) then return false end
  X.turned[s[1]] = true
  return true
end
--- What an app shows when it lacks one of these: the words, and a key to the Data page, which says where to get it. ONE A PAGE. Never a number
--- made up in its place ("0c", "none up"): a player with none of these addons is the usual one (dev/apps/bare.lua looks at every page as he does).
function X.Need(text, sub, card)
  return { text = text, sub = sub, card = card, verb = "DATA", act = { word = "DATA", peek = true, tip = "Which addons know it, and where to get them", fn = X.Open } }
end
function X.Open() return NS.DeckPages and NS.DeckPages.OpenSettings and NS.DeckPages.OpenSettings("data", true) or false end
X.PRICES = "TradeSkillMaster or Auctionator"
local WORD = { on = { "ON", "good" }, off = { "OFF", "warn" }, odd = { "UPDATE", "warn" }, next = { "NEXT /RELOAD", "gold" }, none = { "NOT HERE", "dim" } }
function X.Rows()
  local out = { { text = "Read, never copied", sub = "Each keeps itself up to date", card = "how", cardInk = "gold", flush = true } }
  local here, away = {}, {}
  for _, s in ipairs(X.LIST) do
    local st, going = X.State(s)
    local r = { text = s[2], sub = s[3], right = WORD[st][1], ink = WORD[st][2], flush = true, card = st == "on" and "here" or "away",
      tip = s[4] .. (st == "none" and " Get it: the CurseForge app, search \"" .. s[2] .. "\"." or st == "odd" and " It is loaded but does not answer. Update it, and BiS>OS." or "") }
    if going then r.right, r.ink = "UNTIL /RELOAD", "warn" end
    if X.Spare(s) then r.right, r.sub = "NOT NEEDED", "You have " .. s.instead end
    if st == "off" then
      if X.turned[s[1]] then r.right, r.sub = "NEXT /RELOAD", "Switched on"
      else r.right, r.verb, r.act = "", "TURN ON", { word = "TURN ON", fn = function() X.TurnOn(s) end } end
    end
    table.insert(st == "on" and here or away, r)
  end
  for _, l in ipairs({ here, away }) do for _, r in ipairs(l) do out[#out + 1] = r end end
  return out
end
