-- dev/apps/recipes.lua - the recipes app (22 Dec 2026, Arn's pick "A, C behind the recipe tap"): what you know read from your own
-- Enchanting window (never a linked one, never a window that is not ready), a recipe learned later, the one to get next (wanted, then
-- what you can reach, then what you can have now), favor / standing / crates / writs worked out, the auction house ones, what people
-- ask for in a town (links exact, typed words, sellers never, one person once), a price that moved at the vendor, the squares behind
-- the RECIPES box, a press on a square, one slot, FIND, every answer hidden, and the cost.
return function(H)
  local ok, NS, R, fireAll = H.ok, H.NS, H.R, H.fireAll
  local Rc, D = NS.Recipes, NS.RecipesData
  local p = H.Page("recipes").page
  local E = _G
  local names = { "C_TradeSkillUI", "C_Spell", "C_Item", "C_CurrencyInfo", "C_Reputation", "GetTime", "GetMoney", "UnitGUID", "UnitLevel", "IsPlayerSpell", "TSM_API",
    "IsResting", "GetMerchantNumItems", "GetMerchantItemLink", "GetMerchantItemCostItem", "issecretvalue", "UnitFactionGroup" }
  local keep, db = {}, Rc.DB()
  for _, n in ipairs(names) do keep[n] = rawget(E, n) end
  local was = { chars = db.chars, asks = db.asks, cost = db.cost, search = NS.AH.Search, said = Rc.said }
  db.chars, db.asks, db.cost = {}, {}, {}

  -- THE DATA itself: no recipe twice, every favor one priced, every word and weight points at a recipe
  do
    local seen, favor, bad = {}, 0, nil
    for _, r in ipairs(D.ENCHANTING) do
      if seen[r[1]] then bad = "twice " .. r[1] end
      seen[r[1]] = true
      if r[3] == "favor" then favor = favor + r[4] if r[4] <= 0 then bad = "no price " .. r[1] end end
      if not Rc.SLOT_NAME[r[6]] then bad = "slot " .. tostring(r[6]) end
    end
    ok(not bad and #D.ENCHANTING == 161 and favor == 5970, "the list: 161 recipes, 5,970 favor", bad or favor)
    favor = 0
    for _, r in ipairs(D.LEATHERWORKING) do
      if seen[r[1]] then bad = "twice " .. r[1] end
      seen[r[1]] = true
      if r[3] == "favor" then favor = favor + r[4] if r[4] <= 0 then bad = "no price " .. r[1] end end
      if not Rc.P[165].slotName[r[6]] then bad = "slot " .. tostring(r[6]) end
      if r[8] ~= nil and not Rc.SPECS[r[8]] and r[8] ~= "Horde" and r[8] ~= "Alliance" then bad = "needs " .. tostring(r[8]) end
      if r[2] == 0 and r[3] ~= "later" and r[3] ~= "quest" then bad = "no item " .. r[1] end
    end
    ok(not bad and #D.LEATHERWORKING == 438 and favor == 4620, "leatherworking: 438 patterns, 4,620 favor, no pattern twice", bad or favor)
    for s, n in pairs({ [333] = { 64, 38 }, [165] = { 75, 93 } }) do
      for _, r in ipairs(D.TRAINER[s]) do if seen[r[1]] or not Rc.P[s].slotName[r[2]] then bad = "trainer " .. r[1] end seen[r[1]] = true end
      for _, id in ipairs(D.GONE[s]) do if seen[id] then bad = "gone " .. id end end
      ok(not bad and #D.TRAINER[s] == n[1] and #D.GONE[s] == n[2], "the trainers' and the leftovers, " .. s, bad or (#D.TRAINER[s] .. " " .. #D.GONE[s]))
    end
    for s in pairs(D.WANT) do if not seen[s] then bad = "want " .. s end end
    for _, w in ipairs(D.WORDS) do if not seen[w[1]] then bad = "words " .. w[1] end end
    ok(not bad, "every weight and every word points at a recipe", bad)
    local n = 0
    for _, c in ipairs(D.CRATES) do n = n + #c - 3 if c[3] < 5 or c[3] > 40 then bad = c[1] end end
    ok(not bad and #D.CRATES == 30 and n == 96, "30 crates, 96 bundles", bad or n)
  end

  -- THE CLIENT
  local clock, money, fav, rep = 1000, 500000, 115, { reaction = 5, currentStanding = 6600 }
  E.GetTime = function() return clock end
  E.GetMoney = function() return money end
  E.UnitGUID = function() return "Player-1-AA" end
  E.UnitLevel = function() return 60 end
  E.IsPlayerSpell = function() return false end
  local resting = false
  E.IsResting = function() return resting end
  E.C_CurrencyInfo = { GetCurrencyInfo = function(id) return id == 3402 and { quantity = fav, maxQuantity = 0 } or nil end }
  E.C_Reputation = { GetFactionDataByID = function(id) return id == 2587 and rep or nil end }
  local NAME = { [20034] = "Enchant Weapon - Crusader", [1328948] = "Enchant Boots - Speed", [20025] = "Enchant Chest - Greater Stats", [1219587] = "Enchant Cloak - Agility",
    [1249059] = "Enchant Necklace - Agility", [20012] = "Enchant Gloves - Greater Agility", [20015] = "Enchant Cloak - Superior Defense", [22750] = "Enchant Weapon - Healing Power" }
  E.C_Spell = setmetatable({ GetSpellName = function(id) return NAME[id] or ("Enchant Thing - " .. id) end }, { __index = keep.C_Spell })
  E.C_Item = setmetatable({ GetItemNameByID = function(id) return id == 16252 and "Formula: Enchant Weapon - Crusader" or id == 248711 and "Waylaid Crate: Artisan Fabrics" or id == 14048 and "Bolt of Runecloth" or nil end },
    { __index = keep.C_Item })
  local tsm = { [16252] = 3460000, [16253] = 3400000, [16219] = 7000, [16224] = 200000 }
  E.TSM_API = { GetCustomPriceValue = function(src, s) return src == "DBMinBuyout" and tsm[tonumber(s:match("%d+"))] or nil end }
  -- your window: knows every recipe of ours but those in `miss`, the 64 a trainer teaches (62 of them learned), and the leftovers
  local miss = { [20034] = 1, [1328948] = 1, [20025] = 1, [1219587] = 1, [1249059] = 1, [20012] = 1, [20015] = 1, [22750] = 1 }
  local linked, ready, asked = false, true, 0
  local ids = {}
  for _, r in ipairs(D.ENCHANTING) do ids[#ids + 1] = r[1] end
  for _, r in ipairs(D.TRAINER[333]) do ids[#ids + 1] = r[1] end
  for _, id in ipairs(D.GONE[333]) do ids[#ids + 1] = id miss[id] = 1 end
  miss[14810], miss[17181] = 1, 1
  local open, lwIds, lwMiss = 333, {}, {}
  E.C_TradeSkillUI = { IsTradeSkillLinked = function() return linked end, IsTradeSkillGuild = function() return false end, IsTradeSkillGuildMember = function() return false end,
    GetBaseProfessionInfo = function() return { professionID = open } end, GetAllRecipeIDs = function() return open == 165 and lwIds or ids end,
    GetRecipeInfo = function(id) asked = asked + 1 return { recipeID = id, name = NAME[id] or "Enchant Bracer - x", learned = ready and not miss[id] and not lwMiss[id] } end }
  local function fresh() Rc.Stale() Rc.crate, Rc.prices = nil, nil end
  local function rows() return p.rows(1) end
  local function row(text) for _, r in ipairs(rows()) do if r.text and r.text:find(text, 1, true) then return r end end end
  local function card(key) local t = {} for _, r in ipairs(rows()) do if r.card == key then t[#t + 1] = r end end return t end

  R:SetEnabled("recipes", false) R:SetEnabled("recipes", true)
  fresh() Rc.read = nil
  ok(row("Open your Enchanting window once") and p.boxes(1)[1][2] == "-", "never opened: it says what to do")

  -- WHAT YOU KNOW
  linked = true fireAll("TRADE_SKILL_LIST_UPDATE") ok(not Rc.Me().have, "someone else's window: not yours, not read")
  linked = false ready = false fireAll("TRADE_SKILL_LIST_UPDATE") ok(not Rc.Me().have, "a window that knows nothing yet: waits")
  ready = true fireAll("TRADE_SKILL_LIST_UPDATE")
  ok(Rc.Count().have == 215 and Rc.Count().all == 225, "your window: learned and all, the 38 leftovers in it not counted (he saw 263)", Rc.Count().have .. " of " .. Rc.Count().all)
  asked = 0 fireAll("TRADE_SKILL_LIST_UPDATE") ok(asked == 0, "read once while it is open (every craft fires that event)", asked)
  ok(#Rc.Missing() == 8 and p.boxes(1)[1][2] == "215 / 225" and p.boxes(1)[2][2] == "115" and p.boxes(1)[3][2] == "Friendly", "the boxes: recipes, favor, standing")

  -- THE ONE TO GET NEXT
  local x = Rc.Next()
  ok(x.spell == 1328948, "Crusader is wanted most, but your gold does not cover it: Boots - Speed", x.name)
  local c = card("next")
  ok(c[2].text == "Boots - Speed" and c[2].right == "180 favor" and math.abs(c[2].frac - 115 / 180) < 1e-9 and c[1].cardInk == "gold", "on top: its price, how far you are", c[2].text)
  ok(c[3].text == "65 more favor" and c[3].sub == "2 crates", "no crate prices: the count alone", c[3].sub)
  ok(c[4].text == "Honored first" and c[4].sub == "you are Friendly, 2,400 to go" and c[4].right == "8 writs", "the standing: what is left, in writs", c[4].sub .. " / " .. tostring(c[4].right))
  tsm[248711], tsm[14048], tsm[8172] = 4000, 2000, 9000   -- Artisan Fabrics: 40s empty, 8 bolts at 20s = 2g for 40
  tsm[248709], tsm[3860] = 100, 900                        -- Expert Ingots: 1g 81s, less in all, but for only 30: dearer a favor
  fresh()
  local b = Rc.Crate()
  ok(b and b.id == 248711 and b.cost == 20000 and b.fill[1] == 14048, "the best crate: the cheapest favor, its cheapest bundle", b and (b.id .. " " .. b.cost))
  ok(card("next")[3].sub == "2 crates, about 4g 00s" and card("crate")[2].text == "Artisan Fabrics" and card("crate")[1].right == "1g = 20 favor", "and what the rest costs you", card("next")[3].sub)
  fav, rep = 200, { reaction = 6, currentStanding = 9000 } fresh()
  c = card("next")
  ok(#c == 3 and c[3].text == "You can buy it now" and c[2].frac == 1, "enough favor, Honored: go and buy it", c[3].text)
  -- as wanted, but one you can have now goes first; gold that covers Crusader puts it on top
  db.asks[1219587] = 1 fav = 240 fresh()
  ok(Rc.Next().spell == 1328948, "two as wanted, both to be had: the cheaper", Rc.Next().name)
  db.asks[1219587] = nil
  money = 3460000 fresh() ok(Rc.Next().spell == 20034, "your gold covers Crusader: that one", Rc.Next().name)
  money = 500000 fresh()
  local ask3 = card("ask")
  ok(#ask3 == 4 and ask3[2].text == "Weapon - Crusader" and ask3[2].right == "346g" and ask3[2].verb == "FIND", "people ask for: the three most wanted after it", ask3[2].text)
  ok(card("cheap")[1].right == "2 for 21g" and card("cheap")[2].text == "Gloves - Greater Agility", "cheap right now: cheapest first, and all of them together", card("cheap")[1].right)
  rep = nil fresh()
  ok(card("next")[3].text == "Honored first" and card("next")[3].sub == "9,000 to go" and p.boxes(1)[3][2] == "-", "you never met them: all the way to go", card("next")[3].sub)
  rep = { reaction = 6, currentStanding = 9000 } fresh()

  -- FIND
  local list
  NS.AH.Search = function(l) list = l return false, "shut", 0 end
  row("Weapon - Crusader").act.fn()
  ok(list[1].id == 16252 and list[1].words == "Formula: Enchant Weapon - Crusader" and list[1].exact and Rc.said == "OPEN THE AUCTION HOUSE FIRST", "FIND: the formula by its whole name; the house shut: said")
  fav = 0 fresh()
  card("next")[3].act.fn() ok(list[1].words == "Waylaid Crate" and not list[1].exact, "favor: every crate in one search", list[1].words)
  rep = { reaction = 5, currentStanding = 6600 } fresh()
  card("next")[4].act.fn() ok(list[1].words == "Craftsman's Writ:", "standing: every writ in one search", list[1].words)
  fav, rep = 200, { reaction = 6, currentStanding = 9000 } fresh()

  -- WHAT PEOPLE ASK FOR
  local function says(text, who, ev) fireAll(ev or "CHAT_MSG_CHANNEL", text, who or "Some One") end
  resting = false fireAll("PLAYER_UPDATE_RESTING")
  says("LF crusader") ok(not next(db.asks), "out in the world: not listening")
  resting = true fireAll("PLAYER_UPDATE_RESTING")
  says("LF crusader") says("lf CRUSADER pls") ok(db.asks[20034] == 1, "in a town: heard, the same one again is one ask", db.asks[20034])
  says("WTB |cffffffff|Henchant:20034|h[Enchanting: Enchant Weapon - Crusader]|h|r", "Other One") ok(db.asks[20034] == 2, "a linked enchant: exact", db.asks[20034])
  clock = clock + Rc.SAME says("LF crusader") ok(db.asks[20034] == 3, "half an hour later: they ask again")
  says("LFW enchanter, crusader, boots speed, your mats") says("WTS crusader 5g tips welcome", "A B") says("LF work |Htrade:Player-1:1:333|h[Enchanting]|h crusader", "C D")
  ok(db.asks[20034] == 3 and not db.asks[1328948], "those who sell are no buyers", db.asks[20034])
  says("anyone enchant minor speed to boots?", "E F") says("need agi to neck", "G H") says("lf ench +4 stats", "I J") says("LF 2 dps strat need a healer", "K L")
  ok(db.asks[1328948] == 1 and db.asks[1249059] == 1 and db.asks[20025] == 1, "typed words find it")
  local n = 0 for _ in pairs(db.asks) do n = n + 1 end
  ok(n == 4, "a group looking for more asks for no enchant", n)
  says("boots speed?", "M N", "CHAT_MSG_WHISPER") ok(db.asks[1328948] == 2, "a whisper needs no LF")
  says("crusader is great", "O P") ok(db.asks[20034] == 3, "talk about it is no ask")
  E.issecretvalue = function(v) return type(v) == "string" and v:find("hidden", 1, true) ~= nil end
  says("hidden lf crusader", "Q R") E.issecretvalue = keep.issecretvalue
  ok(db.asks[20034] == 3, "a hidden line: skipped")
  resting = false fireAll("PLAYER_UPDATE_RESTING") says("LF unholy", "U V") ok(not db.asks[20033], "you left the town: it stops listening")
  resting = true fireAll("PLAYER_UPDATE_RESTING")
  local w1, a1 = Rc.Want(1328948) ok(w1 == 11 and a1 == 2, "asks count on top of our order", w1)
  db.asks[1328948] = 50 ok(Rc.Want(1328948) == 9 + Rc.ASK_MOST, "but only so much") db.asks[1328948] = 2
  ok(card("next")[1].right == "asked 2 times", "and it is said on the card", card("next")[1].right)

  -- THE VENDOR moved a price
  E.GetMerchantNumItems = function() return 2 end
  E.GetMerchantItemLink = function(i) return i == 1 and "|Hitem:289560::|h[x]|h" or "|Hitem:1|h[y]|h" end
  local at = 150
  E.GetMerchantItemCostItem = function() return 1, at, nil, "Merchant's Favor" end
  fireAll("MERCHANT_SHOW") ok(db.cost[289560] == 150 and card("next")[2].right == "150 favor", "Beneris asks 150 now: believed", db.cost[289560])
  at = 180 fireAll("MERCHANT_SHOW") ok(db.cost[289560] == nil and card("next")[2].right == "180 favor", "back to 180: ours again")

  -- C, BEHIND THE RECIPES BOX
  local box = p.boxes(1)[1]
  ok(type(box.fn) == "function" and not row("By slot"), "A first")
  box.fn()
  local g = card("grid")
  ok(row("By slot") and g[1].text == "215 of 225" and g[1].right == "95%" and p.kicker() == "EVERY RECIPE" and p.tabs()[1] == "ENCHANT" and p.tabs()[2] == "LEATHER", "a tap on RECIPES: every recipe", g[1].text)
  local inks, total, lines = {}, 0, 0
  for _, r in ipairs(g) do if r.squares then lines = lines + 1 for _, k in ipairs(r.squares) do inks[k] = (inks[k] or 0) + 1 total = total + 1 end end end
  ok(total == 225 and lines == 15 and inks.green == 215 and inks.gold == 3 and inks.line2 == 4 and inks.accent == 2 and inks.sunken == 1,
    "a square each: green yours, gold favor, grey the rest, purple a trainer's, dark not yet", total .. " " .. tostring(inks.green) .. " " .. tostring(inks.gold) .. " " .. tostring(inks.line2) .. " " .. tostring(inks.accent))
  local function square(k) local from = math.floor((k - 1) / 15) local i = 0 for _, r in ipairs(card("grid")) do if r.squares then if i == from then return r, (k - 1) % 15 + 1 end i = i + 1 end end end
  local r, i = square(216) r.pick(i)
  ok(card("pick")[2] and card("pick")[2].text == "Boots - Speed" and rows()[1].text == "How to get it", "press the first gold one: how to get it, on top", card("pick")[2] and card("pick")[2].text)
  r, i = square(216) ok(r.lit == i, "and its square has an edge")
  r, i = square(1) r.pick(i) ok(card("pick")[1].text == "You have it", "a green one: you have it")
  r, i = square(223) r.pick(i) ok(card("pick")[1].text == "Thing - 14810" and card("pick")[2].text == "Ask your enchanting trainer", "a purple one: which one, and your trainer", card("pick")[1].text)
  r, i = square(225) r.pick(i) ok(card("pick")[2].text == "Weapon - Healing Power" and card("pick")[2].right == "not yet" and card("pick")[3].text == "Molten Core", "a dark one: where it will be", card("pick")[2].text)
  row("Cloak").act.fn()
  g = card("grid") ok(g[1].text == "Cloak  17 of 19" and #g[2].squares == 15 and #g[3].squares == 4 and not card("pick")[1], "one slot: its own squares", g[1].text)
  local again
  for _, y in ipairs(card("slot")) do if y.text == "Cloak" then again = y end end
  ok(again.verb == "ALL" and again.right == "17 / 19" and again.frac == 17 / 19, "ALL brings them back") again.act.fn()
  ok(card("grid")[1].text == "215 of 225", "all of them again")

  -- A RECIPE LEARNED
  fireAll("TRADE_SKILL_CLOSE") miss[1328948] = nil
  fireAll("NEW_RECIPE_LEARNED", 1328948) fireAll("NEW_RECIPE_LEARNED", 1328948) fireAll("NEW_RECIPE_LEARNED", 55555)
  ok(Rc.Me().have == 216 and #Rc.Missing() == 7 and Rc.said == "LEARNED: BOOTS - SPEED" and p.boxes(1)[1][2] == "216 / 225", "learned with the window shut: one more green, once", Rc.Me().have)
  fireAll("TRADE_SKILL_LIST_UPDATE") ok(Rc.Me().have == 216, "the window agrees")
  -- as wanted: the one you can have this minute, though the other is listed first
  local function gets(spell) for _, y in ipairs(Rc.Missing()) do if y.spell == spell then return y.ready end end end
  db.asks[1219587], db.asks[20025] = 1, 1
  money, fav = 3400000, 0 fresh() ok(Rc.Next().spell == 20025, "as wanted: gold you have before favor you do not", Rc.Next().name)
  fav = 240 fresh() ok(Rc.Next().spell == 1219587 and gets(1219587), "both to be had: the favor one", Rc.Next().name)
  rep.reaction = 5 fresh() ok(not gets(1219587), "enough favor but only Friendly: not yet yours")
  rep.reaction, money, fav, db.asks[1219587] = 6, 500000, 200, nil fresh()
  p.keys(1)[1].fn() ok(#p.keys(1) == 0 and card("next")[1], "BACK: what to get next")
  -- another character: its own
  E.UnitGUID = function() return "Player-1-BB" end fresh()
  ok(not Rc.Me().have and row("Open your Enchanting window once"), "another character starts on its own")
  E.UnitGUID = function() return "Player-1-AA" end
  -- all of them
  local known = Rc.Me().known
  for _, y in ipairs(D.ENCHANTING) do known[y[1]] = true end
  fresh() ok(row("You have every recipe there is today") and not Rc.Next(), "every one: said")
  for k in pairs(miss) do known[k] = nil end
  fresh()

  -- LEATHERWORKING, the second tab (Arn, 22 Dec: "now do the leatherworking recipes too")
  do
    local side, tribal = "Horde", false
    E.UnitFactionGroup = function() return side end
    E.IsPlayerSpell = function(id) return tribal and id == 10660 end
    local function lrow(text) for _, y in ipairs(p.rows(2)) do if y.text and y.text:find(text, 1, true) then return y end end end
    local function lcard(key) local o = {} for _, y in ipairs(p.rows(2)) do if y.card == key then o[#o + 1] = y end end return o end
    fresh()
    ok(lrow("Open your Leatherworking window once") and p.boxes(2)[1][2] == "-" and p.boxes(1)[1][2] ~= "-", "never opened: it says which window; Enchanting is not forgotten")
    for _, y in ipairs(D.LEATHERWORKING) do lwIds[#lwIds + 1] = y[1] lwMiss[y[1]] = 1 end
    for _, y in ipairs(D.TRAINER[165]) do lwIds[#lwIds + 1] = y[1] end
    for _, id in ipairs(D.GONE[165]) do lwIds[#lwIds + 1] = id lwMiss[id] = 1 end
    lwMiss[439105] = nil                                                -- a leftover he does know
    lwIds[#lwIds + 1] = 9999999 lwMiss[9999999] = 1                     -- one from a patch after this list
    for _, id in ipairs({ 10619, 10650, 24654, 24655, 10630, 10632, 1229432 }) do lwMiss[id] = 1 end
    for _, y in ipairs(D.LEATHERWORKING) do if y[1] == 19084 then lwMiss[19084] = nil end end
    open = 164 Rc.read = nil fireAll("TRADE_SKILL_LIST_UPDATE") ok(not Rc.Me(165).have, "another profession's window: not ours")
    open = 333 fireAll("TRADE_SKILL_LIST_UPDATE")
    -- SEEN LIVE 22 Dec ("0 / 225"): straight on to Leatherworking, the game still says Enchanting and already hands over the leather list
    local later3, wasT, wasG = {}, C_Timer.After, E.C_TradeSkillUI.GetBaseProfessionInfo
    C_Timer.After = function(s, fn) if s ~= NS.Intake.WAIT then later3[#later3 + 1] = { s, fn } end end      -- (the intake waits on its own)
    fireAll("TRADE_SKILL_CLOSE") open = 165
    E.C_TradeSkillUI.GetBaseProfessionInfo = function() return { professionID = 333 } end
    local before = Rc.Count(333).have
    fireAll("TRADE_SKILL_LIST_UPDATE") fireAll("TRADE_SKILL_LIST_UPDATE")
    ok(Rc.Count(333).have == before and before > 200 and not Rc.Me(165).have, "the name and the list disagree: nothing is written", Rc.Count(333).have)
    ok(#later3 == 1 and later3[1][1] == Rc.AGAIN, "one more look in a moment, not one an event", #later3)
    E.C_TradeSkillUI.GetBaseProfessionInfo = wasG
    later3[1][2]() C_Timer.After = wasT
    ok(Rc.Me(165).have and Rc.Count(333).have == before and Rc.again == nil, "settled: read as what it is")
    fireAll("TRADE_SKILL_LIST_UPDATE")
    local c2 = Rc.Count(165)
    ok(c2.have == 70 and c2.all == 515 and Rc.Count(333).all == 225, "straight from one window to the other: both read; the leftover you know and the new one count", c2.have .. " of " .. c2.all)
    local nx2 = 0 for _ in pairs(Rc.Me(165).extra) do nx2 = nx2 + 1 end
    ok(nx2 == 2, "only those two are kept as extra, not the whole window", nx2)
    ok(p.boxes(2)[1][2] == "70 / 515" and p.boxes(1)[1][2] ~= "70 / 515", "each tab its own number")
    -- the specialisation: told by what he knows when the game does not say
    ok(Rc.Spec() == 10660, "Devilsaur Gauntlets known: Tribal", Rc.Spec())
    local function gets2(spell) for _, y in ipairs(Rc.Missing(165)) do if y.spell == spell then return y end end end
    ok(gets2(19107) and gets2(19107).how == "closed" and gets2(19107).where:find("You are Tribal", 1, true) and gets2(19107).want == 0, "a Dragonscale pattern: never on him, and why", gets2(19107) and gets2(19107).how)
    ok(gets2(19097).how == "ah" and gets2(20853).how == "later", "his own specialisation's: open; not in the game yet stays that")
    ok(gets2(23708).how == "later" and gets2(23708).where:find("Molten Core", 1, true), "another's, and not in the game yet either: not yet")
    db.asks[19107] = 3 fresh() ok(gets2(19107).want == 0, "asked for or not: what he can never have is not wanted") db.asks[19107] = nil
    do
      local m2 = Rc.Me(165) local was3, all2 = m2.known, {}
      for _, y in ipairs(D.LEATHERWORKING) do all2[y[1]] = y[1] ~= 19107 or nil end
      m2.known = all2 fresh() ok(#Rc.Missing(165) == 1 and Rc.Next(165) == nil, "only a closed one left: nothing to get next")
      m2.known = { [10621] = true } fresh() ok(Rc.Spec() == 10660, "a trainer's own recipe tells it too")
      m2.known = { [19084] = true } fresh() ok(Rc.Spec() == 10660, "and a pattern")
      m2.known = was3 fresh()
    end
    local az, cl = 0, 0
    for _, y in ipairs(Rc.Missing(165)) do if y.how == "closed" and y.where:find("Only the Alliance", 1, true) then az = az + 1 elseif y.how == "rep" and (y.where or ""):find("Earthen Ring", 1, true) then cl = cl + 1 end end
    ok(az == 4 and cl == 4, "the other side's four are closed, his own four open", az .. " " .. cl)
    side = "Alliance" fresh() local hz = 0 for _, y in ipairs(Rc.Missing(165)) do if y.how == "closed" and y.where:find("Only the Horde", 1, true) then hz = hz + 1 end end
    ok(hz == 4, "and the other way round", hz) side = "Horde"
    lwMiss[19084] = 1 Rc.Me(165).known[19084] = nil lwMiss[10621] = 1 Rc.Me(165).known[10621] = nil Rc.Me(165).known[10647] = nil fresh()
    ok(Rc.Spec() == nil and gets2(19107).how == "ah" and gets2(19107).spec == "Dragonscale", "nobody can tell: nothing is closed")
    tribal = true fresh() ok(Rc.Spec() == 10660 and gets2(19107).how == "closed", "the game says it: believed")
    -- what to get next
    fav, rep, money = 205, { reaction = 4, currentStanding = 2500 }, 500000
    tsm[8385], tsm[15757], tsm[4297], tsm[15777] = nil, nil, 3000, nil
    fresh()
    local nx = Rc.Next(165)
    ok(nx.spell == 1254966 and lcard("next")[2].right == "90 favor", "wanted, and favor always works towards it: Mystic Rugged Armor Kit", nx.spell)
    ok(lcard("next")[2].tip:find("Pawani", 1, true) and not lcard("next")[2].tip:find("Beneris", 1, true), "its own vendor", lcard("next")[2].tip)
    ok(#lcard("cheap") == 2 and lcard("cheap")[1].right:find("^1 for 30s") and lcard("cheap")[2].act, "cheap ones of this tab, not the other's", lcard("cheap")[1] and lcard("cheap")[1].right)
    do
      local asked2, tp = 0, NS.Flipper.BuyPrice
      NS.Flipper.BuyPrice = function(...) asked2 = asked2 + 1 return tp(...) end
      fresh() Rc.Missing(165) local one = asked2
      clock = clock + Rc.KEEP Rc.Missing(165) ok(one > 100 and asked2 == one, "another look soon after: TSM is not asked again", one .. " " .. asked2)
      clock = clock + Rc.KEEP_PRICE Rc.Missing(165) ok(asked2 == 2 * one, "two minutes later it is", asked2)
      NS.Flipper.BuyPrice = tp
    end
    ok(Rc.Next(165) and (lcard("next")[1].right == "useful in Classic"), "our guess is not called what people ask for", lcard("next")[1].right)
    -- a save that holds the other profession's (Arn's own, this morning): forgotten, and it asks for the window
    do
      local chars = db.chars
      db.chars = { ["Player-1-AA"] = { known = { [9198] = true, [2149] = true }, have = 110, all = 594, slots = { other = { 110, 594 } } } }
      Rc.Stale() local m3 = Rc.Me()
      ok(not m3.have and not next(m3.known) and not m3.all and not m3.slots and row("Open your Enchanting window once") and p.boxes(1)[1][2] == "-", "leather saved as enchanting: forgotten, not 0 of 225")
      db.chars = { ["Player-1-AA"] = { known = { [20034] = true, [7418] = true }, have = 2, all = 263, more = { [165] = { known = { [2149] = true }, have = 1 } } } }
      Rc.Stale() ok(Rc.Me().have == 2 and Rc.Me().known[20034] and Rc.Me(165).have == 1 and Rc.Count().have == 2, "a good one of this morning is kept")
      db.chars = chars Rc.Stale()
    end
    -- the squares
    p.boxes(2)[1].fn()
    local n2, dark, purple, list = 0, 0, 0, {}
    for _, y in ipairs(lcard("grid")) do for i, k in ipairs(y.squares or {}) do n2 = n2 + 1 list[n2] = { y, i, k } if k == "sunken" then dark = dark + 1 elseif k == "accent" then purple = purple + 1 end end end
    local first2, mixed for i = 1, n2 do if list[i][3] == "sunken" then first2 = first2 or i elseif first2 then mixed = i end end
    ok(first2 and not mixed, "the dark ones all at the end", mixed)
    local shut, later2 = 0, 0
    for _, y in ipairs(Rc.Missing(165)) do if y.how == "closed" then shut = shut + 1 elseif y.how == "later" then later2 = later2 + 1 end end
    ok(n2 == 515 and dark == shut + later2 + 6 and purple == 4, "a square each; dark: closed, later, six other specialists' trainer ones; purple: a trainer's or new", n2 .. " " .. dark .. " " .. purple)
    local function press2(text) for _, q in ipairs(list) do if q[3] ~= "green" then q[1].pick(q[2]) local k = lcard("pick") if k[1].text:find(text, 1, true) or (k[2] and k[2].text:find(text, 1, true)) then return k end end end end
    local k1, k2 = press2("New: we do not know"), press2("Only Dragonscale")
    ok(k1 and k1[1].text == "Thing - 9999999" and k2, "a new one says so, a closed one says why")
    ok(not card("pick")[1] and not lcard("pick")[1], "a look at the other tab: nothing pressed there, nor here any more")
    ok(lcard("slot")[2].text == "Head" and lrow("Kits, bags, the rest"), "its own slots", lcard("slot")[2].text)
    lrow("Shoulders").act.fn() ok(lcard("grid")[1].text:find("^Shoulders  %d+ of %d+$"), "one slot", lcard("grid")[1].text)
    ok(not card("pick")[1] and card("grid")[1].text:find("of 225", 1, true), "the other tab: its own squares, no slot and none pressed carried over", card("grid")[1].text)
    p.boxes(1)[1].fn()
    -- learned with the window shut, and asked in town
    fireAll("NEW_RECIPE_LEARNED", 1254966) ok(Rc.Me(165).known[1254966] and Rc.Count(165).have == 68 and Rc.Next(165).spell ~= 1254966, "a pattern learned: on its own tab", Rc.Count(165).have)
    db.asks[22927], db.asks[19097] = nil, nil
    says("LF LW for hide of the wild", "A1 B") says("WTB devilsaur legs pls", "A2 B") ok(db.asks[22927] == 1 and db.asks[19097] == 1, "leather asked for in town: counted")
    ok(Rc.Reads("lf hide of the wild", false, 333) == nil and Rc.Reads("lf |Henchant:22927|h[x]|h", false, 333) == nil and Rc.Reads("lf |Henchant:22927|h[x]|h", false) == 22927, "the shop asks for enchants only")
    -- a favor price of Pawani's
    E.GetMerchantItemLink = function(i) return i == 1 and "|Hitem:252922::|h[x]|h" or nil end at = 100
    fireAll("MERCHANT_SHOW") ok(db.cost[252922] == 100, "Pawani's prices are read too") at = 90 fireAll("MERCHANT_SHOW") ok(db.cost[252922] == nil, "and forgotten again")
    -- lean, and the page on a real phone
    local Cost2 = dofile("../_bisdev/dev/cost.lua")
    fresh() local a, by2 = Cost2.Count(function() p.rows(2) p.boxes(2) end)
    ok(a <= 1200, "a whole new look at 438 patterns: at most 1,200 questions", a .. " " .. Cost2.Top(by2, 4))
    clock = clock + Rc.KEEP local b2, by3 = Cost2.Count(function() p.rows(2) p.boxes(2) end)
    ok(b2 <= 1150, "the next one, prices kept: at most 1,150", b2 .. " " .. Cost2.Top(by3, 4))
    ok(Cost2.Count(function() p.rows(2) p.boxes(2) end) <= 120, "a paint in between: at most 120", Cost2.Count(function() p.rows(2) p.boxes(2) end))
    local said = {} local was2 = NS.Print NS.Print = function(...) said[#said + 1] = string.format(...) end
    R:Get("recipes").OnSlash() NS.Print = was2
    ok(#said == 2 and said[1]:find("^Enchanting: %d+ of 225 known") and said[2]:find("^Leatherworking: 68 of 515 known"), "/bist rcp: a line each", table.concat(said, " / "))
    open, tribal = 333, false
    fresh()
  end

  for _, y in ipairs(rows()) do if not y.card then ok(false, "a row in no card: " .. tostring(y.text)) break end end
  -- every answer hidden
  E.issecretvalue = function() return true end
  local fine, err = pcall(function() fresh() p.rows(1) p.boxes(1) p.kicker() box.fn() p.rows(1) box.fn() Rc.Learn() Rc.Merchant() Rc.Hear("a", "b") end)
  E.issecretvalue = keep.issecretvalue
  ok(fine, "every answer hidden: it paints, nothing throws", err)

  -- lean
  local Cost = dofile("../_bisdev/dev/cost.lua")
  fresh()
  local nFull, by = Cost.Count(function() p.rows(1) p.boxes(1) end)
  ok(nFull <= 900, "a whole new look: at most 900 questions, once in " .. Rc.KEEP .. " s", nFull .. " " .. Cost.Top(by, 4))
  local nKept = Cost.Count(function() p.rows(1) p.boxes(1) end)
  ok(nKept <= 60, "a paint in between: at most 60", nKept)
  local nChat = Cost.Count(function() Rc.Hear("hello there friends", "S T") end)
  ok(nChat <= 6, "a chat line that asks for nothing: next to nothing", nChat)

  -- put it back
  R:SetEnabled("recipes", false)
  ok(not Rc.town, "the app off: deaf")
  for _, k in ipairs(names) do E[k] = keep[k] end
  NS.AH.Search, Rc.said = was.search, was.said
  db.chars, db.asks, db.cost = was.chars, was.asks, was.cost
  Rc.kept, Rc.crate, Rc.heard, Rc.read = nil, nil, nil, nil
end
