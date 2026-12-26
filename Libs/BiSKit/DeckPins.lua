--[[
  BiSTheme / DeckPins.lua  --  POP OUT AS WHAT? (MINOR 4, 24 Dec 2026; until 3 this file was the pulled-out live card.)

  Arn, 24 Dec, two windows of the same Rides side by side: "every pop out is differnt where ever you click it some need the bigger
  screen some need just small", "look at the information being diffenent in these two pop outs". Then: "i think when we pop out from
  the app or cards we just ask what kind of window they want iphone clone just enough space a small command bar", and "a button on the
  pop out to swtch beteween phone just enough and bar". Sketch: https://claude.ai/artifact/NSgSjSqdeswofsTMYBnus3 (his picks: the
  clone = that one app in a phone's shape; asked once an app, then remembered; a card pulled off home asks too).

  ONE SYSTEM: whatever comes out of the phone is a window of DeckWindows.lua, of one of three KINDS:
    "phone"  that one app in a phone's shape and size
    "hug"    just enough: as wide as the phone, as high as what is in it (its corner can be pulled)
    "bar"    one line: what matters now, its number, its one key
  All three as wide as the phone is, whatever size you gave it (D.WinWide)
  D.PopOut(id)          out it comes, as the kind kept for it; none kept = the phone asks (D.Ask), once an app
  D.WinKind(id, kind)   another kind, the key that did it stays under the mouse; what you pick last is what is remembered
  A bar may have at its left `turn = fn -> radians` (+ = left, nil = it cannot say: faint) with `arrow` = its picture, and `pic` (`coords`); at its foot
  `frac` = how far it is. (Arn, 25 Dec, of the farm arrow and the shop ticket: "some can go in pop out small")
  WHAT THE BAR SAYS (D.BarOf): the app's own words when it has some (`page.bar = fn -> { text, right, ink, button }`, no button = the page's big one, false = no key), else its live
  card's, else the first thing on its page: the same facts as the bigger kinds, it only stops sooner. It never goes away by itself.
  A card without a page (or an app that opens something of its own) can only be a bar: nobody is asked.
  Old names (D.PinOut, D.PinBack, D.IsPinned) mean the same thing now; cards kept from before are bars where they stood.
]]
BiSTheme = BiSTheme or {}
local T = BiSTheme
local D = T.Deck
if not D or not T.DECK_READY then return end
local MINOR = 8                        -- 8 (25 Dec): another screen is one more answer (DeckScreen.lua); 7 (25 Dec): D.Off tells the pill; 6 (25 Dec): an arrow that turns, a picture and how far it is, on a bar
if (T.DECKPINS_MINOR or 0) >= MINOR then return end
T.DECKPINS_MINOR = MINOR

