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

--------------------------------------------------------------------
-- THE PLAN (step 2, Arn's pick A): pick an item and a count, the app works the chain out
--------------------------------------------------------------------
-- What you can make (Arn's professions first: leatherworking + enchanting). parts = { item, how many } per one made, from the
-- Forever recipe lists (CONFIRMED live 21 Dec: the game answers 2 parts for the cloak with the window shut). ilvl = a green you
-- may disenchant; its item level picks the row of F.YIELD.
F.MAKE = {
  [8195] = { spell = 10550, prof = "Leatherworking", parts = { { 4304, 12 }, { 4291, 4 } }, ilvl = 46 },     -- Nightscape Cloak
  [8193] = { spell = 10548, prof = "Leatherworking", parts = { { 4304, 14 }, { 4291, 4 } }, ilvl = 46 },     -- Nightscape Pants
  [12655] = { spell = 17180, prof = "Enchanting", parts = { { 12359, 1 }, { 11176, 3 } } },                 -- Enchanted Thorium Bar
}
-- What a GREEN ARMOR piece disenchants into, on average, by item level (Forever's own table as TSM ships it: community averages,
-- UNVERIFIED as exact - the haul the processing app logs will tell). { lo, hi, { item, how many on average }, ... }
F.YIELD = {
  { 36, 40, { 11137, 1.1 }, { 11135, 0.3 }, { 11139, 0.05 } },
  { 41, 45, { 11137, 2.55 }, { 11174, 0.3 }, { 11177, 0.05 } },
  { 46, 50, { 11176, 1.1 }, { 11175, 0.3 }, { 11178, 0.05 } },
  { 51, 55, { 11176, 2.55 }, { 16202, 0.3 }, { 14343, 0.05 } },
  { 56, 60, { 16204, 1.1 }, { 16203, 0.3 }, { 14344, 0.05 } },
}
F.NAMES = { [8195] = "Nightscape Cloak", [8193] = "Nightscape Pants", [12655] = "Enchanted Thorium Bar", [4304] = "Thick Leather",
  [4291] = "Silken Thread", [12359] = "Thorium Bar", [11176] = "Dream Dust", [11175] = "Greater Nether Essence", [11178] = "Large Radiant Shard",
  [11137] = "Vision Dust", [11135] = "Greater Mystic Essence", [11139] = "Large Glowing Shard", [11174] = "Lesser Nether Essence",
  [11177] = "Small Radiant Shard", [16202] = "Lesser Eternal Essence", [14343] = "Small Brilliant Shard", [16204] = "Illusion Dust",
  [16203] = "Greater Eternal Essence", [14344] = "Large Brilliant Shard",
  [18329] = "Arcanum of Rapidity", [18330] = "Arcanum of Focus", [18331] = "Arcanum of Protection", [18332] = "Libram of Rapidity",
  [18333] = "Libram of Focus", [18334] = "Libram of Protection", [18335] = "Pristine Black Diamond", [12938] = "Blood of Heroes",
  [12753] = "Skin of Shadow", [12735] = "Frayed Abomination Stitching" }
F.CUT = 0.95                                          -- the auction house keeps 5% of a sale (the deposit is not counted)
F.GOAL, F.COUNT, F.MOST = 12655, 10, 200              -- what a new page plans, and the most it will plan at once

function F.Name(id)
  local n = ask(C_Item and C_Item.GetItemNameByID, id)
  if type(n) == "string" and n ~= "" then return n end
  return F.NAMES[id] or ("item " .. tostring(id))
end
--- JOURNALATOR (Arn, 24 Dec 2026: "if people dont have the other auctionhouse addons they probably use one of these"): your own
--- auctions, by its public door, by name and for each one. MIT; read live, nothing copied. It needs Auctionator beside it.
local function journal(fn, id)
  local j = rawget(_G, "Journalator")
  local api = type(j) == "table" and type(j.API) == "table" and j.API.v1
  if type(api) ~= "table" then return nil end
  local n = ask(api[fn], "BiSTools", F.Name(id))
  return type(n) == "number" and n or nil
end
function F.HasJournal() return journal("GetRealmSuccessCountByItemName", 14344) ~= nil end
--- What you paid for one: TSM's average of what you still own, else Journalator's of all you bought.
function F.Paid(id) return F.TSM("SmartAvgBuy", id) or journal("GetRealmMeanBoughtByItemName", id) end
--- Your own sales of it: { sold, back (came back unsold), last } or nil (never tried, or nobody keeps count).
function F.Sales(id)
  local sold, back = journal("GetRealmSuccessCountByItemName", id) or 0, journal("GetRealmFailureCountByItemName", id) or 0
  if sold + back <= 0 then return nil end
  return { sold = sold, back = back, last = journal("GetRealmLastSoldByItemName", id) }
end
--- AUCTIONATOR (Arn, 24 Dec 2026: "yes to auctionator prices"), only for somebody without TSM: the last price it saw at the auction
--- house, by the one function it documents for other addons. ITS CODE IS NEVER READ (its AGENTS.md asks AI not to).
local function scanner()
  local a = rawget(_G, "Auctionator")
  local api = type(a) == "table" and type(a.API) == "table" and a.API.v1
  return type(api) == "table" and type(api.GetAuctionPriceByItemID) == "function" and api.GetAuctionPriceByItemID or nil
end
function F.HasScan() return scanner() ~= nil end
function F.HasPrices() return F.HasTSM() or F.HasScan() end
function F.Seen(id)
  if F.HasTSM() then return nil end
  local n = ask(scanner(), "BiSTools", id)
  return type(n) == "number" and n > 0 and n or nil
end
--- The price of one, in words.
function F.PriceWords(id)
  if not F.HasTSM() then return "last seen at " .. F.Money(F.Seen(id)) end
  return "cheapest now " .. F.Money(F.TSM("DBMinBuyout", id)) .. ", usual " .. F.Money(F.TSM("DBMarket", id))
end
--- What one costs to buy now (the cheapest up, else its usual price), and what one sells for (its usual price). nil = nobody knows.
function F.BuyPrice(id) return F.TSM("DBMinBuyout", id) or F.TSM("DBMarket", id) or F.Seen(id) end
function F.SellPrice(id) return F.TSM("DBMarket", id) or F.Seen(id) end
--- What a made item disenchants into: { { item, avg }, ... } or nil (not a green we know).
function F.Yield(id)
  local m = F.MAKE[id]
  if not (m and m.ilvl) then return nil end
  for _, y in ipairs(F.YIELD) do
    if m.ilvl >= y[1] and m.ilvl <= y[2] then
      local out = {}
      for i = 3, #y do out[#out + 1] = { y[i][1], y[i][2] } end
      return out
    end
  end
  return nil
end
local function avgOf(yield, id) for _, y in ipairs(yield or {}) do if y[1] == id then return y[2] end end return 0 end
--- The parts of one made item, bought now. nil = a price is missing.
function F.CraftCost(id)
  local m, cost = F.MAKE[id], 0
  if not m then return nil end
  for _, p in ipairs(m.parts) do
    local c = F.BuyPrice(p[1])
    if not c then return nil end
    cost = cost + c * p[2]
  end
  return cost
end
--- What the rest of a disenchant sells for (all but `mat`), after the cut.
function F.SideValue(id, mat)
  local v = 0
  for _, y in ipairs(F.Yield(id) or {}) do
    if y[1] ~= mat then v = v + (F.SellPrice(y[1]) or 0) * y[2] * F.CUT end
  end
  return v
end
--- The cheapest way to get one `mat` (Arn, 21 Dec: "it should be able to see something that I can craft as a leather worker. There
--- might've been another item that could've been cheaper"): buy it, or make something you know and disenchant it. Every way, best first.
function F.Sources(mat)
  local out = {}
  local buy = F.BuyPrice(mat)
  if buy then out[#out + 1] = { how = "buy", per = buy } end
  for id, m in pairs(F.MAKE) do
    local avg = avgOf(F.Yield(id), mat)
    local cost = avg > 0 and F.Knows(m.spell) ~= false and F.CraftCost(id)
    if cost then out[#out + 1] = { how = "craft", item = id, avg = avg, per = (cost - F.SideValue(id, mat)) / avg } end
  end
  table.sort(out, function(a, b) if a.per ~= b.per then return a.per < b.per end return (a.item or 0) < (b.item or 0) end)
  return out
end

--- THE PLAN for `n` of `goal` (Arn: "i click the last item and i tell it i want to craft 10 of these, or i click the nightscape that
--- i want to flip and i tell it i want to make 10"). A green you make = FORWARD: make n, disenchant, and what its dust makes. An end
--- item = BACKWARD: its parts, a disenchanted one by the cheapest way. Answers
--- { goal, n, x = the green made + nx, e = the end item + ne, buy = { { id, need, have, get, price, pct } }, spend, cost,
---   yield = { { id, avg total } }, stops = { { key, words, money } }, best, verdict, missing = true when a price is missing }
function F.Plan(goal, n)
  n = math.max(1, math.min(F.MOST, math.floor(tonumber(n) or 1)))
  local plan = { goal = goal, n = n, buy = {}, stops = {}, yield = {} }
  local need = {}
  local function want(id, q) need[id] = (need[id] or 0) + q end
  local g = F.MAKE[goal]
  if not g then plan.missing = true return plan end
  local x, nx, e, ne, dust, q
  if F.Yield(goal) then
    x, nx = goal, n
    local main = F.Yield(goal)[1]                         -- (the dust: the first and biggest thing it gives)
    for id, m in pairs(F.MAKE) do
      for _, p in ipairs(m.parts) do if p[1] == main[1] and not F.Yield(id) then e, dust, q = id, main[1], p[2] end end
    end
    if e then ne = math.floor(main[2] * nx / q) end
  else
    e, ne = goal, n
    for _, p in ipairs(g.parts) do
      local src = F.Sources(p[1])[1]
      if src and src.how == "craft" and not x then
        local short = math.max(0, p[2] * ne - F.Have(p[1]))
        x, nx, dust, q = src.item, math.ceil(short / src.avg), p[1], p[2]
      end
    end
  end
  if x then for _, p in ipairs(F.MAKE[x].parts) do want(p[1], p[2] * nx) end end
  if e and ne and ne > 0 then
    for _, p in ipairs(F.MAKE[e].parts) do if p[1] ~= dust then want(p[1], p[2] * ne) end end
    if dust and not x then want(dust, q * ne) end
    if dust and x then                                    -- (what the disenchants may not cover is bought)
      local made = avgOf(F.Yield(x), dust) * nx + (goal == e and F.Have(dust) or 0)
      if goal == e and made < q * ne then want(dust, q * ne - made) end
    end
  end
  local spend, cost = 0, 0
  local ids = {}
  for id in pairs(need) do ids[#ids + 1] = id end
  table.sort(ids)
  for _, id in ipairs(ids) do
    local have, price = F.Have(id), F.BuyPrice(id)
    local get = math.max(0, math.ceil(need[id] - have))
    if not price then plan.missing = true end
    plan.buy[#plan.buy + 1] = { id = id, need = math.ceil(need[id]), have = have, get = get, price = price, pct = F.Percent(id) }
    spend = spend + get * (price or 0)
    cost = cost + math.ceil(need[id]) * (price or 0)              -- (what you carry is worth its price too)
  end
  plan.x, plan.nx, plan.e, plan.ne, plan.dust = x, nx, e, ne, dust
  plan.spend, plan.cost = spend, cost
  -- WHERE TO STOP: each place the chain can sell, what it makes against everything bought
  -- (25 Dec 2026: a price nobody knows counted as 0, so one unknown price made a stop look like pure loss or pure gain: `money` = nil then, and
  -- the rest of a disenchant nobody has a price for counts as nothing, so a stop never promises more than it gives)
  local xCost, partsKnown, allKnown = 0, true, not plan.missing
  if x then for _, p in ipairs(F.MAKE[x].parts) do local c = F.BuyPrice(p[1]) partsKnown = partsKnown and c ~= nil xCost = xCost + p[2] * nx * (c or 0) end end
  local function stop(key, words, known, m) plan.stops[#plan.stops + 1] = { key = key, words = words, money = known and m or nil } if not known then plan.missing = true end end
  if x and nx > 0 then
    stop("x", "Sell the " .. F.Name(x), partsKnown and F.SellPrice(x), nx * (F.SellPrice(x) or 0) * F.CUT - xCost)
    local all = 0
    for _, y in ipairs(F.Yield(x)) do
      plan.yield[#plan.yield + 1] = { y[1], y[2] * nx }
      all = all + y[2] * nx * (F.SellPrice(y[1]) or 0) * F.CUT
    end
    local main = dust or F.Yield(x)[1][1]
    stop("de", "Disenchant, sell the " .. F.Name(main), partsKnown and F.SellPrice(main), all - xCost)
  end
  if e and ne and ne > 0 then
    local sale = ne * (F.SellPrice(e) or 0) * F.CUT
    for _, y in ipairs(plan.yield) do                     -- (the rest of the disenchant is sold: the essences, a shard, spare dust)
      local left = y[2] - (y[1] == dust and q * ne or 0)
      if left > 0 then sale = sale + left * (F.SellPrice(y[1]) or 0) * F.CUT end
    end
    stop("e", "Make the " .. F.Name(e), allKnown and F.SellPrice(e), sale - cost)
  end
  for _, s in ipairs(plan.stops) do if s.money and (not plan.best or s.money > plan.best.money) then plan.best = s end end
  -- the verdict: an end item you asked for is judged as made; a green you flip, at its best stop
  local judged = plan.best
  if goal == e then for _, s in ipairs(plan.stops) do if s.key == "e" then judged = s end end end
  plan.verdict = judged and judged.money or nil
  plan.judged = judged
  return plan
end

--------------------------------------------------------------------
-- TURN-INS (Arn, 23 Dec 2026: "i am doing libram of rapidity turn in getting the blood and buying the other stuff off the ah need
-- to flipper calculate that"). Their own list, NOT in F.MAKE: Gold walks that one to say what your loot makes.
--------------------------------------------------------------------
-- What each wants: the quest's own words off Forever's quest cache (CONFIRMED 23 Dec). The Arcanum, and what is `farm`ed, BIND
-- (item data): neither has an auction price, so what you get for one is typed in. The Libram is unique: one on you at a time.
F.TURNIN = {
  [18329] = { quest = 7483, farm = 12938, parts = { { 18332, 1 }, { 18335, 1 }, { 14344, 2 }, { 12938, 2 } } },     -- Rapidity
  [18330] = { quest = 7484, farm = 12753, parts = { { 18333, 1 }, { 18335, 1 }, { 14344, 4 }, { 12753, 2 } } },     -- Focus
  [18331] = { quest = 7485, farm = 12735, parts = { { 18334, 1 }, { 18335, 1 }, { 14344, 2 }, { 12735, 1 } } },     -- Protection
}
F.TURN_WHO, F.TURN_WHERE = "Lorekeeper Lydros", "Dire Maul"
F.GET_MOST = 1000 * 10000                             -- the most you may say you get for one
function F.Known(id) return F.MAKE[id] or F.TURNIN[id] end
--- How many you own: bags, bank and mail (a won auction waits in the mail).
function F.Stock(id)
  local n, api = F.Have(id), rawget(_G, "TSM_API")
  for _, fn in ipairs(type(api) == "table" and { "GetBankQuantity", "GetMailQuantity" } or {}) do
    local q = ask(api[fn], "i:" .. id)
    if type(q) == "number" then n = n + q end
  end
  return n
end
--- What `n` turn-ins cost: what you own at what you PAID (TSM's accounting or Journalator's, else today's price), the rest at the cheapest up, what
--- you farm at nothing. `get` = what you are paid for one (nil = not said: no verdict). Answers { goal, n, turn, buy = { { id, need,
--- have, get, price, pct, paid, farm } }, spend, cost, each, get, verdict, perFarm, missing }.
function F.TurnPlan(goal, n, get)
  n = math.max(1, math.min(F.MOST, math.floor(tonumber(n) or 1)))
  local t = F.TURNIN[goal]
  local plan = { goal = goal, n = n, turn = t, buy = {}, spend = 0, cost = 0 }
  local farmed = 0
  for _, p in ipairs(t.parts) do
    local id, need = p[1], p[2] * n
    local have = F.Stock(id)
    local b = { id = id, need = need, have = have, get = math.max(0, need - have), farm = id == t.farm }
    if b.farm then farmed = need else
      b.price, b.pct = F.BuyPrice(id), F.Percent(id)
      b.paid = have > 0 and F.Paid(id) or nil
      local own = b.paid or b.price
      if (b.get > 0 and not b.price) or (have > 0 and not own) then plan.missing = true end
      plan.spend = plan.spend + b.get * (b.price or 0)
      plan.cost = plan.cost + b.get * (b.price or 0) + (need - b.get) * (own or 0)
    end
    plan.buy[#plan.buy + 1] = b
  end
  plan.each = plan.cost / n
  if get and get > 0 then
    plan.get = get
    if not plan.missing then
      plan.verdict = get * n - plan.cost                  -- (paid by hand: the auction house takes nothing)
      plan.perFarm = plan.verdict / farmed
    end
  end
  return plan
end

--- WHAT ONE IS WORTH, for whoever wants to sell it (BiS Shell's agent, 25 Dec 2026; API `Worth`): { cost = what it cost you, why = "made" / "turned in" /
--- "paid", market = its usual price, low = the cheapest up, got = what you said you get for one, sold, back, last = your own auctions }. Only what somebody
--- knows; nil = nobody knows anything.
function F.Worth(id)
  local out = {}
  if F.TURNIN[id] then
    local p = F.TurnPlan(id, 1)
    if not p.missing then out.cost, out.why = p.each, "turned in" end
  elseif F.MAKE[id] then out.cost = F.CraftCost(id) out.why = out.cost and "made" end
  if not out.cost then out.cost = F.Paid(id) out.why = out.cost and "paid" end
  out.market, out.low, out.day = F.SellPrice(id), F.TSM("DBMinBuyout", id), F.TSM("DBRegionSoldPerDay", id)
  local info = C_Item and C_Item.GetItemInfo or rawget(_G, "GetItemInfo")
  local ok, sell = pcall(function() return plain((select(11, info(id)))) end)
  out.vendor = ok and type(sell) == "number" and sell > 0 and sell or nil
  local db = NS.DB() and R:DBFor(R:Get("flip"))
  out.got = db and type(db.get) == "table" and tonumber(db.get[id]) or nil
  local s = F.Sales(id)
  if s then out.sold, out.back, out.last = s.sold, s.back, s.last end
  if next(out) == nil then return nil end
  return out
end
--- Sold by hand for that much: what a turn-in brings is what the app counts with from now on.
function F.SoldFor(id, copper)
  local db = NS.DB() and R:DBFor(R:Get("flip"))
  if not (db and F.TURNIN[id] and type(copper) == "number" and copper > 0) then return false end
  if type(db.get) ~= "table" then db.get = {} end
  db.get[id] = math.min(F.GET_MOST, math.floor(copper))
  return true
end

--- Where the next one to disenchant sits: bag, slot (nil = none in your bags).
function F.NextIn(id)
  local K = C_Container or {}
  for bag = 0, 4 do
    for slot = 1, tonumber((ask(K.GetContainerNumSlots, bag))) or 0 do
      if ask(K.GetContainerItemID, bag, slot) == id then return bag, slot end
    end
  end
  return nil
end
--- Make `n` (from a click: the game wants a press for it). The profession's own window must be open.
function F.Craft(id, n)
  local m = F.MAKE[id]
  local pf = rawget(_G, "ProfessionsFrame") or rawget(_G, "TradeSkillFrame")
  if not (m and pf and pf.IsShown and pf:IsShown()) then return false, "OPEN " .. (m and m.prof or "THE PROFESSION"):upper() .. " FIRST" end
  local ts = rawget(_G, "C_TradeSkillUI")
  local fine = ts and type(ts.CraftRecipe) == "function" and pcall(ts.CraftRecipe, m.spell, n)
  if not fine then return false, "THE GAME SAID NO" end
  return true, "MAKING " .. n
end
--- Look one up at the auction house: TSM's search takes a shift-clicked link (its shopping tab open); the default window takes the name.
--- (The helper is shared: Tools/AHSearch.lua, NS.AH.)
function F.FindAtAH(id) return NS.AH.Find(id, F.Name(id)) end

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
