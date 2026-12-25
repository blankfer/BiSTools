--[[
  BiSTheme :: DeckFace.lua - A REAL HEAD ON A ROW (23 Dec 2026; Arn: "real 3d faces, make the sketch page"). Since 24 Dec
  2026 A SMALL ONE IN A ROUND FRAME (Arn, his Messages page, heads over the names: "lets make the contact picuter smaller in that circle").
  The client cannot cut a model round: the model is a square as wide as the hole, and a rim (D.FACE.rim, a file) lies over its corners.

  A row's (or a page's) `face` = { key = who, unit = a unit token that is them and in sight, display = a body of their race and sex }.
  A row's `pic` stands there until the head has drawn, and stays when it never does. A page's `face` stands left of its title.
    - one model a PERSON a surface (f.faces), never one a row: a list that moves dresses nobody again.
    - somebody once drawn as themselves stays so when they walk away; a stand-in becomes them when they come near.
    - A HEAD STANDS STILL. Only the one under the mouse turns to you and breathes: its own OnUpdate, D.FACE.turn s long, then nothing runs.
    - a model ignores its parent's alpha: away in a fight and while the interface is faded (D.ModelAway), dressed again after.
  Sizes and the camera: D.FACE, the only place to tune them.
]]
local T = rawget(_G, "BiSTheme")
local D = T and T.Deck
if not D then return end
local MINOR = 5                        -- 3 (24 Dec): small, in a round frame; 2 (23 Dec): a head slides with its row
if (T.DECKFACE_MINOR or 0) >= MINOR then return end
T.DECKFACE_MINOR = MINOR

D.FACE = { hole = 26, disc = 36, room = 48, zoom = 0.95, side = 0.45, turn = 0.25, still = 0.3, most = 16,
  title = { hole = 30, disc = 42, room = 50 }, rim = D.FACE and D.FACE.rim }

