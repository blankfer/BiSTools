-- BiSTools / Tools / NavHud.lua - THE LINE ON THE GROUND (NS.NavHud, 23 Dec 2026): Nav's lane (two faint lines, or chevrons) and ring in the world.
--
-- Arn, 23 Dec: "like a Mercedes or Tesla heads up display where it shows you ... on your POV, what line to follow ... draw like a
-- circle on where it should be on the ground". Picked look B: chevrons that lead to the spot, and a ring at it.
--
-- HOW: addons cannot draw in the world, and the client does not say where the camera looks. But it puts its map pin on the screen
--   (C_Navigation.GetFrame) and we know where that pin is - so the camera's tilt and turn are the only two unknowns, two numbers of
--   the screen, solved outright (H.Solve). MEASURED live 23 Dec (dev addon BiSNavProbe, 135 looks): right to 1-3 pixels, with
--   H.LENS = 1.0 screen heights and H.EYE = 2 yards over your feet. So the pin of a trip is OURS while the line is on: your own
--   waypoint is kept (db.pin) and comes back at the end, also after a /reload in the middle.
--   No pin on the screen (under some 5 yards, or behind you): the last tilt, and the camera behind your back.
-- THE GROUND IS FLAT TO US: the client tells no heights. Up a hill the line leads right but floats or sinks a little.
-- LEAN: every frame while it is on (a ground line that lags looks wrong) - some 50 quads, sums only, no tables; off = nothing at all.
--   NOTHING MOVED since the last drawing (you, the camera, the way) = nothing is laid again, only the light runs on, H.LIGHT times a second
--   (25 Dec 2026, Arn: "check for more wasted cpu": gathering, fighting, reading the map cost as much as running).
-- THE RING TAKES OFF (26 Dec 2026, NavMarks.lua): the plant itself is seen = the ring flies up to it and is its reticle. `share` of it is gone from
--   the ground: how "ring" = the pieces are over there, we only say where they would lie; "cross" = it shrinks and fades where it is. The lane goes with it.
local _, NS = ...
local N, Q = NS.Nav, NS.NavFind
local H = {}
NS.NavHud = H

