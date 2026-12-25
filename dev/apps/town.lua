-- dev/apps/town.lua - the town card (Tools/Town.lua, 23 Dec 2026): what there is to do, one card for all of it, the way to each, the shop where
-- nothing is spent without a press, the page, another addon's line.
return function(H)
  local ok, NS, R, fireAll, E = H.ok, H.NS, H.R, H.fireAll, _G
  local TN, N, Q, D = NS.Town, NS.Nav, NS.NavFind, BiSTheme.Deck
  local p, app = H.Page("town").page, H.Page("town")
  local names = { "GetTime", "GetServerTime", "InCombatLockdown", "C_Timer", "PlaySound", "IsInRaid", "UnitLevel", "UnitIsAFK", "GetCurrentKeyBoardFocus", "issecretvalue", "IsInInstance", "UnitOnTaxi", "UnitClass", "UnitName",
    "UnitFactionGroup", "IsPlayerSpell", "IsSpellKnown", "C_Item", "C_Container", "C_Traits", "C_Map", "C_QuestLog", "C_TaxiMap", "C_MerchantFrame", "HasNewMail", "GetLatestThreeSenders", "BUTTON_LAG_AUCTIONHOUSE", "GetSubZoneText", "GetRealZoneText", "GetMoney",
    "CanMerchantRepair", "GetRepairAllCost", "RepairAllItems", "GetMerchantNumItems", "GetMerchantItemID", "GetMerchantItemMaxStack", "BuyMerchantItem", "GetItemInfo", "GetItemCount" }
  local keep, on, D0, Q0, N0 = {}, {}, {}, {}, { Go = N.Go, trip = N.trip, Stop = N.Stop, Words = N.Words }
  for _, n in ipairs(names) do keep[n] = rawget(E, n) end
  for _, t in ipairs({ "deck", "nav", "consumes" }) do on[t] = R:Enabled(t) R:SetEnabled(t, true) end
  for _, k in ipairs({ "Gear", "Bags", "Moments" }) do D0[k] = D[k] end
  for _, k in ipairs({ "Lib", "Ready", "Start", "Things", "Sellers", "Sort", "Quest", "On", "Name", "Person", "Spot" }) do Q0[k] = Q[k] end
  local clock, combat, taxi, town, worst, free, later = 70000, false, false, false, 100, 30, {}
  local known, items, bags, mail, class, map, money = {}, {}, {}, false, "SHAMAN", 1454, 1000000
  E.GetTime = function() return clock end E.GetServerTime = function() return 4000000 + math.floor(clock) end
  E.InCombatLockdown = function() return combat end E.PlaySound = function() return true end E.issecretvalue = function() return false end
  E.IsInRaid = function() return false end E.UnitLevel = function() return 60 end E.UnitIsAFK = function() return false end E.GetCurrentKeyBoardFocus = function() end
  E.IsInInstance = function() return false, "none" end E.UnitOnTaxi = function() return taxi end
  E.UnitClass = function() return class, class, 7 end E.UnitFactionGroup = function() return "Horde", "Horde" end
  E.UnitName = function(u) return u == "npc" and "Smith Bob" or "Tester" end
  E.IsPlayerSpell = function(s) return known[s] == true end E.IsSpellKnown = E.IsPlayerSpell
  local NAME = { [17030] = "Ankh", [17029] = "Sacred Candle", [17028] = "Holy Candle", [17020] = "Arcane Powder" }
  E.C_Item = setmetatable({ GetItemCount = function(i) return items[i] or 0 end, GetItemNameByID = function(i) return NAME[i] end, GetItemIconByID = function() return 134400 end,
    GetItemInfo = function(i) return "grey", nil, 0, 1, 1, "", "", 20, "", 1, i == 901 and 0 or 50 end }, { __index = keep.C_Item })
  E.C_Container = setmetatable({ GetContainerNumSlots = function(b) return b == 0 and 16 or 0 end, GetContainerItemInfo = function(_, s) return bags[s] end,
    UseContainerItem = function(_, s) if not TN.at then error("used outside a shop") end bags.used = (bags.used or 0) + 1 bags[s] = nil end }, { __index = keep.C_Container })
  local traits = false
  E.C_Traits = { GetConfigIDByTreeID = function(t) return t == TN.TREE and 9 or nil end, GetNodeInfo = function(c, n) return c == 9 and n == TN.NODE and { activeRank = traits and 1 or 0 } or nil end }
  E.C_Map = setmetatable({ GetBestMapForUnit = function() return map end }, { __index = keep.C_Map })
  local quests, nodes = {}, {}
  E.C_QuestLog = setmetatable({ GetNumQuestLogEntries = function() return #quests end, GetInfo = function(i) return quests[i] end, ReadyForTurnIn = function(id) return id >= 700 end, IsComplete = function() return false end }, { __index = keep.C_QuestLog })
  E.C_TaxiMap = setmetatable({ GetTaxiNodesForMap = function() return nodes end }, { __index = keep.C_TaxiMap })
  E.HasNewMail = function() return mail end E.GetLatestThreeSenders = function() return "Horde Auction House" end E.BUTTON_LAG_AUCTIONHOUSE = "Auction House" E.GetSubZoneText = function() return "Valley of Strength" end E.GetRealZoneText = function() return "Orgrimmar" end E.GetMoney = function() return money end
  E.C_Timer = { After = function(s, fn) later[#later + 1] = { at = clock + s, fn = fn } end, NewTicker = keep.C_Timer and keep.C_Timer.NewTicker }
  D.Gear = function() return worst end D.Bags = function() return free, free, 60 end D.Moments = function() return { town = town } end
  local function tick()
    for i = #later, 1, -1 do local x = later[i] if x and x.at <= clock then table.remove(later, i) x.fn() end end
    local f = D.ringFrame if f and f:IsShown() then f:GetScript("OnUpdate")(f, 0.1) end
  end
  local function pass(s) local till = clock + s while clock < till - 1e-6 do clock = clock + 0.1 tick() end end
  local function find(id) for _, x in ipairs((D.NotifyList())) do if x.id == id then return x end end end
  local function up() return D.ring and not D.ringSaid and D.ring or nil end
  local function clean() D.RingClear() pass(3) D.notes, D.noteWait, D.noteShown, D.noteHeld = {}, {}, {}, {} D.Mine().past, D.Mine().seen, D.Store().notify = {}, {}, nil end
  local function has(key) for _, t in ipairs(TN.List()) do if t.key == key then return t end end end
  local function row(words) for _, r in ipairs(p.rows(1)) do if r.text == words then return r end end end

  -- NAV as a stand-in: places at a distance, a trip that is on
  local went, stopped, far, ready = {}, nil, { repair = 90, mailbox = 40, vendor = 60, bank = 200 }, true
  Q.Lib = function() return {} end Q.Ready = function() return ready end Q.Start = function(done) Q.later = done return true end Q.Sort = function() end
  Q.Things = function(w) return far[w] and { { key = w, title = w, kind = "list", people = { { key = w .. 1, title = w, kind = "place", spots = { { d = far[w] } } } } } } or {} end
  Q.Sellers = function(i) return i == 17030 and { { key = "ankh", title = "Reagents", kind = "place", spots = { { d = 20 } } } } or {} end
  N.Go = function(t) went[#went + 1] = t.title N.trip = { thing = t } return true end
  N.Stop = function(w) stopped = w or true N.trip = nil end N.Words = function() end

  BiSTheme.DECK_LOGIN = true NS.Notices.due = nil TN.round, TN.trip, TN.at, TN.kept = nil, nil, nil, {} TN.DB().off, TN.DB().keep = {}, {}
  D.page = "home" D.Hide() clean() pass(10) clean()

  -- WHAT IT SEES
  ok(not TN.ev:GetScript("OnUpdate"), "no ticker")
  town = true ok(TN.Here() and TN.Name() == "Orgrimmar", "in a city", TN.Name()) map = 1411 ok(TN.Name() == "Valley of Strength", "a village by its own name") map = 1454
  taxi = true ok(not TN.Here(), "over it on a flight: not there") taxi = false
  ok(#TN.List() == 0, "nothing to do", TN.List()[1] and TN.List()[1].title)
  worst = 61 ok(not has("repair"), "61%: fine") worst = 60 ok(has("repair").number == "60%", "60%: repair") worst = 100
  mail = true ok(has("mail"), "mail") mail = false
  free = 7 ok(not has("sell"), "room") free = 6 ok(has("sell").title == "Make room" and has("sell").number == "6", "little room") free = 1 ok(has("sell").line == "slot free", "one slot") free = 30
  for i = 1, 8 do bags[i] = { itemID = 900, quality = 0, stackCount = 2 } end ok(has("sell").title == "Sell 8 greys", "eight greys")
  bags[8] = nil ok(not has("sell"), "seven: not worth the walk")
  bags[8] = { itemID = 901, quality = 0, stackCount = 1 } bags[9] = { itemID = 902, quality = 1, stackCount = 1 } bags[10] = { itemID = 903, quality = 0, stackCount = 1, hasNoValue = true } bags[11] = { itemID = 904, quality = 0, stackCount = 1, isLocked = true }
  local _, n, worth = TN.Greys() ok(n == 7 and worth == 700, "no price, white, worthless, locked: not greys to sell", n .. " " .. worth) bags = {}

  -- REAGENTS
  ok(#TN.Keeps() == 0, "a spell you do not know asks for nothing") known[20608] = true
  local k = TN.Keeps()[1] ok(#TN.Keeps() == 1 and k.name == "Ankh" and k.want == 10, "Reincarnation: Ankhs")
  items[17030] = 4 ok(not has("keep17030"), "four of ten: fine") items[17030] = 3 ok(has("keep17030") and has("keep17030").number == "3", "three: ask")
  TN.Keep(17030, -1) ok(TN.Keeps()[1].want == 5 and not has("keep17030"), "you want five") TN.Keep(17030, -1) TN.Keep(17030, -1) items[17030] = 0 ok(TN.Keeps()[1].want == 0 and not has("keep17030"), "0 = never") TN.DB().keep = {}
  traits = true ok(TN.Keeps()[1].want == 0 and not has("keep17030"), "Reagent Economy: no Ankhs either") traits = false
  class = "PRIEST" known = { [21562] = true } ok(#TN.Keeps() == 1 and TN.Keeps()[1].item == 17028, "Prayer of Fortitude 1: Holy Candles") known[21564] = true ok(#TN.Keeps() == 1 and TN.Keeps()[1].item == 17029, "rank 2: Sacred ones only")
  for _, r in ipairs(TN.REAGENTS) do ok(type(r[2]) == "number" and r[3] % r[4] == 0 and #r[5] > 0, "a reagent line is whole", r[2]) end
  class = "SHAMAN" ok(#TN.Keeps() == 0, "another class's spells ask for nothing")
  known, items = {}, {}

  -- QUESTS
  quests = { { isHeader = true, title = "Orgrimmar", questID = 709 }, { questID = 701, title = "Bring it" }, { questID = 702, title = "Kill it" }, { questID = 5, title = "Not done" }, { questID = 703, title = "Elsewhere" } }
  local asked = 0
  Q.Quest = function(id, f) asked = asked + 1 return f == "finishedBy" and { id == 703 and { 60 } or { 50, 51 } } or nil end Q.On = function(npc, m) return npc == 50 and m == 1454 end
  Q.Name = function() return "Thrall" end Q.Person = function(id) return { key = "n" .. id, title = "Thrall", kind = "place", spots = { { d = 10 } } } end
  TN.enders = {} ok(has("quest50") and has("quest50").title == "Thrall" and has("quest50").line == "2 quests to hand in" and not has("quest60"), "two quests, one person here; the third is elsewhere") ok(asked == 3, "each asked once", asked) quests = {}
  Q.Quest = function() error("broken") end quests = { { questID = 704, title = "x" } } TN.said = true worst = 10 ok(has("repair"), "one look breaks: the others still say theirs") worst, quests = 100, {}

  -- FLIGHT POINTS
  Q.Spot = function(_, x, y) return { d = 70, x = x, y = y } end
  nodes = { { nodeID = 1, name = "Orgrimmar, Durotar", isUndiscovered = true, faction = 1, position = { x = 0.4, y = 0.6 } }, { nodeID = 2, name = "Theirs", isUndiscovered = true, faction = 2, position = { x = 0, y = 0 } }, { nodeID = 3, name = "Known", isUndiscovered = false, faction = 1, position = { x = 0, y = 0 } } }
  ok(#TN.List() == 1 and has("fly1").line == "Orgrimmar" and TN.Place(has("fly1")).d == 70, "yours that you do not know; not theirs, not known ones", #TN.List()) nodes = {}

  -- OFF, AS IT STARTS: the notes speak as before
  ok(not R:Enabled("town") or true, "") R:SetEnabled("town", false) worst = 20 fireAll("UPDATE_INVENTORY_DURABILITY") pass(3) ok(find("repair") and not find("town"), "the tool off: the old note") R:SetEnabled("town", true)
  -- ONE THING = its own card; several = one card
  fireAll("PLAYER_UPDATE_RESTING") pass(3) ok(find("town") and find("town").title == "Repair" and find("town").yes.word == "GO" and not find("repair"), "the town speaks for it: one note, not two", find("town") and find("town").title)
  mail, free = true, 2 known[20608] = true for _ = 1, 20 do fireAll("UPDATE_PENDING_MAIL") end pass(3)
  local t = find("town") ok(t.title == "4 things in Orgrimmar" and t.line == "Repair, Ankh, Bags full, Auction gold" and t.yes.word == "SHOW ME" and #D.NotifyList() == 1, "four things, one card", t.title .. " / " .. t.line)
  pass(7) ok(up() and up().title == "4 things in Orgrimmar" and up().row[1].word == "SHOW ME", "and it comes up", up() and up().title)
  pass(1) D.RingRow(1) ok(D.page == "BiSTools:tool-town", "SHOW ME: the page")
  ok(p.title() == "Orgrimmar" and p.kicker() == "4 TO DO" and app.badge() == 4, "its head", p.kicker()) ok(row("Ankh").right == "20 yd" and row("Auction gold").right == "40 yd" and row("Repair").sub == "your worst piece 20%" and row("Ankh").sub == "you have 0, you want 10", "how far", row("Ankh").right)
  R:SetEnabled("nav", false) ok(not TN.CanGo() and row("Repair").act == nil and row("The way there").act.word == "NAV" and p.big() == nil, "no Nav: said, no dead key")
  row("The way there").act.fn() ok(D.page == D.STORE and D.storeS.at == "set:BiSTools:nav", "its key: Nav's page in the store", D.page) D.StoreEnd() R:SetEnabled("nav", true)
  do local kl = Q.Lib Q.Lib = function() end
    ok(row("Repair").act == nil and row("The way there").act.fn == NS.Data.Open and row("Quests to hand in").sub == "Needs QuestieDB" and p.big() == nil, "no Questie: the same, and where to get it") Q.Lib = kl
    ok(not row("The way there") and row("Quests to hand in").sub ~= "Needs QuestieDB", "with both: neither is said") end
  local order = {} for _, r in ipairs(p.rows(1)) do if r.card == "todo" and not r.head then order[#order + 1] = r.text end end ok(table.concat(order, ", ") == "Ankh, Auction gold, Make room, Repair", "nearest first", table.concat(order, ", "))
  town = false fireAll("PLAYER_UPDATE_RESTING") pass(3) ok(not find("town") and find("repair") and p.kicker() == "NOT IN A TOWN", "out of town: the note of old") town = true fireAll("PLAYER_UPDATE_RESTING") pass(3) ok(find("town") and not find("repair"), "and back")
  D.SetNotifyLevel("town", "off") fireAll("PLAYER_UPDATE_RESTING") pass(3) ok(not find("town") and find("repair"), "In a town off: as before") D.SetNotifyLevel("town", "card") fireAll("PLAYER_UPDATE_RESTING") pass(3)

  -- RIGHT-CLICK PUTS ONE AWAY
  do
    local realTime, wall = rawget(E, "time"), 1000000 E.time = function() return wall end
    local names = function() local o = {} for _, r in ipairs(p.rows(1)) do if r.card == "todo" and not r.head then o[#o + 1] = r.text end end return table.concat(o, ", ") end
    fireAll("PLAYER_UPDATE_RESTING") pass(12)
    row("Auction gold").gone() ok(names() == "Ankh, Make room, Repair, 1 put away" and p.kicker() == "3 TO DO" and p.big().word == "TAKE ME TO ALL 3" and app.badge() == 3, "one put away: off the list, counted no more", names())
    ok(find("town").title == "3 things in Orgrimmar", "off the card too", find("town").title)
    mail = false fireAll("UPDATE_PENDING_MAIL") pass(3) mail = true fireAll("UPDATE_PENDING_MAIL") pass(3) ok(row("Auction gold"), "read, and there is other mail: said again")
    do local w0, m = NS.Mail.Waits, "g1" NS.Mail.Waits = function() return 100, m end TN.Say() row("Auction gold").gone() TN.Say() ok(not row("Auction gold"), "put away") m = "g2" TN.Say() ok(row("Auction gold"), "more gold came: news again")
      D.NotifyDone("town", "away") TN.Say() ok(not find("town"), "the card put away") m = "g3" TN.Say() ok(find("town"), "more gold: the card again") NS.Mail.Waits = w0 TN.Say() end
    row("Repair").gone() row("Ankh").gone() worst = 19 fireAll("UPDATE_INVENTORY_DURABILITY") pass(3) ok(names() == "Auction gold, Make room, 2 put away", "a little more worn: still away", names())
    row("2 put away").act.fn() ok(names() == "Ankh, Auction gold, Make room, Repair", "SHOW: all back", names()) worst = 20
    row("Repair").gone() town = false fireAll("PLAYER_UPDATE_RESTING") pass(3) wall = wall + 60 town = true fireAll("PLAYER_UPDATE_RESTING") pass(3) ok(not row("Repair"), "round the corner and back: the same visit")
    town = false fireAll("PLAYER_UPDATE_RESTING") pass(3) wall = wall + 400 fireAll("PLAYER_UPDATE_RESTING") pass(3) wall = wall + 400 town = true fireAll("PLAYER_UPDATE_RESTING") pass(3) ok(row("Repair"), "away for a while: a new visit")
    row("Repair").gone() wall = wall + TN.GONE + 1 fireAll("PLAYER_UPDATE_RESTING") pass(3) ok(row("Repair"), "hours later: again")
    -- just logged in: the game does not know your mail yet
    row("Auction gold").gone() TN.first = nil mail = false fireAll("UPDATE_PENDING_MAIL") pass(3) mail = true fireAll("UPDATE_PENDING_MAIL") pass(3) ok(not row("Auction gold"), "just logged in, no mail for a moment: still away") TN.Back()
    nodes = { { nodeID = 9, name = "Here, Durotar", isUndiscovered = true, faction = 1, position = { x = 0.4, y = 0.6 } } } row("New flight point").gone() nodes = {} pass(12) fireAll("PLAYER_UPDATE_RESTING") pass(3) ok(TN.Gone().fly9 and TN.Gone().fly9.look == "flight", "a flight point put away, off this map for a moment: still away") TN.Back()
    -- a quest's taker is off this map for a moment
    TN.Gone().quest50 = { at = wall, look = "quests" } TN.Gone().bad = 5 pass(12) fireAll("PLAYER_UPDATE_RESTING") pass(3) ok(TN.Gone().quest50 and not TN.Gone().bad, "a quest not in sight: still away") TN.Back()
    -- all away: the card goes; on the way to one: the next one
    for _, w in ipairs({ "Ankh", "Repair", "Make room", "Auction gold" }) do row(w).gone() end ok(not find("town") and p.kicker() == "ALL DONE" and names() == "4 put away" and row("Nothing to do here"), "all away: no card", names()) TN.Back()
    went, TN.kept = {}, {} TN.Round() ok(went[1] == "Reagents", "", went[1]) row("Ankh").gone() ok(TN.round and went[2] == "mailbox", "the one you were on the way to: on to the next", went[2])
    D.SetNotifyLevel("town", "off") row("Auction gold").gone() ok(went[3] == "vendor", "without the card too", went[3]) D.SetNotifyLevel("town", "card") TN.End() N.trip = nil TN.Back() pass(3) went, TN.kept, stopped = {}, {}, nil
    E.time = realTime
  end

  -- GO, AND ALL OF IT
  row("Repair").act.fn() ok(went[#went] == "repair" and D.page == "BiSTools:tool-nav", "GO: one", went[#went]) went = {} N.trip = nil
  ok(p.big().word == "TAKE ME TO ALL 4", "all of it", p.big().word) p.big().fn() ok(went[1] == "Reagents" and TN.round and p.big().word == "NEXT ONE" and row("Ankh").sub == "on the way", "the nearest first", went[1])
  D.page = "home" items[17030] = 10 fireAll("BAG_UPDATE_DELAYED") pass(3) ok(went[2] == "mailbox" and #went == 2, "bought: on to the next nearest", went[2]) ok(D.page == "home", "without taking the phone's page")
  fireAll("BAG_UPDATE_DELAYED") pass(3) ok(#went == 2, "nothing done: nothing new") p.big().fn() ok(went[3] == "vendor", "NEXT ONE: that one is left out", went[3])
  free = 30 fireAll("BAG_UPDATE_DELAYED") pass(3) ok(went[4] == "repair", "the last one") worst = 100 fireAll("UPDATE_INVENTORY_DURABILITY") pass(3) ok(not TN.round and stopped == "All done here" and #went == 4, "done: it says so", tostring(stopped))
  worst, free, stopped = 20, 2, nil TN.kept = {} p.big().fn() N.trip = { thing = { title = "my own" } } fireAll("BAG_UPDATE_DELAYED") pass(3) ok(not TN.round and stopped == nil and N.trip.thing.title == "my own", "you go somewhere else: the round is over, your trip stays")
  TN.kept = {} TN.Round() N.trip.state = "here" N.trip = nil fireAll("BAG_UPDATE_DELAYED") pass(3) ok(TN.round, "DONE pressed in Nav at the vendor: the round waits for the deed") TN.End()
  TN.kept = {} TN.Round() N.trip = nil fireAll("BAG_UPDATE_DELAYED") pass(3) ok(not TN.round, "END pressed on the way: over")
  TN.kept = {} TN.Round() town = false fireAll("PLAYER_UPDATE_RESTING") pass(3) ok(not TN.round, "out of the town: over") town = true
  -- done at an open shop: on when it is shut
  TN.kept, went = {}, {} TN.Round() local was = went[1] ok(was == "mailbox" or was == "vendor", "", was) TN.at = {} mail = false free = 30 fireAll("UPDATE_PENDING_MAIL") pass(3) ok(TN.round and TN.round.wait and #went == 1, "the shop is open: it waits", #went) fireAll("MERCHANT_CLOSED") ok(went[2] == "repair", "shut: on to the next", went[2]) TN.End() mail, free = true, 2
  TN.kept = {} TN.Round() p.keys()[1].fn() ok(not TN.round and stopped and #p.keys() == 0, "END") N.trip = nil
  ready = false went, TN.kept = {}, {} TN.Round() ok(#went == 0, "the names are being read: a moment") ready = true Q.later() ok(#went == 1, "then off") TN.End() N.trip = nil
  mail, free, worst = false, 30, 100 fireAll("UPDATE_PENDING_MAIL") pass(3) ok(not find("town") and p.kicker() == "ALL DONE" and row("Nothing to do here"), "all done") D.page = "home" D.Hide() clean()

  -- THE SHOP: nothing without a press
  local spent = { repair = 0, buy = {}, junk = 0 }
  local cost, stock = 12000, { { id = 17030, price = 2000, stackCount = 1, max = 5, avail = -1 }, { id = 1, price = 5, stackCount = 1, max = 20, avail = -1 } }
  E.CanMerchantRepair = function() return true end E.GetRepairAllCost = function() return cost, cost > 0 end E.RepairAllItems = function(guild) ok(not guild, "never the guild's gold") spent.repair = spent.repair + 1 cost = 0 end
  E.C_MerchantFrame = { GetItemInfo = function(i) local s = stock[i] return { name = "x", price = s.price, stackCount = s.stackCount, numAvailable = s.avail, isPurchasable = true, hasExtendedCost = s.ext or false } end,
    IsSellAllJunkEnabled = function() return false end, SellAllJunkItems = function() spent.junk = spent.junk + 1 end }
  E.GetMerchantNumItems = function() return #stock end E.GetMerchantItemID = function(i) return stock[i] and stock[i].id end E.GetMerchantItemMaxStack = function(i) return stock[i].max end
  E.BuyMerchantItem = function(i, q) if q > stock[i].max then error("more than a stack") end spent.buy[#spent.buy + 1] = q items[stock[i].id] = (items[stock[i].id] or 0) + q end
  local function sum() local a = 0 for _, q in ipairs(spent.buy) do a = a + q end return a end
  local function none() return spent.repair == 0 and #spent.buy == 0 and spent.junk == 0 and not bags.used end
  items[17030] = 3 for i = 1, 3 do bags[i] = { itemID = 900, quality = 0, stackCount = 2 } end
  ok(#TN.Offers() == 0, "no shop open: no offers")
  fireAll("MERCHANT_SHOW") ok(not up(), "a breath: another addon goes first") pass(1)
  ok(up() and up().id == "shop" and up().title == "Smith Bob" and up().need == "Sell 3 greys +3s, Repair everything 1g 20s, Buy 7 Ankh 1g 40s" and up().number == "2g 60s", "what it can do and what it costs", up() and up().need)
  ok(none(), "nothing spent by opening it") pass(10) ok(none() and up(), "nor by waiting")
  D.RingRow(1) ok(spent.repair == 1 and sum() == 7 and #spent.buy == 2 and bags.used == 3, "DO ALL: seven Ankhs in stacks of five and two", sum()) ok(D.ringSaid == "Sold 3, repaired, 7 Ankh", "it says what it did", tostring(D.ringSaid))
  pass(5) fireAll("BAG_UPDATE_DELAYED") pass(3) ok(not D.ring and #TN.Offers() == 0, "and is gone")
  fireAll("MERCHANT_CLOSED") spent = { repair = 0, buy = {}, junk = 0 } bags = {} ok(not TN.at, "closed")
  -- what it says stays to be read, though the server has not caught up
  cost, items[17030] = 5000, 10 fireAll("MERCHANT_SHOW") pass(2) E.RepairAllItems = function() spent.repair = spent.repair + 1 end D.RingRow(1) local said = D.ringSaid TN.Shop("again") ok(said and D.ringSaid == said and spent.repair == 1, "its words stay", tostring(D.ringSaid)) pass(5) ok(not up(), "and no second card behind them")
  E.RepairAllItems = function(guild) ok(not guild, "never the guild's gold") spent.repair = spent.repair + 1 cost = 0 end fireAll("MERCHANT_CLOSED") pass(4) spent.repair = 0
  -- the bags moved under it: only a grey is ever sold, and only the one it saw
  for i = 1, 2 do bags[i] = { itemID = 900, quality = 0, stackCount = 1 } end cost = 0 fireAll("MERCHANT_SHOW") pass(1) local sell = TN.Offers()[1] ok(sell.key == "sell", "") bags[1], bags[2] = { itemID = 18332, quality = 4, stackCount = 1 }, { itemID = 900, quality = 2, stackCount = 1 }
  sell.run() ok(not bags.used, "another item in that slot: left alone", bags.used) for i = 1, 2 do bags[i] = { itemID = 900, quality = 0, stackCount = 1 } end sell = TN.Offers()[1] TN.at = nil sell.run() ok(not bags.used, "the shop is shut: nothing is used") fireAll("MERCHANT_CLOSED") pass(4) bags = {}
  -- someone else repairs first
  cost, items[17030] = 5000, 10 fireAll("MERCHANT_SHOW") cost = 0 pass(1) ok(not up(), "already done by another addon: nothing to ask") fireAll("MERCHANT_CLOSED") pass(1)
  -- opened and shut at once
  cost = 5000 fireAll("MERCHANT_SHOW") fireAll("MERCHANT_CLOSED") pass(2) ok(not up() and none(), "shut before it looked: nothing")
  -- the price went up under the button
  fireAll("MERCHANT_SHOW") pass(2) ok(up() and up().row[1].word == "REPAIR" and up().number == "50s", "one thing: its own word", up() and up().number) cost = 9000 D.RingRow(1) ok(none() and up() and up().head == "The price changed" and up().number == "90s", "dearer than shown: nothing spent, the card stands there with the new price", up() and up().head) D.RingRow(1) ok(spent.repair == 1, "that one pressed: paid") spent.repair, cost = 0, 9000 fireAll("MERCHANT_CLOSED") pass(4)
  -- not enough gold
  money = 100 fireAll("MERCHANT_SHOW") pass(2) D.RingRow(1) ok(none() and tostring(D.ringSaid):find("short", 1, true), "too poor: said", tostring(D.ringSaid)) money = 1000000 fireAll("MERCHANT_CLOSED") pass(4)
  -- a fight
  fireAll("MERCHANT_SHOW") pass(2) combat = true ok(TN.Do(nil, 99999) == "Not now" and none(), "not in a fight") combat = false
  -- NO, and it does not come back this visit
  D.RingRow(3) pass(4) fireAll("BAG_UPDATE_DELAYED") pass(3) ok(not up() and none(), "NO: not asked again here")
  D.page = "BiSTools:tool-town" D.Show() ok(p.kicker() == "AT THE SHOP" and row("Repair everything").act.word == "REPAIR" and row("Repair everything").right == "90s", "the page still has it", row("Repair everything").right)
  mail, worst = true, 20 ok(p.big() == nil and not row("To do") and not row("Auction gold"), "one thing: its own key is enough, and only the shop") mail, worst = false, 100
  local r1 = row("Repair everything") cost = 9400 r1.act.fn() ok(none() and row("The price changed: look again"), "dearer than the row said: nothing") cost = 9000 D.RingDrop("shop") items[17030] = 3 ok(p.big().word == "DO ALL  2g 30s", "two: all of it, with the price", p.big().word)
  local all = p.big() cost = 9500 all.fn() ok(none() and row("The price changed: look again"), "dearer than the key said: nothing") items[17030] = 10
  cost = 9100 row("Repair everything").act.fn() ok(spent.repair == 1, "the page's press: the price it was painted with is what counts", spent.repair) fireAll("MERCHANT_CLOSED") pass(1)
  -- odd shops
  cost, items[17030] = 0, 0 stock[1].avail = 2 fireAll("MERCHANT_SHOW") pass(1) ok(TN.Offers()[1].title == "Buy 2 Ankh", "only two left", TN.Offers()[1].title) stock[1].avail = 0 ok(#TN.Offers() == 0, "sold out") stock[1].avail = -1
  stock[1].ext = true ok(#TN.Offers() == 0, "for tokens: never") stock[1].ext = nil free = 1 ok(TN.Offers()[1].title == "Buy 5 Ankh", "one slot: one stack", TN.Offers()[1].title) free = 0 ok(#TN.Offers() == 0, "no slot: none") free = 30
  local o = TN.Offers()[1] stock[1], stock[2] = stock[2], stock[1] spent.buy = {} ok(o.run() == false and #spent.buy == 0, "the shop's page turned: it buys nothing wrong") stock[1], stock[2] = stock[2], stock[1]
  stock[1].stackCount, stock[1].max, stock[1].price = 5, 1, 10000 o = TN.Offers()[1] ok(o.title == "Buy 10 Ankh" and o.cost == 20000, "sold by the five", o.title .. " " .. o.cost)
  fireAll("MERCHANT_CLOSED") pass(4) D.page = "home" D.Hide() clean()

  -- THE PAGE'S SWITCHES, ANOTHER ADDON
  mail, items[17030] = true, 10 TN.Switch("mail", false) ok(not has("mail") and row("Mail").sw == false, "Mail off") TN.Switch("mail", true) ok(has("mail"), "and on")
  local A = BiSToolsAPI
  ok(A.version >= 14 and not A.TownThing("x", { name = "x" }) and A.TownThing("orders", { name = "My Orders", look = function() return { title = "Pick up your orders", number = 2, words = "auction house" } end }), "a line of another addon")
  ok(A.TownThing("bad", { name = "Bad", look = function() error("x") end }) and #A.TownList() == 2 and A.TownList()[2].number == "2", "on the list; a broken one harms nobody", #A.TownList())
  Q.Sellers = function() return { { key = "z", title = "z", kind = "place", spots = { { d = 1 } } } } end A.TownThing("near", { name = "Near", look = function() return { title = "Near", item = 5 } end }) TN.kept = {} ok(TN.Place(TN.List()[4] or TN.List()[3]).d == 1 and TN.Nearest(TN.List()).key == "mail", "never a stop of the round", TN.Nearest(TN.List()).key)
  clean() TN.Say() ok(find("town").title == "Auction gold" and p.kicker() == "1 TO DO", "never on the card", find("town").title) town = false ok(A.TownList() == nil, "nowhere: nil") town = true
  for i = #TN.looks, 1, -1 do if TN.looks[i].guest then table.remove(TN.looks, i) end end

  -- the page drawn, every size
  worst, free, items[17030] = 20, 2, 0 H.Paint("town") fireAll("MERCHANT_SHOW") pass(1) H.Paint("town") fireAll("MERCHANT_CLOSED")
  -- what a look costs
  R:SetEnabled("town", false) ok(not find("town") and not TN.round, "off: nothing left")
  clean() TN.round, TN.trip, TN.at, TN.kept, TN.enders, TN.did = nil, nil, nil, {}, {}, nil TN.DB().off, TN.DB().keep = {}, {}
  for k, v in pairs(Q0) do Q[k] = v end Q.later = nil for k, v in pairs(N0) do N[k] = v end N.trip = N0.trip
  for k, v in pairs(D0) do D[k] = v end for t, v in pairs(on) do R:SetEnabled(t, v) end
  D.page = "home" D.Hide() for _, n in ipairs(names) do E[n] = keep[n] end
end