local function ask(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a = pcall(fn, ...)
  if not ok or a == nil or (issecretvalue and issecretvalue(a)) then return nil end
  return a
end
local function now() return ask(GetTime) or 0 end
local function drawn(v) return (tonumber(ask(v.GetModelFileID, v)) or 0) > 0 end

--- The camera on the head, turned a little to the side (a new model puts the camera back: said again when it has loaded).
local function pose(v)
  pcall(v.SetPortraitZoom, v, D.FACE.zoom)
  pcall(v.SetFacing, v, v.yaw or v.side or D.FACE.side)
end
local function still(v)
  if v.busy or v.on then return end
  if v.SetPaused then pcall(v.SetPaused, v, true) end
end
--- The mouse is on them / left them: the head turns to you / away again.
function D.FaceTurn(v, on)
  v.on = on and true or nil
  v.busy = true
  if v.SetPaused then pcall(v.SetPaused, v, false) end
  v:SetScript("OnUpdate", function(self, el)
    local rest = self.side or D.FACE.side
    local to = self.on and 0 or rest
    local step = D.FACE.side / D.FACE.turn * (el or 0)
    local yaw = self.yaw or rest
    yaw = yaw < to and math.min(to, yaw + step) or math.max(to, yaw - step)
    self.yaw = yaw
    pcall(self.SetFacing, self, yaw)
    if yaw == to then self.busy = nil self:SetScript("OnUpdate", nil) still(self) end
  end)
end
local function make(f)
  local ok, v = pcall(CreateFrame, "PlayerModel", nil, f)
  if not (ok and v) then return nil end
  v:EnableMouse(false)
  v:SetScript("OnModelLoaded", function(self)
    pose(self)
    -- (a moment later: held on the very first picture a body may still stand with its arms out)
    if C_Timer and C_Timer.After then C_Timer.After(D.FACE.still, function() still(self) end) end
    if D.Dirty then D.Dirty(true) end                      -- (the picture steps aside)
  end)
  return v
end
--- The model of one person on this surface.
local function take(f, key)
  f.faces = f.faces or {}
  local v = f.faces[key]
  if v then return v end
  local n, old = 0, nil
  for k, x in pairs(f.faces) do
    n = n + 1
    if x.at ~= D.paints and (not old or x.at < f.faces[old].at) then old = k end
  end
  if n >= D.FACE.most then
    if not old then return nil end
    v = f.faces[old]
    f.faces[old] = nil
    v.how, v.what, v.yaw, v.on, v.busy, v.deaf = nil, nil, nil, nil, nil, nil
    v:SetScript("OnUpdate", nil)
  else v = make(f) end
  f.faces[key] = v
  return v
end
--- The round frame, its middle at x, y from the foot of `w`: the ground under the picture, the rim over it (a frame of its own: over a model).
function D.FaceRound(w, x, y, disc)
  if not w.faceOn then
    w.faceOn = CreateFrame("Frame", nil, w)
    w.faceBack, w.faceRim = w:CreateTexture(nil, "BORDER"), w.faceOn:CreateTexture(nil, "OVERLAY")
  end
  for _, t in ipairs({ w.faceBack, w.faceRim }) do
    t:ClearAllPoints() t:SetPoint("CENTER", w, "BOTTOMLEFT", x, y) t:SetSize(disc, disc) if t == w.faceBack then t:SetTexture(D.Disc(disc / 2)) end t:SetVertexColor(D.Kit.rgb("bg"))
  end
  if D.FACE.rim and w.faceRim.art ~= D.FACE.rim then w.faceRim.art = D.FACE.rim w.faceRim:SetTexture(D.FACE.rim) end
  w.faceOn:SetFrameLevel((w:GetFrameLevel() or 1) + 3)
  w.faceBack:Show() w.faceRim:SetShown(D.FACE.rim ~= nil)
end
--- Their head, h high, standing `down` under the foot of `w` (a row's piece, the title's), in the middle of the `room` from x on. Answers
--- the model, and whether it has drawn.
function D.Face(w, face, h, x, room, down)
  local f = D.frame
  if type(face) ~= "table" or not face.key or not (face.unit or face.display) or D.ModelAway() then return nil, false end
  local v = take(f, face.key)
  if not v then return nil, false end
  v.at = D.paints
  local home = w.home or f                                 -- (a row's head slides with its row: DeckScroll.lua)
  if (v.home or f) ~= home then v.home = home v:SetParent(home) end
  v.seen, v.side = 1, face.side                            -- (somebody who leans far forward looks straight ahead: turned, the head leaves the frame)
  v:SetAlpha(1)
  v:ClearAllPoints()
  v:SetPoint("BOTTOM", w, "BOTTOMLEFT", x + room / 2, down)
  if v.high ~= h then v.high = h v:SetSize(h, h) end
  v:SetFrameLevel((f:GetFrameLevel() or 1) + 3)
  if not v:IsShown() then v:Show() if v.how and not drawn(v) then v.tries = 0 end end      -- (shown before it is dressed: a hidden one loads nothing)
  -- (somebody in sight whose body never came: their race stands in, for a while)
  if v.how == "unit" and not drawn(v) and (v.tries or 0) >= 5 then v.deaf = now() end
  local how = face.unit and not (v.deaf and face.display and now() - v.deaf < 60) and "unit" or face.display and "body" or "unit"
  local again = v.how and not drawn(v) and (v.tries or 9) < 5 and now() - (v.since or 0) >= 0.9      -- (new to this client: asked again)
  if v.how ~= how and not (v.how == "unit" and drawn(v)) or how == "body" and v.how == "body" and v.what ~= face.display or again then
    v.tries = again and v.tries + 1 or 0
    v.how, v.what, v.since = how, face.display, now()
    if v.SetPaused then pcall(v.SetPaused, v, false) end
    pcall(v.ClearModel, v)
    if how == "unit" then pcall(v.SetUnit, v, face.unit) else pcall(v.SetDisplayInfo, v, face.display) end
    pose(v)
  end
  local ready = drawn(v)
  if not ready and (v.tries or 9) < 5 then D.ticking = true end
  return v, ready
end
--- Has the head of `key` drawn on this surface? nil = it was never asked for.
function D.FaceDrawn(key)
  local v = D.frame and D.frame.faces and D.frame.faces[key]
  if v and v.how then return drawn(v) end
end
--- The end of a paint: who is not on it any more steps aside, still dressed.
function D.FaceEnd(f)
  for _, v in pairs(f.faces or {}) do if v.at ~= D.paints and v:IsShown() then v:Hide() end end
end
--- The interface faded, or a fight began: all of them gone at once (painted again, they are back).
function D.FaceAway(f)
  for _, v in pairs(f and f.faces or {}) do if v:IsShown() then v:Hide() end end
end
