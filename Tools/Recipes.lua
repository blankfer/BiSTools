-- BiSTools / Tools / Recipes.lua - the `recipes` tool (NS.Recipes, 22 Dec 2026): NEVER SAY "I DON'T HAVE THAT ONE".
--
-- Arn, 22 Dec: "the money we flip, we use to buy the craftsman's writs and the work orders for the merchant favors to get all the
-- recipes ... the endgame really is max out the professions", and "I can't stand when I don't have a recipe, and I'm trying to help
-- somebody, and then they ask, oh, can you do this too, and then I have to say no". His pick on
-- https://claude.ai/artifact/RzPmnMn1ruqozZqrs5hJSH: "A, C behind the recipe tap" - one recipe on top, the best to get now and what
-- is missing for it; a tap on the RECIPES box opens every recipe as a square. Enchanting first (what customers ask for).
--
-- HOW IT KNOWS
--   what you know = your Enchanting window, read once each time you open it (C_TradeSkillUI.GetAllRecipeIDs + GetRecipeInfo.learned:
--     every recipe, learned or not) and kept per character; a recipe learned later is added (NEW_RECIPE_LEARNED); with the window
--     never opened, the spell itself is asked (IsPlayerSpell). Someone else's window (a link, the guild) is never read.
--   favor = currency 3402; standing = faction 2587 (Durotar Supply and Logistics); a favor price is read again at the vendor
--     (MERCHANT_SHOW) and kept, for Blizzard moves them.
--   gold = TSM through the flipper (the cheapest one up, else its usual price).
--   what people ask for = trade chat, say, yell and whispers while you stand in a town (plain text there; a hidden line is skipped).
--     A linked enchant is exact (|Henchant:<spell>); typed ones go through D.WORDS. A line that sells is no buyer. One person asking
--     the same thing counts once in Rc.SAME s. Kept: how many asked for each. No names are kept.
--   the best crate = the cheapest copper a favor: the empty crate + its cheapest bundle, only where TSM has both prices.
-- LEAN: no ticker. Chat is heard only in a rested place; the list is kept Rc.KEEP s.
-- Nothing here buys: FIND only looks it up, the auction house and the vendor stay your own clicks.
local _, NS = ...
local R = NS.Registry
local D = NS.RecipesData
local Rc = {}
NS.Recipes = Rc

