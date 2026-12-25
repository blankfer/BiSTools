--[[
  BiSTheme / DeckNav.lua  --  THE BIG ARROW (23 Dec 2026).

  Arn, 23 Dec: "I'll follow the arrow to the nearest one"; of the sketches (https://claude.ai/artifact/SsYWpD1z53Ebe1Q7Mc57pt) he
  picked phone 2: one huge arrow, one number. Under them the thing itself, turning (the same day: "the little map under is kinda meh
  maybe get rid of it we put a 3d model thats rotating so we know what we are looking for"). A page's hero:
    hero = fn -> { art = "nav", share = 0.55 (of the page's height), file = the arrow's picture (points up), big = "112 yd",
      small = "Blood of Heroes", ink, dim = true (nothing to point at: the arrow is faint),
      reels = true (the wheel's secret: see THE REELS below),
      turn = fn -> radians | nil (0 = straight ahead, + = to the left: asked D.NAV_FPS times a second while shown),
      look = { file = model file } | { npc = creature id } and / or icon = its picture: what you look for. The picture stands there until the
        model has drawn, and stays when there is none; nothing known = no room taken from the arrow }
  Data in, never a frame, as everywhere in the deck. LEAN: its own frame turns the arrow, and only while it is shown.
]]
BiSTheme = BiSTheme or {}
local T = BiSTheme
local D = T.Deck
if not D or not T.DECK_READY then return end
local MINOR = 7                                           -- 7 (24 Dec): the reels; 6 (24 Dec): a creature the client has never met is asked for again; 5 (23 Dec): a person whole, head to feet; 4 (23 Dec): the thing itself in place of the map; 3: in the colours of the look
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

-- THE REELS (24 Dec 2026, Arn, turning the wheel over the yards in the air: "spin sooo much and it turns to a casino roulet where match 3 or
-- how many numbers", "use some of the images we made ... the potions herbs ranks"). A secret: nothing says it is there. The wheel turned
-- D.REEL.notches times without a rest over a hero with `reels = true` = as many reels as its number has digits (3 to 5), our paintings on them;
-- three alike or more win. For fun only: no gold, nothing bought, nothing told to anybody. D.REELS = the pictures the addon hands in:
-- { { file, left, right, top, bottom }, ... } or a fn; none = no game. The number is back after it.
-- LEAN: one OnUpdate, only while it runs and is in sight; two textures a reel.
D.REEL = { notches = 20, rest = 0.7, least = 3, most = 5, first = 1.2, each = 0.45, turns = 14, more = 5, show = 3.5, size = 46, gap = 5,
  tick = 856, win = 3175, jack = 888 }
local function clock() return GetTime and GetTime() or 0 end
local function ring(id) if not D.Store().mute and PlaySound then pcall(PlaySound, id, "SFX") end end
local function pictures()
  local p = D.REELS
  if type(p) == "function" then local ok, v = pcall(p) p = ok and v or nil end
  return type(p) == "table" and #p >= 3 and p or nil
end
--- A notch of the wheel over this surface: does a turning arrow stand on it, and was it one too many?
function D.ReelNotch(f)
  local n
  for _, w in ipairs(f and f.pieces or {}) do if w:IsShown() and w.nav and w.nav:IsShown() then n = w.nav end end
  if not (n and n.h and n.h.reels) or D.fight then return false end
  local T0, R = clock(), D.REEL
  if n.reel and n.reel.on and not n.reel.over then return false end      -- (they turn already)
  n.notch = n.notchAt and T0 - n.notchAt <= R.rest and (n.notch or 0) + 1 or 1
  n.notchAt = T0
  if n.notch < R.notches then return false end
  n.notch = 0
  return D.ReelSpin(n)
end
--- `want` = what they shall stop at (a test); else chance, every picture as likely as the next.
function D.ReelSpin(n, want)
  local pics, R = pictures(), D.REEL
  if not pics then return false end
  local s = n.reel
  if not s then
    s = CreateFrame("Frame", nil, n)
    n.reel = s
    s:Hide()
    s.words = s:CreateFontString(nil, "OVERLAY")
    s:SetScript("OnUpdate", function() D.ReelTick(n) end)
  end
  local many = math.max(R.least, math.min(R.most, #tostring(n.h.big or ""):gsub("%D", "")))
  s.on, s.over, s.at, s.n, s.pics = true, nil, clock(), many, pics
  for i = 1, many do
    local r = s[i]
    if not r then
      r = CreateFrame("Frame", nil, s)
      s[i] = r
      r:SetClipsChildren(true)
      r.sheet = CreateFrame("Frame", nil, r)
      r.a, r.b = r.sheet:CreateTexture(nil, "ARTWORK"), r.sheet:CreateTexture(nil, "ARTWORK")
    end
    r.stop = want and want[i] or math.random(#pics)
    r.turns, r.secs, r.cur, r.still = R.turns + R.more * i, R.first + R.each * i, nil, nil
    r:SetAlpha(1)
    r:Show()
  end
  for i = many + 1, #s do s[i]:Hide() end
  D.ReelLay(n)
  D.ReelTick(n)
  return true
end
--- Their places, and the arrow and the number out of sight while they stand there (asked at every paint).
function D.ReelLay(n)
  local s = n.reel
  local on = s and s.on or false
  n.arrow:SetShown(not on) n.a:SetShown(not on) n.c:SetShown(not on)
  if not on then if s then s:Hide() end return end
  local R, wide, top = D.REEL, n.wide or 200, n.top or 100
  local size = math.floor(math.min(R.size, (wide - 12 - (s.n - 1) * R.gap) / s.n, top - 26))
  s:ClearAllPoints()
  s:SetPoint("TOP", n, "TOP", 0, 0)
  s:SetSize(wide, top)
  s.size = size
  local x, y = (wide - s.n * size - (s.n - 1) * R.gap) / 2, math.max(0, (top - size - 22) / 2)
  local lv = n.GetFrameLevel and n:GetFrameLevel() or 1
  for i = 1, s.n do
    local r = s[i]
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", s, "TOPLEFT", x + (i - 1) * (size + R.gap), -y)
    r:SetSize(size, size)
    r:SetFrameLevel(lv + 2)                                  -- (a frame that cuts is drawn whole at its own level: over the card)
    r.sheet:ClearAllPoints()
    r.sheet:SetPoint("TOPLEFT", r, "TOPLEFT", 0, 0)
    r.sheet:SetSize(size, size)
    r.a:SetSize(size, size) r.b:SetSize(size, size)
    r.b:ClearAllPoints() r.b:SetPoint("BOTTOM", r.a, "TOP", 0, 0)
  end
  s.words:ClearAllPoints()
  s.words:SetPoint("TOP", s, "TOP", 0, -(y + size + 6))
  s:Show()
end
local function dress(t, p)
  t:SetTexture(p[1])
  t:SetTexCoord(p[2] or 0, p[3] or 1, p[4] or 0, p[5] or 1)
end
--- The most of one kind, and which.
function D.ReelCount(s)
  local many, best, kind = {}, 0, nil
  for i = 1, s.n do
    local k = s[i].stop
    many[k] = (many[k] or 0) + 1
    if many[k] > best then best, kind = many[k], k end
  end
  return best, kind
end
local ALIKE = { [2] = "A pair. Again?", [3] = "THREE ALIKE", [4] = "FOUR ALIKE" }
function D.ReelTick(n)
  local s, R = n.reel, D.REEL
  if not (s and s.on) then return end
  local t = clock() - s.at
  if D.fight or t < 0 or t > s[s.n].secs + R.show then s.on = nil D.ReelLay(n) return end
  if s.over then return end
  local all = #s.pics
  for i = 1, s.n do
    local r = s[i]
    if not r.still then
      local q = math.min(1, t / r.secs)
      local p = r.turns * (1 - (1 - q) ^ 3)                  -- (fast, then slower and slower, onto its picture)
      local cur = math.floor(p)
      if q >= 1 then r.still, cur, p = true, r.turns, r.turns ring(R.tick) end
      if cur ~= r.cur then
        r.cur = cur
        dress(r.a, s.pics[(r.stop - 1 - r.turns + cur) % all + 1])
        dress(r.b, s.pics[(r.stop - r.turns + cur) % all + 1])
      end
      r.a:ClearAllPoints()
      r.a:SetPoint("TOP", r.sheet, "TOP", 0, -(p - cur) * s.size)
    end
  end
  if not s[s.n].still then D.Kit.say(s.words, "", 14, "gold", "CENTER") return end
  s.over = true
  local best, kind = D.ReelCount(s)
  local st = D.Store()
  st.reels = type(st.reels) == "table" and st.reels or { n = 0, best = 0 }
  st.reels.n, st.reels.best = (st.reels.n or 0) + 1, math.max(st.reels.best or 0, best)
  local won = best >= 3
  if won then for i = 1, s.n do s[i]:SetAlpha(s[i].stop == kind and 1 or 0.3) end ring(best == s.n and R.jack or R.win) end
  D.Kit.say(s.words, best == s.n and "JACKPOT" or ALIKE[best] or "Nothing. Again?", won and 16 or 13, won and "gold" or "ink2", "CENTER")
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
  n.wide, n.top = o.w, top
  if n.reel then D.ReelLay(n) end
  w.aloud = tostring(h.big or "") .. ", " .. tostring(h.small or "")
  n:Show()
  D.NavTurn(n)
  D.NavSpin(n)
end
