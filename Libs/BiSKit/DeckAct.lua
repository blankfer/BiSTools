--[[
  BiSTheme / DeckAct.lua  --  WHAT A PRESS IS DOING (21 Dec 2026).

  Arn, on BiS Tools' Consumes: "when I click a consumable I should see the gcd before I can click the next one, a cast bar as I'm
  applying the oil, and another indicator that I'm eating food and the 10 seconds I need to wait for the buff to apply".

  Every secure item / spell button the deck lays out (DeckOverlay.lua) wears what its thing is doing - the app writes nothing:
    COOLDOWN  the item's (or spell's) own cooldown, the global one too, as the client's own sweep over the chip (a Cooldown frame:
              the client turns it, we set it once a change).
    CAST      a cast that starts right after a press (an oil: "/use item, /use 16"): the chip fills left to right, the seconds
              left on it.
    EAT       a button with `eat = <seconds>` (food: Well Fed comes after 10 s of eating): when the eating starts the chip fills
              and counts down, "EAT 7"; getting up early = "STOP".
    the end   the chip says DONE (green) or STOP (red) for D.ACT_SHOW s, then the page's own words come back.
    a small one, always (22 Dec, Arn on Processing: "uses a giant cooldown sweep use a small one like the consume one"): a row whose
              right end is a key of its own (SKIP) has no chip, so its PICTURE takes the sweep and a small chip beside the key the
              count; a wide button gets that small chip at its right end. Never a whole row, never a row's own name.
  The button: { word = "USE", item = "item:13931", eat = 10 }; the id is read from `item` or the macro's "item:<id>", or `watch`.

  LEAN: nothing is heard and nothing runs until a press. A press ARMS it for D.ACT_ARM s; the player's own spellcast events are
  registered only while armed or running (RegisterUnitEvent "player") and dropped after; the OnUpdate runs only while a bar moves
  or a word shows, at most D.ACT_FPS times a second. A fight ends it (the overlay is gone in one anyway).
]]
BiSTheme = BiSTheme or {}
local T = BiSTheme
local D = T.Deck
if not D or not T.DECK_READY then return end
local MINOR = 6                       -- 3 (23 Dec 2026): in the colours of the look
if (T.DECKACT_MINOR or 0) >= MINOR then return end
T.DECKACT_MINOR = MINOR

D.ACT_ARM = 1.5                                            -- s a press waits for its cast / use to start
D.ACT_FPS = 30
D.ACT_SHOW = 1.2                                           -- s DONE / STOP stays on the chip
D.ACT_LATE = 0.6                                           -- s past a cast's end with no word of it: let go
D.ACT_W = 46                                               -- a chip's width while it counts ("EAT 10")
D.ACT_WIDE = 110                                           -- a button wider than this never wears it all over: a small chip does

local function ask(fn, ...)
  if type(fn) ~= "function" then return nil end
  local r = {}
  local function keep(fine, ...) r.ok, r.n = fine, select("#", ...) for i = 1, r.n do r[i] = (select(i, ...)) end end
  keep(pcall(fn, ...))
  if not r.ok then return nil end
  if issecretvalue then for i = 1, r.n do if issecretvalue(r[i]) then return nil end end end
  return unpack(r, 1, r.n)
end
local function now() return ask(GetTime) or 0 end
local function rgb(name) return D.Kit.rgb(name) end        -- (the phone's own look, never the family's palette)

