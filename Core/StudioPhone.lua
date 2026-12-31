--[[
  BiSTools :: Core/StudioPhone.lua - THE STUDIO SEES THE WHOLE PHONE (24 Dec 2026).

  Arn: "after the polish i want you to set up the studio to take photos of everything so you can catch only in game thing". Core/Studio.lua has the
  big windows; this hands BiS Studio every page the phone has, worked out from what is there, so a new app is in it by itself:
    phone-...   home, every app (each of its tabs), every settings page, each look, the locked phone, the pill, the cards, the list
    wall-...    every wallpaper of yours, locked
  All of them probes: for Claude's eyes, never the gallery. `/studio only phone` / `/studio only wall`.

  THE PAGES SHOW WHAT IS REALLY THERE (on a fresh character: how it looks empty). Only what is somebody's own words is pretend: Messages has people
  who do not exist. The phone draws into a copy of its saved table (ST.DeckShow), so nothing of yours is changed.

  AND IT MEASURES (`Check`, asked just before the picture): real letters are only as wide as they are in the real game. Every word on the phone that
  is cut, stands outside it, or lies over another word is written into the picture's note.
]]
local _, NS = ...
local ST = NS.Studio
if not ST then return end
local P = { WAIT = 1.0, HEADS = 2.0, OVER = 3 }              -- (s for a page; with models; px two words may touch)
ST.Phone = P
local function deck() local T = rawget(_G, "BiSTheme") return T and T.Deck end
local function fighting() return (InCombatLockdown and InCombatLockdown()) and true or false end

-- WHAT IS WRONG WITH THE WORDS -----------------------------------------------------------------------------------------------------------
local function ask(o, k, ...)
  local fn = o[k]
  if type(fn) ~= "function" then return nil end
  local ok, a, b = pcall(fn, o, ...)
  if ok and not (issecretvalue and issecretvalue(a)) then return a, b end
