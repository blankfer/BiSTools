-- dev/apps/live.lua - what goes on, in the phone's pill (24 Dec 2026): the trip, who killed you, the ride at the dock; and the bare
-- commands that open an app. The pill itself is tested in BiSTheme's dev/deck.lua.
return function(H)
  local ok, NS, R, W, fireAll = H.ok, H.NS, H.R, H.W, H.fireAll
  local D, DP, LV, N, RC, RD = BiSTheme.Deck, NS.DeckPages, NS.Live, NS.Nav, NS.Recap, NS.Rides
  local E, on = _G, {}
  local tools = { "deck", "nav", "recap", "rides", "party", "sounds", "codex", "processing", "alts", "map", "summon", "xp", "farm" }
  for _, k in ipairs(tools) do on[k] = R:Enabled(k) R:SetEnabled(k, true) end
  local keep = { t = E.GetTime, d = E.UnitIsDeadOrGhost, map = W.map, combat = W.combat, trip = N.trip, last = RC.last, left = N.Left, turn = N.Turn, title = N.Title, ride = N.Ride, print = NS.Print }
  local t0, dead, said = GetTime() + 500, false, {}
  E.GetTime = function() return t0 end
  E.UnitIsDeadOrGhost = function() return dead end
  NS.Print = function(f, ...) said[#said + 1] = select("#", ...) > 0 and f:format(...) or f end
  W.combat = false
  local slash = SlashCmdList.BISTOOLS
  local function pass(s) for _ = 1, math.ceil(s / 0.1) do t0 = t0 + 0.1 if D.liveBeat and D.liveBeat:IsShown() then D.liveBeat:GetScript("OnUpdate")(D.liveBeat, 0.1) end end end
  local function words() local f = D.liveFrame return D.LiveNow(), f and f.a.said or f and f.a:GetText(), f and (f.b.said or f.b:GetText()) end
  D.Unlock(true) D.notes, D.ring, D.listOpen = {}, nil, nil D.Close()
  for id in pairs(D.lives) do D.lives[id] = nil end

  -- THE TRIP
  local d = 98.4
  N.Left, N.Turn, N.Title, N.Ride = function() return d end, function() return 1 end, function() return "Mailbox" end, function() return 67, true, true end
  N.trip = { thing = {}, at = {}, state = "go", spots = {}, got = 0, empty = 0, title = "Mailbox", kind = "place" } LV.Trip(true) pass(0.3)
  local id, a, b = words() ok(id == "trip" and a == "98 yd" and b == "Mailbox", "a trip, the phone shut: how far, to what", tostring(a) .. " " .. tostring(b))
  D.liveFrame:GetScript("OnClick")(D.liveFrame, "LeftButton") ok(D.Showing("BiSTools:tool-nav") and D.LiveNow() == nil, "a click: the Nav app, and the pill is plain")
  D.page = "home" D.Show() pass(0.3) id, a = words() ok(id == "trip" and a == "98 yd", "another page: on the phone's pill", a)
  D.Close() d = nil pass(0.3) ok(select(2, words()) == "No way known", "no way") d = 50
  N.trip.at.dock = { toName = "Undercity" } N.trip.state = "dock" pass(0.3) id, a, b = words() ok(a == "1:07" and b == "to Undercity", "waiting for the zeppelin: its clock", a)
  N.trip.state = "ride" pass(0.3) ok(select(2, words()) == "On board", "on it") N.trip.at.dock = nil
  N.trip.state = "here" pass(0.3) ok(select(2, words()) == "You are there", "there: said") pass(3) ok(D.LiveNow() == nil and next(D.lives), "for a moment")
  LV.Trip(false) ok(not next(D.lives), "over") N.trip.state = "go" LV.Trip(true) LV.There("Mailbox") ok(select(2, words()) == "You are there", "the mailbox opened: said too") pass(3) ok(not next(D.lives), "and gone")
  R:SetEnabled("deck", false) ok(LV.Trip(true) == false and LV.Death() == false and LV.Ride({ {} }) == false and DP.Command("party") == false, "the phone switched off: none of it") R:SetEnabled("deck", true) D.Close()
  N.trip = keep.trip N.Left, N.Turn, N.Title, N.Ride = keep.left, keep.turn, keep.title, keep.ride
  do                                                       -- (the real trip starts and ends it)
    local got, was = {}, LV.Trip LV.Trip = function(v) got[#got + 1] = v end N.Listen(true) N.Listen(false) LV.Trip = was
    ok(got[1] == true and got[2] == false, "Nav says when")
  end

  -- WHO KILLED YOU
  local rdb = R:DBFor(R:Get("recap"))
  local pop = rdb.popup rdb.popup = true
  local fetch, hits, sum = RC.Fetch, RC.Hits, RC.Summary
  local killer = { title = "Hogger", names = { "Hogger" }, total = 1234, whole = true, hits = 1, crits = 0 }
  RC.Fetch = function() return { {} } end RC.Hits = function() return { { name = "Hogger", amount = 1234, t = 1 } } end
  RC.Summary = function() return { hits = { { name = "Hogger", amount = 1234, t = 1 } }, killer = killer, assists = {}, attackers = { killer }, total = 1234, whole = true } end
  dead = true W.combat = true D.Fight(true) RC.frame:GetScript("OnEvent")(RC.frame, "PLAYER_DEAD") pass(0.3)
  id, a, b = words() ok(id == "death" and a == "Hogger" and b == "killed you", "dead: the pill says who", tostring(a))
  ok(D.liveFrame.o.dead, "it can be pressed, the fight still on")
  table.insert(DP.Deaths, 1, { s = RC.last, at = 1 })
  D.liveFrame:GetScript("OnClick")(D.liveFrame, "LeftButton") ok(D.Showing("BiSTools:tool-recap") and D.Stays("BiSTools:tool-recap"), "a click: that death, and it can be read in the fight")
  ok(not D.defs["BiSTools:tool-recap"].errors, "a hit the game hides the words of is still a line", D.defs["BiSTools:tool-recap"].errors)
  D.Close() pass(0.3) ok(D.LiveNow() == "death", "shut again: still there") N.trip = { thing = {}, body = true, state = "go" } pass(0.3) ok(D.LiveNow() ~= "death", "a trip leads you to your body: that way") N.trip = nil
  RC.frame:GetScript("OnEvent")(RC.frame, "PLAYER_ALIVE") ok(D.lives.death, "released: a ghost still") dead = false ok(not D.Stays("BiSTools:tool-recap"), "alive: the page fades in a fight as others do")
  RC.frame:GetScript("OnEvent")(RC.frame, "PLAYER_UNGHOST") ok(not D.lives.death, "you stand: gone")
  dead = true rdb.popup = false RC.frame:GetScript("OnEvent")(RC.frame, "PLAYER_DEAD") ok(not D.lives.death, "switched off: nothing") rdb.popup = true
  W.combat = false D.Fight(false) R:SetEnabled("deck", false) RC.frame:GetScript("OnEvent")(RC.frame, "PLAYER_DEAD") ok(not D.lives.death and RC.last, "no phone: read all the same (/bist recap say)") R:SetEnabled("deck", true) D.Close()
  RC.last = { killer = { title = "x" }, hits = {}, assists = {} } ok(LV.DeathLook().word == "You died", "nobody the game names: no name made up")
  dead = false table.remove(DP.Deaths, 1) RC.Fetch, RC.Hits, RC.Summary, rdb.popup, RC.last = fetch, hits, sum, pop, keep.last

  -- A GRIEFER IS NEAR
  do
    local d2 = RC.DB() local list, seen = d2.griefers, RC.griefSeen
    d2.griefers, RC.griefSeen = { ["Loot Taker"] = { added = 1, why = "took the belt" } }, {}
    D.page = "home" D.Close()
    ok(RC.GriefAlert(d2, "Loot Taker", "near", "NEARBY") and NS.Live.grief, "the alert speaks, the pill has it") pass(0.3)
    id, a, b = words() ok(id == "grief" and a == "Loot Taker" and b == "nearby", "who, and that they are near", tostring(a) .. " " .. tostring(b))
    ok(D.lives.grief.tip():find("took the belt", 1, true), "your note is under the mouse", D.lives.grief.tip())
    D.liveFrame:GetScript("OnClick")(D.liveFrame, "LeftButton") local pg = H.Page("rivals")
    ok(D.Showing("BiSTools:tool-rivals") and pg.tab == 3 and #pg.page.boxes(3) == 3 and pg.page.rows(3)[1].text:find("Loot Taker", 1, true), "a click: GRIEFERS, that one's page", pg.tab) D.Close() pass(0.3)
    ok(D.LiveNow() == "grief", "shut again: still there") W.runAfters(LV.GRIEF_FOR + 1) pass(3) ok(not LV.grief and not D.lives.grief, "a while later: gone")
    RC.griefSeen = {} RC.GriefAlert(d2, "Loot Taker", "quiet", "WHISPERS YOU") ok(not D.lives.grief, "a whisper of theirs is only a line in the chat")
    D.Live{ id = "grief", look = LV.GriefLook } D.lives.grief.away = true RC.griefSeen = {} RC.GriefAlert(d2, "Loot Taker", "invite", "INVITED YOU") ok(D.lives.grief and not D.lives.grief.away, "put away, then they invite you: it comes again")
    R:SetEnabled("deck", false) ok(LV.Grief("Loot Taker", "NEARBY") == false, "no phone: only the alert") R:SetEnabled("deck", true)
    D.lives.grief, LV.grief, d2.griefers, RC.griefSeen = nil, nil, list, seen D.Close()
  end

  -- THE RIDE AT THE DOCK
  local lib = LibBiSComm
  local db = R:DBFor(R:Get("rides"))
  RD.db, db.all, db.trak, db.card, RD.asked = db, nil, nil, nil, nil
  W.map = 1454 fireAll("ZONE_CHANGED_NEW_AREA")
  local now = lib.RideNow()
  lib.handlers.RIDE.AT("Arn", "org_uc~uc_org", "org_uc", tostring(now - 30), "356", tostring(now), "BiSHealing")
  local function tick() t0 = t0 + 1.01 local fn = RD.watch:GetScript("OnUpdate") if fn then fn(RD.watch, 1.01) end pass(0.3) end
  tick() id, a, b = words() ok(id == "ride" and a == "Undercity" and b:find("^%d:%d%d") and not (RD.frame and RD.frame:IsShown()), "a zeppelin waits: where to, how long, and no card", tostring(a) .. " " .. tostring(b))
  do local n, was = 0, D.Live D.Live = function(...) n = n + 1 return was(...) end tick() tick() tick() D.Live = was ok(n == 0 and D.LiveNow() == "ride", "handed in once, not every second", n) end
  ok(LV.RideTip():find("Undercity", 1, true) and LV.RideTip():find("timed by Arn", 1, true) and #BiSToolsAPI.RideCard() == 1, "who timed it is under the mouse", LV.RideTip())
  D.liveFrame:GetScript("OnClick")(D.liveFrame, "RightButton") tick() tick() ok(D.LiveNow() == nil, "put away: it stays away") D.lives.ride.away = nil tick()
  D.liveFrame:GetScript("OnClick")(D.liveFrame, "LeftButton") ok(D.Showing("BiSTools:rides"), "a click: every ride from here") tick() ok(D.LiveNow() == nil and not LV.ride, "and the pill leaves it to the page") D.Close()
  db.all = true tick() ok(not LV.ride and RD.frame and RD.frame:IsShown() and D.LiveNow() == nil, "all rides: the card, not both") db.all = nil tick() ok(LV.ride and not RD.frame:IsShown(), "and back")
  D.page = "home" D.Show() D.Lock() tick() ok(D.LiveNow() == "ride", "the phone locked on its home page: the pill says it") D.Unlock(true) D.Close()
  W.map = 1429 fireAll("ZONE_CHANGED_NEW_AREA") pass(0.3) ok(not LV.ride and not D.lives.ride, "somewhere else: gone")
  W.map = keep.map

  -- THE BARE COMMANDS
  local win = { party = function() return NS.Party.win end, sounds = function() end, codex = function() return NS.Codex.UI.frame end, processing = function() end, alts = function() end }
  for k, w in pairs(win) do
    if w() then w():Hide() end
    slash(k) ok(D.Showing("BiSTools:tool-" .. k) and not (w() and w():IsShown()), "/bist " .. k .. ": its app, no window") slash(k) ok(not D.Showing("BiSTools:tool-" .. k), "again: away")
  end
  slash("proc") ok(D.Showing("BiSTools:tool-processing"), "a short word is the same app") slash("proc") ok(not D.Showing("BiSTools:tool-processing"), "and away again")
  slash("rides") ok(D.Showing("BiSTools:rides"), "/bist rides") slash("farm") ok(D.Showing("BiSTools:farm"), "/bist farm") slash("rides show") ok(D.Showing("BiSTools:rides"), "/bist rides show")
  D.Lock() slash("rides") ok(D.Showing("BiSTools:rides") and not D.Locked(), "on a locked phone: opened, not folded") D.Close()
  do local X, got = R:Get("xp") local was = X.OnSlash X.OnSlash = function(_, _, rest) got = rest end slash("xp SAY") X.OnSlash = was ok(got == "", "\"say\" is taken off: the tool hears its bare command", got) end
  said = {} slash("xp say") ok(#said == 1 and said[1]:find("^xp:") and not D.Showing("BiSTools:tool-xp"), "/bist xp say: the old answer, in the chat", said[1])
  R:SetEnabled("alts", false) slash("alts") ok(R:Enabled("alts") and D.Showing("BiSTools:tool-alts"), "one that switches itself on still does") D.Close()
  R:SetEnabled("xp", false) said = {} slash("xp") ok(not R:Enabled("xp") and said[1]:find("is off", 1, true) and not D.Showing("BiSTools:tool-xp"), "one that is off says so")
  local mapped, O = 0, R:Get("map") local was = O.OnSlash O.OnSlash = function() mapped = mapped + 1 end slash("map") O.OnSlash = was ok(mapped == 1 and not D.Showing("BiSTools:tool-map"), "the map is still the map")
  slash("sounds murloc") ok(D.Showing("BiSTools:tool-sounds") and H.Page("sounds").page.find(1).get() == "murloc", "/bist sounds <word>: searched in the app") D.Close()
  slash("codex van") ok(D.Showing("BiSTools:tool-codex") and H.Page("codex").page.find(2).get() == "van", "/bist codex <name> too") D.Close()
  local npc = NS.Codex.All()[1] slash("codex " .. npc) ok(D.Showing("BiSTools:tool-codex") and H.Page("codex").page.find(2) == nil and H.Page("codex").page.hero(2), "by its number: its own page") D.Close()
  said = {} slash("codex 99999999") ok(said[1] and said[1]:find("no creature", 1, true) and not D.Showing("BiSTools:tool-codex"), "not in the book: says so")
  slash("party save") ok(not D.Showing("BiSTools:tool-party"), "words after it: as before")

  -- OTHER ADDONS
  local api, clicked = BiSToolsAPI, 0
  ok(api.Live("q", { order = 99, look = function() return { word = "Queue", sub = "3:20" } end, open = function() clicked = clicked + 1 end }) == true, "a door for others") pass(0.3)
  ok(D.LiveNow() == "guest:q" and D.lives["guest:q"].order == 9, "ours come first") D.liveFrame:GetScript("OnClick")(D.liveFrame, "LeftButton") ok(clicked == 1, "their click")
  ok(select(2, api.Live("q", {})) == "words" and select(2, api.Live(nil, { look = print })) == "words" and api.LiveDone("nope") == false and api.LiveDone("q") == true and D.LiveNow() == nil, "not whole: why; over: gone")
  R:SetEnabled("deck", false) ok(select(2, api.Live("q", { look = function() end })) == "not ready", "no phone: says so") R:SetEnabled("deck", true)

  for id2 in pairs(D.lives) do D.lives[id2] = nil end D.LivePaint() D.Close()
  E.GetTime, E.UnitIsDeadOrGhost, W.map, W.combat, N.trip, NS.Print = keep.t, keep.d, keep.map, keep.combat, keep.trip, keep.print
  for _, k in ipairs(tools) do R:SetEnabled(k, on[k]) end
end