--- Which thing a button uses: an item id (from `watch`, `item`, or the macro's first "item:<id>"), else its spell.
function D.ActKey(sec)
  if type(sec) ~= "table" then return nil end
  local id = tonumber(sec.watch) or (type(sec.item) == "number" and sec.item)
    or tonumber(tostring(sec.item or ""):match("item:(%d+)")) or tonumber(tostring(sec.macro or ""):match("item:(%d+)"))
  if id then return "i" .. id, id end
  -- (a spell on ONE thing in your bags is that thing's own press: every row of Processing is the same Disenchant)
  if sec.spell then return "s" .. tostring(sec.spell) .. (sec.bag and (":" .. tostring(sec.guid or (sec.bag .. "." .. tostring(sec.slot)))) or "") end
  return nil
end
--- Its cooldown now: start, duration (nil = none / not told).
function D.ActCool(sec)
  local key, id = D.ActKey(sec)
  if not key then return nil end
  local s, d
  if id then
    s, d = ask(C_Container and C_Container.GetItemCooldown, id)
    if s == nil then s, d = ask(GetItemCooldown, id) end
  else
    local c = ask(C_Spell and C_Spell.GetSpellCooldown, sec.spell)
    if type(c) == "table" then s, d = c.startTime, c.duration else s, d = ask(GetSpellCooldown, sec.spell) end
  end
  if type(s) ~= "number" or type(d) ~= "number" or d <= 0 or s <= 0 then return nil end
  return s, d
end

--- The small chip of a piece that has none: beside a row's own key, or at a wide button's right end. A frame, over the words.
local function little(w)
  local c = w.actBox
  if not c then
    c = CreateFrame("Frame", nil, w)
    c:EnableMouse(false)
    c.bg = D.Rounded(c, "BACKGROUND", 9)
    c.v = c:CreateFontString(nil, "OVERLAY")
    c.v:SetFont(D.FONT, 11, "")
    c.v:SetWordWrap(false)
    c.v:SetPoint("CENTER", c, "CENTER", 0, 0)
    c:Hide()
    w.actBox = c
  end
  return c
end
local function place(w, c, wide)
  c:SetFrameLevel((ask(w.GetFrameLevel, w) or 1) + 2)
  c.bg:SetColorTexture(rgb("accentSoft"))
  c:SetSize(wide and D.ACT_W or 18, 18)
  c:ClearAllPoints()
  c:SetPoint("RIGHT", w, "RIGHT", w.kind == "row" and w.keys and -57 or -6, 0)
  c:Show()
end
--- A wide button's own word steps left of the wide chip (Arn's shot, 24 Dec: "RECA" and STOP on top of the rest), and back.
local function aside(w, on)
  if w.kind ~= "key" and w.kind ~= "big" then w.actAside = nil return end
  if not on and not w.actAside then return end
  w.actAside = on or nil
  w.a:ClearAllPoints()
  w.a:SetPoint("LEFT", w, "LEFT", 2, 0) w.a:SetPoint("RIGHT", w, "RIGHT", on and -(D.ACT_W + 8) or -2, 0)      -- (-2: Deck's own place for it)
end
-- where a piece shows its count, and the words there: a row's own chip, a small button whole, else the small chip (the third: true)
local function spot(w)
  if w.kind == "row" and w.vb and w.vb:IsShown() then return w.vb, w.v end
  if w.kind ~= "row" and (w:GetWidth() or 0) <= D.ACT_WIDE then return w, w.a end
  local c = little(w)
  return c, c.v, true
end
-- where it is swept: the same, but for a chipless row's picture
local function sweepSpot(w)
  if w.kind == "row" and not (w.vb and w.vb:IsShown()) and w.picOn and w.pic then return w.pic end
  local box, _, small = spot(w)
  return box, small
end

D.actDressed = D.actDressed or setmetatable({}, { __mode = "k" })

--- THE BAR ON A BOX (25 Dec 2026, the store page's own pictures: blue corners beside "EAT 7", the bar itself behind its chip): it stands on
--- the box whose words count, not on the piece under it, and it has the box's round ends: two halves of a disc and the middle, cut at `x`.
local BAR = {}
BAR.__index = BAR
function BAR:Show() self.shown = true end                  -- (its parts are shown by Fill: an end that is not reached stays away)
function BAR:Hide() if not self.shown then return end self.shown = false self.l:Hide() self.m:Hide() self.r:Hide() end
function BAR:Fill(x)
  local b = self.box
  local W, H = b:GetWidth() or 0, b:GetHeight() or 0
  if W <= 0 or H <= 0 then return self:Hide() end          -- (not laid out yet: the next look has it)
  x = math.max(1, math.min(W, x))
  self.w = x
  local R = math.min(W, H) / 2
  local file = D.Disc(R)
  local cr, cg, cb = rgb("accent")
  local function put(t, from, to, cap)                     -- (cap = 0 the left half of the disc, 0.5 the right one)
    if to - from <= 0 then t:Hide() return end
    t:ClearAllPoints()
    t:SetPoint("LEFT", b, "LEFT", from, 0)
    t:SetSize(to - from, H)
    if cap then t:SetTexture(file) t:SetTexCoord(cap, cap + 0.5 * (to - from) / R, 0, 1) t:SetVertexColor(cr, cg, cb, 0.6)
    else t:SetColorTexture(cr, cg, cb, 0.6) end
    t:Show()
  end
  put(self.l, 0, math.min(x, R), 0)
  put(self.m, R, math.min(x, W - R))
  put(self.r, W - R, x, 0.5)
  self:Show()
end
local function barOf(box)
  local bar = box.actBar
  if not bar then
    bar = setmetatable({ box = box, l = D.Soft(box:CreateTexture(nil, "ARTWORK")), m = box:CreateTexture(nil, "ARTWORK"), r = D.Soft(box:CreateTexture(nil, "ARTWORK")) }, BAR)
    box.actBar, bar.shown = bar, true
    bar:Hide()
  end
  return bar
end

--- Over one piece: what its thing is doing now (a run's bar and seconds, or the word at its end).
function D.ActDraw(w, t)
  local box, fs, small = spot(w)
  if small then if w.actFill then w.actFill:Hide() end     -- (a piece is used again by other rows: what it wore before goes)
  elseif w.actBox then w.actBox:Hide() end
  local r, fl = D.actRun, D.actShow
  if r and r.key == w.actKey then
    t = t or now()
    local p = math.max(0, math.min(1, (t - r.from) / math.max(0.01, r.to - r.from)))
    if w.kind == "row" and box == w.vb then                -- (room for "EAT 10"; a paint sets the chip's own width again, so asked each time)
      local cw = w.vb:GetWidth() or 0
      if cw < D.ACT_W then w.vb.wasW = cw w.vb:SetWidth(D.ACT_W) end
      if w.b and (w.vb.wasW or 0) > 0 then                 -- (the row's own words step left of the wider chip: Arn's studio
        w.b:ClearAllPoints() w.b:SetPoint("RIGHT", w.vb, "LEFT", -5, 0)   -- shot, 21 Dec - the oil's bar sat on "1 m 10 s")
      end
    end
    if small then place(w, box, true) aside(w, true) end
    local on, fill = small and box or w, barOf(box)
    if on.actFill and on.actFill ~= fill then on.actFill:Hide() end      -- (a piece that was a key and is a row now)
    on.actFill = fill
    fill:Fill((box:GetWidth() or 0) * p)
    if fs then
      local left = math.max(0, r.to - t)
      local words = r.kind == "eat" and ("EAT " .. math.ceil(left)) or ("%.1f"):format(left)
      if fs.said ~= words then fs.said = words fs:SetText(words) end
      fs.tone = nil
      fs:SetTextColor(rgb("ink"))
    end
    return true
  end
  if w.actFill then w.actFill:Hide() end
  if small and box.actFill then box.actFill:Hide() end
  if fl and fl.key == w.actKey then
    if small then place(w, box, true) aside(w, true) end
    if fs then
      if fs.said ~= fl.word then fs.said = fl.word fs:SetText(fl.word) end
      fs.tone = nil
      fs:SetTextColor(rgb(fl.ink))
    end
    return true
  end
  aside(w, false)
  if small then
    if fs.said ~= "" then fs.said = "" fs:SetText("") end
    if w.actCd and w.actCd:IsShown() and w.actCd.box == box then place(w, box) else box:Hide() end
  end
  if w.vb and (w.vb.wasW or 0) > 0 then
    w.vb:SetWidth(w.vb.wasW) w.vb.wasW = nil
    if w.b then w.b:ClearAllPoints() w.b:SetPoint("RIGHT", w, "RIGHT", w.keys and -58 or w.chip and -(w.chip + 5) or -6, 0) end   -- (Deck's own row place)
  end
  return false
end

local function undress(w)
  if w.actCd then w.actCd:Hide() w.actCd.at = nil end
  if w.actFill then w.actFill:Hide() end
  if w.actBox then w.actBox:Hide() end
  aside(w, false)
  w.actKey = nil
  D.actDressed[w] = nil
end
--- The cooldown sweep over one piece, set only when it changed.
local function sweep(w)
  local box, small = sweepSpot(w)
  local s, d = D.ActCool(w.sec)
  local cd = w.actCd
  if not s then
    if cd and cd:IsShown() then cd:Hide() cd.at = nil end
    return
  end
  if not cd then
    local fine, made = pcall(CreateFrame, "Cooldown", nil, w, "CooldownFrameTemplate")
    if not (fine and made) then return end
    cd = made
    w.actCd = cd
    if cd.SetDrawEdge then cd:SetDrawEdge(false) end
    if cd.SetSwipeColor then cd:SetSwipeColor(0, 0, 0, 0.65) end
    cd:EnableMouse(false)
    -- (over: the small chip under it goes too, without waiting for a paint)
    if cd.HookScript then pcall(cd.HookScript, cd, "OnCooldownDone", function(c) c:Hide() c.at = nil if w.actKey then D.ActDraw(w) end end) end
  end
  if cd.box ~= box then cd.box = box cd:ClearAllPoints() cd:SetAllPoints(box) end
  cd:SetFrameLevel((ask(w.GetFrameLevel, w) or 1) + 3)
  if cd.at ~= s or cd.dur ~= d then
    cd.at, cd.dur = s, d
    cd:SetCooldown(s, d)
    if cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(true) end   -- (the client's numbers are bigger than the chip: Arn's studio shot, 21 Dec - a "2" over USE)
  end
  cd:Show()
  if small then D.ActDraw(w) end
end

--- After a paint (DeckOverlay's D.OverlayPaint calls it, every surface): each shown secure item / spell piece wears its cooldown
--- and what its press is doing; any other piece takes nothing of it along.
function D.ActPaint(f)
  if not (f and f.pieces) then return end
  local fight = D.fight or ask(InCombatLockdown) and true or false
  for _, w in ipairs(f.pieces) do
    local key = not fight and w.sec and w:IsShown() and D.ActKey(w.sec) or nil
    if key then
      w.actKey = key
      D.actDressed[w] = true
      sweep(w)
      D.ActDraw(w)
    elseif w.actKey or (w.actCd and w.actCd:IsShown()) then
      undress(w)
      if w.vb and (w.vb.wasW or 0) > 0 then w.vb.wasW = nil end
    end
  end
end
local function sweeps() for w in pairs(D.actDressed) do if w.sec and w:IsShown() then sweep(w) end end end

-- ---------------------------------------------------------------- hearing: only while a press waits or a bar runs
local EVENTS = { "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED", "UNIT_AURA" }
local ev = D.actEv or CreateFrame("Frame")
D.actEv = ev
local function hear(on)
  on = on and true or false
  if (D.actHearing or false) == on then return end
  D.actHearing = on
  for _, e in ipairs(EVENTS) do
    if not on then ev:UnregisterEvent(e)
    elseif ev.RegisterUnitEvent then ev:RegisterUnitEvent(e, "player")
    else ev:RegisterEvent(e) end
  end
  if on then ev:RegisterEvent("PLAYER_REGEN_DISABLED") else ev:UnregisterEvent("PLAYER_REGEN_DISABLED") end
end

local step
local function drive()
  local moving = (D.actRun or D.actShow) and true or false
  hear(moving or D.actArm ~= nil)
  local f = D.actTick
  if not moving then
    if f and f.on then f.on = nil f:SetScript("OnUpdate", nil) end
    return
  end
  if not f then f = CreateFrame("Frame") D.actTick = f end
  if f.on then return end
  f.on, f.acc = true, 0
  f:SetScript("OnUpdate", step)
end
local function repaint()
  for w in pairs(D.actDressed) do if w:IsShown() then D.ActDraw(w) end end
  D.winSoon = true
  D.Phone(D.Dirty, true)                                   -- (the page's own words come back)
end
local function show(key, word, ink)
  D.actRun = nil
  D.actShow = { key = key, word = word, ink = ink, till = now() + D.ACT_SHOW }
  drive()
  for w in pairs(D.actDressed) do if w:IsShown() then D.ActDraw(w) end end
end
--- Everything put away (a fight, or the kit reloaded).
function D.ActStop()
  local was = D.actRun or D.actShow
  D.actArm, D.actRun, D.actShow = nil, nil, nil
  drive()
  if was then repaint() end
end

step = function(self, el)
  self.acc = (self.acc or 0) + (el or 0)
  if self.acc < 1 / D.ACT_FPS then return end
  self.acc = 0
  if D.fight or ask(InCombatLockdown) then return D.ActStop() end
  local t = now()
  local r = D.actRun
  if r and r.kind == "eat" and t >= r.to then return show(r.key, "DONE", "good") end
  if r and r.kind == "cast" and t >= r.to + D.ACT_LATE then D.actRun = nil r = nil end
  local fl = D.actShow
  if fl and t >= fl.till then D.actShow = nil fl = nil end
  if not (r or fl) then drive() return repaint() end
  for w in pairs(D.actDressed) do if w:IsShown() then D.ActDraw(w, t) end end
end

--- A press of a secure button (DeckOverlay's PostClick): wait a moment for what it starts.
function D.ActArm(sec)
  if D.fight or ask(InCombatLockdown) then return end
  local key = D.ActKey(sec)
  if not key then return end
  local a = { key = key, at = now(), eat = tonumber(sec.eat) }
  D.actArm = a
  drive()
  if C_Timer and C_Timer.After then
    C_Timer.After(D.ACT_ARM + 0.1, function() if D.actArm == a then D.actArm = nil drive() end end)
  end
end

ev:SetScript("OnEvent", function(_, e, unit, cast, spell)
  if e == "PLAYER_REGEN_DISABLED" then return D.ActStop() end
  if unit ~= "player" then return end
  local t, a, r = now(), D.actArm, D.actRun
  if a and t - a.at > D.ACT_ARM then a, D.actArm = nil, nil end
  if e == "UNIT_SPELLCAST_START" then
    if not a then return end
    local _, _, _, from, to = ask(UnitCastingInfo, "player")
    if type(from) == "number" and type(to) == "number" and to > from then
      D.actArm = nil
      D.actRun = { kind = "cast", key = a.key, from = from / 1000, to = to / 1000, cast = cast }
      drive()
    end
    sweeps()
  elseif e == "UNIT_SPELLCAST_SUCCEEDED" then
    if r and r.kind == "cast" and (r.cast == nil or r.cast == cast) then show(r.key, "DONE", "good")
    elseif a then
      D.actArm = nil
      if a.eat and a.eat > 0 then
        D.actRun = { kind = "eat", key = a.key, from = t, to = t + a.eat, spell = spell }
        drive()
      else
        show(a.key, "DONE", "good")
      end
    end
    sweeps()
  elseif e == "UNIT_SPELLCAST_FAILED" or e == "UNIT_SPELLCAST_INTERRUPTED" then
    if r and r.kind == "cast" and (r.cast == nil or r.cast == cast) then show(r.key, "STOP", "red")
    elseif a and not r then D.actArm = nil drive() end
  elseif e == "UNIT_AURA" then
    -- getting up stops the eating: its aura was seen, and is gone before the buff came (never judged on an aura never seen)
    if r and r.kind == "eat" and r.spell then
      local on = ask(C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID, r.spell)
      if on then r.seen = true elseif r.seen then show(r.key, "STOP", "red") end
    end
  end
end)
D.ActStop()