local K = D.Kit
local function ask(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a = pcall(fn, ...)
  if ok and not (issecretvalue and issecretvalue(a)) then return a end
end
D.KINDS = { "phone", "hug", "bar" }
D.KIND = { phone = "Phone", hug = "Just enough", bar = "Bar" }
D.BAR = { h = 42, pad = 12, hit = 24, gap = 4, key = { 44, 100 }, letter = 7, corner = 15, arrow = 28, pic = 18, fps = 20 }
D.ASK = { w = 244, pad = 10, title = 20, cell = 84, line = 32, gap = 6, foot = 34, corner = 20, up = 30 }

-- which kind --------------------------------------------------------------------------------------------------------------

--- Only a bar will do: a card with no page behind it, or an app that opens something of its own.
function D.BarOnly(def) return def and def.card and (not def.page or def.open) and true or false end
--- The kind an app comes out as: what you picked last, nil = never asked.
function D.KindKept(id)
  if D.BarOnly(D.defs[id]) then return "bar" end
  local as = D.Store().outAs
  local k = type(as) == "table" and as[id]
  if k and D.ScreensFor then for _, s in ipairs(D.ScreensFor(id)) do if s.key == k then return k end end end
  return D.KIND[k or ""] and k or nil
end
function D.KindKeep(id, kind)
  local st = D.Store()
  st.outAs = type(st.outAs) == "table" and st.outAs or {}
  st.outAs[id] = kind
  D.Save()
end
function D.KindOf(id)
  local p = D.Wins()[id]
  local k = type(p) == "table" and p.kind
  return D.BarOnly(D.defs[id]) and "bar" or D.KIND[k or ""] and k or "hug"      -- (none written: from before there were kinds)
end
function D.KindNext(kind)
  for i, k in ipairs(D.KINDS) do if k == kind then return D.KINDS[i % #D.KINDS + 1] end end
  return D.KINDS[1]
end

--- Out of the phone: as you had it last, else it asks.
function D.PopOut(id)
  local def = D.WinCan(id)
  if not def or D.fight then return false end
  if D.IsOut(id) then return D.WinFront(id) end
  local kind = D.KindKept(id)
  if kind and D.ScreenOf and D.ScreenOf(kind) then return D.HandOver(id, kind) end
  if kind then return D.WinOut(id, nil, kind) end
  return D.Ask(id) or D.WinOut(id, nil, "hug")
end

-- the little shapes: on the question, and on a window's key (what comes next) --------------------------------------------

local SIGN = { phone = { w = 0.52, h = 1, r = 0.24 }, hug = { w = 0.68, h = 0.62, r = 0.16 }, bar = { w = 1, h = 0.3, r = 0.13 } }      -- (parts of `size`)
--- One of the three shapes in the middle of a piece, `size` its longest side, `up` over the middle.
function D.KindSign(w, kind, size, colour, up)
  w.signs = w.signs or {}
  for k, t in pairs(w.signs) do if k ~= kind then t:Hide() end end
  local s = SIGN[kind]
  local f = w.signs[kind]
  if not f then
    f = CreateFrame("Frame", nil, w)
    f:EnableMouse(false)
    f.fill = D.Rounded(f, "ARTWORK", 4)
    w.signs[kind] = f
  end
  f:SetFrameLevel((ask(w.GetFrameLevel, w) or 1) + 1)
  f:ClearAllPoints()
  f:SetPoint("CENTER", w, "CENTER", 0, up or 0)
  f:SetSize(math.max(3, size * s.w), math.max(3, size * s.h))
  f.fill:Corner(math.max(1, math.floor(size * s.r)))
  f.fill:SetColorTexture(K.rgb(colour))
  f:Show()
end
function D.NoKindSign(w) for _, t in pairs(w.signs or {}) do t:Hide() end end

-- the question ------------------------------------------------------------------------------------------------------------

local function sheet()
  local f = D.askFrame
  if f then return f end
  f = CreateFrame("Frame", nil, UIParent)
  D.askFrame = f
  f:EnableMouse(true)                                        -- (a click between its keys lands on nothing behind)
  f:SetClampedToScreen(true)
  f.bg = D.Rounded(f, "BACKGROUND", D.ASK.corner)
  f.pieces = {}
  for i = 1, #D.KINDS + 2 do f.pieces[i] = K.piece(f) end
  f:Hide()
  f:SetScript("OnHide", function() D.AskEnd() end)           -- (the phone folded, the window went)
  return f
end
--- "Pop Rides out as ...": at the foot of the phone; `win` = it is out already (dragged): beside its window. False = nowhere to ask.
function D.Ask(id, win)
  local def = D.defs[id]
  local s = win and D.winSurfs[id]
  local host = win and s and s.frame or not win and D.mainSurf.frame or not win and D.frame
  if D.surf == D.mainSurf and not win then host = D.frame end
  if not (def and host and host:IsShown()) or D.fight or not win and D.Locked and D.Locked() then return false end
  local A = D.ASK
  local f = sheet()
  local W = win and A.w or math.min(A.w, (D.surf == D.mainSurf and D.W or D.mainSurf.W or A.w) - 12)
  local more = D.ScreensFor and D.ScreensFor(id) or {}
  local H = A.pad * 2 + A.title + A.gap + A.cell + #more * (A.gap + A.line)
  D.asking = nil
  f:Hide()
  D.asking = { id = id, win = win and true or nil, page = D.surf == D.mainSurf and (D.page or "home") or D.mainSurf.page or "home" }
  f:SetParent(host)
  f:SetFrameLevel((ask(host.GetFrameLevel, host) or 1) + A.up)
  f:SetSize(W, H)
  f:ClearAllPoints()
  if win then
    local low = ask(host.GetBottom, host)
    if type(low) == "number" and low < H + 12 then f:SetPoint("BOTTOMRIGHT", host, "TOPRIGHT", 0, 12) else f:SetPoint("TOPRIGHT", host, "BOTTOMRIGHT", 0, -12) end
  else f:SetPoint("BOTTOM", host, "BOTTOM", 0, A.foot) end
  local r, g, b = K.rgb("sunken")
  f.bg:SetColorTexture(r, g, b, 1)
  local function put(i, x, y, w, h)
    local p = f.pieces[i] or K.piece(f)
    f.pieces[i] = p
    p:ClearAllPoints()
    p:SetPoint("TOPLEFT", f, "TOPLEFT", x, -y)
    p:SetSize(w, h)
    p:SetFrameLevel(f:GetFrameLevel() + 2)
    p.act, p.tip, p.surf, p.kind = nil, nil, D.mainSurf, "ask"
    p.bar:Hide() p.wash:Hide()
    p.a:ClearAllPoints()
    K.say(p.b, "", 11) K.say(p.c, "", 11)
    p:Show()
    return p
  end
  local name = tostring(def.name or def.key)
  local p = put(1, A.pad, A.pad, W - 2 * A.pad - 26, A.title)
  p.bg:SetColorTexture(0, 0, 0, 0)
  p.a:SetPoint("LEFT", p, "LEFT", 2, 0)
  K.fit(p.a, win and "Keep " .. name .. " as" or "Pop " .. name .. " out as", { 14, 13, 12, 11 }, "ink", nil, W - 2 * A.pad - 30)
  p:EnableMouse(false)
  p = put(2, W - A.pad - 24, A.pad - 2, 24, 24)
  p.bg:SetColorTexture(0, 0, 0, 0)
  p.a:SetPoint("CENTER", p, "CENTER", 0, 0)
  K.say(p.a, "x", 12, "ink2", "CENTER")
  p.act, p.tip = D.AskEnd, win and "Leave it as it is" or "Not now"
  p:EnableMouse(true)
  local each = (W - 2 * A.pad - (#D.KINDS - 1) * A.gap) / #D.KINDS
  for i, kind in ipairs(D.KINDS) do
    p = put(i + 2, A.pad + (i - 1) * (each + A.gap), A.pad + A.title + A.gap, each, A.cell)
    p.bg:SetColorTexture(K.rgb("card"))
    p.wash:Fit() p.bg:Fit()
    p.a:SetPoint("BOTTOM", p, "BOTTOM", 0, 8)
    K.fit(p.a, D.KIND[kind], { 12, 11, 10, 9 }, "ink", "CENTER", each - 6)
    D.KindSign(p, kind, 44, "accent", 10)
    p.act = function() D.AskPick(kind) end
    p.tip = "It is remembered. The key at the window's top right changes it."
    p.aloud = D.KIND[kind]
    p:EnableMouse(true)
  end
  local n = 2 + #D.KINDS
  for i, s in ipairs(more) do                                -- (the laptop: one line under the three)
    p = put(n + i, A.pad, A.pad + A.title + A.gap + A.cell + A.gap + (i - 1) * (A.line + A.gap), W - 2 * A.pad, A.line)
    p.bg:SetColorTexture(K.rgb("card"))
    p.wash:Fit() p.bg:Fit()
    p.a:SetPoint("CENTER", p, "CENTER", 0, 0)
    K.fit(p.a, s.ask or s.key, { 13, 12, 11 }, "ink", "CENTER", W - 2 * A.pad - 12)
    p.act = function() D.AskPick(s.key) end
    p.tip, p.aloud = s.tip, s.ask or s.key
    p:EnableMouse(true)
  end
  for i = n + #more + 1, #f.pieces do f.pieces[i]:Hide() end
  f:Show()
  if not win then D.Dirty(true) end                          -- (what the client presses for us steps aside: D.UnderFly)
  return true
end
function D.AskEnd()
  local a = D.asking
  if not a then return end
  D.asking = nil
  if D.askFrame:IsShown() then D.askFrame:Hide() end
  if not a.win then D.Phone(D.Dirty, true) end
end
function D.AskPick(kind)
  local a = D.asking
  if not a or D.fight then return end
  D.AskEnd()
  D.KindKeep(a.id, kind)
  if D.ScreenOf and D.ScreenOf(kind) then return D.HandOver(a.id, kind) end
  if a.win then return D.WinKind(a.id, kind) end
  return D.WinOut(a.id, nil, kind)
end

-- the bar -----------------------------------------------------------------------------------------------------------------

local function plain(b) return type(b) == "table" and not b.old and (type(b.fn) == "function" or D.IsSecure(b)) and b or nil end
--- What a bar says: { text, right, ink, button, hot, turn, arrow, pic, coords, frac }.
function D.BarOf(def, m)
  local p = def.page
  if type(p) == "table" and p.bar then
    local b = D.Call(def, "bar", p.bar, m.tab)
    if type(b) == "table" then
      if b.button == nil then b.button = plain(m.big) end
      return b
    end
  end
  local c = def.card
  if c and not (c.alive and not D.Call(def, "alive", c.alive)) then
    local at = D.Call(def, "prio", c.prio or 1, true)
    local l = type(at) == "number" and D.Call(def, "lines", c.lines, true)
    if type(l) == "table" then
      local btn
      for _, b in ipairs(D.Call(def, "buttons", c.buttons) or {}) do btn = btn or plain(b) end
      return { text = l[3] ~= nil and l[3] ~= "" and l[3] or l[1], right = l[4], ink = l[5], hot = l.hot, button = btn or plain(m.big) }
    end
  end
  local h = type(m.hero) == "table" and m.hero or nil
  if h and h.art ~= "paint" and (h.big or "") ~= "" then return { text = h.small or m.title, right = h.big, ink = h.ink, button = plain(m.big) } end
  for _, r in ipairs(m.rows or {}) do
    if type(r) == "table" and not (r.head or r.bubble or r.squares or r.icons or r.sw ~= nil or r.seg) and (r.text or "") ~= "" then
      return { text = r.text, right = r.right, ink = r.ink, button = plain(m.big) or plain(r.side) or D.IsSecure(r.act) and r.act or nil }
    end
  end
  local s = m.steps and m.steps[m.cur or 1]
  if s then return { text = s.text, button = plain(s.button) } end
  local x = m.boxes and m.boxes[1]
  if type(x) == "table" then return { text = m.title .. ", " .. tostring(x[1]):lower(), right = tostring(x[2]), ink = x[3], button = plain(m.big) } end
  -- (a page that only explains itself: its first sentence)
  local t = type(m.text) == "string" and m.text:gsub("\n", " ") or nil
  return { text = t and t ~= "" and (t:match("^(.-)%.%s") or t:gsub("%.$", "")) or m.title or def.name, button = plain(m.big) }
end
function D.BarModel()
  local def = D.surf.def
  local m = D.BarOnly(def) and {} or D.Model()
  if def.card and def.card.tick then D.ticking = true end
  m.def, m.title = def, m.title or def.name or def.key
  m.bar, m.view = D.BarOf(def, m), { kind = "bar" }
  return m
end
--- Where its parts stand: the words with their number, its key, the kind key and x (the last two as far from the corner as on a window).
function D.BarBoxes(m)
  local B, W, H = D.BAR, D.W, D.H
  local y, x = (H - B.hit) / 2, W - T.DECK_L.PAD - B.hit
  local out = { { kind = "close", x = x, y = y, w = B.hit, h = B.hit } }
  if not D.BarOnly(m.def) then
    x = x - B.hit - 2
    out[#out + 1] = { kind = "kind", x = x, y = y, w = B.hit, h = B.hit }
  end
  local b = m.bar.button
  if b then
    local w = math.max(B.key[1], math.min(B.key[2], #tostring(b.word or "") * B.letter + 18))
    x = x - B.gap - w
    out[#out + 1] = { kind = "barkey", x = x, y = y - 2, w = w, h = B.hit + 4 }
  end
  local left = B.pad - 4
  for _, k in ipairs({ "arrow", "pic" }) do
    if m.bar[k == "arrow" and "turn" or "pic"] then
      out[#out + 1] = { kind = "barpic", what = k, x = left, y = (H - B[k]) / 2, w = B[k], h = B[k] }
      left = left + B[k] + 2
    end
  end
  out[#out + 1] = { kind = "barwords", x = left, y = 2, w = x - B.gap - left, h = H - 4, two = b and (m.bar.right or "") ~= "" or nil }
  return out
end

local ARROW = "Interface\\Minimap\\MinimapArrow"
local function turn(f)
  local rad = ask(f.fn)
  rad = type(rad) == "number" and rad or nil
  if rad and rad ~= f.rad then f.rad = rad f.t:SetRotation(rad) end
  local a = rad and 1 or 0.35
  if f.faint ~= a then f.faint = a f.t:SetAlpha(a) end
end
--- Its arrow (turned by its own frame, only while it is in sight: a bar paints once a second) or its picture.
function D.BarPic(w, o, b)
  if o.what == "pic" then
    if not w.pic then w.pic = w:CreateTexture(nil, "ARTWORK") end
    if w.pic.art ~= b.pic then w.pic.art = b.pic w.pic:SetTexture(b.pic) end
    D.Crop(w.pic, type(b.coords) == "table" and b.coords or nil)
    w.pic:ClearAllPoints()
    w.pic:SetPoint("CENTER", w, "CENTER", 0, 0)
    w.pic:SetSize(o.w, o.h)
    w.pic:SetAlpha(1)
    if w.pic.SetDesaturated then w.pic:SetDesaturated(false) end
    w.pic:Show()
    return
  end
  w.signs = w.signs or {}                                    -- (put away with the little shapes: D.NoKindSign)
  local f = w.signs.arrow
  if not f then
    f = CreateFrame("Frame", nil, w)
    w.signs.arrow = f
    f:EnableMouse(false)
    f:SetAllPoints(w)
    f.t = f:CreateTexture(nil, "ARTWORK")
    f.t:SetAllPoints(f)
    f.due = 0
    f:SetScript("OnUpdate", function(self, el)
      self.due = self.due - (el or 0)
      if self.due > 0 then return end
      self.due = 1 / D.BAR.fps
      turn(self)
    end)
  end
  local file = b.arrow or ARROW
  if f.file ~= file then f.file = file f.t:SetTexture(file) end
  f.t:SetVertexColor(K.rgb("accent"))
  f.fn = b.turn
  turn(f)
  f:Show()
end

-- the names from before -----------------------------------------------------------------------------------------------------

function D.IsPinned(id) return D.IsOut(id) end
function D.PinOut(id, held) if held then return D.WinOut(id, true) end return D.PopOut(id) end
function D.PinBack(id) return D.WinClose(id) end
--- Cards that stood on the screen before there were kinds: bars, where they were (once a save).
function D.PinsMove(m)
  local old = m.pins
  m.pins = nil
  if type(old) ~= "table" then return end
  for id, p in pairs(old) do
    if m.wins[id] == nil then m.wins[id] = { kind = "bar", pos = type(p) == "table" and type(p[1]) == "string" and { p[1], p[2], p[3], p[4] } or nil } end
  end
end
--- The deck's own tool switched off: nothing of it stays on the screen (the places are kept).
function D.Off(off)
  D.Store().off = off and true or nil
  D.Save()
  D.PinsPaint()
  if D.LiveWake then D.LiveWake() end
end
