-- BiSTools / Tools / OptionsPage.lua - BiS>OS in the game's own options (Esc > Options > AddOns), 25 Dec 2026.
--
-- Arn: "we also have an options something in the options in the in the game menu that we've never taken a look at, you could use the painted
-- pictures". It was a line of words and a small button on grey. Now: the phone itself, locked, with the time on it, and three keys.
-- NO SETTING STANDS HERE: they are all in the phone, once (Tools/PhoneSettings.lua). The kit (Settings.lua `whole`) gives us the whole page.
--
-- THE SIZE IS THE GAME'S: the panel is as big as the client makes it, so everything is worked out from the page's own width and height.
-- The pictures: Media/OSPhone.blp (dev/osicon.py) and the road out of focus, which the phone has anyway.
local _, NS = ...
local T = NS.T
local O = {}
NS.OptionsPage = O

O.PAD, O.PHONE, O.GAP = 24, 320, 28                     -- (room at the rim; the phone is never wider than this; between it and the words)
O.KEY = { w = 250, h = 40, gap = 10 }
O.ROAD = 0.6250                                          -- (the painting's true shape, w / h: its file is square-ish, like every wallpaper's)
O.MEDIA = "Interface\\AddOns\\BiSTools\\Media\\"
-- the three doors: what stands on the key, what it is for, what it does
O.KEYS = {
  { word = "Open the phone", hint = "or left-click the button at your minimap", main = true, fn = function() return NS.Hub.OpenPhone(true) end },
  { word = "Settings", hint = "every one of them, or right-click that button", fn = function() return NS.Hub.ToggleOptions(true) end },
  { word = "Get apps", hint = "what fits you, and all there is", fn = function() return NS.Hub.OpenStore() end },
}

local function words(f, size, r, g, b)
  local s = f:CreateFontString(nil, "OVERLAY")
  s:SetFont(STANDARD_TEXT_FONT, size, "")
  s:SetTextColor(r, g, b, 1)
  s:SetJustifyH("LEFT")
  return s
end

--- A key: a round ground that lights up under the mouse, its word, what it is for beside it.
local function key(f, k)
  local b = CreateFrame("Button", nil, f)
  b:SetSize(O.KEY.w, O.KEY.h)
  local D = BiSTheme and BiSTheme.Deck
  local function ground(layer, r, g, bl, a)
    local x = D and D.Rounded and D.Rounded(b, layer, 12) or b:CreateTexture(nil, layer)
    if not (D and D.Rounded) then x:SetAllPoints() end
    x:SetColorTexture(r, g, bl, a)
    return x
  end
  if k.main then ground("BACKGROUND", 0.55, 0.32, 0.87, 1) else ground("BACKGROUND", 1, 1, 1, 0.14) end   -- art: BiS purple, a pane of glass
  b.lit = ground("BORDER", 1, 1, 1, 0.16)
  b.lit:Hide()
  b.word = words(b, 16, 1, 1, 1)
  b.word:SetPoint("CENTER")
  b.word:SetText(k.word)
  b.hint = words(f, 11, 0.86, 0.80, 0.94)
  b.hint:SetPoint("TOPLEFT", b, "BOTTOMLEFT", 2, -4)
  b.hint:SetText(k.hint)
  b:SetScript("OnEnter", function() b.lit:Show() end)
  b:SetScript("OnLeave", function() b.lit:Hide() end)
  -- the game's panel first, so the phone does not open behind it
  b:SetScript("OnClick", function() if BiSTheme.CloseSettingsPanel then BiSTheme.CloseSettingsPanel() end k.fn() end)
  return b
end

--- Drawn once (the kit calls it when the page is first shown).
function O.Build(f)
  O.f = f
  f.ground = f:CreateTexture(nil, "BACKGROUND")
  f.ground:SetAllPoints()
  f.ground:SetTexture(O.MEDIA .. "Walls\\road-glass")
  f.phone = f:CreateTexture(nil, "ARTWORK")
  f.phone:SetTexture(O.MEDIA .. "OSPhone")
  f.day = words(f, 13, 1, 1, 1)
  f.day:SetJustifyH("CENTER")
  f.time = words(f, 60, 1, 1, 1)
  f.time:SetJustifyH("CENTER")
  f.name = words(f, 40, 1, 1, 1)
  f.name:SetText(T.text("accent", "BiS>") .. "OS")
  f.line = words(f, 15, 1, 1, 1)
  f.line:SetText("The phone in your game.")
  f.what = words(f, 12, 0.86, 0.80, 0.94)
  f.keys = {}
  for i, k in ipairs(O.KEYS) do f.keys[i] = key(f, k) end
  f:HookScript("OnSizeChanged", function() O.Lay(f) end)
end

--- Where everything stands in a page of this size.
function O.Lay(f)
  local W, H = f:GetWidth(), f:GetHeight()
  if not (W and H) or W < 100 or H < 100 then return false end
  -- the ground covers the page, never stretched: a page wider than the painting shows a band out of its middle
  local band = math.min(1, (H / W) * O.ROAD)
  f.ground:SetTexCoord(0, 1, 0.5 - band / 2, 0.5 + band / 2)
  local ph = math.min(H - 2 * O.PAD, O.PHONE * 2, (W - 2 * O.PAD - O.GAP - O.KEY.w) * 2)
  local pw = ph / 2
  f.phone:SetSize(pw, ph)
  f.phone:ClearAllPoints()
  f.phone:SetPoint("LEFT", f, "LEFT", O.PAD, 0)
  f.day:ClearAllPoints()
  f.day:SetPoint("TOP", f.phone, "TOP", 0, -ph * 0.115)
  f.time:SetFont(STANDARD_TEXT_FONT, math.floor(pw * 0.27), "")
  f.time:ClearAllPoints()
  f.time:SetPoint("TOP", f.day, "BOTTOM", 0, -2)
  local x = O.PAD + pw + O.GAP
  -- name, line, count, then the keys: one block, in the middle of the page's height
  local n, K = #f.keys, O.KEY
  local step = K.h + 4 + 11 + K.gap + 6
  local high = 40 + 8 + 15 + 6 + 12 + 22 + n * step
  local y = -math.max(O.PAD, (H - high) / 2)
  for _, s in ipairs({ { f.name, 48 }, { f.line, 21 }, { f.what, 34 } }) do
    s[1]:ClearAllPoints()
    s[1]:SetPoint("TOPLEFT", f, "TOPLEFT", x, y)
    y = y - s[2]
  end
  for i, b in ipairs(f.keys) do
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", f, "TOPLEFT", x, y - (i - 1) * step)
  end
  return true
end

--- What is true now, every time the page shows.
function O.Paint(f)
  f.time:SetText(date and date("%H:%M") or "")
  f.day:SetText(((date and date("%A, %B %d") or ""):gsub(" 0(%d)$", " %1")))
  f.what:SetText(("%s, %s"):format(tostring(NS.VERSION), NS.Hub.Status()))
  O.Lay(f)
end
