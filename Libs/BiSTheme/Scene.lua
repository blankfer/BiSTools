--[[
  BiSTheme :: Scene.lua - ONE 3D SCENE PER SCREEN, for every BiS addon (SCENE_MINOR 1, 21 Dec 2026; the BiS Tools redo,
  step 1: "make them feel like apps, 3d models where appropriate").

  What BiS Shell learned building SURVIVOR, MADNESS, HYJAL in 3D (Games/Survivor3D.lua's kit `G.Scene3D.K`, 16-20 Dec):
  - ONE ModelScene and one camera per screen - never a model frame per creature (one scene held 100 actors at ~90 fps on
    Forever; a frame each costs far more and cannot share a camera).
  - The LENS IS MEASURED, never trusted: SetCameraFieldOfView(0.9) gave about half that on Forever. `Sc.Lens` asks the
    frame where points land (Project3DPointTo2D) and corrects the ask until the lens answers.
  - Actors are POOLED and PARKED (alpha 0), never hidden and dressed again: a hidden model may lose its picture, and a
    re-dress is the costly part. Dressed only when the display changes.
  - Fitted ONCE per display (its active box measured on an actor still at scale 1, kept), so a creature stands as tall as
    asked whatever its own size; a model with no box yet is asked again by the host's own loop.
  - HIDDEN WHENEVER THE UI IS FADED (21 Dec, the stuck boss: a model ignores its parent's alpha): in a fight, or while
    UIParent's alpha is under 0.5 (a clean screenshot). The scene comes back by itself after.
  The camera math is Shell's (`K.Lens`, `K.Aim`, `K.Project`, `K.Unproject`), copied here as the shared canon; BiS Shell
  moves onto this copy once its open engine PRs are in (until then it keeps its own - the same math).

  No ticker of its own: the host paints (`Sc.Begin` / `Sc.Take` ... / `Sc.End` once per paint). One event frame for the
  whole kit, two events (the fight's start and end), plus a post-hook on UIParent:SetAlpha.

  local Sc = BiSTheme.Scene
  local sc = Sc.New(parent, { pitch = 0.35, dist = 12 })        -- a ModelScene on parent (nil = this client has none)
  Sc.Begin(sc)
  local a = Sc.Take(sc, "boss")                                  -- the same key = the same actor, paint after paint
  Sc.Dress(a, { display = 11502 }) Sc.Place(sc, a, 0, 0, 0, yaw, Sc.Fit(sc, a, 3))   -- 3 yards tall
  Sc.End(sc)                                                     -- every actor not taken this paint is parked
  SELF-GUARDED like the other kit files: newest SCENE_MINOR wins. Canon here; _bisdev/sync.ps1 copies it out.
]]
local T = BiSTheme
if type(T) ~= "table" then T = {} BiSTheme = T end
if (T.SCENE_MINOR or 0) >= 2 then return end
T.SCENE_MINOR = 2                                          -- 2 (23 Dec 2026): Sc.Box; o.fight = a scene that stays in a fight

local Sc = T.Scene or {}
T.Scene = Sc
Sc.SCENE_FIGHT = true              -- (this copy knows o.fight)

Sc.WANT_FOV = 0.8                 -- the lens we want, top to bottom (radians)
Sc.FIT_K = { 0.05, 20 }           -- a fitted scale stays inside these
Sc.FIT_WAIT = 3                   -- s: a display with no box after this long is left at scale 1
Sc.MAX = 40                       -- actors one scene may make
Sc.UI_FADED = 0.5                 -- UIParent's alpha under this = the interface is away

local function plain(v) if v == nil or (issecretvalue and issecretvalue(v)) then return nil end return v end
local function num(v) return tonumber(plain(v)) end
local function call(o, m, ...)
  if o and type(o[m]) == "function" then return pcall(o[m], o, ...) end
  return false
end
Sc.call = call
local function now() return (GetTime and num(GetTime())) or 0 end

--------------------------------------------------------------------
-- the camera (Shell's kit)
--------------------------------------------------------------------
local function raw(sc, x, y, z)
  local ok, px, py = call(sc.f, "Project3DPointTo2D", x, y, z)
  px, py = num(px), num(py)
  if ok and px and py then return px, py end
end

function Sc.Size(sc)
  local w, h = num(sc.f:GetWidth()), num(sc.f:GetHeight())
  if not (w and w > 10 and h and h > 10) then w, h = 1920, 1080 end
  sc.w, sc.h = w, h
  return w, h
end

--- The lens, measured: a point 10 yards ahead of a level camera is the middle; one yard aside and one up say how many
--- frame units a yard is there. The asked field of view is corrected until the lens answers (a few tries).
function Sc.Lens(sc, want)
  local f = sc.f
  local w, h = Sc.Size(sc)
  want = want or Sc.WANT_FOV
  local fov = sc.askFov or want
  sc.lensOk = false
  for _ = 1, 4 do
    call(f, "SetCameraFieldOfView", fov)
    call(f, "SetCameraPosition", 0, 0, 0)
    call(f, "SetCameraOrientationByYawPitchRoll", 0, 0, 0)
    local x0, y0 = raw(sc, 10, 0, 0)
    local x1 = raw(sc, 10, 1, 0)
    local _, y2 = raw(sc, 10, 0, 1)
    if not (x0 and x1 and y2 and x0 > 0 and y0 > 0) then break end
    local k = (w / 2) / x0
    sc.k, sc.cx, sc.cy = k, x0 * k, y0 * k
    sc.fx, sc.fy = math.abs(x1 - x0) * k * 10, math.abs(y2 - y0) * k * 10
    if sc.fy <= 0 then break end
    sc.lens = 2 * math.atan((h / 2) / sc.fy)
    sc.askFov, sc.lensOk = fov, true
    if math.abs(sc.lens - want) < 0.02 then break end
    fov = math.max(0.2, math.min(2.6, fov * want / sc.lens))
  end
  if not sc.lensOk then                                 -- no answer: a plain pinhole guessed
    sc.k, sc.cx, sc.cy = 1, w / 2, h / 2
    sc.fy = (h / 2) / math.tan(want / 2)
    sc.fx, sc.lens, sc.guess = sc.fy, want, true
  end
  return sc.lens
end

--- The camera behind its target (cam.tx, cam.ty on the ground), cam.dist away, cam.pitch down; which way the frame's
--- pitch goes is ASKED once (the target must land mid-frame).
function Sc.Aim(sc)
  local f, c = sc.f, sc.cam
  if not sc.fy then Sc.Lens(sc) end
  local tx, ty = c.tx or 0, c.ty or 0
  c.x, c.y, c.z = tx - c.dist * math.cos(c.pitch), ty, (c.tz or 0) + c.dist * math.sin(c.pitch)
  call(f, "SetCameraPosition", c.x, c.y, c.z)
  if not sc.sign then
    for _, sg in ipairs({ 1, -1 }) do
      call(f, "SetCameraOrientationByYawPitchRoll", 0, sg * c.pitch, 0)
      local x, y = raw(sc, tx, ty, c.tz or 0)
      if x and math.abs(x * sc.k - sc.w / 2) < sc.w * 0.08 and math.abs(y * sc.k - sc.h / 2) < sc.h * 0.08 then
        sc.sign = sg
        break
      end
    end
    if not sc.sign then sc.sign = 1 end
  end
  call(f, "SetCameraOrientationByYawPitchRoll", 0, sc.sign * c.pitch, 0)
end

--- A world point on the frame, in the frame's units from its bottom-left (the frame's own answer).
function Sc.Project(sc, x, y, z)
  local px, py = raw(sc, x, y, z or 0)
  if not px then return nil end
  return px * sc.k, py * sc.k
end

--- The other way: a spot on the frame -> the point of the level z0 (the ground: 0) under it; nil above the horizon.
function Sc.Unproject(sc, sx, sy, z0)
  local c = sc.cam
  local p = c.pitch
  local u, v = (sx - sc.cx) / sc.fx, (sy - sc.cy) / sc.fy
  local cp, sp = math.cos(p), math.sin(p)
  local dx, dy, dz = cp + v * sp, -u, -sp + v * cp
  if dz >= -1e-4 then return nil end
  local t = ((z0 or 0) - c.z) / dz
  return c.x + t * dx, c.y + t * dy
end

--------------------------------------------------------------------
-- the scene and its actors
--------------------------------------------------------------------
Sc.live = Sc.live or setmetatable({}, { __mode = "k" })

--- A ModelScene on parent, filling it (nil when this client has none). o = { pitch, dist, tx, ty, tz, fov, level, max, fight }: fight =
--- it stays in a fight (one small thing on a page that is used while fighting, never a crowd).
function Sc.New(parent, o)
  o = o or {}
  local ok, f = pcall(CreateFrame, "ModelScene", nil, parent)
  if not (ok and f and f.CreateActor) then return nil end
  f:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
  f:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 0, 0)
  if o.level and parent.GetFrameLevel then f:SetFrameLevel((parent:GetFrameLevel() or 1) + o.level) end
  call(f, "EnableMouse", false)
  call(f, "SetCameraNearClip", 0.2)
  call(f, "SetCameraFarClip", 250)
  call(f, "SetLightVisible", true)
  call(f, "SetLightAmbientColor", 0.6, 0.57, 0.55)
  call(f, "SetLightDiffuseColor", 1, 0.92, 0.82)
  local sc = { f = f, fight = o.fight, cam = { pitch = o.pitch or 0.3, dist = o.dist or 12, tx = o.tx or 0, ty = o.ty or 0, tz = o.tz or 0 },
    want = o.fov, max = o.max or Sc.MAX, made = 0, pool = {}, byKey = {}, taken = {}, fit = {}, since = {} }
  Sc.live[sc] = true
  Sc.Guard(sc)
  return sc
end

--- The camera again (after the frame changed size, or cam was moved).
function Sc.Camera(sc)
  sc.fy, sc.sign = nil, nil
  Sc.Lens(sc, sc.want)
  Sc.Aim(sc)
end

function Sc.Park(a)
  if a and a.scOn ~= false then call(a, "SetAlpha", 0) a.scOn = false end
end

--- One paint: Begin, Take what is on screen, End parks the rest.
function Sc.Begin(sc) sc.taken = {} end

--- The actor for key (the same one paint after paint), nil when the client will make no more.
function Sc.Take(sc, key)
  local a = sc.byKey[key]
  if not a then
    a = table.remove(sc.pool)
    if not a then
      if sc.made >= sc.max then return nil end
      local ok, made = call(sc.f, "CreateActor")
      if not (ok and made) then return nil end
      a, sc.made = made, sc.made + 1
    end
    a.scKey = key
    sc.byKey[key] = a
  end
  sc.taken[key] = true
  if a.scOn ~= true then call(a, "SetAlpha", 1) call(a, "Show") a.scOn = true end
  return a
end

function Sc.End(sc)
  for key, a in pairs(sc.byKey) do
    if not sc.taken[key] then
      Sc.Park(a)
      sc.byKey[key] = nil
      sc.pool[#sc.pool + 1] = a                      -- (kept dressed: the same display again costs nothing)
    end
  end
end

--- What the actor wears: { display = creature display id } or { file = model file id }; dressed only on a change.
function Sc.Dress(a, what)
  if not (a and type(what) == "table") then return end
  local key = what.display and ("d" .. what.display) or what.file and ("f" .. what.file) or nil
  if not key or a.scDress == key then return end
  a.scDress, a.scSize = key, nil
  call(a, "ClearModel")
  if what.display then call(a, "SetModelByCreatureDisplayID", what.display) else call(a, "SetModelByFileID", what.file) end
end

--- The actor's active box: its low and its high corner, six numbers; nil while it has none (not loaded yet).
function Sc.Box(a)
  local ok, x1, y1, z1, x2, y2, z2 = call(a, "GetActiveBoundingBox")
  if not ok then return nil end
  if type(x1) == "table" then x1, y1, z1, x2, y2, z2 = x1.x, x1.y, x1.z, y1 and y1.x, y1 and y1.y, y1 and y1.z end
  x1, y1, z1, x2, y2, z2 = num(x1), num(y1), num(z1), num(x2), num(y2), num(z2)
  if not (x1 and y1 and z1 and x2 and y2 and z2) then return nil end
  if math.max(x2 - x1, y2 - y1, z2 - z1) > 0.05 then return x1, y1, z1, x2, y2, z2 end
end

--- Its longest side in yards, nil while it has no box.
function Sc.Size3(a)
  local x1, y1, z1, x2, y2, z2 = Sc.Box(a)
  if x1 then return math.max(x2 - x1, y2 - y1, z2 - z1) end
end

--- Has it drawn? (the host asks again on its next paint while not)
function Sc.Drawn(a) return Sc.Size3(a) ~= nil end

--- The scale that makes the actor `yards` tall: measured once per display on an actor at scale 1 and kept; nil = wait
--- (not drawn yet; after Sc.FIT_WAIT s it is 1 for good).
function Sc.Fit(sc, a, yards)
  local id = a and a.scDress
  if not id then return nil end
  local k = sc.fit[id .. ":" .. yards]
  if k then return k end
  local s = (a.scScale or 1) == 1 and Sc.Size3(a)
  if s then
    k = math.max(Sc.FIT_K[1], math.min(Sc.FIT_K[2], yards / s))
  else
    sc.since[id] = sc.since[id] or now()
    if now() - sc.since[id] < Sc.FIT_WAIT then return nil end
    k = 1
  end
  sc.fit[id .. ":" .. yards] = k
  return k
end

--- Where it stands (yards), which way it faces, how big; each written only on a change.
function Sc.Place(sc, a, x, y, z, yaw, scale)
  if not a then return end
  z = z or 0
  if a.scX ~= x or a.scY ~= y or a.scZ ~= z then a.scX, a.scY, a.scZ = x, y, z call(a, "SetPosition", x, y, z) end
  if yaw and a.scYaw ~= yaw then a.scYaw = yaw call(a, "SetYaw", yaw) end
  scale = scale or 1
  if a.scScale ~= scale then a.scScale = scale call(a, "SetScale", scale) end
end

--- An animation (by id), set only on a change.
function Sc.Anim(a, id)
  if a and a.scAnim ~= id then a.scAnim = id call(a, "SetAnimation", id) end
end

--------------------------------------------------------------------
-- the guard: away while the interface is
--------------------------------------------------------------------
function Sc.Away(stays)
  if not stays and (Sc.fight or InCombatLockdown and plain(InCombatLockdown())) then return true end
  local a = UIParent and UIParent.GetAlpha and num(UIParent:GetAlpha())
  return (a ~= nil and a < Sc.UI_FADED) and true or false
end

--- Shown only while the interface is (and the host wants it: sc.off = the host's own "not now").
function Sc.Guard(sc)
  local want = not sc.off and not Sc.Away(sc.fight)
  if sc.shownBy ~= want then
    sc.shownBy = want
    if want then sc.f:Show() else sc.f:Hide() end
  end
end
function Sc.GuardAll() for sc in pairs(Sc.live) do Sc.Guard(sc) end end

if not T.SCENE_HOOKED and CreateFrame then
  local ok, ev = pcall(CreateFrame, "Frame")
  if ok and ev then
    T.SCENE_HOOKED = true
    ev:RegisterEvent("PLAYER_REGEN_DISABLED")
    ev:RegisterEvent("PLAYER_REGEN_ENABLED")
    ev:SetScript("OnEvent", function(_, e)
      local S = T.Scene
      S.fight = (e == "PLAYER_REGEN_DISABLED") or nil
      S.GuardAll()
    end)
    Sc.events = ev
    if hooksecurefunc and UIParent then
      pcall(hooksecurefunc, UIParent, "SetAlpha", function() local S = T.Scene if S and S.GuardAll then S.GuardAll() end end)
    end
  end
end
