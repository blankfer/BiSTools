-- dev/apps/faces.lua - whose head, for Messages (Tools/Faces.lua, 23 Dec 2026): in sight = their own body, else one of their race and sex,
-- else their picture; whose GUID is known from where; the switch; the page; the sixteen stand-ins.
return function(H)
  local ok, NS, R, fireAll = H.ok, H.NS, H.R, H.fireAll
  local M, St, Fc, Dk, E = NS.Messages, NS.Status, NS.Faces, H.Dk, _G
  local names = { "GetTime", "GetServerTime", "issecretvalue", "GetPlayerInfoByGUID", "UnitTokenFromGUID", "UnitIsVisible", "UnitGUID", "UnitName", "GetUnitName", "UnitIsPlayer", "IsInRaid", "IsInGuild",
    "GetNumGuildMembers", "GetGuildRosterInfo", "C_GuildInfo", "C_FriendList", "C_BattleNet", "BNGetNumFriends" }
  local keep = {}
  for _, n in ipairs(names) do keep[n] = rawget(E, n) end
  local clock = 9000
  local SECRET = setmetatable({}, { __eq = function() error("compared a secret") end, __index = function() error("looked into a secret") end, __concat = function() error("joined a secret") end })
  E.issecretvalue = function(v) return rawequal(v, SECRET) end
  E.GetTime = function() return clock end
  E.GetServerTime = function() return 1000000 + math.floor(clock) end
  -- the world: people by GUID, who stands where, who is in sight
  local folk = { ["Player-1-AA"] = { "SHAMAN", "Tauren", 2 }, ["Player-1-BB"] = { "MAGE", "Scourge", 3 }, ["Player-1-CC"] = { "ROGUE", "Vulpera", 2 }, ["Player-1-DD"] = { "PRIEST", "Troll", 3 } }
  local infos, token, seen, group = 0, {}, {}, {}
  E.GetPlayerInfoByGUID = function(g) if type(g) ~= "string" then error("a GUID") end infos = infos + 1 local f = folk[g] if f then return "Klasse", f[1], "Rasse", f[2], f[3], "Name", "" end end
  E.UnitTokenFromGUID = function(g) if type(g) ~= "string" then error("a GUID") end return token[g] end
  E.UnitIsVisible = function(u) if type(u) ~= "string" then error("a unit") end return seen[u] or false end
  E.UnitIsPlayer = function(u) return group[u] ~= nil end
  E.UnitGUID = function(u) return group[u] and group[u][2] end
  E.GetUnitName = function(u) return group[u] and group[u][1] end
  E.UnitName = function(u) if group[u] then return group[u][1]:match("^(%S+) ?(.*)$") end end      -- (Forever: the first name, and the surname in the realm's place)
  E.IsInRaid = function() return false end
  E.IsInGuild = function() return false end
  E.C_FriendList = { GetNumFriends = function() return 0 end }
  E.BNGetNumFriends = function() return 0 end
  local db = M.DB()
  local function wipe() db.people, db.faces, db.heads = {}, nil, nil M.open, M.probe, M.find = nil, nil, nil St.list, St.bn, St.theirs, Fc.near, Fc.asked = nil, {}, {}, nil, {} token, seen, group, infos = {}, {}, {}, 0 end
  local function hears(text, who, guid) fireAll("CHAT_MSG_WHISPER", text, who, nil, nil, nil, nil, nil, nil, nil, nil, 1, guid) end
  local function of(key) return Fc.Of(key, M.Person(key)) end
  local wasOn = R:Enabled("messages")
  R:SetEnabled("messages", false) R:SetEnabled("messages", true)
  wipe()

  -- FAR AWAY: THEIR RACE AND SEX
  hears("yo", "Totemguy Storm", "Player-1-AA")
  local f = of("totemguy storm")
  ok(f.unit == nil and f.display == 5486 and f.key == "totemguy storm", "a tauren man far away: a tauren man", f.display)
  infos = 0 for _ = 1, 10 do of("totemguy storm") end ok(infos == 0, "asked once, then kept with them", infos)
  hears("hi", "Bone Lady", "Player-1-BB") ok(of("bone lady").display == 8190, "an undead woman", of("bone lady").display)
  hears("hi", "Fox Man", "Player-1-CC") ok(of("fox man") and of("fox man").display == nil, "a race we have no body for: no head")
  infos = 0 for _ = 1, 10 do of("fox man") end ok(infos == 0, "and not asked at every paint", infos)
  clock = clock + 31 of("fox man") ok(infos == 1, "asked again after a while", infos)
  hears("hi", "No Id", nil) ok(of("no id").key and not of("no id").display and not of("no id").unit, "no GUID: the room, and their picture in it")
  hears("hi", "Cat Id", "Creature-0-1") ok(M.Person("cat id").guid == nil, "a GUID that is no player's is not kept")
  hears("hi", "Hidden Id", SECRET) ok(M.Person("hidden id").guid == nil and of("hidden id").display == nil, "a hidden one: nothing")
  folk["Player-1-AA"][2], folk["Player-1-EE"] = "Tauren", { "SHAMAN", "Orc", 3 }
  hears("back", "Totemguy Storm", "Player-1-EE") ok(of("totemguy storm").display == 5706, "the same name, somebody new: another body", of("totemguy storm").display)
  hears("back", "Totemguy Storm", "Player-1-AA")

  folk["Player-1-FF"] = { "MAGE", "Gnome", 1 } hears("hi", "Tiny Mage", "Player-1-FF") ok(of("tiny mage").display == nil and M.Person("tiny mage").look == nil, "no sex told: nobody, and nothing kept")
  folk["Player-1-FF"][3] = 3 clock = clock + 31 ok(of("tiny mage").display == 7119 and M.Person("tiny mage").look == "Gnome3", "told later: a gnome woman, kept for the next login")

  -- NEAR: THEMSELVES
  token["Player-1-AA"] = "nameplate4" ok(of("totemguy storm").unit == nil, "the game has a name for them, but cannot see them: their race")
  seen.nameplate4 = true f = of("totemguy storm") ok(f.unit == "nameplate4" and f.display == 5486, "in sight: their own character, their race behind it")
  token["Player-1-AA"] = SECRET ok(of("totemguy storm").unit == nil, "hidden: their race")

  -- AN OLD CONVERSATION, FROM BEFORE GUIDS WERE KEPT
  M.Person("troll girl", "Troll Girl", true) ok(of("troll girl").display == nil, "nobody knows them yet")
  group.party1 = { "Troll Girl", "Player-1-DD" } clock = clock + 6
  ok(of("troll girl").display == 4358 and M.Person("troll girl").guid == "Player-1-DD", "in your group, by the whole name: known from now on", of("troll girl").display)
  ok(St.Trusts("troll girl"), "and the group is trusted with where I am, by the whole name")
  M.Person("bone friend", "Bone Friend", true)
  E.C_FriendList = { GetNumFriends = function() return 1 end, GetFriendInfoByIndex = function() return { name = "Bone Friend", connected = true, guid = "Player-1-BB" } end } St.list = nil
  ok(of("bone friend").display == 8190, "a friend: known from the friends list")
  M.Person("guild troll", "Guild Troll", true)
  E.IsInGuild, E.GetNumGuildMembers = function() return true end, function() return 1 end
  E.GetGuildRosterInfo = function() return "Guild Troll-Realm", "Raider", 3, 60, "Priester", "Durotar", "", "", true, 0, "PRIEST", 0, 0, false, false, 0, "Player-1-DD" end St.list = nil
  ok(of("guild troll").display == 4358, "a guild mate: known from the roster", of("guild troll").display)

  -- BATTLE.NET
  local acc = { battleTag = "Mike#1234", gameAccountInfo = { isOnline = true, areaName = "Orgrimmar", playerGuid = "Player-1-AA" } }
  E.C_BattleNet = { GetAccountInfoByID = function(i) return i == 7 and acc or nil end }
  fireAll("CHAT_MSG_BN_WHISPER", "hey", "|Kq1|k", nil, nil, nil, nil, nil, nil, nil, nil, 1, nil, 7)
  local b = M.Person("bn:mike#1234")
  ok(of("bn:mike#1234").display == 5486 and b.guid == nil and b.look == nil, "a Battle.net friend in WoW: who they play now, and it is not kept")
  acc.gameAccountInfo = { isOnline = true, richPresence = "Diablo IV" } St.bn = {}
  ok(not of("bn:mike#1234").display and Fc.Top("bn:mike#1234", b) == nil, "in another game: a letter")

  -- THE PAGE
  wipe() hears("yo", "Totemguy Storm", "Player-1-AA") hears("hi", "No Id", nil)
  local id = "BiSTools:tool-messages"
  local function rows() local o = {} for _, w in ipairs(Dk.frame.pieces) do if w:IsShown() and w.kind == "row" then o[#o + 1] = w end end return o end
  local function by(n) for _, w in ipairs(rows()) do if w.a.said == n then return w end end end
  H.Paint("messages", 1)
  local size, fought = { Dk.W, Dk.H, Dk.shape }, Dk.fight
  Dk.fight = nil      -- (the sections before leave a fight behind)
  Dk.W, Dk.H, Dk.shape = 260, 462, BiSTheme.DeckShape(260, 462)
  Dk.page = id Dk.Show() Dk.Paint()
  local a, z = by("Totemguy Storm"), by("No Id")
  ok(a and a.head and a.head._display == 5486 and not a.pic:IsShown(), "the list: a tauren's head", a and a.head and a.head._display)
  ok(z and not z.head and z.pic:IsShown() and z.room == a.room, "nobody known: their picture in the same room")
  M.Open("totemguy storm") Dk.Dirty(true) Dk.Paint()
  ok(Dk.FaceDrawn("totemguy storm") == true and Dk.frame.faces["totemguy storm"]:IsShown(), "their conversation: the head beside the name")
  M.Open("no id") Dk.Paint() ok(not Dk.frame.faces["totemguy storm"]:IsShown(), "somebody else's: not the last one's head")
  ok(BiSToolsAPI.PersonFace("Totemguy Storm").display == 5486 and BiSToolsAPI.PersonFace("No Id") == nil and BiSToolsAPI.PersonFace("Nobody") == nil and BiSToolsAPI.PersonFace(5) == nil, "another addon gets it for a row of its own")
  db.faces = false M.Open(nil) Dk.Paint() a = by("Totemguy Storm") ok(not a.head and a.pic:IsShown() and a.room == nil and of("totemguy storm") == nil, "switched off: the round pictures, as before") db.faces = nil

  -- ALL SIXTEEN
  NS.Messages.Slash("faces") Dk.Paint() Dk.Paint()
  local list, shown = Fc.Probe(), 0
  ok(#list == 17, "a way back and sixteen bodies", #list)
  local once = {} for _, r in ipairs(list) do if r.face then once[r.face.display] = true end end for _ in pairs(once) do shown = shown + 1 end
  ok(shown == 16, "sixteen different ones", shown)
  ok(db.heads.Human2 == true and db.heads.Troll3 == nil, "what drew is written down, only for those it showed", tostring(db.heads.Troll3))
  M.Open(nil) ok(M.probe == nil, "back: the list again")
  NS.Messages.Slash("test") ok(of("test friend").unit == "player", "the pretend friend wears your own head")

  R:SetEnabled("messages", false) ok(BiSToolsAPI.PersonFace("Totemguy Storm") == nil, "off: nothing") R:SetEnabled("messages", true)
  R:SetEnabled("messages", wasOn)
  wipe() Dk.W, Dk.H, Dk.shape = size[1], size[2], size[3] Dk.page = "home" Dk.Hide() Dk.fight = fought
  for _, nme in ipairs(names) do rawset(E, nme, keep[nme]) end
end
