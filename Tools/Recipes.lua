-- BiSTools / Tools / Recipes.lua - the `recipes` tool (NS.Recipes, 22 Dec 2026): NEVER SAY "I DON'T HAVE THAT ONE".
--
-- Arn, 22 Dec: "the money we flip, we use to buy the craftsman's writs and the work orders for the merchant favors to get all the
-- recipes ... the endgame really is max out the professions", and "I can't stand when I don't have a recipe, and I'm trying to help
-- somebody, and then they ask, oh, can you do this too, and then I have to say no". His pick on
-- https://claude.ai/artifact/RzPmnMn1ruqozZqrs5hJSH: "A, C behind the recipe tap" - one recipe on top, the best to get now and what
-- is missing for it; a tap on the RECIPES box opens every recipe as a square. Enchanting first (what customers ask for); the same
-- day "now do the leatherworking recipes too": one tab each. Every question takes a profession (333, 165); none said = Enchanting.
--
-- HOW IT KNOWS
--   what you know = your own profession window, read once each time you open it (C_TradeSkillUI.GetAllRecipeIDs +
--     GetRecipeInfo.learned: every recipe, learned or not) and kept per character. SEEN LIVE 22 Dec: it lists leftovers nobody can
--     learn too (263 enchanting ones for 225 real), so how many there are = our list + the trainers' + whatever is new (Rc.Count); a recipe learned later is added (NEW_RECIPE_LEARNED); with the window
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

Rc.SKILL = 333               -- Enchanting (the shop opens it)
Rc.PROFS = { 333, 165 }
Rc.P = {
  [333] = { list = "ENCHANTING", name = "Enchanting", tab = "ENCHANT", trainer = "Ask your enchanting trainer", often = "often asked for", some = "asked for sometimes", vendor = "Beneris, the camp outside the Crossroads" },
  [165] = { list = "LEATHERWORKING", name = "Leatherworking", tab = "LEATHER", trainer = "Ask your leatherworking trainer", often = "popular in Classic", some = "useful in Classic",
    vendor = "Pawani, the camp outside the Crossroads" },
}
Rc.SPECS = { [10656] = "Dragonscale", [10658] = "Elemental", [10660] = "Tribal" }
Rc.FAVOR, Rc.FACTION = 3402, 2587
Rc.FLOOR = { [5] = 3000, [6] = 9000, [7] = 21000 }          -- where a standing starts (Friendly, Honored, Revered)
Rc.WRIT = 300                -- the most one writ gives (an Artisan's; Journeyman 175, Expert 225)
Rc.CRATE = 40                -- the most one crate gives
Rc.CHEAP = 250000            -- "cheap right now": up to 25g
Rc.KEEP, Rc.KEEP_CRATE, Rc.KEEP_PRICE = 20, 120, 120
Rc.AGAIN = 0.5               -- the window was not settled: look again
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
local function now() return tonumber((ask(rawget(_G, "GetTime")))) or 0 end

function Rc.DB()
  local tool = R:Get("recipes")
  local db = tool and R:DBFor(tool) or {}
  db.chars, db.asks, db.cost = db.chars or {}, db.asks or {}, db.cost or {}
  return db
end
--- this character's own: { known = { [spell] = true }, have, extra = { [spell] = true } } (have = nil: never read; extra = in the window,
--- not in our lists)
--- (Enchanting = the character's own table, as the first day's saves have it; another profession = one inside it)
function Rc.Me(skill)
  local id = ask(rawget(_G, "UnitGUID"), "player") or "me"
  local chars = Rc.DB().chars
  local me = chars[id] or { known = {} }
  chars[id] = me
  if not skill or skill == Rc.SKILL then return Rc.Clean(me, Rc.SKILL) end
  me.more = me.more or {}
  me.more[skill] = me.more[skill] or { known = {} }
  return Rc.Clean(me.more[skill], skill)
