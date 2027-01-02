-- BiSTools / Tools / Walls.lua - THE PHONE'S WALLPAPERS (NS.Walls, 23 Dec 2026). Arn: "we paint some cool wallpapers, maybe we paint some from
-- achievements like explorer"; picked: they are EARNED. The kit (BiSTheme's DeckWall.lua) draws them and locks the phone; the pictures' numbers are
-- WallData.lua (made by dev/wallart.py). Here: which ones there are, what earns them, the word when you earn one, and the door for other addons.
-- LEAN: a look at login, at a loading screen and when the game says you earned an achievement; nothing in between.
local ADDON, NS = ...
local R = NS.Registry
local WL = { LOOK = 6, AV_WINS = 100, ONYXIA = 684, ONYXIA2 = 64030, EXPLORER = { 64015, 62382 }, MOST = 6 }      -- (LOOK = s after a loading screen; MOST = wallpapers one other addon may bring)
NS.Walls = WL
WL.DIR = "Interface\\AddOns\\" .. ADDON .. "\\Media\\Walls\\"

local function plain(v) if v == nil or (issecretvalue and issecretvalue(v)) then return nil end return v end
local function G(n) return rawget(_G, n) end
local function ask(fn, ...) if type(fn) ~= "function" then return nil end local ok, v = pcall(fn, ...) return ok and plain(v) or nil end
local function deck() local T = G("BiSTheme") local D = T and T.Deck return D and D.Wall and D or nil end
function WL.DB()
  local d = NS.DB()
  if not d then return nil end
  d.walls = type(d.walls) == "table" and d.walls or {}
  return d.walls
end
--- Did you earn this achievement? (one the client does not know = no)
function WL.Earned(id)
  local f = G("GetAchievementInfo")
  if type(f) ~= "function" then return false end
  local t = { pcall(f, id) }
  return t[1] and plain(t[5]) == true or false
end

-- WHAT EARNS EACH ONE. Open from the start: the road, the campfire, your face, pop art.
WL.RULES = {
  ship = { how = "One ride on a zeppelin or boat", got = function() local db = WL.DB() return db and db.ride == true or false end },
  dragon = { how = "Conqueror of the Lair", got = function() return WL.Earned(WL.ONYXIA) or WL.Earned(WL.ONYXIA2) end },
  orc = { how = "100 wins in Alterac Valley", got = function()
    local n = NS.PvP and NS.PvP.Stat(NS.PvP.STATS.av[2]) or 0
    if n >= WL.AV_WINS then return true end
    return false, n .. " of " .. WL.AV_WINS
  end },
  explorer = { how = "The achievement Explorer", got = function() for _, id in ipairs(WL.EXPLORER) do if WL.Earned(id) then return true end end return false end },
}
for k, r in pairs(NS.WallEarn.RULES) do WL.RULES[k] = r end
-- (a heap of everything you took apart, and you on it: Processing.lua says what lies in it)
WL.RULES.hoard = { how = "100 dusts, essences and shards", got = function() if NS.Proc then return NS.Proc.HeapGot() end return false end, heap = function(fresh) return NS.Proc and NS.Proc.Heap(fresh) end }
for k, r in pairs(NS.WallShow.RULES) do WL.RULES[k] = r end      -- (the three that show something live)
-- (the order in the list: what grows, one a class, the rest)
WL.ORDER = { "ship", "dragon", "orc", "explorer", "hoard", "departures", "lastkill", "wanted", "totems", "stances", "shaman", "paladin", "warlock", "druid", "mage", "priest", "warrior", "rogue", "hunter",
  "bigfish", "water", "lotus", "herbs", "mine", "feast", "craft", "dust", "rez", "buff", "heal", "hug", "camp", "fly", "ghost", "forms", "demons",
  "pherb", "pmine", "pleather", "pench", "psmith", "palch", "ptail", "peng", "pcook", "pfish", "hk", "kb", "flag", "base", "tower", "snow", "canoe", "noman", "duel", "dead",
  "sixty", "mount", "epic", "exalt", "spelunk", "eye", "rag", "flagone", "chain" }
