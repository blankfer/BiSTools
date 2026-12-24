--[[
  BiSTheme / DeckRing.lua  --  THE PHONE RINGS (23 Dec 2026).

  Arn, 23 Dec: "can someone say lfm scholo need heals and dps, can the tool read the guild chat see that we are a healer and get like
  a real phone notification like someone getting a doordash pick up or an uber ride" - and "even if we dont have the shop open itll
  still notify us with the ability to silence for 5 min 1 hr till we turn on".

  ONE CARD FOR EVERY APP. It rings whether the phone is open, folded or shut:
    D.Ring{ id = "words", kind = "jobs", kindName = "Guild jobs",     -- (kind = what one silence covers)
            head = "NEW JOB", title = "Scholomance", need = "Needs: HEALER, DPS", note = "Name, you go as healer", ink = "gold", secs = 20,
            pay = "+15g", paySub = "51 min",                             -- what it pays, big and green on the right (or nil)
            yes = { word = "ACCEPT", fn = fn -> words to show ("Told her") },    -- a click, so it may whisper
            no = { word = "DECLINE", fn = fn }, gone = fn(how) }                 -- how = "yes" | "no" | "missed" | "off" | "fight"
            row = { { word = "READ", fn = fn, main = true }, ... }   -- up to four answers in place of the two; fn -> words to show, nil = away
            rings = 0                                                -- how many of its four notes (a whisper has the game's own sound)
            renew = true                                             -- the same id again: its new words, the bar full again
      -> true (shown), "waits" (behind another), or nil and why: "quiet" | "fight" | "twice" | "words" | "not ready"
    D.RingClear(kind)                         a tool goes off: its card and the ones that wait
    D.RingDrop(id)                            the job is gone (they are full): the card goes, without "missed"
    D.RingQuiet(kind or nil, minutes)         nil = every kind; true = until you turn it on; nil / false minutes = it rings again
    D.RingLeft(kind)                          seconds left of a silence, true = until you turn it on, nil = it rings
  Never in a fight: nothing is shown, one that is up goes. It never takes the keyboard or the pad (a jump may not accept a job), and for
  RING.GUARD s after it slides in a click does nothing. Its frame is plain and anchored to plain ones only.
]]
BiSTheme = BiSTheme or {}
local T = BiSTheme
local D = T.Deck
if not D or not T.DECK_READY or not D.Kit then return end
local MINOR = 4                       -- 4 (23 Dec): `row` (up to four answers), `rings`, `renew`: a message; 3 (23 Dec): wears the look (D.RingSkin); 2 (23 Dec): what it pays (`pay`, `paySub`), on the right
if (T.DECKRING_MINOR or 0) >= MINOR then return end
T.DECKRING_MINOR = MINOR

local RING = { W = 272, H = 164, SLIDE = 0.28, DROP = 26, GUARD = 0.4, SAID = 2.2, SECS = 20, MOST = 3, SOUND = 3081, TIMES = { 0, 0.4, 4, 4.4 } }
D.RING = RING
D.QUIETS = { { 5, "5 MIN" }, { 60, "1 HOUR" }, { true, "UNTIL I SAY" } }

local say, rgb, fit = D.Kit.say, D.Kit.rgb, D.Kit.fit
local function plain(v) if v == nil or (issecretvalue and issecretvalue(v)) then return nil end return v end
local function ask(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a = pcall(fn, ...)
  if ok then return plain(a) end
end
local function clock() return ask(GetTime) or 0 end
local function wall() return ask(GetServerTime) or ask(time) or 0 end      -- (a silence outlives a /reload)
local function fighting() return D.fight or ask(InCombatLockdown) and true or false end

local function call(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, v = pcall(fn, ...)
  if ok then return v end
  if geterrorhandler then pcall(geterrorhandler(), v) end
end

-- SILENCE ----------------------------------------------------------------------------------------------------------------------
local function store()
  local st = D.Store()
  st.ring = type(st.ring) == "table" and st.ring or {}
  st.ring.quiet = type(st.ring.quiet) == "table" and st.ring.quiet or {}
  return st.ring
end
local ALL = "all"
local function left(key)
  local q = store().quiet
  local v = q[key]
  if v == true then return true end
  if type(v) ~= "number" then return nil end
  local s = v - wall()
  if s <= 0 or s > 86400 then q[key] = nil return nil end      -- (over, or the clock jumped)
  return s
end
function D.RingLeft(kind)
  local a, b = left(ALL), kind and left(kind) or nil
  if a == true or b == true then return true end
  return a and b and math.max(a, b) or a or b
end
--- All of a kind (nil = every one) goes, the waiting ones first: the next must not come up as this one leaves.
function D.RingClear(kind)
  local out = {}
  for i = #(D.ringLine or {}), 1, -1 do if not kind or D.ringLine[i].kind == kind then out[#out + 1] = table.remove(D.ringLine, i) end end
  if D.ring and (not kind or D.ring.kind == kind) and not D.ringSaid then D.RingEnd("off") end
  for _, o in ipairs(out) do call(o.gone, "off") end
end
function D.RingQuiet(kind, minutes)
  local q = store().quiet
  local v = nil
  if minutes == true then v = true elseif type(minutes) == "number" and minutes > 0 then v = wall() + minutes * 60 end
  q[kind or ALL] = v
  D.Save()
  if v then D.RingClear(kind) end
  D.Dirty()
end
--- "Silent for 4 min", "Silent until you turn it on", nil = it rings.
function D.RingWords(kind)
  local s = D.RingLeft(kind)
  if s == true then return "Silent until you turn it on" end
  return s and ("Silent for %d min"):format(math.ceil(s / 60)) or nil
end

-- THE CARD ---------------------------------------------------------------------------------------------------------------------
local function build()
  if D.ringFrame then return D.ringFrame end
  local f = CreateFrame("Frame", "BiSDeckRing", UIParent)
  D.ringFrame = f
  f:Hide()
  f:SetSize(RING.W, RING.H)
  f:SetFrameStrata("HIGH")
  f:SetClampedToScreen(true)
  f:SetMovable(true)
  f:EnableMouse(true)
  f:RegisterForDrag("LeftButton")
  f.edge = D.Rounded(f, "BACKGROUND", D.RADIUS.phone, 0, 0)
  f.bg = D.Rounded(f, "BACKGROUND", D.RADIUS.phone, 1, 1)
  f.bar = f:CreateTexture(nil, "ARTWORK")
  f.bar:SetPoint("TOPLEFT", f, "TOPLEFT", D.RADIUS.phone, -1)
  f.bar:SetHeight(3)
  local function line(x, y, right)
    local s = f:CreateFontString(nil, "OVERLAY")
    s:SetPoint("TOPLEFT", f, "TOPLEFT", x, y)
    s:SetPoint("TOPRIGHT", f, "TOPRIGHT", right or -x, y)
    s:SetWordWrap(false)
    return s
  end
  f.head, f.title, f.need, f.note = line(14, -12, -54), line(14, -28), line(14, -54), line(14, -72)
  f.pay, f.paySub = f:CreateFontString(nil, "OVERLAY"), f:CreateFontString(nil, "OVERLAY")
  f.pay:SetPoint("TOPRIGHT", f, "TOPRIGHT", -14, -28)
  f.paySub:SetPoint("TOPRIGHT", f, "TOPRIGHT", -14, -55)
  f.secs = f:CreateFontString(nil, "OVERLAY")
  f.secs:SetPoint("TOPRIGHT", f, "TOPRIGHT", -14, -11)
  local function button(h, onClick)
    local b = CreateFrame("Button", nil, f)
    b:SetHeight(h)
    b.bg = D.Rounded(b, "BACKGROUND", D.RADIUS.btn)
    b.wash = D.Rounded(b, "BORDER", D.RADIUS.btn)
    b.a = b:CreateFontString(nil, "OVERLAY")
    b.a:SetPoint("CENTER")
    b:SetScript("OnEnter", function(self) self.wash:SetAlpha(0.3) end)
    b:SetScript("OnLeave", function(self) self.wash:SetAlpha(0) end)
    b:SetScript("OnClick", function(self)
      if not D.ring or D.ringSaid or fighting() or clock() - D.ringAt < RING.GUARD then return end
      onClick(self)
    end)
    return b
  end
  local half = (RING.W - 28 - 8) / 2
  f.no = button(32, function() D.RingEnd("no") end)
  f.no:SetWidth(half) f.no:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -92)
  f.yes = button(32, function() D.RingYes() end)
  f.yes:SetWidth(half) f.yes:SetPoint("TOPRIGHT", f, "TOPRIGHT", -14, -92)
  f.row = {}
  for i = 1, 4 do f.row[i] = button(32, function() D.RingRow(i) end) end
  f.quiet = {}
  local third = (RING.W - 28 - 12) / 3
  for i, q in ipairs(D.QUIETS) do
    local b = button(20, function() D.RingQuiet(D.ring.kind, q[1]) end)
    b:SetWidth(third)
    b:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 14 + (i - 1) * (third + 6), 12)
    f.quiet[i] = b
  end
  f:SetScript("OnDragStart", function(self) if not fighting() then self.moving = true self:StartMoving() end end)
  f:SetScript("OnDragStop", function(self)
    if not self.moving then return end
    self.moving = nil
    self:StopMovingOrSizing()
    local p, _, rp, x, y = self:GetPoint()
    store().pos = { p, rp, x, y }
    D.Save()
  end)
  f:SetScript("OnHide", function(self) if self.moving then self.moving = nil self:StopMovingOrSizing() end end)
  f:SetScript("OnUpdate", function(_, el) D.RingTick(el) end)
  return f
end
--- Its own spot once you dragged it; else on top of the phone (open or folded), else high in the middle. dy = the slide.
function D.RingPlace(dy)
  local f = D.ringFrame
  if f.moving then return end
  local pos = store().pos
  f:ClearAllPoints()
  if type(pos) == "table" and pos[1] then f:SetPoint(pos[1], UIParent, pos[2], pos[3], (pos[4] or 0) + dy) return end
  local on = D.frame and D.frame:IsShown() and D.frame or D.foot and D.foot:IsShown() and D.foot or nil
  if on then f:SetPoint("BOTTOM", on, "TOP", 0, 8 + (on == D.frame and D.Edge() or 0) + dy) else f:SetPoint("TOP", UIParent, "TOP", 0, -140 + dy) end
end
local function paint()
  local f, o = D.ringFrame, D.ring
  local rad = D.Rad("ring", D.RADIUS.phone)
  f.edge:Corner(rad) f.bg:Corner(rad - 1)
  f.bar:ClearAllPoints() f.bar:SetPoint("TOPLEFT", f, "TOPLEFT", rad, -1)
  f.rad = rad
  local k = o.ink or "accent"
  f.edge:SetColorTexture(rgb(k)) f.bg:SetColorTexture(rgb("ground"))
  f.bar:SetColorTexture(rgb(k))
  local room = RING.W - 28
  local said = D.ringSaid
  say(f.head, tostring(o.head or "NEW"):upper(), 10, k)
  -- what it pays keeps its place on the right: the words on the left get what is over
  local function beside(s, words, size, ink)
    say(s, not said and type(words) == "string" and words or "", size, ink, "RIGHT")
    local w = ask(s.GetUnboundedStringWidth or s.GetStringWidth, s) or 0
    return w > 0 and room - w - 8 or room
  end
  local a, b = beside(f.pay, o.pay, 22, "good"), beside(f.paySub, o.paySub, 11, "ink2")
  f.title:SetPoint("TOPRIGHT", f, "TOPRIGHT", a - room - 14, -28) f.need:SetPoint("TOPRIGHT", f, "TOPRIGHT", b - room - 14, -54)
  fit(f.title, o.title, { 22, 19, 16, 14, 12 }, "ink", nil, a)
  -- somebody's words (a card with a row of answers) may take two lines: the note gives way
  f.need:SetWordWrap(false)
  local long = false
  if o.row and not said then
    say(f.need, o.need or "", 13, "ink")
    long = (ask(f.need.GetUnboundedStringWidth or f.need.GetStringWidth, f.need) or 0) > room
  end
  if long then f.need:SetWordWrap(true) if f.need.SetMaxLines then f.need:SetMaxLines(2) end
  else fit(f.need, said or o.need or "", { 14, 13, 12, 11, 10 }, said and "good" or "ink", nil, b) end
  fit(f.note, (said or long) and "" or o.note or "", { 12, 11, 10 }, "ink2", nil, room)
  for _, b in ipairs({ { f.yes, o.yes and o.yes.word or "ACCEPT", D.Shape().solid and "fill" or "accentSoft", D.Shape().solid and "onFill" or "ink", 14 }, { f.no, o.no and o.no.word or "DECLINE", "sunken", "ink2", 13 } }) do
    b[1].bg:SetColorTexture(rgb(b[3])) b[1].wash:SetColorTexture(rgb("accent"))
    say(b[1].a, b[2], b[5], b[4], "CENTER")
    b[1].wash:SetAlpha(0)
    b[1]:SetShown(not said and not o.row)
  end
  local n = o.row and math.min(4, #o.row) or 0
  local parts, x0 = 0, 14                                   -- (the main one, a word like OPEN SHOP, is wider)
  local function part(x) return x.main and #tostring(x.word) > 6 and 1.7 or 1 end
  for i = 1, n do parts = parts + part(o.row[i]) end
  for i, b in ipairs(f.row) do
    local x = o.row and o.row[i]
    b:SetShown(x ~= nil and not said)
    if x then
      local solid, wide = D.Shape().solid, (room - (n - 1) * 6) * part(x) / parts
      b:ClearAllPoints() b:SetPoint("TOPLEFT", f, "TOPLEFT", x0, -92) b:SetWidth(wide)
      x0 = x0 + wide + 6
      b.bg:SetColorTexture(rgb(x.main and (solid and "fill" or "accentSoft") or "sunken")) b.wash:SetColorTexture(rgb("accent"))
      fit(b.a, tostring(x.word), { 13, 12, 11, 10, 9 }, x.main and (solid and "onFill" or "ink") or "ink2", "CENTER", wide - 6)
      b.wash:SetAlpha(0)
    end
  end
  for i, b in ipairs(f.quiet) do
    b.bg:SetColorTexture(rgb("card")) b.wash:SetColorTexture(rgb("accent"))
    say(b.a, i == 1 and "SILENT 5 MIN" or D.QUIETS[i][2], 9, "dim", "CENTER")
    b.wash:SetAlpha(0)
    b:SetShown(not said)
  end
end
--- Another look while it rings.
function D.RingSkin() if D.ringFrame and D.ring and D.ringFrame:IsShown() then paint() end end
local function show(o)
  local f = build()
  D.ring, D.ringSaid, D.ringAt, D.ringRang, D.ringSec = o, nil, clock(), 0, nil
  f:SetScale(D.frame and D.frame:GetScale() or D.Store().scale or D.SCALE)
  f:SetAlpha(0)
  paint()
  D.RingPlace(RING.DROP)
  f:Show()
  if D.Speak then D.Speak({ aloud = table.concat({ o.head or "New", o.title, o.pay or "", o.need or "", o.note or "" }, ", ") }) end
end
local function sound()
  if store().mute or not PlaySound then return end
  pcall(PlaySound, RING.SOUND, "Master")
end
--- A frame of it: the slide, the bar running out, the ring's four notes. Only while it is up.
function D.RingTick()
  local f, o = D.ringFrame, D.ring
  if not o then f:Hide() return end
  local t = clock() - D.ringAt
  local k = math.min(1, t / RING.SLIDE)
  if k < 1 or f.k ~= 1 then
    f.k = k
    local e = T.Motion and T.Motion.Out and T.Motion.Out(k) or k
    f:SetAlpha(e)
    D.RingPlace((1 - e) * RING.DROP)
  end
  if D.ringSaid then
    if t >= RING.SAID then D.RingNext() end
    return
  end
  local n = D.ringRang
  if RING.TIMES[n + 1] and n < (o.rings or #RING.TIMES) and t >= RING.TIMES[n + 1] then D.ringRang = n + 1 sound() end
  local secs = o.secs
  f.bar:SetWidth(math.max(1, (RING.W - 2 * f.rad) * math.max(0, 1 - t / secs)))
  local s = math.max(0, math.ceil(secs - t))
  if s ~= D.ringSec then D.ringSec = s say(f.secs, ("0:%02d"):format(s), 12, s <= 5 and "warn" or "ink2", "RIGHT") end
  if t >= secs then D.RingEnd("missed") end
end
function D.RingNext()
  D.ring, D.ringSaid = nil, nil
  local f = D.ringFrame
  if f then f.k = nil f:Hide() end
  local o = D.ringLine and not fighting() and table.remove(D.ringLine, 1)
  if o then show(o) end
end
function D.RingEnd(how)
  local o = D.ring
  if not o then return end
  D.RingNext()
  if how == "no" and o.no then call(o.no.fn) end
  call(o.gone, how)
end
--- One of its row of answers.
function D.RingRow(i)
  local o = D.ring
  local x = o.row and o.row[i]
  if not x then return end
  local words = call(x.fn)
  if D.ring ~= o then return end
  if type(words) ~= "string" then D.RingNext() call(o.gone, "yes") return end
  D.RingYes(words)
end
function D.RingYes(words)
  local o = D.ring
  words = words or o.yes and call(o.yes.fn) or nil
  if D.ring ~= o then return end                             -- (its own answer put it away)
  D.ringSaid, D.ringAt = type(words) == "string" and words or "Done", clock()
  D.ringFrame.k = nil
  paint()
  call(o.gone, "yes")
end

function D.Ring(o)
  if not T.DECK_LOGIN then return nil, "not ready" end
  if type(o) ~= "table" or type(o.title) ~= "string" or o.title == "" or not o.id then return nil, "words" end
  if fighting() then return nil, "fight" end
  if D.RingLeft(o.kind) then return nil, "quiet" end
  o.secs = type(o.secs) == "number" and math.max(5, math.min(59, o.secs)) or RING.SECS
  D.ringLine = D.ringLine or {}
  if D.ring and D.ring.id == o.id and not D.ringSaid then
    if not o.renew then return nil, "twice" end
    D.ring, D.ringSec = o, nil
    D.ringAt = clock() - RING.SLIDE                         -- (it stands already; the guard still holds a moment: another button may be under the mouse)
    paint()
    return true
  end
  if o.renew then for i, x in ipairs(D.ringLine) do if x.id == o.id then D.ringLine[i] = o return "waits" end end end
  for _, x in ipairs(D.ringLine) do if x.id == o.id then return nil, "twice" end end
  if not D.ring then show(o) return true end
  if #D.ringLine >= RING.MOST then return nil, "full" end
  D.ringLine[#D.ringLine + 1] = o
  return "waits"
end
function D.RingDrop(id)
  for i = #(D.ringLine or {}), 1, -1 do if D.ringLine[i].id == id then table.remove(D.ringLine, i) return true end end
  if D.ring and D.ring.id == id and not D.ringSaid then D.RingNext() return true end
  return false
end
--- A fight: away with it, and with those that wait (Deck.lua's D.Fight says so).
function D.RingFight(on)
  if not on then return end
  local line = D.ringLine or {}
  D.ringLine = {}
  local up = D.ring
  if D.ringFrame then D.ring = nil D.ringFrame.k = nil D.ringFrame:Hide() end
  if up and not D.ringSaid then call(up.gone, "fight") end
  D.ringSaid = nil
  for _, o in ipairs(line) do call(o.gone, "fight") end
end
