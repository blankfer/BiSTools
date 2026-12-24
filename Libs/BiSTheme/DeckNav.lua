--[[
  BiSTheme / DeckNav.lua  --  THE BIG ARROW (23 Dec 2026).

  Arn, 23 Dec: "I'll follow the arrow to the nearest one"; of the sketches (https://claude.ai/artifact/SsYWpD1z53Ebe1Q7Mc57pt) he
  picked phone 2: one huge arrow, one number, and a strip of map under them. A page's hero:
    hero = fn -> { art = "nav", share = 0.55 (of the page's height), file = the arrow's picture (points up), big = "112 yd",
      small = "Blood of Heroes", ink, dim = true (nothing to point at: the arrow is faint),
      turn = fn -> radians | nil (0 = straight ahead, + = to the left: asked D.NAV_FPS times a second while shown),
      map = fn -> { line = { x1, y1, x2, y2, ... }, dots = { { x, y, ink, size }, ... }, reach = yards from you to the strip's top } }
        (yards from you: x to the right, y ahead; asked D.NAV_MAP times a second) }
  Data in, never a frame, as everywhere in the deck. LEAN: its own frame turns the arrow, and only while it is shown.
]]
BiSTheme = BiSTheme or {}
local T = BiSTheme
local D = T.Deck
if not D or not T.DECK_READY then return end
local MINOR = 3                                           -- 3 (23 Dec): in the colours of the look
if (T.DECKNAV_MINOR or 0) >= MINOR then return end
T.DECKNAV_MINOR = MINOR

D.NAV_FPS, D.NAV_MAP = 20, 8
D.NAV_LINES, D.NAV_DOTS = 24, 16                           -- at most: the strip is small
D.NAV_STRIP = 0.34                                         -- the map's share of the card, when there is room for one

local function rgb(name) return D.Kit.rgb(name) end        -- (the phone's own look, never the family's palette)

--- One line of the strip cut to its box (Liang-Barsky); nil = none of it is inside.
function D.NavClip(x1, y1, x2, y2, w, h)
  local a, b, dx, dy = 0, 1, x2 - x1, y2 - y1
  for _, e in ipairs({ { -dx, x1 }, { dx, w - x1 }, { -dy, y1 }, { dy, h - y1 } }) do
    local p, q = e[1], e[2]
    if p == 0 then if q < 0 then return nil end
    else
      local r = q / p
      if p < 0 then if r > b then return nil end a = math.max(a, r)
      else if r < a then return nil end b = math.min(b, r) end
    end
  end
  return x1 + a * dx, y1 + a * dy, x1 + b * dx, y1 + b * dy
end

local function build(w)
  local n = CreateFrame("Frame", nil, w)
  w.nav = n
  n:SetAllPoints(w)
  n.lines, n.dots = {}, {}
  n.arrow = n:CreateTexture(nil, "ARTWORK")
  n.a = n:CreateFontString(nil, "OVERLAY")
  n.c = n:CreateFontString(nil, "OVERLAY")
  n.strip = n:CreateTexture(nil, "BACKGROUND")
  n.me = n:CreateTexture(nil, "OVERLAY")
  n:SetScript("OnUpdate", function(self, el)
    self.acc, self.mapAcc = (self.acc or 0) + (el or 0), (self.mapAcc or 0) + (el or 0)
    if self.acc < 1 / D.NAV_FPS then return end
    self.acc = 0
    D.NavTurn(self)
    if self.mapAcc >= 1 / D.NAV_MAP then self.mapAcc = 0 D.NavMap(self) end
  end)
  return n
end

function D.NavTurn(n)
  local ok, rad = pcall(n.h.turn or error)
  rad = ok and type(rad) == "number" and rad or nil
  if rad then n.arrow:SetRotation(rad) end
  local a = (n.h.dim or not rad) and 0.25 or 1
  if n.alpha ~= a then n.alpha = a n.arrow:SetAlpha(a) end
end

function D.NavMap(n)
  local lines, dots = 0, 0
  local ok, m
  if n.sh then ok, m = pcall(n.h.map or error) end
  if ok and type(m) == "table" then
    local W, H = n.sw, n.sh
    local x0, y0 = W / 2, H * 0.2                          -- (you: low in the strip, what is ahead over you)
    local k = (H - y0 - 6) / math.max(20, m.reach or 100)
    local r, g, b = rgb("accent")
    local p = m.line or {}
    for i = 1, #p - 3, 2 do
      if lines >= D.NAV_LINES then break end
      local ax, ay, bx, by = D.NavClip(x0 + p[i] * k, y0 + p[i + 1] * k, x0 + p[i + 2] * k, y0 + p[i + 3] * k, W, H)
      if ax then
        lines = lines + 1
        local l = n.lines[lines]
        if not l then
          l = n:CreateLine(nil, "ARTWORK")
          l:SetTexture("Interface\\Buttons\\WHITE8X8")               -- (never SetColorTexture on a Line: _bisdev lint line-paint)
          l:SetThickness(3)
          n.lines[lines] = l
        end
        l:SetVertexColor(r, g, b, 0.9)
        l:SetStartPoint("BOTTOMLEFT", n, n.sx + ax, n.sy + ay)
        l:SetEndPoint("BOTTOMLEFT", n, n.sx + bx, n.sy + by)
        l:Show()
      end
    end
    for _, d in ipairs(m.dots or {}) do
      if dots >= D.NAV_DOTS then break end
      local s = d[4] or 5
      local x, y = x0 + d[1] * k, y0 + d[2] * k
      if x >= s and x <= W - s and y >= s and y <= H - s then
        dots = dots + 1
        local t = n.dots[dots]
        if not t then t = n:CreateTexture(nil, "OVERLAY") n.dots[dots] = t end
        t:SetColorTexture(rgb(d[3] or "gold"))
        t:SetSize(s, s)
        t:ClearAllPoints()
        t:SetPoint("CENTER", n, "BOTTOMLEFT", n.sx + x, n.sy + y)
        t:Show()
      end
    end
    n.me:Show()
  else n.me:Hide() end
  for i = lines + 1, #n.lines do n.lines[i]:Hide() end
  for i = dots + 1, #n.dots do n.dots[i]:Hide() end
end

D.NAV_SWING = 0.56
function D.HERO.nav(w, o, h)
  local n = w.nav or build(w)
  n.h = h
  local strip = h.map and o.h >= 130
  n.sw, n.sh = strip and o.w - 12 or nil, strip and math.floor(o.h * D.NAV_STRIP) or nil
  n.sx, n.sy = 6, 6
  local top = strip and o.h - n.sh - 10 or o.h
  -- room for it turned any way: its corners swing D.NAV_SWING sides from its middle (23 Dec, live: its tip ran into the number)
  local side = math.floor(math.max(24, math.min(o.w * 0.5, (top - 54) / (2 * D.NAV_SWING))))
  if n.arrow.file ~= h.file then n.arrow.file = h.file n.arrow:SetTexture(h.file) end
  n.arrow:SetVertexColor(rgb(h.ink or "accent"))
  n.arrow:SetSize(side, side)
  n.arrow:ClearAllPoints()
  n.arrow:SetPoint("CENTER", n, "TOP", 0, -(4 + side * D.NAV_SWING))
  D.Kit.fit(n.a, h.big or "", { 30, 26, 22, 18 }, "ink", "CENTER", o.w - 12)
  n.a:ClearAllPoints()
  n.a:SetPoint("BOTTOM", n, "TOP", 0, -(top - 18))
  D.Kit.fit(n.c, h.small or "", { 13, 12, 11, 10 }, "ink2", "CENTER", o.w - 12)
  n.c:ClearAllPoints()
  n.c:SetPoint("BOTTOM", n, "TOP", 0, -(top - 3))
  if strip then
    local r, g, b = rgb("sunken")
    n.strip:SetColorTexture(r, g, b, 0.7)
    n.strip:ClearAllPoints()
    n.strip:SetPoint("BOTTOMLEFT", n, "BOTTOMLEFT", n.sx, n.sy)
    n.strip:SetSize(n.sw, n.sh)
    n.strip:Show()
    n.me:SetColorTexture(rgb("ink"))
    n.me:SetSize(6, 6)
    n.me:ClearAllPoints()
    n.me:SetPoint("CENTER", n, "BOTTOMLEFT", n.sx + n.sw / 2, n.sy + n.sh * 0.2)
  else n.strip:Hide() end
  w.aloud = tostring(h.big or "") .. ", " .. tostring(h.small or "")
  n:Show()
  D.NavTurn(n)
  D.NavMap(n)
end
