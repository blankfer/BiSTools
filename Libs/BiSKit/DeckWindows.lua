--[[
  BiSTheme / DeckWindows.lua  --  AN APP PULLED OUT OF THE PHONE (22 Nov 2026).

  Arn, 22 Nov, the first look: "these apps i want them to open in the phone like apps"; "its only when i drag a window out that it
  becomes an app in the screen not in the phone, or if i drag a live tile it stays like a tile".

  An icon opens its app IN the phone, always. Dragged out - by its icon on home or by the OUT key of its page - the app stands on the
  screen as a window of its own: its own size, place, tab and scroll, kept per character. Its x puts it back into the phone; so does
  letting go of it over the phone. A window is one of three KINDS (DeckPins.lua, 24 Dec 2026): a phone, just enough, a bar.

  THE SAME PAINT: a window is a surface (Deck.lua, D.On), so an app is written once. A window's keys, rows, search and wheel take
  their turn on it; an app that opens another app opens it on the phone; one that goes "home" (TURN OFF) closes its window.
  Plain frames on UIParent, nothing secure. One beat for all of them, only while one is out: a window is painted when something
  changed (D.dirtyN), when its words tick by the second, and every ten seconds. In a fight: faint, clicks go through, under the
  health bars, or gone (the switch "Pinned cards in a fight").
]]
BiSTheme = BiSTheme or {}
local T = BiSTheme
local D = T.Deck
if not D or not T.DECK_READY or not D.On then return end
local MINOR = 14                       -- 14 (25 Dec): dropped on another screen it goes there; 13 (25 Dec): a lent bar made bigger never takes your own place; 12 (25 Dec): a bar beside a window of the game (D.Beside); 10 (24 Dec): three kinds (DeckPins.lua); 7 (24 Dec): no beat in the middle of a glide; 6 (23 Dec): its list glides; 5 (23 Dec): its picture rolls up on the dot, not on the beat; 4 (23 Dec 2026): one that stays in a fight; 3 (23 Dec 2026): opening an app that is out brings its window forward (D.WinFront); 2 (21 Dec 2026): a round-cornered ground (D.Rounded)
if (T.DECKWINS_MINOR or 0) >= MINOR then return end
T.DECKWINS_MINOR = MINOR                                 -- 8 (24 Dec 2026): over the phone's own layers; D.WinsPlace