H.LENS, H.EYE = 1.0, 2.0
H.GAP, H.FLOW = 4.5, 3         -- yards between two chevrons; yards a second they run
H.FROM, H.FAR = 3, 60        -- yards: the first one from your feet, the last
H.WIDE, H.LONG = 2.4, 3.2    -- a chevron, yards (long: the ground is seen flat, 23 Dec picture)
H.RING = 3                   -- the ring, yards out from its middle
-- NOTHING IN IT (Arn, 23 Dec, his picture: "nothing in the center it blocks the blood lets make a square or circle but nothing in the middle"):
-- only a rim, of pieces like the lane's.
H.RIM, H.SIDES = 0.28, 16    -- how wide the rim is, yards; how many pieces
H.MOST = 16
-- TWO FAINT LINES (Arn, 23 Dec, in the game: the chevrons "kinda get in the way of whats in the ground can we do 2 faint lines alphed and
-- the center clear"): a lane to walk in. The chevrons stay as a choice (db.arrows).
H.LANE, H.THICK = 1.5, 0.14  -- yards from the middle of the way to each line; how thick a line is
H.STEP = 3                   -- yards: a piece of a line
H.SOFT, H.GLOW = 0.38, 0.22  -- how strong they are at your feet; a soft light running along them says which way
H.WAVE, H.RUN = 24, 12       -- yards between two lights; yards a second they run
-- A RAMP THAT WINDS (Arn, 24 Dec, inside Orgrimmar's tower: a knot of squares at his feet): every lap of it lies on the last one for us, who see no
-- heights. So the lines end where the way has turned this far round, and what stands over your head has no ring on your floor.
H.WIND = 4.2                 -- radians, all to one side (240 degrees)
H.LIGHT = 20                 -- times a second the light moves on while nothing else does
H.STILL = { 0.01, 0.0002 }   -- moved less than this since it was drawn (yards; radians, a tenth of a pixel) = it stands
H.LOST, H.BLIND = 1, 15      -- without the pin the line stays right until the camera moves: s of turning it, s in all, before it fades
H.FAINT = 0.5
H.DRAG = 0.2                 -- s: the left button held on the world longer than this turns the camera (a click does not)
H.SEE = 250                  -- yards: the ring and its name only this near (23 Dec, Tirisfal: a name in the sky for a spot 2,900 yards off)
H.LOG = 40                   -- when the pin came and went, for me to read (db.log)
H.ART = "Interface\\AddOns\\BiSTools\\Media\\"

local ask = Q.ask
local cos, sin, sqrt, atan2, asin, max, min = math.cos, math.sin, math.sqrt, math.atan2, math.asin, math.max, math.min
local function now() return ask(rawget(_G, "GetTime")) or 0 end

---------------------------------------------------------------------------------------------------------------------------------
-- THE PIN
---------------------------------------------------------------------------------------------------------------------------------
local function setPin(m, x, y)
  local C, P = rawget(_G, "C_Map"), rawget(_G, "UiMapPoint")
  if not (C and C.SetUserWaypoint and P and P.CreateFromCoordinates) then return false end
  if C.CanSetUserWaypointOnMap and ask(C.CanSetUserWaypointOnMap, m) ~= true then return false end
  local ok, pt = pcall(P.CreateFromCoordinates, m, x, y)
  return ok and pt and pcall(C.SetUserWaypoint, pt) or false
end
local function track(on)
  local S = rawget(_G, "C_SuperTrack")
  if S and S.SetSuperTrackedUserWaypoint then pcall(S.SetSuperTrackedUserWaypoint, on) end
end
function H.PinOn(p)
  local db = N.DB()
  if not db.pin then                                         -- (yours, kept once a trip)
    local C, S = rawget(_G, "C_Map") or {}, rawget(_G, "C_SuperTrack") or {}
    local was = ask(C.GetUserWaypoint)
    local pos = type(was) == "table" and was.position
    db.pin = { m = pos and was.uiMapID, x = pos and pos.x, y = pos and pos.y, on = ask(S.IsSuperTrackingUserWaypoint) and true or nil, quest = ask(S.GetSuperTrackedQuestID) }
  end
  H.pinned = setPin(p.m, p.x, p.y)
  if H.pinned then track(true) end
end
function H.PinOff()
  local db = N.DB()
  local was = db.pin
  if not was then return end
  db.pin, H.pinned = nil, nil
  local C, S = rawget(_G, "C_Map") or {}, rawget(_G, "C_SuperTrack") or {}
  pcall(C.ClearUserWaypoint or error)
  if was.m then setPin(was.m, was.x, was.y) end
  track(was.m and was.on and true or false)
  if was.quest and was.quest ~= 0 and S.SetSuperTrackedQuestID then pcall(S.SetSuperTrackedQuestID, was.quest) end
end

---------------------------------------------------------------------------------------------------------------------------------
-- THE CAMERA
---------------------------------------------------------------------------------------------------------------------------------
--- Where the client draws the pin: share of the screen from the left and from the bottom; nil = not on it.
function H.PinAt()
  local C = rawget(_G, "C_Navigation")
  if not (C and H.pinned) or ask(C.HasValidScreenPosition) ~= true or ask(C.WasClampedToScreen) == true then return nil end
  local f = ask(C.GetFrame)
  if type(f) ~= "table" or not f.GetCenter then return nil end
  local cx, cy = ask(f.GetCenter, f)
  local s, u = ask(f.GetEffectiveScale, f), ask(UIParent.GetEffectiveScale, UIParent)
  if not (type(cx) == "number" and type(cy) == "number" and type(s) == "number" and type(u) == "number" and u > 0) then return nil end
  return cx * s / u / H.w, cy * s / u / H.h
end
--- The camera from one known place: `flat` yards away over the ground, drawn at sx, sy, the camera `zoom` yards behind you.
--- Answers its tilt (down = +) and how far the place is to the left of where it looks (radians). nil = no such camera.
function H.Solve(sx, sy, flat, zoom, wide)
  local rx, ry = (sx - 0.5) * wide / H.LENS, (sy - 0.5) / H.LENS
  local a = rx * rx + ry * ry + 1
  local c = zoom * zoom - flat * flat - H.EYE * H.EYE
  local q = zoom * zoom - a * c
  if q < 0 then return nil end
  local d = (zoom + sqrt(q)) / a
  local rt, up = rx * d, ry * d
  local fw = flat * flat - rt * rt
  if fw <= 0 then return nil end
  return atan2(up, d - zoom) + atan2(H.EYE, sqrt(fw)), asin(max(-1, min(1, -rt / flat)))
end
--- A place `fw` yards ahead of where the camera looks and `rt` to the right, on the ground you stand on: where on the screen
--- (from the middle, in screen heights). nil = behind the camera, or right in front of it.
function H.Show(fw, rt, cp, sp, zoom)
  local d = zoom + fw * cp + H.EYE * sp
  if d < 0.8 then return nil end
  return rt / d * H.LENS, (fw * sp - H.EYE * cp) / d * H.LENS
end

---------------------------------------------------------------------------------------------------------------------------------
-- DRAWING
---------------------------------------------------------------------------------------------------------------------------------
local function build()
  local f = CreateFrame("Frame", nil, UIParent)
  H.frame = f
  f:SetAllPoints(UIParent)
  f:SetFrameStrata("BACKGROUND")
  f:EnableMouse(false)
  f:Hide()
  local function quad(file, layer)
    local t = f:CreateTexture(nil, layer)
    t:SetTexture(file and H.ART .. file or "Interface\\Buttons\\WHITE8X8")
    t:SetSize(1, 1)
    t:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
    t:Hide()
    return t
  end
  f.ring = { IsShown = function(r) return r[1]:IsShown() end, Hide = function(r) for i = 1, #r do r[i]:Hide() end end, cut = {} }
  for i = 1, H.SIDES do f.ring[i], f.ring.cut[i] = quad(nil, "BORDER"), {} end
  f.chev = {}
  for i = 1, H.MOST do f.chev[i] = quad("NavChevron", "ARTWORK") end
  f.lane = {}
  for i = 1, 2 * math.ceil((H.FAR - H.FROM) / H.STEP + 1) do f.lane[i] = quad(nil, "ARTWORK") end
  f.pt = {}                                                  -- (each cut across the lane: its yard, and four points of the screen; used again)
  f.word = f:CreateFontString(nil, "OVERLAY")
  BiSTheme.Letters.Set(f.word, 15, "OUTLINE")
  f.word:Hide()
  f:SetScript("OnUpdate", H.Frame)
  return f
end
-- A picture on the ground: its middle fw, rt; its up side points `turn` to the left of where the camera looks.
-- The four corners by SetVertexOffset (1 = upper left, 2 = lower left, 3 = upper right, 4 = lower right of a 1x1 picture).
local function lay(t, fw, rt, turn, wide, long, cp, sp, zoom)
  local c, s = cos(turn), sin(turn)
  local fx, fy, sx, sy = c * long / 2, -s * long / 2, s * wide / 2, c * wide / 2       -- (ahead of it; to its right: each as ahead, right)
  local x1, y1 = H.Show(fw + fx - sx, rt + fy - sy, cp, sp, zoom)
  local x2, y2 = H.Show(fw - fx - sx, rt - fy - sy, cp, sp, zoom)
  local x3, y3 = H.Show(fw + fx + sx, rt + fy + sy, cp, sp, zoom)
  local x4, y4 = H.Show(fw - fx + sx, rt - fy + sy, cp, sp, zoom)
  if not (x1 and x2 and x3 and x4) then t:Hide() return false end
  local mx, my, k = H.w / 2, H.h / 2, H.h
  t:SetVertexOffset(1, mx + x1 * k, my + y1 * k - 1)
  t:SetVertexOffset(2, mx + x2 * k, my + y2 * k)
  t:SetVertexOffset(3, mx + x3 * k - 1, my + y3 * k - 1)
  t:SetVertexOffset(4, mx + x4 * k - 1, my + y4 * k)
  t:Show()
  return true
end
-- A piece of a line between two cuts across the lane: a = the near one, b = the far one, o = 1 the left line, 5 the right one.
local function strip(t, a, b, o)
  t:SetVertexOffset(1, b[o], b[o + 1] - 1)
  t:SetVertexOffset(2, a[o], a[o + 1])
  t:SetVertexOffset(3, b[o + 2] - 1, b[o + 3] - 1)
  t:SetVertexOffset(4, a[o + 2] - 1, a[o + 3])
  t:Show()
end
local function ink(t, name, a)
  if t.inkOf ~= name then t.inkOf = name t:SetVertexColor(BiSTheme.rgb(name)) end
  if t.alphaOf ~= a then t.alphaOf = a t:SetAlpha(a) end
end
local RC, RS = {}, {}
for i = 1, H.SIDES do RC[i], RS[i] = cos(2 * math.pi * i / H.SIDES), sin(2 * math.pi * i / H.SIDES) end
--- How strong a piece `mid` yards along the way is: faint far off and at your feet, and the light that runs along.
local function shine(mid, glow, strong)
  local light = max(0, 1 - math.abs((mid - glow + H.WAVE / 2) % H.WAVE - H.WAVE / 2) / 5)
  local far = 1 - min(1, mid / H.FAR)
  return strong * min(1, (mid + H.STEP / 2 - H.FROM) / 4 + 0.2) * (H.SOFT * (0.25 + 0.75 * far) + H.GLOW * light * far)
end
--- The rim round the spot: all of it or none (a piece of it behind the camera). Answers whether it stands. `share` of it is up at the plant (NavMarks);
--- `gone` = none of it is drawn here, only where it would lie.
function H.Hoop(ring, fw, rt, cp, sp, zoom, inkName, a, share, gone)
  local mx, my, k, cut = H.w / 2, H.h / 2, H.h, ring.cut
  local R, rim = H.RING, H.RIM
  if share and not gone then R, rim, a = R * (1 - 0.6 * share), rim * (1 - 0.6 * share), a * (1 - share) end
  ring.up = false
  for i = 1, H.SIDES do                                      -- (clockwise from its far side: the outer edge is the left one)
    local c, s, p = RC[i], RS[i], cut[i]
    local x1, y1 = H.Show(fw + c * R, rt + s * R, cp, sp, zoom)
    local x2, y2 = H.Show(fw + c * (R - rim), rt + s * (R - rim), cp, sp, zoom)
    if not (x1 and x2) then ring:Hide() return false end
    p[1], p[2], p[3], p[4] = mx + x1 * k, my + y1 * k, mx + x2 * k, my + y2 * k
  end
  local x, y = H.Show(fw, rt, cp, sp, zoom)
  ring.up, ring.a, ring.x, ring.y = true, a, mx + (x or 0) * k, my + (y or 0) * k
  if gone then ring:Hide() return true end
  for i = 1, H.SIDES do
    ink(ring[i], inkName, a)
    strip(ring[i], cut[i], cut[i % H.SIDES + 1], 1)
  end
  return true
end
--- How far along the way (yards, H.FAR at most) it may be drawn before it winds over itself; nil = all of it.
function H.Winds(way)
  local gone, sum, last = 0, 0, nil
  for i = 2, #way do
    local dn, dw = way[i][1] - way[i - 1][1], way[i][2] - way[i - 1][2]
    local len = sqrt(dn * dn + dw * dw)
    if len > 0.3 then
      local dir = atan2(dw, dn)
      if last then sum = sum + (dir - last + math.pi) % (2 * math.pi) - math.pi end
      last = dir
      if sum > H.WIND or sum < -H.WIND then return gone end
    end
    gone = gone + len
    if gone > H.FAR then return nil end
  end
end
--- The two lines: cut across every H.STEP yards, the cuts counted back from the spot (they stand still on the ground).
function H.Lanes(self, way, n, w, yaw, cp, sp, zoom, inkName, strong, winds)
  local whole = 0
  for i = 2, #way do whole = whole + sqrt((way[i][1] - way[i - 1][1]) ^ 2 + (way[i][2] - way[i - 1][2]) ^ 2) end
  local stop = min(whole - H.RING, H.FAR, winds or H.FAR)
  local cy, sy = cos(yaw), sin(yaw)
  local mx, my, k = H.w / 2, H.h / 2, H.h
  local used, last, i, gone = 0, nil, 2, 0
  local at, first = H.FROM, (whole - H.RING - H.FROM) % H.STEP
  if first < 0.2 then first = first + H.STEP end
  local c = 0
  while at <= stop + 0.001 do
    -- the point, and which way the lane runs there (over a yard and a half to each side: round a corner, not broken at it)
    local len
    while true do
      len = way[i] and sqrt((way[i][1] - way[i - 1][1]) ^ 2 + (way[i][2] - way[i - 1][2]) ^ 2) or 0
      if at <= gone + len or not way[i + 1] then break end
      gone, i = gone + len, i + 1
    end
    if not way[i] then break end
    local a, b = way[i - 1], way[i]
    local q = len > 0 and min(1, (at - gone) / len) or 0
    local dn, dw = b[1] - a[1], b[2] - a[2]
    if len > 0 then dn, dw = dn / len, dw / len end
    local near = way[i + 1] and gone + len - at < 1.5 and way[i + 1] or at - gone < 1.5 and way[i - 2] or nil
    if near then
      local n1, n2 = near == way[i - 2] and a or near, near == way[i - 2] and near or b
      local en, ew = n1[1] - n2[1], n1[2] - n2[2]
      local l2 = sqrt(en * en + ew * ew)
      if l2 > 0 then
        local by = 0.5 - 0.5 * (near == way[i - 2] and at - gone or gone + len - at) / 1.5
        dn, dw = dn * (1 - by) + en / l2 * by, dw * (1 - by) + ew / l2 * by
        local l3 = sqrt(dn * dn + dw * dw)
        if l3 > 0.01 then dn, dw = dn / l3, dw / l3 end
      end
    end
    local pn, pw = a[1] + (b[1] - a[1]) * q - n, a[2] + (b[2] - a[2]) * q - w
    c = c + 1
    local p = self.pt[c] or {}
    self.pt[c] = p
    local seen = true
    for j = 1, 4 do                                          -- (left line: out, in; right line: in, out. +w is left of north)
      local off = j == 1 and H.LANE + H.THICK / 2 or j == 2 and H.LANE - H.THICK / 2 or j == 3 and -H.LANE + H.THICK / 2 or -H.LANE - H.THICK / 2
      local en, ew = pn - dw * off, pw + dn * off
      local x, y = H.Show(en * cy + ew * sy, en * sy - ew * cy, cp, sp, zoom)
      if not x then seen = false break end
      p[j * 2 - 1], p[j * 2] = mx + x * k, my + y * k
    end
    if seen and last and used + 2 <= #self.lane then
      local mid = at - H.STEP / 2
      local alpha = shine(mid, self.glow, strong)
      for o = 1, 5, 4 do
        used = used + 1
        self.lane[used].mid = mid
        ink(self.lane[used], inkName, alpha)
        strip(self.lane[used], last, p, o)
      end
    end
    last = seen and p or nil
    if at >= stop then break end
    at = min(stop, c == 1 and at + first or at + H.STEP)
  end
  return used
end
local function off(a, b, by) return a - b > by or b - a > by end
--- Is everything where it was when it was drawn? Measured against that drawing, never against the last frame: slow is not still.
function H.Same(self, n, w, yaw, zoom, strong, words, way)
  local d, y, r = self.drawn, H.STILL[1], H.STILL[2]
  if d and d.way == way and d.words == words and d.strong == strong and d.wide == H.w and d.high == H.h and not (off(d.n, n, y) or off(d.w, w, y)
     or off(d.zoom, zoom, y) or off(d.yaw, yaw, r) or off(d.tilt, H.tilt, r)) then return true end
  d = d or self.kept or {}
  self.drawn, self.kept = d, d
  d.n, d.w, d.yaw, d.tilt, d.zoom, d.strong, d.words, d.way, d.wide, d.high = n, w, yaw, H.tilt, zoom, strong, words, way or false, H.w, H.h
  return false
end
H.INK = { seen = "good", got = "good", empty = "dim" }
function H.Words(t)
  if t.state == "seen" then return "Here it is" elseif t.state == "got" then return "Got it" elseif t.state == "empty" then return "Not here" end
  return N.Title()
end

--- Is the camera being turned round me with the left button? (The client says so only of the right one, IsMouselooking.)
local function dragging(el)
  if not ask(rawget(_G, "IsMouseButtonDown"), "LeftButton") then H.drag = nil return false end
  if H.drag == nil then                                      -- (pressed on a window of the screen: not the camera)
    local foci, world = ask(rawget(_G, "GetMouseFoci")), rawget(_G, "WorldFrame")
    local on = type(foci) == "table" and foci[1] or nil
    H.drag = (on == nil or on == world) and 0 or false
  elseif H.drag then H.drag = H.drag + (el or 0) end
  return H.drag and H.drag > H.DRAG or false
end
function H.Frame(self, el)
  local t = N.trip
  local n, w, inst = Q.Me()
  local face = ask(rawget(_G, "GetPlayerFacing"))
  local p = t and t.at
  if not (p and n and type(face) == "number" and inst == p.inst) or t.state == "ride" then H.Blank() return end
  H.w, H.h = UIParent:GetWidth(), UIParent:GetHeight()
  local zoom = ask(rawget(_G, "GetCameraZoom")) or 15
  local dn, dw = p.n - n, p.w - w
  local flat = sqrt(dn * dn + dw * dw)
  H.zoom, H.flat = zoom, flat                                 -- (NavMarks hangs its mark by them)
  local T0 = now()
  -- 1. the camera
  local to = atan2(dw, dn)                                    -- (which way the spot is)
  local sx, sy = H.PinAt()
  local tilt, off
  if sx and flat > 1 then tilt, off = H.Solve(sx, sy, flat, zoom, H.w / H.h) end
  local drag = dragging(el)
  if tilt then
    H.tilt, H.off, H.sure, H.doubt, H.loose = tilt, to - off - face, T0, 0, nil
  elseif ask(rawget(_G, "IsMouselooking")) then H.off, H.doubt, H.loose = 0, (H.doubt or 0) + (el or 0), nil
  elseif drag then H.loose = true end                        -- (turned away from my back, and no pin to say how far)
  if (tilt ~= nil) ~= H.had then H.had = tilt ~= nil H.Note(flat) end
  if not H.tilt or H.loose then H.Blank() return end         -- (never seen the pin yet, or lost which way it looks: no line beats a wrong one)
  local yaw = face + (H.off or 0)
  local cp, sp = cos(H.tilt), sin(H.tilt)
  local strong = (flat < 8 or (H.doubt or 0) < H.LOST and T0 - H.sure < H.BLIND) and 1 or H.FAINT
  -- 2. the ring
  local cy, sy2 = cos(yaw), sin(yaw)
  local fw, rt = dn * cy + dw * sy2, dn * sy2 - dw * cy
  local inkName = H.INK[t.state] or "accent"
  local mk = NS.NavMarks
  local share, how = mk and mk.share or 0, mk and mk.how
  local lane = strong * (1 - share)
  local way = (t.state == "go" or t.state == "seen") and share < 1 and N.Way() or false
  local words, arrows = H.Words(t), way and N.DB().arrows
  self.glow = ((self.glow or 0) + (el or 0) * H.RUN) % H.WAVE
  if arrows then self.drawn = nil                            -- (chevrons run: they are laid anew every frame)
  elseif H.Same(self, n, w, yaw, zoom, lane, words .. t.state .. (share > 0 and how or ""), way) then
    self.lit = (self.lit or 0) + (el or 0)
    if self.lit >= 1 / H.LIGHT then
      self.lit = 0
      for i = 1, self.lanes or 0 do ink(self.lane[i], inkName, shine(self.lane[i].mid, self.glow, lane)) end
    end
    return
  end
  self.lit = 0
  local winds = way and H.Winds(way)
  local ringOn = flat <= H.SEE and not (winds and flat < H.FAR) and H.Hoop(self.ring, fw, rt, cp, sp, zoom, inkName, strong, share > 0 and share, share > 0 and (how == "ring" or share >= 1))
  if not ringOn then self.ring:Hide() self.ring.up = false end
  local lx, ly = H.Show(fw + H.RING, rt, cp, sp, zoom)
  if ringOn and lx and share == 0 then
    if self.said ~= words then self.said = words self.word:SetText(words) end
    if self.word.inkOf ~= inkName then self.word.inkOf = inkName self.word:SetTextColor(BiSTheme.rgb(inkName == "accent" and "ink" or inkName)) end
    self.word:ClearAllPoints()
    self.word:SetPoint("BOTTOM", self, "BOTTOMLEFT", H.w / 2 + lx * H.h, H.h / 2 + ly * H.h + 6)
    self.word:Show()
  else self.word:Hide() end
  -- 3. the chevrons: counted back from the spot, so they stand on the ground and only run towards it
  self.run = ((self.run or 0) + (el or 0) * H.FLOW) % H.GAP
  local used = 0
  local lines = way and not arrows and H.Lanes(self, way, n, w, yaw, cp, sp, zoom, inkName, lane, winds) or 0
  self.lanes = lines
  for i = lines + 1, #self.lane do self.lane[i]:Hide() end
  if way and arrows then
    local whole = 0
    for i = 2, #way do whole = whole + sqrt((way[i][1] - way[i - 1][1]) ^ 2 + (way[i][2] - way[i - 1][2]) ^ 2) end
    local stop = whole - H.RING - H.LONG / 2                 -- (the last one touches the ring)
    local at = (stop + self.run - H.FROM) % H.GAP + H.FROM   -- yards along the way of the first one
    local gone = 0
    for i = 2, #way do
      local a1, a2, b1, b2 = way[i - 1][1], way[i - 1][2], way[i][1], way[i][2]
      local len = sqrt((b1 - a1) ^ 2 + (b2 - a2) ^ 2)
      local turn = len > 0 and atan2(b2 - a2, b1 - a1) - yaw or 0
      while at <= gone + len and at <= stop and at <= (winds or H.FAR) and used < H.MOST do
        local k = len > 0 and (at - gone) / len or 0
        local pn, pw = a1 + (b1 - a1) * k - n, a2 + (b2 - a2) * k - w
        used = used + 1
        local c = self.chev[used]
        ink(c, inkName, lane * min(1, (at - H.FROM) / 3 + 0.15) * max(0.25, 1 - at / H.FAR * 0.75))
        lay(c, pn * cy + pw * sy2, pn * sy2 - pw * cy, turn, H.WIDE, H.LONG, cp, sp, zoom)
        at = at + H.GAP
      end
      gone = gone + len
      if at > H.FAR or used >= H.MOST then break end
    end
  end
  for i = used + 1, H.MOST do self.chev[i]:Hide() end
end
--- The pin came or went: what the client says of it. (23 Dec, Cleft of Shadow: no pin at 88 and at 24 yards, one at 43. Why?)
function H.Note(flat)
  local C, db = rawget(_G, "C_Navigation") or {}, N.DB()
  db.log = db.log or {}
  db.log[#db.log + 1] = ("%s %s flat %.0f valid %s clamp %s state %s dist %s"):format(tostring(ask(rawget(_G, "GetServerTime"))), H.had and "PIN" or "none", flat,
    tostring(ask(C.HasValidScreenPosition)), tostring(ask(C.WasClampedToScreen)), tostring(ask(C.GetTargetState)), tostring(ask(C.GetDistance)))
  while #db.log > H.LOG do table.remove(db.log, 1) end
end
function H.Blank()
  local f = H.frame
  if not f then return end
  f.drawn, f.lanes = nil, 0
  f.ring:Hide()
  f.ring.up = false
  f.word:Hide()
  for i = 1, H.MOST do f.chev[i]:Hide() end
  for i = 1, #f.lane do f.lane[i]:Hide() end
end

--- A new stop.
function H.Goal(p)
  if H.on and p then H.PinOn(p) end
end
--- On or off (a trip's: Nav.lua calls it).
function H.On(on)
  on = on and N.trip and N.trip.at and true or false
  if on == (H.on or false) then return end
  H.on = on
  if on then
    if not H.frame then build() end
    H.tilt, H.off, H.sure, H.doubt, H.had, H.loose, H.drag = nil, 0, 0, 0, nil, nil, nil
    H.PinOn(N.trip.at)
    H.frame:Show()
  else
    if H.frame then H.frame:Hide() end
    H.PinOff()
  end
end
