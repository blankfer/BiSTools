--[[
  BiSTheme / DeckScroll.lua  --  THE LIST GLIDES (23 Dec 2026, Arn: "can we have smooth scrolling on the phone right now its like page
  scrolling i want ios style scrolling with that bounce" - his shots: a notch of the wheel jumped a whole row, and a row that did not fit
  left a hole over the button).

  A page's rows stand in a window of their own (f.list, it cuts what sticks out) on a sheet (f.list.body) that slides. A notch of the wheel
  gives the sheet a push (D.GLIDE.notch px; quick notches push harder), it runs out softly; past an end it gives a little and comes back.
  D.skip stays what it was - how many rows are over the top - only it may now stand between two (2.4): an app that says D.skip = 0 is at the
  top, as before.

  LEAN: moving the sheet is one SetPoint a frame. A paint only when a row comes in at an edge, with the page's words of the last paint (no app
  is asked); one fresh paint when it stands. Nothing runs when nothing moves. The secure buttons (DeckOverlay.lua) are away while it moves.
]]
BiSTheme = BiSTheme or {}
local T = BiSTheme
local D = T.Deck
if not D or not T.DECK_READY then return end
local MINOR = 1
if (T.DECKSCROLL_MINOR or 0) >= MINOR then return end
T.DECKSCROLL_MINOR = MINOR

-- notch: px a notch; quick: s between two notches that count as one spin, each `more` harder up to `most` times; run / back: how fast it gets
-- there / comes back from past an end (a second); give: px it can be pulled past an end at the very most; hold: s before it comes back;
-- edge: px the window is taller than the list at each end (a box stands 3 px out of its rows)
D.GLIDE = { notch = 58, quick = 0.12, more = 0.45, most = 4, run = 13, back = 10, give = 90, far = 110, hold = 0.09, edge = 4,
  bar = { w = 2, least = 24, shown = 0.6, fade = 0.5 } }
local G = D.GLIDE

local function ask(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a = pcall(fn, ...)
  if ok and not (issecretvalue and issecretvalue(a)) then return a end
end
local function now() return ask(GetTime) or 0 end

--- The window and the sheet of this surface. nil = this client cannot cut: rows jump as they did.
function D.ListRoom(f)
  if f.list then return f.list end
  if D.listNo then return nil end
  local c = CreateFrame("Frame", nil, f)
  if not c.SetClipsChildren or not pcall(c.SetClipsChildren, c, true) then D.listNo = true c:Hide() return nil end
  c.body = CreateFrame("Frame", nil, c)
  c.body:SetSize(1, 1)
  c.bar = c:CreateTexture(nil, "OVERLAY")
  c.bar:SetWidth(G.bar.w)
  c.bar:Hide()
  f.list = c
  return c
end

-- past an end it gives less and less
local function give(x) return G.give * (1 - 1 / (x * 0.55 / G.give + 1)) end
local function shown(raw, max)
  if raw < 0 then return -give(-raw) end
  if raw > max then return max + give(raw - max) end
  return raw
end
--- How many rows (and which part of the next) are over the top at `px`.
function D.ListSkip(l, px)
  px = math.max(0, math.min(px, l.max))
  local lo, hi = 1, l.n
  while lo < hi do
    local mid = math.ceil((lo + hi) / 2)
    if l.tops[mid] <= px then lo = mid else hi = mid - 1 end
  end
  local top, nxt = l.tops[lo], l.tops[lo + 1] or l.total
  return lo - 1 + (nxt > top and (px - top) / (nxt - top) or 0)
end

--- After a paint: the window stands round the list, the sheet where the glide is.
function D.ListPlace(f)
  local l, c = D.list, f.list
  if not l then
    D.glide = nil
    if c then c:Hide() end
    return
  end
  if c.y ~= l.y or c.h ~= l.h or c.w ~= D.W then
    c.y, c.h, c.w = l.y, l.h, D.W
    c:ClearAllPoints()
    c:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -(l.y - G.edge))
    c:SetSize(D.W, l.h + 2 * G.edge)
  end
  local lvl = (f:GetFrameLevel() or 1) + 1
  c:SetFrameLevel(lvl) c.body:SetFrameLevel(lvl)
  c:Show()
  D.ListSlide(f)
