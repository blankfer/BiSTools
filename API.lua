--------------------------------------------------------------------------------
-- BiSToolsAPI: for other addons - BiS Guild first (16 Oct 2026).
--
-- Arn: "I like OpenMap, that opens its stuff via API - what do you think if we do that too" ...
-- "if installed it can API-call it", and "bisg can do its own thing if no BiS Tools". So a caller
-- never reaches into BiS Tools' insides (NS.Party, its saved table): it asks here, and here stays the
-- same while the insides change. Shaped like OpenMapAPI:
--   * BiSToolsAPI.version goes up when something is added; nothing is changed or taken away without
--     a new BiSToolsAPI.major.
--   * Nothing here changes BiS Tools' settings. Every call is safe before login (it answers nil,
--     "not ready") and with the tool switched off (nil, "party tool off").
--
-- People: a list of names (Forever's whole "Name Surname" - an invite needs it), or of tables
-- { name = , class = (shown, e.g. "Mage"), classFile = "MAGE", rank = }.
--
-- Since version 2 (21 Oct 2026, for BiS Memories - a death at a rival's hands is worth a picture):
--   IsRival(name) -> true when that name is on your rivals list (gold or silver), false when not, or
--                    nil, "not ready". Read-only; the rivals tool switched off still answers.
--
-- Since version 3 (21 Oct 2026, the ride clock - Arn: "can other addons api call BiS Tools for that flight timer"):
--   Rides(map)     -> the zeppelins and boats from that map (default: where you stand; a capital counts as its zone),
--                     a list of { id, name, ship, kind = "zeppelin"|"boat", to, docked, left (seconds: to the
--                     arrival, or while docked to the departure), timed (false until somebody rode it), by, via,
--                     age, line = the card's words }. The clock itself is LibBiSComm's (any BiS addon learns and
--                     shares it); this is the same answer the card shows. nil, "not ready" without the lib.
--   RideCard()     -> the lines the card shows now (a copy), or an empty list when it is hidden.
--
-- Since version 4 (8 Nov 2026, BiS> Codex - Arn: "whenever we make a game we have everything ... we can api call bis
-- tools for information on 3d models"). Creatures by their npc id (a number). Every answer is a copy; the codex tool
-- switched off still answers (it only stops learning). Before the saved table loads: nil, "not ready".
--   CodexCreature(npcId) -> { id, name (nil until the game has told us), display (the model id for
--                    PlayerModel:SetDisplayInfo; nil = use SetCreature(id)), level, type, family, rank (the client's
--                    classification word: "elite", "worldboss" ...), dungeon (a dungeon id, as CodexDungeon takes),
--                    boss (true/false), spells = { spell ids: the shipped ones, then the ones seen cast },
--                    seen = { [itemId] = times seen to drop }, met = times met (one per spawn) }
--                    - level/type/family/rank only once met. nil, "unknown" for an id the book has never seen.
--   CodexDungeon(dungeonId) -> the creature ids on that dungeon's plates, in room order ("rfc", "mc" ... - the ids
--                    in BiS Tools' Tools/CodexData.lua, the same as ADVENT's), or nil, "unknown".
--   CodexShow(npcId) -> opens the Codex at that creature's page (as a player's click would; it never switches the
--                    tool on). true, or nil, "unknown".
--   CodexName(npcId) -> the creature's name when the book has it, else nil - and the game is asked (the client answers
--                    the second ask, about a second later; ask again then). Any npc id, shipped or not.
--
-- Since version 5 (8 Nov 2026, BiS> bosses - Arn: "boss finder in dungeons"). Places by their instance map id
-- (GetInstanceInfo's 8th answer); the list is the game's own (DungeonEncounter).
--   Bosses(mapId) -> { map, name, kind = "dungeon"|"raid", here (true when you stand in it), bosses = { { id (the
--                    encounter id ENCOUNTER_END gives), name, group (a fight of several: never targeted by name),
--                    state = "down"|"near"|"marked"|"far"|"group" (this run's, only for where you stand), mark (the
--                    raid mark index it is given, 8 = skull) } } } - a copy. No mapId: where you stand (nil, "not in
--                    a boss place" outside). nil, "unknown" for a map the list does not have.
--   BossesShow()   -> opens the boss list (as a player's click would; never switches the tool on, never in a fight):
--                    true, or nil and why.
--
-- Since version 6 (8 Nov 2026, for BiS Memories - Arn: "this shows the boss from adventure the ones from acutal dungeon
-- dont"; inside a dungeon the game hides the creature's id at the kill, so a memory keeps only the boss's name).
-- Since version 7 (8 Nov 2026, for BiS Healing's radar - Arn: "bis tool still shows the eat food icon in the toolbox
-- but its not in the radar need it there too out of combat"):
--   FoodNow()      -> the item id of the food the XP tool's button would show right now (its own rule: Well Fed gone or
--                    running low, levelling, out of a fight, the tool on), else nil and why ("not now", "xp tool off",
--                    "not ready"). Read-only; eating is the caller's own secure button ("/use item:<id>").
--
--   BossFace(name) -> npcId, displayId (either may be nil) for a boss by its name: the one the boss finder met there,
--                    else the Codex's boss of that name (its names come in live, so an unknown one may answer a
--                    second later). nil when nobody knows it.
--
-- Since version 8 (22 Nov 2026, for BiS Healing - Arn: "in the healing frame we can show our mvp ... kind of like how we
-- mark who is hellfire"):
--   BGMarks()      -> { inBG = true|false, mvps = { { name, what = "healer"|"killer" }, ... } (OUR side's best),
--                    healers = { { name, rank = 1..3 }, ... } and killer = name|nil (THEIR side's) } - a copy of what the
--                    battleground tool marks now (its scoreboard read), names as the scoreboard gives them. Read-only.
--                    nil, "not ready" | "bg tool off".
--
-- THE STUDIO (since version 9, 12 Dec 2026 - Core/Studio.lua; the contract is _bisdev/studio/README.md):
--   StudioShots()  -> a list of { id, title, caption, files, wait, Stage, Clear } - the windows BiS Studio (a private
--                    addon, never published) pictures for the gallery: the death recap, BiS> bosses, the Codex and the
--                    Codex after dark, disenchanting, the combo list. Stage() sets a window up with PRETEND data (shown,
--                    never saved) and answers the frame to crop to, or nil and why; Clear() puts everything back. A copy
--                    each call. Or nil, "not ready".
--
-- YOUR PHONE RINGS (since version 10, 23 Dec 2026 - Tools/Jobs.lua; Arn: "so we can api the notifications to anyhting that we fit into"):
--   JobSource(def) -> true, or nil and why. A kind of job of yours, with its own switch in BiS Tools' Jobs app and the player's one
--                    silence over all of them. def = { key, name, about (a few words), read = fn(low, raw, who) -> job or nil (a GUILD
--                    chat line), fit = fn(job) -> true, or false and why, head / title / need / say = words or fn(job) -> words
--                    (say = what ACCEPT whispers), pay = "+5g" or fn(job) -> "+5g", "20 min", or accept = fn(job) -> words to show (then nothing is whispered), secs }.
--   Job(key, job)  -> rings one you heard elsewhere: job = { who, title, ... yours }. true, "waits", or nil and why ("quiet", "fight",
--                    "off", "again", ...). It rings only while the player has the jobs tool on, and never whispers by itself.
--
-- THE ENGINE AND MESSAGES (since version 11, 23 Dec 2026 - Tools/Engine.lua, Tools/Messages.lua; the whole story with examples: API.md):
--   Reader(def)   -> true, or nil and why. def = { key, read = fn(ctx, add) }: you find a THING in words, add{ kind, id, name, n, key }.
--   Doer(def)     -> true, or nil and why. def = { key, kinds = { "item" }, does = fn(thing, ctx) -> nil or { text, sub, word, card, tip, fn(again) } }:
--                    your button for a kind of thing, whoever found it. ctx = { raw, low, name, class, from, asks }.
--   Look(text, name) -> what the player's apps can do with these words: { { text, sub, word, tip, fn } } (a copy; never in a fight).
--   NavTo(words)  -> opens Nav with these words typed ("dreamfoil, golden sansam" = one trip for both). true, or nil and why.
--   MessageTo(name, words) -> opens the conversation with that player, your words in the line to write on. It NEVER sends: the player presses
--                    Enter. true, or nil and why ("off", "fight", "name").
--   Wallpaper(key, def) -> a wallpaper of yours for the phone (API.md has the shape). true, or nil and why.
--   PhoneLocked()  -> is the phone locked, its wallpaper in front.
--   MessageUnread() -> how many whispers wait to be read.
--   PersonStatus(name) -> "online" | "fight" | "away" | "busy" | "dead" | "offline" (nil = nobody knows), and the place's name or nil. For
--                    somebody the player has a conversation with.
--   PersonFace(name) -> their head for a row of your page: row.face = OS.PersonFace(name) or nil (row.pic stands there until it has drawn). For
--                    somebody the player has a conversation with; nil = nobody to draw, or real faces are off.
--   QuestsToHandIn() -> { { name, map, x, y, yards, quests = { title, ... } }, ... }, nearest first: the player's finished quests by who takes them (version 18).
--   HandIn()       -> Nav takes the player round all of them. true, or nil and why ("off", "none").
--------------------------------------------------------------------------------
local _, NS = ...

--   Call(name) -> true, or nil and why: rings their phone (only out of the player's own click: it may open a group and its voice).
--   OnThePhone() -> name, "ringing" | "connecting" | "talking", or nil.      LinkedPhones() -> { { name, here }, ... }: the player's other accounts (version 19).
--   Worth(item)    -> what one is worth: { cost, why = "paid" | "made" | "turned in", market, low, got, sold, back, last }, in copper, only what somebody
--                    knows (TSM, Auctionator, Journalator, the player's own word); nil = nobody does (version 21).
--                    Since version 22 also `day` (how many sell a day, TSM) and `vendor`.
--   Recipes()      -> { { spell, item, n, prof, parts = { { id, n } } } }, { [profession] = when it was read }: every recipe of theirs that makes a thing
--                    (version 22, as the next three). A profession is read when its window is opened.
--   Runs()         -> { { at, name, secs, cycle, gold, n } }: their dungeon runs, oldest first, gold in copper.
--   Farms()        -> { { name, perHour, perRun, secs, runs | guess, skip, size, top, raid } }: every dungeon by gold an hour. A guess is
--                     the whole run's loot: share it by `size`. No raid is ever guessed.
--   Holding()      -> { [item] = { in the bags, in the bank } }, when the bank was looked at (nil = never).
--   LinkSend(name, words) -> true, or nil and why ("no link", "offline", "closed" = a boss fight, "long", "not sent"): 220 letters to the addon that listens
--                    on the linked phone of that name (version 25). LinkHear(fn): fn(name, words) hears them; ONE listener, nil = nobody any more. Not a
--                    letter of it is kept, and it reaches the player's linked phones only.
--   CodexBook() -> { names, met, seen, casts }: copies of the whole book of creatures (version 24; the Shell library takes it over once)
--   NodeSpots(map, node) -> { row, ... }, changed: what Nav remembers of herbs and veins, one flat row a spot and object (version 23; both arguments may be nil =
--                    all). A row = { map, x, y, node, name, picked, seen, empty, first, last, there, looks, chance, gap }, copies. API.md says what each is.
--   NodeSpotsChanged() -> that number alone: the same as last time = nothing new to ask for.
--   SoldFor(item, copper) -> the player sold one by hand for that much (Flipper counts a turn-in with it). true or false.
--   Parts(item)    -> what goes into one: { item, name, why = "made" | "turned in", who, where, prof, makes, parts = { { id, name, n, have, price, paid, farm } }, cost, buy },
--                    in copper; cost / buy = nil when a part has no price; nil = nobody knows (version 26). Since 27: every recipe the game has; an enchant = minus its spell;
--                    why = "swapped" (a vendor takes things for it), mine (you can make it, or saw it), a part's vendor = true (that price is a vendor's),
--                    a part's pct = the cheapest one up against its usual price, 100 = usual (TSM's; nil = nobody knows).
--   Goods()        -> { { id, name, mine }, ... }: everything it knows the parts of (version 26). Some 2200: the same table each time, only read it.
--   Stuff()        -> { [id] = { id, name, into = { made item, ... } } }: what things are made OF and what takes it (version 34). The same table each time, only read it.
--   Crafts()       -> { { id, name, prof, asks, want }, ... }: all anybody can make, what people ask for most first (version 28). The same table for a minute, only read it.
--   Learn(id)      -> how to get that recipe: { name, prof, spell, link, skill, known, other, scrolls, how, where, favor, have, need, rep, crate } (version 28; the fields: API.md).
--   Trade(prof)    -> your shop: { prof, link, made = { { id, name, short }, ... } }, most asked for first (version 29; "Enchanting" today, nil = not yours). link = the client's own,
--                    clickable; nil until that window was open once.
--   MyLines(since) -> the whispers YOU sent since then, oldest first: { { text, at, who, to = the line it answers or nil }, ... } (version 29). Out of Messages, on this PC only.
--   Asks(text, toMe) -> which enchants a line of chat asks for: { { id, short, known, guess }, ... }, {} = none (version 29). toMe = it was whispered to you.
--   Places(text) -> the towns a line of chat names, as it wrote them: { { name = "Undercity", word = "uc" }, ... }, {} = none (28 Dec 2026).
--                    guess = true: its words point there, but it may name some other thing ("WTB Fiery War Axe"). Never answer such a one unseen.
--   Seek(ids)      -> ok, how, n: look items up in the open auction window, TSM's or the game's (version 27). From a click. Buys nothing. how = "shut" | "click" |
--                    "none" when not ok; n = how many of them were looked for (the game's window takes one).
--   Consumes()     -> what your class and spec wants for a raid, the list's own order: { spec, guess, { group, kind, name, ids, need, have, on, left }, ... } (version 30).
--                    ids = the items that do, best first, then their cheaper versions; group = "flask" "elixir" "food" "weapon" "potion" "rune" "extra" "ammo"; kind = "buff" "fed"
--                    "weapon" "offhand" "bag" (what having it means); need = for a night; have = carried now; on = "on" "low" "off" "?" (the game will not say); left = seconds.
--                    guess = true: the game does not tell the spec yet. Answers with the Consumes app off too. nil = no list for this class.
--   Checked(spell) -> do you really know that recipe: { list = it is on the page read out of your own window, game = true | false | nil, what the client says now } (version 32).
--                    Only list AND game is a sure yes.
--   Parts(id).parts[i].bound = true: that part binds on pickup, so the maker brings it, never a customer (version 33).
--   Killers()      -> who has killed you, copies: { { name, class, race, level, guild, kills = they killed you, whole = how many of those were seen as they happened (the rest was carried over
--                    from your rivals' count), mine = you killed them, spell, place = the ones that came most often, first, last, mineLast, rival }, ... }; {} = nobody yet (version 35).
--                    Names of players: for this player's own eyes, never to be sent anywhere.
local API = { major = 1, version = 35 }
BiSToolsAPI = API

local function Party()
  local P = NS.Party
  if not (P and P.db) then return nil, "not ready" end
  local R = NS.Registry
  if R and R.Enabled and not R:Enabled("party") then return nil, "party tool off" end
  return P
end

-- whether the party tool can take invites now
function API.PartyReady()
  local P = Party()
  return P ~= nil
end

local function Entries(people)
  local out = {}
  for _, p in ipairs(type(people) == "table" and people or {}) do
    if type(p) == "string" and p ~= "" then
      out[#out + 1] = { name = p }
    elseif type(p) == "table" and type(p.name) == "string" and p.name ~= "" then
      out[#out + 1] = { name = p.name, class = p.class, classFile = p.classFile, rank = p.rank }
    end
  end
  return out
end

-- these people on the phone's Party app ("look it over, then SEND"): sorted by class, OUT beside
-- each. Whoever is with you already is shown as such, not invited.
-- Answers how many wait to be sent, or nil and why.
function API.InviteList(label, people)
  local P, why = Party()
  if not P then return nil, why end
  local all, here, go = Entries(people), { [P.Key(UnitName("player")) or "?"] = true }, 0
  for _, m in ipairs(P.Members()) do here[m.key] = true end
  for _, e in ipairs(all) do if not here[P.Key(e.name) or "?"] then go = go + 1 end end
  if go == 0 then return 0 end
  if not P.Leads() then return nil, "not leader" end
  local n = P.LookOver(function(w) w.people, w.label = all, type(label) == "string" and label or "invites" end, true)
  if not n then return nil, "phone off" end      -- (the caller asks them its own way)
  return n
end

-- one person, at once - the caller's click was the choice. Answers 1, or nil and why.
function API.InviteOne(name)
  local P, why = Party()
  if not P then return nil, why end
  if type(name) ~= "string" or name == "" then return nil, "no name" end
  if not P.Leads() then return nil, "not leader" end
  return P.InviteNames(P.db, { name }) > 0 and 1 or 0
end

-- is this name one of your rivals? (version 2). Read straight off the recap's rival list - never changed here.
function API.IsRival(name)
  local RC = NS.Recap
  if not (RC and RC.DB and RC.Rivals) then return nil, "not ready" end
  if type(name) ~= "string" or name == "" then return false end
  if issecretvalue then
    local ok, yes = pcall(issecretvalue, name)
    if not ok or yes then return false end
  end
  local ok, db = pcall(RC.DB)
  if not ok or type(db) ~= "table" then return nil, "not ready" end
  return RC.Rivals(db)[name] ~= nil
end

-- the rides from a map (version 3): read off the shared lib's clock - never changed here
function API.Rides(map)
  local RD = NS.Rides
  local lib = RD and RD.Lib()
  if not lib then return nil, "not ready" end
  if map == nil then map = RD.Map() end
  if type(map) ~= "number" then return {} end
  RD.Theirs()
  local out = {}
  for _, e in ipairs(lib:RidesAt(map)) do
    local s, sc = e.stop, e.sched
    out[#out + 1] = {
      id = s.id, name = s.name, ship = s.ship, kind = s.kind, to = s.toName,
      timed = sc ~= nil, docked = sc and sc.docked or false, left = sc and sc.left or nil,
      by = sc and sc.by or nil, via = sc and sc.via or nil, age = sc and sc.age or nil,
      sure = sc and RD.Confidence(sc, s) or nil,             -- 0-100: how likely the clock is still right
      line = lib:RideLine(s, sc),
    }
  end
  return out
end

-- what the ride card shows now (version 3): a copy of its lines, empty while it is hidden
function API.RideCard()
  local RD = NS.Rides
  local f = RD and RD.frame
  local out = {}
  local LV = NS.Live
  if LV and LV.ride then                                     -- (it is in the phone's pill)
    for i, e in ipairs(LV.rides) do out[i] = RD.Lib():RideLine(e.stop, RD.Lib():RideSched(e.stop)) end
    return out
  end
  if not (f and f:IsShown()) then return out end
  for _, row in ipairs(f.rows or {}) do
    if row:IsShown() then out[#out + 1] = row.say:GetText() end   -- a row of the card: its words
  end
  return out
end

-- the Codex (version 4): read off the book's own tables - copies, never the tables themselves
local function Codex()
  local C = NS.Codex
  if not (C and C.DB) then return nil end
  local ok, db = pcall(C.DB)
  if not ok or not db then return nil end
  return C
end

local function copy(t)
  if type(t) ~= "table" then return t end
  local out = {}
  for k, v in pairs(t) do out[k] = copy(v) end
  return out
end

function API.CodexCreature(npcId)
  local C = Codex()
  if not C then return nil, "not ready" end
  if type(npcId) ~= "number" then return nil, "unknown" end
  local ok, c = pcall(C.Creature, npcId)
  if not ok or not c then return nil, "unknown" end
  return copy(c)
end

function API.CodexDungeon(dungeonId)
  local C = Codex()
  if not C then return nil, "not ready" end
  local d = C.DATA and C.DATA.dungeons[dungeonId]
  if not d then return nil, "unknown" end
  return copy(d.list)
end

function API.CodexShow(npcId)
  local C = Codex()
  if not (C and C.UI) then return nil, "not ready" end
  local ok, done, why = pcall(C.UI.Show, npcId)
  if not ok then return nil, "not ready" end
  if not done then return nil, why or "unknown" end
  return true
end

--- The whole book as it stands (version 24), for the library that takes it over: { names, met, seen, casts }.
function API.CodexBook()
  local C = Codex()
  if not C then return nil, "not ready" end
  local db = C.DB()
  return { names = copy(db.names), met = copy(db.met), seen = copy(db.seen), casts = copy(db.casts) }
end

function API.CodexName(npcId)
  local C = Codex()
  if not C then return nil, "not ready" end
  local ok, name = pcall(C.Name, npcId)
  return ok and name or nil
end

-- the boss finder (version 5): read off its own tables - copies, never the tables themselves
function API.Bosses(mapId)
  local BF, D = NS.Bosses, NS.BossData
  if not (BF and D) then return nil, "not ready" end
  local here = BF.map
  mapId = mapId or here
  if not mapId then return nil, "not in a boss place" end
  local place = D[mapId]
  if not place then return nil, "unknown" end
  local out = { map = mapId, name = place.name, kind = place.kind, here = (mapId == here), bosses = {} }
  for _, e in ipairs(place.bosses) do
    local row = { id = e.id, name = e.name, group = e.group and true or false }
    if out.here then
      row.state = BF.State(e)
      row.mark = BF.mark and BF.mark[e.id] or nil
    end
    out.bosses[#out.bosses + 1] = row
  end
  return out
end

-- a boss's look by its name (version 6): the boss finder's own lookup, plain numbers only
function API.BossFace(name)
  local BF = NS.Bosses
  if type(name) ~= "string" or name == "" or not (BF and BF.NpcOf) then return nil end
  local ok, npc, display = pcall(BF.NpcOf, { name = name })
  if not ok then return nil end
  npc, display = tonumber(npc), tonumber(display)
  if not npc and not display then return nil end
  return npc, display
end

-- the XP tool's food, as its button would show it now (version 7): its own rule, never a second one
function API.FoodNow()
  local X, R = NS.XP, NS.Registry
  if not (X and X.ShowFood and X.db) then return nil, "not ready" end
  if R and R.Enabled and not R:Enabled("xp") then return nil, "xp tool off" end
  local ok, show = pcall(X.ShowFood, X.db)
  local item = X.pick
  if ok and show and type(item) == "number" and X.MayBeFood and X.MayBeFood(item) then return item end
  return nil, "not now"
end

-- YOUR PHONE RINGS (version 10): another addon's kind of job, with its own switch in the Jobs app and the one silence for all of them.
function API.JobSource(def)
  if not (NS.Jobs and NS.DB()) then return nil, "not ready" end
  if type(def) ~= "table" then return nil, "key and name" end
  local d = {}
  for k, v in pairs(def) do d[k] = v end
  if NS.Jobs.sources[d.key] and not NS.Jobs.sources[d.key].guest then return nil, "taken" end      -- (never over one of ours)
  d.guest = true
  return NS.Jobs.Source(d)
end
function API.Job(key, job)
  if not (NS.Jobs and NS.DB()) then return nil, "not ready" end
  local s = NS.Jobs.sources[key]
  if not (s and s.guest) then return nil, "no such source" end
  local j = {}
  for k, v in pairs(type(job) == "table" and job or {}) do j[k] = v end
  j.test = nil
  return NS.Jobs.Offer(key, j)
end

-- MESSAGES (version 11)
local function guest(list, def, fields)
  if not (NS.Engine and NS.DB()) then return nil, "not ready" end
  if type(def) ~= "table" or type(def.key) ~= "string" or def.key == "" then return nil, "key" end
  local d = { guest = true }
  for _, f in ipairs(fields) do d[f] = def[f] end
  for _, x in ipairs(list) do if x.key == d.key and not x.guest then return nil, "taken" end end      -- (never over one of ours)
  return d
end
function API.Reader(def)
  local d, why = guest(NS.Engine and NS.Engine.readers or {}, def, { "key", "read" })
  if not d then return nil, why end
  return NS.Engine.Reader(d)
end
function API.Doer(def)
  local d, why = guest(NS.Engine and NS.Engine.doers or {}, def, { "key", "kinds", "does" })
  if not d then return nil, why end
  d.order = 60                                               -- (after ours)
  return NS.Engine.Doer(d)
end
function API.Look(text, name)
  if not (NS.Engine and NS.DB()) then return nil, "not ready" end
  if type(text) ~= "string" then return {} end
  local out = {}
  for i, o in ipairs(NS.Engine.Look({ raw = text, name = type(name) == "string" and name or nil, from = "addon" })) do out[i] = { text = o.text, sub = o.sub, word = o.word, tip = o.tip, fn = o.fn } end
  return out
end
function API.NavTo(words)
  if not (NS.Nav and NS.DB()) then return nil, "not ready" end
  if not NS.Registry:Enabled("nav") then return nil, "off" end
  if type(words) ~= "string" or words == "" then return nil, "words" end
  NS.Nav.Words(words)
  return NS.DeckPages and NS.DeckPages.OpenApp("nav") and true or nil, "no phone"
end
function API.QuestsToHandIn()
  if not (NS.NavQuests and NS.DB()) then return nil, "not ready" end
  if not NS.Registry:Enabled("nav") then return nil, "off" end
  local out = {}
  for i, s in ipairs((NS.NavQuests.List())) do
    local p, quests = s.thing.spots[1], {}
    for j, t in ipairs(s.quests) do quests[j] = t end
    out[i] = { name = s.title, map = p.m, x = p.x, y = p.y, yards = p.d, quests = quests }
  end
  return out
end
function API.HandIn()
  local l, why = API.QuestsToHandIn()
  if not l then return nil, why end
  if not l[1] or NS.NavQuests.Round() == false then return nil, "none" end
  if NS.DeckPages then NS.DeckPages.OpenApp("nav") end
  return true
end
function API.MessageTo(name, words)
  local M = NS.Messages
  if not (M and NS.DB()) then return nil, "not ready" end
  if not NS.Registry:Enabled("messages") then return nil, "off" end
  if InCombatLockdown and InCombatLockdown() then return nil, "fight" end
  local key = M.Start(name)
  if not key then return nil, "name" end
  if type(words) == "string" and words ~= "" then M.draft[key] = words:sub(1, 2 * M.MOST) end
  return NS.DeckPages and NS.DeckPages.OpenApp("messages") and true or nil, "no phone"
end
--- (version 13) THE LIST UNDER THE PHONE'S BLACK PILL. A kind first, then its notes. Yours go in the list, never on a card, and only once the
--- player pressed ALLOW on your first one. Notice answers "list", "asked", or nil and why ("off" = they said no).
function API.NoticeKind(k) if not (NS.Notices and NS.DB()) then return nil, "not ready" end return NS.Notices.GuestKind(k) end
function API.Notice(key, n) if not (NS.Notices and NS.DB()) then return nil, "not ready" end return NS.Notices.Guest(key, n) end
function API.NoticeDone(key, id) if not (NS.Notices and NS.DB()) then return nil, "not ready" end return NS.Notices.GuestDone(key, id) end
--- (version 14) THE TOWN: a thing of yours to do in a town, on the Town page (never on its card). look() is asked while the player is in one.
function API.TownThing(key, def) if not (NS.Town and NS.DB()) then return nil, "not ready" end return NS.Town.Guest(key, def) end
--- What the phone found to do in this town: a list of { title, line, number }; nil outside of one.
function API.TownList()
  if not (NS.Town and NS.DB()) or not NS.Town.Here() then return nil end
  local out = {}
  for i, t in ipairs(NS.Town.List()) do out[i] = { title = t.title, line = t.line, number = t.number } end
  return out
end
--- (version 15) THE MAILBOX AND THE BANK: a button of yours on their pages while they are open. look() -> nil or { title, line, number, word, press }.
function API.MailThing(key, def) if not (NS.Mail and NS.DB()) then return nil, "not ready" end return NS.Mail.Guest(key, def) end
function API.BankThing(key, def) if not (NS.Bank and NS.DB()) then return nil, "not ready" end return NS.Bank.Guest(key, def) end
--- How much waits in this character's mailbox, at the last look: { at, mails, gold, coming, items, auction = gold of the auction
--- house waiting now (0 = there is some, how much nobody can say; nil = none known) }; nil = never seen.
function API.MailWaiting()
  local k = NS.Mail and NS.DB() and NS.Mail.DB().chars[NS.Mail.Me()]
  return k and { at = k.at, mails = k.n, gold = k.gold, coming = k.coming, items = k.items, auction = (NS.Mail.Waits()) } or nil
end
--- How many of an item lie in this character's bank, and when that was seen; nil = never.
function API.BankCount(item) if not (NS.Bank and NS.DB()) then return nil end return NS.Bank.Has(item) end
--- (version 16) THE PHONE'S WALLPAPER: one of yours in its list (Settings > Look), always with "from <your addon>" on it. true, or nil and why.
function API.Wallpaper(key, def) if not (NS.Walls and NS.DB()) then return nil, "not ready" end return NS.Walls.Guest(key, def) end
--- (version 20: `show` = something live on it, `sign` = its mark in the list.)
--- Is the phone locked (its wallpaper in front)? Your words on it are not in sight then.
function API.PhoneLocked() local T = rawget(_G, "BiSTheme") local D = T and T.Deck return D and D.Locked and D.Locked() and true or false end
--- (version 17) WHAT GOES ON, in the black pill: your own running thing (a timer, a queue, a way). def = { order (1 - 9: ours come first),
--- look = fn -> nil or { word, sub, short, ink, turn = fn -> radians, arrow | pic = file }, open = fn, tip = fn, app = "<def id>" }.
function API.Live(key, def)
  local T = rawget(_G, "BiSTheme")
  local D = T and T.Deck
  if not (D and D.Live and NS.DB() and NS.DeckPages.IsOn()) then return nil, "not ready" end
  if type(key) ~= "string" or key == "" or type(def) ~= "table" or type(def.look) ~= "function" then return nil, "words" end
  return D.Live{ id = "guest:" .. key, order = math.max(1, math.min(9, tonumber(def.order) or 5)), look = def.look, tip = def.tip, app = def.app,
    open = type(def.open) == "function" and def.open or not def.app and function() end or nil }
end
function API.LiveDone(key, last)
  local T = rawget(_G, "BiSTheme")
  local D = T and T.Deck
  return D and D.LiveDone and D.LiveDone("guest:" .. tostring(key), last) or false
end
--- (version 19) PHONE: ring somebody, who is on the line, the player's other accounts.
function API.Call(name)
  local C = NS.Call
  if not (C and NS.DB()) then return nil, "not ready" end
  name = NS.Wire.Name(name)
  if not name then return nil, "no name" end
  return C.Dial{ name = name }
end
function API.OnThePhone()
  local c = NS.Call and NS.Call.now
  if not c then return nil end
  return c.name, c.state == "talk" and "talking" or c.state == "join" and "connecting" or "ringing"
end
function API.LinkedPhones()
  if not (NS.Link and NS.DB()) then return {} end
  local out = {}
  for i, l in ipairs(NS.Link.List()) do out[i] = { name = l.name, here = l.here } end
  return out
end
--- (version 25) a line of your own between the two.
function API.LinkSend(name, words)
  if not (NS.Link and NS.DB()) then return nil, "not ready" end
  return NS.Link.Pass(name, words)
end
function API.LinkHear(fn)
  if not NS.Link then return nil, "not ready" end
  NS.Link.Hears(fn)
  return true
end
function API.MessageUnread() return NS.Messages and NS.DB() and (NS.Messages.Unread()) or 0 end

function API.PersonStatus(name)
  local M, St = NS.Messages, NS.Status
  if type(name) ~= "string" or not (M and St and NS.DB()) or not NS.Registry:Enabled("messages") then return nil end
  local key = M.Key(name)
  local p = M.Person(key)
  local code, place
  if p then code, place = St.Of(key, p) end
  if code then return St.IS[code][1], place end
end

function API.PersonFace(name)
  local M, Fc = NS.Messages, NS.Faces
  if type(name) ~= "string" or not (M and Fc and NS.DB()) or not NS.Registry:Enabled("messages") then return nil end
  local key = M.Key(name)
  local p = M.Person(key)
  return p and Fc.Top(key, p) or nil
end

function API.BGMarks()
  local B, R = NS.BG, NS.Registry
  if not B then return nil, "not ready" end
  if R and R.Enabled and not R:Enabled("bg") then return nil, "bg tool off" end
  local out = { inBG = (B.InBG and B.InBG()) and true or false, mvps = {}, healers = {} }
  for name, what in pairs(B.mvps or {}) do if type(name) == "string" and not name:find("^Player%-") then out.mvps[#out.mvps + 1] = { name = name, what = what } end end
  for name, rank in pairs(B.healers or {}) do if type(name) == "string" and not name:find("^Player%-") then out.healers[#out.healers + 1] = { name = name, rank = rank } end end
  table.sort(out.healers, function(a, b) return (a.rank or 9) < (b.rank or 9) end)
  local k = B.killer
  out.killer = type(k) == "table" and k.name or (type(k) == "string" and k) or nil
  return out
end

function API.Worth(item)
  local F = NS.Flipper
  item = tonumber(item)
  if not (F and item and NS.DB()) then return nil, "not ready" end
  local ok, w = pcall(F.Worth, item)
  return ok and w or nil
end
-- the intake (version 22): what the phone took in, for whoever thinks with it
for _, k in ipairs({ "Recipes", "Runs", "Farms", "Holding", "Parts", "Goods", "Stuff", "Seek", "Crafts", "Learn", "Trades", "Checked" }) do
  API[k] = function(what)
    if not (NS.Intake and NS.DB()) then return nil, "not ready" end
    if k == "Parts" or k == "Learn" or k == "Checked" then what = tonumber(what) elseif k ~= "Seek" then what = nil end
    local ok, a, b, c = pcall(NS.Intake[k], what)
    if ok then return a, b, c end
    return nil, "broke"
  end
end
function API.Killers()
  local RC = NS.Recap
  local ok, out = pcall(RC and RC.KillersCopy)
  if ok and type(out) == "table" then return out end
  return nil, "not ready"
end
function API.Trade(prof)
  if not (NS.Intake and NS.DB()) then return nil, "not ready" end
  local ok, t = pcall(NS.Intake.Trade, prof)
  if ok then return t end
  return nil, "broke"
end
function API.MyLines(since)
  local ok, t = pcall(NS.Messages and NS.Messages.Mine or error, tonumber(since) or 0)
  return ok and t or {}
end
function API.Asks(text, toMe)
  if not (NS.Intake and NS.DB()) then return nil, "not ready" end
  local ok, t = pcall(NS.Intake.Asks, text, toMe and true or false)
  if ok then return t end
  return nil, "broke"
end
function API.Places(text)
  if not (NS.Intake and NS.DB()) then return nil, "not ready" end
  local ok, t = pcall(NS.Intake.Places, text)
  if ok then return t end
  return nil, "broke"
end
-- what grew where (version 23): Nav's book of spots, read only
function API.NodeSpots(map, node)
  if not (NS.NavLuck and NS.DB()) then return nil, "not ready" end
  local ok, rows, now = pcall(NS.NavLuck.Rows, tonumber(map), tonumber(node))
  if ok then return rows, now end
  return nil, "broke"
end
-- your raid list (version 30): a copy, for the buttons somewhere else
function API.Consumes()
  local C, R = NS.Consumes, NS.Registry
  if not (C and R and NS.DB()) then return nil, "not ready" end
  local function read()
    local db = R:DBFor(R:Get("consumes"))
    local list = C.List(db)
    if not list then return nil, "no list" end
    local spec, how = C.Spec(db)
    local look, out = C.Look(db), { spec = spec, guess = how == "guess" }
    for i, row in ipairs(list) do
      local s, ids, seen, have = look[i] or {}, {}, {}, 0
      local function add(k)
        local id = C.Item(k)
        if id and not seen[id] then seen[id], ids[#ids + 1] = true, id have = have + C.Count(k) end
      end
      for _, k in ipairs(row[3]) do add(k) end
      for _, k in ipairs(C.Keys(row, true)) do add(k) end
      local _, name = C.Item(row[3][1])
      out[i] = { group = row[1], kind = row[2], name = row.label or name, ids = ids, need = C.Need(row), have = have, on = s.st or "?", left = s.left }
    end
    return out
  end
  local ok, t, why = pcall(read)
  if ok then return t, why end
  return nil, "broke"
end
function API.NodeSpotsChanged()
  if not (NS.NavLuck and NS.DB()) then return nil, "not ready" end
  return NS.NavLuck.Now()
end
function API.SoldFor(item, copper)
  local F = NS.Flipper
  item, copper = tonumber(item), tonumber(copper)
  if not (F and item and copper and NS.DB()) then return false end
  local ok, done = pcall(F.SoldFor, item, copper)
  return ok and done or false
end

-- the studio's shot list (version 9): a copy of the words, the stages' own functions
function API.StudioShots()
  if not (NS.DB() and NS.Proc and NS.Proc.db) then return nil, "not ready" end
  local ST = NS.Studio
  if not (ST and ST.Shots) then return nil, "not ready" end
  return ST.Shots()
end

function API.BossesShow()
  local BF, R = NS.Bosses, NS.Registry
  if not (BF and BF.db) then return nil, "not ready" end
  if R and R.Enabled and not R:Enabled("bosses") then return nil, "bosses tool off" end
  if InCombatLockdown and InCombatLockdown() then return nil, "in a fight" end
  return BF.Toggle(true) and true or nil, "could not open"
end
