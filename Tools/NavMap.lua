-- BiSTools / Tools / NavMap.lua - THE CIRCLE MAP (NS.NavMap, 23 Dec 2026): ground Nav stays out of, thing by thing.
--
-- Arn, 23 Dec: "this is probably the only one that I'd like to open a window to add exclusion zones for an item by item. For blood we
-- open a zone where we are, and when I run a whole map loop I decide this area is just hard to navigate or too many mobs, so I draw a
-- circle around it and the navigation ignores that area".
--   A window (1.43:1), the zone's own map in it, that thing's spots as dots, the loop as a line. Drag from the middle of the bad ground
--   outwards = a circle; click a circle = gone; UNDO takes the last one back. Saved for this thing and this zone (N.AddCircle); the
--   running trip changes at once. The spots inside are never a stop - the way to another one may still cross (PathLab picks it).
local _, NS = ...
local N, Q = NS.Nav, NS.NavFind
local M = {}
NS.NavMap = M

M.W, M.H = 778, 544                                        -- 1.43:1
M.AW, M.AH = 720, 480                                      -- the map (3:2, as the client's)
M.LEAST = 20                                               -- yards: a smaller drag is a click
M.MOST = 1500
M.EVERY = 0.2
M.DOTS, M.LINES = 400, 200

local ask = Q.ask
local function rgb(name) return BiSTheme.rgb(name) end

local function tex(parent, layer, name, a)
  local t = parent:CreateTexture(nil, layer)
  local r, g, b = rgb(name)
  t:SetColorTexture(r, g, b, a or 1)
  return t
end
local function word(parent, size, name)
  local s = parent:CreateFontString(nil, "OVERLAY")
  s:SetFont((BiSTheme.Deck and BiSTheme.Deck.FONT) or "Fonts\\FRIZQT__.TTF", size, "")
  s:SetTextColor(rgb(name))
  return s
end
local function button(parent, w, fn)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(w, 22)
  b.fill = tex(b, "BACKGROUND", "accentSoft", 1)
  b.fill:SetAllPoints()
  b.label = word(b, 11, "ink")
  b.label:SetPoint("CENTER")
  b:SetScript("OnClick", fn)
  b:SetScript("OnEnter", function(self) self.fill:SetColorTexture(rgb("accent")) end)
  b:SetScript("OnLeave", function(self) local r, g, bl = rgb("accentSoft") self.fill:SetColorTexture(r, g, bl, 1) end)
  return b
end

--- A place on the window's map (0-1 from its top left) -> pixels from the art's bottom left, for a line.
local function px(x, y) return x * M.AW, (1 - y) * M.AH end
--- Yards -> pixels across this zone.
local function perYard()
  local r = M.map and Q.Rect(M.map)
  return r and M.AW / math.abs(r.dw) or 1
end
--- Where the mouse is on the map, 0-1; nil = off it.
function M.Mouse()
  local a = M.frame.art
  local x, y = ask(rawget(_G, "GetCursorPosition"))
  local s, l, b = ask(a.GetEffectiveScale, a), ask(a.GetLeft, a), ask(a.GetBottom, a)
  if not (type(x) == "number" and type(s) == "number" and type(l) == "number" and type(b) == "number") then return nil end
  x, y = (x / s - l) / M.AW, 1 - (y / s - b) / M.AH
  if x < 0 or x > 1 or y < 0 or y > 1 then return nil end
  return x, y
end
--- The circle under a place (the smallest one, when they lie over each other).
function M.CircleAt(x, y)
  local o = Q.Spot(M.map, x, y)
  local best, br
  for i, c in ipairs(N.Circles(M.thing.key, M.map)) do
    local q = Q.Spot(M.map, c.x, c.y)
    if o and Q.Yards(q, o.n, o.w) <= c.r and (not br or c.r < br) then best, br = i, c.r end
  end
  return best
end
function M.Down()
  local x, y = M.Mouse()
  M.drag = x and { x = x, y = y, r = 0 } or nil
end
function M.Move()
  local d = M.drag
  if not d then return end
  local x, y = M.Mouse()
  if not x then return end                                    -- (off the map: as big as it was)
  local a, b = Q.Spot(M.map, d.x, d.y), Q.Spot(M.map, x, y)
  d.r = math.min(M.MOST, Q.Yards(a, b.n, b.w))
  M.Circles()
end
function M.Up(button)
  local d = M.drag
  M.drag = nil
  if not d then return end
  if button == "RightButton" or d.r < M.LEAST then
    local i = M.CircleAt(d.x, d.y)
    if i then N.DropCircle(M.thing.key, M.map, i) else M.Circles() end
  else N.AddCircle(M.thing.key, M.map, d.x, d.y, d.r) end
end

local function build()
  local f = CreateFrame("Frame", "BiSToolsNavMap", UIParent)
  M.frame = f
  f:SetSize(M.W, M.H)
  f:SetPoint("CENTER")
  f:SetFrameStrata("DIALOG")
  f:SetMovable(true)
  f:SetClampedToScreen(true)
  f:EnableMouse(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving)
  f:SetScript("OnDragStop", NS.LetGo)
  tex(f, "BACKGROUND", "ground", 0.97):SetAllPoints()
  f.title = word(f, 13, "ink")
  f.title:SetPoint("TOPLEFT", 29, -10)
  f.prev = button(f, 24, function() M.Zone(-1) end)
  f.next = button(f, 24, function() M.Zone(1) end)
  f.prev.label:SetText("<")
  f.next.label:SetText(">")
  f.close = button(f, 24, function() M.Close() end)
  f.close.label:SetText("x")
  f.close:SetPoint("TOPRIGHT", -5, -6)
  f.next:SetPoint("TOPRIGHT", -41, -6)
  f.prev:SetPoint("RIGHT", f.next, "LEFT", -4, 0)
  local a = CreateFrame("Frame", nil, f)
  f.art = a
  a:SetSize(M.AW, M.AH)
  a:SetPoint("TOP", 0, -32)
  if a.SetClipsChildren then a:SetClipsChildren(true) end
  a:EnableMouse(true)
  a:SetScript("OnMouseDown", M.Down)
  a:SetScript("OnMouseUp", function(_, b) M.Up(b) end)
  tex(a, "BACKGROUND", "sunken", 1):SetAllPoints()
  a.pieces, a.rings, a.dots, a.lines = {}, {}, {}, {}
  -- (the marks on a frame of their own, over the map's pieces)
  f.over = CreateFrame("Frame", nil, a)
  f.over:SetAllPoints(a)
  f.me = tex(f.over, "OVERLAY", "ink", 1)
  f.me:SetSize(8, 8)
  f.foot = word(f, 11, "ink2")
  f.foot:SetPoint("BOTTOMLEFT", 29, 10)
  f.undo = button(f, 60, function() local n = #N.Circles(M.thing.key, M.map) if n > 0 then N.DropCircle(M.thing.key, M.map, n) end end)
  f.undo.label:SetText("UNDO")
  f.whole = button(f, 110, function() M.Go("all") end)
  f.whole.label:SetText("WHOLE ZONE")
  f.best = button(f, 100, function() M.Go("best") end)
  f.best.label:SetText("BEST LOOP")
  f.best:SetPoint("BOTTOMRIGHT", -29, 5)
  f.whole:SetPoint("RIGHT", f.best, "LEFT", -6, 0)
  f.undo:SetPoint("RIGHT", f.whole, "LEFT", -6, 0)
  f:SetScript("OnUpdate", function(self, el)
    M.Move()
    self.acc = (self.acc or 0) + (el or 0)
    if self.acc >= M.EVERY then self.acc = 0 M.Me() end
  end)
  f:SetScript("OnHide", function(self) M.drag = nil NS.LetGo(self) end)
  if UISpecialFrames then table.insert(UISpecialFrames, "BiSToolsNavMap") end   -- Escape closes it
  f:Hide()
  return f
end

--- The zone's own picture (Tools/Overlay.lua's pieces), as wide as the window's map.
function M.Art()
  local a = M.frame.art
  for _, t in ipairs(a.pieces) do t:Hide() end
  local C = rawget(_G, "C_Map") or {}
  local l = ask(C.GetMapArtLayers, M.map)
  local L = type(l) == "table" and l[1]
  if not (L and NS.Overlay and NS.Overlay.Pieces and tonumber(L.layerWidth) and L.layerWidth > 0) then return false end
  local k, ky = M.AW / L.layerWidth, M.AH / L.layerHeight
  for i, p in ipairs(NS.Overlay.Pieces(M.map, L, true)) do
    local t = a.pieces[i]
    if not t then t = a:CreateTexture(nil, "ARTWORK") a.pieces[i] = t end
    t:SetDrawLayer(p[8] or "ARTWORK")
    t:SetTexture(p[1])
    t:SetTexCoord(0, p[4] / p[6], 0, p[5] / p[7])
    t:SetSize(p[4] * k, p[5] * ky)
    t:ClearAllPoints()
    t:SetPoint("TOPLEFT", a, "TOPLEFT", p[2] * k, -p[3] * ky)
    t:SetVertexColor(0.75, 0.75, 0.8)                       -- the map a little darker, so the dots speak -- art
    t:Show()
  end
  return true
end
function M.Circles()
  local over, rings, k = M.frame.over, M.frame.art.rings, perYard()
  local used = 0
  local function ring(c, name)
    used = used + 1
    local t = rings[used]
    if not t then
      t = over:CreateTexture(nil, "ARTWORK")
      t:SetTexture("Interface\\AddOns\\BiSTools\\Media\\NavRing")
      rings[used] = t
    end
    local d = math.max(4, c.r * 2 * k)
    t:SetVertexColor(rgb(name))
    t:SetSize(d, d)
    t:ClearAllPoints()
    t:SetPoint("CENTER", over, "TOPLEFT", c.x * M.AW, -c.y * M.AH)
    t:Show()
  end
  for _, c in ipairs(N.Circles(M.thing.key, M.map)) do ring(c, "red") end
  if M.drag and M.drag.r > 0 then ring(M.drag, "gold") end
  for i = used + 1, #rings do rings[i]:Hide() end
end
function M.Me()
  local n, w, inst = Q.Me()
  local r = Q.Rect(M.map)
  local me = M.frame.me
  local x, y
  if n and r and r.inst == inst then x, y = (w - r.w) / r.dw, (n - r.n) / r.dn end
  if not x or x < 0 or x > 1 or y < 0 or y > 1 then me:Hide() return end
  me:ClearAllPoints()
  me:SetPoint("CENTER", M.frame.over, "TOPLEFT", x * M.AW, -y * M.AH)
  me:Show()
end
--- This zone's spots of the thing: all, and the ones that count.
function M.Here()
  local all = {}
  for _, p in ipairs(M.thing.spots or {}) do if p.m == M.map then all[#all + 1] = p end end
  local kept, out = N.Kept(M.thing.key, all)
  return all, kept, out
end
function M.Paint()
  local f = M.frame
  if not (f and f:IsShown() and M.thing) then return end
  local a, over = f.art, f.over
  local all, kept, out = M.Here()
  local name = M.thing.title
  if #name > 80 then name = #M.thing.parts .. " things" end
  f.title:SetText(("%s  -  %s"):format(name, Q.MapName(M.map) or "?"))
  local whole = M.show ~= "best"
  local loop, len
  if M.thing.parts then local o = N.Round(M.thing, kept, whole and "all" or "best") loop, len = o.order, o.len      -- (several things: summed a few ms a frame, then painted again)
  else loop, len = Q.Loop(kept, not whole and Q.LOOP or nil) end
  local dots, lines = 0, 0
  for _, p in ipairs(all) do
    if dots >= M.DOTS then break end
    dots = dots + 1
    local t = a.dots[dots]
    if not t then t = over:CreateTexture(nil, "OVERLAY") a.dots[dots] = t end
    t:SetColorTexture(rgb(N.Out(M.thing.key, p) and "red" or "gold"))
    t:SetSize(5, 5)
    t:ClearAllPoints()
    t:SetPoint("CENTER", over, "TOPLEFT", p.x * M.AW, -p.y * M.AH)
    t:Show()
  end
  for i = 1, loop and math.min(#loop, M.LINES) or 0 do
    local p, q = loop[i], loop[i % #loop + 1]
    lines = lines + 1
    local l = a.lines[lines]
    if not l then
      l = over:CreateLine(nil, "BORDER")
      l:SetTexture("Interface\\Buttons\\WHITE8X8")
      l:SetThickness(2)
      a.lines[lines] = l
    end
    local r, g, b = rgb("accent")
    l:SetVertexColor(r, g, b, 0.85)
    l:SetStartPoint("BOTTOMLEFT", over, px(p.x, p.y))
    l:SetEndPoint("BOTTOMLEFT", over, px(q.x, q.y))
    l:Show()
  end
  for i = dots + 1, #a.dots do a.dots[i]:Hide() end
  for i = lines + 1, #a.lines do a.lines[i]:Hide() end
  M.Circles()
  M.Me()
  local tail = out > 0 and (", %d left out"):format(out) or ""
  f.foot:SetText(#all == 0 and "Nothing known in this zone" or ("Drag = circle, click it = gone. %d spots%s%s"):format(#kept, tail,
    len and (", loop %.1f min"):format(len / N.RIDE / 60) or ""))
  M.words = f.foot:GetText()
end
--- The zones this thing is in.
local function zones() return Q.ByZone(M.thing.spots or {}) end
function M.Zone(step)
  local l = zones()
  if #l == 0 then return end
  local at = 1
  for i, z in ipairs(l) do if z.map == M.map then at = i end end
  M.map = l[(at - 1 + step) % #l + 1].map
  M.drag = nil
  M.Art()
  M.Paint()
end
function M.Go(loop)
  local _, kept = M.Here()
  M.show = loop
  if #kept >= 3 then N.Go(M.thing, { spots = (M.Here()), loop = loop }) end
  M.Paint()
end
--- Open on the zone you stand in when it has some, else the one with the most.
function M.Open(thing)
  M.thing = thing
  if not M.frame then build() end
  local C = rawget(_G, "C_Map") or {}
  local here = ask(C.GetBestMapForUnit, "player")
  local l = zones()
  M.map = l[1] and l[1].map
  for _, z in ipairs(l) do if z.map == here then M.map = here end end
  if not M.map then return false end
  M.show = N.trip and N.trip.loop == "best" and "best" or "all"
  M.frame:Show()
  M.Art()
  M.Paint()
  return true
end
function M.Close() if M.frame then M.frame:Hide() end end
