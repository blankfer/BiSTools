--[[
  BiSTheme / DeckScroll.lua  --  THE LIST GLIDES (23 Dec 2026, Arn: "can we have smooth scrolling on the phone right now its like page
  scrolling i want ios style scrolling with that bounce" - his shots: a notch of the wheel jumped a whole row, and a row that did not fit
  left a hole over the button).

  A page's rows stand in a window of their own (f.list, it cuts what sticks out) on a sheet (f.list.body) that slides. A notch of the wheel
  gives the sheet a push (D.GLIDE.notch px; quick notches push harder), it runs out softly; past an end it gives a little and comes back.
  D.skip stays what it was - how many rows are over the top - only it may now stand between two (2.4): an app that says D.skip = 0 is at the
  top, as before.

  SMOOTH (his word on the first one, the same night: "is the scrolling buttery smooth no but its better, its like 40% there"): (1) a row that
  comes in is drawn ALONE, on the pieces of one that left (l.come / l.leave, made by D.Paint) - painting the whole phone for it was 900 calls in
  one frame, against 8 in the frames between: that was the stutter; (2) the speed never jumps (a spring: a push adds to the speed it has);
  (3) the sheet stands on whole pixels of YOUR screen, so words, pictures and boxes step together.

  EVEN (24 Dec, "let's do a little polish ... the scrolling smoothness"; measured on this code with a hand's own uneven notches): (4) how hard a notch
  pushes follows the speed of the hand and changes little by little - it was 4 times or once, with the border at 0.12 s, where a hand turns: the list
  went from 2000 px a second to 400 and back; (5) while the wheel turns the spring is softer, so one notch runs into the next (the speed swung 22 %);
  (6) the paint of the whole phone at the end waits until the list has stood a while (`rest`): notch by notch it came after every notch.

  LEAN: moving the sheet is one SetPoint a frame; one fresh paint when it stands, apps asked only then. Nothing runs when nothing moves. The
  secure buttons (DeckOverlay.lua) are away while it moves.
]]
BiSTheme = BiSTheme or {}
local T = BiSTheme
local D = T.Deck
if not D or not T.DECK_READY then return end
local MINOR = 5                        -- 5 (25 Dec): what rides over the first row (l.pad: the store's picture); 4 (24 Dec): small heads; 3 (24 Dec): an even speed, no paint between two notches; 2 (23 Dec): smoother (below), and every list, not only a page's rows
if (T.DECKSCROLL_MINOR or 0) >= MINOR then return end
T.DECKSCROLL_MINOR = MINOR

-- notch: px a notch; spin: notches closer than this (s) are one turn of the hand; even: s between notches where each still counts as one, closer
-- ones push (even / gap) ^ more times, up to `most`; ease: how much of a change one notch takes over; run / back: how stiff the spring is on its way /
-- coming back from past an end; soft: how soft it gets while the wheel turns (`blend` / the gap); turn: how fast it goes from one to the other;
-- rest: s it stands before the phone is painted again; fade: px a head may stick out before it is gone; give: px it can be pulled past an end at the very most; hold: s before it comes back;
-- edge: px the window is taller than the list at each end (a box stands 3 px out of its rows)
D.GLIDE = { notch = 58, spin = 0.35, even = 0.15, more = 1.3, most = 4, ease = 0.4, run = 19, soft = 10, blend = 1.4, turn = 9, rest = 0.2, back = 15, fade = 14, give = 90, far = 110, hold = 0.09, edge = 4,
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
--- One pixel of your screen in the list's own units; nil = the client does not say (then it stands where it falls).
local function pixel(f)
  local u = PixelUtil and ask(PixelUtil.GetPixelToUIUnitFactor)
  local k = ask(f.GetEffectiveScale, f)
  return u and k and u > 0 and k > 0 and u / k or nil
end
local function whole(x, p) return p and math.floor(x / p + 0.5) * p or x end
--- The sheet: where the rows were painted for (l.px) against where the glide is now.
function D.ListSlide(f)
  local l, c, g = D.list, f.list, D.glide
  local off = g and whole(shown(g.raw, l.max) - l.px, g.pixel) or 0
  local at = l.px + off
  if c.off ~= off then
    c.off = off
    c.body:ClearAllPoints()
    c.body:SetPoint("TOPLEFT", f, "TOPLEFT", 0, off)
  end
  if D.LiveSlide and D.surf == D.mainSurf then D.LiveSlide(off) end      -- (the store's look into an app lies over the sheet: it is moved and cut by hand)
  -- (a head is a model, nothing says the window cuts it: it fades as it goes over an edge - his shot: gone at the first pixel looked broken)
  for i, w in pairs(l.heads or {}) do
    local y = l.y + (l.pad or 0) + l.tops[i] - at
    local inset = math.max(0, (l.high[i] - D.FACE.hole) / 2)
    local over = math.max(l.y - G.edge - (y + inset), y + l.high[i] - inset - (l.y + l.h + G.edge), 0)
    local a = math.max(0, 1 - over / G.fade)
    if w.seen ~= a then w.seen = a w:SetAlpha(a) end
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
    g = { raw = l.px, to = l.px, v = 0, mult = 1, k = G.run, stiff = G.run, at = -1, skip = D.skip, pixel = pixel(f) }
    D.glide, D.fly, D.barAt = g, nil, nil
    if D.OverlayClear then D.OverlayClear(D.surf) end      -- (what casts is never clicked while it moves)
    if GameTooltip then GameTooltip:Hide() end
  end
  local dir = by > 0 and 1 or -1
  local gap = math.max(0.001, T0 - g.at)
  if g.dir ~= dir then g.to, g.v, g.mult, g.stiff = g.raw, 0, 1, G.run      -- (the other way: at once, not after the rest of the first push)
  elseif gap > G.spin then g.mult, g.stiff = 1, G.run
  else
    g.mult = g.mult + (math.max(1, math.min(G.most, (G.even / gap) ^ G.more)) - g.mult) * G.ease
    g.stiff = math.max(G.soft, math.min(G.run, G.blend / gap))
  end
  g.dir, g.at, g.stood = dir, T0, nil
  g.to = math.max(-G.far, math.min(l.max + G.far, g.to + by * G.notch * g.mult))
  return true
end
--- Rows that came into sight at `px` are drawn, those that left give their pieces back first.
local function rowsAt(l, px)
  local k, i = l.last, l.first
  while i < l.n and l.pad + l.tops[i] + l.high[i] <= px do i = i + 1 end
  while i > 1 and l.pad + l.tops[i - 1] + l.high[i - 1] > px do i = i - 1 end
  k = math.max(i, math.min(k, l.n))
  while k > i and l.tops[k] >= px + l.h - l.pad do k = k - 1 end
  while k < l.n and l.tops[k + 1] < px + l.h - l.pad do k = k + 1 end
  if i == l.first and k == l.last then return end
  for r = l.first, l.last do if r < i or r > k then l.leave(r) end end
  l.first, l.last = i, k
  for r = i, k do if not l.on[r] then l.come(r) end end
  l.boxes()
end
--- A press on a row that has slid under the edge is not for it.
function D.InSight(w)
  local c = D.glide and D.frame and D.frame.list
  return not c or w.home ~= c.body or ask(c.IsMouseOver, c) ~= false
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
  if out and now() - g.at >= G.hold then                     -- (it runs into the end with the speed it has, and then comes back)
    g.to = math.max(0, math.min(l.max, g.to))
  end
  local in_ = g.to >= 0 and g.to <= l.max
  -- a spring that never swings over: exact for any length of a frame, and the speed goes on from what it was
  local dt = math.min(el or 0, 0.1)
  g.k = g.k + ((now() - g.at > G.spin and G.run or g.stiff) - g.k) * math.min(1, dt * G.turn)
  local k = out and in_ and G.back or g.k
  local d, e = g.raw - g.to, math.exp(-k * dt)
  local s = (g.v + k * d) * dt
  g.raw, g.v = g.to + (d + s) * e, (g.v - k * s) * e
  if in_ and math.abs(g.to - g.raw) < 0.3 and math.abs(g.v) < 12 and now() - g.at >= G.hold then g.stood = g.stood or now() end
  if g.stood and now() - g.stood >= G.rest then              -- it stands: on a whole pixel, and everything asked again
    D.skip = -l.base + D.ListSkip(l, g.pixel and l.px + whole(g.to - l.px, g.pixel) or math.floor(g.to + 0.5))
    D.glide, D.barAt = nil, now()
    D.Paint()
    return
  end
  local px = math.max(0, math.min(l.max, g.raw))
  D.skip = D.ListSkip(l, px) - l.base
  g.skip = D.skip
  rowsAt(l, px)
  D.ListSlide(f)
end
