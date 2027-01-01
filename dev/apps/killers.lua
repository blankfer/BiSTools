-- dev/apps/killers.lua - the target key that walks every gold rival, and who killed you (Tools/Recap.lua; Rivals app, tab KILLERS). 29 Dec 2026
return function(H)
  local NS, R, ok, W, Dk, S = H.NS, H.R, H.ok, H.W, H.Dk, H.S
  local RC, QM = NS.Recap, NS.QuestMob
  local d = H.Page("rivals")
  local db, p = RC.DB(), d.page
  local KEYS = { "rivals", "killers", "lastDeath", "guildRivals", "guildShow", "griefers", "pals", "surnames", "key", "sound", "mates", "recruits" }
  local G = { "UnitExists", "UnitIsPlayer", "GetUnitName", "UnitName", "UnitCanAttack", "UnitGUID", "UnitClass", "UnitIsDeadOrGhost", "issecretvalue", "GetPlayerInfoByGUID",
    "UnitTokenFromGUID", "UnitLevel", "GetGuildInfo", "GetZoneText", "GetSubZoneText", "IsInInstance", "IsInGroup", "C_DeathRecap", "CreateFrame", "date", "SecureCmdOptionParse" }
  local keep, kg = {}, {}
  for _, k in ipairs(KEYS) do keep[k] = db[k] end
  for _, k in ipairs(G) do kg[k] = rawget(_G, k) end
  local kr = { print = NS.Print, alert = NS.Alert, live = NS.Live, walk = RC.walk, mine = RC.mine, mineN = RC.mineN, combat = W.combat, tab = d.tab, last = RC.last, wait = RC.waitFight, tbtn = RC.tbtn, walkers = RC.walkers }
  local recapOn = R:Enabled("recap")
  local deaths = {} for i, x in ipairs(NS.DeckPages.Deaths) do deaths[i] = x end
  for _, k in ipairs(KEYS) do db[k] = nil end
  db.rivals, db.sound, db.mates, db.recruits = {}, false, false, false
  local said = {}
  NS.Print = function(f, ...) said[#said + 1] = select("#", ...) > 0 and f:format(...) or f end
  NS.Alert, NS.Live = function() end, nil
  _G.date = os.date
  R:SetEnabled("recap", true) R:SetEnabled("rivals", true)
  local function ev(e, ...) RC.frame.scripts.OnEvent(RC.frame, e, ...) end
  local function press(b) Dk.Press(d, b)() end
  local function fight(on) W.combat = on if on then W.combat = false ev("PLAYER_REGEN_DISABLED") W.combat = true else ev("PLAYER_REGEN_ENABLED") end end

  -- THE CLIENT, as Blizzard's own files say it is ---------------------------------------------------------------------------------------
  -- who stands near: name -> { foe, dead, hide }; `tgt` = the one on target
  local near, tgt = {}, nil
  _G.UnitExists = function(u) return u == "target" and tgt ~= nil end
  _G.UnitIsPlayer = function(u) return u == "target" and tgt ~= nil end
  _G.UnitCanAttack = function() return tgt ~= nil and tgt.foe ~= false end
  _G.UnitIsDeadOrGhost = function(u) return u == "target" and tgt ~= nil and tgt.dead == true end
  _G.GetUnitName = function(u) if u == "target" and tgt then return tgt.hide or tgt.name end end
  _G.UnitName = function(u) if u == "player" then return "Me" end return tgt and (tgt.hide or tgt.name:match("^%S+")) end
  _G.UnitGUID = function(u) return u == "player" and "Player-1-ME" or tgt and tgt.guid end
  _G.UnitClass = function() return "Hunter", "HUNTER" end
  local SECRET = "<<hidden words>>"                          -- (a hidden value has its own type: only issecretvalue tells)
  local SECRETN = 987654321
  _G.issecretvalue = function(v) return v == SECRET or v == SECRETN end
  local function option(s)
    ok(s == "[@target,harm,nodead] foe; none", "(the only question the snippets ask)", s)
    return tgt and tgt.foe ~= false and not tgt.dead and "foe" or "none"
  end
  -- a wrapped click: body 1, the button's own macro, body 2 when body 1 gave a message. Restricted code: no function, no table, its own few words.
  _G.CreateFrame = function(kind, name, parent, template)
    local f = kg.CreateFrame(kind, name, parent, template)
    if template == "SecureHandlerBaseTemplate" then
      function f:WrapScript(b, script, pre, post)
        if W.combat then error("Cannot wrap scripts in combat") end
        if script ~= "OnClick" or b.template ~= "SecureActionButtonTemplate" then error("not a secure button") end
        for _, body in ipairs({ pre, post }) do if body:find("function") or body:find("[{}]") then error("Invalid body") end end
        b.wrap = { pre, post }
      end
    end
    return f
  end
  local function inside(b, body, args)
    local self = { GetAttribute = function(_, k) return b.attrs[k] end, SetAttribute = function(_, k, v) b.attrs[k] = v end }   -- (allowed in a fight: secure)
    local fn = assert(loadstring("local self,message = ... " .. body))
    setfenv(fn, { SecureCmdOptionParse = option })
    return fn(self, args)
  end
  local function run(macro)
    for line in tostring(macro):gmatch("[^\n]+") do
      local who = line:match("^/target (.+)$")
      if not who then error("not a /target line: " .. line) end
      if near[who] then tgt = near[who] end                    -- (nobody there: the target stays)
    end
  end
  local function key(b)
    b = b or RC.tbtn
    if b.scripts.PreClick then b.scripts.PreClick(b, "LeftButton", true) end
    local _, message = inside(b, b.wrap[1])
    if b.attrs.useOnKeyDown == true or b ~= RC.tbtn then run(b.attrs.macrotext) end
    if message ~= nil then inside(b, b.wrap[2], message) end
  end
  local function fresh(name, x) x = x or {} x.name = name near[name] = x return x end

  print("BiS> rivals: the target key walks them all (29 Dec 2026)")
  RC.tbtn, RC.walkers, RC.walk = nil, {}, nil
  local names = {}
  for i = 1, 40 do
    names[i] = ("Rival%02d Longsurname"):format(i)
    db.rivals[names[i]] = { active = true, seen = 1000 - i, added = 1, kills = 0 }
  end
  db.rivals["Silver One"] = { active = false, seen = 5000, added = 1, kills = 0 }
  RC.ApplyButton(db)
  local b = RC.tbtn
  local n = b.attrs["walk-n"]
  do
    local count, total = {}, 0
    for i = 1, n do
      local m = b.attrs["walk-" .. i]
      ok(#m <= 255 and (#m > 220 or i == n), "a macro of 255 letters at most, and full: " .. #m)
      for who in m:gmatch("/target ([^\n]+)") do count[who] = (count[who] or 0) + 1 total = total + 1 end
    end
    local each = true for _, who in ipairs(names) do if count[who] ~= 1 then each = false end end
    ok(each and total == 40 and b.count == 40, "forty gold rivals, each in one of the macros, once", total)
    ok(b.attrs["walk-" .. (n + 1)] == nil and n == 5, "five presses", n)
    ok(b.attrs["walk-1"]:match("([^\n]+)$") == "/target " .. names[1] and b.attrs["walk-1"]:find(names[9], 1, true) and not b.attrs["walk-1"]:find(names[10], 1, true),
      "the first press: the most recently seen, the newest of all last so it wins", b.attrs["walk-1"])
    ok(b.attrs["walk-5"]:match("^([^\n]+)") == "/target " .. names[40], "the longest ago in the last one")
  end
  ok(b.wrap and b.wrapped and b.attrs.useOnKeyDown == true and b.attrs.macrotext == b.attrs["walk-1"], "the button carries the walk; without it the first macro stands there as before")
  -- in a fight, the one seen longest ago
  fight(true)
  fresh(names[40])
  local presses = 0
  repeat key() presses = presses + 1 until tgt or presses > 20
  ok(presses == n and tgt and tgt.name == names[40], "in a fight: pressing again and again finds the fortieth", presses)
  -- it holds them
  fresh(names[1])
  for _ = 1, RC.HOLD do key() end
  ok(tgt.name == names[40], "another rival near: " .. RC.HOLD .. " more presses stay on the one you have", tgt.name)
  ok(b.attrs.macrotext == "", "(a held press does nothing: the same names again could be somebody else's)")
  key()
  ok(tgt.name == names[1], "after that the walk goes on: round, to the first ones", tgt.name)
  -- dead = free
  tgt, near = nil, {}
  fresh(names[1])
  for _ = 1, n do if not tgt then key() end end
  ok(tgt and b.attrs["walk-hold"] == RC.HOLD, "found again: held")
  near[names[1]] = nil
  tgt.dead = true
  local at = b.attrs["walk-at"]
  key()
  ok(b.attrs["walk-at"] == at % n + 1 and b.attrs["walk-hold"] == 0, "they die: the walk goes on at once")
  -- the list changes in the fight
  local was = b.attrs["walk-1"]
  ok(pcall(RC.ToggleRival, db, { player = true, title = "Newcomer Foe", class = "MAGE" }) and RC.btnDirty and b.attrs["walk-1"] == was, "a rival added in the fight: the button waits")
  key() key()
  fight(false)
  ok(not RC.btnDirty and b.attrs["walk-1"]:find("Newcomer Foe", 1, true) and b.attrs["walk-at"] == 0, "the fight over: written, from the first again")
  -- out of a fight the name is read
  tgt, near = nil, {}
  tgt = fresh(names[30])
  fresh(names[2])
  for _ = 1, 25 do key() end
  ok(tgt.name == names[30], "out of a fight, a living gold rival on target (by hand too): it never leaves them", tgt.name)
  near = {}
  fresh(names[2])
  tgt = { name = "Some Stranger" }
  for _ = 1, n do key() end
  ok(tgt.name == names[2], "an enemy who is no rival does not hold it", tgt.name)
  near = {}
  tgt = { name = "Kind Soul", foe = false }
  at = b.attrs["walk-at"]
  key()
  ok(b.attrs["walk-at"] ~= at, "a friend on target neither")
  tgt = { name = "x", hide = SECRET }
  b.attrs["walk-hold"] = 4
  key()
  ok(b.attrs["walk-hold"] == 3, "a name the game hides: what the snippet found stands", b.attrs["walk-hold"])
  tgt = fresh(names[3])
  ev("PLAYER_REGEN_DISABLED")
  ok(b.attrs["walk-hold"] == RC.HOLD, "a rival on target as the fight begins: held from the first press")
  tgt, near = nil, {}
  -- the same rivals written again
  b.attrs["walk-at"] = 3
  RC.ApplyButton(db)
  ok(b.attrs["walk-at"] == 3, "nothing changed: the walk goes on where it was")
  -- just seen = first
  W.now = W.now + 5
  tgt = { name = names[33] }
  ev("PLAYER_TARGET_CHANGED")
  ok(b.attrs["walk-1"]:match("([^\n]+)$") == "/target " .. names[33] and b.attrs["walk-at"] == 0, "one of the last comes into sight: the next press is theirs", b.attrs["walk-1"])
  tgt = nil
  -- the phone's key
  do
    local t = RC.PhoneTarget()
    ok(t.word == "TARGET" and t.macro == b.attrs["walk-1"] and not t.macro:find("/click", 1, true) and t.tip:find("of your 41 gold rivals", 1, true), "the phone's TARGET: the first macro, and how many it tries", t.tip)
    local seen, first = {}, t.macro
    for _ = 1, n do seen[RC.PhoneTarget().macro] = true RC.PhoneTarget().after() end
    local c = 0 for _ in pairs(seen) do c = c + 1 end
    ok(c == n and RC.PhoneTarget().macro == first, "it moves on after every press, and round", c)
    tgt = { name = names[7] }
    RC.PhoneTarget().after()
    ok(RC.PhoneTarget().macro == first, "a rival on target: it stays with them")
    tgt.dead = true
    RC.PhoneTarget().after()
    ok(RC.PhoneTarget().macro ~= first, "a dead one: on to the next names")
    for _ = 2, n do RC.PhoneTarget().after() end
    tgt = nil
    db.rivals[names[33]].seen = W.now - 3
    local card = d.card.buttons()
    ok(#card == 1 and card[1].word == "TARGET" and card[1].macro == first, "on the live card")
  end
  -- the quest key in a battleground is the same walk
  if QM then
    local on, inst = R:Enabled("questmob"), _G.IsInInstance
    _G.IsInInstance = function() return true, "pvp" end
    R:SetEnabled("questmob", true)
    QM.Write()
    local q = QM.btn
    ok(q.attrs["walk-n"] == n and q.wrap and q.attrs["walk-1"] == b.attrs["walk-1"], "the one key for boss, quest and rival: the whole walk in a battleground")
    key(q) key(q)
    ok(q.attrs.macrotext == q.attrs["walk-2"] and b.attrs["walk-at"] == 0, "each key walks on its own")
    _G.IsInInstance = inst
    QM.Write()
    ok(q.attrs["walk-n"] == 0 and q.attrs["walk-1"] == nil and not tostring(q.attrs.macrotext):find("Rival", 1, true), "out of it: quests again, no rival left on it")
    at = q.attrs.macrotext key(q) ok(q.attrs.macrotext == at, "and a press leaves its macro alone")
    R:SetEnabled("questmob", on)
  end
  -- to the letter
  do
    local was2, long = db.rivals, {}
    for i = 1, 5 do long[("N%d "):format(i) .. ("x"):rep(i == 5 and 41 or 39)] = { active = true, seen = i } end
    db.rivals = long
    local m = RC.TargetWalk(db)
    ok(#m == 2 and #m[1] <= 255 and #m[2] <= 255, "256 letters would not fit: two macros", #m[1])
    db.rivals = was2
  end
  -- fewer: nothing old stays behind
  for i = 2, 40 do db.rivals[names[i]] = nil end
  db.rivals["Newcomer Foe"] = nil
  RC.ApplyButton(db)
  ok(b.attrs["walk-n"] == 1 and b.attrs["walk-2"] == nil and b.attrs["walk-5"] == nil and RC.PhoneTarget().tip == "Target your rival", "one left: one macro")
  db.rivals = {}
  RC.ApplyButton(db)
  ok(b.attrs["walk-n"] == 0 and b.attrs.macrotext == "" and RC.PhoneTarget() == nil and #d.card.buttons() == 0, "nobody gold: nothing to press")
  key()
  ok(b.attrs.macrotext == "", "and a press does nothing")
  S("rivals key f7")
  ok(said[#said] == "F7 targets your rivals", "the key's word", said[#said])
  for i = 1, 20 do db.rivals[names[i]] = { active = true, seen = i } end
  S("rivals key f7")
  ok(said[#said] == "F7 targets your rivals: 9 of your 20 gold ones a press, press again for the next ones", "with many: how many a press tries", said[#said])
  S("rivals key off")
  db.rivals = {}
  RC.ApplyButton(db)

  -- WHO KILLED YOU ------------------------------------------------------------------------------------------------------------------------
  print("BiS> rivals: who killed you, kept (29 Dec 2026)")
  local ORC, ELF, TROLL = "Player-9-0000ORC", "Player-9-0000ELF", "Player-9-0000TRO"
  local INFO = { [ORC] = { "Warrior", "WARRIOR", "Orc", "Orc", 2 }, [ELF] = { "Hunter", "HUNTER", "Night Elf", "NightElf", 3 }, [TROLL] = { "Mage", "MAGE", "Troll", "Troll", 2 } }
  _G.GetPlayerInfoByGUID = function(g) local i = INFO[g] if i then return i[1], i[2], i[3], i[4], i[5], "Nobody", "" end end
  local UNITS = {}                                             -- token -> { guid, level, guild }
  _G.UnitTokenFromGUID = function(g) for u, x in pairs(UNITS) do if x.guid == g then return u end end end
  _G.UnitGUID = function(u) return u == "player" and "Player-1-ME" or u == "pet" and nil or UNITS[u] and UNITS[u].guid end
  _G.UnitLevel = function(u) return UNITS[u] and UNITS[u].level or 0 end
  _G.GetGuildInfo = function(u) return UNITS[u] and UNITS[u].guild end
  local zone, sub, inst, group = "The Barrens", "Crossroads", nil, false
  _G.GetZoneText, _G.GetSubZoneText = function() return zone end, function() return sub end
  _G.IsInInstance = function() return inst ~= nil, inst or "none" end
  _G.IsInGroup = function() return group end
  local clock, events = 1000, nil
  _G.C_DeathRecap = { HasRecapEvents = function() return events ~= nil end, GetRecapMaxHealth = function() return 900 end, GetRecapEvents = function() return events end }
  local function hit(amount, name, guid, spell, ago)
    return { event = spell and "SPELL_DAMAGE" or "SWING_DAMAGE", spellName = spell, amount = amount, critical = false, currentHP = 500, timestamp = clock - (ago or 0), sourceName = name, sourceGUID = guid, overkill = 1, school = 1 }
  end
  local function die(...) clock = clock + 100 events = { ... } for _, r in ipairs(events) do r.timestamp = r.timestamp + 100 end W.now = W.now + 100 ev("PLAYER_DEAD") RC.waitFight = nil end
  local K = function(name) return RC.Killers(db)[name] end

  local function lookAt(name) for _, r in ipairs(p.rows(1)) do if r.text == name then press(r.act) end end return p.boxes(1) end
  -- an old save: rivals with a count, no list yet
  db.rivals, db.killers = { ["Old Foe"] = { kills = 3, class = "ROGUE", guid = "Player-9-0000OLD", added = 5, last = 77, active = false }, ["Never Did"] = { kills = 0, added = 5 } }, nil
  ok(K("Old Foe").kills == 3 and K("Old Foe").last == 77 and K("Old Foe").n == 0 and not K("Never Did"), "an older save: a rival's count is carried over, who never killed you is not on it")
  ok(select(1, RC.HeadToHead(db, "Old Foe")) == 3 and lookAt("Old Foe")[1][2] == 3, "and shown once, not twice")
  do  -- killed by yourself (a Hellfire, a potion gone wrong): nobody to come back for
    local function n() local c = 0 for _ in pairs(RC.Killers(db)) do c = c + 1 end return c end
    local was = n()
    die(hit(50, "Me", "Player-1-ME", "Hellfire")) ok(n() == was, "your own blow: no killer written down", n() - was)
  end
  die(hit(50, "Old Foe", "Player-9-0000OLD"))
  ok(K("Old Foe").kills == 4 and db.rivals["Old Foe"].kills == 4 and K("Old Foe").n == 1 and K("Old Foe").first == nil and RC.HeadToHead(db, "Old Foe") == 4, "killed again: one more on both, and the first time stays unknown", K("Old Foe").kills)

  -- a death, all of it
  UNITS.nameplate3 = { guid = ELF, level = 42, guild = "Made Up Guild" }
  die(hit(200, "Arrow Leafsong", ELF, "Aimed Shot"), hit(30, "Arrow Leafsong", ELF, nil, 2), hit(10, "Wild Boar", "Creature-0-1-2-3-4-5", nil, 3))
  local e = K("Arrow Leafsong")
  ok(e and e.kills == 1 and e.mine == 0 and e.class == "HUNTER" and e.race == "Night Elf" and e.sex == 3 and e.guid == ELF and e.level == 42 and e.guild == "Made Up Guild", "class, race, sex, level, guild", e and e.race)
  ok(e.first == W.now and e.last == W.now and e.places["The Barrens"] == 1 and e.where == "Crossroads" and e.seen == W.now, "when and where")
  ok(e.spells["Aimed Shot"] == 1 and e.hit == 200 and e.hitBy == "Aimed Shot" and e.dealt == 230 and e.alone == 1 and e.bg == nil, "with what, how hard, all they did, alone (a boar is nobody's friend)", e.dealt)
  ok(not K("Wild Boar"), "a mob is not on it")
  ev("PLAYER_DEAD")
  ok(e.kills == 1 and e.dealt == 230, "the same death told again (a /reload at your corpse): once")
  -- with another one, in a battleground; who helped is counted apart, and only when already on the list
  inst, zone, sub = "pvp", "Warsong Gulch", ""
  UNITS = {}
  die(hit(90, "Zul Stabber", TROLL, "Fireball"), hit(80, "Arrow Leafsong", ELF, "Arcane Shot", 1), hit(70, "Grom Newbie", ORC, nil, 2))
  local z = K("Zul Stabber")
  ok(z.kills == 1 and z.alone == nil and z.bg == 1 and z.places["Warsong Gulch"] == 1 and z.level == nil and z.guild == nil, "with others, in a battleground; a level nobody saw stays unknown")
  ok(e.kills == 1 and e.helped == 1 and not K("Grom Newbie"), "one more hit you: not a kill of theirs, and it makes nobody a killer", e.helped)
  ok(RC.DropMatchRivals(db) == 0 and K("Zul Stabber"), "(still in the match)")
  RC.ToggleRival(db, { player = true, title = "Zul Stabber", class = "MAGE", key = TROLL })
  ok(db.rivals["Zul Stabber"].bg == true, "made a rival in there: for this match")
  inst, zone, sub = nil, "The Barrens", "Crossroads"
  ok(RC.DropMatchRivals(db) == 1 and not db.rivals["Zul Stabber"] and K("Zul Stabber").kills == 1, "the match over: the rival goes (Arn, 14 Oct), who killed you stays")
  -- falling right after: the game still hands the old record
  ev("PLAYER_DEAD")
  ok(z.kills == 1, "a fall right after: the old record is no new kill")
  -- six words at most, the rare ones go
  for _, s in ipairs({ "Fireball", "Frostbolt", "Scorch", "Pyroblast", "Blast Wave", "Cone of Cold", "Arcane Missiles" }) do die(hit(10, "Zul Stabber", TROLL, s)) end
  do local c = 0 for _ in pairs(z.spells) do c = c + 1 end
    ok(c == 6 and z.spells["Arcane Missiles"] == 1 and z.spells.Fireball == 2 and RC.Most(z.spells) == "Fireball", "their spells: six kept, the newest and the most used among them", c) end
  -- a new name, the same person
  die(hit(10, "Zul Renamed", TROLL, "Fireball"))
  ok(K("Zul Renamed") == z and z.kills == 9 and not K("Zul Stabber"), "somebody took a new name: one record, the new name", z.kills)

  -- HIDDEN: nothing of it is ever kept, nobody is guessed
  local before = 0 for _ in pairs(db.killers) do before = before + 1 end
  die({ event = SECRET, spellName = SECRET, amount = SECRETN, currentHP = SECRETN, timestamp = SECRETN, sourceName = SECRET, sourceGUID = SECRET, overkill = SECRETN, school = SECRETN })
  die(hit(10, SECRET, ORC, "Slam"))
  die(hit(10, "Grom Newbie", SECRET, "Slam"))
  local after = 0 for _ in pairs(db.killers) do after = after + 1 end
  ok(after == before, "a hidden killer, a hidden name, a hidden GUID: nobody is written down", after - before)
  UNITS.nameplate1 = { guid = ORC, level = SECRETN, guild = SECRET }
  INFO[ORC] = { SECRET, SECRET, SECRET, SECRET, SECRETN }
  zone, sub = SECRET, SECRET
  die(hit(SECRETN, "Grom Newbie", ORC, SECRET))
  e = K("Grom Newbie")
  ok(e.kills == 1 and not e.class and not e.race and not e.sex and not e.level and not e.guild and not e.places and not e.spells and not e.hit and not e.dealt, "a plain name with everything else hidden: the name and the count")
  zone, sub = "Durotar", ""
  local function scan(t, deep) for k, v in pairs(t) do
    if k == SECRET or v == SECRET or v == SECRETN then return tostring(k) end
    if type(v) == "table" and deep < 6 then local bad = scan(v, deep + 1) if bad then return bad end end end end
  ok(scan(db.killers, 0) == nil and db.lastDeath ~= SECRETN, "nothing hidden in the saved table", scan(db.killers, 0))
  UNITS.nameplate1 = { guid = ORC, level = -1 }
  ev("NAME_PLATE_UNIT_ADDED", "nameplate1")
  ok(e.level == nil, "far above you (the game says -1): no level made up")
  INFO[ORC] = { "Warrior", "WARRIOR", "Orc", "Orc", 2 }
  UNITS.nameplate1 = { guid = ORC, level = 31, guild = "Green Fists" }
  W.now = W.now + 1
  ev("NAME_PLATE_UNIT_ADDED", "nameplate1")
  ok(e.level == 31 and e.guild == "Green Fists" and e.class == "WARRIOR" and e.seen == W.now and e.where == "Durotar", "seen again: now it is said")
  UNITS.nameplate1.guild = nil
  W.now = W.now + 61
  ev("NAME_PLATE_UNIT_ADDED", "nameplate1")
  ok(e.guild == "Green Fists" and e.seen == W.now, "no guild said (not loaded yet): the last known stays")
  _G.UnitGUID = function(u) return u == "player" and "Player-1-ME" or SECRET end
  W.now = W.now + 61
  ok(pcall(ev, "NAME_PLATE_UNIT_ADDED", "nameplate1") and e.seen == W.now - 61, "a hidden GUID: nobody")
  _G.UnitGUID = function(u) return u == "player" and "Player-1-ME" or u == "pet" and nil or UNITS[u] and UNITS[u].guid end

  -- YOU KILL THEM
  local function got(a, g) W.now = W.now + 2 ev("PARTY_KILL", a, g) end
  got("Player-1-ME", ORC)
  ok(e.mine == 1 and e.mineLast == W.now and select(2, RC.HeadToHead(db, "Grom Newbie")) == 1, "yours: head to head 1 to 1")
  ev("PARTY_KILL", "Player-1-ME", ORC)
  ok(e.mine == 1, "told twice in a moment: once")
  got("Player-9-FRIEND", ORC) got("Player-1-ME", "Creature-0-1-2-3-4-5") got(SECRET, ORC) got("Player-1-ME", SECRET) got(nil, nil) got("Player-1-ME", nil)
  ok(e.mine == 1, "a friend's kill, a mob, a hidden one: not yours", e.mine)
  _G.UnitExists = function(u) return u == "pet" end
  _G.UnitGUID = function(u) return u == "player" and "Player-1-ME" or u == "pet" and "Pet-0-1" or UNITS[u] and UNITS[u].guid end
  got("Pet-0-1", ORC)
  ok(e.mine == 2, "your pet's is yours")
  group = true got("nameplate1")
  ok(e.mine == 2, "the shape that does not say whose: in a group, nobody's")
  group = false got("nameplate1")
  ok(e.mine == 3, "alone: yours")
  -- a stranger you killed first
  RC.mine, RC.mineN = {}, 0
  got("Player-1-ME", "Player-9-LATER") got("Player-1-ME", "Player-9-LATER")
  ok(not K("Later Bully"), "a stranger you killed is not on the list")
  die(hit(20, "Later Bully", "Player-9-LATER"))
  ok(K("Later Bully").kills == 1 and K("Later Bully").mine == 2, "until they kill you: then the two of today count", K("Later Bully").mine)
  -- a rival who never killed you
  db.rivals["Clean Rival"] = { guid = "Player-9-CLEAN", kills = 0, added = 1, active = true }
  got("Player-1-ME", "Player-9-CLEAN")
  local th, mi = RC.HeadToHead(db, "Clean Rival")
  ok(th == 0 and mi == 1 and lookAt("Clean Rival")[2][1] == "YOU KILLED" and p.boxes(1)[2][2] == 1, "a rival who never killed you: 0 to 1", mi)
  -- the switches
  R:SetEnabled("rivals", false)
  die(hit(20, "Later Bully", "Player-9-LATER")) got("Player-1-ME", ORC)
  ok(K("Later Bully").kills == 1 and e.mine == 3, "rivals switched off: nothing is counted")
  R:SetEnabled("rivals", true) R:SetEnabled("recap", false)
  die(hit(20, "Later Bully", "Player-9-LATER"))
  ok(K("Later Bully").kills == 2, "the death recap switched off: the list goes on")
  R:SetEnabled("recap", true)

  -- THE APP
  d.tab = 4
  local function find(name) for _, r in ipairs(p.rows(4)) do if r.text == name then return r end end end
  local list = p.rows(4)
  ok(#list == 5 and list[1].text == "Later Bully" and not find("Clean Rival"), "KILLERS: the newest first; who never killed you is not there", #list .. " " .. list[1].text)
  local bx = p.boxes(4)
  ok(bx[1][2] == 5 and bx[2][2] == 2 + 1 + 9 + 1 + 4 and bx[3][2] == 2 + 3, "how many, all their kills, all yours", bx[2][2] .. " " .. bx[3][2])
  local gr = find("Grom Newbie")
  ok(gr.sub:find("^once, you 3 times, Warrior, ") and gr.sub:find("Durotar$") == nil and gr.tint == "WARRIOR" and gr.side.word == "+ RIVAL", "a line: how often, you them, class, when", gr.sub)
  ok(p.keys(4)[1].word == "WORST FIRST" and p.say(4) == "The newest first" and p.big(4) == nil, "how it is sorted, and the key to change it")
  press(p.keys(4)[1])
  ok(p.rows(4)[1].text == "Zul Renamed" and p.keys(4)[1].word == "NEWEST FIRST" and p.say(4) == "The most kills first", "WORST FIRST", p.rows(4)[1].text)
  press(p.keys(4)[1])
  p.find(4).set("night elf") ok(#p.rows(4) == 0 and p.text(4):find("Nobody like that", 1, true), "a search with nothing")
  p.find(4).set("hunter") ok(#p.rows(4) == 1 and p.rows(4)[1].text == "Arrow Leafsong", "by class")
  p.find(4).set("green fi") ok(#p.rows(4) == 1 and p.rows(4)[1].text == "Grom Newbie", "by guild")
  p.find(4).enter("green fi") ok(#p.rows(4) == 1, "enter adds nobody")
  p.find(4).set("")
  -- one press: a rival
  press(find("Grom Newbie").side)
  ok(db.rivals["Grom Newbie"] and db.rivals["Grom Newbie"].class == "WARRIOR" and db.rivals["Grom Newbie"].guid == ORC and db.rivals["Grom Newbie"].active, "+ RIVAL: gold on your list in one press")
  ok(find("Grom Newbie").side.word == "- RIVAL" and p.say(4) == "Grom Newbie is a rival now.", "it says so", p.say(4))
  press(find("Grom Newbie").side)
  ok(db.rivals["Grom Newbie"] and find("Grom Newbie").side.word == "SURE?", "off again asks first")
  press(find("Grom Newbie").side)
  ok(not db.rivals["Grom Newbie"] and K("Grom Newbie").kills == 1, "twice: off, and still on this list")
  -- their page
  ok(p.title() == "Rivals & pals", "the list's title")
  press(find("Arrow Leafsong").act)
  ok(p.title() == "Arrow Leafsong" and p.kicker() == "who killed you" and p.find(4) == nil and #p.keys(4) == 0, "a click: their page")
  local page = {} for _, r in ipairs(p.rows(4)) do page[r.text] = r.right or true end
  ok(page.Back and page.Race == "Night Elf, woman" and page.Class == "Hunter" and page.Guild == "Made Up Guild" and page["Killed you with"] == "Aimed Shot" and page["Hardest blow"] == "200 Aimed Shot", "who they are, with what", page.Race)
  ok(page["Damage to you"] == "230" and page.Where == "The Barrens" and page.Alone == "yes" and page["Helped kill you"] == "once" and not page["In battlegrounds"] and not page["You last got them"] and page["Last seen"]:find("Crossroads", 1, true), "how hard, where, alone", page.Alone)
  bx = p.boxes(4)
  ok(bx[1][2] == 1 and bx[2][2] == 0 and bx[3][1] == "LEVEL" and bx[3][2] == 42 and #bx == 3, "HEAD TO HEAD on top")
  ok(p.big(4).word == "ADD TO MY RIVALS", "one big key")
  press(p.big(4))
  ok(db.rivals["Arrow Leafsong"] and p.big(4).word == "OFF MY RIVALS", "pressed: a rival")
  press(p.big(4)) press(p.big(4))
  ok(not db.rivals["Arrow Leafsong"], "and off in two")
  for _, s in ipairs({ 1, 2, 3 }) do ok(p.title() and (d.tab == 4) and p.rows(s), "(the other tabs answer as before)") end
  d.tab = 1 ok(p.title() == "Rivals & pals" and p.big(1).word:find("^ADD"), "another tab: its own title") d.tab = 4
  H.Paint("rivals", 4)
  press(p.rows(4)[1].act)
  ok(#p.rows(4) == 5 and p.title() == "Rivals & pals", "Back: the list")
  press(find("Old Foe").act)
  ok(p.say(4) == "Older than this list, only counted: 3" and #p.boxes(4) == 2, "a carried-over count says so; an unknown level has no box", p.say(4))
  press(p.rows(4)[1].act)
  press(find("Zul Renamed").act)
  for _, r in ipairs(p.rows(4)) do page[r.text] = r.right or true end
  ok(page["Killed you with"] == "Fireball, 3 of 9" and page["In battlegrounds"] == "1 of 9" and page.Alone == "8 of 9", "how many of how many", page["Killed you with"])
  db.killers["Zul Renamed"] = nil RC.killerOf = nil
  ok(#p.rows(4) == 4 and p.rows(4)[1].act.word == "open", "the open one gone from the list: the list again")
  H.Paint("rivals", 4)
  ok(not d.errors, "no error handed to the deck", d.errors)
  d.tab = 1
  -- a broken record in the save
  db.killers["Broken One"], db.killers["Half One"] = "x", { kills = "?" }
  RC.killerOf = nil
  ok(pcall(p.rows, 4) and pcall(p.boxes, 4) and pcall(ev, "NAME_PLATE_UNIT_ADDED", "nameplate1"), "a broken line in the save breaks nothing")
  db.killers["Number One"] = 5
  RC.killerOf = nil
  die(hit(5, "Broken One", "Player-9-BROKEN"))
  ok(type(K("Broken One")) == "table" and K("Broken One").kills == 1, "and a death by that one mends it")
  db.killers = {}
  ok(#p.rows(4) == 0 and p.boxes(4) == nil and p.text(4):find("No player has killed you yet", 1, true), "nobody: it says what comes here")

  -- THE LIMIT
  db.killers, db.rivals, RC.killerOf = {}, {}, nil
  for i = 1, RC.KILLERS_MAX do db.killers["Foe Number" .. i] = { kills = i <= 5 and 1 or 2, mine = 0, n = 1, last = 100 + i, guid = "Player-7-" .. i } end
  db.rivals["Foe Number1"] = { kills = 1, added = 1, active = true, guid = "Player-7-1" }
  UNITS = {}
  die(hit(5, "One More", "Player-7-NEW"))
  local c = 0 for _ in pairs(db.killers) do c = c + 1 end
  ok(c == RC.KILLERS_MAX and K("One More") and K("Foe Number1") and not K("Foe Number2") and K("Foe Number3"), "full: the fewest and oldest kills go, never a rival's, never the new one", c)
  for i = 1, 6 do die(hit(5, "Another " .. i, "Player-7-N" .. i)) end
  ok(K("Foe Number1") and not K("Foe Number5") and not K("One More") and K("Foe Number6") and K("Another 6"), "and so on; who killed you twice outlives who did it once")
  for name in pairs(db.killers) do db.rivals[name] = db.rivals[name] or { kills = 1, added = 1 } end
  die(hit(5, "Past The Limit", "Player-7-PAST"))
  c = 0 for _ in pairs(db.killers) do c = c + 1 end
  ok(c == RC.KILLERS_MAX + 1, "all of them rivals: nobody is dropped", c)
  db.rivals = {}

  -- LEAN: a full list, a battleground full of plates
  local Cost = dofile("../_bisdev/dev/cost.lua")
  UNITS.nameplate5, UNITS.nameplate6 = { guid = "Player-8-STRANGER", level = 10 }, { guid = "Player-7-50", level = 20 }
  -- questions to the game, and apart from them "is this hidden?" (which asks the game nothing: it looks at the value in our hand)
  local function count(fn) local n, by = Cost.Count(fn) local h = by.issecretvalue or 0 return n - h, h, Cost.Top(by) end
  local function plates(u) return count(function() for _ = 1, 500 do ev("NAME_PLATE_UNIT_ADDED", u) end end) end
  local n1, h1, top1 = plates("nameplate5")
  local n2, h2, top2 = plates("nameplate6")
  ok(n1 <= 500 and h1 <= 1000, "300 killers, 500 strangers' plates: one question each at most: " .. n1, top1)
  ok(n2 <= 500 + 20 and h2 <= 1000 + 30, "the same killer coming and going 500 times: read once a minute: " .. n2, top2)
  local n3, h3, top3 = count(function() for i = 1, 500 do ev("PARTY_KILL", "Player-1-ME", "Creature-0-1-2-3-4-" .. i) end end)
  ok(n3 == 0 and h3 <= 2000, "500 mobs killed: the game is asked nothing: " .. n3, top3)
  print(("   cost: 300 killers, 500 plates = %d calls (strangers), %d (one of them), 500 mob kills = %d"):format(n1, n2, n3))

  for i = #NS.DeckPages.Deaths, 1, -1 do NS.DeckPages.Deaths[i] = nil end
  for i, x in ipairs(deaths) do NS.DeckPages.Deaths[i] = x end
  for _, k in ipairs(G) do _G[k] = kg[k] end
  for _, k in ipairs(KEYS) do db[k] = keep[k] end
  NS.Print, NS.Alert, NS.Live, W.combat, d.tab, RC.last, RC.waitFight = kr.print, kr.alert, kr.live, false, kr.tab, kr.last, kr.wait
  RC.walk, RC.mine, RC.mineN, RC.tbtn, RC.walkers, RC.killerOf = kr.walk, kr.mine, kr.mineN, kr.tbtn, kr.walkers, nil
  RC.lookUnit, RC.lookName, RC.lookWhy = nil, nil, nil
  _G.BiSToolsRivalTarget = kr.tbtn
  if QM then QM.Write() end
  RC.ApplyButton(db)
  R:SetEnabled("recap", recapOn)
  W.combat = kr.combat
end
