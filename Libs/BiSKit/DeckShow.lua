--[[
  BiSTheme / DeckShow.lua  --  A WALLPAPER THAT SHOWS SOMETHING LIVE (25 Dec 2026).

  Arn picked three on "Stray windows": the ship with a station board that counts down, the last boss you killed standing there in 3D, your worst
  rival on a wanted poster. One piece draws all three, and whatever another addon thinks of:

    D.Wall{ ..., show = fn(fresh) -> what, or nil = the painting alone, sign = "Interface\\..." }      (sign = its little mark in the list of all of them)
      board = { { "Grom'gol", "1:12", "gold" }, { "Orgrimmar's zeppelin tower", head = true }, ... }   a dark board at the foot, `most` lines: words
                left, words right, the right ones' ink (good, gold, dim); head = a small heading
      stand = { display = 11121, tall = 1 }      somebody whole, breathing, his feet and his shadow on the ground of the painting. Never in the air.
      poster = { word = "WANTED", display =, icon =, name =, line =, stamp = "GOT THEM" }              on the game's own torn paper; icon = when nobody
                knows how he looks
      name, line = two lines at the foot (not with a board)
    Asked when the phone is locked (`fresh`), at a paint and once a second while it is in sight: keep it cheap. An error in it = the painting alone.

  LEAN: every word and picture is set only when it is another one; between two seconds one or two SetPoints a look. One scene, one head, made once.
  Nothing of it stays while the phone opens, while the list of wallpapers is up, or in a fight (a model does not fade with the phone).
]]
BiSTheme = BiSTheme or {}
local T = BiSTheme
local D = T.Deck
if not D or not T.DECK_READY or not D.LOCK then return end
local MINOR = 4                        -- 4 (26 Dec): his feet in the middle; 2 (25 Dec): the head on the poster goes with the phone
if (T.DECKSHOW_MINOR or 0) >= MINOR then return end
T.DECKSHOW_MINOR = MINOR

-- px on the phone, from its foot where nothing else is said
D.SHOW = { every = 1,
  board = { side = 12, up = 62, row = 21, pad = 8, most = 7, font = 14, head = 12, gap = 8, round = 12 },
  -- floor = where the ground is; high / wide = the most of the phone he may take; yaw = how far he looks past you
  stand = { floor = 112, high = 0.5, wide = 0.96, pitch = 0.1, dist = 12, yaw = 0.35, d = 6, shade = 0.24 },
  -- cut = the part of the paper's file that is paper
  poster = { wide = 0.74, top = 0.33, up = 62, cut = { 0, 0.586, 0, 0.655 }, word = 34, name = 21, line = 14, photo = 0.5, d = 4 },      -- art (cut: a part of a file, no colour)
  name = { up = 80, font = 19 }, line = { up = 62, font = 14 } }
local S = D.SHOW
local PAPER, SERIF = "Interface\\QuestFrame\\QuestBG", "Fonts\\MORPHEUS.TTF"
local INK = { good = { 0.66, 0.94, 0.42 }, gold = { 1, 0.82, 0.34 }, dim = { 0.62, 0.66, 0.72 }, ink = { 0.93, 0.95, 0.98 } }      -- art

