-- BiSTools / Tools / ShopTicket.lua - the shop's TICKET (22 Dec 2026, Arn's pick "B and C"): a small card with the one button, beside
-- the trade window while one is open, so your eyes stay where the items are; anywhere you drag it otherwise. It comes with your first
-- press in the Shop app and stays while anybody is left to serve; the X puts it away until the next press there.
--
-- Its button is SECURE (marking needs a macro), and that protects the whole card: it is shown, moved and dressed out of a fight only,
-- and put away as one starts. It is placed by NUMBERS beside the trade window, never anchored to it (an anchor would protect that too).
local _, NS = ...
local S = NS.Shop
if not S then return end

S.W, S.H = 236, 126
local fighting = S.Fighting
local function paint(t, name, a) local r, g, b = NS.Farm.color(name) t:SetColorTexture(r, g, b, a or 1) end
local function ink(fs, name) local r, g, b = NS.Farm.color(name) fs:SetTextColor(r, g, b, 1) end

--- one line that fits: smaller letters first, and cut only when the smallest is still too wide
function S.Fit(fs, text, sizes, wide)
  for i, size in ipairs(sizes) do
    fs:SetFont(STANDARD_TEXT_FONT, size, "")
    fs:SetText(text)
    if (fs:GetStringWidth() or 0) <= wide then return end
    if i == #sizes then
      while #text > 1 and (fs:GetStringWidth() or 0) > wide do
        text = text:sub(1, -2)
        fs:SetText(text .. "..")
      end
    end
  end
end

function S.BuildTicket()
  if S.ticket then return S.ticket end
  local F = NS.Farm
  local f = CreateFrame("Frame", "BiSToolsShopTicket", UIParent)
  S.ticket = f
  f:SetSize(S.W, S.H)
  f:SetFrameStrata("HIGH")
  f:SetClampedToScreen(true)
  f:EnableMouse(true)
  f:SetMovable(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", function(self)
    if fighting() then return end
    self.dragging = true
    self:StartMoving()
  end)
  local function drop(self)
    if not self.dragging then return end
    self.dragging = nil
    NS.LetGo(self)
    local p, _, rp, x, y = self:GetPoint()
    -- (beside the trade window it goes back there by itself; the spot you drag it to is for the rest of the time)
    if not S.open then S.DB().pos = { p, rp, x, y } end
    self.at = nil
  end
  f:SetScript("OnDragStop", drop)
  f:SetScript("OnHide", drop)
  F.tex(f, "BACKGROUND", "frame", 0.94)
  F.border(f, "edge", 1)
  f.name = F.fs(f, "", 13, "gold")
  f.name:SetPoint("TOPLEFT", f, "TOPLEFT", 9, -8)
  f.what = F.fs(f, "", 11, "muted")
  f.what:SetPoint("TOPRIGHT", f, "TOPRIGHT", -26, -9)
  f.x = CreateFrame("Button", nil, f, "UIPanelCloseButton")
  f.x:SetSize(20, 20)
  f.x:SetPoint("TOPRIGHT", f, "TOPRIGHT", 2, 2)
  f.x:SetScript("OnClick", function() S.running = nil S.PaintTicket() end)
  f.seg = {}
  local n = #S.PATH
  local w = (S.W - 18 - (n - 1) * 3) / n
  for i = 1, n do
    local t = f:CreateTexture(nil, "ARTWORK")
    t:SetSize(w, 4)
    t:SetPoint("TOPLEFT", f, "TOPLEFT", 9 + (i - 1) * (w + 3), -27)
    f.seg[i] = t
  end
  local b = CreateFrame("Button", "BiSToolsShopGo", f, "SecureActionButtonTemplate")
  f.go = b
  b:SetSize(S.W - 18, 36)
  b:SetPoint("TOPLEFT", f, "TOPLEFT", 9, -37)
  b:RegisterForClicks("AnyUp", "AnyDown")                              -- (the client's template takes the one its own setting says)
  b.bg = b:CreateTexture(nil, "BACKGROUND")
  b.bg:SetAllPoints()
  b.word = F.fs(b, "", 13, "ink")
  b.word:SetPoint("CENTER", b, "CENTER", 0, 0)
  b.wash = b:CreateTexture(nil, "HIGHLIGHT")
  b.wash:SetAllPoints()
  b.wash:SetColorTexture(1, 1, 1, 0.12)
  -- one press, one step: what the button said when it went DOWN is what the release does (a new customer lined up in between must
  -- never be invited by a click meant for another)
  b:SetScript("PostClick", function(self, button, down)
    if button ~= "LeftButton" then return end
    if down then self.held = self.id return end
    local id = self.held or self.id
    self.held = nil
    if id then S.Press(id) end
  end)
  f.hint = F.fs(f, "", 11, "muted")
  f.hint:SetPoint("TOPLEFT", f, "TOPLEFT", 9, -78)
  f.hint:SetWidth(S.W - 18)
  if f.hint.SetHeight then f.hint:SetHeight(28) end                                                 -- (two lines, never onto the foot)
  f.hint:SetJustifyH("LEFT")
  if f.hint.SetJustifyV then f.hint:SetJustifyV("TOP") end
  if f.hint.SetWordWrap then f.hint:SetWordWrap(true) end
  f.next = F.fs(f, "", 10, "dim")
  f.next:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 9, 7)
  local k = CreateFrame("Button", nil, f)
  f.skip = k
  k:SetSize(40, 16)
  k:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -7, 4)
  F.tex(k, "BACKGROUND", "field", 1)
  k.word = F.fs(k, "SKIP", 10, "muted")
  k.word:SetPoint("CENTER", k, "CENTER", 0, 0)
  k.wash = k:CreateTexture(nil, "HIGHLIGHT")
  k.wash:SetAllPoints()
  k.wash:SetColorTexture(1, 1, 1, 0.12)
  k:SetScript("OnClick", function() local e = S.cur or S.Top() if e then S.Skip(e) end end)
  -- (they walk, they join, the clock runs out: looked at twice a second, only while the card is up)
  f:SetScript("OnUpdate", function(self, dt)
    self.t = (self.t or 0) + (dt or 0)
    if self.t < S.TICK then return end
    self.t = 0
    S.PaintTicket()
  end)
  f:Hide()
  return f
