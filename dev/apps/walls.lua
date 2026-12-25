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
  ok(n == 80 and D.walls[1].key == "road" and WL.Start() == true and #D.walls == n, "eighty of ours, the road first; started twice: no more", n)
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
  done[62382] = true fireAll("ACHIEVEMENT_EARNED") run() ok(#notes == 1 and notes[1].line == "Explorer" and notes[1].kind == "wall" and notes[1].yes.word == "PUT IT ON", "earned now: a word", #notes)
  fireAll("PLAYER_ENTERING_WORLD") run() ok(#notes == 1, "once")
  local locked = 0 D.Lock = function() locked = locked + 1 return true end notes[1].yes.fn() ok(D.Store().wall == "explorer" and locked == 1, "PUT IT ON: it is on, and in front of you") ok(notes[1].once and D.WallPicked == D.NotifyDone, "and its note is over then, however it was put on")
  D.Store().wall = nil local sw = D.SetWall D.SetWall = function() return false end ok(notes[1].yes.fn() == false and locked == 1, "could not: the note stays") D.SetWall = sw D.Store().wall = "explorer"
  wins = 100 E.LibBiSComm.riding = { from = {} } fireAll("PLAYER_ENTERING_WORLD") run() ok(db.ride and got("ship") and got("orc") and #notes == 3, "a hundred wins; a loading screen on the zeppelin", #notes)
  E.LibBiSComm.riding = nil fireAll("PLAYER_ENTERING_WORLD") run() ok(got("ship"), "a ride is kept")
  R:SetEnabled("deck", false) later = {} fireAll("PLAYER_ENTERING_WORLD") ok(#later == 0, "no phone: nothing looks") R:SetEnabled("deck", true)
  ok(not WL.ev:GetScript("OnUpdate"), "no ticker")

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