local function ask(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a, b = pcall(fn, ...)
  if ok and not (issecretvalue and (issecretvalue(a) or issecretvalue(b))) then return a, b end
end
local function now() return ask(GetTime) or 0 end
local function word(v) return type(v) == "string" and v or type(v) == "number" and tostring(v) or "" end
local function level(f, n) if f.lvl ~= n then f.lvl = n f:SetFrameLevel(n) end end
-- (the poster's own letters stay its own)
local function write(s, font, size) if font == D.FONT then T.Letters.Set(s, size) else s:SetFont(font, size, "") end end
local function letters(p, font, size)
  local s = p:CreateFontString(nil, "OVERLAY")
  write(s, font, size)
  s:SetWordWrap(false)
  return s
end
local function tell(s, w, c)
  if s.said ~= w then s.said = w s:SetText(w) end
  if c and s.ink ~= c then s.ink = c s:SetTextColor(c[1], c[2], c[3], 1) end
end
--- As big as it fits, not bigger than `size`.
local function fit(s, font, size, w, room)
  if s.said == w and s.room == room and s.face == T.Letters.n then return end
  s.room, s.face = room, T.Letters.n
  repeat write(s, font, size) s:SetText(w) size = size - 2 until size < 11 or (ask(s.GetUnboundedStringWidth, s) or ask(s.GetStringWidth, s) or 0) <= room
  s.said = w
  s:SetWidth(room)
end
local function hide(f) if f and f:IsShown() then f:Hide() end end
local function show(f) if not f:IsShown() then f:Show() end end

-- THE BOARD ----------------------------------------------------------------------------------------------------------------------------
local function board(s, k, list)
  local B, b = S.board, s.board
  if type(list) ~= "table" or #list == 0 then return hide(b) end
  if not b then
    b = CreateFrame("Frame", nil, k)
    s.board, b.rows = b, {}
    b.ground = D.Rounded(b, "BACKGROUND", B.round)
    b.ground:SetColorTexture(0.043, 0.055, 0.07, 0.93)      -- art
  end
  local n, W = math.min(#list, B.most), D.W - 2 * B.side
  local key = n .. "x" .. W
  if b.key ~= key then
    b.key = key
    b:SetSize(W, n * B.row + 2 * B.pad)
    b:ClearAllPoints()
    b:SetPoint("BOTTOM", k, "BOTTOM", 0, B.up)
    b.ground:Fit()
  end
  for i = 1, n do
    local e, r = list[i], b.rows[i]
    if type(e) ~= "table" then e = {} end
    if not r then
      r = { left = letters(b, D.FONT, B.font), right = letters(b, D.FONT, B.font) }
      r.left:SetJustifyH("LEFT") r.right:SetJustifyH("RIGHT")
      r.right:SetPoint("TOPRIGHT", b, "TOPRIGHT", -B.pad - 2, -B.pad - (i - 1) * B.row - 2)
      r.left:SetPoint("TOPLEFT", b, "TOPLEFT", B.pad + 2, -B.pad - (i - 1) * B.row - 2)
      b.rows[i] = r
    end
    local head = e.head and true or false
    if r.head ~= head then r.head = head write(r.left, D.FONT, head and B.head or B.font) r.room = nil end
    tell(r.right, word(e[2]), INK[e[3]] or INK.ink)
    tell(r.left, word(e[1]), head and INK.gold or INK.ink)
    local room = W - 2 * B.pad - 4 - (r.right.said ~= "" and math.ceil(ask(r.right.GetStringWidth, r.right) or 0) + B.gap or 0)
    if r.room ~= room then r.room = room r.left:SetWidth(room) end
    r.left:Show() r.right:Show()
  end
  for i = n + 1, #b.rows do b.rows[i].left:Hide() b.rows[i].right:Hide() end
  level(b, k:GetFrameLevel() + 5)
  show(b)
end

-- SOMEBODY, ON HIS FEET ------------------------------------------------------------------------------------------------------------------
local function off(s)
  if s.sc and not s.sc.off then s.sc.off = true T.Scene.Guard(s.sc) end
  hide(s.stage)
end
local function stand(s, k, o)
  local A, Sc = S.stand, T.Scene
  local id = type(o) == "table" and tonumber(o.display) or nil
  s.up, s.want = nil, o
  if not id or not Sc then return off(s) end
  if s.sc == nil then
    s.stage = CreateFrame("Frame", nil, k)
    s.shade = s.stage:CreateTexture(nil, "BACKGROUND")
    s.shade:SetTexture(D.DISC)
    s.shade:SetVertexColor(0, 0, 0, 1)      -- art
    s.shade:SetPoint("CENTER", s.stage, "BOTTOM", 0, A.floor)
    s.sc = Sc.New(s.stage, { pitch = A.pitch, dist = A.dist, max = 1 }) or false
    if s.sc then s.him = Sc.Take(s.sc, "him") end
  end
  local sc, a = s.sc, s.him
  if not (sc and a) then return end
  local size = D.W .. "x" .. D.H
  if s.size ~= size then
    s.size = size
    s.stage:SetSize(D.W, D.H)
    s.stage:ClearAllPoints()
    s.stage:SetPoint("BOTTOM", k, "BOTTOM", 0, 0)
    Sc.Camera(sc)
    s.yard = D.H / (2 * A.dist * math.tan((sc.lens or 0.8) / 2))      -- (px a yard is high, where he stands)
    sc.cam.tz = (D.H / 2 - A.floor) / s.yard
    Sc.Aim(sc)
    -- (where the ground really came out: the whole stage is moved by what is missing)
    local _, y = Sc.Project(sc, 0, 0, 0)
    s.low = y and math.abs(A.floor - y) < D.H / 4 and A.floor - y or 0
    s.shade:SetPoint("CENTER", s.stage, "BOTTOM", 0, A.floor - s.low)
    s.fit = nil
  end
  if s.id ~= id then s.id, s.fit = id, nil a.scScale = nil Sc.Dress(a, { display = id }) Sc.call(a, "SetAlpha", 0) Sc.Anim(a, 0) s.shade:Hide() end
  if not s.fit then
    local x1, y1, _, x2, y2, z2 = Sc.Box(a)
    if x1 then
      -- HIS FEET STAND IN THE MIDDLE, he is never moved to the middle of his box (26 Dec 2026, Aku'mai off the left edge, "the big bosses almost always are never
      -- in the center"): 0, 0 is the ground between every creature's own feet, the box also holds the tail. And the client makes a creature with a size of its
      -- own (the big bosses: Aku'mai 2, Onyxia 1.8) that much larger once more, any step aside with it. As wide as he is to either side, his front a little nearer.
      -- ONE THING ONLY: who reaches farther to one side (Aku'mai's heads, 4.3 yards against 2.8: seen leaning left in PLAY #30) goes half of the difference the other way.
      local yaw = math.pi - A.yaw
      local lean = (y1 + y2) / 2 * math.cos(A.yaw)
      local half = (y2 - y1) / 2 * math.cos(A.yaw) + math.max(0, x2) * math.sin(A.yaw)
      local tall, wide = D.H * A.high * math.min(1, tonumber(o.tall) or 1) / s.yard, D.W * A.wide / 2 / s.yard
      local big = math.min(tall / math.max(0.1, z2), wide / math.max(0.1, half))
      local near = math.min(0.5, math.max(0, x2) * big / A.dist)
      big = big * (1 - near)
      Sc.Place(sc, a, 0, -lean * big, 0, yaw, big)
      local flat = 2 * half
      s.fit = big
      local w = math.min(D.W * A.wide, flat * big * s.yard)
      s.shade:SetSize(w, w * A.shade)
      s.shade:SetAlpha(0.5)
      s.shade:Show()
      Sc.call(a, "SetAlpha", 1)
    end
  end
  level(s.stage, k:GetFrameLevel() + 3)
  show(s.stage)
  if sc.off ~= false then sc.off = false end
  Sc.Guard(sc)
  s.up = true
end

-- THE POSTER -----------------------------------------------------------------------------------------------------------------------------
local BROWN, RED = { 0.2, 0.11, 0.05 }, { 0.62, 0.08, 0.05 }      -- art
local function poster(s, k, o)
  local P, p = S.poster, s.poster
  if type(o) ~= "table" then return hide(p) end
  if not p then
    p = CreateFrame("Frame", nil, k)
    s.poster = p
    p.shade = p:CreateTexture(nil, "BACKGROUND", nil, 0)
    p.shade:SetColorTexture(0, 0, 0, 0.45)      -- art
    p.shade:SetPoint("TOPLEFT", p, "TOPLEFT", 5, -6) p.shade:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", 5, -6)
    p.paper = p:CreateTexture(nil, "BACKGROUND", nil, 1)
    p.paper:SetTexture(PAPER)
    p.paper:SetTexCoord(P.cut[1], P.cut[2], P.cut[3], P.cut[4])
    p.paper:SetAllPoints(p)
    p.edge = p:CreateTexture(nil, "BORDER", nil, 0)
    p.edge:SetColorTexture(BROWN[1], BROWN[2], BROWN[3], 0.75)
    p.photo = p:CreateTexture(nil, "BORDER", nil, 1)
    p.photo:SetColorTexture(0.63, 0.47, 0.27, 1)      -- art
    p.photo:SetPoint("TOPLEFT", p.edge, "TOPLEFT", 2, -2) p.photo:SetPoint("BOTTOMRIGHT", p.edge, "BOTTOMRIGHT", -2, 2)
    p.icon = p:CreateTexture(nil, "ARTWORK")
    p.icon:SetPoint("CENTER", p.photo, "CENTER", 0, 0)
    p.icon:SetVertexColor(0.8, 0.62, 0.42, 1)      -- art
    p.head, p.name, p.line = letters(p, SERIF, P.word), letters(p, SERIF, P.name), letters(p, D.FONT, P.line)
    p.over = CreateFrame("Frame", nil, p)
    p.over:SetAllPoints(p)
    -- (a stamp: red words in a red frame, over the foot of the picture)
    p.stamp = letters(p.over, D.FONT, 26)
    p.stamp:SetPoint("CENTER", p.photo, "BOTTOM", 0, 26)
    p.rim, p.pad = p.over:CreateTexture(nil, "ARTWORK", nil, 0), p.over:CreateTexture(nil, "ARTWORK", nil, 1)
    p.rim:SetColorTexture(RED[1], RED[2], RED[3], 1) p.pad:SetColorTexture(0.9, 0.76, 0.5, 1)      -- art
    p.pad:SetPoint("TOPLEFT", p.rim, "TOPLEFT", 3, -3) p.pad:SetPoint("BOTTOMRIGHT", p.rim, "BOTTOMRIGHT", -3, 3)
    p.rim:SetPoint("CENTER", p.stamp, "CENTER", 0, 0)
    p.line:SetPoint("BOTTOM", p, "BOTTOM", 0, 16)
    p.name:SetPoint("BOTTOM", p.line, "TOP", 0, 3)
    p.head:SetPoint("TOP", p, "TOP", 0, -12)
    p.edge:SetPoint("TOP", p, "TOP", 0, -12 - P.word - 4)
  end
  local W, H = math.floor(D.W * P.wide), math.floor(D.H * (1 - P.top)) - P.up
  if p.w ~= W or p.h ~= H then
    p.w, p.h = W, H
    p:SetSize(W, H)
    local side = math.min(math.floor(H * P.photo), W - 40)
    p.edge:SetSize(side + 4, side + 4)
    p.icon:SetSize(side * 0.62, side * 0.62)
    p.side = side
  end
  fit(p.head, SERIF, P.word, word(o.word), W - 24)
  fit(p.name, SERIF, P.name, word(o.name), W - 24)
  fit(p.line, D.FONT, P.line, word(o.line), W - 24)
  fit(p.stamp, D.FONT, 24, word(o.stamp), W - 40)
  local stamped = p.stamp.said ~= ""
  if p.stamped ~= p.stamp.said or p.stampW ~= W then
    p.stamped, p.stampW = p.stamp.said, W
    p.rim:SetSize(math.min(W - 24, math.ceil(ask(p.stamp.GetStringWidth, p.stamp) or 0) + 26), 38)
    p.rim:SetShown(stamped) p.pad:SetShown(stamped)
  end
  for _, f in ipairs({ p.head, p.name, p.line }) do if f.ink ~= BROWN then f.ink = BROWN f:SetTextColor(BROWN[1], BROWN[2], BROWN[3], 1) f:SetShadowOffset(0, 0) end end
  if p.stamp.ink ~= RED then p.stamp.ink = RED p.stamp:SetTextColor(RED[1], RED[2], RED[3], 1) end
  -- his head and shoulders in the frame; until it has drawn, and when nobody knows him, the icon
  local id = not D.ModelAway() and tonumber(o.display) or nil      -- (a model does not fade with the phone)
  if id and p.face == nil then
    p.face = ask(CreateFrame, "PlayerModel", nil, p) or false
    if p.face then
      if p.face.EnableMouse then p.face:EnableMouse(false) end
      p.face:SetPoint("TOPLEFT", p.photo, "TOPLEFT", 0, 0) p.face:SetPoint("BOTTOMRIGHT", p.photo, "BOTTOMRIGHT", 0, 0)
      ask(p.face.SetScript, p.face, "OnModelLoaded", function(m) ask(m.SetPortraitZoom, m, 0.8) ask(m.SetFacing, m, 0.3) end)
    end
  end
  if p.face then
    if id and p.face.id ~= id then
      p.face.id = id
      show(p.face)
      ask(p.face.ClearModel, p.face)
      ask(p.face.SetDisplayInfo, p.face, id)
      ask(p.face.SetPortraitZoom, p.face, 0.8)
      ask(p.face.SetFacing, p.face, 0.3)
      ask(p.face.SetDesaturation, p.face, 0.6)             -- (an old drawing, where the client can)
    end
    if id then show(p.face) else hide(p.face) p.face.id = nil end
  end
  local drawn = id and p.face and (ask(p.face.GetModelFileID, p.face) or 0) ~= 0
  local pic = not drawn and (type(o.icon) == "string" or type(o.icon) == "number") and o.icon or nil
  if p.pic ~= pic then p.pic = pic p.icon:SetTexture(pic) p.icon:SetShown(pic ~= nil) end
  local lvl = k:GetFrameLevel()
  level(p, lvl + 3)
  if p.face then level(p.face, lvl + 4) end
  level(p.over, lvl + 5)
  show(p)
end

--- The head away now; the next paint draws it again.
function D.ShowAway(k)
  local p = k.show and k.show.poster
  if p and p.face then hide(p.face) p.face.id = nil end
end

-- ALL OF IT ------------------------------------------------------------------------------------------------------------------------------
local function clear(k)
  local s = k.show
  if not s then return end
  s.on, s.up = nil, nil
  hide(s.board) hide(s.poster) off(s)
  if s.name then s.name:Hide() s.line:Hide() end
end
--- What the wallpaper that is on shows now (DeckWall.lua's paint, and D.ShowTick).
function D.ShowPaint(k, w, fresh)
  local q = w and type(w.show) == "function" and not D.wallAll and not (D.lockRun and D.lockRun.out) and ask(w.show, fresh and true or false) or nil
  if type(q) ~= "table" then return clear(k) end
  local s = k.show
  if not s then s = {} k.show = s end
  s.on, s.at = w, now()
  board(s, k, q.board)
  poster(s, k, q.poster)
  stand(s, k, q.stand)
  if not s.name then
    s.name, s.line = letters(k.top, D.FONT, S.name.font), letters(k.top, D.FONT, S.line.font)
    for _, x in ipairs({ "name", "line" }) do s[x]:SetPoint("BOTTOM", k.top, "BOTTOM", 0, S[x].up) s[x]:SetShadowColor(0, 0, 0, 0.8) s[x]:SetShadowOffset(1, -1) end      -- art
  end
  for _, x in ipairs({ "name", "line" }) do
    fit(s[x], D.FONT, S[x].font, q.board and "" or word(q[x]), D.W - 24)
    s[x]:SetShown(s[x].said ~= "")
  end
  D.ShowPlace(k, k.x or 0, k.y or 0)
end
--- Between two paints: asked again once a second; who has not drawn yet, at every look.
function D.ShowTick(k)
  local s = k.show
  if not (s and s.on) then return end
  if D.wallAll or D.lockRun and D.lockRun.out then return clear(k) end
  local t = now()
  if t - s.at >= S.every or t < s.at then return D.ShowPaint(k, s.on, false) end
  if s.up and not s.fit then stand(s, k, s.want) end
end
--- He and the poster move a little with the painting.
function D.ShowPlace(k, x, y)
  local s = k.show
  if not (s and s.on) then return end
  if s.up then local d = S.stand.d s.stage:SetPoint("BOTTOM", k, "BOTTOM", -x * d * 0.8, (s.low or 0) + y * d * 0.5) end
  local p = s.poster
  if p and p:IsShown() then local d = S.poster.d p:SetPoint("BOTTOM", k, "BOTTOM", -x * d * 0.8, S.poster.up + y * d * 0.5) end
end
