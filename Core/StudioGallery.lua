--[[
  BiSTools :: Core/StudioGallery.lua - THE GALLERY OF BiS>OS (25 Dec 2026).

  Arn: "set up the studio to take really good photos of our bis OS". The phone, as big as it goes, in front of one of its own paintings out of
  focus, with a few words beside it. BiS Studio (private, _bisdev/studio) builds the set from `set = { art, head, sub, side, icon, brand }` and takes
  the whole of it; this file poses the phone. `/studio only gallery`, then `studio.py gallery` on the PC.

  EVERYTHING ON IT IS DRAWN BY THE REAL CODE. Where a page needs a real evening behind it (a trip, a dungeon run, a death) the page is handed pretend
  words of the same shape its app hands over (G.Pretend): only what the app can really say, in its own words. The people do not exist, all of
  one side. Nothing is saved, no switch is touched.
]]
local _, NS = ...
local ST = NS.Studio
local P = ST and ST.Phone
if not P then return end
local G = { RIGHT = { 0.735, 0.5 }, LEFT = { 0.265, 0.5 } }
ST.Gallery = G
local function deck() local T = rawget(_G, "BiSTheme") return T and T.Deck end
local function none() end
local function icon(id)
  local C = rawget(_G, "C_Item")
  local ok, tex = pcall(C and C.GetItemIconByID or error, id)
  return ok and tex or nil
end

