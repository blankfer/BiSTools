--[[
  BiSTheme / DeckGallery.lua  --  ALL WALLPAPERS, ON THE LOCKED PHONE (24 Dec 2026).

  Arn: "either a wallpaper app , or some indicatior in the locked screen that they can be changed, right clikc is good to change maybe hold
  right click to see all wallpapers". Not an app (home has its fifteen words): the locked phone itself.

    right-click               the next one that is yours (DeckWall.lua)
    HOLD right-click          all of them, as small phones: yours first, the rest dark. Under the mouse = its name, or what earns it.
                              Click one of yours = it is on. Right-click or the home bar = back to the picture.
    the mouse on the phone    two small lines at the foot say so, for `hint` seconds each time it comes

  D.Gallery(on)   open / shut (true, false, nil = the other way); from anywhere: an open phone is locked first
  A wallpaper's `small` = a little picture of all of it (w / h = the screen's); without one its glass is shown.
  LEAN: the game is asked once, at the opening; as many small phones as are in sight, whatever the number; an OnUpdate only while the list
  glides; no timer but the one that measures the hold.
]]
BiSTheme = BiSTheme or {}
local T = BiSTheme
local D = T.Deck
if not D or not T.DECK_READY or not D.LOCK then return end
local MINOR = 5                                             -- 24 Dec: the pictures stood behind their own dark ground (Arn's shot); your face on "Your face"
if (T.DECKGALLERY_MINOR or 0) >= MINOR then return end
T.DECKGALLERY_MINOR = MINOR

D.GALLERY = { hold = 0.4, hint = 4, across = 3, side = 14, gap = 8, head = 78, foot = 74, glide = 14, step = 1, me = 0.72 }
local G, L = D.GALLERY, D.LOCK

local function ask(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a, b = pcall(fn, ...)
  if ok and not (issecretvalue and (issecretvalue(a) or issecretvalue(b))) then return a, b end
end
local function now() return ask(GetTime) or 0 end
local function letters(p, size, layer)
  local s = p:CreateFontString(nil, layer or "OVERLAY")
  s:SetFont(D.FONT, size, "")
  s:SetTextColor(1, 1, 1, 1)
  if s.SetShadowOffset then s:SetShadowColor(0, 0, 0, 0.6) s:SetShadowOffset(1, -1) end
  s:SetWordWrap(false)
  return s
end
local function cut(owner, t)
  if owner.cutter == nil then
    local m = D.wallMask and ask(owner.CreateMaskTexture, owner) or false
    owner.cutter = m
    if m then m:SetTexture(D.wallMask, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE") m:SetAllPoints(owner) end
  end
  if owner.cutter then ask(t.AddMaskTexture, t, owner.cutter) end
end

-- WHAT THERE IS: asked once, when it opens ---------------------------------------------------------------------------------------------
local function look()
  local list, later, mine = {}, {}, 0
  for _, w in ipairs(D.walls) do
    local yes, far = D.WallGot(w)
    if yes then mine = mine + 1 end
    local to = yes and list or later
    to[#to + 1] = { w = w, mine = yes, far = far }
  end
  for _, x in ipairs(later) do list[#list + 1] = x end
  list.mine = mine
  return list
end
--- What a small phone says: its name; what earns it (a secret one: only its hint).
function D.GallerySays(x)
  if not x then return "", "" end
  if x.mine then return x.w.name, x.w.from and "from " .. x.w.from or x.far or "" end
  if x.w.hint then return "A secret one", x.w.hint end
  return x.w.name, (x.w.how or "Not yours yet") .. (x.far and ": " .. x.far or "")
end

-- THE SMALL PHONES ---------------------------------------------------------------------------------------------------------------------
local function insight(g) return ask(g.clip.IsMouseOver, g.clip) ~= false end      -- (one that slid under the edge is not for the mouse)
local function words(g, x)
  local a, b
  if g.says then return end                                 -- (the few on the store's first page have no words under them)
  if x then a, b = D.GallerySays(x)
  else a, b = "", "Click one to put it on" end
  if g.said == a .. "|" .. b then return end
  g.said = a .. "|" .. b
  D.Kit.fit(g.name, a, { 16, 14, 12, 11 }, "ink", nil, (D.W or 260) - 24)
  D.Kit.fit(g.how, b, { 12, 11, 10, 9 }, "ink2", nil, (D.W or 260) - 24)
  g.name:SetTextColor(1, 1, 1, 1) g.how:SetTextColor(1, 1, 1, 0.85)
end
local function cell(g, i)
  local c = g.cells[i]
  if c then return c end
  c = CreateFrame("Button", nil, g.sheet)
  g.cells[i] = c
  c.ring = CreateFrame("Frame", nil, c)
  c.ring:SetPoint("TOPLEFT", c, "TOPLEFT", -3, 3) c.ring:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", 3, -3)
  c.edge = c.ring:CreateTexture(nil, "BACKGROUND")
  c.edge:SetAllPoints(c.ring) c.edge:SetColorTexture(1, 1, 1, 1)      -- art
  cut(c.ring, c.edge)
  c.body = CreateFrame("Frame", nil, c)
  c.body:SetAllPoints(c)
  c.pic = c.body:CreateTexture(nil, "ARTWORK")
  c.pic:SetAllPoints(c.body)
  cut(c.body, c.pic)
  c.me = c.body:CreateTexture(nil, "OVERLAY")
  c.me:SetPoint("CENTER", c.body, "CENTER", 0, 0)
  c.mark = letters(c.body, 22)
  c.mark:SetPoint("CENTER", c.body, "CENTER", 0, 0)
  c:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  c:SetScript("OnEnter", function(self)
    if not insight(g) then return end
    g.over = self
    self.ring:Show()
    self.edge:SetVertexColor(1, 1, 1, self.on and 1 or 0.6)
    words(g, self.x)
  end)
  c:SetScript("OnLeave", function(self)
    if g.over == self then g.over = nil words(g, nil) end
    self.ring:SetShown(self.on and true or false)
    self.edge:SetVertexColor(1, 1, 1, 1)
  end)
  c:SetScript("OnClick", function(self, b)
    if g.pick then if b ~= "RightButton" and not D.fight and insight(g) then D.Phone(g.pick, self.x.w) end return end
    if b == "RightButton" then return D.Gallery(false) end
    if D.fight or not insight(g) then return end
    words(g, self.x)
    if not self.x.mine then return end                      -- (its words at the foot say what earns it)
    D.Gallery(false)
    if D.SetWall(self.x.w.key) then
      D.lockSaid, D.lockSaidAt = self.x.w.name, now()
      D.lockRun = { t = 0, from = 0.35 }
      D.Paint()
    end
  end)
  return c
end
local function dress(c, x, on)
  local w, key = x.w, x.w.key .. (x.mine and "+" or "-") .. (on and "*" or "")
  c.x, c.on = x, on
  if c.is == key then return end
  c.is = key
  local secret = not x.mine and w.hint and true or false
  c.pic:SetTexCoord(0, 1, 0, 1)
  if secret then c.pic:SetColorTexture(0.12, 0.12, 0.16, 1)      -- art
  elseif w.pop then local h = (w.c or {})[3] or "ffd23f" c.pic:SetColorTexture(tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255, 1)
  elseif w.small then c.pic:SetTexture((w.dir or "") .. w.small)
  elseif w.face then ask(SetPortraitTexture, c.pic, "player")
  elseif w.glass then c.pic:SetTexture((w.dir or "") .. w.glass)
  else c.pic:SetColorTexture(0.12, 0.12, 0.16, 1) end      -- art
  if w.face and not w.small then c.pic:SetTexCoord(0.22, 0.78, 0, 1) end
  if c.pic.SetDesaturated then c.pic:SetDesaturated(not x.mine) end
  local me = (w.pop or w.heap or w.face and w.small) and not secret and true or false      -- (your face before a painting another one has too: they looked the same)
  if me then ask(SetPortraitTexture, c.me, "player") if c.me.SetDesaturated then c.me:SetDesaturated(not x.mine) end end
  if not me and type(w.sign) == "string" and not secret then      -- (one that shows something live: its mark, it stands on a painting another one has too)
    me = true c.me:SetTexture(w.sign) if c.me.SetDesaturated then c.me:SetDesaturated(not x.mine) end
  end
  c.me:SetShown(me)
  local v = x.mine and 1 or 0.42
  c.pic:SetVertexColor(v, v, v, 1)
  c.mark:SetText(secret and "?" or "")
  c.ring:SetShown(on or false)
end
--- The small phones that are in sight now.
local function lay(g)
  local W, H = D.W or 260, D.H or 462
  local w = math.floor((W - 2 * G.side - (G.across - 1) * G.gap) / G.across)
  local h = math.floor(w / L.shape)
  local room, each = H - G.head - G.foot, h + G.gap
  g.each, g.rows = each, math.ceil(#g.list / G.across)
  g.most = math.max(0, g.rows * each - G.gap + 6 - room)
  g.at, g.to = math.max(0, math.min(g.at, g.most)), math.max(0, math.min(g.to, g.most))
  g.sheet:ClearAllPoints()
  g.sheet:SetPoint("TOPLEFT", g.clip, "TOPLEFT", 0, g.at)
  local first = math.max(0, math.floor((g.at - 3) / each))
  local seen = math.ceil(room / each) + 1
  local key = first .. "/" .. w .. "x" .. h .. "/" .. seen .. "/" .. #g.list
  if g.key == key then return end
  g.key = key
  local on = D.WallNow()
  local n = 0
  for r = first, math.min(g.rows, first + seen) - 1 do
    for q = 1, G.across do
      local x = g.list[r * G.across + q]
      if x then
        n = n + 1
        local c = cell(g, n)
        c:SetSize(w, h)
        c.me:SetSize(w * G.me, w * G.me)
        c:ClearAllPoints()
        c:SetPoint("TOPLEFT", g.sheet, "TOPLEFT", G.side + (q - 1) * (w + G.gap), -(r * each + 3))
        dress(c, x, on and on.key == x.w.key)
        c:Show()
      end
    end
  end
  for i = n + 1, #g.cells do g.cells[i]:Hide() end
end
local function glide(g, el)
  local by = g.to - g.at
  if math.abs(by) < 0.5 then g.at = g.to g:SetScript("OnUpdate", nil) g.moves = nil
  else g.at = g.at + by * math.min(1, (el or 0) * G.glide) end
  lay(g)
end
--- The wheel: a row of small phones a notch.
function D.GalleryScroll(by)
  local g = D.gallery
  if not (g and g:IsShown()) then return false end
  g.to = math.max(0, math.min(g.most, g.to + by * g.each * G.step))
  if g.to == g.at then return false end
  if not g.moves then g.moves = true g:SetScript("OnUpdate", glide) end
  return true
end
local function build(k)
  local g = CreateFrame("Button", nil, k)
  D.gallery = g
  g:Hide()
  g:SetAllPoints(k)
  g.cells, g.at, g.to = {}, 0, 0
  g.bg = g:CreateTexture(nil, "BACKGROUND")
  g.bg:SetAllPoints(g) g.bg:SetColorTexture(0.03, 0.03, 0.05, 0.86)      -- art
  cut(g, g.bg)
  g:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  g:SetScript("OnClick", function(_, b) if b == "RightButton" then D.Gallery(false) end end)
  g:EnableMouseWheel(true)
  g:SetScript("OnMouseWheel", function(_, d) if not D.fight then D.GalleryScroll(-(d or 0)) end end)
  g:RegisterForDrag("LeftButton")
  local f = k:GetParent()
  g:SetScript("OnDragStart", function() f:GetScript("OnDragStart")(f) end)
  g:SetScript("OnDragStop", function() f:GetScript("OnDragStop")(f) end)
  g.clip = CreateFrame("Frame", nil, g)
  g.clip:SetPoint("TOPLEFT", g, "TOPLEFT", 0, -G.head) g.clip:SetPoint("BOTTOMRIGHT", g, "BOTTOMRIGHT", 0, G.foot)
  if g.clip.SetClipsChildren then pcall(g.clip.SetClipsChildren, g.clip, true) end
  g.sheet = CreateFrame("Frame", nil, g.clip)
  g.sheet:SetSize(10, 10)
  g.head, g.count, g.name, g.how = letters(g, 20), letters(g, 12), letters(g, 16), letters(g, 12)
  g.head:SetPoint("BOTTOMLEFT", g, "TOPLEFT", G.side, -(G.head - 12)) g.head:SetText("Wallpapers")
  g.count:SetPoint("BOTTOMRIGHT", g, "TOPRIGHT", -G.side, -(G.head - 14))
  g.name:SetPoint("BOTTOM", g, "BOTTOM", 0, 42)
  g.how:SetPoint("BOTTOM", g, "BOTTOM", 0, 24)
  return g
end

-- OPEN AND SHUT ------------------------------------------------------------------------------------------------------------------------
--- The clock and the words of the picture step out while all of them are up (they showed through), and the line of what waits while the hint
--- stands in its place under a sign.
local function quiet(k, on)
  local hint = k.hint and k.hint:IsShown() and k.badge:IsShown()
  for _, s in ipairs({ k.date, k.time, k.wait, k.badge, k.title }) do s:SetAlpha((on or hint and s == k.wait) and 0 or 1) end
end
--- D.LockPaint calls it at every paint of the locked phone.
function D.GalleryPaint(k)
  local g = D.gallery
  if D.fight then D.wallAll = nil end
  if not D.wallAll then
    if g and g:IsShown() then g:Hide() g:SetScript("OnUpdate", nil) g.moves, g.over, g.list = nil, nil, nil quiet(k, false) end
    return false
  end
  g = g or build(k)
  local lvl = (k:GetFrameLevel() or 1) + 7
  -- A FRAME THAT CUTS IS DRAWN WHOLE AT ITS OWN LEVEL, whatever its children say: on the level of the dark ground it lay behind it.
  g:SetFrameLevel(lvl) g.clip:SetFrameLevel(lvl + 1) g.sheet:SetFrameLevel(lvl + 1)
  if not g:IsShown() then
    g.list, g.key, g.said, g.over = look(), nil, nil, nil
    g.at, g.to = 0, 0
    for _, c in ipairs(g.cells) do c.is = nil end
    g.count:SetText(g.list.mine .. " of " .. #g.list .. " yours")
    g:Show()
    if k.hint then k.hint:Hide() end
    quiet(k, true)
    words(g, nil)
  end
  lay(g)
  for _, c in ipairs(g.cells) do c.ring:SetFrameLevel(lvl + 2) c.body:SetFrameLevel(lvl + 3) end
  return true
end
function D.Gallery(on)
  if D.surf ~= D.mainSurf then return D.Phone(D.Gallery, on) end
  if on == nil then on = not D.wallAll end
  if on then
    if D.fight or D.visit or #D.walls == 0 then return false end
    if not D.Locked() and not D.Lock() then return false end
    D.lockRun = nil
    D.wallAll = true
  else
    if not D.wallAll then return false end
    D.wallAll = nil
  end
  D.Paint()
  return true
end

-- A FEW OF THEM ON A PAGE (25 Dec 2026, Arn: "have them select a theme wallpaper at onboard like store"): the hero `art = "walls"`, for a new phone ---------
--- The ones that are yours, at most `n`, the one that is on among them; and how many there are to earn.
function D.WallFew(n)
  local mine, few, on = {}, {}, D.WallNow()
  for _, w in ipairs(D.walls) do if D.WallGot(w) then mine[#mine + 1] = w end end
  local seen = false
  for i = 1, math.min(n or 4, #mine) do few[i] = mine[i] if on and mine[i].key == on.key then seen = true end end
  if on and not seen and #few > 0 then few[#few] = on end
  return few, #D.walls - #mine
end
--- How much of the page's height `n` of them side by side take.
function D.WallShare(n) return ((D.W - 40 - (n - 1) * G.gap) / n / L.shape + 14) / D.H end
function D.HERO.walls(w, o, h) D.wallsAt = { w = w, o = o, h = h } end
--- Called at the end of every paint. It stands ON the picture's own box, so it goes where that goes (the list's sheet cuts it, too).
function D.WallsShow()
  local at, g = D.wallsAt, D.wallFew
  D.wallsAt = nil
  if not at or D.fight then if g and g:IsShown() then g:Hide() end return false end
  if not g then
    g = CreateFrame("Frame", nil, at.w)
    D.wallFew = g
    g.sheet, g.clip, g.cells, g.says = g, g, {}, true
  end
  g:SetParent(at.w)
  g:ClearAllPoints()
  g:SetAllPoints(at.w)
  local lvl = (at.w:GetFrameLevel() or 1) + 2
  g:SetFrameLevel(lvl)
  g.pick = at.h.pick
  local list, on = at.h.list or {}, D.WallNow()
  local n = #list
  local w = math.floor(math.min((at.o.w - 12 - (n - 1) * G.gap) / math.max(n, 1), (at.o.h - 10) * L.shape))
  local h = math.floor(w / L.shape)
  local x0, y0 = (at.o.w - n * w - (n - 1) * G.gap) / 2, (at.o.h - h) / 2
  for i, wall in ipairs(list) do
    local c = cell(g, i)
    c:SetSize(w, h)
    c.me:SetSize(w * G.me, w * G.me)
    c:ClearAllPoints()
    c:SetPoint("TOPLEFT", g, "TOPLEFT", x0 + (i - 1) * (w + G.gap), -y0)
    c:SetFrameLevel(lvl + 1) c.ring:SetFrameLevel(lvl + 2) c.body:SetFrameLevel(lvl + 3)
    dress(c, { w = wall, mine = true }, at.h.on and on and on.key == wall.key or false)
    c:Show()
  end
  for i = n + 1, #g.cells do g.cells[i]:Hide() end
  g:Show()
  return true
end

-- HOLDING THE RIGHT BUTTON -------------------------------------------------------------------------------------------------------------
--- Down on the picture: still down `hold` seconds later = all of them. The click that ends it is then not "the next one".
function D.GalleryDown(k)
  k.held = nil
  local mark = {}
  k.down = mark
  if not (C_Timer and C_Timer.After) then return end
  C_Timer.After(G.hold, function()
    if k.down ~= mark or not D.Locked() or D.wallAll then return end
    k.down = nil
    if ask(IsMouseButtonDown, "RightButton") == false then return end
    k.held = D.Gallery(true) or nil
  end)
end
function D.GalleryUp(k) k.down = nil end

-- THE LINE THAT SAYS SO ----------------------------------------------------------------------------------------------------------------
--- Under the mouse for `hint` seconds, each time it comes to the locked phone. Called by its beat (thirty a second); writes on a change only.
function D.GalleryHint(k, over)
  local s = k.hint
  if not over or D.wallAll or D.fight then
    k.hintAt = nil
    if s and s:IsShown() then s:Hide() quiet(k, D.wallAll) end
    return false
  end
  k.hintAt = k.hintAt or now()
  local on = now() - k.hintAt < G.hint
  if on and not s then
    s = letters(k.top, 11)
    k.hint = s
    s:SetPoint("BOTTOM", k.top, "BOTTOM", 0, 24)
    s:SetText("Right-click: next wallpaper.  Hold: all")
  end
  if s and (s:IsShown() ~= on or not s.was) then s.was = true s:SetShown(on) quiet(k, false) end
  return on
end
