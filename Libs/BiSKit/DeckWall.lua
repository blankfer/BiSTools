--[[
  BiSTheme / DeckWall.lua  --  THE WALLPAPER, AND THE LOCKED PHONE (23 Dec 2026).

  Arn: "if i click mutiple times on the home bar at the bottom i want to put the phone in walpaper mode "locked mode" ... ideally like gifs with
  breahting picture feeling or that paralax thing" - "right click to select a new wallpaper, one of them a portrait selfie of our 2d face lol" -
  "the lock screen looks so good that when I open the phone it feels a little underwhelming". His picks: the clock stands BEHIND the picture; the
  opened phone is the same painting as soft glass, its colours follow it; wallpapers are earned.

  THE RULE (Arn, the same night): "Screen real estate is so precious on the phone" - the picture lies behind the words or on the locked screen,
  it never takes a line of its own.

  A WALLPAPER (D.Wall{...}, any addon; the kit ships none):
    key, name                    its name in the list
    c = { deep, mid, hot }       three colours: the whole look "Wallpaper" is worked out from them (DeckLook.lua K.WallHex)
    dir, layers                  the folder and the pictures back to front, "clock" where the clock stands between them:
      { file, a = w / h, d = how much it moves (px), zoom =, fx =, fy = }             fills the screen
      { file, a =, d =, w =, x =, top =, drift = true, race = { Troll = file } }      a cut-out: widths of the screen, its middle, of the height
    glass                        the same scene soft and dark (the game cannot blur)
    face = true                  your own head in front, turning no matter; pop = true  your portrait four times
    clock = "low" | "mid"        where the clock stands when not at the top (the picture's face is there)
    heap = fn(fresh) -> { pics = { icon, ... }, count = 1073, word = "1,073 in the heap", anim = 82, sink = true }
                                 A HEAP THAT GROWS, AND YOU ON IT (25 Dec; Arn: "the more we get the more our character gets happy finally at the end
                                 we flex on top of our mountain"): round pieces from the floor up, a mountain and never a tower, your whole self on its
                                 top doing `anim` (the client's number), `word` at its foot. `count` went up since you last saw it = that many pieces
                                 fall onto it. sink = in it to the waist. fresh = true: the phone was locked just now.
    show = fn(fresh) -> { board =, stand =, poster =, name =, line = }    SOMETHING LIVE on it: DeckShow.lua has the shape
    got = fn -> true, or false and words ("12 of 100 wins"); how = what earns it; hint = "..." = a secret one: only this is said, not its name
    badge = a texture            a small sign at the foot of the locked phone with the wallpaper's name under it (Arn: "the actual rank icons ... and the title underneath")
    a cut-out with part = n and has = fn(n) -> true: A PAINTING THAT GROWS - a part that is not yours yet is a dark shape (Arn: "shaman totems")
  D.WallCorner(corner, mask) = the black quarter ring that rounds a square picture, and the screen's shape that cuts it (its corner
  points would stand out of the phone's own round ones).

  LEAN: one look 30 times a second and only while the locked phone is in sight and no fight is on: two calls a picture. Opened, nothing runs.
]]
BiSTheme = BiSTheme or {}
local T = BiSTheme
local D = T.Deck
if not D or not T.DECK_READY then return end
local MINOR = 12                        -- 11 (25 Dec): no figure left standing in a fight or a clean picture; 10 (25 Dec): show = something live on it (DeckShow.lua); 9: a heap, and you on it; 5 (24 Dec): you went AFK = it locks; 4 (24 Dec): two quick clicks lock it, one click too many does nothing
if (T.DECKWALL_MINOR or 0) >= MINOR then return end
T.DECKWALL_MINOR = MINOR

local LK = T.DeckLook
D.walls = D.walls or {}
-- tap: s between two clicks on the home bar that still count together; taps: how many lock it; out / in_: s it takes to open / lock; rise: px a
-- piece comes up from; over: how much bigger than the screen a picture is, so it can move; fps: looks a second;
-- ask: s before it is asked again whether a wallpaper is still yours
D.LOCK = { chin = 7, pop = 0.86, tap = 0.45, taps = 2, out = 0.55, in_ = 0.3, rise = 26, over = 1.08, fps = 30, shape = 260 / 462, clock = 0.34, say = 1.8, ask = 5,
  -- the heap: most = pieces at most; piece / gap / step = one, from one to the next, from a row to the one over it (of the phone's width); floor = px
  -- from the foot; body = you, of the phone's height, and wide = that box's shape (the one a whole figure was seen to stand right in); feet = how much of that box is under your feet; sink = of it, in the heap; d = how much it all
  -- moves; drop = pieces that fall at most, fall = s one takes, after = s between two
  heap = { most = 90, piece = 0.08, gap = 0.05, step = 0.034, floor = 88, body = 0.48, wide = 0.75, feet = 0.17, sink = 0.27, spill = 12, d = 7, drop = 8, fall = 0.55, after = 0.09, word = 64, font = 13 },
  badge = { size = 30, up = 68, word = 46, font = 17, wait = 26 }, wait = 40 }      -- (px from the foot: the sign, its word, and the line of what waits, which stands lower under a sign)
local L = D.LOCK

local function ask(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a, b = pcall(fn, ...)
  if ok and not (issecretvalue and (issecretvalue(a) or issecretvalue(b))) then return a, b end
end
local function now() return ask(GetTime) or 0 end
local function rgb(n) return D.Kit.rgb(n) end
local function out(x) x = 1 - math.max(0, math.min(1, x)) return 1 - x * x * x end

-- THE LIST -----------------------------------------------------------------------------------------------------------------------------
--- Another wallpaper. The same key again = the newer one. nil and why for one that is not whole.
function D.Wall(o)
  if type(o) ~= "table" or type(o.key) ~= "string" or type(o.name) ~= "string" or type(o.layers) ~= "table" then return nil, "words" end
  for i = 1, 3 do if type(o.c) ~= "table" or type(o.c[i]) ~= "string" or not o.c[i]:match("^%x%x%x%x%x%x$") then return nil, "colours" end end
  if #o.layers == 0 then return nil, "layers" end
  for _, l in ipairs(o.layers) do
    if l ~= "clock" and not (type(l) == "table" and type(l[1]) == "string" and type(l.a) == "number" and l.a > 0 and (not l.w or type(l.w) == "number" and type(l.x) == "number")) then return nil, "layers" end
  end
  for i, w in ipairs(D.walls) do if w.key == o.key then D.walls[i] = o D.WallWear() return o end end
  D.walls[#D.walls + 1] = o
  D.WallWear()
  return o
end
function D.WallCorner(corner, mask) D.wallCorner, D.wallMask = corner, mask end
--- Is it yours? true, or false and how far you are.
function D.WallGot(w)
  if type(w.got) ~= "function" then return true end
  local yes, far = ask(w.got)
  return yes and true or false, type(far) == "string" and far or nil
end
--- The one that is on: your pick while it is yours, else the first that is.
function D.WallNow()
  local want, first, c = D.Store().wall, nil, D.wallIs
  if c and c.want == want and now() - c.at < L.ask then return c.w end      -- (asked at every paint: the game is asked now and then)
  c = { want = want, at = now() }
  D.wallIs = c
  for _, w in ipairs(D.walls) do
    if (w.key == want or not first) and D.WallGot(w) then
      first = w
      if w.key == want then break end
    end
  end
  c.w, c.mark = first, ""
  if first and type(first.has) == "function" then
    c.part = {}
    for _, l in ipairs(first.layers) do
      if type(l) == "table" and l.part then
        c.part[l.part] = ask(first.has, l.part) == true
        c.mark = c.mark .. (c.part[l.part] and "1" or "0")
      end
    end
  end
  return first
end
--- One key may come back as another picture ("Last kill": the next boss stands in another room): its picture and its colours count too.
function D.WallId(w) return table.concat({ w.key, w.dir or "", w.glass or "", w.c[1], w.c[2], w.c[3] }, "|") end
--- The look learns which one it is; drawn again only when the phone wears it.
function D.WallWear()
  D.wallIs = nil
  local w = T.DECK_LOGIN and D.WallNow() or nil
  local was = LK.wall and LK.wall.id
  LK.wall = w and { key = w.key, c = w.c, id = D.WallId(w) } or nil
  if was ~= (LK.wall and LK.wall.id) and D.Shape().wall and D.frame then D.Skin() D.Dirty(true) end
  return w
end
function D.SetWall(key)
  for _, w in ipairs(D.walls) do
    if w.key == key then
      if not D.WallGot(w) or D.fight then return false end
      D.Store().wall = key
      D.Save()
      D.WallWear()
      D.Dirty(true)
      if D.WallPicked then pcall(D.WallPicked, key) end      -- (the addon that told you about it: seen)
      return true
    end
  end
  return false
end
--- Right-click: the next one that is yours.
function D.WallNext()
  local mine, at = {}, 1
  local on = D.WallNow()
  for _, w in ipairs(D.walls) do if D.WallGot(w) then mine[#mine + 1] = w if on and w.key == on.key then at = #mine end end end
  if #mine < 2 or D.fight then return false end
  local w = mine[at % #mine + 1]
  D.SetWall(w.key)
  D.lockSaid, D.lockSaidAt = w.name, now()
  if D.Locked() then D.lockRun = { t = 0, from = 0.35 } D.Paint() end
  return w
end
--- The Look page's rows: lock it, and every wallpaper; one that is not yours yet says what earns it.
function D.WallRows()
  if #D.walls == 0 then return {} end
  local rows = { { text = "Lock the phone", sub = "Or two clicks on the home bar", tip = "On the locked phone: click = open, right-click = the next wallpaper, held = all of them", flush = true, two = true, card = "lock",
    act = { word = "LOCK", peek = true, fn = function() D.Lock() end }, verb = "LOCK" } }
  local on = D.WallNow()
  local later = {}
  -- (one line for all of them: they are pictures. The list of names stays for a gamepad, which has no right button to hold, and where the phone cannot be locked)
  if D.Gallery and not D.visit and not (T.PadOn and T.PadOn()) then
    local n = 0
    for _, w in ipairs(D.walls) do if D.WallGot(w) then n = n + 1 end end
    rows[2] = { text = "Wallpapers", sub = n .. " of " .. #D.walls .. " yours" .. (on and ", now " .. on.name or ""), tip = "All of them, and what earns the rest", flush = true, two = true, card = "lock",
      act = { word = "SEE", peek = true, fn = function() D.Gallery(true) end }, verb = "SEE" }
    return rows
  end
  for _, w in ipairs(D.walls) do
    local mine, far = D.WallGot(w)
    local is = mine and on and on.key == w.key
    local to, secret = mine and rows or later, not mine and w.hint
    to[#to + 1] = { text = secret and "A secret one" or w.name, sub = secret or not mine and (w.how or "Not yours yet") .. (far and ": " .. far or "") or w.from and "from " .. w.from or far, flush = true, card = "walls", tint = not mine and "dim" or nil,
      right = is and "ON" or not mine and "LOCKED" or "", ink = is and "good" or "dim", tip = mine and "Click: this one" or secret and "Find out what earns it" or "To earn it: " .. (w.how or "?"),
      act = mine and { word = "pick", peek = true, fn = function() D.SetWall(w.key) end } or nil }
  end
  for _, r in ipairs(later) do rows[#rows + 1] = r end       -- (yours first)
  return rows
end

-- THE GLASS ----------------------------------------------------------------------------------------------------------------------------
--- A picture that fills w x h whatever its shape; `zoom`, and where it is cut (0 = left / top, 1 = right / foot).
local function cover(t, a, w, h, zoom, fx, fy)
  local k = math.max(w, h * a) * (zoom or 1)
  local u, v = w / k, h / (k / a)
  local x, y = (1 - u) * (fx or 0.5), (1 - v) * (fy or 0.5)
  t:SetTexCoord(x, x + u, y, y + v)
end
local CORNERS = { { "TOPLEFT", 0, 1, 0, 1 }, { "TOPRIGHT", 1, 0, 0, 1 }, { "BOTTOMLEFT", 0, 1, 1, 0 }, { "BOTTOMRIGHT", 1, 0, 1, 0 } }
--- The picture cut to the screen's shape (one cutter a frame).
local function cut(owner, t)
  if owner.cutter == nil then
    local m = D.wallMask and ask(owner.CreateMaskTexture, owner) or false
    owner.cutter = m
    if m then m:SetTexture(D.wallMask, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE") m:SetAllPoints(owner) end
  end
  if owner.cutter then ask(t.AddMaskTexture, t, owner.cutter) end
end
--- Four black corners over a square picture: the screen's own are round.
local function corners(owner, layer, sub)
  if not D.wallCorner then return {} end
  local set = {}
  local e = LK.BODY.hex.edge
  for i, c in ipairs(CORNERS) do
    local t = owner:CreateTexture(nil, layer, nil, sub)
    t:SetTexture(D.wallCorner)
    t:SetTexCoord(c[2], c[3], c[4], c[5])
    t:SetPoint(c[1], owner, c[1], 0, 0)
    t:SetSize(LK.BODY.screen, LK.BODY.screen)
    t:SetVertexColor(tonumber(e:sub(1, 2), 16) / 255, tonumber(e:sub(3, 4), 16) / 255, tonumber(e:sub(5, 6), 16) / 255)
    set[i] = t
  end
  return set
end
--- The ground of the phone in the look "Wallpaper" (D.Skin says when, D.Paint when its size changed).
function D.Glass(f, none)
  local th = D.Theme()
  local w = not none and th.shape and th.shape.wall and not th.strong and D.WallNow() or nil
  local g = f.glass
  if not (w and w.glass) then
    if g and g.on then g.on = nil for _, t in ipairs(g) do t:Hide() end end
    return false
  end
  if not g then
    g = { f:CreateTexture(nil, "BACKGROUND", nil, 1), f:CreateTexture(nil, "BACKGROUND", nil, 2) }
    f.glass = g
    g[1]:SetAllPoints(f) g[2]:SetAllPoints(f)
    cut(f, g[1]) cut(f, g[2])
    for _, t in ipairs(corners(f, "BACKGROUND", 3)) do g[#g + 1] = t end
  end
  local key = D.WallId(w) .. (th.day and "d" or "n") .. (D.W or 0) .. "x" .. (D.H or 0)
  if g.on == key then return true end
  g.on = key
  g[1]:SetTexture((w.dir or "") .. w.glass)
  cover(g[1], L.shape, D.W or 260, D.H or 462)
  local r, gr, b = rgb("ground")
  g[2]:SetColorTexture(r, gr, b, 0.86)                       -- (by day: a white veil over it)
  for i, t in ipairs(g) do t:SetShown(i ~= 2 or th.day and true or false) end
  return true
end

-- THE LOCKED PHONE ---------------------------------------------------------------------------------------------------------------------
function D.Locked() return D.locked and #D.walls > 0 and D.WallNow() ~= nil or false end

local function letters(p, layer)
  local s = p:CreateFontString(nil, layer)
  T.Letters.Set(s, 12)
  s:SetTextColor(1, 1, 1, 1)
  if s.SetShadowOffset then s:SetShadowColor(0, 0, 0, 0.55) s:SetShadowOffset(1, -1) end
  s:SetWordWrap(false)
  return s
end
local function shade(t, from, to)
  t:SetColorTexture(1, 1, 1, 1)
  if not (t.SetGradient and CreateColor and pcall(t.SetGradient, t, "VERTICAL", CreateColor(0.03, 0.02, 0.05, to), CreateColor(0.03, 0.02, 0.05, from))) then t:SetColorTexture(0.03, 0.02, 0.05, 0.12) end      -- art
end
local function room(f)
  local k = f.lock
  if k then return k end
  k = CreateFrame("Button", nil, f)
  f.lock = k
  k:Hide()
  k:SetAllPoints(f)
  k:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  k:RegisterForDrag("LeftButton")
  k:SetScript("OnDragStart", function() f:GetScript("OnDragStart")(f) end)
  k:SetScript("OnDragStop", function() f:GetScript("OnDragStop")(f) end)
  k:SetScript("OnClick", function(_, b)
    if D.fight or not D.Locked() then return end
    if b ~= "RightButton" then return D.LockOpen() end
    if k.held then k.held = nil return end                  -- (it was held: all of them came up, DeckGallery.lua)
    if not D.WallNext() and D.Gallery then D.Gallery(true) end      -- (one wallpaper is no round: what there is, and what earns it)
  end)
  k:SetScript("OnMouseDown", function(_, b) if b == "RightButton" and D.GalleryDown and not D.fight then D.GalleryDown(k) end end)
  k:SetScript("OnMouseUp", function(_, b) if b == "RightButton" and D.GalleryUp then D.GalleryUp(k) end end)
  local c = CreateFrame("Frame", nil, k)
  k.clip = c
  c:SetAllPoints(k)
  if c.SetClipsChildren then pcall(c.SetClipsChildren, c, true) end
  k.sheet = CreateFrame("Frame", nil, c)
  k.sheet:SetAllPoints(c)
  k.top = CreateFrame("Frame", nil, k)
  k.top:SetAllPoints(k)
  k.pics = {}
  k.head, k.foot = k.sheet:CreateTexture(nil, "BACKGROUND", nil, 6), k.top:CreateTexture(nil, "BACKGROUND")
  k.head:SetPoint("TOPLEFT", k.sheet, "TOPLEFT", 0, 0) k.head:SetPoint("TOPRIGHT", k.sheet, "TOPRIGHT", 0, 0) k.head:SetHeight(120)
  k.foot:SetPoint("BOTTOMLEFT", k.top, "BOTTOMLEFT", 0, 0) k.foot:SetPoint("BOTTOMRIGHT", k.top, "BOTTOMRIGHT", 0, 0) k.foot:SetHeight(110)
  shade(k.head, 0.4, 0) shade(k.foot, 0, 0.72)
  cut(k.sheet, k.head) cut(k.top, k.foot)
  k.date, k.time, k.wait = letters(k.sheet, "BORDER"), letters(k.sheet, "BORDER"), letters(k.top, "OVERLAY")
  k.badge, k.title = k.top:CreateTexture(nil, "OVERLAY"), letters(k.top, "OVERLAY")
  k.badge:SetSize(L.badge.size, L.badge.size)
  k.badge:SetPoint("BOTTOM", k.top, "BOTTOM", 0, L.badge.up)
  T.Letters.Set(k.title, L.badge.font)
  k.title:SetPoint("BOTTOM", k.top, "BOTTOM", 0, L.badge.word)
  corners(k.top, "OVERLAY", 7)
  return k
end
--- A cut-out of YOU is painted for a race: yours when there is one, else the one it was painted with first.
local function fileOf(l)
  local _, race = ask(UnitRace, "player")
  local sex = ask(UnitSex, "player") == 3 and "Female" or "Male"
  local r = type(l.race) == "table" and race and (l.race[race .. sex] or l.race[race]) or nil
  return r or l[1]
end
--- The words of the lock: once a paint (every few seconds).
local function words(f, k, w)
  local W, H = D.W, D.H
  local at = date and date("%H:%M") or ""
  local day = date and date("%A, %B %d") or ""
  day = day:gsub(" 0(%d)$", " %1")
  if k.time.said ~= at .. W or k.time.face ~= T.Letters.n then
    k.time.said, k.time.face = at .. W, T.Letters.n
    local size = math.floor(W * L.clock)
    repeat T.Letters.Set(k.time, size) k.time:SetText(at) size = size - 4 until size < 30 or (ask(k.time.GetUnboundedStringWidth, k.time) or ask(k.time.GetStringWidth, k.time) or 0) <= W - 24
  end
  if k.date.said ~= day then k.date.said = day T.Letters.Set(k.date, 13) k.date:SetText(day) end
  local at = w.clock or "top"
  if k.clockAt ~= at .. W .. H then
    k.clockAt = at .. W .. H
    k.date:ClearAllPoints() k.time:ClearAllPoints()
    k.date:SetPoint("TOP", k.sheet, "TOP", 0, at == "low" and -(H - W * 0.72) or at == "mid" and -(H / 2 - W * 0.21) or -math.floor(W * 0.15))
    k.time:SetPoint("TOP", k.date, "BOTTOM", 0, -2)
  end
  local n = D.NotifyCount and D.NotifyCount() or 0
  local say = D.lockSaid and now() - (D.lockSaidAt or 0) < L.say and D.lockSaid or n == 1 and "1 thing waiting" or n > 1 and n .. " things waiting" or ""
  if w.badge and say == w.name then say = "" end            -- (it stands there already)
  if k.wait.said ~= say then k.wait.said = say T.Letters.Set(k.wait, 15) k.wait:SetText(say) end
end
local POP = { { "e2558f", "ffd23f" }, { "2f9fe0", "ff7a3d" }, { "f0b429", "3b2a8c" }, { "3dbb78", "f25c9a" } }
--- The pictures of this wallpaper, dressed only when it changed.
local function dress(k, w)
  local own = D.wallIs and D.wallIs.w == w and D.wallIs or nil
  local key = tostring(w) .. D.W .. "x" .. D.H .. (own and own.mark or "")
  if k.is == key then return end
  k.is = key
  for _, t in ipairs(k.pics) do t:Hide() end
  k.n = 0
  local sign = type(w.badge) == "string" and w.badge or nil
  k.badge:SetShown(sign ~= nil) k.title:SetShown(sign ~= nil)
  if sign then
    local h = w.c[3]
    k.badge:SetTexture(sign)
    k.title:SetText(w.name)
    k.title:SetTextColor(tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255, 1)
  end
  k.wait:ClearAllPoints()
  k.wait:SetPoint("BOTTOM", k.top, "BOTTOM", 0, sign and L.badge.wait or L.wait)
  local front = false
  local function pic()
    k.n = k.n + 1
    local t = k.pics[k.n]
    if not t then t = k.sheet:CreateTexture(nil, "BACKGROUND") cut(k.sheet, t) k.pics[k.n] = t end
    t:SetTexCoord(0, 1, 0, 1) t:SetVertexColor(1, 1, 1, 1)
    t:SetDrawLayer(front and "ARTWORK" or "BACKGROUND", front and k.n or k.n - 8)
    t.l = nil
    t:Show()
    return t
  end
  for _, l in ipairs(w.layers) do
    if l == "clock" then front = not w.pop
    else local t = pic() t:SetTexture((w.dir or "") .. fileOf(l)) t.l = l if l.part and not (own and own.part and own.part[l.part]) then t:SetVertexColor(0.05, 0.07, 0.12, 0.82) end end      -- art
  end
  if w.pop then                                              -- (your face four times, each in its own colours)
    for i, c in ipairs(POP) do
      local x, y = (i - 1) % 2, i > 2 and 1 or 0
      for j = 1, 2 do
        local t, h = pic(), c[j]
        if j == 1 then t:SetColorTexture(1, 1, 1, 1) else ask(SetPortraitTexture, t, "player") end
        t:SetVertexColor(tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255, 1)
        t:ClearAllPoints()
        if j == 1 then t:SetSize(D.W / 2, D.H / 2) t:SetPoint("TOPLEFT", k.sheet, "TOPLEFT", x * D.W / 2, -y * D.H / 2)
        else                                                 -- (away from the middle: the date stood on two of the heads, seen live 24 Dec)
          local s = math.min(D.W, D.H) / 2 * D.LOCK.pop
          t:SetSize(s, s) t:SetPoint("CENTER", k.sheet, "TOPLEFT", (x + 0.5) * D.W / 2, -D.H / 2 + (y == 0 and 1 or -1) * (D.W * 0.23 + s / 2))
        end
      end
    end
  end
  -- (a head is a model, and a model is not cut by a frame: it stays inside the screen and moves by itself)
  if w.face and not k.face then
    local m = ask(CreateFrame, "PlayerModel", nil, k)
    if m then k.face = m if m.EnableMouse then m:EnableMouse(false) end end
  end
  if k.face then
    if w.face then
      k.face:ClearAllPoints()
      k.face:SetPoint("BOTTOM", k, "BOTTOM", 0, L.chin)      -- (its square corners must stay behind the phone's round ones: seen live, 24 Dec)
      k.face:SetSize(D.W, math.min(D.H * 0.72, D.W * 1.25))
      k.face:Show()
      ask(k.face.SetUnit, k.face, "player")
      ask(k.face.SetPortraitZoom, k.face, 1)
    else k.face:Hide() end
  end
end
-- THE HEAP AND YOU ON IT -------------------------------------------------------------------------------------------------------------------
--- One round piece of it on `p`.
local function piece(p, list, i, size, icon)
  local t = list[i]
  if not t then
    t = p:CreateTexture(nil, "ARTWORK")
    t:SetTexCoord(0.12, 0.88, 0.12, 0.88)                    -- (an icon's own square border)
    t.round = ask(p.CreateMaskTexture, p)
    if t.round then t.round:SetTexture(D.DISC, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE") t.round:SetAllPoints(t) ask(t.AddMaskTexture, t, t.round) end
    list[i] = t
  end
  t:SetSize(size, size)
  t:SetTexture(icon)
  t:Show()
  return t
end
--- How many lie in each row, from the floor up: a floor as wide as it has to be, two fewer in each row over it, one at the top at most.
function D.HeapRows(n)
  local c, rows = 1, {}
  while ((c + 1) / 2) ^ 2 < n do c = c + 2 end
  while n > 0 do rows[#rows + 1] = math.min(c, n) n = n - c c = math.max(1, c - 2) end
  return rows
end
local function stand(m, q)
  ask(m.SetPortraitZoom, m, 0)
  ask(m.SetCamDistanceScale, m, 1.1)
  ask(m.SetAnimation, m, q.anim or 0)
end
--- You, on it. A model does not fade with its frame: away in a fight and in a clean picture (while the phone opens: D.Unlock); dressed again after.
local function you(h, fresh)
  local m = h.me
  if not m then return end
  if D.ModelAway() then
    if not m.gone then m.gone = true m:Hide() end
    return
  end
  if m.gone then m.gone = nil m:Show() fresh = true end
  if fresh or not m.worn then m.worn = true ask(m.SetUnit, m, "player") stand(m, h.q) end
end
--- Every model on the picture away now (the interface went dark for a clean picture, or the phone opens). The next paint brings them back.
function D.WallAway(k)
  local h = k and k.heap
  if h and h.me and not h.me.gone then h.me.gone = true h.me:Hide() end
  if k and D.ShowAway then D.ShowAway(k) end
end
local function heap(k, w)
  local h, H = k.heap, L.heap
  local fresh = not k:IsShown()
  local q = type(w.heap) == "function" and ask(w.heap, fresh) or nil
  if type(q) ~= "table" or type(q.pics) ~= "table" then
    if h and h.on then h.on = nil h:Hide() h.word:Hide() h.falls = nil end
    return
  end
  if not h then
    h = CreateFrame("Frame", nil, k)
    k.heap = h
    h.pieces, h.spill, h.front = {}, {}, CreateFrame("Frame", nil, h)
    h.front:SetAllPoints(h)
    h.word = letters(k.top, "OVERLAY")
    h.word:SetPoint("BOTTOM", k.top, "BOTTOM", 0, H.word)
    h.me = ask(CreateFrame, "DressUpModel", nil, h) or nil
    if h.me then
      if h.me.EnableMouse then h.me:EnableMouse(false) end
      ask(h.me.SetScript, h.me, "OnModelLoaded", function(m) if h.q then stand(m, h.q) end end)
    end
  end
  local n, count = math.min(#q.pics, H.most), type(q.count) == "number" and q.count or #q.pics
  local key = table.concat({ w.key, D.W, D.H, n, count, tostring(q.anim), tostring(q.sink) }, "/")
  if h.on == key and not fresh then return you(h) end
  local more = h.wall == w.key and count > (h.count or count) and math.min(H.drop, count - h.count, n) or 0
  h.on, h.wall, h.count, h.q, h.falls = key, w.key, count, q, nil
  local size, gap, step = D.W * H.piece, D.W * H.gap, D.W * H.step
  h:SetSize(D.W, D.H)
  local i, top, edge = 0, 0, {}
  for r, many in ipairs(D.HeapRows(n)) do
    for j = 1, many do
      i = i + 1
      local t = piece(h, h.pieces, i, size, q.pics[i])
      -- (a heap, no brick wall: each lies a little off its place, the same way every time)
      t.hx = (j - (many + 1) / 2) * gap + (many > 1 and (i * 37 % 7 - 3) * size * 0.035 or 0)
      t.hy = H.floor + (r - 1) * step + (r > 1 and i * 53 % 5 * size * 0.03 or 0)
      t:ClearAllPoints()
      t:SetPoint("BOTTOM", h, "BOTTOM", t.hx, t.hy)
      if j == 1 or j == many then table.insert(edge, 1, t) end      -- (what lies open, the highest first)
    end
    top = (r - 1) * step + size * 0.7
  end
  for x = n + 1, #h.pieces do h.pieces[x]:Hide() end
  if more > 0 then
    h.falls = { at = now() }
    for x = 1, math.min(more, #edge) do h.falls[x] = edge[x] edge[x]:Hide() end
  end
  local tall = D.H * H.body
  local feet = H.floor + top - tall * (H.feet + (q.sink and H.sink or 0))
  -- (in it to the waist: pieces before you, two rows of them)
  for x = 1, q.sink and n > 0 and H.spill or 0 do
    local half, r = H.spill / 2, x > H.spill / 2 and 1 or 0
    local t = piece(h.front, h.spill, x, size, q.pics[(x - 1) % n + 1])
    t:ClearAllPoints()
    t:SetPoint("BOTTOM", h, "BOTTOM", (x - r * half - (half + 1) / 2) * gap + r * gap * 0.4, H.floor + top - size * 0.9 + r * step)
  end
  for x = q.sink and n > 0 and H.spill + 1 or 1, #h.spill do h.spill[x]:Hide() end
  T.Letters.Set(h.word, H.font)
  h.word:SetText(type(q.word) == "string" and q.word or "")
  local c = w.c[3]
  h.word:SetTextColor(tonumber(c:sub(1, 2), 16) / 255, tonumber(c:sub(3, 4), 16) / 255, tonumber(c:sub(5, 6), 16) / 255, 1)
  h.word:Show()
  h:Show()
  if h.me then
    h.me:ClearAllPoints()
    h.me:SetPoint("BOTTOM", h, "BOTTOM", 0, feet)
    h.me:SetSize(tall * H.wide, tall)
    stand(h.me, q)
    you(h, fresh)
  end
end
--- What falls, now: down onto its place, one small hop. All lie = nothing left to do.
local function falling(h, t)
  local H, on = L.heap, false
  for i, p in ipairs(h.falls) do
    local a = (t - h.falls.at - (i - 1) * H.after) / H.fall
    if a < 1 then on = true end
    if a > 0 then
      local up = a < 0.7 and 1 - (a / 0.7) ^ 2 or a < 1 and 0.03 * math.sin((a - 0.7) / 0.3 * math.pi) or 0
      p:SetPoint("BOTTOM", h, "BOTTOM", p.hx, p.hy + up * (D.H - p.hy))
      p:Show()
    end
  end
  if not on then h.falls = nil end
end
local function lie(h)
  for _, p in ipairs(h.falls) do p:SetPoint("BOTTOM", h, "BOTTOM", p.hx, p.hy) p:Show() end
  h.falls = nil
end
--- Every picture where it stands now: `x`, `y` = where you look (-1 to 1), `breath` = a little more than 1, `zoom` on the way out.
local function place(k, x, y, t, zoom)
  local W, H = D.W, D.H
  local base = math.max(W, H * L.shape)
  for i = 1, k.n or 0 do
    local p = k.pics[i]
    local l = p.l
    if l then
      local d = l.d or 0
      local s = zoom * (1 + math.sin(t * 0.8) * 0.0024 * d)
      local w, px, py
      if l.w then
        w = l.w * base * s
        px, py = l.x * W - w / 2, (l.top or 0) * H - (w / l.a) * (s - 1) / 2
        if l.drift then py = py + math.sin(t * 0.7) * 5 end
      else
        w = math.max(W, H * l.a) * (l.zoom or 1) * L.over * s
        px, py = (W - w) * (l.fx or 0.5), (H - w / l.a) * (l.fy or 0.5)
      end
      p:ClearAllPoints()
      px = px - x * d * 0.8
      if not l.w then px = math.min(0, math.max(W - w, px)) end      -- (one that fills the screen never leaves its edge, wherever it is cut)
      p:SetPoint("TOPLEFT", k.sheet, "TOPLEFT", px, -(py - (l.fy == 0 and math.abs(y) or y) * d * 0.5))
      p:SetSize(w, w / l.a)
    end
  end
  local h = k.heap
  if h and h.on then
    h:SetPoint("BOTTOM", k, "BOTTOM", -x * L.heap.d * 0.8, y * L.heap.d * 0.5)
    if h.falls then falling(h, t) end
  end
  if D.ShowPlace then D.ShowPlace(k, x, y) end
end
--- What of the phone shows on the lock: its pill and its home bar, in front of the picture.
function D.LockBoxes()
  local slots = D.Shape().body and D.Theme().slots or LK.Resolve("wall").slots
  local got = {}
  for _, o in ipairs(T.DeckLayout({ kind = "home", cards = {}, apps = 0, dock = 0 }, D.W, D.H, {}, slots)) do
    if o.kind == "pill" or o.kind == "home" then o.lift = 7 got[#got + 1] = o end
  end
  return got
end
function D.LockModel() return { page = "locked", view = { kind = "home", cards = {}, apps = 0, dock = 0 }, cards = {}, apps = {}, dock = {}, rows = {} } end
function D.LockPaint(f)
  local w = D.WallNow()
  local k = room(f)
  local lvl = (f:GetFrameLevel() or 1) + 1
  dress(k, w)
  heap(k, w)
  k:SetFrameLevel(lvl) k.clip:SetFrameLevel(lvl + 1) k.sheet:SetFrameLevel(lvl + 1) k.top:SetFrameLevel(lvl + 6)
  if k.face then k.face:SetFrameLevel(lvl + 2) end
  local h = k.heap
  if h and h.on then h:SetFrameLevel(lvl + 3) h.front:SetFrameLevel(lvl + 5) if h.me then h.me:SetFrameLevel(lvl + (h.q.sink and 2 or 4)) end end      -- (in it: behind the heap, only the waist up shows)
  if D.ShowPaint then D.ShowPaint(k, w, not k:IsShown()) end
  words(f, k, w)
  k:EnableMouse(not D.fight)                                -- (a fight: the mouse goes through the phone, through this too)
  if not k:IsShown() then k:SetAlpha(1) k:Show() end
  place(k, k.x or 0, k.y or 0, now(), 1)
  if D.GalleryPaint then D.GalleryPaint(k) end
  if not D.lockRun then k:SetAlpha(1) end
end

--- Two quick clicks on the home bar (Arn, 24 Dec: "2 clicks to lock phone"; it was three). The first one goes home as ever: the lock still
--- remembers where you were, and opens there again. One click too many does nothing: a third would open what the second locked, and the second
--- of two on the locked phone would go home.
function D.LockTap()
  if D.fight or D.visit or #D.walls == 0 then return false end
  local t, b = now(), D.lockTaps
  if D.openedAt and t - D.openedAt < L.tap then return true end
  if not b or t - b.t > L.tap then
    b = { n = 0, page = D.page or "home" }
    D.lockTaps = b
  end
  b.n, b.t = b.n + 1, t
  if b.n < L.taps then return false end
  D.lockTaps = nil
  return D.Lock(b.page)
end
--- Your own click on the locked phone (the picture, the bar).
function D.LockOpen()
  local t = now()
  if D.wallAll and D.Gallery then return D.Gallery(false) end      -- (the bar: back to the picture first)
  if D.lockedAt and t - D.lockedAt < L.tap then return false end
  if not D.Unlock() then return false end
  D.openedAt = t
  return true
end
function D.Lock(page)
  if D.surf ~= D.mainSurf then return D.Phone(D.Lock, page) end
  if D.fight or D.visit or not D.WallNow() then return false end
  D.locked = true
  if page then D.page = page end
  D.Mine().locked = true
  D.Save()
  D.lockSaid, D.lockedAt, D.openedAt = nil, now(), nil
  if not (D.frame and D.frame:IsShown()) then D.Show() else D.Skin() end
  D.lockRun = { t = 0, from = 0 }
  D.Paint()
  return true
end
--- YOU WENT AFK (Arn, 24 Dec: "when i go afk it should lock the phone"): locked, once for each time you go. A shut or folded phone stays that;
--- gone in a fight = when it is over; opened again while still away = open. Coming back opens nothing: your click does.
function D.AwayLook()
  if not T.DECK_LOGIN then return end
  if ask(UnitIsAFK, "player") ~= true then D.awayDone = nil return end
  if D.awayDone or D.fight or D.Store().sw.away == false then return end
  D.awayDone = true
  if D.frame and D.frame:IsShown() and not D.Locked() then D.Lock() end
end
local away = D.awayEvents or CreateFrame("Frame")
D.awayEvents = away
pcall(away.RegisterUnitEvent, away, "PLAYER_FLAGS_CHANGED", "player")
pcall(away.RegisterEvent, away, "PLAYER_REGEN_ENABLED")
away:SetScript("OnEvent", function() D.AwayLook() end)
--- Open: the picture goes, what was there before comes up out of it. `quick` = at once.
function D.Unlock(quick)
  if D.surf ~= D.mainSurf then return D.Phone(D.Unlock, quick) end
  if not D.locked then return false end
  local was = D.Locked()
  D.locked, D.lockTaps, D.wallAll = nil, nil, nil
  D.Mine().locked = nil
  D.Save()
  local f = D.frame
  if not f then return true end
  D.Skin()
  local k = f.lock
  local seen = was and not quick and not D.fight and f:IsShown() and k and k:IsShown()
  if k and not seen then k:Hide() end
  D.lockRun = seen and { t = 0, out = true } or nil
  if seen then D.WallAway(k) end
  if f:IsShown() then D.Paint() end
  if seen then D.LockTick(0) end
  return true
end
--- Everything as it stands when nothing moves (the end of the way, a fight, the phone folded on the way).
function D.LockRest()
  local f, r = D.frame, D.lockRun
  D.lockRun = nil
  local h = f and f.lock and f.lock.heap
  if h and h.falls then lie(h) end
  if not (f and r) then return end
  if f.lock then f.lock:SetAlpha(1) if not D.Locked() then f.lock:Hide() end end
  if r.out then
    for _, list in ipairs({ f.pieces, f.cardBoxes or {} }) do for _, w in ipairs(list) do w:SetAlpha(1) end end
    for w, at in pairs(r.at or {}) do w:ClearAllPoints() w:SetPoint("TOPLEFT", at[1], "TOPLEFT", at[2], -at[3]) end
  end
end

local function aim(f, k, t, el)
  local x, y
  if ask(f.IsMouseOver, f) then
    local cx, cy = ask(GetCursorPosition)
    local s, l, tp = ask(f.GetEffectiveScale, f), ask(f.GetLeft, f), ask(f.GetTop, f)
    if cx and s and s > 0 and l and tp then x, y = ((cx / s - l) / D.W - 0.5) * 2, ((tp - cy / s) / D.H - 0.5) * 2 end
  end
  if not x then                                              -- (nobody touches it: it drifts, and your character's turning moves it)
    local face = ask(GetPlayerFacing)
    if type(face) == "number" and k.facing then
      local by = (face - k.facing + math.pi) % (2 * math.pi) - math.pi
      k.turn = math.max(-1, math.min(1, (k.turn or 0) + by * 1.2))
    end
    k.facing, k.turn = type(face) == "number" and face or nil, (k.turn or 0) * (1 - math.min(1, el * 1.5))
    x, y = math.sin(t * 0.32) * 0.7 + k.turn, math.cos(t * 0.25) * 0.5
  end
  x, y = math.max(-1, math.min(1, x)), math.max(-1, math.min(1, y))
  local by = math.min(1, el * 3)
  k.x, k.y = (k.x or 0) + (x - (k.x or 0)) * by, (k.y or 0) + (y - (k.y or 0)) * by
end
--- The phone's own beat hands it the time (Deck.lua D.Wake).
function D.LockTick(el)
  local f, r = D.frame, D.lockRun
  local k = f and f.lock
  if not (k and k:IsShown()) then if r then D.LockRest() end return end
  if D.fight then return D.LockRest() end
  k.acc = (k.acc or 0) + (el or 0)
  if not r and k.acc < 1 / L.fps then return end
  el, k.acc = k.acc, 0
  local t = now()
  if D.ShowTick then D.ShowTick(k) end
  if not r then
    if D.GalleryHint then D.GalleryHint(k, ask(f.IsMouseOver, f) and true or false) end
    if D.wallAll then return end                              -- (behind the small ones nothing moves)
    aim(f, k, t, el)
    place(k, k.x, k.y, t, 1)
    if D.lockSaid and t - (D.lockSaidAt or 0) >= L.say then D.lockSaid = nil words(f, k, D.WallNow()) end
    return
  end
  r.t = r.t + el
  if not r.out then
    local a = r.t / L.in_
    if a >= 1 then D.lockRun = nil k:SetAlpha(1) return place(k, k.x or 0, k.y or 0, t, 1) end      -- (what falls onto the heap is still on its way)
    k:SetAlpha((r.from or 0) + (1 - (r.from or 0)) * out(a))
    aim(f, k, t, el)
    return place(k, k.x, k.y, t, 1.06 - 0.06 * out(a))
  end
  if r.t >= L.out then return D.LockRest() end
  k:SetAlpha(1 - out(r.t / (L.out * 0.7)))
  place(k, k.x or 0, k.y or 0, t, 1 + 0.09 * out(r.t / L.out))
  r.at = r.at or {}
  for _, w in ipairs(f.pieces) do
    if w:IsShown() and w.at and w.kind ~= "pill" and w.kind ~= "home" then
      local at = w.at
      local a = out((r.t - 0.04 - at[3] / math.max(1, D.H) * 0.2) / (L.out - 0.26))
      r.at[w] = at
      w:SetAlpha(a)
      w:ClearAllPoints()
      w:SetPoint("TOPLEFT", at[1], "TOPLEFT", at[2], -(at[3] + L.rise * (1 - a)))
    end
  end
  for _, b in ipairs(f.cardBoxes or {}) do b:SetAlpha(out((r.t - 0.12) / (L.out - 0.2))) end
end
