--[[ BiSTheme / DeckOff.lua - THE PHONE SWITCHES OFF WITH YOU (24 Dec 2026).
  Arn: "When we /camp /logout can we make the phone do a shutting down animation cancel if stop logging out".
  The game counts down before it lets you go (PLAYER_CAMPING for /camp and /logout, PLAYER_QUITING for /quit) and says when you stopped
  (LOGOUT_CANCEL - which did NOT come when Arn moved, live, 24 Dec: the phone stayed black. So it is never the only sign: moving, the game's own
  countdown window gone, and still being here after the count each wake it too; `D.offBy` = what did). An open phone goes dark, a ring turns, and for the last moment it is black. Stopped: it wakes where it was.
  - a phone that is shut or folded stays that: nothing is opened for this
  - a click wakes the phone and the game goes on counting: we never touch the logout itself
  - where you can leave at once (an inn, a city) the game does not count: there is nothing to see
  - a fight begins: gone at once (the logout is over then too)
  LEAN: rare events (moving is heard only while the phone is dark); one OnUpdate, on its own frame, only while the phone is dark.
  After Deck.lua and DeckOverlay.lua in the TOC. ]]
BiSTheme = BiSTheme or {}
local T = BiSTheme
local D = T.Deck
if not D or not T.DECK_READY then return end
local MINOR = 4                                             -- 4 (26 Dec): the side key held: slide to power off (D.PowerAsk; the slide is Glass.lua's)
if (T.DECKOFF_MINOR or 0) >= MINOR then return end
T.DECKOFF_MINOR = MINOR

-- s: the screen goes dark; the ring and the words come; from then on black (the game counts 20); awake again. The ring.
D.POWER = { dark = 0.9, say = 0.6, black = 18.6, gone = 0.8, over = 24, look = 0.25, wake = 0.55, dots = 8, dot = 4, ring = 11, turn = 0.8, fps = 20, word = "Shutting down", level = 34 }      -- (level: over all of the phone, under the windows pulled out of it)
local O = D.POWER

local function soft(a) a = math.max(0, math.min(1, a)) return a * a * (3 - 2 * a) end

local function build(f)
  local k = CreateFrame("Button", nil, f)
  f.off = k
  k:Hide()
  k:SetAllPoints(f)
  k:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  k:RegisterForDrag("LeftButton")
  k:SetScript("OnDragStart", function() f:GetScript("OnDragStart")(f) end)
  k:SetScript("OnDragStop", function() f:GetScript("OnDragStop")(f) end)
  k:SetScript("OnClick", function() D.PowerOn(nil, "click") end)
  k:SetScript("OnHide", function() D.PowerOn(true, "shut") end)      -- (put away meanwhile: opened again it is an ordinary phone)
  k.bg = D.Rounded(k, "BACKGROUND", D.RADIUS.phone)
  k.bg:SetColorTexture(0, 0, 0, 1)                         -- art (a screen without power, in every look)
  k.top = CreateFrame("Frame", nil, k)
  k.top:SetAllPoints(k)
  k.dots = {}
  for i = 1, O.dots do
    local t, a = D.Soft(k.top:CreateTexture(nil, "ARTWORK")), (i - 1) / O.dots * 2 * math.pi
    t:SetPoint("CENTER", k.top, "CENTER", math.sin(a) * O.ring, math.cos(a) * O.ring + 10)
    k.dots[i] = t
  end
  k.word = k.top:CreateFontString(nil, "ARTWORK")
  T.Letters.Set(k.word, 12)
  k.word:SetTextColor(1, 1, 1, 0.8)                        -- art
  k.word:SetPoint("TOP", k.top, "CENTER", 0, -O.ring - 6)
  return k
end

--- Is the game's own countdown still up? nil = nobody can say.
local function counting()
  if type(StaticPopup_Visible) ~= "function" then return nil end
  for _, which in ipairs({ "CAMP", "QUIT" }) do
    local ok, up = pcall(StaticPopup_Visible, which)
    if ok and up then return true end
  end
  return false
end
--- You are still here although you should not be: true when it woke the phone.
local function stayed(k)
  if k.t >= O.over then return D.PowerOn(nil, "still here") end
  if k.t < (k.nextLook or 0) then return false end
  k.nextLook = k.t + O.look
  local up = counting()
  if up then k.count = true return false end
  if up == false and k.count and k.t < O.black then return D.PowerOn(nil, "countdown gone") end      -- (in the last moment it goes by itself)
  return false
end

--- One look at it: how dark, which dot is bright.
local function draw(k)
  if k.out then
    local a = k.t / O.wake
    if a >= 1 then return D.PowerOn(true) end
    k:SetAlpha(k.from * (1 - soft(a)))
    return
  end
  k:SetAlpha(soft(k.t / O.dark))
  k.top:SetAlpha(soft((k.t - O.say) / 0.4) * (1 - soft((k.t - O.black) / O.gone)))
  if stayed(k) or k.t >= O.black + O.gone then return end      -- (black: nothing moves any more)
  local lit = math.floor(k.t / O.turn * O.dots) % O.dots
  if lit ~= k.lit then
    k.lit = lit
    for i, t in ipairs(k.dots) do t:SetVertexColor(1, 1, 1, 0.18 + 0.82 * (1 - ((lit - (i - 1)) % O.dots) / O.dots) ^ 1.6) end      -- art
  end
end
local function tick(k, el)
  k.acc = k.acc + (el or 0)
  if k.acc < 1 / O.fps and not k.out then return end
  k.t, k.acc = k.t + k.acc, 0
  draw(k)
end

--- The side key was held: "slide to power off" over the phone. The slide says /logout (Glass.lua has why); what follows is the game's countdown, heard here.
function D.PowerAsk()
  local f, G = D.frame, T.Glass
  if D.fight or D.offOn or not (f and f:IsShown() and G and G.PowerSlide) then return false end
  D.slideOn = true
  if D.OverlayClear then D.OverlayClear(D.mainSurf) end
  for _, e in ipairs(D.lines or {}) do if e.ClearFocus then e:ClearFocus() end end
  if G.PowerSlide(f, { r = f.bg and f.bg.radius, level = O.level, gone = function() D.slideOn = nil if not D.fight then D.Dirty(true) end end }) then return true end
  D.slideOn = nil
  D.Dirty(true)
  return false
end
--- You are logging out. Answers true when there is a phone to switch off.
function D.PowerOff()
  local f = D.frame
  if D.fight or not (f and f:IsShown()) or D.offOn then return false end
  local k = f.off or build(f)
  D.offOn = true
  if D.OverlayClear then D.OverlayClear(D.mainSurf) end     -- (its secure buttons lie over everything; DeckOverlay.lua lays none while this is on)
  for _, e in ipairs(D.lines or {}) do if e.ClearFocus then e:ClearFocus() end end
  k:SetFrameLevel((f:GetFrameLevel() or 1) + O.level)
  k.top:SetFrameLevel(k:GetFrameLevel() + 1)
  k.bg:Corner(f.bg and f.bg.radius or D.RADIUS.phone)
  for _, t in ipairs(k.dots) do D.Dot(t, O.dot) end
  k.word:SetText(O.word)
  k.t, k.acc, k.out, k.lit, k.count, k.nextLook = 0, 0, nil, nil, nil, nil
  D.offBy = nil
  pcall(D.offEvents.RegisterEvent, D.offEvents, "PLAYER_STARTED_MOVING")
  k:EnableMouse(true)
  draw(k)
  k:Show()
  k:SetScript("OnUpdate", tick)
  return true
end
--- You stay (or `quick`: gone at once). The page under it was there all the time.
function D.PowerOn(quick, by)
  local k = D.frame and D.frame.off
  if not (k and D.offOn) then return false end
  D.offBy = D.offBy or by or "asked"
  pcall(D.offEvents.UnregisterEvent, D.offEvents, "PLAYER_STARTED_MOVING")
  if not quick and k.out then return true end
  if quick or not k:IsVisible() then
    D.offOn = nil
    k:SetScript("OnUpdate", nil)
    k:Hide()
    if D.frame:IsShown() and not D.fight then D.Dirty(true) end      -- (its secure buttons come back with the paint)
    return true
  end
  k.from, k.t, k.acc, k.out = k:GetAlpha(), 0, 0, true
  k:EnableMouse(false)
  k:SetScript("OnUpdate", tick)
  return true
end

local ev = D.offEvents or CreateFrame("Frame")
D.offEvents = ev
for _, e in ipairs({ "PLAYER_CAMPING", "PLAYER_QUITING", "LOGOUT_CANCEL", "PLAYER_REGEN_DISABLED" }) do pcall(ev.RegisterEvent, ev, e) end
ev:SetScript("OnEvent", function(_, e)
  if e == "LOGOUT_CANCEL" or e == "PLAYER_STARTED_MOVING" then D.PowerOn(nil, e)
  elseif e == "PLAYER_REGEN_DISABLED" then D.PowerOn(true, e)
  else D.PowerOff() end
end)