Rc.SKILL = 333               -- Enchanting
Rc.FAVOR, Rc.FACTION = 3402, 2587
Rc.FLOOR = { [5] = 3000, [6] = 9000, [7] = 21000 }          -- where a standing starts (Friendly, Honored, Revered)
Rc.WRIT = 300                -- the most one writ gives (an Artisan's; Journeyman 175, Expert 225)
Rc.CRATE = 40                -- the most one crate gives
Rc.CHEAP = 250000            -- "cheap right now": up to 25g
Rc.KEEP, Rc.KEEP_CRATE = 20, 120
Rc.SAME = 1800               -- the same person asking for the same thing again: the same ask
Rc.ASK_MOST = 5              -- your chat can add this much to how wanted one is

local function plain(v)
  if issecretvalue and issecretvalue(v) then return nil end
  return v
end
local function ask(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a, b, c, d = pcall(fn, ...)
  if not ok then return nil end
  return plain(a), plain(b), plain(c), plain(d)
end
local function now() return tonumber(ask(rawget(_G, "GetTime"))) or 0 end

function Rc.DB()
  local tool = R:Get("recipes")
  local db = tool and R:DBFor(tool) or {}
  db.chars, db.asks, db.cost = db.chars or {}, db.asks or {}, db.cost or {}
  return db
end
--- this character's own: { known = { [spell] = true }, have, all, slots = { [slot] = { have, all } } } (have = nil: never read)
function Rc.Me()
  local id = ask(rawget(_G, "UnitGUID"), "player") or "me"
  local chars = Rc.DB().chars
  chars[id] = chars[id] or { known = {} }
  return chars[id]
end

---------------------------------------------------------------------------------------------------------------------------------
-- WHAT YOU KNOW
---------------------------------------------------------------------------------------------------------------------------------
-- "Enchant 2H Weapon - Agility" -> weapon (English names; another language: all "other", the count is right all the same)
local SLOT = { { "^Enchant.*Weapon", "weapon" }, { "^Enchant Bracer", "bracer" }, { "^Enchant Cloak", "cloak" }, { "^Enchant Chest", "chest" },
  { "^Enchant Boots", "boots" }, { "^Enchant Gloves", "gloves" }, { "^Enchant Shield", "shield" }, { "^Enchant Off%s?%-?[Hh]and", "offhand" },
  { "^Enchant Necklace", "neck" } }
Rc.SLOTS = { "weapon", "bracer", "cloak", "chest", "boots", "gloves", "shield", "offhand", "neck", "other" }
Rc.SLOT_NAME = { weapon = "Weapon", bracer = "Bracer", cloak = "Cloak", chest = "Chest", boots = "Boots", gloves = "Gloves", shield = "Shield",
  offhand = "Off hand", neck = "Necklace", other = "Wands, oils, the rest" }
function Rc.SlotOf(name)
  if type(name) == "string" then for _, s in ipairs(SLOT) do if name:find(s[1]) then return s[2] end end end
  return "other"
end
--- your own Enchanting window is up?
function Rc.Mine()
  local T = C_TradeSkillUI
  if type(T) ~= "table" then return false end
  if ask(T.IsTradeSkillLinked) or ask(T.IsTradeSkillGuild) or ask(T.IsTradeSkillGuildMember) then return false end
  local info = ask(T.GetBaseProfessionInfo)
  return type(info) == "table" and plain(info.professionID) == Rc.SKILL
end
--- Read the open window: every recipe, learned or not. Once each time it opens (Rc.read).
function Rc.Learn()
  if Rc.read or not Rc.Mine() then return false end
  local T = C_TradeSkillUI
  local ids = ask(T.GetAllRecipeIDs)
  if type(ids) ~= "table" or #ids == 0 then return false end          -- (not ready yet: the next list update)
  local got = { known = {}, slots = {}, have = 0, all = 0 }
  for _, id in ipairs(ids) do
    local info = ask(T.GetRecipeInfo, id)
    if type(info) == "table" then
      local s = Rc.SlotOf(plain(info.name))
      local k = got.slots[s] or { 0, 0 }
      got.slots[s] = k
      got.all, k[2] = got.all + 1, k[2] + 1
      if plain(info.learned) == true then got.have, k[1], got.known[id] = got.have + 1, k[1] + 1, true end
    end
  end
  if got.have == 0 then return false end                              -- (an enchanter knows something: the client was not ready)
  local mine = Rc.Me()
  mine.known, mine.slots, mine.have, mine.all = got.known, got.slots, got.have, got.all
  Rc.read, Rc.kept = true, nil
  return true
end
function Rc.ByID()
  if not Rc.byID then
    Rc.byID = {}
    for _, r in ipairs(D.ENCHANTING) do Rc.byID[r[1]] = r end
  end
  return Rc.byID
end
--- A recipe learned while the window is shut.
function Rc.Learned(spell)
  spell = tonumber(plain(spell))
  local me, r = Rc.Me(), spell and Rc.ByID()[spell]
  if not r or me.known[spell] then return end
  me.known[spell] = true
  if me.have then me.have = me.have + 1 end
  local k = me.slots and me.slots[r[6]]
  if k then k[1] = k[1] + 1 end
  Rc.kept = nil
  Rc.said = "LEARNED: " .. Rc.Name(spell):upper()
end
function Rc.Knows(spell) return Rc.Me().known[spell] == true or ask(rawget(_G, "IsPlayerSpell"), spell) == true end
--- its name, short ("Boots - Speed")
function Rc.Name(spell)
  local n = ask(C_Spell and C_Spell.GetSpellName, spell)
  if type(n) ~= "string" or n == "" then return "recipe " .. tostring(spell) end
  return (n:gsub("^Enchant ", ""))
end

---------------------------------------------------------------------------------------------------------------------------------
-- WHAT YOU HAVE: favor, standing, gold
---------------------------------------------------------------------------------------------------------------------------------
function Rc.Favor()
  local c = ask(C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo, Rc.FAVOR)
  return type(c) == "table" and tonumber(plain(c.quantity)) or nil
end
--- standing (4 Neutral, 5 Friendly, 6 Honored ...), its points; nil = you have not met them
function Rc.Standing()
  local f = ask(C_Reputation and C_Reputation.GetFactionDataByID, Rc.FACTION)
  if type(f) ~= "table" then return nil end
  return tonumber(plain(f.reaction)), tonumber(plain(f.currentStanding))
end
local STAND = { [1] = "Hated", [2] = "Hostile", [3] = "Unfriendly", [4] = "Neutral", [5] = "Friendly", [6] = "Honored", [7] = "Revered", [8] = "Exalted" }
function Rc.StandName(n)
  local w = plain(rawget(_G, "FACTION_STANDING_LABEL" .. tostring(n)))
  return type(w) == "string" and w or STAND[n] or "-"
end
--- points still to go to a standing (0 = there)
function Rc.RepTo(need)
  local st, pts = Rc.Standing()
  if not need or need == 0 or (st and st >= need) then return 0 end
  return math.max(1, (Rc.FLOOR[need] or 0) - (pts or 0))
end
local function price(id)
  local F = NS.Flipper
  return F and F.BuyPrice and F.BuyPrice(id) or nil
end

---------------------------------------------------------------------------------------------------------------------------------
-- THE LIST: every recipe you miss, most wanted first
---------------------------------------------------------------------------------------------------------------------------------
--- how wanted (our own order + what you heard asked), and how many asked
function Rc.Want(spell)
  local a = Rc.DB().asks[spell] or 0
  return (D.WANT[spell] or 0) + math.min(Rc.ASK_MOST, a), a
end
--- { { spell, item, how, favor, need, slot, where, name, gold, want, asks, ready } } - ready = you can get it this minute
function Rc.Missing()
  local t = now()
  if Rc.kept and t - Rc.kept.at < Rc.KEEP then return Rc.kept.list end
  local out, db, st, fav = {}, Rc.DB(), Rc.Standing(), Rc.Favor() or 0
  local purse = tonumber(ask(rawget(_G, "GetMoney"))) or 0
  for _, r in ipairs(D.ENCHANTING) do
    if not Rc.Knows(r[1]) then
      local x = { spell = r[1], item = r[2], how = r[3], favor = r[3] == "favor" and (db.cost[r[2]] or r[4]) or nil, need = r[5], slot = r[6],
        where = r[7], name = Rc.Name(r[1]) }
      x.want, x.asks = Rc.Want(r[1])
      if x.how == "ah" then
        x.gold = price(x.item)
        x.ready = x.gold ~= nil and x.gold <= purse
      elseif x.how == "favor" then
        x.ready = fav >= x.favor and (x.need == 0 or (st or 0) >= x.need)
      end
      out[#out + 1] = x
    end
  end
  table.sort(out, function(a, b)
    if a.want ~= b.want then return a.want > b.want end
    local p, q = a.favor or 1e6, b.favor or 1e6
    if p ~= q then return p < q end
    p, q = a.gold or 1e12, b.gold or 1e12
    if p ~= q then return p < q end
    return a.spell < b.spell
  end)
  Rc.kept = { at = t, list = out }
  return out
end
--- THE ONE TO GET NEXT: the most wanted you can work towards - favor always can, the auction house when your gold covers it. Of two
--- as wanted, the one you can have this minute. None of those left: the most wanted that is in the game at all.
function Rc.Next()
  local best, any
  for _, x in ipairs(Rc.Missing()) do
    if x.how ~= "later" then
      any = any or x
      if x.how == "favor" or (x.how == "ah" and x.ready) then
        if not best or (x.want == best.want and x.ready and not best.ready) then best = x end
      end
    end
  end
  return best or any
end
--- the cheap ones at the auction house now: list (cheapest first), what all of them cost
function Rc.Cheap()
  local out, sum = {}, 0
  for _, x in ipairs(Rc.Missing()) do
    if x.how == "ah" and x.gold and x.gold <= Rc.CHEAP then
      out[#out + 1] = x
      sum = sum + x.gold
    end
  end
  table.sort(out, function(a, b) if a.gold ~= b.gold then return a.gold < b.gold end return a.spell < b.spell end)
  return out, sum
end
--- THE BEST CRATE: { id, favor, cost, per = copper a favor, fill = { item, count } } or nil (no prices)
function Rc.Crate()
  local t = now()
  if Rc.crate and t - Rc.crate.at < Rc.KEEP_CRATE then return Rc.crate.best end
  local me, best = tonumber(ask(rawget(_G, "UnitLevel"), "player")) or 60, nil
  for _, c in ipairs(D.CRATES) do
    local empty = c[2] <= me and price(c[1])
    if empty then
      for i = 4, #c do
        local p = price(c[i][1])
        local cost = p and empty + p * c[i][2]
        if cost and (not best or cost / c[3] < best.per) then best = { id = c[1], favor = c[3], cost = cost, per = cost / c[3], fill = c[i] } end
      end
    end
  end
  Rc.crate = { at = t, best = best }
  return best
end

---------------------------------------------------------------------------------------------------------------------------------
-- WHAT PEOPLE ASK FOR
---------------------------------------------------------------------------------------------------------------------------------
local BUYS = { "%f[%w]lf%f[%W]", "looking for", "%f[%w]wtb%f[%W]", "%f[%w]need", "anyone", "any ench", "who can", "can you", "do you have", "%f[%w]iso%f[%W]" }
local SELLS = { "%f[%w]lfw%f[%W]", "%f[%w]wts%f[%W]", "tips? welcome", "tips? appreciated", "your mats", "ur mats", "|htrade:", "selling", "i can ench", "free ench",
  "lf work", "looking for work" }
local function has(text, list)
  for _, w in ipairs(list) do if text:find(w) then return true end end
  return false
end
local function group(text, words)
  for w in words:gmatch("[^|]+") do
    local whole = w:sub(-1) == "."
    if whole then w = w:sub(1, -2) end
    if text:find("%f[%w]" .. w .. (whole and "%f[%W]" or "")) then return true end
  end
  return false
end
function Rc.Buys(low) return has(low, BUYS) end
function Rc.Sells(low) return has(low, SELLS) end
--- which recipe this line asks for (nil = none of ours, or it sells)
function Rc.Reads(text, whisper)
  local low = text:lower()
  if has(low, SELLS) or not (whisper or has(low, BUYS)) then return nil end
  local id = tonumber(low:match("|henchant:(%d+)") or low:match("|hspell:(%d+)"))
  if id then return Rc.ByID()[id] and id or nil end
  for _, w in ipairs(D.WORDS) do
    local all = true
    for i = 2, #w do if not group(low, w[i]) then all = false break end end
    if all then return w[1] end
  end
  return nil
end
function Rc.Hear(text, who, whisper)
  text, who = plain(text), plain(who)
  if type(text) ~= "string" or type(who) ~= "string" then return nil end
  local spell = Rc.Reads(text, whisper)
  if not spell then return nil end
  local t, key = now(), who .. ":" .. spell
  Rc.heard = Rc.heard or {}
  local last = Rc.heard[key]
  if last and t - last < Rc.SAME then return nil end
  Rc.heard[key] = t
  local asks = Rc.DB().asks
  asks[spell] = (asks[spell] or 0) + 1
  Rc.kept = nil
  return spell
end

---------------------------------------------------------------------------------------------------------------------------------
-- LOOK IT UP, AND THE VENDOR'S PRICES
---------------------------------------------------------------------------------------------------------------------------------
local SAID = { tsm = "LOOKING IT UP", typed = "PRESS ENTER IN TSM", link = "LOOKING IT UP", game = "LOOKING IT UP", old = "LOOKING IT UP",
  shut = "OPEN THE AUCTION HOUSE FIRST", click = "CLICK TSM'S SEARCH BOX, THEN FIND", none = "NOTHING TO LOOK UP" }
function Rc.Find(id, words, exact)
  local _, how = NS.AH.Search({ { id = id, words = words, exact = exact and true or false } })
  Rc.said = SAID[how] or ""
  return how
end
function Rc.FindRecipe(x)
  local n = ask(C_Item and C_Item.GetItemNameByID, x.item)
  local named = type(n) == "string" and n ~= ""
  return Rc.Find(x.item, named and n or Rc.Name(x.spell), named)
end
--- at a vendor: what our recipes cost in favor today (a price that moved is kept; back to ours = forgotten)
function Rc.Merchant()
  local ours, db = {}, Rc.DB()
  for _, r in ipairs(D.ENCHANTING) do if r[3] == "favor" then ours[r[2]] = r[4] end end
  for i = 1, math.min(200, tonumber(ask(rawget(_G, "GetMerchantNumItems"))) or 0) do
    local link = ask(rawget(_G, "GetMerchantItemLink"), i)
    local id = type(link) == "string" and tonumber(link:match("item:(%d+)"))
    if id and ours[id] then
      local _, n = ask(rawget(_G, "GetMerchantItemCostItem"), i, 1)
      n = tonumber(n)
      if n and n > 0 then
        local new = n ~= ours[id] and n or nil
        if db.cost[id] ~= new then db.cost[id] = new Rc.kept = nil end
      end
    end
  end
end

---------------------------------------------------------------------------------------------------------------------------------
-- EVENTS (only while the tool is on)
---------------------------------------------------------------------------------------------------------------------------------
Rc.EVENTS = { "TRADE_SKILL_LIST_UPDATE", "TRADE_SKILL_CLOSE", "NEW_RECIPE_LEARNED", "MERCHANT_SHOW", "PLAYER_UPDATE_RESTING", "PLAYER_ENTERING_WORLD" }
Rc.CHAT = { "CHAT_MSG_CHANNEL", "CHAT_MSG_WHISPER", "CHAT_MSG_SAY", "CHAT_MSG_YELL" }
local function hear(list, on)
  for _, e in ipairs(list) do pcall(on and Rc.ev.RegisterEvent or Rc.ev.UnregisterEvent, Rc.ev, e) end
end
--- in a town or an inn: listen to chat; anywhere else those events are not even registered
function Rc.Town(on)
  on = on and true or false
  if on == (Rc.town or false) or not Rc.ev then return end
  Rc.town = on
  hear(Rc.CHAT, on)
end
function Rc.OnEvent(_, ev, a1, a2)
  if ev == "TRADE_SKILL_LIST_UPDATE" then Rc.Learn()
  elseif ev == "TRADE_SKILL_CLOSE" then Rc.read = nil
  elseif ev == "NEW_RECIPE_LEARNED" then Rc.Learned(a1)
  elseif ev == "MERCHANT_SHOW" then Rc.Merchant()
  elseif ev == "PLAYER_UPDATE_RESTING" or ev == "PLAYER_ENTERING_WORLD" then Rc.Town(ask(rawget(_G, "IsResting")))
  else Rc.Hear(a1, a2, ev == "CHAT_MSG_WHISPER") end
end
function Rc.Listen(on)
  if not Rc.ev then
    Rc.ev = CreateFrame("Frame")
    Rc.ev:SetScript("OnEvent", Rc.OnEvent)
  end
  hear(Rc.EVENTS, on)
  Rc.Town(on and ask(rawget(_G, "IsResting")))
end

R:Register({
  name = "recipes",
  short = "rcp",
  desc = "every enchanting recipe you miss: the best one to get next, what it takes, and what people ask you for",
  usage = "/bist rcp",
  defaults = {},
  defaultOff = true,
  OnLogin = function() Rc.Listen(true) end,
  OnEnable = function() Rc.Listen(true) end,
  OnDisable = function() Rc.Listen(false) end,
  OnSlash = function()
    local me, x = Rc.Me(), Rc.Next()
    NS.Print("recipes: %s of %s known, next: %s", tostring(me.have or "?"), tostring(me.all or "?"), x and x.name or "none")
  end,
})
