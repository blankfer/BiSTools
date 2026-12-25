--[[
  BiSTheme / DeckLive.lua  --  WHAT IS GOING ON, IN THE BLACK PILL (24 Dec 2026).

  Arn: "maybe the trip if i close the app but still navigating somewhere" - and yes to the same pill for who killed you and for the zeppelin at the
  dock. A card (DeckRing.lua) comes, says one thing and goes; this one STAYS as long as the thing goes on: the way to a mailbox, the minute a
  zeppelin waits. One small black pill where the cards grow out: at the top of the screen with the phone shut (dragged: where you put it), under
  the folded header, and ON the phone in its own pill, as a few letters. Any app, any addon:
    D.Live{ id = "trip", order = 20,                  -- the highest order that has something to say is the one you see
            app = "BiSTools:tool-nav",                -- its page: in front of you (or on the folded header) = nothing to add, the pill is plain
            look = fn -> nil (nothing now) or {
              word = "98 yd", sub = "Mailbox",        -- white, then grey
              short = "98 yd",                        -- on the phone (nil = word)
              ink = "gold",                           -- the word's colour: ink, ink2, gold, good, warn, red, accent
              turn = fn -> radians | nil, arrow = file,      -- an arrow that turns (+ = left), or
              pic = file, coords = {} },              -- a small round picture
            open = fn,                                -- a click (nil = its page). Right-click = put away until it is over
            tip = fn -> words,                        -- under the mouse
            dead = true }                             -- it may be clicked while you lie dead, the fight around you still on
      -> true, or nil and "words". The same id again = its new self (put away stays put away).
    D.LiveDone(id, last)                              it is over; last = { word =, sub =, ink = } is said for a moment first
    D.LiveNow()                                       the id you see, or nil
  ON THE PHONE a click opens its app too (Arn, 24 Dec: "click pill open app pls"); there it has nothing to add, the pill is plain again and
  folds the phone as ever. The clock pulls the list down.
  In a fight it stays (nothing moves on it but its own words) and lets the mouse through. A card, the list: it steps aside.
  LEAN: nothing runs while nothing goes on. Else one frame: the words asked D.LIVE.look s apart, the arrow D.LIVE.fps times a second, and only
  while it is in sight; written only on a change.
]]
BiSTheme = BiSTheme or {}
local T = BiSTheme
local D = T.Deck
if not D or not T.DECK_READY or not D.RingKit then return end
local MINOR = 5                                             -- 5 (25 Dec): the phone switched off = no pill; 4 (24 Dec): a click on the phone's pill opens its app; 3 (24 Dec): a call stands in the pill: it steps aside
if (T.DECKLIVE_MINOR or 0) >= MINOR then return end
T.DECKLIVE_MINOR = MINOR

local K = D.RingKit
local hue, letters, tell, squeeze, wide = K.hue, K.letters, K.tell, K.squeeze, K.wide
D.LIVE = { h = 24, pad = 12, gap = 6, pic = 14, most = 280, step = 4, look = 0.25, fps = 20, grow = 0.25, last = 2.5 }
local L = D.LIVE
D.lives = D.lives or {}

