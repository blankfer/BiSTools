-- BiSTools / Tools / Walls.lua - THE PHONE'S WALLPAPERS (NS.Walls, 23 Dec 2026). Arn: "we paint some cool wallpapers, maybe we paint some from
-- achievements like explorer"; picked: they are EARNED. The kit (BiSTheme's DeckWall.lua) draws them and locks the phone; the pictures' numbers are
-- WallData.lua (made by dev/wallart.py). Here: which ones there are, what earns them, the word when you earn one, and the door for other addons.
-- LEAN: a look at login, at a loading screen and when the game says you earned an achievement; nothing in between.
local ADDON, NS = ...
local R = NS.Registry
local WL = { LOOK = 6, AV_WINS = 100, ONYXIA = 684, EXPLORER = { 64015, 62382 }, MOST = 6 }      -- (LOOK = s after a loading screen; MOST = wallpapers one other addon may bring)
NS.Walls = WL
WL.DIR = "Interface\\AddOns\\" .. ADDON .. "\\Media\\Walls\\"

local function plain(v) if v == nil or (issecretvalue and issecretvalue(v)) then return nil end return v end
local function G(n) return rawget(_G, n) end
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
  dragon = { how = "Conqueror of the Lair", got = function() return WL.Earned(WL.ONYXIA) end },
  orc = { how = "100 wins in Alterac Valley", got = function()
    local n = NS.PvP and NS.PvP.Stat(NS.PvP.STATS.av[2]) or 0
    if n >= WL.AV_WINS then return true end
    return false, n .. " of " .. WL.AV_WINS
  end },
  explorer = { how = "The achievement Explorer", got = function() for _, id in ipairs(WL.EXPLORER) do if WL.Earned(id) then return true end end return false end },
}

function WL.Start()
  local D = deck()
  if not D or WL.on then return WL.on or false end
  WL.on = true
  D.WallCorner(WL.DIR .. "corner", WL.DIR .. "mask")
  local by = {}
  for _, w in ipairs(NS.WallData) do by[w.key] = w end
  local function add(w, o)
    local r = WL.RULES[o and o.key or w.key]
    local d = { dir = WL.DIR, got = r and r.got, how = r and r.how }
    for k, v in pairs(w) do d[k] = v end
    for k, v in pairs(o or {}) do d[k] = v end
    D.Wall(d)
  end
  add(by.road)
  add(by.fire)
  add(by.road, { key = "self", name = "Your face", face = true, layers = { by.road.layers[1], "clock" } })
  add(by.dragon, { key = "pop", name = "Pop art", c = { "2a1033", "7a2f6a", "ffd23f" }, pop = true, clock = "mid", layers = { "clock" } })
  for _, k in ipairs({ "ship", "dragon", "orc", "explorer" }) do add(by[k]) end
  return true
end

--- The ones you have now; one you did not have at the last look = a word about it (the very first look only learns them).
function WL.Look()
  local D, db = deck(), WL.DB()
  if not (D and db and WL.on) then return end
  local C = G("LibBiSComm")
  if C and C.riding then db.ride = true end
  local first = type(db.had) ~= "table"
  local had = first and {} or db.had
  for _, w in ipairs(D.walls) do
    if w.got and D.WallGot(w) and not had[w.key] then
      had[w.key] = true
      if not first and D.Notify then
        D.Notify{ kind = "wall", id = w.key, title = "New wallpaper", line = w.name, look = { w.key }, yes = { word = "PUT IT ON", fn = function() D.SetWall(w.key) D.Lock() end } }
      end
    end
  end
  db.had = had
  D.WallWear()
end
local function soon() if WL.due then return end WL.due = true C_Timer.After(WL.LOOK, function() WL.due = nil WL.Look() end) end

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
  for _, k in ipairs({ "name", "c", "dir", "layers", "glass", "clock", "face", "got", "how", "from" }) do d[k] = def[k] end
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
      return NS.Print("wallpaper: %s is not yours yet - %s", w.name, w.how or "not in a fight")
    end
    names[#names + 1] = w.name
  end
  NS.Print("wallpapers: %s", table.concat(names, ", "))
end

WL.ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "ACHIEVEMENT_EARNED" }) do pcall(WL.ev.RegisterEvent, WL.ev, e) end
WL.ev:SetScript("OnEvent", function()
  if not NS.DB() or not (R:Get("deck") and R:Enabled("deck")) then return end
  soon()
end)
WL.Start()                                                   -- (in the list before the phone is drawn for the first time)
