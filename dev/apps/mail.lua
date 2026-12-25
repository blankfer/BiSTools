-- dev/apps/mail.lua - the mailbox in the phone (Tools/Mail.lua, 23 Dec 2026): what a mail is, taking a kind of it, what is never taken, letters, the
-- name for the game's own window, what is kept for later; and Notices' "log out and in" after a death.
return function(H)
  local ok, NS, R, fireAll, E = H.ok, H.NS, H.R, H.fireAll, _G
  local ML, W, D, TN = NS.Mail, NS.Notices, BiSTheme.Deck, NS.Town
  local app = H.Page("mail") local p = app.page
  local names = { "GetTime", "GetServerTime", "InCombatLockdown", "C_Timer", "PlaySound", "IsInRaid", "IsInInstance", "UnitIsAFK", "GetCurrentKeyBoardFocus", "issecretvalue", "GetUnitName", "UnitName", "C_Mail", "HasNewMail",
    "GetLatestThreeSenders", "GetInboxNumItems", "GetInboxHeaderInfo", "GetInboxInvoiceInfo", "GetInboxText", "InboxItemCanDelete", "HasInboxItem", "TakeInboxMoney", "TakeInboxItem", "GetInboxItem", "GetInboxItemLink", "SendMailFrame",
    "SendMailNameEditBox", "UnitIsDeadOrGhost", "AUCTION_EXPIRED_MAIL_SUBJECT", "AUCTION_REMOVED_MAIL_SUBJECT", "AUCTION_OUTBID_MAIL_SUBJECT", "AUCTION_SOLD_MAIL_SUBJECT", "AUCTION_WON_MAIL_SUBJECT", "SendMail", "DeleteInboxItem" }
  local keep, on, bags, moments, free0, keeps0 = {}, {}, D.Bags, D.Moments, TN.Free, TN.Keeps
  for _, n in ipairs(names) do keep[n] = rawget(E, n) end
  for _, t in ipairs({ "deck", "nav", "town", "mail" }) do on[t] = R:Enabled(t) end
  R:SetEnabled("deck", true) R:SetEnabled("nav", false) R:SetEnabled("town", false) R:SetEnabled("mail", true)
  local clock, combat, later, me, room, dead = 90000, false, {}, "Tester One", 10, false
  E.GetTime = function() return clock end E.GetServerTime = function() return 5000000 + math.floor(clock) end E.InCombatLockdown = function() return combat end
  E.PlaySound = function() return true end E.IsInRaid = function() return false end E.IsInInstance = function() return false, "none" end E.UnitIsAFK = function() return false end E.GetCurrentKeyBoardFocus = function() end
  E.issecretvalue = function() return false end E.GetUnitName = function() return me end E.UnitName = function() return "Tester" end E.UnitIsDeadOrGhost = function() return dead end
  E.C_Timer = { After = function(s, fn) later[#later + 1] = { at = clock + s, fn = fn } end, NewTicker = keep.C_Timer and keep.C_Timer.NewTicker }
  E.AUCTION_EXPIRED_MAIL_SUBJECT, E.AUCTION_REMOVED_MAIL_SUBJECT, E.AUCTION_OUTBID_MAIL_SUBJECT = "Auktion abgelaufen: %s", "Auktion abgebrochen: %s", "%s: Gebot (zu) niedrig"
  E.AUCTION_SOLD_MAIL_SUBJECT, E.AUCTION_WON_MAIL_SUBJECT = "Verkauft: %s", nil
  E.SendMail = function() error("we never send") end E.DeleteInboxItem = function() error("we never delete") end
  D.Bags = function() return room, room, 60 end local town = false D.Moments = function() return { town = town } end

  -- THE BOX: a server that answers a moment later, one thing at a time
  local clash local box, pend, slow, took, stuck, extra = {}, false, 0.1, {}, {}, 0
  local function add(m) m.i = nil box[#box + 1] = m return m end
  local function busy(fn) if pend then clash = true return end pend = true E.C_Timer.After(slow, function() pend = false fn() fireAll("MAIL_INBOX_UPDATE") end) end
  local function empty(m) if (m.gold or 0) == 0 and (m.items or 0) == 0 and m.kind ~= "letter" then for i, x in ipairs(box) do if x == m then table.remove(box, i) end end end end
  E.C_Mail = { IsCommandPending = function() return pend end }
  E.GetInboxNumItems = function() return #box, #box + extra end
  E.GetInboxHeaderInfo = function(i) local m = box[i] if not m then return nil end return "a", "b", m.from or "Auktionshaus", m.subject or "", m.gold or 0, m.cod or 0, m.left or 29.5, m.items or 0, m.read, nil, nil, nil, m.gm end
  E.GetInboxInvoiceInfo = function(i) local v = box[i] and box[i].inv if v then return unpack(v, 1, 10) end end
  E.GetInboxText = function(i) local m = box[i] m.read = true return m.text end E.InboxItemCanDelete = function(i) return box[i].del == true end
  E.HasInboxItem = function(i, s) return s <= (box[i].items or 0) end
  E.TakeInboxMoney = function(i) local m = box[i] ok(not m.cod and not m.gm, "never one that asks for gold") if stuck[m] then return end busy(function() took[#took + 1] = "g" .. m.gold m.gold = 0 empty(m) end) end
  E.TakeInboxItem = function(i, s) local m = box[i] ok(not m.cod and not m.gm and s <= m.items, "a real slot of an own mail") if stuck[m] == "no" then return fireAll("MAIL_FAILED", 77) end if stuck[m] then return end busy(function() took[#took + 1] = "i" m.items, room = m.items - 1, room - 1 empty(m) end) end
  E.GetInboxItemLink = function() return "|Hitem:4338::|h[x]|h" end E.GetInboxItem = function() return "x", 4338, 1, 5 end
  E.HasNewMail = function() return #box > 0 end E.GetLatestThreeSenders = function() return "Auktionshaus", "Friend Two" end
  local function tick() for i = #later, 1, -1 do local x = later[i] if x and x.at <= clock then table.remove(later, i) x.fn() end end local f = D.ringFrame if f and f:IsShown() then f:GetScript("OnUpdate")(f, 0.1) end end
  local function pass(s) local till = clock + s while clock < till - 1e-6 do clock = clock + 0.05 tick() end end
  local function row(words) for _, r in ipairs(p.rows(1)) do if r.text == words then return r end end end
  local function find(id) for _, x in ipairs((D.NotifyList())) do if x.id == id then return x end end end
  local function clean() D.RingClear() pass(3) D.notes, D.noteWait, D.noteShown, D.noteHeld = {}, {}, {}, {} D.Mine().past, D.Mine().seen, D.Store().notify = {}, {}, nil end
  local function show() fireAll("MAIL_SHOW") fireAll("MAIL_INBOX_UPDATE") pass(0.3) end
  BiSTheme.DECK_LOGIN = true W.due = nil ML.DB().chars, ML.DB().heard, ML.DB().stay = {}, nil, nil D.page = "home" D.Hide() clean()

  -- WHAT A MAIL IS, in any language
  ok(("50% (a.b)"):match(ML.Like("%d%% (%s)")) == "50" and ML.Like(nil) == nil, "a pattern from the client's own words", ML.Like("%d%% (%s)"))
  ok(("Kupfer - gewonnen"):match(ML.Like("%2$s - gewonnen")) == "Kupfer", "the name in front, a numbered place")
  local function sold(n, g, cut) return add({ inv = { "seller", n, "x", g, g, 0, cut or 0 }, subject = "Verkauft: " .. n, gold = g }) end
  sold("Runecloth", 50000, 2500) sold("Runecloth", 50000, 2500) sold("Crystal", 120000, 6000)
  add({ inv = { "seller_temp_invoice", "Dust", "x", 40000, 40000, 100, 2000, 60, 20, 5 }, subject = "Unterwegs: Dust" })
  add({ inv = { "buyer", "Flask", "x", 1, 1 }, subject = "Gewonnen: Flask", items = 1 })
  add({ subject = "Auktion abgelaufen: Bar", items = 1 }) add({ subject = "Auktion abgelaufen: Bar", items = 1 }) add({ subject = "Auktion abgebrochen: Rod", items = 1 }) add({ subject = "Sword: Gebot (zu) niedrig", gold = 700 })
  local note = add({ kind = "letter", from = "Friend Two", subject = "hello", text = "Thanks for the bags!", gold = 5, items = 2, left = 2.2 })
  add({ kind = "letter", from = "Friend Two", subject = "hello", text = "Second", read = true })
  add({ from = "Somebody", subject = "Cheap!", cod = 400000, items = 1 }) add({ from = "The Game", subject = "Restored", gm = true, items = 1, gold = 9 })
  -- the box opens: the phone comes with it
  show()
  local s = ML.sum
  ok(D.page == "BiSTools:tool-mail" and D.frame:IsShown(), "the mailbox opens: the phone on Mail")
  ok(s.sold.n == 3 and s.sold.gold == 220000 and #s.sold.names == 2 and s.way.n == 1 and s.way.coming == 38100 and s.way.eta == "20:05" and s.won.n == 1 and s.expired.n == 2 and s.cancelled.n == 1 and s.outbid.gold == 700 and s.letter.n == 2 and s.cod.n == 1 and s.gm.n == 1, "every kind told apart, by invoice or by the client's own words", s.way.coming)
  ok(p.kicker() == "13 LETTERS" and row("Sold  3").right == "+22g" and row("Sold  3").sub == "Runecloth, Crystal" and row("On its way  1").act == nil and row("On its way  1").sub == "the gold comes at 20:05" and row("Somebody").right == "asks 40g" and row("Somebody").act == nil and row("From the game  1").act == nil, "the page", p.kicker())
  ok(p.big().word == "TAKE 3 SOLD  +22g" and app.badge() == 8 and p.boxes()[1][2] == "22g 7s", "the big key", p.big().word .. " " .. p.boxes()[1][2])
  -- TAKE one kind
  p.big().fn() ok(ML.run and p.big().word == "STOP" and p.kicker() == "TAKING 1 OF 3" and #p.keys() == 0, "it runs", p.kicker()) pass(0.2) ok(p.kicker() == "TAKING 2 OF 3", "counting", p.kicker()) pass(3)
  ok(not ML.run and ML.said == "+22g from 3 sales, the house kept 1g 10s" and #took == 3 and #box == 10 and not ML.sum.sold, "sold: taken, a receipt, nothing else touched", ML.said)
  -- TAKE ALL: never letters, never pay to open
  local all = p.keys()[2] ok(all.word == "TAKE ALL", "") all.fn() pass(6)
  ok(ML.said == "+7s, 4 items" and #box == 5 and ML.sum.letter.n == 2 and ML.sum.cod.n == 1 and ML.sum.gm.n == 1 and ML.sum.way.n == 1 and note.gold == 5, "all from the auction house; letters, pay to open and the game's own stay", ML.said .. " " .. #box)
  ok(#p.keys() == 1 and p.big() == nil, "nothing left to take")
  ML.Take({ cod = true, gm = true, letter = true }) pass(2) ok(#box == 5 and ML.said == "Nothing to take", "not even when asked for", ML.said)
  -- STOP; one that will not come; full bags; a fight; the box shut
  room = 10 for _ = 1, 4 do add({ subject = "Auktion abgelaufen: Bar", items = 1 }) end fireAll("MAIL_INBOX_UPDATE") pass(0.3)
  p.big().fn() pass(0.2) p.big().fn() local n = #took pass(2) ok(not ML.run and ML.said:find("^Stopped: 1 item") and #took <= n + 1, "STOP", ML.said)
  local bad = add({ subject = "Auktion abgebrochen: Unique", items = 1 }) stuck[bad] = "no" sold("Ore", 100) fireAll("MAIL_INBOX_UPDATE") pass(0.3)
  p.keys()[2].fn() pass(2.2) ok(ML.said:find("^Some would not come: %+1s from 1 sale, %d items") and bad.items == 1 and not ML.sum.sold and not ML.sum.expired, "one you may not have twice is left, the rest comes", ML.said)
  stuck[bad] = true ML.Take({ cancelled = true }) pass(4) ok(ML.run, "no answer: patience") pass(9) ok(not ML.run and ML.said == "Some would not come", "then let go", ML.said) for i, x in ipairs(box) do if x == bad then table.remove(box, i) end end
  room = 1 add({ subject = "Auktion abgelaufen: Bar", items = 1 }) add({ subject = "Auktion abgelaufen: Bar", items = 1 }) sold("Ore", 200) fireAll("MAIL_INBOX_UPDATE") pass(0.3) p.keys()[2].fn() pass(4)
  ok(ML.said == "Bags full: +2s from 1 sale, 1 item" and room == 0 and ML.sum.expired.n == 1, "bags full: gold still comes, it says so", ML.said) room = 10
  combat = true ML.Take({ expired = true }) ok(not ML.run and ML.said == "Not now", "not in a fight") combat = false ML.Take({ expired = true }) combat = true pass(1) ok(not ML.run and ML.said:find("^A fight"), "a fight stops it", ML.said) combat = false
  -- another addon's take on its way: wait for it; a long run; one that asks for gold whatever it is called
  local a1, a2 = sold("Ore", 300), add({ subject = "Sword: Gebot (zu) niedrig", gold = 800 }) fireAll("MAIL_INBOX_UPDATE") pass(0.3) pend = true n = #took ML.Take({ sold = true, outbid = true }) pass(0.5) ok(#took == n and ML.run and not clash, "somebody else is taking: ours waits") pend = false pass(2)
  ok(a1.gold == 0 and a2.gold == 0 and ML.said == "+11s", "gold back is not a sale", ML.said) ok(not clash, "never two at once")
  local most = ML.MOST ML.MOST = 1 sold("Ore", 100) sold("Ore", 100) fireAll("MAIL_INBOX_UPDATE") pass(0.3) ML.Take({ sold = true }) pass(2) ok(not ML.run and ML.sum.sold.n == 1 and ML.said:find("^Press it again"), "a run has an end", ML.said) ML.MOST = most ML.Take({ sold = true }) pass(2)
  ML.run = { kinds = { sold = true }, bad = {} } ok(not ML.Mine({ kind = "sold", cod = 5, gold = 5, items = 1, key = "x" }) and ML.Mine({ kind = "sold", cod = 0, gold = 5, items = 1, key = "x" }), "it asks for gold: never") ML.run = nil
  W.Look() ok(not find("mail"), "at the box: no card about mail")
  -- more than the game shows
  extra = 20 fireAll("MAIL_INBOX_UPDATE") pass(0.3) ok(row("20 more"), "more than 100: said") extra = 0

  -- A LETTER
  row("Friend Two").act.fn() local r = p.rows(1)
  ok(p.title() == "Friend Two" and r[2].bubble == "them" and r[2].text == "Thanks for the bags!" and r[3].text == "5c and 2 items", "read here", r[3] and r[3].text) ok(p.big() == nil and p.keys()[1].word == "ANSWER", "")
  n = #box local other = add({ kind = "letter", from = "Somebody", subject = "hi", gold = 50 }) fireAll("MAIL_INBOX_UPDATE") pass(0.3) n = n + 1 r[3].act.fn() pass(3) ok(other.gold == 50 and note.gold == 0 and note.items == 0 and #box == n and ML.said == "+5c, 2 items", "its own TAKE: that letter only, the letter stays", ML.said) ok(not p.rows(1)[4] or p.rows(1)[3].text == ML.said, "")
  p.rows(1)[1].act.fn() ok(p.title() == "Mail", "back")
  -- WRITING: the name only, the game's own window sends
  local hooked, shown, text = nil, false, ""
  E.SendMailFrame = { HookScript = function(_, w, fn) ok(w == "OnShow", "") hooked = fn end, IsShown = function() return shown end } E.SendMailNameEditBox = { SetText = function(_, t) text = t end }
  ML.DB().chars["Alt Three"] = { at = E.GetServerTime() - 7200, n = 3, gold = 90000, coming = 0, items = 2, ends = { { E.GetServerTime() + 86400 * 1.5, 1 }, { E.GetServerTime() + 86400 * 2, 1 }, { E.GetServerTime() - 50, 1 }, { E.GetServerTime() + 86400 * 9, 1 } } }
  p.keys()[1].fn() ok(row("Alt Three").sub == "your character" and row("Friend Two").sub == "wrote to you", "who: your own first") row("Alt Three").act.fn()
  ok(text == "" and row("To Alt Three") and hooked, "the name waits") shown = true hooked() ok(text == "Alt Three" and not ML.to and ML.said:find("press Send there"), "Send Mail opened: it is in") text = "" hooked() ok(text == "", "once")

  -- KEPT, AND THE PHONE GOES BACK
  ok(row("Alt Three").sub == "2 are deleted tomorrow" and row("Alt Three").ink == "red" and row("Alt Three").right == "9g", "an alt's mail about to go (one gone already, one far off: not counted)", row("Alt Three").sub)
  D.page = "BiSTools:tool-mail" fireAll("MAIL_CLOSED") pass(3)
  local k = ML.DB().chars["Tester One"] local it = 0 for _, x in ipairs(box) do if not x.cod then it = it + (x.items or 0) end end ok(k and k.items == it and k.n == #box and k.coming == 38100 and not ML.at, "your own box remembered") ok(not D.frame:IsShown() and D.page == "home", "the phone is shut again, as it was")
  ok(p.kicker():find("^LAST LOOK 1 MIN AGO") and p.boxes()[2][2] == "3g 81s" and row("Tester One"), "away: the last look", p.kicker())
  R:SetEnabled("town", true) R:SetEnabled("jobs", true) D.Open("BiSTools:tool-town") show() ok(D.page == "BiSTools:tool-mail", "") fireAll("MAIL_CLOSED") ok(D.frame:IsShown() and D.page == "BiSTools:tool-town", "it was open: back on its page", D.page)
  show() D.Open("BiSTools:tool-jobs") fireAll("MAIL_CLOSED") ok(D.page == "BiSTools:tool-jobs", "you went elsewhere on it: it stays there") R:SetEnabled("town", false)
  D.page = "home" D.Fold() show() fireAll("MAIL_CLOSED") ok(not D.frame:IsShown() and D.Store().folded, "folded: folded again")
  ML.DB().stay = true D.Hide() show() ok(not D.frame:IsShown(), "the switch off: it stays shut") fireAll("MAIL_CLOSED") ML.DB().stay = nil
  combat = true show() ok(not D.frame:IsShown(), "never in a fight") combat = false fireAll("MAIL_CLOSED")
  -- the box shut in the middle
  show() sold("Ore", 100) fireAll("MAIL_INBOX_UPDATE") pass(0.3) ML.Take({ sold = true }) fireAll("MAIL_CLOSED") ok(not ML.run and not ML.at, "shut half way: it stops") pass(3)
  -- NOTES
  clean() W.Look() ok(find("mail").line == "1s in your mailbox" and app.badge() == "!", "gold of theirs left in it", find("mail") and find("mail").line)
  -- gold of the auction house, and nothing else
  do
    local me, new, from, enum = ML.DB().chars["Tester One"], true, "Friend Two", E.Enum
    local kept, w0 = {}, 1000 for k0, v in pairs(me) do kept[k0] = v end
    local has0, from0, g0 = E.HasNewMail, E.GetLatestThreeSenders, E.GetServerTime
    E.HasNewMail = function() return new end E.GetLatestThreeSenders = function() return from end
    local function waits() local a, b = ML.Waits() return a, b end
    ML.DB().chars["Tester One"] = nil ok(waits() == nil, "a friend wrote: a letter is no alert") from = "Auktionshaus" ML.DB().house = nil ok(waits() == nil, "never seen a mail of theirs: nobody knows their name")
    ML.DB().house = "Auktionshaus" ok(waits() == 0, "unread, from the auction house: gold may be there") ML.DB().house = nil E.BUTTON_LAG_AUCTIONHOUSE = "Auktionshaus" from = "Horden-Auktionshaus" ok(waits() == 0, "the client's own word for it does too") E.BUTTON_LAG_AUCTIONHOUSE = nil ML.DB().house = "Auktionshaus" from = "Friend Two"
    clean() ML.DB().chars["Tester One"] = { at = E.GetServerTime(), ah = 0 } from = "Auktionshaus" W.Look() ok(find("mail").title == "Auction gold" and find("mail").line == "From the auction house" and app.badge() == "!", "said", find("mail") and find("mail").line)
    ML.DB().chars["Tester One"] = { at = E.GetServerTime(), ah = 0, floats = true } W.Look() ok(not find("mail"), "an expired one floats there unread: their name says nothing")
    -- the game says one sold: an hour later it is gold
    ML.Sold() ok(waits() == nil, "sold: not there yet") local t0 = E.GetServerTime() E.GetServerTime = function() return t0 + 3599 end ok(waits() == nil, "") E.GetServerTime = function() return t0 + 3601 end ok(waits() == 0, "an hour later") new = false ok(waits() == nil, "but only when mail is there") new = true
    W.Look() ok(find("mail")) D.NotifyDone("mail", "away") W.Look() ok(not find("mail"), "put away: away") E.GetServerTime = function() return t0 + 20 end ML.Sold() E.GetServerTime = function() return t0 + 3700 end W.Look() ok(find("mail"), "one more sold: news") E.GetServerTime = g0
    ML.DB().chars["Tester One"], ML.DB().due = nil, nil ML.Sold() W.Look() from = "Friend Two" E.GetServerTime = function() return t0 + 9000 end W.Look() ok(waits() == 0, "sold before you ever opened the box: not forgotten") E.GetServerTime = g0 from = "Auktionshaus"
    ML.DB().chars["Tester One"], ML.DB().due = { at = 1, ah = 100, coming = 50 }, { ["Tester One"] = { t0 - 1 } } ok(waits() == 0, "one more sold than we counted: how much nobody can say") ML.DB().chars["Tester One"], ML.DB().due = nil, nil
    -- the box itself: gold left in it, one on its way, an old sale forgotten once it was looked at
    local box0 = box box = {} sold("Ore", 700) add({ inv = { "seller_temp_invoice", "Dust", "x", 40000, 40000, 100, 2000, 60, 20, 5 }, subject = "Unterwegs: Dust" }) add({ subject = "Sword: Gebot (zu) niedrig", gold = 50 }) add({ from = "Friend Two", kind = "letter", subject = "x", gold = 9999 })
    ML.DB().chars["Tester One"] = { at = E.GetServerTime() } ML.DB().due = { ["Tester One"] = { 5, t0 + 9000 } } show() fireAll("MAIL_CLOSED") me = ML.DB().chars["Tester One"]
    ok(me.ah == 750 and me.way and me.way > t0 + 3000 and #ML.Due() == 1 and not me.floats and ML.DB().house == "Auktionshaus", "looked at: their gold, not a friend's", me.ah) ok(waits() == 750, "left in it: how much") new = false ok(waits() == 750, "read, not taken: still") W.Look() ok(find("mail").line:find("in your mailbox"), "", find("mail").line)
    new = true E.GetServerTime = function() return me.way + 1 end ok(waits() == 750 + me.coming, "and what was on its way") E.GetServerTime = g0
    box = {} add({ subject = "Auktion abgelaufen: Bar", items = 1 }) show() fireAll("MAIL_CLOSED") ok(ML.DB().chars["Tester One"].floats and ML.DB().chars["Tester One"].ah == 0 and waits() == nil, "only an expired one: nothing")
    -- what the game calls sold; anything else it says is not
    ML.DB().due = nil fireAll("AUCTION_HOUSE_SHOW_FORMATTED_NOTIFICATION", 5, "Bar") ok(#ML.Due() == 0) fireAll("AUCTION_HOUSE_SHOW_FORMATTED_NOTIFICATION", 4, "Bar") ok(#ML.Due() == 1, "sold") E.Enum = { AuctionHouseNotification = { AuctionSold = 7 } } fireAll("AUCTION_HOUSE_SHOW_FORMATTED_NOTIFICATION", 7, "Bar") ok(#ML.Due() == 2, "by the client's own number") E.Enum = enum
    for _ = 1, 20 do ML.Sold() end ok(#ML.Due() == ML.LAST, "nothing piles up")
    -- Mail off, Town on: the box is read, no page of it
    ML.DB().chars["Tester One"] = nil R:SetEnabled("mail", false) R:SetEnabled("town", true) box = {} sold("Ore", 300) D.page = "home" D.Hide() show() ok(ML.at and not D.frame:IsShown(), "Mail off, Town on: it looks, quietly") fireAll("MAIL_CLOSED") ok(waits() == 300 and not ML.at) R:SetEnabled("town", false) R:SetEnabled("mail", true)
    box, E.HasNewMail, E.GetLatestThreeSenders = box0, has0, from0 ML.DB().chars["Tester One"], ML.DB().due = kept, nil clean() W.Look()
  end
  -- you walk away and the game says nothing / says it its other way
  do
    local up, n, w, enum = E.UnitPosition, 100, 100, E.Enum
    E.UnitPosition = function() return n, w end local others, box0 = ML.DB().chars, box others["Tester One"].ah, ML.DB().chars, box = 0, {}, {} W.Look() clean() D.RingClear() E.HasNewMail = function() return false end
    D.page = "home" D.Show() show() pass(0.3) fireAll("MAIL_CLOSED") pass(0.5) ok(not D.ring, "shut by your hand: not a word") show() n = 106 fireAll("MAIL_CLOSED") pass(0.5) ok(D.ring and D.ring.id == "link:mail", "the game shut it as you left: said too") D.RingClear() n = 100
    R:SetEnabled("town", true) R:SetEnabled("jobs", true) show() D.Open("BiSTools:tool-jobs") n = 120 pass(1.5) ok(not ML.at and not D.ring, "you were on another page: no word of it", D.ring and D.ring.id) n = 100 D.page, D.trail = "home", {} D.Hide() show() show() fireAll("MAIL_CLOSED") pass(0.3) ok(not D.frame:IsShown(), "said open twice: still as it was before") D.Show()
    D.Open("BiSTools:tool-town") show() ok(D.page == "BiSTools:tool-mail") n = 108 pass(3) ok(ML.at and D.page == "BiSTools:tool-mail", "a few steps: still at it") sold("Ore", 100) fireAll("MAIL_INBOX_UPDATE") pass(0.3) ML.Take({ sold = true }) n = 113 pass(1.2)
    ok(not ML.at and not ML.run and D.page == "BiSTools:tool-town", "walked away: shut, back on the page before", D.page) ok(D.ring and D.ring.id == "link:mail" and D.ring.title == "Mailbox" and D.ring.need == "Connection lost" and #D.NotifyList() == 0, "and the pill says so, once: nothing waits") D.RingClear() fireAll("MAIL_CLOSED") ok(D.page == "BiSTools:tool-town", "said late: nothing more")
    -- it stood on Mail already
    D.page, D.trail = "home", {} D.Open("BiSTools:tool-town") D.Open("BiSTools:tool-mail") show() ok(D.page == "BiSTools:tool-mail") show() fireAll("MAIL_CLOSED") ok(D.page == "BiSTools:tool-town" and D.frame:IsShown(), "on Mail before: the app before it", D.page) R:SetEnabled("town", false)
    D.page, D.trail = "home", {} D.Open("BiSTools:tool-mail") show() fireAll("MAIL_CLOSED") ok(D.page == "home" and D.frame:IsShown(), "none before it: home")
    E.Enum = { PlayerInteractionType = { MailInfo = 17, Banker = 8 } } show() fireAll("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", 8) ok(ML.at, "another window shut: not ours") fireAll("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", 17) ok(not ML.at, "the game's other word for it")
    show() fireAll("MAIL_CLOSED") pass(3) ok(next(NS.DeckPages.stands) == nil, "shut: nobody looks any more") E.UnitPosition = function() end show() pass(3) ok(ML.at, "no place known: only the game's word") fireAll("MAIL_CLOSED") E.UnitPosition, E.Enum, ML.DB().chars, box = up, enum, others, box0 E.HasNewMail = function() return #box > 0 end clean() W.Look()
  end
  ok(find("lost:Alt Three") and find("lost:Alt Three").line == "2 mails are deleted tomorrow", "an alt's mail about to go", find("lost:Alt Three") and find("lost:Alt Three").line)
  ML.DB().chars["Alt Three"].ends = { { E.GetServerTime() + 3000, 0 } } W.Look() ok(find("lost:Alt Three").line == "1 mail goes back today", "sent back is not deleted", find("lost:Alt Three").line)
  R:SetEnabled("town", true) town = true W.Look() ok(find("town") and not find("mail") and find("lost:Alt Three"), "in a town the town card says it") town = false R:SetEnabled("town", false)
  box = {} ML.DB().chars["Alt Three"].ends = {} W.Look() ok(not find("mail") and not find("lost:Alt Three"), "gone: gone")
  ML.DB().chars["Alt Three"].at = E.GetServerTime() - 86400 * 46 ok(#ML.Chars() == 1, "a box not seen for 46 days is forgotten")
  -- what the game says as something sells: written down
  for i = 1, 20 do fireAll("AUCTION_HOUSE_SHOW_FORMATTED_NOTIFICATION", 1, "Ore", i) end ok(#ML.DB().heard == ML.LAST and ML.DB().heard[ML.LAST][4] == 20, "the last few kept")
  -- ANOTHER ADDON'S BUTTON (API 15)
  local api = BiSToolsAPI local pressed ok(api.MailThing("x", {}) == nil and api.MailThing("x", { name = "My Addon", look = function() return { title = "Send the herbs", number = 4, word = "SEND", press = function() pressed = true end } end }), "a door")
  show() ok(row("Send the herbs").sub == "from My Addon" and row("Send the herbs").act.word == "SEND", "its line, with its name") row("Send the herbs").act.fn() ok(pressed, "") ML.guests[1].look = function() error("broken") end ok(row("Your mailbox is empty"), "it breaks: the page stands") ML.guests = {} fireAll("MAIL_CLOSED")
  ok(api.MailWaiting().mails == 0 and api.MailWaiting().at > 0, "MailWaiting")

  -- LOG OUT AND IN: the no-reagents talent after a death
  clean() local has, uses = true, 1 TN.Free = function() return has end TN.Keeps = function() return uses > 0 and { {} } or {} end NS.DB().eco = nil
  W.Look() ok(not find("talent"), "alive and well: nothing") dead = true fireAll("PLAYER_DEAD") pass(3) ok(not find("talent"), "dead: not now") dead = false fireAll("PLAYER_ALIVE") pass(3)
  ok(find("talent") and find("talent").line == "Your no-reagents talent may be off", "back on your feet: said") has = false W.Look() ok(find("talent").line == "Your no-reagents talent is off", "the game says it is off: no maybe")
  W.Look() W.Look() local read = W.Eco().read ok(#read == 3 and read[1][2] == "dead" and read[1][3] == true and read[3][2] == "alive" and read[3][3] == false, "what the game answered is written down", #read)
  fireAll("PLAYER_ENTERING_WORLD", false, true) pass(3) ok(find("talent"), "a /reload does not mend it") find("talent").yes.fn() W.Look() ok(not find("talent"), "OK: enough said") dead = true fireAll("PLAYER_DEAD") dead = false pass(3) ok(not find("talent"), "not again before a login")
  has = true fireAll("PLAYER_ENTERING_WORLD", true, false) pass(3) ok(not find("talent") and not W.Eco().died, "logged in: mended")
  has = false W.Look() dead = true fireAll("PLAYER_DEAD") dead = false pass(3) ok(not find("talent"), "without the talent: never") has, uses = true, 0 dead = true fireAll("PLAYER_DEAD") dead = false pass(3) ok(not find("talent"), "a class that uses nothing up: never")

  ok(not ML.ev:GetScript("OnUpdate"), "no ticker")
  R:SetEnabled("mail", false) show() ok(not ML.at, "off: it does not look")
  for _, nm in ipairs(names) do E[nm] = keep[nm] end
  D.Bags, D.Moments, TN.Free, TN.Keeps = bags, moments, free0, keeps0
  ML.DB().chars, ML.DB().heard, ML.DB().due, ML.DB().house, ML.said, NS.DB().eco, W.due = {}, nil, nil, nil, nil, nil, nil
  D.page = "home" D.Hide() D.RingClear() D.notes, D.noteWait, D.noteShown, D.noteHeld = {}, {}, {}, {} D.Mine().past, D.Mine().seen = {}, {}
  for t, v in pairs(on) do R:SetEnabled(t, v) end
end
