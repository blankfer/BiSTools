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
    "IsResting", "GetMerchantNumItems", "GetMerchantItemLink", "GetMerchantItemCostItem", "issecretvalue" }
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
    for s in pairs(D.WANT) do if not seen[s] then bad = "want " .. s end end
    for _, w in ipairs(D.WORDS) do if not seen[w[1]] then bad = "words " .. w[1] end end
    ok(not bad and #D.ENCHANTING == 161 and favor == 5970, "the list: 161 recipes, 5,970 favor, nothing dangling", bad or favor)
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
  -- your window: knows every recipe of ours but those in `miss`, and 62 a trainer teaches (60 of them learned)
  local miss = { [20034] = 1, [1328948] = 1, [20025] = 1, [1219587] = 1, [1249059] = 1, [20012] = 1, [20015] = 1, [22750] = 1 }
  local linked, ready, asked = false, true, 0
  local ids = {}
  for _, r in ipairs(D.ENCHANTING) do ids[#ids + 1] = r[1] end
  for i = 1, 62 do ids[#ids + 1] = 100000 + i end
  E.C_TradeSkillUI = { IsTradeSkillLinked = function() return linked end, IsTradeSkillGuild = function() return false end, IsTradeSkillGuildMember = function() return false end,
    GetBaseProfessionInfo = function() return { professionID = 333 } end, GetAllRecipeIDs = function() return ids end,
    GetRecipeInfo = function(id) asked = asked + 1 return { recipeID = id, name = NAME[id] or "Enchant Bracer - x", learned = ready and not miss[id] and id ~= 100001 and id ~= 100002 } end }
  local function fresh() Rc.kept, Rc.crate = nil, nil end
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
  ok(Rc.Me().have == 213 and Rc.Me().all == 223, "your window: learned and all", tostring(Rc.Me().have) .. " of " .. tostring(Rc.Me().all))
  asked = 0 fireAll("TRADE_SKILL_LIST_UPDATE") ok(asked == 0, "read once while it is open (every craft fires that event)", asked)
  ok(#Rc.Missing() == 8 and p.boxes(1)[1][2] == "213 / 223" and p.boxes(1)[2][2] == "115" and p.boxes(1)[3][2] == "Friendly", "the boxes: recipes, favor, standing")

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
  ok(row("By slot") and g[1].text == "213 of 223" and g[1].right == "95%" and p.kicker() == "EVERY RECIPE", "a tap on RECIPES: every recipe", g[1].text)
  local inks, total, lines = {}, 0, 0
  for _, r in ipairs(g) do if r.squares then lines = lines + 1 for _, k in ipairs(r.squares) do inks[k] = (inks[k] or 0) + 1 total = total + 1 end end end
  ok(total == 223 and lines == 15 and inks.green == 213 and inks.gold == 3 and inks.line2 == 4 and inks.accent == 2 and inks.sunken == 1,
    "a square each: green yours, gold favor, grey the rest, purple a trainer's, dark not yet", total .. " " .. tostring(inks.green) .. " " .. tostring(inks.gold) .. " " .. tostring(inks.line2) .. " " .. tostring(inks.accent))
  local function square(k) local from = math.floor((k - 1) / 15) local i = 0 for _, r in ipairs(card("grid")) do if r.squares then if i == from then return r, (k - 1) % 15 + 1 end i = i + 1 end end end
  local r, i = square(214) r.pick(i)
  ok(card("pick")[2] and card("pick")[2].text == "Boots - Speed" and rows()[1].text == "How to get it", "press the first gold one: how to get it, on top", card("pick")[2] and card("pick")[2].text)
  r, i = square(214) ok(r.lit == i, "and its square has an edge")
  r, i = square(1) r.pick(i) ok(card("pick")[1].text == "You have it", "a green one: you have it")
  r, i = square(221) r.pick(i) ok(card("pick")[1].text == "From a trainer", "a purple one: your trainer", card("pick")[1].text)
  r, i = square(223) r.pick(i) ok(card("pick")[2].text == "Weapon - Healing Power" and card("pick")[2].right == "not yet" and card("pick")[3].text == "Molten Core", "a dark one: where it will be", card("pick")[2].text)
  row("Cloak").act.fn()
  g = card("grid") ok(g[1].text == "Cloak  0 of 2" and #g[2].squares == 2 and not card("pick")[1], "one slot: its own squares", g[1].text)
  local again
  for _, y in ipairs(card("slot")) do if y.text == "Cloak" then again = y end end
  ok(again.verb == "ALL" and again.right == "0 / 2" and again.frac == 0, "ALL brings them back") again.act.fn()
  ok(card("grid")[1].text == "213 of 223", "all of them again")

  -- A RECIPE LEARNED
  fireAll("TRADE_SKILL_CLOSE") miss[1328948] = nil
  fireAll("NEW_RECIPE_LEARNED", 1328948) fireAll("NEW_RECIPE_LEARNED", 1328948) fireAll("NEW_RECIPE_LEARNED", 55555)
  ok(Rc.Me().have == 214 and #Rc.Missing() == 7 and Rc.said == "LEARNED: BOOTS - SPEED" and p.boxes(1)[1][2] == "214 / 223", "learned with the window shut: one more green, once", Rc.Me().have)
  fireAll("TRADE_SKILL_LIST_UPDATE") ok(Rc.Me().have == 214, "the window agrees")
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
