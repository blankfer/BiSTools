-- dev/apps/notices.lua - what the phone tells you by itself (Tools/Notices.lua, 23 Dec 2026): worn gear, full bags, consumes in town, unread
-- whispers, a job in its own app, another addon's note that has to be allowed, and nothing in a fight.
return function(H)
  local ok, NS, R, fireAll, E = H.ok, H.NS, H.R, H.fireAll, _G
  local W, M, J, N, Q, C, D = NS.Notices, NS.Messages, NS.Jobs, NS.Nav, NS.NavFind, NS.Consumes, BiSTheme.Deck
  local names = { "GetTime", "GetServerTime", "InCombatLockdown", "C_Timer", "PlaySound", "IsInRaid", "UnitLevel", "UnitIsAFK", "GetCurrentKeyBoardFocus", "issecretvalue", "IsInInstance" }
  local keep, on, D0 = {}, {}, {}
  for _, n in ipairs(names) do keep[n] = rawget(E, n) end
  for _, t in ipairs({ "deck", "messages", "nav", "consumes", "jobs" }) do on[t] = R:Enabled(t) R:SetEnabled(t, true) end
  for _, k in ipairs({ "Gear", "Bags", "Moments" }) do D0[k] = D[k] end
  local clock, combat, raid, later, town, worst, free = 50000, false, false, {}, false, 100, 30
  E.GetTime = function() return clock end E.GetServerTime = function() return 3000000 + math.floor(clock) end
  E.InCombatLockdown = function() return combat end E.PlaySound = function() return true end E.issecretvalue = function() return false end
  E.IsInRaid = function() return raid end E.UnitLevel = function() return 60 end E.UnitIsAFK = function() return false end E.GetCurrentKeyBoardFocus = function() end
  E.IsInInstance = function() return false, "none" end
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
  BiSTheme.DECK_LOGIN = true W.due = nil                    -- (the timers of the tests before never ran)
  D.page = "home" D.Hide() clean() pass(10) clean()

  -- KINDS
  for _, k in ipairs({ "repair", "bags", "consumes", "messages" }) do ok(D.NotifyLevel(k) == "card", "a card to start with: " .. k, D.NotifyLevel(k)) end ok(D.NotifyLevel("jobs") == "ring", "a job rings")
  ok(not W.ev:GetScript("OnUpdate"), "no ticker")

  -- GEAR
  local kT, kG, went = Q.Things, N.Go, nil
  local wasLib, wasReady, wasBook = Q.Lib, Q.Ready, Q.book Q.Lib, Q.Ready, Q.book = function() return {} end, function() return true end, { nm = {}, kd = {}, id = {}, svc = {}, box = {}, done = true }
  Q.Things = function(w) return w == "repair" and { { title = "Smith" } } or {} end N.Go = function(t) went = t return true end
  worst = 45 fireAll("UPDATE_INVENTORY_DURABILITY") pass(3) ok(not find("repair"), "half worn: nothing")
  worst = 30 for _ = 1, 20 do fireAll("UPDATE_INVENTORY_DURABILITY") end local waiting = 0 for _ in pairs(later) do waiting = waiting + 1 end ok(waiting <= 2, "twenty events, one look", waiting)
  pass(3) ok(find("repair") and find("repair").number == "30%" and up() and up().title == "Repair" and up().small and up().row[1].word == "GO", "worn: a small card, GO", up() and up().title)
  pass(1) D.RingRow(1) ok(went and went.title == "Smith" and D.page == "BiSTools:tool-nav", "GO: Nav is on its way to the nearest one") D.Hide()
  ok(find("repair"), "it stays in the list until it is so no more") worst = 51 fireAll("UPDATE_INVENTORY_DURABILITY") pass(3) ok(not find("repair") and #D.Mine().past == 0, "repaired: gone")
  R:SetEnabled("nav", false) ok(W.Way("GO", "repair") == nil, "no Nav: no such button") R:SetEnabled("nav", true)
  Q.Lib = function() end ok(W.Way("GO", "repair") == nil, "no Questie: nobody knows a smith, no button that finds nothing") Q.Lib = function() return {} end
  clean()

  -- BAGS, AND SEVERAL AT ONCE = ONE CARD
  town = true free, worst = 3, 0 fireAll("BAG_UPDATE_DELAYED") pass(4) ok(find("bags") and find("repair").title == "Something is broken" and not up(), "town: a breath first")
  pass(5) ok(up() and up().title == "2 things to do here" and up().row[1].word == "SEE THEM", "then one card for both", up() and up().title)
  pass(1) D.RingRow(1) ok(D.listOpen and not D.ring, "SEE THEM: the list") D.List(false) pass(1) D.Hide()
  free = 5 fireAll("BAG_UPDATE_DELAYED") pass(3) ok(find("bags"), "a little room: still so") free = 7 fireAll("BAG_UPDATE_DELAYED") pass(3) ok(not find("bags"), "room again: gone") worst = 100 clean()

  -- CONSUMES
  local kL, kY = C.Look, C.Tally
  C.Look = function(db) ok(type(db) == "table", "with the tool's own save") return {} end C.Tally = function() return 2, 0, 7, 3 end
  fireAll("GROUP_ROSTER_UPDATE") pass(3) ok(not find("consumes"), "no raid: nothing") raid = true fireAll("GROUP_ROSTER_UPDATE") pass(3)
  ok(find("consumes") and find("consumes").number == "4" and find("consumes").yes.word == "BANK", "in town with a raid: four kinds I have none of", find("consumes") and find("consumes").number)
  town = false fireAll("PLAYER_UPDATE_RESTING") pass(3) ok(find("consumes"), "out of town it stays in the list") pass(10) ok(not up(), "and no card out there")
  raid = false fireAll("GROUP_ROSTER_UPDATE") pass(3) ok(not find("consumes"), "the raid is over: gone") C.Look, C.Tally = kL, kY clean()

  -- WHISPERS
  local db = M.DB() db.people, db.quiet, M.open, M.missed = {}, nil, nil, 0
  local function hears(text, who) fireAll("CHAT_MSG_WHISPER", text, who, nil, nil, nil, nil, nil, nil, nil, nil, 1, nil) end
  hears("you there?", "Bob Marley") local x = find("msg:bob marley")
  ok(up() and up().need == "you there?" and x and x.title == "Bob Marley" and x.line == "1 message", "somebody writes: the card with the words, a line in the list without them", x and x.line)
  hears("hello??", "Bob Marley") ok(find("msg:bob marley").line == "2 messages" and #D.NotifyList() == 1, "one line a person")
  pass(40) ok(not up() and find("msg:bob marley"), "nobody answered: it waits in the list") find("msg:bob marley").yes.fn() ok(M.open == "bob marley" and not find("msg:bob marley") and #D.Mine().past == 0, "READ: open, and off the list")
  do      -- cleared: not again at the next login, till they write again (Arn, 26 Dec: "this always comes up when i link i think i cleared it before")
    local p = M.Person("bob marley")
    M.Open(nil) M.Told(p) hears("one", "Bob Marley") hears("two", "Bob Marley")
    W.PutAway("done", "msg:bob marley", "drop") W.PutAway("note", { id = "msg:bob marley" }) ok(not p.shut, "read, or only a new one: not put away")
    D.NotifyDone("msg:bob marley", "away") W.PutAway("done", "msg:bob marley", "away") ok(p.new == 2 and p.shut == 2, "cleared: still unread in Messages")
    W.Unread() ok(not find("msg:bob marley"), "the next login does not bring it back")
    hears("you there?", "Bob Marley") ok(find("msg:bob marley").line == "3 messages", "they write again: there it is")
    D.NotifyDone("msg:bob marley", "drop") W.Unread() ok(find("msg:bob marley"), "one you did not clear does come at a login")
    M.Told(p) ok(p.new == 0 and not p.shut, "opened: forgotten") hears("again", "Bob Marley") ok(p.new == 1 and find("msg:bob marley").line == "1 message", "and it counts anew") M.Told(p)
    pass(40) D.RingClear() clean()
  end
  do      -- answered in the game's chat: read (2 Jan 2027, Arn: "some messages come up as unread by themselves even though i responded in chat")
    local p = M.Person("bob marley")
    local function mine(text, who) fireAll("CHAT_MSG_WHISPER_INFORM", text, who, nil, nil, nil, nil, nil, nil, nil, nil, 1, nil) end
    M.Open(nil) D.page = "home" D.Hide() M.Told(p) hears("one", "Bob Marley") hears("two", "Bob Marley") hears("hi", "Ziggy Stardust") ok(p.new == 2 and find("msg:bob marley") and up(), "two of theirs wait, with the card")
    mine("<Deadly Boss Mods> Bob is busy fighting", "Bob Marley") ok(p.new == 2, "an addon answered for you: you did not read it")
    mine("on my way", "Bob Marley") ok(p.new == 0 and not find("msg:bob marley") and M.Unread() == 1 and find("msg:ziggy stardust"), "you answered in the chat: read, off the list; the other one still waits", p.new)
    pass(1) ok(not (up() and up().title == "Bob Marley"), "and their card is gone")
    W.Unread() ok(not find("msg:bob marley"), "the next login does not bring it back") hears("thanks", "Bob Marley") ok(p.new == 1, "they write again: one new")
    p.new = 3 p.lines[#p.lines + 1] = { t = p.at, x = "np", me = true } local z = M.Person("ziggy stardust") z.new = 5 M.Trim(true) ok(p.new == 0 and z.new == 1, "left over from before this was fixed: put right at login", p.new .. " " .. z.new)
    p.lines, p.new = { { t = p.at, x = "one" }, { t = p.at, x = "two" }, { t = p.at, x = "<Deadly Boss Mods> Bob is busy fighting", me = true } }, 2 M.Trim(true) ok(p.new == 2, "an addon answered last: both still unread after a login", p.new)
    p.lines[2].me = true M.Trim(true) ok(p.new == 0, "you answered before it did: read", p.new)
    pass(40) D.RingClear() clean() M.Told(p) M.Forget("ziggy stardust")
  end
  M.Open(nil) D.page = "BiSTools:tool-messages" D.Show() hears("hey", "Bob Marley") ok(not up() and M.Person("bob marley").new == 1, "the list of people is in front of you: it shows there, no card") pass(2) ok(not up(), "nor later")
  D.page = "home" D.Hide() M.Told(M.Person("bob marley")) clean()
  combat = true D.fight = true hears("in a fight", "Bob Marley") ok(not up() and find("msg:bob marley"), "in a fight: only the list") combat = false D.fight = false fireAll("PLAYER_REGEN_ENABLED") pass(6)
  ok(up() and up().title == "Bob Marley" and up().row[1].word == "READ", "after it: a card") D.RingClear() clean() M.Told(M.Person("bob marley"))
  W.Hidden(2) M.missed = 2 ok(find("msg:?") and find("msg:?").title == "2 wrote", "the game hid them: that somebody wrote") M.Open(nil) ok(not find("msg:?"), "seen") M.missed = 0 clean()

  -- A JOB: in its own app it stands in the app
  J.DB().log, J.DB().off = {}, {} J.open = {}
  local p = H.Page("jobs").page
  local function job(who) return J.Offer("craft", { who = who, title = "Needs a crafter", prof = "Enchanting", roles = {} }) end
  local kF = J.sources.craft.fit J.sources.craft.fit = nil
  job("Totemguy Storm") pass(1) ok(up() and D.ringFrame.w > 200 and not D.RingIn("jobs") and p.big() == nil, "anywhere else: out of the pill")
  D.page = "BiSTools:tool-jobs" D.Show() pass(0.5) ok(D.RingIn("jobs") and D.ringFrame.body.shown == false and p.big().word == "ACCEPT" and p.kicker():find("0:", 1, true), "you open Jobs while it rings: it moves into the app", p.kicker())
  local rows = p.rows(1) ok(rows[1].head and rows[1].text == D.ring.title and rows[3].act.word == "IGNORE", "at the top of the page", rows[1].text)
  D.page = "home" pass(0.5) ok(not D.RingIn("jobs") and D.ringFrame.body.shown and up(), "you leave it: back out of the pill") D.page = "BiSTools:tool-jobs" pass(0.5)
  rows[3].act.fn() ok(not D.ring and not D.ringFrame:IsShown() and J.DB().log[1].state == "no", "IGNORE there", J.DB().log[1].state)
  job("Second Person") ok(D.RingIn("jobs") and not D.ringFrame.body.shown, "one that comes in with the app open: in the app from the start") pass(1)
  local kS, told = E.C_ChatInfo, nil E.C_ChatInfo = setmetatable({ SendChatMessage = function(_, _, _, to) told = to end, InChatMessagingLockdown = function() return false end }, { __index = kS })
  p.big().fn() ok(told == "Second Person" and J.DB().log[1].state == "yes" and p.rows(1)[2].text == D.ringSaid and p.big() == nil and p.kicker() == "DONE", "ACCEPT there: told", told) E.C_ChatInfo = kS
  pass(3) ok(not D.ring and p.rows(1)[1].text == "The bell", "and away") D.page = "home" D.Hide()
  job("Third Person") pass(60) ok(not D.ring and D.Mine().past[1] and D.Mine().past[1].line == "Third Person, no answer", "nobody answered: a line in EARLIER", D.Mine().past[1] and D.Mine().past[1].line)
  D.SetNotifyLevel("jobs", "list") job("Fourth Person") ok(not D.ring and D.Mine().past[1].line == "Fourth Person, no answer", "set to the list: no ring, but it is there") J.sources.craft.fit = kF clean()

  -- ANOTHER ADDON
  local A = BiSToolsAPI
  ok(A.version >= 13 and select(2, A.NoticeKind({ key = "x" })) == "key and name" and select(2, A.Notice("nobody", { title = "x" })) == "no such kind", "a kind first")
  ok(A.NoticeKind{ key = "sold", name = "My Auctions" } == true and A.Notice("sold", { title = "One sold" }) == "asked" and select(2, A.Notice("sold", {})) == "title", "its first note asks") A.Notice("sold", { title = "Two sold" })
  ok(#D.NotifyList() == 1 and find("allow:x:sold"), "once") pass(3) ok(up() and up().title == "My Auctions" and up().row[1].word == "ALLOW" and up().row[2].word == "NO", "ALLOW or NO") pass(1) D.RingRow(1)
  ok(find("x:sold:one") and find("x:sold:one").title == "Two sold" and not find("allow:x:sold"), "allowed: its newest one is in") pass(20) ok(not up() and A.Notice("sold", { id = 2, title = "Three" }) == "list", "never a card")
  ok(A.NoticeDone("sold", 2) and not find("x:sold:2"), "and gone when it says so")
  A.NoticeKind{ key = "spam", name = "Spam" } A.Notice("spam", { title = "Buy" }) find("allow:x:spam").no.fn() ok(#D.NotifyList() == 1 and select(2, A.Notice("spam", { title = "Buy!" })) == "off", "NO: never again")

  local seg for _, r in ipairs(D.NotifyRows()) do if r.text == "My Auctions" then seg = r.seg end end ok(seg and table.concat(seg.values, " ") == "List Off" and seg.at == 1, "in Settings: list or off")
  D.kinds["x:sold"], D.kinds["x:spam"], W.guests = nil, nil, {}

  clean() Q.Lib, Q.Ready, Q.book = wasLib, wasReady, wasBook Q.Things, N.Go = kT, kG N.Words("") N.trip = nil
  for k, v in pairs(D0) do D[k] = v end
  for _, t in ipairs({ "deck", "messages", "nav", "consumes", "jobs" }) do R:SetEnabled(t, on[t]) end
  db.people = {} D.page = "home" D.Hide()
  for _, n in ipairs(names) do E[n] = keep[n] end
end
