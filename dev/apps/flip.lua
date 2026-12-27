-- dev/apps/flip.lua - the flipper (Arn's pick A, 21 Dec 2026): the plan from either end (an end item = backward, a green you make =
-- forward), the cheapest way to the dust, the shopping list with TSM's percent, the verdict, typing a name, MAKE without the window,
-- DISENCHANT aimed at the next one and refusing a moved item, no TSM, prices missing.
return function(H)
  local ok, NS, R = H.ok, H.NS, H.R
  local F = NS.Flipper
  local def = H.Page("flip")
  local p = def.page
  local db = R:DBFor(R:Get("flip"))
  local G = _G
  local keep = { tsm = rawget(G, "TSM_API"), ips = G.IsPlayerSpell, ck = G.C_Container, gt = G.GetTime, pf = rawget(G, "ProfessionsFrame"),
    ts = G.C_TradeSkillUI, shift = G.IsShiftKeyDown, said = F.said, goal = db.goal, n = db.n }
  local clock = 5000
  G.GetTime = function() return clock end
  local function fresh() clock = clock + 1 end
  -- TSM as it answers: copper, nil + words for one it does not have (21 Dec live: leather 4s70 now / 5s01 usual, dust 25s91 / 26s13 ...)
  local P = {
    DBMinBuyout = { [4304] = 470, [4291] = 450, [12359] = 1994, [11176] = 2591, [8195] = 9898, [8193] = 9999, [12655] = 10800 },
    DBMarket = { [4304] = 501, [4291] = 486, [12359] = 1753, [11176] = 2613, [8195] = 10200, [8193] = 9924, [12655] = 11200,
      [11175] = 18100, [11178] = 10100 },
    DBRegionSoldPerDay = { [12655] = 144, [8195] = 7 },
  }
  local bags = { [11176] = 2 }
  G.TSM_API = {
    GetCustomPriceValue = function(src, s)
      local id = tonumber(tostring(s):match("^i:(%d+)$"))
      local v = P[src] and id and P[src][id]
      if v == nil then return nil, "no value" end
      return v
    end,
    GetBagQuantity = function(s) return bags[tonumber(tostring(s):match("(%d+)$"))] or 0 end,
  }
  G.IsPlayerSpell = function() return true end
  local slots = { [0] = { [3] = 8195 } }
  G.C_Container = setmetatable({ GetContainerNumSlots = function(b) return b == 0 and 16 or 0 end,
    GetContainerItemID = function(b, s) return slots[b] and slots[b][s] end }, { __index = keep.ck })
  G.IsShiftKeyDown = function() return false end
  db.goal, db.n = nil, nil

  local function rows() return p.rows(1) end
  local function row(words) for _, r in ipairs(rows()) do if not r.head and tostring(r.text):find(words, 1, true) then return r end end end
  local function head(words) for _, r in ipairs(rows()) do if r.head and r.text:find(words, 1, true) then return r end end end

  -- the cheapest way to Dream Dust: make Nightscape Cloaks and disenchant them (19s), not buy it (26s), not the pants
  local src = F.Sources(11176)
  ok(src[1].how == "craft" and src[1].item == 8195 and src[2].item == 8193 and src[3].how == "buy" and math.floor(src[1].per) == 1637,
    "dust: the cloak first, then the pants, then buying it", src[1].how, src[1].per)
  -- BACKWARD: 10 Enchanted Thorium Bars = 30 dust - the 2 you carry = 28, on 1.1 a cloak = 26 cloaks
  local plan = F.Plan(12655, 10)
  local want = {}
  for _, b in ipairs(plan.buy) do want[b.id] = b.get end
  ok(plan.x == 8195 and plan.nx == 26 and plan.e == 12655 and plan.ne == 10, "10 bars: 26 cloaks made and disenchanted", plan.nx)
  ok(want[4304] == 312 and want[4291] == 104 and want[12359] == 10 and want[11176] == nil, "buy 312 leather, 104 thread, 10 thorium, no dust", want[4304], want[11176])
  ok(plan.verdict and plan.verdict > 0 and plan.judged.key == "e", "judged as made: in the black", plan.verdict)
  ok(#plan.stops == 3 and plan.best, "three places to stop", #plan.stops)
  -- FORWARD: 10 cloaks -> ~11 dust -> 3 bars
  local fw = F.Plan(8195, 10)
  ok(fw.x == 8195 and fw.nx == 10 and fw.e == 12655 and fw.ne == 3 and fw.judged == fw.best, "10 cloaks: 3 bars at the end, judged at the best stop", fw.ne)
  -- a dust price TSM does not know: said, never a wrong verdict
  P.DBMinBuyout[4291], P.DBMarket[4291] = nil, nil
  local hole = F.Plan(8195, 10)
  ok(hole.missing and hole.verdict == nil and hole.best == nil, "a material with no price: the plan says so, and no stop is judged", hole.verdict)
  db.goal = 8195 fresh() local none = 0 for _, r in ipairs(rows()) do if r.right == "-" and r.ink == "dim" and r.tip == "Nobody has a price for one of the things in it yet" then none = none + 1 end end
  ok(none == 3 and p.hero().big == "-" and p.hero().small == "SOME PRICES MISSING", "three stops, no number at any, and none on top", none .. " " .. p.hero().small) db.goal = nil
  P.DBMinBuyout[4291], P.DBMarket[4291] = 450, 486
  -- (what one sells for is not known: that stop alone is out, the others still count)
  do local bar = P.DBMarket[12655] P.DBMarket[12655] = nil local h2 = F.Plan(8195, 10)
    ok(h2.missing and #h2.stops == 3 and h2.stops[1].money and h2.stops[2].money and h2.stops[3].money == nil and h2.best and h2.best.key ~= "e" and h2.verdict == h2.best.money, "no price for the bar: judged at a stop that has one", h2.verdict)
    ok(F.Plan(12655, 10).verdict == nil, "you asked for the bar itself: no verdict") P.DBMarket[12655] = bar
    local cloak = P.DBMarket[8195] P.DBMarket[8195] = nil h2 = F.Plan(8195, 10) ok(h2.stops[1].money == nil and h2.best.key ~= "x" and h2.stops[3].money, "nor for the cloak") P.DBMarket[8195] = cloak
    local dust = P.DBMarket[11176] P.DBMarket[11176] = nil h2 = F.Plan(8195, 10) ok(h2.stops[2].money == nil and h2.stops[1].money, "nor for the dust") P.DBMarket[11176] = dust end

  -- THE PAGE: the verdict on top
  fresh()
  local h = p.hero()
  ok(h.art == "number" and h.small:find("^IN THE BLACK  ·  MAKE THE ENCHANTED THORIUM BAR") and h.big:sub(1, 1) == "+" and h.ink == "good", "on top: IN THE BLACK and how much", h.small, h.big)
  P.DBMarket[12655] = 2000 fresh()
  h = p.hero()
  ok(h.small:find("^IN THE RED") and h.big:sub(1, 1) == "-" and h.ink == "warn", "bars cheap: IN THE RED", h.big)
  P.DBMarket[12655] = 11200 fresh()
  local goalRow = rows()[1]
  ok(goalRow.text == "Enchanted Thorium Bar" and goalRow.right == "x10" and goalRow.less and goalRow.more, "the item and how many, with - and +", goalRow.right)
  goalRow.more.fn() fresh()
  ok(rows()[1].right == "x11", "+ makes it 11", rows()[1].right)
  G.IsShiftKeyDown = function() return true end
  rows()[1].less.fn() fresh()
  G.IsShiftKeyDown = function() return false end
  ok(rows()[1].right == "x1", "Shift - takes 10", rows()[1].right)
  db.n = 10 fresh()
  ok(head("BUY") and head("MAKE") and head("DISENCHANT") and head("WHERE TO STOP"), "the steps: buy, make, disenchant, make, where to stop")
  local leather = row("Thick Leather")
  ok(leather and leather.text == "312 Thick Leather" and leather.right:find("94%", 1, true) and leather.ink == "good" and leather.act.word == "FIND", "a material: how many, its price, TSM's percent (under 100 = good)", leather and leather.right)
  local thor = row("10 Thorium Bar")
  ok(thor and thor.ink == "gold" and thor.right:find("114%", 1, true), "over 100%: dearer than usual, said in gold", thor and thor.right)
  local way = row("the cheapest way")
  ok(way and way.sub == "Nightscape Cloak 16s 38c  ·  buy 25s 91c" and way.tip:find("Nightscape Pants", 1, true), "the dust: the best way and buying it on the row, every way in the tooltip", way and way.sub)
  local boxes = p.boxes(1)
  ok(boxes[1][1] == "TO SPEND" and boxes[2][2] == "144" and boxes[3][2] == "96%", "boxes: what to spend, sold a day, its price now", boxes[2][2], boxes[3][2])
  -- MAKE without the profession window: says so
  local make = row("26 Nightscape Cloak")
  ok(make and make.act.word == "MAKE 26", "make the cloaks: one button for all 26", make and make.act.word)
  local keepTSF = rawget(G, "TradeSkillFrame")
  G.ProfessionsFrame, G.TradeSkillFrame = nil, nil
  make.act.fn() fresh()
  ok(p.say() == "OPEN LEATHERWORKING FIRST", "the window shut: it says to open it", p.say())
  local made
  G.ProfessionsFrame = { IsShown = function() return true end }
  G.C_TradeSkillUI = { CraftRecipe = function(spell, n) made = { spell, n } end }
  row("26 Nightscape Cloak").act.fn()
  ok(made and made[1] == 10550 and made[2] == 26 and p.say() == "MAKING 26", "the window open: the game is asked to make 26", made and made[2])
  -- DISENCHANT: aimed at the next cloak, refused when it moved
  local dis
  for _, r in ipairs(rows()) do if r.act and r.act.word == "DISENCHANT" then dis = r.act end end
  ok(dis and dis.bag == 0 and dis.slot == 3 and dis.spell, "disenchant: the next cloak in your bags", dis and dis.slot)
  ok(dis.ok() == true, "still there: the click goes on")
  slots[0][3] = 4304
  ok(dis.ok() == false and p.say() == "IT MOVED - CLICK AGAIN", "moved: nothing happens, it says why", p.say())
  slots[0][3] = nil fresh()
  local none
  for _, r in ipairs(rows()) do if r.right and tostring(r.right):find("none in bags", 1, true) then none = r end end
  ok(none and not none.act, "no cloak in the bags: no button, it says so")
  -- TYPING: it fills in
  p.find(1).set("night")
  local m = rows()
  ok(#m == 2 and m[1].text:find("Nightscape", 1, true) and m[1].act.word == "PICK" and #p.boxes(1) == 0, "typing: the names that match, PICK each", #m)
  m[2].act.fn() fresh()
  ok(db.goal == 8193 and rows()[1].text == "Nightscape Pants", "picked: the pants are planned", db.goal)
  p.find(1).set("ench") p.find(1).enter("ench") fresh()
  ok(db.goal == 12655 and p.find(1).get() == "", "Enter takes the first match", db.goal)
  p.find(1).set("zzz")
  ok(rows()[1].text:find("Nothing called that", 1, true), "nothing matches: it says so")
  p.find(1).set("")
  -- A TURN-IN (Arn, 23 Dec: Libram of Rapidity; his own auctions: 14g, 8g 34s 97c, two shards 3g 89s 82c)
  P.SmartAvgBuy = {}
  for id, v in pairs({ [18332] = 140000, [18335] = 85083, [14344] = 19500 }) do P.DBMinBuyout[id] = v end
  for id, v in pairs({ [18332] = 36184, [18335] = 95898, [14344] = 20225 }) do P.DBMarket[id] = v end
  local navved
  local keepNav, keepN = G.BiSToolsAPI.NavTo, NS.Nav
  NS.Nav = NS.Nav or {}
  G.BiSToolsAPI.NavTo = function(w) navved = w return true end
  p.find(1).set("libram") fresh()
  ok(#rows() == 3 and rows()[1].right == "Turn-in", "typing libram: the three turn-ins", #rows())
  p.find(1).set("libram of rap") p.find(1).enter("libram of rap") fresh()
  ok(db.goal == 18329 and rows()[1].text == "Arcanum of Rapidity" and rows()[1].right == "x1", "picked by its Libram, one to begin with (the bars' 10 is kept)", rows()[1].right)
  ok(p.hero().big == "26g 40s" and p.hero().small == "WHAT ONE COSTS YOU" and p.hero().ink == "ink", "nothing said about the pay: what one costs, no verdict", p.hero().big, p.hero().small)
  ok(row("1 Libram of Rapidity").act.word == "FIND" and row("1 Libram of Rapidity").right:find("387%", 1, true), "the Libram: its price and how dear it is", row("1 Libram of Rapidity").right)
  -- bought: what he PAID counts, wherever it lies
  bags[18332], bags[18335] = 1, 1
  P.SmartAvgBuy = { [18332] = 140000, [18335] = 83497, [14344] = 19491 }
  local mail, bank = { [14344] = 1 }, { [14344] = 1 }
  G.TSM_API.GetMailQuantity = function(s) return mail[tonumber(tostring(s):match("(%d+)$"))] or 0 end
  G.TSM_API.GetBankQuantity = function(s) return bank[tonumber(tostring(s):match("(%d+)$"))] or 0 end
  P.DBMinBuyout[18332] = 990000 fresh()
  ok(p.hero().big == "26g 24s" and p.boxes(1)[1][2] == "0c", "all bought: 26g 24s, today's price does not matter, nothing to spend", p.hero().big, p.boxes(1)[1][2])
  local lib = row("1 Libram of Rapidity")
  ok(lib.done and lib.right == "paid 14g 00s" and not lib.act, "bought: done, what was paid, no FIND", lib.right)
  do -- no TSM accounting: Journalator's (its public door: caller, NAME -> a number each, 0 / nil when it has none; it throws on anything else)
    local keepS = P.SmartAvgBuy P.SmartAvgBuy = {} fresh()
    ok(F.Paid(18332) == nil and F.Sales(18332) == nil and not F.HasJournal(), "nobody keeps count: nothing said")
    local J = { ["Libram of Rapidity"] = { sold = 0, back = 0, bought = 139000 }, ["Nightscape Pants"] = { sold = 12, back = 3, last = 9500 } }
    local function door(key, none) return function(who, name) assert(type(who) == "string" and type(name) == "string", "usage") return J[name] and J[name][key] or none end end
    G.Journalator = { API = { v1 = { GetRealmSuccessCountByItemName = door("sold", 0), GetRealmFailureCountByItemName = door("back", 0), GetRealmLastSoldByItemName = door("last"), GetRealmMeanBoughtByItemName = door("bought") } } }
    fresh() ok(F.HasJournal() and row("1 Libram of Rapidity").right == "paid 13g 90s", "Journalator knows what was paid", row("1 Libram of Rapidity").right)
    ok(F.Sales(18332) == nil, "bought, never sold: no sales line")
    local g, n = db.goal, db.n db.goal, db.n = 8193, 1 fresh()
    ok(rows()[1].sub == "you sold 12 of 15, last 95s 00c", "your own sales under its name", tostring(rows()[1].sub))
    db.goal, db.n = g, n
    G.Journalator.API.v1.GetRealmSuccessCountByItemName = function() error("theirs broke") end ok(not F.HasJournal() and F.Sales(8193).sold == 0, "theirs breaks: no error of ours")
    P.SmartAvgBuy = keepS ok(F.Paid(18332) == 140000, "TSM first") G.Journalator = nil fresh()
  end
  -- what he gets for one
  local get = row("You get for one")
  ok(get.right == "not set", "the pay is not guessed", get.right)
  G.IsShiftKeyDown = function() return true end
  for _ = 1, 3 do row("You get for one").more.fn() end fresh()
  G.IsShiftKeyDown = function() return false end
  ok(p.hero().big == "+3g 75s" and p.hero().ink == "good" and p.hero().small:find("IN THE BLACK", 1, true), "30g for one: 3g 75s in the black, no auction cut", p.hero().big, p.hero().small)
  ok(row("2 Blood of Heroes").sub == "each one earns you 1g 87s" and row("2 Blood of Heroes").right == "0 of 2", "what each Blood earns", row("2 Blood of Heroes").sub)
  for _ = 1, 5 do row("You get for one").less.fn() end fresh()
  ok(p.hero().big == "-1g 24s" and p.hero().ink == "warn", "25g: in the red", p.hero().big)
  row("Blood of Heroes").act.fn()
  ok(navved == "Blood of Heroes", "GO: Nav opens on the Blood", navved)
  row("Lorekeeper Lydros").act.fn() ok(navved == "Dire Maul", "GO on the turn-in: Nav opens on Dire Maul", navved)
  -- two: the second is bought at today's price
  P.DBMinBuyout[18332] = 150000 rows()[1].more.fn() fresh()
  local two = F.TurnPlan(18329, 2)
  ok(rows()[1].right == "x2" and db.n == 10 and two.spend == 150000 + 85083 + 2 * 19500 and two.cost == two.spend + 140000 + 83497 + 2 * 19491, "two: one paid for, one at today's price", two.spend, two.cost)
  ok(row("Lorekeeper Lydros").sub and row("Lorekeeper Lydros").right == "Dire Maul", "more than one: it says you carry one Libram at a time")
  do -- WHAT ONE IS WORTH, asked from outside (BiS Shell's agent)
    local W = G.BiSToolsAPI
    local w = W.Worth(18329)
    ok(w.cost == F.TurnPlan(18329, 1).each and w.why == "turned in" and w.got == db.get[18329] and w.market == P.DBMarket[18329], "a turn-in: what its parts cost, what you said you get", w.cost, w.got)
    local was = db.get[18329]
    ok(W.SoldFor(18329, 420000) and db.get[18329] == 420000 and W.Worth(18329).got == 420000, "sold by hand: Flipper counts with that from now on")
    ok(not W.SoldFor(4304, 5) and db.get[4304] == nil and not W.SoldFor(18329, 0) and not W.SoldFor(18329), "nothing but a turn-in is kept")
    db.get[18329] = was
    ok(W.Worth(18332).cost == 140000 and W.Worth(18332).why == "paid" and W.Worth(18332).low == 150000, "bought: what you paid, the cheapest up")
    ok(W.Worth(12655).why == "made" and W.Worth(12655).cost == F.CraftCost(12655), "made: its parts")
    do -- what goes into one (Arn to the Shell: "mats for rapidity")
      local q, plan, by = W.Parts(18329), F.TurnPlan(18329, 1), {}
      ok(q.why == "turned in" and q.who == "Lorekeeper Lydros" and q.where == "Dire Maul" and q.name == "Arcanum of Rapidity" and #q.parts == 4, "a turn-in: who, where, its four parts", #q.parts)
      ok(q.cost == plan.each and q.buy == plan.spend, "what it costs and what is still to be bought: the app's own sums", q.cost, q.buy)
      for _, p in ipairs(q.parts) do by[p.id] = p end
      ok(by[12938].farm and not by[12938].price and by[14344].n == 2 and by[14344].price == F.BuyPrice(14344) and by[18332].paid == 140000 and by[18332].have == F.Stock(18332), "the Blood is farmed, the rest has its price, yours what you paid")
      local low, mkt = P.DBMinBuyout[14344], P.DBMarket[14344]
      P.DBMinBuyout[14344], P.DBMarket[14344] = nil, nil
      if not F.BuyPrice(14344) then ok(W.Parts(18329).buy == nil or F.Stock(14344) >= 2, "no price for a part: no sum that lies") end
      P.DBMinBuyout[14344], P.DBMarket[14344] = low, mkt
      local e, seen = W.Parts(12655), {}
      ok(e.why == "made" and e.prof == "Enchanting" and #e.parts == 2, "a craft: its parts")
      for _, g in ipairs(W.Goods()) do seen[g.id] = (seen[g.id] or 0) + 1 if g.id == 18329 then ok(g.name == "Arcanum of Rapidity", "by name") end end
      ok(seen[18329] == 1 and seen[18331] == 1 and seen[12655] == 1, "all it knows the parts of, each once")
      do -- every recipe the game has (Tools/PartsData.lua), and what is learned by watching
        local IN, n, bad, ench = NS.Intake, 0, 0, 0
        for _, g in ipairs(W.Goods()) do n = n + 1 if type(g.name) ~= "string" or g.name == "" then bad = bad + 1 end if g.id < 0 then ench = ench + 1 end end
        ok(n > 2000 and bad == 0 and ench > 100 and W.Goods() == W.Goods(), "every recipe, each with a name, made once", n .. " " .. bad .. " " .. ench)
        for id in pairs((IN.All())) do local q2 = W.Parts(id) if not (q2 and #q2.parts > 0 and q2.name ~= "" and q2.why == "made" or q2 and q2.mine) then bad = bad + 1 end end
        ok(bad == 0, "and each has its parts", bad)
        local c = W.Parts(-20034) ok(c.name == "Enchant Weapon - Crusader" and c.prof == "Enchanting" and c.parts[1].id == 14344 and c.parts[1].n == 4 and c.parts[2].id == 12811 and c.parts[2].name == "Righteous Orb" and not c.mine, "Crusader: four shards, two orbs", c.name)
        local a = W.Parts(8067) ok(a.makes == 200 and a.prof == "Engineering", "two hundred shots at a time", a.makes)
        do
          local lo, mk = P.DBMinBuyout[14344], P.DBMarket[14344]
          P.DBMinBuyout[14344], P.DBMarket[14344] = 11200, 10000 ok(W.Parts(-20034).parts[1].pct == 112 and W.Parts(-20034).parts[2].pct == nil, "against its usual price; nobody knows: nothing", W.Parts(-20034).parts[1].pct)
          P.VendorBuy = { [14344] = 5 } ok(W.Parts(-20034).parts[1].vendor and W.Parts(-20034).parts[1].pct == nil, "a vendor's price is always the usual one") P.VendorBuy = nil
          P.DBMinBuyout[14344], P.DBMarket[14344] = lo, mk
        end
        P.VendorBuy = { [8925] = 2000 } local v = W.Parts(13444) local vial for _, p in ipairs(v.parts) do if p.id == 8925 then vial = p end end
        ok(vial and vial.price == 2000 and vial.vendor, "a vial: the vendor's price", vial and vial.price) P.VendorBuy = nil
        -- a quest that takes things for one thing
        local keep, names = {}, { "GetQuestID", "GetNumQuestItems", "GetQuestItemLink", "GetQuestItemInfo", "GetNumQuestRewards", "GetNumQuestChoices", "GetMerchantNumItems", "GetMerchantItemCostInfo", "GetMerchantItemCostItem", "GetMerchantItemLink" }
        for _, k in ipairs(names) do keep[k] = rawget(G, k) or false end
        local takes, choices, quest = { { 11018, 10 }, { 11022, 1 } }, 0, 42
        G.GetQuestID = function() return quest end G.GetNumQuestItems = function() return #takes end G.GetNumQuestRewards = function() return 1 end G.GetNumQuestChoices = function() return choices end
        G.GetQuestItemLink = function(k, i) return "|Hitem:" .. (k == "required" and takes[i][1] or 99001) .. ":0|h[x]|h" end G.GetQuestItemInfo = function(_, i) return "x", 1, takes[i][2] end
        local see = function(ev) IN.watch:GetScript("OnEvent")(IN.watch, ev) end
        see("QUEST_COMPLETE") ok(W.Parts(99001) == nil, "what it takes was never seen: nothing learned")
        see("QUEST_PROGRESS") choices = 3 see("QUEST_COMPLETE") ok(W.Parts(99001) == nil, "a reward you choose: not the price of one thing")
        choices = 0 quest = 43 see("QUEST_COMPLETE") ok(W.Parts(99001) == nil, "another quest's window: no") quest = 42
        see("QUEST_COMPLETE") local s = W.Parts(99001) ok(s and s.why == "turned in" and s.mine and #s.parts == 2 and s.parts[1].id == 11018 and s.parts[1].n == 10, "handed in once: known from now on")
        local found for _, g in ipairs(W.Goods()) do found = found or g.id == 99001 end ok(found, "and it is among the goods at once")
        takes = { { 18335, 9 } } G.GetQuestItemLink = function(k) return "|Hitem:" .. (k == "required" and 18335 or 18329) .. "|h[x]|h" end see("QUEST_PROGRESS") see("QUEST_COMPLETE")
        ok(#W.Parts(18329).parts == 4 and db.swaps == nil, "what we know better stays")
        G.GetMerchantNumItems = function() return 3 end G.GetMerchantItemCostInfo = function(i) return i - 1 end G.GetMerchantItemLink = function(i) return "|Hitem:" .. 99100 + i .. "|h[x]|h" end
        G.GetMerchantItemCostItem = function(i, k) return 1, 5, (i == 2 or k == 1) and "|Hitem:20558|h[x]|h" or nil end
        see("MERCHANT_SHOW") ok(W.Parts(99101) == nil and W.Parts(99102).why == "swapped" and W.Parts(99102).parts[1].n == 5 and W.Parts(99103) == nil, "a vendor who takes things: known; gold only, or a cost that is no thing: not")
        local book = IN.Swaps() book[99001], book[99102] = nil, nil IN.goods = nil
        for _, k in ipairs(names) do G[k] = keep[k] or nil end
        -- looking things up
        local was, got = NS.AH.Search, nil NS.AH.Search = function(l) got = l return true, "game", 1 end
        local o, how, cnt = W.Seek({ 14344, -20034, 18335 }) ok(o and how == "game" and cnt == 1 and #got == 2 and got[1].id == 14344 and got[1].exact and got[2].words == "Pristine Black Diamond", "looked up by name, an enchant is no thing to look for") NS.AH.Search = was
        o, how = W.Seek({}) ok(o == false and how == "none", "nothing to look for")
      end
      ok(W.Parts(1) == nil and W.Parts("x") == nil and W.Parts() == nil, "nobody knows: nothing")
    end
    ok(W.Worth(1) == nil and W.Worth("x") == nil and W.Worth() == nil, "nobody knows: nothing, never a guess")
  end
  -- a price nobody knows; the pay down to nothing; Gold's list
  P.DBMinBuyout[18335], P.DBMarket[18335] = nil, nil fresh()
  ok(p.hero().big == "-" and p.hero().small == "SOME PRICES MISSING", "a price missing: no verdict", p.hero().small)
  G.IsShiftKeyDown = function() return true end
  for _ = 1, 4 do row("You get for one").less.fn() end fresh()
  G.IsShiftKeyDown = function() return false end
  ok(row("You get for one").right == "not set" and db.get[18329] == nil, "down to nothing = not set", row("You get for one").right)
  local inMake for id in pairs(F.TURNIN) do inMake = inMake or F.MAKE[id] end
  ok(not inMake, "never among what your loot can make (Gold walks that list)")
  G.BiSToolsAPI.NavTo, NS.Nav = keepNav, keepN
  db.goal, db.turns, db.get = 12655, nil, nil bags[18332], bags[18335] = nil, nil fresh()
  ok(rows()[1].right == "x10", "back to the bars: still 10", rows()[1].right)

  local keepT24 = G.TSM_API
  -- no TSM: no guesses
  G.TSM_API = nil fresh()
  ok(p.hero().big == "NO PRICES" and p.hero().small:find("AUCTIONATOR", 1, true), "no TSM: it says turn it on, or the other one")
  ok(#rows() > 0, "and the page still paints")
  do -- Auctionator: only without TSM, by its documented function (caller, item id -> copper or nil; it throws on anything else)
    local A = { [4304] = 480, [4291] = 460, [12359] = 1900, [11176] = 2500, [8195] = 9900, [12655] = 11000, [11175] = 18000, [11178] = 10000 }
    local asked = 0
    G.Auctionator = { API = { v1 = { GetAuctionPriceByItemID = function(who, id) assert(type(who) == "string" and type(id) == "number", "usage") asked = asked + 1 return A[id] end } } }
    fresh()
    ok(F.HasPrices() and F.BuyPrice(4304) == 480 and F.SellPrice(4304) == 480 and F.BuyPrice(1) == nil and F.Percent(4304) == nil, "its last price, no percent: it has no usual one")
    ok(p.hero().big ~= "NO PRICES" and p.hero().big ~= "-", "a verdict without TSM", p.hero().big)
    local b = p.boxes(1) ok(#b == 2 and b[2][1] == "SELLS FOR" and b[2][2] == "1g 10s", "no box that can only say -", b[2][2])
    local tip = row("Rugged Leather") or rows()[3] ok(tip.tip:find("Each: last seen at", 1, true) and not tip.tip:find("usual", 1, true), "the words say what it is", tip.tip)
    G.TSM_API = keepT24 asked = 0 fresh() ok(F.BuyPrice(4304) == 470 and F.SellPrice(1) == nil and asked == 0, "with TSM it is never asked") G.TSM_API = nil
    G.Auctionator.API.v1.GetAuctionPriceByItemID = function() error("theirs broke") end ok(F.BuyPrice(4304) == nil, "theirs breaks: no error of ours")
    G.Auctionator.API.v1 = {} ok(not F.HasScan() and F.BuyPrice(4304) == nil, "their function gone: no prices, no error") G.Auctionator = nil fresh()
  end
  -- secret values never throw
  G.TSM_API = { GetCustomPriceValue = function() return 1 end }
  local keepS = G.issecretvalue
  G.issecretvalue = function() return true end
  fresh()
  local fine = pcall(function() p.hero() p.rows(1) p.boxes(1) end)
  G.issecretvalue = keepS
  ok(fine, "every answer secret: nothing throws")

  G.TSM_API, G.IsPlayerSpell, G.C_Container, G.GetTime = keep.tsm, keep.ips, keep.ck, keep.gt
  G.ProfessionsFrame, G.C_TradeSkillUI, G.IsShiftKeyDown, F.said, G.TradeSkillFrame = keep.pf, keep.ts, keep.shift, keep.said, keepTSF
  db.goal, db.n = keep.goal, keep.n
end