WL.asked = {}
--- Is this one earned? Once earned it is yours on every character. The game is asked at most every few seconds.
function WL.Got(key)
  local db, r, c = WL.DB(), WL.RULES[key], WL.asked[key]
  if db and type(db.had) == "table" and db.had[key] and not r.parts then return true end
  local t = GetTime()
  if not c or t - c.at >= NS.WallEarn.ASK or t < c.at then
    local yes, far = r.got()
    c = { at = t, yes = yes, far = far }
    WL.asked[key] = c
  end
  return c.yes, c.far
end

local function add(w, o)
  local key = o and o.key or w.key
  local r = WL.RULES[key]
  local d = { dir = WL.DIR, got = r and function() return WL.Got(key) end, how = r and r.how, hint = r and r.hint, has = r and r.has, heap = r and r.heap, show = r and r.show, sign = r and r.sign }
  for k, v in pairs(w) do d[k] = v end
  for k, v in pairs(o or {}) do d[k] = v end
  deck().Wall(d)
end
-- (three that show something live stand on a painting another one has: the ship, the wall of the dead, and for the boss one that fits his dungeon)
WL.LIVE = {
  departures = function(by) add(by.ship, { key = "departures", name = "Departures" }) end,
  wanted = function(by) add(by.dead, { key = "wanted", name = "Wanted", clock = "top", layers = { by.dead.layers[1], "clock" } }) end,
  lastkill = function(by) WL.room = NS.WallShow.Scene() local w = by[WL.room] add(w, { key = "lastkill", name = "Last kill", clock = "top", layers = { w.layers[1], "clock" } }) end,
}
--- Another boss: he stands where he died.
function WL.LastKill()
  local at = NS.WallShow.Scene()
  if WL.room == at then return false end
  WL.LIVE.lastkill(WL.by)
  return true
end
--- The fourteen ranks of your own side: the game's rank icon at the foot, its title under it. Asked again when you are in the world: while the
--- game loads it may not know your side yet. Handed in only when something is different.
function WL.Ranks()
  local side = ask(UnitFactionGroup, "player") == "Alliance" and "Alliance" or "Horde"
  local is = {}
  for _, w in ipairs(deck().walls) do is[w.key] = w end
  for _, w in ipairs(NS.WallData) do
    local key = w.rank and "rank" .. w.rank
    local name = w.side == side and (NS.WallEarn.RankName(w.rank, side) or w.name)
    if name and not (is[key] and is[key].side == side and is[key].name == name) then
      add(w, { key = key, name = name, badge = ("Interface\\PvPRankBadges\\PvPRank%02d"):format(w.rank) })
    end
  end
end
function WL.Start()
  local D = deck()
  if not D or WL.on then return WL.on or false end
  WL.on = true
  D.WallCorner(WL.DIR .. "corner", WL.DIR .. "mask")
  local by = {}
  WL.by = by
  for _, w in ipairs(NS.WallData) do by[w.key] = w end
  add(by.road)
  add(by.fire)
  add(by.road, { key = "self", name = "Your face", face = true, layers = { by.road.layers[1], "clock" } })
  add(by.dragon, { key = "pop", name = "Pop art", c = { "2a1033", "7a2f6a", "ffd23f" }, pop = true, clock = "mid", layers = { "clock" } })
  WL.Ranks()
  for _, k in ipairs(WL.ORDER) do if WL.LIVE[k] then WL.LIVE[k](by) elseif by[k] then add(by[k]) end end
  return true
end

