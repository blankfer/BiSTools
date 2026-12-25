-- BiSTools / Tools / Hub.lua
-- The minimap button, the addon's own settings and its page in the game's options. Not a Registry tool: it is how you
-- reach everything, so it cannot be switched off.
--
--   minimap button   left-click  -> the phone, open / close (switched off: it is switched on)
--                    right-click -> every setting, in the phone (Tools/PhoneSettings.lua); again closes them
--                    drag        -> slides around the minimap rim (angle saved)
--   the game's page  Esc > Options > AddOns > BiS>OS: Tools/OptionsPage.lua
--
-- THE OLD WINDOWS ARE GONE (24 Dec 2026, Arn: "there are remnants of the old options window and other old code"): the
-- tools list, the options window and the wide page in the game's options each listed every setting once more. They are
-- in git history; the phone is the one place.
local _, NS = ...
local T = NS.T
local R = NS.Registry
local H = {}
NS.Hub = H

-- ---------------------------------------------------------------- db
function H.DB()
  local db = NS.DB()
  db.hub = db.hub or {}
  local h = db.hub
  if h.angle == nil then h.angle = 225 end
  if h.minimap == nil then h.minimap = true end
  return h
end

-- ---------------------------------------------------------------- minimap
-- Hand-rolled, no LibDBIcon: a 31 px round button riding the minimap rim at
-- db.hub.angle degrees (0 = east, counter-clockwise), like every other minimap
-- button the raid already has. Drag it and the angle follows the cursor.
--- THE RING IS MEASURED (14 Oct, Arn's cousin: "the minimap buttons are appearing on the inside of the
--- minimap"). 80 is right for a 140 px minimap only; Forever's is wider, and minimap addons resize it -
--- the same lesson BiSTheme's shared button learned 19 Sep ("everyone else's buttons are on the
--- outside"). Half the minimap's width plus H.MM_OVER, so the button straddles the edge; 80 when the
--- minimap will not say.
H.MM_OVER, H.MM_RADIUS = 10, 80
function H.MinimapRadius()
  local mm = _G.Minimap
  local ok, w = pcall(function() return mm and mm:GetWidth() end)
  if ok and type(w) == "number" and w > 0 then return w / 2 + H.MM_OVER end
  return H.MM_RADIUS
end

function H.MinimapPos(angle)
  local r = H.MinimapRadius()
  local a = math.rad(angle or 225)
  return math.cos(a) * r, math.sin(a) * r
end

function H.PlaceMinimap()
  local b = H.mm
  if not b then return end
  local x, y = H.MinimapPos(H.DB().angle)
  b:ClearAllPoints()
  b:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

function H.DragMinimap()
  -- angle from the minimap centre to the cursor, in the minimap's own scale
  local mx, my = Minimap:GetCenter()
  local cx, cy = GetCursorPosition()
  local scale = Minimap:GetEffectiveScale()
  cx, cy = cx / scale, cy / scale
  local angle = math.deg(math.atan2(cy - my, cx - mx))
  H.DB().angle = angle
  H.PlaceMinimap()
end

function H.BuildMinimap()
  if H.mm or not Minimap then return H.mm end
  local b = CreateFrame("Button", "BiSToolsMinimap", Minimap)
  H.mm = b
  b:SetSize(31, 31)
  b:SetFrameStrata("MEDIUM")
  b:SetFrameLevel(8)
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  b:RegisterForDrag("LeftButton")
  -- ARTWORK, like LibDBIcon's icon: BACKGROUND is where a minimap button keeps its dark backing disc,
  -- and minimap skinners dim or restyle that layer - an icon left there was taken for the backing
  local icon = b:CreateTexture(nil, "ARTWORK")
  icon:SetSize(20, 20)                                     -- (round itself: it fills the ring, nothing of it is cut off)
  icon:SetPoint("CENTER", b, "CENTER", 0, 1)
  icon:SetTexture("Interface\\AddOns\\BiSTools\\Media\\OSMini")
  b.icon = icon
  local ring = b:CreateTexture(nil, "OVERLAY")
  ring:SetSize(53, 53)
  ring:SetPoint("TOPLEFT")
  ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  b.ring = ring
  local hl = b:CreateTexture(nil, "HIGHLIGHT")
  hl:SetSize(31, 31) hl:SetPoint("CENTER")
  hl:SetTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
  -- ONE STANDARD for every BiS minimap button (Arn, 7 Nov: "we gotta get everything on the same page"; 23 Dec: "left click opens
  -- and closes app and right click is options"). No shift/ctrl/middle extras.
  b:SetScript("OnClick", function(self, button)
    if button == "RightButton" then H.OpenOptions() else H.OpenPhone() end
    H.UnburyIcon(self)
  end)
  b:SetScript("OnDragStart", function(self) self.dragging = true self:SetScript("OnUpdate", H.DragMinimap) end)
  b:SetScript("OnDragStop", function(self) self.dragging = nil self:SetScript("OnUpdate", nil) end)
  b:SetScript("OnEnter", function(self)
    if not GameTooltip then return end
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddLine(T.text("accent", "BiS>") .. "OS " .. T.text("muted", NS.VERSION))
    GameTooltip:AddLine("left-click  the phone", 1, 1, 1)
    GameTooltip:AddLine("right-click  settings", 1, 1, 1)
    GameTooltip:AddLine("drag  move", 1, 1, 1)
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  H.PlaceMinimap()
  H.ApplyMinimap()
  -- a minimap addon resizes the map AFTER login: the ring follows it
  if Minimap.HookScript then pcall(Minimap.HookScript, Minimap, "OnSizeChanged", function() H.PlaceMinimap() end) end
  return b
end

-- THE ICON WENT DARK AFTER A CLICK (Arn, 12 Oct: "i click the minimap button it goes dark and stays
-- dimmed"). Not ours: EllesmereUI's minimap collector puts a black box behind each button it gathers - a
-- CHILD of the button, pinned one level below it - and its click hook (_RaiseLateFlyoutChildren) lifts
-- EVERY child of the clicked button to DIALOG, so pop-ups show; its own box goes too, over the icon, and
-- nothing puts it back. This button has no children of its own, so whatever is under it is somebody
-- else's backing: a moment after the click (their hook runs after ours) it goes back below the button.
function H.UnburyIcon(b)
  if not (b and b.GetChildren and C_Timer and C_Timer.After) then return false end
  C_Timer.After(0, function()
    local level = (b.GetFrameLevel and b:GetFrameLevel()) or 1
    local strata = b.GetFrameStrata and b:GetFrameStrata()
    -- somebody else's child can be a frame the client locks away: the method LOOKUP is refused too, so it goes
    -- inside the pcall with the call
    for _, child in ipairs({ b:GetChildren() }) do
      if strata then pcall(function() child:SetFrameStrata(strata) end) end
      pcall(function() child:SetFrameLevel(math.max(0, level - 1)) end)
    end
  end)
  return true
end

function H.ApplyMinimap()
  if not H.mm then return end
  if H.DB().minimap == false then H.mm:Hide() else H.mm:Show() end
end

-- ---------------------------------------------------------------- the phone
--- Open / close the phone; one that is switched off comes on. (The key in Key Bindings runs the same: BiSTools_ToggleDeck.)
--- `want` = open, never close (a key that says "Open the phone").
function H.OpenPhone(want)
  if not (NS.DeckPages and BiSTheme and BiSTheme.Deck) then return H.NoPhone() end
  local f = BiSTheme.Deck.frame
  if want and f and f:IsShown() then return true end
  BiSTools_ToggleDeck()
  return true
end
--- The phone with its store in front, on the list of what fits you.
function H.OpenStore()
  local D = BiSTheme and BiSTheme.Deck
  if not (D and D.StoreOpen) then return H.NoPhone() end
  if not H.OpenPhone(true) then return false end
  return D.StoreOpen(nil, 1) and true or false
end
function H.NoPhone()
  NS.Print("the phone did not load - is BiSTools whole? Install it again. /bist help lists the commands")
  return false
end

-- ---------------------------------------------------------------- settings
--- The addon's own settings (the phone puts its own switch before them: DP.OwnOptions).
function H.OwnOptions()
  return {
    { kind = "toggle", label = "minimap button", help = "Show the BiS>OS button on the minimap. Off hides it; /bist still opens the phone.", get = function() return H.DB().minimap ~= false end,
      set = function(_, on) H.DB().minimap = on and true or false H.ApplyMinimap() end },
    { kind = "toggle", label = "BiS channel (/biscomm)", help = "Lets BiS addons talk to each other's copies in your group and guild (rivals the guild shares). Off: you hear nothing and say nothing.", get = function() local l = _G.LibBiSComm return l and l:Enabled() end,
      set = function(_, on) local l = _G.LibBiSComm if l then l:SetEnabled(on and true or false) end end },
  }
end

--- Every tool's windows back where they first stood. It MOVES them and opens none (it used to pop up five).
function H.ResetPositions()
  for key, tool in R:Each() do
    if tool.OnReset and R:Enabled(key) then tool:OnReset(R:DBFor(tool)) end
  end
end
--- (Settings > Reset, 25 Dec 2026: with the other things to put back.)
do
  local D = BiSTheme and BiSTheme.Deck
  if D and D.ResetAdd then
    D.ResetAdd({ key = "windows", name = "Windows", about = "Where they first stood", fn = H.ResetPositions, tip = "Every BiS>OS window back in its place, if one was dragged out of reach. It opens none of them." })
  end
end

--- Every setting: in the phone (Arn, 22 Dec: "build the tiles one in the phone"; Tools/PhoneSettings.lua). `want` = open, never
--- close; `key` = that tool's page.
function H.ToggleOptions(want, key)
  local DP = NS.DeckPages
  local did = DP and DP.OpenSettings and DP.OpenSettings(key, want)
  if not did then return H.NoPhone() end
  return did
end
--- The minimap's right-click: a toggle (Arn, 7 Nov: "when i right click the minimap again it should close that").
function H.OpenOptions() return H.ToggleOptions() end

-- ---------------------------------------------------------------- the BiS> page
-- "BiS>OS" under the game's own AddOns options (Libs\BiSTheme\Settings.lua; Arn, 7 Nov: "they'll just see BiS> ... click into
-- that add-on"): what is on, and one button to the settings in the phone.

--- What is on, in a few words (the BiS> front page shows it): "3 of 15 tools on".
function H.Status()
  local on, all = 0, 0
  for key in R:Each() do
    all = all + 1
    if R:Enabled(key) then on = on + 1 end
  end
  return ("%d of %d tools on"):format(on, all)
end

function H.RegisterSettings()
  if not (BiSTheme and BiSTheme.SettingsPage) then return nil end
  return BiSTheme.SettingsPage("BiSTools", {
    title = "OS", name = NS.NAME,
    whole = NS.OptionsPage and NS.OptionsPage.Build, refresh = NS.OptionsPage and NS.OptionsPage.Paint,
    about = "Everything is in the phone: its apps, and every setting. Left-click the minimap button for the phone, "
      .. "right-click it for the settings, or press the button up here.",
    status = H.Status,
    open = { label = "the settings", func = function() H.ToggleOptions(true) end },
    api = { name = "BiSToolsAPI", about = "party list, rivals, the ride clock and the Codex, read-only (API.lua, version "
      .. tostring(rawget(_G, "BiSToolsAPI") and BiSToolsAPI.version or "?") .. ")" },
  })
end

-- ---------------------------------------------------------------- boot
-- at login, after every tool registered (this file is last in the TOC)
H.frame = CreateFrame("Frame")
H.frame:RegisterEvent("PLAYER_LOGIN")
H.frame:SetScript("OnEvent", function()
  H.BuildMinimap()
  pcall(H.RegisterSettings)            -- an older client without the game's panel: nil, the minimap button still works
end)

-- /bist = the phone; /bist options = its settings; /bist minimap = the button on / off
NS.HubSlash = function(cmd)
  if cmd == "options" or cmd == "opt" or cmd == "config" then H.ToggleOptions() return true end
  if cmd == "" or cmd == "phone" or cmd == "hub" or cmd == "tools" or cmd == "show" then H.OpenPhone() return true end
  if cmd == "minimap" then H.DB().minimap = not (H.DB().minimap ~= false) H.ApplyMinimap()
    NS.Print("minimap button %s", H.DB().minimap and T.text("good", "on") or T.text("warn", "off")) return true end
  return false
end
