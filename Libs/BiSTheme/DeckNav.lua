--[[
  BiSTheme / DeckNav.lua  --  THE BIG ARROW (23 Dec 2026).

  Arn, 23 Dec: "I'll follow the arrow to the nearest one"; of the sketches (https://claude.ai/artifact/SsYWpD1z53Ebe1Q7Mc57pt) he
  picked phone 2: one huge arrow, one number. Under them the thing itself, turning (the same day: "the little map under is kinda meh
  maybe get rid of it we put a 3d model thats rotating so we know what we are looking for"). A page's hero:
    hero = fn -> { art = "nav", share = 0.55 (of the page's height), file = the arrow's picture (points up), big = "112 yd",
      small = "Blood of Heroes", ink, dim = true (nothing to point at: the arrow is faint),
      turn = fn -> radians | nil (0 = straight ahead, + = to the left: asked D.NAV_FPS times a second while shown),
      look = { file = model file } | { npc = creature id } and / or icon = its picture: what you look for. The picture stands there until the
        model has drawn, and stays when there is none; nothing known = no room taken from the arrow }
  Data in, never a frame, as everywhere in the deck. LEAN: its own frame turns the arrow, and only while it is shown.
]]
BiSTheme = BiSTheme or {}
local T = BiSTheme
local D = T.Deck
if not D or not T.DECK_READY then return end
local MINOR = 6                                           -- 6 (24 Dec): a creature the client has never met is asked for again; 5 (23 Dec): a person whole, head to feet; 4 (23 Dec): the thing itself in place of the map; 3: in the colours of the look
if (T.DECKNAV_MINOR or 0) >= MINOR then return end
T.DECKNAV_MINOR = MINOR

D.NAV_FPS = 20
D.NAV_LOOK = 0.38                                          -- the thing's share of the card, when there is room for it
D.NAV_SPIN = 0.7                                           -- radians a second
D.NAV_PITCH, D.NAV_DIST = 0.4, 12                          -- the camera: how far down it looks (a pool is flat), yards away

local function rgb(name) return D.Kit.rgb(name) end        -- (the phone's own look, never the family's palette)

local function build(w)
  local n = CreateFrame("Frame", nil, w)
  w.nav = n
  n:SetAllPoints(w)
  n.arrow = n:CreateTexture(nil, "ARTWORK")
  n.a = n:CreateFontString(nil, "OVERLAY")
  n.c = n:CreateFontString(nil, "OVERLAY")
  n.stage = CreateFrame("Frame", nil, n)
  n.icon = n:CreateTexture(nil, "ARTWORK")
  n:SetScript("OnUpdate", function(self, el)
    self.acc = (self.acc or 0) + (el or 0)
    if self.acc < 1 / D.NAV_FPS then return end
    self.yaw = ((self.yaw or 0) + self.acc * D.NAV_SPIN) % (2 * math.pi)
    self.acc = 0
    D.NavTurn(self)
    D.NavSpin(self)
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

-- THE THING ITSELF: one actor in one small scene (a creature: the client's own model frame, it knows them by number). Stands on its own
-- middle whatever its shape, as big as the room allows; unseen until it has drawn (no box yet = asked again on the next step).
local function scene(n)
  local Sc = T.Scene
  if n.sc == nil then
    n.sc = Sc and Sc.SCENE_FIGHT and Sc.New(n.stage, { pitch = D.NAV_PITCH, dist = D.NAV_DIST, max = 1, fight = true }) or false
    if n.sc then Sc.Camera(n.sc) n.it = Sc.Take(n.sc, "it") end
  end
  return n.sc or nil, Sc
end
-- A PERSON WHOLE (Arn's shot, 23 Dec: the reagent vendor without his head): the client fits a model to its frame's DIAGONAL, so a wide low frame cuts
-- it off above and below. A square one, and a step back - asked once it has drawn (loading puts the camera back) and for every new size.
D.NAV_BACK = 1.25
D.NAV_ASK = 15                                             -- times a creature is asked for, a second apart (the client must fetch one it never met: Arn's shot, 24 Dec, an empty room)
local function person(n)
  if n.who == nil then
    local ok, m = pcall(CreateFrame, "PlayerModel", nil, n.stage)
    n.who = ok and m or false
    if n.who then m:SetPoint("CENTER", n.stage, "CENTER", 0, 0) if m.EnableMouse then m:EnableMouse(false) end end
  end
  return n.who or nil
end
--- How big and where, so that the box, turned any way, stands in the middle of the scene: scale, its middle x, y, z.
function D.NavFit(sc, x1, y1, z1, x2, y2, z2)
  local flat, high = math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2), z2 - z1
  local p = D.NAV_PITCH
  local viewH = 2 * D.NAV_DIST * math.tan((sc.lens or 0.8) / 2)
  local viewW = viewH * (sc.w or 1) / math.max(1, sc.h or 1)
  local k = 0.86 * math.min(viewH / math.max(0.05, high * math.cos(p) + flat * math.sin(p)), viewW / math.max(0.05, flat))
  return k, (x1 + x2) / 2, (y1 + y2) / 2, (z1 + z2) / 2
end
function D.NavSpin(n)
  local l, drawn = n.sh and n.h.look or nil, false
  if l and l.file then
    local sc, Sc = scene(n)
    if sc then
      local a = n.it
      if a then
        if a.navFile ~= l.file then a.navFile, a.fit, a.navBox = l.file, nil, nil Sc.Dress(a, { file = l.file }) Sc.call(a, "SetAlpha", 0) a.navOn = false end
        if not a.fit then
          local x1, y1, z1, x2, y2, z2 = Sc.Box(a)
          if x1 then a.navBox = { x1, y1, z1, x2, y2, z2 } a.fit = { D.NavFit(sc, x1, y1, z1, x2, y2, z2) } end
        end
        if a.fit then
          local k, cx, cy, cz = a.fit[1], a.fit[2], a.fit[3], a.fit[4]
          local c, s = math.cos(n.yaw or 0), math.sin(n.yaw or 0)
          Sc.Place(sc, a, -(cx * c - cy * s), -(cx * s + cy * c), -cz, n.yaw or 0, k)       -- (the client scales the place too)
          drawn = true
        end
        if drawn and not a.navOn then a.navOn = true Sc.call(a, "SetAlpha", 1) end      -- (unseen since it was dressed)
      end
      sc.off = false Sc.Guard(sc)
    end
  elseif n.sc then n.sc.off = true T.Scene.Guard(n.sc) end
  local m = l and l.npc and person(n)
  if m then
    if m.npc ~= l.npc then
      m.npc, m.far, m.wait, m.asks = l.npc, nil, 0, 1
      pcall(m.ClearModel, m) pcall(m.SetCreature, m, l.npc) pcall(m.SetPortraitZoom, m, 0)
    end
    pcall(m.SetFacing, m, n.yaw or 0)
    m:Show()
    local ok, f = pcall(m.GetModelFileID, m)               -- (nil until the client knows that creature)
    drawn = ok and type(f) == "number" and f > 0 or false
    if not drawn and m.asks < D.NAV_ASK then
      m.wait = m.wait + 1
      if m.wait >= D.NAV_FPS then m.wait, m.asks = 0, m.asks + 1 pcall(m.SetCreature, m, l.npc) end
    end
    if m.side ~= n.sizeH then m.side, m.far = n.sizeH, nil m:SetSize(n.sizeH, n.sizeH) end
    if drawn and not m.far then m.far = true pcall(m.SetPortraitZoom, m, 0) if m.SetCamDistanceScale then pcall(m.SetCamDistanceScale, m, D.NAV_BACK) end end
  elseif n.who then n.who:Hide() end
  local pic = l and not drawn and l.icon or nil
  if n.pic ~= pic then n.pic = pic if pic then n.icon:SetTexture(pic) n.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93) end n.icon:SetShown(pic ~= nil) end
end

D.NAV_SWING = 0.56
function D.HERO.nav(w, o, h)
  local n = w.nav or build(w)
  n.h = h
  local l = h.look
  local room = l and (l.file or l.npc or l.icon) and o.h >= 130
  n.sh = room and math.floor(o.h * D.NAV_LOOK) or nil
  local top = room and o.h - n.sh - 6 or o.h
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
  if room then
    local sw = o.w - 8
    n.stage:ClearAllPoints()
    n.stage:SetPoint("BOTTOM", n, "BOTTOM", 0, 4)
    n.icon:ClearAllPoints()
    n.icon:SetPoint("CENTER", n.stage, "CENTER", 0, 0)
    if n.sizeW ~= sw or n.sizeH ~= n.sh then
      n.sizeW, n.sizeH = sw, n.sh
      n.stage:SetSize(sw, n.sh)
      local side = math.min(44, n.sh - 12)
      n.icon:SetSize(side, side)
      local sc, a = n.sc, n.it
      if sc then T.Scene.Camera(sc) if a then a.fit = a.navBox and { D.NavFit(sc, unpack(a.navBox)) } or nil end end
    end
    n.stage:Show()
  else n.stage:Hide() end
  w.aloud = tostring(h.big or "") .. ", " .. tostring(h.small or "")
  n:Show()
  D.NavTurn(n)
  D.NavSpin(n)
end