WL.EACH = 3                                                  -- more at once = one note for all of them
--- The ones you have now; one you did not have at the last look = a word about it (the very first look only learns them).
function WL.Look()
  local D, db = deck(), WL.DB()
  if not (D and db and WL.on) then return end
  local C = G("LibBiSComm")
  if C and C.riding then db.ride = true end
  WL.asked = {}
  local first = type(db.had) ~= "table"
  local had = first and {} or db.had
  local news = {}
  for _, w in ipairs(D.walls) do
    local new, part
    -- (asked of the rule itself, never through the phone's D.WallGot: for a picture that one says yes to all, and this is kept for good)
    if w.got and ask(w.got) and not had[w.key] then had[w.key], new = true, true end
    -- (a painting that grows: a word for a new part)
    local r = WL.RULES[w.key]
    if r and r.parts and not w.from then
      local n = 0
      for i = 1, #NS.WallEarn.PARTS[r.parts] do
        if r.has(i) then
          n = n + 1
          local id = w.key .. "#" .. i
          if not had[id] then had[id] = true if n > 1 then part = NS.WallEarn.PartName(r.parts, i) end end
        end
      end
    end
    if not first and (new or part) then news[#news + 1] = { w = w, new = new, part = part } end      -- (one word a painting)
  end
  D.WallPicked = D.NotifyDone                                -- (put on any other way - the list, a right-click - its note is over too)
  if D.Notify and #news > WL.EACH then
    -- (the first evening of an update: Arn's list had eleven of them, 24 Dec - "need a clear all")
    D.Notify{ kind = "wall", id = "many", title = #news .. " new wallpapers", line = news[1].w.name .. ", " .. news[2].w.name .. " ...", look = { news[1].w.key .. #news },
      once = true, yes = { word = "SEE", fn = function() return D.Gallery(true) end } }
  elseif D.Notify then
    for _, x in ipairs(news) do
      D.Notify{ kind = "wall", id = x.w.key, title = x.new and "New wallpaper" or "Your painting grew", line = x.w.name .. (x.new and "" or ": " .. x.part), look = { x.w.key .. (x.part or "") },
        once = true, yes = { word = "PUT IT ON", fn = function() if not D.SetWall(x.w.key) then return false end D.Lock() end } }
    end
  end
  db.had = had
  D.WallWear()
end
function WL.On() return R:Get("deck") and R:Enabled("deck") and WL.on or false end
function WL.Soon() if WL.due then return end WL.due = true C_Timer.After(WL.LOOK, function() WL.due = nil if WL.On() then WL.Look() end end) end

--- Another addon's wallpaper (API.lua Wallpaper): always with "from <its name>" on it. true, or nil and why.
WL.guests = {}
function WL.Guest(key, def)
  local D = deck()
  if not D then return nil, "no phone" end
  if type(key) ~= "string" or key == "" or type(def) ~= "table" or type(def.from) ~= "string" or def.from == "" then return nil, "words" end
  local n = WL.guests[def.from] or {}
  local many = 0
  for _ in pairs(n) do many = many + 1 end
  if not n[key] and many >= WL.MOST then return nil, "too many" end
  local d = {}
  for _, k in ipairs({ "name", "c", "dir", "layers", "glass", "small", "clock", "face", "got", "how", "hint", "has", "badge", "heap", "show", "sign", "from" }) do d[k] = def[k] end
  d.key = "guest:" .. def.from .. ":" .. key
  local ok, why = D.Wall(d)
  if not ok then return nil, why end
  n[key], WL.guests[def.from] = true, n
  return true
end

--- `/bist deck lock`, `/bist deck wall [name]`
function WL.Slash(word)
  local D = deck()
  if not D then return NS.Print("wallpaper: the kit did not load") end
  local names = {}
  for _, w in ipairs(D.walls) do
    if word ~= "" and w.name:lower():find(word:lower(), 1, true) then
      if D.SetWall(w.key) then return NS.Print("wallpaper: %s", w.name) end
      return NS.Print("wallpaper: %s is not yours yet - %s", w.name, w.hint or w.how or "not in a fight")
    end
    names[#names + 1] = w.name
  end
  NS.Print("wallpapers: %s", table.concat(names, ", "))
end

WL.ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "ACHIEVEMENT_EARNED" }) do pcall(WL.ev.RegisterEvent, WL.ev, e) end
WL.ev:SetScript("OnEvent", function()
  if not NS.DB() or not (R:Get("deck") and R:Enabled("deck")) then return end
  if WL.on then WL.Ranks() WL.LastKill() end                 -- (what was kept is only known now: his room too)
  WL.Soon()
end)
WL.Start()                                                   -- (in the list before the phone is drawn for the first time)
