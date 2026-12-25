--[[
  BiSTheme / DeckRing.lua  --  THE PHONE RINGS (23 Dec 2026).

  Arn, 23 Dec: "can someone say lfm scholo need heals and dps, can the tool read the guild chat see that we are a healer and get like
  a real phone notification like someone getting a doordash pick up or an uber ride" - and "even if we dont have the shop open itll
  still notify us with the ability to silence for 5 min 1 hr till we turn on".

  THE BLACK PILL (minor 5, 23 Dec; Arn: "build it out of the black pill", then a picture of a phone call: "phone call that black pill
  becomes"). One plain black frame that starts exactly over the phone's pill (its camera) and grows: into a CALL (a face, who it is, a red and a
  green round button) while a person waits for you; into a card with answers (somebody's words, or `small`: a note from the phone); pulled down,
  into your list (DeckNotify.lua). Folded, it grows from under the header; shut, from the top of the screen (there it can be dragged). At the end it
  shrinks back into the pill. Always black with white words, in every look. A red light on the pill = something waits (D.Light).

  ONE CARD FOR EVERY APP. It rings whether the phone is open, folded or shut:
    D.Ring{ id = "words", kind = "jobs", kindName = "Guild jobs",     -- (kind = what one silence covers)
            head = "NEW JOB", title = "Scholomance", need = "Needs: HEALER, DPS", note = "Name, you go as healer", ink = "gold", secs = 20,
            pay = "+15g", paySub = "51 min",                             -- what it pays, big and green on the right (or nil)
            yes = { word = "ACCEPT", fn = fn -> words to show ("Told her") },    -- a click, so it may whisper
            no = { word = "IGNORE", fn = fn }, gone = fn(how) }                 -- how = "yes" | "no" | "missed" | "off" | "fight"
            row = { { word = "READ", fn = fn, main = true }, ... }   -- up to four answers in place of the two; fn -> words to show, nil = away
            rings = 0                                                -- how many of its notes (a whisper has the game's own sound); a call rings until it is over
            hush = false                                             -- no silences on it (it tells what you did yourself)
            renew = true                                             -- the same id again: its new words, the bar full again
            face = { unit = "party1", display = 5705 }, pic = file, coords = {}, letter = "S"     -- the round picture: a body in sight, a body's number, a picture
            call = true                                              -- a person on the line: round red and green telephones beside the name
            app = "BiSTools:tool-jobs"                               -- its page: while that is in front of you nothing grows, the page shows it (D.RingIn)
            small = true, number = "28%"                             -- a note: gone after RING.SMALL s, one soft sound, it waits while your mouse is on it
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
local MINOR = 13                      -- 11 (25 Dec): it really rings: D.Tone, the addon's own sound files; 10 (24 Dec): its round picture, keys and telephone for DeckTalk.lua; 8 (24 Dec): its place and its words for DeckLive.lua (D.RingKit); 7 (23 Dec): right-click on a line of the list = not now; 5 (23 Dec): out of the black pill: the call, the small card, the light, the list; 4 (23 Dec): `row`, `rings`, `renew`: a message; 3: wears the look; 2: what it pays
if (T.DECKRING_MINOR or 0) >= MINOR then return end
T.DECKRING_MINOR = MINOR

local RING = { MOST_W = 300, LEAST_W = 232, PILL_W = 66, PILL_H = 18, CORNER = 30, GROW = 0.34, SHRINK = 0.2, TOP = -12, HEAD = 62, PIC = 40, BTN = 36, QUIET = 30,
  GUARD = 0.45, SAID = 2.2, SECS = 20, SMALL = 8, MOST = 3, SOUND = 3081, SOFT = { 18019, 3175 }, TIMES = { 0, 0.4, 4, 4.4 }, EVERY = 3, LOOK = 0.1 }
D.RING = RING
D.QUIETS = { { 5, "5 MIN" }, { 60, "1 HOUR" }, { true, "UNTIL I SAY" } }

local say, rgb, fit = D.Kit.say, D.Kit.rgb, D.Kit.fit
-- (the island is the phone's own black in every look, so its colours are its own)
local HEX = { black = "000000", ink = "FFFFFF", ink2 = "AEAEB2", dim = "8E8E93", grey = "2C2C2E", red = "FF3B30", green = "34C759", gold = "FFD60A", accent = "64D2FF", warn = "FF9F0A", good = "30D158" }
local function hue(k)
  local h = HEX[k] or HEX.ink
  return tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255
end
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
--- ONE SETTING (25 Dec 2026, Arn: "look for more doubled up stuff"): a kind that is off until you turn it on IS its line in Settings > Notifications. (It
--- was a second switch beside it: the Jobs page said OFF while that line said Ring.) What is silent for a while is kept here.
local function shut(kind)
  if not (kind and D.kinds and D.kinds[kind] and D.NotifyPicked(kind)) then return nil end
  local l = D.NotifyLevel(kind)
  return l == "list" or l == "off" or nil
end
function D.RingLeft(kind)
  local a, b = left(ALL), kind and (shut(kind) or left(kind)) or nil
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
  if kind and D.kinds and D.kinds[kind] then
    if v == true then D.SetNotifyLevel(kind, "list") v = nil D.RingClear(kind)
    elseif shut(kind) then D.SetNotifyLevel(kind, nil) end
  end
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

-- THE ISLAND -------------------------------------------------------------------------------------------------------------------
local function tell(s, words, size, ink, just)
  words = plain(words) ~= nil and tostring(words) or ""
  if s.px ~= size then s.px = size s:SetFont(D.FONT, size, "") end
  if s.tone ~= ink then s.tone = ink s:SetTextColor(hue(ink)) end
  if just and s.just ~= just then s.just = just s:SetJustifyH(just) end
  if s.said ~= words then s.said = words s:SetText(words) end
end
local function wide(s) return ask(s.GetUnboundedStringWidth or s.GetStringWidth, s) or 0 end
--- The biggest of these sizes that fits; false when even the smallest is too long.
local function squeeze(s, words, sizes, ink, most, just)
  for _, px in ipairs(sizes) do tell(s, words, px, ink, just) if wide(s) <= most then return true end end
  return false
end
local function put(s, x, y, right)
  s:ClearAllPoints()
  s:SetPoint("TOPLEFT", s:GetParent(), "TOPLEFT", x, y)
  if right then s:SetPoint("TOPRIGHT", s:GetParent(), "TOPRIGHT", -right, y) end
end
local function letters(parent) local s = parent:CreateFontString(nil, "OVERLAY") s:SetWordWrap(false) return s end
--- A round picture: a grey disc, the picture cut round on it, a letter when there is none.
local function round(parent, size)
  local p = { disc = parent:CreateTexture(nil, "ARTWORK", nil, 0), pic = parent:CreateTexture(nil, "ARTWORK", nil, 1), letter = letters(parent) }
  D.Dot(D.Soft(p.disc), size) p.disc:SetVertexColor(hue("grey"))
  p.pic:SetSize(size, size) p.pic:SetPoint("CENTER", p.disc, "CENTER", 0, 0)
  p.letter:SetPoint("CENTER", p.disc, "CENTER", 0, 0)
  local mask = ask(parent.CreateMaskTexture, parent)
  if mask then
    mask:SetTexture(D.DISC, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    mask:SetAllPoints(p.pic)
    pcall(p.pic.AddMaskTexture, p.pic, mask)
  end
  p.size = size
  return p
end
--- Somebody's face as the game draws a portrait: a body in sight, else a body's number; else the picture; else the first letter.
local function face(p, o)
  local fc, ok = type(o.face) == "table" and o.face or {}, false
  local pic = o.pic
  if not o.coords and type(pic) == "string" and pic:find("UI-Classes-Circles", 1, true) then pic = nil end      -- (all nine signs at once is nobody's picture: kept before minor 12)
  if fc.unit and SetPortraitTexture then ok = pcall(SetPortraitTexture, p.pic, fc.unit) end
  if not ok and fc.display and SetPortraitTextureFromCreatureDisplayID then ok = pcall(SetPortraitTextureFromCreatureDisplayID, p.pic, fc.display) end
  if ok then p.pic:SetTexCoord(0, 1, 0, 1)
  elseif pic then
    p.pic:SetTexture(pic)
    local c = o.coords or D.ICON_CROP
    p.pic:SetTexCoord(c[1], c[2], c[3], c[4])
  end
  p.pic:SetShown((ok or pic) and true or false)
  tell(p.letter, not (ok or pic) and (o.letter or tostring(o.title or "?"):sub(1, 1):upper()) or "", math.floor(p.size * 0.5), "ink2", "CENTER")
end
local function showPic(p, on) p.disc:SetShown(on) p.letter:SetShown(on) if not on then p.pic:Hide() end end
--- A telephone's receiver, drawn in lines: lying = hang up, turned = pick up.
local function receiver(b, turn)
  local c, s = math.cos(turn), math.sin(turn)
  b.lines = {}
  local function line(x1, y1, x2, y2, thick)
    local l = b:CreateLine(nil, "OVERLAY")
    b.lines[#b.lines + 1] = l
    l:SetTexture("Interface\\Buttons\\WHITE8X8") l:SetVertexColor(1, 1, 1, 1)
    l:SetThickness(thick)
    l:SetStartPoint("CENTER", b, x1 * c - y1 * s, x1 * s + y1 * c) l:SetEndPoint("CENTER", b, x2 * c - y2 * s, x2 * s + y2 * c)
  end
  line(-8, 0, -4, 3, 4) line(-4.6, 3, 4.6, 3, 4) line(4, 3, 8, 0, 4)
  line(-10, -2, -4.6, -2, 5) line(4.6, -2, 10, -2, 5)
end
local function hint(b, words)
  b:SetScript("OnEnter", function(self)
    self.wash:SetAlpha(0.25)
    if words and GameTooltip then GameTooltip:SetOwner(self, "ANCHOR_BOTTOM") GameTooltip:SetText(type(words) == "function" and words() or words) GameTooltip:Show() end
  end)
  b:SetScript("OnLeave", function(self) self.wash:SetAlpha(0) if GameTooltip then GameTooltip:Hide() end end)
end
local function button(parent, w, h, ink, onClick)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(w, h)
  b.bg = D.Rounded(b, "BACKGROUND", math.floor(h / 2)) b.bg:SetColorTexture(hue(ink))
  b.wash = D.Rounded(b, "BORDER", math.floor(h / 2)) b.wash:SetColorTexture(1, 1, 1) b.wash:SetAlpha(0)
  b.a = letters(b) b.a:SetPoint("CENTER")
  hint(b)
  b:SetScript("OnClick", onClick)
  return b
end
local function answers(fn)
  return function(self)
    if not D.ring or D.ringSaid or fighting() or clock() - D.ringAt < RING.GUARD then return end
    fn(self)
  end
end

--- Where the pill is now: "phone", "foot" (folded), nil (shut).
local function host()
  if D.frame and D.frame:IsShown() then return "phone" end
  if D.foot and D.foot:IsShown() then return "foot" end
end
local function pill()
  local p = host() == "phone" and D.pillAt
  if p then return p.w, p.h, p.x, p.y end
  return RING.PILL_W, RING.PILL_H, (D.W or 260) / 2, 3
end
local function span() return host() == "phone" and math.min(RING.MOST_W, math.max(RING.LEAST_W, (D.W or 260) - 8)) or RING.MOST_W end

--- Let go after a drag: where the cards, and what goes on (DeckLive.lua), come from now on.
local function drop(f)
  f.moving = nil
  f:StopMovingOrSizing()
  local x, y, k = ask(f.GetCenter, f), ask(f.GetTop, f), (ask(f.GetEffectiveScale, f) or 1) / (ask(UIParent.GetEffectiveScale, UIParent) or 1)
  local ux, uy = ask(UIParent.GetCenter, UIParent), ask(UIParent.GetTop, UIParent)
  if x and y and ux and uy then store().spot = { x - ux / k, y - uy / k } store().pos = nil D.Save() end
end
--- Not on the phone: where you dragged it, under the folded header, or at the top of the screen.
local function anchor(f, h)
  local spot = store().spot
  if type(spot) == "table" and spot[1] and spot[2] then f:SetPoint("TOP", UIParent, "TOP", spot[1], spot[2])
  elseif h == "foot" then f:SetPoint("TOP", D.foot, "BOTTOM", 0, -14)      -- (under its code line)
  else f:SetPoint("TOP", UIParent, "TOP", 0, RING.TOP) end
end
D.RingKit = { round = round, face = face, receiver = receiver, button = button, hue = hue, letters = letters, tell = tell, squeeze = squeeze, wide = wide, host = host, pill = pill, drop = drop, anchor = anchor }

local function build()
  if D.ringFrame then return D.ringFrame end
  local f = CreateFrame("Frame", "BiSDeckRing", UIParent)
  D.ringFrame = f
  f:Hide()
  f:SetSize(RING.PILL_W, RING.PILL_H)
  f:SetFrameStrata("HIGH")
  f:SetFrameLevel(200)                                       -- (over everything on the phone, under the game's own questions)
  f:SetClampedToScreen(true)
  f:SetMovable(true)
  f:EnableMouse(true)
  f:RegisterForDrag("LeftButton")
  f.edge = D.Rounded(f, "BACKGROUND", 10, -1, 0) f.edge:SetColorTexture(hue("grey"))
  f.bg = D.Rounded(f, "BACKGROUND", 9, 0, 1) f.bg:SetColorTexture(hue("black"))
  local b = CreateFrame("Frame", nil, f)
  f.body = b
  b:SetPoint("TOP", f, "TOP", 0, 0)
  f.face = round(b, RING.PIC)
  f.face.disc:SetPoint("TOPLEFT", b, "TOPLEFT", 11, -11)
  f.head, f.title, f.need, f.note, f.pay, f.paySub, f.secs = letters(b), letters(b), letters(b), letters(b), letters(b), letters(b), letters(b)
  f.bar = b:CreateTexture(nil, "ARTWORK")
  f.bar:SetHeight(2)
  f.yes = button(b, RING.BTN, RING.BTN, "green", answers(function() D.RingYes() end))
  f.yes:SetPoint("TOPRIGHT", b, "TOPRIGHT", -12, -13) receiver(f.yes, math.pi * 0.75)
  f.no = button(b, RING.BTN, RING.BTN, "red", answers(function() D.RingEnd("no") end))
  f.no:SetPoint("RIGHT", f.yes, "LEFT", -8, 0) receiver(f.no, 0)
  hint(f.yes, function() return D.ring and D.ring.yes and D.ring.yes.word or "ACCEPT" end)
  hint(f.no, function() return D.ring and D.ring.no and D.ring.no.word or "IGNORE" end)
  f.off = button(b, 20, 20, "grey", answers(function() D.RingEnd("no") end))
  f.off:SetPoint("TOPRIGHT", b, "TOPRIGHT", -13, -12) tell(f.off.a, "x", 12, "ink2", "CENTER")
  f.row = {}
  for i = 1, 4 do f.row[i] = button(b, 40, 28, "grey", answers(function() D.RingRow(i) end)) end
  f.quiet = {}
  for i, q in ipairs(D.QUIETS) do
    f.quiet[i] = button(b, 40, 20, "grey", answers(function() D.RingQuiet(D.ring.kind, q[1]) end))
    tell(f.quiet[i].a, i == 1 and "SILENT 5 MIN" or q[2], 9, "ink2", "CENTER")
  end
  f:SetScript("OnDragStart", function(self) if not fighting() and host() ~= "phone" and D.ring then self.moving = true self:StartMoving() end end)
  f:SetScript("OnDragStop", function(self)
    if not self.moving then return end
    drop(self)
    D.RingPlace()
  end)
  f:SetScript("OnMouseUp", function(self, b) if b == "RightButton" and D.ring and not D.ringSaid and not fighting() then D.RingEnd("no") end end)
  f:SetScript("OnMouseWheel", function(_, d) if D.listOpen then D.ListScroll(-(d or 0)) end end)
  if f.EnableMouseWheel then f:EnableMouseWheel(false) end
  f:SetScript("OnHide", function(self) if self.moving then self.moving = nil self:StopMovingOrSizing() end end)
  f:SetScript("OnUpdate", function(_, el) D.RingTick(el) end)
  return f
end

--- Its top middle is the pill's: on the phone; under the folded header; at the top of the screen, or where you dragged it.
function D.RingPlace()
  local f = D.ringFrame
  if not f or f.moving then return end
  local h, _, _, x, y = host(), pill()
  f:ClearAllPoints()
  if h == "phone" then f:SetPoint("TOP", D.frame, "TOPLEFT", x, -y) else anchor(f, h) end
end
local function size(w, h)
  local f = D.ringFrame
  f.w, f.h = w, h
  f:SetSize(w, h)
  local r = math.min(RING.CORNER, math.floor(h / 2))
  if f.r ~= r then f.r = r f.bg:Corner(r) f.edge:Corner(r + 1) end
end
--- From the size it has to this one, in `secs`.
local function grow(w, h, secs)
  local f = D.ringFrame
  f.w0, f.h0, f.w1, f.h1, f.t0, f.dur = f.w, f.h, w, h, clock(), secs
end

--- What is on it, and how high that makes it (f.high; the silences under it only while the mouse is on it).
local function paint()
  local f, o, W = D.ringFrame, D.ring, D.ringFrame.wide
  -- ask = something to take or leave; call = a person on the line (Arn, 23 Dec: "a job is not a answer decline thing, more of a accept ignore")
  local said, ask_ = D.ringSaid, not D.ring.row and not D.ring.small
  local call = ask_ and o.call
  local flat = said or o.small                               -- (one line under the name, nothing over it)
  local ink = HEX[o.ink or ""] and o.ink or "accent"
  local pad = W - 32
  f.body:SetSize(W, 10)
  showPic(f.face, true) face(f.face, o)
  -- the right end: two round buttons, or the little x and a number
  f.yes:SetShown(ask_ and not said) f.no:SetShown(ask_ and not said) f.off:SetShown(not ask_ and not said)
  local right = said and 16 or call and 12 + 2 * RING.BTN + 16 or ask_ and 16 or 40
  local pay = not said and (ask_ and o.pay or not ask_ and o.number) or ""
  tell(f.pay, pay, ask_ and 20 or 16, ask_ and "good" or "gold", "RIGHT")
  f.pay:ClearAllPoints()
  if ask_ then f.pay:SetPoint("TOPRIGHT", f.body, "TOPRIGHT", -16, -RING.HEAD + 2)
  else
    f.pay:SetPoint("TOPRIGHT", f.body, "TOPRIGHT", -right, flat and -13 or -23)
    if pay ~= "" then right = right + wide(f.pay) + 8 end
  end
  local mid = W - 58 - right
  local head = flat and "" or tostring(o.head or "New"):upper() .. (o.row and o.note and "   " .. o.note or "")
  squeeze(f.head, head, { 10, 9, 8 }, ask_ and ink or "dim", mid - 30, "LEFT")
  put(f.head, 58, -12, right)
  tell(f.secs, "", 10, "dim", "LEFT")
  f.secs:ClearAllPoints() f.secs:SetPoint("TOPLEFT", f.body, "TOPLEFT", 58 + (head ~= "" and wide(f.head) + 8 or 0), -12)
  f.title:SetWordWrap(false)
  local fits = squeeze(f.title, o.title, ask_ and { 18, 16, 14 } or { 17, 15, 14, 13, 12 }, "ink", mid, "LEFT")
  put(f.title, 58, flat and -12 or fits and -26 or -23, right)
  if not fits and ask_ then f.title:SetWordWrap(true) if f.title.SetMaxLines then f.title:SetMaxLines(2) end tell(f.title, o.title, 13, "ink", "LEFT") end
  -- under it
  local y, words = RING.HEAD, said or o.need or ""
  f.need:SetWordWrap(false)
  local sub, note = "", ""
  if flat then
    squeeze(f.need, words, { 13, 12, 11, 10 }, said and "green" or "ink2", mid, "LEFT")
    put(f.need, 58, -33, right)
  elseif ask_ then
    sub, note = o.paySub or "", o.note or ""
    tell(f.paySub, sub, 11, "ink2", "RIGHT")
    local a, b = pay ~= "" and wide(f.pay) + 8 or 0, sub ~= "" and wide(f.paySub) + 8 or 0
    squeeze(f.need, words, { 14, 13, 12, 11, 10 }, "ink", pad - a, "LEFT") put(f.need, 16, -RING.HEAD - 1, 16 + a)
    squeeze(f.note, note, { 12, 11, 10 }, "ink2", pad - b, "LEFT") put(f.note, 16, -RING.HEAD - 19, 16 + b)
    if words ~= "" or note ~= "" or pay ~= "" or sub ~= "" then y = y + 42 end
  else                                                       -- (somebody's words: three lines at most)
    tell(f.need, words, 13, "ink", "LEFT")
    local lines = words == "" and 0 or math.max(1, math.min(3, math.ceil(wide(f.need) * 1.03 / pad)))
    if lines > 1 then f.need:SetWordWrap(true) if f.need.SetMaxLines then f.need:SetMaxLines(lines) end end
    put(f.need, 16, -RING.HEAD + 2, 16)
    y = y + lines * 16 - (lines > 0 and 0 or 6)
  end
  if not ask_ or flat then tell(f.paySub, "", 11, "ink2", "RIGHT") tell(f.note, "", 11, "ink2", "LEFT") end
  f.paySub:ClearAllPoints() f.paySub:SetPoint("TOPRIGHT", f.body, "TOPRIGHT", -16, -RING.HEAD - 20)
  -- take it or leave it: two round ones beside the name of a caller, two words under everything else
  if ask_ and not said then
    for _, b in ipairs({ f.yes, f.no }) do
      for _, l in ipairs(b.lines) do l:SetShown(call and true or false) end
      b:ClearAllPoints()
      b.wash:SetAlpha(0)
    end
    f.no.bg:SetColorTexture(hue(call and "red" or "grey"))
    if call then
      f.yes:SetSize(RING.BTN, RING.BTN) f.no:SetSize(RING.BTN, RING.BTN)
      f.yes:SetPoint("TOPRIGHT", f.body, "TOPRIGHT", -12, -13) f.no:SetPoint("RIGHT", f.yes, "LEFT", -8, 0)
      tell(f.yes.a, "", 13, "black", "CENTER") tell(f.no.a, "", 13, "ink", "CENTER")
    else
      local w = (pad - 6) * 0.38
      f.no:SetSize(w, 32) f.yes:SetSize(pad - 6 - w, 32)
      f.no:SetPoint("TOPLEFT", f.body, "TOPLEFT", 16, -y - 2) f.yes:SetPoint("TOPRIGHT", f.body, "TOPRIGHT", -16, -y - 2)
      squeeze(f.yes.a, tostring(o.yes and o.yes.word or "ACCEPT"), { 14, 13, 12, 11, 10 }, "black", pad - w - 20, "CENTER")
      squeeze(f.no.a, tostring(o.no and o.no.word or "IGNORE"), { 13, 12, 11, 10, 9 }, "ink", w - 12, "CENTER")
      y = y + 46
    end
    for _, b in ipairs({ f.yes, f.no }) do b.bg:Fit() b.wash:Fit() end
  end
  -- its row of answers (the main one, a word like OPEN SHOP, is wider)
  local n = o.row and not said and math.min(4, #o.row) or 0
  local parts, x0 = 0, 16
  local function part(x) return x.main and #tostring(x.word) > 6 and 1.7 or 1 end
  for i = 1, n do parts = parts + part(o.row[i]) end
  for i, b in ipairs(f.row) do
    local x = i <= n and o.row[i]
    b:SetShown(x and true or false)
    if x then
      local w = (pad - (n - 1) * 6) * part(x) / parts
      b:SetWidth(w)
      b:ClearAllPoints() b:SetPoint("TOPLEFT", f.body, "TOPLEFT", x0, -y - 2)
      x0 = x0 + w + 6
      b.bg:Fit() b.wash:Fit()
      b.bg:SetColorTexture(hue(x.main and "ink" or "grey"))
      squeeze(b.a, tostring(x.word), { 13, 12, 11, 10, 9 }, x.main and "black" or "ink", w - 10, "CENTER")
      b.wash:SetAlpha(0)
    end
  end
  if n > 0 then y = y + 42 end
  f.high = y
  -- the silences
  local on = D.ringOver and not said and o.kind ~= nil and o.hush ~= false
  local third = (pad - 12) / 3
  for i, b in ipairs(f.quiet) do
    b:SetShown(on and true or false)
    b:SetWidth(third) b.bg:Fit() b.wash:Fit() b.wash:SetAlpha(0)
    b:ClearAllPoints() b:SetPoint("TOPLEFT", f.body, "TOPLEFT", 16 + (i - 1) * (third + 6), -y)
  end
  if on then y = y + RING.QUIET end
  f.tall = y
  f.bar:SetColorTexture(hue(ink))
  f.bar:ClearAllPoints() f.bar:SetPoint("TOPLEFT", f.body, "TOPLEFT", RING.CORNER, -y + 4)
  f.barW, D.ringSec = nil, nil
  f.bar:SetShown(not said)
end
--- Out of the pill, or from the size it has, to what is on it now.
local function settle(secs) grow(D.ringFrame.wide, D.ringFrame.tall, secs or RING.GROW) end
local function sound(id)
  if store().mute or not PlaySound then return nil end
  local ok, heard = pcall(PlaySound, id, "Master")
  return ok and heard
end
--- THE PHONE'S OWN SOUNDS (25 Dec 2026, Arn, two phones side by side: "i dont think i heard actual riging": a call was the game's whisper bell, four
--- times). D.ART.tone = { ring =, dial =, job = } = the addon's sound files, or a function that says which; none, or one the game cannot play yet (a
--- new file needs a full start) = the bell as before. One at a time; D.ToneStop() cuts it off.
function D.Tone(name)
  D.ToneStop()
  local file = D.ART and D.ART.tone and D.ART.tone[name]
  if type(file) == "function" then file = call(file) end
  if store().mute or type(file) ~= "string" or not PlaySoundFile then return false end
  local ok, will, handle = pcall(PlaySoundFile, file, "Master")
  if not (ok and plain(will)) then return false end
  D.toneOn = plain(handle)
  return true
end
function D.ToneStop()
  local h = D.toneOn
  D.toneOn = nil
  if h and StopSound then pcall(StopSound, h) end
end
--- What rings, at this moment: a person on the line = the ringtone, round after round; anything else = the chime, twice.
local function ringing(o, t)
  if o.small or o.rings == 0 then return end
  if o.call then
    if t < (D.ringRang or 0) * RING.EVERY then return end
    D.ringRang = math.floor(t / RING.EVERY) + 1
    if not D.Tone("ring") then sound(RING.SOUND) end
    return
  end
  local n = D.ringRang
  if not RING.TIMES[n + 1] or n >= (o.rings or #RING.TIMES) or t < RING.TIMES[n + 1] then return end
  D.ringRang = n + 1
  if n % 2 == 0 then D.ringChime = D.Tone("job") end         -- (the chime is two notes by itself)
  if not D.ringChime then sound(RING.SOUND) end
end
--- The frame up, as big as the pill, where the pill is.
local function rise()
  local f = build()
  f:SetScale(D.frame and D.frame:GetScale() or D.Scale())
  if not f:IsShown() then
    local w, h = pill()
    size(w, h)
    f.a0 = host() == "phone" and 1 or 0
    f:SetAlpha(f.a0)
  else f.a0 = 1 end
  f.wide, f.leaving, f.fade = span(), nil, true
  f.body:SetAlpha(0)
  f:EnableMouse(true)
  D.RingPlace()
  f:Show()
  return f
end
--- IN ITS OWN APP (Arn, 23 Dec: "if in the jobs app come in regular in the app"): the page draws it, the frame only keeps the time.
local function inside(o) return o.app and D.Showing and D.Showing(o.app) and true or nil end
local function tuck()
  local f = build()
  D.ringIn = true
  f.t0, f.leaving, f.fade, f.barW = nil, nil, nil, nil
  f.body:Hide() if f.list then f.list:Hide() end
  f:SetAlpha(0) f:EnableMouse(false)
  if f.EnableMouseWheel then f:EnableMouseWheel(false) end
  f:Show()
  D.Dirty(true)
end
--- For the page of `kind`: what rings in it now -> the ring, the seconds left, what its answer said. nil = nothing, or it stands on the pill.
function D.RingIn(kind)
  local o = D.ring
  if not (o and D.ringIn and o.kind == kind) then return nil end
  return o, math.max(0, math.ceil(o.secs - (clock() - D.ringAt))), D.ringSaid
end
--- The page's own ACCEPT and IGNORE: the same guard as on the pill.
function D.RingAnswer(yes)
  if not D.ring or D.ringSaid or fighting() or clock() - D.ringAt < RING.GUARD then return false end
  if yes then D.RingYes() else D.RingEnd("no") end
  return true
end
local function show(o)
  if inside(o) then
    D.listOpen, D.ringOver = nil, nil
    D.ring, D.ringSaid, D.ringAt, D.ringRang, D.ringSec, D.ringLook = o, nil, clock(), 0, nil, nil
    return tuck()
  end
  local f = rise()
  D.ringIn = nil
  D.listOpen, D.ringOver = nil, nil
  if f.list then f.list:Hide() end
  if f.EnableMouseWheel then f:EnableMouseWheel(false) end
  D.ring, D.ringSaid, D.ringAt, D.ringRang, D.ringSec, D.ringLook = o, nil, clock(), 0, nil, nil
  f.body:Show()
  paint()
  settle()
  if o.small then for _, id in ipairs(RING.SOFT) do if sound(id) then break end end end
  D.Light()
  if D.Speak then D.Speak({ aloud = table.concat({ o.head or "New", o.title, o.pay or "", o.need or "", o.note or "" }, ", ") }) end
end
--- Back into the pill.
local function leave()
  local f = D.ringFrame
  if not (f and f:IsShown()) then return end
  if D.ringIn then D.ringIn = nil f:Hide() D.Light() D.Dirty(true) return end
  f.leaving = true
  f.body:Hide() if f.list then f.list:Hide() end
  f:EnableMouse(false)
  if f.EnableMouseWheel then f:EnableMouseWheel(false) end
  if GameTooltip then GameTooltip:Hide() end
  local w, h = pill()
  grow(w, h, RING.SHRINK)
end
--- Another look, the phone folded, opened or shut: it goes to where the pill is now.
function D.RingMove()
  local f = D.ringFrame
  if f and f:IsShown() and not D.ringIn then
    if f.leaving or D.listOpen and host() ~= "phone" then D.listOpen, f.leaving = nil, nil f:Hide()
    else
      f.wide = span()
      f:SetAlpha(1)
      if D.listOpen then D.ListPaint() elseif D.ring then paint() end
      f.t0 = nil
      f.body:SetAlpha(1) if f.list then f.list:SetAlpha(1) end
      size(f.wide, f.tall)
      D.RingPlace()
    end
  end
  D.Light()
end
D.RingSkin = D.RingMove

--- A frame of it: growing or shrinking, the bar running out, the ring's notes, the mouse on it. Only while it is up.
function D.RingTick(el)
  local f, o = D.ringFrame, D.ring
  local at = clock()
  if f.t0 then
    local k = math.min(1, (at - f.t0) / f.dur)
    local e = T.Motion and T.Motion.Out and T.Motion.Out(k) or k
    size(f.w0 + (f.w1 - f.w0) * e, f.h0 + (f.h1 - f.h0) * e)
    if host() ~= "phone" then f:SetAlpha(f.leaving and 1 - k or f.fade and math.max(f.a0 or 0, math.min(1, k * 4)) or 1) end
    if f.fade and not f.leaving then
      local a = math.max(0, (k - 0.35) / 0.65)
      f.body:SetAlpha(a) if f.list then f.list:SetAlpha(a) end
    end
    if k >= 1 then
      f.t0, f.fade = nil, nil
      if f.leaving then f.leaving = nil f:Hide() D.Light() return end
    end
  end
  if f.leaving or D.listOpen then return end
  if not o then f:Hide() return end
  local t = at - D.ringAt
  if D.ringSaid then
    if t >= RING.SAID then D.RingNext() end
    return
  end
  ringing(o, t)
  if at - (D.ringLook or 0) >= RING.LOOK then
    D.ringLook = at
    local app = inside(o)                                    -- (you went to its app, or away from it, while it rings)
    if app and not D.ringIn then tuck()
    elseif D.ringIn and not app then D.ringIn = nil f:Hide() rise() f.body:Show() paint() settle() end
    if D.ringIn then if t >= o.secs then D.RingEnd("missed") end return end
    local over = ask(f.IsMouseOver, f) and true or nil
    if over ~= D.ringOver then D.ringOver = over paint() settle(RING.SHRINK) end
  end
  if D.ringIn then return end
  if o.small and D.ringOver then D.ringAt = D.ringAt + (el or 0) t = at - D.ringAt end      -- (you are reading it)
  local secs = o.secs
  local w = math.max(1, math.floor((f.wide - 2 * RING.CORNER) * math.max(0, 1 - t / secs) + 0.5))
  if w ~= f.barW then f.barW = w f.bar:SetWidth(w) end
  local s = math.max(0, math.ceil(secs - t))
  if s ~= D.ringSec then D.ringSec = s tell(f.secs, not o.small and ("0:%02d"):format(s) or "", 10, s <= 5 and "warn" or "dim", "LEFT") end
  if t >= secs then D.RingEnd("missed") end
end
function D.RingNext()
  D.ToneStop()
  D.ring, D.ringSaid = nil, nil
  local o = D.ringLine and not fighting() and table.remove(D.ringLine, 1)
  if o then show(o) else leave() end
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
  if type(words) ~= "string" then D.RingNext() call(o.gone, x.no and "no" or "yes") return end
  D.RingYes(words)
end
function D.RingYes(words)
  local o = D.ring
  words = words or o.yes and call(o.yes.fn) or nil
  if D.ring ~= o then return end                             -- (its own answer put it away)
  D.ToneStop()
  D.ringSaid, D.ringAt = type(words) == "string" and words or "Done", clock()
  if D.ringIn then D.Dirty(true) else paint() settle(RING.SHRINK) end
  call(o.gone, "yes")
end

-- THE LIST, pulled down out of the pill (Arn, 23 Dec: picked "A, pull down"; what is in it: DeckNotify.lua) --------------------------
local LIST = { TOP = 28, HEAD = 22, ROW = 42, FOOT = 58, PIC = 28, BTN = { 52, 22 } }
D.LIST = LIST
local function age(at)
  local s = math.max(0, wall() - (at or 0))
  return s < 60 and "now" or s < 3600 and math.floor(s / 60) .. " min" or s < 86400 and math.floor(s / 3600) .. " h" or math.floor(s / 86400) .. " d"
end
local function listRow(l)
  local w = CreateFrame("Button", nil, l)
  w.wash = D.Rounded(w, "BACKGROUND", 12) w.wash:SetColorTexture(1, 1, 1) w.wash:SetAlpha(0)
  w.face = round(w, LIST.PIC) w.face.disc:SetPoint("LEFT", w, "LEFT", 6, 0)
  w.title, w.line, w.age = letters(w), letters(w), letters(w)
  w.yes = button(w, LIST.BTN[1], LIST.BTN[2], "ink", function() D.ListDo(w.note, "yes") end)
  w.x = button(w, 16, 16, "black", function() D.ListDo(w.note, "x") end)
  w.x:SetPoint("RIGHT", w, "RIGHT", -4, 0) w.yes:SetPoint("RIGHT", w, "RIGHT", -24, 0)
  tell(w.x.a, "x", 11, "dim", "CENTER") hint(w.x, "Not now: down to EARLIER")
  w:SetScript("OnEnter", function(self) if self.note then self.wash:SetAlpha(0.08) end end)
  w:SetScript("OnLeave", function(self) self.wash:SetAlpha(0) end)
  w:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  w:SetScript("OnClick", function(self, b) if self.note then D.ListDo(self.note, b == "RightButton" and "x" or "open") end end)      -- (Arn, 23 Dec: "right click these to dismiss")
  return w
end
local function listBuild(f)
  if f.list then return f.list end
  local l = CreateFrame("Frame", nil, f)
  f.list = l
  l:SetPoint("TOP", f, "TOP", 0, 0)
  l.rows = {}
  l.up = CreateFrame("Button", nil, l)                       -- (the pill's own place: pressed again, it goes back up)
  l.up:SetPoint("TOPLEFT") l.up:SetPoint("TOPRIGHT") l.up:SetHeight(LIST.TOP - 4)
  l.up:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  l.up:SetScript("OnClick", function(_, b) D.List(false) if b == "RightButton" then D.Fold() end end)
  l.name = letters(l)
  l.empty = letters(l) l.empty:SetPoint("TOP", l, "TOP", 0, -LIST.TOP - 12)
  -- (Arn, 24 Dec, eleven notes in it: "need a clear all")
  l.clear = button(l, 62, 17, "grey", function() if not fighting() and D.NotifyClear then D.NotifyClear() D.List(false) end end) tell(l.clear.a, "CLEAR ALL", 9, "ink", "CENTER")
  l.clear:SetPoint("TOPRIGHT", l, "TOPRIGHT", -18, -7) l.clear:SetFrameLevel((ask(l.up.GetFrameLevel, l.up) or 1) + 2)
  l.hush = letters(l) l.hush:SetPoint("BOTTOMLEFT", l, "BOTTOMLEFT", 16, 27)
  l.quiet = {}
  for i, q in ipairs(D.QUIETS) do
    l.quiet[i] = button(l, 40, 20, "grey", function() D.RingQuiet(nil, not D.RingLeft() and q[1] or nil) D.ListPaint() end)
  end
  l.down = CreateFrame("Button", nil, l)
  l.down:SetPoint("BOTTOMLEFT") l.down:SetPoint("BOTTOMRIGHT") l.down:SetHeight(18)
  l.down.t = D.Rounded(CreateFrame("Frame", nil, l.down), "ARTWORK", 2)
  l.down.t.owner:SetPoint("CENTER", l.down, "CENTER", 0, 0) l.down.t.owner:SetSize(64, 4) l.down.t:SetColorTexture(hue("dim"))
  l.down:SetScript("OnClick", function() D.List(false) end)
  return l
end
--- The lines of it, as many as the phone has room for (the wheel goes through the rest).
function D.ListPaint()
  local f = D.ringFrame
  if not (f and D.listOpen) then return end
  local l, W = listBuild(f), f.wide
  local lines, now, past = {}, {}, {}
  if D.NotifyList then now, past = D.NotifyList() end
  if #now > 0 then lines[1] = { head = "NOW" } for _, n in ipairs(now) do lines[#lines + 1] = { n = n } end end
  if #past > 0 then lines[#lines + 1] = { head = "EARLIER" } for _, n in ipairs(past) do lines[#lines + 1] = { n = n, past = true } end end
  local _, _, _, top = pill()
  local most = math.max(200, (D.H or 462) - top - 8) - LIST.TOP - LIST.FOOT
  local function high(x) return x.head and LIST.HEAD or LIST.ROW end
  local sum, last = 0, #lines + 1                            -- (how far it may be scrolled: the last lines fill it)
  while last > 1 and sum + high(lines[last - 1]) <= most do last = last - 1 sum = sum + high(lines[last]) end
  l.off = math.max(0, math.min(l.off or 0, last - 1))
  l:SetSize(W, 10)
  local y, i, k = LIST.TOP, l.off + 1, 0
  l.clear:SetShown(#lines > 0)
  l.name:ClearAllPoints()
  if #lines > 0 then l.name:SetPoint("TOPLEFT", l, "TOPLEFT", 18, -10) else l.name:SetPoint("TOP", l, "TOP", 0, -10) end
  while lines[i] and y - LIST.TOP + high(lines[i]) <= most do
    local x = lines[i]
    k = k + 1
    local w = l.rows[k]
    if not w then w = listRow(l) l.rows[k] = w end
    w.note, w.past = x.n, x.past
    w:ClearAllPoints() w:SetPoint("TOPLEFT", l, "TOPLEFT", 10, -y) w:SetSize(W - 20, high(x)) w.wash:Fit() w.wash:SetAlpha(0)
    w:EnableMouse(x.n and true or false)
    showPic(w.face, x.n and true or false)
    local yes = x.n and not x.past and x.n.yes
    w.yes:SetShown(yes and true or false) w.x:SetShown(x.n and not x.past or false)
    if x.head then
      tell(w.title, x.head, 10, "dim", "LEFT") put(w.title, 8, -8) tell(w.line, "", 11, "ink2") tell(w.age, "", 10, "dim")
    else
      local n = x.n
      face(w.face, n)
      tell(w.age, x.past and age(n.at) or "", 10, "dim", "RIGHT") w.age:ClearAllPoints() w.age:SetPoint("RIGHT", w, "RIGHT", -8, 0)
      local right = x.past and 8 + wide(w.age) + 6 or yes and 26 + LIST.BTN[1] + 6 or 26
      local room = W - 20 - 42 - right
      if yes then squeeze(w.yes.a, tostring(yes.word or "GO"), { 11, 10, 9, 8 }, "black", LIST.BTN[1] - 8, "CENTER") end
      squeeze(w.title, n.title, { 13, 12, 11 }, x.past and "ink2" or "ink", room, "LEFT") put(w.title, 42, -6, right)
      squeeze(w.line, (n.number and n.number .. "   " or "") .. (n.line or ""), { 11, 10, 9 }, "dim", room, "LEFT") put(w.line, 42, -23, right)
    end
    w:Show()
    y, i = y + high(x), i + 1
  end
  for j = k + 1, #l.rows do l.rows[j]:Hide() l.rows[j].note = nil end
  tell(l.name, #lines - i + 1 > 0 and "NOTIFICATIONS   v " .. #lines - i + 1 .. " more" or "NOTIFICATIONS", 9, "dim", "CENTER")
  tell(l.empty, #lines == 0 and "Nothing waits for you" or "", 13, "ink2", "CENTER")
  if #lines == 0 then y = y + 40 end
  local s = D.RingLeft()
  tell(l.hush, s and D.RingWords():upper() or "QUIET FOR", 9, s and "warn" or "dim", "LEFT")
  local x0 = 16 + (s and 0 or wide(l.hush) + 10)
  for j, b in ipairs(l.quiet) do
    b:SetShown(not s or j == 3)
    local w = s and 76 or (W - 16 - x0 - 12) / 3
    b:SetWidth(w) b.bg:Fit() b.wash:Fit()
    b:ClearAllPoints()
    if s then b:SetPoint("BOTTOMRIGHT", l, "BOTTOMRIGHT", -16, 22) else b:SetPoint("BOTTOMLEFT", l, "BOTTOMLEFT", x0 + (j - 1) * (w + 6), 22) end
    squeeze(b.a, s and "RING AGAIN" or D.QUIETS[j][2], { 9, 8, 7 }, "ink", w - 6, "CENTER")
  end
  y = y + LIST.FOOT
  l:SetHeight(y)
  local was = f.tall
  f.tall = y
  if was ~= y and not f.fade then settle(RING.SHRINK) end
end
function D.ListScroll(by)
  local l = D.ringFrame and D.ringFrame.list
  if l and D.listOpen then l.off = (l.off or 0) + (by > 0 and 1 or -1) D.ListPaint() end
end
--- Down, up, or the other way (nil). A person who waits for you comes first: not while it rings.
function D.List(on)
  if on == nil then on = not D.listOpen end
  if not on then if D.listOpen then D.listOpen = nil leave() D.Dirty(true) end return false end
  if D.listOpen then return true end
  if fighting() or D.ring or not T.DECK_LOGIN then return false end
  if host() ~= "phone" then D.Show() if host() ~= "phone" then return false end end
  local f = rise()
  D.listOpen = true
  f.body:Hide()
  listBuild(f).off = 0
  f.list:SetAlpha(0) f.list:Show()
  if f.EnableMouseWheel then f:EnableMouseWheel(true) end
  D.ListPaint()
  settle()
  D.Light()
  D.Dirty(true)                                            -- (the corner you size the phone by steps aside)
  return true
end
--- A line's button, its x, or the line itself.
function D.ListDo(n, what)
  if not n or fighting() then return end
  if what == "x" then if D.NotifyDone then D.NotifyDone(n.id, "away") end return end
  local fn = what == "yes" and n.yes and n.yes.fn or n.open or n.yes and n.yes.fn
  if type(fn) ~= "function" then return end
  D.List(false)
  call(fn)
end

-- THE RED LIGHT ON THE PILL: something waits, how many ---------------------------------------------------------------------------------
--- On the phone it is the pill's own box; folded, a pill on the header's top edge; shut, nothing. The glow breathes by the client's own animation.
function D.Light()
  if D.LivePaint and next(D.lives) then D.LivePaint() end      -- (what goes on makes room, or comes back)
  local w, h, n = D.light, host(), D.NotifyCount and D.NotifyCount() or 0
  if n == 0 or not h or D.fight or D.listOpen or not D.ringIn and (D.ring or D.ringFrame and D.ringFrame:IsShown()) then if w then w:Hide() end return end
  if not w then
    w = CreateFrame("Button", nil, UIParent)
    D.light = w
    w.glow = CreateFrame("Frame", nil, w)
    w.glow:SetPoint("TOPLEFT", w, "TOPLEFT", -4, 4) w.glow:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", 4, -4)
    w.glow.t = D.Rounded(w.glow, "BACKGROUND", 13) w.glow.t:SetColorTexture(hue("red"))
    w.top = CreateFrame("Frame", nil, w) w.top:SetAllPoints(w)
    w.bg = D.Rounded(w.top, "BACKGROUND", 9) w.bg:SetColorTexture(hue("black"))
    w.dot = w.top:CreateTexture(nil, "ARTWORK") D.Dot(D.Soft(w.dot), 8) w.dot:SetVertexColor(hue("red"))
    w.a = letters(w.top)
    w.dot:SetPoint("RIGHT", w.a, "LEFT", -4, 0) w.a:SetPoint("CENTER", w, "CENTER", 6, 0)
    w.glow:SetAlpha(0.6)
    local g = ask(w.glow.CreateAnimationGroup, w.glow)
    local a = g and ask(g.CreateAnimation, g, "Alpha")
    if a then a:SetFromAlpha(0.15) a:SetToAlpha(0.9) a:SetDuration(1.1) if a.SetSmoothing then a:SetSmoothing("IN_OUT") end g:SetLooping("BOUNCE") w.anim = g end
    w:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    w:SetScript("OnClick", function(_, b)
      if fighting() then return end
      if b == "RightButton" and host() == "phone" then D.Fold() else D.List(true) end
    end)
    w:SetScript("OnEnter", function(self) if GameTooltip then GameTooltip:SetOwner(self, "ANCHOR_BOTTOM") GameTooltip:SetText(host() == "phone" and "Pull down: what waits for you\nRight-click: fold the phone" or "What waits for you") GameTooltip:Show() end end)
    w:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  end
  local on, pw, ph, x, y = h == "phone" and D.frame or D.foot, pill()
  w:SetParent(on)
  w:SetFrameLevel((ask(on.GetFrameLevel, on) or 1) + 9) w.glow:SetFrameLevel((ask(on.GetFrameLevel, on) or 1) + 9) w.top:SetFrameLevel((ask(on.GetFrameLevel, on) or 1) + 10)
  w:ClearAllPoints()
  if h == "phone" then w:SetSize(D.pillAt and pw or 44, ph) w:SetPoint("TOP", on, "TOPLEFT", x, -y) else w:SetSize(44, 14) w:SetPoint("CENTER", on, "TOP", 0, 0) end
  w.glow.t:Fit() w.bg:Fit()
  tell(w.a, tostring(math.min(99, n)), h == "phone" and 11 or 10, "ink", "LEFT")
  if not w:IsShown() then w:Show() if w.anim then pcall(w.anim.Play, w.anim) end end
end

function D.Ring(o)
  if not T.DECK_LOGIN then return nil, "not ready" end
  if type(o) ~= "table" or type(o.title) ~= "string" or o.title == "" or not o.id then return nil, "words" end
  if fighting() then return nil, "fight" end
  local level = D.NotifyLevel and D.NotifyLevel(o.kind)     -- (Settings > Notifications: that kind only goes in the list, or nowhere)
  if level == "off" or level == "list" then return nil, level end
  if D.RingLeft(o.kind) then return nil, "quiet" end
  o.secs = type(o.secs) == "number" and math.max(5, math.min(59, o.secs)) or o.small and RING.SMALL or RING.SECS
  D.ringLine = D.ringLine or {}
  if D.ring and D.ring.id == o.id and not D.ringSaid then
    if not o.renew then return nil, "twice" end
    D.ring, D.ringSec = o, nil
    D.ringAt = clock() - RING.GUARD / 2                     -- (it stands already; the guard still holds a moment: another button may be under the mouse)
    if D.ringIn then D.Dirty(true) else paint() settle() end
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
--- A fight: away with it, with those that wait, with the list and the light (Deck.lua's D.Fight says so).
function D.RingFight(on)
  if on then
    local line = D.ringLine or {}
    D.ringLine = {}
    local up, said = D.ring, D.ringSaid
    D.ToneStop()
    D.ring, D.ringSaid, D.listOpen, D.ringIn = nil, nil, nil, nil
    if D.ringFrame then D.ringFrame.leaving = nil D.ringFrame:Hide() end
    if up and not said then call(up.gone, "fight") end
    for _, o in ipairs(line) do call(o.gone, "fight") end
  end
  D.Light()
end