local K = D.Kit
local function ask(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a, b = pcall(fn, ...)
  if ok and not (issecretvalue and (issecretvalue(a) or issecretvalue(b))) then return a, b end
end
D.WIN_W, D.WIN_H = D.HOME[1], D.HOME[2]                     -- (before anybody saw the phone; else its own size: phoneSize)
local OLD_W, OLD_H = 300, 420                               -- (what it was: a save that says so was never pulled at)
D.winSurfs = D.winSurfs or {}

--- Which apps stand out on the screen: id -> { w, h, pos } (per character, like the pulled-out cards).
function D.Wins()
  local m = D.Mine()
  m.wins = type(m.wins) == "table" and m.wins or {}
  if m.pins and D.PinsMove then D.PinsMove(m) end
  return m.wins
end
function D.IsOut(id) return D.Wins()[id] ~= nil end
--- Is this word's app out on the screen - of a family: every part of it?
function D.AppOut(d)
  if not (d.family and D.FamilyParts) then return D.IsOut(d.id) end
  local parts = D.FamilyParts(d)
  for _, p in ipairs(parts) do if not D.IsOut(p.def.id) then return false end end
  return #parts > 0
end
--- May this app stand on its own? (a page of its own, and on; a card without one: as a bar)
function D.WinCan(id)
  local d = D.defs[id]
  if d and D.BarOnly and D.BarOnly(d) then return not d.parked and D.State(d) == "on" and d or nil end
  return d and d.page and not d.open and not d.hidden and not d.parked and D.State(d) == "on" and d.owner ~= "BiSDeck" and d or nil
end

--- Held at its top left corner, so that a window that gets lower or higher keeps its top where it is. False = the client does not say.
function D.WinPin(s)
  local f = s.frame
  if f.moving then return false end
  local ok, a = pcall(f.GetPoint, f, 1)
  if ok and type(a) == "string" and a:sub(1, 3) == "TOP" then return true end
  local l, t = ask(f.GetLeft, f), ask(f.GetTop, f)
  if type(l) ~= "number" or type(t) ~= "number" then return false end
  f:ClearAllPoints()
  f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", l, t)
  return true
end
--- BESIDE A WINDOW OF THE GAME (25 Dec 2026, the shop's ticket: your eyes stay where the items are): while `frame` stands, this app's bar
--- stands right under it (over it where there is no room): one that is out already goes there and back again, else it comes out by itself and
--- goes home after. Held somewhere else, or put away by its x: yours for this time. By numbers, never tied to `frame`.
D.beside = D.beside or {}
function D.BesideOn(s) local b = D.beside[s.id] return b and not b.off and s.kind == "bar" and b or nil end
function D.BesidePlace(s)
  local b = D.BesideOn(s)
  if not b then return false end
  local f, g = s.frame, b.frame
  local k, l, low, high = ask(g.GetEffectiveScale, g), ask(g.GetLeft, g), ask(g.GetBottom, g), ask(g.GetTop, g)
  local mine = ask(f.GetEffectiveScale, f)
  if not (type(k) == "number" and type(l) == "number" and type(low) == "number" and type(high) == "number" and type(mine) == "number" and mine > 0) then return false end
  k = k / mine
  local x, y = l * k, low * k - 6
  if y - s.H < 0 then y = high * k + 6 + s.H end
  if b.x ~= x or b.y ~= y or not f:IsShown() then
    b.x, b.y = x, y
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
  end
  return true
end
local function place(s)
  local f, p = s.frame, D.Wins()[s.id]
  f:SetScale(D.Scale())
  f:ClearAllPoints()
  if D.BesidePlace(s) then return end
  local pos = type(p) == "table" and p.pos
  if type(pos) == "table" and type(pos[1]) == "string" then
    if s.hug and pos[1]:sub(1, 3) ~= "TOP" then f:SetSize(s.W, s.most) end      -- (kept by its middle, at its full height)
    f:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
    if s.hug then D.WinPin(s) f:SetSize(s.W, s.H) end
  else
    local n = 0                                              -- (several, one after another: none covers the one before it)
    for id, x in pairs(D.winSurfs) do if id ~= s.id and x.frame:IsShown() then n = n + 1 end end
    f:SetPoint("TOP", UIParent, "CENTER", -260 - 14 * n, 40 + D.WIN_H / 2 - 46 * n)
  end
end
--- Another size of everything (D.SetScale): each window in its place again.
function D.WinsPlace() for id, s in pairs(D.winSurfs) do if D.Wins()[id] then place(s) end end end
local function keep(s)
  local p = D.Wins()[s.id]
  if type(p) ~= "table" or D.BesideOn(s) then return end
  if s.kind == "hug" then p.w, p.h = not s.hug and s.W or nil, not s.hug and s.H or nil end      -- (nobody pulled at it: nothing to keep)
  D.WinPin(s)
  local ok, a, _, rp, x, y = pcall(s.frame.GetPoint, s.frame, 1)
  if ok and type(a) == "string" and type(x) == "number" and not (issecretvalue and issecretvalue(x)) and not (D.beside[s.id] and not D.beside[s.id].off) then p.pos = { a, rp or a, x, y } end
  D.Save()
end
--- A window's size, never over the screen, never under the least.
local function size(s, w, h)
  w, h = D.On(s, function()
    local L = T.DECK_L
    if w > h and (w < L.MIN_LW or h < L.MIN_LH) then h = w end
    return D.Fit(w, h)
  end)
  s.W, s.H, s.shape = w, h, T.DeckShape(w, h)
  s.frame:SetSize(w, h)
end
--- The phone's own size, as it is now.
local function phoneSize()
  local m = D.mainSurf
  local w, h = m.W, m.H
  if D.surf == m then w, h = D.W, D.H end
  if type(w) == "number" and type(h) == "number" and h > w then return w, h end
  local st = D.Store().portrait
  if type(st) == "table" and type(st.w) == "number" and type(st.h) == "number" then return st.w, st.h end
  return D.WIN_W, D.WIN_H
end
--- ONE WIDTH FOR ALL THREE KINDS (Arn, 24 Dec, a bar wider than the phone under it: "lets keep this consistant to what ever size they
--- have thier phone"): the phone's as you see it, the black edge of its body too.
local function edge() return D.Shape().body and D.Edge(true) or 0 end
function D.WinWide() return (phoneSize()) + 2 * edge() end
--- Its normal size: as wide as the phone, as high as what is in it (D.Paint asks T.DeckHug), `s.most` at most.
local function normal(s)
  local _, h = phoneSize()
  size(s, D.WinWide(), h)
  s.hug, s.most = true, s.H
end
--- The size of its kind; "just enough": the one it had when somebody pulled at it, else its normal one.
local function first(s)
  local p = D.Wins()[s.id]
  s.kind = D.KindOf(s.id)
  s.asW, s.asH, s.asE = phoneSize()
  s.asE = edge()
  if s.kind ~= "hug" then
    if s.kind == "bar" then s.W, s.H = D.WinWide(), D.BAR.h else s.W, s.H = phoneSize() end
    s.hug, s.shape = nil, "portrait"
    s.frame:SetSize(s.W, s.H)
    return
  end
  if type(p) == "table" and type(p.w) == "number" and type(p.h) == "number" and not (p.w == OLD_W and p.h == OLD_H) then
    s.hug = nil
    return size(s, p.w, p.h)
  end
  normal(s)
end

local function build(id)
  local s = D.winSurfs[id]
  if s then return s end
  local f = CreateFrame("Frame", nil, UIParent)
  s = { id = id, def = D.defs[id], page = id, frame = f, skip = 0 }
  s.tab = s.def.tab
  f.pieces, f.surf = {}, s
  f:SetFrameStrata(D.STRATA)
  f:SetFrameLevel(D.LEVEL + 40)                                      -- (in front of the phone)
  f:SetClampedToScreen(true)
  f:SetMovable(true)
  f:EnableMouse(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", function() if not D.fight then D.WinTake(id) end end)
  f:SetScript("OnDragStop", function() D.WinDrop() end)
  if f.EnableMouseWheel then f:EnableMouseWheel(true) end
  f:SetScript("OnMouseWheel", function(_, delta) if not D.fight then D.On(s, D.Scroll, -(delta or 0)) end end)
  f.bg = D.Rounded and D.Rounded(f, "BACKGROUND", D.RADIUS.window) or f:CreateTexture(nil, "BACKGROUND")
  f.bg:SetAllPoints(f)
  f.bg:SetColorTexture(K.rgb("ground"))
  f.bg:SetAlpha(0.97)
  -- the corner: its own frame, like the phone's
  local c = CreateFrame("Button", nil, f)
  f.corner = c
  c:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
  c:SetSize(30, 30)
  if D.CornerLight then D.CornerLight(c, "Pull: the size. Double-click: as wide as the phone, as high as what is in it.") end
  c:SetScript("OnMouseDown", function(_, b) if not D.fight and (b == nil or b == "LeftButton") then D.WinGrip(id) end end)
  c:SetScript("OnMouseUp", function() D.WinGripEnd() end)
  c:SetScript("OnDoubleClick", function()
    if D.fight then return end
    D.WinGripEnd()
    D.WinPin(s)
    normal(s)
    keep(s)
    D.WinPaint(id, true)
  end)
  f:Hide()
  f:SetScript("OnHide", function() if D.OverlayClear then D.OverlayClear(s) end if D.winHeld == id then D.WinDrop() end if D.winGrip and D.winGrip.id == id then D.WinGripEnd() end end)
  D.winSurfs[id] = s
  return s
end

--- Painted when it must be (`now` = in any case). Answers whether it stands on the screen.
function D.WinPaint(id, now)
  local def = D.WinCan(id)
  local s = D.winSurfs[id]
  local b = D.beside[id]
  if b and not ask(b.frame.IsShown, b.frame) then D.Beside(id) b = nil if not D.IsOut(id) then return false end end      -- (gone and nobody told us)
  if not b and type(D.Wins()[id]) == "table" and D.Wins()[id].lent then D.WinClose(id) return false end      -- (a /reload in the middle of it)
  local gone = not def or D.Store().off or (D.fight and D.Store().sw.pinfight == false) or not T.DECK_LOGIN
  if gone then
    if s and D.winHeld ~= id and s.frame:IsShown() then s.frame:Hide() end
    return false
  end
  s = s or build(id)
  s.def = def
  local f, p = s.frame, D.Wins()[id]
  local pw, ph = phoneSize()
  local new = pw ~= s.asW or ph ~= s.asH or edge() ~= s.asE      -- (the phone was pulled wider or higher, or wears another look: all that is out follows)
  if not s.W or s.kind ~= D.KindOf(id) or new and D.winHeld ~= id and not (D.winGrip and D.winGrip.id == id) then
    first(s)
    D.WinSkin(s)
    now = true
  end
  f:SetAlpha(D.FightAlpha(id))
  f:SetFrameStrata(D.FightStrata(id))
  f:EnableMouse(not D.fight)
  if not f:IsShown() then
    if D.winHeld ~= id then place(s) end
    f:Show()
    now = true
  elseif b and D.winHeld ~= id then D.BesidePlace(s) end
  if now or s.seen ~= D.dirtyN or s.ticking or s.fought ~= D.fight then
    s.seen, s.fought = D.dirtyN, D.fight
    D.On(s, D.Paint)
    D.WinAfter(s)
  end
  return true
end
--- After anything that ran on a window: an app that went elsewhere does not take the window along.
function D.WinAfter(s)
  local to = s.page
  if to == s.id then return end
  s.page = s.id
  if to == "home" or to == nil then return D.WinClose(s.id) end
  if to ~= "switches" then D.Phone(D.Open, to) end
  D.WinPaint(s.id, true)
end
function D.WinsPaint(now)
  local any = false
  for id in pairs(D.Wins()) do if D.WinPaint(id, now) then any = true end end
  for id, s in pairs(D.winSurfs) do if not D.Wins()[id] and D.winHeld ~= id and s.frame:IsShown() then s.frame:Hide() end end
  D.WinsWake()
  return any
end
function D.WinsWake()
  local root = D.winRoot
  local want = (next(D.Wins()) ~= nil and not D.Store().off) or D.winHeld ~= nil
  if not root then
    if not want then return end
    root = CreateFrame("Frame")
    D.winRoot = root
  end
  if not want then root:SetScript("OnUpdate", nil) root.on = nil return end
  if root.on then return end
  root.on = true
  local acc, slow = 0, 0
  root:SetScript("OnUpdate", function(_, el)
    acc = acc + (el or 0)
    if (D.winHeld or D.winGrip) and D.Held() == false then D.WinGripEnd() D.WinDrop() end      -- (let go and never told)
    if D.winGrip then
      if acc >= 0.05 then acc = 0 D.WinGripMove() end
      return
    end
    local moves = false
    if not D.winHeld then                                  -- (a picture rolling: a paint a frame, D.ROLL_SECS, like the phone's)
      for _, s in pairs(D.winSurfs) do
        if s.kind == "bar" then s.roll, s.glide, s.barAt = nil, nil, nil end      -- (it has no picture and no list: a picture still rolling up painted it every frame, for ever)
        moves = moves or s.glide and s.frame:IsShown()
        if (s.glide or s.barAt) and D.GlideTick and s.frame:IsShown() then D.On(s, D.GlideTick, el) end
        if s.roll and s.frame:IsShown() then
          if s.roll.t0 then D.On(s, D.Paint) elseif D.RollDue(s.roll) then D.On(s, D.RollTo, true) end
        end
      end
    end
    if moves then acc = 0 return end                       -- (a list on its way: every window painted in the middle of it was a jolt)
    if acc < (D.winSoon and 0.15 or D.BEAT) then return end
    acc, slow = 0, slow + 1
    D.winSoon = nil
    D.WinsPaint(slow % 10 == 0)
  end)
end

--- Another kind of window for it (`once` = more of it for now: what you picked for it stays picked). Its kind key stays where it was on the screen, so the next click is the next kind.
function D.WinKind(id, kind, once)
  local s, p = D.winSurfs[id], D.Wins()[id]
  if not (s and type(p) == "table" and D.KIND[kind]) or D.fight or D.BarOnly(D.defs[id]) then return false end
  local f = s.frame
  local function key()                                      -- (from the window's top right corner)
    for _, w in ipairs(f.pieces) do if w:IsShown() and w.kind == "kind" then return s.W - w.at[2], w.at[3] end end
    return 0, 0
  end
  local x0, y0 = key()
  local r, t = ask(f.GetRight, f), ask(f.GetTop, f)
  D.WinPin(s)
  p.kind = kind
  if not once then D.KindKeep(id, kind) end
  D.WinPaint(id, true)
  local x1, y1 = key()
  if type(r) == "number" and type(t) == "number" then
    f:ClearAllPoints()
    f:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", r - x0 + x1, t - y0 + y1)
  end
  keep(s)
  if D.OverlayPaint then D.On(s, D.OverlayPaint, s, f) end      -- (it moved after it was painted)
  return true
end

--- Out it goes: `held` = under the mouse until let go (the phone is not painted meanwhile: the client tells the piece that is dragged
--- when the drag ends, and a hidden piece is told nothing). `kind` = as what; none = as it was last, else just enough.
function D.WinOut(id, held, kind)
  local def = D.WinCan(id)
  if not def or D.fight then return false end
  if D.IsOut(id) then
    if kind and kind ~= D.KindOf(id) then return D.WinKind(id, kind) end
    D.WinPaint(id, true)
    return true
  end
  if D.asking then D.AskEnd() end
  local kept = D.KindKept(id)
  D.Wins()[id] = { kind = D.BarOnly(def) and "bar" or kind or kept or "hug" }
  local s = build(id)
  s.def, s.page, s.skip, s.tab = def, id, 0, def.tab
  s.fresh = held and not kept or nil                       -- (dragged out for the first time: asked when it is let go)
  s.phoneTab = def.tab
  if held then
    D.winHeld = id
    local f = s.frame
    first(s)
    D.WinSkin(s)
    f:SetScale(D.Scale())
    local k = ask(f.GetEffectiveScale, f) or 1
    local x, y = GetCursorPosition()
    f:ClearAllPoints()
    f:SetPoint("TOP", UIParent, "BOTTOMLEFT", (x or 0) / k, (y or 0) / k + 14)
    D.WinPaint(id, true)
    f:StartMoving()
    f.moving = true
    D.WinsWake()
    return true
  end
  D.WinPaint(id, true)
  if D.page == id and D.surf == D.mainSurf then D.page = "home" end
  D.WinsWake()
  keep(s)
  D.Dirty(true)
  return true
end
--- "Here I am": the window lights up in the accent and fades, by the client's own animation (nothing of ours runs).
function D.WinCall(s)
  local f = s.frame
  local k = f.call
  if not k then
    k = CreateFrame("Frame", nil, f)
    f.call = k
    k:SetAllPoints(f)
    k.wash = D.Rounded(k, "BACKGROUND", D.RADIUS.window)
    local g = ask(k.CreateAnimationGroup, k)
    local a = g and ask(g.CreateAnimation, g, "Alpha")
    if a then
      a:SetFromAlpha(1) a:SetToAlpha(0) a:SetDuration(1.2)
      if a.SetSmoothing then a:SetSmoothing("OUT") end
      g:SetScript("OnFinished", function() k:Hide() end)
      k.anim = g
    end
  end
  if not k.anim then k:Hide() return false end               -- (no animations: the blink alone)
  k:SetFrameLevel((f:GetFrameLevel() or 1) + 1)
  local r, g, b = K.rgb("accent")
  k.wash:SetColorTexture(r, g, b, 0.55)
  k:Show()
  k.anim:Stop() k.anim:Play()
  return true
end
--- Asked for while it is out: its window comes forward and blinks once. A tab somebody chose for it (def.tab, then D.Open) is its tab.
function D.WinFront(id)
  local s = D.IsOut(id) and D.winSurfs[id]
  if not (s and s.frame:IsShown()) or D.winHeld or D.fight then return false end
  local want = D.defs[id].tab
  if want ~= s.phoneTab then s.phoneTab, s.tab, s.skip = want, want, 0 end
  if s.kind == "bar" then D.WinKind(id, "hug", true) end   -- (you asked for the app: one line of it is no answer)
  if s.frame.Raise then s.frame:Raise() end
  D.WinPaint(id, true)
  D.WinCall(s)
  s.frame:SetAlpha(0.35)                                   -- (WinPaint puts it back at the next look, 0.15 s)
  D.winSoon = true
  D.WinsWake()
  return true
end
function D.WinTake(id)
  local s = D.winSurfs[id]
  if not s or D.fight then return end
  if D.asking and D.asking.id == id then D.AskEnd() end
  D.winHeld = id
  if D.beside[id] then D.beside[id].off = true end
  s.frame:StartMoving()
  s.frame.moving = true
  if D.OverlayClear then D.OverlayClear(s) end
  D.WinsWake()
end
--- Let go: over the phone = back into it; anywhere else = it stays there.
function D.WinDrop()
  local id = D.winHeld
  if not id then return end
  D.winHeld = nil
  local s = D.winSurfs[id]
  local f = s and s.frame
  if f and f.moving then
    f.moving = nil
    pcall(f.StopMovingOrSizing, f)
  end
  local deck = D.mainSurf.frame
  if D.surf == D.mainSurf then deck = D.frame end
  if not D.fight and deck and deck:IsShown() and deck.IsMouseOver and ask(deck.IsMouseOver, deck) == true then return D.WinClose(id) end
  local sc = not D.fight and D.ScreenUnder and D.defs[id].page and D.ScreenUnder()
  if sc and D.HandOver(id, sc.key) then return end
  if s and D.Wins()[id] then
    keep(s)
    D.WinPaint(id, true)
    D.Phone(function() if D.page == id then D.page = "home" end end)
    if s.fresh and not D.fight then D.Ask(id, true) end
    s.fresh = nil
  end
  D.WinsPaint()
  D.Phone(D.Dirty, true)
end
--- Its x: back into the phone.
function D.WinClose(id)
  D.Wins()[id] = nil
  if D.asking and D.asking.id == id and D.asking.win then D.AskEnd() end
  if D.winHeld == id then D.winHeld = nil end
  local s = D.winSurfs[id]
  if s then
    local f = s.frame
    if f.moving then f.moving = nil pcall(f.StopMovingOrSizing, f) end
    if f.find then f.find:ClearFocus() end
    f:Hide()
  end
  D.Save()
  D.WinsWake()
  D.Phone(D.Dirty, true)
end
--- `frame` nil = that window is shut. false = nothing was done (a fight, the phone's tool off, the app out as something bigger).
function D.Beside(id, frame)
  local b = D.beside[id]
  if not frame then
    if not b then return false end
    D.beside[id] = nil
    local p, s = D.Wins()[id], D.winSurfs[id]
    if type(p) ~= "table" then return true end               -- (put away by its x)
    if p.lent then
      D.WinClose(id)
      if b.page then D.Phone(function() if D.page == "home" then D.page = id end end) D.Phone(D.Dirty, true) end
    elseif s and not b.off and s.frame:IsShown() then place(s) end
    return true
  end
  if b then b.frame = frame return true end
  local out = D.IsOut(id)
  if D.fight or D.Store().off or not D.WinCan(id) or out and D.KindOf(id) ~= "bar" then return false end
  local page = D.surf == D.mainSurf and D.page or D.mainSurf.page
  D.beside[id] = { frame = frame, page = page == id }
  if not out then
    if not D.WinOut(id, nil, "bar") then D.beside[id] = nil return false end
    D.Wins()[id].lent = true
  end
  D.WinPaint(id, true)
  return true
end
-- the corner
function D.WinGrip(id)
  local s = D.winSurfs[id]
  if not s then return end
  local f = s.frame
  local l, t = ask(f.GetLeft, f), ask(f.GetTop, f)
  if type(l) == "number" and type(t) == "number" then
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", l, t)
  end
  local k = ask(f.GetEffectiveScale, f) or 1
  local x, y = GetCursorPosition()
  D.winGrip = { id = id, x = x / k, y = y / k, w = s.W, h = s.H, k = k }
  D.WinsWake()
end
function D.WinGripMove()
  local g = D.winGrip
  local s = g and D.winSurfs[g.id]
  if not s then return end
  local x, y = GetCursorPosition()
  if s.hug and math.abs(x / g.k - g.x) + math.abs(g.y - y / g.k) < 4 then return end      -- (a click, not a pull)
  s.hug = nil
  size(s, g.w + (x / g.k - g.x), g.h + (g.y - y / g.k))
  D.WinPaint(g.id, true)
end
function D.WinGripEnd()
  local g = D.winGrip
  if not g then return end
  D.winGrip = nil
  local s = D.winSurfs[g.id]
  if s then keep(s) D.WinPaint(g.id, true) end
end

-- whatever may change what is out on the screen (the login, a fight, a press, the theme, the switch) calls this
D.PinsPaint = function()
  if D.winPainting then return false end
  D.winPainting = true
  local fine, any = pcall(D.WinsPaint)
  D.winPainting = nil
  if not fine and geterrorhandler then geterrorhandler()(any) end
  return fine and any or false
end