local function call(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, v = pcall(fn, ...)
  if ok and not (issecretvalue and issecretvalue(v)) then return v end
end
local function now() return call(GetTime) or 0 end
local function dead() return call(UnitIsDeadOrGhost, "player") and true or false end
local function fighting() return D.fight or call(InCombatLockdown) and true or false end

--- The one to show: { its record, its look }.
local function pick()
  if D.Store().off then return nil end
  if D.listOpen or D.TalkUp and D.TalkUp() or not D.ringIn and (D.ring or D.ringFrame and D.ringFrame:IsShown()) then return nil end      -- (a card, the list, a call)
  local host = K.host()
  local head = host == "foot" and D.HeadCard and D.HeadCard()
  local best, look
  for _, o in pairs(D.lives) do
    if not o.away and (not best or (o.order or 0) > (best.order or 0)) then
      local seen = not o.till and o.app and (D.Showing(o.app) or head and head.def.id == o.app)
      local l = not seen and (o.till and o.said or call(o.look))
      if type(l) == "table" and l.word then best, look = o, l end
    end
  end
  return best, look, host
end

local function build()
  if D.liveFrame then return D.liveFrame end
  local f = CreateFrame("Button", "BiSDeckLive", UIParent)
  D.liveFrame = f
  f:Hide()
  f:SetSize(L.h, L.h)
  f:SetClampedToScreen(true) f:SetMovable(true)
  f:RegisterForClicks("LeftButtonUp", "RightButtonUp") f:RegisterForDrag("LeftButton")
  f.edge = D.Rounded(f, "BACKGROUND", 13, -1, 0) f.edge:SetColorTexture(hue("grey"))
  f.bg = D.Rounded(f, "BACKGROUND", 12, 0, 1) f.bg:SetColorTexture(hue("black"))
  f.pic = f:CreateTexture(nil, "ARTWORK")
  f.dot = f:CreateTexture(nil, "OVERLAY") D.Dot(D.Soft(f.dot), 6) f.dot:SetVertexColor(hue("red"))
  f.a, f.b = letters(f), letters(f)
  f:SetScript("OnClick", function(_, b)
    local o = f.o
    if not o or o.till or fighting() and not (o.dead and dead()) then return end
    if b == "RightButton" then o.away = true D.LivePaint() return end
    if GameTooltip then GameTooltip:Hide() end
    if type(o.open) == "function" then call(o.open) elseif o.app then D.Open(o.app) end
    D.LivePaint()
  end)
  f:SetScript("OnEnter", function(self)
    local o = self.o
    if not (o and GameTooltip) or o.till then return end
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    GameTooltip:SetText((call(o.tip) or "Click: open it") .. (self.host == "phone" and "\nRight-click: put it away" or "\nRight-click: put it away, drag: move it"), 1, 1, 1, 1, true)
    GameTooltip:Show()
  end)
  f:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  f:SetScript("OnDragStart", function(self) if not fighting() and self.host ~= "phone" then self.moving = true self:StartMoving() end end)
  f:SetScript("OnDragStop", function(self) if self.moving then K.drop(self) self.host = nil D.LivePaint() end end)
  f:SetScript("OnHide", function(self) if self.moving then K.drop(self) end end)
  return f
end

--- The arrow, as the app says it now.
local function turn(f)
  local rad = f.l and call(f.l.turn)
  rad = type(rad) == "number" and rad or nil
  if rad and rad ~= f.rad then f.rad = rad f.pic:SetRotation(rad) end
  local a = rad and 1 or 0.35
  if f.faint ~= a then f.faint = a f.pic:SetAlpha(a) end
end

--- Where it stands: on the phone it lies on the phone's own pill; else where the cards come.
local function place(f, host)
  local on = host == "phone" and D.frame or UIParent
  local pw, _, px, py = K.pill()                              -- (a look without a pill: where the cards come on it)
  local at = host == "phone" and px * 1000 + py + pw / 1000 or 0
  if f.host == (host or "shut") and f.at == at then return end
  f.host, f.at, f.t0 = host or "shut", at, nil
  f.dim = nil
  f.a:SetAlpha(1) f.b:SetAlpha(1)
  f:SetParent(on)
  f:ClearAllPoints()
  if host == "phone" then
    f:SetScale(1)
    f:SetFrameStrata(call(on.GetFrameStrata, on) or "MEDIUM")
    f:SetFrameLevel((call(on.GetFrameLevel, on) or 1) + 14)      -- (over the pill, its red light, and the wallpaper of a locked phone)
    f:SetPoint("TOP", on, "TOPLEFT", px, -py)
    call(f.SetIgnoreParentAlpha, f, true)                    -- (in a fight the phone is barely there, the way is not)
  else
    call(f.SetIgnoreParentAlpha, f, false)
    f:SetScale(D.frame and D.frame:GetScale() or D.Scale())
    f:SetFrameStrata("HIGH") f:SetFrameLevel(190)
    K.anchor(f, host)
  end
end

--- What is on it now. Asked by its own beat, and at once when something changes.
function D.LivePaint()
  local f = D.liveFrame
  local o, l, host = pick()
  if not o then if f and f:IsShown() then f.o, f.l, f.host = nil, nil, nil f:Hide() end return nil end
  f = build()
  if f.moving then return o.id end
  local fresh = not f:IsShown()
  f.o, f.l = o, l
  place(f, host)
  local phone = host == "phone"
  local n = phone and D.NotifyCount and D.NotifyCount() or 0
  local pw, ph = K.pill()
  local h = phone and ph or L.h
  local side = (l.turn or l.pic) and (phone and 10 or L.pic) or 0
  local dot = phone and n > 0 and not fighting()
  -- the picture
  local file = l.turn and l.arrow or not l.turn and l.pic or nil
  if f.file ~= file then
    f.file, f.rad, f.faint = file, nil, nil
    f.pic:SetTexture(file) f.pic:SetRotation(0) f.pic:SetAlpha(1)
    local c = not l.turn and l.pic and (l.coords or D.ICON_CROP) or { 0, 1, 0, 1 }
    f.pic:SetTexCoord(c[1], c[2], c[3], c[4])
    if l.turn then f.pic:SetVertexColor(hue("accent")) else f.pic:SetVertexColor(1, 1, 1) end
  end
  f.pic:SetShown(file ~= nil)
  if side == 0 or not file then side = 0 else f.pic:SetSize(side, side) end
  if l.turn then turn(f) end
  -- the words
  local w
  if phone then
    local room = pw - 10 - (side > 0 and side + 3 or 0) - (dot and 8 or 0)
    squeeze(f.a, l.short or l.word, { 11, 10, 9, 8 }, l.ink or "ink", room, "LEFT")
    tell(f.b, "", 9, "ink2", "LEFT")
    w = pw
    local all = (dot and 8 or 0) + (side > 0 and side + 3 or 0) + math.min(room, wide(f.a))
    local x = math.max(4, (w - all) / 2)
    if dot then f.dot:ClearAllPoints() f.dot:SetPoint("LEFT", f, "LEFT", x, 0) x = x + 8 end
    f.pic:ClearAllPoints() f.pic:SetPoint("LEFT", f, "LEFT", x, 0)
    f.a:ClearAllPoints() f.a:SetPoint("LEFT", f, "LEFT", x + (side > 0 and side + 3 or 0), 0)
  else
    local x = L.pad
    f.pic:ClearAllPoints() f.pic:SetPoint("LEFT", f, "LEFT", x, 0)
    if side > 0 then x = x + side + L.gap end
    local room = L.most - x - L.pad
    squeeze(f.a, l.word, { 13, 12, 11, 10 }, l.ink or "ink", room, "LEFT")
    f.a:ClearAllPoints() f.a:SetPoint("LEFT", f, "LEFT", x, 0)
    x = x + math.min(room, wide(f.a))
    local rest = L.most - x - L.gap - L.pad
    local sub = l.sub and l.sub ~= "" and rest > 24 and squeeze(f.b, l.sub, { 12, 11, 10, 9 }, "ink2", rest, "LEFT")
    if not sub then tell(f.b, "", 12, "ink2", "LEFT") else f.b:ClearAllPoints() f.b:SetPoint("LEFT", f, "LEFT", x + L.gap, 0) x = x + L.gap + wide(f.b) end
    w = math.ceil((x + L.pad) / L.step) * L.step             -- (in steps: a number that counts down does not make it shiver)
  end
  f.dot:SetShown(dot and true or false)
  f:EnableMouse(not o.till and (not fighting() or o.dead and dead()) and true or false)
  if f.w1 ~= w or f.h1 ~= h or fresh then
    f.w0, f.w1, f.h1, f.t0 = fresh and h or call(f.GetWidth, f) or w, w, h, not phone and now() or nil
    f.edge:Corner(math.floor(h / 2) + 1) f.bg:Corner(math.floor(h / 2))
    f:SetSize(phone and w or f.w0, h)
    if fresh and not phone then f.dim = true f.a:SetAlpha(0) f.b:SetAlpha(0) end
    if phone then f.edge:Fit() f.bg:Fit() end
  end
  if fresh then f:Show() end
  return o.id
end
--- Growing to its size, out of a dot.
local function grow(f)
  local k = math.min(1, (now() - f.t0) / L.grow)
  local e = T.Motion and T.Motion.Out and T.Motion.Out(k) or k
  f:SetSize(f.w0 + (f.w1 - f.w0) * e, f.h1)
  f.edge:Fit() f.bg:Fit()
  if f.dim then f.a:SetAlpha(k) f.b:SetAlpha(k) end
  if k >= 1 then f.t0, f.dim = nil, nil end
end

function D.LiveTick(el)
  local b, f = D.liveBeat, D.liveFrame
  b.look = (b.look or 0) - (el or 0)
  if f and f:IsShown() and f.t0 then grow(f) end
  for id, o in pairs(D.lives) do if o.till and now() >= o.till then D.lives[id] = nil b.look = 0 end end
  if b.look <= 0 then
    b.look, b.turn = L.look, 1 / L.fps
    D.LivePaint()
    if not next(D.lives) or D.Store().off then b:Hide() end
    return
  end
  if not (f and f:IsShown() and f.l and f.l.turn) then return end
  b.turn = (b.turn or 0) - (el or 0)
  if b.turn <= 0 then b.turn = 1 / L.fps turn(f) end
end

function D.Live(o)
  if type(o) ~= "table" or not o.id or type(o.look) ~= "function" then return nil, "words" end
  local was = D.lives[o.id]
  o.away = was and not was.till and was.away or nil
  o.till, o.said = nil, nil
  D.lives[o.id] = o
  local b = D.liveBeat
  if not b then
    b = CreateFrame("Frame", nil, UIParent)
    D.liveBeat = b
    b:SetScript("OnUpdate", function(_, el) D.LiveTick(el) end)
  end
  b.look = 0
  b:Show()
  return true
end
function D.LiveDone(id, last)
  local o = D.lives[id]
  if not o then return false end
  if type(last) == "table" and last.word and not o.away then
    if not o.till then o.said, o.till = last, now() + L.last end
  else D.lives[id] = nil end
  D.LivePaint()
  if not next(D.lives) and D.liveBeat then D.liveBeat:Hide() end
  return true
end
--- The phone switched off or on again (D.Off): what went on is still there.
function D.LiveWake()
  local b = D.liveBeat
  if b and next(D.lives) then b.look = 0 b:Show() end
end
function D.LiveNow() local f = D.liveFrame return f and f:IsShown() and f.o and f.o.id or nil end