G.CAST = {
  { "Brakka Emberhand", "SHAMAN", "Orc3", "f", 60, true, "hey, you an enchanter?", ">Yes, what do you need?", "can you do 10 agi on gloves? i have the mats" },
  { "Tahu Longmeadow", "WARRIOR", "Tauren2", "a", 720, true, "can you get me some candles for tonight?" },
  { "Mortis Wick", "MAGE", "Scourge2", nil, 11000, nil, ">omw" },
  { "Zuljen Tidecaller", "PRIEST", "Troll3", nil, 90000, true, "ty for the ankhs!" },
}
--- The tools a phone in use has on: read as on for the picture, never switched.
G.ON = {}
for w in ("nav messages jobs calls gold consumes bosses recap town mail bank recipes flipper pvp farm rides shop rivals codex sounds"):gmatch("%S+") do G.ON[w] = true end
--- A zeppelin nobody real timed (the live card would show a guildmate's name).
G.RIDE = { kind = "zeppelin", to = "Grom'gol", name = "Grom'gol", timed = true, left = 97, sure = 96, by = "Tahu Longmeadow" }
--- Before every picture (25 Dec, the first run had a red "1", a guildmate's name and six other addons on it): nothing that waits for you, nobody
--- real on a card, on home only what comes with BiS>OS.
function G.Clean()
  local D = deck()
  if D.ring then D.RingFight(true) end                     -- (a real card was up for ten seconds, 31 Dec: nine pictures were not taken. Away with it, as in a fight)
  ST.Swap(D, "notes", {})
  ST.Swap(NS.DeckPages, "Rides", function() return { G.RIDE } end)
  if NS.Live then ST.Swap(NS.Live, "Ride", function() return false end) end      -- (a real zeppelin at its dock put its seconds into the pill of five pictures)
  for _, d in pairs(D.defs) do if d.owner ~= "BiSTools" and d.owner ~= "BiSDeck" and not d.hidden then ST.Swap(d, "hidden", true) end end
  if D.Light then D.Light() ST.shown[#ST.shown + 1] = { f = UIParent, was = true, back = function() D.Light() end } end
end
--- What the shop says to Brakka's line, as it says it when you know the enchant (a studio character knows none, and has not loaded its name).
G.OFFER = { key = "shop/enchant:20012", by = "shop", text = "Gloves Greater Agility", sub = "Wants an enchant", word = "SHOP", press = none }
local function people()
  local M = NS.Messages
  P.People(true, G.CAST)
  if M then ST.Swap(M, "Offered", function(p) return p.name == G.CAST[1][1] and { [p.lines[#p.lines]] = { G.OFFER } } or {} end) end
end
function G.On()
  local R = NS.Registry
  local real = ST.Real(R, "Enabled")
  ST.Swap(R, "Enabled", function(self, key) if G.ON[key] then return true end return real(self, key) end)
end

--- An app's page with these words in place of its own (false = without that part).
function G.Pretend(id, words)
  local D = deck()
  local d = D and D.defs[id]
  if not (d and type(d.page) == "table") then return nil, "no such app" end
  local page = {}
  for k, v in pairs(ST.Real(d, "page")) do page[k] = v end
  page.tour, page.fight, page.text = nil, nil, nil         -- (`text`: "Nothing has killed you" stood over five hits, 25 Dec)
  for k, v in pairs(words) do
    if v == false then page[k] = nil else page[k] = function() return v end end
  end
  ST.Swap(d, "page", page)
  ST.Swap(d, "tab", 1)
  ST.Swap(d, "errors", nil)
  return d
end

G.NAV = {
  kicker = "ON THE WAY", find = false, rows = {}, say = false, bar = { text = "Blood of Heroes", right = "412 yd", ink = "accent" },
  boxes = { { "ARRIVE", "42 s", "gold" }, { "STOP", "3 of 12", "ink" }, { "GOT", "4", "good" }, { "EMPTY", "2", "dim" } },
  big = { word = "NOTHING THERE", fn = none },
  keys = { { word = "HUD OFF", fn = none }, { word = "REVERSE", fn = none }, { word = "MAP", fn = none }, { word = "END", fn = none } },
}
function G.NavHero()
  return { art = "nav", share = 0.55, file = "Interface\\AddOns\\BiSTools\\Media\\NavArrow", ink = "accent", big = "412 yd", small = "Blood of Heroes",
    turn = function() return 0.5 end, look = { file = (NS.NavModels or {})[176213] } }
end
-- (a run's rows as Apps/Gold.lua writes them; the sums add up: 34 + 28 + 4 + 3 = 69, and 69 a run every 34 minutes = 122 an hour)
function G.Gold()
  local function skip() return { word = "SKIP", fn = none } end
  return {
    kicker = "IN STRATHOLME", boxes = { { "GOLD/HR", "122g", "gold" }, { "THIS RUN", "69g", "ink" }, { "HOUR", "2/5", "ink" } },
    rows = {
      { head = true, text = "Gold an hour", right = "Stratholme", card = "hour" },
      { text = "122g an hour", ink = "gold", sub = "69g a run  \194\183  34:00 each  \194\183  4 runs", card = "hour" },
      { head = true, text = "This run  \194\183  31:12", right = "69g", card = "run", cardInk = "gold" },
      { text = "Large Brilliant Shard x4", right = "34g", pic = icon(14344), tint = "rare", sub = "blue  \194\183  auction  8g 50s each", ink = "ink", card = "run" },
      { text = "Righteous Orb x2", right = "28g", pic = icon(12811), tint = "uncommon", sub = "green  \194\183  auction  14g each", ink = "ink", card = "run" },
      { text = "Runecloth x40", right = "4g", pic = icon(14047), sub = "auction  10s each", ink = "ink", card = "run" },
      { text = "looted coin", right = "3g", ink = "ink2", card = "run" },
      { head = true, text = "Best farm", right = "gold an hour", card = "farm" },
      { text = "1  Stratholme", right = "122g", ink = "good", sub = "69g a run  \194\183  34:00  \194\183  4 runs", act = skip(), card = "farm" },
      { text = "2  Scholomance", right = "96g", ink = "ink", sub = "61g a run  \194\183  38:00  \194\183  2 runs", act = skip(), card = "farm" },
    },
    say = false, big = false, keys = {},
  }
end
G.DEATH = {
  title = "Edwin VanCleef", kicker = "The Deadmines, 21:14", tabs = { "HITS", "WHO" },
  boxes = { { "DAMAGE", 1184, "warn" }, { "SECONDS", "4.2", "ink" }, { "HITS", 5, "ink2" }, { "HEALTH", 1122, "good" } },
  hero = { art = "model", creature = 639, big = "Edwin VanCleef", small = "killing blow: melee 214" },
  rows = {
    { mark = "x", text = "melee - Edwin VanCleef", right = "214", ink = "warn", tint = "warn", sub = "the killing blow, you had 160" },
    { mark = "2", text = "melee - Defias Blackguard", right = "118", ink = "ink2", sub = "0.8 s before, you had 278" },
    { mark = "3", text = "melee - Edwin VanCleef", right = "402", ink = "gold", sub = "1.9 s before, you had 680" },
    { mark = "4", text = "melee - Defias Blackguard", right = "121", ink = "ink2", sub = "2.7 s before, you had 801" },
    { mark = "5", text = "melee - Edwin VanCleef", right = "329", ink = "ink2", sub = "4.2 s before, you had 1122" },
  },
  say = false, big = false, keys = {},
}

local function open(o) o = o or {} o.at, o.theme, o.mode = o.at or G.RIGHT, o.theme or "glass", o.mode or "dark" return o end
local function app(id, words, o)
  G.On()
  local d, why = G.Pretend(id, words)
  if not d then return nil, why end
  return P.Stand(id, open(o))
end
--- A stage of Studio.lua's own (the consumes, the bosses), then the phone on its place.
local function posed(stage, o)
  G.On()
  local f, why = P.Stand("home", open(o))
  if not f then return nil, why end
  f, why = stage()
  if not f then return nil, why end
  local D = deck()
  local st = D.Store()
  st.scale, st.mine, st.theme, st.mode, st.portrait = P.BIG, nil, "glass", "dark", { h = P.TALL }
  D.dayNow = nil
  D.Skin()
  P.Put(o and o.at or G.RIGHT)
  return D.frame
end
--- Apps out beside the phone: { id, kind, { x, y } } each.
local function out(list)
  local D = deck()
  for _, x in ipairs(list) do
    if not D.WinOut(x[1], nil, x[2]) then return nil, "it does not come out: " .. x[1] end
    D.Wins()[x[1]].pos = P.Spot(x[3])
    local s = D.winSurfs[x[1]]
    P.After(function() if s then s.frame:Hide() end D.WinsWake() end)
  end
  D.WinsPlace()
  return true
end

G.TYPED = "make the phone bigger"
-- { name, class, killed you, you them, seconds ago, where }: nobody real
G.KILLERS = { { "Kestra Dawnmere", "DRUID", 6, 4, 5400, "Ashenvale" }, { "Thalgrim Stonebrow", "WARRIOR", 4, 1, 90000, "Arathi Basin" }, { "Oswin Hale", "PALADIN", 3, 0, 190000, "Hillsbrad Foothills" },
  { "Wilma Thorne", "HUNTER", 2, 3, 400000, "Stranglethorn Vale" }, { "Dorrin Ashby", "ROGUE", 2, 0, 700000, "Blackrock Mountain" }, { "Orla Finch", "MAGE", 1, 1, 900000, "Warsong Gulch" } }

function G.Shots()
  local D = deck()
  local list = {}
  if not (D and D.defs and D.Show and NS.DeckPages and NS.DeckPages.IsOn()) then return list end
  local function add(id, art, head, sub, caption, stage, wait, side)
    list[#list + 1] = { id = "gallery-" .. id, title = head, caption = caption, files = { "Core/StudioGallery.lua" }, wait = wait or P.WAIT, Stage = function() G.Clean() local f, why = stage() ST.Swap(D, "Ring", function() return nil, "a picture" end) return f, why end, Clear = ST.Clear,
      set = { art = art, head = head, sub = sub, side = side, brand = NS.NAME, icon = "Interface\\AddOns\\BiSTools\\Media\\OSBig" } }
  end
  add("01-home", "road", "A phone in your game", "Whispers, the way to anything, gold, bosses, what killed you. One place for all of it.",
    "BiS>OS: a phone in your game. Every app is a word on its home page, and the page behind it is glass over your wallpaper.",
    function() G.On() P.People(nil, G.CAST) return P.Stand("home", open{ wall = "road", theme = "wall" }) end)
  add("02-lock", "fire", "It locks", "Two quick clicks and it is a painting with the time on it. There are 83.",
    "Two quick clicks on the bar at its foot lock the phone. 83 wallpapers were painted for it; some are open, most you earn by playing.",
    function() return P.Locked(open{ wall = "fire", at = G.LEFT }) end, nil, "right")
  add("03-messages", "camp", "Every whisper, by person", "Their face, how they are, and a button for what they ask.",
    "Messages: every whisper by person. When somebody asks for something the phone knows, there is a button for it.",
    function() G.On() people() return P.Stand("BiSTools:tool-messages", open()) end, P.HEADS)
  add("04-nav", "road", "Type it, and go", "The arrow, the distance, and what to look for. Farming? It goes round the whole loop.",
    "Nav: type what you want and the phone takes you there. Farming, it makes a loop and moves on when a spot is empty.",
    function() local w = {} for k, v in pairs(G.NAV) do w[k] = v end w.hero = G.NavHero() return app("BiSTools:tool-nav", w, { at = G.LEFT }) end, P.HEADS, "right")
  add("05-jobs", "orc", "Your guild needs a healer", "The phone rings. ACCEPT whispers them, IGNORE and it is gone.",
    "Jobs: somebody in guild chat needs what you are, and your phone rings.",
    function() G.On() return P.Card(open{ kind = "jobs", head = "Guild job", title = "Scholomance", need = "needs a healer", note = "Your last four took 52 min", yes = { word = "ACCEPT", fn = none }, no = { word = "IGNORE", fn = none } }) end)
  add("06-gold", "hoard", "What was that run worth?", "Everything you picked up at auction prices, your gold an hour, and the best place to farm.",
    "Gold: what a dungeon run was worth, your gold an hour there, and the best place to farm.",
    function() return app("BiSTools:tool-gold", G.Gold(), { at = G.LEFT }) end, nil, "right")
  add("07-consumes", "herbs", "Ready for the raid", "What you have on, what is missing, and one press to use it.",
    "Consumes: your raid consumables for your class and spec. On you, missing or running low, and one press uses them.",
    function() return posed(function() 
      local C = NS.Consumes
      ST.Swap(C, "ClassToken", function() return "SHAMAN" end)
      return ST.Consumes("eat") end) end, ST.CONSUMES_WAIT)
  add("08-bosses", "snow", "Every boss, marked", "Who is next, who is down, and a key that finds the next one.",
    "Bosses, half way through the Deadmines: the next boss in 3D, every boss in order with its raid mark, the ones already down ticked off.",
    function() return posed(function() return ST.BossesDeck() end, { at = G.LEFT }) end, ST.WAIT, "right")
  add("09-recap", "fire", "What killed you", "Every hit, newest first, and who it came from.",
    "Recap: the hits that killed you, newest first, with what you had left before each.",
    function() return app("BiSTools:tool-recap", G.DEATH) end, ST.WAIT)
  add("10-windows", "ship", "Take an app out", "As a second phone, just enough room, or one line on a bar.",
    "Any app can leave the phone: a phone of its own, a window just big enough, or a bar with one line.",
    function()
      G.On()
      people()
      local w = {} for k, v in pairs(G.NAV) do w[k] = v end w.hero = G.NavHero()
      G.Pretend("BiSTools:tool-nav", w)
      G.Pretend("BiSTools:tool-gold", G.Gold())
      local f, why = P.Stand("home", open{ at = { 0.87, 0.5 }, scale = 1.45 })
      if not f then return nil, why end
      local fine, no = out{ { "BiSTools:tool-messages", "phone", { 0.655, 0.5 } }, { "BiSTools:tool-nav", "bar", { 0.44, 0.86 } } }
      if not fine then return nil, no end
      return f
    end, P.HEADS)
  add("11-store", "fly", "Only the apps you want", "Say what you are and what you like. Each one says what other players get to see.",
    "The store: what fits you, every app there is, and for each one what it needs and what other players get to see through it.",
    function()                                               -- (somebody who has only begun; the look into Messages has people of its own in it)
      ST.Swap(NS.Registry, "Enabled", function(_, key) return key == "deck" or key == "town" or key == "rides" end)
      return P.Store(1, open{ at = G.LEFT, cast = G.CAST, shop = { ready = true, role = "heal", wants = { people = true } } }) end, P.HEADS, "right")
  add("12-search", "camp", "Say it, and it finds it", "An app, a place, a setting. Whatever its real name is.",
    "The search line: write what you want in your own words and it offers what you may mean, apps, places, commands and settings.",
    function()
      G.On()
      local f, why = P.Stand("home", open())
      if not f then return nil, why end
      if not D.FindHome then return nil, "no search line in this kit" end
      ST.Swap(D, "appFind", G.TYPED)
      P.After(function() D.appFind = nil D.Dirty(true) D.FindRest() end)
      D.Dirty(true)
      return f
    end)
  add("13-killers", "orc", "Who killed you, how often", "One press and they are your rival. Your phone tells you when they are near.",
    "Everybody who has killed you: how often, where and how long ago, and what you gave back. One press makes them a rival.",
    function()
      local RC = NS.Recap
      local db, at = ST.Over(ST.Real(RC, "DB")(), { killers = {}, rivals = {} }), (GetServerTime and GetServerTime()) or time()
      for i, k in ipairs(G.KILLERS) do
        local name, class, theirs, mine, ago, where = unpack(k)
        db.killers[name] = { class = class, kills = theirs, n = theirs, mine = mine, last = at - ago, first = at - ago * 9, places = { [where] = theirs }, guid = "Player-0-" .. i }
      end
      db.rivals[G.KILLERS[1][1]] = { class = G.KILLERS[1][2], kills = G.KILLERS[1][3] }
      ST.Swap(RC, "DB", function() return db end)
      ST.Swap(RC, "killerOf", nil) ST.Swap(RC, "killerList", nil)
      local d = D.defs["BiSTools:tool-rivals"]
      if not d then return nil, "no such app" end
      G.On()
      ST.Swap(d, "tab", 4)
      return P.Stand(d.id, open{ at = G.LEFT })
    end, nil, "right")
  add("14-cards", "totems", "After the battleground", "Three cards a side, and one for the best of all. Vote for who carried you.",
    "After a battleground: the best three of each side as cards, and one big one for the player who did the most.",
    function()
      local MC, d = NS.MatchCards, D.defs["BiSTools:tool-bg"]
      if not (MC and d) then return nil, "no match cards" end
      G.On()
      local m = MC.Pretend()
      if not MC.Deal(m) then return nil, "the cards were not dealt" end
      m.spun, m.pretend = true, true
      ST.Swap(MC, "last", m) ST.Swap(MC, "mine", nil)
      ST.Swap(d, "tab", 3)
      return P.Stand(d.id, open())
    end, P.HEADS)
  return list
end