end
--- A save with another profession's recipes in it is no use: forget it, the page asks for the window again. (Arn's, 22 Dec: "0 / 225" -
--- his 110 leather ones saved as his enchanting ones, see Rc.Learn.) Looked at once a session.
function Rc.Clean(me, skill)
  Rc.cleaned = Rc.cleaned or setmetatable({}, { __mode = "k" })
  if Rc.cleaned[me] then return me end
  Rc.cleaned[me] = true
  for id in pairs(me.known) do
    local s = Rc.ProfOf(id)
    if s and s ~= skill then
      me.known, me.extra, me.have = {}, nil, nil
      break
    end
  end
  me.all, me.slots = nil, nil                                         -- (the first day's counts: Rc.Count now)
  return me
end
--- a look is only good until something changes
function Rc.Stale() Rc.kept, Rc.counted = nil, nil end

---------------------------------------------------------------------------------------------------------------------------------
-- WHAT YOU KNOW
---------------------------------------------------------------------------------------------------------------------------------
-- "Enchant 2H Weapon - Agility" -> weapon (English names; another language: all "other", the count is right all the same)
local SLOT = { { "^Enchant.*Weapon", "weapon" }, { "^Enchant Bracer", "bracer" }, { "^Enchant Cloak", "cloak" }, { "^Enchant Chest", "chest" },
  { "^Enchant Boots", "boots" }, { "^Enchant Gloves", "gloves" }, { "^Enchant Shield", "shield" }, { "^Enchant Off%s?%-?[Hh]and", "offhand" },
  { "^Enchant Necklace", "neck" } }
Rc.SLOTS = { "weapon", "bracer", "cloak", "chest", "boots", "gloves", "shield", "offhand", "neck", "other" }
Rc.P[333].slots = Rc.SLOTS
Rc.P[165].slots = { "head", "shoulder", "back", "chest", "wrist", "hands", "waist", "legs", "feet", "other" }
Rc.SLOT_NAME = { weapon = "Weapon", bracer = "Bracer", cloak = "Cloak", chest = "Chest", boots = "Boots", gloves = "Gloves", shield = "Shield",
  offhand = "Off hand", neck = "Necklace", other = "Wands, oils, the rest" }
Rc.P[333].slotName = Rc.SLOT_NAME
Rc.P[165].slotName = { head = "Head", shoulder = "Shoulders", back = "Cloaks", chest = "Chest", wrist = "Wrists", hands = "Hands", waist = "Waist", legs = "Legs",
  feet = "Feet", other = "Kits, bags, the rest" }
function Rc.SlotOf(name)
  if type(name) == "string" then for _, s in ipairs(SLOT) do if name:find(s[1]) then return s[2] end end end
  return "other"
end
--- which of our professions is open in your own window (nil = none, or somebody else's)
function Rc.Mine()
  local T = C_TradeSkillUI
  if type(T) ~= "table" then return nil end
  if ask(T.IsTradeSkillLinked) or ask(T.IsTradeSkillGuild) or ask(T.IsTradeSkillGuildMember) then return nil end
  local info = ask(T.GetBaseProfessionInfo)
  local id = type(info) == "table" and plain(info.professionID)
  return id and Rc.P[id] and id or nil
end
--- everything we know of, once: Rc.byID[spell] = its line, Rc.prof[spell] = its profession, Rc.gone[spell] = a leftover
function Rc.ByID()
  if not Rc.byID then
    Rc.byID, Rc.prof, Rc.gone = {}, {}, {}
    for _, s in ipairs(Rc.PROFS) do
      for _, r in ipairs(D[Rc.P[s].list]) do Rc.byID[r[1]], Rc.prof[r[1]] = r, s end
      for _, r in ipairs(D.TRAINER[s]) do Rc.prof[r[1]] = s end
      for _, id in ipairs(D.GONE[s]) do Rc.gone[id] = true end
    end
  end
  return Rc.byID
end
function Rc.ProfOf(spell) Rc.ByID() return Rc.prof[spell] end
--- Read the open window: every recipe, learned or not. Once each time it opens (Rc.read).
function Rc.Learn()
  local skill = Rc.Mine()
  if not skill or Rc.read == skill then return false end
  local T = C_TradeSkillUI
  local ids = ask(T.GetAllRecipeIDs)
  if type(ids) ~= "table" or #ids == 0 then return false end          -- (not ready yet: the next list update)
  -- (one window right after the other: for a moment the game names the old profession and hands over the new one's list. Seen live
  -- 22 Dec. Both must agree; if not, once more in a moment)
  Rc.ByID()
  local own = false
  for _, id in ipairs(ids) do if Rc.prof[id] == skill then own = true break end end
  if not own then
    if not Rc.again then
      Rc.again = true
      C_Timer.After(Rc.AGAIN, function() Rc.again = nil if Rc.ev and R:Enabled("recipes") then Rc.Learn() end end)
    end
    return false
  end
  local known, extra, have = {}, {}, 0
  for _, id in ipairs(ids) do
    local info = ask(T.GetRecipeInfo, id)
    if type(info) == "table" then
      local got = plain(info.learned) == true
      if got then have, known[id] = have + 1, true end
      if Rc.prof[id] ~= skill and (got or not Rc.gone[id]) then extra[id] = true end
    end
  end
  if have == 0 then return false end                                  -- (you know something: the client was not ready)
  local mine = Rc.Me(skill)
  mine.known, mine.extra, mine.have = known, extra, have
  Rc.read = skill
  Rc.Stale()
  return true
end
--- { have, all, slots = { [slot] = { have, all } } } - ours, the trainers', and what is new in your window
function Rc.Count(skill)
  skill = skill or Rc.SKILL
  Rc.counted = Rc.counted or {}
  local c = Rc.counted[skill]
  if c then return c end
  local me = Rc.Me(skill)
  c = { have = 0, all = 0, slots = {} }
  local function add(id, slot)
    local k = c.slots[slot] or { 0, 0 }
    c.slots[slot] = k
    c.all, k[2] = c.all + 1, k[2] + 1
    if me.known[id] then c.have, k[1] = c.have + 1, k[1] + 1 end
  end
  for _, r in ipairs(D[Rc.P[skill].list]) do add(r[1], r[6]) end
  for _, r in ipairs(D.TRAINER[skill]) do add(r[1], r[2]) end
  for id in pairs(me.extra or {}) do if Rc.ProfOf(id) ~= skill then add(id, "other") end end
  Rc.counted[skill] = c
  return c
end
--- A recipe learned while the window is shut.
function Rc.Learned(spell)
  spell = tonumber(plain(spell))
  local skill = spell and Rc.ProfOf(spell)
  if not skill then return end
  local me = Rc.Me(skill)
  if me.known[spell] then return end
  me.known[spell] = true
  if me.have then me.have = me.have + 1 end
  Rc.Stale()
  Rc.said = "LEARNED: " .. Rc.Name(spell):upper()
end
function Rc.Knows(spell) return Rc.Me(Rc.ProfOf(spell)).known[spell] == true or ask(rawget(_G, "IsPlayerSpell"), spell) == true end
--- your leatherworking specialisation: the game's word, else what you know that only one of them can (nil = none, or it cannot be told)
function Rc.Spec()
  for id in pairs(Rc.SPECS) do if ask(rawget(_G, "IsPlayerSpell"), id) == true then return id end end
  local known = Rc.Me(165).known
  for _, r in ipairs(D.LEATHERWORKING) do if known[r[1]] and Rc.SPECS[r[8]] then return r[8] end end
  for _, r in ipairs(D.TRAINER[165]) do if known[r[1]] and r[3] then return r[3] end end
end
--- why you can never have this one (nil = you can)
function Rc.Closed(need, spec)
  if not need then return nil end
  if Rc.SPECS[need] then return spec and spec ~= need and ("Only " .. Rc.SPECS[need] .. " leatherworkers. You are " .. Rc.SPECS[spec] .. ".") or nil end
  local side = ask(rawget(_G, "UnitFactionGroup"), "player")
  return type(side) == "string" and side ~= need and ("Only the " .. need .. " can buy it.") or nil
end
--- its name, short ("Boots - Speed")
function Rc.Name(spell)
  local n = ask(C_Spell and C_Spell.GetSpellName, spell)
  if (type(n) ~= "string" or n == "") and NS.Intake and type(spell) == "number" then n = select(2, NS.Intake.All())[-spell] end      -- (the client has not read it yet: our own list)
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
--- (asked once in Rc.KEEP_PRICE s an item: two hundred patterns are two hundred questions to TSM)
local function price(id)
  local F, t = NS.Flipper, now()
  if not (F and F.BuyPrice) or id == 0 then return nil end
  if not Rc.prices or t - Rc.pricesAt >= Rc.KEEP_PRICE then Rc.prices, Rc.pricesAt = {}, t end
  if Rc.prices[id] == nil then Rc.prices[id] = F.BuyPrice(id) or false end
  return Rc.prices[id] or nil
end

---------------------------------------------------------------------------------------------------------------------------------
-- THE LIST: every recipe you miss, most wanted first
---------------------------------------------------------------------------------------------------------------------------------
--- how wanted (our own order + what you heard asked), and how many asked
function Rc.Want(spell)
  local a = Rc.DB().asks[spell] or 0
  return (D.WANT[spell] or 0) + math.min(Rc.ASK_MOST, a), a
end
--- { { spell, item, how, favor, need, slot, where, name, gold, want, asks, ready, spec } } - ready = you can get it this minute;
--- how "closed" = never on this character (another specialisation, the other side)
function Rc.Missing(skill)
  skill = skill or Rc.SKILL
  local t = now()
  Rc.kept = Rc.kept or {}
  local kept = Rc.kept[skill]
  if kept and t - kept.at < Rc.KEEP then return kept.list end
  local out, db, st, fav = {}, Rc.DB(), Rc.Standing(), Rc.Favor() or 0
  local purse = tonumber((ask(rawget(_G, "GetMoney")))) or 0
  local spec, known = skill == 165 and Rc.Spec() or nil, Rc.Me(skill).known
  for _, r in ipairs(D[Rc.P[skill].list]) do
    if not (known[r[1]] or ask(rawget(_G, "IsPlayerSpell"), r[1]) == true) then
      local x = { spell = r[1], item = r[2], how = r[3], favor = r[3] == "favor" and (db.cost[r[2]] or r[4]) or nil, need = r[5], slot = r[6],
        where = r[7], name = Rc.Name(r[1]), spec = Rc.SPECS[r[8]] }
      x.want, x.asks = Rc.Want(r[1])
      local closed = x.how ~= "later" and Rc.Closed(r[8], spec)
      if closed then x.how, x.where, x.want = "closed", closed, 0 end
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
  Rc.kept[skill] = { at = t, list = out }
  return out
end
--- what a trainer still has for you: { { spell, slot, name, closed } } + what your window lists and our list does not: { spell, name, new }
function Rc.Untaught(skill)
  skill = skill or Rc.SKILL
  local me, out, spec = Rc.Me(skill), {}, skill == 165 and Rc.Spec() or nil
  for _, r in ipairs(D.TRAINER[skill]) do
    if not me.known[r[1]] then out[#out + 1] = { spell = r[1], slot = r[2], name = Rc.Name(r[1]), closed = Rc.Closed(r[3], spec) } end
  end
  for id in pairs(me.extra or {}) do
    if not me.known[id] and Rc.ProfOf(id) ~= skill then out[#out + 1] = { spell = id, slot = "other", name = Rc.Name(id), new = true } end
  end
  table.sort(out, function(a, b) return a.spell < b.spell end)
  return out
end
--- THE ONE TO GET NEXT: the most wanted you can work towards - favor always can, the auction house when your gold covers it. Of two
--- as wanted, the one you can have this minute. None of those left: the most wanted that is in the game at all.
function Rc.Next(skill)
  local best, any
  for _, x in ipairs(Rc.Missing(skill)) do
    if x.how ~= "later" and x.how ~= "closed" then
      any = any or x
      if x.how == "favor" or (x.how == "ah" and x.ready) then
        if not best or (x.want == best.want and x.ready and not best.ready) then best = x end
      end
    end
  end
  return best or any
end
--- the cheap ones at the auction house now: list (cheapest first), what all of them cost
function Rc.Cheap(skill)
  local out, sum = {}, 0
  for _, x in ipairs(Rc.Missing(skill)) do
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
  local me, best = tonumber((ask(rawget(_G, "UnitLevel"), "player"))) or 60, nil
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
local BUYS = { "%f[%w]lf%f[%W]", "looking for", "%f[%w]wtb%f[%W]", "%f[%w]need", "anyone", "able to .-%?", "any ench", "who can", "can you", "do you have", "%f[%w]iso%f[%W]" }
local SELLS = { "%f[%w]lfw%f[%W]", "%f[%w]wts%f[%W]", "tips? welcome", "tips? appreciated", "your mats", "ur mats", "|htrade:", "selling", "i can ench", "free ench",
  "lf work", "looking for work" }
-- WHO OFFERS ONE, SAID WITH A BUYER'S WORDS (27 Dec 2026, Arn whispered one "Yes, I can": "SO EMBARRASSING"): "Need a glove enchant? Giving out [..] Tips always welcomed". In a channel only: whispered to you it is a question.
local OFFERS = { "giving", "tips? always", "tips? only", "tips? ok", "tips? accepted", "tips? are", "tips? not", "tips? optional", "tip what", "free .-ench", "ench%a* free", "for free", "offering", "services", "%f[%w]can ench",
  "%f[%w]doing", "come get", "come see", "enchants? available", "all enchants", "any%w* needs?%f[%W]", "any%w* wants?%f[%W]", "who needs?%f[%W]", "who wants?%f[%W]", "need any", "want any", "^[^%w|]*need[^%?]*%?", "^[^%w|]*want[^%?]*%?", "^[^%w|]*looking for[^%?]*%?" }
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
function Rc.Offers(low) return has(low, SELLS) or has(low, OFFERS) end
function Rc.Sells(low) return has(low, SELLS) end
-- A LINK SAYS EXACTLY WHAT IT IS (27 Dec 2026: "WTB[Fiery War Axe]80g" was read as somebody who wants Fiery Weapon). So the words inside a link are never read as words of the line. What is left of it:
-- an enchant's or a recipe's = its number; your trade link = that one stands there; a thing = \1 the slot it is worn in \1 (the game's own answer, and only to know what an enchant would go on).
local WORN = { INVTYPE_2HWEAPON = "2h weapon", INVTYPE_WEAPON = "1h weapon", INVTYPE_WEAPONMAINHAND = "1h weapon", INVTYPE_WEAPONOFFHAND = "1h weapon", INVTYPE_SHIELD = "shield", INVTYPE_HOLDABLE = "offhand",
  INVTYPE_NECK = "neck", INVTYPE_CHEST = "chest", INVTYPE_ROBE = "chest", INVTYPE_FEET = "boots", INVTYPE_WRIST = "bracer", INVTYPE_HAND = "gloves", INVTYPE_CLOAK = "cloak" }
--- the line in small letters, its links turned into what they are, no colours
function Rc.Bare(text)
  local low = text:lower():gsub("|cn[^|]-:", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
  return (low:gsub("|h(%a+):?([^|]*)|h.-|h", function(kind, data)
    local id = tonumber(data:match("^%d+"))
    if id and (kind == "enchant" or kind == "spell") then return " |henchant:" .. id .. "| " end
    if kind == "trade" then return " |htrade:| " end
    local _, _, _, loc = ask(id and kind == "item" and (C_Item and C_Item.GetItemInfoInstant or rawget(_G, "GetItemInfoInstant")), id)
    return " \1" .. (WORN[loc] or "") .. "\1 "
  end))
end
--- which recipe this line asks for (nil = none of ours, or it sells); skill = only that profession's
function Rc.Reads(text, whisper, skill)
  local low = Rc.Bare(text)
  if has(low, SELLS) or not whisper and (has(low, OFFERS) or not has(low, BUYS)) then return nil end
  local id = tonumber(low:match("|henchant:(%d+)"))
  if id then return Rc.ByID()[id] and (not skill or Rc.prof[id] == skill) and id or nil end
  for _, w in ipairs(D.WORDS) do
    local all = not skill or Rc.ProfOf(w[1]) == skill
    for i = 2, all and #w or 0 do if not group(low, w[i]) then all = false break end end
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
  Rc.Stale()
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
  for _, s in ipairs(Rc.PROFS) do
    for _, r in ipairs(D[Rc.P[s].list]) do if r[3] == "favor" then ours[r[2]] = r[4] end end
  end
  for i = 1, math.min(200, tonumber((ask(rawget(_G, "GetMerchantNumItems")))) or 0) do
    local link = ask(rawget(_G, "GetMerchantItemLink"), i)
    local id = type(link) == "string" and tonumber(link:match("item:(%d+)"))
    if id and ours[id] then
      local _, n = ask(rawget(_G, "GetMerchantItemCostItem"), i, 1)
      n = tonumber(n)
      if n and n > 0 then
        local new = n ~= ours[id] and n or nil
        if db.cost[id] ~= new then db.cost[id] = new Rc.Stale() end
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
  if NS.Crates then NS.Crates.Listen(on) end                -- (Crates.lua: the sealed crates hand themselves in)
  Rc.Town(on and ask(rawget(_G, "IsResting")))
end

R:Register({
  name = "recipes",
  short = "rcp",
  desc = "every enchanting and leatherworking recipe you miss: the best one to get next, what it takes, and what people ask you for",
  usage = "/bist rcp",
  defaults = {},
  defaultOff = true,
  options = {
    { kind = "toggle", label = "hands in sealed crates", help = "Talk to the trade hub's taker once: every sealed crate you carry is handed in, one after the other. Hold Shift to do it by hand.",
      get = function(db) return db.noHand ~= true end, set = function(db, on) db.noHand = not on and true or nil end },
  },
  OnLogin = function() Rc.Listen(true) end,
  OnEnable = function() Rc.Listen(true) end,
  OnDisable = function() Rc.Listen(false) end,
  OnSlash = function()
    for _, s in ipairs(Rc.PROFS) do
      local c, x = Rc.Count(s), Rc.Next(s)
      if Rc.Me(s).have then NS.Print("%s: %d of %d known, next: %s", Rc.P[s].name, c.have, c.all, x and x.name or "none")
      else NS.Print("%s: open its window once, so it can read what you know", Rc.P[s].name) end
    end
  end,
})
