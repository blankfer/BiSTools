-- dev/apps/gold.lua - the gold app (22 Dec 2026, built overnight): a run recorded by bag counts (not chat), a merchant's goods not
-- a pickup, a destroy counted only when the game's own popup came first, coin, out and back in = the same run, a reset = the next
-- entry is new and the first run gets its cycle, values (auction / vendor / disenchant, bound never auctioned), gold an hour after
-- one reset, the 5-an-hour count, the journal (ForeverDungeonJournal's DB read, never shipped) as a guess, above your level hidden,
-- SKIP to the bottom, SELL IT groups and FLIP to Flipper, "too many instances", every answer hidden, and the cost of a look.
return function(H)
  local ok, NS, R, W, fireAll = H.ok, H.NS, H.R, H.W, H.fireAll
  local G = NS.Gold
  local F = NS.Flipper
  local def = H.Page("gold")
  local p = def.page
  local db = G.DB()
  local E = _G
  local names = { "C_Container", "C_Item", "GetServerTime", "IsInInstance", "GetInstanceInfo", "GetMoney", "GetCursorInfo",
    "DeleteCursorItem", "ItemLocation", "GetInventoryItemID", "C_Spell", "TSM_API", "IsPlayerSpell", "UnitLevel", "ForeverDungeonJournal_NS", "issecretvalue", "GetItemInfo" }
  local keep = { runs = db.runs, cur = db.cur, skip = db.skip, entries = db.entries, capped = db.capped, hooked = G.hooked, said = G.said }
  for _, n in ipairs(names) do keep[n] = rawget(E, n) end
  local flipDB = R:DBFor(R:Get("flip"))
  local keepGoal, keepN, keepFlipOn = flipDB.goal, flipDB.n, R:Enabled("flip")

  -- THE CLIENT: a clock, bags (slot -> { id, n }), money, where you are, a cursor
  local clock = 2000000
  E.GetServerTime = function() return clock end
  local slots = {}
  local made, worn, guids = 0, {}, true                      -- (every piece its own GUID, as the client gives them; worn = slot -> piece)
  local stacks
  local function put(id, n) for s = 1, 16 do if not slots[s] then made = made + 1 slots[s] = { id = id, n = n, guid = "Item-1-0-" .. made } return s end end end
  local function add(id, n)
    for _, x in pairs(slots) do if x.id == id and stacks(id) then x.n = x.n + n return end end
    put(id, n)
  end
  E.C_Container = {
    GetContainerNumSlots = function(bag) return bag == 0 and 16 or 0 end,
    GetContainerItemInfo = function(bag, s) local x = bag == 0 and slots[s] if not x then return nil end return { itemID = x.id, stackCount = x.n } end,
    PickupContainerItem = function() end,
  }
  local cursor
  E.GetCursorInfo = function() if cursor then return "item", cursor end end
  E.DeleteCursorItem = function()
    for s, x in pairs(slots) do if x.id == cursor then slots[s] = nil break end end
    cursor = nil
  end
  local money = 100000
  E.GetMoney = function() return money end
  local inside, map, place = false, nil, nil
  E.IsInInstance = function() return inside, inside and "party" or "none" end
  E.GetInstanceInfo = function() return place or "Orgrimmar", inside and "party" or "none", 1, "", 5, 0, false, map, 5 end
  local level = 40
  E.UnitLevel = function() return level end
  -- items: name, quality, min level, vendor price, class (2 weapon / 4 armor / 7 trade goods / 15 misc), bind (1 = on pickup)
  local items = {
    [4304] = { "Thick Leather", 1, 0, 150, 7 },
    [4338] = { "Mageweave Cloth", 1, 0, 25, 7 },
    [6907] = { "Tortoise Armor", 3, 22, 2000, 4, 1 },          -- bound when picked up: never auctioned
    [6908] = { "Ghamoo-ra's Bind", 3, 22, 1500, 4 },
    [9001] = { "Murky Green Belt", 2, 20, 300, 4 },
    [9002] = { "Broken Fang", 0, 0, 40, 15 },
    [273141] = { "Blueprint: Fishing Rack", 2, 20, 0, 9 },
    [7001] = { "Deep Gem", 3, 45, 5000, 4 },                    -- a deep dungeon's: above your level
  }
  local function info(id)
    local x = items[id]
    if not x then return nil end
    return x[1], "link", x[2], 25, x[3], "", "", 1, "", 0, x[4], x[5], 0, x[6] or 0
  end
  function stacks(id) local x = items[id] return not (x and G.GEAR[x[5]]) end
  E.ItemLocation = { CreateFromBagAndSlot = function(_, b, s) return { b = b, s = s } end, CreateFromEquipmentSlot = function(_, s) return { e = s } end }
  E.GetInventoryItemID = function(_, s) return worn[s] and worn[s].id end
  E.C_Item = setmetatable({ GetItemInfo = info,
    GetItemInfoInstant = function(id) local x = items[id] if x then return id, "", "", "", 1, x[5], 0 end end,
    GetItemGUID = function(l) local x = l.e and worn[l.e] or l.b == 0 and slots[l.s] if not x then error("no item there") end return guids and x.guid or nil end },
    { __index = keep.C_Item })
  G.classes, G.settle, G.seen, G.known = nil, nil, nil, nil
  -- TSM as it answers (copper); sold a day; Destroy = what disenchanting gives
  local tsm = {
    DBMarket = { [4304] = 600, [4338] = 900, [6907] = 90000, [6908] = 40000, [9001] = 2000, [273141] = 250000, [7001] = 80000 },
    DBRegionSoldPerDay = { [4304] = 50, [4338] = 80, [6907] = 3, [6908] = 2, [9001] = 0.1, [273141] = 4, [7001] = 1 },
    Destroy = { [9001] = 3500, [6908] = 30000, [6907] = 20000 },
  }
  E.TSM_API = { GetCustomPriceValue = function(src, s)
    local id = tonumber(tostring(s):match("^i:(%d+)$"))
    local v = tsm[src] and id and tsm[src][id]
    if v == nil then return nil, "no value" end
    return v
  end }
  local enchanter = false
  E.IsPlayerSpell = function(id) return id == F.DISENCHANT and enchanter end
  local function step(s) clock = clock + (s or 1) G.vals = nil G.dirty = true end
  local function go(where, mapId)
    inside, place, map = where ~= nil, where, mapId
    fireAll("PLAYER_ENTERING_WORLD")
  end
  local function loot(id, n) add(id, n) fireAll("BAG_UPDATE_DELAYED") end
  local function rows() return p.rows(1) end
  local function row(text) for _, r in ipairs(rows()) do if r.text and r.text:find(text, 1, true) then return r end end end

  db.runs, db.cur, db.skip, db.entries, db.capped, G.said, G.est, G.stats, G.statsAt, G.vals = {}, nil, {}, {}, nil, nil, nil, nil, nil, nil
  G.hooked = nil                                     -- (the hooks go on THIS client's functions: an earlier paint hooked the suite's)
  R:SetEnabled("gold", false) R:SetEnabled("gold", true)
  ok(G.on, "the app on: it listens")

  -- outside: nothing
  go(nil)
  ok(db.cur == nil, "outside: no run")
  loot(4304, 5)
  ok(db.cur == nil, "a pickup outside: not a run")

  -- in: a run starts; the bags count from here
  go("Blackfathom Deeps", 48)
  ok(db.cur and db.cur.key == "blackfathomdeeps" and db.cur.name == "Blackfathom Deeps", "Blackfathom Deeps: a run, keyed by its name", db.cur and db.cur.key)
  ok(#db.entries == 1, "one entry this hour")
  step(30) loot(4338, 4) loot(9001, 1)
  ok(db.cur.items[4338] == 4 and db.cur.items[9001] == 1 and db.cur.items[4304] == nil, "picked up = what went up in the bags (the leather from before is not)")
  step(10) loot(4338, 2)
  ok(db.cur.items[4338] == 6, "a stack that grows counts what it grew by", db.cur.items[4338])
  -- a merchant: the goods bought are not loot, the coin from a sale is not loot
  fireAll("MERCHANT_SHOW")
  add(4304, 20) money = money + 5000 fireAll("BAG_UPDATE_DELAYED") fireAll("PLAYER_MONEY")
  fireAll("MERCHANT_CLOSED")
  ok(db.cur.items[4304] == nil and (db.cur.coin or 0) == 0, "with a merchant open: neither a pickup nor looted coin")
  loot(4338, 1)
  ok(db.cur.items[4338] == 7 and db.cur.items[4304] == nil, "after the merchant: counted again from the new bags")
  -- coin
  money = money + 2345 fireAll("PLAYER_MONEY")
  ok(db.cur.coin == 2345, "coin looted inside counts", db.cur.coin)
  -- a destroy: the game's popup first, then the delete
  loot(9002, 3)
  local s = nil
  for k, x in pairs(slots) do if x.id == 9002 then s = k end end
  E.C_Container.PickupContainerItem(0, s) cursor = 9002
  E.DeleteCursorItem()
  ok(next(db.cur.thrown) == nil, "a delete without the game's popup first: not counted (it was not a confirmed destroy)")
  fireAll("BAG_UPDATE_DELAYED")
  add(9002, 3) fireAll("BAG_UPDATE_DELAYED")
  for k, x in pairs(slots) do if x.id == 9002 then s = k end end
  E.C_Container.PickupContainerItem(0, s) cursor = 9002
  fireAll("DELETE_ITEM_CONFIRM", "Broken Fang")
  E.DeleteCursorItem()
  ok(db.cur.thrown[9002] == 3, "the popup, then the delete: the whole stack thrown away", db.cur.thrown[9002])
  fireAll("BAG_UPDATE_DELAYED")
  ok(db.cur.items[9002] == 6, "and the bags after it do not count it again", db.cur.items[9002])

  -- GEAR YOU BROUGHT IS NOT LOOT (Arn, 22 Dec, Stratholme: "its thinking the gear i took off as something that dropped")
  do
    local keepItems, keepSlots = db.cur.items, slots
    local function off(slot) for s = 1, 16 do if not slots[s] then slots[s], worn[slot] = worn[slot], nil fireAll("BAG_UPDATE_DELAYED") return s end end end
    local function wear(s, slot) worn[slot], slots[s] = slots[s], worn[slot] fireAll("BAG_UPDATE_DELAYED") end
    local function fresh() db.cur.items = {} slots, worn = {}, { [5] = { id = 6907, n = 1, guid = "Item-w5" }, [6] = { id = 9001, n = 1, guid = "Item-w6" } } G.Know() end
    fresh()
    local s5 = off(5)
    ok(next(db.cur.items) == nil, "a chest taken off: not a pickup")
    wear(s5, 5) off(5) off(6)
    ok(next(db.cur.items) == nil, "on and off again: still not")
    loot(6907, 1)
    ok(db.cur.items[6907] == 1, "a second one of the same that drops: one", db.cur.items[6907])
    local at for s, x in pairs(slots) do if x.guid ~= "Item-w5" and x.id == 6907 then at = s end end
    wear(at, 5) off(5)
    ok(db.cur.items[6907] == 1, "worn and taken off: still one", db.cur.items[6907])
    -- the bags told before the paper doll: gone from the bag, not yet on you, then back
    fresh() at = off(5)
    local held = slots[at] slots[at] = nil fireAll("BAG_UPDATE_DELAYED") slots[at] = held fireAll("BAG_UPDATE_DELAYED")
    ok(next(db.cur.items) == nil, "out of the bags for a moment and back: not a pickup")
    -- a merchant's gear, then taken in and out
    fireAll("MERCHANT_SHOW") add(6908, 1) fireAll("BAG_UPDATE_DELAYED") fireAll("MERCHANT_CLOSED")
    for s, x in pairs(slots) do if x.id == 6908 then at = s end end
    wear(at, 7) off(7)
    ok(next(db.cur.items) == nil, "bought from a merchant, worn, taken off: not a pickup")
    fireAll("MERCHANT_SHOW") at = put(6908, 1) fireAll("BAG_UPDATE_DELAYED") wear(at, 8) fireAll("MERCHANT_CLOSED")
    off(8)
    ok(next(db.cur.items) == nil, "bought and put on with the merchant still open, taken off later: not a pickup")
    -- what you wear not told its GUID at the start, told later in the bag
    guids = false fresh() guids = true off(5)
    ok(next(db.cur.items) == nil, "its GUID told only once it is in the bag: still yours")
    loot(6907, 1) ok(db.cur.items[6907] == 1, "and the next one is loot", db.cur.items[6907])
    -- no GUIDs at all: more than you ever had
    guids = false fresh() off(5) off(6)
    ok(next(db.cur.items) == nil, "no GUIDs at all: taken off is not a pickup")
    loot(6907, 1) ok(db.cur.items[6907] == 1, "one more than you had: loot", db.cur.items[6907])
    guids = true
    -- a /reload inside: what you carry did not just drop
    fresh() loot(4338, 3) loot(6908, 1)
    G.seen, G.known, G.settle = nil, nil, nil
    R:Get("gold").OnLogin()
    slots = {} put(4338, 30) put(9001, 1) fireAll("BAG_UPDATE_DELAYED")
    ok(db.cur.items[4338] == 3 and not db.cur.items[9001], "a /reload inside: the bags filling up in the first moment are not loot", db.cur.items[4338])
    clock = clock + G.SETTLE loot(4338, 1)
    ok(db.cur.items[4338] == 4, "then it counts again", db.cur.items[4338])
    G.seen, G.settle = nil, nil fireAll("BAG_UPDATE_DELAYED")
    ok(db.cur.items[4338] == 4, "no count to compare with: taken, not counted", db.cur.items[4338])
    clock = clock - G.SETTLE
    db.cur.items, slots, worn = keepItems, keepSlots, {}
    G.Know()
  end

  -- values
  do -- no TSM: Auctionator's last price, which says nothing of whether it sells: gear stays at the vendor's price until you sold one
    local T, sales = E.TSM_API, F.Sales
    E.TSM_API, G.vals = nil, nil
    local A = { [4338] = 800, [9001] = 5000000 }
    E.Auctionator = { API = { v1 = { GetAuctionPriceByItemID = function(who, id) assert(type(who) == "string" and type(id) == "number", "usage") return A[id] end } } }
    local w = G.Value(4338) ok(w.how == "auction" and w.each == math.floor(800 * G.CUT), "no TSM: cloth at Auctionator's price", w.how .. " " .. w.each)
    w = G.Value(9001) ok(w.how == "vendor" and w.each == 300, "a green belt somebody asks 500 gold for: the vendor's price", w.how .. " " .. w.each)
    F.Sales = function() return { sold = 0, back = 2 } end G.vals = nil ok(G.Value(9001).how == "vendor", "it only ever came back: still")
    F.Sales = function() return { sold = 1, back = 2 } end G.vals = nil ok(G.Value(9001).how == "auction", "you sold one before: it counts")
    ok(G.Value(7001) and G.Value(4304).each == G.Value(4304).vendor, "one it never saw: the vendor's price")
    F.Sales, E.TSM_API, E.Auctionator, G.vals = sales, T, nil, nil
  end
  local v = G.Value(4338)
  ok(v.how == "auction" and v.each == math.floor(900 * G.CUT), "cloth that sells: the auction price after the cut", v.how .. " " .. tostring(v.each))
  v = G.Value(9001)
  ok(v.how == "vendor" and v.each == 300, "a green nobody buys, not an enchanter: the vendor price", v.how .. " " .. tostring(v.each))
  enchanter = true step()
  v = G.Value(9001)
  ok(v.how == "disenchant" and v.each == 3500, "an enchanter: the same green is worth its dust", v.how)
  v = G.Value(6907)
  ok(v.how == "disenchant" and v.each == 20000, "bound when picked up: never the auction price", v.how .. " " .. tostring(v.each))
  enchanter = false step()
  v = G.Value(6907)
  ok(v.how == "vendor" and v.each == 2000, "bound, no enchanter: the vendor", v.how)

  -- out and back in (a corpse run): the same run
  step(600) go(nil)
  ok(db.cur and not db.cur.inside and db.cur.secs == 642, "out: the run waits, its time inside kept", db.cur and db.cur.secs)
  step(60) go("Blackfathom Deeps", 48)
  ok(#db.runs == 0 and #db.entries == 1 and db.cur.inside, "back in before a reset: the same run, no new entry")
  ok(row("Gold an hour") and row("needs one reset"), "no reset yet: gold an hour waits for one")
  -- out, reset, in: a new run, the first one has its cycle
  step(200) go(nil)
  step(10)
  ok(G.System("Blackfathom Deeps has been reset.") == "reset" and db.cur.reset, "the game's own words: reset")
  local kept1 = G.Worth(db.cur.items) - G.Worth(db.cur.thrown) + db.cur.coin
  step(50) go("Blackfathom Deeps", 48)
  ok(#db.runs == 1 and db.runs[1].cycle == 962 and db.runs[1].done, "the next entry: the first run done, from in to in again", db.runs[1] and db.runs[1].cycle)
  ok(db.runs[1].kept == kept1, "its value frozen at today's prices: picked up - thrown + coin", tostring(db.runs[1].kept) .. " " .. kept1)
  local st = G.Stats().blackfathomdeeps
  ok(st and st.n == 1 and math.abs(st.perHour - kept1 * math.min(3600 / 962, G.CAP)) < 1, "gold an hour = a run's worth x runs an hour (at most 5)", st and st.perHour)
  local hr
  for _, x in ipairs(rows()) do if not x.head and x.text:find(" an hour$") then hr = x end end
  ok(hr and hr.ink == "gold" and hr.sub:find("1 run", 1, true), "the page: gold an hour, in gold, from 1 run", hr and hr.text)
  ok(p.boxes()[1][2] ~= "-", "the top box: gold an hour", p.boxes()[1][2])

  -- the hour: 5 entries, then the wait
  for i = 1, 3 do step(120) go(nil) G.System("Blackfathom Deeps has been reset.") step(30) go("Blackfathom Deeps", 48) end
  st = G.Stats().blackfathomdeeps
  ok(st.n == 4 and st.cycle < 3600 / G.CAP and math.abs(st.perHour - st.perRun * G.CAP) < 1e-6, "quick runs: never more than 5 an hour counted", st.perHour)
  local n, wait = G.Hour()
  ok(n == 5 and wait > 0, "five in the hour: the next waits", n .. " " .. wait)
  ok(p.boxes()[3][2] == "5/5" and p.boxes()[3][3] == "warn", "the HOUR box: 5/5 in the warning colour")
  ok(row("next instance free in"), "this hour: when the next is free")
  step(3600)
  n, wait = G.Hour()
  ok(n == 0 and wait == 0, "an hour later: free again", n)
  -- too many
  ok(G.System("You have entered too many instances recently.") == "capped" and db.capped and G.said == "TOO MANY INSTANCES - WAIT", "the game's 'too many': said")
  ok(G.System("Lunch is ready.") == nil, "anything else the game says: nothing")

  -- THE COPY (Arn, 23 Dec: his alt resets it while he is logged out, no words come)
  do
    local keepG, keepC, unit, mine, zoned = rawget(E, "UnitGUID"), rawget(E, "UnitPlayerControlled"), nil, false, nil
    E.UnitGUID = function() return unit end E.UnitPlayerControlled = function() return mine end
    local function sees(uid, spawn) unit = ("Creature-0-4440-48-%s-4831-%s"):format(uid, spawn) fireAll("NAME_PLATE_UNIT_ADDED", "nameplate1") end
    local function login(reload) G.OnEvent(nil, "PLAYER_LOGOUT") step(reload and 5 or 300) if not reload then G.known, G.seen = nil, nil end G.Enter() G.OnEvent(nil, "PLAYER_ENTERING_WORLD", not reload, reload or false) end
    go(nil) G.System("Blackfathom Deeps has been reset.") go("Blackfathom Deeps", 48)
    local runs, first = #db.runs, db.cur
    sees("111", "0A") ok(not first.uid, "one creature: not sure yet") sees("111", "0A") ok(not first.uid, "the same one again: still one") sees("111", "0B") ok(first.uid == "111", "two of them: this copy")
    unit = "Creature-0-4440-48-999-4831-0C" fireAll("UPDATE_MOUSEOVER_UNIT") unit = "Creature-0-4440-48-999-4831-0D" fireAll("PLAYER_TARGET_CHANGED") ok(db.cur == first, "you came in no other way since: a stray number changes nothing")
    loot(4338, 2) local had, secs = first.items[4338], first.secs
    step(100) login(true) ok(not first.back and first.secs == secs + 100, "a /reload: no way in, and its seconds are not the dungeon's", first.secs)
    step(50) login() ok(db.cur == first and first.back and first.secs == secs + 150, "logged out for five minutes: not five minutes inside", first.secs)
    sees("111", "0E") ok(db.cur == first and not first.back and #db.runs == runs, "the same copy: the same run")
    login() local came = clock step(20) loot(4338, 5) money = money + 70 fireAll("PLAYER_MONEY")
    mine = true sees("222", "0F") sees("222", "10") ok(db.cur == first, "pets and totems say nothing") mine = false
    unit = "Player-4440-0001" fireAll("PLAYER_TARGET_CHANGED") unit = nil fireAll("PLAYER_TARGET_CHANGED")
    sees("222", "11") ok(db.cur == first, "one of another copy: wait for a second") sees("333", "12") ok(db.cur == first, "a third number: neither") sees("333", "13")
    local new = db.cur
    ok(new ~= first and #db.runs == runs + 1 and db.runs[#db.runs] == first and new.uid == "333", "two of another copy: a new run")
    ok(new.at == came and first.cycle == came - first.at and first.secs == secs + 150 and new.items[4338] == 5 and first.items[4338] == had and new.coin == 70, "from when you came in, with what you picked up since", tostring(new.items[4338]) .. " " .. tostring(first.items[4338]) .. " " .. tostring(new.coin))
    ok(db.entries[#db.entries] == came and G.said == "A NEW RUN", "and one more this hour")
    -- hidden answers: as it was
    local secret = rawget(E, "issecretvalue") login() E.issecretvalue = function(v) return v == unit end sees("444", "14") sees("444", "15") ok(db.cur == new, "a hidden name: nothing") E.issecretvalue = secret
    -- out by the door and back in: asked as well
    step(5) go(nil) step(5) go("Blackfathom Deeps", 48) G.OnEvent(nil, "PLAYER_ENTERING_WORLD", false, false) ok(db.cur == new and new.back, "back in by the door") sees("444", "16") sees("444", "17") ok(db.cur ~= new, "another copy there too")
    local Cost = H.Cost if Cost and Cost.Count then local n = Cost.Count(function() G.Saw("target") end) ok(n <= 6, "a settled run: a look at a creature costs nothing much", n) end
    -- NOVA'S LIST AS A SECOND WITNESS (his shot: Nova 5 this hour, Gold 1/5)
    do
      local keepN, me = rawget(E, "NITdatabase"), NS.Mail.Me()
      local list = {} local function nova(at, uid, o) local e = { enteredTime = at, instanceID = 48, zoneID = uid, type = "party", playerName = me } for k, v in pairs(o or {}) do e[k] = v end table.insert(list, 1, e) return e end
      E.NITdatabase = { global = { ["PvP"] = { instances = list }, ["Other"] = {} } }
      step(4000) go(nil) G.System("Blackfathom Deeps has been reset.") db.entries = {} go("Blackfathom Deeps", 48) local one, t0 = db.cur, clock loot(4338, 4) money = money + 40 fireAll("PLAYER_MONEY")
      nova(t0 + 2, 901) sees("901", "20") sees("901", "21") ok(db.cur == one and one.uid == "901", "one in the list: the same run") local h = G.Hour() ok(h == 1, "the hour: one", h)
      nova(t0 + 300, 901) step(301) sees("901", "22") ok(db.cur == one, "one copy written down twice: the same run")
      nova(t0 + 600, 902) nova(t0 + 1200, 903) nova(t0 + 1500, 1, { playerName = "Somebody Else" }) nova(t0 + 1500, 2, { isPvp = true, type = "bg" }) nova(t0 + 1500, 3, { type = "raid" })
      table.sort(list, function(a, b) return a.enteredTime > b.enteredTime end)
      step(1500) local h2 = G.Hour() ok(h2 == 3, "Nova saw more this hour: its count, only your own dungeons", h2)
      list[#list + 1] = { enteredTime = t0 - 9000, instanceID = 48, zoneID = 7, type = "party", playerName = me }
      list[#list + 1] = { enteredTime = t0 - 5 * 3600, instanceID = 48, zoneID = 8, type = "party", playerName = me } local seen = G.Nova() ok(#seen == 4 and (G.Hour()) == 3, "older than an hour: not this hour; older than an evening: not read", #seen)
      local last = nova(t0 + 1800, 0) ok(G.Nova()[1].uid == nil, "0 is no number") last.zoneID = nil
      local asked, wit = 0, G.Witness G.Witness = function() asked = asked + 1 end step(1) for i = 1, 5 do sees("901", "3" .. i) end G.Witness = wit ok(asked == 1, "Nova is asked once a second at most", asked)
      step(1) sees("901", "23") ok(db.cur == one, "an entry with no number yet: wait") last.zoneID = 904
      local had = one.items[4338] step(1) runs = #db.runs sees("904", "25") local two = db.cur
      ok(two ~= one and #db.runs == runs + 1 and two.uid == "904" and two.at == t0 + 1800 and one.items[4338] == had and not two.items[4338] and one.n == 3 and one.cycle == 1800, "three runs Gold took for one: closed, counted as three", tostring(one.n) .. " " .. tostring(one.cycle))
      G.statsAt = nil local s1 = G.Stats().blackfathomdeeps local all = 0 for _, r in ipairs(db.runs) do if r.v == G.V and r.key == "blackfathomdeeps" and r.cycle then all = all + (r.n or 1) end end ok(s1.n == all, "its average: a third of it each", s1.n .. " " .. all)
      local _, _, far = G.Fare("Blackfathom Deeps", 48) ok(far and far >= 3, "what a trip pays knows it too", far)
      ok(s1.all >= s1.n, "all of them counted", s1.all) local want = 0 for i = #db.runs, 1, -1 do local r = db.runs[i] if want < G.FARES and r.v == G.V and r.key == "blackfathomdeeps" and type(r.kept) == "number" then want = want + (r.n or 1) end end ok(far == want, "three for three", far .. " " .. want)
      db.cur = nil G.dirty = true ok(row("Last 3 runs"), "the page says how many it was") db.cur = two
      step(1) sees("904", "26") ok(db.cur == two and #db.runs == runs + 1, "once")
      -- you came in just when Nova says: what you had by then is known to the piece
      loot(4338, 1) login() local c2 = clock nova(c2 + 1, 905) loot(4338, 6) step(1) sees("905", "27") ok(db.cur ~= two and two.items[4338] == 1 and db.cur.items[4338] == 6 and two.n == nil, "one run: no count beside it", db.cur.items[4338])
      -- a run of its own that began as Nova says; and a way in with nothing seen until the next copy
      local three = db.cur three.uid = nil list[1].enteredTime = three.at + 1 nova(three.at - 30, 899) table.sort(list, function(a, b) return a.enteredTime > b.enteredTime end) runs = #db.runs step(1) sees("905", "36") ok(#db.runs == runs and db.cur == three, "the newest one is this one")
      three.uid = "905" G.Back() local b0 = three.items[4338] step(200) loot(4338, 2) nova(clock, 907) step(1) sees("907", "37") ok(db.cur ~= three and three.items[4338] == b0 + 2 and not db.cur.items[4338], "looted before the new copy: the old run's", three.items[4338])
      nova(clock + 100, 906, { instanceID = 47 }) step(200) runs = #db.runs sees("907", "29") ok(#db.runs == runs, "another dungeon's entry: not ours")
      E.NITdatabase = { global = { a = 5, b = { instances = 3 }, c = { instances = { 1, "x", { enteredTime = "?" } } } } } step(1) sees("905", "28") ok(#G.Nova() == 0, "a list we cannot read: nothing") E.NITdatabase = keepN
    end
    E.UnitGUID, E.UnitPlayerControlled = keepG, keepC
  end

  -- the journal: ForeverDungeonJournal's DB read (by dungeon name), a guess where you have no runs
  E.ForeverDungeonJournal_NS = { DB = {
    ["Blackfathom Deeps"] = { level = "24-32", bosses = { { name = "Ghamoo-ra", loot = { { 6907, "Tortoise Armor", "Chest", 3 }, { 6908, "Bind", "Waist", 3 } } },
      { name = "Gelihast", loot = { { 273141, "Blueprint: Fishing Rack", "Blueprint", 2 } } },
      { name = "Trash", trash = true, loot = { { 273141, "Blueprint: Fishing Rack", "Blueprint", 2 } } } } },
    ["Razorfen Kraul"] = { level = "29-38", bosses = { { name = "Agathelos", loot = { { 6908, "Bind", "Waist", 3 }, { 4338, "Cloth", "Cloth", 1 } } } } },
    ["Barrow Deeps"] = { level = "20", bosses = { { name = "Any", loot = { { 6907, "Tortoise Armor", "Chest", 3 } } } } },
    ["Scholomance"] = { level = "58-60", bosses = { { name = "Gandling", loot = { { 7001, "Deep Gem", "Neck", 3 } } } } },
  } }
  G.est, G.fdj = nil, nil
  local farms = G.Farms()
  local byKey = {}
  for i, f in ipairs(farms) do byKey[f.key] = f f.at = i end
  ok(byKey.blackfathomdeeps and not byKey.blackfathomdeeps.guess, "a dungeon with your runs: your numbers, not the journal's")
  local rfk = byKey.razorfenkraul
  ok(rfk and rfk.guess and rfk.perRun == (math.floor(40000 * G.CUT) + math.floor(900 * G.CUT)) / 2, "one you never ran: the journal's guess (a boss's average thing)", rfk and rfk.perRun)
  ok(rfk and rfk.secs == G.GUESS_BASE + G.GUESS_BOSS, "its time guessed from its bosses")
  ok(byKey.scholomance == nil, "a dungeon above your level: not on the board")
  ok(byKey.barrowdeeps == nil and G.Place("barrowdeeps").kind == "raid", "a raid is no farm: never guessed")
  do local by = {} for _, f in ipairs(NS.Intake and NS.Intake.Farms() or {}) do by[f.name] = f end
    ok(not NS.Intake or by["Razorfen Kraul"].size == 5 and by["Razorfen Kraul"].top == 38 and by["Razorfen Kraul"].guess, "the intake says for how many it is, and its highest level") end
  do      -- THE MIDDLE ONE, and only once the client knows the loot (his shot: "~1273g" just after a login)
    local fdj, info, ids = E.ForeverDungeonJournal_NS, E.C_Item.GetItemInfo, {}
    for i, c in ipairs({ 5000000, 100, 300, 200 }) do ids[i] = { 880000 + i, "x", "Chest", 3 } end
    local price, names = { [880001] = 5000000, [880002] = 100, [880003] = 300, [880004] = 200 }, { [880001] = true }
    local old, ogi = E.C_Item.GetItemInfo, rawget(E, "GetItemInfo")
    local function gi(id) if price[id] then if not names[id] then return nil end return "N" .. id, nil, 3, 1, 1, nil, nil, nil, nil, nil, price[id], 4, nil, 1 end return (old or ogi)(id) end
    E.C_Item.GetItemInfo = gi E.ForeverDungeonJournal_NS = { DB = { ["Test Hole"] = { level = "10-20", bosses = { { name = "B", loot = ids } } } } }
    G.fdj, G.est, G.vals = nil, nil, nil G.estBudget = 9 ok(G.Journal("testhole").value == nil, "one dear thing known of four: no guess yet")
    names[880002], names[880003], names[880004] = true, true, true clock = clock + 11 G.estBudget = 9 local e = G.Journal("testhole") ok(e.value == 250, "all known: the middle, not the dear one", e.value)
    E.C_Item.GetItemInfo = info E.ForeverDungeonJournal_NS = fdj G.fdj, G.est, G.vals = nil, nil, nil G.Farms() step() G.Farms()
  end
  local j = G.Journal("blackfathomdeeps")
  ok(j and j.bosses == 2, "the trash list is not a boss", j and j.bosses)
  ok(row("Razorfen Kraul") and row("Razorfen Kraul").right:sub(1, 1) == "~", "the page marks a guess with ~")
  -- SKIP: too hard
  local r = row("Razorfen Kraul")
  r.act.fn()
  ok(db.skip.razorfenkraul and G.said == "SKIPPED RAZORFEN KRAUL", "SKIP: off the board, said")
  farms = G.Farms()
  ok(farms[#farms].key == "razorfenkraul" and farms[#farms].skip, "a skipped one sits last")
  ok(row("Razorfen Kraul").right == "too hard" and row("Razorfen Kraul").act.word == "UNSKIP", "the page: too hard, UNSKIP")
  row("Razorfen Kraul").act.fn()
  ok(not db.skip.razorfenkraul, "UNSKIP: back")
  -- no journal addon: your own runs still rank
  E.ForeverDungeonJournal_NS = nil G.fdj = nil
  farms = G.Farms()
  ok(#farms == 1 and farms[1].key == "blackfathomdeeps", "no journal addon: the board is your runs")

  -- SELL IT: what the last run left in your bags, grouped; Flipper's parts go to FLIP
  db.cur.items = { [4338] = 4, [9001] = 1, [4304] = 12, [6907] = 1 }
  slots = {} put(4338, 4) put(9001, 1) put(4304, 12) put(6907, 1)
  step()
  local sell = G.Sell()
  ok(sell.auction.n == 4 and sell.vendor.n == 2 and #sell.flip == 1 and sell.flip[1].id == 4304, "SELL IT: cloth to auction, the rest vendor, leather to FLIP",
    sell.auction.n .. " " .. sell.vendor.n .. " " .. #sell.flip)
  local fl
  for _, x in ipairs(rows()) do if x.act and x.act.word == "FLIP" then fl = x end end
  ok(fl and fl.act and fl.act.word == "FLIP" and fl.right:find("makes", 1, true), "the leather: FLIP, what it makes")
  ok(fl and fl.text == "Thick Leather x12", "on the leather's own row", fl and fl.text)
  local opened
  local D = BiSTheme.Deck
  local keepOpen = D.Open
  D.Open = function(k) opened = k end
  fl.act.fn()
  D.Open = keepOpen
  ok(opened == "BiSTools:flip" and F.MAKE[flipDB.goal] and R:Enabled("flip"), "FLIP: Flipper opens on what the leather makes", tostring(opened) .. " " .. tostring(flipDB.goal))
  slots = {}
  ok(G.Sell().auction.n == 0, "sold (not in your bags any more): nothing to sell")
  ok(row("nothing from tonight"), "the page says so")

  -- THE LOOP (Arn, 22 Dec: farm till the hour is full, then craft, post, and all the gold back into flips)
  -- five runs, then the selling: SELL IT adds the whole sitting up, not the last run; an old run is not tonight's
  local keepRuns, keepItems, keepEntries = db.runs, db.cur.items, db.entries
  db.runs = { { v = G.V, map = 48, name = "Blackfathom Deeps", key = "blackfathomdeeps", at = clock - 1200, items = { [4338] = 10 }, kept = 5000, cycle = 480 },
    { v = G.V, map = 48, name = "Blackfathom Deeps", key = "blackfathomdeeps", at = clock - 600, items = { [4338] = 5 }, kept = 5000, cycle = 480 },
    { v = G.V, map = 48, name = "Blackfathom Deeps", key = "blackfathomdeeps", at = clock - G.SITTING - 1, items = { [4338] = 100 }, kept = 5000, cycle = 480 } }
  G.statsAt = nil
  db.cur.at, db.cur.items = clock, { [4338] = 2 }
  slots = {} put(4338, 40)
  ok(G.Sell().auction.n == 17, "every run tonight adds up (10 + 5 + 2), last night's does not", G.Sell().auction.n)
  slots = {} put(4338, 9)
  ok(G.Sell().auction.n == 9, "but never more than is still in your bags", G.Sell().auction.n)
  -- what the purse can flip: prices as TSM had them 21 Dec; the bar sells 100 a day, the greens do not sell here
  for id, c in pairs({ [12359] = 1700, [11176] = 2600 }) do tsm.DBMarket[id] = c end
  tsm.DBMarket[12655] = 11200 tsm.DBRegionSoldPerDay[12655] = 100
  local each = 1700 + 3 * 2600                              -- 95s a bar in, 1g 06s 40c out
  local knows, cast = { [17180] = true }, 5000
  E.IsPlayerSpell = function(id) return knows[id] or false end
  E.C_Spell = setmetatable({ GetSpellInfo = function(id) return { spellID = id, castTime = cast } end }, { __index = keep.C_Spell })
  db.entries = {} db.runs = {} G.statsAt = nil              -- (no farm known, an instance free: the spare time, G.SPARE)
  local function bar() G.afford = nil for _, x in ipairs((G.Afford())) do if x.id == 12655 then return x end end end
  money = each * 7 + each - 1
  local b = bar()
  ok(b and b.n == 7 and b.spend == each * 7, "your gold buys the parts for 7 (not 8, one copper short)", b and b.n)
  ok(b and math.abs(b.money - 7 * (11200 * F.CUT - each)) < 1, "and what 7 make after the cut", b and b.money)
  money = each * 500
  ok(bar().n == 100, "a fat purse: never more than sell in a day", bar().n)
  -- Arn: "to craft 10 cloaks it takes like 10 min": the time caps it, whatever the purse
  cast = 60000 ok(bar().n == 10 and bar().secs == 600, "a minute each: 10 in ten minutes, however rich", bar().n)
  cast = nil ok(bar().n == 10, "the game does not say how long: his minute each", bar().n)
  cast = 60000 db.entries = {} for i = 1, 5 do db.entries[i] = clock - 3600 + 240 end
  ok(bar().n == 4, "four minutes to wait: four, no more", bar().n)
  -- when you could be farming, crafting has to beat it
  db.entries = {}
  local function farm(perRun) db.runs = { { v = G.V, map = 48, key = "blackfathomdeeps", name = "Blackfathom Deeps", at = clock - 700, items = {}, kept = perRun, cycle = 720 } } G.statsAt = nil end
  farm(20000) ok(G.FarmRate() == 100000 and bar() == nil, "10g an hour farming beats 60 bars an hour: not offered", G.FarmRate())
  G.afford = nil go(nil)
  ok(row("farming pays more than crafting"), "and the page says so")
  local tsmApi = E.TSM_API E.TSM_API = nil G.afford = nil ok(#(G.Afford()) == 0 and row("Your gold") and not row("farming pays more") and not row("nothing worth"), "no TSM: nothing was worked out, so nothing is said of it")
  ok(row("Counted at the vendor's price"), "but what the sums stand on is") E.TSM_API = tsmApi G.afford = nil ok(not row("Counted at the vendor's price"), "with prices: not a word")
  go("Blackfathom Deeps", 48)
  farm(2000) ok(bar() ~= nil, "1g an hour farming does not: offered")
  farm(20000) for i = 1, 5 do db.entries[i] = clock - 3600 + 240 end
  ok(bar() and bar().n == 4, "waiting anyway: nothing to beat, offered")
  db.entries, db.runs, G.statsAt, cast = {}, {}, nil, 5000
  -- a cloak plan stands you there for the cloaks, the disenchants, then the bars
  ok(G.PlanSecs({ x = 8195, nx = 10, e = 12655, ne = 4, judged = { key = "x" } }) == 50
    and G.PlanSecs({ x = 8195, nx = 10, e = 12655, ne = 4, judged = { key = "de" } }) == 80
    and G.PlanSecs({ x = 8195, nx = 10, e = 12655, ne = 4, judged = { key = "e" } }) == 100, "how long a plan takes, by where it stops")
  money = 100
  ok(bar() == nil, "an empty purse: nothing to flip")
  money = each * 50 tsm.DBMarket[12655] = 9000
  ok(bar() == nil, "in the red: never offered")
  tsm.DBMarket[12655] = 11200
  G.afford = nil G.Afford()
  local kept, was = G.afford, money
  G.Afford() ok(G.afford == kept, "worked out once, kept")
  money = money - each G.Afford() ok(G.afford ~= kept, "you spent some: worked out again")
  money = was
  -- the card: inside it is not there; out with the hour full it is the first one, with the wait
  ok(db.cur.inside and not row("Your gold"), "inside: farm, no shopping card")
  db.entries = {} for i = 1, 5 do db.entries[i] = clock - 3000 + i end
  db.runs = { { v = G.V, map = 48, name = "Blackfathom Deeps", key = "blackfathomdeeps", at = clock - 600, items = { [4338] = 15 }, kept = 5000, cycle = 480 } }
  G.statsAt = nil
  local calls, keepAlert, timers, keepAfter = {}, NS.Alert, {}, E.C_Timer.After
  NS.Alert = function(x) calls[#calls + 1] = x end
  E.C_Timer.After = function(d, fn) if d > 500 then timers[#timers + 1] = { d, fn } end end   -- (the other tools' short ones aside)
  G.nudgeAt, G.afford = nil, nil
  go(nil)
  local top = rows()[1]
  ok(top.head and top.text == "While you wait" and top.right == "10:01", "out, the hour full: while you wait, and how long", top.text .. " " .. top.right)
  ok(row("Post 9 things") and row("Your gold"), "what to post, and your gold")
  local mk = row("Enchanted Thorium Bar")
  ok(mk and mk.text == "Make 50 Enchanted Thorium Bar" and mk.act.word == "FLIP", "what your gold makes", mk and mk.text)
  D.Open = function(k) opened = k end
  mk.act.fn()
  D.Open = keepOpen
  ok(flipDB.goal == 12655 and flipDB.n == 50, "FLIP: Flipper gets the item and how many", tostring(flipDB.n))
  ok(row("5 runs take 40:00") and row("5 runs take 40:00").right == "20:00 to craft", "eight-minute runs: 40 min farming, 20 to craft")
  -- one call when the next is free: one timer however often you zone, silent if you are back inside
  fireAll("ZONE_CHANGED_NEW_AREA")
  ok(#timers == 1 and timers[1][1] == 602, "one timer, for when the next is free", #timers .. " " .. tostring(timers[1] and timers[1][1]))
  clock = clock + 602 timers[1][2]()
  ok(#calls == 1 and calls[1]:find("instance is free", 1, true), "and it calls you back", calls[1])
  ok(rows()[1].text == "Go farm" and rows()[1].right == "2 left", "the card turns to: go farm", rows()[1].text .. " " .. rows()[1].right)
  db.entries[1] = clock - 10 G.nudgeAt = nil timers = {}
  db.entries = { clock - 100, clock - 90, clock - 80, clock - 70, clock - 60 }
  G.Nudge() go("Blackfathom Deeps", 48) timers[1][2]()
  ok(#calls == 1, "already back inside: no call")
  NS.Alert, E.C_Timer.After = keepAlert, keepAfter
  db.runs, db.cur.items, db.entries, G.statsAt, G.nudgeAt, G.afford = keepRuns, keepItems, keepEntries, nil, nil, nil
  slots = {}

  -- the cards: every row in a box
  for _, x in ipairs(rows()) do if not x.card then ok(false, "a row with no card: " .. tostring(x.text)) break end end

  -- THE COLOURS (Arn, 22 Dec: "needs a quality color"), and the word with it
  do
    local keepI, keepRuns2 = db.cur.items, db.runs
    db.cur.items = { [6907] = 1, [9001] = 1, [9002] = 1, [4338] = 1 } step()
    ok(row("Tortoise Armor").tint == "rare" and row("Tortoise Armor").sub:find("^blue"), "a blue in blue, and it says blue", row("Tortoise Armor").sub)
    ok(row("Murky Green Belt").tint == "uncommon" and row("Broken Fang").tint == "dim" and row("Mageweave Cloth").tint == nil, "a green, a gray, a white")
    for _, k in ipairs({ "uncommon", "rare", "epic" }) do ok(BiSTheme.hex[k], "the theme has " .. k) end
    db.cur.items = keepI
    -- the top box: this place's own number, or the best farm's, named so
    db.runs = { { v = G.V, map = 1, name = "Elsewhere", key = "elsewhere", at = clock - 700, items = { [4338] = 9 }, kept = 20000, cycle = 720 } } G.statsAt = nil
    local b1 = p.boxes()[1]
    ok(b1[1] == "BEST FARM" and b1.tip:find("Elsewhere", 1, true), "no number for this place yet: the best farm's, and it says so", b1[1])
    db.runs[2] = { v = G.V, map = 48, name = "Blackfathom Deeps", key = "blackfathomdeeps", at = clock - 700, items = {}, kept = 2000, cycle = 720 }
    b1 = p.boxes()[1]
    ok(b1[1] == "GOLD/HR" and b1.tip:find("Blackfathom", 1, true), "this place's own once it has one", b1[1])
    -- a run from before gear was told apart: kept, never counted, never offered for sale
    db.runs[2].v, db.runs[1].v, G.statsAt = nil, nil, nil
    slots = {} put(4338, 9)
    db.cur.items = { [4304] = 1 }
    ok(next(G.Stats()) == nil and not G.Pool()[4338], "older runs: not in gold an hour, not in SELL IT")
    db.runs, db.cur.items, G.statsAt, slots = keepRuns2, keepI, nil, {}
  end

  -- every answer hidden: nothing throws, nothing counted
  E.issecretvalue = function() return true end
  local fine, err = pcall(function() p.rows(1) p.boxes(1) p.kicker() G.Count() G.Money() G.Destroying() G.Enter() end)
  E.issecretvalue = keep.issecretvalue
  ok(fine, "every answer hidden: the page paints, nothing throws", err)

  -- lean: a look at the board and a bag count, counted
  local Cost = dofile("../_bisdev/dev/cost.lua")
  go("Blackfathom Deeps", 48)
  for i = 1, 12 do put(4338, 1) end
  money = each * 50 G.afford = nil
  local nFlip, byFlip = Cost.Count(function() G.Afford() end)
  ok(nFlip <= 2500, "what your gold can flip (once in 30 s at most) asks at most 2500 things", nFlip .. " " .. Cost.Top(byFlip, 4))
  local nCount = Cost.Count(function() G.Count() end)
  ok(nCount <= 80, "one bag count asks the client at most 80 things", nCount)
  E.ForeverDungeonJournal_NS = { DB = {} }
  for i = 1, 40 do E.ForeverDungeonJournal_NS.DB["Dungeon " .. i] = { level = "20-30", bosses = { { loot = { { 6908 }, { 9001 }, { 4338 } } } } } end
  G.fdj, G.est = nil, nil
  local nBoard, byBoard = Cost.Count(function() G.Farms() end)
  ok(nBoard <= 120, "one look at the board (40 dungeons in the journal) asks at most 120 things", nBoard .. " " .. Cost.Top(byBoard, 4))
  local guessed = 0
  for _, e in pairs(G.est) do if e.value then guessed = guessed + 1 end end
  ok(guessed == G.EST_EACH, "and works out at most 3 new dungeons a look", guessed)

  -- put it back
  R:SetEnabled("gold", false)
  ok(not G.on, "the app off: deaf")
  for _, n2 in ipairs(names) do E[n2] = keep[n2] end
  db.runs, db.cur, db.skip, db.entries, db.capped, G.said = keep.runs, keep.cur, keep.skip, keep.entries, keep.capped, keep.said
  G.est, G.fdj, G.vals, G.stats, G.statsAt, G.seen, G.money, G.busy = nil, nil, nil, nil, nil, nil, nil, nil
  G.known, G.owned, G.unread, G.classes, G.settle = nil, nil, nil, nil, nil
  flipDB.goal, flipDB.n, G.afford, G.nudgeAt = keepGoal, keepN, nil, nil
  R:SetEnabled("flip", keepFlipOn)
end