end
--- (An item's own name may end in dots, `bagItem`: the game's tooltip has it whole.)
--- Every word in sight under `f`: { text, l, r, t, b, cut }, in the screen's own pixels; a list's sheet is `clip` (it is cut on purpose).
local function words(f, out, clip, deep)
  -- (the store's look into an app: most of that page lies cut off under the picture, and its own page is looked at by itself)
  local D = deck()
  local look = D and D.storeLive and D.storeLive()
  if look and f == look.cut then return out end
  if deep > 12 or not ask(f, "IsVisible") or (ask(f, "GetEffectiveAlpha") or 1) < 0.05 then return out end
  clip = clip or ask(f, "DoesClipChildren") and true or nil
  local s = ask(f, "GetEffectiveScale") or 1
  for _, x in ipairs({ f:GetRegions() }) do
    if ask(x, "GetObjectType") == "FontString" and ask(x, "IsVisible") and (ask(x, "GetAlpha") or 1) > 0.05 then
      local text, l, r, t, b = ask(x, "GetText"), ask(x, "GetLeft"), ask(x, "GetRight"), ask(x, "GetTop"), ask(x, "GetBottom")
      if type(text) == "string" and text:find("%S") and l and r and t and b then
        local w, h, how = ask(x, "GetStringWidth") or r - l, ask(x, "GetStringHeight") or t - b, ask(x, "GetJustifyH")
        if w < r - l then if how == "RIGHT" then l = r - w elseif how == "LEFT" then r = l + w else local m = (l + r) / 2 l, r = m - w / 2, m + w / 2 end end
        if h < t - b then local m, v = (t + b) / 2, ask(x, "GetJustifyV") if v == "TOP" then b = t - h elseif v == "BOTTOM" then t = b + h else t, b = m + h / 2, m - h / 2 end end
        out[#out + 1] = { text = text, l = l * s, r = r * s, t = t * s, b = b * s, cut = ask(x, "IsTruncated") and not x.dots and not (f.bagItem and x == f.a) or nil, clip = clip }
      end
    end
  end
  for _, c in ipairs({ f:GetChildren() }) do words(c, out, clip, deep + 1) end
  return out
end
function P.Audit(f)
  local out = {}
  if not (f and f.GetRegions and f.GetChildren and f.GetLeft) then return out end
  local s = ask(f, "GetEffectiveScale") or 1
  local L, R = (ask(f, "GetLeft") or 0) * s, (ask(f, "GetRight") or 0) * s
  local list = words(f, {}, nil, 0)
  local function short(x) return '"' .. x.text:gsub("|", "||"):sub(1, 50) .. '"' end
  for i, a in ipairs(list) do
    if a.cut then out[#out + 1] = "cut: " .. short(a) end
    if a.l < L - 2 or a.r > R + 2 then out[#out + 1] = "outside: " .. short(a) end
    for j = i + 1, #list do
      local b = list[j]
      if math.min(a.r, b.r) - math.max(a.l, b.l) > P.OVER and math.min(a.t, b.t) - math.max(a.b, b.b) > P.OVER and a.clip == b.clip then
        out[#out + 1] = "over each other: " .. short(a) .. " and " .. short(b)
      end
    end
    if #out >= 20 then break end
  end
  return out
end

-- THE PHONE FOR A PICTURE ---------------------------------------------------------------------------------------------------------------
--- On this page, in this look. Locked before = open for the picture, locked again after.
function P.Stand(page, o)
  o = o or {}
  local D = deck()
  if not (D and D.Show and D.frame ~= false) then return nil, "no phone" end
  if fighting() then return nil, "in a fight" end
  if D.ring then return nil, "a real card is up" end
  local locked = D.locked
  local st = ST.Copy(D.Store())
  st.ring = { quiet = {} }
  if o.theme then st.theme, st.mode, st.clear = o.theme ~= "dark" and o.theme or nil, o.mode, nil end
  if o.wall then st.wall = o.wall end
  if o.at then                                             -- (on the studio's set, StudioGallery.lua: so big, there, nothing out beside it)
    st.scale = o.scale or P.BIG
    st.portrait = { h = P.TALL }
    st.mine = nil
  end
  ST.Swap(D, "store", st)
  ST.Swap(D, "Save", function() end)
  if o.shop then D.Mine().shop = o.shop end                -- (what you picked is kept per character, 25 Dec: in the copy)
  -- (put back last: the looks' colours and the wallpaper are worked out from the saved table)
  ST.shown[#ST.shown + 1] = { f = UIParent, was = true, back = function()
    D.dayNow, D.wallIs = nil, nil
    D.Skin()
    if D.WallWear then D.WallWear() end
    if D.LivePaint then D.LivePaint() end
    if o.at and D.frame then D.Phone(D.Place) end
  end }
  ST.Swap(D, "lives", {})
  if o.wall then ST.Swap(D, "WallGot", function() return true end) end
  D.dayNow, D.wallIs = nil, nil
  D.Skin()
  if D.WallWear then D.WallWear() end
  if locked then D.Unlock(true) end
  local f, why = ST.DeckShow(page, o.folded, true)
  if f and o.at then P.Put(o.at) end
  if locked then ST.shown[#ST.shown + 1] = { f = UIParent, was = true, back = function() D.Lock() if D.LockRest then D.LockRest() end end } end
  return f, why
end
P.BIG, P.TALL = 1.75, 560                                   -- (tall as a real one: 85% of the screen, more of a list in sight)
--- The phone's middle at { x, y }: parts of the largest 16:9 on this screen, from its bottom left. The store must be a copy (P.Stand).
function P.Spot(at)
  local D = deck()
  local W, H, s = UIParent:GetWidth(), UIParent:GetHeight(), D.Scale()
  local k = math.min(W / 16, H / 9)
  return { "CENTER", "BOTTOMLEFT", (W / 2 + (at[1] - 0.5) * 16 * k) / s, (H / 2 + (at[2] - 0.5) * 9 * k) / s }
end
function P.Put(at)
  local D = deck()
  local st = D.Store()
  st.portrait = type(st.portrait) == "table" and st.portrait or {}
  st.portrait.pos = P.Spot(at)
  D.Phone(D.Place)
  D.Phone(D.Dirty, true)
end
--- Something the stage began, ended when the picture is taken.
local function after(fn) P.After(fn) end
function P.After(fn) ST.shown[#ST.shown + 1] = { f = UIParent, was = false, hide = fn } end

function P.App(id, tab)
  local D = deck()
  local d = D and D.defs[id]
  if not d then return nil, "no such app" end
  ST.Swap(d, "errors", nil)                                -- (the kit tells an app's first error only: this picture's own is told again)
  if id == "BiSTools:tool-messages" then P.People() end
  local MC = NS.MatchCards
  if id == "BiSTools:tool-bg" and tab == 3 and MC then      -- (the match cards: six made-up people, standing; never the real ones on a picture)
    local m = MC.Pretend()
    if MC.Deal(m) then m.spun, m.pretend = true, true ST.Swap(MC, "last", m) ST.Swap(MC, "mine", nil) end
  end
  ST.Swap(d, "tab", tab)
  return P.Stand(id)
end
--- The store: a new phone's home, the first questions, for you, all of them, one app's page (24 Dec 2026).
function P.Store(at, o)
  local D = deck()
  o = o or {}
  if not D.StoreOpen then return nil, "no store in this kit" end
  local S, new = D.storeS, at == "home" or at == "look" or at == "first"
  ST.Swap(D, "StoreNew", function() return new, 0 end)
  for _, k in ipairs({ "at", "from", "self", "words", "arm" }) do ST.Swap(S, k, nil) end
  if type(at) == "string" and at:find(":", 1, true) then S.at = at end
  S.self = (at == 1 or at == 2) or nil
  ST.Swap(D.defs[D.STORE], "tab", at == 2 and 2 or 1)
  P.People(nil, o.cast)                                  -- (the look into Messages: never the real ones on a picture)
  o.shop = o.shop or { ready = not new or nil, wants = {} }
  if at == "first" then o.shop.look = true end
  return P.Stand(at == "home" and "home" or D.STORE, o)
end
function P.Locked(o)
  local D = deck()
  local f, why = P.Stand("home", o)
  if not f then return nil, why end
  if not (D.Lock and D.Lock()) then return nil, "no wallpaper" end
  if D.LockRest then D.LockRest() end
  after(function() D.Unlock(true) end)
  return f
end
--- People who do not exist: four heads, a class's circle, somebody nobody knows.
function P.People(open, cast)                               -- (`cast` = other people: { name, class, look, code, ago, blue, lines ... } each)
  local M, St = NS.Messages, NS.Status
  if not M then return end
  local real = ST.Real(M, "DB")
  local db = ST.Over(real(), { people = {} })
  ST.Swap(M, "DB", function() return db end)
  ST.Swap(M, "open", nil)
  local wall, now = (GetServerTime and GetServerTime()) or 0, (GetTime and GetTime()) or 0
  local theirs = {}
  local function one(name, class, look, code, ago, blue, ...)
    local p = M.Person(M.Key(name), name, true)
    if not p then return end
    p.test, p.class, p.look, p.blue, p.lines = true, class, look, blue, {}
    for i, x in ipairs({ ... }) do local me = x:sub(1, 1) == ">" p.lines[i] = { t = wall - ago + i, x = me and x:sub(2) or x, me = me or nil, st = me and "r" or nil } end
    if code then theirs[M.Key(name)] = { code = code, place = "m1454", at = now } end
  end
  if cast then
    for _, x in ipairs(cast) do one(unpack(x)) end
    if St then ST.Swap(St, "theirs", theirs) end
    if open then M.open = M.Key(cast[1][1]) end
    return
  end
  one("Test Friend", "SHAMAN", "Orc3", "c", 60, true, "hey, you an enchanter?", ">Yes, what do you need?", "can you make the 15 agi on gloves? i have the mats")
  one("Longname Withsurnames", "WARRIOR", "Tauren2", "a", 720, nil, "can you get me some candles for tonight, and 2 flasks if you have any left over")
  one("Little Gnomeface", "MAGE", "Gnome3", nil, 11000, true, ">omw")
  one("Tall Elfperson", "DRUID", "NightElf3", nil, 90000, nil, "ty!")
  one("Nobody Knows", nil, nil, nil, 200000, nil, "you on tonight?")
  if St then ST.Swap(St, "theirs", theirs) end
  if open then M.open = M.Key("Test Friend") end
end
local function none() end
function P.Card(o)
  local D = deck()
  local f, why = P.Stand("home", o.at and { at = o.at, theme = o.theme, mode = o.mode, wall = o.wall } or nil)
  o.at, o.theme, o.mode, o.wall = nil, nil, nil, nil
  if not f then return nil, why end
  if not D.Ring then return nil, "no cards in this kit" end
  o.id, o.rings, o.secs = "studio", 0, 60
  local how = D.Ring(o)
  after(function() D.RingDrop("studio") end)
  if not D.ring then return nil, "the card did not come: " .. tostring(how) end
  return f
end
function P.List()
  local D = deck()
  local f, why = P.Stand("home")
  if not f then return nil, why end
  local at = (GetServerTime and GetServerTime()) or 0
  local function n(id, title, line, go, number) return { id = "studio" .. id, kind = "phone", title = title, line = line, number = number, at = at - id * 400, yes = go and { word = go, fn = none } or nil } end
  ST.Swap(D, "notes", { n(1, "Repair", "Worst piece", "GO", "28%"), n(2, "11 new wallpapers", "The road, The ship ...", "SEE"), n(3, "Auction gold", "In your mailbox", "GO"),
    n(4, "3 things in Orgrimmar", "Repair, ankhs, a letter", "SHOW"), n(5, "Your painting grew", "Shaman totems: the water one", "PUT IT ON"), n(6, "Bags almost full", "4 places left", "BANK"),
    n(7, "Raid consumables", "Two are missing", "GET"), n(8, "Log out and in", "Your talent needs it", "OK") })
  if not (D.List and D.List(true)) then return nil, "the list did not come" end
  after(function() D.List(false) end)
  return f
end
function P.Pill(l, shut)
  local D = deck()
  local f, why = P.Stand("home")
  if not f then return nil, why end
  if not D.Live then return nil, "no pill in this kit" end
  D.Live{ id = "studio", order = 99, look = function() return l end, open = none }
  if not shut then return f end
  D.Hide()
  D.LivePaint()
  return D.liveFrame or nil, "the pill did not come"
end

-- THE LIST ------------------------------------------------------------------------------------------------------------------------------
local function safe(s) return (tostring(s):lower():gsub("[^%w]+", "-"):gsub("^%-+", ""):gsub("%-+$", "")) end
function P.Shots()
  local D = deck()
  local out = {}
  if not (D and D.defs and D.Show and NS.DeckPages and NS.DeckPages.IsOn()) then return out end
  local function add(id, title, stage, wait)
    local s = { id = id, title = title, caption = title, files = { "Core/StudioPhone.lua" }, probe = true, wait = wait or P.WAIT, Clear = ST.Clear }
    s.Stage = function() local f, why = stage() s.on = f return f, why end
    s.Check = function() return P.Audit(s.on) end
    out[#out + 1] = s
  end
  add("phone-home", "Home", function() return P.Stand("home") end)
  add("phone-folded", "Folded to its header", function() return P.Stand("home", { folded = true }) end)
  add("phone-locked", "Locked", function() return P.Locked() end)
  if D.PowerOff then
    add("phone-off", "Logging out", function()
      local f, why = P.Stand("home")
      if not f then return nil, why end
      if not D.PowerOff() then return nil, "it does not switch off" end
      after(function() D.PowerOn(true) end)
      return f
    end)
  end
  -- every app, each of its tabs
  local ids = {}
  for id, d in pairs(D.defs) do if type(d.page) == "table" and not d.open and not d.parked and id ~= D.STORE then ids[#ids + 1] = id end end
  table.sort(ids)
  for _, id in ipairs(ids) do
    local d = D.defs[id]
    local ok, tabs = pcall(function() return d.page.tabs and d.page.tabs() end)
    local n = ok and type(tabs) == "table" and #tabs - (d.page.setTab and D.SetOf and D.SetOf(d) and 1 or 0) or 0      -- (the SETTINGS tab is the settings page, and has its own picture)
    for i = 1, math.max(1, n) do
      add("phone-app-" .. safe(id:gsub("^BiSTools:", ""):gsub("^tool%-", "")) .. (n > 1 and "-" .. i or ""), tostring(d.name) .. (n > 1 and ": " .. tostring(tabs[i]) or ""), function() return P.App(id, i) end,
        id:find("messages") and P.HEADS or nil)
    end
  end
  add("phone-app-messages-chat", "Messages: a conversation", function() P.People(true) return P.Stand("BiSTools:tool-messages") end, P.HEADS)
  -- the store
  if D.StoreOpen then
    add("phone-new", "A phone somebody just installed", function() return P.Store("home") end)
    add("phone-store-look", "The store: how it looks", function() return P.Store("look", { theme = "wall", mode = "dark" }) end)
    add("phone-store-first", "The store: the first time", function() return P.Store("first", { shop = { role = "heal", wants = { gold = true, way = true } } }) end)
    add("phone-store-you", "The store: for you", function() return P.Store(1) end)
    add("phone-store-all", "The store: all of them", function() return P.Store(2) end)
    for _, e in ipairs(D.StoreList()) do
      if e.kind == "tool" and e.app then add("phone-store-" .. safe(e.key), "The store: " .. tostring(e.name), function() return P.Store(e.id) end) end
    end
  end
  -- the settings
  add("phone-set", "Settings", function() return P.Stand("settings") end)
  for _, e in ipairs(D.HasSettings and D.HasSettings() and D.SettingsList() or {}) do add("phone-set-" .. safe(e.key or e.id), "Settings: " .. tostring(e.name), function() return P.Stand(e.id) end) end
  -- the looks
  for _, t in ipairs(D.THEMES or {}) do
    for _, mode in ipairs(t.shape and { "dark", "light" } or { "dark" }) do
      local name = t.key .. (t.shape and "-" .. mode or "")
      add("phone-look-" .. name .. "-home", t.name .. " " .. mode .. ": home", function() return P.Stand("home", { theme = t.key, mode = mode }) end)
      add("phone-look-" .. name .. "-messages", t.name .. " " .. mode .. ": Messages", function() P.People() return P.Stand("BiSTools:tool-messages", { theme = t.key, mode = mode }) end, P.HEADS)
    end
  end
  -- the pill and what grows out of it
  local trip = { word = "98 yd", sub = "Mailbox", turn = function() return 0.6 end, arrow = "Interface\\AddOns\\BiSTools\\Media\\NavArrow" }
  local death = { word = "Edwin VanCleef", sub = "killed you", short = "Recap", ink = "red" }
  local ride = { word = "Undercity", sub = "1:07", short = "1:07", ink = "gold" }
  for name, l in pairs({ trip = trip, death = death, ride = ride }) do
    add("phone-pill-" .. name, "The pill, the phone shut: " .. name, function() return P.Pill(l, true) end)
    add("phone-pill-" .. name .. "-on", "The pill on the phone: " .. name, function() return P.Pill(l) end)
  end
  add("phone-card-job", "A job rings", function() return P.Card{ kind = "jobs", head = "Guild job", title = "Scholomance", need = "needs a healer", note = "Your last four took 52 min", yes = { word = "ACCEPT", fn = none }, no = { word = "IGNORE", fn = none } } end)
  add("phone-card-call", "A call", function() return P.Card{ kind = "calls", call = true, head = "Call", title = "Test Friend", need = "wants to talk", yes = { word = "ACCEPT", fn = none }, no = { word = "DECLINE", fn = none } } end)
  add("phone-card-message", "A message", function() return P.Card{ kind = "messages", head = "Message", title = "Test Friend", need = "can you make the 15 agi on gloves? i have the mats", note = "has the phone",
    row = { { word = "OPEN SHOP", main = true, fn = none }, { word = "READ", fn = none }, { word = "YES", fn = none }, { word = "5 MIN", fn = none } } } end)
  add("phone-card-note", "A note", function() return P.Card{ kind = "phone", small = true, title = "Repair", need = "Worst piece 28%", yes = { word = "GO", fn = none } } end)
  add("phone-list", "The pulled-down list", function() return P.List() end)
  -- the wallpapers
  for _, w in ipairs(D.walls or {}) do add("wall-" .. safe(w.key), "Wallpaper: " .. tostring(w.name), function() return P.Locked{ wall = w.key } end) end
  return out
end
