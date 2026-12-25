-- dev/apps/jobs.lua - guild chat rings the phone (Tools/Jobs.lua, 23 Dec 2026): 209 lines read right (dev/jobs_cases.lua), the asks over
-- two lines, who fits, the card, the whisper that only a tap sends, the job that is gone, the silences, other addons' jobs, the page.
return function(H)
  local ok, NS, R, W, fireAll = H.ok, H.NS, H.R, H.W, H.fireAll
  local J, V = NS.Jobs, NS.JobsWords
  local D = BiSTheme.Deck
  local E = _G
  local p = H.Page("jobs").page
  local cases, talks = dofile("dev/jobs_cases.lua")
  local names = { "GetTime", "GetServerTime", "UnitGUID", "UnitName", "GetUnitName", "UnitClass", "UnitLevel", "IsInGroup", "IsInInstance", "GetProfessions", "GetProfessionInfo", "C_ChatInfo",
    "C_QuestLog", "InCombatLockdown", "PlaySound", "GetNumGuildMembers", "GetGuildRosterInfo", "issecretvalue" }
  local keep = {}
  for _, n in ipairs(names) do keep[n] = rawget(E, n) end
  local clock, class, level, group, inside, fight, locked, profs, sent, rang = 9000, "SHAMAN", 60, false, false, false, false, {}, {}, 0
  E.GetTime = function() return clock end
  E.GetServerTime = function() return 2000000 + math.floor(clock) end
  E.UnitGUID = function(u) return u == "player" and "Player-1-ME" or nil end
  E.UnitName = function(u) return u == "player" and "Arn Tester" or nil end E.GetUnitName = E.UnitName
  E.UnitClass = function() return class:sub(1, 1) .. class:sub(2):lower(), class, 7 end
  E.UnitLevel = function() return level end
  E.IsInGroup = function() return group end E.IsInInstance = function() return inside, inside and "party" or "none" end
  E.InCombatLockdown = function() return fight end
  E.GetProfessions = function() return profs[1] and 1 or nil, profs[2] and 2 or nil end
  E.GetProfessionInfo = function(i) return "x", 1, 300, 300, 0, 0, profs[i] end
  E.C_ChatInfo = setmetatable({ SendChatMessage = function(t, k, l, to) if locked then error("lockdown") end if #t > 255 or type(to) ~= "string" then error("SendChatMessage") end sent[#sent + 1] = k .. " " .. to .. ": " .. t end,
    InChatMessagingLockdown = function() return locked end }, { __index = keep.C_ChatInfo })
  E.C_QuestLog = setmetatable({ IsOnQuest = function(q) return q == 777 end }, { __index = keep.C_QuestLog })
  E.PlaySound = function() rang = rang + 1 end
  E.GetNumGuildMembers = function() return 2, 40 end      -- (all, on: as the client)
  E.GetGuildRosterInfo = function(i) if i == 1 then return "Low Fellow-Realm", "x", 1, 18 end return "High Fellow", "x", 1, 60 end
  local spec = NS.Consumes.TalentSpec
  local talents = "Resto"
  NS.Consumes.TalentSpec = function() return talents end
  local db = J.DB()
  local st = D.Store()
  local function wipe() db.log, db.lines, db.off, db.role = {}, {}, {}, {} J.open, J.held = {}, nil if D.ring then D.RingEnd("no") end D.ringLine = {} st.ring = nil sent = {} db = J.DB() end
  wipe()

  -- READING: every line of the study
  local want, bad = { "TANK", "HEALER", "DAMAGER" }, {}
  for _, c in ipairs(cases) do
    local r = J.Read(c.text, 60)
    local fine = (r and r.kind) == c.kind and (not r or r.place == c.place and r.count == c.count)
    if fine and r then local w = {} for _, x in ipairs(c.roles or {}) do w[x] = true end for _, x in ipairs(want) do if (w[x] or false) ~= (r.roles[x] or false) then fine = false end end end
    if not fine then bad[#bad + 1] = c.text end
  end
  ok(#cases >= 200 and #bad == 0, "every line read as it should be", table.concat(bad, " | "))
  ok(J.Read("need a tank for dm", 18).place == "Deadmines" and J.Read("need a tank for dm", 60).place == "Dire Maul", "dm: by the speaker's level")
  local r = J.Read("LFM more DPS (sham, lock, hunter) for hyjal summit") ok(r.classes and r.classes.SHAMAN and r.classes.HUNTER and not r.classes.MAGE, "classes in brackets")
  r = J.Read("lfm scholo need mage") ok(r.classes and r.classes.MAGE and not next(r.roles), "a class for a role") ok(not J.Read("lfm hyjal need resto shaman").classes, "a class inside a role's name is no filter")
  r = J.Read("LF Healer for Barrow Deeps TONIGHT at 7:30pm") ok(r.at == "tonight 7:30pm", "when", r.at)
  r = J.Read("anyone for |cffffff00|Hquest:777:12|h[Threat From Below]|h|r?") ok(r and r.kind == "help" and r.quest == 777 and r.level == 12 and r.title == "Threat From Below", "a quest's link", r and r.title)
  ok(not J.Read("") and not J.Read(nil) and not J.Read(("lfm scholo "):rep(30)), "nothing, and a wall of text")

  for t, k in pairs({ ["my port is slow lf better isp"] = false, ["any port to uc?"] = "service", ["devilsaur is ugly lol any opinions"] = false, ["anyone craft arcanite rod"] = "craft", ["any devilsaur crafter, my mats"] = "craft",
    ["undead priest lf ab group"] = false, ["mage lf brd group"] = false }) do local x = J.Read(t, 60) ok((x and x.kind or false) == k, "edge: " .. t, x and x.kind) end

  -- THE EAR
  ok(not R:Enabled("jobs") == false and J.ev.events.CHAT_MSG_GUILD and not J.ev:GetScript("OnUpdate"), "on: one event, no ticker")
  local function says(text, who, flag, guid) fireAll("CHAT_MSG_GUILD", text, who or "Stabby Joe", nil, nil, nil, flag, nil, nil, nil, nil, 1, guid) end
  local f = function() return D.ringFrame end
  local function up() return D.ring and D.ringFrame:IsShown() and D.ring or nil end
  local function pass(s) while s > 1e-6 do local x = math.min(s, 0.1) clock, s = clock + x, s - x if up() then f():GetScript("OnUpdate")(f(), x) end end end
  local function press(b) b:GetScript("OnClick")(b) end
  says("lfm scholo need heals and dps")
  ok(up() and up().title == "Scholomance" and up().need == "Needs: HEALER, DAMAGE" and up().note == "Stabby Joe  -  You go as: HEALER" and up().head == "New trip", "his own example rings", up() and up().need)
  ok(#sent == 0 and db.log[1].state == "ringing", "nothing is sent by itself")
  pass(1) press(f().yes)
  ok(#sent == 1 and sent[1] == "WHISPER Stabby Joe: Shaman here, I can heal Scholomance. Inv me!" and up().need and D.ringSaid == "Told Stabby Joe", "ACCEPT whispers the asker", sent[1])
  ok(db.log[1].state == "yes" and #db.log == 1, "one line in the list, taken") pass(3) ok(not up(), "and the card goes")
  says("lfm scholo need heals and dps") ok(not up(), "the same ask again within ten minutes: once") clock = clock + J.SAME + 1
  says("lfm scholo need heals and dps") ok(up(), "later: again") pass(1) press(f().no) ok(#sent == 1 and db.log[1].state == "no", "DECLINE says nothing to anybody")
  says("lfm brd need heals", "Slow Poke") pass(J.SECS + 1) ok(not up() and db.log[1].state == "missed", "nobody touched it: missed")

  -- WHO FITS: quiet, with the reason
  local function why(text, who) clock = clock + 1 says(text, who or "Any Body") local e = db.log[1] ok(not up(), "quiet: " .. text) return e.state == "quiet" and e.why end
  ok(why("any tank for scholo for weekly?") == "needs: tank", "they need a tank", db.log[1].why)
  J.SetRole("TANK") says("any tank for scholo for weekly?", "Any One") ok(up() and up().note:find("TANK", 1, true), "my own pick: tank") pass(1) press(f().yes) ok(sent[#sent]:find("I can tank Scholomance", 1, true), "and it says so", sent[#sent]) pass(3) J.SetRole(nil)
  talents = "Elemental" ok(J.Role() == "DAMAGER", "elemental: damage") talents = nil ok(select(2, J.Role()) == "guess", "no talents: a guess") talents = "Resto"
  ok(why("lfm RFC need heals") == "you are past it", "level 60 in Ragefire", db.log[1].why) level = 20 ok(why("lfm scholo need heals", "Lvl Test") == "you are too low", "level 20 in Scholomance", db.log[1].why)
  says("need a healer for RoL", "Low Fellow") ok(up() and up().title == "Ruins of Lordaeron", "level 20: Ruins of Lordaeron") pass(1) press(f().yes) ok(sent[#sent]:find("Level 20 shaman here", 1, true), "under 60: the level too", sent[#sent]) pass(3) level = 60
  ok(why("lfm hyjal need mage") == "needs another class", "another class", db.log[1].why)
  says("lfm hyjal need shaman", "Class Y") ok(up() and up().need == "Anyone fits", "my own class", db.log[1].why) pass(1) press(f().no)
  level = 21 says("lfm RFC need heals", "Ed Ge") ok(up(), "three levels over: still fine") pass(1) press(f().no) level = 22 clock = clock + J.SAME + 1 ok(why("lfm RFC need heals", "Ed Ge") == "you are past it", "four: no") level = 60
  says("lfm hyjal need heals", "Hy Jal") ok(up(), "no levels known for it: it rings") pass(1) press(f().no)
  group = true ok(why("lfm strat need heals") == "you are in a group", "grouped") group = false
  inside = true ok(why("lfm strat need heals", "In Side") == "you were inside", "in a dungeon") inside = false
  says("need a healer for dm", "Low Fellow") ok(not up() and db.log[1].title == "Deadmines", "dm, asked by a level 18", db.log[1].title) says("need a healer for dm", "High Fellow") ok(up() and up().title == "Dire Maul", "dm, asked by a level 60") pass(1) press(f().no)
  local n = #db.log
  says("lfm scholo need heals", "Arn Tester") says("lfm scholo need heals", "Alt Name", nil, "Player-1-ME") says("lfm scholo need heals", "Bot", "DISCORD") says("|Kq1|k", "Bot") ok(#db.log == n and not up(), "me, and a Discord line: not even read")
  E.issecretvalue = function(v) return v == "lfm ubrs need heals" end says("lfm ubrs need heals", "Se Cret") ok(#db.log == n and not up(), "a hidden line: not read") E.issecretvalue = keep.issecretvalue
  says("selling port to org", "Sell Er") says("nice weather", "Sell Er") ok(#db.log == n and #db.lines == 0, "sellers and chatter leave no trace") says("lf friends", "Lone Ly") ok(#db.lines == 1 and db.lines[1] == "lf friends", "a line like an ask, not understood: its words are kept, no name")
  says("lfm wsg need heals", "Pv Per") ok(up() and up().head == "New battle" and up().title == "Warsong Gulch", "a battleground") pass(1) press(f().yes) ok(sent[#sent]:find("in for Warsong Gulch. Inv me!", 1, true), "its words", sent[#sent]) pass(3)

  -- THE FARE: my own runs there, off the Gold app's record
  local GO = NS.Gold
  local gdb = GO.DB()
  local kr, kc = gdb.runs, gdb.cur
  local function run(o) o.v, o.items, o.thrown = o.v or GO.V, {}, {} return o end
  gdb.runs, gdb.cur = {}, nil
  ok(J.Fare("Scholomance") == nil and J.Fare("Nowhere") == nil and J.Fare(nil) == nil, "no run on record: nothing said")
  gdb.runs = { run{ map = 289, key = "scholomance", name = "Scholomance", kept = 150939, secs = 3060 } }
  says("lfm scholo need heals", "Fa Re") ok(up() and up().pay == "+15g" and up().paySub == "51 min" and f().pay.text == "+15g", "his real run: +15g, 51 min", up() and tostring(up().pay)) pass(1) press(f().no)
  table.insert(gdb.runs, run{ map = 289, key = "scholomance", kept = 50000, secs = 1800 }) table.insert(gdb.runs, run{ map = 329, key = "stratholme", kept = 990000, secs = 60 }) table.insert(gdb.runs, run{ map = 289, key = "scholomance", kept = 990000, secs = 60, v = 1 })
  local a, b = J.Fare("Scholomance") ok(a == "+10g" and b == "41 min", "the average of the runs that count", tostring(a) .. " " .. tostring(b))
  gdb.runs = { run{ map = 1, key = "hyjalsummit", name = "Hyjal Summit", kept = 5500, secs = 20 } } a, b = J.Fare("Hyjal Summit") ok(a == "+55s" and b == nil, "by name when the map is not known; silver", a)
  gdb.runs[1].kept = 99 ok(J.Fare("Hyjal Summit") == nil, "coppers: nothing said")
  gdb.runs = {} for i = 1, 12 do gdb.runs[i] = run{ map = 289, kept = i <= 2 and 9900000 or 20000, secs = 600 } end ok(J.Fare("Scholomance") == "+2g" and select(3, GO.Fare("Scholomance", 289)) == GO.FARES, "the last ten only")
  gdb.runs = {} gdb.cur = run{ map = 289, key = "scholomance", kept = nil, coin = 70000, secs = 1200, at = 1, inside = true } GO.live = nil ok(J.Fare("Scholomance") == nil, "a run still going: not yet") gdb.cur.inside = false GO.live = nil ok(J.Fare("Scholomance") == "+7g", "the one I just walked out of counts", J.Fare("Scholomance"))
  gdb.runs, gdb.cur, GO.live = kr, kc, nil

  -- CRAFTS, SERVICES, QUESTS
  ok(J.sources.craft.need({ prof = "Enchanting", place = "Orgrimmar" }) == "In Orgrimmar" and J.sources.craft.need({}) == "Your profession", "a craft's second line")
  ok(why("LF enchanter") == "needs enchanting", "no enchanter") profs = { 333 }
  says("LF enchanter", "Cus Tomer") ok(up() and up().title == "Enchanting" and up().head == "New order", "an enchanter now") pass(1) press(f().yes) ok(sent[#sent]:find("I'm your enchanter. Where are you?", 1, true), "its words", sent[#sent]) pass(3)
  local knows, reads, nm = NS.Recipes.Knows, NS.Recipes.Reads, NS.Recipes.Name
  NS.Recipes.Reads = function() return 20034 end NS.Recipes.Name = function() return "Crusader" end NS.Recipes.Knows = function() return false end
  ok(why("LF crusader") == "you do not know that recipe", "a recipe I do not have", db.log[1].why) NS.Recipes.Knows = function() return true end
  says("LF crusader", "Cus Two") ok(up() and up().need == "Wants: Crusader", "one I have") pass(1) press(f().yes) ok(sent[#sent]:find("I can do Crusader. Where are you?", 1, true), "its words", sent[#sent]) pass(3)
  NS.Recipes.Knows, NS.Recipes.Reads, NS.Recipes.Name = knows, reads, nm profs = {}
  ok(why("LF port to UC") == "needs a mage", "no mage") class = "MAGE" says("LF port to UC", "Tra Veller") ok(up() and up().title == "Portal or water" and up().need == "For: Undercity", "a mage: a portal") pass(1) press(f().no) class = "SHAMAN"
  ok(why("LFM [[21+] Chol'aruk the Ravener]") == "a level 21 quest", "a low quest", db.log[1].why) level = 23 says("LFM [[21+] Chol'aruk the Ravener]", "Que Ster") ok(up() and up().title == "Chol'aruk the Ravener" and up().need == "Level 21", "near my level") pass(1) press(f().no)
  level = 60 says("anyone for |Hquest:777:12|h[Threat From Below]|h?", "Que Two") ok(up() and up().need == "You have this quest too", "in my own log") pass(1) press(f().no)
  ok(why("someone come help me kill this level 12 rare") == "no level said", "no level: quiet")

  -- TWO LINES, AND THE JOB THAT IS GONE
  for i, t in ipairs(talks) do
    wipe() clock = clock + 1000 talents = "Resto" level = (t.ring and t.ring.place == "Ruins of Lordaeron") and 18 or 60
    local has = t.ring and t.ring.roles or { t.lines[1][3]:find("tank") and "TANK" or t.lines[1][3]:find("dps") and "DAMAGER" or "HEALER" }
    J.SetRole(has[1])
    local t0, rung = clock, false
    for _, l in ipairs(t.lines) do
      -- (the card would run out by itself: here it stands, so that only the words can end it)
      clock = t0 + l[2] if D.ring then D.ringAt = clock end
      says(l[3], "Speaker " .. l[1]) rung = rung or up() ~= nil
    end
    local u = up()
    if t.ring then ok(u and u.title == t.ring.place and u.note:find("Speaker " .. t.ring.asker, 1, true), "talk " .. i .. " rings for the asker", u and (u.title .. " " .. u.note)) ok(D.ring and db.log[1].who == "Speaker " .. t.ring.asker, "talk " .. i .. ": the whisper would go there")
    else ok(not u, "talk " .. i .. ": nothing left ringing", u and u.title) if t.lines[1][3]:find("scholo") then ok(rung and db.log[1].state == "taken", "talk " .. i .. ": it rang, then it was gone", db.log[1].state) end end
  end
  wipe() level = 60 clock = clock + 1000
  says("lfm scholo need heals and dps", "Two Spots") says("sure", "Some Body") ok(up(), "two are wanted: one yes does not end it") says("full now ty", "Any Else") ok(up(), "somebody else's full is not the asker's") says("we're good, got one", "Two Spots") ok(not up() and db.log[1].state == "taken", "the asker's is")
  clock = clock + 1000 says("need a healer for scholo", "One Spot") clock = clock + J.YES + 1 D.ringAt = clock says("sure", "Some Body") ok(up(), "a yes two minutes later: about something else") pass(1) press(f().no)

  -- SILENCE, a fight, chat closed
  says("lfm lbrs need heals", "Noi Sy") pass(1) press(f().quiet[1]) ok(not up() and db.log[1].state == "off" and D.RingLeft("jobs") == 300, "5 minutes from the card")
  n = #sent says("lfm ubrs need heals", "Noi Sy") ok(not up() and db.log[1].state == "quiet" and db.log[1].why == "silenced", "silent: written down, not rung", db.log[1].why)
  ok(select(2, J.Test()) == "silenced", "the test says so too") D.RingQuiet("jobs", nil)
  fight = true says("lfm strat need heals", "Fi Ght") ok(not up() and db.log[1].why == "you were fighting", "in a fight", db.log[1].why) fight = false
  says("lfm brd need heals", "Lo Cked") pass(1) locked = true press(f().yes) ok(#sent == n and D.ringSaid == "Chat is closed right now" and db.log[1].state == "missed", "chat locked: it says so") locked = false pass(3)
  J.Switch("group", false) says("lfm st need heals", "Off Kind") ok(not up() and db.log[1].why == "Dungeons and raids is off", "that kind switched off") J.Switch("group", true)

  -- TEST: a pretend line; nothing is sent
  n, group = #sent, true
  for _ = 1, 4 do ok(J.Test() and up() and up().note:find(J.TESTER, 1, true), "a test rings, also in a group") pass(1) press(f().yes) pass(3) end group = false
  ok(#sent == n and db.log[1].test and p.boxes(1)[1][2] == "0", "and sends nothing, counts for nothing", #sent - n)
  local got, whyT = J.Test("lol nice") ok(not got and whyT == "no ask in it" and #db.lines == 0, "a line of my own: why it does not ring")
  for _, a in ipairs({ "test", "test need 2 dps for uhhhh", "quiet 5", "ring", "quiet", "ring" }) do if D.ring then D.RingEnd("no") end ok(pcall(J.Slash, a), "/bist jobs " .. a) end ok(not D.RingLeft("jobs") and not J.held, "and it rings again")
  if D.ring then D.RingEnd("no") end

  -- OTHERS: a kind of job from another addon
  local API = BiSToolsAPI
  local took
  ok(API.version >= 10 and select(2, API.JobSource({ key = "group", name = "Mine", say = "x" })) == "taken" and select(2, API.JobSource({ key = "x" })) == "key and name" and select(2, API.JobSource({ key = "x", name = "X" })) == "say or accept", "never over ours, never half")
  ok(API.JobSource{ key = "loot", name = "Loot council", about = "A vote", head = "Vote", read = function(low) return low:find("vote please") and { title = "A vote" } end, need = "Your vote", pay = "+5g", accept = function(j) took = j.who return "Opened" end }, "a source of its own")
  says("lfm strat need heals", "Still Ours") ok(up() and up().title == "Stratholme", "a line its ears do not know is still read by ours") pass(1) press(f().no)
  says("vote please everyone", "Offi Cer") ok(up() and up().title == "A vote" and up().need == "Your vote" and up().pay == "+5g", "with ears of its own") n = #sent pass(1) press(f().yes) ok(took == "Offi Cer" and D.ringSaid == "Opened" and #sent == n, "and its own answer, no whisper") pass(3)
  ok(API.Job("loot", { who = "Two", title = "Again" }) == true and up().title == "Again", "or one it heard elsewhere") pass(1) press(f().no) ok(select(2, API.Job("group", { who = "x" })) == "no such source" and select(2, API.Job("loot", {})) == "who asks" and select(2, API.Job("loot")) == "who asks", "only its own, and somebody must ask")
  J.sources.loot.fit = function() error("oops") end local errs, keepE = 0, E.geterrorhandler E.geterrorhandler = function() return function() errs = errs + 1 end end ok(select(2, API.Job("loot", { who = "Three", title = "C" })) == "error" and errs == 1, "a guest's error is reported") E.geterrorhandler = keepE
  J.sources.loot = nil table.remove(J.order)

  -- THE PAGE
  db.log = {} ok(p.tick == true, "it looks again by itself: the silence runs down")
  local function shape() local o = {} for _, x in ipairs(p.rows(1)) do o[#o + 1] = (x.head and "#" or x.seg and "=" or x.sw ~= nil and (x.sw and "+" or "-") or ".") .. x.text .. (x.act and "<" .. x.act.word .. ">" or "") end return table.concat(o, " ") end
  ok(shape() == "#The bell =It rings =You go as healer #What rings +Dungeons and raids<off> +Battlegrounds<off> +Crafting<off> +Your class<off> +Quest help<off> #Lately .Nothing yet", "top to bottom", shape())
  J.Switch("bg", false) ok(shape():find("-Battlegrounds<on>", 1, true)) J.Switch("bg", true) ok(p.rows(1)[1].cardInk == "gold") D.RingQuiet("jobs", 5) ok(p.rows(1)[1].cardInk == nil, "the bell's card is gold while it rings") D.RingQuiet("jobs", nil)
  for _, a in ipairs({ { 59, "just now" }, { 60, "1 min ago" }, { 3599, "59 min ago" }, { 3600, "1 h ago" }, { 86399, "23 h ago" }, { 86400, "1 d ago" } }) do db.log = { { t = 2000000 + math.floor(clock) - a[1], who = "A", title = "T", state = "yes" == a[2] and "" or "quiet", why = "w" } }
    local x = p.rows(1)[11] ok(x.text == "T" and x.sub == "A, " .. a[2] .. ", w" and x.right == "QUIET" and x.ink == "dim" and p.rows(1)[10].right == "1", "ago: " .. a[2], x.sub) end
  db.log = { { t = 1, who = "A", title = "T", state = "missed" } } ok(p.rows(1)[11].ink == "warn", "missed: orange")
  local function row(text) for _, x in ipairs(p.rows(1)) do if x.text == text then return x end end end
  db.log = {}
  local e = { t = 2000000 + math.floor(clock) - 120, who = "Good Driver", title = "Scholomance", place = "Scholomance", state = "yes" } table.insert(db.log, 1, e)
  ok(row("Scholomance").sub == "Good Driver, 2 min ago" and row("Scholomance").right == "TAKEN" and p.boxes(1)[1][2] == "1" and p.boxes(1)[2][2] == "-", "a trip taken", row("Scholomance").sub)
  row("Scholomance").act.fn() ok(e.stars == 5 and p.boxes(1)[2][2] == "5.0" and row("Scholomance").right == "5 / 5", "five stars") for _ = 1, 4 do J.Rate(e) end ok(e.stars == 1) J.Rate(e) ok(e.stars == nil, "round again")
  ok(row("It rings").seg.at == 1) row("It rings").seg.pick(4) ok(D.NotifyLevel("jobs") == "list" and row("Silent until you turn it on").seg.at == 4, "OFF here IS the line in Settings > Notifications") row("Silent until you turn it on").seg.pick(1) ok(D.NotifyLevel("jobs") == "ring" or D.NotifyLevel("jobs") == "card", "and ON", D.NotifyLevel("jobs")) row("It rings").seg.pick(2) ok(row("Silent for 5 min").seg.at == 2 and p.kicker() == "SILENT", "5 minutes") row("Silent for 5 min").seg.pick(3) ok(row("Silent for 60 min").seg.at == 3) row("Silent for 60 min").seg.pick(4) ok(row("Silent until you turn it on").seg.at == 4) row("Silent until you turn it on").seg.pick(1) ok(row("It rings") and p.kicker() == "WAITING FOR A JOB", "the bell's four")
  row("You go as healer").seg.pick(4) ok(row("You go as damage").seg.at == 4 and row("You go as damage").sub == "your own pick" and J.Role() == "DAMAGER", "I go as damage today") row("You go as damage").seg.pick(1) ok(row("You go as healer").seg.at == 1 and row("You go as healer").sub == "your talents say so", "back to my talents")
  row("Crafting").act.fn() ok(row("Crafting").sw == false and not J.On("craft")) row("Crafting").act.fn() ok(row("Crafting").sw == true and db.off.craft == nil, "each kind has its switch")
  local went local navOn, was = R:Enabled("nav"), NS.DeckPages.OpenApp NS.DeckPages.OpenApp = function(k) went = k return true end R:SetEnabled("nav", true)
  local function key(w) for _, k in ipairs(p.keys(1)) do if k.word == w then return k end end end key("DRIVE ME").fn() ok(went == "nav" and NS.Nav.words == "Scholomance", "DRIVE ME: Nav takes over", NS.Nav.words) NS.Nav.Words("") R:SetEnabled("nav", false) ok(not key("DRIVE ME"), "no Nav: no such button") R:SetEnabled("nav", navOn) NS.DeckPages.OpenApp = was
  key("TEST RING").fn() ok(up(), "TEST RING") for i = 1, 45 do table.insert(db.log, 1, { t = 1, who = "x", title = "t" .. i, state = "quiet", why = "w" }) end J.Offer("group", { who = "Cap", place = "Scholomance" }) ok(#db.log == J.KEEP, "thirty kept", #db.log)
  ok(#(R:Get("jobs").options or {}) == 0, "its sound is the phone's own switch: Settings > Notifications")

  -- WHAT IT COSTS, and off
  D.RingClear("jobs")
  local Cost = dofile("../_bisdev/dev/cost.lua")
  if Cost and Cost.Count then
    local calls, by = Cost.Count(function() for _ = 1, 50 do says("just some guild talk about nothing much today", "Chat Ter") end end)
    ok(calls <= 50 * 12, "BUDGET: a line of guild talk asks the client a dozen things at most", calls .. " " .. Cost.Top(by))
  end
  says("lfm scholo need heals", "Last One") ok(up(), "one more") says("lfm strat need heals", "Next One") ok(#D.ringLine == 1, "and one that waits") says("full now", "Next One") ok(#D.ringLine == 0 and db.log[1].state == "taken", "gone while it waited") says("lfm ubrs need heals", "Third One") R:SetEnabled("jobs", false) ok(not up() and not J.ev.events.CHAT_MSG_GUILD, "switched off: the card goes, deaf", tostring(D.ring and D.ring.title) .. " " .. tostring(J.ev.events.CHAT_MSG_GUILD) .. " " .. tostring(R:Enabled("jobs"))) clock = clock + 2000 says("lfm scholo need heals", "Last Two") ok(not up()) R:SetEnabled("jobs", true)
  wipe() NS.Consumes.TalentSpec = spec
  for _, k in ipairs(names) do E[k] = keep[k] end
end
