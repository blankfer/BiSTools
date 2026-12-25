--[[
  BiSTheme / DeckTalk.lua  --  SOMEBODY ON THE LINE: THE PILL STAYS WIDE (24 Dec 2026).

  Arn picked "Only the pill" of three looks (https://claude.ai/artifact/4vtYsjCqXzAzRSMLpudxQM): while you talk the black pill holds the face, the
  name, the time, your microphone's key and the red telephone; the phone keeps the app you were in, moved down under it. Folded it stands under
  the header, shut at the top of the screen, where the cards come out.
    D.Talk{ name = "Totemguy",                       -- who
            face = {}, pic = file, coords = {}, letter = "T",       -- their round picture, as a ring's
            sub = fn -> "0:42", ink,                  -- under the name (ink: ink2, good, gold, warn, red)
            key = fn -> "MUTE" (nil = no key), press = fn,          -- the grey key
            hang = fn }                               -- the red telephone. It stands until D.TalkDone()
      -> true, or nil and "words". Again = its new self.
    D.TalkDone()        D.TalkUp() = it is in sight        D.TalkRoom() = how far a page moves down for it (nil = not at all)
  A card and the list step in front of it, and it comes back. In a fight it stays and its two keys work (hanging up never waits); the rest of it lets
  the mouse through. LEAN: nothing runs without a call; else one frame, asked D.TALK.look s apart, written only on a change.
]]
BiSTheme = BiSTheme or {}
local T = BiSTheme
local D = T.Deck
if not D or not T.DECK_READY or not (D.RingKit and D.RingKit.round) then return end
local MINOR = 1
if (T.DECKTALK_MINOR or 0) >= MINOR then return end
T.DECKTALK_MINOR = MINOR

local K = D.RingKit
local hue, tell, squeeze = K.hue, K.tell, K.squeeze
D.TALK = { h = 48, pic = 34, btn = 34, key = 70, pad = 8, w = 260, look = 0.25, grow = 0.25 }
local L = D.TALK

local function call(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, v = pcall(fn, ...)
  if ok then if not (issecretvalue and issecretvalue(v)) then return v end return nil end
  if geterrorhandler then pcall(geterrorhandler(), v) end
end
local function ask(fn, ...) if type(fn) ~= "function" then return nil end local ok, v = pcall(fn, ...) if ok and not (issecretvalue and issecretvalue(v)) then return v end end
local function now() return ask(GetTime) or 0 end
local function fighting() return D.fight or ask(InCombatLockdown) and true or false end
local function aside() return D.listOpen or not D.ringIn and (D.ring or D.ringFrame and D.ringFrame:IsShown()) end

local function build()
  if D.talkFrame then return D.talkFrame end
  local f = CreateFrame("Frame", "BiSDeckTalk", UIParent)
  D.talkFrame = f
  f:Hide()
  f:SetSize(L.w, L.h)
  f:SetClampedToScreen(true) f:SetMovable(true) f:RegisterForDrag("LeftButton")
  f.edge = D.Rounded(f, "BACKGROUND", L.h / 2 + 1, -1, 0) f.edge:SetColorTexture(hue("grey"))
  f.bg = D.Rounded(f, "BACKGROUND", L.h / 2, 0, 1) f.bg:SetColorTexture(hue("black"))
  f.face = K.round(f, L.pic)
  f.face.disc:SetPoint("LEFT", f, "LEFT", L.pad, 0)
  f.a, f.b = K.letters(f), K.letters(f)
  local function once(fn) return function() if D.talk and now() - (D.talkAt or 0) >= D.RING.GUARD then call(fn) D.TalkPaint() end end end
  f.hang = K.button(f, L.btn, L.btn, "red", once(function() return call(D.talk.hang) end))
  f.hang:SetPoint("RIGHT", f, "RIGHT", -L.pad, 0) K.receiver(f.hang, 0)
  f.key = K.button(f, L.key, 28, "grey", once(function() return call(D.talk.press) end))
  f.key:SetPoint("RIGHT", f.hang, "LEFT", -6, 0)
  f:SetScript("OnDragStart", function(self) if not fighting() and self.host ~= "phone" then self.moving = true self:StartMoving() end end)
  f:SetScript("OnDragStop", function(self) if self.moving then K.drop(self) self.host = nil D.TalkPaint() end end)
  f:SetScript("OnHide", function(self) if self.moving then K.drop(self) end end)
  return f
end
local function place(f, host)
  local _, _, px, py = K.pill()
  local w = host == "phone" and math.max(D.RING.LEAST_W, (D.W or 260) - 8) or L.w
  local at = host == "phone" and px * 1000 + py or 0
  if f.host == (host or "shut") and f.at == at and f.w1 == w then return end
  local on = host == "phone" and D.frame or UIParent
  f.host, f.at, f.w1 = host or "shut", at, w
  f:SetParent(on)
  f:ClearAllPoints()
  if host == "phone" then
    f:SetScale(1)
    f:SetFrameStrata(ask(on.GetFrameStrata, on) or "MEDIUM")
    f:SetFrameLevel((ask(on.GetFrameLevel, on) or 1) + 16)      -- (over the pill, its light, what goes on, a locked phone's wallpaper)
    f:SetPoint("TOP", on, "TOPLEFT", px, -py)
    ask(f.SetIgnoreParentAlpha, f, true)                     -- (in a fight the phone is barely there; who you talk to is)
  else
    ask(f.SetIgnoreParentAlpha, f, false)
    f:SetScale(D.frame and D.frame:GetScale() or D.Scale())
    f:SetFrameStrata("HIGH") f:SetFrameLevel(195)
    K.anchor(f, host)
  end
  local up = (ask(f.GetFrameLevel, f) or 1) + 2             -- (said out loud: its keys stand over its ground wherever it goes)
  f.hang:SetFrameLevel(up) f.key:SetFrameLevel(up)
  f:SetSize(w, L.h) f.edge:Fit() f.bg:Fit()
end

function D.TalkUp() local f = D.talkFrame return D.talk ~= nil and f ~= nil and f:IsShown() or false end
--- On the phone a page begins under it. (A card over it changes nothing: the page does not jump.)
function D.TalkRoom()
  if not D.talk or K.host() ~= "phone" then return nil end
  local body = D.Shape().body
  local top = body and T.DECK_L.TOP or 6
  local _, _, _, py = K.pill()
  return math.max(0, math.ceil((body and py or 3) + L.h + 6 - (top + T.DECK_L.STATUS + 2)))
end
function D.TalkPaint()
  local o, f = D.talk, D.talkFrame
  if not o or aside() then
    if f and f:IsShown() then f:Hide() D.Light() end
    return false
  end
  f = build()
  if f.moving then return true end
  local fresh = not f:IsShown()
  if fresh then f.host = nil end
  place(f, K.host())
  if f.of ~= o then f.of = o K.face(f.face, { face = o.face, pic = o.pic, coords = o.coords, letter = o.letter, title = o.name }) end
  local word = call(o.key)
  f.key:SetShown(word ~= nil)
  local x = L.pad + L.pic + 8
  local room = f.w1 - x - L.pad - L.btn - (word and L.key + 6 or 0) - 8
  squeeze(f.a, o.name, { 15, 14, 13, 12, 11 }, "ink", room, "LEFT")
  f.a:SetWidth(room)
  local sub, ink = nil, nil
  if type(o.sub) == "function" then
    local ok, a, b = pcall(o.sub)
    if ok then sub, ink = a, b end
  end
  squeeze(f.b, sub or "", { 12, 11, 10, 9 }, ink or "ink2", room, "LEFT")
  f.b:SetWidth(room)
  if not f.stood then f.stood = true f.a:SetPoint("TOPLEFT", f, "TOPLEFT", x, -8) f.b:SetPoint("TOPLEFT", f, "TOPLEFT", x, -27) end
  if word then squeeze(f.key.a, word, { 12, 11, 10, 9 }, "ink", L.key - 10, "CENTER") end
  local mouse = not fighting()
  if f.mouse_ ~= mouse then f.mouse_ = mouse f:EnableMouse(mouse) end
  if fresh then f:Show() D.Light() if D.LivePaint and next(D.lives or {}) then D.LivePaint() end end
  return true
end
function D.TalkTick(el)
  local b = D.talkBeat
  b.look = (b.look or 0) - (el or 0)
  if b.look > 0 then return end
  b.look = L.look
  D.TalkPaint()
end
function D.Talk(o)
  if type(o) ~= "table" or type(o.name) ~= "string" or o.name == "" or type(o.hang) ~= "function" then return nil, "words" end
  local fresh = not D.talk
  D.talk = o
  if fresh then D.talkAt = now() end                         -- (a key does nothing for a moment: your mouse may stand there)
  local b = D.talkBeat
  if not b then
    b = CreateFrame("Frame", nil, UIParent)
    D.talkBeat = b
    b:SetScript("OnUpdate", function(_, el) D.TalkTick(el) end)
  end
  b.look = L.look
  b:Show()
  D.TalkPaint()
  if fresh then D.Dirty(true) end
  return true
end
function D.TalkDone()
  if not D.talk then return false end
  D.talk = nil
  if D.talkBeat then D.talkBeat:Hide() end
  D.TalkPaint()
  D.Dirty(true)
  return true
end
