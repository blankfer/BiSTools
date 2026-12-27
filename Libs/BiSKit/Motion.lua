--[[
  BiSTheme / Motion.lua  --  SMALL MOTIONS every BiS window shares, built once (Arn, 16 Dec 2026: the motion ten,
  "Let's use these from now on"; 17 Dec: the UI/UX tip videos - pulse to confirm, Doherty's 400 ms).

  No OnUpdate, and no frame but the reticle's: the window that uses a motion already has a loop (a game's tick, a
  window's paint) and hands it the time - its own clock, so a paused game pauses its motions too and a test
  drives them exactly. Every motion writes to the client only when what it shows changes.

    local Mo = BiSTheme.Motion

    ROLLING NUMBER - a number counts up (or down) to its new value instead of jumping:
      local ro = Mo.Roller(function(n) box:SetText(n) end)   -- secs optional, Mo.ROLL by default
      ro:To(kills, now)          -- the first value shows at once; later ones roll from what is shown
      ro:Snap(0)                 -- straight there (a new run must not roll 300 down to 0)
      ro:At(now)                 -- every frame: true while it rolls

    PULSE - something you just took swells a little and settles (pulse to confirm):
      local pu = Mo.Pulse()      -- secs, k optional (Mo.PULSE, Mo.PULSE_K)
      pu:Go(now)
      local k = pu:At(now)       -- 1 when still; the window sizes its icon by k

    STACK - short lines that pile up instead of wiping each other: the newest on top, the older ones slide down
    and dim, each fades out after its time (stage the focus):
      local st = Mo.Stack({ make = function(i) return fontString end, rel = board, point = "TOP", relPoint = "TOP",
                            x = 0, y = -26, gap = 18, max = 3, hold = 3, fade = 0.5 })
      st:Push("Your archer has fallen", now)   -- the same line again only starts its clock again
      st:At(now)                 -- every frame: true while anything shows
      st:Clear()
      st.rows[1].fs              -- the newest line's font string

  THE RETICLE'S MOVES (26 Dec 2026, Arn over Nav's mark on a herb, seen working that day: "if those animations work in game save
  them because we can use them in other palces") - a ring that opens into an X, breathes, snaps shut on what you can have, flies apart:
      local re = Mo.Reticle(frame, { ring = 40 })    -- around the frame's middle; gap, tall, lip, thick, ring in its pixels
      re:Ink(r, g, b)
      re:Go(now)                 -- the ring opens into two tall brackets, [  ] (Mo.FLY), then they breathe
      re:Snap(true)              -- closer, still and lit: "this one, now" (false = it breathes again)
      re:Burst(now)              -- done: they fly off and fade
      re:Close(now)              -- not this one: back into the ring, and away
      re:At(now)                 -- every frame: true while anything moves
    Its pieces by themselves, for a window that has a ring of its own (Nav's lies on the ground): Mo.Swell (a breath), Mo.Toward,
    Mo.Bracket, Mo.Bend (a ring's piece on its way to being a bracket's), Mo.Quads + Mo.Put (a picture stretched to any four corners).
    Nothing in the middle, at any moment: what it marks stays seen. (It was an X until 26 Dec 2026; Arn: "i dont want the herb or node to be
    blocked by the reticle, can we do a square or []" and: "a taller rectangle with not top or
    bottom closing so the hight wont matter as much".)

  SELF-GUARDED like the other kit files: newest MOTION_MINOR wins. Canon here; _bisdev/sync.ps1 copies it out.
]]
BiSTheme = BiSTheme or {}
local T = BiSTheme
if (T.MOTION_MINOR or 0) >= 3 then return end
T.MOTION_MINOR = 3

local Mo = {}
T.Motion = Mo

Mo.ROLL = 0.4          -- a number's roll, seconds (Doherty: under 400 ms reads as instant AND seen)
Mo.PULSE = 0.3         -- a pulse, seconds
Mo.PULSE_K = 1.25      -- how big a pulse swells at its top
Mo.IN = 0.15           -- a stack line fades and slides in over this
Mo.DIM = 0.25          -- each older stack line this much dimmer
Mo.BREATH, Mo.FLY, Mo.SNAP, Mo.OFF = 1.4, 0.35, 0.18, 0.45      -- the reticle: a breath, the ring opens, the snap, flying off

local floor, min, max, sin, cos, pi = math.floor, math.min, math.max, math.sin, math.cos, math.pi

--- Ease out (cubic): fast at first, settling at the end. t in 0..1.
function Mo.Out(t)
  t = min(1, max(0, t))
  local u = 1 - t
  return 1 - u * u * u
end

--------------------------------------------------------------------
-- ROLLING NUMBER
--------------------------------------------------------------------
local Roller = {}
Roller.__index = Roller

function Mo.Roller(set, secs)
  return setmetatable({ set = set, secs = secs or Mo.ROLL }, Roller)
end

function Roller:Put(v)
  local s = v == self.to and v or floor(v + 0.5)
  if s ~= self.shown then
    self.shown = s
    self.set(s)
  end
end

function Roller:Snap(v)
  v = tonumber(v)
  if v == nil then return end
  self.from, self.to, self.cur, self.t0 = v, v, v, nil
  self:Put(v)
end

function Roller:To(v, now)
  v = tonumber(v)
  if v == nil or v == self.to then return end
  if self.shown == nil then return self:Snap(v) end
  self.from, self.to, self.t0 = self.cur or self.shown, v, now or 0
end

function Roller:At(now)
  if not self.t0 then return false end
  local f = ((now or 0) - self.t0) / self.secs
  if f >= 1 - 1e-9 then
    self.cur, self.t0 = self.to, nil
    self:Put(self.to)
    return false
  end
  self.cur = self.from + (self.to - self.from) * Mo.Out(f)
  self:Put(self.cur)
  return true
end

--------------------------------------------------------------------
-- PULSE
--------------------------------------------------------------------
local Pulse = {}
Pulse.__index = Pulse

function Mo.Pulse(secs, k)
  return setmetatable({ secs = secs or Mo.PULSE, k = k or Mo.PULSE_K }, Pulse)
end

function Pulse:Go(now) self.t0 = now or 0 end

function Pulse:At(now)
  if not self.t0 then return 1 end
  local f = ((now or 0) - self.t0) / self.secs
  if f >= 1 - 1e-9 or f < 0 then self.t0 = nil return 1 end
  return 1 + (self.k - 1) * sin(pi * f)
end

function Pulse:Busy() return self.t0 ~= nil end

--------------------------------------------------------------------
-- STACK
--------------------------------------------------------------------
local Stack = {}
Stack.__index = Stack

function Mo.Stack(o)
  local st = setmetatable({ o = o, rows = {}, gap = o.gap or 18, max = o.max or 3, hold = o.hold or 3,
                            fade = o.fade or 0.5 }, Stack)
  for i = 1, st.max do
    local fs = o.make(i)
    fs:Hide()
    st.rows[i] = { fs = fs }
  end
  return st
end

-- each row: text, born, r/g/b; the slide = how far above its slot the stack still is (a new line pushed it)
function Stack:Push(text, now, r, g, b)
  local rows = self.rows
  now = now or 0
  local top = rows[1]
  if top.text == text and top.born and now - top.born < self.hold + self.fade then
    top.born = now                       -- the same line again: its clock again, no copy of it
    return
  end
  for i = #rows, 2, -1 do
    local a, p = rows[i], rows[i - 1]
    a.text, a.born, a.r, a.g, a.b = p.text, p.born, p.r, p.g, p.b
  end
  top.text, top.born, top.r, top.g, top.b = text, now, r, g, b
  self.pushed = now
  return true
end

function Stack:Clear()
  for _, w in ipairs(self.rows) do
    w.text, w.born = nil, nil
    w.said, w.alpha, w.y, w.on = nil, nil, nil, false
    w.fs:Hide()
  end
  self.pushed = nil
end

function Stack:At(now)
  now = now or 0
  local o, any = self.o, false
  local slide = 0
  if self.pushed then
    local f = (now - self.pushed) / Mo.IN
    if f >= 1 then self.pushed = nil else slide = self.gap * (1 - Mo.Out(f)) end
  end
  for i, w in ipairs(self.rows) do
    local a = 0
    if w.born then
      local age = now - w.born
      local life = self.hold + self.fade
      if age >= life then
        w.text, w.born = nil, nil
      else
        a = min(1, (self.hold + self.fade - age) / self.fade) * (1 - Mo.DIM * (i - 1))
        if i == 1 then a = a * min(1, age / Mo.IN) end
      end
    end
    local fs = w.fs
    if not w.born then
      if w.on then w.on, w.alpha = false, nil fs:Hide() end
    else
      any = true                         -- a line that is fading in is shown at once, from alpha 0
      if w.said ~= w.text or w.r ~= w.saidR then
        w.said, w.saidR = w.text, w.r
        fs:SetText(w.text)
        if w.r then fs:SetTextColor(w.r, w.g, w.b, 1) elseif o.color then fs:SetTextColor(o.color[1], o.color[2], o.color[3], 1) end
      end
      a = floor(a * 50 + 0.5) / 50
      if w.alpha ~= a then
        w.alpha = a
        fs:SetAlpha(a)
      end
      if not w.on then w.on = true fs:Show() end
      local y = floor((o.y or 0) - (i - 1) * self.gap + slide + 0.5)
      if w.y ~= y then
        w.y = y
        fs:ClearAllPoints()
        fs:SetPoint(o.point or "TOP", o.rel, o.relPoint or o.point or "TOP", o.x or 0, y)
      end
    end
  end
  return any
end

--------------------------------------------------------------------
-- THE RETICLE'S PIECES (sums only, but for Quads and Put)
--------------------------------------------------------------------
--- How far out a breath is: 0 at rest, 1 at its widest.
function Mo.Swell(t, secs) return (1 - cos(2 * pi * t / (secs or Mo.BREATH))) / 2 end
--- A step of `by` from v to `to`, never past it.
function Mo.Toward(v, to, by) return v < to and min(to, v + by) or max(to, v - by) end

--- Piece i of two brackets, [  ], as a ring runs from the top: first the right one from its upper lip down, then the left one from its lower lip up.
--- `each` pieces make one (3 or more: a lip, the side, a lip). `gap` = from the middle to a side, `tall` = from the middle to the lips, `lip` = how far
--- a lip reaches in, `rim` = that much bigger all round. Its start (left, right of the way it runs), then its end: left is the outer side, as on a ring.
function Mo.Bracket(i, each, gap, tall, lip, thick, rim)
  local j, h, n = (i - 1) % each, thick / 2 + rim, each - 2
  local x1, y1, x2, y2, x3, y3, x4, y4                      -- (worked out for the right one, then turned)
  if j == 0 then x1, y1, x2, y2, x3, y3, x4, y4 = gap - lip - rim, tall + h, gap - lip - rim, tall - h, gap + h, tall + h, gap + h, tall - h
  elseif j == each - 1 then x1, y1, x2, y2, x3, y3, x4, y4 = gap + h, -tall - h, gap + h, -tall + h, gap - lip - rim, -tall - h, gap - lip - rim, -tall + h
  else
    local top = tall - h
    local a, b = top - 2 * top * (j - 1) / n, top - 2 * top * j / n
    x1, y1, x2, y2, x3, y3, x4, y4 = gap + h, a, gap - h, a, gap + h, b, gap - h, b
  end
  if i > each then return -x1, -y1, -x2, -y2, -x3, -y3, -x4, -y4 end
  return x1, y1, x2, y2, x3, y3, x4, y4
end
--- Piece i on its way: 0 = where the ring has it, 1 = in its bracket. `cut` = the ring's cuts, each { outer x, y, inner x, y }; cx, cy = its middle.
function Mo.Bend(i, e, each, cut, cx, cy, gap, tall, lip, thick, rim)
  local a, b = cut[i == 1 and #cut or i - 1], cut[i]
  local x1, y1, x2, y2, x3, y3, x4, y4 = Mo.Bracket(i, each, gap, tall, lip, thick, rim)
  local u = 1 - e
  return (a[1] - cx) * u + x1 * e, (a[2] - cy) * u + y1 * e, (a[3] - cx) * u + x2 * e, (a[4] - cy) * u + y2 * e,
    (b[1] - cx) * u + x3 * e, (b[2] - cy) * u + y3 * e, (b[3] - cx) * u + x4 * e, (b[4] - cy) * u + y4 * e
end
--- n pictures of one pixel in the middle of `f`, for Mo.Put.
function Mo.Quads(f, n, layer, add)
  local l = {}
  for i = 1, n do
    local t = f:CreateTexture(nil, layer)
    t:SetTexture("Interface\\Buttons\\WHITE8X8")
    t:SetSize(1, 1)
    t:SetPoint("BOTTOMLEFT", f, "CENTER", 0, 0)
    if add then t:SetBlendMode("ADD") end
    t:Hide()
    l[i] = t
  end
  return l
end
--- One of them stretched to four corners (1 = upper left, 2 = lower left, 3 = upper right, 4 = lower right), as Mo.Bracket hands them out.
function Mo.Put(t, x1, y1, x2, y2, x3, y3, x4, y4)
  t:SetVertexOffset(1, x3, y3 - 1)
  t:SetVertexOffset(2, x1, y1)
  t:SetVertexOffset(3, x4 - 1, y4 - 1)
  t:SetVertexOffset(4, x2 - 1, y2)
end

--------------------------------------------------------------------
-- THE RETICLE, whole
--------------------------------------------------------------------
local Reticle = {}
Reticle.__index = Reticle
local EACH, ALL, LEGS = 12, 24, 6                           -- pieces a bracket has while it bends, both together; and once they stand
local function some(l, n) for i = 1, #l do l[i]:SetShown(i <= n) end end

function Mo.Reticle(parent, o)
  o = o or {}
  local f = CreateFrame("Frame", nil, parent)
  f:SetSize(2, 2)
  f:SetPoint("CENTER", parent, "CENTER", o.x or 0, o.y or 0)
  f:EnableMouse(false)
  local re = setmetatable({ f = f, gap = o.gap or 32, tall = o.tall or 44, lip = o.lip or 11, thick = o.thick or 5, amp = o.amp or 6, tight = o.tight or 7, edge = o.edge or 1.5,
    burst = o.burst or 1.4, cut = {}, way = nil, e = 0, q = 0, breathe = 0, snap = 0, clock = 0 }, Reticle)
  re.glow, re.rim, re.ink = Mo.Quads(f, 2 * LEGS, "BACKGROUND", true), Mo.Quads(f, ALL, "BORDER"), Mo.Quads(f, ALL, "ARTWORK")
  for _, t in ipairs(re.rim) do t:SetVertexColor(0.02, 0.01, 0.04) end      -- art (seen on grass, snow and at night)
  local r, w = o.ring or 40, (o.line or 4) / 2
  for i = 1, ALL do
    local a = 2 * pi * i / ALL
    re.cut[i] = { sin(a) * (r + w), cos(a) * (r + w), sin(a) * (r - w), cos(a) * (r - w) }      -- (from the top, as a clock runs: a half is one bracket)
  end
  f:Hide()
  return re
end
function Reticle:Ink(r, g, b)
  for _, l in ipairs({ self.ink, self.glow }) do for _, t in ipairs(l) do t:SetVertexColor(r, g, b) end end
end
local function start(self, now, way)
  self.way, self.now, self.sig = way, now or 0, nil
  self.f:Show()
end
function Reticle:Go(now)
  if not self.way or self.way == "burst" then self.e, self.snap, self.clock, self.breathe = 0, 0, 0, 0 end
  self.want = false
  start(self, now, "in")
  self:Draw()
end
function Reticle:Snap(on) self.want = on and true or false end
function Reticle:Burst(now) if self.way and self.way ~= "burst" then self.q = 0 start(self, now, "burst") end end
function Reticle:Close(now) if self.way and self.way ~= "burst" then start(self, now, "out") end end
function Reticle:Hide() self.way = nil self.f:Hide() end
--- Every frame, on the window's own clock. True while anything moves: held still it writes nothing, and says so.
function Reticle:At(now)
  if not self.way then return false end
  now = now or 0
  local el = max(0, now - (self.now or now))
  self.now = now
  if self.way == "burst" then
    self.q = min(1, self.q + el / Mo.OFF)
    if self.q >= 1 then self:Hide() return false end
  else
    self.e = Mo.Toward(self.e, self.way == "in" and 1 or 0, el / Mo.FLY)
    if self.way == "out" and self.e <= 0 then self:Hide() return false end
    local up = self.way == "in" and self.e >= 1
    self.snap = Mo.Toward(self.snap, up and self.want and 1 or 0, el / Mo.SNAP)
    self.breathe = Mo.Toward(self.breathe, up and not self.want and 1 or 0, el / 0.25)
    if self.breathe > 0 then self.clock = (self.clock + el) % Mo.BREATH else self.clock = 0 end
  end
  self:Draw()
  return not (self.way == "in" and self.e >= 1 and self.want and self.snap >= 1 and self.breathe <= 0)
end
function Reticle:Draw()
  local e, off = Mo.Out(self.e), self.way == "burst" and Mo.Out(self.q) or 0
  local gap = self.gap + self.amp * Mo.Swell(self.clock) * self.breathe - self.tight * Mo.Out(self.snap) + (self.gap + self.lip) * self.burst * off
  local a = 1 - (self.way == "burst" and self.q or 0)
  local lit = max(Mo.Swell(self.clock) * self.breathe, self.snap) * a
  local sig = self.sig
  if sig and sig[1] == e and sig[2] == gap and sig[3] == a and sig[4] == lit then return end
  self.sig = { e, gap, a, lit }
  local bent = e < 1
  local n = bent and ALL or LEGS
  if self.n ~= n then self.n = n some(self.ink, n) some(self.rim, n) end
  for i = 1, n do
    if bent then
      Mo.Put(self.ink[i], Mo.Bend(i, e, EACH, self.cut, 0, 0, gap, self.tall, self.lip, self.thick, 0))
      Mo.Put(self.rim[i], Mo.Bend(i, e, EACH, self.cut, 0, 0, gap, self.tall, self.lip, self.thick, self.edge))
    else
      Mo.Put(self.ink[i], Mo.Bracket(i, 3, gap, self.tall, self.lip, self.thick, 0))
      Mo.Put(self.rim[i], Mo.Bracket(i, 3, gap, self.tall, self.lip, self.thick, self.edge))
    end
    self.ink[i]:SetAlpha(a)
    self.rim[i]:SetAlpha(a * 0.85 * e)
  end
  local on = lit > 0.01 and not bent
  if self.lit ~= on then self.lit = on some(self.glow, on and 2 * LEGS or 0) end
  for i = 1, on and 2 * LEGS or 0 do                         -- (two wide ones on top of each other: soft enough)
    local far = i > LEGS and 8 or 3
    Mo.Put(self.glow[i], Mo.Bracket((i - 1) % LEGS + 1, 3, gap, self.tall, self.lip, self.thick, far))
    self.glow[i]:SetAlpha(lit * (far == 3 and 0.22 or 0.12))
  end
end
