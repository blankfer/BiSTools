-- dev/apps/walls.lua - the phone's wallpapers (Tools/Walls.lua, 23 Dec 2026): every picture is there, words can be read on every glass, what earns
-- them, the word when you do, and another addon's own.
return function(H)
  local ok, NS, R, fireAll, E = H.ok, H.NS, H.R, H.fireAll, _G
  local WL, D, K = NS.Walls, BiSTheme.Deck, BiSTheme.DeckLook
  local names, keep = { "GetAchievementInfo", "GetStatistic", "C_Timer", "GetTime", "InCombatLockdown", "LibBiSComm", "issecretvalue" }, {}
  for _, n in ipairs(names) do keep[n] = rawget(E, n) end
  local on, notify, lock = R:Enabled("deck"), D.Notify, D.Lock
  R:SetEnabled("deck", true)
  local clock, later, done, wins, notes, combat = 300000, {}, {}, 0, {}, false
  E.GetTime = function() return clock end E.InCombatLockdown = function() return combat end E.issecretvalue = function(v) return v == "SECRET" end
  E.C_Timer = { After = function(s, fn) if s == WL.LOOK then later[#later + 1] = fn end end, NewTicker = keep.C_Timer and keep.C_Timer.NewTicker }
  E.GetAchievementInfo = function(id) if id == 999 then return nil end return id, "name", 10, done[id] or false end
  E.GetStatistic = function(id) return id == NS.PvP.STATS.av[2] and (wins == 0 and "--" or tostring(wins)) or "7" end
  E.LibBiSComm = setmetatable({}, { __index = keep.LibBiSComm })
  D.Notify = function(n) notes[#notes + 1] = n return "card" end
  local function run() clock = clock + 10 local t = later later = {} for _, fn in ipairs(t) do fn() end end
  local function wall(key) for _, w in ipairs(D.walls) do if w.key == key then return w end end end

  -- THE LIST
  local n = 0 for _, w in ipairs(D.walls) do if w.dir == WL.DIR then n = n + 1 end end
  ok(n == 83 and D.walls[1].key == "road" and WL.Start() == true and #D.walls == n, "eighty-three of ours, the road first; started twice: no more", n)
  local function there(file) for _, x in ipairs({ ".blp", ".tga" }) do local fh = io.open("Media/Walls/" .. file .. x, "rb") if fh then local s = fh:seek("end") fh:close() return s > 1000 end end return false end
  -- (the fourteen ranks: both sides are painted, only yours are in the list, in order, with the game's icon and the title)
  local sides = { Horde = {}, Alliance = {} } for _, w in ipairs(NS.WallData) do if w.side then sides[w.side][w.rank] = w ok(there(w.glass) and there(w.layers[1][1]) and there(w.layers[3][1]), w.key .. ": painted") end end
  ok(#sides.Horde == 14 and #sides.Alliance == 14, "fourteen a side")
  local mine, seen, before = sides[UnitFactionGroup and UnitFactionGroup("player") == "Alliance" and "Alliance" or "Horde"], 0, 0
  for i, w in ipairs(D.walls) do local r = tonumber(tostring(w.key):match("^rank(%d+)$")) if r then seen = seen + 1 ok(r == seen and i > before and w.glass == mine[r].glass and w.badge == ("Interface\\PvPRankBadges\\PvPRank%02d"):format(r) and w.name == mine[r].name and WL.RULES[w.key].how == "Honor rank " .. r, w.key .. ": " .. w.name) before = i end end ok(seen == 14, "your side's fourteen", seen)
  -- (the game did not know your side while it loaded: put right when you are in the world, with its own titles)
  do
    local fac, gt, who, words = rawget(E, "UnitFactionGroup"), rawget(E, "GetText"), "Alliance", false
    E.UnitFactionGroup = function() return who, who end E.GetText = function(key) return words and "T" .. key or key end
    local many, ev = #D.walls, WL.ev:GetScript("OnEvent")
    local function all(side, titled) for i = 1, 14 do local w = wall("rank" .. i) if not (w.side == side and w.glass == sides[side][i].glass and w.badge:find(("PvPRank%02d"):format(i), 1, true) and (titled and w.name:find("^TPVP_RANK_") or not titled and w.name == sides[side][i].name)) then return false, i end end return true end
    ev(WL.ev, "PLAYER_ENTERING_WORLD") ok(all("Alliance"), "an Alliance player: the human, all fourteen") ok(#D.walls == many, "none twice", #D.walls)
    local keepw = wall("rank3") ev(WL.ev, "PLAYER_ENTERING_WORLD") ok(wall("rank3") == keepw, "nothing new: nothing handed in")
    words = true ev(WL.ev, "PLAYER_ENTERING_WORLD") ok(all("Alliance", true), "in the game's own words", wall("rank1").name)
    words = false who = "Horde" ev(WL.ev, "PLAYER_ENTERING_WORLD") ok(all("Horde"), "the orc") who = nil ev(WL.ev, "PLAYER_ENTERING_WORLD") ok(all("Horde") and #D.walls == many, "a side it does not say")
    E.UnitFactionGroup, E.GetText = fac, gt WL.Ranks() later, WL.due = {}, nil
  end
  for _, w in ipairs(D.walls) do if w.dir == WL.DIR then
    ok(there(w.glass), w.key .. ": its glass is in the box") for _, l in ipairs(w.layers) do if l ~= "clock" then ok(there(l[1]), w.key .. ": " .. l[1]) for r, f in pairs(l.race or {}) do ok(there(f) and f ~= l[1], w.key .. ": " .. f .. " for " .. r) end end end
  end end
  -- (the warrior is of your own side: an orc for the Horde, a human for the Alliance)
  local front for _, l in ipairs(wall("warrior").layers) do if l ~= "clock" and l.race then front = l end end
  local own = front and front.race or {} ok(own.Human and own.Dwarf == own.Human and own.NightElf == own.Human and own.Gnome == own.Human and not own.Orc and not own.Troll and not own.Tauren and not own.Scourge, "the Alliance sees the human, the Horde the orc")
  -- (every part that grows has its picture, and no picture has a part nobody can earn)
  for _, w in ipairs(NS.WallData) do local r, parts = WL.RULES[w.key], 0 for _, l in ipairs(w.layers) do if l.part then parts = parts + 1 ok(r and r.parts and l.part <= #NS.WallEarn.PARTS[r.parts], w.key .. ": part " .. l.part) end end
    ok(parts == (r and r.parts and #NS.WallEarn.PARTS[r.parts] or 0), w.key .. ": as many as it says", parts) end
  ok(there("corner") and there("mask") and D.wallCorner == WL.DIR .. "corner" and D.wallMask == WL.DIR .. "mask", "the corner and the screen's shape")
  -- (the brightest spot of each glass, under the brightest pane, by the look's own colours)
  local shape for _, t in ipairs(K.THEMES) do if t.key == "wall" then shape = t.shape end end
  for _, w in ipairs(NS.WallData) do
    local h, low, who = K.WallHex(w.c), 99, nil
    for _, ink in ipairs({ "ink", "ink2", "dim", "accent", "good", "green", "gold", "warn", "red", "uncommon", "rare", "epic" }) do for _, pane in ipairs({ 0, shape.pane.sunken[1], shape.pane.card[1] }) do
      local c = K.Contrast(h[ink], K.Mix(w.top, "ffffff", pane)) if c < low then low, who = c, ink end
    end end
    ok(low >= 4.5, w.key .. ": every word is read on its brightest spot", low .. " " .. tostring(who))
    ok(K.Contrast(h.ink, K.Mix(w.top, "ffffff", shape.pane.tabOn[1])) >= 3, w.key .. ": the open tab too")
  end

  -- WHAT EARNS THEM
  WL.due = nil                                              -- (the timers of the tests before never ran)
  local db = WL.DB() db.had, db.ride = nil, nil
  local function got(key) WL.asked, NS.WallEarn.partAt = {}, nil return D.WallGot(wall(key)) end
  for _, k in ipairs({ "road", "fire", "self", "pop" }) do ok(got(k), k .. " is open from the start") end
  for _, k in ipairs({ "ship", "dragon", "orc", "explorer" }) do ok(not got(k) and wall(k).how, k .. " is earned") end
  ok(select(2, got("orc")) == "0 of 100", "never been there: 0") wins = 99 ok(select(2, got("orc")) == "99 of 100" and not got("orc"), "99 is not 100")
  ok(WL.Earned(999) == false, "an achievement the client does not know: no") E.GetAchievementInfo = nil ok(not got("dragon"), "a client without them: no") E.GetAchievementInfo = function(id) return id, "name", 10, done[id] or false end
  done[684] = "SECRET" ok(not got("dragon") and WL.Earned(684) == false, "a hidden answer: no") done[684] = nil
  -- (the first look only learns them)
  done[684] = true fireAll("PLAYER_ENTERING_WORLD") fireAll("ACHIEVEMENT_EARNED") ok(#later == 1, "two events, one look", #later) run()
  ok(db.had.dragon and #notes == 0, "what you have already: not a word", #notes)
  do      -- (the photo tool lends the phone "every one is yours": one look in the middle of it had written all of them down for good, seen 1 Jan 2027)
    local real, n, m = D.WallGot, 0, 0
    for _ in pairs(db.had) do n = n + 1 end
    D.WallGot = function() return true end WL.Look() D.WallGot = real
    for _ in pairs(db.had) do m = m + 1 end
    ok(n == m and not db.had.explorer and #notes == 0, "a picture is taken with all of them: nothing of it is written down", n, m, #notes)
  end
  done[62382] = true fireAll("ACHIEVEMENT_EARNED") run() ok(#notes == 1 and notes[1].line == "Explorer" and notes[1].kind == "wall" and notes[1].yes.word == "PUT IT ON", "earned now: a word", #notes)
  fireAll("PLAYER_ENTERING_WORLD") run() ok(#notes == 1, "once")
  local locked = 0 D.Lock = function() locked = locked + 1 return true end notes[1].yes.fn() ok(D.Store().wall == "explorer" and locked == 1, "PUT IT ON: it is on, and in front of you") ok(notes[1].once and D.WallPicked == D.NotifyDone, "and its note is over then, however it was put on")
  D.Store().wall = nil local sw = D.SetWall D.SetWall = function() return false end ok(notes[1].yes.fn() == false and locked == 1, "could not: the note stays") D.SetWall = sw D.Store().wall = "explorer"
  wins = 100 E.LibBiSComm.riding = { from = {} } fireAll("PLAYER_ENTERING_WORLD") run() ok(db.ride and got("ship") and got("departures") and got("orc") and #notes == 4, "a hundred wins; a loading screen on the zeppelin", #notes)
  E.LibBiSComm.riding = nil fireAll("PLAYER_ENTERING_WORLD") run() ok(got("ship"), "a ride is kept")
  R:SetEnabled("deck", false) later = {} fireAll("PLAYER_ENTERING_WORLD") ok(#later == 0, "no phone: nothing looks") R:SetEnabled("deck", true)
  do local n, look = 0, WL.Look WL.Look = function() n = n + 1 end WL.Soon() R:SetEnabled("deck", false) run() ok(n == 0, "switched off before it looked (or a boss died without it): no card of it") R:SetEnabled("deck", true) WL.Soon() run() ok(n == 1, "with it: one look", n) WL.Look = look end
  ok(not WL.ev:GetScript("OnUpdate"), "no ticker")

  -- DEPARTURES, LAST KILL, WANTED (25 Dec 2026, Tools/WallShow.lua): something live stands on them
  do
    local V, Q, RD, F, RC, C = NS.WallShow, NS.NavFind, NS.Rides, NS.Faces, NS.Recap, wall("lastkill")
    local ks, kfn = { "UnitFactionGroup", "GetServerTime", "UnitGUID", "UnitExists", "CreateFrame", "GetInstanceInfo", "date" }, { me = Q.Me, spot = Q.Spot, far = Q.Far, sure = RD.Confidence, theirs = RD.Theirs, npc = NS.Bosses.NpcOf, look = F.Look }
    local k0 = {} for _, x in ipairs(ks) do k0[x] = rawget(E, x) end
    for _, x in ipairs({ "departures", "lastkill", "wanted" }) do local w = wall(x) ok(w and w.show and w.sign and w.how and there(w.small) and there(w.glass) and there(w.layers[1][1]), x .. ": its painting is there") end
    ok(wall("departures").layers == wall("ship").layers or wall("departures").layers[1][1] == wall("ship").layers[1][1], "departures: the ship") ok(#wall("wanted").layers == 2 and wall("wanted").layers[1][1] == "dead-back", "wanted: the dark wall, nobody before it")
    -- the board
    local L = E.LibBiSComm local dist, clocks, sure, theirs = {}, {}, 80, 0
    E.UnitFactionGroup = function() return "Horde", "Horde" end
    Q.Me = function() return 1, 2, 1 end Q.Spot = function(m, x, y) return { m = m, x = x } end Q.Far = function(a) return dist[a.m] end
    RD.Confidence = function() return sure end RD.Theirs = function() theirs = theirs + 1 return 0 end
    L.RideSched = function(_, s) return clocks[s.id] end
    local stops = {} for _, s in ipairs(L.RIDE_STOPS) do stops[s.id] = s end
    local function board() V.places = nil return V.Board() end
    ok(board() == nil and wall("departures").show() == nil, "no ride on this land: the ship alone")
    local org, uc for _, s in ipairs(L.RIDE_STOPS) do if s.group == "orgtower" then org = org or s end if s.group == "uctower" then uc = uc or s end end
    dist[org.map] = 240.4 local b = board()
    ok(b and b[1].head and b[1][1] == org.name and b[1][2] == "240 yd" and theirs > 0, "the place, and how far; ForeverTransport's clock was asked", b and b[1][2])
    ok(b[2][1] ~= nil and b[2][2] == "not timed yet" and b[2][3] == "dim", "a ride nobody timed says so", b[2][2])
    clocks[org.id] = { docked = true, left = 43 } b = board() local line for _, e in ipairs(b) do if not e.head and e[1] == org.toName then line = e end end
    ok(line[2] == "leaves in " .. L.RideClock(43) and line[3] == "good", "it lies there: when it leaves", line[2])
    clocks[org.id].docked = false sure = 20 b = board() for _, e in ipairs(b) do if not e.head and e[1] == org.toName then line = e end end ok(line[2] == "about " .. L.RideClock(43) and line[3] == "dim", "an old clock: about", line[2]) sure = 80
    b = board() for _, e in ipairs(b) do if not e.head and e[1] == org.toName then line = e end end ok(line[2] == L.RideClock(43) and line[3] == "gold", "a good one: gold", line[2])
    for _, s in ipairs(L.RIDE_STOPS) do if s.map > 0 and not dist[s.map] then dist[s.map] = 5000 end end b = board() ok(#b <= V.LINES and b[1][1] == org.name and not b[#b].head, "everything on one land: the nearest first, never more than fit, no place without its ride", #b)
    for _, e in ipairs(b) do ok(e[1] ~= stops.stormwind and not tostring(e[1]):find("Stormwind"), "never a ship of the other side") end
    local kl = V.LINES for i = 2, 14 do V.LINES = i b = board() ok(#b <= i and not b[#b].head, "a board of " .. i .. " lines: no place without its ride", #b) end
    V.LINES = 99 E.UnitFactionGroup = function() return "Alliance", "Alliance" end b = board() for _, e in ipairs(b) do ok(e[1] ~= stops.sky_mul.name and e[1] ~= org.name, "an Alliance player: no tower of the Horde", e[1]) end E.UnitFactionGroup = function() return "Horde", "Horde" end V.LINES = kl
    dist[org.map] = 12 ok(board()[1][2] == "here", "you stand there") local many = 0 Q.Far = function(a) many = many + 1 return dist[a.m] end board() local m1 = many V.Board() clock = clock + 1 V.Board() ok(m1 > 0 and many == m1, "the places are not measured again every second", many) clock = clock + V.PLACES V.Board() ok(many > m1, "after five they are")
    -- the last kill
    local realKill = WL.LIVE.lastkill
    local rdb, t0 = WL.DB(), 1766620800 E.GetServerTime = function() return t0 end E.date = E.date or os.date
    rdb.kill, rdb.kills, rdb.by = nil, nil, nil ok(not got("lastkill") and wall("lastkill").show(true).name == "Nobody yet" and wall("lastkill").show(true).stand == nil, "nobody yet: it says so")
    E.GetInstanceInfo = function() return "Molten Core", "raid", 9, "", 40, 0, false, 409 end NS.Bosses.NpcOf = function() return 11502, 11121 end
    local ev = V.ev:GetScript("OnEvent") ev(V.ev, "ENCOUNTER_START", 672) ev(V.ev, "ENCOUNTER_END", 672, "Ragnaros", 9, 40, 0) ok(V.Kill() == nil, "a wipe is no kill")
    ev(V.ev, "ENCOUNTER_START", 672) ev(V.ev, "ENCOUNTER_END", 672, "Ragnaros", 9, 40, 1) local k = V.Kill()
    ok(k and k.n == 1 and k.map == 409 and k.name == "Ragnaros" and got("lastkill"), "down: kept") ok(wall("lastkill").layers[1][1] == "rag-back" and wall("lastkill").glass == wall("rag").glass and #wall("lastkill").layers == 2, "he stands where he died, nobody before him", wall("lastkill").layers[1][1])
    local s = wall("lastkill").show(true) ok(s.stand.display == 11121 and s.name == "Ragnaros" and s.line == "down " .. date("%H:%M", t0) .. ", first kill", "his looks from the book, when, how often", s.line)
    ev(V.ev, "ENCOUNTER_END", 672, "Ragnaros", 9, 40, 1) ok(wall("lastkill").show().line:find("second kill$") and wall("lastkill").show().stand == nil, "again; between two looks nothing is looked up") t0 = t0 + 90000 ok(wall("lastkill").show().line:find("^down %d+ %a+, %d"), "yesterday's: with its day", wall("lastkill").show().line)
    -- (26 Dec, Arn: "on an alt it shows a kill by another alt": each character its own; and the old book's kill goes to whoever was in there)
    do
      local kid, kn, kme, who = E.UnitGUID, rawget(E, "NITdatabase"), NS.PvP.Me, "Player-1-ALT" local mine = V.Kill() local home = E.UnitGUID("player")
      E.UnitGUID = function(u) return u == "player" and who or nil end
      ok(V.Kill() == nil and wall("lastkill").show(true).name == "Nobody yet", "your other character: not that kill")
      ev(V.ev, "ENCOUNTER_START", 672) ev(V.ev, "ENCOUNTER_END", 672, "Ragnaros", 9, 40, 1) ok(V.Kill().n == 1 and V.Kill() ~= mine, "its own first kill") who = home ok(V.Kill() == mine and mine.n == 2, "and yours is as it was")
      who = nil ok(V.Kill() == nil and V.End(672, "Ragnaros", 1) == false, "nobody says who you are: nothing is written") who = "Player-1-NEW"
      local old, name = { id = 2, name = "Kelris", at = t0, n = 2, map = 48 }, "Some One" NS.PvP.Me = function() return name end
      local function runs(g) E.NITdatabase = { global = { ["A realm"] = { instances = { { playerName = "Some One", instanceID = 48 }, g } }, version = 3 } } end
      local function g(o) local d = { playerName = "SomeOne", instanceID = 48, enteredTime = t0 - 600, leftTime = t0 + 600 } for k, v in pairs(o or {}) do d[k] = v end return d end
      local function try(o) rdb.kill, rdb.kills, rdb.by[who] = old, { [2] = 2 }, nil runs(g(o)) return V.Adopt() end
      ok(not try{ playerName = "Other" } and rdb.kill == old and V.Kill() == nil, "somebody else was in there: left for them") ok(not try{ instanceID = 47 } and not try{ enteredTime = t0 + 1 } and not try{ leftTime = t0 - 1 }, "another dungeon, before, after")
      ok(try{ leftTime = 0 } and not try{ leftTime = 0, enteredTime = t0 - V.RUN - 1 }, "still inside when it was written; not a run of yesterday")
      ok(try() and V.Kill() == old and rdb.kill == nil and rdb.kills == nil and V.Mine().kills[2] == 2, "it was you: yours, with its count") ok(V.Adopt() == false, "once")
      ev(V.ev, "ENCOUNTER_END", 2, "Kelris", 1, 5, 1) local newer = V.Kill() ok(newer.n == 3, "and it goes on counting") rdb.kill = old runs(g()) ok(V.Adopt() and V.Kill() == newer, "a newer one of yours stays")
      rdb.by[who] = nil rdb.kill = old runs(g()) local asked, real = 0, WL.LastKill WL.LastKill = function() asked = asked + 1 end ev(V.ev, "PLAYER_ENTERING_WORLD") ok(V.Kill() == old and asked == 1, "looked for as you come into the world") WL.LastKill = real
      rdb.kill = old E.NITdatabase = nil ok(V.Adopt() == false and rdb.kill == old, "without Nova: it waits") rdb.kill = nil rdb.by[who], rdb.by["Player-1-ALT"] = nil, nil
      E.UnitGUID, E.NITdatabase, NS.PvP.Me = kid, kn, kme
    end
    -- (a /reload: the list was made before the save was there)
    WL.LIVE.lastkill = (function(real) return function(by) local s = V.Scene V.Scene = function() return "warlock" end real(by) V.Scene = s end end)(WL.LIVE.lastkill) WL.room = nil WL.LastKill() ok(wall("lastkill").layers[1][1] == "warlock-back", "(made without knowing)") WL.LIVE.lastkill = realKill
    WL.ev:GetScript("OnEvent")(WL.ev, "PLAYER_ENTERING_WORLD") ok(wall("lastkill").layers[1][1] == "rag-back", "in the world: he stands where he died again", wall("lastkill").layers[1][1]) local same = wall("lastkill") WL.ev:GetScript("OnEvent")(WL.ev, "PLAYER_ENTERING_WORLD") ok(wall("lastkill") == same, "nothing new: nothing handed in") later, WL.due = {}, nil
    ev(V.ev, "ENCOUNTER_END", 1, "SECRET", 9, 40, 1) ok(V.Kill().name == "Ragnaros", "a hidden name: nothing is written")
    E.GetInstanceInfo = function() return "x", "party", 1, "", 5, 0, false, 289 end ev(V.ev, "ENCOUNTER_END", 5, "Darkmaster", 1, 5, 1) ok(wall("lastkill").layers[1][1] == "warlock-back", "the next one takes his place, in his own room")
    for map, scene in pairs(V.SCENES) do ok(NS.BossData[map] and wall(scene) and there(scene .. "-back"), "a scene for " .. map .. ": " .. scene) end
    -- (what he looks like from the boss himself, two seconds in)
    local eye = { shown = false } for _, f in ipairs({ "SetSize", "SetPoint", "SetAlpha", "EnableMouse" }) do eye[f] = function() end end eye.Show = function(m) m.shown = true end eye.Hide = function(m) m.shown = false end eye.SetUnit = function(m, u) m.d = u == "boss1" and 777 or nil end eye.SetCreature = function(m, n) m.d = n end eye.GetDisplayInfo = function(m) return m.d end
    V.eye = eye E.UnitExists = function(u) return u == "boss1" end ev(V.ev, "ENCOUNTER_START", 5) V.Peek() ev(V.ev, "ENCOUNTER_END", 5, "Darkmaster", 1, 5, 1) ok(V.Kill().display == 777 and not eye.shown, "seen in the fight: that is how he looks", V.Kill().display)
    do      -- (29 Dec 2026: Forever's raids have no "boss1", and a fight's name is not the creature's)
      local kc, seen, class = rawget(E, "UnitClassification"), {}, {}
      E.UnitExists = function(u) return seen[u] == true end E.UnitClassification = function(u) return class[u] end
      seen.target, class.target = true, "elite" ok(V.BossUnit() == nil, "an add is no boss")
      seen.nameplate7, class.nameplate7 = true, "worldboss" ok(V.BossUnit() == "nameplate7", "a name plate the client calls a boss")
      class.target = "worldboss" ok(V.BossUnit() == "target", "your own target first")
      local on = nil eye.SetUnit = function(_, u) on = u end ev(V.ev, "ENCOUNTER_START", 5) V.Peek() ok(on == "target" and V.fight.display == 777, "and his looks from there", on)
      class.target = "SECRET" class.nameplate7 = "SECRET" ok(V.BossUnit() == nil, "hidden: nobody")
      local book = NS.Bosses.NpcOf NS.Bosses.NpcOf = function() return nil end
      ok(V.Display({ id = 3346, name = "Kathris the Haunted" }) == 136184 and V.Display({ id = 99999, name = "Nobody" }) == nil, "tonight's kill, saved without his looks, gets them")
      NS.Bosses.NpcOf, E.UnitClassification = book, kc E.UnitExists = function(u) return u == "boss1" end
    end
    eye.GetDisplayInfo = nil NS.Bosses.NpcOf = function() error("no book") end ev(V.ev, "ENCOUNTER_START", 5) V.Peek() ev(V.ev, "ENCOUNTER_END", 5, "Darkmaster", 1, 5, 1) s = wall("lastkill").show(true) ok(s.stand == nil and s.name == "Darkmaster", "nobody knows: the room and his name") V.eye = nil
    -- wanted
    local rv, on2 = RC.DB().rivals, R:Enabled("rivals") R:SetEnabled("rivals", true) RC.DB().rivals = {} F.Look = function(g) return g == "Player-1-A" and "Orc2" or nil end
    ok(not got("wanted") and wall("wanted").show().poster.name == "Nobody", "nobody ever killed you")
    RC.DB().rivals = { Aone = { class = "ROGUE", guid = "Player-1-A", kills = 7 }, Btwo = { class = "MAGE", guid = "Player-1-B", kills = 2 }, Cthree = { kills = 0 } }
    local p = wall("wanted").show().poster ok(got("wanted") and p.name == "Aone" and p.line == "killed you 7 times" and p.display == F.Display("Orc2") and p.display and not p.stamp, "the worst of them, how he looks", p.line)
    E.UnitGUID = function(u) return u == "player" and "Player-1-ME" or u == "nameplate3" and "Player-1-B" or nil end
    ok(V.Died("Player-1-X", "Player-1-A") == false and V.Died("Player-1-ME", "SECRET") == false and V.Died("SECRET") == false, "somebody else's kill, a hidden one: nothing")
    ev(V.ev, "PARTY_KILL", "Player-1-ME", "Player-1-A") p = wall("wanted").show().poster ok(p.name == "Aone" and p.stamp == "GOT THEM" and p.line:find("^settled %d"), "you got him: stamped", p.line)
    t0 = t0 + V.GOT + 1 p = wall("wanted").show().poster ok(p.name == "Btwo" and p.line == "killed you twice" and p.icon:find("mage") and not p.display, "an hour later: the next name; nobody knows his looks: the class", p.name)
    ev(V.ev, "PARTY_KILL", "nameplate3") ok(RC.DB().rivals.Btwo.paid == 2, "the other way the game says it") RC.DB().rivals.Btwo.kills = 3 p = wall("wanted").show().poster ok(p.name == "Btwo" and p.line == "killed you once" and not p.stamp, "he does it again: up he goes, for that one", p.line)
    local page = H.Page("rivals").page local gotkey for _, r in ipairs(page.rows(1)) do if r.text == "Btwo" then r.act.fn() end end for _, x in ipairs(page.keys(1)) do if x.word == "GOT THEM" then gotkey = x end end ok(gotkey ~= nil, "the sure road: a key on their page") if gotkey then gotkey.fn() ok(V.Owed(RC.DB().rivals.Btwo) == 0 and wall("wanted").show().poster.stamp, "pressed: stamped") end
    R:SetEnabled("rivals", false) RC.DB().rivals.Btwo.kills = 4 ev(V.ev, "PARTY_KILL", "nameplate3") ok(V.Owed(RC.DB().rivals.Btwo) == 1, "the tool is off: nothing is heard")
    R:SetEnabled("rivals", on2) RC.DB().rivals = rv for _, x in ipairs(ks) do E[x] = k0[x] end Q.Me, Q.Spot, Q.Far, RD.Confidence, RD.Theirs, NS.Bosses.NpcOf, F.Look = kfn.me, kfn.spot, kfn.far, kfn.sure, kfn.theirs, kfn.npc, kfn.look
    L.RideSched, rdb.kill, rdb.by, V.places = nil, nil, nil, nil later, WL.due = {}, nil
  end

  -- THE HOARD (25 Dec 2026): Processing says what lies in it
  do
    local P = NS.Proc local w, kt = wall("hoard"), P.db.totals
    P.db.totals = { [10940] = 99 } ok(not got("hoard") and select(2, got("hoard")) == "99 of 100" and w.how, "ninety-nine: not yet")
    P.db.totals = { [10940] = 101 } ok(got("hoard"), "a hundred: yours") local q = w.heap(true) ok(q.count == 101 and #q.pics == P.Tokens(101) and w.layers[1][1] == "dust-back" and there(w.small), "its heap", q.count) P.db.totals, db.had.hoard = kt, nil
    P.sunk = nil WL.asked = {}
  end
  -- BY WORDS
  local said, print0 = {}, NS.Print NS.Print = function(f, ...) said[#said + 1] = f:format(...) end
  SlashCmdList.BISTOOLS("deck wall campf") ok(D.Store().wall == "fire" and said[#said] == "wallpaper: Campfire", "by a piece of its name", said[#said])
  done[684] = nil ok(got("dragon"), "earned once: yours for good, on every character") db.had.dragon = nil WL.asked = {} SlashCmdList.BISTOOLS("deck wall dragon") ok(D.Store().wall == "fire" and said[#said]:find("Conqueror of the Lair", 1, true), "not yours: how to earn it", said[#said])
  SlashCmdList.BISTOOLS("deck wall") ok(said[#said]:find("Pop art", 1, true) and said[#said]:find("Explorer", 1, true), "without a name: the list")
  locked = 0 SlashCmdList.BISTOOLS("deck lock") ok(locked == 1, "lock") NS.Print = print0

  -- ANOTHER ADDON'S OWN
  local api = BiSToolsAPI
  local function def(o) local d = { name = "My castle", from = "My Addon", c = { "1d1440", "50367a", "ffb25c" }, dir = "Interface\\AddOns\\MyAddon\\", layers = { { "back", a = 0.7, d = 4 }, "clock" }, glass = "soft" } for k, v in pairs(o or {}) do d[k] = v end return d end
  local mine = function() return { pics = {} } end ok(api.Wallpaper("castle", def{ heap = mine }) and wall("guest:My Addon:castle").heap == mine, "a heap of its own") ok(api.version >= 17 and api.Wallpaper("castle", def{ badge = "Interface\\crest" }) == true and wall("guest:My Addon:castle").badge == "Interface\\crest", "a door, with its own sign") ok(api.Wallpaper("castle", def()) == true, "handed in again")
  local w = wall("guest:My Addon:castle") ok(w and w.from == "My Addon" and w.dir == "Interface\\AddOns\\MyAddon\\", "in the list, under its own name")
  D.visit = true local row for _, r in ipairs(D.WallRows()) do if r.text == "My castle" then row = r end end ok(row and row.sub == "from My Addon", "and always says whose it is", row and row.sub) D.visit = nil
  local d2 = def() d2.from = nil ok(select(2, api.Wallpaper("x", d2)) == "words" and select(2, api.Wallpaper("x", def{ c = { "red" } })) == "colours" and select(2, api.Wallpaper("x", def{ layers = { {} } })) == "layers", "one that is not whole: why")
  ok(D.SetWall("guest:My Addon:castle"), "worn") ok(api.Wallpaper("castle", def{ got = function() error("theirs") end }) and D.SetWall("guest:My Addon:castle") == false, "an error in theirs: not earned, and nothing breaks")
  for i = 1, 5 do ok(api.Wallpaper("k" .. i, def{ name = "K" .. i }), "one more") end ok(select(2, api.Wallpaper("k6", def())) == "too many" and api.Wallpaper("k5", def()), "six an addon; the same one again is fine")
  ok(api.PhoneLocked() == false, "PhoneLocked")
  for i = #D.walls, 1, -1 do if D.walls[i].from then table.remove(D.walls, i) end end WL.guests = {}

  -- THE MAILBOX WHILE IT IS LOCKED: its app, and locked again after
  D.Lock, D.Notify = lock, notify
  local DP = NS.DeckPages
  if R:Get("bank") then
    local was = R:Enabled("bank") R:SetEnabled("bank", true) DP.Tools() D.fight = nil D.page, D.trail = "home", {} D.Show() ok(D.Lock() and api.PhoneLocked(), "locked")
    ok(DP.Visit("bank") and not D.Locked() and D.page == "BiSTools:tool-bank", "a box opens: the phone opens on it", D.page) DP.VisitEnd("bank") ok(D.Locked() and D.page == "home" and D.lockRun ~= nil, "it shuts: locked, as it was", D.page)
    D.Close() ok(DP.Visit("bank") and not D.Locked(), "shut and locked: the same") DP.VisitEnd("bank") ok(D.locked and not D.frame:IsShown(), "and shut again") D.Unlock(true) R:SetEnabled("bank", was)
  end
  D.Store().wall = nil D.WallWear() D.page = "home" D.Hide()
  R:SetEnabled("deck", on)
  for _, k in ipairs(names) do E[k] = keep[k] end
end
