-- BiSTools / Tools / Flipper.lua - the `flip` tool (NS.Flipper, 21 Dec 2026): AUCTION HOUSE FLIPS FOR AN ENCHANTER + LEATHERWORKER.
--
-- Arn, 21 Dec: "i want to craft nightscape cloaks, so i click a square type the name it auto fills ... behind the back it says the
-- materials and how much they cost based on auction house data, once i have the item i click a button and it starts to disenchant",
-- then "makes them into enchanted thorium bars", "make 10 of these" from either end, "up top it tells me if its in the black or in
-- the red", what each material costs and how many to buy, a "Claude it" button for the picks, and (late) TSM's percent: under 100 =
-- selling for less than it normally does, so buy materials under 100 and make things that sell over 100.
-- His pick A of https://claude.ai/artifact/9LuBF6pr1fq3XTsfdWQPGH: one page, the verdict on top, four steps with a button each.
--
-- STEP 1 (this file, so far): the probe. /bist flip probe asks the game what only the game can answer, before anything is built
-- on a guess (playbook 6b, question 3): which realm and side, do you know the recipes, does TSM answer, what its percent is.
-- LEAN: nothing runs by itself - no event, no ticker. Everything here is asked when you type the command.
local _, NS = ...
local R = NS.Registry
local F = {}
NS.Flipper = F

-- the first chain (spell = the recipe you learn, item = what it makes; ids from the Forever recipe lists, CONFIRMED in data, the
-- game says if you know them)
F.RECIPES = {
  { spell = 10550, item = 8195, name = "Nightscape Cloak" },
  { spell = 10548, item = 8193, name = "Nightscape Pants" },
  { spell = 17180, item = 12655, name = "Enchanted Thorium Bar" },
  { spell = 1254966, item = 252487, name = "Mystic Rugged Armor Kit" },
  { spell = 1306532, item = 279258, name = "Wild Leather Armor Kit" },
}
F.MATS = {
  { item = 4304, name = "Thick Leather" }, { item = 4291, name = "Silken Thread" }, { item = 12359, name = "Thorium Bar" },
  { item = 11176, name = "Dream Dust" },
}
F.DISENCHANT = 13262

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

--- copper -> "1g 02s" (nil = "-")
function F.Money(c)
  if type(c) ~= "number" then return "-" end
  local neg = c < 0
  c = math.floor(math.abs(c) + 0.5)
  local g, s, k = math.floor(c / 10000), math.floor(c / 100) % 100, c % 100
  local t = g > 0 and (g .. "g " .. string.format("%02d", s) .. "s") or s > 0 and (s .. "s " .. string.format("%02d", k) .. "c") or (k .. "c")
  return (neg and "-" or "") .. t
end

--- TSM's price for an item: source = "DBMarket", "DBMinBuyout", "DBRegionMarketAvg", "Destroy"... nil when TSM is not there or
--- has nothing.
function F.TSM(source, item)
  local api = rawget(_G, "TSM_API")
  if not (type(api) == "table" and type(api.GetCustomPriceValue) == "function") then return nil end
  local v = ask(api.GetCustomPriceValue, source, "i:" .. item)
  return type(v) == "number" and v or nil
end
function F.HasTSM() return type(rawget(_G, "TSM_API")) == "table" end

--- TSM's percent (Arn: "when it's less than 100, that means the items are selling for less than the average"): the cheapest one up
--- now against its usual price. nil when either is missing.
function F.Percent(item)
  local now, usual = F.TSM("DBMinBuyout", item), F.TSM("DBMarket", item)
  if not (now and usual and usual > 0) then return nil end
  return math.floor(now / usual * 100 + 0.5)
end

--- Do you know this recipe? The recipe is a spell you learned (asked with the profession window shut).
function F.Knows(spell)
  local a = ask(rawget(_G, "IsPlayerSpell"), spell)
  if a ~= nil then return a and true or false end
  a = ask(rawget(_G, "IsSpellKnown"), spell)
  if a ~= nil then return a and true or false end
  return nil
end

--- How many you carry: TSM's count when it is there (bags), else the game's own.
function F.Have(item)
  local api = rawget(_G, "TSM_API")
  local n = api and ask(api.GetBagQuantity, "i:" .. item)
  if type(n) == "number" then return n end
  n = ask(rawget(_G, "GetItemCount"), item)
  return type(n) == "number" and n or 0
end

--- The probe's lines (kept as a list so the suite can read them).
function F.Probe()
  local out = {}
  local function say(fmt, ...) out[#out + 1] = fmt:format(...) end
  local realm = ask(rawget(_G, "GetRealmName")) or "?"
  local side = ask(rawget(_G, "UnitFactionGroup"), "player") or "?"
  say("realm %s, %s (TSM's realm prices are for PvP-Horde)", tostring(realm), tostring(side))
  say("disenchant known: %s", tostring(F.Knows(F.DISENCHANT)))
  for _, r in ipairs(F.RECIPES) do
    say("recipe %s: %s", r.name, F.Knows(r.spell) == true and "YOU KNOW IT" or F.Knows(r.spell) == false and "not known" or "the game will not say")
  end
  if not F.HasTSM() then
    say("TSM: not loaded - prices come from TSM, so turn it on")
  else
    for _, list in ipairs({ F.MATS, F.RECIPES }) do
      for _, m in ipairs(list) do
        local pct = F.Percent(m.item)
        local spd = F.TSM("DBRegionSoldPerDay", m.item)
        say("%s: usual %s, cheapest now %s%s, sells/day %s, you carry %d", m.name, F.Money(F.TSM("DBMarket", m.item)),
          F.Money(F.TSM("DBMinBuyout", m.item)), pct and (" (" .. pct .. "%)") or "", spd and string.format("%.2f", spd) or "-", F.Have(m.item))
      end
    end
    say("Nightscape Cloak disenchants into (TSM, on average): %s", F.Money(F.TSM("Destroy", 8195)))
  end
  local tsui = rawget(_G, "C_TradeSkillUI")
  local schem = tsui and ask(tsui.GetRecipeSchematic, 10550, false)
  say("recipe parts with the profession window shut: %s", type(schem) == "table" and ("yes, " .. #(schem.reagentSlotSchematics or {}) .. " parts") or "no")
  say("auction house window: %s", rawget(_G, "AuctionHouseFrame") and "the new one" or rawget(_G, "AuctionFrame") and "the old one" or "not loaded yet (open the AH and probe again)")
  local pim = rawget(_G, "C_PlayerInteractionManager")
  say("talk-to-target call: %s", pim and type(pim.InteractUnit) == "function" and "there (needs your click)" or "missing")
  return out
end

R:Register({
  name = "flip",
  desc = "auction house flips for your professions: what to buy, make and sell, and whether it is in the black",
  usage = "/bist flip probe",
  defaults = {},
  defaultOff = true,
  slashWhenOff = true,                                  -- (the probe works before the app is turned on)
  OnSlash = function(_, db, args)
    args = tostring(args or ""):lower()
    if args == "probe" or args == "" then
      NS.Print("flip probe:")
      for _, line in ipairs(F.Probe()) do NS.Print("  %s", line) end
      return
    end
    NS.Print("flip: /bist flip probe")
  end,
})
