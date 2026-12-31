--[[ BiSTools / Store.lua - WHAT THE STORE SAYS OF EACH TOOL (24 Dec 2026).
  Arn: "maybe for new people that just installed we make an App Store that's the setting apps button folded into one".
  The name and the one line are DP.WORDS' (Tools/PhoneSettings.lua). Here stand the facts somebody reads before they press GET; the kit's
  DeckStore.lua has the list and what each word means. A NEW TOOL GETS ITS LINE HERE (dev/apps/store.lua asks for it):
    wants = who it is for (way gold raid pvp level people), level / upto, needs (+ met = is it here, how = where to get it: without that, not having it keeps the app out of "for you"), news, isNew = came with this version,
    begin = one of the first a new player should have; roles = { "tank", "heal", "dps" } only when it is of no use to the others,
    sample = fn -> undo: pretend things in it for the look into its page (the kit's D.LiveShow), never the real ones changed,
    tells = what OTHER PLAYERS get to know, see or hear through it. "Nothing" only when nothing leaves the PC: read the tool before you write it.
  Before `NS.Store` is asked for: PhoneSettings.lua hands it over with each tile. ]]
local _, NS = ...
local ST = {}
NS.Store = ST

local function class(...)
  local want = { ... }
  return function()
    local ok, _, tok = pcall(UnitClass, "player")
    if not ok or type(tok) ~= "string" or (issecretvalue and issecretvalue(tok)) then return nil end
    for _, c in ipairs(want) do if c == tok then return true end end
    return false
  end
end
local function trade(...)
  local want = { ... }
  return function()
    if not (NS.Jobs and NS.Jobs.HasProf and GetProfessions and GetProfessionInfo) then return nil end
    for _, p in ipairs(want) do if NS.Jobs.HasProf(p) then return true end end
    return false
  end
end
local function prices() if NS.Flipper then return NS.Flipper.HasPrices() and true or false end end
local PRICES = "TradeSkillMaster or Auctionator"
local function data() return NS.Data.Open() end             -- (`how`: an addon it reads is missing; the Data page says where to get it)

--- Pretend people for the look into Messages: the studio's (Core/StudioPhone.lua); put in for one paint, then out again.
local function pretend()
  local St = NS.Studio
  if not (St and St.Phone and St.Phone.People) or #St.kept > 0 then return nil end      -- (the studio is at work itself)
  St.Phone.People()
  return St.Clear
end

ST.FACTS = {
  -- find my way
  nav = { wants = { "way", "level" }, begin = true, isNew = true, tells = "Nothing", needs = "Questie or QuestieDB", met = function() if NS.NavFind then return NS.NavFind.Lib() ~= nil end end, how = data,
    news = "Boats, zeppelins and flights count as part of the way. Finished quests are handed in on one round." },
  rides = { wants = { "way" }, begin = true, tells = "When a ride left, to other BiS users", news = "Its card stands in the black pill while one waits where you are." },
  farm = { wants = { "gold", "level" }, tells = "Your group sees the skull" },
  map = { wants = { "way" }, tells = "Nothing", needs = "A key you pick" },
  town = { wants = { "way", "level" }, begin = true, isNew = true, tells = "Nothing", news = "One card for all of it: repairs, mail, quests, consumables." },
  -- gold
  gold = { wants = { "gold" }, begin = true, isNew = true, tells = "Nothing", needs = PRICES, met = prices, how = data, news = "It sees by itself when a dungeon was reset." },
  flip = { wants = { "gold" }, isNew = true, tells = "Nothing", needs = PRICES, met = prices, how = data, news = "Libram turn-ins, and what you paid yourself." },
  recipes = { wants = { "gold" }, isNew = true, tells = "Nothing", needs = "Enchanting or Leatherworking", met = trade("Enchanting", "Leatherworking"), news = "Every recipe you miss, and the best one to get next." },
  shop = { wants = { "gold", "people" }, isNew = true, tells = "Whispers to your customers", needs = "Enchanting", met = trade("Enchanting"), news = "One button from the invite to the thank-you." },
  processing = { wants = { "gold" }, tells = "Nothing", needs = "Enchanting", met = trade("Enchanting") },
  disenchant = { wants = { "gold" }, tells = "Nothing", needs = "Enchanting", met = trade("Enchanting") },
  mail = { wants = { "gold" }, begin = true, isNew = true, tells = "Nothing", news = "Take all that sold in one press." },
  bank = { wants = { "gold", "raid" }, isNew = true, tells = "Nothing", news = "Cloth, herbs and consumables put away in one press." },
  -- raid and dungeon
  consumes = { wants = { "raid" }, isNew = true, level = 60, tells = "Nothing", news = "Takes what is missing out of your bank." },
  bosses = { wants = { "raid" }, tells = "Your group sees marks and pings" },
  questmob = { wants = { "level" }, tells = "Your group sees the skull and the ping" },
  codex = { wants = { "raid" }, tells = "Nothing" },
  recap = { wants = { "raid", "level", "pvp" }, begin = true, tells = "Nothing", news = "Who killed you stands in the black pill; a click shows the hits." },
  innervate = { wants = { "raid" }, roles = { "heal", "dps" }, tells = "Your ask, to BiS users in your group", needs = "A druid, priest or shaman in the group" },
  combo = { wants = { "raid" }, roles = { "tank", "dps" }, tells = "Nothing", needs = "A shaman", met = class("SHAMAN") },
  windfury = { wants = { "raid" }, roles = { "tank", "dps" }, tells = "When you ask: your target, for a moment", needs = "A shaman in your party" },
  -- pvp
  pvp = { wants = { "pvp" }, isNew = true, level = 10, tells = "A battleground you ask your leader for", news = "How many more games to the next goal." },
  bg = { wants = { "pvp" }, level = 10, tells = "Your vote on a match card, to your group" },
  rivals = { wants = { "pvp", "people" }, tells = "Your guild: guild rivals, and where you saw them" },
  -- level up
  xp = { wants = { "level" }, upto = 59, tells = "Nothing" },
  -- people
  messages = { wants = { "people" }, begin = true, sample = pretend, isNew = true, tells = "Who you write with: busy or away. Friends: your zone too", news = "Shift-click an item to show it. Their faces, and how they are." },
  calls = { wants = { "people" }, isNew = true, tells = "A ring, when you call", news = "Link the phones of your two accounts, once." },
  jobs = { wants = { "people", "raid", "gold" }, isNew = true, tells = "A whisper, when you press ACCEPT", needs = "A guild", met = function() if IsInGuild then return IsInGuild() and true or false end end,
    news = "IGNORE or ACCEPT, and quiet for as long as you like." },
  party = { wants = { "people" }, tells = "Invites, when you press" },
  social = { wants = { "people" }, tells = "People near you see the emote" },
  alts = { wants = { "people" }, tells = "Nothing" },
  sounds = { tells = "Nothing" },
}
