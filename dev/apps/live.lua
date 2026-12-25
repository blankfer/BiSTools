-- dev/apps/live.lua - what goes on, in the phone's pill (24 Dec 2026): the trip, who killed you, the ride at the dock; and the bare
-- commands that open an app. The pill itself is tested in BiSTheme's dev/deck.lua.
return function(H)
  local ok, NS, R, W, fireAll = H.ok, H.NS, H.R, H.W, H.fireAll
  local D, DP, LV, N, RC, RD = BiSTheme.Deck, NS.DeckPages, NS.Live, NS.Nav, NS.Recap, NS.Rides
  local E, on = _G, {}
  local tools = { "deck", "nav", "recap", "rides", "party", "sounds", "codex", "processing", "alts", "map", "xp", "farm" }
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
  do -- a rival's kill is counted by the rivals' own switch, whatever the recap's
    local d2, was, pk = RC.DB(), RC.DB().rivals, killer.player d2.rivals = { Hogger = { kills = 1 } } killer.player = true D.lives.death = nil
    local on2 = R:Enabled("rivals") R:SetEnabled("recap", false) R:SetEnabled("rivals", true) RC.last = nil RC.frame:GetScript("OnEvent")(RC.frame, "PLAYER_DEAD") ok(d2.rivals.Hogger.kills == 2 and not D.lives.death and RC.last == nil, "rivals alone: counted, nothing of the recap's", d2.rivals.Hogger.kills)
    R:SetEnabled("rivals", false) RC.frame:GetScript("OnEvent")(RC.frame, "PLAYER_DEAD") ok(d2.rivals.Hogger.kills == 2, "both off: nothing")
    R:SetEnabled("recap", true) RC.frame:GetScript("OnEvent")(RC.frame, "PLAYER_DEAD") ok(d2.rivals.Hogger.kills == 2 and D.lives.death, "the recap alone: its pill, nobody counted", d2.rivals.Hogger.kills) D.lives.death = nil D.Close()
    R:SetEnabled("rivals", on2) d2.rivals, killer.player = was, pk
  end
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
  local win = { party = function() end, sounds = function() end, codex = function() return NS.Codex.UI.frame end, processing = function() end, alts = function() end }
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

  -- THE FARM (25 Dec 2026): the next one to come back, where its spots are; the click = SPOTS
  do
    local F, S, fdb, now = NS.Farm, NS.Farm.Spots, DP.FarmDB(), W.now
    local was = { spots = fdb.spots, active = fdb.active, last = fdb.last, custom = fdb.custom, px = W.px, py = W.py }
    local function z(id, mark, ago, comes, map) return { id = id, map = map or 1952, x = 0.5, y = 0.5, mark = mark, kills = 2, last = time() - ago, respawn = comes, subs = {} } end
    local function pick(spots) if fdb.active then F.SetActive(fdb, nil) end fdb.spots = { Boar = spots } F.SetActive(fdb, "Boar") pass(0.3) end
    W.map, W.px, W.py = 1952, 0.5, 0.5 pick({ z(1, 1, 19, 60), z(2, 4, 0, 300) })
    id, a, b = words() ok(id == "farm" and a == "0:41" and b == "Boar" and D.liveFrame.o.look().pic:find("Icon_1$"), "farming, the phone shut: the next one, its mark, counting down", tostring(a) .. " " .. tostring(b))
    LV.farmAt = nil fdb.spots.Boar[1].last = time() - 35 ok(LV.FarmLook().ink == "gold" and LV.FarmLook() == LV.FarmLook(), "half a minute left: gold; worked out once a second")
    pick({ z(1, 1, 90, 60), z(2, 4, 260, 300) }) a, b = LV.FarmLook().word, LV.FarmLook().sub ok(a == "1 up" and b == "next 0:40", "one is back: says so, and the next", tostring(a) .. " " .. tostring(b))
    pick({ z(1, 1, 90, 60) }) ok(LV.FarmLook().sub == "Boar", "nothing else to wait for: whose")
    pick({ z(1, 1, 5, nil) }) ok(D.LiveNow() == nil and D.lives.farm, "killed once: nobody knows yet, nothing said") LV.farmAt = nil local fine, says = pcall(LV.FarmLook) ok(fine and says == nil, "and no error behind it", tostring(says))
    pick({ z(1, 1, 19, 60, 1453) }) ok(D.LiveNow() == nil, "its spots are on another map: nothing said") W.map = nil LV.farmAt = nil ok(LV.FarmLook() == nil, "no place told") W.map = 1952
    pick({ z(1, 1, 19, 60) }) D.liveFrame:GetScript("OnClick")(D.liveFrame, "LeftButton") ok(D.Showing("BiSTools:farm") and D.defs["BiSTools:farm"].tab == 2, "a click: the Farm app, its spots") D.Close() pass(0.3)
    D.lives.farm.away = true LV.Farm() ok(D.lives.farm.away, "put away, and you kill another: stays away") LV.Farm(true) ok(D.lives.farm and not D.lives.farm.away, "picked again without a stop: back") pick({ z(1, 1, 19, 60) }) ok(D.LiveNow() == "farm", "picked again: back")
    slash("farm spots") ok(D.Showing("BiSTools:farm") and D.defs["BiSTools:farm"].tab == 2, "/bist farm spots") slash("farm add Murloc") ok(D.Showing("BiSTools:farm") and D.defs["BiSTools:farm"].tab == 1 and fdb.active == "Murloc", "/bist farm add <name>") D.Close()
    R:SetEnabled("farm", false) ok(not D.lives.farm, "the farm switched off: gone") R:SetEnabled("farm", true) ok(D.lives.farm, "on again: back")
    R:SetEnabled("deck", false) pass(0.1) ok(D.LiveNow() == nil and not D.liveBeat:IsShown(), "the phone switched off while you farm: no pill, nothing asked") D.lives.farm = nil R:SetEnabled("deck", true) ok(D.lives.farm, "on again: it is there without another kill") D.Close()
    F.SetActive(fdb, nil) ok(not D.lives.farm, "you stop: gone") R:SetEnabled("deck", false) F.SetActive(fdb, "Boar") ok(LV.Farm(true) == false and not D.lives.farm, "no phone: none of it") F.SetActive(fdb, nil) R:SetEnabled("deck", true)
    fdb.spots, fdb.active, fdb.last, fdb.custom, W.px, W.py = was.spots, was.active, was.last, was.custom, was.px, was.py F.Stop()
  end

  -- YOUR NUMBER AFTER A FIGHT
  do
    local C, cdb = NS.Combo, R:DBFor(R:Get("combo"))
    local was, onC, scope = cdb.fights, R:Enabled("combo"), C.Counts
    R:SetEnabled("combo", true) C.Counts = function(f) return not f.no end
    local t = time()
    local function f(n, ago, gap, no) return { at = t - (ago or 0), dmg = n * 10, dur = 10, active = 10, gap = gap, imbue = "x", combo = "x", totems = {}, mob = "Boar", no = no } end
    local rec = f(412) local five = { f(300, 60), f(300, 70), f(300, 80), f(300, 90), f(400, 100) }
    ok(LV.DpsWords(rec, { f(300, 9), rec }) == "that fight", "two fights: nothing to tell it against")
    ok(LV.DpsWords(rec, { rec, unpack(five) }) == "best this week", "the best of the week")
    five[5] = f(480, 100) ok(LV.DpsWords(rec, { rec, unpack(five) }) == "23% over your usual", "over it", LV.DpsWords(rec, { rec, unpack(five) }))
    ok(LV.DpsWords(f(168), five) == "50% under your usual" and LV.DpsWords(f(336), five) == "as usual", "under it, and the same", LV.DpsWords(f(168), five))
    five[5] = f(480, 8 * 86400) ok(LV.DpsWords(rec, five) == "that fight", "last week's is not this week's") five[5] = f(480, 100, nil, true) ok(LV.DpsWords(rec, five) == "that fight", "one that does not count does not count")
    five[5] = f(400, 100, 3) ok(LV.DpsWords(rec, five):find("your usual", 1, true), "a mob three levels over you: its 400 is more than 412", LV.DpsWords(rec, five))
    five[5] = f(400, 100) five[6] = rec cdb.fights = five
    local cards, show = 0, C.ShowCard C.ShowCard = function() cards = cards + 1 end
    D.Close() ok(LV.Dps(rec)) pass(0.3) id, a, b = words() ok(id == "dps" and a == "412 dps" and b == "best this week", "after a fight, the phone shut: your number", tostring(a) .. " " .. tostring(b))
    D.liveFrame:GetScript("OnClick")(D.liveFrame, "LeftButton") ok(D.Showing("BiSTools:tool-combo") and D.defs["BiSTools:tool-combo"].tab == 1 and not D.defs["BiSTools:tool-combo"].errors, "a click: the whole fight", D.defs["BiSTools:tool-combo"].errors) D.Close()
    LV.Dps(rec) D.lives.dps.away = true LV.Dps(five[1]) ok(D.lives.dps and not D.lives.dps.away, "put away, then another fight: its number shows")
    ok(LV.Dps(rec)) W.now = W.now + 5 W.runAfters(0) LV.Dps(five[1]) W.runAfters(LV.DPS_FOR - 1) ok(D.lives.dps, "another fight meanwhile: the first one's end does not take it") W.runAfters(LV.DPS_FOR + 1) ok(not D.lives.dps, "then the clock is back")
    R:SetEnabled("deck", false) ok(LV.Dps(rec) == false, "no phone: the card as before") R:SetEnabled("deck", true)
    C.ShowCard, C.Counts, cdb.fights = show, scope, was R:SetEnabled("combo", onC)
  end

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