end
--- beside the open trade window (its other side when there is no room), else where you dragged it
function S.PlaceTicket(f)
  if f.dragging then return end
  local p, rp, x, y
  local T = rawget(_G, "TradeFrame")
  if S.open and T and T.IsShown and T:IsShown() then
    local us = UIParent:GetEffectiveScale() or 1
    local k = (T:GetEffectiveScale() or 1) / us
    local l, r, t = T:GetLeft(), T:GetRight(), T:GetTop()
    if type(l) == "number" and type(r) == "number" and type(t) == "number" then
      x, y = r * k + 6, t * k - 60
      if x + S.W > (UIParent:GetWidth() or 0) then x = l * k - S.W - 6 end
      p, rp = "TOPLEFT", "BOTTOMLEFT"
    end
  end
  if not p then
    local pos = S.DB().pos
    if type(pos) == "table" and pos[1] then p, rp, x, y = pos[1], pos[2], pos[3], pos[4] else p, rp, x, y = "CENTER", "CENTER", 0, -160 end
  end
  local at = ("%s %s %.1f %.1f"):format(p, tostring(rp), x or 0, y or 0)
  if f.at == at then return end
  f.at = at
  f:ClearAllPoints()
  f:SetPoint(p, UIParent, rp, x, y)
end
function S.HideTicket() if S.ticket and S.ticket:IsShown() and not fighting() then S.ticket:Hide() end end

function S.PaintTicket()
  if fighting() then return end
  local e = S.running and S.DB().ticket ~= false and (S.cur or S.Top()) or nil
  if not e then S.HideTicket() return end
  local f, s, o = S.BuildTicket(), S.Step(), S.Order(e)
  S.PlaceTicket(f)
  S.Fit(f.name, S.First(e), { 13, 12 }, 96)
  S.Fit(f.what, o and S.Short(o.spell) or #e.orders > 0 and "done" or "", { 11, 10, 9 }, S.W - 43 - (f.name:GetStringWidth() or 0))
  local at = 0
  for i, key in ipairs(S.PATH) do if key == s.at then at = i end end
  if s.key == "window" or s.key == "replace" then at = 5 end
  for i, t in ipairs(f.seg) do paint(t, i < at and "good" or i == at and "gold" or "hair") end
  local b = f.go
  S.Fit(b.word, s.word, { 13, 12, 11, 10, 9 }, S.W - 28)
  b.id = not s.wait and S.ID(s) or nil
  paint(b.bg, s.wait and "field" or "gold", 1)
  ink(b.word, s.wait and "muted" or "frame")
  local macro = s.macro or ""
  if b.macro ~= macro then
    b.macro = macro
    b:SetAttribute("*type1", macro ~= "" and "macro" or nil)
    b:SetAttribute("*macrotext1", macro ~= "" and macro or nil)
  end
  f.hint:SetText(S.Said() or s.hint or "")
  local after
  for _, x in ipairs(S.Sorted()) do if x ~= e and S.Can(x) then after = x break end end
  S.Fit(f.next, after and ("Next: " .. S.First(after)) or "Nobody after this one", { 10 }, S.W - 66)
  if not f:IsShown() then f:Show() end
end
