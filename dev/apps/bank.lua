-- dev/apps/bank.lua - the bank in the phone (Tools/Bank.lua, 23 Dec 2026): cloth and herbs away but what you keep, one stack out, what is in it when
-- you are not there, and that nothing is ever used.
return function(H)
  local ok, NS, R, fireAll, E = H.ok, H.NS, H.R, H.fireAll, _G
  local BK, C, ML, D = NS.Bank, NS.Consumes, NS.Mail, BiSTheme.Deck
  local app = H.Page("bank") local p = app.page
  local names = { "C_Container", "C_Item", "C_Bank", "Enum", "GetCursorInfo", "ClearCursor", "C_Timer", "GetServerTime", "GetTime", "InCombatLockdown", "GetUnitName", "NUM_BAG_SLOTS", "issecretvalue" }
  local keep, on, list0, keys0, item0, bags0 = {}, {}, C.List, C.Keys, C.Item, D.Bags
  for _, n in ipairs(names) do keep[n] = rawget(E, n) end
  for _, t in ipairs({ "deck", "bank", "consumes", "town" }) do on[t] = R:Enabled(t) R:SetEnabled(t, true) end
  local clock, later, combat, me = 95000, {}, false, "Tester One"
  E.GetTime = function() return clock end E.GetServerTime = function() return 6000000 + math.floor(clock) end E.InCombatLockdown = function() return combat end E.GetUnitName = function() return me end E.issecretvalue = function() return false end
  E.C_Timer = { After = function(s, fn) later[#later + 1] = { at = clock + s, fn = fn } end, NewTicker = keep.C_Timer and keep.C_Timer.NewTicker }
  local function pass(s) local till = clock + s while clock < till - 1e-6 do clock = clock + 0.05 for i = #later, 1, -1 do local x = later[i] if x and x.at <= clock then table.remove(later, i) x.fn() end end end end
  -- cloth 1, herb 2, a bomb 3, a sword 4, a flask 5 (on your list), ore 6
  local NAME = { "Runecloth", "Dreamfoil", "Big Bomb", "Old Sword", "Flask", "Thorium Ore" }
  local CLASS = { { 7, 5 }, { 7, 9 }, { 7, 2 }, { 2, 7 }, { 7, 8 }, { 7, 7 } }
  local size, box, hand = { [0] = 16, [6] = 6, [7] = 4 }, {}, nil
  local function at(b, s) box[b] = box[b] or {} return box[b][s] end
  local function put(b, s, id, n) box[b] = box[b] or {} box[b][s] = id and { id = id, n = n } or nil end
  local function count(from, id) local n = 0 for _, b in ipairs(from) do for s = 1, size[b] do local x = at(b, s) if x and x.id == id then n = n + x.n end end end return n end
  E.NUM_BAG_SLOTS = 4 E.Enum = setmetatable({ BankType = { Character = 0 } }, { __index = keep.Enum }) E.C_Bank = { FetchPurchasedBankTabIDs = function() return { 6, 7 } end }
  E.C_Item = setmetatable({ GetItemNameByID = function(i) return NAME[i] end, GetItemIconByID = function() return 1 end, GetItemMaxStackSizeByID = function() return 20 end, GetItemCount = function(i) return count({ 0 }, i) end,
    GetItemInfoInstant = function(i) local c = CLASS[i] if c then return i, "", "", "", 1, c[1], c[2] end end }, { __index = keep.C_Item })
  E.C_Container = {
    GetContainerNumSlots = function(b) return size[b] or 0 end, GetContainerNumFreeSlots = function(b) local f = 0 for s = 1, size[b] or 0 do if not at(b, s) then f = f + 1 end end return f, 0 end,
    GetContainerItemID = function(b, s) local x = at(b, s) return x and x.id end, GetContainerItemInfo = function(b, s) local x = at(b, s) return x and { itemID = x.id, stackCount = x.n, isLocked = x.locked or false } or nil end,
    UseContainerItem = function() error("used!") end,
    SplitContainerItem = function(b, s, n) local x = at(b, s) x.locked, hand = true, { b = b, s = s, id = x.id, n = n } end,
    PickupContainerItem = function(b, s)
      local x = at(b, s)
      if not hand then x.locked, hand = true, { b = b, s = s, id = x.id, n = x.n } return end
      ok(not x or x.id == hand.id and x.n + hand.n <= 20, "never a swap")
      local h = hand hand = nil
      E.C_Timer.After(0.1, function() local o = at(h.b, h.s) o.n, o.locked = o.n - h.n, nil if o.n <= 0 then put(h.b, h.s) end if at(b, s) then at(b, s).n = at(b, s).n + h.n else put(b, s, h.id, h.n) end end)
    end,
  }
  E.GetCursorInfo = function() if hand then return "item", hand.id end end E.ClearCursor = function() if hand then at(hand.b, hand.s).locked = nil hand = nil end end
  C.List = function() return { { "flask", nil, { "flask" } } } end C.Keys = function() return { "flask" } end C.Item = function(k) return k == "flask" and 5 or nil, "Flask" end
  D.Bags = function() return 9, 9, 16 end
  local function row(words) for _, r in ipairs(p.rows(1)) do if r.text == words then return r end end end
  BK.DB().chars, BK.DB().mine, BK.DB().stay, BK.typed, C.getting, C.said = {}, {}, nil, nil, nil, nil BiSTheme.DECK_LOGIN = true D.page = "home" D.Hide()

  ok(p.rows(1)[1].text:find("^Open your bank once") and p.kicker() == "NOT AT THE BANK" and BK.Has(1) == nil and not BK.PutGoods() and not C.getting, "never seen, shut: nothing to press works")
  put(0, 1, 1, 20) put(0, 2, 1, 7) put(0, 3, 2, 5) put(0, 4, 3, 4) put(0, 5, 4, 1) put(0, 6, 5, 2) put(0, 7, 6, 10) put(6, 1, 1, 15) put(6, 2, 4, 1)
  C.said = nil fireAll("BANKFRAME_OPENED") ok(D.page == "BiSTools:tool-bank" and D.frame:IsShown() and p.kicker() == "AT THE BANK", "the bank opens: the phone with it") pass(0.6)
  ok(BK.Has(1) == 15 and BK.Has(2) == 0 and p.boxes()[1][2] == "8/10", "counted", p.boxes()[1][2])
  local goods, n = BK.Goods() ok(#goods == 3 and n == 4 and goods[1].name == "Runecloth" and goods[1].n == 27, "cloth, herb, ore: no bomb, no sword, nothing of your list", #goods .. " " .. n)
  ok(row("Put 4 stacks away") and row("Thorium Ore").act.word == "KEEP" and p.big().word == "PUT 2 CONSUMES AWAY", "the page", p.big() and p.big().word)
  row("Thorium Ore").act.fn() ok(row("Put 3 stacks away") and row("Thorium Ore").sub == "stays with you" and row("Thorium Ore").act.word == "LET GO", "KEEP: this stays")
  row("Put 3 stacks away").act.fn() ok(C.getting and p.big().word == "STOP", "it runs") for _ = 1, 100 do if C.getting then pass(0.1) end end
  ok(not C.getting and count({ 0 }, 1) == 0 and count({ 0 }, 2) == 0 and count({ 0 }, 6) == 10 and count({ 0 }, 5) == 2 and count({ 0 }, 3) == 4 and count({ 6, 7 }, 1) == 42 and at(6, 1).n == 20, "away: the begun stack filled first; the rest where it was", count({ 6, 7 }, 1))
  ok(row("Put away 32 in the bank") and row("Nothing to put away"), "said", p.rows(1)[1].text)
  p.big().fn() pass(3) ok(count({ 6, 7 }, 5) == 2, "the big key: your consumables, by their own list")
  fireAll("BAG_UPDATE_DELAYED") pass(1) ok(BK.Has(1) == 42 and BK.Has(5) == 2, "counted again")
  -- FIND, and one stack out
  p.find().set("rune") ok(row("Runecloth") and #p.rows(1) == 1 and row("Runecloth").right == "x42" and row("Runecloth").act.word == "GET", "find") row("Runecloth").act.fn() pass(3)
  ok(count({ 0 }, 1) == 20 and not C.getting, "one stack, the biggest", count({ 0 }, 1)) p.keys()[1].fn() ok(BK.typed == nil and #p.keys() == 0, "CLEAR")
  -- STOP, a full bank, a fight, the bank shut
  BK.PutGoods() ok(C.getting, "") BK.PutGoods() ok(not C.getting and C.Said():find("^STOPPED"), "pressed again: STOP", C.Said()) pass(1)
  for s = 1, 6 do if not at(6, s) then put(6, s, 4, 1) end end for s = 1, 4 do if not at(7, s) then put(7, s, 4, 1) end end for _, b in ipairs({ 6, 7 }) do for s = 1, size[b] do if at(b, s).id == 1 then at(b, s).n = 20 end end end
  put(0, 9, 2, 3) for _, b in ipairs({ 6, 7 }) do for s = 1, size[b] do if at(b, s).id == 2 then at(b, s).n = 20 end end end
  BK.PutGoods() pass(3) ok(C.Said():find("^BANK FULL") and count({ 0 }, 2) == 3, "bank full: said", C.Said())
  combat = true ok(not BK.PutGoods() and not BK.GetOne(1), "not in a fight") combat = false
  BK.GetOne(4) fireAll("BANKFRAME_CLOSED") pass(1) ok(not C.getting and not C.bankOpen, "shut half way: it stops") ok(not D.frame:IsShown() and D.page == "home", "the phone goes back")
  ok(not BK.PutGoods() and not C.Carry(), "shut: no") BK.due = nil fireAll("BAG_UPDATE_DELAYED") ok(not BK.due, "shut: your bags are no business of ours")
  -- AWAY, and another character's
  clock = clock + 7200 ok(p.kicker() == "LAST LOOK 2 H AGO" and row("Runecloth") and row("In your bank") and not row("Runecloth").act, "away: what is in it", p.kicker())
  me = "Tester Two" ok(p.rows(1)[1].text:find("^Open your bank once"), "another character: not yet") BK.typed = "RUNE " ok(row("Runecloth").sub == "in the bank of Tester One", "but the search knows", row("Runecloth") and row("Runecloth").sub) BK.typed = "zzz" ok(#p.rows(1) == 1 and p.rows(1)[1].ink == "dim", "nothing found") BK.typed = nil me = "Tester One"
  for i = 1, 30 do BK.DB().chars["Tester One"].items[1000 + i] = { 1, "Many " .. i } end local l, more = BK.Find("many") ok(#l == BK.FOUND and more == 30 - BK.FOUND, "too many: the first few, and how many more")
  -- the bank not in yet; the switch
  local was = BK.DB().chars["Tester One"].at local s6, s7 = size[6], size[7] BK.DB().stay = true size[6], size[7] = 0, 0 fireAll("BANKFRAME_OPENED") pass(1) ok(BK.DB().chars["Tester One"].at == was, "no slots told: the last count stays") ok(not D.frame:IsShown(), "the switch off: the phone stays shut") size[6], size[7] = s6, s7
  -- another addon's button
  local api = BiSToolsAPI ok(api.version >= 15 and api.BankThing("x", { name = "My Addon", look = function() return { title = "Put my things away", press = function() end } end }) and row("Put my things away").act.word == "GO", "a door") BK.guests = {} ok((api.BankCount(4)) and select(2, api.BankCount(4)) == was, "BankCount")
  do                                                       -- you walk away and the game says nothing
    local up, n = _G.UnitPosition, 5 fireAll("BANKFRAME_CLOSED") pass(1) _G.UnitPosition = function() return n, 5 end BK.DB().stay = nil D.page, D.trail = "home", {} D.Show() D.Open("BiSTools:tool-town") fireAll("BANKFRAME_OPENED") pass(1) ok(D.page == "BiSTools:tool-bank" and BK.Open(), "at the bank", D.page) n = 20 pass(1.5)
    ok(D.page == "BiSTools:tool-town" and not BK.Open() and D.ring and D.ring.title == "Bank" and D.ring.need == "Connection lost", "walked away: back on the page before, and the pill says so", D.page) D.RingClear() n = 5 fireAll("BANKFRAME_OPENED") fireAll("BANKFRAME_CLOSED") ok(not NS.DeckPages.stands.bank, "shut: nobody looks any more") _G.UnitPosition = up D.page, D.trail = "home", {} D.Hide()
  end
  fireAll("BANKFRAME_CLOSED") ok(not BK.ev:GetScript("OnUpdate"), "no ticker")
  R:SetEnabled("bank", false) fireAll("BANKFRAME_OPENED") pass(1) ok(not D.frame:IsShown(), "off: nothing") fireAll("BANKFRAME_CLOSED")
  for _, nm in ipairs(names) do E[nm] = keep[nm] end
  C.List, C.Keys, C.Item, D.Bags = list0, keys0, item0, bags0
  BK.DB().chars, BK.DB().mine, BK.DB().stay, C.said, BK.due = {}, {}, nil, nil, nil D.page = "home" D.Hide()
  for t, v in pairs(on) do R:SetEnabled(t, v) end
end
