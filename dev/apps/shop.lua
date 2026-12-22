-- dev/apps/shop.lua - the enchant shop (22 Dec 2026, Arn's pick "B and C", customers bring their mats): what a line of chat asks for,
-- the line of people, one whole customer in two trades and one in one, mats pulled out at the last moment, somebody else's trade, a
-- cast that never began, an old enchant, a refused call that goes by macro after it, the ticket's secure button (one press one step,
-- never the next customer by accident), a fight, the advert, every answer hidden, and the cost.
return function(H)
  local ok, NS, R, fireAll = H.ok, H.NS, H.R, H.fireAll
  local S, Rc = NS.Shop, NS.Recipes
  local p = H.Page("shop").page
  local E, W = _G, H.W
  local names = { "C_TradeSkillUI", "C_Spell", "C_Item", "C_PartyInfo", "C_ChatInfo", "C_Timer", "GetTime", "UnitGUID", "IsPlayerSpell", "IsResting", "GetUnitName", "UnitName", "UnitExists",
    "UnitIsVisible", "CheckInteractDistance", "GetNumSubgroupMembers", "GetNumGroupMembers", "GetTradeTargetItemInfo", "GetTradeTargetItemLink", "GetTargetTradeMoney", "InitiateTrade",
    "AcceptTrade", "TradeRecipientItem7ItemButton", "StaticPopup_Visible", "StaticPopup_Hide", "DoEmote", "GetRealZoneText", "GetSubZoneText", "GetChannelList", "ChatFrameUtil", "ChatFrame_OpenChat",
    "ERR_TRADE_COMPLETE", "issecretvalue", "TradeFrame", "SendChatMessage", "InviteUnit", "LeaveParty", "InCombatLockdown", "date", "UIParent" }
  local keep, rdb = {}, Rc.DB()
  for _, n in ipairs(names) do keep[n] = rawget(E, n) end
  local sdb = S.DB()
  local was = { chars = rdb.chars, asks = rdb.asks }
  rdb.chars, rdb.asks = {}, {}
  sdb.refused, sdb.log, sdb.day, sdb.pos, sdb.ad = nil, nil, nil, nil, nil

  -- THE CLIENT
  local clock, resting = 5000, true
  E.GetTime = function() return clock end
  E.date = function(f) return f == "%Y%m%d" and "20261222" or "12:00:00" end
  E.UnitGUID = function() return "Player-1-AA" end
  E.IsPlayerSpell = function() return false end
  E.IsResting = function() return resting end
  local NAME = { [13898] = "Enchant Weapon - Fiery Weapon", [20034] = "Enchant Weapon - Crusader", [1328948] = "Enchant Boots - Speed", [20025] = "Enchant Chest - Greater Stats", [901] = "Enchant Chest - Stats",
    [902] = "Enchant Cloak - Lesser Agility", [903] = "Enchant Cloak - Minor Agility", [904] = "Enchant 2H Weapon - Agility", [905] = "Enchant Weapon - Agility", [906] = "Enchant Gloves - Agility",
    [907] = "Enchant Bracer - Greater Stamina", [908] = "Enchant Weapon - Spell Power", [909] = "Enchant Gloves - Mining", [910] = "Enchant Boots - Minor Speed", [911] = "Enchant Shield - Stamina" }
  E.C_Spell = setmetatable({ GetSpellName = function(id) return NAME[id] or ("Enchant Shield - Zzz" .. id) end }, { __index = keep.C_Spell })
  local bag, bagName = {}, { [1] = "Small Radiant Shard", [2] = "Essence of Fire" }
  E.C_Item = setmetatable({ GetItemNameByID = function(id) return bagName[id] end, GetItemCount = function(id) return bag[id] or 0 end }, { __index = keep.C_Item })
  local known = {}
  for id in pairs(NAME) do if id ~= 20034 and id ~= 1328948 and id ~= 20025 then known[id] = true end end
  Rc.Me().known, Rc.Me().have, Rc.Me().all = known, 113, 225
  Rc.kept, S.index = nil, nil

  -- WHAT DO THEY MEAN
  local function reads(text, toMe) local t = S.Reads(text, toMe) for i, id in ipairs(t) do t[i] = tostring(id) end return table.concat(t, " ") end
  local function asks(text, want, why, toMe) local got = reads(text, toMe) ok(got == want, why .. ": " .. text, got) end
  asks("LF fiery on my sword, my mats + tip", "13898", "a typed one, and a buyer may tip")
  asks("wtb |cffffffff|Henchant:20034|h[Enchanting: Enchant Weapon - Crusader]|h|r", "20034", "a link is exact")
  asks("wtb |cffffffff|Henchant:22927|h[Leatherworking: Hide of the Wild]|h|r", "", "a leather pattern's link: not for an enchanter's counter")
  asks("lf hide of the wild", "", "nor its words")
  asks("LF agi to cloak", "902", "the best agility for the cloak you know")
  asks("LF minor agility cloak", "903", "they said how strong")
  asks("LF greater stats to chest", "20025", "the strong one by name, though you know a lesser")
  asks("LF stats chest", "901", "no strength said: the one you know")
  asks("LF agi 2h weapon", "904", "two hands") asks("LF agi weapon", "905", "one hand")
  asks("LF fiery weapon and agi gloves", "13898 906", "two in one line")
  asks("LF agility, cloak", "902", "the slot after the comma")
  asks("LF 30 spell power to weapon", "908", "two words that are one")
  asks("LF healer and a tank for strat, need mana users", "", "a group looking for more")
  asks("LFW enchanter: fiery weapon, agi cloak, your mats", "", "one who sells") asks("LF work: fiery weapon, agi cloak", "", "one looking for work, though it says LF") asks("fiery is great on swords", "", "just talk")
  asks("LF mining group", "", "a word chat uses for other things too, without its slot")
  asks("agi?", "905", "to you: the slot may be left out", true) asks("can you do fiery with your mats?", "13898", "to you: asking for your mats is still buying", true)
  ok(S.Short(13898) == "Fiery Weapon" and S.Short(902) == "Cloak Lesser Agility" and S.Short(20034) == "Crusader", "short names", S.Short(902) .. " / " .. S.Short(20034))

  -- THE LINE
  local party, near, visible = {}, true, true
  E.GetUnitName = function(u) if u == "player" then return "Arn Shopkeeper" end if u == "NPC" then return W.tradeWith end return party[u] end
  E.UnitName = E.GetUnitName
  E.UnitExists = function(u) return party[u] ~= nil end
  E.UnitIsVisible = function() return visible end
  E.CheckInteractDistance = function(_, d) return d == 2 and near end
  E.GetNumSubgroupMembers = function() local n = 0 for _ in pairs(party) do n = n + 1 end return n end
  E.GetNumGroupMembers = function() local n = 0 for _ in pairs(party) do n = n + 1 end return n > 0 and n + 1 or 0 end
  local did, blocked = {}, {}
  local function said(...) local t = { ... } for i = 1, #t do t[i] = tostring(t[i]) end return table.concat(t, ",") end
  local function act(name) return function(...) did[#did + 1] = name .. " " .. said(...) if blocked[name] then fireAll("ADDON_ACTION_BLOCKED", "BiSTools", name .. "()") end end end
  E.C_PartyInfo = setmetatable({ InviteUnit = act("InviteUnit"), LeaveParty = act("LeaveParty") }, { __index = keep.C_PartyInfo })
  E.C_ChatInfo = setmetatable({ SendChatMessage = function(t, k, _, to) did[#did + 1] = k .. (to and (" " .. to) or "") .. ": " .. t if #t > 255 then error("too long") end end }, { __index = keep.C_ChatInfo })
  E.InitiateTrade, E.AcceptTrade, E.DoEmote = act("InitiateTrade"), act("AcceptTrade"), function(e, u) did[#did + 1] = "emote " .. e .. " " .. u end
  local later = {}
  E.C_Timer = setmetatable({ After = function(_, fn) later[#later + 1] = fn end }, { __index = keep.C_Timer })
  E.GetRealZoneText, E.GetSubZoneText = function() return "Orgrimmar" end, function() return "The Drag" end
  E.ERR_TRADE_COMPLETE = "Trade complete."
  local function last(k) return did[#did - (k or 0)] end
  local function word() local b = p.big(1) return b.word end
  local function press() local b = p.big(1) if b.macro then b.after() else b.fn() end return last() end
  local function row(text) for _, r in ipairs(p.rows(1)) do if r.text and r.text:find(text, 1, true) then return r end end end

  R:SetEnabled("shop", true) R:SetEnabled("shop", false)
  S.ev.RegisterUnitEvent = function(self, e, u) if u == "player" then self:RegisterEvent(e) end end
  R:SetEnabled("shop", true)
  S.running = nil
  local function says(text, who, ev) fireAll(ev or "CHAT_MSG_CHANNEL", text, who) end
  ok(word() == "NOBODY IN LINE" and row("Listening to town chat"), "nobody yet")
  says("LFW enchanting, fiery weapon", "Seller Man") says("LF fiery weapon", "Arn Shopkeeper")
  ok(#S.line == 0, "sellers and yourself: not in line")
  says("LF crusader", "Juniper Vale") clock = clock + 5
  says("LF agi cloak", "Tobin Reed") clock = clock + 5
  says("hi, inv for fiery weapon pls", "Mira Dawn", "CHAT_MSG_WHISPER")
  says("hello how are you", "Nobody Much", "CHAT_MSG_WHISPER")
  ok(#S.line == 3 and S.Sorted()[1].name == "Mira Dawn" and S.Sorted()[2].name == "Tobin Reed" and S.Sorted()[3].name == "Juniper Vale", "a whisper first, then chat, the one you cannot do last")
  ok(word() == "INVITE MIRA" and row("Tobin Reed").side and row("You don't have it") and row("Juniper Vale").sub:find("Crusader", 1, true), "the counter shows them", word())
  local mira = 0 for _, r in ipairs(p.rows(1)) do if r.text == "Mira Dawn" then mira = mira + 1 end end
  ok(mira == 1, "the one being served is not in the line below too", mira)
  ok(rdb.asks[20034] == 1, "the one you cannot do counts in Recipes")
  says("LF agi cloak", "Tobin Reed") ok(#S.line == 3 and #S.InLine("Tobin Reed").orders == 1, "the same ask again: once")
  ok(H.Page("shop").badge() == 2 and #did == 0, "nobody was invited or written to by itself", #did)

  -- ONE CUSTOMER, TWO TRADES: you do not carry the mats
  local offer, gear, pending, tip = {}, nil, nil, 0
  E.GetTradeTargetItemInfo = function(i)
    if i == 7 then if gear then return gear, 1, 1, 3, true, pending, 77 end return nil, nil, 0, nil, nil, nil, 0 end
    local o = offer[i]
    if o then return bagName[o[1]], 1, o[2], 1, true, nil, o[1] end
    return nil, nil, 0, nil, nil, nil, 0
  end
  E.GetTargetTradeMoney = function() return tip end
  local schem = { reagentSlotSchematics = { { reagents = { { itemID = 1 } }, quantityRequired = 4, required = true }, { reagents = { { itemID = 2 } }, quantityRequired = 1, required = true },
    { reagents = { { itemID = 9 } }, quantityRequired = 1, required = false } } }
  E.C_TradeSkillUI = { GetRecipeSchematic = function(id) return id == 13898 and schem or nil end, CraftEnchant = act("CraftEnchant"), OpenTradeSkill = act("OpenTradeSkill"), OpenRecipe = act("OpenRecipe"),
    GetCraftableCount = function() return 1 end }
  E.TradeRecipientItem7ItemButton = { Click = function() did[#did + 1] = "slot 7" end }
  E.StaticPopup_Visible = function(w) return W.popup == w and w or nil end
  E.StaticPopup_Hide = function(w) if W.popup == w then W.popup = nil end end
  local function opens(who) W.tradeWith = who offer, gear, pending, tip = {}, nil, nil, 0 fireAll("TRADE_SHOW") end
  local function put(i, id, n) offer[i] = id and { id, n } or nil fireAll("TRADE_TARGET_ITEM_CHANGED", i) end
  local function complete()
    fireAll("TRADE_ACCEPT_UPDATE", 1, 1)
    for _, o in pairs(offer) do bag[o[1]] = (bag[o[1]] or 0) + o[2] end
    if pending then bag[1], bag[2] = (bag[1] or 0) - 4, (bag[2] or 0) - 1 end
    fireAll("TRADE_CLOSED") offer, gear, pending, tip = {}, nil, nil, 0 fireAll("TRADE_CLOSED")
    fireAll("UI_INFO_MESSAGE", 1, "Trade complete.")
  end

  press()
  ok(last() == "InviteUnit Mira Dawn" and last(1) == "WHISPER Mira Dawn: Hi! Inviting you for Fiery Weapon. Mats: 4 Small Radiant Shard, 1 Essence of Fire. I'm in Orgrimmar, The Drag.", "INVITE: the whisper with the mats and the spot, then the invite", last(1))
  ok(word() == "WAITING FOR MIRA TO JOIN", "their turn", word())
  local n = #did press() ok(#did == n, "a press on their turn does nothing")
  clock = clock + S.JOIN ok(word() == "INVITE MIRA AGAIN", "half a minute: again") press() ok(last() == "InviteUnit Mira Dawn" and last(1):find("^InviteUnit"), "again: no second whisper", last(1))
  party.party1, visible, near = "Mira Dawn", false, false fireAll("GROUP_ROSTER_UPDATE")
  ok(word() == "MIRA IS ON THE WAY", "in the party, not in sight", word()) visible = true
  local b = p.big(1) ok(b.macro == "/target party1\n/tm !8" and word() == "TARGET AND MARK", "the mark is a secure macro", b.macro) press()
  ok(word() == "MIRA IS WALKING UP", "marked, too far to trade", word()) near = true
  ok(word() == "OPEN TRADE" and press() == "InitiateTrade party1" and word() == "ASKED MIRA TO TRADE", "OPEN TRADE") clock = clock + S.ASK ok(word() == "OPEN TRADE", "no answer: again")
  press() opens("Mira Dawn")
  ok(word() == "WAITING FOR THE MATS" and p.say():find("Still 4 Small Radiant Shard, 1 Essence of Fire", 1, true), "what is missing", p.say())
  put(1, 1, 3) put(2, 2, 1) ok(p.say():find("Still 1 Small Radiant Shard", 1, true), "one short", p.say())
  put(3, 1, 1) tip = 50000 fireAll("TRADE_MONEY_CHANGED")
  ok(word() == "TAKE THE MATS" and p.say():find("with a tip", 1, true), "all there, two stacks counted together; your bags hold none: take them", word())
  press() ok(last():find("^AcceptTrade"), "accept") fireAll("TRADE_ACCEPT_UPDATE", 1, 0) ok(word() == "MIRA HAS TO ACCEPT", "their turn")
  complete()
  ok(S.Day().tips == 50000 and p.boxes(1)[2][2]:find("5g", 1, true) and word() == "OPEN TRADE AGAIN", "taken, the tip counted, a second trade", word())
  press() opens("Mira Dawn") ok(word() == "WAITING FOR THEIR ITEM", "the mats were given: no second ask for them", word())
  gear = "Krol Blade" fireAll("TRADE_TARGET_ITEM_CHANGED", 7) ok(word() == "ENCHANT: FIERY WEAPON", "their sword is in", word())
  press() ok(last() == "slot 7" and last(1) == "CraftEnchant 13898,1", "the cast, then their slot", last(1))
  ok(word() == "ENCHANTING", "a moment for the cast") fireAll("UNIT_SPELLCAST_START", "player") clock = clock + 9 ok(word() == "ENCHANTING", "as long as it casts")
  pending = "Fiery Weapon" fireAll("UNIT_SPELLCAST_STOP", "player") fireAll("TRADE_TARGET_ITEM_CHANGED", 7)
  ok(word() == "ACCEPT", "on it: accept", word()) press() ok(last():find("^AcceptTrade"), "accepted")
  complete()
  ok(word() == "THANK AND NEXT" and (bag[1] or 0) == 0, "done", word())
  S.Pick(S.cur, 13898, true) opens("Mira Dawn") ok(word() == "WAITING FOR THE MATS", "the same one again: its own mats, the first ones are spent", word())
  fireAll("TRADE_CLOSED") S.cur.orders[2] = nil
  says("could you do agi gloves too?", "Mira Dawn", "CHAT_MSG_PARTY") says("LF agi gloves", "Party Friend", "CHAT_MSG_PARTY")
  ok(#S.cur.orders == 2 and S.Order(S.cur).spell == 906 and word() == "OPEN TRADE" and #S.line == 2, "one more, said in party chat; another member is no customer", word())
  S.cur.orders[2] = nil
  n = #did press()
  ok(did[n + 1] == "PARTY: All done, enjoy it! Thank you." and did[n + 2] == "emote THANK party1" and #did == n + 2 and S.Day().served == 1 and not S.cur, "thanks, and out", did[n + 1])
  later[#later]() ok(last():find("^LeaveParty"), "a moment later the party is left") party = {}
  ok(word() == "INVITE TOBIN" and p.boxes(1)[1][2] == "1", "the next one", word())

  -- A FRIEND ALREADY IN YOUR PARTY, IN ONE TRADE: you carry the mats
  S.line = {} says("fiery?", "Mira Dawn", "CHAT_MSG_WHISPER") party.party1, party.party2 = "Old Friend", "Mira Dawn"
  n = #did ok(word() == "START WITH MIRA", "already with you", word()) press() ok(#did == n and p.big(1).macro:find("party2", 1, true), "no invite, no whisper, the right one of the two") press()
  bag = { [1] = 9, [2] = 3 } press() opens("Mira Dawn")
  gear = "Krol Blade" ok(word() == "WAITING FOR THE MATS", "yours are not theirs: the mats first, always", word())
  put(1, 1, 4) put(2, 2, 1) ok(word() == "ENCHANT: FIERY WEAPON", "theirs are in, yours do the work: one trade", word())
  press() clock = clock + S.GRACE ok(word() == "OPEN ENCHANTING", "no cast began: the window", word()) press() ok(last() == "OpenRecipe 13898" and last(1) == "OpenTradeSkill 333", "at that recipe")
  ok(word() == "ENCHANT: FIERY WEAPON" and p.say():find("Press Create", 1, true), "again, and what to do by hand") press()
  W.popup = "TRADE_REPLACE_ENCHANT" fireAll("TRADE_REPLACE_ENCHANT", "Fiery Weapon", "Lifestealing") ok(word() == "REPLACE THE OLD ONE" and p.say():find("Lifestealing", 1, true), "an old enchant: its own press", word())
  E.C_Item.ReplaceTradeEnchant = act("Replace") press() ok(last():find("^Replace") and not W.popup, "answered, the box is gone") ok(word() == "ENCHANTING", "and it casts")
  fireAll("UNIT_SPELLCAST_START", "player") fireAll("UNIT_SPELLCAST_STOP", "player") clock = clock + S.GRACE ok(word() == "ENCHANT: FIERY WEAPON", "you moved: cast it again", word())
  press() fireAll("UNIT_SPELLCAST_START", "player") pending = "Fiery Weapon" fireAll("UNIT_SPELLCAST_STOP", "player")
  ok(word() == "ACCEPT", "on it")
  local b2 = p.big(1) put(2, nil) n = #did b2.fn()
  ok(#did == n and word() == "THEIR MATS ARE GONE", "they pulled a mat out as you pressed ACCEPT: nothing is accepted", word())
  put(2, 2, 1) press() complete() ok(word() == "THANK AND NEXT", "back in: done") n = #later press() ok(#later == n and not S.cur, "your own party: you stay in it") party = {}
  S.line = {} says("fiery?", "Mira Dawn", "CHAT_MSG_WHISPER") party.party1 = "Mira Dawn" press() S.cur.orders[1].done = true n = #later press() ok(#later == n and not S.cur, "just the two of you, but the shop did not make that party: you stay")
  party = {}

  -- SOMEBODY ELSE'S TRADE, AND ONE WHO OPENS IT THEMSELVES
  S.line = {} says("fiery pls", "Mira Dawn", "CHAT_MSG_WHISPER") press() party.party1 = "Mira Dawn" press()
  opens("Total Stranger") put(1, 1, 4) put(2, 2, 1) ok(word() == "SOMEBODY ELSE'S TRADE", "not your customer", word()) tip = 990000 fireAll("TRADE_MONEY_CHANGED") complete()
  ok(S.Day().tips == 50000 and not next(S.cur.got), "their mats and gold are not booked on yours")
  S.Skip(S.cur) ok(last():find("^LeaveParty") and not S.cur, "SKIP: out, and the party made for them is left") party = {}
  says("agi cloak pls", "Tobin Reed", "CHAT_MSG_WHISPER") opens("Tobin Reed") ok(S.cur and S.cur.name == "Tobin Reed" and word() == "WAITING FOR THE MATS", "one in line who opens the trade himself: served", word())
  gear = "Cape" put(1, 1, 1) ok(word():find("^ENCHANT") ~= nil, "mats the client will not name: what they put in, and what you can make", word()) fireAll("TRADE_CLOSED") S.Skip(S.cur)

  -- WHAT DO THEY WANT
  says("inv pls", "Quiet One", "CHAT_MSG_WHISPER") ok(word() == "INVITE QUIET" and row("Quiet One").sub == "has not said what yet", "an advert's inv: lined up")
  row("Quiet One").act.fn() ok(row("What does Quiet want?") and not p.big(1), "WHAT: pick it") row("Cloak").act.fn() ok(p.rows(1)[2].text == "Lesser Agility", "the best first", p.rows(1)[2].text) row("Minor Agility").act.fn()
  ok(S.Order(S.Top()).spell == 903 and row("Quiet One").sub == "Cloak Minor Agility", "picked", row("Quiet One").sub)
  row("Quiet One").act.fn() ok(p.keys(1)[1].word == "BACK") p.keys(1)[1].fn() ok(word() == "INVITE QUIET", "BACK")
  clock = clock + S.STALE + 1 ok(word() == "NOBODY IN LINE", "a quarter of an hour later: gone")

  -- REFUSED BY THE GAME: said, written down, and by macro the next time
  says("fiery pls", "Mira Dawn", "CHAT_MSG_WHISPER") blocked.InviteUnit = true press() blocked.InviteUnit = nil
  ok(sdb.refused.invite == "InviteUnit()" and p.say() == "THE GAME REFUSED THAT: PRESS AGAIN" and p.big(1).macro == "/invite Mira Dawn", "a refused invite: the game's own command from now on", p.big(1).macro)
  n = #did press() ok(#did == n and word() == "WAITING FOR MIRA TO JOIN", "the macro did it: our code keeps out") party.party1 = "Mira Dawn" press()
  sdb.refused.trade = "x" ok(p.big(1).macro == "/target party1\n/trade", "the trade too") press() opens("Mira Dawn") put(1, 1, 4) put(2, 2, 1) gear = "Blade" pending = "Fiery Weapon" sdb.refused.accept = "x"
  ok(p.big(1).macro == "/click TradeFrameTradeButton", "and the accept", p.big(1).macro)
  fireAll("ADDON_ACTION_BLOCKED", "OtherAddon", "InitiateTrade()") clock = clock + 5 fireAll("ADDON_ACTION_BLOCKED", "BiSTools", "InitiateTrade()") ok(sdb.refused.trade == "x", "not ours, or long after: not this press")
  for _, l in ipairs(sdb.log) do if l:find("Mira", 1, true) then ok(false, "a name in the log: " .. l) end end
  ok(#sdb.log > 0 and #sdb.log <= S.LOG_MAX, "the log: what each press did, no names")
  sdb.refused = nil

  -- THE TICKET
  E.UIParent = CreateFrame("Frame") E.UIParent.GetWidth = function() return 1920 end
  S.PaintTicket()
  local f = S.ticket
  local TF = { shown = true } function TF:IsShown() return self.shown end function TF:GetEffectiveScale() return 1 end function TF:GetLeft() return 20 end function TF:GetRight() return 360 end function TF:GetTop() return 600 end
  E.TradeFrame = TF S.PaintTicket()
  ok(f and f:IsShown() and f.go.template == "SecureActionButtonTemplate" and f.go.word.text == "ACCEPT" and f.name.text == "Mira" and f.what.text == "Fiery Weapon", "the ticket: who, what, the button", f and f.go.word.text)
  ok(f.point[2] == UIParent and f.point[4] == 366, "beside the trade window, by numbers (anchored to it, it would be protected)", tostring(f.point[4]))
  f.next:GetText() ok(f.next.text == "Nobody after this one", "who is next", f.next.text)
  local function click(btn, down) f.go.scripts.PostClick(f.go, btn or "LeftButton", down or false) end
  n = #did click("LeftButton", true) ok(#did == n, "the press itself: nothing yet") click("RightButton") ok(#did == n, "a right-click: nothing") click() ok(#did == n + 1 and last():find("^AcceptTrade"), "the release: one step")
  complete() S.PaintTicket() ok(f.go.word.text == "THANK AND NEXT", "it moves on", f.go.word.text)
  says("cloak agi", "Tobin Reed", "CHAT_MSG_WHISPER") ok(f.next.text == "Next: Tobin", "the next one shows at once", f.next.text) click("LeftButton", true) click() party = {}
  ok(f:IsShown() and f.go.word.text == "INVITE TOBIN", "straight on to the next", f.go.word.text)
  n = #did click("LeftButton", true) S.Drop(S.InLine("Tobin Reed")) says("fiery pls", "Another One", "CHAT_MSG_WHISPER") S.PaintTicket() ok(f.go.word.text == "INVITE ANOTHER") click()
  ok(#did == n and not S.cur, "the line changed under the finger: nobody is invited by a click meant for another")
  click("LeftButton", true) click() party.party1 = "Another One" S.PaintTicket() ok(f.go.attrs["*macrotext1"] == "/target party1\n/tm !8" and f.go.attrs["*type1"] == "macro", "the mark: its macro") click("LeftButton", true) click()
  ok(f.go.attrs["*type1"] == nil and f.go.word.text == "OPEN TRADE", "and off the button after it", f.go.word.text)
  E.InCombatLockdown = function() return false end fireAll("PLAYER_REGEN_DISABLED") ok(not f:IsShown(), "a fight: put away before the lockdown") E.InCombatLockdown = function() return true end
  S.PaintTicket() fireAll("GROUP_ROSTER_UPDATE") ok(not f:IsShown() and word() == "YOU ARE IN A FIGHT", "and left alone in it") E.InCombatLockdown = keep.InCombatLockdown fireAll("PLAYER_REGEN_ENABLED") ok(f:IsShown(), "back after it")
  f.x.scripts.OnClick(f.x) ok(not f:IsShown() and S.cur, "the X: put away, the customer stays") p.big(1).fn() ok(f:IsShown(), "a press in the phone brings it back")
  sdb.ticket = false S.PaintTicket() ok(not f:IsShown(), "switched off") sdb.ticket = nil S.PaintTicket()
  TF.shown = false f.scripts.OnDragStart(f) f:ClearAllPoints() f:SetPoint("CENTER", UIParent, "CENTER", 50, 60) f.scripts.OnDragStop(f) ok(sdb.pos and sdb.pos[1] == "TOPLEFT" and sdb.pos[3] == 12, "dragged: kept") sdb.pos = nil S.open = true f.scripts.OnDragStart(f) f.scripts.OnDragStop(f) ok(not sdb.pos, "dragged beside a trade: not its home") S.open = nil
  S.Skip(S.cur) S.line = {} S.PaintTicket() ok(not f:IsShown(), "nobody left: gone") E.TradeFrame = keep.TradeFrame party = {}

  -- a long name and a long enchant: nothing runs over its place
  says("greater stamina bracer pls", "Christophorusmaximus Longname", "CHAT_MSG_WHISPER") S.running = true
  S.PaintTicket()
  local function fits() return f.go.word:GetStringWidth() <= S.W - 28 and f.name:GetStringWidth() + f.what:GetStringWidth() <= S.W - 42 and f.next:GetStringWidth() <= S.W - 66 end
  ok(fits() and f.what.text:find("^Bracer"), "long words fit the ticket", f.go.word.text .. " / " .. f.name.text .. " / " .. f.what.text) press() ok(fits(), "waiting too", f.go.word.text)
  S.Skip(S.cur)

  -- THE ADVERT
  E.GetChannelList = function() return 1, "General", false, 3, "Trade", false, 4, "Trade (Services)", false end
  local typed E.ChatFrameUtil = { OpenChat = function(t) typed = t end }
  p.keys(1)[1].fn() ok(typed == "/3 LFW Enchanting: Fiery Weapon and 112 more. Your mats, tips welcome. Whisper me what you need!" and p.say() == "IT IS IN YOUR CHAT BOX: PRESS ENTER", "in the chat box, for Trade, your Enter", typed)
  ok(not S.adAt, "not sent yet") says(typed:sub(4), "Arn Shopkeeper") clock = clock + 120 ok(S.adAt and p.say() == "Last advert 2 min ago" and #S.line == 0, "your own line went by: sent", p.say())
  H.S("shop ad Cheap enchants, my words") p.keys(1)[1].fn() ok(typed == "/3 Cheap enchants, my words", "your own words", typed) H.S("shop ad auto") ok(not sdb.ad, "and back") H.S("shop log") H.S("shop reset") H.S("shop")
  E.GetChannelList = function() return 1, "General", false, 4, "Trade (Services)", false end typed = nil p.keys(1)[1].fn() ok(not typed and p.say() == "NO TRADE CHANNEL HERE", "no trade channel: said")

  -- FULL
  for i = 1, S.LINE_MAX + 3 do says("LF fiery weapon", "Buyer N" .. i) end ok(#S.line == S.LINE_MAX, "the line has an end", #S.line)
  says("fiery pls", "Whisper Er", "CHAT_MSG_WHISPER") ok(#S.line == S.LINE_MAX and S.Top().name == "Whisper Er" and not S.InLine("Buyer N1"), "a whisper always gets in") S.line = {}

  -- OUT OF TOWN, HIDDEN, LEAN
  resting = false fireAll("PLAYER_UPDATE_RESTING") says("LF fiery weapon", "Far Away") ok(#S.line == 0 and not S.town, "out of a town: deaf") resting = true fireAll("PLAYER_UPDATE_RESTING")
  says("fiery pls", "Mira Dawn", "CHAT_MSG_WHISPER") S.running = true press() party.party1 = "Mira Dawn"
  E.issecretvalue = function() return true end
  local fine, err = pcall(function() opens("Mira Dawn") put(1, 1, 4) p.rows(1) p.boxes(1) p.big(1) p.say() S.PaintTicket() says("LF fiery weapon", "X Y") complete() S.Advertise() end)
  E.issecretvalue = keep.issecretvalue ok(fine, "every answer hidden: it paints, nothing throws", err)
  local Cost = dofile("../_bisdev/dev/cost.lua")
  S.Shut() S.PaintTicket()
  local nT, by = Cost.Count(function() for _ = 1, 10 do f.scripts.OnUpdate(f, S.TICK) end end)
  ok(f:IsShown() and nT > 0 and nT <= 400, "the ticket, five seconds: at most 400 questions", nT .. " " .. Cost.Top(by, 5))
  local nC, by2 = Cost.Count(function() for _ = 1, 100 do S.Hear("hello there friends", "S T", "channel") end end)
  ok(nC <= 1200, "a hundred chat lines that ask for nothing", nC .. " " .. Cost.Top(by2, 4))
  S.cur, S.line = nil, {} S.PaintTicket()
  local nH = Cost.Count(function() for _ = 1, 10 do if f:IsShown() then f.scripts.OnUpdate(f, S.TICK) end end end) ok(nH == 0, "put away: nothing", nH)

  -- put it back
  S.cur = nil R:SetEnabled("shop", false) ok(not S.town and not f:IsShown() and #S.line == 0, "the app off: deaf and gone")
  for _, k in ipairs(names) do E[k] = keep[k] end
  rdb.chars, rdb.asks = was.chars, was.asks
  sdb.refused, sdb.log, sdb.day, sdb.pos, sdb.served, sdb.tips = nil, nil, nil, nil, nil, nil
  S.index, S.mats, S.running, S.said, S.adAt, S.advert, Rc.kept, Rc.heard, W.tradeWith, W.popup = nil, nil, nil, nil, nil, nil, nil, nil, nil, nil
end