end
--- The sheet: where the rows were painted for (l.px) against where the glide is now.
function D.ListSlide(f)
  local l, c, g = D.list, f.list, D.glide
  local at = g and shown(g.raw, l.max) or l.px
  local off = at - l.px
  if c.off ~= off then
    c.off = off
    c.body:ClearAllPoints()
    c.body:SetPoint("TOPLEFT", f, "TOPLEFT", 0, off)
  end
  -- (a head is a model: the window may not cut it, so one that sticks out is not seen)
  for i, w in pairs(l.heads or {}) do
    local y = l.y + (l.pad or 0) + l.tops[i] - at
    w:SetAlpha(y - D.FACE.up >= l.y - G.edge - 1 and y + (l.high[i] or 0) <= l.y + l.h + G.edge and 1 or 0)
  end
  local b = c.bar
  if not g and not D.barAt or l.max <= 0 then b:Hide() return end
  local high = math.max(G.bar.least, l.h * l.h / l.total)
  local over = math.max(0, -at, at - l.max)
  high = math.max(8, high - over)                          -- (pulled past an end it gets shorter)
  b:ClearAllPoints()
  b:SetPoint("TOPRIGHT", c, "TOPRIGHT", -3, -(G.edge + (l.h - high) * math.max(0, math.min(1, at / l.max))))
  b:SetHeight(high)
  local r, gg, bl = D.Kit.rgb("ink2")
  b:SetColorTexture(r, gg, bl, 1)
  b:SetAlpha(g and G.bar.shown or G.bar.shown * math.max(0, 1 - (now() - D.barAt) / G.bar.fade))
  b:Show()
end

--- A push: `by` notches (down = more). true = this page glides.
function D.GlideBy(by)
  local l, f = D.list, D.frame
  if not l or not (f and f:IsShown()) then return false end
  local T0, g = now(), D.glide
  if not g then
    g = { raw = l.px, to = l.px, mult = 1, at = -1 }
    D.glide, D.fly, D.barAt = g, nil, nil
    g.skip = D.skip
    if D.OverlayClear then D.OverlayClear(D.surf) end      -- (what casts is never clicked while it moves)
    if GameTooltip then GameTooltip:Hide() end
  end
  local dir = by > 0 and 1 or -1
  if g.dir ~= dir then g.to, g.mult = g.raw, 1             -- (the other way: at once, not after the rest of the first push)
  else g.mult = T0 - g.at <= G.quick and math.min(G.most, g.mult + G.more) or 1 end
  g.dir, g.at = dir, T0
  g.to = math.max(-G.far, math.min(l.max + G.far, g.to + by * G.notch * g.mult))
  return true
end
--- A frame of it (the surface's own beat; nothing moves = nobody calls).
function D.GlideTick(el)
  local g, l, f = D.glide, D.list, D.frame
  if not g then
    if D.barAt then
      if now() - D.barAt >= G.bar.fade then D.barAt = nil end
      if l and f.list then D.ListSlide(f) end
    end
    return
  end
  if not l or D.skip ~= g.skip then D.glide = nil D.Paint() return end      -- (an app put the list somewhere itself: there it is)
  local out = g.raw < 0 or g.raw > l.max
  g.out = out and (g.out or now()) or nil                   -- (it runs into the end, however far it came from, and then comes back)
  if (out or g.to >= 0 and g.to <= l.max) and now() - math.max(g.at, g.out or 0) >= G.hold then g.to = math.max(0, math.min(l.max, g.to)) end
  local in_ = g.to >= 0 and g.to <= l.max
  g.raw = g.raw + (g.to - g.raw) * (1 - math.exp(-math.min(el or 0, 0.1) * (out and in_ and G.back or G.run)))
  if in_ and math.abs(g.to - g.raw) < 0.4 and now() - g.at >= G.hold then      -- it stands: on a whole pixel, and everything asked again
    D.skip = D.ListSkip(l, math.floor(g.to + 0.5))
    D.glide, D.barAt = nil, now()
    D.Paint()
    return
  end
  local px = math.max(0, math.min(l.max, g.raw))
  D.skip = D.ListSkip(l, px)
  g.skip = D.skip
  -- a row comes in at an edge?
  local i, k = l.first, l.last
  if i > 1 and l.tops[i - 1] + l.high[i - 1] > px or k < l.n and l.tops[k + 1] < px + l.h - (l.pad or 0) then D.Paint(true) else D.ListSlide(f) end
end
