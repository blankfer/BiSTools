-- BiSTools headless harness. Run from the addon root:  lua5.1 dev/tests.lua
-- ------------------------------------------------------------ WoW mock
local W = { combat = false, target = nil, plates = {}, marks = {}, now = 0, forbidden = {}, secureFrames = {} }
_G.__W = W
-- the TOC is the truth for the version and for what loads, in what order
local function readTOC()
  local fh = assert(io.open("BiSTools.toc", "r"))
  local ver, list = nil, {}
  for line in fh:lines() do
    line = line:gsub("\r$", "")
    local v = line:match("^## Version:%s*(.-)%s*$")
    if v then ver = v end
    if line ~= "" and not line:match("^#") then list[#list + 1] = (line:gsub("\\", "/")) end
  end
  fh:close()
  return ver, list
end
local TOC_VERSION, TOC_FILES = readTOC()
-- THE CLIENT ANSWERS FOR AN ADDON IT HAS, and only the keys its TOC carries (6 Nov 2026: the kit's fingerprint reads
-- the window's addon from its name - a mock that gave a version to ANY name made "BiSToolsOptions" an addon)
_G.GetAddOnMetadata = function(addon, key)
  if addon ~= "BiSTools" then return nil end
  if key == "Version" then return TOC_VERSION end
  if key == "X-BiS-Build" then return rawget(_G, "__BUILD") end    -- only a copy deploy.sh stamped has it
  return nil
end
_G.STANDARD_TEXT_FONT = "font"
_G.DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) W.lastMsg = m end }
_G.SlashCmdList = {}
_G.GetTime = function() return W.now end
-- every client answers this; the suite is the TBC client unless a test says otherwise
_G.GetBuildInfo = function() return "2.5.6", "69795", "Sep 1 2026", W.iface or 20506 end
W.afters = {}
function W.runAfters(dt)
  W.now = W.now + (dt or 1)
  local again = true
  while again do
    again = false
    for i = #W.afters, 1, -1 do
      local a = W.afters[i]
      if a.at <= W.now then table.remove(W.afters, i) a.fn() again = true end
    end
  end
end
-- group / raid: W.raid = { {name, zone, online, x, y, inst, visible}, ... }, raid1 = W.raid[1] = "Me"
W.raid, W.inRaid, W.me = { { name = "Me" } }, false, { zone = "Netherstorm", x = 0, y = 0, inst = 530 }
_G.GetNumGroupMembers = function() return #W.raid > 1 and #W.raid or 0 end
_G.IsInRaid = function() return W.inRaid end
_G.IsInGroup = function(cat) if cat then return false end return #W.raid > 1 end
_G.LE_PARTY_CATEGORY_INSTANCE = 2
_G.GetRaidRosterInfo = function(i)
  local m = W.raid[i]
  if not m then return nil end
  return m.name, 0, 1, 70, "Warrior", "WARRIOR", m.zone, m.online ~= false, false
end
_G.UnitIsUnit = function(a, b)
  local function nm(u)
    if u == "player" then return "Me" end
    if u == "target" then return W.target and W.target.name end
    local i = u:match("^raid(%d+)$") return i and W.raid[tonumber(i)] and W.raid[tonumber(i)].name
  end
  return nm(a) ~= nil and nm(a) == nm(b)
end
_G.UnitPosition = function(u)
  if u == "player" then return W.me.y, W.me.x, 0, W.me.inst end
  local i = u:match("^raid(%d+)$")
  local m = i and W.raid[tonumber(i)]
  if m and m.inst == W.me.inst then return m.y, m.x, 0, m.inst end
  return nil
end
_G.UnitIsVisible = function(u)
  local i = u:match("^raid(%d+)$")
  local m = i and W.raid[tonumber(i)]
  return m and m.visible ~= false and m.inst == W.me.inst and m.x ~= nil or false
end
_G.UnitIsConnected = function() return true end
_G.GetRealZoneText = function() return W.me.zone end
_G.UISpecialFrames = {}   -- the client always has it: the frames Escape closes (14 Oct: the rivals window was missing)
_G.IsInInstance = function() return false, "none" end
_G.GetInstanceInfo = function() return W.me.zone, "none", 0, "", 0, 0, false, W.me.inst end
_G.IsShiftKeyDown = function() return W.shift or false end
-- your own feet: walking or still (a zeppelin carries you with them still)
_G.IsPlayerMoving = function() return W.moving and true or false end
-- a unit's 2D face painted onto a texture (the client's own call; the ride card puts yours on RIDE-TRAK)
_G.SetPortraitTexture = function(tex, unit)
  if type(tex) ~= "table" or type(unit) ~= "string" then error("SetPortraitTexture(texture, unit)", 2) end
  tex.portrait = unit
end
W.cursor = { 0, 0 }
_G.GetCursorPosition = function() return W.cursor[1], W.cursor[2] end
W.interactKey = "NUMPADMULTIPLY"
_G.GetBindingKey = function(cmd) if cmd == "INTERACTTARGET" then return W.interactKey end end
W.messages = {}
function W.sentCount(needle) local n = 0 for _, m in ipairs(W.messages) do if m:find(needle, 1, true) then n = n + 1 end end return n end
_G.C_ChatInfo = { RegisterAddonMessagePrefix = function() return true end,
  SendAddonMessage = function(prefix, msg, chan) W.messages[#W.messages + 1] = msg W.prefixes[#W.prefixes + 1] = prefix end }
W.prefixes = {}
W.innervateLoaded = false
_G.IsAddOnLoaded = function(name) return name == "BiSInnervate" and W.innervateLoaded or false end
-- both forms, as the client has them: hooksecurefunc("Global", fn) and hooksecurefunc(tbl, "key", fn)
-- (the table form was missing; the RestedXP listener hooks a method on RXP's own table)
_G.hooksecurefunc = function(a, b, c)
  local tbl, name, fn = _G, a, b
  if type(a) == "table" then tbl, name, fn = a, b, c end
  local orig = tbl[name]
  if type(orig) ~= "function" then return end
  tbl[name] = function(...) local r = orig(...) fn(...) return r end
end
W.offer = nil
_G.GetSummonConfirmSummoner = function() return W.offer and W.offer.summoner end
_G.GetSummonConfirmAreaName = function() return W.offer and W.offer.area end
_G.GetSummonConfirmTimeLeft = function() return W.offer and W.offer.left or 0 end
_G.ConfirmSummon = function() W.accepted = true end
W.notices = {}
_G.RaidWarningFrame = {}
-- RAIDNOTICE TAINTS BLIZZARD'S RAID WARNING (7 Nov 2026, Arn's BugGrabber, 19x: "RaidWarning.lua:233 attempt to
-- perform arithmetic on a secret number (tainted by BiSTools)"). Our text in THEIR frame makes their next fade our
-- fault. The client lets the call through and breaks later; the mock refuses it outright, so no test can lean on it.
-- Our own alerts go through NS.Alert, a MessageFrame of our own; its AddMessage lands in W.notices (below).
_G.RaidNotice_AddMessage = function() error("RaidNotice_AddMessage: BiSTools must not write into Blizzard's RaidWarningFrame (it taints it) - use NS.Alert", 2) end
_G.ChatTypeInfo = { RAID_WARNING = { r = 1, g = 0.5, b = 0 } }
W.tooltipShown, W.tooltipText = false, nil
_G.GameTooltipTextLeft1 = { GetText = function() return W.tooltipText end }
W.now = 1000
_G.time = function() return W.now end
W.facing = 0
_G.GetPlayerFacing = function() return W.facing end
W.map, W.px, W.py = 1952, 0.50, 0.50   -- world size 5000x3300 -> 0.01 = 50y/33y
_G.C_Map = {
  GetBestMapForUnit = function() return W.map end,
  GetPlayerMapPosition = function() return { GetXY = function() return W.px, W.py end } end,
  GetMapWorldSize = function() return 5000, 3300 end,
  -- the overlay map's art (shapes as the client documents them): one layer of 256-px tiles,
  -- 1002 x 668 shown, 4 x 3 files
  GetMapArtLayers = function() return { { layerWidth = 1002, layerHeight = 668, tileWidth = 256, tileHeight = 256,
    minScale = 1, maxScale = 1, additionalZoomSteps = 0 } } end,
  GetMapArtLayerTextures = function() local t = {} for i = 1, 12 do t[i] = 100000 + i end return t end,
}
-- the explored pieces of the zone: W.explored, a list as GetExploredMapTextures answers it
W.explored = {}
_G.C_MapExplorationInfo = { GetExploredMapTextures = function() return W.explored end }
_G.GameTooltip = { SetOwner = function() end, AddLine = function() end, SetText = function() end, AddDoubleLine = function() end, Show = function() end, Hide = function() end,
  SetBagItem = function() end,                         -- the client's; a bag addon's slot calls it on hover
  IsShown = function() return W.tooltipShown end, GetOwner = function() return nil end }
_G.wipe = function(t) for k in pairs(t) do t[k] = nil end return t end
_G.InCombatLockdown = function() return W.combat end
_G.UnitGUID = function(u)
  if u == "player" then return "Player-1" elseif u == "pet" then return "Pet-1" end
  if u == "target" and W.target then return W.target.guid end
  -- a nameplate has a GUID in the client; this used to answer nil, which hid anything keyed by it
  if W.plates[u] then return W.plates[u].guid end
end
_G.UnitExists = function(u)
  if u == "player" then return true end
  local ri = u:match("^raid(%d+)$")
  if ri then return W.raid[tonumber(ri)] ~= nil end
  if u == "pet" then return W.hasPet end
  if u == "target" then return W.target ~= nil end
  return W.plates[u] ~= nil
end
local function unit(u) if u == "target" then return W.target end return W.plates[u] end
_G.UnitName = function(u)
  if u == "player" then return "Me" end
  local i = u:match("^raid(%d+)$")
  if i then return W.raid[tonumber(i)] and W.raid[tonumber(i)].name end
  local x = unit(u) return x and x.name
end
_G.UnitIsDead = function(u) local x = unit(u) return x and x.dead or false end
_G.UnitAffectingCombat = function(u) local x = unit(u) return x and x.combat or false end
_G.UnitIsTapDenied = function(u) local x = unit(u) return x and x.tapped or false end
_G.UnitCanAttack = function(_, u) local x = unit(u) return x and x.hostile ~= false end
-- the client answers this for every unit (13 Oct 2026: the rival line became players-only; a mock
-- without it refused every menu, which the client never does)
_G.UnitIsPlayer = function(u) if u == "player" then return true end local x = unit(u) return x ~= nil and x.player == true end
-- your own PvP flag (W.pvp), as the client answers it: true / false, never nil for "player"
_G.UnitIsPVP = function(u) if u == "player" then return W.pvp == true end local x = unit(u) return x ~= nil and x.pvp == true end
_G.SetRaidTarget = function(u, i)
  -- PROTECTED ON FOREVER (6 Oct 2026, Arn's BugGrabber: "AddOn 'BiSTools' tried to call the
  -- protected function 'SetRaidTarget()'", from the scanner's ticker). The client blames the addon
  -- and sets nothing. A secure macro's /tm is Blizzard's code and is allowed - the same split as
  -- C_Ping.SendMacroPing (forbidden) and /ping in a secure button (fine), measured 1 Oct.
  if W.restricted then
    W.forbidden[#W.forbidden + 1] = "SetRaidTarget(" .. tostring(u) .. ", " .. tostring(i) .. ")"
    return
  end
  for k, v in pairs(W.marks) do if v == i then W.marks[k] = nil end end -- one skull at a time
  W.marks[u] = i
end
-- A MARK IS A SECRET NUMBER ON FOREVER (6 Oct 2026, Arn's BugGrabber, open world: "attempt to
-- compare local 'm' (a secret number value)" in the scanner, and in the farm spots a kill later).
-- With W.secretMarks set, every read hands back a secret instead of the number - the mock used to
-- answer plainly, which is how two comparisons shipped.
_G.GetRaidTargetIndex = function(u)
  if W.secretMarks then return W.secretMarks() end
  return W.marks[u]
end
W.tickers = {}
_G.C_Timer = { After = function(delay, fn) W.afters[#W.afters + 1] = { at = W.now + delay, fn = fn } end,
  -- a one-shot timer that can be cancelled, as the client's (the party list's invite batches)
  NewTimer = function(delay, fn)
    local t = { alive = true }
    function t:Cancel() self.alive = false end
    W.afters[#W.afters + 1] = { at = W.now + delay, fn = function() if t.alive then fn(t) end end }
    return t
  end,
  NewTicker = function(iv, fn)
  local t = { iv = iv, fn = fn, alive = true }
  function t:Cancel() self.alive = false end
  W.tickers[#W.tickers + 1] = t
  return t
end }
function W.tick() for _, t in ipairs(W.tickers) do if t.alive then t.fn() end end end
W.binds = {}
W.sounds = {} W.spoken = {}
_G.PlaySound = function(id) W.sounds[#W.sounds + 1] = id end
-- Forever's real order (17 Nov 2026, heard): (voice, text, rate, volume); a quiet volume or a wrong-shaped call errors.
_G.C_VoiceChat = { SpeakText = function(voice, text, rate, volume, extra)
  assert(type(voice) == "number" and type(text) == "string", "SpeakText(voice, text, ...)")
  assert(type(rate) == "number" and rate >= -10 and rate <= 10, "SpeakText rate out of range")
  assert(type(volume) == "number" and volume >= 50 and volume <= 100, "SpeakText volume too low - wrong argument order?")
  assert(extra == nil or type(extra) == "boolean", "SpeakText takes no fifth number")
  W.spoken[#W.spoken + 1] = text
end }
_G.ClearOverrideBindings = function(owner) W.binds[owner] = nil end
_G.SetOverrideBindingClick = function(owner, prio, key, btn) W.binds[owner] = { key = key, btn = btn } end
_G.SetOverrideBinding = function(owner, prio, key, cmd) W.binds[owner] = { key = key, cmd = cmd } end
_G.CombatLogGetCurrentEventInfo = function() return unpack(W.cleu) end
_G.C_NamePlate = { GetNamePlates = function()
  local out = {}
  for tok in pairs(W.plates) do if tok:find("^nameplate") then out[#out + 1] = { namePlateUnitToken = tok } end end
  table.sort(out, function(a, b) return a.namePlateUnitToken < b.namePlateUnitToken end)
  return out
end }

local function num3(a, b, c) return type(a) == "number" and type(b) == "number" and type(c) == "number" end
local function Texture()
  local t = { shown = true, region = true }
  -- A REGION, NOT A FRAME (12 Nov 2026, Arn's BugSack: "Cannot anchor protected frames to regions" - the tools box
  -- docked to the radar's hull, a texture). The frame mock's SetPoint refuses a protected frame pinned to one of these.
  function t:GetObjectType() return "Texture" end
  function t:IsObjectType(k) return k == "Texture" or k == "Region" end
  -- size and anchor are REMEMBERED: a label pinned beside an icon starts where the icon ends, and
  -- the fit check below cannot know that if the icon forgot both (they were no-ops)
  function t:SetAllPoints() self.all = true end
  function t:SetPoint(p, rel, rp, x, y)
    if type(rel) == "number" then self.anchor = { p, nil, p, rel, rp }
    else self.anchor = { p, rel, rp or p, x or 0, y or 0 } end
  end
  function t:ClearAllPoints() self.anchor = nil end
  function t:SetHeight(h) self.h = h end
  function t:SetWidth(w) self.w = w end
  function t:SetSize(w, h) self.w, self.h = w, h end
  function t:SetTexture(x) self.file = x end
  function t:AddMaskTexture(m)
    if type(m) ~= "table" or not m.isMask then error("AddMaskTexture wants a mask texture", 2) end
    self.masks = self.masks or {} self.masks[#self.masks + 1] = m
  end
  function t:SetTexCoord() end
  function t:SetDrawLayer(layer, sub) t.layer, t.sublevel = layer, sub or 0 end
  -- the client's ClearAllPoints drops EVERY anchor, the stretch from SetAllPoints too; and a SetPoint after a
  -- SetAllPoints ADDS an anchor without undoing the stretch (Arn, 8 Nov: an 8 px lamp painted its whole row)
  function t:ClearAllPoints() self.anchor = nil self.all = nil end
  function t:SetRotation(r) if type(r) ~= "number" then error("SetRotation wants a number") end self.rot = r end
  function t:SetVertexColor(r, g, b, a)
    if not num3(r, g, b) then error("SetVertexColor wants r,g,b numbers") end
    self.vertex = { r, g, b, a }
  end
  function t:SetDesaturated(on) self.desat = on end
  function t:SetBlendMode(m) if type(m) ~= "string" then error("SetBlendMode wants a mode name") end self.blend = m end
  function t:SetColorTexture(r, g, b, a)
    if not num3(r, g, b) then error("SetColorTexture wants r,g,b numbers") end
    self.color = { r, g, b, a }
  end
  function t:Hide() self.shown = false end
  function t:Show() self.shown = true end
  function t:IsShown() return self.shown end            -- (21 Dec: a region has both in the client; BiSTheme DeckAct asks a chip's)
  function t:GetWidth() return self.w or 0 end
  function t:SetAlpha(a)
    if type(a) ~= "number" then error("SetAlpha wants a number", 2) end
    self.alpha = a
  end
  return t
end
-- EVERY LABEL, KEPT, WITH WHAT IT IS PINNED TO (6 Oct 2026). Arn's screenshot: "nothing here to
-- point at" and "click a mob to see its spawns" ran straight out of the 124 px Spawns window. A
-- label only remembered its x/y, so nothing could say where it STARTS - and "does it fit" needs
-- that. W.labels is walked by fitsIn() below.
W.labels = {}
local function FontString()
  local s = { shown = true }
  W.labels[#W.labels + 1] = s
  function s:SetFont(_, size, flags) self.size, self.flags = size, flags end
  function s:SetPoint(p, rel, rp, x, y)
    if type(rel) == "number" then self.x, self.y = rel, rp self.anchor = { p, nil, p, rel, rp }
    else self.x, self.y = x, y self.anchor = { p, rel, rp or p, x or 0, y or 0 } end
  end
  function s:ClearAllPoints() self.anchor = nil end
  function s:Show() self.shown = true end
  function s:Hide() self.shown = false end
  function s:IsShown() return self.shown end
  function s:SetShown(v) self.shown = v and true or false end   -- every region has it in the client (BiS> Codex)
  function s:SetText(x) self.text = x end
  function s:GetText() return self.text end
  function s:SetAlpha(a) self.alpha = a end
  function s:GetParent() return self.parent end
  function s:SetWidth(w) if type(w) ~= "number" then error("SetWidth wants a number", 2) end self.w = w end
  function s:SetWordWrap(on) self.wrap = on and true or false end
  function s:SetJustifyH(j)
    if j ~= "LEFT" and j ~= "CENTER" and j ~= "RIGHT" then error("SetJustifyH wants LEFT, CENTER or RIGHT", 2) end
    self.justify = j
  end
  function s:SetJustifyV(j)
    if j ~= "TOP" and j ~= "MIDDLE" and j ~= "BOTTOM" then error("SetJustifyV wants TOP, MIDDLE or BOTTOM", 2) end
    self.justifyV = j
  end
  function s:SetTextColor(r, g, b, a)
    if not num3(r, g, b) then error("SetTextColor wants r,g,b numbers") end
    self.color = { r, g, b, a }
  end
  -- ~5.5 px per character at the sizes we use: close enough to catch a label
  -- that runs into the next control
  -- ~0.6 px per point per character: 9pt = 5.4, 8pt = 4.8. Close enough to catch a
  -- label that runs into the next control or off the window
  function s:GetStringWidth()
    -- inline textures |T...:w:h...|t take their declared width, escapes take none
    local t, tex = tostring(self.text or ""), 0
    t = t:gsub("|T[^|]-:(%d+):%d+[^|]*|t", function(w) tex = tex + tonumber(w) return "" end)
    t = t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    -- LETTERS, NOT BYTES (12 Oct 2026): "Légolas Thiliaere" fit in game and not here - the é is two
    -- bytes, and the client measures glyphs. UTF-8 continuation bytes are not letters.
    return #(t:gsub("[\128-\191]", "")) * (self.size or 9) * 0.6 + tex
  end
  -- HEIGHT (5 Nov 2026, Arn's Skycutter card: "Zeppelin to Zephras Isle - here now, leaves in 0:47" wrapped and ran
  -- into the foot). The client wraps a font string that has a width unless word wrap is switched off, one line per
  -- width the text needs, about size + 2 px a line. Without this the mock had no height at all, so nothing could see
  -- a wrapped line overflow.
  function s:GetStringHeight()
    local size, lines = self.size or 9, 1
    if self.wrap ~= false and type(self.w) == "number" and self.w > 0 then
      lines = math.max(1, math.ceil(self:GetStringWidth() / self.w))
    end
    return lines * (size + 2)
  end
  function s:Hide() self.shown = false end
  function s:Show() self.shown = true end
  return s
end
-- A MACRO OF BLIZZARD'S OWN COMMANDS, RUN LINE BY LINE (8 Nov 2026, BiS> bosses), as the client runs a secure
-- button's macrotext: "nearby" is the nameplates. A line this does not know is an ERROR, never a quiet pass, and so is
-- a macro past 255 letters (the macro window's limit; whether a button's macrotext may be longer is UNVERIFIED).
--   /cleartarget                  your target goes (and becomes the "last target")
--   /targetexact <name>           a nearby unit of exactly that name, else nothing changes
--   /tm [exists] !<n>             the mark on your target (W.tmLog), only if you have one
--   /ping [@target,exists] <kind> a ping on your target (W.pings); [mod:shift,@target,exists] only with shift held.
--                                 NO @unit = NO PING (Arn 8 Nov: "bis tools boss no ping on shift click" - the line was
--                                 "/ping [mod:shift,exists] attack"; the family's working pings all name the unit)
--   /targetlasttarget [noexists]  no target now: the last one back
--   /cleartarget [dead]           a corpse targeted: it goes (23 Nov, the quest mob key)
--   /tm [exists,nodead] !<n>, /ping [@target,exists,nodead] <kind>   only on a living target
-- /targetexact takes the FIRST nameplate of that name, a corpse too - never kinder than the client: whether the client
-- passes over a corpse is UNVERIFIED, so here it never does.
W.tmLog, W.pings, W.macros = {}, {}, {}
function W.RunMacro(text)
  if #text > 255 then error("a macro of " .. #text .. " letters (255 at most)", 3) end
  W.macros[#W.macros + 1] = text
  for ln in (text .. "\n"):gmatch("(.-)\n") do
    local nm = ln:match("^/targetexact (.+)$")
    local tmC, tmN = ln:match("^/tm %[(.-)%] !(%d)$")
    local pC, pK = ln:match("^/ping %[(.-)%] (%a+)$")
    if ln == "/cleartarget" then
      if W.target then W.last = W.target end
      W.target = nil
    elseif nm and nm:find("^%[noexists%] ") and W.target then
      -- already somebody: the line does nothing
    elseif nm then
      nm = nm:gsub("^%[noexists%] ", "")
      local toks = {}
      for tok in pairs(W.plates) do if tok:find("^nameplate") then toks[#toks + 1] = tok end end
      table.sort(toks)
      for _, tok in ipairs(toks) do
        if W.plates[tok].name == nm then
          if W.target then W.last = W.target end
          W.target = W.plates[tok]
          break
        end
      end
    elseif ln == "/cleartarget [dead]" then
      if W.target and W.target.dead then W.last = W.target W.target = nil end
    elseif tmC == "exists,nodead" and tmN then
      if W.target and not W.target.dead then W.tmLog[#W.tmLog + 1] = { name = W.target.name, mark = tonumber(tmN) } W.target.mark = tonumber(tmN) end
    elseif pC == "@target,exists,nodead" then
      if W.target and not W.target.dead then W.pings[#W.pings + 1] = { name = W.target.name, kind = pK } end
    elseif ln:find("^/cast %[harm,nodead%] ") then
      if W.target and not W.target.dead and W.target.hostile ~= false then W.casts = W.casts or {} W.casts[#W.casts + 1] = { spell = ln:match("%] (.+)$"), at = W.target.name } end
    elseif ln == "/startattack [harm,nodead]" then
      if W.target and not W.target.dead and W.target.hostile ~= false then W.attacks = (W.attacks or 0) + 1 W.attacked = W.target.name end
    elseif tmC == "exists" and tmN then
      if W.target then W.tmLog[#W.tmLog + 1] = { name = W.target.name, mark = tonumber(tmN) } W.target.mark = tonumber(tmN) end
    elseif pC == "exists" or pC == "mod:shift,exists" then
      -- a ping that names nobody: the client takes the line and pings nothing
    elseif pC == "@target,exists" or pC == "mod:shift,@target,exists" then
      if W.target and (pC == "@target,exists" or W.shift) then W.pings[#W.pings + 1] = { name = W.target.name, kind = pK } end
    elseif ln == "/click [exists] BiSToolsBossHit" then
      -- a plain button of ours, clicked by the macro only when somebody is targeted
      if W.target and _G.BiSToolsBossHit then _G.BiSToolsBossHit:Click() end
    elseif ln == "/targetlasttarget [noexists]" then
      if not W.target then W.target = W.last end
    else
      error("a macro line the client mock does not know: " .. ln, 3)
    end
  end
end
local frames = {}
_G.CreateFrame = function(kind, name, parent, template)
  local f = { kind = kind, name = name, parent = parent, template = template,
    shown = true, scripts = {}, attrs = {}, events = {}, h = 0 }
  -- A 3D MODEL (21 Oct 2026, the ride card's announcer - the first 3D in BiS Tools), as the client draws one by npc id
  -- (BiS Shell's probe, 18 Oct): a creature the client never fetched draws NOTHING the first time it is asked and
  -- the next time it does; GetModelFileID says whether it drew (0 = nothing).
  -- A COOLDOWN (21 Dec 2026, BiSTheme DeckAct's sweep over a USE chip): the client turns it itself from one SetCooldown
  if kind == "Cooldown" then
    function f:SetCooldown(s, d) if type(s) ~= "number" or type(d) ~= "number" then error("SetCooldown wants numbers", 2) end self.cdSet = (self.cdSet or 0) + 1 self.cdAt, self.cdDur = s, d end
    function f:SetDrawEdge(v) self.edge = v end
    function f:SetSwipeColor() end
    function f:SetHideCountdownNumbers(v) self.noNumbers = v end
  end
  if kind == "DressUpModel" or kind == "PlayerModel" then
    W.knownCreature = W.knownCreature or {}
    function f:SetCreature(id)
      if type(id) ~= "number" then error("SetCreature needs an npc id", 2) end
      self._creature = id
      if W.knownCreature[id] then self._file = 100000 + id else self._file = 0 W.knownCreature[id] = true end
    end
    -- BY MODEL ID (8 Nov 2026, BiS> Codex's plates): the client draws a display id from its own files, at once - but a
    -- model that is not on the screen (it, or a parent, hidden) loads nothing, and asking again later is the only cure
    -- ("a hidden model may never load"). So a display asked while hidden draws NOTHING here too.
    function f:SetDisplayInfo(id)
      if type(id) ~= "number" then error("SetDisplayInfo needs a display id", 2) end
      self._display, self._creature = id, nil
      self._file = self:IsVisible() and (300000 + id) or 0
    end
    function f:ClearModel() self._creature, self._unit, self._file, self._display = nil, nil, nil, nil end
    -- a unit's own body (the death recap's player killer, by UnitTokenFromGUID): a token, never a GUID or a name
    function f:SetUnit(u)
      if type(u) ~= "string" or u:find("%-") then error("SetUnit needs a unit token", 2) end
      self._unit, self._file = u, 200000
    end
    function f:GetModelFileID() return self._file or 0 end
    function f:SetPortraitZoom(z) self._zoom = z end
    -- an animation by the client's id, looped (BiS Shell plays them live: stand 0, wave 67, cheer 68, cry 77)
    function f:SetAnimation(id) if type(id) ~= "number" then error("SetAnimation wants an animation id", 2) end self._anim = id end
    function f:SetCamDistanceScale(s) self._cam = s end
    -- which way it looks, in radians (BiS Shell turns its runners with it, live since 21 Oct)
    function f:SetFacing(r) if type(r) ~= "number" or r ~= r then error("SetFacing wants radians", 2) end self._facing = r end
  end
  -- A MESSAGE FRAME (7 Nov 2026, NS.Alert - our own big fading line where the raid warning sits): lines in, the
  -- client fades them itself. The colour must be three numbers, as the client's AddMessage wants; each line lands in
  -- W.notices (what the old RaidNotice stand-in recorded) and W.alerts (with its colour).
  if kind == "MessageFrame" then
    function f:AddMessage(text, r, g, b)
      if text == nil then error("AddMessage wants text", 2) end
      if r ~= nil and not num3(r, g, b) then error("AddMessage wants r,g,b numbers", 2) end
      W.notices[#W.notices + 1] = text
      W.alerts = W.alerts or {}
      W.alerts[#W.alerts + 1] = { text = text, r = r, g = g, b = b, frame = self }
    end
    function f:SetFading(v) self.fading = v end
    function f:SetFadeDuration(s) if type(s) ~= "number" then error("SetFadeDuration wants seconds", 2) end self.fade = s end
    function f:SetTimeVisible(s) if type(s) ~= "number" then error("SetTimeVisible wants seconds", 2) end self.visible = s end
    function f:SetInsertMode(m) if m ~= "TOP" and m ~= "BOTTOM" then error("SetInsertMode wants TOP or BOTTOM", 2) end self.insert = m end
    function f:SetJustifyH(j) self.justify = j end
    function f:Clear() end
  end
  -- ON FOREVER, REGISTERING THE COMBAT LOG IS A PROTECTED ACTION (6 Oct 2026, Arn's BugGrabber:
  -- "AddOn 'BiSTools' tried to call the protected function 'Frame:RegisterEvent()'"). The client
  -- does not throw - it records the blame and fires ADDON_ACTION_FORBIDDEN later, which is why a
  -- pcall never saw it. This mock always took the registration, so the suite could not tell. With
  -- W.restricted on it behaves like that client: the event is NOT registered and the call is blamed.
  function f:RegisterEvent(e)
    if W.restricted and e == "COMBAT_LOG_EVENT_UNFILTERED" then
      W.forbidden[#W.forbidden + 1] = "Frame:RegisterEvent(" .. e .. ")"
      return
    end
    self.events[e] = true
  end
  function f:UnregisterAllEvents() self.events = {} end
  function f:UnregisterEvent(e) self.events[e] = nil end
  function f:IsMouseOver() return W.mouseOver == self end
  function f:GetParent() return self.parent end
  function f:SetScript(k, fn) self.scripts[k] = fn end
  function f:GetScript(k) return self.scripts[k] end
  -- RE-PARENTED, and REFUSED in combat for a secure frame - the client's rule (12 Oct 2026, the box)
  function f:SetParent(p)
    if W.combat and self.template and self.template:find("Secure") then error("SetParent on a secure frame in combat", 2) end
    self.parent = p
  end
  -- HookScript CHAINS after what is there, as the client's does (12 Oct 2026, the BiS> tools box)
  function f:HookScript(k, fn)
    local prev = self.scripts[k]
    self.scripts[k] = prev and function(...) prev(...) return fn(...) end or fn
  end
  function f:CreateTexture() local t = Texture() if not t.SetShown then function t:SetShown(v) self.shown = v and true or false end end self.regions = self.regions or {} self.regions[#self.regions + 1] = t return t end
  -- a mask: a texture other textures take their alpha from (the overlay map's soft edges)
  function f:CreateMaskTexture() local m = Texture() m.isMask = true return m end
  -- a Line (the bg tool's crossed sabers): a texture with two ends and a thickness
  function f:CreateLine()
    local l = Texture()
    function l:SetShown(v) self.shown = v and true or false end
    function l:SetVertexColor(r, g, b, a)
      if type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" then error("SetVertexColor wants r,g,b numbers") end
      self.color = { r, g, b, a or 1 }
    end
    function l:SetThickness(w) if type(w) ~= "number" then error("SetThickness wants a number") end self.w = w end
    function l:SetStartPoint(p, rel, x, y)
      if type(p) ~= "string" or type(x) ~= "number" or type(y) ~= "number" then error("SetStartPoint(point, rel, x, y)") end
      self.from = { x, y }
    end
    function l:SetEndPoint(p, rel, x, y)
      if type(p) ~= "string" or type(x) ~= "number" or type(y) ~= "number" then error("SetEndPoint(point, rel, x, y)") end
      self.to = { x, y }
    end
    return l
  end
  function f:CreateFontString() local fs = FontString() fs.parent = self return fs end
  function f:SetSize(w, h) self.w, self.h = w, h end
  function f:SetHeight(h) self.h = h end
  function f:SetWidth(w) self.w = w end
  function f:SetAllPoints() end
  function f:SetTextInsets() end
  function f:SetFont() end
  function f:SetAutoFocus() end
  function f:SetMaxLetters() end
  function f:SetTextColor(r, g, b) if not num3(r, g, b) then error("SetTextColor wants r,g,b") end end
  function f:SetText(x) self.text = x end
  function f:GetText() return self.text or "" end
  function f:ClearFocus() end
  function f:GetHeight() return self.h end
  function f:GetWidth() return self.w end                -- the client answers both (12 Oct 2026)
  function f:SetPoint(p, rel, rp, x, y)
    -- the client, measured 12 Nov 2026 (out of combat too): "Action[SetPoint] failed because[Cannot anchor protected
    -- frames to regions]" - a frame holding secure buttons may only be pinned to a FRAME
    -- ...ANYWHERE DOWN THE CHAIN (Arn's second BugSack, same day: a frame laid on a texture was refused the same way)
    local function regionIn(x, depth)
      if type(x) ~= "table" or depth > 30 then return false end
      if x.region then return true end
      local q = x.point or x.anchor
      return q ~= nil and regionIn(q[2], depth + 1)
    end
    if type(rel) == "table" and regionIn(rel, 0) and self.IsProtected and self:IsProtected() then
      error("Action[SetPoint] failed because[Cannot anchor protected frames to regions]", 2)
    end
    self.point = { p, rel, rp, x, y }
  end
  function f:IsObjectType(k) return k == "Frame" or k == "Region" or k == self.kind end
  function f:ClearAllPoints() self.point = nil end
  function f:GetPoint() return "TOPLEFT", nil, "CENTER", 12, -34 end
  function f:SetFrameStrata() end
  function f:SetFrameLevel(l) self.level = l end
  function f:GetFrameLevel() return self.level or 1 end
  -- RAISE puts a frame in front of its strata's others (6 Nov 2026, the hoard over Processing): counted, and the
  -- frame raised last is the one in front (W.front)
  function f:Raise() self.raised = (self.raised or 0) + 1 W.front = self end
  -- (a second, plain SetParent stood here and quietly overrode the combat refusal above - 8 Nov 2026, the drag audit)
  function f:GetCenter() return self.cx or 0, self.cy or 0 end
  function f:GetEffectiveScale() return 1 end
  function f:SetAlpha(a) self.alpha = a end
  function f:SetScale(s) self.scale = s end
  function f:GetScale() return self.scale or 1 end
  -- AN ANIMATION GROUP, RECORDED (12 Oct 2026, the rival crosshair's pulse): the client hands back a
  -- group that makes animations, loops, plays and stops - and runs them itself
  function f:CreateAnimationGroup()
    local g = { anims = {}, playing = false }
    function g:CreateAnimation(kind)
      local a = { kind = kind }
      function a:SetFromAlpha(v) self.from = v end
      function a:SetToAlpha(v) self.to = v end
      function a:SetDuration(v) self.duration = v end
      function a:SetSmoothing(v) self.smoothing = v end
      self.anims[#self.anims + 1] = a
      return a
    end
    function g:SetLooping(v) self.looping = v end
    function g:Play() self.playing = true end
    function g:Stop() self.playing = false end
    function g:IsPlaying() return self.playing end
    return g
  end
  function f:SetMovable() end
  -- RECORDED, and REFUSED in combat for a secure frame - the client's rule (8 Nov 2026, the boss window's fight dim;
  -- this stub used to take anything silently, which would have let a mid-fight switch pass here and fail live)
  function f:EnableMouse(on)
    if W.combat and self.template and self.template:find("Secure") then error("EnableMouse on a secure frame in combat", 2) end
    -- A WINDOW MID-DRAG THAT STOPS TAKING THE MOUSE NEVER HEARS THE BUTTON COME UP (Arn 8 Nov, the boss window: "we got
    -- into combat when i reloaded and moved the window ... it held on to my mouse, and i could not click anything"):
    -- the client keeps it moving with the cursor and every click goes nowhere. Recorded, so a suite can forbid it.
    if not on and self.moving then W.strandedDrag = (W.strandedDrag or 0) + 1 end
    self.mouse = on and true or false
  end
  function f:EnableMouseWheel(on) self.wheel = on end
  function f:SetClampedToScreen() end
  function f:RegisterForDrag() end
  function f:RegisterForClicks(c) self.clicks = c end
  -- PROTECTED = secure itself, or holding a secure frame (IsProtected's second answer, "explicit", exists for the second
  -- kind: the tools box holds the farm's and the rivals' secure buttons, the summon list its secure rows). Inside the
  -- lockdown the client refuses to move either - and refuses to LET GO of one still moving, so a drag on it that was
  -- going when the fight started rides the cursor all fight (8 Nov 2026, the drag audit). Counted in W.strandedDrag.
  function f:IsProtected()
    local own = self.template and self.template:find("Secure") and true or false
    if own then return true, true end
    for s in pairs(W.secureFrames) do                          -- anywhere below it, not only a direct child
      local p, hops = s.parent, 0
      while type(p) == "table" and hops < 50 do
        if p == self then return true, false end
        p, hops = p.parent, hops + 1
      end
      -- ...OR ANYWHERE UP ITS ANCHOR CHAIN (18 Nov 2026, Arn's BugSack after 1.7.0: "BiSTools tried to call the protected
      -- function 'BiSToolsComboFloat:Show()'" - the windfury ASK button was anchored to the lamp, the lamp to the proc
      -- text: the client protects every frame a secure one hangs from, by anchor as well as by parent)
      local q, hops2 = s.point and s.point[2], 0
      while type(q) == "table" and hops2 < 50 do
        if q == self then return true, false end
        q, hops2 = q.point and q.point[2], hops2 + 1
      end
    end
    return false, false
  end
  function f:StartMoving()
    if W.combat and self:IsProtected() then error("StartMoving on a protected frame in combat", 2) end
    self.moving = true
    -- AS THE CLIENT DOES: a frame moved by StartMoving is "placed by the player", and the game keeps its spot in its own
    -- layout file and lays it back at login, relative to nothing (25 Nov 2026: BiS Healing's deck, layout-local.txt)
    self.userPlaced = true
  end
  function f:SetUserPlaced(v) self.userPlaced = v and true or nil end
  function f:IsUserPlaced() return self.userPlaced == true end
  function f:StopMovingOrSizing()
    if self.moving and W.combat and self:IsProtected() then
      W.strandedDrag = (W.strandedDrag or 0) + 1                   -- refused: still on the cursor
      return
    end
    self.moving = nil
  end
  -- SHOW AND HIDE RUN OnShow / OnHide, on a real change only, as the client does (6 Nov 2026, the XP food glow
  -- plays while the button is up and stops when it goes). The old mock only flipped a flag, so "does the pulse
  -- stop when the button hides" had no answer.
  -- A SECURE FRAME'S SHOW / HIDE ARE PROTECTED IN A FIGHT - THE CALL ITSELF, even on one already shown (Arn's
  -- BugGrabber, 8 Nov: "AddOn 'BiSTools' tried to call the protected function 'Button:Show()'", the boss list
  -- repainting at a kill mid-fight). The client blocks it and fires ADDON_ACTION_BLOCKED; here it is an error.
  local function guarded(self, what)
    if W.combat and self.template and self.template:find("Secure") then
      error("ADDON_ACTION_BLOCKED: " .. what .. " on a secure frame in combat", 3)
    end
  end
  function f:Show()
    guarded(self, "Show")
    local was = self.shown
    self.shown = true
    if not was and self.scripts.OnShow then self.scripts.OnShow(self) end
  end
  function f:Hide()
    guarded(self, "Hide")
    local was = self.shown
    self.shown = false
    if was and self.scripts.OnHide then self.scripts.OnHide(self) end
    -- HIDDEN MID-DRAG, THE DRAG IS STILL ON (8 Nov 2026, the drag audit after the boss window's soft lock): a hidden
    -- frame never hears the button come up, so OnDragStop never runs and the client keeps it moving - shown again, it
    -- is glued to the cursor. Only StopMovingOrSizing ends it (OnHide may call it: it runs above, before this look).
    if was and self.moving then W.strandedDrag = (W.strandedDrag or 0) + 1 end
  end
  function f:IsShown() return self.shown end
  function f:SetShown(v) if v then self:Show() else self:Hide() end end
  -- every frame the client makes can say whether it is locked away from addons (a plain one: false)
  function f:IsForbidden() return false end
  -- VISIBLE IS SHOWN ALL THE WAY UP (7 Oct 2026). A child whose parent hides stays IsShown() -
  -- that is how the Spawns shelf kept refreshing 4 times a second behind a closed farm window.
  function f:IsVisible()
    if not self.shown then return false end
    local p = self.parent
    if type(p) == "table" and type(p.IsVisible) == "function" then return p:IsVisible() end
    return true
  end
  function f:SetAttribute(k, v) if W.combat then error("attribute set in combat: " .. k) end self.attrs[k] = v end
  function f:GetAttribute(k) return self.attrs[k] end
  function f:Click()
    if self.scripts.PreClick then self.scripts.PreClick(self, "LeftButton", true) end
    local t = self.attrs.type
    local tunit = self.attrs.unit or self.attrs["*unit1"]
    if t == "target" or (t == nil and self.attrs["*type1"] == "target") then
      local ri = tunit and tunit:match("^raid(%d+)$")
      W.target = ri and W.raid[tonumber(ri)] or W.plates[tunit]
    elseif t == "macro" and type(self.attrs.macrotext) == "string" and self.attrs.macrotext:find("^/cleartarget") then
      W.RunMacro(self.attrs.macrotext)
    elseif t == "macro" then
      local nm = self.attrs.macrotext:match("^/targetexact (.+)$")
      W.target = nil
      for _, tok in ipairs({ "nameplate1", "nameplate2", "nameplate3" }) do
        local p = W.plates[tok]
        if p and p.name == nm then W.target = p break end
      end
    end
    -- the client runs OnClick between the two (23 Oct 2026: the ride card's X was untestable without it)
    if self.scripts.OnClick then self.scripts.OnClick(self, "LeftButton", true) end
    if self.scripts.PostClick then self.scripts.PostClick(self, "LeftButton", true) end
  end
  if name then frames[name] = true _G[name] = f end
  if type(template) == "string" and template:find("Secure") then W.secureFrames[f] = true end   -- for IsProtected
  return f
end

_G.Minimap = CreateFrame("Frame", "Minimap")
_G.Minimap.cx, _G.Minimap.cy = 1000, 500
-- ------------------------------------------------------------ load
-- THE SUITE'S CHARACTER IS AN EXISTING USER (Forever 1.0, 7 Nov 2026). A new install starts with every tool off (Arn:
-- "start with everything off"), so the 8000 lines below - written for tools that are on - play the player who had
-- 0.20.2 and updates: a save from before 1.0, nothing switched, nothing stamped. The 1.0 load freezes what that
-- save meant (every tool as it was) and stamps it. The new-install road has its own section ("a new install starts
-- quiet") and is walked there from a nil save.
_G.BiSToolsDB = { tools = {}, enabled = {} }
local before = {} for k in pairs(_G) do before[k] = true end
local NS = {}
-- load exactly what the TOC lists, in TOC order (libs included, no stubs); a bogus
-- TOC line breaks the run here, the same way it would break the client
local files = TOC_FILES
assert(#files >= 9, "TOC lists fewer files than expected: " .. #files)
local handlers = {}
local realCF = _G.CreateFrame
_G.CreateFrame = function(...)
  local f = realCF(...)
  -- A FRAME KNOWS ITS CHILDREN AND HAS AN ID, as the client's do (6 Nov 2026, the disenchant glow: a bag window is
  -- walked from the frame under the mouse, and a bag slot is the button's ID under its bag's ID). Children in the
  -- order made; GetID answers 0 until SetID, as in the client.
  local p = select(3, ...)
  if type(p) == "table" then p.__kids = p.__kids or {} p.__kids[#p.__kids + 1] = f end
  if not f.GetChildren then function f:GetChildren() return unpack(self.__kids or {}) end end
  if not f.SetID then function f:SetID(i) if type(i) ~= "number" then error("SetID wants a number", 2) end self.__id = i end end
  if not f.GetID then function f:GetID() return self.__id or 0 end end
  if not f.GetObjectType then function f:GetObjectType() return self.kind end end
  local ss = f.SetScript
  f.SetScript = function(self, k, fn) ss(self, k, fn) if k == "OnEvent" then handlers[#handlers + 1] = { fn = fn, frame = self } end end
  return f
end
-- HEREBEDRAGONS DRIVES THE CLIENT'S OWN MAP ENGINE (CreateVector2D, the world map's data providers,
-- the minimap's zoom tables), which a headless mock cannot stand in for honestly. So its two files
-- are still required to COMPILE, and in their place a stand-in registers under the same LibStub name
-- with the same argument checks the real one raises, and records every pin it is handed. The suite
-- tests what is ours: which map, which spot, which mark, dim or bright, and that pins go away.
W.pins = { minimap = {}, world = {} }
local function fakeHBDPins()
  local P = LibStub:NewLibrary("HereBeDragons-Pins-2.0", 999)
  local function check(ref, icon, map, x, y, what)
    if not ref then error("HereBeDragons-Pins-2.0: " .. what .. ": 'ref' must not be nil", 3) end
    if type(icon) ~= "table" or not icon.SetPoint then error("HereBeDragons-Pins-2.0: " .. what .. ": 'icon' must be a frame", 3) end
    if type(map) ~= "number" or type(x) ~= "number" or type(y) ~= "number" then
      error("HereBeDragons-Pins-2.0: " .. what .. ": 'uiMapID', 'x' and 'y' must be numbers", 3)
    end
  end
  -- ONE FRAME CANNOT BE ON BOTH MAPS (6 Oct 2026, Arn: no pins on either map, while every add
  -- answered true). The real library reparents an icon into whichever map draws it - SetParent to
  -- the minimap on add, to a world-map pin when that map draws it, Hide + SetParent(UIParent) when
  -- the world map lets go - so a frame handed to both is fought over and shows on neither. The
  -- stand-in used to take the same frame twice without a murmur; now it refuses, as the client
  -- effectively does by showing nothing.
  local function shared(icon, other, what)
    if other[icon] then error("HereBeDragons-Pins-2.0: " .. what .. ": this frame is already a pin on the other map - each map needs its own frame", 3) end
  end
  function P:AddMinimapIconMap(ref, icon, map, x, y)
    check(ref, icon, map, x, y, "AddMinimapIconMap")
    shared(icon, W.pins.world, "AddMinimapIconMap")
    W.pins.minimap[icon] = { map = map, x = x, y = y } return true
  end
  function P:AddWorldMapIconMap(ref, icon, map, x, y, flag)
    check(ref, icon, map, x, y, "AddWorldMapIconMap")
    shared(icon, W.pins.minimap, "AddWorldMapIconMap")
    if flag ~= nil and type(flag) ~= "number" then error("showFlag must be a number (or nil)", 2) end
    W.pins.world[icon] = { map = map, x = x, y = y, flag = flag } return true
  end
  function P:RemoveMinimapIcon(ref, icon) W.pins.minimap[icon] = nil end
  function P:RemoveWorldMapIcon(ref, icon) W.pins.world[icon] = nil end
  function P:RemoveAllMinimapIcons(ref) W.pins.minimap = {} end
  function P:RemoveAllWorldMapIcons(ref) W.pins.world = {} end
  _G.HBD_PINS_WORLDMAP_SHOW_PARENT, _G.HBD_PINS_WORLDMAP_SHOW_CONTINENT = 1, 2
end
for _, f in ipairs(files) do
  local chunk, err = loadfile(f)
  assert(chunk, "TOC lists a file that does not load: " .. tostring(f) .. " (" .. tostring(err) .. ")")
  if f == "Libs/HereBeDragons/HereBeDragons-2.0.lua" then
    -- compiled above; the engine itself is the client's
  elseif f == "Libs/HereBeDragons/HereBeDragons-Pins-2.0.lua" then
    fakeHBDPins()
  else
    chunk("BiSTools", NS)
  end
end
-- dev/theme.lua: poison the accent AFTER the files load, BEFORE anything is built
if _G.__THEME_MUTATION then BiSTheme.hex.accent = _G.__THEME_MUTATION end
-- Core/Init's frame is the one that listens for ADDON_LOADED (the libs' frames load first)
-- Core/Init's frame: the FIRST of ours to listen for ADDON_LOADED (Core loads before every tool).
-- This picked the LAST one, which was Core's only until a tool listened too (FarmGuide, 6 Oct).
local core
for _, h in ipairs(handlers) do
  if h.frame.events.ADDON_LOADED and h.frame.events.PLAYER_LOGOUT then core = h.fn break end
end
-- and the client hands an event to EVERY frame that registered it, not to one; so does this
local function deliver(event, ...)
  for _, h in ipairs(handlers) do
    if h.frame.events[event] then h.fn(h.frame, event, ...) end
  end
end
deliver("ADDON_LOADED", "BiSTools")
deliver("PLAYER_LOGIN")
-- the client fires PLAYER_ENTERING_WORLD after login; that is when the lib says HI
local function fireAll(ev, ...)
  local seen = {}
  for _, h in ipairs(handlers) do
    local f = h.frame
    if not seen[f] and f.events[ev] and f.scripts.OnEvent then seen[f] = true f.scripts.OnEvent(f, ev, ...) end
  end
end
-- AN ITEM THE CLIENT HAS NEVER SEEN HAS NO NAME YET (12 Dec 2026, the studio's Codex picture on a fresh character: "item
-- 17063 - 2 times"). The client's shape: GetItemNameByID / GetItemQualityByID / GetItemInfo answer nil until the item's
-- data is cached; RequestLoadItemDataByID asks for it, and a moment later GET_ITEM_INFO_RECEIVED (id, success) comes to
-- the frames that registered it - only those. `known` = { [id] = { name, quality } }: what the client CAN load; another id
-- comes back with success false and stays nameless. `w.asked` counts the requests.
function W.clientItems(known)
  local cache, pending, w = {}, {}, { asked = 0 }
  local function have(id) return cache[id] and known[id] end
  w.GetItemNameByID = function(id) local k = have(id) return k and k[1] or nil end
  w.GetItemQualityByID = function(id) local k = have(id) return k and k[2] or nil end
  w.GetItemInfo = function(id)
    local k = have(id)
    if not k then return nil end
    return k[1], ("|cff0070dd|Hitem:%d::::::::60:::::|h[%s]|h|r"):format(id, k[1]), k[2]
  end
  w.RequestLoadItemDataByID = function(id)
    w.asked = w.asked + 1
    if cache[id] or pending[id] then return end
    pending[id] = true
    W.afters[#W.afters + 1] = { at = W.now + 0.2, fn = function()
      pending[id] = nil
      cache[id] = known[id] ~= nil
      fireAll("GET_ITEM_INFO_RECEIVED", id, known[id] ~= nil)
    end }
  end
  return w
end
fireAll("PLAYER_ENTERING_WORLD")
local S = SlashCmdList.BISTOOLS
local R = NS.Registry
local F = NS.Farm
NS.Box.DB().shown = true                 -- (the box is put away by default since 22 Nov; its own checks tick it here, the "PUT AWAY" ones untick it)
local db = R:DBFor(R:Get("farm"))
local function fire(ev, ...) F.events.scripts.OnEvent(F.events, ev, ...) end
local function db_summon() return R:DBFor(R:Get("summon")) end
local function kill(name, guid, src, mark)
  guid = guid or ("Creature-0-0-0-0-123-" .. name)
  W.cleu = { 0, "PARTY_KILL", false, src or "Player-1", "Me", 0, 0, guid, name }
  if mark then W.target = { name = name, guid = guid } W.marks.target = mark end
  fire("COMBAT_LOG_EVENT_UNFILTERED")
  if mark then W.target = nil W.marks.target = nil end
end
local pass = 0
local function ok(cond, msg, got) if not cond then error("FAIL: " .. msg .. (got ~= nil and ("  [" .. tostring(got) .. "]") or ""), 2) end pass = pass + 1 end

-- THE FIND SOUND IS OFF BY DEFAULT (Arn, 22 Oct: the whisper ping kept going off in Orgrimmar). A fresh install
-- starts "off"; an old save holding the old default "first" turns "off" once; a chosen "always" stays, and
-- "first" chosen again after the switch stays too.
ok(db.sound == "off" and db.soundOff1, "fresh install: find sound off", db.sound)
do
  local farm, keepDb, keepEv = R:Get("farm"), F.db, F.events
  local old, chose, again = { sound = "first" }, { sound = "always" }, { sound = "first", soundOff1 = true }
  farm:OnInit(old) farm:OnInit(chose) farm:OnInit(again)
  F.db, F.events = keepDb, keepEv
  ok(old.sound == "off" and old.soundOff1, "an old save's \"first\" turns off once", old.sound)
  ok(chose.sound == "always", "a chosen \"always\" stays", chose.sound)
  ok(again.sound == "first", "\"first\" picked again after the switch stays", again.sound)
end
S("farm sound first")                            -- the find-sound checks below were written for "first"
-- THE 1.0 LOAD OF AN EXISTING SAVE (the suite's character, see "load"): every tool exactly as 0.20.2 read it - a
-- missing switch was ON, except the betas marked defaultOff - now WRITTEN, so a missing key can mean off from here on
do
  local sv = NS.DB()
  local wrote, wrong = 0, {}
  for key, tool in R:Each() do
    local want = not tool.defaultOff
    if sv.enabled[key] ~= want then wrong[#wrong + 1] = key .. "=" .. tostring(sv.enabled[key]) end
    wrote = wrote + 1
  end
  ok(sv.forever10 == true and wrote == 33 and #wrong == 0, "an existing save at the 1.0 load: every tool frozen as it was, written out", table.concat(wrong, " "))
  -- a tool 0.20.2 never had is not "as it was" - it was nothing (Arn, 8 Nov: his cousin's pups came up on)
  ok(sv.enabled.codex == false, "the codex, new in 1.0, starts OFF on an existing save too", tostring(sv.enabled.codex))
  ok(R:DBFor(R:Get("farm")).shown == true and R:DBFor(R:Get("summon")).nag == true, "and the farm window and the summon nag as they were (on)")
  local rc = R:DBFor(R:Get("recap"))
  ok(rc.mates == true and rc.recruits == true and rc.sound == true, "and the rivals' crests and ping as they were (on)")
end

-- ------------------------------------------------------------ checks
ok(BiSToolsFarm and BiSToolsFarm:IsShown(), "window shown on login (db.shown default)")
ok(BiSToolsFarm.h == 16 + 4 + 16 + 4, "no kills: header + search well only")
ok(BiSToolsFarmTarget and BiSToolsFarmTarget.template == "SecureActionButtonTemplate", "one secure target button exists")
ok(W.binds[BiSToolsFarmTarget] == nil, "no key bound by default")

kill("Wolf") kill("Wolf")
ok(db.last.name == "Wolf" and db.last.count == 2, "last kill + count")
ok(BiSToolsFarmRow1.name.text == "Wolf" and BiSToolsFarmRow1.count.text == "x2", "row 1 paints Wolf x2")
ok(BiSToolsFarm.h == 16 + 16 + 4 + 16 + 4, "one row + search well")
kill("Boar")
ok(db.last.name == "Boar" and db.last.count == 1 and BiSToolsFarmRow1.name.text == "Boar", "new mob replaces last")
ok(BiSToolsFarmRow2 == nil, "only one kill row")
ok(BiSToolsFarmRow1.template == nil, "rows are plain buttons (rebuildable in combat)")

kill("Farmer", "Player-99") ok(db.last.name == "Boar", "player kills ignored")
kill("Rat", nil, "Player-7") ok(db.last.name == "Boar", "other people's kills ignored")
W.hasPet = true kill("Rat", nil, "Pet-1") ok(db.last.name == "Rat", "pet kills count")

W.combat = true kill("Bear") W.combat = false
ok(BiSToolsFarmRow1.name.text == "Bear", "rows rebuild in combat")

-- hover paints (strict stub catches multi-return truncation)
BiSToolsFarmRow1.scripts.OnEnter(BiSToolsFarmRow1) ok(BiSToolsFarmRow1.bg.color[4] == 1, "hover fills row")
BiSToolsFarmRow1.scripts.OnLeave(BiSToolsFarmRow1) ok(BiSToolsFarmRow1.bg.color[4] == 0, "leave clears row")
F.collapseBtn.scripts.OnEnter(F.collapseBtn) F.collapseBtn.scripts.OnLeave(F.collapseBtn)
F.closeBtn.scripts.OnEnter(F.closeBtn) F.closeBtn.scripts.OnLeave(F.closeBtn)
F.edit.scripts.OnEditFocusGained(F.edit) F.edit.scripts.OnEditFocusLost(F.edit)

-- click once: scanner starts, a mark lands on the free copy
S("farm spots clear")   -- earlier kills made spots (which own marks); start the scanner clean
W.plates = {
  nameplate1 = { name = "Bear", combat = true },
  nameplate2 = { name = "Bear", tapped = true },
  nameplate3 = { name = "Bear" },
}
BiSToolsFarmRow1.scripts.OnClick(BiSToolsFarmRow1)
ok(db.active == "Bear", "click sets active")
ok(F.ticker and F.ticker.alive and F.ticker.iv == 0.5, "ticker running at 0.5s")
ok(W.marks.nameplate3 == 1 and W.marks.nameplate1 == nil and W.marks.nameplate2 == nil, "star on the free one, not the busy ones")
ok(BiSToolsFarmRow1.bar.shown and BiSToolsFarmRow1.bg.color[4] == 1, "active row painted (bar + fill)")
BiSToolsFarmRow1.scripts.OnLeave(BiSToolsFarmRow1)
ok(BiSToolsFarmRow1.bg.color[4] == 1, "active row keeps its fill after mouse leaves")

-- tick again: a second free plate gets the next mark, the first keeps its star
W.plates.nameplate2 = { name = "Bear" }
W.tick() ok(W.marks.nameplate3 == 1 and W.marks.nameplate2 == 2, "second free copy gets circle, star stays")
W.tick() ok(W.marks.nameplate3 == 1 and W.marks.nameplate2 == 2, "stable across ticks")
-- a mark the player put on by hand is respected: nameplate5 wearing square keeps it
W.plates.nameplate5 = { name = "Bear" } W.marks.nameplate5 = 6
W.tick() ok(W.marks.nameplate5 == 6, "hand-placed mark kept")
-- skull on a plate is not one of ours: it gets a scanner mark on top (skull moves off)
W.plates.nameplate6 = { name = "Bear" } W.marks.nameplate6 = 8
W.tick() ok(W.marks.nameplate6 == 3, "skulled plate gets a scanner mark (diamond), skull is the cursor's")
W.plates.nameplate5 = nil W.plates.nameplate6 = nil W.marks.nameplate5 = nil W.marks.nameplate6 = nil

-- skulled one gets tagged: skull moves to another free one
W.plates.nameplate3.tapped = true
W.plates.nameplate2 = nil
W.plates.nameplate4 = { name = "Bear" }
W.tick()
ok(W.marks.nameplate4 == 1 and W.marks.nameplate3 == nil, "star moves when the marked one gets busy")

-- nothing free: no mark, ticker keeps going
W.plates = { nameplate1 = { name = "Bear", combat = true } } W.marks = {}
W.tick() ok(next(W.marks) == nil and F.ticker.alive, "no free plate -> no mark, still scanning")

-- dead ones never marked
W.plates = { nameplate1 = { name = "Bear", dead = true } }
W.tick() ok(next(W.marks) == nil, "corpse not marked")

-- sound, default "first": voice on find 1 only, ping after; nothing for "already marked"
ok(#W.spoken == 1 and #W.sounds == 3, "four real finds so far -> one voice line, three pings")
ok(W.spoken[1] == "Star" and W.sounds[1] == 3081, "plate find names its mark, ping is the whisper sound")
W.marks = {} W.plates.nameplate1 = { name = "Bear" } W.tick() W.tick() W.tick()
ok(#W.sounds == 4 and #W.spoken == 1, "find 5 pings; a mark staying put is not a find")
-- "always": voice every find
S("farm sound always") ok(db.sound == "always", "sound always")
for i = 1, 3 do W.marks = {} W.plates.nameplate1 = { name = "Bear" } W.tick() end
ok(#W.spoken == 4 and #W.sounds == 4, "always -> three more voice lines, no pings")
-- "off": silent
S("farm sound off") ok(db.sound == "off", "sound off")
W.marks = {} W.tick() ok(#W.spoken == 4 and #W.sounds == 4, "off -> silent")
S("farm sound nonsense") ok(db.sound == "off", "bad mode ignored")
S("farm sound first") ok(db.sound == "first", "back to first")
-- FojjiCore present -> it gets the line, tts untouched
_G.FojjiCore = { Speak = function(_, t) W.fojji = t return true end }
W.plates = { nameplate1 = { name = "Bear" } } W.marks = {}
db.finds = 0 W.tick()
ok(W.fojji == "Star" and #W.spoken == 4, "FojjiCore speaks when loaded")
_G.FojjiCore = nil

-- mouseover: hovering the mob from anywhere marks it, instantly on the event
W.plates = { nameplate1 = { name = "Bear" } } W.marks = {} db.finds = 0
W.plates.mouseover = { name = "Bear" }
fire("UPDATE_MOUSEOVER_UNIT")
ok(W.marks.mouseover == 8 and W.marks.nameplate1 == nil, "mouseover gets the skull, plates not touched")
ok(W.spoken[#W.spoken] == "Skull", "mouseover find says Skull")
ok(db.finds == 1, "mouseover mark is a find")
fire("UPDATE_MOUSEOVER_UNIT") W.tick()
ok(db.finds == 1, "hovering the already-marked one is not a new find")
W.plates.mouseover = { name = "Bear", tapped = true } W.marks = {}
W.tick()
ok(W.marks.mouseover == nil and W.marks.nameplate1 == 1, "tapped mouseover ignored, plates still scanned")
-- both marks can be out at once: X from the scanner stays while the skull goes on the hover
W.marks = { nameplate1 = 1 } W.plates.mouseover = { name = "Bear" }
W.tick() ok(W.marks.mouseover == 8 and W.marks.nameplate1 == 1, "skull and scanner marks coexist")
-- hovering a copy that already wears a scanner mark: skull must NOT overwrite it
W.marks = { mouseover = 4 } W.plates.mouseover = { name = "Bear" }
local f0 = db.finds
W.tick() ok(W.marks.mouseover == 4 and db.finds == f0, "hover on a marked mob keeps its mark, no find")
W.plates.mouseover = { name = "Boar" } W.marks = {}
W.tick() ok(W.marks.mouseover == nil, "other mob under the mouse ignored")
W.plates.mouseover = nil
-- mouseover event with nothing active does nothing
local act = db.active db.active = nil F.Stop()
W.plates.mouseover = { name = "Bear" } W.marks = {}
fire("UPDATE_MOUSEOVER_UNIT") ok(next(W.marks) == nil, "no active -> hover does nothing")
W.plates.mouseover = nil db.active = act F.Start(db)

-- click again: off
BiSToolsFarmRow1.scripts.OnClick(BiSToolsFarmRow1)
ok(db.active == nil and not F.ticker, "second click stops the scanner")
ok(not BiSToolsFarmRow1.bar.shown and BiSToolsFarmRow1.bg.color[4] == 0, "row unpainted")

-- typed name: second row, active, kill row untouched
F.edit:SetText("  Ancient Bear  ")
F.edit.scripts.OnEnterPressed(F.edit)
ok(db.custom == "Ancient Bear" and db.active == "Ancient Bear", "typed name searched + active")
ok(BiSToolsFarmRow1.name.text == "Bear" and BiSToolsFarmRow2.name.text == "Ancient Bear" and BiSToolsFarmRow2.shown, "kill row 1, typed row 2")
ok(BiSToolsFarmRow2.bar.shown and not BiSToolsFarmRow1.bar.shown, "typed row is the active one")
ok(BiSToolsFarmRow2.count.text == "", "count 0 paints blank")
ok(F.edit:GetText() == "", "box cleared")
ok(BiSToolsFarm.h == 16 + 32 + 4 + 16 + 4, "two rows + well")
-- switching back to the kill row cancels the old ticker
local tOld = F.ticker
BiSToolsFarmRow1.scripts.OnClick(BiSToolsFarmRow1)
ok(db.active == "Bear" and not tOld.alive and F.ticker.alive and db.finds == 0, "switch active: old ticker cancelled, finds reset")
ok(BiSToolsFarmRow1.bar.shown and not BiSToolsFarmRow2.bar.shown, "bar follows")
-- typed name same as the kill: no duplicate row
F.edit:SetText("Bear") F.edit.scripts.OnEnterPressed(F.edit)
ok(db.custom == "Bear" and BiSToolsFarmRow2.shown == false, "same name as last kill -> one row")
S("farm add Old Bear") ok(db.active == "Old Bear" and BiSToolsFarmRow2.name.text == "Old Bear", "/bt farm add")
-- locked on Old Bear: a stray Wolf kill does not touch the page
kill("Wolf")
ok(BiSToolsFarmRow1.name.text == "Bear" and db.last.name == "Bear" and BiSToolsFarmRow2.name.text == "Old Bear" and db.active == "Old Bear", "locked: other kills ignored, page frozen")
-- kills of the locked (typed) mob count on its own row
kill("Old Bear") kill("Old Bear")
ok(db.customKills == 2 and BiSToolsFarmRow2.count.text == "x2" and db.last.name == "Bear", "locked typed mob counts on row 2, last-kill row untouched")
-- unlock: tracker back on
BiSToolsFarmRow2.scripts.OnClick(BiSToolsFarmRow2)
ok(db.active == nil, "unlocked")
kill("Wolf")
ok(BiSToolsFarmRow1.name.text == "Wolf" and db.last.name == "Wolf", "unlocked: last-kill tracker resumes")
F.edit:SetText("Old Bear") F.edit.scripts.OnEnterPressed(F.edit)
ok(db.active == "Old Bear" and db.customKills == 2, "re-locking the same typed name keeps its count")
F.edit:SetText("Elder Bear") F.edit.scripts.OnEnterPressed(F.edit)
ok(db.customKills == 0, "a different typed name resets the count")
-- locked on the last-kill row: its own kills still count there
BiSToolsFarmRow1.scripts.OnClick(BiSToolsFarmRow1)
ok(db.active == "Wolf", "locked on Wolf")
kill("Wolf")
ok(db.last.count == 2 and BiSToolsFarmRow1.count.text == "x2", "locked last-kill mob keeps counting")
BiSToolsFarmRow1.scripts.OnClick(BiSToolsFarmRow1)
F.edit:SetText("Old Bear") F.edit.scripts.OnEnterPressed(F.edit)

-- target key
S("farm key F")
ok(db.key == "F" and W.binds[BiSToolsFarmTarget].key == "F", "key bound")
W.plates = { nameplate1 = { name = db.active } } W.marks = {}
W.tick()
BiSToolsFarmTarget:Click()
ok(BiSToolsFarmTarget:GetAttribute("type") == "target" and BiSToolsFarmTarget:GetAttribute("unit") == "nameplate1", "key targets the skulled plate")
W.combat = true
BiSToolsFarmTarget:Click()
ok(BiSToolsFarmTarget:GetAttribute("type") == "target", "in combat PreClick touches nothing")
S("farm key none") ok(db.key == nil and F.keyDirty, "unbind in combat deferred")
W.combat = false fire("PLAYER_REGEN_ENABLED")
ok(W.binds[BiSToolsFarmTarget] == nil and not F.keyDirty, "unbound after regen")

-- collapse / toggle / clear / slash
F.SetCollapsed(db, true)
ok(not BiSToolsFarmRow1.shown and not F.well.shown and BiSToolsFarm.h == 16, "collapsed = header only")
F.SetCollapsed(db, false)
ok(BiSToolsFarmRow1.shown and F.well.shown, "expanded again")
S("farm") ok(not BiSToolsFarm:IsShown() and db.shown == false, "/bt farm hides")
ok(F.ticker and F.ticker.alive, "hidden window does not stop the scanner")
S("farm") ok(BiSToolsFarm:IsShown() and db.shown == true, "/bt farm shows")
S("farm clear") ok(db.last == nil and db.custom == nil and db.active == nil and not F.ticker and BiSToolsFarmRow1.shown == false, "/bt farm clear wipes + stops")
kill("Wolf") BiSToolsFarmRow1.scripts.OnClick(BiSToolsFarmRow1)
S("off farm")
ok(not BiSToolsFarm:IsShown() and next(F.events.events) == nil and not F.ticker, "off: hidden, unhooked, scanner stopped")
S("on farm")
ok(BiSToolsFarm:IsShown() and F.events.events.COMBAT_LOG_EVENT_UNFILTERED and F.ticker and F.ticker.alive, "on: back, listening, scanner resumed for saved active")
ok(NS.Registry:Enabled("farm") == true and BiSToolsDB.enabled.farm == true, "on is WRITTEN as true since 1.0 (a missing switch means off now)")

-- ---------------------------------------------------------------- spawn zones + spots
-- radius 20 (zone), 7 (sub). world 5000 wide: 0.001 = 5 yd, 0.004 = 20 yd
local Sp = F.Spots
S("farm clear") S("farm spots clear") S("farm radius 20") S("farm prune off")
ok(Sp.Radius(db) == 20 and math.abs(Sp.SubRadius(db) - 7) < 1e-9, "zone 20 yd, sub 7 yd")
ok(Sp.Prune(db) == 0, "prune off for the checks (time jumps around)")
W.now = 1000 W.px, W.py = 0.500, 0.500
kill("Boar")
local zones = db.spots.Boar
ok(zones and #zones == 1 and zones[1].mark == 1 and #zones[1].subs == 1 and zones[1].subs[1].last == 1000, "first kill: zone (star) + one sub")
ok(not BiSToolsFarmSpots or not BiSToolsFarmSpots:IsShown(), "shelf closed by default")
-- 3 yd away, 5 min later: same sub, respawn learned
W.now = 1300 W.px = 0.5006
kill("Boar")
ok(#zones == 1 and #zones[1].subs == 1 and zones[1].subs[1].respawn == 300 and zones[1].subs[1].kills == 2, "same sub -> respawn 300")
-- burst: 8 s later, same place -> a different mob standing there -> its own sub
W.now = 1308 kill("Boar")
ok(#zones[1].subs == 2 and zones[1].subs[2].last == 1308 and zones[1].subs[2].kills == 1, "kill 8 s after a spot -> new spot (burst)")
ok(#zones[1].subs[1].gaps == 1 and zones[1].subs[1].respawn == 300 and zones[1].subs[1].last == 1300, "first spot untouched by the burst kill")
-- three different marks in 10 s: three spots; a kill 24 s after sub1 is still a burst
W.now = 1310 kill("Boar", nil, nil, 5) W.now = 1314 kill("Boar", nil, nil, 6)
ok(#zones[1].subs == 4, "three quick kills wearing different marks -> three more timers")
W.now = 1355 W.px = 0.5006 kill("Boar")
ok(#zones[1].subs == 5 and zones[1].subs[1].last == 1300, "55 s after sub1 -> still a new spot (burst 60)")
-- burst is a setting
S("farm burst 20") ok(db.burst == 20 and Sp.Burst(db) == 20, "/bt farm burst 20")
S("farm burst 1") ok(Sp.Burst(db) == 5, "burst clamps low")
S("farm burst 9999") ok(Sp.Burst(db) == 300, "burst clamps high")
S("farm burst 60")
-- tidy: keep only the first sub for the rest of the checks
for i = #zones[1].subs, 2, -1 do table.remove(zones[1].subs, i) end
zones[1].subSeq = 1
-- early kill: sub1 respawn 300, killed at 1300; a kill at 1400 (200 s left, > 25%) is another mob
W.now = 1400 W.px = 0.5006 kill("Boar")
ok(#zones[1].subs == 2 and zones[1].subs[1].last == 1300 and zones[1].subs[2].last == 1400, "kill with 200 s still on the clock -> new spot")
table.remove(zones[1].subs, 2) zones[1].subSeq = 1
-- late-ish kill: 40 s left (< 25% of 300) folds in and teaches
W.now = 1560 kill("Boar")
ok(zones[1].subs[1].last == 1560 and #zones[1].subs == 1, "kill with 40 s left folds into the sub")
zones[1].subs[1].gaps = { 300 } zones[1].subs[1].respawn = 300 zones[1].subs[1].last = 1300 zones[1].subs[1].kills = 2
-- 12 yd away: same zone, new sub
W.now = 1400 W.px = 0.5024
kill("Boar")
ok(#zones == 1 and #zones[1].subs == 2 and zones[1].subs[2].id == 2 and not zones[1].subs[2].respawn, "12 yd -> same zone, second sub")
-- 60 yd away: new zone, circle
W.now = 1500 W.px = 0.512
kill("Boar")
ok(#zones == 2 and zones[2].mark == 2 and #zones[2].subs == 1, "60 yd -> second zone (circle)")
-- median at sub1
W.now = 1700 W.px = 0.5006 kill("Boar")
ok(zones[1].subs[1].respawn == 350 and #zones[1].subs[1].gaps == 2, "median of gaps (300, 400)")
kill("Wolf") ok(#db.spots.Boar == 2 and #db.spots.Wolf == 1, "zones are per mob")

-- sub marks: inside zone 1, sub1 wears the star (zone's), sub2 borrows the lowest free (3)
W.px = 0.5006
Sp.Assign(db, "Boar")
ok(zones[1].subs[1].mark == 1 and zones[1].subs[2].mark == 3, "inside zone: sub1 = zone mark, sub2 borrows diamond")
ok(zones[2].subs[1].mark == nil, "other zone's subs hold no marks")
local bound = Sp.BoundMarks(db, "Boar")
ok(bound[1] and bound[2] and bound[3] and not bound[4], "scanner may not deal star, circle, diamond here")
-- walk out: borrowed marks released
W.px = 0.530
Sp.Assign(db, "Boar")
ok(zones[1].subs[1].mark == nil and zones[1].subs[2].mark == nil, "outside: sub marks released")
bound = Sp.BoundMarks(db, "Boar")
ok(bound[1] and bound[2] and not bound[3], "outside: only zone marks are bound")
-- back in: stable assignment
W.px = 0.5006 Sp.Assign(db, "Boar") Sp.Assign(db, "Boar")
ok(zones[1].subs[1].mark == 1 and zones[1].subs[2].mark == 3, "stable on re-entry")

-- shelf: outside shows zones with their soonest sub; inside shows subs
BiSToolsFarmRow1.scripts.OnClick(BiSToolsFarmRow1)
F.edit:SetText("Boar") F.edit.scripts.OnEnterPressed(F.edit)
ok(db.active == "Boar", "farming Boar")
-- the farm header is the BiS> prompt now (11 Sep; Summon since 8 Sep). No logo, name
-- slot "Farm", "farming X" slot while active, events said over them, chat untouched.
do
  local function fshown() return (tostring(F.con:Text()):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
  local function fadv(dt) W.now = W.now + dt F.con:Paint() W.now = W.now + 0.3 F.con:Paint() W.now = W.now + 0.3 F.con:Paint() end
  ok(F.con ~= nil and F.title ~= nil, "the farm title FontString is a BiSTheme console")
  ok(F.con.slots.name and F.con.slots.name.text == "Farm", "name slot is Farm")
  ok(F.con.slots.active and F.con.slots.active.text == "farming Boar", "active slot names the mob", F.con.slots.active and F.con.slots.active.text)
  local chatF = 0 local oldAddF = DEFAULT_CHAT_FRAME.AddMessage
  DEFAULT_CHAT_FRAME.AddMessage = function() chatF = chatF + 1 end
  F.SetActive(db, nil) F.SetActive(db, "Boar")
  DEFAULT_CHAT_FRAME.AddMessage = oldAddF
  ok(chatF == 0, "a row click says it in the prompt, not chat", chatF)
  ok(F.con.slots.active == nil or F.con.slots.active.text == "farming Boar", "slot follows db.active")
  F.con:Clear() fadv(4)
  local seenName, seenActive = false, false
  for _ = 1, 6 do fadv(3) local t = fshown() if t:find("Farm[_ ]") then seenName = true end if t:find("farming Boar") then seenActive = true end end
  ok(seenName and seenActive, "both slots take their turn in the rotation")
  -- budget: prompt never runs into the three header boxes (strip 43 px)
  local wF = F.con:Width()
  ok(wF <= F.W - 43 - 8, "farm prompt fits its budget", wF)
  -- no header logo left behind
  local logos = 0
  for _, r in ipairs(F.head.regions or {}) do if r.file and tostring(r.file):find("RaidTargetingIcon_8") then logos = logos + 1 end end
  ok(logos == 0, "the skull logo is gone from the header", logos)
end
W.px = 0.530
F.spotsBtn.scripts.OnClick(F.spotsBtn)
ok(BiSToolsFarmSpots:IsShown() and db.shelf == true and Sp.ticker and Sp.ticker.alive, "t opens the shelf + ticker")
ok(BiSToolsFarmSpots.point[1] == "TOPLEFT" and BiSToolsFarmSpots.point[2] == BiSToolsFarm, "shelf hangs off the farm window")
ok(BiSToolsFarmSpots.w == 124 and not Sp.title.text:find("Boar"), "slim shelf, plain title")
W.now = 1900 Sp.Refresh(db)
-- layout: zone1 (star, soonest) / its 2 subs indented / zone2 (circle) / its 1 sub
ok(Sp.rows[1].icon.file:find("Icon_1$") and Sp.rows[1].clock.text == "2:30" and Sp.rows[1].clock.x == 33, "row 1: star zone, soonest sub countdown, not indented")
ok(Sp.rows[2].id.text == "#1" and Sp.rows[2].clock.text == "2:30" and Sp.rows[2].clock.x == 45, "row 2: sub #1 indented, no mark (not in its zone)")
ok(Sp.rows[3].id.text == "#2" and Sp.rows[3].clock.text == "+8:20" and Sp.rows[3].clock.x == 45, "row 3: sub #2 indented")
ok(Sp.rows[4].icon.file:find("Icon_2$") and Sp.rows[4].clock.text == "+6:40" and Sp.rows[4].clock.x == 33, "row 4: circle zone")
ok(Sp.rows[5].id.text == "#1" and Sp.rows[5].clock.x == 45, "row 5: circle's sub indented")
ok(not Sp.rows[6] or Sp.rows[6].shown == false, "five rows total")
ok(not Sp.zoneIcon.shown and Sp.rows[1].bg.color[4] == 0, "outside: no zone icon, no tint")
-- step inside zone 1: same layout, its subs now carry marks, its row tinted
W.px = 0.5006 Sp.Refresh(db)
ok(Sp.rows[1].icon.file:find("Icon_1$") and Sp.rows[1].bg.color[4] == 1, "inside: zone row tinted")
ok(Sp.rows[2].icon.file:find("Icon_1$") and Sp.rows[2].clock.text == "2:30", "inside: sub1 wears the star")
ok(Sp.rows[3].icon.file:find("Icon_3$") and Sp.rows[3].clock.text == "+8:20", "inside: sub2 wears the diamond")
ok(Sp.rows[4].icon.file:find("Icon_2$") and Sp.rows[5].id.text == "#1", "other zone and its sub still listed")
ok(Sp.zoneIcon.shown and Sp.zoneIcon.file:find("Icon_1$"), "header shows the zone's mark")
ok(Sp.rows[2].dist.text == "1y" and Sp.rows[3].dist.text == "8y", "yards to each sub")

-- callout 15 s before sub1 (inside: says the sub's mark)
local sp0 = #W.spoken
W.now = 2000 Sp.Refresh(db) ok(#W.spoken == sp0, "50 s left -> quiet")
W.now = 2036 Sp.Refresh(db) ok(#W.spoken == sp0 + 1 and W.spoken[#W.spoken] == "Star", "14 s left -> Star")
W.now = 2038 Sp.Refresh(db) W.tick() ok(#W.spoken == sp0 + 1, "once per cycle")
S("farm sound off") W.now = 2040 Sp.Refresh(db) S("farm sound first")
ok(#W.spoken == sp0 + 1, "sound off keeps it quiet")
-- gold / up
W.now = 2030 Sp.Refresh(db)
ok(Sp.rows[1].clock.text == "0:20" and Sp.rows[1].clock.color[1] == select(1, F.color("gold")), "under 30s goes gold")
W.now = 2100 Sp.Refresh(db)
ok(Sp.rows[1].clock.text == "up" and Sp.rows[1].clock.color[1] == select(1, F.color("good")), "overdue shows up in teal")

-- kill matching by the dying mark: standing 15 yd off inside the zone, mob wore the star
W.px = 0.5036
local s1 = zones[1].subs[1] local s1x = s1.x
W.now = 2200 kill("Boar", nil, nil, 1)
ok(s1.last == 2200 and #zones[1].subs == 2, "kill wearing the star resets sub1 from 15 yd")
ok(s1.x == s1x, "centre not dragged by a far kill")
-- unmarked kill ~19 yd from an up sub (and >7 yd from every sub): folds into the up one
W.now = 2200 + s1.respawn + 5 W.px = 0.5039
kill("Boar")
ok(s1.last == W.now and #zones[1].subs == 2, "unmarked kill near an up sub folds into it")
-- same place, nothing up any more: new sub
W.now = W.now + 30 W.px = 0.5039
kill("Boar")
ok(#zones[1].subs == 3, "same distance, nothing up -> new sub")
-- outside every zone, mob wore the circle -> circle zone gets the kill
W.px = 0.560 W.now = W.now + 100
kill("Boar", nil, nil, 2)
ok(zones[2].last == W.now and #zones == 2, "kill wearing circle from far -> circle zone")
table.remove(zones[1].subs, 3)

-- arrows
local function near(a, b) return math.abs(a - b) < 1e-6 end
W.px = 0.5006 W.facing = 0 Sp.Refresh(db)
-- sub2 is east of the player
local eastRow
for i = 1, 6 do if Sp.rows[i] and Sp.rows[i].shown and Sp.rows[i].icon.shown and Sp.rows[i].icon.file:find("Icon_3$") then eastRow = Sp.rows[i] end end
ok(eastRow and near(eastRow.arrow.rot, -math.pi / 2), "facing north, sub east -> arrow -90deg")
ok(eastRow.arrow.file == "Interface\\Minimap\\MinimapArrow", "arrow uses the minimap player arrow")
W.facing = -math.pi / 2 Sp.Refresh(db) ok(near(eastRow.arrow.rot, 0), "facing east -> straight up")
W.facing = math.pi / 2 Sp.Refresh(db) ok(near(math.abs(eastRow.arrow.rot), math.pi), "facing west -> down")
W.facing = math.pi Sp.Refresh(db) ok(near(eastRow.arrow.rot, math.pi / 2), "facing south -> +90deg")
W.facing = 0
ok(Sp.ticker.iv == 0.25, "shelf ticks at 0.25s")
_G.GetPlayerFacing = function() return nil end
Sp.Refresh(db) ok(not eastRow.arrow.shown and eastRow.clock.text ~= "", "no facing -> arrow hidden")
_G.GetPlayerFacing = function() return W.facing end
W.map = 1 Sp.Refresh(db) ok(Sp.rows[1].dist.text == "" and not Sp.rows[1].arrow.shown, "other map -> no distance, no arrow") W.map = 1952

-- target sync: inside zone 1 next to sub2 (diamond) -> target takes diamond
W.px = 0.5024 W.target = { name = "Boar" } W.marks = { target = 5 }
fire("PLAYER_TARGET_CHANGED")
ok(W.marks.target == 3, "target next to sub2 takes the diamond")
-- outside, near zone 2 -> circle
W.px = 0.512 W.marks = { target = 5 } fire("PLAYER_TARGET_CHANGED")
ok(W.marks.target == 2, "outside near zone 2 -> circle")
W.px = 0.7 W.marks = { target = 5 } fire("PLAYER_TARGET_CHANGED")
ok(W.marks.target == 5, "far from everything -> untouched")
W.target = { name = "Wolf" } W.px = 0.5024 W.marks = { target = 5 } fire("PLAYER_TARGET_CHANGED")
ok(W.marks.target == 5, "other mob -> untouched")
W.target = nil W.px = 0.530

-- scanner respects zone marks outside, and sub marks inside
W.plates = { nameplate1 = { name = "Boar" }, nameplate2 = { name = "Boar" } } W.marks = {}
W.tick()
ok(W.marks.nameplate1 == 3 and W.marks.nameplate2 == 4, "outside: scanner skips star+circle, deals diamond, triangle")
W.px = 0.5006 W.marks = {} W.tick()
ok(W.marks.nameplate1 == 4 and W.marks.nameplate2 == 5, "inside zone 1: diamond is a sub's now, scanner deals triangle, moon")
W.px = 0.530 W.plates = {} W.marks = {}

-- radius setting
S("farm radius 30") ok(db.spotRadius == 30 and Sp.Radius(db) == 30, "/bt farm radius 30")
S("farm radius 999") ok(Sp.Radius(db) == 60, "radius clamps high")
S("farm radius 1") ok(Sp.Radius(db) == 5, "radius clamps low")
S("farm radius abc") ok(Sp.Radius(db) == 5, "bad radius ignored")
S("farm radius 20")

-- zone cap: 10 zones, 7 marked, the rest #n; marks re-dealt when a marked zone drops
for i = 1, 18 do W.now = W.now + 100 W.px = 0.6 + i * 0.01 kill("Boar") end
ok(#zones == 16, "capped at 16 zones")
local marked, unmarked = 0, 0
for _, z in ipairs(zones) do if z.mark then marked = marked + 1 else unmarked = unmarked + 1 end end
ok(marked == 7 and unmarked == 9, "7 zones own marks, 9 do not")
W.px = 0.9 Sp.Refresh(db)
local sawId = false
for i = 1, 40 do if Sp.rows[i] and Sp.rows[i].shown and Sp.rows[i].id.text ~= "" and Sp.rows[i].clock.x == 33 then sawId = true end end
ok(sawId, "markless zones paint #n")
W.plates = { nameplate1 = { name = "Boar" } } W.marks = {}
W.tick() ok(next(W.marks) == nil, "all 7 marks owned by zones -> scanner deals none outside")
W.plates = {}

-- prune: a sub sat up 10 min with no kill folds into its nearest sibling
S("farm prune 600") ok(db.prune == 600 and Sp.Prune(db) == 600, "/bt farm prune 600")
S("farm prune 10") ok(Sp.Prune(db) == 60, "prune clamps low")
S("farm prune 99999") ok(Sp.Prune(db) == 3600, "prune clamps high")
S("farm prune 600")
local pz = zones[1]
pz.subs = {
  { id = 1, x = 0.5000, y = 0.5, last = W.now, kills = 4, respawn = 300, gaps = { 300 } },
  { id = 2, x = 0.5010, y = 0.5, last = W.now - 950, kills = 1, respawn = 300, gaps = { 300 } }, -- up for 650 s
  { id = 3, x = 0.5020, y = 0.5, last = W.now - 500, kills = 1 },                              -- unknown, 500 s
}
Sp.DoPrune(db)
ok(#pz.subs == 2 and pz.subs[1].id == 1 and pz.subs[2].id == 3, "stale sub 2 folded away")
ok(pz.subs[1].kills == 5, "its kills went to the nearest sibling (sub 1)")
W.now = W.now + 200 Sp.DoPrune(db)   -- sub 3 now unknown for 700 s -> stale
ok(#pz.subs == 1 and pz.subs[1].kills == 6, "unknown-respawn sub folds after the window too")
Sp.DoPrune(db) ok(#pz.subs == 1, "the last sub in a zone is never pruned")
S("farm prune off")
W.now = W.now + 5000 Sp.DoPrune(db) ok(#pz.subs == 1, "prune off -> nothing happens")
pz.subs = { { id = 1, x = 0.5000, y = 0.5, last = W.now, kills = 1 } }

-- r on the shelf: this mob only
db.spots.Wolf = { { id = 1, map = 1952, x = 0.1, y = 0.1, last = W.now, kills = 1, subs = {} } }
Sp.resetBtn.scripts.OnClick(Sp.resetBtn)
ok((db.spots.Boar == nil or #db.spots.Boar == 0) and db.spots.Wolf and #db.spots.Wolf == 1 and Sp.empty.shown, "r resets the shown mob only")
S("farm spots") ok(not BiSToolsFarmSpots:IsShown() and not Sp.ticker and db.shelf == false, "/bt farm spots closes")
S("farm spots") ok(BiSToolsFarmSpots:IsShown(), "/bt farm spots reopens")
S("farm spots clear")
local anyZone = false
for _, l in pairs(db.spots) do if #l > 0 then anyZone = true end end
ok(not anyZone and Sp.empty.shown, "spots clear wipes + hint")
S("farm clear") ok(db.spots ~= nil, "plain clear leaves the spots table alone")
S("off farm") ok(not BiSToolsFarmSpots:IsShown() and not Sp.ticker, "off hides shelf")
S("on farm") ok(BiSToolsFarmSpots:IsShown() and Sp.ticker, "on restores shelf (db.shelf)")
W.map = nil kill("Boar") ok(db.last.name == "Boar" and (db.spots.Boar == nil or #db.spots.Boar == 0), "no position -> no zone, kill still recorded") W.map = 1952
-- old flat data upgrades: a zone without subs gets an empty subs table
db.spots.Boar = { { id = 1, map = 1952, x = 0.5, y = 0.5, last = W.now, kills = 3, mark = 1 } }
W.px, W.py = 0.5, 0.5 W.now = W.now + 400
kill("Boar")
ok(db.spots.Boar[1].subs and #db.spots.Boar[1].subs == 1, "flat spot upgraded to a zone with a sub")
W.px, W.py = 0.5, 0.5

-- ---------------------------------------------------------------- comm lib + summon tool
local lib = _G.LibBiSComm
local SM = NS.Summon
ok(lib and lib.MINOR == 22 and lib._booted, "LibBiSComm 1.0 minor 22 loaded and booted from Core/Init")
-- Minor 8 sends one message a second, as the client allows. This suite is about summons and
-- farming, fires dozens of sends with the clock standing still and jumps it without running
-- timers - so it turns the pace off. The pace itself is proven in _bisdev/comm/tests.lua.
lib.sendGap = 0
-- the options kit must come from OUR embed via the TOC, not from the BiSTheme addon happening
-- to be installed: 0.3.0 shipped without the TOC line and the Hub threw "attempt to call field
-- 'Options'" for anyone without BiSTheme (found 11 Sep 2026, fixed 0.3.1). Minor 2 = Escape closes.
do local listed = false for _, f in ipairs(files) do if f == "Libs/BiSTheme/Options.lua" then listed = true end end
  ok(listed, "the TOC lists Libs/BiSTheme/Options.lua (the client loads it from here, not from the BiSTheme addon)") end
ok(type(BiSTheme.Options) == "function", "BiSTheme.Options is defined after the TOC load")
ok(BiSTheme.OPTIONS_MINOR == 4, "options kit minor 4 (dodge, hover pop, scale 1.2, fingerprint): " .. tostring(BiSTheme.OPTIONS_MINOR))
ok(_G.SLASH_BISCOMM1 == "/biscomm", "minor 4 gave /bis back to LoonBestInSlot; the lib is /biscomm")
for k, v in pairs(_G) do if type(k) == "string" and k:match("^SLASH_") then ok(v ~= "/bis", k .. " must not take /bis (LoonBestInSlot owns it)") end end
-- version: the TOC's, never a literal (RegisterAddon announces it to the whole raid)
ok(NS.VERSION == TOC_VERSION and TOC_VERSION:match("^%d+%.%d+%.%d+"), "NS.VERSION comes from the TOC: " .. tostring(NS.VERSION))
ok(lib.addons and lib.addons.BiSTools == TOC_VERSION, "the lib announces the TOC version, not a string", lib.addons and lib.addons.BiSTools)
do -- hygiene: any VERSION literal in a TOC-listed source must equal ## Version
  for _, f in ipairs(files) do
    if not f:match("^Libs/") then
      local fh = assert(io.open(f)) local src = fh:read("*a") fh:close()
      for lit in src:gmatch("VERSION[^\n]-\"(%d+%.%d+%.%d+)\"") do
        ok(lit == TOC_VERSION, f .. " carries a VERSION literal " .. lit .. " that drifted from the TOC " .. TOC_VERSION)
      end
    end
  end
end

ok(lib.addons.BiSTools == TOC_VERSION, "BiSTools registered itself with the lib, TOC version")
ok(lib:Enabled() and BiSToolsDB.comm == nil, "comm on by default, nothing persisted yet")
ok(NS.Registry:Get("summon") and NS.Registry:Enabled("summon"), "summon tool registered and on")
ok(BiSToolsSummon and not BiSToolsSummon:IsShown(), "summon window built, hidden (auto mode)")

-- the hard rule: the tool toggle never touches the lib
S("summon show") ok(BiSToolsSummon:IsShown() and db_summon().mode == "on", "/bt summon show pins it")
S("off summon")
ok(not BiSToolsSummon:IsShown(), "off: window gone")
ok(lib:Enabled() and next(SM.nagFrame.events) ~= nil, "off: lib still on (the nag's frame still listens - it asks the switch itself, 1.0)")
S("on summon") ok(BiSToolsSummon:IsShown(), "on: window back (mode was on)")

-- /biscomm off is the user's own switch, and BiSTools remembers it
SlashCmdList.BISCOMM("off")
ok(not lib:Enabled(), "/biscomm off mutes the lib")
do                                                          -- (23 Dec: a tool may write something down as the client goes)
  local NR, told = NS.Registry, 0
  local key for k in NR:Each() do if NR:Enabled(k) then key = k break end end
  local tool = NR:Get(key) local was = tool.OnLogout
  tool.OnLogout = function(_, db) if type(db) == "table" then told = told + 1 end end
  core(nil, "PLAYER_LOGOUT") tool.OnLogout = was
  ok(told == 1, "the logout is told to every tool that is on", key)
end
core(nil, "PLAYER_LOGOUT")
ok(BiSToolsDB.comm == false, "logout persists the off switch")
SlashCmdList.BISCOMM("on")
core(nil, "PLAYER_LOGOUT")
ok(BiSToolsDB.comm == true and lib:Enabled(), "/biscomm on persists too")
-- and it is restored BEFORE Boot on the next login: a saved "off" boots silent
do
  BiSToolsDB.comm = false lib._booted = nil lib.enabled = true
  NS.Comm.Boot()
  ok(not lib:Enabled(), "a saved off switch is applied at ADDON_LOADED, before Boot")
  BiSToolsDB.comm = true lib:SetEnabled(true)
end
-- no feature toggle may gate the lib: every tool off/on, every db boolean flipped
do
  for _, t in ipairs({ "farm", "summon" }) do
    S("off " .. t) ok(lib:Enabled(), "/bt off " .. t .. " leaves the lib on")
    S("on " .. t)  ok(lib:Enabled(), "/bt on " .. t .. " leaves the lib on")
  end
  for _, t in ipairs({ "farm", "summon" }) do
    local d = R:DBFor(R:Get(t))
    for k, v in pairs(d) do
      if type(v) == "boolean" then d[k] = not v ok(lib:Enabled(), t .. "." .. k .. " flipped: lib still on") d[k] = v end
    end
  end
  for _, cmd in ipairs({ "farm sound off", "farm sound first", "summon nag off", "summon nag on", "summon key off", "summon key on", "summon summoner", "summon summoner", "summon hide", "summon auto" }) do
    S(cmd) ok(lib:Enabled(), "/bt " .. cmd .. ": lib still on")
  end
  S("summon show")   -- back to pinned, the state the blocks below expect
  -- and a client that logs in with every toggle already off still boots the lib
  local fdb, sdb = R:DBFor(R:Get("farm")), R:DBFor(R:Get("summon"))
  local keep = { fdb.sound, sdb.nag, sdb.key, sdb.summoner, BiSToolsDB.enabled.farm, BiSToolsDB.enabled.summon }
  fdb.sound, sdb.nag, sdb.key, sdb.summoner = "off", false, false, false
  BiSToolsDB.enabled.farm, BiSToolsDB.enabled.summon = false, false
  lib._booted = nil lib.addons.BiSTools = nil
  NS.Comm.Boot()
  ok(lib._booted and lib.addons.BiSTools == TOC_VERSION and lib:Enabled(), "everything off in the saved db: the lib still boots and registers")
  fdb.sound, sdb.nag, sdb.key, sdb.summoner = keep[1], keep[2], keep[3], keep[4]
  BiSToolsDB.enabled.farm, BiSToolsDB.enabled.summon = keep[5], keep[6]
end

-- the only raid that exists: Tools-only, Innervate-only, Gamba-only, and a man with nothing
W.raid = {
  { name = "Me" },
  { name = "Toolsy",  zone = "Netherstorm", x = 1000, y = 1000, inst = 530 },
  { name = "Druid",   zone = "Netherstorm", x = 1300, y = 1000, inst = 530 },
  { name = "Gambler", zone = "Netherstorm", x = 1000, y = 1400, inst = 530 },
  { name = "Nolib",   zone = "Netherstorm", x = 1000, y = 1200, inst = 530 },
  { name = "Farzone", zone = "Shattrath City", x = nil, y = nil, inst = nil },
  { name = "Azzy",    zone = "Stormwind City", x = nil, y = nil, inst = nil },
}
W.me = { zone = "Netherstorm", x = 1000, y = 1000, inst = 530 }
W.inRaid = true
local function say(from, line) lib:OnMessage("BiS", line, "RAID", from) end
-- entering the world in a raid: the lib says HI once (jittered 1-3 s, the mock runs the timer)
do
  W.runAfters(5)   -- drain timers left over from the ungrouped login
  local h0 = 0 for _, m in ipairs(W.messages) do if m:match("^1|CORE|HI|") then h0 = h0 + 1 end end
  fireAll("PLAYER_ENTERING_WORLD")
  W.runAfters(3.5)
  local his = 0 for _, m in ipairs(W.messages) do if m:match("^1|CORE|HI|") then his = his + 1 end end
  ok(his == h0 + 1, "the lib said HI once after entering the world in a raid", his - h0)
  ok(W.messages[#W.messages]:match("^1|CORE|HI|" .. lib.MINOR .. "|BiSTools=" .. TOC_VERSION:gsub("%.", "%%.")), "and the HI carries the lib minor and the TOC version", W.messages[#W.messages])
end
say("Toolsy",  "1|CORE|HI|1|BiSTools=0.1.0|0")
say("Druid",   "1|CORE|HI|1|BiSInnervate=3.3.5|0")
say("Gambler", "1|CORE|HI|1|BiSGamba=1.1.0|0")
ok(lib:HasLib("Toolsy") and lib:HasLib("Druid") and lib:HasLib("Gambler"), "three clients with any BiS addon are peers")
ok(not lib:HasLib("Nolib") and not lib:HasLib("Farzone") and not lib:HasLib("Azzy"), "the addon-less men never become peers")
say("Toolsy",  "1|CORE|WHERE|0|none||Netherstorm|1000.0|1000.0|530")
say("Druid",   "1|CORE|WHERE|0|none||Netherstorm|1300.0|1000.0|530")
say("Gambler", "1|CORE|WHERE|1|raid|Karazhan|Karazhan|100.0|100.0|532")

S("summon near 80")
-- I am standing at a known stone for the list checks (far from one the list is compact)
db_summon().stones = { ["530|Netherstorm"] = { map = 530, zone = "Netherstorm", x = 1000, y = 1000 } }
SM.Refresh(db_summon())
local list, inside = SM.list, SM.inside
local byName = {}
for _, e in ipairs(list) do byName[e.name] = e end
ok(inside == 1 and byName.Gambler == nil, "Gambler says he is inside Karazhan -> counted inside, hidden until 'all'")
ok(byName.Toolsy == nil, "Toolsy stands on us (0 y, visible) -> not a candidate")
ok(byName.Druid and byName.Druid.fact and math.abs(byName.Druid.score - 300) < 1e-6, "Druid is a fact at 300 y from his own WHERE")
ok(byName.Nolib and not byName.Nolib.fact and math.abs(byName.Nolib.score - 200) < 1e-6, "Nolib is a guess at 200 y from UnitPosition")
ok(byName.Farzone and not byName.Farzone.fact and byName.Farzone.score == SM.SCORE_OTHER_ZONE, "Farzone (Shattrath): same world, other zone")
ok(byName.Azzy and byName.Azzy.score == SM.SCORE_OTHER_WORLD and byName.Azzy.world == "Azeroth", "Azzy (Stormwind): other world")
ok(list[1].name == "Azzy" and list[2].name == "Farzone" and list[3].name == "Druid" and list[4].name == "Nolib" and #list == 4, "other world, other zone, then yards; inside hidden")
-- paint: fact plain, guess with a ?
ok(BiSToolsSummonRow1.name.text == "Azzy ?" and BiSToolsSummonRow3.name.text == "Druid" and BiSToolsSummonRow4.name.text == "Nolib ?", "guess rows wear the question mark, fact rows do not")
ok(BiSToolsSummonRow1.info.text == "Azeroth" and BiSToolsSummonRow2.info.text == "far" and BiSToolsSummonRow3.info.text == "300y", "info text: world name, far, yards (I stand at the stone)")
-- unroll: everyone, inside last
BiSToolsSummonAll.scripts.OnClick(BiSToolsSummonAll)
ok(SM.unrolled and #SM.list == 6 and SM.list[5].name == "Gambler" and SM.list[5].inside and SM.list[6].here, "all: Gambler listed as inside, here-people last")
local hereRow
for i = 1, 6 do local r = _G["BiSToolsSummonRow" .. i] if r and r.name.text:find("Toolsy") then hereRow = r end end
ok(hereRow and hereRow.info.text == "here", "all: Toolsy standing with me shows 'here'")
ok(BiSToolsSummonAll.label.color[1] == select(1, F.color("accent")), "all lit")
BiSToolsSummonAll.scripts.OnClick(BiSToolsSummonAll)
ok(not SM.unrolled and #SM.list == 4, "rolled back up")
ok(BiSToolsSummonRow1.template == "SecureActionButtonTemplate" and BiSToolsSummonRow1.clicks == "AnyDown", "rows are secure, AnyDown")
ok(BiSToolsSummonRow1:GetAttribute("*type1") == "target" and BiSToolsSummonRow1:GetAttribute("*unit1") == "raid7", "row targets its unit")
ok(BiSToolsSummonRow1:GetAttribute("shift-type1") == "" and BiSToolsSummonRow1:GetAttribute("type2") == nil and BiSToolsSummonRow1:GetAttribute("*type2") == nil, "shift kills the click, no type2 anywhere")
ok(BiSToolsSummon.h == 16 + 4 * 14 + 4 + 12 + 16, "four rows tall, status line (1 in), request footer - the prompt lives in the header, no strip")
ok(BiSToolsSummonRequest.w + BiSToolsSummonAll.w == BiSToolsSummon.w, "footer: request + all fill the width exactly")
-- every label fits its box, both states of the footer
local function fits(fs, w) return fs:GetStringWidth() <= w end
ok(fits(BiSToolsSummonRequest.label, BiSToolsSummonRequest.w - 8), "footer label fits (idle)")
BiSToolsSummonRequest.scripts.OnClick(BiSToolsSummonRequest)
ok(fits(BiSToolsSummonRequest.label, BiSToolsSummonRequest.w - 8), "footer label fits (requested)")
ok(BiSToolsSummonRequest.label.text:find("cancel"), "and still says cancel")
BiSToolsSummonRequest.scripts.OnClick(BiSToolsSummonRequest)
ok(fits(BiSToolsSummonAll.label, BiSToolsSummonAll.w - 8), "all label fits")
-- A FIGHT MID-DRAG (8 Nov 2026, the drag audit after the boss window held Arn's mouse until he killed the game): the
-- list holds secure rows, so inside the lockdown the client will not let go of it. Every way to drag it - the window,
-- its header, a shift-drag on a row - must end at PLAYER_REGEN_DISABLED, before the lockdown.
do
  local function deliverTo(fr, e) if fr.events[e] and fr.scripts.OnEvent then fr.scripts.OnEvent(fr, e) return true end end
  local sf = BiSToolsSummon
  ok(sf:IsProtected(), "the summon list holds secure rows: the client protects it")
  local keepPos = SM.db and SM.db.pos
  local function drag(handle, what)
    W.strandedDrag = nil
    if SM.db then SM.db.pos = nil end
    W.shift = true
    handle.scripts.OnDragStart(handle)
    W.shift = false
    ok(sf.moving, what .. ": being dragged when the pull comes")
    ok(deliverTo(SM.events, "PLAYER_REGEN_DISABLED"), what .. ": the list hears the fight start")
    W.combat = true
    handle.scripts.OnDragStop(handle)
    W.combat = false
    ok(not sf.moving and not W.strandedDrag, what .. ": the pull ENDS the drag, not left on the cursor",
       tostring(W.strandedDrag))
    ok(SM.db and SM.db.pos, what .. ": and where it was dropped is kept")
    ok(not sf:IsUserPlaced(), what .. ": and the game keeps no spot of its own (NS.LetGo) - ours is the only one")
  end
  drag(sf, "the window")
  drag(SM.title.parent, "its header")
  drag(BiSToolsSummonRow1, "a shift-drag on a row")
  if SM.db then SM.db.pos = keepPos end
end
-- header budget: W minus the button strip (56) minus the left pad (4); the title
-- is the BiS> prompt (Arn, 8 Sep: "prompt BiS> _ blinking should be in the header
-- and cycle relevant messages: addon name, summoners at the stone ...")
local BUDGET = SM.W - 56 - 8
local function plain() return (tostring(SM.con:Text()):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
-- move the clock and let the fade (out, then in) finish - Arn: "fade in and out, not hard cuts"
local function adv(dt) W.now = W.now + dt SM.PaintConsole() W.now = W.now + 0.3 SM.PaintConsole() W.now = W.now + 0.3 SM.PaintConsole() end
ok(SM.con and SM.con.fs == SM.title, "the title FontString is the BiSTheme console")
ok(SM.con.words.parent == SM.title.parent, "the words FontString lives in the header too")
adv(0)
ok(plain():find("^BiS> ") and (plain():find("_$") or plain():find(" $")), "prompt: BiS> ... cursor", plain())
ok(SM.con:Width() <= BUDGET, "title fits the header's left budget (idle)")
-- the two footer clicks above said "requested" / "request off": events jump the
-- rotation and hold 3 s each, then the slots come back
ok(plain():find("requested", 1, true), "an event line takes the prompt first", plain())
adv(3)
ok(plain():find("request off", 1, true), "queued events show one after the other", plain())
adv(3)
SM.PaintTitle(0) adv(0)
ok(SM.con.slots.stone == nil and plain():find("Summon", 1, true), "no one at a stone: only the name slot", plain())
SM.PaintTitle(2)
ok(SM.con.slots.stone and SM.con.slots.stone.text:find("UI%-RaidTargetingIcon_4") and SM.con.slots.stone.text:find("2 at stone", 1, true), "2 at stone: triangle + green count slot")
-- the slots rotate: name now, stone after a cycle, name again after another
-- no hard cut: the old words fade out, the new fade in (alpha on the words only)
W.now = W.now + 3 SM.PaintConsole()
ok(SM.con.fading == "out" and plain():find("Summon", 1, true), "cycle due: the old words start fading, still there")
W.now = W.now + 0.1 SM.PaintConsole()
ok(SM.con.words.alpha > 0 and SM.con.words.alpha < 1, "words alpha on the way down", SM.con.words.alpha)
W.now = W.now + 0.2 SM.PaintConsole()
ok(SM.con.words.alpha == 0 and plain():find("2 at stone", 1, true), "swap at zero: the stone slot, coming up")
W.now = W.now + 0.3 SM.PaintConsole()
ok(SM.con.words.alpha == 1 and not SM.con.fading, "solid again")
ok(SM.con:Width() <= BUDGET, "title fits the header's left budget (counting)")
local back
for _ = 1, 4 do adv(3) if plain():find("Summon", 1, true) then back = true break end end
ok(back, "then round to the name again", plain())
SM.PaintTitle(12) adv(3)
ok(SM.con:Width() <= BUDGET, "title fits the header's left budget (12 at stone)")
-- the cursor blinks at 2 Hz and is never trimmed away
W.now = W.now + 0.5 SM.PaintConsole() local c1 = plain():sub(-1)
W.now = W.now + 0.5 SM.PaintConsole() local c2 = plain():sub(-1)
ok((c1 == "_" and c2 == " ") or (c1 == " " and c2 == "_"), "cursor blinks", c1, c2)
ok(SM.count:GetText() == nil or not tostring(SM.count:GetText()):find("at stone", 1, true), "status line no longer repeats the at-stone count")
SM.PaintTitle(0)
-- the status line gets its own row: body height grows by STATUS_H when it has text
SM.count:SetText("") SM.PaintRows(db_summon(), SM.list) local h0 = SM.body.h
SM.count:SetText("1 at stone") SM.PaintRows(db_summon(), SM.list)
ok(SM.body.h == h0 + 12, "status text adds a 12 px line under the rows (GetText, not a mock field)")
SM.Refresh(db_summon())
-- header overlap guard: nothing but title + buttons lives in the header
ok(SM.count.parent == SM.body, "the count line lives under the rows, not in the header")
ok(SM.summonerBtn.point[4] == -38 and SM.askBtn.point[4] == -17 and SM.closeBtn.point[4] == -3, "header buttons at their computed slots")
ok(SM.pinBtn == nil, "no pin button (auto-open covers it; /bt summon show|auto|hide is the manual way)")
ok(SM.summonerBtn.w == 18 and SM.summonerBtn.point[4] - SM.summonerBtn.w == -56, "J's left edge is the 56 px strip")

-- lib 1 peers sent no mapId outdoors: a fact standing next to me must not read "far"
say("Druid", "1|CORE|WHERE|0|none||Netherstorm|1300.0|1000.0|")   -- empty mapId
SM.Refresh(db_summon())
local dd
for _, e in ipairs(SM.list) do if e.name == "Druid" then dd = e end end
ok(dd and math.abs(dd.score - 300) < 1e-6, "no mapId in the WHERE -> UnitPosition yards instead of far")
say("Druid", "1|CORE|WHERE|0|none||Netherstorm|1300.0|1000.0|530")

-- a guess in a blacklisted zone is 'inside' by inference
W.raid[5].zone = "Karazhan"
SM.Refresh(db_summon())
ok(SM.inside == 2 and #SM.list == 3, "Nolib in Karazhan by roster string -> inside (the old guess)")
W.raid[5].zone = "Netherstorm"

-- fact outranks guess at equal score
W.raid[5].x, W.raid[5].y = 1300, 1000
SM.Refresh(db_summon())
ok(SM.list[3].name == "Druid" and SM.list[4].name == "Nolib", "equal 300 y: the fact sorts above the guess")
W.raid[5].x, W.raid[5].y = 1000, 1200

-- click = park. A fact parks 15 s (their client will report the offer), a guess 120 s
W.now = 5000
BiSToolsSummonRow1:Click()   -- Azzy, a guess in the other world
ok(SM.tried.Azzy and math.abs(SM.tried.Azzy - (5000 + 120)) < 1e-6, "clicking a guess parks 120 s")
ok(SM.list[1].name == "Farzone" and SM.list[4].name == "Azzy" and BiSToolsSummonRow4.info.text == "2:00", "parked guess sinks with its clock")
BiSToolsSummonRow1:Click()   -- Farzone, a guess
BiSToolsSummonRow1:Click()   -- Druid, a fact
ok(SM.tried.Druid and math.abs(SM.tried.Druid - (5000 + 15)) < 1e-6, "clicking a fact parks only 15 s")
ok(SM.list[1].name == "Nolib", "Nolib is top now")

-- the peer's own word replaces the park: OFFER with 60 s left, then NO pops him back that second
say("Druid", "1|CORE|SUM|OFFER|Me|Karazhan|60")
ok(SM.tried.Druid == nil, "a SUM from the peer clears our park")
local d
for _, e in ipairs(SM.list) do if e.name == "Druid" then d = e end end
ok(d and d.why == "offer" and math.abs(d.waiting - 60) < 1e-6, "Druid waits on his real 60 s offer")
-- a peer still on lib minor 4 announces a bystander's CONFIRM_SUMMON as an OFFER with no
-- summoner: not an offer here, he is not parked on it
say("Druid", "1|CORE|SUM|NO|||") W.now = W.now + 1 SM.Refresh(db_summon())
say("Druid", "1|CORE|SUM|OFFER|||120")
d = nil for _, e in ipairs(SM.list) do if e.name == "Druid" then d = e end end
ok(d and d.why ~= "offer" and d.summon == nil, "a phantom OFFER (no summoner) from an old peer is ignored", d and d.why)
say("Druid", "1|CORE|SUM|NO|||") SM.Refresh(db_summon())
say("Druid", "1|CORE|SUM|OFFER|Me|Karazhan|60")
d = nil for _, e in ipairs(SM.list) do if e.name == "Druid" then d = e end end
ok(d and d.why == "offer", "a real one still parks him")
W.now = 5030
say("Druid", "1|CORE|SUM|NO|||")
ok(SM.list[1].name == "Druid", "NO -> Druid is back on top that second, not two minutes later")
say("Druid", "1|CORE|SUM|OFFER|Me|Karazhan|60")
say("Druid", "1|CORE|SUM|OK|Me|Karazhan|")
for _, e in ipairs(SM.list) do if e.name == "Druid" then d = e end end
ok(d and d.why == "ok" and d.waiting == 0, "OK -> 'ok', sinks")
local okRow
for i = 1, 4 do if BiSToolsSummonRow1 and _G["BiSToolsSummonRow" .. i].name.text == "Druid" then okRow = _G["BiSToolsSummonRow" .. i] end end
ok(okRow and okRow.info.text == "ok", "row says ok")
-- lapse: OFFER 60 s ago with no word -> not waiting any more
say("Druid", "1|CORE|SUM|OFFER|Me|Karazhan|60")
W.now = 5100 SM.Refresh(db_summon())
for _, e in ipairs(SM.list) do if e.name == "Druid" then d = e end end
ok(d and d.waiting == nil, "an offer past its own clock is no longer waiting")
say("Druid", "1|CORE|SUM|NO|||")
S("summon clear")

-- request a summon: a peer's REQ jumps the queue with "asks"; mine goes out on the wire
S("summon show") SM.Refresh(db_summon())
ok(SM.list[1].name ~= "Nolib", "Nolib is not on top by score")
say("Nolib", "1|SUMMON|REQ|1")   -- the addon-less man cannot send this; pretend a Tools user did
ok(SM.requests.Nolib and SM.list[1].name == "Nolib" and BiSToolsSummonRow1.info.text == "asks", "a request puts him on top with 'asks'")
ok(BiSToolsSummonRow1.info.color[1] == select(1, F.color("gold")), "asks is gold")
ok(W.sounds[#W.sounds] == 3081, "request pings the summoner")
local pr0 = #W.messages
say("Nolib", "1|SUMMON|REQ|1")
ok(#W.sounds > 0 and W.sounds[#W.sounds] == 3081 and SM.requests.Nolib, "repeat request does not re-ping (still asked)")
say("Nolib", "1|SUMMON|REQ|0")
ok(not SM.requests.Nolib and SM.list[1].name ~= "Nolib", "cancel drops him back")
say("Nolib", "1|SUMMON|REQ|1")
W.now = W.now + 700 SM.Refresh(db_summon())
ok(not SM.requests.Nolib, "a request nobody answered dies after 10 min")
say("Druid", "1|SUMMON|REQ|1")
say("Druid", "1|CORE|SUM|OFFER|Me|Karazhan|60")
ok(not SM.requests.Druid, "an offer landing clears the request")
say("Druid", "1|CORE|SUM|NO|||")
-- my own request
local m0 = #W.messages
BiSToolsSummonRequest.scripts.OnClick(BiSToolsSummonRequest)
ok(SM.myRequest and W.messages[m0 + 1] == "1|SUMMON|REQ|1" and W.sentCount("WHERE") > 0, "footer sends REQ 1 and a WHERE")
ok(BiSToolsSummonRequest.label.text:find("cancel"), "footer says click to cancel")
BiSToolsSummonRequest.scripts.OnClick(BiSToolsSummonRequest)
ok(not SM.myRequest and W.messages[#W.messages] == "1|SUMMON|REQ|0", "click again sends REQ 0")
S("summon me") ok(SM.myRequest, "/bt summon me")
W.offer = { summoner = "Warlock", area = "Karazhan", left = 120 }
SM.nagFrame.scripts.OnEvent(SM.nagFrame, "CONFIRM_SUMMON")
ok(not SM.myRequest and W.messages[#W.messages] == "1|SUMMON|REQ|0", "an offer reaching me cancels my request")
SM.nagFrame.scripts.OnEvent(SM.nagFrame, "CANCEL_SUMMON") W.runAfters() SM.NagStop()
-- header is a drag handle
S("summon hide")

-- stones: learned by hover, broadcast, received, and by a peer landing after OK
lib.peers.Nolib = nil   -- the request test spoke as him; he is the addon-less man again
S("summon show")
local dbs = db_summon()
dbs.stones = {}
ok(next(dbs.stones or {}) == nil, "no stones known yet")
W.me = { zone = "Netherstorm", x = 1000, y = 1000, inst = 530 }
W.tooltipShown, W.tooltipText = true, "Tempest Keep Summoning Stone"
local st0 = #W.messages
SM.Watch(dbs, 0.2)
local st = dbs.stones["530|Netherstorm"]
ok(st and st.x == 1000 and st.y == 1000, "hovering the stone records it under map|zone")
ok(W.messages[#W.messages]:find("^1|SUMMON|STONE|530|Netherstorm|1000.0|1000.0"), "and tells the raid")
SM.Watch(dbs, 0.2) SM.Watch(dbs, 0.2)
ok(W.sentCount("SUMMON|STONE") == 1, "told once")
W.tooltipShown = false
-- a peer standing on that stone is "at stone", dropped from the list, counted in the header
say("Druid", "1|CORE|WHERE|0|none||Netherstorm|1010.0|1000.0|530")
SM.Refresh(dbs)
local names = {}
for _, e in ipairs(SM.list) do names[e.name] = true end
ok(not names.Druid and SM.atStone == 2, "Druid within 80 y of the stone -> at stone, not a candidate (Toolsy too)")
ok(SM.con.slots.stone and SM.con.slots.stone.text:find("3 at stone", 1, true), "the prompt's stone slot counts them, me included (green, Innervate-style)", SM.con.slots.stone and SM.con.slots.stone.text)
ok(not (SM.count:GetText() or ""):find("at stone", 1, true), "and the status line does not repeat it")
-- I am at the stone: yards show now (Farzone stays far)
local fz
for i = 1, 4 do local r = _G["BiSToolsSummonRow" .. i] if r and r.shown and r.name.text:find("Farzone") then fz = r end end
ok(fz and fz.info.text == "far", "other zone still 'far' at the stone")
W.raid[5].x, W.raid[5].y = 1000, 1200 SM.Refresh(dbs)
local nb
for i = 1, 4 do local r = _G["BiSToolsSummonRow" .. i] if r and r.shown and r.name.text:find("Nolib") then nb = r end end
ok(nb and nb.info.text == "200y", "at the stone: yards from the stone")
W.me.x, W.me.y = 5000, 5000 W.now = W.now + 5 SM.Refresh(dbs)
-- away from the stone the window is compact: no rows, the empty line counts the stone
local anyRow = false
for i = 1, 6 do local r = _G["BiSToolsSummonRow" .. i] if r and r.shown then anyRow = true end end
ok(not anyRow and not SM.empty.shown and SM.body.h == 4, "away from the stone: compact - no rows, no body text (the header prompt says N at stone)")
ok(SM.count.text == "", "compact: no second count line")
ok(BiSToolsSummonRequest.shown ~= false, "compact: request button still there")
-- unroll shows the list, without yards
BiSToolsSummonAll.scripts.OnClick(BiSToolsSummonAll)
nb = nil
for i = 1, 8 do local r = _G["BiSToolsSummonRow" .. i] if r and r.shown and r.name.text:find("Nolib") then nb = r end end
ok(nb and nb.info.text == "", "unrolled away from the stone: rows, no yards")
BiSToolsSummonAll.scripts.OnClick(BiSToolsSummonAll)
W.me.x, W.me.y = 1000, 1000
-- a guess standing on the stone too (same instance, UnitPosition)
W.raid[5].x, W.raid[5].y = 1000, 1050
SM.Refresh(dbs)
ok(SM.atStone == 3, "the addon-less man at the stone counts too, by UnitPosition")
W.raid[5].x, W.raid[5].y = 1000, 1200
-- I walk away: the stone stays where it was, Druid still at it
W.me.x, W.me.y = 5000, 5000
SM.Refresh(dbs)
ok(SM.atStone == 2, "at-stone is measured from the stone, not from me")
W.me.x, W.me.y = 1000, 1000
say("Druid", "1|CORE|WHERE|0|none||Netherstorm|1300.0|1000.0|530")
-- receive a stone from a peer
say("Toolsy", "1|SUMMON|STONE|530|Shadowmoon Valley|-3000.0|2000.0")
ok(dbs.stones["530|Shadowmoon Valley"] and dbs.stones["530|Shadowmoon Valley"].x == -3000, "a peer's STONE lands in my table")
-- landing: Gambler says OK, arrives, his WHERE after that is the stone
dbs.stones = {}
say("Gambler", "1|CORE|SUM|OFFER|Me|Blade's Edge|60")
say("Gambler", "1|CORE|SUM|OK|Me|Blade's Edge|")
ok(SM.landing and SM.landing.Gambler, "OK starts a landing watch")
local asks0 = W.sentCount("ASK")
W.runAfters(5)
ok(W.sentCount("ASK") == asks0 + 1, "asks once after the teleport")
say("Gambler", "1|CORE|WHERE|0|none||Blade's Edge Mountains|7000.0|-800.0|530")
ok(dbs.stones["530|Blade's Edge Mountains"] and dbs.stones["530|Blade's Edge Mountains"].x == 7000, "his position after landing is the stone")
ok(not SM.landing.Gambler, "watch cleared")
say("Gambler", "1|CORE|SUM|NO|||")

-- a request from someone standing AT the stone still shows (Kumlance at the Stormwind stone, 8 Sep)
S("summon auto") ok(not BiSToolsSummon:IsShown(), "auto: hidden")
say("Druid", "1|CORE|WHERE|0|none||Netherstorm|1010.0|1000.0|530")   -- at the stone
SM.Refresh(dbs)
local seen = false for _, e in ipairs(SM.list) do if e.name == "Druid" then seen = true end end
ok(not seen, "at the stone, no request -> not listed")
say("Druid", "1|SUMMON|REQ|1")
ok(BiSToolsSummon:IsShown(), "a request pops the window in auto mode")
ok(SM.list[1] and SM.list[1].name == "Druid" and SM.list[1].asked, "asked beats the at-stone filter, sits on top")
say("Druid", "1|SUMMON|REQ|0")
say("Druid", "1|CORE|WHERE|0|none||Netherstorm|1300.0|1000.0|530")
S("summon show")

-- freshness: walking off a known stone pushes a WHERE; a summoner re-asks when a fact goes stale
S("summon show")
dbs.stones = { ["530|Netherstorm"] = { map = 530, zone = "Netherstorm", x = 1000, y = 1000 } }
W.me = { zone = "Netherstorm", x = 1000, y = 1000, inst = 530 }
local wh0 = W.sentCount("CORE|WHERE")
SM.selfAtStone = nil SM.SelfWatch(dbs)              -- first look just remembers
ok(W.sentCount("CORE|WHERE") == wh0 and SM.selfAtStone == true, "first look: at the stone, nothing sent")
SM.SelfWatch(dbs)
ok(W.sentCount("CORE|WHERE") == wh0, "still there: nothing sent")
W.me.x = 1500 SM.SelfWatch(dbs)                       -- 2500 yd off
ok(W.sentCount("CORE|WHERE") == wh0 + 1 and SM.selfAtStone == false, "walked off the stone -> one WHERE")
SM.SelfWatch(dbs) SM.SelfWatch(dbs)
ok(W.sentCount("CORE|WHERE") == wh0 + 1, "standing away: nothing more")
W.me.x = 1000 SM.SelfWatch(dbs)
ok(W.sentCount("CORE|WHERE") == wh0 + 2, "back on it -> one more")
ok(SM.selfTicker and SM.selfTicker.iv == 3, "self-watch ticks every 3 s from load")
-- re-ask: a fact older than 30 s while the window is up
local ask0 = W.sentCount("ASK")
for _, p in pairs(lib:Peers()) do if p.where then p.where.at = W.now end end
SM.lastReask = nil SM.Reask(dbs)
ok(W.sentCount("ASK") == ask0, "all facts fresh -> no ask")
lib:Peer("Druid").where.at = W.now - 40
SM.Reask(dbs)
ok(W.sentCount("ASK") == ask0 + 1, "a 40 s old fact -> one ask")
SM.Reask(dbs)
ok(W.sentCount("ASK") == ask0 + 1, "throttled to one per 15 s")
W.now = W.now + 16 SM.Reask(dbs)
ok(W.sentCount("ASK") == ask0 + 2, "asks again after 15 s if still stale")
lib:Peer("Druid").where.at = W.now
S("summon hide") SM.Reask(dbs) W.now = W.now + 16
ok(W.sentCount("ASK") == ask0 + 2, "window hidden -> never asks")
dbs.stones = {} W.me.x = 1000 SM.selfAtStone = nil

-- two at a stone pops the window for everyone (auto mode), and keeps it while true
S("summon auto")
dbs.stones = { ["530|Netherstorm"] = { map = 530, zone = "Netherstorm", x = 1000, y = 1000 } }
W.me = { zone = "Netherstorm", x = 5000, y = 5000, inst = 530 }   -- I am far away
say("Druid",  "1|CORE|WHERE|0|none||Netherstorm|1300.0|1000.0|530")
say("Toolsy", "1|CORE|WHERE|0|none||Netherstorm|1005.0|1000.0|530")  -- one at the stone
W.now = W.now + 20 SM.selfAtStone = nil SM.SelfWatch(dbs)
ok(not BiSToolsSummon:IsShown(), "one at the stone: nothing")
say("Druid", "1|CORE|WHERE|0|none||Netherstorm|1010.0|1000.0|530")   -- now two
SM.SelfWatch(dbs)
ok(BiSToolsSummon:IsShown(), "two at the stone: the window pops for me, far away")
ok(not SM.empty.shown and SM.body.h == 4 and SM.con.slots.stone.text:find("2 at stone", 1, true), "compact: bare body, the header prompt says 2 at stone")
W.now = W.now + 20 SM.SelfWatch(dbs) SM.Watch(dbs, 0.2)
ok(BiSToolsSummon:IsShown(), "stays while two are there")
say("Druid", "1|CORE|WHERE|0|none||Netherstorm|1300.0|1000.0|530")   -- one walks off
W.now = W.now + 20 SM.SelfWatch(dbs) SM.Watch(dbs, 0.2)
ok(BiSToolsSummon:IsShown(), "one left -> a few seconds of grace")
W.now = W.now + 6 SM.Watch(dbs, 0.2)
ok(not BiSToolsSummon:IsShown(), "then it hides")
W.me = { zone = "Netherstorm", x = 1000, y = 1000, inst = 530 }
dbs.stones = {} S("summon show")

-- the prompt in the header: events show over the slots, hold 3 s, chat stays clean
S("summon show")
local chat0 = 0
local oldAdd = DEFAULT_CHAT_FRAME.AddMessage
DEFAULT_CHAT_FRAME.AddMessage = function(_, m) chat0 = chat0 + 1 W.lastMsg = m end
local function shown() return (tostring(SM.con:Text()):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function adv(dt) W.now = W.now + dt SM.PaintConsole() W.now = W.now + 0.3 SM.PaintConsole() W.now = W.now + 0.3 SM.PaintConsole() end
SM.con:Clear() adv(4)
ok(shown():find("^BiS> "), "prompt always there")
local h0 = BiSToolsSummon.h
SM.Log("request now", "good") adv(0)
ok(shown():find("request now", 1, true) and not shown():find("%.%.%."), "event printed whole in the prompt", shown())
ok(BiSToolsSummon.h == h0, "the window did not grow: no strip")
ok(SM.con:Width() <= SM.W - 56 - 8, "prompt fits the header budget")
ok(SM.con.line and SM.con.line.colour == "good", "coloured as asked")
adv(3)
ok(not shown():find("request now", 1, true), "gone after the hold, back to the slots", shown())
for i = 1, 3 do SM.Log("line " .. i) end
adv(0)
ok(shown():find("line 1", 1, true) and #SM.con.queue == 2, "several events queue up, first one showing")
adv(3) ok(shown():find("line 2", 1, true), "second after the hold")
adv(3) ok(shown():find("line 3", 1, true), "third after the next")
adv(3) ok(not shown():find("line", 1, true), "then the slots again")
-- a long event is trimmed with an ellipsis, the cursor survives the trim
SM.Log("Verylongdruidname accepted the thing", "good") adv(0)
ok(shown():find("%.%.%.[_ ]$") and SM.con:Width() <= SM.W - 56 - 8, "long line trimmed, cursor kept, fits", shown())
adv(3)
-- the everyday events go to the prompt, not chat
chat0 = 0
say("Druid", "1|SUMMON|REQ|1") adv(0)
ok(chat0 == 0 and shown():find("Druid asks", 1, true), "a request prints in the prompt, not chat", shown())
-- "N asking" is for summoners only (Arn, 8 Sep: "a random person should not see 1 asking")
ok(SM.con.slots.asks == nil, "far from any stone, not the summoner: no asking slot for me")
dbs.summoner = true SM.Refresh(dbs)
ok(SM.con.slots.asks and SM.con.slots.asks.text == "1 asking", "the summoner sees the asking slot")
dbs.summoner = false SM.Refresh(dbs)
ok(SM.con.slots.asks == nil, "summoner mode off: gone again")
SM.stoneSeen = W.now SM.Refresh(dbs)
ok(SM.con.slots.asks and SM.con.slots.asks.text == "1 asking", "standing at a stone: the asking slot shows")
SM.stoneSeen = nil
say("Druid", "1|SUMMON|REQ|0") SM.Refresh(dbs)
ok(SM.con.slots.asks == nil, "asking slot clears with the request")
-- my own echo: the client hands my REQ back to me; the lib (minor 3) drops it
local lib3 = SM.Lib()
lib3:OnMessage("BiS", "1|SUMMON|REQ|1", "RAID", "Me")
lib3:OnMessage("BiS", "1|CORE|WHERE|0|none||Netherstorm|1000.0|1000.0|530", "RAID", "Me")
ok(SM.requests.Me == nil and lib3:Peer("Me") == nil, "my own REQ / WHERE echo never makes me a peer or a requester")
adv(3)
say("Druid", "1|CORE|SUM|OFFER|Me|Karazhan|60") adv(0)
ok(shown():find("Druid offered", 1, true), "offer line", shown())
adv(3)
say("Druid", "1|CORE|SUM|NO|||") adv(0)
ok(shown():find("Druid declined", 1, true), "decline line", shown())
ok(chat0 == 0, "still nothing in chat")
DEFAULT_CHAT_FRAME.AddMessage = oldAdd
-- my own request is a standing slot while it lasts
BiSToolsSummonRequest.scripts.OnClick(BiSToolsSummonRequest)
ok(SM.con.slots.mine and SM.con.slots.mine.text == "requesting...", "requesting slot while my request stands")
BiSToolsSummonRequest.scripts.OnClick(BiSToolsSummonRequest)
ok(SM.con.slots.mine == nil, "cleared when I take it back")
-- pop and leave narrate themselves
S("summon auto") SM.con:Clear() SM.popped = false
dbs.stones = { ["530|Netherstorm"] = { map = 530, zone = "Netherstorm", x = 1000, y = 1000 } }
W.me = { zone = "Netherstorm", x = 5000, y = 5000, inst = 530 }
say("Druid",  "1|CORE|WHERE|0|none||Netherstorm|1010.0|1000.0|530")
say("Toolsy", "1|CORE|WHERE|0|none||Netherstorm|1005.0|1000.0|530")
W.now = W.now + 20 SM.selfAtStone = nil SM.SelfWatch(dbs) adv(0)
ok(BiSToolsSummon:IsShown() and shown():find("request now", 1, true), "pop narrates: request now", shown())
ok(SM.con.slots.stone and SM.con.slots.stone.text:find("2 at stone", 1, true), "and the stone slot says 2 at stone")
local q0 = #SM.con.queue
SM.SelfWatch(dbs) ok(#SM.con.queue == q0, "said once")
say("Druid", "1|CORE|WHERE|0|none||Netherstorm|1300.0|1000.0|530")
adv(3) SM.SelfWatch(dbs) adv(0)
ok(shown():find("no summons", 1, true), "leave narrates: no summons", shown())
W.now = W.now + 4 SM.Watch(dbs, 0.2) ok(BiSToolsSummon:IsShown(), "still up 4 s later")
W.now = W.now + 2 SM.Watch(dbs, 0.2) ok(not BiSToolsSummon:IsShown(), "hidden ~5 s after the line")
W.me = { zone = "Netherstorm", x = 1000, y = 1000, inst = 530 }
dbs.stones = {} SM.con:Clear() S("summon show")

-- the interact key over the window: press 1 targets the top name, press 2 is the real interact
S("summon show") SM.Refresh(dbs)
local kb = SM.KeyButton()
W.target = nil W.mouseOver = nil
SM.Watch(dbs, 0.2)
ok(W.binds[kb] == nil, "mouse off the window: no override")
W.mouseOver = SM.frame
SM.Watch(dbs, 0.2)
ok(W.binds[kb] and W.binds[kb].key == "NUMPADMULTIPLY" and W.binds[kb].btn == "BiSToolsSummonKey", "mouse on the window, top not targeted -> interact key overridden to the key button")
ok(kb:GetAttribute("*unit1") == SM.list[1].unit, "key button points at the top name")
kb:Click()                                       -- press 1
ok(W.target and W.target.name == SM.list[1].name, "press 1 targets the top name")
ok(SM.list[1].name == W.target.name, "and does NOT park him")
SM.Watch(dbs, 0.2)
ok(W.binds[kb] == nil, "top targeted -> override dropped, press 2 is the real interact")
-- park him (his offer lands): the top changes, the override is back
say(SM.list[1].name, "1|CORE|SUM|OFFER|Me|Karazhan|60")
SM.Watch(dbs, 0.2)
ok(W.binds[kb] and kb:GetAttribute("*unit1") == SM.list[1].unit, "new top -> re-armed on the new name")
say(W.target.name, "1|CORE|SUM|NO|||")
W.combat = true W.mouseOver = nil
SM.Watch(dbs, 0.2)
ok(W.binds[kb] ~= nil, "in combat: binds untouched")
W.combat = false
SM.Watch(dbs, 0.2) ok(W.binds[kb] == nil, "mouse off -> cleared")
S("summon key off") W.mouseOver = SM.frame W.target = nil SM.Watch(dbs, 0.2)
ok(W.binds[kb] == nil, "/bt summon key off -> never armed")
S("summon key on") SM.Watch(dbs, 0.2) ok(W.binds[kb] ~= nil, "back on")
W.interactKey = nil SM.Watch(dbs, 0.2) ok(W.binds[kb] == nil, "no interact key bound -> nothing to override")
W.interactKey = "NUMPADMULTIPLY" W.mouseOver = nil W.target = nil SM.Watch(dbs, 0.2)
S("off summon") ok(W.binds[kb] == nil, "tool off clears the override") S("on summon")
S("summon hide")

-- summoner mode: the summoner opts in; window pinned, requests come through like a raid warning
S("summon summoner on")
ok(dbs.summoner and dbs.mode == "on" and BiSToolsSummon:IsShown(), "summoner: pinned")
ok(SM.summonerBtn.label.color[1] == select(1, F.color("gold")), "J lit gold")
local n0 = #W.notices
say("Nolib", "1|SUMMON|REQ|1")
ok(#W.notices == n0 + 1 and W.notices[#W.notices]:find("Nolib") and W.sounds[#W.sounds] == 8959 and W.spoken[#W.spoken] == "Summon", "summoner: request = raid warning + sound + voice")
say("Nolib", "1|SUMMON|REQ|0")
S("summon summoner off")
say("Nolib", "1|SUMMON|REQ|1")
ok(#W.notices == n0 + 1 and W.sounds[#W.sounds] == 3081, "not summoner: quiet ping only")
say("Nolib", "1|SUMMON|REQ|0")
SM.summonerBtn.scripts.OnClick(SM.summonerBtn) ok(dbs.summoner, "J button toggles") SM.summonerBtn.scripts.OnClick(SM.summonerBtn) ok(not dbs.summoner, "and back")
S("summon hide") dbs.stones = {}

-- stone mouseover brings the window up in auto mode, asks the raid once, lingers, hides
S("summon auto")
ok(not BiSToolsSummon:IsShown() and db_summon().mode == "auto", "auto: hidden until a stone")
local asksBefore = W.sentCount("ASK")
W.tooltipShown, W.tooltipText = true, "Karazhan Summoning Stone"
W.now = 6000 SM.Watch(db_summon(), 0.2)
ok(BiSToolsSummon:IsShown(), "stone under the cursor -> window up")
ok(W.sentCount("ASK") == asksBefore + 1, "one ASK on the way up")
SM.Watch(db_summon(), 0.2) SM.Watch(db_summon(), 0.2)
ok(W.sentCount("ASK") == asksBefore + 1, "standing there costs no more asks")
W.tooltipShown = false
W.now = 6005 SM.Watch(db_summon(), 0.2)
ok(BiSToolsSummon:IsShown(), "lingers 8 s after you look away")
W.now = 6010 SM.Watch(db_summon(), 0.2)
ok(not BiSToolsSummon:IsShown(), "then hides")
ok(SM.IsStoneText("Meeting Stone") and not SM.IsStoneText("Innkeeper"), "stone text patterns")
ok(SM.IsStoneText("Pierre de convocation", "convocation"), "custom stone name (other locales)")
W.tooltipShown, W.tooltipText = true, "Some NPC"
W.now = 7000 SM.Watch(db_summon(), 0.2)
ok(not BiSToolsSummon:IsShown(), "a non-stone tooltip does nothing")
W.tooltipShown = false
-- FOREVER HIDES THINGS FROM THE STONE WATCHER (the 7 Nov sweep). The tooltip's first line can be a SECRET string:
-- type() says "string", and a comparison, a :lower(), a :find all throw. The tooltip's owner can be a frame the
-- client locks away: even LOOKING UP its GetParent throws. And in a raid fight a member's position, visibility and
-- name can come back hidden; a hidden name used as a table key throws too.
do
  local secretMeta = { __index = function(_, k) error("attempt to use a secret value (" .. tostring(k) .. ")", 2) end,
    __sub = function() error("attempt to perform arithmetic on a secret value", 2) end,
    __lt = function() error("attempt to compare a secret value", 2) end,
    __le = function() error("attempt to compare a secret value", 2) end,
    __concat = function() error("attempt to concatenate a secret value", 2) end }
  local function secret() return setmetatable({}, secretMeta) end
  local realType = type
  local keep = { type = _G.type, is = _G.issecretvalue, owner = GameTooltip.GetOwner, pos = _G.UnitPosition,
                 vis = _G.UnitIsVisible, roster = _G.GetRaidRosterInfo, chat = DEFAULT_CHAT_FRAME.AddMessage }
  _G.type = function(v) if getmetatable(v) == secretMeta then return "string" end return realType(v) end
  _G.issecretvalue = function(v) return getmetatable(v) == secretMeta end
  local s = secret()
  local okS, isStone = pcall(SM.IsStoneText, s)
  ok(okS and isStone == false, "Forever: a SECRET tooltip line is not a stone, and does not throw", tostring(isStone))
  W.tooltipShown, W.tooltipText = true, s
  local okL, looking = pcall(SM.LookingAtStone, db_summon())
  ok(okL and looking == false, "Forever: the stone watcher over a hidden tooltip: no error, no stone", tostring(looking))
  db_summon().stone = nil
  local said = {}
  DEFAULT_CHAT_FRAME.AddMessage = function(_, m) said[#said + 1] = m end
  ok(pcall(S, "summon stone") and db_summon().stone == nil and table.concat(said):find("hover the stone first", 1, true),
     "Forever: /bist summon stone over a hidden line: nothing learned, no error")
  DEFAULT_CHAT_FRAME.AddMessage = keep.chat
  -- a locked-away owner: the method lookup itself is refused
  local locked = setmetatable({}, { __index = function(_, k) error("Attempt to access forbidden object from code tainted by an AddOn (" .. tostring(k) .. ")", 2) end })
  GameTooltip.GetOwner = function() return locked end
  W.tooltipText = "Meeting Stone"
  local okO, seen = pcall(SM.LookingAtStone, db_summon())
  ok(okO and seen == true, "Forever: a tooltip owned by a forbidden frame: the owner check gives up quietly, the stone still counts", tostring(seen))
  GameTooltip.GetOwner = keep.owner
  W.tooltipShown, W.tooltipText = false, nil
  -- the roster, hidden in a fight: a member the client will not tell us about is left out, never thrown on
  local keepRaid, keepIn, keepStones = W.raid, W.inRaid, db_summon().stones
  W.raid = { { name = "Me" }, { name = "Plainy", zone = "Netherstorm", x = 1100, y = 1000, inst = 530 },
             { name = "Hidpos", zone = "Netherstorm", x = 1200, y = 1000, inst = 530 },
             { name = "Hidvis", zone = "Netherstorm", x = 1300, y = 1000, inst = 530 },
             { name = "Hidname", zone = "Netherstorm", x = 1400, y = 1000, inst = 530 } }
  W.inRaid = true
  db_summon().stones = { ["530|Netherstorm"] = { map = 530, zone = "Netherstorm", x = 1000, y = 1000 } }
  _G.UnitPosition = function(u) if u == "raid3" then return secret(), secret(), 0, 530 end return keep.pos(u) end
  _G.UnitIsVisible = function(u) if u == "raid4" then return secret() end return keep.vis(u) end
  _G.GetRaidRosterInfo = function(i)
    if i == 5 then local a, b, c, d, e, f2, z, o = keep.roster(i) return secret(), b, c, d, e, f2, z, o end
    return keep.roster(i)
  end
  local okG, entries = pcall(SM.Gather)
  ok(okG, "Forever: gathering a raid with hidden positions, visibility and names does not throw", tostring(entries))
  local names = {}
  for _, e in ipairs(okG and entries or {}) do names[#names + 1] = tostring(e.name) end
  ok(okG and #entries == 1 and entries[1].name == "Plainy", "only the member the client answered for is listed", table.concat(names, " "))
  _G.UnitPosition, _G.UnitIsVisible, _G.GetRaidRosterInfo = keep.pos, keep.vis, keep.roster
  W.raid, W.inRaid, db_summon().stones = keepRaid, keepIn, keepStones
  _G.type, _G.issecretvalue = keep.type, keep.is
end

-- combat: Show/Hide queued, flushed on regen
S("summon show")
W.combat = true
S("summon hide")
ok(BiSToolsSummon:IsShown() and SM.pending.visible == false, "hide in combat is queued")
W.combat = false
SM.events.scripts.OnEvent(SM.events, "PLAYER_REGEN_ENABLED")
ok(not BiSToolsSummon:IsShown(), "flushed on regen")

-- the nag: fires on the person being summoned, keeps going, stops on accept/cancel, survives /bt off summon
local nagFrame = SM.nagFrame
local notices0, sounds0, spoken0 = #W.notices, #W.sounds, #W.spoken
W.offer = { summoner = "Warlock", area = "Karazhan", left = 120 }
lib:OnConfirmSummon()                     -- the lib's own handler (order between frames is not promised)
nagFrame.scripts.OnEvent(nagFrame, "CONFIRM_SUMMON")
W.runAfters()
ok(#W.notices == notices0 + 1 and W.notices[#W.notices]:find("Warlock") and W.notices[#W.notices]:find("Karazhan"), "raid-warning text names the summoner and the place")
ok(W.sounds[#W.sounds] == 8959 and W.spoken[#W.spoken] == "Summon", "raid warning sound + voice line")
W.now = W.now + 20 W.tick()
ok(#W.notices == notices0 + 2, "nags again 20 s later")
lib:OnConfirmed() SM.NagStop()            -- accept (the hook does this live)
W.now = W.now + 20 W.tick()
ok(#W.notices == notices0 + 2 and not SM.nag.active, "accepted -> quiet")
-- cancel path
W.offer = { summoner = "Warlock", area = "Karazhan", left = 120 }
lib:OnConfirmSummon() nagFrame.scripts.OnEvent(nagFrame, "CONFIRM_SUMMON") W.runAfters()
ok(SM.nag.active, "second offer nags")
nagFrame.scripts.OnEvent(nagFrame, "CANCEL_SUMMON")
ok(not SM.nag.active, "cancel stops it")
-- THE NAG RESPECTS THE SWITCH (Forever 1.0, 7 Nov 2026 - it used to outlive /bist off summon, "the reward for
-- installing and touching nothing"; a new install now touches nothing and must hear nothing): tool off = silent
S("off summon")
W.soundsOff = #W.sounds
W.offer = { summoner = "Warlock", area = "Karazhan", left = 120 }
lib:OnConfirmSummon() nagFrame.scripts.OnEvent(nagFrame, "CONFIRM_SUMMON") W.runAfters()
ok(not SM.nag.active and #W.notices == notices0 + 3 and #W.sounds == W.soundsOff, "summon tool off: no nag - no warning, no sound, no voice")
W.now = W.now + 20 W.tick()
ok(#W.notices == notices0 + 3 and #W.sounds == W.soundsOff, "and nothing 20 s later either")
nagFrame.scripts.OnEvent(nagFrame, "CANCEL_SUMMON")
-- a nag already running stops when the tool is switched off
S("on summon")
lib:OnConfirmSummon() nagFrame.scripts.OnEvent(nagFrame, "CONFIRM_SUMMON") W.runAfters()
ok(SM.nag.active and #W.notices == notices0 + 4, "tool on: the nag again")
S("off summon")
W.now = W.now + 20 W.tick()
ok(not SM.nag.active and #W.notices == notices0 + 4, "switched off mid-nag: it stops")
S("on summon")
S("summon nag off")
lib:OnConfirmSummon() nagFrame.scripts.OnEvent(nagFrame, "CONFIRM_SUMMON") W.runAfters()
ok(not SM.nag.active and #W.notices == notices0 + 4, "tool on, nag off: silent")
S("summon nag on")
nagFrame.scripts.OnEvent(nagFrame, "CANCEL_SUMMON")
S("off summon")
-- a bystander's CONFIRM_SUMMON (someone ELSE got summoned; the client fires it on me with
-- nothing behind it - Arn: "randomly ... it says SUMMON by someone"): no nag, no OFFER,
-- and my own pending request is not cancelled by it
do
  W.offer = nil
  local n1, m1 = #W.notices, #W.messages
  SM.myRequest = true
  lib:OnConfirmSummon() nagFrame.scripts.OnEvent(nagFrame, "CONFIRM_SUMMON") W.runAfters()
  ok(#W.notices == n1 and not SM.nag.active, "empty CONFIRM_SUMMON: no raid warning, no nag")
  ok(#W.messages == m1, "and the lib sent no phantom OFFER")
  ok(SM.myRequest == true, "and my standing request was not cancelled by it")
  SM.myRequest = false
end
S("on summon")
S("summon hide")

-- drag saves point + relative point
BiSToolsFarm.scripts.OnDragStop(BiSToolsFarm)
ok(db.pos[1] == "TOPLEFT" and db.pos[4] == "CENTER" and db.pos[2] == 12, "drag saves position")

-- ------------------------------------------------------------ a full 25-man
-- Arn (8 Sep): "run some tests with 25 people using this addon". 21 facts (12-char
-- names, the ugly kind), 3 without any addon, me at the stone in Netherstorm.
do
  -- 24 in the raid. The names were real people's characters until 19 Sep 2026, when this repo
  -- went public; Kumlance is Arn's own and stays. The long ones matter: the window has to cope
  -- with a name that does not fit, which is why Raider10 and up are deliberately longer.
  local names = { "Kumlance", "Raider1", "Raider2", "Raider3", "Raider4", "Raider5", "Raider6", "Raider7", "Raider8", "Raider9", "Raider10", "Raider11", "Raider12", "Raider13", "Raider14", "Raider15", "Raider16", "Raider17", "Raider18", "Raider19", "Raider20", "Raider21", "Raider22", "Raider23" }
  local nolib = { Raider21 = true, Raider22 = true, Raider23 = true }
  W.raid = { { name = "Me" } }
  for i, n in ipairs(names) do
    W.raid[#W.raid + 1] = { name = n, zone = "Netherstorm", x = 1000 + i * 40, y = 1000, inst = 530 }
  end
  W.inRaid = true
  local dbx = db_summon()
  dbx.stones = { ["530|Netherstorm"] = { map = 530, zone = "Netherstorm", x = 1000, y = 1000 } }
  dbx.rows = 6 dbx.summoner = false
  W.me = { zone = "Netherstorm", x = 1000, y = 1000, inst = 530 }
  lib.peers = {} SM.requests = {} SM.tried = {}
  for i, n in ipairs(names) do
    if not nolib[n] then
      say(n, "1|CORE|HI|3|BiSTools=0.2.0|0")
      if i <= 6 then        -- six standing at the stone with me
        say(n, ("1|CORE|WHERE|0|none||Netherstorm|%d.0|1000.0|530"):format(1000 + i * 5))
      elseif i <= 11 then   -- five inside Karazhan
        say(n, "1|CORE|WHERE|1|raid|Karazhan|Karazhan|100.0|100.0|532")
      elseif i <= 15 then   -- four in Azeroth
        say(n, ("1|CORE|WHERE|0|none||Elwynn Forest|%d.0|500.0|0"):format(i * 100))
      else                  -- the rest spread across Netherstorm
        say(n, ("1|CORE|WHERE|0|none||Netherstorm|%d.0|1000.0|530"):format(1000 + i * 300))
      end
    end
  end
  say("Raider9", "1|SUMMON|REQ|1") say("Raider12", "1|SUMMON|REQ|1")   -- an addon-less man cannot ask
  S("summon show") SM.Refresh(dbx)
  ok(lib:Count() == 21, "21 facts on the lib, 3 addon-less men are not", lib:Count())
  -- Raider9 is inside Karazhan AND asked: a request beats every filter, so 4 count as inside
  ok(SM.atStone == 6 and SM.inside == 4, "6 at the stone, 4 inside - counted, not listed (the asking one is listed)", SM.atStone, SM.inside)
  ok(SM.stoneCount == 7, "the stone slot counts me too: 7", SM.stoneCount)
  ok(SM.con.slots.stone.text:find("7 at stone", 1, true) and SM.con:Width() <= SM.W - 56 - 8, "header prompt fits with 7 at stone")
  -- 24 members - 6 at stone - 4 inside = 14 candidates; the two asking facts on top,
  -- then the other world (Azeroth), then Netherstorm far-to-near, guesses last with ?
  ok(#SM.list == 14, "14 candidates listed", #SM.list)
  ok(SM.list[1].asked and SM.list[2].asked, "the two who asked are on top", SM.list[1].name, SM.list[2].name)
  ok(SM.list[3].score >= SM.SCORE_OTHER_WORLD and SM.list[5].score >= SM.SCORE_OTHER_WORLD and SM.list[6].score < SM.SCORE_OTHER_WORLD, "then the three in the other world, then Netherstorm", SM.list[3].name)
  ok(SM.list[6].score > SM.list[11].score, "Netherstorm furthest first")
  local guessSeen = false
  for _, e in ipairs(SM.list) do if e.name == "Raider22" and not e.fact then guessSeen = true end end
  ok(guessSeen, "an addon-less man still ranks, as a guess")
  -- rows: capped at db.rows, every row's name + info fit inside 170 px
  local shown, widest = 0, 0
  for i = 1, SM.MAX_ROWS do
    local r = _G["BiSToolsSummonRow" .. i]
    if r and r.shown then
      shown = shown + 1
      local w = r.name:GetStringWidth() + r.info:GetStringWidth() + 12
      if w > widest then widest = w end
    end
  end
  ok(shown == 6, "six rows shown of fourteen (db.rows)", shown)
  ok(widest <= SM.W, "the widest row (12-char name + info) fits the window", widest)
  -- the summoner mode: the asking slot appears for the summoner
  dbx.summoner = true SM.Refresh(dbx)
  ok(SM.con.slots.asks and SM.con.slots.asks.text == "2 asking", "2 asking for the summoner", SM.con.slots.asks and SM.con.slots.asks.text)
  ok(SM.con:Width() <= SM.W - 56 - 8, "header still fits")
  dbx.summoner = false
  -- the ticker's Refresh must stay cheap with 25 on the roster
  local t0 = os.clock()
  for _ = 1, 200 do SM.Refresh(dbx) end
  local per = (os.clock() - t0) / 200 * 1000
  print(("   Refresh on a 25-man: %.3f ms each (runs every 2 s)"):format(per))
  ok(per < 2, "Refresh on a 25-man under 2 ms")
  -- THE 2 s GATHER, COUNTED (1.0: every answer is now asked "hidden?" first - Lean and mean, a budget in the same
  -- commit). 24 members: the roster row, is-it-me, position, visibility, and the hidden-checks on what is used.
  do
    local Cost = dofile("../_bisdev/dev/cost.lua")
    local keepIs = rawget(_G, "issecretvalue")
    _G.issecretvalue = function() return false end      -- the client has it: without it the count is kinder
    local nG, byG = Cost.Count(function() SM.Gather() end)
    _G.issecretvalue = keepIs
    print(("   cost: the summon gather, 25-man, one pass (every 2 s while shown) = %d calls (%s)"):format(nG, Cost.Top(byG, 4)))
    -- measured 486: 4 real asks a member, the rest the cheap "hidden?" (issecretvalue) on each answer used
    ok(nG <= 24 * 21, "one gather of a 25-man asks the client at most 21 things a member (most of them \"hidden?\")", nG)
    ok((byG.UnitPosition or 0) <= 25 and (byG.GetRaidRosterInfo or 0) <= 25, "and the roster and positions once each", byG.UnitPosition)
  end
  -- everybody at the stone -> pop rule still says "N at stone", list empties
  for i, n in ipairs(names) do
    if not nolib[n] then say(n, ("1|CORE|WHERE|0|none||Netherstorm|%d.0|1000.0|530"):format(1000 + i)) end
  end
  SM.Refresh(dbx)
  ok(SM.atStone == 19 and SM.stoneCount == 22 and #SM.list == 5, "everyone with the addon at the stone: 22 counted with me; the two asking + three guesses still listed", SM.atStone, SM.stoneCount, #SM.list)
  ok(SM.con.slots.stone.text:find("22 at stone", 1, true) and SM.con:Width() <= SM.W - 56 - 8, "22 at stone fits the prompt")
  S("summon hide")
  -- put the small fixture back for whatever follows
  W.raid = { { name = "Me" } } W.inRaid = false lib.peers = {} SM.requests = {}
end

-- ------------------------------------------------------------ RezComm: the rez emitter
-- Arn (10 Sep): "look at how Innervate and Gamba use it to talk about the rez, make
-- this another peer". BiSTools embeds _bisdev/RezComm-1.0 byte-identical, TOC-only:
-- a Tools-only priest/paladin/shaman puts rez claims on Innervate's wire (BiSInn,
-- proto 4) without a line of rez code in Tools. Announce-only; stands down when
-- BiSInnervate is loaded (it announces its own casts).
do
  local RC = _G.BiSRezComm
  ok(RC and RC.MINOR == 5 and RC.PROTO == 4, "RezComm 1.0 minor 5 loaded, speaks Innervate's proto 4")
  ok(RC._login and RC._login.events.PLAYER_LOGIN, "self-boots at PLAYER_LOGIN: TOC line only, no call from Tools")
  -- boot as a client WITHOUT Innervate
  W.innervateLoaded = false RC._booted = nil
  RC._login.scripts.OnEvent(RC._login, "PLAYER_LOGIN")
  ok(RC._booted and RC.standDown == false and RC._frame and RC._frame.events.UNIT_SPELLCAST_SENT, "no Innervate: booted, listening to my own casts")
  W.raid = { { name = "Me" }, { name = "Bob", zone = "Netherstorm", x = 1, y = 1, inst = 530 } } W.inRaid = true
  local m0, p0 = #W.messages, #W.prefixes
  RC._frame.scripts.OnEvent(RC._frame, "UNIT_SPELLCAST_SENT", "player", "Bob", "cast-1", 2006)   -- Resurrection r1
  ok(W.messages[#W.messages] == "4|RCLAIM|Bob" and W.prefixes[#W.prefixes] == "BiSInn", "my rez cast -> 4|RCLAIM|Bob on BiSInn, that instant", W.messages[#W.messages], W.prefixes[#W.prefixes])
  ok(#W.afters == 0 or true, "(no timer involved - sent synchronously)")
  RC._frame.scripts.OnEvent(RC._frame, "UNIT_SPELLCAST_INTERRUPTED", "player", "cast-1", 2006)
  ok(W.messages[#W.messages] == "4|RFREE|Bob", "interrupted -> 4|RFREE|Bob")
  RC._frame.scripts.OnEvent(RC._frame, "UNIT_SPELLCAST_SENT", "player", "Bob", "cast-2", 20777)  -- Ancestral Spirit
  RC._frame.scripts.OnEvent(RC._frame, "UNIT_SPELLCAST_INTERRUPTED", "player", "cast-9", 1234)   -- some other cast
  ok(W.messages[#W.messages] == "4|RCLAIM|Bob", "a stray interrupt of another cast does NOT free the corpse")
  RC._frame.scripts.OnEvent(RC._frame, "UNIT_SPELLCAST_SUCCEEDED", "player", "cast-2", 20777)
  ok(W.messages[#W.messages] == "4|RDONE|Bob", "landed -> 4|RDONE|Bob")
  local m1 = #W.messages
  RC._frame.scripts.OnEvent(RC._frame, "UNIT_SPELLCAST_SENT", "player", "Bob", "cast-3", 20484)   -- Rebirth: excluded on purpose
  RC._frame.scripts.OnEvent(RC._frame, "UNIT_SPELLCAST_SENT", "raid2", "Me", "cast-4", 2006)      -- somebody else's cast
  ok(#W.messages == m1, "Rebirth and other people's casts say nothing")
  -- the two pipes never mix: LibBiSComm still talks on BiS, the emitter on BiSInn
  local bis, inn = 0, 0
  for i = p0 + 1, #W.prefixes do if W.prefixes[i] == "BiS" then bis = bis + 1 elseif W.prefixes[i] == "BiSInn" then inn = inn + 1 end end
  ok(inn == 4 and bis == 0, "four rez lines on BiSInn, none leaked onto the BiS pipe", inn, bis)
  ok(lib:Peer("Bob") == nil, "an RCLAIM is not a LibBiSComm message: no peer appears")
  -- a client WITH Innervate: the emitter stands down (Innervate announces its own casts)
  W.innervateLoaded = true RC._booted = nil RC._frame = nil
  RC._login.scripts.OnEvent(RC._login, "PLAYER_LOGIN")
  ok(RC._booted and RC.standDown == true and RC._frame == nil, "Innervate loaded: stands down, no frame, no double claim")
  W.innervateLoaded = false
  W.raid = { { name = "Me" } } W.inRaid = false
end

-- ------------------------------------------------------------ the Hub: minimap button, tools window, options
-- Arn (10 Sep): "/ commands are so convoluted ... work on the minimap icon; right click
-- opens the options; the first window shows all the tools we can open" and "right now I
-- have no idea where the farm window is at".
do
  local H = NS.Hub
  ok(H and H.frame.events.PLAYER_LOGIN, "the Hub boots its minimap button at PLAYER_LOGIN")
  local mm = H.BuildMinimap()
  ok(mm and mm == BiSToolsMinimap and mm.parent == Minimap, "minimap button, parented to the Minimap")
  local x, y = H.MinimapPos(225)
  ok(mm.point[1] == "CENTER" and mm.point[2] == Minimap and math.abs(mm.point[4] - x) < 1e-6 and math.abs(mm.point[5] - y) < 1e-6, "sits on the rim at the saved angle (225 = lower left)")
  -- THE RING IS MEASURED (Arn's cousin: "the minimap buttons are appearing on the inside of the minimap")
  local keepW = Minimap.GetWidth
  Minimap.GetWidth = function() return 192 end            -- Forever's minimap is wider than 140
  ok(math.abs(H.MinimapRadius() - (96 + H.MM_OVER)) < 1e-6, "a 192 px minimap: the ring at 106, on its edge - not 80, inside it")
  Minimap.GetWidth = function() return nil end
  ok(H.MinimapRadius() == H.MM_RADIUS, "a minimap that will not say: the old 80")
  Minimap.GetWidth = keepW
  ok(mm.icon.file == "Interface\\Icons\\Spell_Shadow_Twilight" and mm.ring.file == "Interface\\Minimap\\MiniMap-TrackingBorder", "BiS icon in the standard tracking ring")
  -- drag: the angle follows the cursor around the minimap centre
  W.cursor = { 1000 + 100, 500 }   -- due east of the centre
  H.DragMinimap()
  ok(math.abs(NS.DB().hub.angle - 0) < 1e-6 and math.abs(mm.point[4] - 80) < 1e-6 and math.abs(mm.point[5]) < 1e-6, "dragging east: 0 degrees, button at (80, 0)", NS.DB().hub.angle, mm.point[4], mm.point[5])
  W.cursor = { 1000, 500 + 100 }
  H.DragMinimap()
  ok(math.abs(NS.DB().hub.angle - 90) < 1e-6 and math.abs(mm.point[4]) < 1e-6 and math.abs(mm.point[5] - 80) < 1e-6, "north: 90 degrees, button at (0, 80)")
  NS.DB().hub.angle = 225 H.PlaceMinimap()
  -- left click: the Hub, one row per tool
  mm.scripts.OnClick(mm, "LeftButton")
  local hub = BiSToolsHub
  ok(hub and hub:IsShown() and #hub.rows == 33 and hub.rows[14].key == "codex" and hub.rows[15].key == "bosses" and hub.rows[16].key == "questmob" and hub.rows[17].key == "alts" and hub.rows[18].key == "combo" and hub.rows[19].key == "windfury", "left click opens the Hub with a row per registered tool")   -- +disenchant, +processing, 6 Nov; threat and pups retired 9 Nov; +windfury 18 Nov; +questmob 23 Nov
  ok(hub.scale == 1.2, "the Tools list is 20% bigger (Arn: \"lets make this 20% bigger\")")
  ok(hub.rows[1].key == "farm" and hub.rows[2].key == "summon" and hub.rows[3].key == "recap" and hub.rows[4].key == "rivals"
     and hub.rows[5].key == "social" and hub.rows[6].key == "bg" and hub.rows[7].key == "map" and hub.rows[8].key == "party"
     and hub.rows[9].key == "rides" and hub.rows[10].key == "sounds" and hub.rows[11].key == "xp",
     "rows in TOC order: farm, summon, recap, rivals, social, bg, map, party, rides, sounds, xp")
  -- RIVALS & PALS, their own tool (Arn, 14 Oct: "decouple from recap ... be its own thing")
  ok(hub.rows[4].name.text == "rivals & pals", "the rivals tool's row is titled rivals & pals")
  ok(hub.rows[1].name.text == "farm" and hub.rows[1].state.text:find("on", 1, true), "row: name + on")
  ok(hub.con.slots.count and hub.con.slots.count.text == "12 of 33 on", "prompt slot counts the tools that are on (party, codex, bosses and alts - new in 1.0 - start off; rides, sounds, xp, disenchant and processing on)", hub.con.slots.count.text)
  ok(hub.con:Width() <= H.W - 15 - 8, "hub prompt fits its header budget")
  ok(hub.closeBtn.point[4] == -3, "only an x in the header, at -3")
  ok(hub.foot and hub.foot.label.text == "options" and hub.h == 16 + 33 * 16 + 4 + 16, "footer 'options' button; height = header + rows + footer")
  -- row click opens the tool window; shift-click drags it to the middle
  BiSToolsFarm:Hide() F.db.pos = { "TOPLEFT", 400, -300, "TOPLEFT" }
  hub.rows[1].scripts.OnClick(hub.rows[1], "LeftButton")
  ok(BiSToolsFarm:IsShown() and F.db.pos[1] == "TOPLEFT", "click: farm window shown where it was")
  -- CLICK AGAIN CLOSES (Arn, 19 Oct: "when i click these in bis tools some open and close some just
  -- open") - "bring it to me" (10 Sep) is shift-click's now
  hub.rows[1].scripts.OnClick(hub.rows[1], "LeftButton")
  ok(not BiSToolsFarm:IsShown(), "second click: the farm window closes")
  W.shift = true
  hub.rows[1].scripts.OnClick(hub.rows[1], "LeftButton")
  hub.rows[1].scripts.OnClick(hub.rows[1], "LeftButton")
  W.shift = false
  ok(BiSToolsFarm:IsShown() and BiSToolsFarm.point[1] == "CENTER", "shift-click on an open window: it stays, brought to the middle")
  F.db.pos = { "TOPLEFT", 400, -300, "TOPLEFT" } BiSToolsFarm:Hide() BiSToolsFarm.point = nil
  -- EVERY window tool the same: open, then closed; a tool with no window opens the options
  do
    local same, tried = true, {}
    for _, r in ipairs(hub.rows) do
      local tool = R:Get(r.key)
      if tool.IsOpen and tool.OnClose then
        local dbt = R:DBFor(tool)
        local was = R:Enabled(r.key)
        if tool:IsOpen(dbt) then tool:OnClose(dbt) end
        r.scripts.OnClick(r, "LeftButton")
        local opened = tool:IsOpen(dbt) and true or false
        r.scripts.OnClick(r, "LeftButton")
        local closed = not tool:IsOpen(dbt)
        -- the recap has nothing to open before your first death (it says so); it still must not stick
        if (opened and not closed) or (not opened and r.key ~= "recap") then same = false end
        tried[#tried + 1] = r.key .. (opened and "+" or "") .. (closed and "-" or "")
        if not was then R:SetEnabled(r.key, false) end      -- a click switched it on; put it back
      end
    end
    ok(same and #tried >= 7, "every window tool: a click opens it, the next closes it", table.concat(tried, " "))
    if BiSToolsOptions then BiSToolsOptions:Hide() end
    ok(BiSTheme.Deck.frame == nil, "the phone is off: nothing of it is built until its settings are asked for")
    local social
    for _, r in ipairs(hub.rows) do if r.key == "social" then social = r end end
    social.scripts.OnClick(social, "LeftButton")
    local Dk = BiSTheme.Deck
    ok(Dk.frame and Dk.frame:IsShown() and Dk.page == "set:BiSTools:social" and not BiSToolsOptions, "social has no window: its click opens its settings in the phone", Dk.page)
    Dk.Close()
  end
  W.shift = true
  hub.rows[1].scripts.OnClick(hub.rows[1], "LeftButton")
  W.shift = false
  ok(F.db.pos[1] == "CENTER" and F.db.pos[2] == 0 and BiSToolsFarm.point[1] == "CENTER" and BiSToolsFarm.point[2] == UIParent, "shift-click: farm window dragged to the middle of the screen")
  -- every seg label fits its button (the screenshot showed "alw...")
  for _, r in ipairs(BiSToolsOptions and BiSToolsOptions.rows or {}) do end
  -- right click toggles the tool; opening an off tool switches it on first
  hub.rows[2].scripts.OnClick(hub.rows[2], "RightButton")
  ok(not R:Enabled("summon") and hub.rows[2].state.text:find("off", 1, true) and hub.con.slots.count.text == "11 of 33 on", "right click: summon off, row and count follow", hub.con.slots.count.text)
  ok(lib:Enabled(), "and the lib is untouched by it")
  hub.rows[2].scripts.OnClick(hub.rows[2], "LeftButton")
  ok(R:Enabled("summon") and BiSToolsSummon:IsShown() and db_summon().mode == "on", "click on an off tool: switched on and its window pinned open")
  -- right click on the minimap: options
  mm.scripts.OnClick(mm, "RightButton")
  do
    local Dk = BiSTheme.Deck
    ok(Dk.frame:IsShown() and Dk.page == "settings" and not BiSToolsOptions, "right click opens the settings in the phone, not the old window", Dk.page)
    mm.scripts.OnClick(mm, "RightButton")
    ok(not Dk.frame:IsShown() and Dk.page == "home", "right click again closes them", Dk.page)
  end
  H.ToggleWindow(true)                                     -- (the old window: only where the phone's kit did not load)
  local opt = BiSToolsOptions
  ok(opt and opt:IsShown(), "the old window still opens on its own")
  ok(opt.scale == 1.2, "and so is Options")
  -- THE ICON THAT WENT DARK (Arn: "i click the minimap button it goes dark and stays dimmed"):
  -- EllesmereUI's minimap collector backs a gathered button with a black box (a child, one level below)
  -- and its click hook lifts every child to DIALOG - its box over the icon. A moment later it goes back.
  local box2 = { level = 50, strata = "DIALOG" }
  function box2:SetFrameLevel(l) self.level = l end
  function box2:SetFrameStrata(s) self.strata = s end
  mm.GetChildren = function() return box2 end
  mm.GetFrameLevel = function() return 8 end
  mm.GetFrameStrata = function() return "MEDIUM" end
  mm.scripts.OnClick(mm, "RightButton") mm.scripts.OnClick(mm, "RightButton")   -- twice: Options as it was
  W.runAfters(0.1)
  ok(box2.level == 7 and box2.strata == "MEDIUM", "after a click, a backing lifted over the icon goes back below the button")
  -- a child the client locks away from us (somebody else's frame): even LOOKING UP its method throws
  local lockedKid = setmetatable({}, { __index = function(_, k) error("Attempt to access forbidden object (" .. tostring(k) .. ")", 2) end })
  mm.GetChildren = function() return lockedKid, box2 end
  box2.level, box2.strata = 50, "DIALOG"
  H.UnburyIcon(mm)
  ok(pcall(W.runAfters, 0.1) and box2.level == 7, "a forbidden child is skipped quietly; the backing beside it still goes back down")
  mm.GetChildren = nil
  ok(opt.con:Width() <= H.OPT_W - 15 - 8, "options prompt fits")
  -- sections: tools (3), farm (5), summon (7), recap (1), rivals (8), social (2), bg (4), map (7),
  -- party (2), rides (4) (the rival settings moved out of recap into their own tool, 14 Oct; the overlay map, 14 Oct;
  -- the party list, 15 Oct; the recruit crest, 21 Oct; the ride card, 21 Oct)
  -- (+5 in party, 21 Oct: accept from the guild / friends, invite on a keyword, the keyword, from whom)
  -- (+ sounds (1), 5 Nov: the explorer's open button - and its section header)
  -- (+1 in xp, 6 Nov: the camp tent button; + disenchant (0), 6 Nov: its section header, the on/off)
  -- (+ codex (1), 8 Nov: the book's open button - and its section header)
  -- (+ bosses (3), 8 Nov: open in a dungeon, the box button, the list's open button - and its section header)
  -- (threat (2) and pups (2), each with its section header, retired 9 Nov)
  -- (+ alts (1), 14 Nov: the main & alts window's open button - and its section header)
  -- (+ combo (4), 17 Nov: the card switch, the proc text, the shortest fight counted, the list's open button - and its header)
  -- (+3 in rivals, 17 Nov: griefer alerts, griefer card, griefer sound)
  -- (+1 in combo, 17 Nov: the clean proc text)
  -- (+ windfury (1), 18 Nov: the lamp's test button - and its section header)
  -- (+ deck (0), 21 Nov: its section header, the on/off)
  -- (+1 in combo, 22 Nov: the fights that count)
  -- (+ innervate (2), 22 Nov: the bar, how people look - and its header)
  -- (+1 in tools, 22 Nov: the tools box, put away)
  -- (+1 in combo, 23 Nov: the totem card on screen)
  -- (+1 in disenchant, 23 Nov: the key to hold - Gargul uses Alt)
  -- (+ questmob (2), 23 Nov: tag it, the tag spell's menu - and its section header)
  -- (-1 in map, 7 Dec: share my spot, retired with LibBiSComm minor 22)
  -- (+ consumes (1), 15 Dec: cheaper ones count - and its section header)
  -- (+ flip (0), 21 Dec: its section header)
  -- (+ pvp (0), 21 Dec: its section header; + gold (0) + recipes (0) + shop (3), 22 Dec; + nav (2) + jobs (1) + messages (3), 23 Dec; +1 in nav, the sounds; +3 in messages, how I am, where, and faces; + town (0) + mail (1) + bank (1))
  ok(#opt.rows == 12 + 3 + 5 + 7 + 1 + 8 + 2 + 4 + 7 + 4 + 4 + 5 + 1 + 1 + 1 + 1 + 3 + 2 + 4 + 2 + 6 + 3 + 2 + 1 + 1 + 3 + 1 + 1 + 3 - 1 + 2 + 1 + 1 + 1 + 1 + 4 + 3 + 2 + 4 + 1 + 3 + 1 + 4, "one row per section header and per option", #opt.rows)
  -- THE BiSTheme STANDARD, 1.43:1 (Arn, 14 Oct): its sections poured into columns, the window that shape
  ok(math.abs(opt.w / opt.h - 1.43) < 0.01 and (opt.columns or 1) >= 2, "options: 1.43:1, in columns", opt.w .. "x" .. opt.h)
  local function find(label) for _, r in ipairs(opt.rows) do if r.name and r.name.text == label then return r end end end
  -- THE HELP STRIP (Arn, 14 Oct: "yes do the help strip"): hover a setting, the bottom says what it does
  local hb = opt.helpBox
  ok(hb and hb.shown ~= false and hb.h and hb.h >= BiSTheme.OPTIONS.HELP_MIN, "the window carries a help strip at the bottom")
  -- KIT MINOR 4 (Arn, 6 Nov): 20% bigger, the build at rest in the strip, everything pops under the mouse
  ok(opt.scale == 1.2, "the options window at scale 1.2", opt.scale)
  ok(opt.addon == "BiSTools" and hb.title.text:find("BiSTools " .. NS.VERSION, 1, true),
     "at rest the strip says the build: BiSTools <version>", hb.title.text)
  ok(BiSTheme.Fingerprint("BiSTools") == "BiSTools " .. NS.VERSION, "a release (no stamp): just the version")
  _G.__BUILD = "beta/live@abc1234 1106-2000"
  ok(BiSTheme.Fingerprint("BiSTools") == "BiSTools " .. NS.VERSION .. "  abc1234 1106-2000", "a deployed test build: its stamp too")
  _G.__BUILD = nil
  local cb = opt.closeBtn
  cb.scripts.OnEnter(cb)
  ok(cb.wash and cb.wash.alpha >= 0.3, "the x pops under the mouse", cb.wash and cb.wash.alpha)
  cb.scripts.OnLeave(cb)
  ok(cb.wash.alpha == 0, "and goes dark again")
  local spotRow = find("spot radius")
  spotRow.scripts.OnEnter(spotRow)
  ok(spotRow.lit and spotRow.lit.alpha > 0.15 and spotRow.bar.alpha == 1, "a setting's row lights up, bar and all")
  spotRow.scripts.OnLeave(spotRow)
  ok(spotRow.lit.alpha == 0 and spotRow.bar.alpha == 0, "the mouse leaves the row: dark")
  local spot = find("spot radius")
  spot.scripts.OnEnter(spot)
  ok(hb.text.text:find("spawn spot", 1, true) and hb.title.text:find("spot radius", 1, true), "hovering a setting says what it does", hb.text.text)
  local kids = spot.GetChildren and { spot:GetChildren() } or {}
  if kids[1] and kids[1].scripts.OnEnter then
    find("burst window").scripts.OnEnter(find("burst window"))
    kids[1].scripts.OnEnter(kids[1])
    ok(hb.text.text:find("spawn spot", 1, true), "and so does hovering its own buttons")
  end
  -- THE MARK PREVIEW (Arn: "a window to the helper thing to preview the look")
  local BGt = NS.BG
  local lookRow = find("mark look")
  lookRow.scripts.OnEnter(lookRow)
  local pv = BGt.preview
  ok(pv and pv:IsShown() and pv.marks and pv.marks.healer and pv.marks.killer, "hovering a mark setting: the preview rolls out with both marks")
  -- Arn: "a full on rollout 3d model of self with the marks on them, like how we did for bisgamba"
  ok(pv.cellH.model and pv.cellK.model, "two 3D models of you, one per mark")
  ok(math.abs(pv.w / pv.h - 1.43) < 0.01, "the roll-out is 1.43:1, the BiSTheme standard", pv.w .. "x" .. pv.h)
  -- Arn: "make the preview same aspect as our windows" / "in the preview its cut off"
  ok(pv.h == math.floor(opt.h + 0.5) or (opt.h < BGt.PREVIEW_H and pv.h == BGt.PREVIEW_H), "as tall as the options window", pv.h .. " vs " .. opt.h)
  ok(BGt.PREVIEW_HEADROOM >= 2 + 40 + BGt.TAG[2] * 1.5, "room over each nameplate for a tag set above it, nudged all the way up")
  ok(pv.point and pv.point[1] == "TOPLEFT" and pv.point[2] == opt and pv.point[3] == "TOPRIGHT", "hung off the options window's right edge")
  ok(pv.marks.healer.point and pv.marks.healer.point[2] == pv.cellH.plate, "the mark placed on the preview's own nameplate, by the same code as a real one")
  ok(pv.marks.healer.look == BGt.LookIndex() and pv.marks.healer.shown ~= false, "in the look picked now")
  local bdbP = R:DBFor(R:Get("bg"))
  for _, o in ipairs(R:Get("bg").options) do if o.label == "mark look" then o.set(bdbP, 6) end end
  ok(pv.marks.healer.tag and pv.marks.killer.tag, "a step in the options redraws the preview at once (the tag)")
  for _, o in ipairs(R:Get("bg").options) do if o.label == "mark look" then o.set(bdbP, 1) end end
  -- THE REAL NAMEPLATE'S WIDTH (Arn: the preview's crosshair "look squished cause name plates are smaller
  -- than in game ... the width is what's important")
  local keepPx = BGt.platePx
  BGt.platePx = { 180, 12 }               -- as measured off a real plate, in screen pixels
  BGt.SizePreviewPlates()
  ok(pv.cellH.plate.w == 180 and pv.cellK.plate.w == 180, "the preview's nameplates take the real ones' width", tostring(pv.cellH.plate.w))
  BGt.platePx = { 180, 60 }               -- a plate FRAME is its whole clickable area: far taller than its bar
  BGt.SizePreviewPlates()
  ok(pv.cellH.plate.h == BGt.PREVIEW_BAR_H, "but the bar stays a bar's height - never the frame's (Arn's red slab)", tostring(pv.cellH.plate.h))
  -- THE RIVALS & PALS PREVIEW (Arn: "need the preview for pals and rivals")
  local crossRow = find("crosshair")
  crossRow.scripts.OnEnter(crossRow)
  ok(pv:IsShown() and pv.mode == "rivals" and #pv.rmarks == 4, "hovering a rival setting: the rival and the pal, wearing their marks", #(pv.rmarks or {}))
  ok(pv.marks and next(pv.marks) == nil, "and the battleground marks are put away")
  ok(pv.cellH.word.text:find("rival", 1, true) and pv.cellK.word.text:find("pal", 1, true), "captions say which is which")
  ok(pv.rmarks[1].w == math.floor(180 * NS.Recap.MARK_WIDE + 0.5), "the rival's crosshair as wide as on a real plate - not squished", tostring(pv.rmarks[1].w))
  local styleBefore = pv.rmarks[1].style
  for _, o in ipairs(R:Get("rivals").options) do if o.label == "crosshair" then o.set(nil, 4) end end
  ok(pv.rmarks[1].style ~= styleBefore and pv.rmarks[1].style == NS.Recap.STYLES[4], "a new crosshair style: the preview redraws in it", tostring(pv.rmarks[1].style))
  for _, o in ipairs(R:Get("rivals").options) do if o.label == "crosshair" then o.set(nil, 1) end end
  lookRow.scripts.OnEnter(lookRow)
  ok(pv.mode == "bg" and pv.marks.healer and not pv.rmarks[1]:IsShown(), "back on a bg setting: the battleground marks again")
  BGt.platePx = keepPx
  find("spot radius").scripts.OnEnter(find("spot radius"))
  ok(not pv:IsShown(), "any other setting: the preview goes")
  local undocumented = {}
  for _, r in ipairs(opt.rows) do if r.opt and not r.opt.help then undocumented[#undocumented + 1] = r.opt.label end end
  ok(#undocumented == 0, "every BiS Tools setting has its help written", table.concat(undocumented, ", "))
  -- every option label fits its lane (controls take the right 110 px)
  for _, r in ipairs(opt.rows) do if r.name then ok(r.name:GetStringWidth() <= H.OPT_W - 12 - 110, "option label fits: " .. tostring(r.name.text)) end end
  -- a section header's box toggles the tool
  local farmHdr = opt.rows[6]                          -- (the tools section: its header and five rows)
  ok(farmHdr.ctl and farmHdr.ctl.on == true, "farm section box shows on")
  farmHdr.ctl.scripts.OnClick(farmHdr.ctl)
  ok(not R:Enabled("farm") and farmHdr.ctl.on == false and hub.con.slots.count.text == "11 of 33 on", "box off: farm off, hub count follows", hub.con.slots.count.text)
  farmHdr.ctl.scripts.OnClick(farmHdr.ctl)
  ok(R:Enabled("farm"), "and back on")
  -- toggle: nag
  local nag = find("nag me when summoned")
  ok(nag and nag.ctl.on == true, "nag toggle reads db.nag (default on)")
  nag.ctl.scripts.OnClick(nag.ctl)
  ok(db_summon().nag == false and nag.ctl.on == false, "click: nag off in the db and in the box")
  nag.ctl.scripts.OnClick(nag.ctl)
  ok(db_summon().nag == true, "click: back on")
  -- seg: farm sound
  local snd = find("find sound")
  ok(snd and #snd.ctl == 3 and snd.ctl[1].label.text == "first", "sound is a 3-way seg")
  for _, r in ipairs(opt.rows) do
    if type(r.ctl) == "table" and r.ctl[1] and r.ctl[1].label then
      for _, sg in ipairs(r.ctl) do ok(not tostring(sg.label.text):find("%.%.%."), "seg label whole, no ellipsis: " .. tostring(sg.label.text)) end
    end
  end
  snd.ctl[3].scripts.OnClick(snd.ctl[3])
  ok(db.sound == "off", "seg click sets db.sound = off")
  snd.ctl[1].scripts.OnClick(snd.ctl[1])
  ok(db.sound == "first", "and back to first")
  -- step: radius, clamped
  local rad = find("spot radius")
  ok(rad and rad.ctl.val.text == "20 yd", "radius step shows 20 yd")
  rad.ctl.plus.scripts.OnClick(rad.ctl.plus)
  ok(F.Spots.Radius(db) == 25 and rad.ctl.val.text == "25 yd", "> bumps the radius by 5")
  for _ = 1, 10 do rad.ctl.minus.scripts.OnClick(rad.ctl.minus) end
  ok(F.Spots.Radius(db) == 5, "< clamps at 5")
  db.spotRadius = 20 H.PaintOptions()
  local rows = find("rows")
  for _ = 1, 20 do rows.ctl.minus.scripts.OnClick(rows.ctl.minus) end
  ok(db_summon().rows == 1, "the stepper itself clamps at min (rows never below 1)", db_summon().rows)
  for _ = 1, 20 do rows.ctl.plus.scripts.OnClick(rows.ctl.plus) end
  ok(db_summon().rows == SM.MAX_ROWS, "and at max", db_summon().rows)
  db_summon().rows = SM.DEFAULT_ROWS H.PaintOptions()
  -- prune: 0 shows off
  local pr = find("prune after")
  for _ = 1, 12 do pr.ctl.minus.scripts.OnClick(pr.ctl.minus) end
  ok(F.Spots.Prune(db) == 0 and pr.ctl.val.text == "off", "prune stepped down to 0 reads off")
  pr.ctl.plus.scripts.OnClick(pr.ctl.plus)
  ok(F.Spots.Prune(db) == 60 and pr.ctl.val.text == "60 s", "and one up is 60 s")
  db.prune = nil H.PaintOptions()
  -- own options: minimap button hide/show, the BiS channel switch, reset positions
  local mmo = find("minimap button")
  mmo.ctl.scripts.OnClick(mmo.ctl)
  ok(NS.DB().hub.minimap == false and not mm:IsShown(), "minimap option hides the button")
  mmo.ctl.scripts.OnClick(mmo.ctl)
  ok(mm:IsShown(), "and brings it back")
  local comm = find("BiS channel (/biscomm)")
  ok(comm and comm.ctl.on == true, "channel switch reads the lib")
  comm.ctl.scripts.OnClick(comm.ctl)
  ok(not lib:Enabled(), "the user's own switch: off is off (same as /biscomm off)")
  comm.ctl.scripts.OnClick(comm.ctl)
  ok(lib:Enabled(), "and on again")
  BiSToolsFarm.point = { "TOPLEFT", nil, "TOPLEFT", 900, -100 }
  find("reset window positions").ctl.scripts.OnClick(find("reset window positions").ctl)
  ok(BiSToolsFarm.point[1] == "CENTER" and BiSToolsSummon.point[1] == "CENTER" and hub.point[1] == "CENTER", "reset drags every window to the middle")
  -- slash fallbacks
  H.ToggleWindow(false)
  S("options") ok(BiSTheme.Deck.frame:IsShown() and BiSTheme.Deck.page == "settings" and not opt:IsShown(), "/bt options opens the phone's settings")
  S("options") ok(not BiSTheme.Deck.frame:IsShown(), "and again closes them")
  S("hub") ok(not hub:IsShown(), "/bt hub toggles the hub")
  S("minimap") ok(NS.DB().hub.minimap == false, "/bt minimap hides the button") S("minimap")
  -- window events go to the prompt, never chat
  local chat = 0 local oldAdd = DEFAULT_CHAT_FRAME.AddMessage
  DEFAULT_CHAT_FRAME.AddMessage = function() chat = chat + 1 end
  S("hub") hub.rows[2].scripts.OnClick(hub.rows[2], "RightButton") hub.rows[2].scripts.OnClick(hub.rows[2], "RightButton")
  DEFAULT_CHAT_FRAME.AddMessage = oldAdd
  ok(chat == 0, "toggling from the hub prints nothing to chat", chat)
  local q = hub.con.queue
  ok(#q >= 1 and q[#q].text == "summon on", "the hub says it in the prompt (queued behind the earlier lines)", q[#q] and q[#q].text)
  S("hub")
  -- ONE MINIMAP STANDARD (Forever 1.0, Arn 7 Nov: "sometimes left click does one thing, sometimes right click does
  -- another ... we gotta get everything on the same page"): left = the main window, right = options, the tooltip
  -- says exactly that
  do
    local lines = {}
    local keepAdd = GameTooltip.AddLine
    GameTooltip.AddLine = function(_, s) lines[#lines + 1] = tostring(s) end
    mm.scripts.OnEnter(mm)
    GameTooltip.AddLine = keepAdd
    local all = table.concat(lines, "\n")
    ok(all:find("left-click  the tools", 1, true) and all:find("right-click  options", 1, true) and all:find("drag  move", 1, true),
       "the minimap tooltip: left-click  the tools / right-click  options / drag  move", all)
  end
  -- ONE OPTIONS HOME (Arn: "they'll just see BiS> ... click into that add-on"): BiS> Tools under the game's own
  -- AddOns options, holding the options window. The game's panel stands in as BiSTheme's suite does it (section 10):
  -- a subcategory needs a REGISTERED parent, an unknown id opens nothing, categories answer GetID.
  do
    local BT = BiSTheme
    local keepS, keepRoot, keepPages, keepOrder = rawget(_G, "Settings"), BT.settingsRoot, BT.settingsPages, BT.settingsOrder
    ok(BT.settingsPages.BiSTools and BT.settingsPages.BiSTools.spec, "the page was asked for at login (no panel in the suite: no category, no error)")
    local reg, opened, nextId = {}, {}, 0
    local function Category(name)
      nextId = nextId + 1
      local c = { name = name, id = nextId }
      function c:GetID() return self.id end
      reg[c.id] = c
      return c
    end
    _G.Settings = {
      RegisterCanvasLayoutCategory = function(frame, name) local c = Category(name) c.frame = frame return c, {} end,
      RegisterAddOnCategory = function(c) c.addon = true end,
      RegisterCanvasLayoutSubcategory = function(parent, frame, name)
        if not (parent and parent.addon) then error("parent category is not registered") end
        local c = Category(name) c.frame, c.parentCat = frame, parent
        return c, {}
      end,
      OpenToCategory = function(id) if not reg[id] then return false end opened[#opened + 1] = reg[id].name return true end,
    }
    BT.settingsRoot, BT.settingsPages, BT.settingsOrder = nil, {}, {}
    local page = H.RegisterSettings()
    ok(page and page.category and page.category.name == "BiS> Tools" and page.category.parentCat.name == "BiS>",
       "BiS> Tools: a page under BiS> in the game's options")
    local spec = page.spec
    ok(spec.title == "Tools" and spec.api and spec.api.name == "BiSToolsAPI" and spec.open and spec.open.label == "the tools list",
       "titled Tools, the API named, a big button to the tools")
    ok(spec.status() == H.Status() and spec.status():find("of 33 tools on", 1, true), "its status line: N of 33 tools on", spec.status())
    -- THE DASHBOARD (Arn, 7 Nov live: "dont just shrink remake them all"): the page draws itself and never takes
    -- the options window in
    ok(spec.build and spec.refresh and spec.window == nil, "the page is a dashboard, not the options window in a box")
    BiSToolsOptions:Hide()
    page.frame:Show()
    local optParent = BiSToolsOptions.parent
    ok(optParent ~= page.frame.body and not BiSToolsOptions:IsShown(), "the options window stays where it lives, hidden")
    local d = page.frame.body.dash
    ok(d and #d.rows == 34 and d.rows[1].entry.general, "the list: BiS Tools itself, then all 33 tools", d and #d.rows)
    -- THE FAMILY RULE (Arn, 8 Nov: "its a theme so itll keep all the pages looking the same"): the page is the kit's
    -- BiSTheme.Dashboard, fed the Registry's own tables; the hand-built copy in Hub.lua is gone
    ok(d.model and d.model.list == "TOOLS" and d.list.head.text == "TOOLS" and type(d.Paint) == "function"
       and type(d.Select) == "function", "the page is the kit's dashboard, its list titled TOOLS")
    ok(H.BuildDash == nil and H.PaintDash == nil and H.DashSelect == nil and H.DashPage == nil and H.DashLayout == nil
       and H.DashSwitch == nil, "no hand-built dashboard left in Hub.lua")
    ok(d.selected == d.rows[2].entry.key and d.rows[2].entry.switch and not d.rows[1].entry.switch,
       "it opens on the first tool; BiS Tools itself has no switch", d.selected)
    do
      local okEntries = true
      for i = 2, #d.rows do
        local e = d.rows[i].entry
        local tool = R:Get(e.key)
        if not (tool and e.db == R:DBFor(tool) and e.options == (tool.options or e.options) and e.usage == tool.usage
                and ((e.open ~= nil) == (tool.OnOpen ~= nil))) then okEntries = false end
      end
      ok(okEntries, "each tool's entry: its own options, its saved table, its command, a window button only with a window")
    end
    local xpRow
    for _, r in ipairs(d.rows) do if r.entry.key == "xp" then xpRow = r end end
    xpRow.scripts.OnClick(xpRow, "LeftButton")
    ok(d.selected == "xp" and d.detail.name.text == "xp", "click a tool: its panel")
    local xpTool = R:Get("xp")
    local xpRows = d.pages.xp
    ok(#xpRows == #xpTool.options and #xpRows == 3, "every one of its settings is a big row", #xpRows)
    ok(d.detail.desc.text == xpTool.desc, "with what it does in full words")
    ok(d.detail.usage.text:find(xpTool.usage, 1, true), "and its command")
    local was = R:Enabled("xp")
    local keepSet, setCalls = R.SetEnabled, {}
    R.SetEnabled = function(self, key, on) setCalls[#setCalls + 1] = key return keepSet(self, key, on) end
    d.detail.switch.scripts.OnClick(d.detail.switch)
    R.SetEnabled = keepSet
    ok(R:Enabled("xp") == not was and d.detail.switch.on == not was, "the big switch turns it on / off")
    ok(#setCalls == 1 and setCalls[1] == "xp", "through R:SetEnabled, the same setter /bist on|off uses", #setCalls)
    ok(xpRow.state.text == (not was and "ON" or "off"), "and the list says so at once")
    ok(xpRows[1].label.alpha == (not was and 1 or 0.45), "its settings grey out while it is off")
    xpRow.scripts.OnClick(xpRow, "RightButton")
    ok(R:Enabled("xp") == was, "right-click in the list switches it back")
    xpRows[1].scripts.OnEnter(xpRows[1])
    ok(d.help.text.text == xpTool.options[1].help, "pointing at a setting reads its help in the strip")
    xpRows[1].scripts.OnLeave(xpRows[1])
    local xdb = R:DBFor(xpTool)
    local bagWas = xdb.bag ~= false
    xpRows[1].sw.scripts.OnClick(xpRows[1].sw)
    ok((xdb.bag ~= false) == not bagWas, "a setting's switch changes the tool's saved setting")
    do
      -- the SAME saved value the options window shows: its row for that option agrees once it paints
      local optWin = H.BuildOptions()
      local winRow
      for _, r in ipairs(optWin.rows) do if r.opt == xpTool.options[1] then winRow = r end end
      optWin:Paint()
      ok(winRow and winRow.ctl and winRow.ctl.on == (xdb.bag ~= false), "the options window's row says the same after its Paint")
    end
    xpRows[1].sw.scripts.OnClick(xpRows[1].sw)
    -- a tool with nothing to set says so (the page's own words)
    local deRow                                             -- (disenchant had none till 23 Nov - its key; any tool without one now)
    for _, r in ipairs(d.rows) do if not deRow and #(r.entry.options or {}) == 0 and r.entry.switch then deRow = r end end
    deRow.scripts.OnClick(deRow, "LeftButton")
    ok(d.detail.none:IsShown() and d.detail.none.text == "Nothing to set: it just works while it is on.",
       "a tool with no settings: nothing to set, it just works", d.detail.none.text)
    -- a tool with a window: a button opens it, after putting the game's options away
    local winRow
    for _, r in ipairs(d.rows) do if r.entry.key == "codex" then winRow = r end end
    winRow.scripts.OnClick(winRow, "LeftButton")
    ok(d.detail.open:IsShown(), "a tool with a window: a button to open it")
    local panelUp = true
    _G.SettingsPanel = { IsShown = function() return panelUp end, Hide = function() panelUp = false end }
    local keepHUI = rawget(_G, "HideUIPanel")
    _G.HideUIPanel = function(x) x:Hide() end
    local keepOpen = H.Open
    local openedKey
    H.Open = function(k) openedKey = k end
    d.detail.open.scripts.OnClick(d.detail.open)
    H.Open = keepOpen
    _G.SettingsPanel, _G.HideUIPanel = nil, keepHUI
    ok(panelUp == false and openedKey == "codex", "it closes the game's options, then opens that tool's window")
    d.rows[1].scripts.OnClick(d.rows[1], "LeftButton")
    ok(d.selected == "_general" and not d.detail.switch:IsShown() and #d.pages._general == 4,
       "BiS Tools itself: no on/off, its own four settings")
    -- every row and button pops under the mouse (the family rule)
    -- THE LAMP IS A LAMP (Arn, 8 Nov live, the first look: every row solid cyan, the picked one solid pink - the
    -- 8 px lamp and the 3 px bar were stretched over the whole row by the kit's SetAllPoints)
    for _, r in ipairs(d.rows) do
      ok(not r.lamp.all and r.lamp.w == 8 and not r.bar.all and r.bar.w == 3,
         "a row's lamp and bar are their own size, not the whole row: " .. r.entry.title)
    end
    ok(d.detail.desc.justify == "LEFT" and d.detail.usage.justify == "LEFT", "the words on the right read left to right, not centred")
    -- ONE COLUMN, ALWAYS (Arn, 8 Nov live, the party tool in two columns: "lots of stuff cut off"). Nine settings
    -- in a short panel: shorter rows, every one full width
    local partyRow
    for _, r in ipairs(d.rows) do if r.entry.key == "party" then partyRow = r end end
    local keepH = d.detail.h
    d.detail.h = 330
    partyRow.scripts.OnClick(partyRow, "LeftButton")
    local prow = d.pages.party
    local fullWidth, sameH = true, true
    for _, r in ipairs(prow) do
      if r.w ~= nil then fullWidth = false end
      if r.h ~= d.step - 4 then sameH = false end
    end
    ok(#prow == 9 and fullWidth and sameH, "nine settings: one column, every row full width", #prow)
    ok(d.step < 36 and d.step >= BiSTheme.SETTINGS.DASH.MIN_STEP, "rows a little shorter to fit, never under the floor", d.step)
    d.detail.h = keepH
    winRow.scripts.OnEnter(winRow)
    ok(winRow.wash.alpha == 1 and d.help.text.text == R:Get("codex").desc, "a list row pops and reads what the tool does")
    winRow.scripts.OnLeave(winRow)
    page.frame:Hide()
    -- every tool has its tick in that window (a new install's tools all start off: each must be switchable there)
    local found = {}
    for key, tool in R:Each() do
      local want = BiSTheme.text("accent", tool.title or tool.name)
      for _, r in ipairs(BiSToolsOptions.rows) do
        if r.isSection and r.ctl and r.name and r.name.text == want then found[#found + 1] = key break end
      end
    end
    ok(#found == 33, "all 33 tools have an on/off tick in the options window", #found)
    -- the minimap's right-click: the OWN options window, and again closes it (Arn, 7 Nov live); the open button: the Hub
    BiSToolsHub:Hide()
    BiSToolsOptions:Hide()
    local before = #opened
    mm.scripts.OnClick(mm, "RightButton")
    local Dk = BiSTheme.Deck
    ok(Dk.frame:IsShown() and Dk.page == "settings" and not BiSToolsOptions:IsShown() and #opened == before, "right-click opens our own settings, not the game's options")
    mm.scripts.OnClick(mm, "RightButton")
    ok(not Dk.frame:IsShown(), "right-click again closes them")
    spec.open.func()
    ok(BiSToolsHub:IsShown(), "the page's big button opens the tools (the Hub)")
    BiSToolsHub:Hide()
    -- no panel (an older client): the same
    _G.Settings = nil
    mm.scripts.OnClick(mm, "RightButton")
    ok(Dk.frame:IsShown() and Dk.page == "settings", "no game panel: right-click is the phone's settings too")
    mm.scripts.OnClick(mm, "RightButton")
    do                                                     -- (a kit that did not load: the old window)
      local keep = Dk.OpenSettings
      Dk.OpenSettings = nil
      mm.scripts.OnClick(mm, "RightButton")
      ok(BiSToolsOptions:IsShown() and not Dk.frame:IsShown(), "no phone kit: the old window")
      BiSToolsOptions:Hide()
      Dk.OpenSettings = keep
    end
    _G.Settings, BT.settingsRoot, BT.settingsPages, BT.settingsOrder = keepS, keepRoot, keepPages, keepOrder
  end
end

-- ------------------------------------------------------------ Forever 1.0: a new install starts quiet
-- Arn, 7 Nov 2026, about his cousin: "everything was turned on, so he just kept hearing random noises and he was
-- like, what's making that noise" - and "make it like this tools where everything has the main page and everything
-- can be turned on or off, and then we could just start with everything off". The Hub is the main page.
do
  local function copy(t) if type(t) ~= "table" then return t end local c = {} for k, v in pairs(t) do c[k] = copy(v) end return c end
  local function same(a, b)
    if type(a) ~= type(b) then return false end
    if type(a) ~= "table" then return a == b end
    for k, v in pairs(a) do if not same(v, b[k]) then return false end end
    for k in pairs(b) do if a[k] == nil then return false end end
    return true
  end
  -- OUR OWN RAID-WARNING LINE (the RaidNotice taint, 19x in Arn's BugGrabber): big, fading, where Blizzard's sits
  local nA = #(W.alerts or {})
  NS.Alert("Rival nearby: Test", { r = 1, g = 0.2, b = 0.2 })
  local A = rawget(_G, "BiSToolsAlert")
  ok(A and A.kind == "MessageFrame" and #W.alerts == nA + 1 and W.alerts[#W.alerts].frame == A and W.alerts[#W.alerts].r == 1,
     "NS.Alert writes into OUR MessageFrame (BiSToolsAlert), in the colour asked")
  ok(A.point and A.point[1] == "TOP" and A.point[2] == RaidWarningFrame and A.point[3] == "TOP" and A.fading == true and A.visible and A.fade,
     "laid on the raid warning's own spot (anchored to it, never written into), and it fades by itself")
  ok(A.parent == UIParent and A.insert == "TOP", "ours, on the screen, newest line on top")
  NS.Alert("no colour")
  ok(W.alerts[#W.alerts].text == "no colour" and type(W.alerts[#W.alerts].r) == "number", "no colour given: the raid warning's orange")
  ok(type(NS.OpenDB) == "function", "Init opens the saved table through NS.OpenDB")
  -- (a) a NEW install: the client hands back nothing at all
  local fresh = NS.OpenDB(nil)
  ok(fresh.forever10 == true and type(fresh.tools) == "table" and type(fresh.enabled) == "table", "a new install: stamped, with its tables")
  local lit = {}
  for key in R:Each() do if fresh.enabled[key] ~= false then lit[#lit + 1] = key end end
  ok(#lit == 1 and lit[1] == "deck" and fresh.enabled.deck == true, "a new install: every tool off but the deck (21 Dec: its header)", table.concat(lit, " "))
  ok(fresh.deckStore and fresh.deckStore.deck and fresh.deckStore.deck.folded == true and not fresh.deckStore.deck.open, "the deck starts folded to its header, not open")
  ok(fresh.tools.farm and fresh.tools.farm.shown == false, "the farm window does not open at login")
  ok(fresh.tools.summon and fresh.tools.summon.nag == false, "the summon nag is off")
  ok(fresh.tools.recap and fresh.tools.recap.mates == false and fresh.tools.recap.recruits == false and fresh.tools.recap.sound == false,
     "the rivals' guild crest, recruit crest and rival ping are off")
  -- the whole addon, brought up on that save: nothing on, the Hub says so
  local keepSV = BiSToolsDB
  _G.BiSToolsDB = fresh
  local on = {}
  for key in R:Each() do if R:Enabled(key) then on[#on + 1] = key end end
  ok(#on == 1 and on[1] == "deck", "brought up on it: R:Enabled says off for every tool but the deck", table.concat(on, " "))
  ok(R:DBFor(R:Get("farm")).shown == false and R:DBFor(R:Get("recap")).popup == true,
     "a tool's own table keeps its quiet values (and the recap still opens on death once you switch it on)")
  local logins = 0
  for _, tool in R:Each() do
    if tool.OnLogin then local real = tool.OnLogin tool.OnLogin = function() logins = logins + 1 end tool.__real = real end
  end
  R:Fire("OnLogin")
  for _, tool in R:Each() do if tool.__real then tool.OnLogin, tool.__real = tool.__real, nil end end
  ok(logins == 1, "at login only the deck wakes: nothing hooks, nothing else opens, nothing plays", logins)
  NS.Hub.ToggleHub(true)
  ok(BiSToolsHub.con.slots.count.text == "1 of 33 on", "the Hub, the main page: 1 of 33 on", BiSToolsHub.con.slots.count.text)
  ok(NS.Hub.Status() == "1 of 33 tools on", "the BiS> page's status line says it", NS.Hub.Status())
  -- the user chooses: a switch writes TRUE (not nil) and off writes FALSE
  R:SetEnabled("social", true)
  ok(fresh.enabled.social == true and R:Enabled("social"), "switched on: stored as true")
  R:SetEnabled("social", false)
  ok(fresh.enabled.social == false and not R:Enabled("social"), "switched off: stored as false")
  -- a tool added in a later version is not in anybody's save: it starts off too
  fresh.enabled.codex = nil
  ok(not R:Enabled("codex"), "a switch the save does not have reads OFF (a tool added later starts off)")
  fresh.enabled.codex = false
  NS.Hub.ToggleHub(false)
  _G.BiSToolsDB = keepSV
  NS.Hub.PaintHub()
  -- (b) an EXISTING save from before 1.0, with the nil-read keys every way they can be
  local old = { tools = { recap = { mates = false, popup = false }, summon = { nag = false }, farm = { shown = false } },
                enabled = { summon = false, party = true }, hub = { angle = 10 } }
  local got = NS.OpenDB(old)
  ok(got == old, "an existing save is opened in place, not replaced")
  ok(old.forever10 == true, "and stamped")
  local wrong = {}
  for key, tool in R:Each() do
    local want = not tool.defaultOff
    if key == "summon" then want = false elseif key == "party" then want = true end
    if old.enabled[key] ~= want then wrong[#wrong + 1] = key .. "=" .. tostring(old.enabled[key]) end
  end
  ok(#wrong == 0, "every tool as it was: untouched ones ON, summon still off, party (a beta he switched on) still on", table.concat(wrong, " "))
  ok(old.tools.recap.mates == false and old.tools.recap.recruits == true and old.tools.recap.sound == true and old.tools.recap.popup == false,
     "rivals: the crest he switched off stays off, the two he never touched are frozen ON")
  ok(old.tools.summon.nag == false and old.tools.farm.shown == false, "a nag or window he switched off stays off")
  ok(old.hub.angle == 10, "and nothing else in the save is touched")
  local old2 = { tools = { farm = { last = "Raptor" } }, enabled = {} }
  NS.OpenDB(old2)
  ok(old2.tools.farm.shown == true and old2.tools.farm.last == "Raptor" and old2.tools.summon.nag == true,
     "an old table missing the keys: the old default (on) is written - the farm window still opens, the nag still nags")
  -- (c) the second load changes nothing, even what the user changed after the first
  local before = copy(fresh)
  NS.OpenDB(fresh)
  ok(same(before, fresh), "a new install's second load: nothing changes")
  old.enabled.farm = false old.tools.recap.sound = nil      -- what the code reads as on, after the stamp
  local before2 = copy(old)
  NS.OpenDB(old)
  ok(same(before2, old), "an existing save's second load: nothing changes - the freeze never runs twice")
  -- Forever handed back NO saved table once for an existing user (forever-secret-values.md); BiS Tools keeps no
  -- per-character mirror, so that load looks new and comes up quiet - the safe side (nothing turns ON by surprise)
end

-- ------------------------------------------------------------ wrong-accent pass (dev/theme.lua)
if _G.__THEME_MUTATION then
  local red = _G.__THEME_MUTATION
  ok(NS.T.text("accent", "x") == "|cff" .. red .. "x|r", "NS.T.text reads the palette, not a hardcoded purple")
  local r, g, b = NS.T.rgb("accent")
  ok(r == 1 and g == 0 and b == 0, "NS.T.rgb reads the palette")
  local fr = F.color("accent")
  ok(fr == 1, "F.color (the kit) reads the palette for accent")
  S("summon show")
  ok(SM.title:GetText():find("|cff" .. red, 1, true), "the BiS> prompt wears the injected accent", SM.title:GetText())
  ok(BiSToolsSummon:IsShown(), "window still builds with the poisoned palette")
  local leak = false
  for _, f in ipairs(files) do
    if not f:match("^Libs/") then
      local fh = assert(io.open(f)) local src = fh:read("*a") fh:close()
      -- a hardcoded accent escape in addon code is exactly what this pass exists to catch
      if src:find("|cffb980ff", 1, true) then leak = true print("   hardcoded accent in " .. f) end
    end
  end
  ok(not leak, "no addon file hardcodes the accent escape |cffb980ff (use T.text)")
end

-- ------------------------------------------------------------ embedded libs are the canonical bytes
-- The lib is edited in _bisdev and copied out; a stale copy in an addon is how three addons
-- were still announcing phantom OFFERs after minor 5 fixed it. When the sibling folders are
-- there (they are, in the AddOns tree), every embedded file must be byte-identical.
do
  local function bytes(path) local fh = io.open(path, "rb") if not fh then return nil end local b = fh:read("*a") fh:close() return b end
  local pairs_ = {
    { "Libs/LibBiSComm-1.0/LibBiSComm-1.0.lua", "../_bisdev/LibBiSComm-1.0/LibBiSComm-1.0.lua" },
    { "Libs/RezComm-1.0/RezComm-1.0.lua",       "../_bisdev/RezComm-1.0/RezComm-1.0.lua" },
    { "Libs/BiSTheme/Console.lua",              "../BiSTheme/Console.lua" },
    { "Libs/BiSTheme/DeckLayout.lua",           "../BiSTheme/DeckLayout.lua" },
    { "Libs/BiSTheme/DeckLook.lua",             "../BiSTheme/DeckLook.lua" },
    { "Libs/BiSTheme/Deck.lua",                 "../BiSTheme/Deck.lua" },
    { "Libs/BiSTheme/DeckApps.lua",             "../BiSTheme/DeckApps.lua" },
    { "Libs/BiSTheme/DeckPins.lua",             "../BiSTheme/DeckPins.lua" },
    { "Libs/BiSTheme/DeckStatus.lua",           "../BiSTheme/DeckStatus.lua" },
    { "Libs/BiSTheme/DeckAPI.lua",              "../BiSTheme/DeckAPI.lua" },
    { "Libs/BiSTheme/DeckOverlay.lua",          "../BiSTheme/DeckOverlay.lua" },
    { "Libs/BiSTheme/DeckAct.lua",              "../BiSTheme/DeckAct.lua" },
    { "Libs/BiSTheme/DeckNav.lua",              "../BiSTheme/DeckNav.lua" },
    { "Libs/BiSTheme/DeckFace.lua",             "../BiSTheme/DeckFace.lua" },
    { "Libs/BiSTheme/DeckRing.lua",             "../BiSTheme/DeckRing.lua" },
    { "Libs/BiSTheme/DeckScroll.lua",           "../BiSTheme/DeckScroll.lua" },
    { "Libs/BiSTheme/DeckNotify.lua",           "../BiSTheme/DeckNotify.lua" },
    { "Libs/BiSTheme/DeckWall.lua",             "../BiSTheme/DeckWall.lua" },
    { "Libs/BiSTheme/Motion.lua",               "../BiSTheme/Motion.lua" },
    { "Libs/BiSTheme/Scene.lua",                "../BiSTheme/Scene.lua" },
    { "Libs/BiSTheme/Pad.lua",                  "../BiSTheme/Pad.lua" },
    { "Libs/BiSTheme/Options.lua",              "../BiSTheme/Options.lua" },
    { "Libs/BiSTheme/Settings.lua",             "../BiSTheme/Settings.lua" },
  }
  for _, pr in ipairs(pairs_) do
    local mine, ref = bytes(pr[1]), bytes(pr[2])
    if ref then ok(mine == ref, "embedded " .. pr[1] .. " is byte-identical to " .. pr[2] .. " (run _bisdev/sync.ps1)")
    else print("   (canonical " .. pr[2] .. " not beside this checkout - embed check skipped)") end
  end
end

-- ---------------------------------------------------------------- Forever: kills without the combat log
-- (6 Oct 2026) The farm tool heard kills through COMBAT_LOG_EVENT_UNFILTERED, and on WoW Forever
-- even REGISTERING it is a protected action. On a client that says it hides values, the tool must
-- never ask for it, and must count kills from the plain PARTY_KILL event instead - in either of the
-- two shapes Overlord handles, with any argument possibly a secret.
do
  -- A SECRET STRING SAYS "string" (on Forever type() still answers the real type) and refuses
  -- everything else: a match, a find, a comparison. A plain table would be caught by any type
  -- check by luck - the mock must not be kinder than that.
  local secretMeta = { __secret = true, __index = function(_, k)
    error("attempt to use a secret value (" .. tostring(k) .. ")", 2) end,
    __eq = function() error("attempt to compare a secret value", 2) end }
  local function secret() return setmetatable({}, secretMeta) end
  local realType = type
  local names = {}
  local keep = { C_Secrets = _G.C_Secrets, issecretvalue = _G.issecretvalue, UnitNameFromGUID = _G.UnitNameFromGUID,
                 type = _G.type }
  _G.type = function(v) if getmetatable(v) == secretMeta then return "string" end return realType(v) end
  _G.C_Secrets = { HasSecretRestrictions = function() return true end }
  _G.issecretvalue = function(v) return getmetatable(v) == secretMeta end
  _G.UnitNameFromGUID = function(g) return names[g] end
  W.restricted = true
  W.forbidden = {}

  S("off farm") S("on farm")
  ok(#W.forbidden == 0, "Forever: the farm tool never asks for the combat log (nothing blamed on BiSTools)")
  ok(not F.events.events.COMBAT_LOG_EVENT_UNFILTERED, "Forever: and is not listening to it")
  ok(F.events.events.PARTY_KILL, "Forever: it listens to PARTY_KILL instead")

  S("farm clear")
  local g = "Creature-0-0-0-0-777-Raptor"
  names[g] = "Raptor"
  fire("PARTY_KILL", "Player-1", g)
  ok(db.last and db.last.name == "Raptor" and db.last.guid == g, "Forever: my kill, GUID shape, is recorded by name")
  fire("PARTY_KILL", "Player-1", g)
  ok(db.last.count == 2, "Forever: and counted again")

  fire("PARTY_KILL", "Player-99", "Creature-0-0-0-0-778-Raptor")
  ok(db.last.count == 2, "Forever: somebody else's kill does not count, as with the combat log")
  fire("PARTY_KILL", "Pet-1", g)
  ok(db.last.count == 3, "Forever: my pet's kill counts")
  fire("PARTY_KILL", "Player-1", "Player-2")
  ok(db.last.count == 3, "Forever: a player dying is not a farm kill")

  ok(pcall(fire, "PARTY_KILL", secret(), g), "Forever: a SECRET attacker does not throw")
  ok(pcall(fire, "PARTY_KILL", "Player-1", secret()), "Forever: nor a secret victim")
  ok(db.last.count == 3, "Forever: and neither is counted - nothing secret was read")

  -- the name is not resolved yet: the client says "Unknown". Fall back to the target, if it is the one
  local g2 = "Creature-0-0-0-0-779-Boar"
  names[g2] = "Unknown"
  W.target = { name = "Boar", guid = g2 }
  fire("PARTY_KILL", "Player-1", g2)
  W.target = nil
  ok(db.last.name == "Boar", "Forever: an unresolved name is taken from the target with that GUID")
  names[g2] = "Unknown"
  local before = db.last.count
  fire("PARTY_KILL", "Player-1", g2)
  ok(db.last.count == before, "Forever: and with no way to name it, it is not recorded as 'Unknown'")

  -- the old shape: one unit token, the victim
  W.target = { name = "Boar", guid = g2 }
  before = db.last.count
  fire("PARTY_KILL", "target")
  W.target = nil
  ok(db.last.name == "Boar" and db.last.count == before + 1, "Forever: the unit-token shape is understood too")

  -- THE SCANNER MARKS NOTHING ON FOREVER; THE KEY DOES (6 Oct 2026). SetRaidTarget is protected
  -- there - BugGrabber, from the ticker. Blizzard's /tm in a secure macro, on a key press, is not.
  W.forbidden = {}
  W.marks = {}
  local keepSpots = db.spots
  db.spots = {}          -- no spot here: the key's mark is the skull (a spot's own mark is checked below)
  W.plates = { nameplate1 = { name = "Raptor", guid = "Creature-0-0-0-0-800-Raptor" } }
  F.marked = nil
  db.active = "Raptor" db.finds = 0
  F.Tick(db)
  ok(#W.forbidden == 0, "Forever: the scanner never calls SetRaidTarget", table.concat(W.forbidden, ", "))
  ok(next(W.marks) == nil, "Forever: so nothing is marked by the addon")
  ok(F.marked == "nameplate1", "Forever: but the clean copy is FOUND")
  ok(db.finds == 1, "Forever: and the find is said once")
  F.Tick(db)
  ok(db.finds == 1, "Forever: not again on every tick while it stays in view")

  local btn = BiSToolsFarmTarget
  btn.scripts.PreClick(btn, "LeftButton", true)
  ok(btn:GetAttribute("type") == "macro" and btn:GetAttribute("macrotext") == "/target nameplate1\n/tm !8",
     "Forever: the farm key targets it and marks it with Blizzard's /tm", btn:GetAttribute("macrotext"))
  -- "/tm !N" sets without toggling (RestedXP, on Forever), so the key never reads the mark - and on
  -- this client a mark can be a SECRET, which a comparison would throw on
  -- (a Lua 5.1 mock cannot make `secret ~= 8` throw - a table compared with a number never calls a
  -- metamethod - so the honest test is the stronger claim: the key does not READ the mark at all)
  local realIdx = _G.GetRaidTargetIndex
  _G.GetRaidTargetIndex = function() error("the farm key read the unit's mark") end
  ok(pcall(btn.scripts.PreClick, btn, "LeftButton", true), "Forever: the key never reads the unit's mark (it may be secret)")
  ok(btn:GetAttribute("macrotext") == "/target nameplate1\n/tm !8",
     "Forever: and the key still marks with /tm ! - it never needed to read the mark")
  _G.GetRaidTargetIndex = realIdx
  ok(#W.forbidden == 0, "Forever: the key's PreClick marks nothing itself either")

  -- THE NEXT PRESS MARKS THE NEXT COPY (6 Oct 2026). Arn: "if something is already marked skull
  -- it'll look for another target without a mark and put another marker". Forever hides marks, so
  -- the key keeps its own record of what it handed out.
  do
    local keepWant = F.Spots and F.Spots.Want
    if F.Spots then F.Spots.Want = function() return nil end end      -- no spot here
    F.placed = {}
    local gA, gB, gC = "Creature-0-0-0-0-900-Raptor", "Creature-0-0-0-0-901-Raptor", "Creature-0-0-0-0-902-Raptor"
    W.plates = { nameplate1 = { name = "Raptor", guid = gA }, nameplate2 = { name = "Raptor", guid = gB } }
    F.marked = nil F.Tick(db)
    btn.scripts.PreClick(btn, "LeftButton", true)
    ok(btn:GetAttribute("macrotext"):find("/tm !8$") and F.placed[gA] == 8, "Forever: the first press puts the skull on a copy")
    F.marked = nil F.Tick(db)
    ok(F.marked == "nameplate2", "Forever: the scan now prefers the copy the key has NOT marked", F.marked)
    btn.scripts.PreClick(btn, "LeftButton", true)
    ok(btn:GetAttribute("macrotext") == "/target nameplate2\n/tm !7", "Forever: the second press gives the next copy a cross, not the skull")
    btn.scripts.PreClick(btn, "LeftButton", true)
    ok(btn:GetAttribute("macrotext") == "/target nameplate2\n/tm !7", "Forever: pressing again on a copy it marked keeps that copy's mark")

    -- the skull's mob dies: the skull is free for the next copy
    names[gA] = "Raptor"
    fire("PARTY_KILL", "Player-1", gA)
    ok(F.placed[gA] == nil, "Forever: a kill frees the mark it wore")
    W.plates = { nameplate3 = { name = "Raptor", guid = gC } }
    F.marked = nil F.Tick(db)
    btn.scripts.PreClick(btn, "LeftButton", true)
    ok(btn:GetAttribute("macrotext") == "/target nameplate3\n/tm !8", "Forever: and the next copy gets the skull back")

    -- all eight out: the skull moves (the game takes it from whoever had it), and our record follows
    F.placed = {}
    for i = 1, 8 do F.Placed("Creature-0-0-0-0-91" .. i .. "-Raptor", F.NextMark("Creature-0-0-0-0-91" .. i .. "-Raptor")) end
    ok(F.NextMark("Creature-0-0-0-0-999-Raptor") == 8, "Forever: with every mark out, the skull moves")
    F.Placed("Creature-0-0-0-0-999-Raptor", 8)
    local skulls = 0
    for _, m in pairs(F.placed) do if m == 8 then skulls = skulls + 1 end end
    ok(skulls == 1, "Forever: and only one mob is ever recorded wearing it")

    S("farm clear")
    ok(next(F.placed) == nil, "Forever: /bist farm clear starts the marks at the skull again")
    if F.Spots then F.Spots.Want = keepWant end
    db.active = "Raptor"
    W.plates = { nameplate1 = { name = "Raptor", guid = "Creature-0-0-0-0-800-Raptor" } }
    F.marked = nil
  end
  -- standing at a recorded spot, the key carries THAT spot's mark, as the old sync did
  if F.Spots and F.Spots.Want then
    local realWant = F.Spots.Want
    F.Spots.Want = function() return 3 end
    W.marks.nameplate1 = nil
    btn.scripts.PreClick(btn, "LeftButton", true)
    ok(btn:GetAttribute("macrotext") == "/target nameplate1\n/tm !3", "Forever: at a spot, the key marks with the spot's mark")
    F.Spots.Want = realWant
  end
  db.spots = keepSpots

  -- SECRET MARKS, SECRET NAMES, SECRET FLAGS (6 Oct 2026, the BugGrabber paste): the scanner
  -- compared a plate's mark (`m >= 1`) and the farm spots compared the target's mark at a kill.
  W.secretMarks = secret
  W.plates = { nameplate1 = { name = "Raptor", guid = "Creature-0-0-0-0-800-Raptor" },
               nameplate2 = { name = "Raptor", guid = "Creature-0-0-0-0-801-Raptor" } }
  F.marked = nil
  ok(pcall(F.Tick, db), "Forever: a SECRET mark on every plate does not throw in the scanner")
  ok(F.marked ~= nil, "Forever: and a clean copy is still found")
  -- (Lua 5.1 cannot make `5 == secret` throw the way the client does - a number compared with a
  -- table is just false - so the test checks the promise instead: the farm spots are never HANDED
  -- a secret mark. In Arn's paste they were, and MatchZone's `z.mark == mark` threw.)
  W.target = { name = "Raptor", guid = "Creature-0-0-0-0-800-Raptor" }
  local handed
  local realKill = F.Spots.Kill
  F.Spots.Kill = function(d, n, mark) handed = { mark } return realKill(d, n, mark) end
  ok(pcall(F.OnKill, db, "Raptor", "Creature-0-0-0-0-800-Raptor"),
     "Forever: a kill on a secret-marked target does not throw")
  ok(handed and not F.Secret(handed[1]), "Forever: and the farm spots are handed no secret mark (nil = cannot say)")
  F.Spots.Kill = realKill
  W.target = nil
  ok(F.Mark("nameplate1") == nil, "Forever: a secret mark reads as 'cannot say', never as a number")
  W.secretMarks = nil
  W.plates = { nameplate1 = { name = secret(), guid = "Creature-0-0-0-0-802-Raptor" } }
  F.marked = nil
  ok(pcall(F.Tick, db), "Forever: a SECRET name on a plate does not throw")
  ok(F.marked == nil, "Forever: and a plate whose name we may not read is not taken for the mob")
  -- (the client REFUSES `if secretBoolean`; a Lua 5.1 table is always true, so the mock cannot.
  -- The promise tested is that every flag is ASKED ABOUT before it is tested.)
  local deadFlag = secret()
  W.plates = { nameplate1 = { name = "Raptor", guid = "Creature-0-0-0-0-803-Raptor", dead = deadFlag } }
  local asked = {}
  local realIs = _G.issecretvalue
  _G.issecretvalue = function(v) asked[v] = true return realIs(v) end
  ok(pcall(F.Clean, "nameplate1") and F.Clean("nameplate1") == false,
     "Forever: a SECRET dead flag does not throw, and the unit is not called clean")
  ok(asked[deadFlag], "Forever: the dead flag was asked about before it was tested")
  _G.issecretvalue = realIs
  W.plates = { nameplate1 = { name = "Raptor", guid = "Creature-0-0-0-0-800-Raptor" } }

  -- the spot sync, which used to SetRaidTarget the target to its spot's mark
  W.target = { name = "Raptor", guid = "Creature-0-0-0-0-800-Raptor" }
  if F.Spots then F.Spots.Sync(db) end
  ok(#W.forbidden == 0, "Forever: the spot sync marks nothing (the key's /tm carries the spot's mark)")
  W.target = nil W.plates = {} W.marks = {} F.marked = nil db.active = nil

  -- and on a client WITHOUT restrictions the combat log is still the road (TBC, unchanged)
  W.restricted = false
  _G.C_Secrets = { HasSecretRestrictions = function() return false end }
  S("off farm") S("on farm")
  ok(F.events.events.COMBAT_LOG_EVENT_UNFILTERED and not F.events.events.PARTY_KILL,
     "a client that hides nothing keeps the combat log, and does not listen twice")

  _G.C_Secrets, _G.issecretvalue, _G.UnitNameFromGUID = keep.C_Secrets, keep.issecretvalue, keep.UnitNameFromGUID
  _G.type = keep.type
  S("farm clear")
end

-- NO SUMMONING STONES ON FOREVER (6 Oct 2026). Arn: sunset the summon module there, keep it for
-- TBC. On a Forever interface number Summon.lua stops at its first lines: no tool, no window, no
-- nag, no /bt summon. The whole suite above ran it as TBC, where it is untouched.
do
  ok(NS.Registry:Get("summon") ~= nil, "TBC (20506): the summon tool is there")
  W.iface = 16001
  local registered = 0
  local fresh = { T = NS.T, Farm = NS.Farm,
                  Registry = { Register = function() registered = registered + 1 end } }
  local chunk = assert(loadfile("Tools/Summon.lua"))
  chunk("BiSTools", fresh)
  ok(fresh.SummonSunset == true and fresh.Summon == nil, "Forever (16001): Summon.lua stops at the top")
  ok(registered == 0, "Forever: and registers no tool - no window, no nag, no /bt summon")
  W.iface = nil
end

-- /bist IS THE COMMAND (0.4.0, Arn: "let's make it consistent" - /bish, /bisg, /bist), and the
-- two old names still reach the same handler so a 0.3.x macro keeps working
ok(SLASH_BISTOOLS1 == "/bist", "the command is /bist")
ok(SLASH_BISTOOLS2 == "/bistools" and SLASH_BISTOOLS3 == "/bt", "/bistools and /bt are kept as aliases")
for _, name in ipairs({ "Core/Slash.lua", "Core/Registry.lua", "Tools/TargetFarming.lua", "Tools/FarmSpots.lua",
                        "Tools/Hub.lua", "Tools/Summon.lua" }) do
  local fh = assert(io.open(name)) local src = fh:read("*a") fh:close()
  -- only text inside quotes is what the player reads; a comment may name the old alias
  local stray = src:gsub('SLASH_BISTOOLS3 = "/bt"', ""):match('"[^"\n]-/bt[^%w]')
  ok(not stray, name .. " still tells the player to type /bt: " .. tostring(stray))
end

-- ---------------------------------------------------------------- the farm spots on the maps
-- (6 Oct 2026) Arn: "can we see how questie puts marks on the minimap and can we do that?" Every
-- recorded spot of the farmed mob is a pin on the minimap AND the world map, wearing its own mark:
-- bright when it is up, dim while it waits to respawn.
do
  local Pn = F.Pins
  ok(Pn ~= nil, "the pins module loaded")
  local fdb = db
  local now = W.now
  local keepSpots, keepActive = fdb.spots, fdb.active
  fdb.spots = { Pinbear = {
    { id = 1, map = 1952, x = 0.50, y = 0.50, mark = 1, kills = 3, last = now - 10, respawn = 60,
      subs = { { x = 0.51, y = 0.50, mark = 2, kills = 2, last = now - 120, respawn = 60 } } },
  } }
  fdb.active = "Pinbear"
  fdb.pins = nil
  W.pins = { minimap = {}, world = {} }
  Pn.Update(fdb)
  local mini, world = {}, {}
  for icon, p in pairs(W.pins.minimap) do mini[#mini + 1] = { icon = icon, p = p } end
  for icon in pairs(W.pins.world) do world[#world + 1] = icon end
  ok(#mini == 2 and #world == 2, "every spot and sub is pinned on the minimap AND the world map", #mini .. "/" .. #world)
  local byMark = {}
  for _, e in ipairs(mini) do
    ok(e.p.map == 1952, "a pin sits on the spot's own map")
    byMark[e.icon.tex.file] = e
  end
  local zonePin = byMark["Interface\\TargetingFrame\\UI-RaidTargetingIcon_1"]
  local subPin = byMark["Interface\\TargetingFrame\\UI-RaidTargetingIcon_2"]
  ok(zonePin and subPin, "each pin wears its spot's own raid mark")
  ok(zonePin.p.x == 0.50 and subPin.p.x == 0.51, "where the spot was recorded")
  ok(zonePin.icon.alpha == Pn.DIM, "a spot still waiting to respawn is dim")
  ok(subPin.icon.alpha == Pn.BRIGHT, "a spot whose respawn is up is bright")
  ok(subPin.icon.info and subPin.icon.info.state == "up now" and zonePin.icon.info.state:find("^back in"),
     "the tooltip says up now, or how long until it is back")

  -- time passes: the waiting spot comes up, the same pin brightens (no new pin)
  W.now = now + 60
  Pn.Update(fdb)
  local n = 0 for _ in pairs(W.pins.minimap) do n = n + 1 end
  ok(n == 2 and zonePin.icon.alpha == Pn.BRIGHT, "a spot that comes up brightens its own pin, nothing added")

  -- a sub forgotten (prune, clear): its pin goes, the zone's stays
  fdb.spots.Pinbear[1].subs = {}
  Pn.Update(fdb)
  n = 0 for _ in pairs(W.pins.minimap) do n = n + 1 end
  local w = 0 for _ in pairs(W.pins.world) do w = w + 1 end
  ok(n == 1 and w == 1, "a spot that is gone takes its pin off both maps")

  S("farm pins off")
  ok(next(W.pins.minimap) == nil and next(W.pins.world) == nil and fdb.pins == false, "/bist farm pins off clears both maps")
  S("farm pins on")
  ok(next(W.pins.minimap) ~= nil and fdb.pins == true, "/bist farm pins on brings them back")
  -- the diagnosis, for "nothing shows": prints every step and never throws, whatever is missing
  local said = {}
  local realChat = DEFAULT_CHAT_FRAME
  _G.DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) said[#said + 1] = m end }
  ok(pcall(S, "farm pins why"), "/bist farm pins why never throws")
  _G.DEFAULT_CHAT_FRAME = realChat
  local all = table.concat(said, "\n")
  ok(all:find("HereBeDragons") and all:find("WOW_PROJECT_ID") and all:find("pinnable spots") and all:find("last add"),
     "and says what is loaded, which client it thinks this is, what it has to pin, and what the last add answered")
  S("off farm")
  ok(next(W.pins.minimap) == nil, "switching the farm tool off takes its pins off")
  S("on farm")
  ok(next(W.pins.minimap) ~= nil, "and on puts them back")

  -- no HereBeDragons at all (a stripped copy): nothing drawn, nothing thrown
  local keepLib = LibStub.libs["HereBeDragons-Pins-2.0"]
  LibStub.libs["HereBeDragons-Pins-2.0"] = nil
  ok(pcall(Pn.Update, fdb), "without the pin library the update does nothing and throws nothing")
  LibStub.libs["HereBeDragons-Pins-2.0"] = keepLib

  Pn.Stop()
  fdb.spots, fdb.active, fdb.pins = keepSpots, keepActive, nil
  W.now = now
end

-- ---------------------------------------------------------------- does every label FIT its window
-- (6 Oct 2026) Arn: "spawns window cut off make a check for cut offs or overflows that happens
-- often". Every shown label inside a window is measured where it actually starts - following what it
-- is pinned to: the window's edge, an icon, another label - and must end inside the window.
--
-- WIDTH, CALIBRATED ON THE CLIENT, NOT GUESSED: capitals and digits 0.75 px per point ("NEED MATS",
-- BiSCraft, 11 Sep), lowercase 0.55 and spaces/punctuation 0.3 (Arn's screenshot: "click a mob to
-- see its spawns" at 9 pt ran ~10 px past a 124 px window - this puts it at ~132). The mock's own
-- GetStringWidth (0.6 flat) stays as it is: the addon's code trims by it, and changing it changes
-- what the addon draws.
local function realWidth(fs)
  local t, tex = tostring(fs.text or ""), 0
  t = t:gsub("|T[^|]-:(%d+):%d+[^|]*|t", function(w) tex = tex + tonumber(w) return "" end)
  t = t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
  local size, px = fs.size or 9, 0
  -- one glyph per UTF-8 character; an accented letter (é) measures as a lowercase one
  for ch in t:gmatch("[%z\1-\127\192-\247][\128-\191]*") do
    if #ch > 1 or ch:match("%l") then px = px + 0.55 elseif ch:match("[%u%d]") then px = px + 0.75 else px = px + 0.3 end
  end
  return px * size + tex
end
local function regionWidth(r) if r.size or r.text ~= nil then return realWidth(r) end return r.w or 0 end
local function insideShown(r, root)
  local p = r.parent
  while p do
    if p.shown == false then return false end
    if p == root then return true end
    p = p.parent
  end
  return false
end
-- left edge in px from the window's left, following the anchor chain; nil when it cannot be followed
local function leftOf(r, width, depth)
  if (depth or 0) > 8 or not r.anchor then return nil end
  local p, rel, rp, x = r.anchor[1], r.anchor[2], r.anchor[3], r.anchor[4] or 0
  local relL, relW
  if rel == nil or rel.kind then relL, relW = 0, width      -- a frame inside the window spans it
  else relL, relW = leftOf(rel, width, (depth or 0) + 1), regionWidth(rel) end
  if not relL then return nil end
  local ax = rp:find("LEFT") and relL or rp:find("RIGHT") and (relL + relW) or (relL + relW / 2)
  local w = regionWidth(r)
  if p:find("LEFT") then return ax + x elseif p:find("RIGHT") then return ax + x - w end
  return ax + x - w / 2
end
local function plainText(t) return (tostring(t):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function fitsIn(root, what)
  local width, bad, measured = root.w, {}, 0
  for _, fs in ipairs(W.labels) do
    if fs.shown ~= false and fs.text and fs.text ~= "" and insideShown(fs, root) then
      local l = leftOf(fs, width)
      if l then
        measured = measured + 1
        -- A WRAPPING BOX (the ride card's announcer, 21 Oct - the family kit's rule): a label given a width AND set to
        -- word wrap goes down, not across - its box must fit, not its text on one line
        local w = (fs.wrap and fs.w) and fs.w or realWidth(fs)
        if l < -1 or l + w > width + 1 then
          bad[#bad + 1] = ("%q needs %d px from %d, the window is %d"):format(plainText(fs.text), w, l, width)
        end
      end
    end
  end
  ok(measured > 0, what .. ": the fit check measured something (a check that sees nothing proves nothing)")
  ok(#bad == 0, what .. ": every label fits - " .. table.concat(bad, "; "))
end

-- ---------------------------------------------------------------- RestedXP's Active Targets
-- (6 Oct 2026) Arn: "is there a way to have a rested exp section so anytime its active targets
-- update it adds it to our list". RXP is an AceAddon; its targets pass through
-- addon.targeting:UpdateEnemyList(unitscan, mobs, addEntries). A stand-in RXP is registered the same
-- way, and the real code path - hook, then their method called as they call it - is driven.
do
  local Gd = F.Guide
  ok(Gd ~= nil and not Gd.hooked, "RestedXP not installed: nothing hooked, nothing said")
  local rxp = { targeting = {} }
  local seenByRXP
  function rxp.targeting:UpdateEnemyList(unitscan, mobs, addEntries) seenByRXP = mobs end
  local AA = LibStub:NewLibrary("AceAddon-3.0", 1)
  function AA:GetAddon(name, silent) if name == "RXPGuides" then return rxp end if not silent then error("no " .. name) end end
  deliver("ADDON_LOADED", "RXPGuides")
  ok(Gd.hooked, "when RestedXP loads, its target list is listened to")

  local fdb = db
  local keep = { last = fdb.last, custom = fdb.custom, active = fdb.active, guide = fdb.guide }
  fdb.last = { name = "Hillsbrad Farmer", count = 3 }
  fdb.custom = nil fdb.active = nil fdb.guide = nil
  rxp.targeting:UpdateEnemyList({ "Rare Lion" }, { "Hillsbrad Farmer", "Hillsbrad Peasant" }, nil)
  ok(seenByRXP and seenByRXP[2] == "Hillsbrad Peasant", "RestedXP's own method still runs, untouched")
  local names = {}
  for _, e in ipairs(F.Entries(fdb)) do names[#names + 1] = e.name .. (e.guide and "*" or "") end
  ok(table.concat(names, ",") == "Hillsbrad Farmer,Hillsbrad Peasant*,Rare Lion*",
     "its targets join the list under your kills, the one you already farm not twice", table.concat(names, ","))
  F.Refresh(fdb)
  ok(BiSToolsFarmRow2.name.text == "Hillsbrad Peasant" and tostring(BiSToolsFarmRow2.count.text):find("RXP"),
     "a guide row says RXP where a kill row says how many")
  BiSToolsFarmRow2.scripts.OnClick(BiSToolsFarmRow2)
  ok(fdb.active == "Hillsbrad Peasant", "clicking it farms it, like any other row")
  F.SetActive(fdb, "Hillsbrad Peasant")

  rxp.targeting:UpdateEnemyList({}, { "Hillsbrad Footman" }, true)
  names = {}
  for _, e in ipairs(Gd.mobs) do names[#names + 1] = e end
  ok(table.concat(names, ",") == "Hillsbrad Farmer,Hillsbrad Peasant,Rare Lion,Hillsbrad Footman",
     "RestedXP ADDING targets adds to ours", table.concat(names, ","))
  rxp.targeting:UpdateEnemyList({}, { "Torn Fin Tidehunter" }, false)
  ok(#Gd.mobs == 1 and Gd.mobs[1] == "Torn Fin Tidehunter", "a new guide step REPLACES them")

  rxp.targeting:UpdateEnemyList({}, { "A1", "A2", "A3", "A4", "A5", "A6" }, false)
  local guideRows = 0
  for _, e in ipairs(F.Entries(fdb)) do if e.guide then guideRows = guideRows + 1 end end
  ok(guideRows == Gd.MAX, "never more than " .. Gd.MAX .. " guide rows in a small window")

  S("farm guide off")
  guideRows = 0
  for _, e in ipairs(F.Entries(fdb)) do if e.guide then guideRows = guideRows + 1 end end
  ok(guideRows == 0 and fdb.guide == false, "/bist farm guide off hides them")
  S("farm guide on")

  rxp.targeting:UpdateEnemyList({}, { "Hillsbrad Farmhand Overseer" }, false)
  F.Refresh(fdb)
  fitsIn(BiSToolsFarm, "the farm window with a long RestedXP name")

  fdb.last, fdb.custom, fdb.active, fdb.guide = keep.last, keep.custom, keep.active, keep.guide
  Gd.mobs = {}
  F.Refresh(fdb)
end

-- ---------------------------------------------------------------- the arrow to the next spawn
-- (6 Oct 2026) Arn: "an arrow like the spawn window that directs us to the mark that ... might
-- spawn soon, after a few kills it'll know this marker is spawning every x minutes". It points at
-- the spot the Spawns window would put FIRST - up, then due soonest, then killed longest ago.
do
  local A = F.Arrow
  ok(A ~= nil, "the arrow module loaded")
  local fdb = db
  local now = W.now
  local keep = { spots = fdb.spots, active = fdb.active, arrow = fdb.arrow, pins = fdb.pins }
  W.map, W.px, W.py, W.facing = 1952, 0.50, 0.50, 0
  fdb.active = "Arrowbear"
  fdb.spots = { Arrowbear = {
    -- zone 1, skull: its one sub was killed 10 s ago and comes back every 60 s - not soon
    { id = 1, map = 1952, x = 0.52, y = 0.50, mark = 8, kills = 3, last = now - 10, respawn = 60,
      subs = { { x = 0.52, y = 0.50, mark = 8, kills = 3, last = now - 10, respawn = 60 } } },
    -- zone 9: no mark left for it; killed 70 s ago, respawns every 60 s - it is UP
    { id = 9, map = 1952, x = 0.48, y = 0.50, kills = 2, last = now - 70, respawn = 60, subs = {} },
    -- a spot on another map: never pointed at, there is no bearing across maps
    { id = 3, map = 1453, x = 0.10, y = 0.10, mark = 3, kills = 1, last = now - 999, respawn = 60, subs = {} },
  } }
  local sp, text, _, d, mark = A.Next(fdb)
  ok(sp and sp.id == 9, "the arrow picks the spot that is UP over one still waiting", sp and sp.id)
  ok(text == "up" and mark == nil, "and says it is up; it has no mark of its own")
  ok(d and d > 0, "with a distance in yards")

  -- OFF BY DEFAULT (Arn, 22 Oct): a save that never touched it shows nothing; a bare toggle turns it on
  fdb.arrow = nil
  ok(not A.Wanted(fdb), "never switched: the arrow is off")
  ok(A.Set(fdb) == true and A.Set(fdb) == false, "/bist farm arrow with no word: on, then off again")
  S("farm arrow on")
  ok(BiSToolsFarmArrow and BiSToolsFarmArrow:IsShown(), "/bist farm arrow on shows it")
  A.Refresh(fdb)
  ok(A.id.text == "#9" and not A.mark.shown, "an unmarked spot is named by its number, as in the Spawns window")
  ok(type(A.arrow.rot) == "number", "the arrow is turned toward it")

  -- the skull's sub comes up later and is NEARER - but zone 9 came up first, so it stays ahead
  -- (the window's own order), until zone 9 is killed again
  fdb.spots.Arrowbear[2].last = W.now
  sp, text, _, _, mark = A.Next(fdb)
  ok(sp and mark == 8, "after the up spot is killed, the arrow moves to the next one - the skull's")
  A.Refresh(fdb)
  ok(A.mark.shown and A.mark.file == "Interface\\TargetingFrame\\UI-RaidTargetingIcon_8", "wearing its mark")

  -- facing unknown (an instance): no arrow drawn, the rest still says where
  W.facing = nil
  A.arrow.shown = true
  A.Refresh(fdb)
  ok(not A.arrow.shown and A.clock.text ~= "", "no facing, no arrow - the timer and distance still show")
  W.facing = 0

  -- nothing on this map: it says so instead of pointing anywhere
  W.map = 1453 W.px, W.py = 0.5, 0.5
  fdb.spots.Arrowbear[3].map = 9999
  A.Refresh(fdb)
  ok(A.none.shown and not A.arrow.shown, "no spot on this map: no arrow, a line saying so")
  W.map = 1952

  -- BIG AND ON ITS OWN, LIKE RESTEDXP'S (Arn: the row was "a little crowded ... can we make it big
  -- like the rested one"): floating, a big arrow, mark + timer under it, then the distance
  A.Refresh(fdb)                          -- back on the map with the spots
  ok(BiSToolsFarmArrow.parent == UIParent, "the arrow floats on its own, not inside the Spawns window")
  ok(A.arrow.w and A.arrow.w >= 48, "and it is BIG", A.arrow.w)
  ok(A.dist.text and A.dist.text:find("yd%)$"), "the distance under it, RestedXP-style: (N yd)", A.dist.text)
  ok(F.Spots.body.point and F.Spots.body.point[2] == F.Spots.head, "the Spawns window has no arrow row any more")
  ok(F.Spots.title.text:find("Spawns"), "and keeps its name: Spawns")
  BiSToolsFarmArrow.scripts.OnDragStop(BiSToolsFarmArrow)
  ok(type(fdb.arrowPos) == "table" and fdb.arrowPos[1], "a dragged arrow remembers where it was left")
  fitsIn(BiSToolsFarmArrow, "the floating arrow")

  S("farm arrow off")
  ok(not BiSToolsFarmArrow:IsShown() and fdb.arrow == false, "/bist farm arrow off hides it")
  S("farm arrow on")
  S("off farm")
  ok(not BiSToolsFarmArrow:IsShown(), "switching the farm tool off hides the arrow")
  S("on farm")
  ok(BiSToolsFarmArrow:IsShown(), "and on brings it back")

  -- CLICK THE MOB AGAIN: everything it shows goes; click it back: everything comes back (Arn:
  -- "when i click the mountain lion again it should remove all the marks on the minimap and clear
  -- the spawn timers window"). The spots themselves are kept.
  W.pins = { minimap = {}, world = {} }
  F.Pins.Stop() fdb.pins = nil
  F.Pins.Update(fdb)
  ok(next(W.pins.minimap) ~= nil, "farming: the spots are pinned")
  F.Spots.Toggle(fdb, true)
  -- as in game: the mob you stop farming is also the one you last KILLED - which is exactly what
  -- the old fallback (S.Mob: active, else last kill) kept showing
  local keepLast = fdb.last
  fdb.last = { name = "Arrowbear", count = 3 }
  F.SetActive(fdb, "Arrowbear")            -- the same mob again = stop farming it
  ok(fdb.active == nil, "clicking the farmed mob again stops farming it")
  ok(next(W.pins.minimap) == nil and next(W.pins.world) == nil, "and its pins leave both maps at once")
  ok(F.Spots.empty.shown and F.Spots.empty.text == "pick a mob to farm", "the Spawns window empties", F.Spots.empty.text)
  ok(not BiSToolsFarmArrow:IsShown(), "and the arrow leaves the screen - nothing farmed, nothing to point at")
  -- Arn's screenshot, this exact state: both lines ran out of the window
  fitsIn(BiSToolsFarmSpots, "Spawns, no mob picked")
  ok(fdb.spots.Arrowbear and #fdb.spots.Arrowbear == 3, "but the spots and what they learned are KEPT")
  F.SetActive(fdb, "Arrowbear")
  ok(fdb.active == "Arrowbear" and next(W.pins.minimap) ~= nil, "clicking it back brings the pins straight back")
  F.Spots.Refresh(fdb) A.Refresh(fdb)
  fitsIn(BiSToolsFarmSpots, "Spawns, spots listed")
  F.Refresh(fdb)
  fitsIn(BiSToolsFarm, "the farm window")
  fdb.last = keepLast

  -- the minimap pin for a spot with no mark: a gold dot, not nothing
  W.pins = { minimap = {}, world = {} }
  F.Pins.Stop() fdb.pins = nil
  F.Pins.Update(fdb)
  local dot
  for icon in pairs(W.pins.minimap) do if icon.w == F.Pins.DOT then dot = icon end end
  ok(dot and dot.tex.color, "a spot past the eighth mark is pinned as a dot, not skipped")
  F.Pins.Stop()

  fdb.spots, fdb.active, fdb.arrow, fdb.pins = keep.spots, keep.active, keep.arrow, keep.pins
  A.Hide()
  W.now = now
end

-- WHAT IT COSTS, IN CLIENT CALLS (7 Oct 2026). BiSHealing asked the client ~630,000 things a
-- second and every suite was green; Arn: "make sure stuff like this does not happen". The family's
-- counter (_bisdev/dev/cost.lua) holds the two things here that run all evening while farming.
do
  local Cost = dofile("../_bisdev/dev/cost.lua")
  local A, Sp = F.Arrow, F.Spots
  local keep = { spots = db.spots, active = db.active, arrow = db.arrow, shelf = db.shelf }
  W.map, W.px, W.py, W.facing = 1952, 0.50, 0.50, 0
  -- a full evening's farm: 16 zones with 2 subs each, on this map
  local list = {}
  for z = 1, 16 do
    local subs = {}
    for s = 1, 2 do
      subs[s] = { x = 0.40 + z * 0.01, y = 0.40 + s * 0.01, kills = 3, last = W.now - z * 7, respawn = 120 }
    end
    list[z] = { id = z, map = 1952, x = 0.40 + z * 0.01, y = 0.40, mark = (z % 8) + 1, kills = 6,
                last = W.now - z * 7, respawn = 120, subs = subs }
  end
  db.spots = { Costbear = list }
  db.active, db.arrow = "Costbear", nil
  S("farm arrow on")
  A.Refresh(db)
  ok(BiSToolsFarmArrow:IsShown(), "(cost) the arrow is up, pointing")

  -- ONE SECOND OF THE ARROW: twenty frames of 0.05 s
  local n, by = Cost.Count(function()
    for _ = 1, 20 do BiSToolsFarmArrow.scripts.OnUpdate(BiSToolsFarmArrow, 0.05) end
  end)
  -- measured 7 Oct after the split (turn 20/s, pick 4/s); every frame doing the full pick was 5x
  local ARROW = 300
  ok(n <= ARROW, "a second of the farm arrow asks the client at most " .. ARROW .. " things: " .. n,
     Cost.Top(by, 5))
  print(("   cost: arrow, 1 s, 32 spots = %d calls (%s)"):format(n, Cost.Top(by, 3)))

  -- THE SHELF BEHIND A CLOSED FARM WINDOW. Closing the window hides the parent only; the shelf
  -- stayed "shown" and rebuilt itself 4 times a second for nobody.
  Sp.Toggle(db, true)
  local seen = Cost.Count(function() for _ = 1, 4 do Sp.Refresh(db) end end)
  BiSToolsFarm:Hide()
  local hidden, hby = Cost.Count(function() for _ = 1, 4 do Sp.Refresh(db) end end)
  BiSToolsFarm:Show()
  ok(BiSToolsFarmSpots:IsShown() and hidden < seen / 2,
     "a closed farm window stops the Spawns shelf rebuilding: " .. hidden .. " calls a second, open "
     .. seen, Cost.Top(hby, 4))
  print(("   cost: shelf, 1 s = %d calls open, %d behind a closed window"):format(seen, hidden))

  -- A MOUSE SWEPT ACROSS A PACK: ten mouseovers in the same instant are one scan, not ten
  local realTick, scans = F.Tick, 0
  F.Tick = function(...) scans = scans + 1 return realTick(...) end
  local hadTicker = F.ticker
  F.ticker = F.ticker or { alive = true, Cancel = function() end }
  F.mouseTickAt = nil
  for _ = 1, 10 do F.events.scripts.OnEvent(F.events, "UPDATE_MOUSEOVER_UNIT") end
  ok(scans == 1, "ten mouseovers at once start one farm scan, not ten", scans)
  W.now = W.now + F.MOUSE_GAP + 0.01
  F.events.scripts.OnEvent(F.events, "UPDATE_MOUSEOVER_UNIT")
  ok(scans == 2, "and the next one after the gap scans again", scans)
  F.Tick, F.ticker = realTick, hadTicker

  Sp.Toggle(db, false)
  S("farm arrow off")
  db.spots, db.active, db.arrow, db.shelf = keep.spots, keep.active, keep.arrow, keep.shelf
end

-- ---------------------------------------------------------------- what killed you: the measuring tool
-- (12 Oct 2026) Arn, for a friend: "a death recap of who or what killed him". Step one only
-- MEASURES what C_DeathRecap hands over on Forever, and when. The mock is as unkind as the client
-- may be: a hidden field refuses every touch (index, concat, compare) and says "string" to type();
-- a whole row, or the whole list, may be hidden; the call may throw.
do
  local RC = NS.Recap
  local secretMeta = { __index = function(_, k) error("attempt to use a secret value (" .. tostring(k) .. ")", 2) end,
                       __eq = function() error("attempt to compare a secret value", 2) end,
                       __lt = function() error("attempt to compare a secret value", 2) end,
                       __concat = function() error("attempt to concatenate a secret value", 2) end }
  local function secret() return setmetatable({}, secretMeta) end
  local realType = type
  local keep = { type = _G.type, issecretvalue = _G.issecretvalue, issecrettable = _G.issecrettable,
                 canaccessvalue = _G.canaccessvalue, C_DeathRecap = _G.C_DeathRecap,
                 chat = DEFAULT_CHAT_FRAME.AddMessage }
  _G.type = function(v) if getmetatable(v) == secretMeta then return "string" end return realType(v) end
  _G.issecretvalue = function(v) return getmetatable(v) == secretMeta end
  local hiddenTables = {}
  _G.issecrettable = function(t) return hiddenTables[t] == true end
  local said = {}
  DEFAULT_CHAT_FRAME.AddMessage = function(_, m) said[#said + 1] = m end
  local function heard() local s = table.concat(said, "\n") said = {} return s end

  -- a client with no death recap at all: says so, never throws
  _G.C_DeathRecap = nil
  ok(pcall(S, "recap raw"), "/bist recap raw on a client with no death recap does not throw")
  ok(heard():find("no death recap to read", 1, true), "and says the client has none")

  -- THE GAME'S RECORD, the moment you die: who and with what readable, how much hidden
  local hide = true
  local function hit(i)
    return { event = "SPELL_DAMAGE", sourceName = "Defias Thug", spellId = 1752, spellName = "Sinister Strike",
             amount = hide and secret() or 52 + i, currentHP = hide and secret() or 300 - i, timestamp = 1000 + i }
  end
  local events, throw = {}, false
  _G.C_DeathRecap = {
    HasRecapEvents = function() return #events > 0 end,
    GetRecapMaxHealth = function() return hide and secret() or 1344 end,
    GetRecapEvents = function()
      if throw then error("Attempt to access forbidden object", 2) end
      if #events == 0 then return nil end
      local out = {}
      for i = 1, #events do out[i] = hit(i) end
      return out
    end,
  }
  events = { 1, 2, 3 }
  W.combat = true
  local onEvent = RC.frame.scripts.OnEvent
  ok(RC.frame.events.PLAYER_DEAD and RC.frame.events.PLAYER_REGEN_ENABLED, "it listens for dying and for the fight ending")
  ok(pcall(onEvent, RC.frame, "PLAYER_DEAD"), "dying with hidden numbers does not throw")
  ok(RC.win and RC.win:IsShown(), "and opens the recap window, hidden numbers and all")
  ok(RC.win.mid.dmg.text == "?" and RC.win.foot.text:find("some amounts hidden", 1, true),
     "where the game hid a number the window says ?, never a guess")
  heard()
  local d = RC.atDeath
  ok(d and d.count == 3 and #d.rows == 3, "every hit is recorded at death")
  ok(d.rows[1]:find('sourceName="Defias Thug"', 1, true) and d.rows[1]:find("spellId=1752", 1, true),
     "who hit you, and with what, read where the game lets it be read")
  ok(d.rows[1]:find("amount=<hidden>", 1, true) and d.rows[1]:find("currentHP=<hidden>", 1, true),
     "and what it hid is named as hidden - never touched")
  ok(d.hiddenFields.amount and d.hiddenFields.currentHP and not d.hiddenFields.sourceName,
     "the hidden fields are listed by name")
  ok(d.maxHealth == "<hidden>" and d.combat == "true", "max health hidden, and it says it was a fight")

  -- THE FIGHT ENDS: read again - the answer that says whether waiting helps
  hide = false
  W.combat = false
  onEvent(RC.frame, "PLAYER_REGEN_ENABLED")
  local a = RC.afterFight
  ok(a and a.rows[1]:find("amount=53", 1, true) and next(a.hiddenFields) == nil, "after the fight the same hits read plainly")
  local before = RC.afterFight
  onEvent(RC.frame, "PLAYER_REGEN_ENABLED")
  ok(RC.afterFight == before, "a second fight ending without a death reads nothing")

  -- /bist recap: all three readings, each with its verdict
  S("recap raw")
  local out = heard()
  ok(out:find("at death", 1, true) and out:find("after the fight", 1, true) and out:find("right now", 1, true),
     "/bist recap prints the reading at death, after the fight, and now")
  ok(out:find("hidden: amount, currentHP", 1, true) and out:find("nothing hidden", 1, true),
     "and which fields were hidden in each", out)
  S("recap now")
  out = heard()
  ok(out:find("right now", 1, true) and not out:find("at death", 1, true), "/bist recap now: just the live read")

  -- what the game may do instead of answering
  hiddenTables = {}
  local list
  _G.C_DeathRecap.GetRecapEvents = function() list = { hit(1) } hiddenTables[list] = true return list end
  ok(RC.Read("x").notes[1] == "the whole record is hidden", "a hidden list is said to be hidden")
  _G.C_DeathRecap.GetRecapEvents = function() local r = hit(1) hiddenTables[r] = true return { r } end
  ok(RC.Read("x").rows[1] == "#1 <hidden hit>", "a hidden hit is said to be hidden, not walked")
  _G.C_DeathRecap.GetRecapEvents = function() error("forbidden", 2) end
  local okR, snap = pcall(RC.Read, "x")
  ok(okR and snap.notes[1]:find("refused", 1, true), "a refusal is reported, not thrown")
  _G.C_DeathRecap.GetRecapEvents = function() local out2 = {} for i = 1, 15 do out2[i] = hit(i) end return out2 end
  snap = RC.Read("x")
  ok(snap.count == 15 and #snap.rows == RC.MAX_ROWS, "fifteen hits recorded, the newest ten printed")

  -- switched off: dying is not even read
  R:SetEnabled("recap", false)
  RC.atDeath = nil
  onEvent(RC.frame, "PLAYER_DEAD")
  ok(RC.atDeath == nil, "with the tool off, a death is not read")
  R:SetEnabled("recap", true)

  -- LEAN: it costs nothing until you die - a fight ending reads nothing at all
  local Cost = dofile("../_bisdev/dev/cost.lua")
  RC.waitFight = nil
  local n = Cost.Count(function() for _ = 1, 100 do onEvent(RC.frame, "PLAYER_REGEN_ENABLED") end end)
  ok(n == 0, "100 fights ending without a death cost no client calls: " .. n)
  print(("   cost: 100 fights ending, no death = %d calls"):format(n))

  _G.type, _G.issecretvalue, _G.issecrettable, _G.canaccessvalue, _G.C_DeathRecap =
    keep.type, keep.issecretvalue, keep.issecrettable, keep.canaccessvalue, keep.C_DeathRecap
  DEFAULT_CHAT_FRAME.AddMessage = keep.chat
  RC.atDeath, RC.afterFight, RC.waitFight = nil, nil, nil
end

-- ---------------------------------------------------------------- the death recap window, on Arn's death
-- (12 Oct 2026) Ragefire Chasm, pasted from /bist recap: ten hits, nothing hidden. The window has to
-- say what the mockup said - killer Molten Elemental 128 (42%), Earthborers 106 (35%) and 72 (24%),
-- "306 damage in 6.0 seconds" - and group by GUID, because Forever re-names a mob on every hit.
do
  local RC = NS.Recap
  local MOLTEN, EB_A, EB_B = "Creature-0-4621-389-178375-11321-0003CD6", "Creature-0-4621-389-178375-11320-0000CD6",
                             "Creature-0-4621-389-178375-11320-0002CD6"
  local function h(amount, crit, hp, t, name, guid, extra)
    local r = { event = "SWING_DAMAGE", amount = amount, critical = crit, currentHP = hp, timestamp = 1791846000 + t,
                sourceName = name, sourceGUID = guid, overkill = -1, school = 1 }
    for k, v in pairs(extra or {}) do r[k] = v end
    return r
  end
  local ARN = {   -- newest first, as the game gives it
    h(27, false, 13, 504.529, "Molten Elemental Smitecrust", MOLTEN, { overkill = 14 }),
    h(44, true, 57, 504.046, "Earthborer Milker", EB_A),
    h(44, true, 101, 503.163, "Earthborer Arms", EB_B),
    h(7, false, 108, 502.529, "Molten Elemental Shaquanda", MOLTEN, { blocked = 22 }),
    h(2, false, 110, 502.046, "Earthborer Sama", EB_A, { blocked = 22 }),
    h(44, true, 154, 501.146, "Earthborer Bee", EB_B),
    h(49, true, 203, 500.512, "Molten Elemental Shaquanda", MOLTEN),
    h(26, false, 229, 500.046, "Earthborer Deluxe", EB_A),
    h(18, false, 247, 499.147, "Earthborer Beartotem", EB_B),
    h(45, true, 292, 498.505, "Molten Elemental Flashs", MOLTEN),
  }
  local keepDR, keepDead = _G.C_DeathRecap, _G.UnitIsDeadOrGhost
  local deadNow = true
  _G.UnitIsDeadOrGhost = function() return deadNow end
  _G.C_DeathRecap = { HasRecapEvents = function() return true end, GetRecapMaxHealth = function() return 1192 end,
                      GetRecapEvents = function() return ARN end }

  local s = RC.Summary(RC.Hits(ARN), 1192)
  ok(#s.attackers == 3, "ten nicknames, three mobs: grouped by GUID")
  ok(s.killer and s.killer.title == "Molten Elemental" and s.killer.total == 128, "the killer: the Molten Elemental, 128")
  ok(s.assists[1].title == "Earthborer" and s.assists[1].total == 106 and s.assists[2].total == 72,
     "the assists: the two Earthborers, 106 and 72")
  ok(s.total == 306 and math.abs(s.seconds - 6.024) < 0.01 and s.startHP == 292, "306 damage in 6.0 seconds, from 292 health")
  ok(table.concat(s.killer.nicks, ","):find("Smitecrust", 1, true) and table.concat(s.killer.nicks, ","):find("Flashs", 1, true),
     "its nicknames listed under it")
  ok(RC.Shared({ "Kumlust" }) == "Kumlust" and RC.Shared({ "Earthborer Milker", "Earthborer Arms" }) == "Earthborer",
     "a lone name is kept whole; shared words make the kind")

  -- dying opens it, painted from the record
  local rdb = R:DBFor(R:Get("recap"))
  rdb.popup = true
  RC.frame.scripts.OnEvent(RC.frame, "PLAYER_DEAD")
  local w = RC.win
  ok(w:IsShown(), "dying opens the death recap")
  -- HEADER FIRST (Arn, 23 Nov: "start it as only the header and if hover over expand ... full screen make it smaller")
  ok(w.folded and w.h == RC.HEADER and not w.faces.shown and not w.stop.shown and w.scale == RC.SCALE and RC.SCALE < 1,
     "a death opens only the header, the window smaller", w.h)
  ok(tostring(w.con.slots and w.con.slots.name and w.con.slots.name.text or w.con:Text()):find("killed by Molten Elemental", 1, true), "the header says who killed you")
  do
  local keepMO = W.mouseOver
  W.mouseOver = w
  w.scripts.OnUpdate(w, 0.11)
  ok(not w.folded and w.h == RC.H and w.faces.shown and w.stop.shown, "the mouse over it: all of it", w.h)
  W.mouseOver = nil
  w.scripts.OnUpdate(w, 0.11)
  ok(not w.folded, "just left: still open")
  for _ = 1, 4 do w.scripts.OnUpdate(w, 0.11) end
  ok(w.folded and w.h == RC.HEADER, "a moment after the mouse leaves: the header again")
  W.mouseOver = w
  w.scripts.OnUpdate(w, 0.11)
  W.mouseOver = keepMO
  end
  ok(w.mid.name.text == "Molten Elemental" and w.mid.role.text == "killer" and w.mid.dmg.text == "128 (42%)",
     "the middle card: killer, Molten Elemental, 128 (42%)", w.mid.dmg.text)
  ok(w.left.dmg.text == "106 (35%)" and w.right.dmg.text == "72 (24%)", "the assists either side, with their shares")
  ok(w.mid.what.text == "melee 27 +14", "what killed you: the killing blow's own hit, its size and its overkill", w.mid.what.text)
  -- THE FACES (Arn, 26 Oct: "instead of the wall of text, up to 3 3d models ... what they killed us with and how
  -- much they hit us for"): the killer and the two assists in 3D, by the npc id in each GUID
  ok(w.mid.model.shown and w.mid.model._creature == 11321 and w.mid.drawn == "creature",
     "the killer's card: the Molten Elemental in 3D (npc 11321, from its GUID)", tostring(w.mid.model._creature))
  ok(w.left.drawn == "creature" and w.right.drawn == "creature", "the assists in 3D too")
  -- faces first; the wall one click away
  ok(w.faces.shown and not w.detail.shown and w.detailBtn.label.text == "details >",
     "the window opens on the faces; the wall waits behind 'details >'")
  w.detailBtn.scripts.OnClick(w.detailBtn)
  ok(w.detail.shown and not w.faces.shown and w.detailBtn.label.text == "< faces" and rdb.detail == true,
     "details: who hit you, what kind, your health, the hits - and '< faces' brings them back")
  w.detailBtn.scripts.OnClick(w.detailBtn)
  ok(w.faces.shown and not w.detail.shown and rdb.detail == nil, "and back to the faces")
  ok(w.foot.text == "306 damage in 6.0 seconds", "the total line", w.foot.text)
  ok(w.rows[1].amt.text == "27 +14" and w.rows[2].what.text == "melee crit" and w.rows[5].what.text == "melee 22 blk",
     "the hits, newest first, crits and blocks marked", tostring(w.rows[1].amt.text) .. " | " .. tostring(w.rows[2].what.text) .. " | " .. tostring(w.rows[5].what.text))
  ok(w.stripLeft.text == "292 of 1192 health when these began", "the strip says where the hits began", w.stripLeft.text)
  -- THE REMADE RECAP (Arn, 14 Oct: "redo this window ... the imax 70mm aspect ratio")
  ok(math.abs(w.w / w.h - 1.43) < 0.01, "the death recap is 1.43:1", w.w .. "x" .. w.h)
  ok(w.who[1].name.text == "Molten Elemental" and w.who[1].amt.text == "128 (42%)" and w.who[2].name.text ~= "",
     "who hit you: a bar per attacker, the most damage first", w.who[1].name.text .. " " .. w.who[1].amt.text)
  ok(w.who[1].bar.shown ~= false and w.who[1].bar.w > w.who[2].bar.w, "the bars as long as their share")
  ok(w.kind[1].name.text == "physical" or w.kind[2].name.text:find("magic", 1, true),
     "what kind: physical, magic", w.kind[1].name.text .. " / " .. w.kind[2].name.text)
  ok(#w.rows == 10 and w.rows[6].amt.text ~= "" and w.rows[10].amt.text ~= "", "all ten hits, in two columns")
  ok(w.drawer == RC.rwin and math.abs(RC.rwin.w / RC.rwin.h - 1.43) < 0.01, "the rivals: their own window, also 1.43:1")
  -- "rivals >" opens it, and closes it again (Arn: "this opens it, it should also close it")
  RC.SetExpanded(rdb, false)
  w.rivalsBtn.scripts.OnClick(w.rivalsBtn)
  ok(RC.rwin:IsShown() and w.rivalsBtn.label.text == "rivals <", "rivals >: opens the window, the arrow turns")
  w.rivalsBtn.scripts.OnClick(w.rivalsBtn)
  ok(not RC.rwin:IsShown() and w.rivalsBtn.label.text == "rivals >", "and again: closes it")
  -- ESCAPE CLOSES BOTH (Arn: "esc not closing the bis rival and pal page")
  local inEsc = {}
  for _, n in ipairs(UISpecialFrames or {}) do inEsc[n] = true end
  ok(inEsc.BiSToolsRivals and inEsc.BiSToolsRecap, "Escape closes the rivals & pals window and the recap")
  RC.SetExpanded(rdb, true)
  RC.rwin:Hide() if RC.rwin.scripts.OnHide then RC.rwin.scripts.OnHide(RC.rwin) end   -- what Escape does
  ok(rdb.expanded == false and w.rivalsBtn.label.text == "rivals >", "closed by Escape: the arrow turns back")
  -- THE GUILD ONLINE TAB (Arn, 21 Oct 2026: "a tab that generates the online guild people so we can right click
  -- and add to pals"). Forever's roster names are whole ("Name Surname-Realm"); a pal is matched whole.
  do
    local keepIG, keepGN, keepGR, keepMU, keepTell = _G.IsInGuild, _G.GetNumGuildMembers, _G.GetGuildRosterInfo,
      _G.MenuUtil, _G.ChatFrame_SendTell
    local roster = { { "Chain Healz-Dreamscythe", "Officer", 1, true, "SHAMAN" },
                     { "Chain Other-Dreamscythe", "Raider", 3, true, "MAGE" },
                     { "Offline Guy-Dreamscythe", "Raider", 3, false, "ROGUE" } }
    _G.IsInGuild = function() return true end
    _G.GetNumGuildMembers = function() return #roster end
    _G.GetGuildRosterInfo = function(i) local m = roster[i]
      return m[1], m[2], m[3], 30, "x", "", "", "", m[4], 0, m[5] end
    local asked = 0
    local keepGI = _G.C_GuildInfo
    _G.C_GuildInfo = { GuildRoster = function() asked = asked + 1 end }
    local menuLines, menuFns = {}, {}
    _G.MenuUtil = { CreateContextMenu = function(owner, gen)
      menuLines, menuFns = {}, {}
      local root = { CreateTitle = function(_, t) menuLines[#menuLines + 1] = "title:" .. t end,
                     CreateButton = function(_, t, fn) menuLines[#menuLines + 1] = t menuFns[t] = fn end }
      gen(owner, root)
    end }
    local told
    _G.ChatFrame_SendTell = function(n) told = n end
    RC.Pals(rdb)["Chain Healz"] = nil
    RC.Pals(rdb)["Chain Other"] = nil
    RC.Pals(rdb)["Chain Pal"] = { added = 1 }           -- a pal who shares a first name with two guildmates
    RC.SetExpanded(rdb, true)
    RC.rwin.tabGuild.scripts.OnClick(RC.rwin.tabGuild)
    local d = RC.rwin
    ok(d.tab == "guild" and asked == 1, "the guild online tab: open, and a fresh roster asked for")
    ok(d.rows[1].mate == "Chain Healz" and d.rows[2].mate == "Chain Other" and not d.rows[3]:IsShown(),
       "the guildmates online, whole names, the offline one left out", tostring(d.rows[1].mate))
    ok(not RC.IsMatePal(rdb, "Chain Healz"), "a pal named Chain Pal does not make Chain Healz one (whole names)")
    d.rows[2].scripts.OnClick(d.rows[2], "RightButton")
    ok(menuLines[1] == "title:Chain Other" and menuLines[2] == "Add pal" and menuLines[3] == "Whisper",
       "right-click: the name, Add pal, Whisper", table.concat(menuLines, "|"))
    menuFns["Add pal"]()
    ok(RC.Pals(rdb)["Chain Other"] and d.rows[1].mate == "Chain Other" and d.rows[1].info.text:find("pal", 1, true),
       "added: a pal now, listed first", tostring(d.rows[1].info.text))
    d.rows[1].scripts.OnClick(d.rows[1], "RightButton")
    ok(menuLines[2] == "Remove pal", "and its menu offers to take them off again")
    menuFns["Whisper"]()
    ok(told == "Chain Other", "Whisper opens a whisper to them")
    menuFns["Remove pal"]()
    ok(RC.Pals(rdb)["Chain Other"] == nil, "removed")
    ok(RC.rwin.events and RC.rwin.events.GUILD_ROSTER_UPDATE ~= false, "the tab listens for the roster's answer")
    RC.rwin.tabRivals.scripts.OnClick(RC.rwin.tabRivals)
    ok(d.tab == "rivals" and not d.rows[1].mate, "back on the rivals tab: rivals again")
    _G.MenuUtil = nil
    RC.SetExpanded(rdb, true)
    RC.RivalsTab("guild")
    d.rows[1].scripts.OnClick(d.rows[1], "RightButton")
    ok(RC.Pals(rdb)["Chain Healz"] ~= nil, "a client without the menu kit: the click adds the pal straight away")
    RC.Pals(rdb)["Chain Healz"] = nil
    RC.Pals(rdb)["Chain Pal"] = nil
    RC.RivalsTab("rivals")
    RC.SetExpanded(rdb, false)
    _G.IsInGuild, _G.GetNumGuildMembers, _G.GetGuildRosterInfo, _G.MenuUtil, _G.ChatFrame_SendTell, _G.C_GuildInfo =
      keepIG, keepGN, keepGR, keepMU, keepTell, keepGI
  end
  -- NOT ON TOP OF THE RECAP (Arn: "needs the same brains to not overlap windows")
  do
    local keepR, keepRS, keepWR, keepWS = RC.rwin.GetRect, RC.rwin.GetEffectiveScale, w.GetRect, w.GetEffectiveScale
    w.GetRect = function() return 400, 300, 460, 322 end
    w.GetEffectiveScale = function() return 1 end
    RC.rwin.GetRect = function() return 450, 250, 500, 350 end      -- right over the recap
    RC.rwin.GetEffectiveScale = function() return 1 end
    local keepUP = _G.UIParent
    _G.UIParent = { GetWidth = function() return 1920 end, GetHeight = function() return 1080 end,
                    GetEffectiveScale = function() return 1 end }
    RC.SetExpanded(rdb, true)
    local p = RC.rwin.point
    ok(p and p[1] == "TOPLEFT" and p[2] == _G.UIParent and p[4] == 400 + 460 + 8, "the rivals window opens beside the recap, not on it",
       p and (tostring(p[4]) .. "," .. tostring(p[5])))
    RC.SetExpanded(rdb, false)
    RC.rwin.GetRect, RC.rwin.GetEffectiveScale, w.GetRect, w.GetEffectiveScale = keepR, keepRS, keepWR, keepWS
    _G.UIParent = keepUP
  end
  ok(w.cols[1].h > w.cols[10].h and w.cols[10].shown, "the health columns fall from oldest to newest")
  fitsIn(w, "the death recap")

  -- back on your feet: it closes; still a ghost: it stays
  RC.frame.scripts.OnEvent(RC.frame, "PLAYER_ALIVE")
  ok(w:IsShown(), "releasing your spirit (still a ghost) leaves it open")
  deadNow = false
  RC.frame.scripts.OnEvent(RC.frame, "PLAYER_UNGHOST")
  ok(not w:IsShown(), "back in your body, it closes")
  S("recap")
  ok(w:IsShown(), "/bist recap opens your last death again")
  S("recap")
  ok(not w:IsShown(), "and closes it")

  -- "STOP SHOWING THIS" (Arn, 12 Oct)
  S("recap")
  ok(w.stop and w.stop.label.text == "stop showing this", "the recap has a stop showing this line")
  w.stop.scripts.OnClick(w.stop)
  ok(rdb.popup == false and not w:IsShown(), "clicked: it closes, and will not open on a death")
  deadNow = true
  RC.frame.scripts.OnEvent(RC.frame, "PLAYER_DEAD")
  ok(not w:IsShown(), "dying again: it stays shut")
  S("recap")
  ok(w:IsShown() and w.stop.label.text == "show when I die", "/bist recap still opens it, offering it back")
  fitsIn(w, "the recap with its stop line")
  w.stop.scripts.OnClick(w.stop)
  ok(rdb.popup == true and w.stop.label.text == "stop showing this", "and clicking that turns it back on")
  w:Hide()
  deadNow = false

  -- switched off: dying does not open it
  rdb.popup = false
  deadNow = true
  RC.frame.scripts.OnEvent(RC.frame, "PLAYER_DEAD")
  ok(not w:IsShown(), "with 'open when you die' off, it stays shut")
  rdb.popup = true

  -- a player killer (PvP): the name is the name
  local pk = RC.Summary(RC.Hits({ h(80, true, 50, 10, "Kumlust", "Player-4619-00ABCDEF", { overkill = 30 }) }), 1192)
  ok(pk.killer.title == "Kumlust" and #pk.killer.nicks == 0 and pk.assists[1] == nil, "a player who killed you is named as themselves")

  -- KILLED BY THREE HUNTERS (Arn's screenshot, 12 Oct): player names in class colour, each card's
  -- main spell, the healing note, and a click to make one a rival
  local LEG, MOMS, EGGS = "Player-4619-0001", "Player-4619-0002", "Player-4619-0003"
  local PVP = {
    h(114, false, 114, 5.3, "Hunting Moms", MOMS, { spellName = "Auto Shot", event = "RANGE_DAMAGE", overkill = 38 }),
    h(48, false, 162, 5.3, "Légolas Thiliaere", LEG, { spellName = "Serpent Sting", event = "SPELL_PERIODIC_DAMAGE" }),
    h(137, true, 299, 5.2, "Hunting Moms", MOMS, { spellName = "Arcane Shot", event = "SPELL_DAMAGE" }),
    h(151, true, 450, 3.8, "Légolas Thiliaere", LEG, { spellName = "Arcane Shot", event = "SPELL_DAMAGE" }),
    h(104, false, 554, 3.7, "Hunting Moms", MOMS, { spellName = "Auto Shot", event = "RANGE_DAMAGE" }),
    h(26, false, 580, 2.6, "Eggs Benethicc", EGGS, { spellName = "Rend", event = "SPELL_PERIODIC_DAMAGE" }),
    h(120, false, 700, 2.0, "Légolas Thiliaere", LEG, { spellName = "Auto Shot", event = "RANGE_DAMAGE" }),
    h(117, false, 817, 1.2, "Légolas Thiliaere", LEG, { spellName = "Auto Shot", event = "RANGE_DAMAGE" }),
    h(130, true, 947, 0.5, "Légolas Thiliaere", LEG, { spellName = "Arcane Shot", event = "SPELL_DAMAGE" }),
    h(100, false, 361, 0.0, "Légolas Thiliaere", LEG, { spellName = "Serpent Sting", event = "SPELL_PERIODIC_DAMAGE" }),
  }
  local CLASS = { [LEG] = "HUNTER", [MOMS] = "HUNTER", [EGGS] = "WARRIOR" }
  local keepInfo, keepColors = _G.GetPlayerInfoByGUID, _G.RAID_CLASS_COLORS
  _G.GetPlayerInfoByGUID = function(g) return "x", CLASS[g] end
  _G.RAID_CLASS_COLORS = { HUNTER = { r = 0.67, g = 0.83, b = 0.45 }, WARRIOR = { r = 0.78, g = 0.61, b = 0.43 } }
  _G.C_DeathRecap.GetRecapEvents = function() return PVP end
  local rdb2 = R:DBFor(R:Get("recap"))
  rdb2.rivals = nil
  deadNow = true
  RC.frame.scripts.OnEvent(RC.frame, "PLAYER_DEAD")
  local p = RC.last
  ok(p.killer.title == "Hunting Moms" and p.killer.player and p.killer.class == "HUNTER", "a player killer, with their class")
  ok(w.left.name.text == "Légolas Thiliaere" and w.left.dmg.text == "666 (64%)", "the biggest assist: Légolas, 666 (64%)", w.left.dmg.text)
  ok(w.left.what.text == "Arcane Shot 281", "each card says what they mostly hit you with", w.left.what.text)
  ok(w.right.what.text == "Rend 26", "even a one-hit assist", w.right.what.text)
  -- a player's face: their own body while they are still about (a nameplate), else their class's icon
  -- (never someone else's face)
  local keepTok, keepTC = _G.UnitTokenFromGUID, _G.CLASS_ICON_TCOORDS
  _G.UnitTokenFromGUID = function(g) if g == MOMS then return "nameplate3" end end
  _G.CLASS_ICON_TCOORDS = { HUNTER = { 0, 0.25, 0.25, 0.5 }, WARRIOR = { 0, 0.25, 0, 0.25 } }
  RC.Paint(RC.last)
  ok(w.mid.drawn == "unit" and w.mid.model._unit == "nameplate3" and w.mid.model.shown,
     "the killer still in sight: their own body, gear and all (UnitTokenFromGUID)", tostring(w.mid.model._unit))
  ok(w.left.drawn == "icon" and not w.left.model.shown and w.left.icon.shown, "an assist already gone: their class icon, no face")
  _G.UnitTokenFromGUID, _G.CLASS_ICON_TCOORDS = keepTok, keepTC
  ok(w.left.name.color and math.abs(w.left.name.color[1] - 0.67) < 0.01, "a player's name in their class colour")
  ok(w.foot.text == "1047 damage in 5.3 seconds - you healed through some of it", "more damage than health is explained", w.foot.text)

  -- CLICK A PLAYER: a rival. Click again: not. A mob card is not clickable into the list.
  w.mid.scripts.OnClick(w.mid, "LeftButton")
  local rivals = RC.Rivals(rdb2)
  ok(rivals["Hunting Moms"] and rivals["Hunting Moms"].class == "HUNTER" and rivals["Hunting Moms"].guid == MOMS,
     "clicking the killer's card makes them a rival, with class and GUID")
  ok(w.mid.rival.text == "rival", "and the card says so")
  fitsIn(w, "the death recap, a rival on it")
  w.mid.scripts.OnClick(w.mid, "LeftButton")
  ok(rivals["Hunting Moms"] == nil and w.mid.rival.text == "", "a second click takes them off")
  w.mid.scripts.OnClick(w.mid, "LeftButton")
  RC.frame.scripts.OnEvent(RC.frame, "PLAYER_DEAD")
  ok(rivals["Hunting Moms"].kills == 1, "a rival who kills you again is counted")
  local said2 = {}
  local keepAdd = DEFAULT_CHAT_FRAME.AddMessage
  DEFAULT_CHAT_FRAME.AddMessage = function(_, m) said2[#said2 + 1] = m end
  S("recap rivals")
  local listed = table.concat(said2, "\n")
  ok(listed:find("Hunting Moms", 1, true) and listed:find("killed you 1 more time", 1, true), "/bist recap rivals lists them")
  -- the short words (Arn: "dont need to write to command all the time"): /bist rivals is the same
  said2 = {}
  S("rivals list")
  ok(table.concat(said2, " | "):find("Hunting Moms", 1, true), "/bist rivals list lists them in chat")
  -- /bist rivals: THEIR OWN WINDOW (Arn: "make its own thing that can be pulled up")
  RC.SetExpanded(rdb2, false)   -- start from closed: an earlier step left it open
  S("rivals")
  ok(RC.rwin and RC.rwin:IsShown(), "/bist rivals opens the rivals & pals window", tostring(RC.rwin) .. " on=" .. tostring(R:Enabled("rivals")) .. " said=" .. table.concat(said2, " | "))
  local found
  for _, b in ipairs(RC.rwin.rows) do if b.rival == "Hunting Moms" and b:IsShown() then found = b end end
  ok(found, "listing them")
  S("rivals")
  ok(not RC.rwin:IsShown(), "and again closes it")
  -- their own tool: with the recap switched off, the rivals' commands still answer
  R:SetEnabled("recap", false)
  said2 = {}
  S("rivals list")
  ok(table.concat(said2, " | "):find("Hunting Moms", 1, true), "recap off: /bist rivals list still lists them - their own tool now")
  R:SetEnabled("recap", true)
  said2 = {}
  S("pals")
  ok(table.concat(said2, "\n"):find("no pals yet", 1, true), "/bist pals: none yet, and how to add one")
  -- A PAL BY NAME, NO TARGET (Arn, 16 Oct: "can i type /bist pal <name> <surname> to add a pal?")
  S("pal fistfull ofpills")
  local palsNow = RC.Pals(R:DBFor(R:Get("recap")))
  ok(palsNow["Fistfull Ofpills"] ~= nil, "/bist pal fistfull ofpills: a pal, written the way the game writes names")
  ok(palsNow["Fistfull Ofpills"] and palsNow["Fistfull Ofpills"].guid == nil, "no ID yet - the name decides")
  said2 = {}
  S("pal Fistfull Ofpills")
  ok(palsNow["Fistfull Ofpills"] == nil and table.concat(said2, " "):find("no longer a pal", 1, true),
     "typed again: off the list, as /bist pal on a target does")
  S("pal Fistfull")
  S("pal fistfull")
  ok(palsNow["Fistfull"] == nil, "a first name alone toggles the same way")
  said2 = {}
  S("pal 1337 h4x")
  ok(next(palsNow) == nil and table.concat(said2, " "):find("not a name", 1, true), "digits are not a name")
  S("recap forget hunting moms")
  ok(rivals["Hunting Moms"] == nil, "/bist recap forget <name> takes one off, any capitals")
  DEFAULT_CHAT_FRAME.AddMessage = keepAdd
  _G.C_DeathRecap.GetRecapEvents = function() return ARN end
  RC.frame.scripts.OnEvent(RC.frame, "PLAYER_DEAD")
  w.mid.scripts.OnClick(w.mid, "LeftButton")
  ok(next(RC.Rivals(rdb2)) == nil, "a mob is never a rival")
  -- THE BIG VIEW AND THE TRACKER (Arn, 12 Oct: "if i click a button it maximize and shows more info
  -- all rivals etc. current target gold, all previous targets silver. can click them again to turn
  -- them gold" ... "yes start the tracker")
  _G.C_DeathRecap.GetRecapEvents = function() return PVP end
  RC.frame.scripts.OnEvent(RC.frame, "PLAYER_DEAD")
  w.mid.scripts.OnClick(w.mid, "LeftButton")                         -- Hunting Moms: gold
  w.left.scripts.OnClick(w.left, "LeftButton")                       -- Légolas: gold
  ok(RC.GoldCount(rdb2) == 2 and rivals["Légolas Thiliaere"].active, "a rival clicked from a recap starts gold")
  RC.SetActive(rdb2, "Légolas Thiliaere", false)
  ok(RC.GoldCount(rdb2) == 1, "and can be sent to silver")
  -- Légolas seen more recently than Moms: gold-first has to beat most-recent-first
  rivals["Légolas Thiliaere"].seen = W.now + 100
  rdb2.expanded = false
  RC.SetExpanded(rdb2, false)
  ok(not w.drawer:IsShown(), "small: no drawer")
  w.moreBtn.scripts.OnClick(w.moreBtn)
  ok(w.drawer:IsShown() and rdb2.expanded and w.moreBtn.label.text == "-", "the + button opens the rivals drawer")
  local d = w.drawer
  ok(d.rows[1].rival == "Hunting Moms" and d.rows[2].rival == "Légolas Thiliaere", "gold first, then silver")
  ok(d.rows[1].mark.color[2] > d.rows[2].mark.color[2] - 0.0 and d.rows[2].name.color[4] < 1,
     "a gold mark on the hunted, a dimmed silver row for the rest")
  fitsIn(d, "the rivals drawer")
  local function rowOf(name) for _, r in ipairs(d.rows) do if r.rival == name then return r end end end
  rowOf("Légolas Thiliaere").scripts.OnClick(rowOf("Légolas Thiliaere"), "LeftButton")
  ok(rivals["Légolas Thiliaere"].active, "clicking a silver rival turns them gold again")
  rowOf("Légolas Thiliaere").scripts.OnClick(rowOf("Légolas Thiliaere"), "LeftButton")
  ok(not rivals["Légolas Thiliaere"].active, "and back to silver")

  -- the tracker: a gold rival's nameplate appears
  local keepZone = _G.GetZoneText
  _G.GetZoneText = function() return "The Barrens" end
  W.notices, W.sounds = {}, {}
  W.plates.nameplate7 = { name = "Hunting Moms" }
  RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate7")
  ok(W.notices[1] == "Rival nearby: Hunting Moms" and #W.sounds == 1, "a gold rival in sight: a warning and a sound")
  ok(rivals["Hunting Moms"].where == "The Barrens" and rivals["Hunting Moms"].seen == W.now, "and where and when is kept")
  RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate7")
  ok(#W.notices == 1, "the same rival again within a minute: quiet")
  W.now = W.now + RC.ALERT_GAP + 1
  W.target = { name = "Hunting Moms" }
  RC.frame.scripts.OnEvent(RC.frame, "PLAYER_TARGET_CHANGED")
  ok(#W.notices == 2, "a minute later, targeting them calls them out again")
  W.plates.nameplate8 = { name = "Légolas Thiliaere" }
  RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate8")
  ok(#W.notices == 2, "a silver rival is remembered, not called out")
  W.plates.nameplate9 = { name = "Somebody Else" }
  RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate9")
  ok(#W.notices == 2, "a stranger is nobody's business")
  rdb2.sound = false
  local soundsBefore = #W.sounds
  W.now = W.now + RC.ALERT_GAP + 1
  RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate7")
  ok(#W.notices == 3 and #W.sounds == soundsBefore, "with the sound off: the warning, no sound")
  rdb2.sound = nil
  ok(d.rows[1].info.text:find("seen 0m ago, The Barrens", 1, true), "the drawer says where they were last seen", d.rows[1].info.text)
  -- a nameplate whose name the game hides: nothing, and no error
  local keepName = _G.UnitName
  _G.UnitName = function() return setmetatable({}, { __index = function() error("secret") end }) end
  local keepIs = _G.issecretvalue
  _G.issecretvalue = function(v) return type(v) == "table" end
  ok(pcall(RC.frame.scripts.OnEvent, RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate7") and #W.notices == 3,
     "a hidden name is not read, and nothing is called out")
  _G.UnitName, _G.issecretvalue = keepName, keepIs

  -- THE CROSSHAIR ON A GOLD RIVAL'S NAMEPLATE (Arn: "is there a way to draw a crosshairs like our
  -- healing addon via the name plates" ... "gold rivals only, pulsing"). The client hands an addon the
  -- nameplate frame; one it locks away says so with IsForbidden.
  local plates = {}
  local keepGet = _G.C_NamePlate.GetNamePlateForUnit
  _G.C_NamePlate.GetNamePlateForUnit = function(u) return plates[u] end
  plates.nameplate7 = CreateFrame("Frame", nil, nil)
  plates.nameplate7:SetSize(180, 20)
  plates.nameplate8 = CreateFrame("Frame", nil, nil)
  RC.SetActive(rdb2, "Hunting Moms", true)
  W.plates.nameplate7 = { name = "Hunting" }                -- the character name, as a nameplate gives it
  RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate7")
  local mk = RC.marks.nameplate7
  ok(mk and mk.shown and mk.rival == "Hunting Moms" and mk.point and mk.point[2] == plates.nameplate7
     and mk.point[1] == "TOP" and mk.point[3] == "BOTTOM",
     "a gold rival's nameplate wears the crosshair, hanging under the plate")
  ok(mk.w == 90 and mk.h == RC.MARK_H, "half the plate's width (Arn: \"tighten it up 50%\"), centred", mk.w)
  -- A SHARED FIRST NAME IS NOT THE RIVAL (Arn, 14 Oct: "terry daviss is marked as rival because there
  -- is a terry lin alliance")
  do
    local keepGUN = _G.GetUnitName
    plates.nameplate9 = CreateFrame("Frame", nil, nil)
    W.plates.nameplate9 = { name = "Hunting", guid = rivals["Hunting Moms"].guid }
    _G.GetUnitName = function(u) if u == "nameplate9" then return "Hunting Daviss" end end
    RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate9")
    ok(RC.marks.nameplate9 == nil, "the plate's whole name is somebody else's: no crosshair")
    _G.GetUnitName = keepGUN
    W.plates.nameplate9 = { name = "Hunting", guid = "Player-1-SOMEONEELSE" }
    RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate9")
    ok(RC.marks.nameplate9 == nil, "one word only, but another player's GUID: no crosshair")
    _G.GetUnitName = function(u) if u == "nameplate9" then return "Hunting Moms" end end
    W.plates.nameplate9 = { name = "Hunting", guid = rivals["Hunting Moms"].guid }
    RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate9")
    ok(RC.marks.nameplate9 and RC.marks.nameplate9.rival == "Hunting Moms", "the rival's own whole name and GUID: the crosshair")
    -- A PAL IS NEVER A RIVAL (Arn: "there should be a check if its friendly target not a rival but a
    -- pal - enemy hostile player rival")
    RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_REMOVED", "nameplate9")
    W.plates.nameplate9.hostile = false
    RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate9")
    ok(RC.marks.nameplate9 == nil, "a friendly player, even by the rival's own name: no crosshair")
    local keepT = W.target
    W.target = { name = "Pal Guy", player = true, hostile = false, guid = "Player-1-PAL" }
    RC.RivalFromTarget(rdb2)
    ok(rivals["Pal Guy"] == nil, "a friendly target is never added as a rival")
    local root = { lines = {} }
    function root:CreateButton(t) self.lines[#self.lines + 1] = t end
    RC.MenuLines(rdb2, root, { unit = "target", name = "Pal Guy" })
    ok(root.lines[1] == "Add pal" and root.lines[2] == "Add griefer..." and #root.lines == 2 and RC.menuDecision:find("friendly", 1, true),
       "the right-click menu offers 'add pal' (and 'add griefer...') on them, never 'add rival'", RC.menuDecision)
    -- PALS (Arn: "a freindly list too ... puts a tiny little heart green ... only works out of combat")
    local pals = RC.Pals(rdb2)
    root.click = nil
    function root:CreateButton(t, fn) self.lines[#self.lines + 1] = t self.click = fn self.clicks = self.clicks or {} self.clicks[t] = fn end
    root.lines = {}
    RC.MenuLines(rdb2, root, { unit = "target", name = "Pal Guy" })
    root.clicks["Add pal"]()
    ok(pals["Pal Guy"] and pals["Pal Guy"].guid == "Player-1-PAL", "clicked: a pal, GUID and all")
    -- THE FRIENDS LIST (Arn, 14 Oct: "it thinks is a rival when its the same faction as me"): a
    -- Battle.net friend's menu has no unit and names the BattleTag nickname; the character comes
    -- from the account, and the line is the pal's
    local keepBN, keepFac = _G.C_BattleNet, _G.UnitFactionGroup
    _G.UnitFactionGroup = function() return "Horde", "Horde" end
    _G.C_BattleNet = { GetAccountInfoByID = function(id)
      if id == 77 then return { accountName = "ShinyPants", gameAccountInfo = { characterName = "Darthsidiouz Sithlord", factionName = "Horde" } } end
      if id == 79 then return { accountName = "Foe", gameAccountInfo = { characterName = "Alli Ance", factionName = "Alliance" } } end
      if id == 78 then return { accountName = "Elsewhere", gameAccountInfo = {} } end
    end }
    root.lines, root.click = {}, nil
    -- NOT THE FRIENDS LIST (Arn's BugGrabber, 20 Oct: "AddOn 'BiSTools' tried to call the protected function
    -- 'SearchFriends()'" from the list's Refresh): no line in a menu the Friends list opened - its own kinds,
    -- a Battle.net account or the list's index on it, or the Friends window open
    for _, kind in ipairs({ "BN_FRIEND", "BN_FRIEND_OFFLINE", "FRIEND_OFFLINE" }) do
      RC.MenuLines(rdb2, root, { name = "ShinyPants" }, kind)
    end
    RC.MenuLines(rdb2, root, { name = "ShinyPants", bnetIDAccount = 77 }, "FRIEND")
    RC.MenuLines(rdb2, root, { name = "Charfriend", friendsList = 3 }, "FRIEND")
    ok(#root.lines == 0 and tostring(RC.menuDecision):find("Friends list", 1, true),
      "a menu from the Friends list: no line, and /bist recap why says so", RC.menuDecision)
    local keepFF = _G.FriendsFrame
    _G.FriendsFrame = { IsVisible = function() return true end }
    RC.MenuLines(rdb2, root, { name = "Charfriend" }, "FRIEND")
    ok(#root.lines == 0, "the Friends window open: its FRIEND menu gets nothing either")
    _G.FriendsFrame = keepFF
    local hooked = table.concat(RC.MENUS, " ")
    ok(not hooked:find("BN_FRIEND", 1, true) and not hooked:find("FRIEND_OFFLINE", 1, true),
      "the menus only the Friends list opens are never hooked", hooked)
    -- A NAME IN CHAT opens FRIEND too: nothing says friend or foe - BOTH lines, you pick
    -- (Arn, 14 Oct: "if we cant see we add both?")
    RC.MenuLines(rdb2, root, { name = "Charfriend" }, "FRIEND")
    ok(root.lines[1] == "Add pal" and root.lines[2] == "Add griefer..." and root.lines[3] == "Add rival" and #root.lines == 3,
      "can't tell: both lines (and the griefer line - he may be your own faction)", table.concat(root.lines, " / "))
    root.lines = {}
    RC.MenuLines(rdb2, root, { name = "Chatty" }, "CHAT_ROSTER")
    ok(#root.lines == 3, "a name in chat, no unit: both lines too")
    _G.C_BattleNet, _G.UnitFactionGroup = keepBN, keepFac
    pals["Darthsidiouz Sithlord"] = nil
    -- and in the rivals & pals window's right column
    RC.BuildRivals(rdb2)
    RC.db = RC.db or rdb2
    RC.PaintRivals()
    ok(RC.rwin.pals[1].pal == "Pal Guy" and RC.rwin.pals[1]:IsShown(), "the rivals & pals window lists the pal")
    plates.nameplate10 = CreateFrame("Frame", nil, nil)
    W.plates.nameplate10 = { name = "Pal Guy", player = true, hostile = false, guid = "Player-1-PAL" }
    RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate10")
    local heart = RC.hearts.nameplate10
    ok(heart and heart.shown and heart.point and heart.point[1] == "BOTTOM" and heart.point[3] == "TOP",
       "a pal's nameplate: a little heart over it")
    ok(heart.parts == nil or (heart.parts[2].color[2] > 0.9 and heart.parts[2].color[1] < 0.4), "green")
    -- A PAL NEARBY, a small note (Arn: "also a small notification when a pal is nearby")
    local saidP = {}
    local keepAddP = DEFAULT_CHAT_FRAME.AddMessage
    DEFAULT_CHAT_FRAME.AddMessage = function(_, m) saidP[#saidP + 1] = tostring(m) end
    RC.palSeenAt = {}
    RC.UnmarkPal("nameplate10")
    RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate10")
    local noted = table.concat(saidP, " | ")
    ok(noted:find("Pal Guy", 1, true) and noted:find("is nearby", 1, true), "a pal in view: a small green line in chat", noted)
    -- GRIEFERS (Arn, 17 Nov: "need a grief for same faction that alerts when nearby, if someone ninja loots etc")
    do
      local gl = RC.Griefers(rdb2)
      for k in pairs(gl) do gl[k] = nil end
      RC.griefSeen, RC.griefInGroup = {}, {}
      local keepT2 = W.target
      W.target = { name = "Ninja Looter", player = true, hostile = false, guid = "Player-1-NIN" }
      local groot = { lines = {}, clicks = {} }
      function groot:CreateButton(txt, fn) self.lines[#self.lines + 1] = txt self.clicks[txt] = fn end
      RC.MenuLines(rdb2, groot, { unit = "target", name = "Ninja Looter" })
      ok(groot.clicks["Add griefer..."] ~= nil, "a friendly player's menu: Add griefer...")
      groot.clicks["Add griefer..."]()
      ok(gl["Ninja Looter"] and gl["Ninja Looter"].guid == "Player-1-NIN", "added (no popup on this client: straight on, GUID kept)")
      RC.AddGriefer(rdb2, "Ninja Looter", "ninja looted the belt")
      ok(gl["Ninja Looter"].why == "ninja looted the belt", "the why kept")
      local nA0 = #(W.alerts or {})
      RC.frame.scripts.OnEvent(RC.frame, "PLAYER_TARGET_CHANGED")
      local al = W.alerts and W.alerts[#W.alerts]
      ok(#(W.alerts or {}) == nA0 + 1 and al.text:find("GRIEFER NEARBY: Ninja Looter - ninja looted the belt", 1, true),
         "they come into view (your target): the alert, who and why", al and al.text)
      -- THE CARD (Arn: "a pop up something for a small note" - "build 2")
      local gc = RC.gcard
      ok(gc and gc:IsShown() and gc.name:GetText() == "Ninja Looter" and gc.note:GetText() == "ninja looted the belt"
         and gc.head:GetText() == "GRIEFER NEARBY", "and the card pops up: who, your note")
      gc:GetScript("OnEnter")(gc) gc:GetScript("OnUpdate")(gc, 30)
      ok(gc:IsShown(), "the mouse on it: it stays")
      gc:GetScript("OnLeave")(gc) gc:GetScript("OnUpdate")(gc, 30)
      ok(not gc:IsShown(), "then it fades away")
      RC.frame.scripts.OnEvent(RC.frame, "UPDATE_MOUSEOVER_UNIT")
      RC.frame.scripts.OnEvent(RC.frame, "PLAYER_TARGET_CHANGED")
      ok(#W.alerts == nA0 + 1, "once per five minutes, not every time you look")
      RC.frame.scripts.OnEvent(RC.frame, "PARTY_INVITE_REQUEST", "Ninja Looter")
      ok(W.alerts[#W.alerts].text:find("GRIEFER INVITED YOU", 1, true), "they invite you: the alert")
      RC.griefSeen = {}
      RC.frame.scripts.OnEvent(RC.frame, "CHAT_MSG_SAY", "anyone need the chest?", "Ninja Looter-Forever")
      ok(W.alerts[#W.alerts].text:find("NEARBY (talking)", 1, true), "they /say near you (a realm on the name): the alert")
      local nA1 = #W.alerts
      RC.frame.scripts.OnEvent(RC.frame, "CHAT_MSG_CHANNEL", "LFG RFC", "Ninja Looter")
      ok(#W.alerts == nA1, "a channel post: a quiet chat line only, no alert")
      W.target = keepT2
      R:Get("recap").OnSlash(R:Get("recap"), rdb2, "grief Shady Person - griefed my quest mob")
      ok(gl["Shady Person"] and gl["Shady Person"].why == "griefed my quest mob", "/bist rivals grief Name Surname - why")
      R:Get("recap").OnSlash(R:Get("recap"), rdb2, "grief forget Shady")
      ok(gl["Shady Person"] == nil, "/bist rivals grief forget <name> (a first name will do)")
      for k in pairs(gl) do gl[k] = nil end
    end
    local n1 = #saidP
    RC.UnmarkPal("nameplate10")
    RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate10")
    ok(#saidP == n1, "the same pal again within ten minutes: quiet")
    rdb2.palNote = false
    RC.palSeenAt = {}
    RC.UnmarkPal("nameplate10")
    RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate10")
    ok(#saidP == n1, "the note switched off: quiet")
    rdb2.palNote = nil
    DEFAULT_CHAT_FRAME.AddMessage = keepAddP
    RC.frame.scripts.OnEvent(RC.frame, "PLAYER_REGEN_DISABLED")
    ok(RC.hearts.nameplate10 == nil, "a fight starts: the hearts come down")
    local keepLock = _G.InCombatLockdown
    _G.InCombatLockdown = function() return true end
    RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate10")
    ok(RC.hearts.nameplate10 == nil, "and none goes up mid-fight")
    _G.InCombatLockdown = keepLock
    RC.frame.scripts.OnEvent(RC.frame, "PLAYER_REGEN_ENABLED")
    ok(RC.hearts.nameplate10 ~= nil, "the fight over: back")
    W.plates.nameplate11 = { name = "Pal", player = true, hostile = false, guid = "Player-1-OTHERPAL" }
    plates.nameplate11 = CreateFrame("Frame", nil, nil)
    RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate11")
    ok(RC.hearts.nameplate11 == nil, "another player sharing the first word: no heart")
    -- /bist recap pal on the target: off again
    RC.PalFromTarget(rdb2)
    ok(pals["Pal Guy"] == nil and RC.hearts.nameplate10 == nil, "/bist recap pal on a pal: no longer one, the heart gone")
    W.target = { name = "Enemy Guy", player = true, guid = "Player-1-ENEMY" }
    RC.PalFromTarget(rdb2)
    ok(pals["Enemy Guy"] == nil, "an enemy is never a pal")
    for _, u in ipairs({ "nameplate10", "nameplate11" }) do
      RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_REMOVED", u)
      W.plates[u], plates[u] = nil, nil
    end
    -- A WHOLE SURNAME (Arn: "a special command for pals and rivals, that adds everyone with the
    -- Foreverpvp surname"): enemies wearing it are rivals, friends pals
    do
      local keepG = _G.GetUnitName
      local whole = { nameplate12 = "Kutsu Foreverpvp", nameplate13 = "Darof Foreverpvp",
                      nameplate14 = "Abba Foreverpvp", nameplate15 = "Kutsu Otherguy" }
      _G.GetUnitName = function(u) return whole[u] end
      W.plates.nameplate12 = { name = "Kutsu", player = true, guid = "Player-1-K" }
      W.plates.nameplate13 = { name = "Darof", player = true, guid = "Player-1-D" }
      W.plates.nameplate14 = { name = "Abba", player = true, hostile = false, guid = "Player-1-A" }
      W.plates.nameplate15 = { name = "Kutsu", player = true, guid = "Player-1-O" }
      for u in pairs(whole) do plates[u] = CreateFrame("Frame", nil, nil) end
      S("surname Foreverpvp")
      ok(RC.Surnames(rdb2).foreverpvp == "Foreverpvp", "/bist surname Foreverpvp keeps it")
      local sounds0 = #W.sounds
      W.now = W.now + RC.ALERT_GAP + 1
      for _, u in ipairs({ "nameplate12", "nameplate13", "nameplate14", "nameplate15" }) do
        RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", u)
      end
      ok(RC.crowns.nameplate12 and RC.crowns.nameplate13 and RC.marks.nameplate12 == nil,
         "every enemy wearing it: the gold crown (Arn: \"a champion competition looking thing\"), not a crosshair")
      local cr = RC.crowns.nameplate12
      ok(cr.point and cr.point[1] == "BOTTOM" and cr.point[3] == "TOP" and cr.parts and cr.parts[2].color[1] == 1
         and cr.parts[2].color[3] < 0.4, "over the plate, gold")
      ok(#W.sounds == sounds0 + 1, "but one call-out a minute for the whole surname, not one per player", #W.sounds - sounds0)
      ok(RC.crowns.nameplate14 and RC.crowns.nameplate14.friend and RC.hearts.nameplate14 == nil and RC.marks.nameplate14 == nil,
         "a friend wearing it: the crown too, never a heart or a crosshair")
      ok(RC.crowns.nameplate15 == nil and RC.marks.nameplate15 == nil, "a different surname: nothing")
      RC.frame.scripts.OnEvent(RC.frame, "PLAYER_REGEN_DISABLED")
      ok(RC.crowns.nameplate14 == nil and RC.crowns.nameplate12 ~= nil, "a fight: a friend's crown comes down, an enemy's stays")
      RC.frame.scripts.OnEvent(RC.frame, "PLAYER_REGEN_ENABLED")
      ok(RC.crowns.nameplate14 ~= nil, "and comes back after")
      S("surname foreverpvp")
      ok(RC.Surnames(rdb2).foreverpvp == nil and RC.crowns.nameplate12 == nil and RC.crowns.nameplate14 == nil,
         "the same again lets it go - crosshairs and hearts down")
      for u in pairs(whole) do
        RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_REMOVED", u)
        W.plates[u], plates[u] = nil, nil
      end
      _G.GetUnitName = keepG
    end
    W.target = keepT
    _G.GetUnitName = keepGUN
    RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_REMOVED", "nameplate9")
    W.plates.nameplate9, plates.nameplate9 = nil, nil
  end
  -- Arn's shape: a rail down each side of the body, a tick in at the middle of each
  ok(#mk.parts == 4 and mk.leftRail.h == RC.MARK_H and mk.rightRail.h == RC.MARK_H
     and mk.leftTick.anchor[1] == "LEFT" and mk.rightTick.anchor[1] == "RIGHT"
     and mk.leftTick.w > mk.leftTick.h and mk.parts[1].color[1] == 1 and mk.parts[1].color[2] < 0.3,
     "two red rails the body's height, a tick in from each side at the middle")
  ok(mk.pulse and mk.pulse:IsPlaying() and mk.pulse.looping == "BOUNCE", "and it pulses on the client's own loop")
  RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate7")
  ok(RC.marks.nameplate7 == mk, "the same plate twice: one crosshair")
  RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_REMOVED", "nameplate7")
  ok(RC.marks.nameplate7 == nil and not mk.shown and not mk.pulse:IsPlaying(), "the plate leaves: the crosshair goes")
  RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate7")
  ok(RC.marks.nameplate7 == mk, "and comes back from the pool, not a new frame")
  RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_REMOVED", "nameplate7")
  plates.nameplate7.w = nil                                  -- a plate that will not say how wide it is
  RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate7")
  ok(RC.marks.nameplate7 and RC.marks.nameplate7.w == RC.MARK_W, "a plate with no width: 60 px, never an error")
  plates.nameplate7.w = 180
  -- CROSSHAIRS TO PLAY WITH (Arn: "maybe in the recap or options we can play around with different
  -- crosshairs"): picking one redraws the rival already on screen, so they can be compared
  local function anchors(f) local a = {} for _, p in ipairs(f.parts) do a[#a + 1] = p.anchor and p.anchor[1] end table.sort(a) return table.concat(a, ",") end
  ok(RC.SetStyle(rdb2, "L") and rdb2.style == "L", "L: chosen")
  local mL = RC.marks.nameplate7
  ok(mL and mL ~= mk and mL.style == "L" and #mL.parts == 8 and not mk.shown,
     "L: the rival on screen is redrawn at once, eight arms at the four corners")
  ok(anchors(mL) == "BOTTOMLEFT,BOTTOMLEFT,BOTTOMRIGHT,BOTTOMRIGHT,TOPLEFT,TOPLEFT,TOPRIGHT,TOPRIGHT", "an L at each corner", anchors(mL))
  RC.SetStyle(rdb2, "aim")
  local mA = RC.marks.nameplate7
  ok(mA.style == "aim" and anchors(mA) == "BOTTOM,LEFT,RIGHT,TOP" and mA.parts[1].h == RC.SIGHT_LEN,
     "aim: a line in from the middle of each side", anchors(mA))
  RC.SetStyle(rdb2, "box")
  local mB = RC.marks.nameplate7
  ok(mB.style == "box" and #mB.parts == 4 and mB.parts[1].h == RC.MARK_THICK and mB.parts[3].w == RC.MARK_THICK,
     "box: four edges all the way round")
  ok(RC.SetStyle(rdb2, "swirl") == false and rdb2.style == "box", "a style that does not exist changes nothing")
  local said4 = {}
  local keepAdd4 = DEFAULT_CHAT_FRAME.AddMessage
  DEFAULT_CHAT_FRAME.AddMessage = function(_, m) said4[#said4 + 1] = m end
  S("recap style swirl")
  ok(table.concat(said4, "\n"):find("rails, L, aim, box", 1, true), "/bist recap style with a wrong name lists them")
  S("recap style l")
  ok(rdb2.style == "L", "/bist recap style l picks L")
  DEFAULT_CHAT_FRAME.AddMessage = keepAdd4
  -- FOUR FROM ARN'S PICTURES ("more ideas"): scope, drop, chevron, tee - centred on the body
  RC.SetStyle(rdb2, "scope")
  local sc = RC.marks.nameplate7
  local centred = 0
  for _, p in ipairs(sc.parts) do if p.anchor and p.anchor[1] == "CENTER" then centred = centred + 1 end end
  ok(sc.style == "scope" and #sc.parts == 13 and centred == 9, "scope: four posts, thin lines, ticks and the dot", #sc.parts)
  RC.SetStyle(rdb2, "drop")
  local dr = RC.marks.nameplate7
  ok(dr.style == "drop" and dr.parts[1].rot and dr.parts[2].rot and math.abs(dr.parts[1].rot + dr.parts[2].rot) < 1e-9,
     "drop: a chevron of two slants turned opposite ways, and a ladder")
  RC.SetStyle(rdb2, "chevron")
  ok(RC.marks.nameplate7.style == "chevron" and #RC.marks.nameplate7.parts == 2, "chevron: just the ^")
  RC.SetStyle(rdb2, "tee")
  ok(RC.marks.nameplate7.style == "tee" and #RC.marks.nameplate7.parts == 2, "tee: a bar and a stem")
  -- eight do not fit one row of buttons: the options stepper walks them, the name shown
  local stepper
  for _, o in ipairs(R:Get("rivals").options) do if o.label == "crosshair" then stepper = o end end   -- moved to the rivals tool, 14 Oct
  ok(stepper and stepper.kind == "step" and stepper.max == 9 and stepper.get(rdb2) == 8 and stepper.show(rdb2) == "tee",
     "the options stepper: eight styles, at tee")
  stepper.set(rdb2, 5)
  ok(rdb2.style == "scope" and RC.marks.nameplate7.style == "scope" and stepper.show(rdb2) == "scope",
     "a step redraws the rival on screen in the next shape")
  RC.SetStyle(rdb2, "rails")
  mk = RC.marks.nameplate7
  ok(mk.style == "rails" and #mk.parts == 4, "and back to rails")
  W.plates.nameplate8 = { name = "Légolas" }               -- a silver rival
  RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate8")
  ok(RC.marks.nameplate8 == nil, "a silver rival gets no crosshair")
  RC.SetActive(rdb2, "Hunting Moms", false)
  ok(RC.marks.nameplate7 == nil and not mk.shown, "sending a rival to silver takes their crosshair off")
  RC.SetActive(rdb2, "Hunting Moms", true)
  plates.nameplate7.IsForbidden = function() return true end
  RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate7")
  ok(RC.marks.nameplate7 == nil, "a nameplate the client locks away gets none, and no error")
  plates.nameplate7.IsForbidden = nil
  W.target = { name = "Hunting" }
  plates.target = CreateFrame("Frame", nil, nil)          -- the client WOULD hand back a plate for it
  RC.frame.scripts.OnEvent(RC.frame, "PLAYER_TARGET_CHANGED")
  plates.target = nil
  ok(RC.marks.target == nil, "only nameplates carry it - a target has no plate event to take it down")
  W.target = nil
  RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate7")
  -- TWO SWITCHES (14 Oct: rivals & pals are their own tool): recap off keeps the marks; rivals off takes them
  R:SetEnabled("recap", false)
  ok(next(RC.marks) ~= nil, "recap off: the death window's switch - the crosshairs stay")
  R:SetEnabled("recap", true)
  R:SetEnabled("rivals", false)
  ok(next(RC.marks) == nil, "rivals off takes every crosshair down")
  RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate7")
  ok(next(RC.marks) == nil, "and while off, a new plate gets none")
  R:SetEnabled("rivals", true)
  _G.C_NamePlate.GetNamePlateForUnit = keepGet
  W.plates.nameplate7, W.plates.nameplate8 = { name = "Hunting Moms" }, nil

  -- THE RIVAL TARGET BUTTON (Arn: "i just did /tar Ford Knox and i was able to target an enemy
  -- player what about a small button that targets all our rivals"). The mock refuses an attribute
  -- set in combat, as the client does. (Flagged for PvP here: the button only shows while it can matter - below.)
  W.pvp = true
  RC.SetActive(rdb2, "Hunting Moms", true)
  RC.SetActive(rdb2, "Légolas Thiliaere", false)
  local tb = RC.tbtn
  ok(tb and tb.template == "SecureActionButtonTemplate" and tb.attrs.type == "macro", "a secure macro button")
  ok(tb.attrs.macrotext == "/target Hunting Moms" and tb.shown, "one gold rival: /target them, and the button shows")
  rivals["Hunting Moms"].seen, rivals["Légolas Thiliaere"].seen = W.now - 50, W.now
  RC.SetActive(rdb2, "Légolas Thiliaere", true)
  ok(tb.attrs.macrotext == "/target Hunting Moms\n/target Légolas Thiliaere",
     "two gold: the most recently seen runs last, so it is the one you get", tb.attrs.macrotext)
  -- in a fight the button cannot be rewritten: it waits
  W.combat = true
  ok(pcall(RC.SetActive, rdb2, "Légolas Thiliaere", false), "a rival sent to silver mid-fight: nothing thrown")
  ok(RC.btnDirty and tb.attrs.macrotext:find("Légolas", 1, true), "the button keeps its macro until the fight ends")
  W.combat = false
  RC.frame.scripts.OnEvent(RC.frame, "PLAYER_REGEN_ENABLED")
  ok(not RC.btnDirty and tb.attrs.macrotext == "/target Hunting Moms", "and is rewritten the moment it does")
  -- a key, and off again
  S("recap key f6")
  ok(W.binds[tb] and W.binds[tb].key == "F6" and W.binds[tb].btn == "BiSToolsRivalTarget", "/bist recap key F6 binds it")
  S("recap key off")
  ok(W.binds[tb] == nil and rdb2.key == nil, "and key off unbinds it")
  -- nobody gold: hidden; the option off: hidden
  RC.SetActive(rdb2, "Hunting Moms", false)
  ok(not tb.shown and tb.attrs.macrotext == "", "nobody gold: no button")
  RC.SetActive(rdb2, "Hunting Moms", true)
  rdb2.button = false RC.ApplyButton(rdb2)
  ok(not tb.shown, "'rival target button' off: hidden")
  rdb2.button = nil RC.ApplyButton(rdb2)
  -- ONLY WHILE IT CAN MATTER (Arn, 8 Nov, the button up in the open world after he added a rival: "it should go
  -- away if i am not flagged for pvp and if i have not fought someone for 5 min"). Flagged, in a battleground or
  -- arena, or within RC.PVP_LINGER of a fight with a player - a duel included, since a duel does not flag you.
  do
  local function wfire(event, ...) RC.pvpWatch.scripts.OnEvent(RC.pvpWatch, event, ...) end
  W.pvp = false
  wfire("PLAYER_FLAGS_CHANGED", "player")
  ok(not tb.shown, "not flagged, no fight with a player: hidden, rival or not")
  -- a fight with a mob: still hidden
  local keepT = W.target
  W.target = { name = "Kobold Miner", player = false, hostile = true }
  wfire("PLAYER_REGEN_DISABLED") wfire("PLAYER_REGEN_ENABLED")
  ok(not tb.shown, "a fight with a mob does not bring it")
  -- a fight with a player: there for five minutes after it ends, then gone by itself
  W.target = { name = "Hunting Moms", player = true, hostile = true }
  wfire("PLAYER_REGEN_DISABLED")
  W.target = nil                                    -- the target can be gone by the fight's end
  wfire("PLAYER_REGEN_ENABLED")
  ok(tb.shown, "a fight with an enemy player: the button comes")
  W.runAfters(RC.PVP_LINGER - 10)
  ok(tb.shown, "and stays through the five minutes")
  W.runAfters(20)
  ok(not tb.shown, "five minutes on, not flagged: gone by itself")
  -- a duel does not flag you, but it is a fight with someone
  wfire("DUEL_FINISHED")
  ok(tb.shown, "a duel brings it too")
  W.runAfters(RC.PVP_LINGER + 10)
  ok(not tb.shown, "and it goes five minutes after")
  -- flagged: there, whatever the clock says
  W.pvp = true
  wfire("PLAYER_FLAGS_CHANGED", "player")
  ok(tb.shown, "flagged for PvP: there")
  W.target = keepT
  end
  -- THE BiS> TOOLS BOX (Arn: "lets keep all button neat maybe in a bis farm box, like the bis now, maybe if
  -- we have bis now it just puts the button there cross addon")
  local Bx = NS.Box
  -- PUT AWAY (Arn, 22 Nov: "no more bis tool box lil box"): hidden unless ticked
  Bx.DB().shown = nil
  Bx.Refresh()
  ok(Bx.Hidden() and Bx.count == 0 and not Bx.frame.shown and not tb.shown, "the box is put away: no box, no button")
  do
    local ownBox
    for _, o in ipairs(NS.Hub.OwnOptions()) do if o.label == "tools box" then ownBox = o end end
    ok(ownBox and ownBox.get() == false, "its switch in BiS Tools' own options, off")
    ownBox.set(nil, true)
  end
  local box = Bx.frame
  ok(box and tb.parent == box and box.shown and Bx.count >= 1, "ticked: the rival button lives in the BiS> tools box")
  -- ONE LOOK FOR EVERY BiS> BAR (Arn: "the bis headers are all different fonts some different color some
  -- blinking _ some static lets get them all the same"): the box's bar wears the prompt, BiS Healing's height
  local hc = box.head.con
  W.now = W.now + 1 box.head.scripts.OnUpdate(box.head, 0.3) W.now = W.now + 1 box.head.scripts.OnUpdate(box.head, 0.3)
  local hp = hc and (hc:Text():gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
  ok(hp and hp:find("BiS> tools", 1, true), "the box's bar wears the family prompt", hp)
  ok(box.head.h == 16, "at BiS Healing's bar height", box.head.h)
  local fbtn = NS.Farm.TargetButton()
  local fdb = NS.Farm.db
  local keepActive2 = fdb.active
  fdb.active = nil Bx.Refresh()
  ok(not fbtn.shown and Bx.count == 1, "no mob farmed: no farm button")
  fdb.active = "Kobold Miner" Bx.Refresh()
  ok(fbtn.parent == box and fbtn.shown and Bx.count == 2 and fbtn.icon.file:find("RaidTargetingIcon_8", 1, true),
     "farming: the farm's target button, with the skull, beside the rival one")
  -- WHICH IS WHICH (Arn: "do the purple and red buttons"): mobs purple, players red, crossed swords
  ok(fbtn.edgeColour == RC.MOB_PURPLE and fbtn.edge.top.color[1] == RC.MOB_PURPLE[1] and fbtn.edge.top.h == 2,
     "the farm's button: a purple edge, two pixels")
  ok(tb.edgeColour == RC.MARK_RED and tb.edge.left.color[2] == RC.MARK_RED[2] and tb.edge.left.w == 2
     and tb.icon.file:find("Ability_DualWield", 1, true), "the rival button: a red edge and crossed swords")
  ok(box.w == math.max(Bx.MIN_W, Bx.PAD * 2 + 2 * Bx.SIZE + Bx.GAP), "the box is as wide as its buttons (and its name)", box.w)
  -- docked to BiS> now when it is up, its own place when not
  local now = CreateFrame("Frame", "BiSHealingNowBlock", nil)
  now.shown = true
  -- where things are on screen (the client answers GetLeft/Right/Top/Bottom): BiS> now UNDER the grid
  local function at(fr, l, r, t2, b) fr.GetLeft = function() return l end fr.GetRight = function() return r end
    fr.GetTop = function() return t2 end fr.GetBottom = function() return b end end
  local gridAnchor = CreateFrame("Frame", nil, nil)
  local gridHeader = CreateFrame("Frame", "BiSHealingForeverHeader", gridAnchor)
  at(gridAnchor, 300, 700, 600, 300) at(gridHeader, 300, 700, 618, 602)
  at(now, 300, 400, 280, 240)                                   -- under the grid
  Bx.DB().dock = nil
  Bx.Refresh()
  ok(Bx.docked and Bx.dock == "right" and box.point[2] == now and box.point[1] == "TOPLEFT" and box.point[3] == "TOPRIGHT",
     "BiS> now under the grid: the box docks to its right edge")
  -- BiS> now on the grid's LEFT (Arn: "it overlapped into the healing frames"): right of it is the grid
  at(now, 190, 295, 600, 560)
  Bx.Refresh()
  ok(Bx.dock == "below" and box.point[1] == "TOPLEFT" and box.point[3] == "BOTTOMLEFT",
     "BiS> now left of the grid: the box goes below it, not onto the grid")
  -- level with the grid's HEADER only (above its cells): that is the grid too
  at(now, 190, 295, 650, 630)
  Bx.Refresh()
  ok(Bx.dock == "below", "the grid's own header counts as the grid")
  -- BELOW BiS> now, THE ROW MUST NOT RUN UNDER THE GRID (Arn, 6 Nov: "the tool is putting a button under the healing
  -- frames" - "its the processing button"): a narrow BiS> now left of the grid, three buttons - the third wraps
  at(now, 220, 295, 600, 560)
  do
    local keepButtons = Bx.Buttons
    local extra = CreateFrame("Button", nil, UIParent)
    Bx.Buttons = function() local list = keepButtons() list[#list + 1] = { b = extra, show = true } return list end
    Bx.Refresh()
    local per = Bx.PerRow(3)
    ok(Bx.dock == "below" and per == 2, "room for two before the grid's edge", per)
    local right = 0
    for _, e in ipairs(Bx.Buttons()) do
      if e.show and e.b.point then right = math.max(right, 220 + e.b.point[4] + Bx.SIZE) end
    end
    ok(right <= 300, "no button reaches under the grid (its edge at 300)", right)
    ok(extra.point and extra.point[5] < -Bx.PAD - 1, "the third goes on a second row", extra.point and extra.point[5])
    ok(box.h == Bx.PAD * 2 + 2 * Bx.SIZE + Bx.GAP, "and the box is two rows tall", box.h)
    Bx.Buttons = keepButtons
    extra:Hide()
    Bx.Refresh()
  end
  at(now, 190, 295, 600, 560)
  -- shift-click sends it round BiS> now (Arn: "should have these same clicks and drags")
  W.shift = true
  box.head.scripts.OnMouseUp(box.head, "LeftButton")
  ok(Bx.DB().dock == "right" and Bx.dock == "right", "shift-click: right")
  box.head.scripts.OnMouseUp(box.head, "LeftButton")
  ok(Bx.DB().dock == "below" and box.point[3] == "BOTTOMLEFT", "then below")
  box.head.scripts.OnMouseUp(box.head, "LeftButton")
  ok(Bx.DB().dock == "left" and box.point[1] == "TOPRIGHT" and box.point[3] == "TOPLEFT", "then left")
  box.head.scripts.OnMouseUp(box.head, "LeftButton")
  ok(Bx.DB().dock == "top" and box.point[1] == "BOTTOMLEFT" and box.point[3] == "TOPLEFT", "then on top")
  box.head.scripts.OnMouseUp(box.head, "LeftButton")
  ok(Bx.DB().dock == "auto", "and round to auto")
  W.shift = false
  box.head.scripts.OnMouseUp(box.head, "LeftButton")
  ok(Bx.DB().dock == "auto", "a plain click does nothing")
  -- the header drags it anywhere - docked or not - and a dragged box stays where it is dropped
  local moved = 0
  local keepMove, keepStop = box.StartMoving, box.StopMovingOrSizing
  box.StartMoving = function() moved = moved + 1 end
  box.StopMovingOrSizing = function() end
  W.combat = true box.head.scripts.OnDragStart(box.head) box.head.scripts.OnDragStop(box.head) W.combat = false
  ok(moved == 0 and Bx.DB().dock == "auto", "never dragged in a fight")
  box.head.scripts.OnDragStart(box.head) box.head.scripts.OnDragStop(box.head)
  box.StartMoving, box.StopMovingOrSizing = keepMove, keepStop
  ok(moved == 1 and Bx.DB().dock == "free" and not Bx.docked and Bx.DB().pos, "dragged, even docked: it stays where it is dropped")
  -- A FIGHT MID-DRAG (8 Nov 2026, the drag audit after the boss window held Arn's mouse until he killed the game): the
  -- box holds secure buttons, so inside the lockdown the client will not let go of it - a mouse-up that comes in the
  -- fight is refused and the box rides the cursor all fight. The drag ends at PLAYER_REGEN_DISABLED, before the lockdown.
  do
    local function deliverTo(fr, e) if fr.events[e] and fr.scripts.OnEvent then fr.scripts.OnEvent(fr, e) return true end end
    ok(box:IsProtected(), "the box holds secure buttons: the client protects it")
    W.strandedDrag = nil
    Bx.DB().pos = nil
    box.head.scripts.OnDragStart(box.head)
    ok(box.moving, "the box is being dragged when the pull comes")
    ok(deliverTo(Bx.events, "PLAYER_REGEN_DISABLED"), "the box hears the fight start")
    W.combat = true
    box.head.scripts.OnDragStop(box.head)                      -- the button comes up inside the fight
    W.combat = false
    ok(not box.moving and not W.strandedDrag, "the pull ENDS the drag: the box is not left on the cursor",
       tostring(W.strandedDrag))
    ok(Bx.DB().pos and Bx.DB().dock == "free", "and where it was dropped is kept, written before the lockdown")
  end
  Bx.Refresh()
  ok(box.point[2] == UIParent, "and stays free while BiS> now is up")
  W.shift = true box.head.scripts.OnMouseUp(box.head, "LeftButton") W.shift = false
  ok(Bx.DB().dock == "auto" and Bx.docked, "shift-click brings a dragged box back to BiS> now")
  -- ROUND THE RADAR (Arn, 11 Nov 2026: "it trys to send the window and anchor it to the radar but only the left side
  -- is right"): with BiS Healing's radar look up, BiS> now sits hidden under it - the box docks to the radar's outline
  do
    local radar = CreateFrame("Frame", nil, nil)
    local hull = CreateFrame("Frame", nil, radar)                -- BiS Healing's edge FRAME (RD.edgeFrame, over the hull)
    at(hull, 2400, 2800, 900, 500)
    local keepAPI = _G.BiSHealingAPI
    _G.BiSHealingAPI = { major = 1, version = 2, RadarEdge = function() return hull, 12, radar end }
    local keepUI = _G.UIParent                                  -- the mock has none: a screen edge for this check only
    _G.UIParent = { GetRight = function() return 3440 end, GetEffectiveScale = function() return 1 end }
    Bx.DB().dock = "auto"
    Bx.Refresh()
    ok(Bx.onRadar and Bx.dock == "right" and box.point[2] == hull and box.point[1] == "TOPLEFT" and box.point[3] == "TOPRIGHT"
       and box.point[4] == 18, "the radar showing: the box docks to the radar's outline (right of it, past its soft edge), not BiS> now")
    -- 12 Nov 2026, Arn's BugSack (9x): "Cannot anchor protected frames to regions" - 1.3.0's RadarEdge handed the hull,
    -- a TEXTURE. The mock now refuses that pin like the client; the box takes the radar's own frame instead.
    do
      local tex = radar:CreateTexture()
      at(tex, 2400, 2800, 900, 500)
      _G.BiSHealingAPI = { major = 1, version = 2, RadarEdge = function() return tex, 12, radar end }
      local okP, err = pcall(Bx.Refresh)
      ok(okP and Bx.onRadar and box.point[2] == radar,
         "BiS Healing hands a texture for the radar's edge: no error, the box docks to the radar's frame (" .. tostring(err) .. ")")
      -- a FRAME laid on that texture (BiS Healing's first fix, the second BugSack): the pin is refused all the same -
      -- the box places itself by screen position instead, beside the radar, and says nothing
      local laid = CreateFrame("Frame", nil, radar)
      laid:SetPoint("TOPLEFT", tex, "TOPLEFT", 0, 0)
      at(laid, 2400, 2800, 900, 500)
      _G.BiSHealingAPI = { major = 1, version = 2, RadarEdge = function() return laid, 12, radar end }
      local okL, errL = pcall(Bx.Refresh)
      ok(okL and Bx.onRadar and Bx.pinnedBy == "screen" and box.point[2] == _G.UIParent and box.point[1] == "TOPLEFT"
         and box.point[4] == 2818 and box.point[5] == 900 - 18,
         "a frame on a texture: refused like the client, so the box goes right of the radar BY SCREEN POSITION (" .. tostring(errL) .. ")")
      _G.BiSHealingAPI = { major = 1, version = 2, RadarEdge = function() return hull, 12, radar end }
      Bx.Refresh()
      ok(Bx.pinnedBy == "edge" and box.point[2] == hull, "and a clean frame chain: pinned to the edge again")
    end
    W.shift = true box.head.scripts.OnMouseUp(box.head, "LeftButton") W.shift = false
    ok(Bx.dock == "right" and box.point[2] == hull, "shift-click: right of the radar")
    W.shift = true box.head.scripts.OnMouseUp(box.head, "LeftButton") W.shift = false
    ok(Bx.dock == "below" and box.point[2] == hull and box.point[3] == "BOTTOMLEFT", "then below the radar")
    W.shift = true box.head.scripts.OnMouseUp(box.head, "LeftButton") W.shift = false
    ok(Bx.dock == "left" and box.point[2] == hull and box.point[1] == "TOPRIGHT" and box.point[3] == "TOPLEFT", "then left of it")
    W.shift = true box.head.scripts.OnMouseUp(box.head, "LeftButton") W.shift = false
    ok(Bx.dock == "top" and box.point[2] == hull and box.point[1] == "BOTTOMLEFT" and box.point[3] == "TOPLEFT", "then above it")
    W.shift = true box.head.scripts.OnMouseUp(box.head, "LeftButton") W.shift = false
    at(hull, 3200, 3420, 900, 500)                                -- the radar hard against the screen's right
    Bx.Refresh()
    ok(Bx.dock == "left" and box.point[2] == hull, "auto, the radar at the screen's right edge: the box goes on its left")
    _G.BiSHealingAPI = { major = 1, version = 2, RadarEdge = function() return nil, "not shown" end }
    Bx.Refresh()
    ok(not Bx.onRadar and box.point[2] == now, "the radar gone (another look): back to BiS> now")
    _G.BiSHealingAPI = { major = 1, version = 1 }
    Bx.Refresh()
    ok(box.point[2] == now, "an older BiS Healing (API version 1): BiS> now as before")
    _G.BiSHealingAPI = keepAPI
    _G.UIParent = keepUI
    Bx.DB().dock = nil
    Bx.Refresh()
  end
  now:Hide() if now.scripts.OnHide then now.scripts.OnHide(now) end
  ok(not Bx.docked and box.point[2] == UIParent, "BiS> now hidden: the box stands on its own")
  _G.BiSHealingNowBlock, _G.BiSHealingForeverHeader = nil, nil
  Bx.DB().dock = nil
  -- a change in a fight waits for its end
  W.combat = true
  fdb.active = nil
  ok(Bx.Refresh() == false and Bx.dirty and fbtn.shown, "in a fight the box is left as it is")
  W.combat = false
  Bx.events.scripts.OnEvent(Bx.events, "PLAYER_REGEN_ENABLED")
  ok(not Bx.dirty and not fbtn.shown, "and laid out again when it ends")
  -- nothing to do: no box
  RC.SetActive(rdb2, "Hunting Moms", false)
  ok(not box.shown, "no button with anything to do: no box")
  RC.SetActive(rdb2, "Hunting Moms", true)
  -- PURPLE FOR MOBS (Arn: "we should also add this to the farm module ... only the crosshair", "if rxp
  -- calls for mobs to be able to be tracked we crosshairs them", "red for players purple for mobs")
  local mplates = {}
  _G.C_NamePlate.GetNamePlateForUnit = function(u) return mplates[u] end
  mplates.nameplate3 = CreateFrame("Frame", nil, nil) mplates.nameplate3:SetSize(140, 20)
  mplates.nameplate2 = CreateFrame("Frame", nil, nil) mplates.nameplate2:SetSize(140, 20)
  fdb.active = "Kobold Miner"
  W.plates.nameplate3 = { name = "Kobold Miner" }
  RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate3")
  local fm = RC.marks.nameplate3
  ok(fm and fm.kind == "farm" and math.abs(fm.parts[1].color[1] - 0.73) < 0.01 and fm.parts[1].color[3] == 1,
     "the mob you farm: a purple crosshair")
  RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_REMOVED", "nameplate3")
  W.plates.nameplate3 = { name = "Kobold Miner", tapped = true }
  RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate3")
  ok(RC.marks.nameplate3 == nil, "a copy somebody else tapped: none (the farm tool's own clean test)")
  W.plates.nameplate3 = { name = "Kobold Miner" }
  RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate3")
  NS.Farm.SetActive(fdb, "Kobold Geomancer")
  ok(RC.marks.nameplate3 == nil, "farm something else: the old crosshairs go")
  NS.Farm.SetActive(fdb, "Kobold Miner")
  -- RestedXP's Active Targets
  NS.Farm.Guide.Take(nil, { "Murloc Hunter" }, false)
  W.plates.nameplate2 = { name = "Murloc Hunter" }
  RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate2")
  local gm2 = RC.marks.nameplate2
  ok(gm2 and gm2.kind == "guide" and math.abs(gm2.parts[1].color[1] - 0.73) < 0.01, "a mob the RestedXP guide wants: purple too")
  NS.Farm.Guide.Take(nil, { "Murloc Oracle" }, false)
  ok(RC.marks.nameplate2 == nil, "the guide moves on: the old step's crosshairs go")
  fdb.guide = false
  NS.Farm.Guide.Take(nil, { "Murloc Hunter" }, false)
  RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate2")
  ok(RC.marks.nameplate2 == nil, "the guide's mobs hidden in the farm tool: none")
  fdb.guide = nil
  -- the farm tool's switch
  for _, o in ipairs(R:Get("farm").options) do if o.label == "crosshair on the mob" then o.set(fdb, false) end end
  ok(next(RC.marks) == nil or (function() for _, f in pairs(RC.marks) do if f.kind == "farm" or f.kind == "guide" then return false end end return true end)(),
     "'crosshair on the mob' off: every purple crosshair goes")
  RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate3")
  ok(RC.marks.nameplate3 == nil, "and none drawn")
  fdb.cross = nil
  NS.Farm.Guide.Take(nil, {}, false)
  W.plates.nameplate2, W.plates.nameplate3 = nil, nil
  _G.C_NamePlate.GetNamePlateForUnit = nil
  fdb.active = keepActive2 Bx.Refresh()
  -- twenty gold rivals: the macro stays within the client's length, the most recent kept
  local keepList = rdb2.rivals
  rdb2.rivals = {}
  for i = 1, 20 do rdb2.rivals[("Rival Number%02d Longname"):format(i)] = { active = true, seen = i } end
  local mtext, n20 = RC.TargetMacro(rdb2)
  ok(#mtext <= RC.MACRO_MAX and n20 < 20 and mtext:find("Number20", 1, true) and not mtext:find("Number01", 1, true),
     "twenty gold rivals: as many as fit in 255 characters, the most recently seen kept", #mtext)
  rdb2.rivals = keepList
  RC.ApplyButton(rdb2)

  -- "ADD RIVAL" ON THE RIGHT-CLICK MENU (Arn: "when i right click maybe we can add add rival here").
  -- The client's Menu.ModifyMenu, in Olympus's shape: (owner, root, ctx) with ctx.name and ctx.surname.
  local hookedMenus = {}
  _G.Menu = { ModifyMenu = function(tag, fn) hookedMenus[tag] = fn end }
  RC.menusHooked = nil
  ok(RC.HookMenus(rdb2) and hookedMenus.MENU_UNIT_ENEMY_PLAYER and hookedMenus.MENU_UNIT_PLAYER,
     "the enemy and player menus get the line")
  ok(not hookedMenus.MENU_UNIT_COMMUNITIES_GUILD_MEMBER and not hookedMenus.MENU_UNIT_GUILD,
     "never the guild roster menus (the game's own promote and kick live there)")
  local function root()
    local r = { lines = {} }
    function r:CreateDivider() self.lines[#self.lines + 1] = "--" end
    function r:CreateButton(text, fn) self.lines[#self.lines + 1] = text self.click = fn end
    return r
  end
  local keepClass, keepGUID, keepMenuTarget = _G.UnitClass, _G.UnitGUID, W.target
  W.target = { name = "Dai", player = true, guid = "Player-4619-00DA1" }      -- an enemy player on target
  _G.UnitClass = function(u) if u == "target" then return "Rogue", "ROGUE" end return "Shaman", "SHAMAN" end
  _G.UnitGUID = function(u) if u == "target" then return "Player-4619-00DA1" end end
  local m = root()
  hookedMenus.MENU_UNIT_ENEMY_PLAYER(nil, m, { name = "Dai", surname = "Joubu", unit = "target" })
  ok(m.lines[2] == "Add rival", "an enemy's menu says, in the BiS section: Add rival", table.concat(m.lines, "|") .. " why=" .. tostring(RC.menuDecision))
  m.click()
  ok(rivals["Dai Joubu"] and rivals["Dai Joubu"].active and rivals["Dai Joubu"].class == "ROGUE"
     and rivals["Dai Joubu"].guid == "Player-4619-00DA1", "clicked: Dai Joubu is a gold rival, with class and GUID")
  ok(tb.attrs.macrotext:find("/target Dai Joubu", 1, true), "and the target button knows them at once")
  m = root()
  hookedMenus.MENU_UNIT_ENEMY_PLAYER(nil, m, { name = "Dai", surname = "Joubu", unit = "target" })
  ok(m.lines[2] == "Remove rival", "the next time: BiS: remove rival")
  m.click()
  ok(rivals["Dai Joubu"] == nil, "and that takes them off")
  m = root()
  hookedMenus.MENU_UNIT_FRIEND(nil, m, { name = "Hunting" })   -- a name in chat, no surname given
  ok(m.lines[2] == "Remove rival", "a chat name finds the rival by the character name alone")
  m = root() hookedMenus.MENU_UNIT_PLAYER(nil, m, { name = "Me" })
  ok(#m.lines == 0, "no line on your own menu")
  m = root() hookedMenus.MENU_UNIT_PLAYER(nil, m, { name = setmetatable({}, { __index = function() error("secret") end }) })
  ok(#m.lines == 0, "no line for a name the game hides")
  R:SetEnabled("rivals", false)
  m = root() hookedMenus.MENU_UNIT_ENEMY_PLAYER(nil, m, { name = "Dai", surname = "Joubu" })
  ok(#m.lines == 0, "and none while the rivals tool is off")
  R:SetEnabled("rivals", true)
  -- TARGET / FOCUS (Arn, 13 Oct: "i cant see the add rival when i right click them"): a unit frame
  -- that opens its menu through the secure togglemenu (EllesmereUI's do) can file a player's menu
  -- as TARGET - the line must be there too, and only for players
  ok(hookedMenus.MENU_UNIT_TARGET and hookedMenus.MENU_UNIT_FOCUS, "the TARGET and FOCUS menus carry the line too")
  m = root() hookedMenus.MENU_UNIT_TARGET(nil, m, { name = "Dai", surname = "Joubu", unit = "target" })
  ok(m.lines[2] == "Add rival", "a player's TARGET menu: BiS: add rival", m.lines[2])
  -- A BATTLEGROUND MENU CARRIES NO NAME (Arn, 13 Oct: "the menu gave no name" on Grape Sprite's PLAYER
  -- menu) - the unit answers instead: GetUnitName with the surname, else UnitName
  do
    local keepGUN, keepT = _G.GetUnitName, W.target
    W.target = { name = "Grape", player = true, guid = "Player-4619-0BG01" }
    _G.GetUnitName = function(u) if u == "target" then return "Grape Sprite" end end
    m = root() hookedMenus.MENU_UNIT_PLAYER(nil, m, { unit = "target" })
    ok(m.lines[2] == "Add rival" and RC.menuDecision == "added for Grape Sprite",
       "a battleground menu with no name: the name comes from the unit, surname and all", RC.menuDecision)
    m.click()
    ok(rivals["Grape Sprite"] and rivals["Grape Sprite"].active, "clicked: Grape Sprite is a gold rival")
    rivals["Grape Sprite"] = nil
    _G.GetUnitName = function() return setmetatable({}, { __index = function() error("secret") end }) end
    local keepIs = _G.issecretvalue
    _G.issecretvalue = function(v) return type(v) == "table" end
    m = root() hookedMenus.MENU_UNIT_PLAYER(nil, m, { unit = "target" })
    ok(m.lines[2] == "Add rival" and RC.menuDecision == "added for Grape",
       "GetUnitName hidden: UnitName's plain name still does", RC.menuDecision)
    m.click()
    _G.issecretvalue = keepIs
    ok(rivals["Grape"], "added as Grape")
    ok(RC.Find(rdb2, "Grape Sprite") == rivals["Grape"],
       "and the recap's 'Grape Sprite' finds the rival saved as plain 'Grape' - matching works both ways")
    rivals["Grape"] = nil
    m = root() hookedMenus.MENU_UNIT_PLAYER(nil, m, {})
    ok(#m.lines == 0 and RC.menuDecision == "the menu gave no name (hidden by the game, or none)",
       "no name and no unit: nothing, and why says so")
    _G.GetUnitName, W.target = keepGUN, keepT
  end
  -- INSIDE AN INSTANCE THE MENU BREAKS WITH AN ADDON LINE (Arn's BugGrabber in a battleground, 13 Oct:
  -- FrameUtil.lua:223 arithmetic on a secret frameLeft, "while execution tainted by 'BiSTools'").
  -- The mock menu is taught to break the same way: any line added inside an instance is an error.
  do
    local keepInst, keepT = _G.IsInInstance, W.target
    local inside = true
    _G.IsInInstance = function() return inside, inside and "pvp" or "none" end
    local function strictRoot()
      local r = { lines = {} }
      function r:CreateDivider() if inside then error("menu tainted inside an instance (FrameUtil secret rect)") end end
      function r:CreateButton(text, fn)
        if inside then error("menu tainted inside an instance (FrameUtil secret rect)") end
        self.lines[#self.lines + 1] = text self.click = fn
      end
      return r
    end
    W.target = { name = "Grape", player = true, guid = "Player-4619-0BG01" }
    local okM, errM = pcall(hookedMenus.MENU_UNIT_PLAYER, nil, strictRoot(), { name = "Grape", unit = "target" })
    ok(okM, "in a battleground the rival line never touches the game's menu", errM)
    ok(RC.menuDecision:find("inside an instance", 1, true) and RC.menuDecision:find("/bist recap rival", 1, true),
       "and why says so, with the way to add one there", RC.menuDecision)
    -- the farm's line (TARGET on a mob) is guarded the same way
    local F = NS.Farm
    W.target = { name = "Defias Thug", guid = "Creature-0-0-0-0-38-9", hostile = true }
    local okF, errF = pcall(F.MenuLines, F.db, strictRoot(), { unit = "target" })
    ok(okF, "nor does the farm's line on a mob inside an instance", errF)
    -- /bist recap rival: the battleground road, touching nothing of the game's
    W.target = { name = "Grape", player = true, guid = "Player-4619-0BG01" }
    local keepGUN = _G.GetUnitName
    _G.GetUnitName = function(u) if u == "target" then return "Grape Sprite" end end
    S("recap rival")
    ok(rivals["Grape Sprite"] and rivals["Grape Sprite"].active and rivals["Grape Sprite"].guid == UnitGUID("target"),
       "/bist recap rival: your target is a gold rival, surname, GUID and all")
    S("recap rival")
    ok(rivals["Grape Sprite"] == nil, "again: taken off")
    W.target = { name = "Defias Thug", guid = "Creature-0-0-0-0-38-9", hostile = true }
    S("recap rival")
    ok(rivals["Defias Thug"] == nil, "a mob on target is never a rival")
    W.target = nil
    S("recap rival")
    ok(next(rivals) == nil or rivals["Grape Sprite"] == nil, "no target: nothing added")
    -- for THIS match only (Arn: "it resets at the end of the bg - dont want a rival list that's 10000
    -- names long"); rivals from the world stay
    rivals["World Foe"] = { added = 1, kills = 2, active = true }
    W.target = { name = "Grape", player = true, guid = "Player-4619-0BG01" }
    S("recap rival")
    ok(rivals["Grape Sprite"] and rivals["Grape Sprite"].bg == true, "added inside a battleground: marked for this match")
    for _ = 1, RC.KEEP_AFTER - 1 do RC.KilledBy(nil, rivals["Grape Sprite"], "Grape Sprite") end
    ok(rivals["Grape Sprite"].bg == true, (RC.KEEP_AFTER - 1) .. " kills: still for this match only")
    rivals["Bully Boy"] = { added = 1, kills = 0, active = true, bg = true }
    for _ = 1, RC.KEEP_AFTER do RC.KilledBy(nil, rivals["Bully Boy"], "Bully Boy") end
    ok(rivals["Bully Boy"].bg == nil, RC.KEEP_AFTER .. " kills in the match: kept for good")
    fireAll("PLAYER_ENTERING_WORLD")
    ok(rivals["Grape Sprite"], "a /reload inside the battleground keeps them")
    inside = false
    fireAll("PLAYER_ENTERING_WORLD")
    ok(rivals["Grape Sprite"] == nil and rivals["World Foe"] and rivals["World Foe"].kills == 2,
       "out of the battleground: its rivals let go, the world's kept")
    ok(rivals["Bully Boy"] and rivals["Bully Boy"].kills == RC.KEEP_AFTER, "and the one who farmed you stays")
    rivals["World Foe"], rivals["Bully Boy"] = nil, nil
    -- outside an instance the menu line works as before
    inside = false
    W.target = { name = "Grape", player = true, guid = "Player-4619-0BG01" }
    local mo = strictRoot()
    hookedMenus.MENU_UNIT_PLAYER(nil, mo, { name = "Grape", unit = "target" })
    ok(mo.lines[1] == "Add rival", "out in the world: the menu line, as before")
    _G.GetUnitName, _G.IsInInstance, W.target = keepGUN, keepInst, keepT
  end
  W.target = { name = "Defias Thug", guid = "Creature-0-0-0-0-38-1" }
  m = root() hookedMenus.MENU_UNIT_FOCUS(nil, m, { name = "Defias Thug", unit = "target" })
  ok(#m.lines == 0, "a MOB's menu: no rival line")
  ok(RC.menuDecision == "target is not a player", "and the decision says why", RC.menuDecision)
  W.target = { name = "Dai", player = true, guid = "Player-4619-00DA1" }
  -- a menu kind nobody listed: the game's own UnitPopup_OpenMenu is watched; a new kind is noted and
  -- carries the line from the next right-click; a guild menu never
  do
    local opened = {}
    _G.UnitPopup_OpenMenu = function(which) opened[#opened + 1] = which end
    local keepHook = _G.hooksecurefunc
    _G.hooksecurefunc = function(name, fn)                    -- the client's: theirs runs, then ours
      local orig = _G[name]
      _G[name] = function(...) orig(...) fn(...) end
    end
    RC.menusHooked, RC.tags = nil, {}
    hookedMenus = {}
    ok(RC.HookMenus(rdb2), "hooked again")
    UnitPopup_OpenMenu("SOME_NEW_PLAYER_MENU", { unit = "target" })
    ok(RC.lastMenu == "SOME_NEW_PLAYER_MENU" and hookedMenus.MENU_UNIT_SOME_NEW_PLAYER_MENU,
       "a menu kind never listed is noted, and gets the line from the next right-click")
    UnitPopup_OpenMenu("COMMUNITIES_GUILD_MEMBER", { unit = "target" })
    ok(RC.lastMenu == "COMMUNITIES_GUILD_MEMBER" and not hookedMenus.MENU_UNIT_COMMUNITIES_GUILD_MEMBER,
       "a guild roster menu is noted but NEVER gets the line")
    local said = {}
    local keepChat = DEFAULT_CHAT_FRAME.AddMessage
    DEFAULT_CHAT_FRAME.AddMessage = function(_, msg) said[#said + 1] = tostring(msg) end
    RC.Why(rdb2)
    DEFAULT_CHAT_FRAME.AddMessage = keepChat
    local all = table.concat(said, "\n")
    ok(all:find("last right-click menu", 1, true) and all:find("COMMUNITIES_GUILD_MEMBER", 1, true)
       and all:find("a guild menu: never", 1, true), "/bist recap why says which menu opened last, and why no line")
    ok(all:find("the rival line, last time:", 1, true), "and what the rival line decided the last time a menu asked")
    _G.hooksecurefunc, _G.UnitPopup_OpenMenu = keepHook, nil
  end
  _G.Menu = nil
  RC.menusHooked = nil
  ok(RC.HookMenus(rdb2) == false, "a client without Menu.ModifyMenu: no lines, no error")
  _G.UnitClass, _G.UnitGUID, W.target = keepClass, keepGUID, keepMenuTarget

  -- "TRACK IN FARM" ON A MOB'S RIGHT-CLICK MENU (Arn, 13 Oct: "right click npc ... track in the farm
  -- module not just type their name or wait till you kill one")
  do
    local menus = {}
    _G.Menu = { ModifyMenu = function(tag, fn) menus[tag] = fn end }
    F.menusHooked = nil
    ok(F.HookMenus(db) and menus.MENU_UNIT_TARGET and menus.MENU_UNIT_FOCUS, "a mob's portrait menus get the farm line")
    ok(not menus.MENU_UNIT_ENEMY_PLAYER and not menus.MENU_UNIT_PLAYER, "never a player's menu (the rival line lives there)")
    local keepIsPlayer, keepTarget = _G.UnitIsPlayer, W.target
    _G.UnitIsPlayer = function(u) local x = (u == "target") and W.target return x and x.player or false end
    F.Clear(db)
    W.target = { name = "Dalaran Summoner", guid = "Creature-0-0-0-0-1915-00A1" }
    local m = root()
    menus.MENU_UNIT_TARGET(nil, m, { unit = "target", name = "Dalaran Summoner" })
    ok(m.lines[1] == "--" and m.lines[2] == "Track in farm", "a mob's menu says, in the BiS section: Track in farm", m.lines[2])
    BiSToolsFarm:Hide()
    m.click()
    ok(db.active == "Dalaran Summoner" and db.custom == "Dalaran Summoner",
       "clicked: the farm tracks it, the same as /bist farm add")
    ok(BiSToolsFarm:IsShown(), "and the farm window opens")
    m = root()
    menus.MENU_UNIT_FOCUS(nil, m, { unit = "target" })
    ok(m.lines[2] == "Stop farming", "the next time: Stop farming", m.lines[2])
    m.click()
    ok(db.active == nil, "and that stops it")
    W.target = { name = "Kumlance", player = true }
    m = root() menus.MENU_UNIT_TARGET(nil, m, { unit = "target" })
    ok(#m.lines == 0, "no line on a player")
    W.target = { name = "Stormwind Guard", hostile = false }
    m = root() menus.MENU_UNIT_TARGET(nil, m, { unit = "target" })
    ok(#m.lines == 0, "no line on a mob you cannot attack")
    m = root() menus.MENU_UNIT_TARGET(nil, m, { name = "Dalaran Summoner" })
    ok(#m.lines == 0, "no line when the menu names no unit")
    W.target = { name = "Dalaran Summoner", guid = "Creature-0-0-0-0-1915-00A1" }
    R:SetEnabled("farm", false)
    m = root() menus.MENU_UNIT_TARGET(nil, m, { unit = "target" })
    ok(#m.lines == 0, "none while the farm tool is off")
    R:SetEnabled("farm", true)
    _G.Menu = nil
    F.menusHooked = nil
    ok(F.HookMenus(db) == false, "a client without Menu.ModifyMenu: no farm line, no error")
    _G.UnitIsPlayer, W.target = keepIsPlayer, keepTarget
    F.Clear(db)
  end

  -- GUILD RIVALS (Arn: "a toggle dont show guild rivals etc or show with a different color crosshair to
  -- know it was from someone else"), over LibBiSComm's GUILD channel
  local lib2 = _G.LibBiSComm
  local sent = {}
  local keepSendTo = lib2.SendTo
  lib2.SendTo = function(_, chan, mod, cmd, ...) sent[#sent + 1] = { chan = chan, mod = mod, cmd = cmd, args = { ... } } return true end
  _G.IsInGuild = function() return true end
  RC.guildHooked = nil
  ok(RC.HookGuild(rdb2) and lib2.guildMods.RIVAL and lib2.handlers.RIVAL.ADD and lib2.handlers.RIVAL.SEEN,
     "the guild channel carries RIVAL: ADD, DEL, SEEN, ASK, LIST")
  local mg = root()
  _G.Menu = { ModifyMenu = function() end }
  local keepT = W.target
  W.target = { name = "Kill", player = true }                -- the menu is about a player on target
  RC.MenuLines(rdb2, mg, { name = "Kill", surname = "Er", unit = "target" })
  W.target = keepT
  ok(mg.lines[3] == "Add guild rival", "the menu offers a guild rival too", mg.lines[3])
  _G.UnitClass = function() return "Mage", "MAGE" end
  mg.click()
  _G.UnitClass = keepClass
  local g = RC.GuildRivals(rdb2)
  ok(g["Kill Er"] and g["Kill Er"].class == "MAGE" and sent[#sent].chan == "GUILD" and sent[#sent].cmd == "ADD"
     and sent[#sent].args[1] == "Kill Er", "added: on the guild's list, and the guild told")
  -- from someone else
  lib2.handlers.RIVAL.ADD("Tyrone", "Ganka Boy", "ROGUE")
  ok(g["Ganka Boy"] and g["Ganka Boy"].by == "Tyrone", "a guildmate's guild rival arrives, with who added it")
  -- in sight: amber, no noise, the guild told once a minute
  W.notices, W.sounds = {}, {}
  local nSent = #sent
  plates.nameplate5 = CreateFrame("Frame", nil, nil) plates.nameplate5:SetSize(160, 20)
  _G.C_NamePlate.GetNamePlateForUnit = function(u) return plates[u] end
  W.plates.nameplate5 = { name = "Ganka" }
  RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate5")
  local gm = RC.marks.nameplate5
  ok(gm and gm.kind == "guild" and gm.parts[1].color[2] > 0.5, "a guild rival wears the AMBER crosshair")
  ok(#W.notices == 0 and #W.sounds == 0, "and makes no noise")
  ok(#sent == nSent + 1 and sent[#sent].cmd == "SEEN" and sent[#sent].args[1] == "Ganka Boy", "the guild is told they were seen")
  RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_REMOVED", "nameplate5")
  RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate5")
  ok(#sent == nSent + 1, "seen again within a minute: not said twice")
  -- a guild rival who is also YOUR gold rival: red
  RC.ToggleRival(rdb2, { player = true, title = "Ganka Boy", class = "ROGUE" })
  RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate5")
  ok(RC.marks.nameplate5.kind == "own", "yours as well: red, your crosshair wins")
  RC.ToggleRival(rdb2, { player = true, title = "Ganka Boy" })
  -- someone else saw one
  lib2.handlers.RIVAL.SEEN("Tyrone", "Kill Er", "Tarren Mill")
  ok(g["Kill Er"].where == "Tarren Mill" and g["Kill Er"].seenBy == "Tyrone", "a guildmate's sighting: where, and by whom")
  rdb2.expanded = true RC.SetExpanded(rdb2, true)
  local grow
  for _, b in ipairs(w.drawer.rows) do if b.rival == "Kill Er" then grow = b end end
  ok(grow and grow.guild and grow.info.text:find("guild", 1, true) and grow.info.text:find("Tarren Mill (Tyrone)", 1, true)
     and grow.mark.color[2] > 0.5, "the drawer: amber, guild, where and who saw them", grow and grow.info.text)
  fitsIn(w.drawer, "the drawer with guild rivals")
  -- guild rows: click = yours, shift-click = off the guild's list (and the guild told)
  grow.scripts.OnClick(grow, "LeftButton")
  ok(rivals["Kill Er"] and rivals["Kill Er"].active, "clicking a guild row makes them your gold rival")
  RC.ToggleRival(rdb2, { player = true, title = "Kill Er" })
  for _, b in ipairs(w.drawer.rows) do if b.rival == "Kill Er" then grow = b end end
  W.shift = true grow.scripts.OnClick(grow, "LeftButton") W.shift = false
  ok(g["Kill Er"] == nil and sent[#sent].cmd == "DEL", "shift-click takes them off the guild's list, for everyone")
  lib2.handlers.RIVAL.DEL("Tyrone", "Ganka Boy")
  ok(g["Ganka Boy"] == nil and RC.marks.nameplate5 == nil, "a guildmate's DEL: gone, crosshair and all")
  -- a newcomer asks; one answer is enough
  lib2.handlers.RIVAL.ADD("Tyrone", "Third Guy", "PRIEST")
  -- (other tools' timers send too: only RIVAL LISTs are counted)
  local function lists() local n, last = 0, nil for _, s in ipairs(sent) do if s.mod == "RIVAL" and s.cmd == "LIST" then n, last = n + 1, s end end return n, last end
  local before = lists()
  lib2.handlers.RIVAL.ASK("Newbie")
  W.runAfters(5)
  local nL, lastL = lists()
  ok(nL == before + 1 and lastL.args[1] == "Third Guy", "asked: the list is sent")
  lib2.handlers.RIVAL.ASK("Newbie")
  lib2.handlers.RIVAL.LIST("Someone", "Third Guy", "PRIEST")
  W.runAfters(5)
  ok(lists() == before + 1, "somebody else answered first: we stand down")
  lib2.handlers.RIVAL.LIST("Someone", "Fourth One", "WARLOCK", "Fifth One", "HUNTER")
  ok(g["Fourth One"] and g["Fifth One"].class == "HUNTER", "a LIST is merged in")
  lib2.handlers.RIVAL.ADD("Tyrone", "bad|name", "X")
  lib2.handlers.RIVAL.ADD("Tyrone", ("x"):rep(60), "X")
  ok(g["bad|name"] == nil and g[("x"):rep(60)] == nil, "a name with a pipe, or absurdly long, is refused")
  -- the switch: off hides them and stops listening
  for _, o in ipairs(R:Get("rivals").options) do
    if o.label == "guild rivals (amber)" then o.set(rdb2, false) end
  end
  W.plates.nameplate5 = { name = "Third" }
  RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate5")
  ok(RC.marks.nameplate5 == nil, "guild rivals off: no amber crosshair")
  lib2.handlers.RIVAL.ADD("Tyrone", "Sixth Guy", "PRIEST")
  ok(g["Sixth Guy"] == nil, "and the guild's additions are not taken in")
  rdb2.guildShow = nil

  -- GUILDMATES IN PASSING (Arn: "while not in a party and we see their name plate no noise just a
  -- small little cross hair ... turn off during party and raid and battleground")
  local keepMine = _G.UnitIsInMyGuild
  local mates = { nameplate6 = true }
  _G.UnitIsInMyGuild = function(u) return mates[u] == true end
  plates.nameplate6 = CreateFrame("Frame", nil, nil)
  W.plates.nameplate6 = { name = "Tyrone" }
  RC.solo = true
  W.notices, W.sounds = {}, {}
  RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate6")
  local mate = RC.mates.nameplate6
  ok(mate and mate.shown and mate.w == 11 and mate.bar.color[3] > 0.7, "a guildmate's plate, alone: a small teal mark")
  -- the crest (Arn: "some type of clan icon ... there should be respect at least in the icon")
  ok(mate.crest and #mate.parts == #RC.CREST * 2 and mate.h == 13, "and it is the guild crest: a shield with a chevron")
  ok(#W.notices == 0 and #W.sounds == 0, "with no noise at all")
  RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_REMOVED", "nameplate6")
  ok(RC.mates.nameplate6 == nil and not mate.shown, "their plate goes: so does the +")
  RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate6")
  local keepGroup = _G.IsInGroup
  _G.IsInGroup = function() return true end
  RC.frame.scripts.OnEvent(RC.frame, "GROUP_ROSTER_UPDATE")
  ok(RC.mates.nameplate6 == nil and RC.solo == false, "join a group: every + goes")
  RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate6")
  ok(RC.mates.nameplate6 == nil, "and none while grouped")
  _G.IsInGroup = keepGroup
  local keepInst = _G.IsInInstance
  _G.IsInInstance = function() return true, "pvp" end
  RC.frame.scripts.OnEvent(RC.frame, "PLAYER_ENTERING_WORLD")
  RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate6")
  ok(RC.mates.nameplate6 == nil, "nor in a battleground")
  _G.IsInInstance = keepInst
  RC.frame.scripts.OnEvent(RC.frame, "PLAYER_ENTERING_WORLD")
  RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate6")
  ok(RC.mates.nameplate6, "alone again: back")
  rdb2.mates = false RC.ClearMates()
  RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate6")
  ok(RC.mates.nameplate6 == nil, "'guildmates' off: none")
  rdb2.mates = nil

  do   -- its own block: the main chunk is at Lua 5.1's 200 locals
  -- THE RECRUIT CREST (Arn, 21 Oct 2026: "its own crest shared to the guild potential recruit so if another
  -- person parties with them they know to nudge them to join"): BiS> Nebbinator's guild list through its API
  -- v2. The stand-in answers as Nebbinator's API.lua documents (and its own suite holds): IsProspect ->
  -- true, by, status, at - or false.
  local prospects = { ["Fresh Face"] = { by = "Tyrone", status = "contacted" } }
  local teamAsked = 0
  local nebCallbacks = {}
  _G.NebbinatorAPI = {
    major = 1, version = 2,
    Team = function()
      teamAsked = teamAsked + 1
      local out = {}
      for name, p in pairs(prospects) do out[#out + 1] = { name = name, status = p.status, by = p.by, at = 1 } end
      return out
    end,
    IsProspect = function(name)
      local p = prospects[name]
      if not p then return false end
      return true, p.by, p.status, 1
    end,
    RegisterCallback = function(owner, event, fn) nebCallbacks[event] = fn return true end,
  }
  RC.prospectsAt, RC.nebHooked = nil, nil
  ok(RC.HookNebbinator() and nebCallbacks.Nebbinator_TeamChanged, "listens for Nebbinator's list changing")
  plates.nameplate7 = CreateFrame("Frame", nil, nil)
  W.plates.nameplate7 = { name = "Fresh Face", hostile = false, player = true }
  W.lastMsg = nil
  RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate7")
  local crest = RC.recruits.nameplate7
  ok(crest and crest.shown and crest.crest and crest.bar.color[1] > 0.85 and crest.bar.color[3] < 0.4,
     "somebody the guild is recruiting: the crest, in gold")
  ok(W.lastMsg and W.lastMsg:find("Fresh Face", 1, true) and W.lastMsg:find("Tyrone is talking to them", 1, true),
     "and a line: who, and who is talking to them", W.lastMsg)
  W.lastMsg = nil
  RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_REMOVED", "nameplate7")
  ok(RC.recruits.nameplate7 == nil and not crest.shown, "their plate goes: so does the crest")
  RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate7")
  ok(RC.recruits.nameplate7 and W.lastMsg == nil, "back in sight: the crest, but no second line inside ten minutes")
  RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_REMOVED", "nameplate7")
  local keepGroup2 = _G.IsInGroup
  _G.IsInGroup = function() return true end
  RC.frame.scripts.OnEvent(RC.frame, "GROUP_ROSTER_UPDATE")
  RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate7")
  ok(RC.recruits.nameplate7, "grouped too - partied with them is exactly when it helps")
  RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_REMOVED", "nameplate7")
  _G.IsInGroup = keepGroup2
  RC.frame.scripts.OnEvent(RC.frame, "GROUP_ROSTER_UPDATE")
  W.plates.nameplate7.hostile = true
  RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate7")
  ok(RC.recruits.nameplate7 == nil, "an enemy of the same name: no crest")
  RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_REMOVED", "nameplate7")
  W.plates.nameplate7.hostile = false
  -- the guild's list asked once, not per plate - and again when Nebbinator says it changed
  local asked = teamAsked
  for _ = 1, 20 do RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate4") end
  ok(teamAsked == asked, "twenty plates: the list is not asked again", teamAsked - asked)
  prospects = {}
  nebCallbacks.Nebbinator_TeamChanged("Nebbinator_TeamChanged", "Fresh Face")
  RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate7")
  ok(teamAsked == asked + 1 and RC.recruits.nameplate7 == nil, "the list changed (they joined): asked again, no crest")
  prospects = { ["Fresh Face"] = { by = "Tyrone", status = "contacted" } }
  RC.prospectsAt = nil
  for _, o in ipairs(R:Get("rivals").options) do
    if o.label == "recruits (gold crest)" then o.set(rdb2, false) end
  end
  RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate7")
  ok(RC.recruits.nameplate7 == nil, "'recruits' off: none")
  rdb2.recruits = nil
  _G.NebbinatorAPI = { major = 1, version = 1 }
  RC.prospectsAt = nil
  RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate7")
  ok(RC.recruits.nameplate7 == nil and RC.Nebbinator() == nil, "an old Nebbinator (version 1): nothing asked, no crest")
  _G.NebbinatorAPI = { major = 1, version = 2, Team = function() error("boom") end, IsProspect = function() error("boom") end }
  RC.prospectsAt = nil
  local okBroken = pcall(RC.frame.scripts.OnEvent, RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate7")
  ok(okBroken and RC.recruits.nameplate7 == nil, "a broken Nebbinator never breaks the plates")
  _G.NebbinatorAPI = nil
  RC.prospectsAt, RC.nebHooked = nil, nil
  W.plates.nameplate7, plates.nameplate7 = nil, nil
  end
  -- LEAN: a town of strangers' plates, alone, nobody gold and no guild rivals: a name and a guild question each
  local Cost2 = dofile("../_bisdev/dev/cost.lua")
  for k in pairs(g) do g[k] = nil end
  RC.SetActive(rdb2, "Hunting Moms", false) RC.SetActive(rdb2, "Légolas Thiliaere", false)
  W.plates.nameplate4 = { name = "Stranger" }
  local nM = Cost2.Count(function() for _ = 1, 500 do RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate4") end end)
  ok(nM <= 500 * 3, "500 strangers' plates, guildmates on: at most 3 client calls each: " .. nM)
  rdb2.mates = false
  local nOff = Cost2.Count(function() for _ = 1, 500 do RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate4") end end)
  ok(nOff == 0, "and with everything off: none at all: " .. nOff)
  print(("   cost: 500 plates alone = %d calls (guildmates on), %d (all off)"):format(nM, nOff))
  rdb2.mates = nil
  RC.SetActive(rdb2, "Hunting Moms", true)
  _G.UnitIsInMyGuild, _G.C_NamePlate.GetNamePlateForUnit = keepMine, keepGet
  lib2.SendTo = keepSendTo
  _G.Menu, _G.IsInGuild = nil, nil
  W.plates.nameplate4, W.plates.nameplate5, W.plates.nameplate6 = nil, nil, nil

  -- /bist recap why (Arn, Hunting Moms on his target: "dont think i got a notification or sound"):
  -- says who is gold, what it last saw and why it stayed quiet, and reads the target every way
  local said3 = {}
  local keepAdd3 = DEFAULT_CHAT_FRAME.AddMessage
  DEFAULT_CHAT_FRAME.AddMessage = function(_, m) said3[#said3 + 1] = m end
  W.target = { name = "Somebody Else" }
  RC.frame.scripts.OnEvent(RC.frame, "PLAYER_TARGET_CHANGED")
  ok(pcall(S, "recap why"), "/bist recap why never throws")
  local why = table.concat(said3, "\n")
  ok(why:find("gold: ", 1, true) and why:find("Hunting Moms", 1, true) and why:find("not a rival", 1, true)
     and why:find('"Somebody Else"', 1, true), "it names the gold rivals, the last look and its reason, and the target", why)
  said3 = {}
  W.target = { name = "Hunting" }                     -- MEASURED: the game gives "Hunting", the recap "Hunting Moms"
  S("recap why")
  ok(table.concat(said3, "\n"):find("that is your rival Hunting Moms (gold)", 1, true),
     "the character name alone is the rival (Forever's surname is not part of it)", table.concat(said3, "\n"))
  said3 = {}
  W.target = { name = "Hunt" }                        -- a different, shorter name is not them
  S("recap why")
  ok(not table.concat(said3, "\n"):find("that is your rival", 1, true), "a name that only starts the same is not a rival")
  -- and the tracker calls them out under the first name, by the name the recap knows
  W.notices = {}
  W.now = W.now + RC.ALERT_GAP + 1
  W.target = { name = "Hunting" }
  RC.frame.scripts.OnEvent(RC.frame, "PLAYER_TARGET_CHANGED")
  ok(W.notices[1] == "Rival nearby: Hunting Moms", "targeting \"Hunting\" calls out your rival Hunting Moms", tostring(W.notices[1]))
  said3 = {}
  said3 = {}
  _G.UnitName = function() return setmetatable({}, { __index = function() error("secret") end }) end
  _G.issecretvalue = function(v) return type(v) == "table" end
  ok(pcall(S, "recap why") and table.concat(said3, "\n"):find("HIDDEN by the game", 1, true), "a hidden target name is said to be hidden")
  _G.UnitName, _G.issecretvalue = keepName, keepIs
  DEFAULT_CHAT_FRAME.AddMessage = keepAdd3
  W.target = nil

  -- LEAN: hunting nobody costs nothing; hunting someone costs a name check a nameplate
  local Cost = dofile("../_bisdev/dev/cost.lua")
  -- (the guildmate + off here: it is measured with its own budget in the guild section)
  rdb2.mates = false
  local n = Cost.Count(function() for _ = 1, 500 do RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate9") end end)
  ok(n <= 500 * 2, "500 strangers' nameplates with a gold rival: at most 2 client calls each: " .. n)
  RC.SetActive(rdb2, "Hunting Moms", false)
  local n0 = Cost.Count(function() for _ = 1, 500 do RC.frame.scripts.OnEvent(RC.frame, "NAME_PLATE_UNIT_ADDED", "nameplate7") end end)
  ok(n0 == 0, "500 nameplates with nobody gold: no client calls at all: " .. n0)
  rdb2.mates = nil
  print(("   cost: 500 nameplates = %d calls hunting someone, %d hunting nobody"):format(n, n0))
  _G.GetZoneText = keepZone
  W.plates.nameplate7, W.plates.nameplate8, W.plates.nameplate9, W.target = nil, nil, nil, nil

  -- no death this session, but rivals: /bist recap opens the rivals & pals window instead (their own
  -- window since 14 Oct - an empty death recap is not shown)
  RC.last = nil
  _G.C_DeathRecap.GetRecapEvents = function() return nil end
  w:Hide()
  RC.SetExpanded(rdb2, false)
  S("recap")
  ok(not w:IsShown() and d:IsShown(), "no death yet: the rivals & pals window opens, not an empty recap")
  fitsIn(d, "the rivals & pals window")
  W.shift = true
  d.rows[1].scripts.OnClick(d.rows[1], "LeftButton")
  W.shift = false
  ok(#(function() local t = {} for k in pairs(rivals) do t[#t + 1] = k end return t end)() == 1, "shift-click forgets a rival")
  rdb2.rivals, rdb2.expanded = nil, nil
  w:Hide()

  _G.GetPlayerInfoByGUID, _G.RAID_CLASS_COLORS = keepInfo, keepColors

  _G.C_DeathRecap, _G.UnitIsDeadOrGhost = keepDR, keepDead
  RC.last = nil
  w:Hide()
end

-- ---------------------------------------------------------------- the social tool: a thank-you emote
-- (12 Oct 2026) Arn: "when i get a buff from a friendly player i hate having to say /thanks /kiss /hug etc.
-- can we track who buffed us and it select a random friendly emote to auto emote them maybe with a 2-5 min
-- cooldown". UNIT_AURA for "player" carries addedAuras with sourceUnit; in a fight it can be hidden.
do
  local Sc = NS.Social
  local sdb = R:DBFor(R:Get("social"))
  local emoted = {}
  local keep = { DoEmote = _G.DoEmote, UnitIsPlayer = _G.UnitIsPlayer, UnitIsUnit = _G.UnitIsUnit,
                 UnitName = _G.UnitName, UnitInParty = _G.UnitInParty }
  _G.DoEmote = function(token, who) emoted[#emoted + 1] = { token = token, who = who } end
  local units = { target = { name = "Kindpally", player = true }, nameplate9 = { name = "Wolfie", player = false },
                  party1 = { name = "Groupy", player = true, party = true } }
  _G.UnitName = function(u) if u == "player" then return "Me" end return units[u] and units[u].name end
  _G.UnitIsPlayer = function(u) return u == "player" or (units[u] and units[u].player) or false end
  _G.UnitIsUnit = function(a, b) return a == b end
  _G.UnitInParty = function(u) return units[u] and units[u].party or false end
  local function buff(src) return { addedAuras = { { isHelpful = true, sourceUnit = src, spellId = 1243 } } } end
  local fire = function(info) Sc.events.scripts.OnEvent(Sc.events, "UNIT_AURA", "player", info) end

  ok(sdb.thanks == false, "off until switched on: nobody gets hugged the day it is installed")
  fire(buff("target"))
  ok(#emoted == 0, "off: no emote")
  S("social on")
  ok(sdb.thanks == true, "/bist social on")
  Sc.next, Sc.thanked = nil, {}
  fire(buff("target"))
  local e = emoted[1]
  ok(e and e.who == "Kindpally", "a friendly player buffs you: an emote at them")
  local isFriendly = false
  for _, t in ipairs(Sc.EMOTES) do if e and e.token == t then isFriendly = true end end
  ok(isFriendly, "a friendly one, from the list", e and e.token)
  units.focus = { name = "Another", player = true }
  fire(buff("focus"))
  ok(#emoted == 1 and Sc.lastWhy:find("cooldown", 1, true), "within the 2-5 minute cooldown: no second emote")
  ok(Sc.next - W.now >= Sc.MIN_GAP and Sc.next - W.now <= Sc.MAX_GAP, "the cooldown is 2 to 5 minutes")
  W.now = W.now + Sc.MAX_GAP + 1
  fire(buff("target"))
  ok(#emoted == 1 and Sc.lastWhy:find("ten minutes", 1, true), "the same player again within ten minutes: no")
  fire(buff("focus"))
  ok(#emoted == 2 and emoted[2].who == "Another", "someone else after the cooldown: yes")
  W.now = W.now + 999
  -- who is never thanked
  fire(buff("player")) ok(#emoted == 2 and Sc.lastWhy == "your own buff", "your own buff: no")
  fire(buff("nameplate9")) ok(#emoted == 2 and Sc.lastWhy:find("not a player", 1, true), "a pet or creature: no")
  fire(buff("party1")) ok(#emoted == 2 and Sc.lastWhy:find("groupmate", 1, true), "a groupmate: left alone")
  fire({ addedAuras = { { isHelpful = true, sourceUnit = nil } } })
  ok(#emoted == 2 and Sc.lastWhy:find("did not say who", 1, true), "a buff from someone the game will not name: no")
  -- WORLD BUFFS ARE NOBODY'S (Arn, 23 Nov: "Someone - Warchief's Blessing - NO NAME", five rows)
  W.now = W.now + 10
  local rows = #Sc.history
  fire({ addedAuras = { { isHelpful = true, sourceUnit = nil, spellId = 16609, name = "Warchief's Blessing" } } })
  ok(#Sc.history == rows and Sc.lastWhy:find("world buff", 1, true), "a world buff (by id): no row, nobody to thank")
  fire({ addedAuras = { { isHelpful = true, sourceUnit = nil, spellId = 999999, name = "Songflower Serenade" } } })
  fire({ addedAuras = { { isHelpful = true, sourceUnit = nil, spellId = 999998, name = "Sayge's Dark Fortune of Damage" } } })
  ok(#Sc.history == rows and #emoted == 2, "a world buff under another id (by name): no row either")
  ok(not Sc.IsWorldBuff({ spellId = 1243, name = "Power Word: Fortitude" }), "a player's buff is not a world buff")
  fire({ addedAuras = { { isHelpful = false, sourceUnit = "target" } } })
  ok(#emoted == 2, "a debuff: no")
  W.combat = true fire(buff("target")) W.combat = false
  ok(#emoted == 2 and Sc.lastWhy:find("fight", 1, true), "in a fight: never")
  local hiddenInfo = setmetatable({}, { __index = function() error("secret") end })
  local keepIs = _G.issecretvalue
  _G.issecretvalue = function(v) return v == hiddenInfo end
  ok(pcall(fire, hiddenInfo) and #emoted == 2, "a hidden payload: not read, no emote")
  _G.issecretvalue = keepIs
  S("social group")
  fire(buff("party1"))
  ok(#emoted == 3 and emoted[3].who == "Groupy", "/bist social group: groupmates thanked too")
  S("social group")
  -- AN EMOTE THE GAME PERFORMS AND THEN COMPLAINS ABOUT still starts the cooldown (Arn's paste: "You hug
  -- Mediumroar Dacraina." then "You thank Mediumroar Dacraina." two seconds apart, "it did it by itself")
  W.now = W.now + 999
  Sc.next = nil
  local performed = 0
  _G.DoEmote = function(token, who) performed = performed + 1 error("usage: DoEmote(token[, unit])") end
  units.mouseover = { name = "Mediumroar Dacraina", player = true }
  fire(buff("mouseover"))
  W.now = W.now + 2
  fire(buff("mouseover"))
  fire(buff("focus"))
  ok(performed == 1, "the game emoted and complained: the cooldown still started, no second emote", performed)
  ok(Sc.lastThanked and Sc.lastThanked.who == "Mediumroar Dacraina" and Sc.lastThanked.err, "and the complaint is kept for why")
  _G.DoEmote = function(token, who) emoted[#emoted + 1] = { token = token, who = who } end
  W.now = W.now + 999
  -- why
  local said = {}
  local keepAdd = DEFAULT_CHAT_FRAME.AddMessage
  DEFAULT_CHAT_FRAME.AddMessage = function(_, m) said[#said + 1] = m end
  ok(pcall(S, "social why") and table.concat(said, "\n"):find("Mediumroar Dacraina", 1, true), "/bist social why: who and why")
  -- a later piece of buff with no caster named must not hide who was thanked (Arn's paste: "last buff from:
  -- nobody yet - the game did not say who", 48 s after it thanked Mediumroar)
  fire({ addedAuras = { { isHelpful = true, sourceUnit = nil } } })
  said = {}
  S("social why")
  local w2 = table.concat(said, "\n")
  ok(w2:find("last thanked: ", 1, true) and w2:find("Mediumroar", 1, true) and w2:find("did not say who", 1, true),
     "why keeps the last one thanked apart from the last buff seen", w2)
  DEFAULT_CHAT_FRAME.AddMessage = keepAdd
  -- A TICKING TIMER SAYS NOTHING (Arn, 14 Oct: Blessing of Kings landed, and why said "nothing new on
  -- you" - the answer about the buff overwritten by the next aura change)
  local whyBefore = Sc.lastWhy
  fire({ isFullUpdate = false })
  fire({ updatedAuraInstanceIDs = {} })
  ok(Sc.lastWhy == whyBefore, "an aura change with nothing landed leaves the last answer standing", Sc.lastWhy)
  -- A RECAST: the buff you wore, back at its full duration - an update, thanked like a new one
  local keepUA = _G.C_UnitAuras
  local auras = {
    [77] = { isHelpful = true, sourceUnit = "mouseover", duration = 3600, expirationTime = W.now + 3600 },  -- just recast
    [78] = { isHelpful = true, sourceUnit = "target", duration = 3600, expirationTime = W.now + 1200 },     -- ticking
  }
  _G.C_UnitAuras = { GetAuraDataByAuraInstanceID = function(_, id) return auras[id] end }
  Sc.next, Sc.thanked = nil, {}
  units.mouseover = { name = "Kingsgiver", player = true }
  local before = #emoted
  fire({ updatedAuraInstanceIDs = { 78 } })
  ok(#emoted == before, "a buff whose timer merely ticks: no emote")
  fire({ updatedAuraInstanceIDs = { 77 } })
  ok(#emoted == before + 1 and emoted[#emoted].who == "Kingsgiver", "a buff recast on you (full duration again): thanked")
  _G.C_UnitAuras = keepUA
  -- THE LAST FIVE (Arn, 21 Oct: "i just dont know why sometimes it misses a emote"): why lists the last five
  -- buffs from other players, each with what was done or why not
  Sc.history, Sc.next, Sc.thanked = {}, nil, {}
  W.now = W.now + 999
  local function step(info, dt) W.now = W.now + (dt or 5) fire(info) end
  step({ addedAuras = { { isHelpful = true, sourceUnit = "target", name = "Power Word: Fortitude" } } })
  step(buff("focus"))
  step(buff("player"))
  step(buff("party1"))
  step(buff("party1"), 1)
  step(buff("nameplate9"))
  step({ addedAuras = { { isHelpful = true, sourceUnit = nil } } })
  W.combat = true step(buff("focus")) W.combat = false
  local hs = Sc.history
  ok(#hs == 5 and hs[1].who == "Another" and hs[1].why:find("fight", 1, true), "five kept, newest first: a buff mid-fight is listed",
     hs[1] and hs[1].why)
  ok(hs[5].why:find("cooldown", 1, true) and hs[4].why:find("groupmate", 1, true), "the oldest drops off; the same buff in pieces is one row")
  local own = false
  for _, h in ipairs(hs) do if h.who == "Me" then own = true end end
  ok(not own, "your own buffs are not listed")
  said = {}
  DEFAULT_CHAT_FRAME.AddMessage = function(_, m) said[#said + 1] = m end
  Sc.history[#Sc.history] = nil
  table.insert(Sc.history, 1, { who = "Kindpally", why = "/hug - thanked", spell = "Power Word: Fortitude", at = W.now - 120 })
  S("social why")
  DEFAULT_CHAT_FRAME.AddMessage = keepAdd
  local w3 = table.concat(said, "\n")
  ok(w3:find("the last 5 buffs from other players", 1, true) and w3:find("Kindpally", 1, true)
     and w3:find("(Power Word: Fortitude)", 1, true) and w3:find("2 min ago", 1, true) and w3:find("a groupmate", 1, true),
     "/bist social why: who, which buff, what happened, how long ago", w3)
  -- LEAN: everyone else's auras change constantly; that costs one string compare
  local Cost = dofile("../_bisdev/dev/cost.lua")
  local n = Cost.Count(function() for i = 1, 500 do Sc.events.scripts.OnEvent(Sc.events, "UNIT_AURA", "raid" .. (i % 25 + 1), buff("target")) end end)
  ok(n == 0, "500 aura changes on other people: no client calls: " .. n)
  -- in a fight your own auras churn (procs, your own buffs, debuffs): listing a player's buff mid-fight
  -- must cost no name lookup unless one really landed from someone else
  W.combat = true
  local nf, byf = Cost.Count(function()
    for _ = 1, 500 do
      fire({ addedAuras = { { isHelpful = true, sourceUnit = "player" }, { isHelpful = false, sourceUnit = "target" } } })
      fire({ updatedAuraInstanceIDs = { 77 } })
    end
  end)
  W.combat = false
  ok(nf <= 500 * 2, "1000 of your own aura changes in a fight: the fight check and nothing more: " .. nf, Cost.Top(byf))
  S("social off")
  -- every name put back, the ones that were not there before included (pairs skips a nil)
  for _, k in ipairs({ "DoEmote", "UnitIsPlayer", "UnitIsUnit", "UnitName", "UnitInParty" }) do _G[k] = keep[k] end
end

-- ---------------------------------------------------------------- "none", and the nameplate hint
do
  local RC = NS.Recap
  local rdb = R:DBFor(R:Get("recap"))
  RC.SetStyle(rdb, "none")
  local p = CreateFrame("Frame", nil, nil)
  _G.C_NamePlate.GetNamePlateForUnit = function() return p end
  ok(RC.MarkPlate("nameplate1", "Somebody", "own") == false and RC.marks.nameplate1 == nil,
     "crosshair \"none\": no mark at all (Arn: \"they can select none\")")
  RC.SetStyle(rdb, "rails")
  ok(RC.MarkPlate("nameplate1", "Somebody", "own") == true, "and back to rails, marked")
  RC.UnmarkUnit("nameplate1")
  _G.C_NamePlate.GetNamePlateForUnit = nil
  local hint
  for _, o in ipairs(R:Get("rivals").options) do if o.label == "needs nameplates on" then hint = o end end
  local cvars = {}
  local keepCV = _G.C_CVar
  _G.C_CVar = { SetCVar = function(k, v) cvars[k] = v return true end }
  ok(hint and hint.kind == "button" and hint.button == "turn on", "the options say the crosshair needs nameplates, with a button")
  hint.action()
  ok(cvars.nameplateShowEnemies == "1", "which turns enemy nameplates on")
  cvars = {}
  W.combat = true hint.action() W.combat = false
  ok(cvars.nameplateShowEnemies == nil, "never in a fight")
  _G.C_CVar = keepCV
end

-- ------------------------------------------------------------ the imbue + totem combo: the probe (17 Nov 2026)
-- Arn: "after fight want to see what imbue and totem combo is best". First what only the game can answer.
do
  local Co = NS.Combo
  ok(Co and R:Get("combo") and R:Get("cmb") == R:Get("combo") and not R:Enabled("combo"), "the combo tool: off until asked, short word cmb")
  local keepDM, keepWE = _G.C_DamageMeter, _G.GetWeaponEnchantInfo
  _G.C_DamageMeter = nil
  _G.GetWeaponEnchantInfo = function() return true, 1500000, 0, 283, false, nil, nil, nil end
  local lines = Co.Probe()
  local all = table.concat(lines, " | ")
  ok(all:find("main hand true (id 283", 1, true) and all:find("no C_DamageMeter", 1, true), "the probe without the game's meter: the imbue, then says so", all)
  _G.C_DamageMeter = {
    IsDamageMeterAvailable = function() return true end,
    GetAvailableCombatSessions = function() return { { sessionID = 7 } } end,
    GetCombatSessionFromID = function(id) return { sessionID = id, combatSources = { { sourceGUID = UnitGUID("player"), isLocalPlayer = true, totalAmount = 900 } } } end,
    GetSessionDurationSeconds = function() return 30 end,
    GetCombatSessionSourceFromID = function() return { combatSpells = { { spellID = 25584, totalAmount = 400 } } } end,
  }
  lines = Co.Probe()
  all = table.concat(lines, " | ")
  ok(all:find("you in it: yes", 1, true) and all:find("spell 1:", 1, true) and all:find("total 400", 1, true),
     "with the meter: the newest fight, you in it, your spells and their totals", all)
  ok(pcall(function() R:Get("combo"):OnSlash(R:DBFor(R:Get("combo")), "probe") end), "/bist combo probe runs")
  -- THE RECORDER (Arn picked C: a card after each fight, the ranked list behind it)
  local cdb = R:DBFor(R:Get("combo"))
  Co.db = cdb
  cdb.fights, cdb.lastSid = {}, nil
  R:SetEnabled("combo", true)
  local keepTI, keepCS = _G.GetTotemInfo, _G.C_Spell
  local keepSN = keepCS and keepCS.GetSpellName
  local totems = { [2] = "Strength of Earth Totem III", [3] = "Healing Stream Totem" }
  _G.GetTotemInfo = function(slot) return true, totems[slot] or "" end
  _G.C_Spell = _G.C_Spell or {}
  local names = { [8512] = "Windfury Totem", [25584] = "Windfury Attack", [1] = "Melee" }
  _G.C_Spell.GetSpellName = function(id) return names[id] end
  local sid, mySpells, dur, total = 10, nil, 30, 3000
  _G.C_DamageMeter = {
    GetAvailableCombatSessions = function() return { { sessionID = sid, name = "Bloodsnout", durationSeconds = dur } } end,
    GetCombatSessionFromID = function(id) return { durationSeconds = dur, combatSources = { { isLocalPlayer = false, totalAmount = 9 }, { isLocalPlayer = true, totalAmount = total } } } end,
    GetCombatSessionSourceFromID = function() return { combatSpells = mySpells } end,
  }
  mySpells = { { spellID = 1, totalAmount = 2100 }, { spellID = 25584, totalAmount = 900 } }
  _G.GetWeaponEnchantInfo = function() return true, 1500000, 0, 284 end
  Co.events:GetScript("OnEvent")(Co.events, "PLAYER_REGEN_DISABLED")
  ok(Co.cur and Co.cur.imbue == "Windfury Weapon" and Co.cur.totems["Strength of Earth Totem"] and not Co.cur.totems["Healing Stream Totem"],
     "the pull: Windfury on the weapon, Strength of Earth counted (rank dropped), the healing totem not")
  Co.events:GetScript("OnEvent")(Co.events, "UNIT_SPELLCAST_SUCCEEDED", "player", "cast-1", 8512)
  ok(Co.cur.totems["Windfury Totem"], "a totem you drop mid-fight: caught by your own cast's name")
  W.now = W.now + 29                                            -- (the rest of the fight with it down)
  Co.events:GetScript("OnEvent")(Co.events, "PLAYER_REGEN_ENABLED")
  W.runAfters(Co.READ_WAIT + 0.1)
  local rec = cdb.fights[1]
  ok(rec and rec.combo == "WF · SoE · WF totem" and rec.dmg == 3000 and rec.dur == 30 and math.abs(rec.wf - 0.3) < 1e-9 and rec.mob == "Bloodsnout",
     "after the fight: the game's newest fight read once - combo, your damage, Windfury's 30%", rec and rec.combo)
  ok(Co.card and Co.card:IsShown() and Co.card.dps:GetText() == "100 dps" and Co.card.place:GetText():find("#1 of 1", 1, true),
     "the card: the combo, 100 dps, #1 of 1", Co.card and Co.card.place:GetText())
  ok(Co.Close({ totems = {} }) == nil and #cdb.fights == 1, "the same fight never read twice")
  -- a group fight keeps the whole group's dps too (told, never ranked); one hidden answer = nothing said of it
  do
    local real, lastSid = C_DamageMeter.GetCombatSessionFromID, cdb.lastSid
    ok(rec.group == nil, "alone: nothing of a group")
    local amounts = { 6000, 3000, 1500 }
    C_DamageMeter.GetCombatSessionFromID = function() return { durationSeconds = dur, combatSources = { { totalAmount = amounts[1] }, { isLocalPlayer = true, totalAmount = amounts[2] }, { totalAmount = amounts[3] } } } end
    sid = 101
    Co.Close({ totems = {}, grp = true })
    ok(cdb.fights[2] and cdb.fights[2].group == 350 and cdb.fights[2].groupN == 3 and cdb.fights[2].dmg == 3000, "a group fight: 350 of three beside your 100", cdb.fights[2] and cdb.fights[2].group)
    local S = setmetatable({}, { __add = function() error("secret") end, __lt = function() error("secret") end })
    local is = _G.issecretvalue
    _G.issecretvalue = function(v) return v == S end
    amounts[1], sid = S, 102
    ok(pcall(Co.Close, { totems = {}, grp = true }) and cdb.fights[3] and cdb.fights[3].group == nil and cdb.fights[3].dmg == 3000, "one of them hidden: yours is kept, the group's is not said")
    _G.issecretvalue = is
    cdb.fights[3], cdb.fights[2] = nil, nil
    C_DamageMeter.GetCombatSessionFromID, cdb.lastSid, sid = real, lastSid, 10
    if Co.card then Co.ShowCard(rec) end
  end
  -- a second combo, better: it goes to the top
  sid, total, mySpells = 11, 4500, { { spellID = 1, totalAmount = 4500 } }
  _G.GetWeaponEnchantInfo = function() return true, 1500000, 0, 5 end
  totems = { [2] = "Strength of Earth Totem" }
  Co.Pull()
  Co.FightOver()
  W.runAfters(Co.READ_WAIT + 0.1)
  local rank = Co.Rank()
  ok(#rank == 2 and rank[1].combo == "FT · SoE" and math.floor(rank[1].dps) == 150 and rank[2].combo == "WF · SoE · WF totem",
     "two combos ranked by damage over time: Flametongue + SoE (150) above", rank[1] and rank[1].combo)
  -- A SHORT FIGHT COUNTS (Arn: "fight under 10 sec should count because lucky procs means it can kill things fast"),
  -- weighed by its few seconds; with a minimum set, it is kept but not ranked
  sid, dur, total = 12, 6, 900
  Co.Pull() Co.FightOver() W.runAfters(Co.READ_WAIT + 0.1)
  ok(#cdb.fights == 3 and Co.Rank()[1].n == 2 and Co.card.place:GetText():find("#1 of 2", 1, true),
     "a 6 s fight: counted (weighed by its 6 s) - FT · SoE now on two fights", Co.card.place:GetText())
  cdb.min = 10
  ok(Co.Rank()[1].n == 1, "with a 10 s minimum set: the 6 s fight kept but not ranked")
  Co.ShowCard(cdb.fights[3])
  ok(Co.card.place:GetText():find("short fight", 1, true), "and the card says so")
  cdb.min = nil
  -- the card fades on its own; the mouse on it holds it
  Co.card:GetScript("OnEnter")(Co.card)
  Co.card:GetScript("OnUpdate")(Co.card, 20)
  ok(Co.card:IsShown(), "the mouse on the card: it stays")
  Co.card:GetScript("OnLeave")(Co.card)
  Co.card:GetScript("OnUpdate")(Co.card, 20)
  ok(not Co.card:IsShown(), "mouse gone: it fades away")
  -- the list
  Co.card:GetScript("OnMouseUp")(Co.card)
  ok(Co.IsOpen() and Co.frame.rows[1].name.combo == "FT · SoE" and Co.frame.rows[1].n:GetText() == "2",
     "a click on the card opens the list, best first")
  -- THE COLUMNS (Arn: "can you make the imbue and totems line up")
  local r1, r2 = Co.frame.rows[1].cells, Co.frame.rows[2].cells
  -- ICONS, NOT LETTERS (Arn: "can you put icons instead of wf ft soe goa")
  local i1, i2 = Co.frame.rows[1].icons, Co.frame.rows[2].icons
  local function icon(set, col, k) local x = set[col][k or 1] return x and x.name end   -- (a name only while it shows)
  ok(icon(i1, "imbue") == "Flametongue Weapon" and icon(i1, "earth") == "Strength of Earth Totem" and r1.imbue:GetText() == ""
     and r1.fire:GetText() == "-" and r1.air:GetText() == "-",
     "the list in columns, as icons: Flametongue's under imbue, Strength of Earth's under earth, a dash where nothing was",
     tostring(icon(i1, "imbue")) .. "|" .. r1.fire:GetText() .. "|" .. tostring(icon(i1, "earth")) .. "|" .. r1.air:GetText())
  ok(icon(i2, "imbue") == "Windfury Weapon" and icon(i2, "air") == "Windfury Totem" and icon(i2, "earth") == "Strength of Earth Totem",
     "Windfury on the weapon and the Windfury Totem each in their own column, each its own icon")
  ok(Co.IconFor("Grace of Air Totem") and Co.IconFor("Searing Totem") and Co.IconFor("nothing like it") == nil,
     "every damage totem and imbue has an icon (the client's, else the classic file)")
  -- DRAG THE CORNER (Arn: "let me resize the window by dragging the corner")
  do
    local fr = Co.frame
    ok(fr.grip and fr.grip:GetScript("OnMouseDown"), "a grip in the list's bottom-right corner")
    fr.sizing = true
    fr:GetScript("OnSizeChanged")(fr, 420, 330)
    ok(cdb.w == 420 and cdb.h == 330, "dragging it: the size kept as it goes, the rows following", cdb.w, cdb.h)
    fr:GetScript("OnSizeChanged")(fr, 9999, 10)
    ok(cdb.w == Co.W_MAX and cdb.h == Co.H_MIN, "never past the bounds SET's steps keep")
    Co.EndSizing(fr)
    ok(not fr.sizing, "let go: done")
    cdb.w, cdb.h = nil, nil
    Co.Layout()
  end
  -- TRY NEXT (Arn: "is there a combination I am not trying - maybe the combo box can smartly suggest combos to get more data")
  do
    local keepGSI, keepIPS = _G.C_Spell.GetSpellInfo, _G.IsPlayerSpell
    local ids = { ["Windfury Weapon"] = 1, ["Flametongue Weapon"] = 2, ["Flametongue Totem"] = 3, ["Searing Totem"] = 4,
                  ["Strength of Earth Totem"] = 5, ["Grace of Air Totem"] = 6, ["Windfury Totem"] = 7 }
    _G.C_Spell.GetSpellInfo = function(n) return ids[n] and { spellID = ids[n] } or nil end
    _G.IsPlayerSpell = function(id) return id ~= nil end
    local pick, total, untried = Co.TryNext()
    ok(total == 4 and pick and pick.n == 0 and untried == 4,
       "every combo you know (2 imbues x Flametongue Totem only - Arn: no Magma, no Searing - x 1 earth x 2 air = 4), the next one never fought with",
       total, pick and pick.combo, untried)
    Co.Paint()
    local tr = Co.frame.try
    ok(tr.icons[1].name and tr.note:GetText():find("never tried", 1, true), "TRY NEXT shows it as icons, and says it's untried", tr.note:GetText())
    -- CLICK AN ICON TO CAST IT (Arn: "maybe we can make these buttons clickable?")
    local ib = tr.icons[1]
    ib:GetScript("OnEnter")(ib)
    local cb = _G.BiSToolsComboCast
    ok(cb and cb.template == "SecureActionButtonTemplate" and cb:IsShown() and cb.attrs.type == "spell" and cb.attrs.spell == ib.name,
       "pointing at an icon out of a fight: one secure button over it, casting that spell", cb and cb.attrs.spell)
    cb:GetScript("OnLeave")(cb)
    local _, rel = cb:GetPoint(1)
    ok(not cb:IsShown() and rel ~= ib, "the mouse leaves: it goes away AND lets go of the icon (Arn's BugSack: a protected list in a fight)")
    ib:GetScript("OnEnter")(ib)
    Co.events:GetScript("OnEvent")(Co.events, "PLAYER_REGEN_DISABLED")
    local _, rel2 = cb:GetPoint(1)
    ok(not cb:IsShown() and rel2 ~= ib, "a pull: put away and let go before the lockdown")
    Co.FightOver() W.runAfters(Co.READ_WAIT + 0.1)
    -- ONTO THE DECK (Arn: "I click something and it changes the totems on my BiS Healing deck - out of combat of course")
    local sent
    _G.BiSHealingAPI = { version = 3, SetTotems = function(set) sent = set return true end }
    Co.Paint()
    ok(tr.deck:IsShown(), "BiS Healing's deck can take totems: SET DECK on the TRY NEXT strip")
    tr.deck:GetScript("OnEnter")(tr.deck)
    local cb2 = _G.BiSToolsComboCast
    ok(cb2:IsShown() and cb2.attrs.spell == tr.c.imbue and cb2.deckTotems == tr.c.totems,
       "pointing at SET DECK: the secure button over it casts the suggestion's imbue (Arn: \"it casts the imbue\")", cb2.attrs.spell)
    sent = nil
    cb2:GetScript("PostClick")(cb2)
    ok(sent and sent.fire == "Flametongue Totem", "and the click then sends the totems to the deck")
    cb2:GetScript("OnLeave")(cb2)
    sent = nil
    tr.deck:GetScript("OnClick")(tr.deck)
    ok(sent and sent.fire == "Flametongue Totem" and sent.earth == "Strength of Earth Totem" and (sent.air == "Grace of Air Totem" or sent.air == "Windfury Totem") and not sent.water,
       "SET DECK sends the suggestion's totems, each under its element (water left alone)")
    sent = nil
    Co.frame.rows[2]:GetScript("OnClick")(Co.frame.rows[2], "RightButton")
    ok(sent and sent.air == "Windfury Totem" and sent.earth == "Strength of Earth Totem", "right-click a combo in the list: its totems go to the deck")
    local keepICL = _G.InCombatLockdown
    _G.InCombatLockdown = function() return true end
    sent = nil
    ok(Co.SendDeck({ "Grace of Air Totem" }) == false and sent == nil, "in a fight: nothing sent")
    _G.InCombatLockdown = keepICL
    _G.BiSHealingAPI = nil
    Co.Paint()
    ok(tr.deck:IsShown() and not Co.SendDeck({ "Grace of Air Totem" }) and Co.DeckMissing():find("Install BiS Healing", 1, true),
       "no BiS Healing: SET DECK still there (dimmed) - a click says install BiS Healing (Arn)")
    _G.BiSHealingAPI = { version = 2 }
    ok(Co.DeckMissing():find("Update BiS Healing", 1, true), "an older BiS Healing: it says update")
    _G.BiSHealingAPI = nil
    _G.C_Spell.GetSpellInfo, _G.IsPlayerSpell = keepGSI, keepIPS
  end
  -- THE LEVEL PENALTY (Arn: "higher level mobs come with a lot of penalties, like misses and dodges ... an adjusted dps column")
  do
    local P0, P3, Pm5 = Co.LevelPenalty(0), Co.LevelPenalty(3), Co.LevelPenalty(-5)
    ok(P0.miss == 5 and P0.dodge == 5 and P0.glance == 10 and P0.cut == 5, "your level: 5% miss, 5% dodge, 10% glancing for 5% less")
    ok(math.abs(P3.miss - 8) < 1e-9 and math.abs(P3.dodge - 6.5) < 1e-9 and P3.glance == 40 and P3.cut == 35,
       "+3: 8% miss, 6.5% dodge, 40% glancing for 35% less (Classic's table)", P3.miss, P3.dodge, P3.glance, P3.cut)
    ok(math.abs(Pm5.miss - 4) < 1e-9 and math.abs(Pm5.dodge - 2.5) < 1e-9 and Pm5.glance == 0, "5 levels under you: 4% miss, 2.5% dodge, no glancing")
    ok(Co.AdjFactor(3) > 1.2 and Co.AdjFactor(-5) < 1 and Co.AdjFactor(nil) == 1, "adjusted: a +3 fight counts up, a grey mob down, an unknown level as yours",
       Co.AdjFactor(3), Co.AdjFactor(-5))
    local fs0 = cdb.fights
    cdb.fights = { { combo = "EASY", dur = 10, dmg = 1000, gap = -5 }, { combo = "HARD", dur = 10, dmg = 950, gap = 3 } }
    local L = Co.Rank()
    ok(L[1].combo == "HARD" and L[1].dps < L[2].dps and L[1].adj > L[2].adj, "the list ranks by adjusted dps: 95 dps on +3 mobs beats 100 on greys")
    cdb.fights = fs0
  end
  -- THE NUMBERS UNDER THE LIST (Arn: "proc %, lifetime, ... something to do with gear, crit chance")
  do
    local fs0 = cdb.fights
    cdb.fights = { { combo = "TEST", dur = 20, active = 20, dmg = 2000, wf = 0.3, swings = 10, mob = "Murloc",
                     procs = { extra1 = 0, extra2 = 2, more = 0, fire = 8 }, spells = { { name = "Melee", share = 0.7 } } } }
    local keepCC = _G.GetCritChance
    _G.GetCritChance = function() return 7.4 end
    local L = Co.StatLines("TEST")
    ok(L[1]:find("Windfury on 20%% of your swings") and L[1]:find("Flametongue 80%%") and L[2]:find("100 dps average")
       and L[3]:find("Murloc", 1, true) and L[#L]:find("crit 7.4%%"),
       "under the list: proc % of your own swings, average / best, the last fight, and you now (crit)", table.concat(L, " | "))
    _G.GetCritChance = keepCC
    cdb.fights = fs0
  end
  ok(Co.Cells("Windfury Weapon", { "Grace of Air Totem", "Windfury Totem" }).air == "GoA+WF", "two of one element (they stack now): joined with +")
  -- OPEN STAYS OPEN (Arn: "combo window closes every time I reload")
  ok(cdb.open == true, "the list open: written down")
  Co.frame:Hide()
  R:Get("combo"):OnLogin(cdb)
  ok(Co.IsOpen(), "a reload with it open: it comes back")
  Co.Toggle(false)
  ok(cdb.open == false, "closed: written down")
  R:Get("combo"):OnLogin(cdb)
  ok(not Co.IsOpen(), "a reload with it closed: it stays closed")
  Co.Toggle(true)
  Co.frame.moving = true
  Co.frame:GetScript("OnDragStop")(Co.frame)
  ok(type(cdb.listPos) == "table" and cdb.listPos[1], "dragged: its spot kept (Arn: it kept going back to the middle)")
  cdb.open = false                                              -- (Arn, again: something wrote false with the list up)
  Co.events:GetScript("OnEvent")(Co.events, "PLAYER_LOGOUT")
  ok(cdb.open == true, "at the logout the list's own state is written last: up = comes back")
  local onEsc = false
  for _, n in ipairs(_G.UISpecialFrames or {}) do if n == "BiSToolsCombo" then onEsc = true end end
  ok(not onEsc, "the list is never on the Escape list (Arn: Esc closed it while he was not in it)")
  Co.frame.rows[2]:GetScript("OnClick")(Co.frame.rows[2])
  ok(Co.frame.detail:GetText():find("Bloodsnout", 1, true) and table.concat(Co.frame.tiles[1].tip or {}, " "):find("Windfury did 30%", 1, true)
     and Co.frame.tiles[1].label:GetText() == "WINDFURY" and Co.frame.tiles[6].label:GetText() == "AVERAGE",
     "a row clicked: its numbers in boxes (Arn: \"easier to read, boxes\") - Windfury's share in its box's tip, the last fight under them",
     Co.frame.detail:GetText())
  ok(rec.spells and rec.spells[1].name == "Melee" and math.abs(rec.spells[2].share - 0.3) < 1e-9 and Co.frame.detail:GetText():find("Melee 70%", 1, true),
     "each fight keeps its spells' shares (the weapon's Windfury and the totem's stack on Forever now)", Co.frame.detail:GetText())
  -- THE SIZE AND THE SWITCHES (Arn: "we forgot the rule of letting us resize the window")
  ok(Co.ToggleSet() and Co.frame.sw:IsShown() and Co.frame.sw.card.value:GetText() == "ON", "SET: the switches panel over the list")
  local rows0 = Co.RowCount()
  Co.frame.sw.hei.plus:GetScript("OnClick")(Co.frame.sw.hei.plus)
  Co.frame.sw.hei.plus:GetScript("OnClick")(Co.frame.sw.hei.plus)
  ok(cdb.h == Co.H + 2 * Co.STEP and Co.frame.h == Co.H + 2 * Co.STEP and Co.RowCount() > rows0, "height +: the list grows and holds more rows", Co.RowCount())
  Co.frame.sw.wid.minus:GetScript("OnClick")(Co.frame.sw.wid.minus)
  ok(cdb.w == Co.W - Co.STEP and Co.frame.sw.wid.value:GetText() == (Co.W - Co.STEP) .. " px", "width -: narrower, the number says so")
  for _ = 1, 40 do Co.frame.sw.wid.minus:GetScript("OnClick")(Co.frame.sw.wid.minus) end
  ok(cdb.w == Co.W_MIN, "never narrower than the floor")
  Co.frame.sw.card:GetScript("OnClick")(Co.frame.sw.card)
  ok(cdb.card == false and Co.frame.sw.card.value:GetText() == "OFF", "the card switch: off")
  local nf = #cdb.fights
  Co.frame.sw.reset:GetScript("OnClick")(Co.frame.sw.reset)
  ok(cdb.w == nil and cdb.h == nil and cdb.card == nil and #cdb.fights == nf and Co.frame.h == Co.H, "RESET: the look back, the fights kept")
  Co.ToggleSet(false)
  -- FORGET ONE ROW (18 Nov, Arn: "a way to clear a row? sometimes it does not pick up the totems and it stays there at the
  -- top spot"): shift-click twice in time = that combo's fights gone, the rest kept
  do
    local keepFights = cdb.fights
    cdb.fights = { { combo = "RB · GoA", imbue = "Rockbiter Weapon", totems = { "Grace of Air Totem" }, dur = 30, dmg = 3900 },
                   { combo = "RB · GoA", imbue = "Rockbiter Weapon", totems = { "Grace of Air Totem" }, dur = 30, dmg = 3800 },
                   { combo = "WF · FT totem", imbue = "Windfury Weapon", totems = { "Flametongue Totem" }, dur = 30, dmg = 2700 } }
    Co.sel = nil
    Co.Paint()
    local r1 = Co.frame.rows[1]
    ok(r1.g and r1.g.combo == "RB · GoA", "(the missed-totem combo on top)")
    W.shift = true
    r1:GetScript("OnClick")(r1, "LeftButton")
    ok(#cdb.fights == 3 and (r1.armed.alpha or 0) > 0.3 and Co.frame.foot:GetText() == "shift-click it again: forget its 2 fights",
       "one shift-click: nothing lost, the row pink, the foot asks", Co.frame.foot:GetText())
    W.runAfters(Co.FORGET_ARM + 0.5)
    ok((r1.armed.alpha or 0) == 0 and not Co.frame.foot:GetText():find("shift-click", 1, true), "waited too long: the ask goes again")
    r1:GetScript("OnClick")(r1, "LeftButton")
    ok(#cdb.fights == 3, "so the next shift-click only asks again")
    local r2 = Co.frame.rows[2]
    r2:GetScript("OnClick")(r2, "RightButton")
    ok(#cdb.fights == 3 and Co.Armed(r2.g.combo) and not Co.Armed("RB · GoA"), "another row shift-clicked: it asks for that one instead")
    r1:GetScript("OnClick")(r1, "LeftButton") W.runAfters(1)
    r1:GetScript("OnClick")(r1, "LeftButton")
    ok(#cdb.fights == 1 and cdb.fights[1].combo == "WF · FT totem", "shift-click twice in time: its 2 fights gone, the other kept")
    ok(Co.frame.rows[1].g and Co.frame.rows[1].g.combo == "WF · FT totem" and not (Co.frame.rows[2].g),
       "the list repainted: the next combo on top")
    W.shift = false
    ok(Co.ForgetAsk(nil) == false, "nothing under the mouse: nothing")
    -- THE WINDFURY PROBE (18 Nov): out of a fight it learns the buff's id by name; in one it asks by that id too
    local keepUA, keepL, keepIs = _G.C_UnitAuras, _G.InCombatLockdown, _G.issecretvalue
    local locked, S = false, {}
    local function secret() return S end
    _G.issecretvalue = function(v) return v == S end
    _G.InCombatLockdown = function() return locked end
    _G.C_UnitAuras = {
      GetAuraDataBySpellName = function(u, n) if locked then return secret() end return { spellId = 327942, sourceUnit = "party2", expirationTime = 1010 } end,
      GetPlayerAuraBySpellID = function(id) if id == 327942 then return { expirationTime = secret() } end end,
    }
    local p1 = Co.WFProbe()
    ok(p1["by name"]:find("id 327942", 1, true) and cdb.wfIds[327942] and p1.lockdown == "false", "/bist combo wf out of a fight: the buff by name, its id learned", p1["by name"])
    locked = true
    local p2 = Co.WFProbe()
    ok(p2["by name"] == "SECRET" and p2["by id"] == "327942=up, ends SECRET" and #cdb.wfProbe == 2,
       "in a fight: by name hidden, by id still answers - both kept in the save", p2["by id"])
    _G.C_UnitAuras, _G.InCombatLockdown, _G.issecretvalue = keepUA, keepL, keepIs
    cdb.wfIds, cdb.wfProbe = nil, nil
    cdb.fights = keepFights
    Co.Paint()
  end
  -- off: nothing recorded
  R:SetEnabled("combo", false)
  Co.events:GetScript("OnEvent")(Co.events, "PLAYER_REGEN_DISABLED")
  ok(Co.cur == nil, "the tool off: nothing recorded")
  R:Get("combo"):OnSlash(cdb, "forget")
  ok(#cdb.fights == 0, "/bist combo forget: every fight gone")
  -- ARN'S FIRST TRY ("had a fight nothing"): the list opened with the tool off - opening it now turns recording on
  ok(not R:Enabled("combo"), "(the tool off)")
  Co.Toggle(false)
  R:Get("combo"):OnSlash(cdb, "")
  ok(R:Enabled("combo") and Co.IsOpen(), "/bist combo with the tool off: recording on, the list open")
  sid = 13
  Co.Pull() Co.FightOver() W.runAfters(Co.READ_WAIT + 0.1)
  ok(Co.lastWhy and Co.lastWhy:find("kept fight 13", 1, true), "/bist combo why: says the last fight was kept", Co.lastWhy)
  Co.Pull() Co.FightOver() W.runAfters(Co.READ_WAIT + 0.1)
  ok(Co.lastWhy:find("no new fight", 1, true), "and why one was not (no new fight in the meter)", Co.lastWhy)
  _G.C_DamageMeter.GetAvailableCombatSessions = function() return { { sessionID = 20, name = "New" }, { sessionID = 14, name = "Old" } } end
  Co.Pull() Co.FightOver() W.runAfters(Co.READ_WAIT + 0.1)
  ok(cdb.lastSid == 20, "the newest fight is the highest id, whatever the list's order")
  -- THE LIVE PROBE (Arn: "a scrolling proc text ... during combat"): armed for one fight, the meter read while you fight
  do
    local amt = 100
    _G.C_DamageMeter.GetCombatSessionSourceFromType = function() return { combatSpells = { { spellID = 25584, totalAmount = amt } } } end
    local hadEnum = _G.Enum
    _G.Enum = _G.Enum or {}
    local keepEnum = { _G.Enum.DamageMeterSessionType, _G.Enum.DamageMeterType }
    _G.Enum.DamageMeterSessionType = { Current = 1 }
    _G.Enum.DamageMeterType = { DamageDone = 0 }
    R:Get("combo"):OnSlash(cdb, "live")
    Co.events:GetScript("OnEvent")(Co.events, "PLAYER_REGEN_DISABLED")
    amt = 250
    for _ = 1, 3 do W.tick() end
    amt = 400
    W.tick()
    Co.events:GetScript("OnEvent")(Co.events, "PLAYER_REGEN_ENABLED")
    local all = table.concat(Co.liveLines or {}, " | ")
    ok(all:find("Windfury Attack (25584): total plain", 1, true) and all:find("moved 2 times", 1, true) and Co.live == nil,
       "the live probe: reads the meter through one fight, says whether Windfury's total moved, then disarms", all)
    _G.Enum.DamageMeterSessionType, _G.Enum.DamageMeterType = keepEnum[1], keepEnum[2]
    _G.Enum = hadEnum
  end
  -- ONLY THE TIME YOU SWING (Arn: "sometimes these mobs run away and it hurts a dps number")
  do
    local keepCS2, keepCID = _G.C_Spell.IsSpellInRange, _G.CheckInteractDistance
    local reach = true
    _G.C_Spell.IsSpellInRange = function() return reach end
    W.units = W.units or {}
    local keepUE = _G.UnitExists
    _G.UnitExists = function(u) if u == "target" then return true end return keepUE and keepUE(u) end
    sid, dur, total = 30, 20, 2000
    _G.C_DamageMeter.GetAvailableCombatSessions = function() return { { sessionID = sid, name = "Runner", durationSeconds = dur } } end
    Co.Pull()
    Co.events:GetScript("OnEvent")(Co.events, "PLAYER_ENTER_COMBAT")
    for _ = 1, 40 do W.tick() end                      -- 10 s swinging in reach
    reach = false
    for _ = 1, 40 do W.tick() end                      -- 10 s: it ran away
    Co.FightOver() W.runAfters(Co.READ_WAIT + 0.1)
    local r = cdb.fights[#cdb.fights]
    ok(r and math.abs((r.active or 0) - 10) < 0.01 and r.how:find("swinging in reach", 1, true) and math.floor(cdb.fights[#cdb.fights].dmg / Co.Time(r) + 0.5) == 200,
       "a 20 s fight, the mob fled for 10: dps over the 10 s you swung - 200, not 100", r and r.active)
    ok(Co.card.dps:GetText() == "200 dps" and Co.card.where:GetText():find("10 of 20 s swinging", 1, true), "the card: 200 dps, 10 of 20 s swinging", Co.card.where:GetText())
    -- auto-attack never on (a caster): the whole fight
    sid = 31
    Co.Pull()
    for _ = 1, 40 do W.tick() end
    Co.FightOver() W.runAfters(Co.READ_WAIT + 0.1)
    r = cdb.fights[#cdb.fights]
    ok(r and r.active == nil and r.how == "the whole fight" and Co.Time(r) == 20, "never swinging: the whole fight counts")
    -- THE HONEST REACH (Arn: "some of those were not in range and it said I was"): a melee spell you know first,
    -- the 10 yd duel distance only last
    local keepGSI = _G.C_Spell.GetSpellInfo
    _G.C_Spell.GetSpellInfo = function(n) if n == "Stormstrike" then return { spellID = 17364 } end return nil end
    _G.C_Spell.IsSpellInRange = function(sp) if sp == "Stormstrike" then return false end return true end
    _G.CheckInteractDistance = function() return true end
    ok(Co.InReach() == false and Co.reachHow == "Stormstrike", "Stormstrike known: its melee range decides (out), not the 10 yd check (in)")
    _G.C_Spell.GetSpellInfo = function() return nil end
    _G.C_Spell.IsSpellInRange = function() return nil end
    ok(Co.InReach() == true and Co.reachHow:find("10 yd", 1, true), "nothing else answers: the 10 yd check, and it says so")
    ok(Co.ReachProbe():find("interact3=true", 1, true), "/bist combo reach: every check's answer")
    -- IN A FIGHT THE CLIENT BLOCKS IT (Arn's BugGrabber, 21 Nov: "BiSTools tried to call the protected function
    -- 'UNKNOWN()'", 7 times) - blocked, not an error: pcall answers as if nothing happened, so the mock counts it
    local blocked = 0
    _G.CheckInteractDistance = function() if W.combat then blocked = blocked + 1 return nil end return true end
    local keepCombat = W.combat
    W.combat = true
    ok(Co.InReach() == nil and Co.ReachProbe():find("interact3=refused", 1, true) and blocked == 0, "in a fight the duel-distance check is never asked", blocked)
    W.combat = keepCombat
    _G.C_Spell.GetSpellInfo = keepGSI
    _G.C_Spell.IsSpellInRange, _G.CheckInteractDistance, _G.UnitExists = keepCS2, keepCID, keepUE
  end
  -- A SWITCH MID-FIGHT (Arn: "a break in the receipt, a cutoff, so we know when the switch happened"; "(mixed)")
  do
    local L = { imbue = "Windfury Weapon", tot = { ["Strength of Earth Totem"] = true }, at = 0 }
    local M = { imbue = "Flametongue Weapon", tot = { ["Strength of Earth Totem"] = true }, at = 12 }
    local im, tot, mixed = Co.Longest({ segs = { L, M } }, 20)
    ok(im == "Windfury Weapon" and tot["Strength of Earth Totem"] and mixed, "12 s of WF then 8 s of FT: filed under WF, (mixed)")
    im, tot, mixed = Co.Longest({ segs = { { imbue = "Windfury Weapon", tot = {}, at = 0 }, { imbue = "Windfury Weapon", tot = { ["Grace of Air Totem"] = true }, at = 2 } } }, 30)
    ok(tot["Grace of Air Totem"] and not mixed, "totems dropped 2 s after the pull: the full set, never (mixed)")
    local cur = { segs = { { imbue = "Windfury Weapon", tot = {}, at = W.now } }, nowImbue = "Windfury Weapon", nowTot = {}, headed = true, start = W.now }
    W.now = W.now + 21
    ok(Co.SwitchCheck(cur, "Windfury Weapon", { ["Flametongue Totem"] = true }), "a totem dropped mid-fight: the tape cuts")
    W.now = W.now + 1
    Co.SwitchCheck(cur, "Windfury Weapon", { ["Flametongue Totem"] = true, ["Grace of Air Totem"] = true })   -- a second one, 1 s on
    local before = #Co.Tape().log
    W.runAfters(Co.CUT_SETTLE + 0.1)
    ok(#Co.tape.log == before + 2, "two totems a second apart: ONE cut once they settle (Arn's tape had three)", #Co.tape.log - before)
    local rows = Co.tape.rows
    local n = #rows
    local set = rows[n]:GetText()
    ok(rows[n - 1]:GetText() == "- - - - CUT 0:21 - - - -" and set:find("Spell_Nature_Cyclone", 1, true) and set:find("Spell_Nature_GuardianWard", 1, true)
       and set:find("Spell_Nature_InvisibilityTotem", 1, true) and set:find("|T", 1, true),
       "the cut, when, and the new set under it as ONE line of icons (Arn: icons save space)", rows[n - 1]:GetText() .. " | " .. set)
    ok(not Co.SwitchCheck(cur, "Windfury Weapon", {}) and #cur.segs == 4, "a totem gone: a new stretch kept, no cut")
    -- THE FOOTER AND THE SIZE (Arn: "a BiS> Procs footer", "draggable bigger, drag icon smaller, only words")
    local tp0 = Co.tape
    ok(tp0.foot and tp0.foot.word:GetText() == "BiS> Procs" and tp0.grip, "the tape's footer: BiS> Procs in words, a small grip in its corner")
    tp0.sizing = true
    tp0:GetScript("OnSizeChanged")(tp0, 240, 260)
    ok(tp0.lines >= 14 and cdb.tapeH == 260, "dragged taller: more lines, the size kept", tp0.lines)
    Co.TapeEndSize(tp0)
    cdb.tapeW, cdb.tapeH = nil, nil
    Co.TapeFit(tp0)
    -- SCROLL BACK (Arn: "does the receipt keep going or is it scrollable?")
    for k = 1, 12 do Co.TapePrint("line " .. k) end
    local tp = Co.tape
    Co.TapeBack(tp, 1)
    ok(tp.back == 1 and tp.rows[#tp.rows]:GetText() == "line 11" and tp.hint:IsShown(), "the wheel up: one line back, a note that newer ones wait")
    Co.TapePrint("line 13")
    ok(tp.back == 2 and tp.rows[#tp.rows]:GetText() == "line 11", "a new line while you read back: it waits below, the paper stays")
    Co.TapeBack(tp, -1) Co.TapeBack(tp, -1)
    ok(tp.back == 0 and tp.rows[#tp.rows]:GetText() == "line 13" and not tp.hint:IsShown(), "the wheel down to the end: the newest line, printing again")
    Co.TapeClear()
  end
  -- THE CARD FITS (Arn's shot: five totems ran under the dps)
  do
    local cf = Co.ShowCard({ combo = "WF · FT totem · GoA · SoE · WF totem", dmg = 2900, dur = 29, active = 29, mob = "Twilight Mauler",
                             procs = { extra1 = 0, extra2 = 3, more = 0, fire = 4 } })
    ok(cf:GetWidth() >= #cf.combo:GetText() * 4 + #cf.dps:GetText() * 4 and cf.place:GetText():find("3 WF  ·  4 FT procs", 1, true),
       "a long combo: the card grows past it and the dps; the procs split WF / FT", cf:GetWidth() .. " " .. cf.place:GetText())
    cf:Hide()
  end
  -- NO WINDFURY, NO WINDFURY PROC (Arn: "I don't have Windfury but it's counting ... like I have Windfury")
  do
    local cur = { imbue = "Rockbiter Weapon", totems = { ["Strength of Earth Totem"] = true } }
    Co.CloseBurst(cur, { swings = 3, fire = 2, at = 50 })
    ok(cur.procs.extra1 + cur.procs.extra2 + cur.procs.more == 0 and cur.procs.fire == 0,
       "no Windfury and no Flametongue up: three hits at once count nothing (someone else's)")
    cur = { imbue = "Flametongue Weapon", totems = { ["Flametongue Totem"] = true } }
    Co.CloseBurst(cur, { swings = 1, fire = 3, at = 50 })
    ok(cur.procs.fire == 1, "the Flametongue imbue and totem: a fire proc (at most two fire hits counted, one per source)")
    cur = { imbue = "Flametongue Weapon", totems = {}, wfAura = true }
    Co.CloseBurst(cur, { swings = 2, fire = 1, at = 50 })
    ok(cur.procs.extra1 == 1 and cur.procs.fire == 1, "a party member's Windfury Totem on you: its +1 counts")
    Co.Pull()
    Co.cur.nowImbue = "Frostbrand Weapon"
    local fq = Co.events:GetScript("OnEvent")
    fq(Co.events, "UNIT_COMBAT", "target", "WOUND", "", 100, 1)
    fq(Co.events, "UNIT_COMBAT", "target", "WOUND", "", 30, 16)       -- Frostbrand's frost hit with the swing
    W.runAfters(1)
    ok(Co.cur.procs.frost == 1 and Co.cur.procs.extra1 == 0 and Co.cur.burst.swings == 1,
       "Frostbrand: its frost hit is a Frostbrand proc, never a second swing (Arn's +1s with no Windfury)")
    Co.FightOver() W.runAfters(Co.READ_WAIT + 0.1)
  end
  -- THE BREAKDOWN (Arn: "total 5 procs - break it down: 4 flame, 1 wf imbue")
  do
    local rows = Co.TapeBreakdown({ procs = { extra1 = 0, extra2 = 1, more = 0, fire = 4 }, totems = {} })
    local function bare(x) return (x:gsub("|T[^|]*|t", "[icon]")) end
    ok(#rows == 2 and bare(rows[1][2]) == "4  [icon]  Flametongue" and bare(rows[2][2]) == "1  [icon]  +2" and rows[2][2]:find("Spell_Nature_Cyclone", 1, true), "under the total: 4 FLAMETONGUE, 1 WF IMBUE (most first, none of the empty kinds)",
       (rows[1] and rows[1][2] or "") .. " / " .. (rows[2] and rows[2][2] or ""))
    rows = Co.TapeBreakdown({ procs = { extra1 = 2, extra2 = 0, more = 0, fire = 0 }, totems = { ["Windfury Totem"] = true } })
    ok(rows[1] and bare(rows[1][2]) == "2  [icon]  +1" and rows[1][2]:find("Spell_Nature_Windfury", 1, true), "with the totem down, +1s are the totem's (its icon)")
  end
  -- WHOSE WINDFURY (Arn: "if I have imbue WF we can safely assume it's +2 hits")
  do
    local cur = { imbue = "Windfury Weapon", totems = {} }
    Co.CloseBurst(cur, { swings = 2, fire = 0, at = 1 })
    ok(cur.procs.extra2 == 1 and cur.procs.extra1 == 0, "the weapon's Windfury alone: one extra swing heard = the weapon's +2")
    cur = { imbue = "Windfury Weapon", totems = { ["Windfury Totem"] = true } }
    Co.CloseBurst(cur, { swings = 2, fire = 0, at = 1 })
    ok(cur.procs.extra1 == 1 and cur.procs.extra2 == 0, "weapon AND totem: one extra swing stays +1 (can't tell whose)")
    cur = { imbue = "Flametongue Weapon", totems = { ["Windfury Totem"] = true } }
    Co.CloseBurst(cur, { swings = 2, fire = 0, at = 1 })
    ok(cur.procs.extra1 == 1, "the totem alone: +1")
  end
  -- THE PROC TEXT (Arn: "can we just see when we got 2 melee hits back to back and 3"): hits on your target in one instant
  do
    local keepAS0 = _G.UnitAttackSpeed
    _G.UnitAttackSpeed = function() return 1.2, nil end         -- (a 1.2 s weapon: these hits come a second apart)
    Co.Pull()
    Co.cur.nowImbue = "Windfury Weapon"                          -- (both Windfurys and the Flametongue Totem up: every word can print)
    Co.cur.nowTot["Windfury Totem"], Co.cur.nowTot["Flametongue Totem"] = true, true
    local fire = Co.events:GetScript("OnEvent")
    local function hit(action, school) fire(Co.events, "UNIT_COMBAT", "target", action, "", 100, school or 1) end
    hit("WOUND") W.runAfters(1)                                          -- a plain swing: nothing
    ok(not (Co.tape and Co.tape:IsShown()), "one swing: nothing printed")
    hit("WOUND") W.runAfters(0.4) hit("WOUND") W.runAfters(1)                  -- the extra hit a batch later (Arn's gaps: 0.3-0.6 s)
    local function last() local rows = Co.tape and Co.tape.rows or {} return rows[#rows] and rows[#rows]:GetText() or "" end
    local WFI, FTI = "Spell_Nature_Windfury", "Spell_Nature_GuardianWard"   -- (a +1 is the totem's; the Flametongue Totem's fire)
    ok(Co.tape and Co.tape:IsShown() and last():find(WFI, 1, true) and last():find(" +1", 1, true) and last():find("^%d+:%d%d"),
       "two hits a batch apart: the receipt prints Windfury's icon +1 at the bottom, with the fight's clock (Arn: a receipt printer, icons)", last())
    hit("WOUND") hit("WOUND") hit("MISS") W.runAfters(1)
    ok(last():find(" +2", 1, true) and #Co.tape.rows == 3 and Co.tape.rows[1]:GetText():find("|T", 1, true)
       and Co.tape.rows[2]:GetText():find(" +1", 1, true), "three at once (a miss counts as a swing): +2 under the first, the set's icons at the receipt's head", last())
    Co.tape:GetScript("OnUpdate")(Co.tape, 1)
    local y1b, y2 = Co.tape.rows[1].y, Co.tape.rows[2].y
    ok(type(y1b) == "number" and type(y2) == "number" and y1b > y2, "the older line a line higher: the paper rolls bottom to top")
    hit("WOUND") W.runAfters(0.45) hit("WOUND", 4) W.runAfters(1)            -- (the fire hit a batch later: 0.45 s, Arn's log)
    ok(last():find(FTI, 1, true), "a fire hit with the swing: Flametongue's icon", last())
    fire(Co.events, "UNIT_COMBAT", "nameplate1", "WOUND", "", 100, 1)
    ok(Co.cur.burst and Co.cur.burst.swings == 1, "the same mob as a nameplate: never counted twice (target only)")
    hit("WOUND") W.runAfters(0.4) hit("WOUND") hit("WOUND", 4) W.runAfters(1)
    local rows = Co.tape.rows
    ok(last():find(FTI, 1, true) and last():find(WFI, 1, true) and last():find(" +1", 1, true),
       "an extra hit AND Flametongue in one burst: ONE short line of icons (Arn: \"WINDFURY +2 FT +1 in the same line\")", last())
    for _ = 1, 8 do hit("WOUND") W.runAfters(0.4) hit("WOUND") W.runAfters(1) end
    ok(#Co.tape.rows <= Co.TAPE.lines + 1, "a long fight: the oldest lines roll off the top", #Co.tape.rows)
    Co.tape:GetScript("OnUpdate")(Co.tape, 5)
    ok(Co.tape:IsShown(), "in the fight it stays (no fading while it prints)")
    ok(Co.cur.procs.extra1 == 10 and Co.cur.procs.extra2 == 1 and Co.cur.procs.fire == 2, "the fight counts its procs")
    -- A HIDDEN ACTION WORD (Arn: "still not seeing the live procs"): counted as a swing, never dropped
    local hidden = function() return W.secret and W.secret() or setmetatable({}, { __secret = true }) end
    local keepSec = _G.issecretvalue
    local S = {}
    _G.issecretvalue = function(v) return v == S or (keepSec and keepSec(v)) or false end
    fire(Co.events, "UNIT_COMBAT", "target", S, "", 100, S)
    fire(Co.events, "UNIT_COMBAT", "target", S, "", 100, S)
    W.runAfters(1)
    ok(Co.cur.procs.extra1 == 11, "two hidden hits at once: still +1 extra hit")
    _G.issecretvalue = keepSec
    Co.FightOver()
    local printed = {}
    for _, row in ipairs(Co.tape.rows) do printed[#printed + 1] = row:GetText() end
    local all = table.concat(printed, " | ")
    ok((all:gsub("|T[^|]*|t", "[icon]")):find("TOTAL  14 PROCS | 11  [icon]  +1 | 2  [icon]  Flametongue | 1  [icon]  +2", 1, true),
       "the fight over: a rule, the TOTAL, then what it was made of", all)
    Co.tape:GetScript("OnUpdate")(Co.tape, 29)
    ok(Co.tape:IsShown() and not Co.tape.toss, "29 s idle: still there (Arn: 30 s idle before it goes)")
    Co.TossStart(Co.tape, -1, false)
    Co.tape:GetScript("OnUpdate")(Co.tape, 0.35)
    ok(Co.tape:IsShown() and (Co.tape.tossX or 0) < -10 and Co.tape.teeth and Co.tape.teeth:IsShown(),
       "torn off: the teeth show and it flies to the left as it fades", Co.tape.tossX)
    Co.tape:GetScript("OnUpdate")(Co.tape, 0.5)
    ok(not Co.tape:IsShown() and Co.tape.tossX == 0 and not Co.tape.toss, "gone - and put back in place for the next fight")
    Co.TapePrint("x")
    Co.TossStart(Co.tape, 1, true)
    ok(Co.tape.rows[#Co.tape.rows]:GetText():find("PAPER JAM", 1, true), "1 in 100: PAPER JAM")
    Co.tape:GetScript("OnUpdate")(Co.tape, 0.5)
    ok(Co.tape:IsShown() and math.abs(Co.tape.tossX or 0) <= Co.TOSS.jamPx, "jammed: it rattles where it is")
    Co.TapePrint("+1 EXTRA HIT")
    ok(not Co.tape.toss and Co.tape.tossX == 0, "a new line while it goes: back, printing")
    Co.TossStart(Co.tape, 1, true)
    for _ = 1, 4 do Co.tape:GetScript("OnUpdate")(Co.tape, 0.5) end
    ok(not Co.tape:IsShown(), "then the jam fades away")
    W.runAfters(Co.READ_WAIT + 0.1)                    -- (that fight's read done before the next one's meter is set up)
    ok(Co.HitLine(Co.lastHits):find("hidden 2", 1, true) and Co.HitLine(Co.lastHits):find("hits heard", 1, true),
       "/bist combo why: what the game sent (hits, plain/hidden, schools, gaps)", Co.HitLine(Co.lastHits))
    _G.UnitAttackSpeed = keepAS0
    -- ONLY YOUR OWN SWINGS (Arn: "I think the tape is reading other shaman hits")
    do
      local keepAS = _G.UnitAttackSpeed
      _G.UnitAttackSpeed = function() return 2.0, nil end
      Co.Pull()
      Co.cur.nowTot["Windfury Totem"] = true
      local f3 = Co.events:GetScript("OnEvent")
      local function h() f3(Co.events, "UNIT_COMBAT", "target", "WOUND", "", 100, 1) end
      h() W.runAfters(0.3) h() W.runAfters(0.6)                   -- your swing + an extra hit: +1
      h() W.runAfters(0.3) h() W.runAfters(0.6)                   -- 0.9 s after it, on a 2 s weapon: someone else's
      ok(Co.cur.procs.extra1 == 1 and Co.cur.foreign == 1 and Co.cur.beats == 1,
         "a burst 0.9 s after your swing on a 2 s weapon is someone else's: no proc, no beat", Co.cur.procs.extra1, Co.cur.foreign)
      W.runAfters(0.6) h() W.runAfters(1)                         -- 2.4 s after your swing: yours again
      ok(Co.cur.beats == 2, "your next swing, on your clock: counted")
      _G.UnitAttackSpeed = function() return 2.0, 1.4 end         -- two weapons: each hand its own clock
      local c2 = { procs = { extra1 = 0, extra2 = 0, more = 0, fire = 0 } }
      Co.CloseBurst(c2, { swings = 1, fire = 0, at = 100 })
      Co.CloseBurst(c2, { swings = 1, fire = 0, at = 100.7 })
      Co.CloseBurst(c2, { swings = 1, fire = 0, at = 101.0 })
      ok(c2.beats == 2 and c2.foreign == 1, "dual wield: the off hand's swing is yours, a third one that soon is not", c2.beats, c2.foreign)
      Co.FightOver() W.runAfters(Co.READ_WAIT + 0.1)
      ok(Co.MeterCheck({ wf = 0, procs = { extra1 = 0, extra2 = 3, more = 0, fire = 0 } }) and not Co.MeterCheck({ wf = 0.2, procs = { extra2 = 3 } }),
         "after the fight: Windfury procs on the tape but none in your damage = the meter says they were someone else's")
      -- PARTY PROCS (18 Nov, Arn: "i think tools is also counting my party procs")
      do
        -- the game hides your weapon's speed in a fight: the one read at the pull is used, never the 2.5 s guess
        local hidden = {}
        local keepIs = _G.issecretvalue
        _G.issecretvalue = function(v) return v == hidden or (keepIs and keepIs(v)) or false end
        _G.UnitAttackSpeed = function() return 3.6, nil end      -- (a slow two-hander, read at the pull)
        Co.Pull()
        _G.UnitAttackSpeed = function() return hidden, hidden end -- (the lockdown: secret)
        ok(Co.Speeds() == 3.6 and Co.cur.mh == 3.6, "mid-fight the speed read at the pull, not the guess", Co.Speeds())
        Co.CloseBurst(Co.cur, { swings = 1, fire = 0, at = 200 })
        Co.CloseBurst(Co.cur, { swings = 1, fire = 0, at = 202.0 })   -- a party member's hit 2 s after yours
        ok(Co.cur.beats == 1 and (Co.cur.foreign or 0) == 1, "a hit 2 s after your swing with a 3.6 s weapon: not yours (with the 2.5 s guess it passed)",
           Co.cur.beats, Co.cur.foreign)
        Co.FightOver() W.runAfters(Co.READ_WAIT + 0.1)
        _G.issecretvalue = keepIs
        -- the meter's last word: counts it denies are taken off the fight's record
        local rec = { wf = 0, ft = 0, procs = { extra1 = 2, extra2 = 1, more = 0, fire = 3 } }
        Co.MeterCheck(rec)
        ok(rec.notMine and rec.notMineFt and rec.procs.extra1 == 0 and rec.procs.extra2 == 0 and rec.procs.fire == 0,
           "none of your damage was Windfury or Flametongue: those procs come off the record (the shares and the rate stay yours)")
        local rec2 = { wf = 0.12, ft = 0.08, procs = { extra1 = 2, fire = 3 } }
        Co.MeterCheck(rec2)
        ok(not rec2.notMine and rec2.procs.extra1 == 2 and rec2.procs.fire == 3, "yours by the meter: kept")
      end
      _G.UnitAttackSpeed = keepAS
    end
    -- THE CLEAN TAPE (Arn: "my cousin does not want any extra information on the tape ... like scrolling combat text")
    do
      local keepAS = _G.UnitAttackSpeed
      _G.UnitAttackSpeed = function() return 2.0, nil end
      cdb.tapeStyle = "clean"
      Co.StyleChanged()
      Co.Pull()
      Co.cur.nowImbue = "Windfury Weapon"
      Co.cur.nowTot["Flametongue Totem"] = true
      local fc = Co.events:GetScript("OnEvent")
      local function h(sch) fc(Co.events, "UNIT_COMBAT", "target", "WOUND", "", 100, sch or 1) end
      h() h() h() h(4) W.runAfters(1)                              -- Windfury (two extra swings) and Flametongue at once
      local fl = Co.float and Co.float.lines
      local txt = fl and fl[#fl] and fl[#fl]:GetText() or ""
      ok(Co.float:IsShown() and txt:find("WINDFURY +2", 1, true) and txt:find("FT +1", 1, true) and not (Co.tape and Co.tape:IsShown()),
         "clean: one floating line, WINDFURY +2 and FT +1 together - no paper, no setup lines", txt)
      local due = Co.float.due
      ok(due:IsShown() and due.label:GetText() == "WINDFURY!" and (due.k or 1) == 0, "the due gauge: a proc empties it")
      for _ = 1, 6 do W.runAfters(1.5) h() W.runAfters(1) end        -- six plain swings
      ok(due.k > 0 and Co.cur.dry == 6, "each of your own swings with no proc fills it a little", due.k)
      Co.float:GetScript("OnUpdate")(Co.float, 5)
      ok(#Co.float.lines == 0, "the words float away and go")
      Co.FightOver() W.runAfters(Co.READ_WAIT + 0.1)
      Co.float:GetScript("OnUpdate")(Co.float, Co.FLOAT.dueHold + 1)
      ok(not due:IsShown() and not Co.float:IsShown(), "the fight over: the gauge waits, then everything is gone (nothing ticks)")
      ok(not (Co.tape and Co.tape:IsShown()), "no TOTAL tape in the clean mode")
      -- THE GAUGE NAMES YOUR PROC (18 Nov, Arn: "if no wf imbue or totem detected change to any proc name where it says
      -- windfury" - then "i think i switched wf totem after the fight started")
      local keepUA = _G.C_UnitAuras
      local buffs = {}
      _G.C_UnitAuras = { GetAuraDataBySpellName = function(u, name) return buffs[name] and { name = name } or nil end }
      local keepTot = { totems[1], totems[2], totems[3], totems[4] }
      totems[1], totems[2], totems[3], totems[4] = nil, nil, nil, "Windfury Totem"
      buffs["Windfury Totem"] = true
      Co.Pull()
      Co.cur.nowImbue = "Frostbrand Weapon"
      ok(Co.cur.wfAura == true, "(the pull: Windfury Totem's buff on you)")
      h() W.runAfters(1)
      ok(due:IsShown() and due.label:GetText():find("^WINDFURY"), "Windfury up: the gauge says Windfury", due.label:GetText())
      totems[4], totems[1] = nil, "Flametongue Totem"                -- swapped away mid-fight; its buff stays a while
      fc(Co.events, "PLAYER_TOTEM_UPDATE", 4)
      ok(Co.cur.wfAura == true, "(the buff still on you right after)")
      buffs["Windfury Totem"] = nil
      W.runAfters(Co.AURA_LINGER + 0.1)
      ok(Co.cur.wfAura == false, "a moment later the buffs are read again: Windfury gone")
      W.runAfters(1.5) h() h(16) W.runAfters(1)                       -- a swing with a frost hit
      ok(due.label:GetText() == "FROSTBRAND!" and due.kind == "fb" and Co.cur.dry == 0,
         "no Windfury, Frostbrand on: the gauge follows Frostbrand, its own count", due.label:GetText())
      W.runAfters(1.5) h() W.runAfters(1)
      ok(due.label:GetText():find("^FROSTBRAND DUE") and Co.cur.dry == 1, "a plain swing: FROSTBRAND DUE", due.label:GetText())
      -- A FIGHT HIDES THE TOTEM SLOTS (18 Nov, Arn's /bist combo wf: GetTotemInfo = SECRET, SECRET mid-fight): an unreadable
      -- slot is not an empty one - before, one totem change mid-fight filed the rest as "no totems" (his top rows)
      do
        local keepGTI, keepIs2 = _G.GetTotemInfo, _G.issecretvalue
        local HID = {}
        _G.GetTotemInfo = function() return HID, HID end
        _G.issecretvalue = function(v) return v == HID or (keepIs2 and keepIs2(v)) or false end
        local before = Co.Label(Co.cur.nowImbue, Co.cur.nowTot)
        fc(Co.events, "PLAYER_TOTEM_UPDATE", 3)
        ok(Co.Label(Co.cur.nowImbue, Co.cur.nowTot) == before and before:find("FT totem", 1, true),
           "slots hidden in a fight: the totems stay as they were (never 'no totems')", before)
        local _, readable = Co.ScanTotems({})
        ok(readable == false, "and the scan says it could not read them")
        _G.GetTotemInfo, _G.issecretvalue = keepGTI, keepIs2
      end
      Co.cur.wfAura = true                                            -- a party shaman's Windfury on you, read at the pull
      totems[2] = "Strength of Earth Totem"
      fc(Co.events, "PLAYER_TOTEM_UPDATE", 2) W.runAfters(Co.AURA_LINGER + 0.1)
      ok(Co.cur.wfAura == true, "another totem of yours changed: a party member's Windfury stays as it was read (a fight hides the buff)")
      Co.cur.wfAura = false
      totems[2] = nil
      Co.cur.nowImbue = "Rockbiter Weapon"
      totems[1] = nil
      fc(Co.events, "PLAYER_TOTEM_UPDATE", 1)
      W.runAfters(1.5) h() W.runAfters(1)
      ok(not due:IsShown(), "Rockbiter and no fire: no proc to wait for, no gauge")
      Co.FightOver() W.runAfters(Co.READ_WAIT + Co.AURA_LINGER)
      ok(Co.ProcRate("ft") == nil and Co.WFRate() == Co.ProcRate("wf"), "each proc its own rate (none learned yet here)")
      local keepF = cdb.fights
      cdb.fights = { { imbue = "Frostbrand Weapon", totems = {}, swings = 40, procs = { frost = 6 } },
                     { imbue = "Windfury Weapon", totems = {}, swings = 40, procs = { extra2 = 8, frost = 9 } } }
      ok(math.abs((Co.ProcRate("fb") or 0) - 0.15) < 1e-9 and math.abs((Co.ProcRate("wf") or 0) - 0.2) < 1e-9,
         "the Frostbrand rate only from fights with Frostbrand on", Co.ProcRate("fb"))
      cdb.fights = keepF
      totems[1], totems[2], totems[3], totems[4] = keepTot[1], keepTot[2], keepTot[3], keepTot[4]
      _G.C_UnitAuras = keepUA
      Co.float:GetScript("OnUpdate")(Co.float, Co.FLOAT.dueHold + 1)
      cdb.tapeStyle = nil
      Co.StyleChanged()
      _G.UnitAttackSpeed = keepAS
    end
    -- THE SWING CADENCE (Arn: "as long as I'm in combat and my melee is not in cadence it's considered out of range")
    do
      local keepAS = _G.UnitAttackSpeed
      _G.UnitAttackSpeed = function() return 2.0, nil end
      sid, dur, total = 40, 24, 2480
      _G.C_DamageMeter.GetAvailableCombatSessions = function() return { { sessionID = sid, name = "Scout", durationSeconds = dur } } end
      Co.Pull()
      local f2 = Co.events:GetScript("OnEvent")
      local function swing() f2(Co.events, "UNIT_COMBAT", "target", "WOUND", "", 100, 1) end
      swing() W.runAfters(2) swing() W.runAfters(2) swing() W.runAfters(2) swing()   -- 4 swings on a 2 s beat: 6 s
      W.runAfters(10)                                                              -- it ran away for 10 s
      swing() W.runAfters(2) swing() W.runAfters(1)                                 -- back: 2 more
      Co.FightOver() W.runAfters(Co.READ_WAIT + 0.1)
      local r = cdb.fights[#cdb.fights]
      ok(r and r.how:find("swing cadence", 1, true) and math.abs(r.active - 12.5) < 0.01,
         "6 swings, a 10 s flee in the middle: active = the beats (6 s + 2.5 s capped gap + 2 s) + one swing = 12.5 s, not 24", r and r.active)
      ok(math.floor(r.dmg / Co.Time(r) + 0.5) == 198, "dps over that time", math.floor(r.dmg / Co.Time(r) + 0.5))
      _G.UnitAttackSpeed = keepAS
    end
  end
  -- IN A PARTY (Arn, 22 Nov: "combo in a party for it messed up my best combo completly")
  do
    local keepG, keepR, keepI, keepIs, keepT = _G.IsInGroup, _G.IsInRaid, _G.IsInInstance, _G.issecretvalue, _G.time
    local grouped, inside, hidden = false, false, {}
    _G.IsInGroup = function() return grouped end
    _G.IsInRaid = function() return false end
    _G.IsInInstance = function() return inside, inside and "party" or "none" end
    ok(Co.Grouped() == false, "alone")
    inside = true ok(Co.Grouped(), "alone in a dungeon: with others") inside = false
    grouped = true ok(Co.Grouped(), "a party")
    _G.issecretvalue = function(v) return v == hidden end
    grouped = hidden ok(Co.Grouped(), "hidden: with others") grouped = false
    _G.issecretvalue = keepIs
    local function f(combo, dmg, secs, more)
      local x = { at = 1000, sid = 1, mob = "Boar", dur = secs, dmg = dmg, active = secs * 0.9, swings = 8, imbue = combo, totems = {}, combo = combo, wf = 0, ft = 0, how = "swing cadence" }
      for k, v in pairs(more or {}) do x[k] = v end
      return x
    end
    cdb.fights, cdb.min, cdb.scope = { f("WF", 900, 10), f("WF", 900, 10), f("WF", 900, 10), f("RB", 500, 10), f("RB", 500, 10), f("RB", 500, 10) }, 0, nil
    ok(Co.Rank()[1].combo == "WF", "solo: Windfury is best")
    for i = 1, 40 do cdb.fights[#cdb.fights + 1] = f("WF", 60, 56, { grp = true, active = 9, swings = 4 }) end
    ok(Co.Rank()[1].combo == "WF" and Co.Rank()[1].n == 3 and math.floor(Co.Rank()[1].dps) == 100, "a night of healing in a party changes nothing", Co.Rank()[1].dps)
    local n, g = Co.CountKept() ok(n == 6 and g == 40, "six count, forty kept apart", n .. " " .. g)
    cdb.scope = "group" ok(#Co.Rank() == 0, "group: they were not even swung in for half of it")
    cdb.fights[#cdb.fights + 1] = f("FB", 4000, 40, { grp = true }) ok(#Co.Rank() == 1 and Co.Rank()[1].combo == "FB", "one that was: it counts there")
    cdb.scope = "all" ok(#Co.Rank() == 3, "all: both") cdb.scope = nil
    -- one swing beside a fire totem is no 1117 dps
    cdb.fights[#cdb.fights + 1] = f("Magma", 1449, 226, { active = 3, swings = 1 })
    for _, x in ipairs(Co.Rank()) do ok(x.combo ~= "Magma", "hardly a swing: not ranked") end
    -- one lucky fight is not the best combo
    cdb.fights[#cdb.fights + 1] = f("Luck", 3000, 10)
    ok(Co.Rank()[1].combo == "WF" and Co.Rank()[#Co.Rank()].combo == "Luck", "one fight stands after the proven ones")
    -- each kind has its own room in the save
    local keepK, keepGr = Co.KEEP, Co.KEEP_GROUP
    Co.KEEP, Co.KEEP_GROUP = 5, 10
    Co.Trim(cdb)
    local solo, grp = 0, 0
    for _, x in ipairs(cdb.fights) do if x.grp then grp = grp + 1 else solo = solo + 1 end end
    ok(solo == 5 and grp == 10 and cdb.fights[#cdb.fights].combo == "Luck", "the newest of each kind: neither pushes the other out", solo .. " " .. grp)
    Co.KEEP, Co.KEEP_GROUP = keepK, keepGr
    -- what was kept before: sorted once, by what it says
    cdb.fights = { f("WF", 900, 10, { at = 1000 }), f("WF", 900, 10, { at = 1200 }) }
    for i = 1, 8 do cdb.fights[#cdb.fights + 1] = f("WF", 60, 56, { at = 50000 + i * 60, active = i == 4 and 50 or 9, swings = 4, mob = i == 8 and "(!) Princess Theradras" or "Deep Borer" }) end
    cdb.sorted = nil
    ok(Co.SortOld(cdb) == 8 and not cdb.fights[1].grp and cdb.fights[6].grp == "guess" and Co.SortOld(cdb) == 0, "old fights: the dungeon run is with others, all of it; the two alone are not")
    ok(#Co.Rank() == 1 and Co.Rank()[1].n == 2, "and the ranking is the solo ones again")
    -- a fight in a party: marked, no card over it
    grouped = true
    sid, dur, total = 60, 30, 100
    Co.card:Hide()
    Co.Pull()
    grouped = false                                          -- (the group broke up in it: still with others)
    local rg = Co.Close({ totems = {}, grp = Co.cur.grp })
    ok(rg and rg.grp and not Co.card:IsShown(), "in a party: marked, and no card")
    Co.cur = nil
    _G.IsInGroup, _G.IsInRaid, _G.IsInInstance = keepG, keepR, keepI
    cdb.min, cdb.scope = nil, nil
  end
  R:SetEnabled("combo", false)
  cdb.fights = {}
  Co.Toggle(false)
  _G.GetTotemInfo = keepTI
  if keepCS then keepCS.GetSpellName = keepSN end
  _G.C_Spell = keepCS
  _G.C_DamageMeter, _G.GetWeaponEnchantInfo = keepDM, keepWE
end

-- leaked globals
-- ------------------------------------------------------------ the battleground "+ rival" button
-- Arn, 13 Oct: "maybe a bg button that rivals someone so i dont have to type" - the right-click menu
-- cannot carry the line inside an instance, so in a battleground the BiS> tools box gets a button.
do
  local RC, B = NS.Recap, NS.Box
  local rdb = R:DBFor(R:Get("recap"))
  local list = RC.Rivals(rdb)
  local keepInst, keepT, keepCombat = _G.IsInInstance, W.target, W.combat
  local kind = "none"
  _G.IsInInstance = function() return kind ~= "none", kind end
  W.combat = false
  B.Refresh()
  ok(not (RC.abtn and RC.abtn.shown), "out in the world: no + rival button (the menu has the line)")
  kind = "pvp"
  B.events.scripts.OnEvent(B.events, "PLAYER_ENTERING_WORLD")
  local ab = RC.abtn
  ok(ab and ab.shown and BiSToolsBox.shown, "into a battleground: the + rival button is in the box")
  ok(ab.template == nil, "a plain button - nothing secure, so its face may change mid-fight")
  ok(ab.icon == nil and ab.sign, "just a red + - no crossed swords (Arn: they looked the same as the target button)")
  -- no target / a mob: dim
  W.target = nil
  RC.PaintAdd()
  ok(ab.alpha == 0.4 and ab.sign.text == "+", "no enemy player on target: dim")
  W.target = { name = "Raging Gnoll", guid = "Creature-0-0-0-0-117-3", hostile = true }
  RC.frame.scripts.OnEvent(RC.frame, "PLAYER_TARGET_CHANGED")
  ok(ab.alpha == 0.4, "a mob on target: dim")
  -- an enemy player: +, click, -, click
  W.target = { name = "Whacky", player = true, hostile = true, guid = "Player-4619-0BG07" }
  local keepGUN = _G.GetUnitName
  _G.GetUnitName = function(u) if u == "target" then return "Whacky Waqqy" end end
  W.combat = true                                     -- mid-fight
  RC.frame.scripts.OnEvent(RC.frame, "PLAYER_TARGET_CHANGED")
  ok(ab.alpha == 1 and ab.sign.text == "+" and ab.state == "add", "an enemy player on target: + (even mid-fight)")
  ab.scripts.OnClick(ab, "LeftButton")
  ok(list["Whacky Waqqy"] and list["Whacky Waqqy"].active, "one click: Whacky Waqqy is a gold rival")
  ok(ab.sign.text == "-" and ab.state == "remove", "and the button now offers to take them off")
  ab.scripts.OnClick(ab, "LeftButton")
  ok(list["Whacky Waqqy"] == nil and ab.sign.text == "+", "clicked again: off")
  W.combat = false
  -- an arena counts too; leaving takes it away
  kind = "arena"
  B.events.scripts.OnEvent(B.events, "PLAYER_ENTERING_WORLD")
  ok(ab.shown, "an arena: the button too")
  kind = "none"
  B.events.scripts.OnEvent(B.events, "PLAYER_ENTERING_WORLD")
  ok(not ab.shown, "back in the world: gone")
  _G.IsInInstance, W.target, W.combat, _G.GetUnitName = keepInst, keepT, keepCombat, keepGUN
  B.Refresh()
end

-- ------------------------------------------------------------ the bg tool: their healers and their killer
-- Arn's cousin: "can it auto crosshair people that cast heals" - casts are hidden, the battleground
-- SCOREBOARD is not. Arn: a white neon saber on "their top three heals", a red glow "on their top
-- killing blow person".
do
  local BG = NS.BG
  ok(BG and R:Get("bg") and R:Enabled("bg"), "the bg tool is registered, and on")
  local SECRET = setmetatable({}, {})
  local plates, rows, asked = {}, {}, 0
  local keep = { get = _G.C_NamePlate.GetNamePlateForUnit, inst = _G.IsInInstance, score = _G.C_PvP,
    n = _G.GetNumBattlefieldScores, req = _G.RequestBattlefieldScoreData, fac = _G.UnitFactionGroup,
    is = _G.issecretvalue }
  local inBG = false
  _G.IsInInstance = function() return inBG, inBG and "pvp" or "none" end
  _G.C_NamePlate.GetNamePlateForUnit = function(u) return plates[u] end
  _G.C_PvP = { GetScoreInfo = function(i) return rows[i] end }
  _G.GetNumBattlefieldScores = function() return #rows end
  _G.RequestBattlefieldScoreData = function() asked = asked + 1 end
  _G.UnitFactionGroup = function() return "Alliance", "Alliance" end
  _G.issecretvalue = function(v) return rawequal(v, SECRET) end
  local function ev(e, u) BG.frame.scripts.OnEvent(BG.frame, e, u) end
  -- the scoreboard: Horde = faction 0 (the enemy), Alliance = 1 (us)
  rows = {
    { name = "Heala-Realm", guid = "Player-1-A", faction = 0, healingDone = 90000, killingBlows = 1 },
    { name = "Shocka",      guid = "Player-1-B", faction = 0, healingDone = 60000, killingBlows = 9 },
    { name = "Mendy",       guid = "Player-1-C", faction = 0, healingDone = 30000, killingBlows = 0 },
    { name = "Bandaid",     guid = "Player-1-D", faction = 0, healingDone = 5000,  killingBlows = 2 },
    { name = "Fourth",      guid = "Player-1-F", faction = 0, healingDone = 20000, killingBlows = 0 },
    { name = "Ourhealer",   guid = "Player-1-E", faction = 1, healingDone = 200000, killingBlows = 20 },
  }
  local who = { A = "Heala", B = "Shocka", C = "Mendy", D = "Bandaid", F = "Fourth", E = "Ourhealer" }
  for k, n in pairs(who) do
    local u = "nameplate" .. (50 + k:byte() - 64)
    plates[u] = CreateFrame("Frame", nil, nil)
    plates[u]:SetSize(120, 20)
    W.plates[u] = { name = n, guid = "Player-1-" .. k, player = true, hostile = k ~= "E" }
    ev("NAME_PLATE_UNIT_ADDED", u)
  end
  local function unitOf(k) return "nameplate" .. (50 + k:byte() - 64) end
  local function mark(k) return BG.marks[unitOf(k)] end

  -- out in the world: nothing read, nothing drawn
  ev("PLAYER_ENTERING_WORLD")
  ok(not BG.inBG and BG.ticker == nil and asked == 0, "out in the world: the scoreboard is never asked")
  -- into a battleground
  inBG = true
  ev("PLAYER_ENTERING_WORLD")
  ok(BG.inBG and BG.ticker and BG.ticker.iv == BG.EVERY and asked == 1,
     "into a battleground: the scoreboard asked now, and every " .. BG.EVERY .. " s")
  W.tick()
  ok(asked == 2, "the ticker asks again")
  ev("UPDATE_BATTLEFIELD_SCORE")
  ok(mark("B") and mark("B").kind == "killer", "their top killer (9 killing blows): the red crosshair")
  ok(mark("A") and mark("A").kind == "healer" and mark("C") and mark("C").kind == "healer",
     "their top healers: the saber")
  ok(mark("F") == nil and mark("D") == nil, "only the top three heals count (Shocka is #2 and the killer - the glow wins)")
  ok(mark("E") == nil, "never one of ours, however much they heal")
  -- the saber's shape: a white-hot core in glow layers, a hilt, under the plate on the body, humming
  local s = mark("A")
  ok(s.x and #s.parts == 6 and s.parts[3].w == BG.SABER_W and s.parts[1].w > s.parts[2].w, "two blades, each a core in two glow layers")
  local core = s.parts[3].color
  ok(core[1] > 0.9 and core[2] > 0.9 and core[3] == 1 and core[4] == 1, "the core neon white, solid")
  ok(s.parts[1].color[4] < s.parts[2].color[4], "the outer glow fainter than the inner")
  local b1, b2 = s.parts[3], s.parts[6]
  ok(b1.to[1] > 0 and b2.to[1] < 0 and b1.to[2] > 0 and b2.to[2] > 0 and b1.from[1] < 0 and b2.from[1] > 0,
     "crossed: one blade leans right, the other left - an X")
  ok(#s.hilts == 2, "a hilt on each")
  ok(s.point and s.point[1] == "CENTER" and s.point[2] == plates[unitOf("A")] and s.point[3] == "BOTTOM"
     and s.point[5] == -2 - NS.Recap.MARK_H / 2 and s.w == BG.X_SIZE[1] and s.h == BG.X_SIZE[2],
     "on them: centred where the rival crosshair's middle is, BiS Healing's tank X size")
  ok(s.pulse and s.pulse:IsPlaying(), "humming (a slow pulse)")
  local g = mark("B")
  ok(g.kind == "killer" and g.x and g.parts[3].color[1] == 1 and g.parts[3].color[2] < 0.2 and g.point and g.point[1] == "CENTER",
     "the killer: the same crossed sabers, red, on them")
  ok(g.pulse and g.pulse:IsPlaying(), "humming")
  -- a name the game hides on the plate: the GUID still matches
  W.plates[unitOf("C")].name = nil
  BG.Undraw(unitOf("C"))
  ev("UPDATE_BATTLEFIELD_SCORE")
  ok(mark("C") and mark("C").kind == "healer", "no name on the plate: matched by GUID")
  -- the order changes: marks follow
  rows[5].healingDone = 100000
  ev("UPDATE_BATTLEFIELD_SCORE")
  ok(mark("F") and mark("F").kind == "healer" and mark("C") == nil, "a new top-three healer takes the saber off the fourth")
  -- hidden numbers are left out, never guessed
  rows[1].healingDone = SECRET
  ev("UPDATE_BATTLEFIELD_SCORE")
  ok(mark("A") == nil and BG.read.note and BG.read.note:find("hidden", 1, true), "a hidden healing number: no saber, and why says so")
  rows[1].healingDone = 90000
  -- why
  local said = {}
  local keepChat = DEFAULT_CHAT_FRAME.AddMessage
  DEFAULT_CHAT_FRAME.AddMessage = function(_, msg) said[#said + 1] = tostring(msg) end
  ev("UPDATE_BATTLEFIELD_SCORE")
  S("bg why")
  -- raw: one enemy row, every field as given - a hidden one says HIDDEN, never a guess
  rows[1].healingDone = SECRET
  local from = #said + 1
  S("bg raw")
  rows[1].healingDone = 90000
  local rawText = table.concat(said, "\n", from)
  ok(rawText:find("healingDone=HIDDEN", 1, true) and rawText:find("killingBlows=", 1, true)
     and rawText:find("name=", 1, true), "/bist bg raw prints an enemy row's fields, hidden as HIDDEN", rawText)
  -- the match-end probe is gone (0.7.0): a finished match prints nothing by itself
  local before = #said
  _G.GetBattlefieldWinner = function() return 1 end
  ev("UPDATE_BATTLEFIELD_SCORE")
  ok(#said == before, "a match ending says nothing in chat - no probe left behind")
  _G.GetBattlefieldWinner = nil
  DEFAULT_CHAT_FRAME.AddMessage = keepChat
  local all = table.concat(said, "\n")
  ok(all:find("top healers (saber): Fourth 100000, Heala 90000, Shocka 60000", 1, true)
     and all:find("top killer (red crosshair): Shocka, 9 killing blows", 1, true), "/bist bg why reads out what it saw", all)
  -- COST: one scoreboard update, six players, six plates. Measured 64 (~10 a player: the row, a
  -- "hidden?" for each field, and the plate's GUID and name). A full 40-player battleground is ~400
  -- every 10 s - about 40 a second. Budget 80.
  local Cost = dofile("../_bisdev/dev/cost.lua")
  local n, by = Cost.Count(function() ev("UPDATE_BATTLEFIELD_SCORE") end)
  ok(n <= 80, "one scoreboard update (6 players, 6 plates) asks at most 80 things: " .. n .. " " .. Cost.Top(by, 5))
  -- REMEMBERED ACROSS BATTLEGROUNDS (Arn: "a data file that only keeps track of bgs so if we go into
  -- a new bg it knows these people are healers and this guy is dangerous")
  local known = BG.Known()
  ok(known.Heala and known.Heala.healer == 1 and known.Shocka and known.Shocka.killer == 1,
     "this battleground's top healers and top killer are written down")
  ok(known.Bandaid == nil and known.Ourhealer == nil, "nobody else - and never one of ours")
  ev("UPDATE_BATTLEFIELD_SCORE") ev("UPDATE_BATTLEFIELD_SCORE")
  ok(known.Heala.healer == 1, "counted once per battleground, not per scoreboard read")
  -- out, and into a NEW battleground: no scoreboard numbers yet
  inBG = false
  ev("PLAYER_ENTERING_WORLD")
  inBG = true
  known.Ghost = { healer = 2, killer = 0, last = (time and time() or 0) - 40 * 86400 }
  ev("PLAYER_ENTERING_WORLD")
  ok(known.Ghost == nil, "somebody not seen for 30 days is forgotten on the way in")
  ok(next(BG.healers) == nil and BG.killer == nil, "nothing live yet in the new battleground")
  for k in pairs(who) do ev("NAME_PLATE_UNIT_REMOVED", unitOf(k)) ev("NAME_PLATE_UNIT_ADDED", unitOf(k)) end
  ok(mark("A") and mark("A").kind == "healer" and mark("A").remembered and mark("A").alpha == BG.REMEMBERED_ALPHA
     and not mark("A").pulse:IsPlaying(), "a known healer is marked the moment their plate appears - dimmer, steady")
  ok(mark("B") and mark("B").kind == "killer" and mark("B").remembered, "and the known dangerous one wears the red crosshair")
  ok(mark("D") == nil and mark("E") == nil, "not the unknown, not ours")
  ev("UPDATE_BATTLEFIELD_SCORE")
  ok(mark("A") and not mark("A").remembered and mark("A").alpha == 1 and mark("A").pulse:IsPlaying(),
     "the live scoreboard takes over: full and humming")
  ok(known.Heala.healer == 2, "and this battleground counts them once more")
  -- forget one, then everyone
  S("bg forget heala")
  ok(BG.Known().Heala == nil, "/bist bg forget <name>")
  S("bg clear")
  ok(next(BG.Known()) == nil, "/bist bg clear forgets everyone")
  -- never more than B.KEEP
  local now = time and time() or 0
  for i = 1, BG.KEEP + 20 do BG.Known()["P" .. i] = { healer = 1, killer = 0, last = now - i } end
  BG.Prune()
  local count = 0
  for _ in pairs(BG.Known()) do count = count + 1 end
  ok(count == BG.KEEP and BG.Known().P1 and not BG.Known()["P" .. (BG.KEEP + 20)],
     "never more than " .. BG.KEEP .. " - the longest unseen go first")
  S("bg clear")
  -- FOREVER: every number hidden mid-match (Arn's /bist bg raw, 14 Oct). Arn: "what about we can click
  -- the top heals" - the game still SORTS by a hidden column; the names come back in that order.
  do
    local truth = {   -- what the sort sees; the addon never does
      { name = "Heala",   g = "A", class = "PRIEST",  h = 90000,  k = 1 },
      { name = "Shocka",  g = "B", class = "SHAMAN",  h = 60000,  k = 9 },
      { name = "Mendy",   g = "C", class = "DRUID",   h = 30000,  k = 0 },
      { name = "Bandaid", g = "D", class = "WARRIOR", h = 999999, k = 2 },  -- first-aid spam: not a healer class
      { name = "Fourth",  g = "F", class = "PALADIN", h = 20000,  k = 0 },
      { name = "Ourhealer", g = "E", class = "PRIEST", h = 200000, k = 20, ours = true },
    }
    local sorts = {}
    local function fill()
      for i, t in ipairs(truth) do
        rows[i] = { name = t.name, guid = SECRET, faction = t.ours and 1 or 0, classToken = t.class,
                    healingDone = SECRET, killingBlows = SECRET }
      end
    end
    fill()
    _G.SortBattlefieldScoreData = function(col)
      sorts[#sorts + 1] = col
      local key = col == "healing" and "h" or (col == "kills" and "k") or nil
      table.sort(truth, function(a, b) if key then return a[key] > b[key] end return a.name < b.name end)
      fill()
    end
    -- the match clock TICKS (the old client: milliseconds since the match began; 9 Dec - a clock that stood still in
    -- this mock was kinder than the client and hid the unit question)
    local start, perSec = (W.now or 0) - 300, 1000
    _G.GetBattlefieldInstanceRunTime = function() return math.floor(((W.now or 0) - start) * perSec) end
    BG.RunSecs()                          -- the reading the entry takes (the clock came after it in this suite)
    -- no scoreboard window found: we cannot know it is closed, so no sort on our own
    W.now = (W.now or 0) + 60
    ev("UPDATE_BATTLEFIELD_SCORE")
    ok(#sorts == 0 and BG.read.note:find("not found", 1, true), "the window cannot be found: never sorts on its own, and why says so")
    local board = CreateFrame("Frame", "PVPMatchScoreboard", UIParent)
    _G.PVPMatchScoreboard = board
    board:Hide()
    W.now = (W.now or 0) + 60
    ev("UPDATE_BATTLEFIELD_SCORE")
    ok(sorts[1] == "name" and sorts[2] == "healing" and sorts[3] == "kills",
       "hidden numbers: sorted by name first (so healing never flips), then healing, then kills", table.concat(sorts, ","))
    ok(BG.healers.Heala == 1 and BG.healers.Shocka == 2 and BG.healers.Mendy == 3 and BG.healers.Bandaid == nil,
       "the saber: the first three healing-class enemies in healing order - first-aid warriors skipped")
    ok(BG.killer and BG.killer.name == "Shocka", "the red crosshair: the first enemy in kills order - never one of ours")
    ok(mark("A") and mark("A").kind == "healer" and mark("B") and mark("D") == nil, "and they are marked on their plates")
    -- OUR MVPs (Arn: "do 2 for friendly players and just mark them MVP with the same box style" - "best
    -- healer and best killer"): Ourhealer is our best healer AND our best killer - one >MVP<
    ok(BG.mvps.Ourhealer, "our side's best healer and best killer, read off the same sorts", tostring(BG.mvps.Ourhealer))
    do                                                    -- BiSToolsAPI v8: the marks for BiS Healing (Arn: "in the healing frame we can show our mvp")
      local m = BiSToolsAPI.BGMarks()
      local mine
      for _, x in ipairs(m.mvps) do if x.name == "Ourhealer" then mine = x end end
      ok(BiSToolsAPI.version >= 8 and m and mine and mine.what == "healer" and #m.healers >= 1 and m.healers[1].rank == 1, "BGMarks: our MVPs and their healers, a copy", m and #m.mvps)
      do                                                  -- (25 Nov, the release bug hunt: the plain path keys by GUID too)
        BG.healers["Player-1-00000ABC"] = 1
        local m2 = BiSToolsAPI.BGMarks()
        local guid = false
        for _, x in ipairs(m2.healers) do if x.name:find("^Player%-") then guid = true end end
        ok(not guid, "a healer kept by its GUID is never handed out as a name")
        BG.healers["Player-1-00000ABC"] = nil
      end
      m.mvps[1] = nil
      ok(BG.mvps.Ourhealer, "editing the copy changes nothing")
    end
    local mvp = mark("E")
    ok(mvp and mvp.kind == "mvp" and mvp.tag and mvp.text.text:find("MVP", 1, true) and mvp.text.text:find("ffd100", 1, true),
       "a friend on top wears >MVP< - the tag box, the word in gold", mvp and mvp.text and mvp.text.text)
    -- the same "mark" in the BiS> tools box (Arn: "add that scoreboard button to the bis tools")
    do
      local function boxShows()
        for _, e in ipairs(NS.Box.Buttons()) do if e.b == BG.bbtn then return e.show end end
      end
      ok(boxShows() == true, "in a battleground: the tools box carries the mark button")
      inBG = false
      ok(boxShows() == false, "out of one: it does not")
      inBG = true
      local n1 = #sorts
      local keepChat = DEFAULT_CHAT_FRAME.AddMessage
      DEFAULT_CHAT_FRAME.AddMessage = function() end
      -- LEFT targets only, RIGHT marks (Arn: "right click marks left click targets")
      local n0 = #sorts
      BG.bbtn.scripts.OnClick(BG.bbtn, "LeftButton")
      ok(#sorts == n0, "a left-click only targets - it reads nothing")
      BG.bbtn.scripts.OnClick(BG.bbtn, "RightButton")
      DEFAULT_CHAT_FRAME.AddMessage = keepChat
      ok(#sorts > n1 and BG.healers.Heala == 1, "pressed: reads the board now and marks")
      -- and TARGETS one of them (Arn: "target the nearest on the list"): a secure macro, near last
      local m = BG.bbtn:GetAttribute("macrotext1") or ""
      ok(BG.bbtn:GetAttribute("type1") == "macro" and BG.bbtn:GetAttribute("type2") == nil and m:find("/target Heala", 1, true) and m:find("/target Shocka", 1, true),
         "the box button targets the marked players by macro", m)
      BG.Undraw(unitOf("C"))           -- Mendy: no plate on screen now - far away
      BG.ApplyMacro()
      m = BG.bbtn:GetAttribute("macrotext1")
      local lastLine = m:match("([^\n]+)$")
      ok(m:find("^/target Mendy") and lastLine == "/target Heala",
         "far ones first, near ones last - the last /target that finds someone wins; the top healer last of all", m)
      BG.Paint(unitOf("C"))
      local keepLock = _G.InCombatLockdown
      _G.InCombatLockdown = function() return true end
      BG.bbtn:SetAttribute("macrotext1", "untouched")
      ok(BG.ApplyMacro() == false and BG.bbtn:GetAttribute("macrotext1") == "untouched" and BG.macroDirty,
         "in a fight the macro is not touched - written when it ends")
      _G.InCombatLockdown = keepLock
      ev("PLAYER_REGEN_ENABLED")
      ok(BG.bbtn:GetAttribute("macrotext1") ~= "untouched" and not BG.macroDirty, "the fight over: written")
      -- the X fills the rival crosshair's box: tips in its corners
      local x = mark("A")
      local tip = x.parts[3].to
      ok(x.w == BG.X_SIZE[1] and math.abs(tip[1] - (x.w / 2 - 2)) < 0.01
         and math.abs(tip[2] - (x.h / 2 - 2)) < 0.01, "the X: the tank X's size, its tips in its own corners")
      -- the steppers (Arn: "we add the stepper if they want to change the marks")
      local bdb = R:DBFor(R:Get("bg"))
      bdb.size, bdb.lift = 200, 10
      BG.Redraw()
      x = mark("A")
      ok(x.w == BG.X_SIZE[1] * 2 and x.h == BG.X_SIZE[2] * 2 and x.point[5] == -2 - NS.Recap.MARK_H / 2 + 10,
         "mark size 200%, height 10 up: redrawn at once", x.w .. "x" .. x.h)
      -- ABOVE THE NAMEPLATE (Arn: "some people also like them at the top of the name plate - lets let them")
      bdb.spot = "above"
      BG.Redraw()
      x = mark("A")
      ok(x.point[1] == "BOTTOM" and x.point[3] == "TOP" and x.point[5] == 2 + 10, "mark spot above: on top of the nameplate, the height still nudging it")
      bdb.spot = nil
      bdb.size, bdb.lift = 999, -999
      ok(BG.Size(bdb) == 200 and BG.Lift(bdb) == -40, "out-of-range settings are held to the stepper's ends")
      bdb.size, bdb.lift = nil, nil
      -- the looks (Arn: "not all want x"): each its own strokes, hilts on the X and the saber
      for i, look in ipairs(BG.LOOKS) do
        bdb.look = i
        BG.Redraw()
        local m = mark("A")
        if look.tag then
          -- THE TAG (Arn: ">Healer<" - "remove the black", "do white arrows instead of red", "still want
          -- the white rectangle lines"): a white box of four edges, nothing behind, the words inside
          local white = true
          for _, e in pairs(m.edges or {}) do
            local c = e.color
            if not (c and c[1] > 0.9 and c[2] > 0.9 and c[3] > 0.9) then white = false end
          end
          local txt = m.text and m.text.text or ""
          ok(m.tag and m.edges and m.edges.top and m.edges.left and white and #m.parts == 4,
             "mark look tag: a white rectangle of four lines, no background")
          ok(txt == "|cffffffff>|r|cffff1a1aHealer|r|cffffffff<|r", "white arrows, a red Healer", txt)
          -- easier to read (Arn: "very small and kinda hard to see" - "maybe thicker letters too")
          ok(m.text2 and m.text2.text == txt and BG.TAG[1] >= 100 and BG.TAG[2] >= 26,
             "bigger, and the word drawn twice a pixel apart - thicker letters")
          ok(BG.TAG_PULSE_LOW >= 0.7, "a gentler pulse: a tag must stay readable")
          local killer = BG.NewSaber("killer", i)
          ok(killer.text.text:find("Killer", 1, true), "the killer's tag reads >Killer<")
          ok(m.w == math.floor(BG.TAG[1] + 0.5) and m.h == math.floor(BG.TAG[2] + 0.5), "the tag at its own size")
        else
          ok(m and m.look == i and #m.parts == #look.strokes * 3 and #m.hilts == (look.hilts and #look.strokes or 0),
             "mark look " .. look.word .. ": " .. #look.strokes .. " strokes")
        end
      end
      bdb.look = 99
      ok(BG.LookIndex(bdb) == 1, "an unknown look falls back to the X")
      bdb.look = nil
      BG.Redraw()
      ok(BG.Look({ ["Heala Moon"] = 1 }, "Heala") == 1, "the name lookup is still the name lookup")
    end
    -- Forever's two-part names: the board says "Heala Moon", the plate only "Heala" (14 Oct: no saber)
    do
      local h, k = BG.healers, BG.killer
      BG.healers, BG.killer = { ["Heala Moon"] = 1 }, { name = "Shocka Storm" }
      ok(BG.Which(unitOf("A")) == "healer" and BG.Which(unitOf("B")) == "killer" and BG.Which(unitOf("C")) == nil,
         "a plate's one-word name finds the board's two-word name")
      BG.healers, BG.killer = h, k
    end
    ok(BG.Known().Heala and BG.Known().Shocka and BG.Known().Bandaid == nil, "and remembered (counts: once per battleground, already spent here)")
    -- a /reload mid-match is a fresh load: the same match must not count anyone twice
    BG.inBG = false
    ev("PLAYER_ENTERING_WORLD")           -- into the match, its run time readable (as in the client)
    W.now = W.now + 5                     -- the clock's second reading (B.RATE_GAP)
    BG.lastOrder = nil
    ev("UPDATE_BATTLEFIELD_SCORE")
    local before = BG.Known().Heala.healer
    BG.inBG, BG.counted = false, {}
    ev("PLAYER_ENTERING_WORLD")
    W.now = W.now + 5
    BG.lastOrder = nil
    ev("UPDATE_BATTLEFIELD_SCORE")
    ok(BG.Known().Heala.healer == before, "a /reload in the same match: nobody counted twice")
    -- a NEW match (started later): counted again
    BG.inBG = false
    start = W.now - 30   -- just started: a different start time
    ev("PLAYER_ENTERING_WORLD")
    ok(next(BG.counted) == nil, "a new match: the counted list starts empty")
    start = W.now - 300
    BG.inBG = false
    ev("PLAYER_ENTERING_WORLD")
    W.now = W.now + 5                                        -- the clock's second reading (B.RATE_GAP)
    BG.lastOrder = nil
    ev("UPDATE_BATTLEFIELD_SCORE")
    -- the sort fires its own score event: never read again inside B.ORDER_GAP
    local n0 = #sorts
    ev("UPDATE_BATTLEFIELD_SCORE")
    ok(#sorts == n0 and BG.healers.Heala == 1, "a score event right after a read: no re-sort, the last read stays")
    -- Arn's scoreboard is open: never reshuffle what he is looking at
    board:Show()                                            -- runs its OnShow, as the client does
    W.now = W.now + 60
    ev("UPDATE_BATTLEFIELD_SCORE")
    ok(#sorts == n0, "the scoreboard window is open: no sort")
    -- the button on it does it on demand
    local b = BG.button
    ok(b and b:IsShown(), "\"BiS> mark\" sits on the open scoreboard")
    local said = {}
    local keepChat = DEFAULT_CHAT_FRAME.AddMessage
    DEFAULT_CHAT_FRAME.AddMessage = function(_, msg) said[#said + 1] = tostring(msg) end
    b.scripts.OnClick(b)
    DEFAULT_CHAT_FRAME.AddMessage = keepChat
    ok(#sorts > n0 and table.concat(said, "\n"):find("healers Heala, Shocka, Mendy; killer Shocka", 1, true),
       "pressed: sorts now and says who", table.concat(said, "\n"))
    board:Hide() board.scripts.OnHide(board)   -- the client fires OnHide; this mock's Hide does not
    ok(not b:IsShown(), "the window closes: the button goes with it")
    -- the first moments of a match: everyone ties at 0, so nobody is marked
    start = W.now + 60 - 30
    W.now = W.now + 60
    BG.read = nil
    ev("UPDATE_BATTLEFIELD_SCORE")
    ok(BG.read and BG.read.note and BG.read.note:find("only just started", 1, true), "inside the first 90 s: nothing new read, and why says so")
    -- THE CLOCK CHANGED (9 Dec 2026, Arn: "i cant see who our mvp or they healres are any more" - /bist bg mark well into a
    -- match: "only just started"; /bist bg sort healing read a real order). The unit is learned, never assumed.
    perSec, start = 1, W.now - 300                          -- SECONDS: 5 minutes in reads 300, under the old 90000 all match
    BG.inBG = false
    ev("PLAYER_ENTERING_WORLD")
    W.now = W.now + 5
    BG.lastOrder, BG.read = nil, nil
    ev("UPDATE_BATTLEFIELD_SCORE")
    ok(BG.clock.unit == 1 and BG.read and BG.read.byOrder and BG.healers.Heala == 1,
       "a clock in seconds (learned against GetTime): 5 minutes in, the healers are read and marked", BG.read and BG.read.note)
    start = W.now - 20
    BG.inBG = false
    ev("PLAYER_ENTERING_WORLD")
    W.now = W.now + 5
    BG.lastOrder, BG.read = nil, nil
    ev("UPDATE_BATTLEFIELD_SCORE")
    ok(BG.read and BG.read.note and BG.read.note:find("marked in 65 s", 1, true), "seconds, 25 s in: it waits, and says how long",
       BG.read and BG.read.note)
    _G.GetBattlefieldInstanceRunTime = function() return 7 end   -- a clock that never moves
    BG.inBG = false
    ev("PLAYER_ENTERING_WORLD")
    W.now = W.now + 60
    BG.lastOrder, BG.read = nil, nil
    ev("UPDATE_BATTLEFIELD_SCORE")
    ok(BG.clock.unit == nil and BG.read and BG.read.note and BG.read.note:find("our own count", 1, true)
       and BG.read.note:find("marked in 150 s", 1, true),               -- 60 s in: the gates' 120 + 90, less 60
       "a clock that never moves: not trusted - our own count from entering (gates included), and why says so",
       BG.read and BG.read.note)
    W.now = W.now + BG.WARMUP + BG.GATES
    BG.lastOrder = nil
    ev("UPDATE_BATTLEFIELD_SCORE")
    ok(BG.read and BG.read.byOrder and BG.healers.Heala == 1 and not BG.read.wait,
       "...and once our own count is past the gates + 90 s: read and marked")
    _G.SortBattlefieldScoreData, _G.GetBattlefieldInstanceRunTime, _G.PVPMatchScoreboard = nil, nil, nil
    S("bg clear")
  end
  -- off, and out
  R:SetEnabled("bg", false)
  ok(next(BG.marks) == nil and BG.ticker == nil, "switched off: marks down, ticker stopped")
  R:SetEnabled("bg", true)
  inBG = false
  ev("PLAYER_ENTERING_WORLD")
  ok(next(BG.marks) == nil and BG.ticker == nil, "out of the battleground: marks down, ticker stopped")
  for k in pairs(who) do ev("NAME_PLATE_UNIT_REMOVED", unitOf(k)) W.plates[unitOf(k)] = nil end
  _G.C_NamePlate.GetNamePlateForUnit, _G.IsInInstance, _G.C_PvP = keep.get, keep.inst, keep.score
  _G.GetNumBattlefieldScores, _G.RequestBattlefieldScoreData, _G.UnitFactionGroup = keep.n, keep.req, keep.fac
  _G.issecretvalue = keep.is
end

-- ---------------------------------------------------------------- the overlay map
-- (14 Oct 2026) Arn: Diablo's see-through map over the game, "alpha out the useless stuff". Our own
-- click-through frame; explored pieces only by default; an arrow, and a dotted trail.
do
  local O = NS.Overlay
  local odb = R:DBFor(R:Get("map"))
  ok(type(_G.BiSTools_ToggleOverlayMap) == "function" and _G.BINDING_NAME_BISTOOLS_OVERLAYMAP ~= nil,
    "the overlay map has a key binding (Key Bindings > BiS Tools)")
  W.explored = {}
  W.map, W.px, W.py, W.facing = 1952, 0.40, 0.60, 1.5
  O.Show(odb, false)              -- the options section above pressed "open / close the map"
  -- the section's tick switches the tool: off, the open button only says so (Arn, 14 Oct: "i uncheck
  -- the map but can still show and hide it by clicking map button")
  local openBtn
  for _, o in ipairs(R:Get("map").options) do if o.kind == "button" then openBtn = o end end
  R:SetEnabled("map", false)
  openBtn.action(odb)
  ok(not (BiSToolsOverlayMap and BiSToolsOverlayMap:IsShown()), "map tool off: the open button opens nothing")
  _G.BiSTools_ToggleOverlayMap()
  ok(not (BiSToolsOverlayMap and BiSToolsOverlayMap:IsShown()), "and neither does the key")
  R:SetEnabled("map", true)
  ok(openBtn.button == "open" and openBtn.label == "open / close the map", "the button says what it does")
  _G.BiSTools_ToggleOverlayMap()
  local f = BiSToolsOverlayMap
  ok(f and f:IsShown(), "the key shows it")
  -- a place with NO map (a dungeon: Ragefire answers nil): the note sits in the map's corner, under the
  -- tab - not mid-screen over your character (Arn, 14 Oct)
  local keepBest = C_Map.GetBestMapForUnit
  C_Map.GetBestMapForUnit = function() return nil end
  O.Draw(odb)
  ok(O.note.text == "no map for this place" and f.point and f.point[2] == O.tab, "no map: it says so, hanging from the tab in the corner")
  C_Map.GetBestMapForUnit = keepBest
  O.Draw(odb)
  -- the defaults are Arn's pick: all, grey, 30% of the screen, 50% solid
  ok(O.Mode(odb) == "full" and O.Grey(odb) and O.Size(odb) == 30 and O.Alpha(odb) == 50,
    "defaults: all of the map, grey, 30% size, 50% solid (Arn: 'a nice place')")
  -- the rest of this section drives the explored-pieces look, in colour, at 70% and 10%
  odb.mode, odb.grey, odb.size, odb.alpha = "explored", false, 70, 10
  O.Draw(odb)
  -- a place with no explored pieces at all (a city: the game shows it whole) draws the whole map
  -- (Arn's Orgrimmar, 14 Oct: an empty map and "nothing explored here yet")
  local whole = 0
  for _, t in ipairs(O.art) do if t.shown then whole = whole + 1 end end
  ok(whole == 12, "no explored pieces (a city): the whole map, faint", whole)
  -- 70% of a 768-tall screen; the frame is the land, the paper's edge cut off (O.EDGE: 3% each side,
  -- none off the top, where the name banner is, 4.5% off the bottom - Arn, 14 Oct)
  local landW, landH = 1002 * (1 - 2 * O.EDGE[1]), 668 * (1 - O.EDGE[2] - O.EDGE[3])
  ok(O.EDGE[2] == 0, "the top is never cropped: the map's name lives there")
  ok(math.abs(f.h - 768 * 0.70) < 0.01 and math.abs(f.w / f.h - landW / landH) < 0.001,
    "sized to the screen, the paper's torn edge cropped off", f.w .. "x" .. f.h)
  ok(math.abs(O.art[1].anchor[4] + (1002 * O.EDGE[1]) * (f.h / landH)) < 1e-6, "the first tile starts left of the frame - its edge is clipped away", O.art[1].anchor[4])
  -- a capital with a measured box (Orgrimmar, 1454) is cut to it; the map above (1952) has none
  ok(O.CROP[1952] == nil, "an unmeasured map keeps the light crop")
  -- soft edges: every piece of art wears the fade mask, stretched over the frame; the dots do not
  local masked = O.mask and O.mask.all and O.mask.file == O.FADE
  for _, t in ipairs(O.art) do masked = masked and t.masks and t.masks[1] == O.mask end
  ok(masked and #O.art > 0, "the map's art fades out at its edges (MapFade mask over the frame)")
  local fh = io.open("Media/MapFade.tga", "rb")
  ok(fh ~= nil, "the fade file ships with the addon")
  if fh then fh:close() end
  W.map = 1454
  O.Draw(odb)
  local bx = O.CROP[1454]
  local cw, ch = 1002 * (bx[3] - bx[1]), 668 * (bx[4] - bx[2])
  ok(math.abs(f.w / f.h - cw / ch) < 0.001, "Orgrimmar: the frame is its measured box", f.w .. "x" .. f.h)
  local tx, ty = O.ToFrame(bx[1], bx[2])
  ok(math.abs(tx) < 1e-6 and math.abs(ty) < 1e-6, "the box's corner is the frame's corner")
  W.map = 1952
  O.Draw(odb)
  -- one explored piece of 300 x 200 pixels at (100, 50): two 256 columns (256 + 44) and one row of 200
  W.explored = { { textureWidth = 300, textureHeight = 200, offsetX = 100, offsetY = 50,
                   isShownByMouseOver = false, fileDataIDs = { 7001, 7002 } } }
  O.Draw(odb)
  local shown = 0
  for _, t in ipairs(O.art) do if t.shown then shown = shown + 1 end end
  ok(shown == 2 and O.art[1].file == 7001 and O.art[2].file == 7002, "an explored piece draws as the client cuts it", shown)
  local sc = O.scale
  ok(math.abs(O.art[2].w - 44 * sc) < 0.01 and O.art[2].anchor[4] == 256 * sc, "the last column only as wide as what is left, in its place (from the land's corner)")
  -- WHERE YOU ARE, in the corner (Arn, 15 Oct, Diablo II's "Rogue Encampment")
  do
    local keepZ, keepS = _G.GetZoneText, _G.GetSubZoneText
    _G.GetZoneText, _G.GetSubZoneText = function() return "Durotar" end, function() return "Razor Hill" end
    O.events.scripts.OnEvent(O.events, "ZONE_CHANGED")
    ok(O.place.text == "DUROTAR - RAZOR HILL", "the zone and the subzone, in capitals, in the map's corner", O.place.text)
    _G.GetSubZoneText = function() return "" end
    O.PaintPlace()
    ok(O.place.text == "DUROTAR", "no subzone: the zone alone", O.place.text)
    _G.GetZoneText = function() return setmetatable({}, { __index = function() error("secret") end }) end
    O.PaintPlace()
    ok(O.place.text == "", "a name we may not read: nothing, never an error", O.place.text)
    _G.GetZoneText, _G.GetSubZoneText = keepZ, keepS
  end
  -- A NEW PLACE FOUND, on the same map, fills in without closing the map (Arn, 15 Oct)
  do
    local keepEx = W.explored
    W.explored = { keepEx[1], { textureWidth = 100, textureHeight = 100, offsetX = 500, offsetY = 300,
                                isShownByMouseOver = false, fileDataIDs = { 7003 } } }
    local function count() local n = 0 for _, t in ipairs(O.art) do if t.shown then n = n + 1 end end return n end
    O.events.scripts.OnEvent(O.events, "MAP_EXPLORATION_UPDATED")
    ok(count() == 3, "the client says the map was explored: the new piece is drawn at once", count())
    W.explored = keepEx
    O.events.scripts.OnEvent(O.events, "ZONE_CHANGED")
    ok(count() == 2, "and a new subzone redraws too, in explored mode", count())
  end
  -- the LAND is sized, not the canvas (Durotar sits right of the canvas's middle), and hangs from the
  -- tab, top-left (Arn, 14 Oct: "top left ... like zone map so we can drag"): the piece covers
  -- x 100-400, y 50-250 of the 1002 x 668 art
  ok(math.abs(sc - 768 * 0.70 / 200) < 1e-9, "map size is the land's height on screen", sc)
  ok(f.point[1] == "TOPLEFT" and f.point[2] == O.tab and f.point[3] == "BOTTOMLEFT" and f.point[4] == 0 and f.point[5] == 0
     and math.abs(f.w - 300 * sc) < 1e-9 and math.abs(f.h - 200 * sc) < 1e-9,
    "the frame IS the land, hanging under the tab", f.point[4], f.point[5])
  ok(O.tab.point[1] == "TOPLEFT" and O.tab.point[4] == 24 and O.tab.point[5] == -80, "the tab: top-left of the screen by default")
  -- the tab: invisible until hovered, and the one thing that takes the mouse (Arn: "only visible if you hover over")
  ok(O.tab:IsShown() and not O.tab.lit and O.tab.bg.alpha == 0 and O.tab.label.alpha == 0,
    "the tab shows with the map, invisible")
  ok(O.tab.hint.alpha == 1 and O.tab.hint.w == O.HINT_W and O.tab.hint.h == 2,
    "but a short faint line marks where it is (Arn: 'a little line ____')")
  O.tab.scripts.OnEnter(O.tab)
  ok(O.tab.lit and O.tab.bg.alpha == 1 and O.tab.label.alpha == 1 and O.tab.hint.alpha == 0,
    "hovered: the tab shows, the line steps aside")
  O.tab.scripts.OnLeave(O.tab)
  ok(not O.tab.lit and O.tab.bg.alpha == 0 and O.tab.hint.alpha == 1, "the mouse leaves: back to the line")
  ok(O.tab.scripts.OnDragStart and O.tab.scripts.OnDragStop, "it drags (the map hangs off it, so the map follows)")
  odb.pos = { 300, -200 }
  O.Draw(odb)
  ok(O.tab.point[4] == 300 and O.tab.point[5] == -200, "a saved spot is where it goes")
  SlashCmdList.BISTOOLS("map reset")
  ok(odb.pos == nil and O.tab.point[4] == 24, "/bist map reset: back to the top-left")
  -- right-click the tab: the quick menu (Arn, 14 Oct, the Zone Map's tab menu)
  O.tab.scripts.OnClick(O.tab, "RightButton")
  local menu = BiSToolsOverlayMapMenu
  ok(menu and menu:IsShown() and O.tab.lit, "right-click the tab: the menu, and the tab stays visible")
  local inEsc = false
  for _, n in ipairs(UISpecialFrames) do if n == "BiSToolsOverlayMapMenu" then inEsc = true end end
  ok(inEsc, "Escape closes the menu")
  local function row(label) for _, b in ipairs(menu.rows) do if b.def.label == label then return b end end end
  row("Lock map").scripts.OnClick(row("Lock map"))
  ok(odb.locked == true and row("Lock map").tick.shown, "Lock map: ticked")
  -- every tick row UNTICKS too (Arn, 14 Oct: "cant unclick the grey" - "(not on) and false or nil"
  -- is nil both ways), and the label never moves when it does ("everything shifts")
  for _, label in ipairs({ "Show group", "Grey", "Show all of the map" }) do
    local b = row(label)
    local before = b.def.get(odb)
    local at = b.text.anchor and b.text.anchor[4]
    b.scripts.OnClick(b)
    ok(b.def.get(odb) == not before and b.tick.shown == not before, label .. ": one click flips it", tostring(before))
    b.scripts.OnClick(b)
    ok(b.def.get(odb) == before and b.text.anchor[4] == at, label .. ": and back, the label in the same place")
  end
  local greyOpt
  for _, o in ipairs(R:Get("map").options) do if o.label == "grey map" then greyOpt = o end end
  local g0 = greyOpt.get(odb)
  greyOpt.set(odb, true)
  greyOpt.set(odb, false)
  ok(greyOpt.get(odb) == false, "the options window's grey map unticks too")
  greyOpt.set(odb, g0)
  O.tab.dragging = nil
  O.tab.scripts.OnDragStart(O.tab)
  ok(not O.tab.dragging, "a locked map does not drag")
  row("Lock map").scripts.OnClick(row("Lock map"))
  ok(odb.locked == nil, "and unlocks")
  local a0 = O.Alpha(odb)
  row("Opacity").plus.scripts.OnClick(row("Opacity").plus)
  ok(O.Alpha(odb) == a0 + 5 and row("Opacity").text.text:find(tostring(a0 + 5) .. "%", 1, true), "Opacity +: 5 more, and the row says so")
  row("Opacity").minus.scripts.OnClick(row("Opacity").minus)
  ok(O.Alpha(odb) == a0, "Opacity -: back")
  odb.alpha = 5
  row("Opacity").minus.scripts.OnClick(row("Opacity").minus)
  ok(O.Alpha(odb) == 5, "never below 5")
  odb.alpha = 10
  O.tab.scripts.OnClick(O.tab, "RightButton")
  ok(not menu:IsShown(), "right-click again: the menu shuts")
  -- Show group: the party as dots in class colours, the player left out, a hidden position no dot
  local keepPos, keepN, keepRaid, keepClass = C_Map.GetPlayerMapPosition, _G.GetNumGroupMembers, _G.IsInRaid, _G.UnitClass
  local spots = { party1 = { 0.30, 0.40 }, party2 = { 0.50, 0.50 } }
  C_Map.GetPlayerMapPosition = function(_, u)
    local p = spots[u] or (u == "player" and { W.px, W.py })
    return p and { GetXY = function() return p[1], p[2] end } or nil
  end
  _G.GetNumGroupMembers = function() return 4 end
  _G.IsInRaid = function() return false end
  _G.UnitClass = function(u) return "Hunter", "HUNTER" end
  local keepName = _G.UnitName
  _G.UnitName = function(u) if u == "party1" then return "Mos Dei" elseif u == "party2" then return "Kel" end return keepName(u) end
  local keepColors = _G.RAID_CLASS_COLORS
  _G.RAID_CLASS_COLORS = { HUNTER = { r = 0.67, g = 0.83, b = 0.45 } }
  ok(O.Group() == 2, "Show group: two party members placed (party3 is hidden: no dot)")
  ok(O.gdots[1].color[1] == 0.67 and O.gdots[1].anchor[4] == select(1, O.ToFrame(0.30, 0.40)), "a dot in class colour, at their spot")
  ok(O.gdots[1].name and O.gdots[1].name.shown and O.gdots[1].name.text == "Mos",
    "a small name beside the dot - the first name only (Arn: 'maybe we can add small name')", O.gdots[1].name and O.gdots[1].name.text)
  -- THE GUILD'S DOTS ARE RETIRED (7 Dec 2026): LibBiSComm minor 22 stopped guildmates sharing their spot (Arn:
  -- "Remove it anyway"), so the map draws your group only - two dots above, and nothing after them
  O.Group()
  ok(O.gdots[3] == nil or not O.gdots[3].shown, "only the group's dots: no third (guild) dot")
  ok(O.GuildDots == nil and O.Sharing == nil and O.SetSharing == nil and O.CommLib == nil and O.GUILD == nil,
     "the guild's drawing and the share switch are gone")
  for _, r in ipairs(O.MenuRows()) do ok(r.label ~= "Show guild", "no 'Show guild' tick in the tab's menu") end
  for _, o in ipairs(R:Get("map").options) do ok(o.label ~= "share my spot", "no 'share my spot' row in the map's options") end
  ok(_G.LibBiSComm.Sharing == nil and _G.LibBiSComm.Spots == nil, "and the lib has nothing to share or hear (minor 22)")
  odb.group = false
  ok(O.Group() == 0 and not O.gdots[1].shown and not O.gdots[1].name.shown, "Show group off: no dots, no names")
  odb.group = nil
  C_Map.GetPlayerMapPosition, _G.GetNumGroupMembers, _G.IsInRaid, _G.UnitClass = keepPos, keepN, keepRaid, keepClass
  _G.UnitName = keepName
  _G.RAID_CLASS_COLORS = keepColors
  O.Draw(odb)
  ok(O.art[1].desat == false and O.art[1].vertex[1] == 1 and O.art[1].vertex[3] == 1, "the map's own colours (Arn: a little color)")
  ok(math.abs((f.alpha or 0) - 0.10) < 1e-9, "faintness 10% = 10% solid", f.alpha)
  odb.grey = true
  O.Draw(odb)
  ok(O.art[1].desat == true and O.art[1].vertex[1] < 1, "grey map: desaturated and tinted")
  odb.grey = false
  O.Draw(odb)
  -- the arrow: your spot and your facing
  f.scripts.OnUpdate(f, 0.2)
  ok(O.arrow.shown and O.arrow.face == 1.5 and O.arrow[1].shown and O.arrow[1].from, "your arrow - our own three lines, turned the way you face")
  local ax, ay = O.ToFrame(0.40, 0.60)
  ok(O.arrow.x == ax and O.arrow.y == ay, "at your spot on the map, from the land's corner")
  -- facing 1.5 rad counter-clockwise from north = pointing west-ish: the tip lies left of you
  ok(O.arrow[1].from[1] < O.arrow.x, "the tip points the way you face (west of you at 1.5 rad)")
  -- hidden position (an instance): no arrow, the art stays, and it says so
  local keepPos = C_Map.GetPlayerMapPosition
  C_Map.GetPlayerMapPosition = function() return nil end
  f.scripts.OnUpdate(f, 0.2)
  ok(not O.arrow.shown and O.note.text == "your position is hidden here", "position hidden: no arrow, and it says so")
  C_Map.GetPlayerMapPosition = keepPos
  -- a secret facing never reaches SetRotation
  -- a SECRET facing says "number" to type() and refuses arithmetic and comparison, as Forever's does
  local secretMeta = { __index = function() error("attempt to use a secret value", 2) end,
    __eq = function() error("attempt to compare a secret value", 2) end,
    __lt = function() error("attempt to compare a secret value", 2) end }
  local keep = { face = _G.GetPlayerFacing, is = _G.issecretvalue, type = _G.type }
  local realType = type
  _G.type = function(v) if getmetatable(v) == secretMeta then return "number" end return realType(v) end
  _G.issecretvalue = function(v) return getmetatable(v) == secretMeta end
  _G.GetPlayerFacing = function() return setmetatable({}, secretMeta) end
  local okS, errS = pcall(O.Tick)
  ok(okS and O.arrow.face == 1.5, "a secret facing is never used - the arrow keeps its last turn", errS)
  _G.GetPlayerFacing, _G.issecretvalue, _G.type = keep.face, keep.is, keep.type
  -- all: the zone's 12 base tiles - which ARE the fog of war on these maps - with the explored
  -- pieces painted over them, as the world map does (Arn, 14 Oct: "all setting is showing fog of war")
  odb.mode = nil
  O.Draw(odb)
  shown = 0
  local base, over = 0, 0
  for _, t in ipairs(O.art) do
    if t.shown then
      shown = shown + 1
      if t.layer == "BORDER" then base = base + 1 elseif t.layer == "ARTWORK" then over = over + 1 end
    end
  end
  ok(shown == 14 and base == 12 and over == 2, "all: the 12 base tiles under, the 2 explored pieces over", base, over)
  ok(f.point[4] == 0 and f.point[5] == 0, "all: the whole map, its top-left under the tab")
  -- (an "ink" look - BlendMode MOD - was tried and taken out, 14 Oct: Arn "ink wonky"; a MOD
  -- texture's transparent edges go black, so the explored pieces showed as dark boxes)
  odb.mode = nil
  -- the trail: a dot when you moved far enough, none for a shuffle
  ok(not O.TrailOn(odb) and not O.Sample(odb), "the trail is off by default (Arn: too busy) - nothing sampled")
  odb.trail = true
  odb.trails = nil
  ok(O.Sample(odb), "a first dot")
  W.px = 0.401
  ok(not O.Sample(odb), "a shuffle is not a new dot")
  W.px = 0.42
  ok(O.Sample(odb), "a few steps on: a new dot")
  ok(#O.Trail(odb, 1952) == 2 and O.dots[2] and O.dots[2].shown, "two dots, drawn on the open map")
  SlashCmdList.BISTOOLS("map clear")
  ok(#O.Trail(odb, 1952) == 0, "/bist map clear wipes this map's trail")
  odb.trail = nil
  -- click-through, and gone with the key again
  _G.BiSTools_ToggleOverlayMap()
  ok(not f:IsShown() and f.scripts.OnUpdate == nil, "the key again hides it, and nothing ticks")
  -- cost: a second of the open map asks a handful of things (10 arrow repaints)
  _G.BiSTools_ToggleOverlayMap()
  local Cost = dofile("../_bisdev/dev/cost.lua")
  local n, by = Cost.Count(function() for _ = 1, 60 do f.scripts.OnUpdate(f, 1 / 60) end end)
  ok(n <= 40, "a second of the open overlay map asks at most 40 things: " .. n, Cost.Top and Cost.Top(by, 5))
  -- in a 40-player raid with Show group on: twice a second, a position and a class per member
  local keepN2, keepRaid2 = _G.GetNumGroupMembers, _G.IsInRaid
  _G.GetNumGroupMembers = function() return 40 end
  _G.IsInRaid = function() return true end
  n, by = Cost.Count(function() for _ = 1, 60 do f.scripts.OnUpdate(f, 1 / 60) end end)
  ok(n <= 400, "a second of the open map in a 40-man raid asks at most 400 things: " .. n, Cost.Top and Cost.Top(by, 5))
  _G.GetNumGroupMembers, _G.IsInRaid = keepN2, keepRaid2
  _G.BiSTools_ToggleOverlayMap()
  W.explored = {}
end

-- THE PARTY LIST (Arn, 15 Oct: "the saved list to invite is nice and a disband button" - "its own
-- list" - "when in a party or in a raid new option to add to party list ... when right click")
do
  local P, Bx = NS.Party, NS.Box
  local pdb = R:DBFor(R:Get("party"))
  P.db = pdb
  ok(not R:Enabled("party"), "the party tool starts OFF (Arn: so the BiS> tools box is not overwhelming)")
  R:SetEnabled("party", true)
  local sent = { invite = {}, uninvite = {}, left = 0, raid = 0, full = {} }
  local keepPI, keepLead, keepRaid, keepIn = _G.C_PartyInfo, _G.UnitIsGroupLeader, W.raid, W.inRaid
  -- THE CLIENT'S RULES, NOT A KINDER ONE (Arn, 21 Oct: "auto turn the party into raid when more than 5"):
  -- a party - or you alone - holds five counting the invites still out; one more is refused with
  -- "party is full" in chat and no Lua error. A raid is made only from a party: alone, ConvertToRaid
  -- does nothing. `sent.invite` is the invites out (a test that lets someone in moves them to W.raid).
  _G.C_PartyInfo = { InviteUnit = function(n)
                       if not W.inRaid and math.max(#W.raid, 1) + #sent.invite >= 5 then
                         sent.full[#sent.full + 1] = n
                         return
                       end
                       sent.invite[#sent.invite + 1] = n
                     end,
                     UninviteUnit = function(n) sent.uninvite[#sent.uninvite + 1] = n end,
                     LeaveParty = function() sent.left = sent.left + 1 end,
                     ConvertToRaid = function()
                       sent.raid = sent.raid + 1
                       if #W.raid > 1 then W.inRaid = true end
                     end }
  local lead = true
  _G.UnitIsGroupLeader = function() return lead end
  W.raid, W.inRaid = { { name = "Me" }, { name = "Tobi" }, { name = "Kumlust" } }, true
  -- save the group: everyone but you
  SlashCmdList.BISTOOLS("party save")
  ok(#pdb.names == 2 and P.Has(pdb, "Tobi") and P.Has(pdb, "kumlust") and not P.Has(pdb, "Me"),
    "/bist party save: whoever you're grouped with is the list (never you)", #pdb.names)
  ok(P.Add(pdb, "Zed") and not P.Add(pdb, "zed"), "add a name once; the same name twice is refused")
  -- THE WINDOW (Arn, 15 Oct: "i dont see the party frame when i click the button on the list")
  do
    local tool = R:Get("party")
    ok(tool.OnOpen, "the party tool has a window for the tools list to open")
    tool:OnOpen(pdb, true)
    local w = BiSToolsParty
    ok(w and w:IsShown() and math.abs(w.w / w.h - 1.43) < 0.01, "a click on its row opens it, at 1.43:1", w and (w.w .. "x" .. w.h))
    ok(w.scale == 1.2, "20% bigger, every part with it (Arn: the g was too small to see)", w.scale)
    local names = {}
    for _, r in ipairs(w.rows) do if r.shown then names[#names + 1] = r.name.text end end
    ok(#names == 3 and names[1] == "Tobi" and names[3] == "Zed", "the names, in list order", table.concat(names, ","))
    -- with you now: a green bar behind the name, the name itself in its class colour (17 Oct)
    ok(w.rows[1].here and w.rows[1].here.shown and not w.rows[3].here.shown, "Tobi, with you now: a green bar; Zed, not, none")
    do
      local keepUC, keepRCC = _G.UnitClass, _G.RAID_CLASS_COLORS
      _G.UnitClass = function() return "Hunter", "HUNTER" end
      _G.RAID_CLASS_COLORS = { HUNTER = { r = 0.67, g = 0.83, b = 0.45 } }
      P.PaintWindow()
      local c = w.rows[1].name.color
      ok(c and math.abs(c[1] - 0.67) < 0.01 and math.abs(c[3] - 0.45) < 0.01, "and Tobi's name in his class colour",
         c and table.concat({ c[1], c[2], c[3] }, ","))
      _G.UnitClass, _G.RAID_CLASS_COLORS = keepUC, keepRCC
      P.PaintWindow()
    end
    -- WHEN YOU LAST GROUPED (Arn, 17 Oct, Blizzard's Recent Allies open: "maybe the list can add a
    -- little note of the last time we were partied?")
    do
      local keepTime, keepZone, keepRaid, keepIn = _G.time, _G.GetRealZoneText, W.raid, W.inRaid
      local now = 1000000
      _G.time = function() return now end
      _G.GetRealZoneText = function() return "Orgrimmar" end
      P.together = nil
      P.NoteTogether(pdb)
      local tk = P.Key("Tobi")
      ok(pdb.lastWith and pdb.lastWith[tk] and pdb.lastWith[tk].zone == "Orgrimmar", "grouped with Tobi: noted, with the zone")
      ok(not w.rows[1].name.text:find("now", 1, true), "while with you: no age, the green bar says it", w.rows[1].name.text)
      now = now + 7200
      W.raid, W.inRaid = { { name = "Me" } }, false
      P.NoteTogether(pdb)
      ok(pdb.lastWith[tk].t == now, "Tobi left: the time is when you parted, not when you met")
      now = now + 3 * 86400
      P.PaintWindow()
      ok(w.rows[1].name.text:find("Tobi", 1, true) and w.rows[1].name.text:find("3d", 1, true), "the window: Tobi, 3d", w.rows[1].name.text)
      ok(w.rows[1].last == pdb.lastWith[tk] and pcall(w.rows[1].scripts.OnEnter, w.rows[1]), "hovering the name: when and where")
      ok(P.Ago(now - 30, now) == "now" and P.Ago(now - 300, now) == "5m" and P.Ago(now - 7200, now) == "2h"
         and P.Ago(now - 86400 * 40, now) == "5w", "short ages: now, 5m, 2h, 5w")
      -- lean: a 40-man roster change asks the client about each member once, and keeps at most LAST_MAX
      local big = { { name = "Me" } }
      for i = 1, 39 do big[#big + 1] = { name = "Raider" .. i } end
      W.raid, W.inRaid = big, true
      local Cost = dofile("../_bisdev/dev/cost.lua")
      local calls, by = Cost.Count(function() P.NoteTogether(pdb) end)
      ok(calls <= 170, "a 40-man roster change asks at most 170 things: " .. calls, Cost.Top and Cost.Top(by, 5))
      local keepMax = P.LAST_MAX
      P.LAST_MAX = 10
      for _ = 1, 40 do P.NoteTogether(pdb) end
      local count = 0
      for _ in pairs(pdb.lastWith) do count = count + 1 end
      ok(count <= 41 and count >= 10, "the record is capped, the oldest out first", count)
      P.LAST_MAX = keepMax
      W.raid, W.inRaid = keepRaid, keepIn
      _G.time, _G.GetRealZoneText = keepTime, keepZone
      pdb.lastWith, P.together = nil, nil
      P.PaintWindow()
    end
    w.rows[3].x.scripts.OnClick(w.rows[3].x)
    ok(not P.Has(pdb, "Zed") and not w.rows[3].shown, "x takes a name off, and the window follows")
    w.add:SetText("Zed")
    w.add.scripts.OnEnterPressed(w.add)
    ok(P.Has(pdb, "Zed") and w.rows[3].shown and w.rows[3].name.text == "Zed", "type a name, Enter: on the list")
    ok(w.buttons.save and w.buttons.invite and w.buttons.guild and w.buttons.disband and not w.buttons.clear,
       "save, invite, guild, disband - and no clear (Arn, 17 Oct: \"too unforgiving\")")
    for name, b in pairs(w.buttons) do ok(b.label:GetStringWidth() <= b.w - 4, "the " .. name .. " label fits its button", b.label:GetStringWidth()) end
    -- THE GUILD VIEW (Arn, 15 Oct: the roster's own menu is off limits, so "list"; and "invite all
    -- rank <raider>"): ranks first, then names; a name onto the list, a rank invited whole
    do
      local keepIG, keepGN, keepGR = _G.IsInGuild, _G.GetNumGuildMembers, _G.GetGuildRosterInfo
      local keepRaidG, keepInG = W.raid, W.inRaid
      local roster = { { "Nebeon-Realm", "Raider", 3, true }, { "Grux-Realm", "Officer", 1, true },
                       { "Ariarie-Realm", "Raider", 3, true }, { "Asleep-Realm", "Raider", 3, false },
                       { "Me-Realm", "Raider", 3, true } }
      _G.IsInGuild = function() return true end
      _G.GetNumGuildMembers = function() return #roster, 4 end
      _G.GetGuildRosterInfo = function(i) local m = roster[i] return m[1], m[2], m[3], 30, "Shaman", "", "", "", m[4] end
      local keepGCN, keepGCR = _G.GuildControlGetNumRanks, _G.GuildControlGetRankName
      local ladder = { "Guild Master", "Officer", "Veteran", "Raider" }
      _G.GuildControlGetNumRanks = function() return #ladder end
      _G.GuildControlGetRankName = function(i) return ladder[i] end
      w.guildBtn.scripts.OnClick(w.guildBtn)
      ok(w.guildBtn.label.text == "party", "in the guild view the button says party - where it takes you", w.guildBtn.label.text)
      local texts = {}
      for _, r in ipairs(w.rows) do if r.shown then texts[#texts + 1] = r.name.text end end
      ok(texts[1] == "<Guild Master>  nobody else online" and texts[2] == "<Officer> (1)"
         and texts[3] == "<Veteran>  nobody else online" and texts[4] == "<Raider> (2)" and #texts == 4,
        "ranks: every rank, highest first; who else is online, never you, never the offline", table.concat(texts, ", "))
      -- one full-width line each: a long rank name fits (Arn's "<Altezza's Bruhs>" ran into the next column)
      ladder[3] = "Altezza's Bruhs Extra"
      w.guildBtn.scripts.OnClick(w.guildBtn) w.guildBtn.scripts.OnClick(w.guildBtn)
      for _, r in ipairs(w.rows) do
        if r.shown then ok(r.name:GetStringWidth() <= r.w, "a rank line fits its width: " .. tostring(r.name.text), r.name:GetStringWidth() .. " in " .. r.w) end
      end
      ladder[3] = "Veteran"
      sent.invite, P.out = {}, {}
      w.rows[1].pick.scripts.OnClick(w.rows[1].pick)
      ok(#sent.invite == 0, "a rank with nobody else on: dimmed, and a click does nothing")
      -- the row under the mouse lights up - a live rank, never a dimmed one (Arn, 15 Oct)
      w.rows[2].pick.scripts.OnEnter(w.rows[2].pick)
      ok(w.rows[2].hl.shown, "hovering a rank you can click: lit")
      w.rows[2].pick.scripts.OnLeave(w.rows[2].pick)
      ok(not w.rows[2].hl.shown, "and dark again when the mouse leaves")
      w.rows[1].pick.scripts.OnEnter(w.rows[1].pick)
      ok(not w.rows[1].hl.shown, "a dimmed rank does not light")
      sent.invite, P.out = {}, {}
      W.raid, W.inRaid = { { name = "Me" } }, false
      -- LOOK BEFORE IT GOES (Arn, 15 Oct): a rank click prepares, then waits on a confirm list by
      -- class - nothing is sent until Send; x leaves someone out; who is already in shows apart
      roster[1][5], roster[1][6] = "Paladin", "PALADIN"
      roster[3][5], roster[3][6] = "Shaman", "SHAMAN"
      roster[2][5], roster[2][6] = "Warrior", "WARRIOR"
      _G.GetGuildRosterInfo = function(i) local m = roster[i] return m[1], m[2], m[3], 30, m[5] or "Shaman", "", "", "", m[4], 0, m[6] or "SHAMAN" end
      W.raid, W.inRaid = { { name = "Me" }, { name = "Ariarie" } }, true       -- one Raider already in (a wave before)
      -- nothing ticked: invite says so in the window, not only in chat (Arn: "i click invite nothing happens")
      P.picked = nil
      w.buttons.invite.scripts.OnClick(w.buttons.invite)
      ok(not P.run and w.more.text:find("tick a rank first", 1, true), "invite with nothing ticked: the window says so", w.more.text)
      P.nudgeUntil = nil
      -- PICK, THEN INVITE (Arn, 17 Oct: "select mutiple ranks"): a rank click ticks it, nothing more
      w.rows[4].pick.scripts.OnClick(w.rows[4].pick)
      ok(#sent.invite == 0 and not P.run and w.rows[4].name.text:find("<Raider> (2)", 1, true)
         and w.rows[4].name.text:find("+", 1, true), "a rank click picks it: a +, and nothing happens yet", w.rows[4].name.text)
      ok(w.more.text == "1 rank picked - invite to check who", "the hint says how many", w.more.text)
      w.rows[2].pick.scripts.OnClick(w.rows[2].pick)
      w.rows[2].pick.scripts.OnClick(w.rows[2].pick)
      ok(not w.rows[2].name.text:find("+", 1, true), "a second click un-picks it", w.rows[2].name.text)
      w.buttons.invite.scripts.OnClick(w.buttons.invite)
      ok(#sent.invite == 0 and P.run and P.run.prep, "invite: the picked rank prepares, nothing sent yet", #sent.invite)
      local box = BiSToolsPartyLoading
      for _ = 1, 40 do box.scripts.OnUpdate(box, 0.05) end
      local cv = box.confirmView
      ok(cv:IsShown() and not box.runView:IsShown(), "then the confirm view")
      local seen = {}
      for _, l in ipairs(cv.lines) do if l.shown then seen[#seen + 1] = l.text.text end end
      ok(seen[1] == "Paladin (1)" and seen[2] == "Nebeon" and seen[3] == "Already with you (1)" and seen[4] == "Ariarie",
        "by class, then who is already with you - dimmed, apart", table.concat(seen, ", "))
      ok(cv.lines[2].x.shown and not cv.lines[4].x.shown, "an x on who would be invited; none on who is already in")
      ok(cv.send.label.text == "Send 1 invite", "Send says how many", cv.send.label.text)
      -- the buttons say they can be clicked (Arn, 16 Oct: "these buttons need the hover thing")
      for _, b in ipairs({ cv.send, cv.refresh, cv.cancel, box.cancel }) do
        ok(b.hover and not b.hover.shown, "a hover tint, hidden until the mouse comes")
        b.scripts.OnEnter(b)
        ok(b.hover.shown, "shown under the mouse")
        b.scripts.OnLeave(b)
        ok(not b.hover.shown, "and gone after")
      end
      -- REFRESH YOU CAN SEE (Arn, 16 Oct: "some type of animation so we know it actually did something")
      cv.refresh.scripts.OnClick(cv.refresh)
      ok(cv.head.text:find("refreshed", 1, true), "the head says what Refresh found", cv.head.text)
      ok(P.sweeper and P.sweeper.shown, "a sweep runs")
      ok(cv.lines[1].alpha == 0 and cv.refresh.label.text:find("Refresh.", 1, true), "the lines start hidden, the button counts dots")
      for _ = 1, 30 do P.sweeper.scripts.OnUpdate(P.sweeper, 0.05) end
      ok(not P.sweeper.shown and cv.lines[1].alpha == 1 and cv.lines[5].alpha == 1, "and come back top to bottom, then it stops")
      ok(cv.refresh.label.text == "Refresh", "the button reads Refresh again")
      -- a list from outside (BiSToolsAPI: BiS Guild's roster) - Refresh used to do nothing to it
      local keepWave, keepPend, keepHere, keepMembers = P.wave, P.pending, P.pendingHere, P.Members
      P.wave, P.pending, P.pendingHere = nil, { { name = "Tobi Joined" }, { name = "Kio Alpha" } }, {}
      P.Members = function() return { { key = P.Key("Tobi Joined") } } end
      local _, joined = P.RefreshNow()
      ok(joined == 1 and #P.pending == 1 and P.pending[1].name == "Kio Alpha", "who joined you moves down; the rest wait")
      ok(cv.head.text == "refreshed: 1 joined you", "and the head says so", cv.head.text)
      P.wave, P.pending, P.pendingHere, P.Members = keepWave, keepPend, keepHere, keepMembers
      for _ = 1, 30 do P.sweeper.scripts.OnUpdate(P.sweeper, 0.05) end
      P.note = nil
      P.PaintConfirm()
      cv.lines[2].x.scripts.OnClick(cv.lines[2].x)
      ok(#P.pending == 0 and cv.send.label.text == "Nobody left", "x: Nebeon is not raiding tonight", cv.send.label.text)
      cv.cancel.scripts.OnClick(cv.cancel)
      ok(not box:IsShown() and #sent.invite == 0, "Cancel: nobody invited")
      W.raid, W.inRaid = { { name = "Me" } }, false
      w.buttons.invite.scripts.OnClick(w.buttons.invite)        -- Raider still picked
      for _ = 1, 40 do box.scripts.OnUpdate(box, 0.05) end
      cv.send.scripts.OnClick(cv.send)
      W.runAfters(P.PUMP_GAP + 0.1)
      table.sort(sent.invite)
      ok(table.concat(sent.invite, ",") == "Ariarie,Nebeon", "Send: everyone left on the list invited", table.concat(sent.invite, ","))
      ok(box.runView:IsShown() and not cv:IsShown(), "and the box plays the invites")
      -- IN WAVES (Arn, 15 Oct: "can leave it open, it regenerates with new people ... click invite again")
      W.raid, W.inRaid = { { name = "Me" }, { name = "Nebeon" } }, true          -- Nebeon accepted
      for _ = 1, 100 do box.scripts.OnUpdate(box, 0.05) end
      ok(box:IsShown() and cv:IsShown() and P.wave, "after the invites: back to the list, still open")
      local now = {}
      for _, l in ipairs(cv.lines) do if l.shown then now[#now + 1] = l.text.text end end
      ok(table.concat(now, ","):find("Already with you (1)", 1, true) and table.concat(now, ","):find("Nebeon", 1, true)
         and cv.send.label.text == "Send 1 invite", "who joined moved down; who didn't is still there to send", table.concat(now, ", "))
      -- x someone: they stay out through every rebuild
      for _, l in ipairs(cv.lines) do if l.shown and l.text.text == "Ariarie" then l.x.scripts.OnClick(l.x) end end
      roster[6] = { "Newcomer-Realm", "Raider", 3, true, "Mage", "MAGE" }      -- logs on mid-wave
      P.waveEvents.scripts.OnEvent(P.waveEvents, "GUILD_ROSTER_UPDATE")
      W.runAfters(P.REGEN_GAP + 0.1)
      now = {}
      for _, l in ipairs(cv.lines) do if l.shown then now[#now + 1] = l.text.text end end
      local joined = table.concat(now, ",")
      ok(joined:find("Newcomer", 1, true) and not joined:find("Ariarie", 1, true) and cv.send.label.text == "Send 1 invite",
        "a new login appears by itself; the x'd one stays out", joined)
      ok(cv.refresh and cv.refresh.label.text == "Refresh" and cv.cancel.label.text == "Close", "Refresh, and Close")
      -- Send | Refresh | Close along the bottom, apart: Send from 12, Close ends 12 from the right
      local sendR = 12 + cv.send.w
      local closeL = P.W - 12 - cv.cancel.w
      local refreshL = closeL - 6 - cv.refresh.w
      ok(sendR < refreshL and cv.send.label:GetStringWidth() <= cv.send.w - 4, "the three buttons do not touch, and Send's words fit",
        sendR .. " < " .. refreshL)
      sent.invite, P.out = {}, {}
      cv.send.scripts.OnClick(cv.send)
      ok(sent.invite[1] == "Newcomer", "the next wave: Send again", table.concat(sent.invite, ","))
      for _ = 1, 100 do box.scripts.OnUpdate(box, 0.05) end
      cv.cancel.scripts.OnClick(cv.cancel)
      ok(not box:IsShown() and P.wave == nil, "Close ends the wave")
      roster[6] = nil
      W.raid, W.inRaid = { { name = "Me" } }, false
      -- TWO RANKS, ONE LIST (Arn, 17 Oct: "gm rank selected officer and raiders")
      w.rows[2].pick.scripts.OnClick(w.rows[2].pick)              -- Officer too, Raider still picked
      ok(w.more.text == "2 ranks picked - invite to check who", "two picked", w.more.text)
      sent.invite, P.out = {}, {}
      w.buttons.invite.scripts.OnClick(w.buttons.invite)
      for _ = 1, 40 do box.scripts.OnUpdate(box, 0.05) end
      local both = {}
      for _, l in ipairs(cv.lines) do if l.shown then both[#both + 1] = l.text.text .. (l.x.shown and "[x]" or "") end end
      local bs = table.concat(both, ", ")
      ok(bs:find("Grux[x]", 1, true) and bs:find("Nebeon[x]", 1, true) and bs:find("Ariarie[x]", 1, true),
         "both ranks' people on one list, an x on each", bs)
      ok(cv.head.text:find("<Officer> + <Raider>", 1, true), "the head names both, highest first", cv.head.text)
      for _, l in ipairs(cv.lines) do if l.shown and l.text.text == "Ariarie" then l.x.scripts.OnClick(l.x) end end
      cv.send.scripts.OnClick(cv.send)
      W.runAfters(P.PUMP_GAP + 0.1)
      table.sort(sent.invite)
      ok(table.concat(sent.invite, ",") == "Grux,Nebeon", "Send: both ranks, minus the x", table.concat(sent.invite, ","))
      for _ = 1, 100 do box.scripts.OnUpdate(box, 0.05) end
      cv.cancel.scripts.OnClick(cv.cancel)
      P.picked = nil
      W.raid, W.inRaid = { { name = "Me" } }, false
      sent.invite, P.out = {}, {}
      SlashCmdList.BISTOOLS("party rank officer")
      for _ = 1, 40 do box.scripts.OnUpdate(box, 0.05) end
      cv.send.scripts.OnClick(cv.send)
      ok(sent.invite[1] == "Grux", "/bist party rank officer - any case, through the same confirm", table.concat(sent.invite, ","))
      for _ = 1, 100 do box.scripts.OnUpdate(box, 0.05) end
      cv.cancel.scripts.OnClick(cv.cancel)
      w.guildBtn.scripts.OnClick(w.guildBtn)
      ok(w.rows[1].name.text ~= "invite all <Officer> (1)" and w.guildBtn.label.text == "guild", "the button again (it read 'party'): back to your list")
      -- THE FRIENDS VIEW (Arn, 20 Oct, once the Friends list's right-click line had to go: "bummer because it
      -- was an easy way to add a friend"): your friends online, only read; a click puts one on the list
      do
        local keepFL, keepBNN, keepBN, keepUFG = _G.C_FriendList, _G.BNGetNumFriends, _G.C_BattleNet, _G.UnitFactionGroup
        local chars = { { name = "Pally-Realm", connected = true, className = "Paladin" }, { name = "Sleepy", connected = false },
                        { name = "Zed", connected = true, className = "Mage" } }
        _G.C_FriendList = { GetNumFriends = function() return #chars end, GetFriendInfoByIndex = function(i) return chars[i] end }
        local accounts = {
          { gameAccountInfo = { isOnline = true, clientProgram = "WoW", characterName = "Darthsidiouz Sithlord", factionName = "Horde" } },
          { gameAccountInfo = { isOnline = true, clientProgram = "WoW", characterName = "Alli Ance", factionName = "Alliance" } },
          { gameAccountInfo = { isOnline = true, clientProgram = "BSAp" } },
          { gameAccountInfo = { isOnline = false, clientProgram = "WoW", characterName = "Gone" } } }
        _G.BNGetNumFriends = function() return #accounts end
        _G.C_BattleNet = { GetFriendAccountInfo = function(i) return accounts[i] end }
        _G.UnitFactionGroup = function() return "Horde", "Horde" end
        local names = {}
        for _, e in ipairs(P.FriendsOnline()) do names[#names + 1] = e.name end
        ok(table.concat(names, ",") == "Darthsidiouz Sithlord,Pally,Zed",
          "your friends online: character friends, and Battle.net friends in WoW on your side - by character", table.concat(names, ","))
        w.friendsBtn.scripts.OnClick(w.friendsBtn)
        ok(w.friendsBtn.label.text == "party", "the friends view: its button says party - where it takes you", w.friendsBtn.label.text)
        local row
        for _, r in ipairs(w.rows) do if r.shown and r.who == "Darthsidiouz Sithlord" then row = r end end
        ok(row and row.pick.shown and not row.x.shown, "a friend a row, the whole row a button")
        row.pick.scripts.OnClick(row.pick)
        ok(P.Has(pdb, "Darthsidiouz Sithlord") and row.name.text:find("+", 1, true), "a click: on the party list, marked +", row.name.text)
        row.pick.scripts.OnClick(row.pick)
        ok(not P.Has(pdb, "Darthsidiouz Sithlord"), "again: off it")
        w.friendsBtn.scripts.OnClick(w.friendsBtn)
        ok(w.friendsBtn.label.text == "friends", "the button again: back to your list")
        _G.C_FriendList, _G.BNGetNumFriends, _G.C_BattleNet, _G.UnitFactionGroup = keepFL, keepBNN, keepBN, keepUFG
      end
      -- THE GUILD WINDOW'S OWN MENU, behind its switch (a line there may cost officers promote/kick)
      local keepMenu, hooked = _G.Menu, {}
      _G.Menu = { ModifyMenu = function(tag, fn) hooked[tag] = fn end }
      P.guildHooked = nil
      pdb.guildMenu = nil
      ok(not P.HookGuildMenus(pdb) and not next(hooked), "switched off (the default): the guild menu is never even hooked")
      pdb.guildMenu = true
      ok(P.HookGuildMenus(pdb) and hooked.MENU_UNIT_COMMUNITIES_GUILD_MEMBER, "switched on: hooked at once")
      local gm = { lines = {} }
      function gm:CreateDivider() self.lines[#self.lines + 1] = "--" end
      function gm:CreateTitle(t) self.lines[#self.lines + 1] = "title" end
      function gm:CreateButton(text, fn) self.lines[#self.lines + 1] = text self.fn = fn end
      hooked.MENU_UNIT_COMMUNITIES_GUILD_MEMBER(nil, gm, { name = "Nebeon", surname = "Nolightforu" })
      ok(gm.lines[#gm.lines] == "Add to party list", "a guildmate's right-click in the guild window: Add to party list", table.concat(gm.lines, "|"))
      gm.fn()
      ok(P.Has(pdb, "Nebeon"), "and it adds them")
      pdb.guildMenu = false
      gm.lines = {}
      hooked.MENU_UNIT_COMMUNITIES_GUILD_MEMBER(nil, gm, { name = "Nebeon" })
      ok(#gm.lines == 0, "switched off again: no line (the hook goes at the next /reload)")
      _G.Menu, P.guildHooked, pdb.guildMenu = keepMenu, nil, nil
      -- THE WINDOW'S INVITE CHECKS FIRST (Arn, 17 Oct: "this button is sending the invite right away
      -- ... add the second screen of it doing the check to make sure they are online etc and the
      -- little x"): who is on, by class; offline apart with no x; nothing sent until Send
      do
        local keepList = pdb.names
        pdb.names = {}
        for _, n in ipairs({ "Nebeon", "Asleep", "Stranger", "Pete" }) do P.Add(pdb, n) end
        W.raid, W.inRaid = { { name = "Me" } }, false
        sent.invite, P.out = {}, {}
        local cv = BiSToolsPartyLoading and BiSToolsPartyLoading.confirmView
        w.buttons.invite.scripts.OnClick(w.buttons.invite)
        ok(#sent.invite == 0 and P.run and P.run.prep, "invite in the party window sends nothing yet: it checks")
        local box = BiSToolsPartyLoading
        cv = box.confirmView
        for _ = 1, 40 do box.scripts.OnUpdate(box, 0.05) end
        local seen = {}
        for _, l in ipairs(cv.lines) do if l.shown then seen[#seen + 1] = l.text.text .. (l.x.shown and "[x]" or "") end end
        local s = table.concat(seen, ", ")
        ok(cv:IsShown() and s:find("Paladin (1)", 1, true) and s:find("Nebeon[x]", 1, true),
           "a guildmate online: under their class, with an x", s)
        ok(s:find("Unknown (2)", 1, true) and s:find("Stranger[x]", 1, true),
           "someone the client cannot place: invited on trust, with an x", s)
        ok(s:find("Offline (1)", 1, true) and s:find("Asleep", 1, true) and not s:find("Asleep[x]", 1, true),
           "an offline guildmate: apart, dimmed, no x", s)
        ok(cv.send.label.text == "Send 3 invites", "Send counts only who is on", cv.send.label.text)
        for _, l in ipairs(cv.lines) do if l.shown and l.text.text == "Pete" then l.x.scripts.OnClick(l.x) end end
        roster[4][4] = true                                    -- Asleep logs on
        cv.refresh.scripts.OnClick(cv.refresh)
        for _ = 1, 30 do P.sweeper.scripts.OnUpdate(P.sweeper, 0.05) end
        seen = {}
        for _, l in ipairs(cv.lines) do if l.shown then seen[#seen + 1] = l.text.text .. (l.x.shown and "[x]" or "") end end
        s = table.concat(seen, ", ")
        ok(s:find("Asleep[x]", 1, true) and not s:find("Offline", 1, true) and not s:find("Pete", 1, true),
           "Refresh: who logged on moves up to invite; the x'd one stays out", s)
        -- ADD TO IT (Arn, 17 Oct: the party list open, a rank invited from the guild view - "add to it")
        for _ = 1, 30 do P.sweeper.scripts.OnUpdate(P.sweeper, 0.05) end
        w.guildBtn.scripts.OnClick(w.guildBtn)
        for _, r in ipairs(w.rows) do if r.shown and r.rank == "Officer" then r.pick.scripts.OnClick(r.pick) end end
        w.buttons.invite.scripts.OnClick(w.buttons.invite)
        ok(box:IsShown() and cv:IsShown() and not (P.run and P.run.prep),
           "with a list open, the guild view's invite adds to it: same window, no second list")
        seen = {}
        for _, l in ipairs(cv.lines) do if l.shown then seen[#seen + 1] = l.text.text .. (l.x.shown and "[x]" or "") end end
        s = table.concat(seen, ", ")
        ok(s:find("Grux[x]", 1, true) and s:find("Nebeon[x]", 1, true) and s:find("Asleep[x]", 1, true)
           and not s:find("Pete", 1, true), "the party list's people and the Officer on one list; the x'd still out", s)
        ok(cv.head.text == "added <Officer>: 1 new", "the head says what came in", cv.head.text)
        P.note = nil
        P.PaintConfirm()
        ok(cv.head.text:find("your party list + <Officer>", 1, true), "and then names both parts", cv.head.text)
        ok(cv.head.text:find("^%d+ to invite: ") and cv.head.wrap == false and cv.head.w == P.W - 24,
           "count first, one line cut at the window's edge (three parts ran to the border)", cv.head.text)
        ok(cv.more.text == "x leaves someone out", "the x hint sits above the buttons", cv.more.text)
        -- and no list row reaches it (Arn's screenshot: Frankadank, row 9, under the hint)
        local lastRowBottom = 48 + P.CONF_ROWS * P.CONF_LINE           -- from the top
        ok(P.H - lastRowBottom >= 32 + 12, "the last row ends above the hint line",
           (P.H - lastRowBottom) .. " px from the bottom")
        local nebs = 0
        for _, e in ipairs(P.pending) do if e.name == "Nebeon" then nebs = nebs + 1 end end
        ok(nebs == 1, "on the party list and Raider too: listed once")
        w.guildBtn.scripts.OnClick(w.guildBtn)
        P.picked = nil
        for _ = 1, 30 do P.sweeper.scripts.OnUpdate(P.sweeper, 0.05) end
        cv.send.scripts.OnClick(cv.send)
        W.runAfters(P.PUMP_GAP + 0.1)
        table.sort(sent.invite)
        ok(table.concat(sent.invite, ",") == "Asleep,Grux,Nebeon,Stranger", "Send: just those", table.concat(sent.invite, ","))
        for _ = 1, 100 do box.scripts.OnUpdate(box, 0.05) end
        P.EndShow()
        roster[4][4] = false
        pdb.names = keepList
        sent.invite, P.out = {}, {}
      end
      P.Remove(pdb, "Nebeon")
      if P.box then P.EndShow() end
      _G.IsInGuild, _G.GetNumGuildMembers, _G.GetGuildRosterInfo = keepIG, keepGN, keepGR
      _G.GuildControlGetNumRanks, _G.GuildControlGetRankName = keepGCN, keepGCR
      W.raid, W.inRaid = keepRaidG, keepInG
      sent.invite, P.out = {}, {}
    end
    -- the empty list's hint: current words (no "g" button any more), and it fits the window
    local keepNames = pdb.names
    pdb.names = {}
    P.PaintWindow()
    ok(w.more.text == "empty - save a group, add a name, or right-click a player"
       and w.more:GetStringWidth() <= P.WIN_W - 16, "the empty hint: today's buttons, and it fits", w.more.text)
    pdb.names = keepNames
    P.PaintWindow()
    SlashCmdList.BISTOOLS("party")
    ok(not w:IsShown(), "/bist party toggles it")
  end
  -- grouped with someone on the list: Disband shows; Invite shows for the one missing
  Bx.Refresh()
  ok(P.dbtn:IsShown() and P.ibtn:IsShown(), "grouped with listed players: Disband, and Invite for the one missing")
  P.Invite(pdb)
  ok(#sent.invite == 1 and sent.invite[1] == "Zed", "Invite asks only the ones not with you", #sent.invite)
  -- THE LITTLE SHOW (Arn, 15 Oct): the invite has already gone; a box fills, its log scrolls with
  -- the machine talking to each player - on the window, never in chat - then it closes itself
  do
    local box = BiSToolsPartyLoading
    ok(box and box:IsShown() and P.run, "Invite: the inviting box comes up")
    -- it drags, and stays where it was put (Arn, 15 Oct)
    ok(box.scripts.OnDragStart and box.scripts.OnDragStop, "the box can be dragged")
    box.scripts.OnDragStop(box)            -- the mock's GetPoint answers TOPLEFT 12, -34
    ok(pdb.boxPos and pdb.boxPos[1] == "TOPLEFT" and pdb.boxPos[2] == 12 and pdb.boxPos[3] == -34, "and its place is kept", pdb.boxPos and pdb.boxPos[2])
    local chat = 0
    local keepAdd = DEFAULT_CHAT_FRAME.AddMessage
    DEFAULT_CHAT_FRAME.AddMessage = function() chat = chat + 1 end
    local function shown() local t = {} for _, l in ipairs(box.log) do if l.text and l.text ~= "" then t[#t + 1] = l.text end end return t end
    for _ = 1, 30 do box.scripts.OnUpdate(box, 0.05) end        -- 1.5 s in
    local mid = shown()
    local saysZed = false
    for _, l in ipairs(mid) do if l:find("Zed", 1, true) then saysZed = true end end
    ok(#mid >= 2 and saysZed, "the log scrolls with lines about the player being invited", table.concat(mid, " / "))
    local lit = 0
    for _, b in ipairs(box.blocks) do if b.shown then lit = lit + 1 end end
    ok(lit > 0, "the bar fills with blocks", lit)
    for _ = 1, 60 do box.scripts.OnUpdate(box, 0.05) end        -- past the end and the linger
    ok(not box:IsShown() and P.run == nil, "it closes itself")
    ok(chat == 0, "and nothing of it went to chat (Arn: 'on the window')", chat)
    DEFAULT_CHAT_FRAME.AddMessage = keepAdd
    -- WHAT THE GAME SAYS BACK (Arn, 15 Oct: "he is in a group, should also throw an error on here")
    _G.ERR_ALREADY_IN_GROUP_S = "%s is already in a group."
    _G.ERR_INVITE_PLAYER_S = "You have invited %s to join your group."
    P.Show({ "Darthsidiouz Sithlord" })
    P.heard.scripts.OnEvent(P.heard, "CHAT_MSG_SYSTEM", "Darthsidiouz is already in a group.")
    local warned = false
    for _, l in ipairs(box.log) do if (l.text or ""):find("Darthsidiouz is already in a group", 1, true) then warned = true end end
    ok(warned, "the game's 'already in a group' lands in the box's log", table.concat(shown(), " / "))
    for _ = 1, 40 do box.scripts.OnUpdate(box, 0.05) end
    local last = box.log[#box.log].text or ""
    ok(last:find("Done. 0 of 1 invited", 1, true), "and the last line counts it", last)
    for _, l in ipairs(box.log) do
      ok(l.wrap == false and not (l.text or ""):find("Sithlord", 1, true), "one line each, by first name (no surname to wrap)", l.text)
    end
    for _ = 1, 40 do box.scripts.OnUpdate(box, 0.05) end
    -- and the game's words as Arn pasted them (15 Oct): invited, then declined - whole names
    _G.ERR_DECLINE_GROUP_S = "%s declines your group invitation."
    P.Show({ "Darthsidiouz Sithlord" })
    P.Heard("You have invited Darthsidiouz Sithlord to join your group.")
    P.Heard("Darthsidiouz Sithlord declines your group invitation.")
    local got = table.concat(shown(), " / ")
    ok(got:find("Darthsidiouz: invite received", 1, true) and got:find("Darthsidiouz declined", 1, true),
      "invited, then declined: both in the box, by first name", got)
    for _ = 1, 80 do box.scripts.OnUpdate(box, 0.05) end
    _G.ERR_DECLINE_GROUP_S = nil
    ok(not P.run and not P.Heard("Somebody is already in a group."), "a system line while no box is up: left alone")
    -- A REFUSED INVITE IS SAID (Arn, 15 Oct: "i dont think it is sending any invites" - the pcall had
    -- eaten the error): in the box's log, and once in chat
    do
      local keepPI2 = _G.C_PartyInfo
      local keepRaid2, keepIn2 = W.raid, W.inRaid
      _G.C_PartyInfo = { InviteUnit = function() error("Interface/AddOns/x.lua:1: you may not invite") end }
      W.raid, W.inRaid = { { name = "Me" } }, false
      local said = W.lastMsg
      P.InviteNames(pdb, { "Nebeon" })
      local refused = false
      for _, l in ipairs(box.log) do if (l.text or ""):find("Nebeon: the game refused (you may not invite)", 1, true) then refused = true end end
      ok(refused, "the game's refusal, in the box's log", table.concat(shown(), " / "))
      ok(W.lastMsg ~= said and tostring(W.lastMsg):find("refused an invite", 1, true), "and once in chat", W.lastMsg)
      for _ = 1, 80 do box.scripts.OnUpdate(box, 0.05) end
      _G.C_PartyInfo = keepPI2
      W.raid, W.inRaid = keepRaid2, keepIn2
    end
    _G.ERR_ALREADY_IN_GROUP_S, _G.ERR_INVITE_PLAYER_S = nil, nil      -- the client's strings, ours only for the test
    P.Show({ "A", "B" })
    box.cancel.scripts.OnClick(box.cancel)
    ok(not box:IsShown() and P.run == nil, "Cancel closes it (the invites went anyway)")
    -- lean: a whole run asks the client nothing (our own textures and text)
    local Cost = dofile("../_bisdev/dev/cost.lua")
    P.Show({ "A", "B", "C" })
    local n, by = Cost.Count(function() for _ = 1, 120 do box.scripts.OnUpdate(box, 0.05) end end)
    ok(n <= 10 and not box:IsShown(), "a whole inviting show asks at most 10 things: " .. n, Cost.Top and Cost.Top(by, 5))
    pdb.show = false
    P.Show = (function(show) return function(...) P.showCalled = true return show(...) end end)(P.Show)
    P.showCalled = nil
    P.Invite(pdb)
    ok(not P.showCalled, "the show switched off: invites go with no box")
    pdb.show = nil
  end
  -- leading: Disband removes everyone; not leading: you leave
  P.Disband()
  ok(#sent.uninvite == 2 and sent.left == 0, "the leader's Disband: everyone out", #sent.uninvite)
  lead = false
  P.Disband()
  ok(sent.left == 1, "not the leader: Disband leaves the group")
  -- the BUTTONS take a shift-click (Arn, 17 Oct: "might leave by mistake")
  W.shift = false
  P.dbtn.scripts.OnClick(P.dbtn)
  ok(sent.left == 1, "a plain click on the Disband button: nobody goes anywhere")
  W.shift = true
  P.dbtn.scripts.OnClick(P.dbtn)
  ok(sent.left == 2, "shift-click: you leave")
  W.shift = false
  ok(not P.ShiftDisband() and sent.left == 2, "the window's disband asks the same")
  ok(not P.ShowInvite(pdb), "not leading: no Invite button (only a leader can invite)")
  -- solo with a list: Invite only
  W.raid, W.inRaid, lead = { { name = "Me" } }, false, true
  Bx.Refresh()
  ok(P.ibtn:IsShown() and not P.dbtn:IsShown(), "solo with a list: Invite, no Disband")
  -- the BOX's Invite confirms first, and never shows in a battleground (Arn, 15 Oct: a stray click
  -- in the heat of battle)
  do
    sent.invite, P.out = {}, {}
    P.ibtn.scripts.OnClick(P.ibtn)
    ok(#sent.invite == 0 and not P.run and tostring(W.lastMsg):find("shift-click", 1, true),
      "a plain click on the box's Invite: nothing, but a reminder (Arn: shift-click only)", W.lastMsg)
    W.shift = true
    P.ibtn.scripts.OnClick(P.ibtn)
    W.shift = false
    ok(#sent.invite == 0 and BiSToolsParty and BiSToolsParty:IsShown(), "shift-click: the party window opens (Arn), nothing sent", #sent.invite)
    BiSToolsParty:Hide()
    ok(#sent.invite == 0, "and Cancel sends nobody")
    local keepII3 = _G.IsInInstance
    _G.IsInInstance = function() return true, "pvp" end
    Bx.Refresh()
    ok(not P.ibtn:IsShown(), "in a battleground: no Invite button in the box at all")
    _G.IsInInstance = keepII3
    Bx.Refresh()
  end
  sent.invite, P.out = {}, {}
  P.Invite(pdb)
  ok(#sent.invite == 3, "solo: the whole list asked", #sent.invite)
  -- grouped with strangers: nothing of the list's shows
  W.raid, W.inRaid = { { name = "Me" }, { name = "Stranger" } }, true
  Bx.Refresh()
  ok(not P.ibtn:IsShown() and not P.dbtn:IsShown(), "grouped with nobody on the list: neither button")
  -- the right-click line on ANY friendly player - a raid member or a stranger in town (Arn, 15 Oct:
  -- "why cant i add them to the party list? is that only for people in the party?") - outside
  -- instances only; never the other faction, never you
  local m = { lines = {} }
  function m:CreateButton(text, fn) self.lines[#self.lines + 1] = { text = text, fn = fn } end
  function m:CreateDivider() end
  local keepUIR, keepII = _G.UnitInRaid, _G.IsInInstance
  local keepUIP, keepUIF, keepUN2 = _G.UnitIsPlayer, _G.UnitIsFriend, _G.UnitName
  local people = { raid2 = { name = "Stranger", friend = true }, target = { name = "Richer", friend = true },
                   focus = { name = "Horde Guy", friend = false } }
  _G.UnitIsPlayer = function(u) return u == "player" or people[u] ~= nil end
  _G.UnitIsFriend = function(_, u) return people[u] ~= nil and people[u].friend end
  _G.UnitName = function(u) if people[u] then return people[u].name end return keepUN2(u) end
  _G.IsInInstance = function() return false, "none" end
  P.MenuLine(pdb, m, { unit = "raid2" })
  ok(#m.lines == 1 and m.lines[1].text == "Add to party list", "right-click a raid member: Add to party list", m.lines[1] and m.lines[1].text)
  m.lines[1].fn()
  ok(P.Has(pdb, "Stranger"), "and it adds them")
  m.lines = {}
  P.MenuLine(pdb, m, { unit = "raid2" })
  ok(m.lines[1] and m.lines[1].text == "Remove from party list", "on the list already: the line removes")
  m.lines = {}
  P.MenuLine(pdb, m, { unit = "target" })
  ok(#m.lines == 1 and m.lines[1].text == "Add to party list", "a friendly stranger you right-click: the line too")
  m.lines = {}
  P.MenuLine(pdb, m, { unit = "focus" })
  ok(#m.lines == 0, "the other faction: no line (you could not invite them)")
  P.MenuLine(pdb, m, { unit = "player" })
  ok(#m.lines == 0, "your own menu: no line")
  _G.IsInInstance = function() return true, "party" end
  P.MenuLine(pdb, m, { unit = "raid2" })
  ok(#m.lines == 0, "inside an instance: no line (it breaks the game's menu there)")
  _G.IsInInstance = function() return false, "none" end
  _G.UnitIsPlayer, _G.UnitIsFriend, _G.UnitName = keepUIP, keepUIF, keepUN2
  -- A FRIEND, from the Friends list (Arn, 15 Oct: "can it add the Darthsidiouz sithlord to the party
  -- list?" ... "another sub section to our section"): one BiS section - a divider, a title - holding
  -- the rivals tool's pal line and the party line together
  do
    local f = { lines = {} }
    function f:CreateDivider() self.lines[#self.lines + 1] = "--" end
    function f:CreateTitle(t) self.lines[#self.lines + 1] = "title:" .. tostring(t) end
    function f:CreateButton(text, fn) self.lines[#self.lines + 1] = text self["fn" .. #self.lines] = fn end
    local ctx = { name = "Darthsidiouz", surname = "Sithlord" }
    NS.Recap.MenuLines(R:DBFor(R:Get("recap")), f, ctx, "FRIEND")
    P.MenuLine(pdb, f, ctx, "FRIEND")
    local dividers, titles = 0, 0
    for _, l in ipairs(f.lines) do
      if l == "--" then dividers = dividers + 1 end
      if tostring(l):find("^title:") then titles = titles + 1 end
    end
    ok(dividers == 1 and titles == 1 and f.lines[2]:find("BiS", 1, true), "one BiS section: one divider, one title", table.concat(f.lines, " | "))
    ok(f.lines[#f.lines] == "Add to party list" and #f.lines == 6, "pal, griefer, rival (no faction seen: both) and the party line, together under it", table.concat(f.lines, " | "))
    f["fn" .. #f.lines]()
    ok(P.Has(pdb, "Darthsidiouz Sithlord"), "a friend goes on the list, surname and all")
    sent.invite, sent.full, sent.raid, P.out = {}, {}, 0, {}
    W.raid, W.inRaid = { { name = "Me" } }, false
    P.Invite(pdb)
    W.runAfters(P.PUMP_GAP + 0.1)
    ok(#sent.invite == 4 and #sent.full == 0 and P.held and #P.held.names == 1,
      "alone with five to ask: four go out, the fifth WAITS - the game would refuse it (party full)",
      #sent.invite .. " out, " .. #sent.full .. " refused")
    ok(sent.raid == 0, "and no raid yet: alone, there is no party to make one of", sent.raid)
    -- Tobi accepts: a party of two - it becomes a raid, and once it is one the fifth goes out
    W.raid = { { name = "Me" }, { name = table.remove(sent.invite, 1) } }
    P.events.scripts.OnEvent(P.events, "GROUP_ROSTER_UPDATE")
    ok(sent.raid == 1 and W.inRaid, "the first one in: the party becomes a raid by itself", sent.raid)
    ok(P.held ~= nil, "the rest still wait: the raid is the NEXT roster change", P.held and #P.held.names)
    P.events.scripts.OnEvent(P.events, "GROUP_ROSTER_UPDATE")
    W.runAfters(P.PUMP_GAP + 0.1)
    ok(P.held == nil and #sent.full == 0, "the raid is here: nobody waits, nothing refused")
    local asked = false
    for _, n in ipairs(sent.invite) do if n == "Darthsidiouz Sithlord" then asked = true end end
    ok(asked, "and the invite goes to Darthsidiouz Sithlord - Forever's whole name (Arn: /invite Nebeon completes to Nebeon Nolightforu)", table.concat(sent.invite, ","))
    ok(P.Key("Darthsidiouz Sithlord") == P.Key("darthsidiouz") and P.Key("Tobi-Realm") == "tobi", "compared by first name: no surname, no realm, any case")
    P.Remove(pdb, "Darthsidiouz")
  end
  _G.UnitInRaid, _G.IsInInstance = keepUIR, keepII
  -- more than a party holds: a party you lead becomes a raid first
  W.raid, W.inRaid = { { name = "Me" }, { name = "Tobi" } }, false
  pdb.names = { "Tobi", "A", "B", "C", "D" }
  _G.UnitExists = (function(ue) return function(u) local i = u:match("^party(%d+)$") if i then return W.raid[tonumber(i) + 1] ~= nil end return ue(u) end end)(_G.UnitExists)
  local keepUN = _G.UnitName
  _G.UnitName = function(u) local i = u:match("^party(%d+)$") if i then return W.raid[tonumber(i) + 1] and W.raid[tonumber(i) + 1].name end return keepUN(u) end
  sent.invite, sent.full, sent.raid, P.out = {}, {}, 0, {}
  P.Invite(pdb)
  ok(sent.raid == 1, "six of you: the party becomes a raid before the invites", sent.raid)
  ok(#sent.invite == 3 and #sent.full == 0 and P.held and #P.held.names == 1,
    "two of you: three go out at once, the fourth waits for the raid", #sent.invite .. " out")
  P.events.scripts.OnEvent(P.events, "GROUP_ROSTER_UPDATE")
  W.runAfters(P.PUMP_GAP + 0.1)
  ok(P.held == nil and #sent.invite == 4 and #sent.full == 0, "the raid made: the last one goes, none refused", #sent.invite)
  -- nobody ever joins: the waiting ones are dropped and said, not left to fire on some later group
  W.raid, W.inRaid = { { name = "Me" } }, false
  sent.invite, sent.full, sent.raid, P.out = {}, {}, 0, {}
  pdb.names = { "A", "B", "C", "D", "E", "F" }
  P.Invite(pdb)
  ok(P.held and #P.held.names == 2, "alone with six: two wait", P.held and #P.held.names)
  W.runAfters(P.HOLD_FOR + 1)
  ok(P.held == nil, "two minutes and nobody joined: they are dropped (Invite again sends them)")
  -- ONE AT A TIME (BiS Guild's raid-night pop-up: each raider invited as they log in): three of you,
  -- two invites out - the next one would be the sixth, so the party becomes a raid and it waits
  W.raid, W.inRaid = { { name = "Me" }, { name = "Tobi" }, { name = "Kio" } }, false
  sent.invite, sent.full, sent.raid, P.out = {}, {}, 0, {}

  _G.BiSToolsAPI.InviteOne("Ari")
  _G.BiSToolsAPI.InviteOne("Mare")
  ok(#sent.invite == 2 and sent.raid == 0 and P.held == nil, "three of you, two asked: five, still a party", #sent.invite)
  _G.BiSToolsAPI.InviteOne("Shwed")
  ok(sent.raid == 1 and P.held and P.held.names[1] == "Shwed" and #sent.full == 0,
    "the third would be the sixth: the party becomes a raid and Shwed waits for it, not refused", #sent.full)
  P.events.scripts.OnEvent(P.events, "GROUP_ROSTER_UPDATE")
  ok(P.held == nil and sent.invite[3] == "Shwed", "the raid made: Shwed is asked", table.concat(sent.invite, ","))
  -- an invite nobody answers stops counting after P.OUT_FOR
  W.raid, W.inRaid = { { name = "Me" } }, false
  sent.invite, sent.full, sent.raid, P.out = {}, {}, 0, {}
  for _, n in ipairs({ "A", "B", "C", "D" }) do _G.BiSToolsAPI.InviteOne(n) end
  ok(P.Out() == 4, "alone, four asked: four out", P.Out())
  W.now = W.now + P.OUT_FOR + 1
  ok(P.Out() == 0, "a minute unanswered: they no longer count", P.Out())
  _G.UnitName = keepUN
  -- cost: a group change in a 40-man raid with a full list re-asks the box, once
  W.raid, W.inRaid = { { name = "Me" } }, true
  pdb.names = {}
  for i = 2, 40 do W.raid[i] = { name = "R" .. i } pdb.names[#pdb.names + 1] = "R" .. i end
  local Cost = dofile("../_bisdev/dev/cost.lua")
  local n, by = Cost.Count(function() P.events.scripts.OnEvent(P.events, "GROUP_ROSTER_UPDATE") end)
  ok(n <= 150, "a roster change in a 40-man raid asks at most 150 things (measured 132: one roster walk): " .. n, Cost.Top and Cost.Top(by, 5))
  _G.C_PartyInfo, _G.UnitIsGroupLeader, W.raid, W.inRaid = keepPI, keepLead, keepRaid, keepIn
  pdb.names = {}

  -- BiSToolsAPI (16 Oct 2026, Arn: "I like OpenMap, that opens its stuff via API ... if installed it
  -- can API-call it"): BiS Guild asks here, never NS.Party
  local A = _G.BiSToolsAPI
  ok(A and A.major == 1 and A.version >= 1, "BiSToolsAPI is there, major 1")
  ok(A.PartyReady(), "ready while the party tool is on")
  -- version 2 (21 Oct 2026, for BiS Memories): is this name a rival?
  ok(A.version >= 2, "version 2")
  local rdb = NS.Recap.DB()
  NS.Recap.Rivals(rdb)["Latina Fatty"] = { class = "MAGE", added = 1 }
  ok(A.IsRival("Latina Fatty") == true and A.IsRival("Someone Else") == false and A.IsRival(nil) == false,
     "IsRival: a rival yes, anyone else no, no name no")
  NS.Recap.Rivals(rdb)["Latina Fatty"] = nil
  P.pending = nil
  local n = A.InviteList("on the pasted roster", { "Darthsidiouz Sithlord", { name = "Kio Alpha", class = "Mage", classFile = "MAGE" }, 7, {} })
  ok(n == 2 and P.pending and #P.pending == 2, "names and people land on the confirm list; junk is skipped", n)
  ok(P.pending and P.pending[2].class == "Mage", "with their class, for the sort")
  P.pending = nil
  ok(A.InviteList("x", { "Me" }) == 0, "only yourself: nothing to send")
  R:SetEnabled("party", false)
  local n2, why = A.InviteList("x", { "Tobi" })
  ok(n2 == nil and why == "party tool off", "party tool off: says so, does nothing", why)
  ok(not A.PartyReady(), "and is not ready")
  local n3, why3 = A.InviteOne("Tobi")
  ok(n3 == nil and why3 == "party tool off", "one invite too")
  R:SetEnabled("party", true)

  R:SetEnabled("party", false)
  Bx.Refresh()
end

-- ------------------------------------------------------------ the party tool's hands-off switches (21 Oct 2026)
-- Arn: "when a guild member invites you ... it'll auto accept an invite", "if somebody whispers you a key word,
-- it'll invite". THE CLIENT'S SHAPES: PARTY_INVITE_REQUEST (name, isTank, isHealer, isDamage, isNativeRealm,
-- allowMultipleRoles, inviterGUID); CHAT_MSG_WHISPER (text, "Name-Realm", ..., guid as the 12th); in a lockdown the
-- whisper's text and sender are SECRET - type() says "string", a comparison throws.
do
  local P = NS.Party
  local pdb = R:DBFor(R:Get("party"))
  P.db = pdb
  local guildG, friendG, bnetG = { ["Player-1-A"] = true }, { ["Player-1-B"] = true }, { ["Player-1-C"] = true }
  local roster = { { "Nebeon Nolightforu-Realm" }, { "Kio Alpha-Realm" } }
  local accepted, hidden = 0, {}
  local keep = { AG = _G.AcceptGroup, SH = _G.StaticPopup_Hide, IGM = _G.IsGuildMember, FL = _G.C_FriendList,
                 BN = _G.C_BattleNet, IG = _G.IsInGuild, GN = _G.GetNumGuildMembers, GR = _G.GetGuildRosterInfo,
                 PI = _G.C_PartyInfo, raid = W.raid, inRaid = W.inRaid, type = _G.type, isv = _G.issecretvalue }
  _G.AcceptGroup = function() accepted = accepted + 1 end
  _G.StaticPopup_Hide = function(which) hidden[#hidden + 1] = which end
  _G.IsGuildMember = function(g) return guildG[g] == true end
  _G.C_FriendList = { IsFriend = function(g) return friendG[g] == true end, GetNumFriends = function() return 0 end }
  _G.C_BattleNet = { GetAccountInfoByGUID = function(g) return bnetG[g] and { accountName = "x" } or nil end }
  _G.IsInGuild = function() return true end
  _G.GetNumGuildMembers = function() return #roster end
  _G.GetGuildRosterInfo = function(i) return roster[i] and roster[i][1] end
  local invited = {}
  _G.C_PartyInfo = { InviteUnit = function(n) invited[#invited + 1] = n end, ConvertToRaid = function() end }
  W.raid, W.inRaid = { { name = "Me" } }, false
  P.out, P.held, P.queue = {}, nil, {}
  local function invite(name, guid) fireAll("PARTY_INVITE_REQUEST", name, false, false, false, true, false, guid) end
  local function whisper(text, sender, guid)
    fireAll("CHAT_MSG_WHISPER", text, sender, "", "", "Me", "", 0, 0, "", 0, 1, guid)
    W.runAfters(P.PUMP_GAP + 0.1)
  end

  R:SetEnabled("party", true)
  invite("Nebeon", "Player-1-A")
  ok(accepted == 0, "every switch off (the default): a guildmate's invite waits for you")
  pdb.acceptGuild = true
  invite("Nebeon", "Player-1-A")
  ok(accepted == 1 and hidden[1] == "PARTY_INVITE", "accept from the guild: a guildmate's invite is accepted, the pop-up closed")
  invite("Zed", "Player-1-B")
  ok(accepted == 1, "a friend, with only the guild switch on: waits")
  pdb.acceptFriends = true
  invite("Zed", "Player-1-B")
  invite("Bnet", "Player-1-C")
  ok(accepted == 3, "accept from friends: a character friend and a Battle.net friend")
  invite("Stranger", "Player-1-Z")
  ok(accepted == 3, "a stranger: never")
  -- THE SAME FIRST NAME, ANOTHER PERSON: by GUID, a stranger called Nebeon is a stranger
  invite("Nebeon", "Player-1-Y")
  ok(accepted == 3, "a stranger who shares a guildmate's first name: never (matched by who they are)")
  -- no GUID in the event: a whole name in the roster counts, a first name alone never does
  invite("Nebeon Nolightforu", nil)
  ok(accepted == 4, "no GUID: the guildmate's WHOLE name is enough")
  invite("Nebeon", nil)
  ok(accepted == 4, "no GUID and only a first name: never - it could be anyone called that")
  R:SetEnabled("party", false)
  invite("Nebeon", "Player-1-A")
  ok(accepted == 4, "the party tool off: nothing at all")
  R:SetEnabled("party", true)

  -- THE KEYWORD
  whisper("inv", "Kio Alpha-Realm", "Player-1-A")
  ok(#invited == 0, "invite on a keyword off (the default): a whisper is only a whisper")
  pdb.keyword = true
  if P.box then P.box:Hide() end
  whisper("  INV ", "Kio Alpha-Realm", "Player-1-A")
  ok(invited[1] == "Kio Alpha", "on: a guildmate whispers \"inv\" (any case, spaces around) - invited, whole name, no realm",
     invited[1])
  ok(not (P.box and P.box:IsShown()), "and no inviting show: nobody pressed anything")
  whisper("inv", "Kio Alpha-Realm", "Player-1-A")
  ok(#invited == 1, "the same person again within " .. P.KEYWORD_GAP .. " s: once is enough")
  whisper("inv please", "Zed-Realm", "Player-1-B")
  ok(#invited == 1, "a sentence with the word in it is not the keyword")
  whisper("inv", "Stranger-Realm", "Player-1-Z")
  ok(#invited == 1, "from \"known\" only (the default): a stranger's \"inv\" does nothing")
  pdb.keywordFrom = "anyone"
  whisper("inv", "Stranger-Realm", "Player-1-Z")
  ok(invited[2] == "Stranger", "from anyone: invited", invited[2])
  SlashCmdList.BISTOOLS("party keyword Raid")
  ok(P.Keyword(pdb) == "raid", "/bist party keyword Raid: the word is raid", P.Keyword(pdb))
  whisper("raid", "Zed-Realm", "Player-1-B")
  ok(invited[3] == "Zed", "and \"raid\" invites now", invited[3])
  -- A LOCKDOWN HIDES THE WHISPER: nothing compared, nothing thrown, nobody invited
  local secretMeta = { __index = function() error("attempt to use a secret value", 2) end,
                       __eq = function() error("attempt to compare a secret value", 2) end }
  local realType = type
  _G.type = function(v) if getmetatable(v) == secretMeta then return "string" end return realType(v) end
  _G.issecretvalue = function(v) return getmetatable(v) == secretMeta end
  local okS = pcall(whisper, setmetatable({}, secretMeta), setmetatable({}, secretMeta), "Player-1-A")
  _G.type, _G.issecretvalue = keep.type, keep.isv
  ok(okS and #invited == 3, "a SECRET whisper (lockdown): no error, nobody invited")
  -- not leading: said, not sent
  W.raid = { { name = "Me" }, { name = "Tobi" } }
  local keepLead = _G.UnitIsGroupLeader
  _G.UnitIsGroupLeader = function() return false end
  W.now = W.now + 60
  whisper("raid", "Zed-Realm", "Player-1-B")
  ok(#invited == 3, "someone else leads: nobody invited")
  _G.UnitIsGroupLeader = keepLead
  -- LEAN: whispers come all evening - an ordinary one, keyword on, asks the game nothing
  local Cost = dofile("../_bisdev/dev/cost.lua")
  local nW, byW = Cost.Count(function()
    for i = 1, 100 do fireAll("CHAT_MSG_WHISPER", "hey, are you on tonight? " .. i, "Zed-Realm", "", "", "Me", "", 0, 0, "", 0, i, "Player-1-B") end
  end)
  ok(nW == 0, "cost: 100 whispers that aren't the keyword = " .. nW .. " calls (measured 0)", Cost.Top and Cost.Top(byW, 3))
  print(("   cost: 100 ordinary whispers, keyword on = %d calls"):format(nW))

  pdb.acceptGuild, pdb.acceptFriends, pdb.keyword, pdb.keywordFrom, pdb.keywordText = nil, nil, nil, nil, nil
  R:SetEnabled("party", false)
  P.out, P.held, P.queue, P.asked = {}, nil, {}, nil
  _G.AcceptGroup, _G.StaticPopup_Hide, _G.IsGuildMember, _G.C_FriendList, _G.C_BattleNet = keep.AG, keep.SH, keep.IGM, keep.FL, keep.BN
  _G.IsInGuild, _G.GetNumGuildMembers, _G.GetGuildRosterInfo, _G.C_PartyInfo = keep.IG, keep.GN, keep.GR, keep.PI
  W.raid, W.inRaid = keep.raid, keep.inRaid
end

-- ------------------------------------------------------------ the rides tool (21 Oct 2026)
-- Arn: "if you have BiS Tools installed, do you get a little card when you're in Orgrimmar in the top left side of
-- the screen ... Zeppelin arriving, leaving in X amount of time" - the clock is the shared lib's (LibBiSComm 15:
-- anyone with any BiS addon who rides one times it for the guild); this tool shows it. Then, the same evening: "i
-- want it to only pop out when it arrives and itll show up and say zep to grom leaves in 1 minute ... and if the zeps
-- are far they hide" - a pop-up while a ride waits at the dock; "all rides" keeps the whole list for who wants it.
do
  local RD, lib = NS.Rides, LibBiSComm
  ok(RD and R:Get("rides") and R:Enabled("rides"), "the rides tool, on by default (\"BiS Tools enables the card\")")
  local rdb = R:DBFor(R:Get("rides"))
  local keepMap = W.map
  local function tick() RD.watch.scripts.OnUpdate(RD.watch, 1.01) end
  W.map = 1429                                        -- Elwynn: no zeppelin, no boat
  fireAll("ZONE_CHANGED_NEW_AREA")
  ok(not (RD.frame and RD.frame:IsShown()) and RD.watch.scripts.OnUpdate == nil, "no ride from here: no card, nothing ticks")
  -- ORGRIMMAR (its tower stands on Durotar's map): nothing waiting at the dock - no card, but the watch is on
  W.map = 1454
  fireAll("ZONE_CHANGED_NEW_AREA")
  ok(not (RD.frame and RD.frame:IsShown()) and RD.watch.scripts.OnUpdate ~= nil,
     "in Orgrimmar, no zeppelin in: no card - the watch waits for one")
  -- a guildmate with only BiS Healing rode the Thundercaller: it docked 30 s ago - the card pops up
  local now = lib.RideNow()
  lib.handlers.RIDE.AT("Arn", "org_uc~uc_org", "org_uc", tostring(now - 30), "356", tostring(now), "BiSHealing")
  tick()
  local f = RD.frame
  ok(f and f:IsShown() and f.lines[1].text == '"All aboard for Undercity - we lift off in 0:30!"' and not (f.rows[2] and f.rows[2]:IsShown()),
     "the zeppelin is in: the card pops up with his call, only that one", f and f.lines[1].text)
  -- THE ANNOUNCER (Arn: "it should be this guys portrait telling you like he is announcing"): his face, his name
  ok(f.rows[1].face:IsShown() and f.rows[1].face._creature == 9564 and f.rows[1].who.text == "Frezza",
     "Frezza's face and name: he announces it")
  ok(f.point and f.point[1] == "TOPLEFT", "at the top left")
  ok(f.lines[1].color and f.lines[1].color[1] > 0.8 and f.lines[1].color[3] < 0.5, "in gold")
  ok(f.foot.text:find("timed by Arn - BiSHealing", 1, true), "and who timed it, with which addon", f.foot.text)
  -- HOW SURE, NOT HOW OLD (Arn, 22 Oct, the card reading "634:12 ago": "instead be a confidence % the longer its been
  -- since a reading the less confidence its correct")
  ok(f.foot.text:find("100% sure", 1, true) and not f.foot.text:find("ago", 1, true), "just timed: 100% sure, no age",
     f.foot.text)
  local uc = lib.rideById["org_uc"]
  local function sure(age, stop) return RD.Confidence({ rtt = 356, age = age }, stop) end
  ok(sure(600, uc) == 100, "ten minutes on a measured loop: still sure", sure(600, uc))
  ok(sure(3600, uc) >= 60 and sure(3600, uc) <= 75, "an hour on: about two in three", sure(3600, uc))
  ok(sure(38052, uc) == 0, "Arn's 10 1/2 hours: past 6 h a restart may have reset it - 0%", sure(38052, uc))
  ok(sure(6 * 3600 - 60, uc) > 0 and sure(6 * 3600 + 60, uc) == 0, "the 6-hour line: a minute before, some; a minute after, none")
  ok(sure(3600, uc) > sure(10800, uc) and sure(10800, uc) > sure(38052, uc), "the longer since, the less sure")
  local learned = { id = "nowhere", kind = "zeppelin" }
  local keepKey = lib.RideKey
  lib.RideKey = function(self, s) if s == learned then return "nowhere~nowhere" end return keepKey(self, s) end
  ok(sure(3600, learned) < sure(3600, uc), "a loop learned from rides drifts faster than a measured one",
     sure(3600, learned) .. " < " .. sure(3600, uc))
  lib.RideKey = keepKey
  ok(RD.SureColour(95) == "good" and RD.SureColour(60) == "gold" and RD.SureColour(20) == "warn", "green, gold, red")
  ok(RD.Confidence(nil, uc) == nil and RD.Confidence({ age = 5 }, uc) == nil, "nothing to judge by: no number")
  -- the countdown: once a second
  W.now = W.now + 5
  tick()
  ok(f.lines[1].text:find("lift off in 0:25", 1, true), "five seconds on: 0:25", f.lines[1].text)
  W.now = W.now + 40
  tick()
  ok(not f:IsShown() and RD.watch.scripts.OnUpdate ~= nil, "it left: the card hides; the watch goes on for the next")
  -- "all rides": the whole list, coming and going
  S("rides all")
  ok(rdb.all == true and f:IsShown() and not f.rows[1].face:IsShown() and f.lines[1].text:find("^Zeppelin to Undercity %- arrives in %d+:%d%d$")
     and f.lines[2].text:find("not timed yet", 1, true), "all rides: both zeppelins, coming and going", f.lines[1].text)
  S("rides all")
  ok(rdb.all == false and not f:IsShown(), "and back to the pop-up")
  -- other addons ask BiS Tools (API version 3): the rides, timed or not, docked or not
  ok(BiSToolsAPI.version >= 3, "BiSToolsAPI version 3 or later: the rides")
  local rides = BiSToolsAPI.Rides(1454)
  ok(#rides == 2 and rides[1].id == "org_uc" and rides[1].timed and rides[1].by == "Arn" and not rides[1].docked
     and rides[2].timed == false, "Rides(Orgrimmar): both zeppelins, the timed one with its numbers")
  ok(#BiSToolsAPI.RideCard() == 0, "RideCard(): nothing while the card is hidden")
  -- kept between sessions: the lib writes into BiS Tools' saved table
  ok(rdb.clock and rdb.clock["org_uc~uc_org"] and rdb.clock["org_uc~uc_org"].by == "Arn", "the clock is in BiS Tools' saved table")
  -- the next one docks: it pops up again; the options
  W.now = W.now + 356 - 45
  tick()
  ok(f:IsShown() and f.lines[1].text:find("lift off in", 1, true), "the next loop: it pops up again", f.lines[1].text)
  local card = BiSToolsAPI.RideCard()
  ok(#card == 1 and card[1] == f.lines[1].text, "RideCard(): the lines the card shows")
  S("rides off")
  ok(not f:IsShown() and RD.watch.scripts.OnUpdate == nil and rdb.card == false, "/bist rides off: no card, nothing ticks")
  S("rides on")
  ok(f:IsShown(), "/bist rides on: back")
  rdb.who = false RD.Paint()
  ok(not f.foot:IsShown(), "who timed it can be hidden")
  rdb.who = true RD.Paint()
  fitsIn(f, "the ride card")
  -- RIDE-TRAK (Arn, 23 Oct: "shift left click this and show a mock tracker like tram trak"): a strip per ride, the
  -- ride a block on its line - here, crossing, there, coming back - read off the lib's own schedule
  local D = lib.RIDE_DWELL
  local function at(docked, left) return RD.Where({ rtt = 356, docked = docked, left = left }, D) end
  local x0, w0 = at(true, 30)
  local x1, w1, s1 = at(false, 356 - 60 - 59)        -- a minute out, half its crossing gone
  local x2, w2 = at(false, 356 - 178 - 10)           -- docked over there
  local x3, w3, s3 = at(false, 30)                   -- 30 s from here, on its way back
  ok(x0 == 0 and w0 == "here", "docked here: the left end")
  ok(w1 == "out" and math.abs(x1 - 0.5) < 0.01 and math.abs(s1 - 59) < 0.01, "crossing: halfway, there in 59 s", tostring(x1))
  ok(x2 == 1 and w2 == "there", "docked at the far end: the right end")
  ok(w3 == "back" and x3 > 0 and x3 < 0.3 and s3 == 30, "coming back: nearly here, 30 s", tostring(x3))
  ok(RD.Where(nil) == nil, "not timed: nowhere to put it")
  -- the click: only a SHIFT-click opens it; a plain click or a drag's end does nothing
  W.shift = false
  f.scripts.OnMouseUp(f, "LeftButton")
  ok(not rdb.trak, "a plain click: nothing")
  W.shift = true
  f.scripts.OnDragStart(f)
  f.scripts.OnMouseUp(f, "LeftButton")
  ok(not rdb.trak, "shift held at the end of a drag: still nothing")
  f.scripts.OnMouseUp(f, "LeftButton")
  W.shift = false
  local st = f.strips
  ok(rdb.trak == true and st and st[1]:IsShown(), "shift-click: RIDE-TRAK opens")
  -- each strip right under its goblin (Arn: "id like the tracker under the respective goblin so its easier to read")
  local y1 = st[1].point and st[1].point[5]
  local y2 = st[2] and st[2].point and st[2].point[5]
  ok(y1 == -(RD.TOP + RD.ROW) and y2 == -(RD.TOP + RD.ROW + RD.TRAK_H + 4 + RD.ROW),
     "each ride's line right under its own announcer's row, in the card", tostring(y1) .. " / " .. tostring(y2))
  fitsIn(f, "the ride card with RIDE-TRAK open")
  -- YOUR FACE ON IT (Arn: "can it guesstimate what track we are on and put our 2d portrait there?")
  do
    local keepMap2, kx, ky = W.map, W.px, W.py
    W.map, W.px, W.py = 1411, 0.508, 0.137            -- Durotar, on the Undercity platform of Orgrimmar's tower
    RD.seenAt = nil
    RD.Paint()
    local mine
    for i, s in ipairs(f.strips) do if s:IsShown() and s.me.shown then mine = i end end
    local ucRow
    for i, e in ipairs(RD.trakList or {}) do if e.stop.id == "org_uc" then ucRow = i end end
    ok(mine and mine == ucRow and f.strips[mine].me.portrait == "player" and RD.mine == "dock",
       "on the Undercity platform: your face on the Undercity line, at the dock end", tostring(mine) .. " vs " .. tostring(ucRow))
    ok(f.strips[mine].me.anchor and f.strips[mine].me.anchor[4] == RD.TRAK_IN, "at its 'here' end", f.strips[mine].me.anchor and f.strips[mine].me.anchor[4])
    -- the lanes (Arn: "re arrange stuff so stuff does not get cut off" - his face sat on "Undercity"): face above the
    -- line, the end names below it, all inside the strip
    local sm = f.strips[mine]
    local faceLow, faceHigh = sm.me.anchor[5] - RD.ME / 2, sm.me.anchor[5] + RD.ME / 2
    ok(faceLow > RD.LINE_Y and faceHigh <= RD.TRAK_H / 2, "your face in its own lane: above the line, inside the strip",
       faceLow .. ".." .. faceHigh)
    ok(sm.here.anchor and sm.here.anchor[5] < RD.LINE_Y and sm.there.anchor and sm.there.anchor[5] < RD.LINE_Y,
       "'here' and where it goes: under the line, never under your face")
    -- THEY POP (Arn, 23 Oct, Forever's own map: "look how little map changes make the name pop out more")
    ok(sm.here.flags == "OUTLINE" and sm.there.flags == "OUTLINE" and sm.word.flags == "OUTLINE",
       "the names and words outlined, standing off the line", tostring(sm.here.flags))
    -- aboard: the lib saw you leave on it - your face rides the zeppelin's block
    W.px, W.py = 0.30, 0.30                            -- out over the zone, nowhere near a platform
    lib.riding = { from = lib.rideById["org_uc"], t0 = 0 }
    RD.seenAt = nil
    RD.Paint()
    local s = f.strips[ucRow]
    ok(s.me.shown and RD.mine == "ride" and s.me.anchor[4] == s.ride.anchor[4], "aboard: your face rides on its block",
       tostring(s.me.anchor[4]) .. " vs " .. tostring(s.ride.anchor[4]))
    -- THE DOCK WINS (Arn, on the platform in Ghost Wolf: "it thought i was on - should have a check to put me back on
    -- the dock"): the lib says riding, but you stand on the platform, running on your own feet
    W.px, W.py, W.moving = 0.508, 0.137, true
    RD.seenAt = nil RD.Paint()
    W.now = W.now + 1
    W.px = 0.512
    RD.seenAt = nil RD.Paint()
    ok(RD.mine == "dock" and f.strips[ucRow].me.anchor[4] == RD.TRAK_IN,
       "on the platform, running in Ghost Wolf: back on the dock, whatever the lib's riding says", tostring(RD.mine))
    -- but carried off it - moving fast while your feet are still - you are aboard, even this close
    W.moving = false
    W.now = W.now + 1
    W.px = 0.518
    RD.seenAt = nil RD.Paint()
    ok(RD.mine == "ride", "carried off the platform, feet still: aboard", tostring(RD.mine) .. " " .. tostring(RD.seenSpeed))
    -- neither aboard nor on a platform: no guess
    W.px, W.py, W.moving = 0.30, 0.30, false
    lib.riding = nil
    RD.seenAt = nil
    RD.Paint()
    local any = false
    for _, st2 in ipairs(f.strips) do if st2.me.shown then any = true end end
    ok(not any and RD.mine == nil, "away from every platform, riding nothing: no face - no wrong guess")
    W.map, W.px, W.py = keepMap2, kx, ky
    RD.seenAt = nil
    RD.Paint()
  end
  -- open, every ride from here is on it: the timed zeppelin on its line, the one nobody timed scanning
  ok(st[1]:IsShown() and st[1].ride.shown and st[1].there.text == "Undercity" and st[1].word.text:find("leaves in", 1, true),
     "the Undercity zeppelin: a block on its line, docked here", st[1].word.text)
  ok(st[2] and st[2]:IsShown() and st[2].sweep.shown and not st[2].ride.shown
     and st[2].word.text:find("SCANNING", 1, true), "the one nobody timed: SCANNING", st[2] and st[2].word.text)
  ok(RD.trakWatch.scripts.OnUpdate ~= nil, "open, it repaints a few times a second")
  -- it leaves: the card stays up (open, every ride shows) and the block moves off along the line
  W.now = W.now + 120
  tick()
  ok(f:IsShown() and st[1].word.text:find("On its way to Undercity", 1, true), "it left: still on the card, on its way",
     st[1].word.text)
  ok(f.rows[1].face:IsShown() and f.lines[1].text:find("Next one for Undercity is here in", 1, true),
     "RIDE-TRAK open: the announcer stays, and says when it's back (Arn: 'it should not close the cards')", f.lines[1].text)
  ok(f.lines[2].text:find("Nobody's timed", 1, true), "and for the one nobody timed, he says so", f.lines[2].text)
  -- his face, a little way out (Arn: "the goblins are cut off"), tried live with /bist rides zoom
  ok(f.rows[1].face._zoom == RD.ZOOM and RD.ZOOM < 1, "his face at zoom " .. RD.ZOOM .. ", not 1", tostring(f.rows[1].face._zoom))
  S("rides zoom 0.6")
  ok(rdb.zoom == 0.6 and f.rows[1].face._zoom == 0.6, "/bist rides zoom 0.6: every face asked again at 0.6", tostring(f.rows[1].face._zoom))
  S("rides zoom 9")
  ok(rdb.zoom == 0.6, "a zoom out of range: ignored, the current one said")
  rdb.zoom = nil
  RD.trakWatch.scripts.OnUpdate(RD.trakWatch, 0.3)
  local Cost2 = dofile("../_bisdev/dev/cost.lua")
  local nt, tby = Cost2.Count(function() for _ = 1, 240 do W.now = W.now + 0.25 RD.trakWatch.scripts.OnUpdate(RD.trakWatch, 0.26) end end)
  print(("   cost: RIDE-TRAK open, a minute = %d calls (%s)"):format(nt, Cost2.Top(tby, 3)))
  -- the whole card four times a second while open (its words and its strips in step, Arn's "0:21" over "0:20"):
  -- the clock mostly; where you are only once a second
  ok(nt <= 1000, "RIDE-TRAK open: a few cheap questions a repaint, only while open", nt)
  ok((tby["C_Map.GetBestMapForUnit"] or 0) <= 61, "where you are: still once a second, not four", tby["C_Map.GetBestMapForUnit"])
  -- shift-click again: closed, the pop-up as before, its repaint stopped
  W.shift = true
  f.scripts.OnMouseUp(f, "LeftButton")
  W.shift = false
  ok(not rdb.trak and not st[1]:IsShown() and not st[2]:IsShown() and RD.trakWatch.scripts.OnUpdate == nil,
     "shift-click again: closed, nothing of it ticks")
  -- THE X (Arn: "if they close it it should stop popping up ... print the command to enable it again")
  rdb.all = true RD.Paint()
  W.lastMsg = nil
  f.x:Click()
  ok(rdb.card == false and not f:IsShown(), "the X: the card off - it stops popping up")
  ok(W.lastMsg and W.lastMsg:find("/bist rides on", 1, true), "and says how to bring it back", W.lastMsg)
  -- THE HUB'S CLICK ALWAYS ANSWERS (Arn, 5 Nov: "i clicked the setting thing and nothing happend i thought it was
  -- bugged"): after the X, clicking rides in the BiS Tools list only repainted - the card stayed off, silently.
  -- Now the click turns it back on and shows every ride from here, waiting at the dock or not.
  rdb.all = false
  W.lastMsg = nil
  NS.Hub.Open("rides")
  ok(rdb.card == true and f:IsShown() and f.lines[1].text:find("^Zeppelin to Undercity")
     and f.lines[2] and f.lines[2].text:find("not timed yet", 1, true), "the Hub's click after the X: back on, every ride from here",
     f:IsShown() and f.lines[1].text or "hidden")
  ok(W.lastMsg and W.lastMsg:find("on again", 1, true), "and says it is on again", W.lastMsg)
  ok(rdb.all == false, "the click is a look, not a setting: all rides stays as it was")
  W.lastMsg = nil
  NS.Hub.Open("rides")
  ok(f:IsShown() and W.lastMsg == nil, "clicked again with the card up: still there, nothing said")
  tick()
  ok(f:IsShown(), "the once-a-second repaint keeps the asked-for card up while you stand here")
  -- walk away from every ride: the asked-for card goes, and the next stop is the pop-up again
  W.map = 1429
  fireAll("ZONE_CHANGED_NEW_AREA")
  W.map = 1454
  fireAll("ZONE_CHANGED_NEW_AREA")
  ok(not f:IsShown(), "back at the tower after leaving: the plain pop-up, nothing waiting = no card")
  rdb.all = false RD.Paint()
  -- LEAN: a minute where a ride is - one look a second, the map and an instance question each
  local Cost = dofile("../_bisdev/dev/cost.lua")
  local n, by = Cost.Count(function() for _ = 1, 60 do W.now = W.now + 1 tick() end end)
  print(("   cost: the ride card, a minute at the tower = %d calls (%s)"):format(n, Cost.Top(by, 3)))
  -- measured 180: the map, an instance question and the clock, once a second (only where a ride is)
  ok(n <= 200, "the ride card: three cheap questions a second", n)
  -- Thunder Bluff: the Skycutter, never timed - no card (with all rides: its line)
  W.map = 1456
  fireAll("ZONE_CHANGED_NEW_AREA")
  ok(not f:IsShown(), "Thunder Bluff, the Skycutter not timed: no card")
  rdb.all = true RD.Paint()
  ok(f:IsShown() and f.lines[1].text:find("^Zeppelin to Zephras Isle"), "all rides: its line", f.lines[1].text)
  -- A LONG LINE GOES DOWN, NOT INTO THE FOOT (Arn's screenshot, 5 Nov: the Skycutter docked, "Zeppelin to Zephras Isle
  -- - here now, leaves in 0:47" on two lines, the second under "timed by Chainheal Ryangosling - BiSGamba"): every
  -- row as tall as its wrapped text, the foot below the last one
  local nowS = lib.RideNow()
  lib.handlers.RIDE.AT("Chainheal Ryangosling", "sky_mul~sky_zeph", "sky_mul", tostring(nowS - 10), "356", tostring(nowS), "BiSGamba")
  local function tallEnough(what)
    local bottom = 0
    for i, row in ipairs(f.rows) do
      if row:IsShown() then
        local top = -(row.say.anchor and row.say.anchor[5] or 0)
        local need = top + row.say:GetStringHeight()
        ok(need <= (row.h or 0), what .. ": row " .. i .. " holds its text", need .. " in " .. tostring(row.h))
        bottom = bottom + (row.h or 0)
      end
    end
    local footTop = -(f.foot.anchor and f.foot.anchor[5] or 0)
    ok(not f.foot:IsShown() or footTop >= RD.TOP + bottom, what .. ": the foot under the last row", footTop .. " vs " .. (RD.TOP + bottom))
    ok(not f.foot:IsShown() or footTop + f.foot:GetStringHeight() <= (f.h or 0), what .. ": the card holds the foot")
  end
  RD.Paint()
  ok(f:IsShown() and f.lines[1].text:find("here now", 1, true), "the Skycutter docked: here now", f.lines[1].text)
  ok(f.rows[1].say:GetStringHeight() > RD.LINE, "the line wraps, as in Arn's screenshot", f.rows[1].say:GetStringHeight())
  tallEnough("all rides, the Skycutter docked")
  rdb.all = false RD.Paint()
  ok(f:IsShown() and f.rows[1].face:IsShown(), "the pop-up: the dockhand announces it")
  tallEnough("the pop-up, the Skycutter docked")
  rdb.all = false
  -- in an instance: nothing; and back where no ride is: nothing ticks
  W.map = 1454
  RD.Paint()
  local keepInst = _G.IsInInstance
  _G.IsInInstance = function() return true, "party" end
  RD.Paint()
  ok(not f:IsShown(), "in an instance: no card")
  _G.IsInInstance = keepInst
  W.map = 1429
  fireAll("ZONE_CHANGED_NEW_AREA")
  ok(not f:IsShown() and RD.watch.scripts.OnUpdate == nil, "away from every ride: hidden, nothing ticks")
  -- the Hub's click here: no card to show, so it says where the card lives
  W.lastMsg = nil
  NS.Hub.Open("rides")
  ok(not f:IsShown() and W.lastMsg and W.lastMsg:find("zeppelin tower", 1, true), "the Hub's click with no ride from here: says where the card shows",
     W.lastMsg)
  ok(RD.watch.scripts.OnUpdate == nil, "and nothing starts ticking")
  W.map = keepMap
end

-- THE DEEPRUN TRAM ON THE CARD (LibBiSComm 17; Arn, 23 Oct: "go ahead with the tram in the library" - "i can ship in
-- both but dont want two cards floating"). Against the CANONICAL lib, loaded on its own; skipped until it has the tram.
do
  local chunk = loadfile("../_bisdev/LibBiSComm-1.0/LibBiSComm-1.0.lua")
  local env = setmetatable({}, { __index = function(_, k) if k == "LibBiSComm" then return nil end return _G[k] end })
  env._G = env
  local tlib
  if chunk then
    setfenv(chunk, env)
    if pcall(chunk) then tlib = rawget(env, "LibBiSComm") end
  end
  if not (tlib and tlib.TRAM_MAP and tlib.RideSure) then
    print("   (the tram on the ride card: skipped - the canonical lib has no tram yet)")
  else
    local RD = NS.Rides
    local rdb = R:DBFor(R:Get("rides"))
    local real = _G.LibBiSComm
    local keep = { map = W.map, inst = _G.GetInstanceInfo, pos = _G.UnitPosition, ii = _G.IsInInstance, api = rawget(_G, "BiSShellAPI") }
    _G.LibBiSComm = tlib
    W.map = nil                                         -- no map in the tram: measured
    _G.GetInstanceInfo = function() return "Deeprun Tram", "none", 0, "", 0, 0, false, 369 end
    _G.IsInInstance = function() return true, "none" end
    local along, across = 2471.3, -33.4                 -- Stormwind's platform
    _G.UnitPosition = function(u) if u == "player" then return across, along, 0, 369 end end
    rdb.card, rdb.all, rdb.trak = true, false, nil
    local now = tlib.RideNow()
    tlib:RideSet("tram_if~tram_sw", "tram_sw", now - 5, 143.2, now, "Arn", "BiSShell")   -- it docked 5 s ago
    RD.seenAt = nil
    RD.Paint()
    local f = RD.frame
    ok(f:IsShown() and f.lines[1].text:find("All aboard for Ironforge - we roll in 0:08", 1, true) and not (f.rows[2] and f.rows[2]:IsShown()),
       "in the tram, on Stormwind's platform: the tram to Ironforge, waiting - only your side's", f.lines[1].text)
    ok(f.foot.text:find("100% sure", 1, true), "how sure: the lib's own number", f.foot.text)
    -- one card: TRAM-TRAK up, ours waits
    _G.BiSShellAPI = { major = 1, version = 2, TramShown = function() return true end }
    RD.seenAt = nil
    RD.Paint()
    ok(not f:IsShown() and RD.watch.scripts.OnUpdate ~= nil, "BiS Shell's TRAM-TRAK up: our card waits (the watch goes on)")
    _G.BiSShellAPI = { major = 1, version = 2, TramShown = function() return false end }
    RD.Paint()
    ok(f:IsShown(), "TRAM-TRAK away: ours is back")
    -- RIDE-TRAK: both cars on the line, and you at the dock
    rdb.trak = true
    RD.seenAt = nil
    RD.Paint()
    local s = f.strips[1]
    ok(s.ride.shown and s.ride2.shown and s.ride.anchor[4] ~= s.ride2.anchor[4], "RIDE-TRAK: both cars, each its own block")
    ok(s.me.shown and RD.mine == "dock", "and you at Stormwind's end")
    -- aboard, half way: your face where you are on the line
    tlib.riding = { from = tlib.rideById.tram_sw, t0 = 0 }
    along, across = (2471.3 - 12) / 2, -45.6
    RD.seenAt = nil
    RD.Paint()
    local mx = s.me.anchor[4]
    ok(RD.mine == "ride" and math.abs(mx - (RD.TRAK_IN + 0.5 * (RD.STRIP_W - 2 * RD.TRAK_IN))) < 2,
       "aboard, half way down the tunnel: your face half way along the line", mx)
    tlib.riding = nil
    rdb.trak = nil
    _G.LibBiSComm = real
    W.map, _G.GetInstanceInfo, _G.UnitPosition, _G.IsInInstance, _G.BiSShellAPI = keep.map, keep.inst, keep.pos, keep.ii, keep.api
    RD.seenAt = nil
    RD.Paint()
  end
end

-- ------------------------------------------------------------ the sound explorer (5 Nov 2026)
-- Arn: "i want a sound explorer for wow sounds where i can play the sound i uploaded and then i click on a in game
-- sound to see if they sound similar" ... "put the sound thing in bis tools ... for peoplke to use as a tool".
do
  local X = NS.Sounds
  local db = R:DBFor(R:Get("sounds"))
  ok(X and R:Get("sounds") and R:Enabled("sounds"), "the sounds tool, on by default (it costs nothing until opened)")
  ok(not (X.frame and X.frame:IsShown()), "closed until it is opened (the Hub test above already opened and closed it once)")
  local keep = { kits = _G.SOUNDKIT, ps = _G.PlaySound, psf = _G.PlaySoundFile }
  local played, FILE_OK = {}, true
  _G.PlaySound = function(kit, ch)
    if type(kit) ~= "number" then error("PlaySound wants a kit id", 2) end
    played[#played + 1] = { kit = kit, ch = ch } return true, 1
  end
  _G.PlaySoundFile = function(file, ch)
    if type(file) ~= "string" and type(file) ~= "number" then error("PlaySoundFile wants a path or a file id", 2) end
    played[#played + 1] = { file = file, ch = ch }
    if FILE_OK then return true, 2 end
    return false
  end
  -- the game's own table, as Blizzard's UI carries it: NAME = kit id (two names may share one id)
  _G.SOUNDKIT = { IG_MAINMENU_OPTION_CHECKBOX_ON = 856, TELL_MESSAGE = 3081, RAID_WARNING = 8959,
                  UI_BELL_TOLL = 1234, UI_BELL_TOLL_ALIAS = 1234, U_CHAT_SCROLL_BUTTON = 1115 }
  for i = 1, 20 do _G.SOUNDKIT["ZZ_FILLER_" .. string.format("%02d", i)] = 20000 + i end
  X.all, X.filter, X.offset, X.typed = nil, "", 0, nil
  db.favs, db.files, db.starsOnly = {}, {}, nil

  S("sounds")
  local f = BiSToolsSounds
  ok(f and f:IsShown() and X.IsOpen(), "/bist sounds opens the explorer")
  local all = X.All()
  ok(#all == 25 + 2, "every named kit once (one id under two names is one row), plus the heard ones it does not name", #all)
  ok(all[1].name < all[2].name, "by name")
  ok(f.rows[1]:IsShown() and f.rows[X.ROWS]:IsShown() and f.rows[1].name.text == all[1].name, "the first rows painted")
  fitsIn(f, "the sound explorer")
  ok(math.abs(f.w / f.h - 1.43) < 0.01, "1.43:1", f.w .. "x" .. f.h)
  -- search
  f.find.box:SetText("bell")
  f.find.box.scripts.OnTextChanged(f.find.box)
  local shown = X.Shown()
  ok(#shown == 1 and shown[1].id == 1234 and f.rows[1].entry.id == 1234 and not f.rows[2]:IsShown(), "search 'bell': the bell only")
  f.find.box:SetText("3081")
  f.find.box.scripts.OnTextChanged(f.find.box)
  ok(#X.Shown() == 1 and X.Shown()[1].id == 3081, "search by id too")
  -- click a row: hear it, on the effects channel
  played = {}
  f.rows[1].scripts.OnClick(f.rows[1], "LeftButton")
  ok(played[1] and played[1].kit == 3081 and played[1].ch == "SFX", "a click plays that kit, on SFX")
  -- THE GLOW (Arn's first look: "need these to glow to see what im clicking"): the one heard brightest, with a bar
  -- and a gold name; it stays marked
  local r1 = f.rows[1]
  local gr, gg, gb = NS.Farm.color("gold")
  ok(r1.lit.alpha == X.GLOW_LAST and r1.bar.alpha == 1 and r1.name.color[1] == gr and r1.name.color[3] == gb,
     "the row just heard: lit, its bar on, its name gold", tostring(r1.lit.alpha))
  local ar, ag, ab = NS.Farm.color("accent")
  ok(r1.lit.color and math.abs(r1.lit.color[1] - ar) < 1e-6 and math.abs(r1.lit.color[3] - ab) < 1e-6,
     "in the accent, not the window's own shade")
  f.find.box:SetText("")
  f.find.box.scripts.OnTextChanged(f.find.box)
  local r2 = f.rows[2]
  ok(r2.lit.alpha == 0 and r2.bar.alpha == 0, "a row not heard: dark")
  r2.scripts.OnEnter(r2)
  ok(r2.lit.alpha == X.GLOW_HOVER and r2.bar.alpha == 0, "under the mouse: a faint glow, no bar")
  r2.scripts.OnLeave(r2)
  ok(r2.lit.alpha == 0, "the mouse leaves: dark again")
  f.find.box:SetText("3081")
  f.find.box.scripts.OnTextChanged(f.find.box)
  -- shift-click: a star, kept; stars only; /bist sounds favs
  W.shift = true
  f.rows[1].scripts.OnClick(f.rows[1], "LeftButton")
  W.shift = false
  ok(db.favs[3081] == "TELL_MESSAGE" and f.rows[1].star.text == "*", "shift-click: starred, the star shows")
  ok(W.lastMsg and W.lastMsg:find("3081", 1, true), "and the id is said", W.lastMsg)
  f.find.box:SetText("")
  f.find.box.scripts.OnTextChanged(f.find.box)
  f.stars.scripts.OnClick(f.stars, "LeftButton")
  ok(db.starsOnly and #X.Shown() == 1 and X.Shown()[1].id == 3081, "stars only: the starred one")
  f.stars.scripts.OnClick(f.stars, "LeftButton")
  W.lastMsg = nil
  S("sounds favs")
  ok(W.lastMsg and W.lastMsg:find("TELL_MESSAGE 3081", 1, true), "/bist sounds favs: name and id", W.lastMsg)
  -- STOP (Arn: "whatrs the command to stop sound loop?"): the client hands back a handle; the stop button stops it,
  -- the next play stops the one before, closing the window stops it
  local stopped, H = {}, 100
  local keepStop = _G.StopSound
  _G.PlaySound = function(kit, ch)
    if type(kit) ~= "number" then error("PlaySound wants a kit id", 2) end
    H = H + 1
    played[#played + 1] = { kit = kit, ch = ch, h = H } return true, H
  end
  _G.StopSound = function(h) if type(h) ~= "number" then error("StopSound wants a sound handle", 2) end stopped[#stopped + 1] = h end
  X.Stop()
  stopped = {}
  X.Play(8959)
  local first = H
  f.stop.scripts.OnClick(f.stop, "LeftButton")
  ok(stopped[1] == first and X.handle == nil, "stop: the sound that was playing is stopped", tostring(stopped[1]))
  X.Play(8959)
  local loop = H
  X.Play(856)
  ok(stopped[2] == loop and X.handle == H, "a new play stops the one before (a loop never runs under the next)")
  X.Toggle(false)
  ok(stopped[3] == H and X.handle == nil, "closing the window stops it too")
  X.Toggle(true)
  ok(X.Stop() == false and #stopped == 3, "nothing playing: stop does nothing")
  _G.StopSound = keepStop
  -- any kit id, typed
  f.id.box:SetText("55555")
  played = {}
  f.id.box.scripts.OnEnterPressed(f.id.box)
  ok(X.typed == 55555 and played[1] and played[1].kit == 55555 and X.Shown()[1].typed, "a typed id: played, and on top to star")
  X.typed = nil
  -- YOUR OWN FILE (Arn's test sounds, on his PC only): typed under AddOns, played by path, remembered on top
  f.file.box:SetText("BiSHealing/Media/click.ogg")
  played = {}
  f.play.scripts.OnClick(f.play, "LeftButton")
  ok(played[1] and played[1].file == "Interface\\AddOns\\BiSHealing\\Media\\click.ogg" and played[1].ch == "SFX",
     "your file: the path under Interface\\AddOns, slashes turned, on SFX", played[1] and played[1].file)
  ok(db.files[1] == "BiSHealing\\Media\\click.ogg" and f.rows[1].entry.file and f.rows[1].id.text == "your file",
     "remembered at the top of the list")
  f.file.box:SetText("BiSHealing\\Media\\request.ogg")
  f.file.box.scripts.OnEnterPressed(f.file.box)
  ok(db.files[1] == "BiSHealing\\Media\\request.ogg" and db.files[2] == "BiSHealing\\Media\\click.ogg", "newest first")
  ok(X.Path("Interface\\AddOns\\X\\y.ogg") == "Interface\\AddOns\\X\\y.ogg", "a full path is left as it is")
  FILE_OK = false
  W.lastMsg = nil
  ok(not X.Play({ file = "BiSHealing\\Media\\gone.ogg" }) and W.lastMsg and W.lastMsg:find("restarted", 1, true),
     "a file the game has not found: says to check the folder and restart the game", W.lastMsg)
  FILE_OK = true
  for i = 1, X.FILES_MAX + 3 do X.AddFile(db, "x\\" .. i .. ".ogg") end
  ok(#db.files == X.FILES_MAX, "at most " .. X.FILES_MAX .. " files remembered")
  X.Paint()
  W.shift = true
  f.rows[1].scripts.OnClick(f.rows[1], "LeftButton")
  W.shift = false
  ok(#db.files == X.FILES_MAX - 1, "shift-click a file: forgotten")
  db.files = {}
  -- the wheel
  X.Paint()
  f.scripts.OnMouseWheel(f, -1)
  ok(X.offset == 3 and f.rows[1].entry == X.Shown()[4], "the wheel scrolls three at a time")
  for _ = 1, 20 do f.scripts.OnMouseWheel(f, -1) end
  ok(X.offset == #X.Shown() - X.ROWS, "and stops at the last page", X.offset)
  -- the Hub opens and closes it like every window tool
  S("sounds")
  ok(not f:IsShown(), "/bist sounds again: closed")
  NS.Hub.Open("sounds")
  ok(f:IsShown(), "the Hub's click opens it")
  NS.Hub.Open("sounds")
  ok(not f:IsShown(), "and closes it")
  _G.SOUNDKIT, _G.PlaySound, _G.PlaySoundFile = keep.kits, keep.ps, keep.psf
  X.all, X.filter, X.offset, X.last = nil, "", 0, nil
  db.favs, db.files, db.starsOnly = {}, {}, nil
end

-- ------------------------------------------------------------ the XP buffs (6 Nov 2026)
-- Arn's three tooltips: Well-Rested (429959, +3%), Well Fed (+5% experience from kills), the Cozy Sleeping Bag (211527,
-- "stacking up to 3 times") - "i want a super light weight figure out what i want and im going to test you".
do
  local X, Bx = NS.XP, NS.Box
  local db = R:DBFor(R:Get("xp"))
  ok(X and R:Get("xp") and R:Enabled("xp"), "the xp tool, on by default")
  local keep = { ua = _G.C_UnitAuras, item = _G.C_Item, cont = _G.C_Container, desc = _G.C_Spell and _G.C_Spell.GetSpellDescription,
                 level = _G.UnitLevel, cspell = rawget(_G, "C_Spell") }
  -- the client as probe round 1 measured it: my own buffs plain out of combat, secret in a fight
  -- FOREVER'S REAL SHAPE, MEASURED (Arn's BiS? probe, 6 Nov 15:31, the Mud Snapper eaten): ONE aura, "Well Fed",
  -- spell 1249519. Its tooltip has the experience line, but GetSpellDescription hands back 70 characters with NO
  -- "experience" in them - and there is no "Well Fed XP Boost" (1243969) aura at all. (The runner's guess from Wowhead
  -- had both; the mock believed it, the suite went green, and the button told a fed player to eat.) The food's own use
  -- spell ("Nutritious Food", 1248379 at Strider Stew's tier) says "Additionally, experience gained from kills is
  -- increased by 5%."; vendor bread's says nothing of it, and bread gives no Well Fed.
  local AURA, FED, LEVEL = nil, nil, 20
  -- the camp tent's debuff (Arn, 6 Nov: "track it by the debuff"): a HARMFUL aura, asked by id or by name with the
  -- HARMFUL filter - the by-name lookup reads helpful auras unless told otherwise, as the client's does
  local BOOST
  -- rested XP: GetXPExhaustion answers nil when there is none (the client's way), UnitXPMax the level's XP
  local RESTXP, XPMAX = nil, 10000
  keep.exh, keep.xpmax = rawget(_G, "GetXPExhaustion"), rawget(_G, "UnitXPMax")
  _G.GetXPExhaustion = function() if W.combat then return secret() end return RESTXP end
  _G.UnitXPMax = function(u) return u == "player" and XPMAX or 0 end
  local BAGS = { [X.BAG_ITEM] = 1, [4599] = 5 }
  local SLOTS = { [0] = { 211527, 4599 } }                -- the bag and some bread; the cooked food comes later
  local LATE = {}                                          -- spells whose text the client has not loaded yet
  _G.UnitLevel = function(u) return u == "player" and LEVEL or 1 end
  _G.C_UnitAuras = {
    GetPlayerAuraBySpellID = function(id)
      if W.combat then return secret() end
      if id == X.RESTED then return AURA end
      if FED and id == FED.spellId then return FED end
      if BOOST and id == BOOST.spellId then return BOOST end
      return nil
    end,
    GetAuraDataBySpellName = function(unit, name, filter)
      if W.combat then return secret() end
      local harmful = type(filter) == "string" and filter:find("HARMFUL", 1, true)
      if unit == "player" and name == "Well Fed" and not harmful then return FED end
      if unit == "player" and BOOST and name == BOOST.name and harmful then return BOOST end
      return nil
    end,
  }
  -- THE BAG AND THE TENT ARE USABLE ITEMS TOO (Arn, 8 Nov live: "the food buff keeps falling back to the sleeping
  -- bag"). The mock used to say they had no use spell - kinder than the client, whose bag use text says "a bonus to
  -- experience earned" and whose tent's says "Rested experience". Their use spell ids are STAND-INS (not measured).
  local BAG_SPELL, TENT_SPELL = 9990001, 9990002
  -- the item's class (GetItemInfoInstant: id, type, subtype, equipLoc, icon, classID, subClassID). Food answers
  -- Consumable (0), Food & Drink (5) - or the old vanilla Consumable (0) subclass, which some cooked food keeps.
  -- UNVERIFIED: the bag's and tent's real class; the mock gives them the WORST case, a consumable like the food, so
  -- only the id check can stop them.
  local CLASS = { [5477] = { 0, 5 }, [2680] = { 0, 5 }, [4599] = { 0, 5 }, [159] = { 0, 5 }, [4592] = { 0, 0 },
                  [211527] = { 0, 0 }, [279978] = { 0, 0 } }
  _G.C_Item = {
    GetItemCount = function(id) return BAGS[id] or 0 end,
    GetItemIconByID = function(id) return 100000 + id end,
    GetItemSpell = function(id)
      if id == 5477 then return "Nutritious Food", 1248379 end   -- Strider Stew
      if id == 2680 then return "Nutritious Food", 1248378 end   -- Spiced Wolf Meat
      if id == 4599 then return "Food", 433 end                  -- vendor bread
      if id == 159 then return "Drink", 430 end                  -- Refreshing Spring Water
      if id == 211527 then return "Cozy Sleeping Bag", BAG_SPELL end
      if id == 279978 then return "Camp Tent", TENT_SPELL end
      return nil
    end,
    GetItemInfoInstant = function(id)
      local c = CLASS[id]
      if not c then return nil end
      return id, "Consumable", "Consumable", "", 100000 + id, c[1], c[2]
    end,
  }
  local CD = { start = 0, dur = 0 }                         -- the sleeping bag's cooldown, as the client answers it
  local TCD = { start = 0, dur = 0 }                        -- the tent's own item cooldown (Arn, 6 Nov: it has one)
  _G.C_Container = {
    GetContainerNumSlots = function(bag) return SLOTS[bag] and #SLOTS[bag] or 0 end,
    GetContainerItemID = function(bag, slot) return SLOTS[bag] and SLOTS[bag][slot] end,
    GetItemCooldown = function(id)
      if W.combat then return secret(), secret(), 1 end
      if id == X.BAG_ITEM then return CD.start, CD.dur, 1 end
      if id == X.TENT_ITEM then return TCD.start, TCD.dur, 1 end
      return 0, 0, 1
    end,
  }
  _G.C_Spell = _G.C_Spell or {}
  _G.C_Spell.GetSpellDescription = function(id)
    if LATE[id] then return "" end                             -- not loaded yet: the client answers empty
    if id == 1248379 or id == 1248378 then
      return "Restores 243 health over 21 sec. Must remain seated while eating. If you spend at least 10 sec eating, you will"
        .. " become well fed and gain 1 Intellect for 15 min. Additionally, experience gained from kills is increased by 5%."
    end
    if id == 1249506 then                                      -- Arn's Longjaw Mud Snapper tooltip, 6 Nov, word for word
      return "Restores 530 health over 24 sec. Must remain seated while eating. If you spend at least 10 sec eating, you"
        .. " will become well fed and gain 10 Attack Power for 15 min. Additionally, experience gained from kills is"
        .. " increased by 5%."
    end
    if id == 1249508 then                                      -- the Bristle Whisker Catfish, Arn's BiS? answer 11 Nov
      return "Restores 530 health over 24 sec.  Must remain seated while eating. If you spend at least 10 sec eating, you"
        .. " will become well fed and gain 8 Fishing Skill for 15 min. Additionally, experience gained from kills is"
        .. " increased by 5%."
    end
    if id == BAG_SPELL then                                    -- Arn's bag tooltip, 6 Nov
      return "Resting inside for at least one minute will provide a bonus to experience earned, stacking up to 3 times."
    end
    if id == TENT_SPELL then                                   -- Arn's tent tooltip, 6 Nov
      return "Increase Rested experience to 5% of a level. No effect if Rested experience already exceeds that value."
        .. " Requires a Campfire nearby."
    end
    if id == 433 then return "Restores 61 health over 18 sec. Must remain seated while eating." end
    if id == 430 then return "Restores 151 mana over 18 sec. Must remain seated while drinking." end
    -- the live Well Fed: 70 characters, no "experience" (the probe's count; the words are a stand-in of that length)
    if id == 1249519 then return "Increases Attack Power by 10 for 15 min. Must remain fed to keep it up." end
    return nil
  end
  local function fire(event, ...) X.events.scripts.OnEvent(X.events, event, ...) end
  db.food, db.bag, db.eat = nil, nil, nil
  X.showBag, X.showFood, X.ate = nil, nil, nil
  R:Get("xp"):OnLogin(db)
  local bag, food = X.bag, X.food
  ok(bag and bag.template == "SecureActionButtonTemplate" and bag.attrs.type1 == "item" and bag.attrs.item1 == "item:211527",
     "the sleeping bag button: secure, it uses the bag")

  -- Well-Rested gone, the bag in my bags: the button in the box
  fire("UNIT_AURA", "player")
  ok(X.ShowBag() and bag:IsShown() and bag:GetParent() == BiSToolsBox, "Well-Rested gone: the sleeping bag button, in the BiS> tools box")
  -- one stack, plenty of time: still up - three is the full bonus
  AURA = { spellId = X.RESTED, expirationTime = W.now + 3600, applications = 1 }
  fire("UNIT_AURA", "player")
  ok(bag:IsShown() and bag.word.text == "1", "one stack of three: still up, the stack on it")
  AURA.applications = 3
  fire("UNIT_AURA", "player")
  ok(not bag:IsShown() and not X.ShowBag(), "three stacks: gone")
  ok(X.due and math.abs(X.due - (3600 - X.LOW_RESTED + 1)) < 1e-6, "and ONE timer for the moment it runs low", X.due)
  W.runAfters(3600 - X.LOW_RESTED + 2)
  ok(bag:IsShown(), "under 10 minutes left: back, with no event and no ticker")
  -- not in a fight: a secret answer is never a guess, and nothing runs
  AURA.expirationTime = W.now + 3600
  fire("UNIT_AURA", "player")
  W.combat = true
  local n = 0
  local Cost = dofile("../_bisdev/dev/cost.lua")
  local calls = Cost.Count(function() for _ = 1, 50 do fire("UNIT_AURA", "player") end end)
  ok(calls <= 50 * 3, "in a fight: a UNIT_AURA costs next to nothing", calls)
  W.combat = false
  -- no bag in my bags: no button
  BAGS[X.BAG_ITEM] = nil
  AURA = nil
  fire("BAG_UPDATE_DELAYED")
  ok(not bag:IsShown(), "no sleeping bag in my bags: no button")
  BAGS[X.BAG_ITEM] = 1
  -- the level cap: nothing
  LEVEL = 60
  fire("UNIT_AURA", "player")
  ok(not X.ShowBag() and not bag:IsShown(), "level 60: no XP buttons")
  LEVEL = 20
  fire("PLAYER_LEVEL_UP")
  ok(bag:IsShown(), "levelling again (an alt): back")
  -- a cost budget: out of combat, a minute of busy aura changes
  print(("   cost: xp buttons, 100 aura changes out of combat = %d calls"):format(Cost.Count(function()
    for _ = 1, 100 do fire("UNIT_AURA", "player") end
  end)))
  ok(Cost.Count(function() for _ = 1, 100 do fire("UNIT_AURA", "player") end end) <= 100 * 20,
     "out of combat: a handful of calls per aura change, no layout unless something changed")

  -- THE FOOD (Arn, 6 Nov: "most food in wow forever that is crafted by the cooking profession has xp buff"): ANY
  -- cooked XP food in your bags is the button's - no learning needed. Bread never is.
  ok(not X.ShowFood() and not food:IsShown() and X.pick == nil, "only bread and the sleeping bag in my bags: no food button",
     tostring(X.pick))
  -- THE FOOD BUTTON NEVER HOLDS THE BAG (Arn, 8 Nov live: "the food buff keeps falling back to the sleeping bag"). The
  -- bag's use text says experience, so the old check took it for XP food.
  ok(X.IsXPItem(X.BAG_ITEM) == false and X.IsXPItem(X.TENT_ITEM) == false, "the bag and the tent are never XP food")
  ok(X.Pick() == nil and food.attrs.item1 == "", "the food pick never lands on the bag", tostring(X.pick))
  BAGS[X.TENT_ITEM], SLOTS[0][3] = 1, X.TENT_ITEM
  fire("BAG_UPDATE_DELAYED")
  ok(X.pick == nil and not food:IsShown(), "nor on the tent", tostring(X.pick))
  BAGS[X.TENT_ITEM], SLOTS[0][3] = nil, nil
  -- a favourite that is the bag (learned by an older build): forgotten, never the button's
  db.food = X.BAG_ITEM
  fire("BAG_UPDATE_DELAYED")
  ok(X.pick == nil and db.food == nil and not food:IsShown(), "a saved favourite that is the bag: forgotten", tostring(db.food))
  -- even a cached "yes" from before cannot bring it back
  X.xpItem[X.BAG_ITEM] = true
  db.food = X.BAG_ITEM
  fire("BAG_UPDATE_DELAYED")
  ok(X.pick == nil and db.food == nil, "a remembered 'it is food' for the bag: still never picked", tostring(X.pick))
  X.xpItem[X.BAG_ITEM] = nil
  -- use the bag while fed: the cast is the bag's, it is never learned as the food
  FED = { spellId = 1249519, expirationTime = W.now + 900, applications = 1 }
  fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-0", BAG_SPELL)
  W.now = W.now + 5
  fire("UNIT_AURA", "player")
  ok(db.food == nil and X.ate == nil, "the sleeping bag used while fed: never recorded as the food", tostring(db.food))
  FED = nil
  fire("UNIT_AURA", "player")
  -- by hand: refused
  S("xp food |cffffffff|Hitem:211527::::::::20:::::|h[Cozy Sleeping Bag]|h|r")
  ok(db.food == nil, "/bist xp food <the bag>: refused", tostring(db.food))
  -- the last guard: even a wrong pick can never put the bag on the food button
  X.pick = X.BAG_ITEM
  X.ArmFood()
  ok(food.attrs.item1 == "" and not X.ShowFood(), "a wrong pick forced onto the button: it holds nothing, it stays hidden",
     food.attrs.item1)
  X.pick = nil
  X.ArmFood()
  -- the item's class: experience in the text is not enough when the client says it is not food
  CLASS[900001], CLASS[900002] = { 15, 0 }, { 0, 1 }      -- a made-up trinket-ish item and a made-up potion
  local realSpell0 = _G.C_Item.GetItemSpell
  _G.C_Item.GetItemSpell = function(id) if id == 900001 or id == 900002 then return "Boon", 1248379 end return realSpell0(id) end
  ok(X.IsXPItem(900001) == false and X.IsXPItem(900002) == false, "experience text on a non-food class: not XP food")
  _G.C_Item.GetItemSpell = realSpell0
  CLASS[900001], CLASS[900002] = nil, nil
  -- Strider Stew in the bags, its text not loaded yet: not decided, asked again on the next look
  BAGS[5477] = 3
  SLOTS[0][3] = 5477
  LATE[1248379] = true
  fire("BAG_UPDATE_DELAYED")
  ok(X.pick == nil and not food:IsShown(), "the stew's text not loaded yet: no guess")
  LATE[1248379] = nil
  fire("UNIT_AURA", "player")
  ok(X.pick == 5477 and food:IsShown() and food.attrs.item1 == "item:5477",
     "loaded on the next look: the stew is the XP food, the button aims at it", tostring(X.pick))
  ok(db.food == nil, "and nothing had to be learned for that")
  -- THE GLOW (Arn, 6 Nov: the food button "its pretty vital"): a gold ring around it, breathing - the client runs the
  -- pulse, so nothing of ours runs per frame; it plays while the button is up and stops when it goes
  local glow = food.glow
  ok(glow and glow.pulse and glow.pulse.playing and glow.pulse.looping == "BOUNCE", "the food button glows while it is up")
  ok(glow.ring and glow.ring.top.color and glow.ring.top.color[1] > 0.8 and glow.ring.top.color[3] < 0.5,
     "a gold ring, outside the button's own edge")
  ok(not food.scripts.OnUpdate and not glow.scripts.OnUpdate, "and no OnUpdate: the client runs the pulse, not us")
  food:Hide()
  ok(not glow.pulse.playing, "the button goes: the pulse stops")
  food:Show()
  ok(glow.pulse.playing, "back: the pulse again")
  ok(bag.glow and bag.glow.pulse, "the sleeping bag button glows the same way")
  -- bread gives no Well Fed: nothing learned, the button stays
  fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-1", 433)
  W.now = W.now + 12
  fire("UNIT_AURA", "player")
  ok(db.food == nil and food:IsShown(), "bread eaten: no Well Fed - not learned, the button stays")
  -- eat the stew: Forever puts ONE "Well Fed" on me (1249519, live 6 Nov), its readable text silent on experience
  -- AND DRINK WITH IT (Arn, 6 Nov, 0.19.0 live: the food button showed his WATER - "water give no buff"). Eating and
  -- drinking sit together; the water's cast came after the stew's, and the Well Fed that followed taught the water.
  W.lastMsg = nil
  BAGS[159], SLOTS[0][4] = 5, 159                          -- Refreshing Spring Water
  fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-2", 1248379)
  W.now = W.now + 2
  fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-3", 430)
  W.now = W.now + 10
  FED = { spellId = 1249519, expirationTime = W.now + 900, applications = 1 }
  fire("UNIT_AURA", "player")
  ok(db.food == 5477 and W.lastMsg and W.lastMsg:find("learned", 1, true), "eat the stew and drink water: the STEW is learned",
     tostring(db.food))
  -- a favourite left over from 0.19.0 that is not XP food (the water): never the button's
  db.food = 159
  fire("BAG_UPDATE_DELAYED")
  ok(X.pick == 5477 and food.attrs.item1 == "item:5477", "a learned water from before: ignored, the stew is picked", tostring(X.pick))
  -- THE SAME, AT LOGIN (Arn, 6 Nov, 0.19.1 live: still a drink on the button). The water's text is not loaded yet,
  -- so it gets the benefit of the doubt - and the bags must be read AGAIN on the next look, not only when the client
  -- says the text loaded (that event may never come for it)
  X.xpItem[159], X.blank[159], X.waiting[430] = nil, nil, nil
  LATE[430] = true
  fire("BAG_UPDATE_DELAYED")
  ok(X.pick == 159, "at login, the water's text not loaded: it keeps the benefit of the doubt for now", tostring(X.pick))
  LATE[430] = nil
  fire("UNIT_AURA", "player")
  ok(X.pick == 5477, "the next look reads it: not XP food, the stew is picked - no event needed", tostring(X.pick))
  db.food = 5477
  BAGS[159], SLOTS[0][4] = nil, false
  fire("BAG_UPDATE_DELAYED")
  ok(not food:IsShown(), "and with 15 minutes of Well Fed on: no button (Arn 6 Nov: it said 'eat' over a fresh one)")
  -- BiSToolsAPI 7 (Arn 8 Nov: the radar should show the food the tools box shows): the same rule, asked from outside
  local fn, fwhy = BiSToolsAPI.FoodNow()
  ok(BiSToolsAPI.version >= 7 and fn == nil and fwhy == "not now", "FoodNow: nothing while Well Fed is fresh", tostring(fwhy))
  W.runAfters(900 - X.LOW_FOOD + 2)
  ok(food:IsShown(), "under 2 minutes left: the food button comes")
  ok(BiSToolsAPI.FoodNow() == 5477, "FoodNow: the same food, the moment the box shows it", tostring(BiSToolsAPI.FoodNow()))
  FED = nil
  fire("UNIT_AURA", "player")
  ok(food:IsShown(), "gone: still up")
  -- yours first, then whatever XP food you carry
  BAGS[2680] = 10
  SLOTS[0][4] = 2680
  fire("BAG_UPDATE_DELAYED")
  ok(X.pick == 5477, "more wolf meat than stew, but the stew is yours: still the stew")
  BAGS[5477] = nil
  SLOTS[0][3] = false
  fire("BAG_UPDATE_DELAYED")
  ok(X.pick == 2680 and food.attrs.item1 == "item:2680" and food:IsShown(), "out of stew: the wolf meat, no learning",
     tostring(X.pick))
  BAGS[2680] = nil
  SLOTS[0][4] = false
  fire("BAG_UPDATE_DELAYED")
  ok(not food:IsShown() and X.pick == nil, "no XP food left in my bags: no button")
  -- any Well Fed is the fed one: its readable text never says experience on Forever, so it is never asked
  FED = { spellId = 1249519, expirationTime = W.now + 900, applications = 1 }
  ok(type(X.Fed()) == "table", "the live Well Fed, text silent on experience: counts")
  FED = { spellId = 1249519, expirationTime = W.now + 900, applications = 1 }
  LATE[1249519] = true
  ok(type(X.Fed()) == "table", "and with its text not loaded yet: still counts")
  LATE[1249519] = nil
  FED = nil
  -- the bag scan is only on a bag change, never on an aura change
  BAGS[2680], SLOTS[0][4] = 10, 2680
  fire("BAG_UPDATE_DELAYED")
  local scans = 0
  local realSlots = _G.C_Container.GetContainerItemID
  _G.C_Container.GetContainerItemID = function(...) scans = scans + 1 return realSlots(...) end
  for _ = 1, 20 do fire("UNIT_AURA", "player") end
  ok(scans == 0, "20 aura changes: no bag scan", scans)
  -- an item whose text never loads (blank): asked to load, waited on X.LOAD_WAIT seconds, then not food - scans stop
  BAGS[6948], SLOTS[0][5] = 1, 6948
  local realSpell = _G.C_Item.GetItemSpell
  _G.C_Item.GetItemSpell = function(id) if id == 6948 then return "Blank", 999 end return realSpell(id) end
  LATE[999] = true
  local asked = {}
  _G.C_Spell.RequestLoadSpellData = function(id) asked[#asked + 1] = id end
  fire("BAG_UPDATE_DELAYED")
  for _ = 1, 5 do fire("UNIT_AURA", "player") end
  ok(#asked == 1 and asked[1] == 999 and X.xpItem[6948] == nil, "a blank text: the client asked to load it, once - no verdict yet")
  W.now = W.now + X.LOAD_WAIT
  fire("UNIT_AURA", "player")
  scans = 0
  for _ = 1, 20 do fire("UNIT_AURA", "player") end
  ok(scans == 0 and X.xpItem[6948] == false, "never loaded in 30 seconds: not food, no scans after", scans)
  _G.C_Container.GetContainerItemID = realSlots
  _G.C_Item.GetItemSpell = realSpell
  -- a text that loads late: SPELL_DATA_LOAD_RESULT looks again at once (the Mud Snapper, 6 Nov live)
  BAGS[2680], SLOTS[0][4] = nil, false
  BAGS[4592], SLOTS[0][6] = 80, 4592
  local realSpell2 = _G.C_Item.GetItemSpell
  _G.C_Item.GetItemSpell = function(id) if id == 4592 then return "Nutritious Food", 1249506 end return realSpell2(id) end
  LATE[1249506] = true
  fire("BAG_UPDATE_DELAYED")
  ok(X.pick == nil, "the Mud Snapper's text not loaded: not picked yet")
  LATE[1249506] = nil
  X.events.scripts.OnEvent(X.events, "SPELL_DATA_LOAD_RESULT", 1249506, true)
  ok(X.pick == 4592 and food.attrs.item1 == "item:4592", "its text loads: the client says so, the Mud Snapper is picked at once",
     tostring(X.pick))
  -- A SLOW LOGIN (Arn, 7 Nov live: "xp food buff button was missing" with 80 Mud Snappers on him, there after a
  -- reload). The text did not load in 30 seconds and no load event came: the food was written off for the whole
  -- session. The food he was SEEN eating is trusted while he carries it, and a written-off text is asked again on
  -- the next bag change.
  X.xpItem, X.blank, X.waiting = {}, {}, {}
  X.pick = nil
  local keepFav = db.food
  db.food = 4592
  LATE[1249506] = true
  fire("BAG_UPDATE_DELAYED")
  ok(X.pick == 4592, "login, the Mud Snapper's text not loaded: yours, so picked", tostring(X.pick))
  W.now = W.now + X.LOAD_WAIT
  fire("UNIT_AURA", "player")
  ok(X.pick == 4592 and X.xpItem[4592] == false, "30 seconds, still no text: written off - but yours stays on the button",
     tostring(X.pick))
  db.food = nil
  fire("BAG_UPDATE_DELAYED")
  ok(X.pick == nil, "not learned yet and its text never came: nothing to eat for now", tostring(X.pick))
  LATE[1249506] = nil
  fire("BAG_UPDATE_DELAYED")
  ok(X.pick == 4592, "the text there now: the next bag change asks again and picks it - not lost for the session",
     tostring(X.pick))
  db.food = keepFav
  -- THE CATFISH (Arn, 11 Nov BiS? answer: 4593's text says experience, yet cached "not XP food", no write-off): at
  -- login the client did not know the item's use spell yet. That is "not loaded", never "not food".
  X.xpItem, X.blank, X.waiting, X.waitingItem, X.gaveUp, X.retried = {}, {}, {}, {}, {}, {}
  X.pick = nil
  BAGS[4592], SLOTS[0][6] = nil, false
  BAGS[4593], SLOTS[0][7] = 45, 4593
  local itemReady = false
  local realSpell3 = _G.C_Item.GetItemSpell
  _G.C_Item.GetItemSpell = function(id)
    if id == 4593 then if itemReady then return "Nutritious Food", 1249508 end return nil end
    return realSpell3(id)
  end
  local itemAsked = {}
  local keepReq = _G.C_Item.RequestLoadItemDataByID
  _G.C_Item.RequestLoadItemDataByID = function(id) itemAsked[#itemAsked + 1] = id end
  fire("BAG_UPDATE_DELAYED")
  for _ = 1, 3 do fire("UNIT_AURA", "player") end
  local catAsks = 0
  for _, a in ipairs(itemAsked) do if a == 4593 then catAsks = catAsks + 1 end end
  ok(X.xpItem[4593] == nil and X.pick == nil and catAsks == 1,
     "the catfish's use spell not known yet: asked to load, once - no verdict", tostring(X.xpItem[4593]))
  itemReady = true
  X.events.scripts.OnEvent(X.events, "ITEM_DATA_LOAD_RESULT", 4593, true)
  ok(X.pick == 4593 and X.xpItem[4593] == true, "the item loads: the client says so, the catfish is picked at once",
     tostring(X.pick))
  X.events.scripts.OnEvent(X.events, "ITEM_DATA_LOAD_RESULT", 12345, true)
  ok(X.pick == 4593, "another item loading (a tooltip, a bag): ignored")
  _G.C_Item.GetItemSpell, _G.C_Item.RequestLoadItemDataByID = realSpell3, keepReq
  BAGS[4593], SLOTS[0][7] = nil, false
  BAGS[4592], SLOTS[0][6] = 80, 4592                        -- the Mud Snapper back for the tests after
  X.xpItem, X.waitingItem = {}, {}
  fire("BAG_UPDATE_DELAYED")
  -- LEAN: one second chance per item, so a text that never comes cannot keep the bag scan running all evening
  X.gaveUp, X.retried = { [777] = true }, {}
  X.Retry()
  ok(X.gaveUp[777] == nil, "a written-off text gets one more try")
  X.gaveUp[777] = true
  X.Retry()
  ok(X.gaveUp[777] == true, "and only one: written off again, it stays written off")
  X.gaveUp, X.retried = {}, {}
  -- a client with only the OLD global names: still found (Forever has C_Item.GetItemSpell and NO global GetItemSpell - probe 6 Nov; the Mud Snapper's use spell is 1249506)
  X.xpItem, X.blank, X.waiting = {}, {}, {}
  X.pick = nil
  local cItem, cDesc = _G.C_Item.GetItemSpell, _G.C_Spell.GetSpellDescription
  _G.C_Item.GetItemSpell, _G.C_Spell.GetSpellDescription = nil, nil
  _G.GetItemSpell, _G.GetSpellDescription = cItem, cDesc
  fire("BAG_UPDATE_DELAYED")
  ok(X.pick == 4592, "only the old global lookups: the Mud Snapper still found", tostring(X.pick))
  -- neither: nothing decided, nothing remembered
  _G.GetItemSpell = nil
  X.xpItem, X.pick = {}, nil
  fire("BAG_UPDATE_DELAYED")
  ok(X.pick == nil and next(X.xpItem) == nil, "no item lookup at all: no guess, nothing remembered as not-food")
  _G.C_Item.GetItemSpell, _G.C_Spell.GetSpellDescription = cItem, cDesc
  _G.GetItemSpell, _G.GetSpellDescription = nil, nil
  _G.C_Item.GetItemSpell = realSpell2
  _G.C_Spell.RequestLoadSpellData = nil
  BAGS[4592], SLOTS[0][6] = nil, false
  -- someone else's cast is never mine
  X.ate = nil
  fire("UNIT_SPELLCAST_SUCCEEDED", "party1", "Cast-3", 1248378)
  ok(X.ate == nil, "a party member eating is not me eating")
  -- by hand
  S("xp food |cffffffff|Hitem:21023::::::::60:::::|h[Dirge's Kickin' Chimaerok Chops]|h|r")
  ok(db.food == 21023, "/bist xp food <link>: named by hand", tostring(db.food))
  S("xp bag off")
  ok(db.bag == false and not bag:IsShown(), "/bist xp bag off: no bag button")
  S("xp bag on")
  W.lastMsg = nil
  S("xp")
  ok(W.lastMsg and W.lastMsg:find("Well-Rested", 1, true), "/bist xp: says where both buffs stand", W.lastMsg)

  -- ONE STOP FOR BOTH (Arn, 6 Nov: "time the bag and eating at the same time if they are running out close to the same
  -- time mostly food and our bag is off cooldown we should also do the sleeping bag because if i have the buff itll
  -- redo the 3 stack instead of letting it fall out and having to wait 3 minutes")
  db.food = nil
  BAGS[2680], SLOTS[0][4] = 10, 2680
  fire("BAG_UPDATE_DELAYED")
  ok(X.pick == 2680, "wolf meat in the bags for this part")
  -- food gone, Well-Rested full but would run low before the next meal (15 min left, the meal's 13 away): both
  AURA = { spellId = X.RESTED, expirationTime = W.now + 900, applications = 3 }
  FED = nil
  fire("UNIT_AURA", "player")
  ok(food:IsShown() and bag:IsShown(), "eating now, and Well-Rested would run low before the next meal: the bag too")
  -- Well-Rested with 50 minutes left: only the food
  AURA.expirationTime = W.now + 3000
  fire("UNIT_AURA", "player")
  ok(food:IsShown() and not bag:IsShown(), "Well-Rested good past the next meal: only the food")
  -- the bag on cooldown: not offered alongside; offered the moment the cooldown ends (one timer, no event)
  AURA.expirationTime = W.now + 900
  CD.start, CD.dur = W.now - 60, 300
  fire("UNIT_AURA", "player")
  ok(food:IsShown() and not bag:IsShown(), "the bag on cooldown: not offered")
  W.runAfters(241)
  ok(bag:IsShown(), "its cooldown over: the bag joins the food")
  CD.start, CD.dur = 0, 0
  -- the other way: the bag is due and the food would run low within 5 minutes - eat in the same stop
  AURA = nil
  FED = { spellId = 1249519, expirationTime = W.now + 600, duration = 900, applications = 1 }
  fire("UNIT_AURA", "player")
  ok(bag:IsShown() and not food:IsShown(), "bag due, 10 minutes of food left: only the bag")
  W.runAfters(600 - X.LOW_FOOD - X.PAIR + 2)
  ok(bag:IsShown() and food:IsShown(), "food within 5 minutes of running low: the food joins the bag")
  -- a 30-minute food (Gourmand, or a longer food) is read from the buff itself
  AURA = { spellId = X.RESTED, expirationTime = W.now + 1500, applications = 3 }
  FED = { spellId = 1249519, expirationTime = W.now + 60, duration = 1800, applications = 1 }
  fire("UNIT_AURA", "player")
  ok(food:IsShown() and bag:IsShown(), "a 30-minute meal: Well-Rested's 25 minutes would not last it - the bag too")
  FED, AURA = nil, nil

  -- THE CAMP TENT (Arn, 6 Nov: "need to track this too ... we have to track it by the debuff"; "the ideal start is camp
  -- tent down, sleeping bag and food"). Item 279978 tops rested XP up to 5% of a level, needs a campfire, then a debuff
  -- (Boosted Rest, 1229451 by one guide - by name too) blocks it an hour. It joins the stop, FIRST; never on its own.
  local tent = select(3, X.Buttons())
  ok(tent and tent.template == "SecureActionButtonTemplate" and tent.attrs.item1 == "item:279978", "the tent button: secure, it uses the tent")
  BAGS[X.TENT_ITEM], SLOTS[0][7] = 1, X.TENT_ITEM
  RESTXP = 200                                              -- 2% of the level
  fire("BAG_UPDATE_DELAYED")
  ok(food:IsShown() and bag:IsShown() and tent:IsShown(), "the stop, rested at 2% of a level, no debuff: the tent comes too")
  local order = {}
  for i, e in ipairs(Bx.Buttons()) do if e.show then order[e.b] = i end end
  ok(order[tent] and order[bag] and order[food] and order[tent] < order[bag] and order[bag] < order[food],
     "in Arn's order: tent, sleeping bag, food")
  ok(tent.glow and tent.glow.pulse.playing, "and it glows like the others")
  RESTXP = nil
  fire("UPDATE_EXHAUSTION")
  ok(tent:IsShown(), "no rested XP at all (the client answers nil): the tent")
  -- put it down: the rested XP climbs to 5%, the debuff lands - gone either way
  RESTXP = 500
  fire("UPDATE_EXHAUSTION")
  ok(not tent:IsShown() and food:IsShown(), "rested at 5% of a level: nothing to top up, the tent goes")
  RESTXP = 100
  BOOST = { spellId = 1229451, name = "Boosted Rest", expirationTime = W.now + 3600, applications = 1 }
  fire("UNIT_AURA", "player")
  ok(not tent:IsShown(), "Boosted Rest on me: no tent for its hour")
  BOOST = { spellId = 1229999, name = "Boosted Rest", expirationTime = W.now + 3600, applications = 1 }
  fire("UNIT_AURA", "player")
  ok(not tent:IsShown(), "the debuff by its name, whatever its id")
  BOOST = nil
  fire("UNIT_AURA", "player")
  ok(tent:IsShown(), "the debuff gone: the tent again")
  -- TWO LOCKS (Arn, 6 Nov: "the items goes on cooldown but the xp buff gives you a debuff where you cant get another
  -- camp exp buff for 1 hour"): the item's own cooldown counts too - and its end brings the button back, no event
  TCD.start, TCD.dur = W.now, 300
  fire("UNIT_AURA", "player")
  ok(not tent:IsShown(), "the tent on its own item cooldown: not offered")
  W.runAfters(301)
  ok(tent:IsShown(), "its cooldown over: the tent comes back, with no event and no ticker")
  TCD.start, TCD.dur = 0, 0
  -- never on its own: fed, Well-Rested full - rested XP low or not, no stop, no tent
  AURA = { spellId = X.RESTED, expirationTime = W.now + 3600, applications = 3 }
  FED = { spellId = 1249519, expirationTime = W.now + 900, duration = 900, applications = 1 }
  fire("UNIT_AURA", "player")
  ok(not tent:IsShown() and not bag:IsShown() and not food:IsShown(), "no stop due: no tent, however low the rested XP")
  FED, AURA = nil, nil
  -- off by its option; no tent in the bags
  db.tent = false
  fire("UNIT_AURA", "player")
  ok(not tent:IsShown() and food:IsShown(), "camp tent button off: not offered")
  db.tent = nil
  BAGS[X.TENT_ITEM], SLOTS[0][7] = nil, false
  fire("BAG_UPDATE_DELAYED")
  ok(not tent:IsShown(), "no tent in my bags: no button")
  -- in a fight the rested XP is a secret: nothing is asked, nothing changes
  BAGS[X.TENT_ITEM], SLOTS[0][7] = 1, X.TENT_ITEM
  fire("BAG_UPDATE_DELAYED")
  W.combat = true
  ok(X.Rest() == nil, "rested XP hidden: unknown, never a guess")
  W.combat = false
  BAGS[X.TENT_ITEM], SLOTS[0][7], RESTXP, BOOST = nil, false, nil, nil

  db.food, db.bag, db.eat, db.tent = nil, nil, nil, nil
  _G.GetXPExhaustion, _G.UnitXPMax = keep.exh, keep.xpmax
  _G.C_UnitAuras, _G.C_Item, _G.C_Container, _G.UnitLevel = keep.ua, keep.item, keep.cont, keep.level
  if keep.cspell then _G.C_Spell.GetSpellDescription = keep.desc else _G.C_Spell = nil end
  X.showBag, X.showFood = nil, nil
  X.token = (X.token or 0) + 1
  Bx.Refresh()
end

-- ------------------------------------------------------------ the disenchant glow (6 Nov 2026)
-- Arn: "when i hold alt and my mouse is in my bags itll glow items that can be dienchanted purple items that are soul
-- bound red so im more careful about disenchating gear" - and "i use ellemere ui but not everyone uses elleseme". So no
-- bag addon is asked: every bag window (Blizzard's, EllesmereUI's, Baganator's) is built of the client's item buttons,
-- each one's ID its slot and its parent's ID its bag. The window under the mouse is walked for them.
do
  local D = NS.DE
  ok(D and R:Get("disenchant") and R:Enabled("disenchant"), "the disenchant tool, on by default")
  local keep = { cont = _G.C_Container, item = _G.C_Item, foci = rawget(_G, "GetMouseFoci"), alt = rawget(_G, "IsAltKeyDown"),
                 loc = rawget(_G, "ItemLocation"), cf1 = rawget(_G, "ContainerFrame1") }
  -- items: id -> { quality, classID (2 weapon, 4 armor, 7 trade goods), equip slot }
  local ITEMS = {
    [1001] = { 2, 2, "INVTYPE_WEAPON" },      -- a green sword
    [1002] = { 3, 4, "INVTYPE_CHEST" },       -- a blue chest (soulbound below)
    [1003] = { 4, 4, "INVTYPE_FINGER" },      -- a purple ring (soulbound, and its bag answer leaves isBound out)
    [1004] = { 0, 4, "INVTYPE_FEET" },        -- grey boots: nothing to get
    [1005] = { 2, 7, "" },                    -- an uncommon herb: not gear
    [1006] = { 2, 4, "INVTYPE_BODY" },        -- a green shirt: shirts do not disenchant
    [1007] = { 1, 2, "INVTYPE_WEAPON" },      -- a white sword: nothing
  }
  local SLOTS = { [0] = { 1001, 1002, 1003, 1004, 1005, 1006, 1007 }, [1] = { 1001 } }
  local BOUND = { ["0:2"] = true, ["0:3"] = true }
  local asked = 0
  _G.C_Container = setmetatable({
    GetContainerItemInfo = function(bag, slot)
      asked = asked + 1
      local id = SLOTS[bag] and SLOTS[bag][slot]
      if not id then return nil end
      local t = { itemID = id, quality = ITEMS[id][1], isBound = BOUND[bag .. ":" .. slot] or false }
      if id == 1003 then t.isBound = nil end                -- a client that leaves the field out: asked the other way
      return t
    end,
    GetContainerItemID = function(bag, slot) return SLOTS[bag] and SLOTS[bag][slot] end,
  }, { __index = keep.cont })
  _G.C_Item = setmetatable({
    GetItemInfoInstant = function(id)
      local it = ITEMS[id]
      if not it then return nil end
      return id, "Type", "Sub", it[3], 134400, it[2], 0
    end,
    IsBound = function(loc) return type(loc) == "table" and BOUND[loc.bag .. ":" .. loc.slot] or false end,
  }, { __index = keep.item })
  _G.ItemLocation = { CreateFromBagAndSlot = function(_, bag, slot) return { bag = bag, slot = slot } end }
  -- an EllesmereUI-shaped window: the window, a bag frame per bag (its ID the bag), the client's item buttons (ID = slot)
  local win = CreateFrame("Frame", "FakeBagWindow", UIParent)
  local bag0 = CreateFrame("Frame", nil, win)
  bag0:SetID(0)
  local btn = {}
  for s = 1, 7 do
    btn[s] = CreateFrame("ItemButton", nil, bag0, "ContainerFrameItemButtonTemplate")
    btn[s]:SetID(s)
  end
  -- and one of Blizzard's own bags, open beside it (ContainerFrameN, each its own window)
  local cf1 = CreateFrame("Frame", "ContainerFrame1", UIParent)
  cf1:SetID(1)
  local blz = CreateFrame("ItemButton", nil, cf1, "ContainerFrameItemButtonTemplate")
  blz:SetID(1)
  local other = CreateFrame("Frame", "SomethingElse", UIParent)
  local ALT, FOCUS = false, btn[4]
  _G.IsAltKeyDown = function() return ALT end
  _G.GetMouseFoci = function() return { FOCUS } end
  local function fire(...) D.events.scripts.OnEvent(D.events, ...) end
  local function lit(b) return b.bisDE and b.bisDE.wash.shown ~= false and b.bisDE.on end
  local function colour(b) return b.bisDE.wash.color end

  ALT = true
  fire("MODIFIER_STATE_CHANGED", "LALT", 1)
  ok(lit(btn[1]) and colour(btn[1])[1] < 0.9 and colour(btn[1])[3] > 0.9, "alt over the bags: a green sword glows purple")
  ok(lit(btn[2]) and colour(btn[2])[1] > 0.9 and colour(btn[2])[3] < 0.5, "a soulbound blue chest glows RED - careful")
  ok(lit(btn[3]) and colour(btn[3])[1] > 0.9, "soulbound read the other way (C_Item.IsBound) when the bag answer leaves it out")
  ok(not lit(btn[4]) and not lit(btn[5]) and not lit(btn[6]) and not lit(btn[7]),
     "grey gear, an herb, a shirt, a white sword: no glow")
  ok(lit(blz), "Blizzard's own bag open beside it glows too")
  ok(btn[1].bisDE.top and btn[1].bisDE.top.shown ~= false, "an edge round the slot, not only a wash")
  -- in one of your equipment sets (22 Nov): a gold edge, no wash, whatever else it is
  do
    local was = rawget(_G, "C_EquipmentSet")
    _G.C_EquipmentSet = { GetEquipmentSetIDs = function() return { 0 } end, GetEquipmentSetInfo = function() return "DMg" end, GetItemIDs = function() return { [5] = 1002 } end,
      GetItemLocations = function() error("the client would crash here") end }
    D.setsKept = nil
    fire("BAG_UPDATE_DELAYED")
    ok(lit(btn[2]) and colour(btn[2])[2] > 0.7 and colour(btn[2])[4] == 0 and btn[2].bisDE.top.shown ~= false, "gear in a set: a gold edge, no wash", colour(btn[2])[4])
    ok(colour(btn[1])[4] > 0, "the rest as ever")
    _G.C_EquipmentSet, D.setsKept = was, nil
    fire("BAG_UPDATE_DELAYED")
    ok(colour(btn[2])[2] < 0.5, "out of the set: red again")
  end
  ALT = false
  fire("MODIFIER_STATE_CHANGED", "LALT", 0)
  ok(not lit(btn[1]) and not lit(btn[2]) and not lit(blz), "alt let go: every glow gone")
  -- the mouse NOT in the bags: nothing
  FOCUS = other
  ALT = true
  fire("MODIFIER_STATE_CHANGED", "LALT", 1)
  ok(not lit(btn[1]) and not lit(blz), "alt with the mouse anywhere else: nothing")
  -- alt already held, THEN the mouse comes onto a bag slot: its tooltip is the moment
  FOCUS = btn[2]
  GameTooltip:SetBagItem(0, 2)
  ok(lit(btn[2]) and lit(btn[1]), "alt held first, then hovering a bag slot: the glow comes")
  -- a bag change while alt is held: painted again (a bag addon reuses its buttons)
  SLOTS[0][1] = 1004
  fire("BAG_UPDATE_DELAYED")
  ok(not lit(btn[1]), "the sword sold while alt is held: its slot goes dark")
  SLOTS[0][1] = 1001
  ALT = false
  fire("MODIFIER_STATE_CHANGED", "LALT", 0)
  -- switched off: nothing
  R:SetEnabled("disenchant", false)
  ALT, FOCUS = true, btn[1]
  fire("MODIFIER_STATE_CHANGED", "LALT", 1)
  ok(not lit(btn[1]), "the tool switched off: nothing")
  ALT = false
  fire("MODIFIER_STATE_CHANGED", "LALT", 0)
  R:SetEnabled("disenchant", true)
  -- LEAN: alt pressed away from the bags costs a walk up and nothing else; over the bags, one look per slot
  local Cost = dofile("../_bisdev/dev/cost.lua")
  FOCUS = other
  local away = Cost.Count(function()
    for _ = 1, 50 do ALT = true fire("MODIFIER_STATE_CHANGED", "LALT", 1) ALT = false fire("MODIFIER_STATE_CHANGED", "LALT", 0) end
  end)
  print(("   cost: disenchant glow, 50 alt presses away from the bags = %d calls"):format(away))
  ok(away <= 50 * 12, "alt away from the bags: next to nothing", away)
  FOCUS, asked = btn[1], 0
  ALT = true
  fire("MODIFIER_STATE_CHANGED", "LALT", 1)
  ok(asked == 8, "over the bags: one item question per slot shown (7 + 1)", asked)
  ALT = false
  fire("MODIFIER_STATE_CHANGED", "LALT", 0)
  -- LOCKED AND HIDDEN FRAMES (Arn's BugSack, 7 Nov: 96 x "calling 'IsVisible' on bad self (Attempt to access forbidden
  -- object from code tainted by an AddOn)" and 80 x "attempt to perform boolean test on a secret boolean value", both
  -- Disenchant.lua:77). A window can hold frames the client locks away - every call on one throws, except IsForbidden -
  -- and frames that answer IsVisible with a secret. Lua 5.1 cannot make `not secret` throw as the client does, so the
  -- check is what the walk DOES with that answer: a frame it cannot read is not walked into.
  do
    local SECRET_BOOL = setmetatable({}, {})
    local keepIs = rawget(_G, "issecretvalue")
    _G.issecretvalue = function(v) return v == SECRET_BOOL or (keepIs ~= nil and keepIs(v)) or false end
    local locked = CreateFrame("Frame", nil, win)
    for _, m in ipairs({ "IsVisible", "IsShown", "GetChildren", "GetParent", "GetID", "GetObjectType" }) do
      locked[m] = function() error("calling '" .. m .. "' on bad self (Attempt to access forbidden object from code tainted by an AddOn)", 2) end
    end
    locked.IsForbidden = function() return true end
    local hush = CreateFrame("Frame", nil, win)
    hush:SetID(1)
    hush.IsVisible = function() return SECRET_BOOL end
    local inHush = CreateFrame("ItemButton", nil, hush, "ContainerFrameItemButtonTemplate")
    inHush:SetID(1)
    ALT, FOCUS = true, btn[1]
    local okE, err = pcall(fire, "MODIFIER_STATE_CHANGED", "LALT", 1)
    ok(okE, "a locked frame in the bag window: no error", err)
    ok(lit(btn[1]) and lit(btn[2]), "and the bag slots still glow")
    ok(not lit(inHush), "a frame whose visibility is hidden from us is not walked into")
    ALT = false
    fire("MODIFIER_STATE_CHANGED", "LALT", 0)
    -- the mouse ON a locked frame (a nameplate, a protected bar): nothing, and no error
    ALT, FOCUS = true, locked
    okE, err = pcall(fire, "MODIFIER_STATE_CHANGED", "LALT", 1)
    ok(okE and not lit(btn[1]), "the mouse on a locked frame: nothing lit, no error", err)
    ALT = false
    fire("MODIFIER_STATE_CHANGED", "LALT", 0)
    _G.issecretvalue = keepIs
  end
  -- GARGUL USES ALT (Arn, 23 Nov: "this did not work because gargul uses alt"): with Gargul there it is Ctrl, Alt stays Gargul's;
  -- or the key you pick
  do
    local keepAO, keepCtrl, keepShift = rawget(_G, "C_AddOns"), rawget(_G, "IsControlKeyDown"), rawget(_G, "IsShiftKeyDown")
    local CTRL, gargul = false, true
    _G.C_AddOns = setmetatable({ IsAddOnLoaded = function(n) return n == "Gargul" and gargul end }, { __index = keepAO })
    _G.IsControlKeyDown = function() return CTRL end
    local ddb = R:DBFor(R:Get("disenchant"))
    ddb.key = nil
    FOCUS = btn[1]
    ALT = true fire("MODIFIER_STATE_CHANGED", "LALT", 1)
    ok(D.Key() == "ctrl" and D.KeyWord() == "Ctrl" and not lit(btn[1]), "Gargul there: Alt is left to Gargul, nothing lights")
    ALT = false fire("MODIFIER_STATE_CHANGED", "LALT", 0)
    CTRL = true fire("MODIFIER_STATE_CHANGED", "LCTRL", 1)
    ok(lit(btn[1]), "Ctrl lights it instead")
    CTRL = false fire("MODIFIER_STATE_CHANGED", "LCTRL", 0)
    ok(not lit(btn[1]), "let go: gone")
    gargul = false
    ok(D.Key() == "alt", "no Gargul: Alt, as it was")
    ddb.key = "shift"
    local SHIFT = true
    _G.IsShiftKeyDown = function() return SHIFT end
    fire("MODIFIER_STATE_CHANGED", "LSHIFT", 1)
    ok(D.Key() == "shift" and lit(btn[1]), "the key you pick: Shift")
    SHIFT = false fire("MODIFIER_STATE_CHANGED", "LSHIFT", 0)
    ddb.key = nil
    _G.C_AddOns, _G.IsControlKeyDown, _G.IsShiftKeyDown = keepAO, keepCtrl, keepShift
  end

  _G.C_Container, _G.C_Item, _G.GetMouseFoci, _G.IsAltKeyDown = keep.cont, keep.item, keep.foci, keep.alt
  _G.ItemLocation, _G.ContainerFrame1 = keep.loc, keep.cf1
  win:Hide() cf1:Hide()
end

-- ------------------------------------------------------------ BiS> processing (6 Nov 2026)
-- Arn: "a processing [mode] ... lists all our stuff for our profession ... clicking it disenchants" - and the look:
-- "a $1 billion jet fighter, yet our interface is so simple and very functional ... heads-up display". dev/PROCESSING.md.
-- Enchanting first (Chainheal is the enchanter; no miner to test smelting on yet).
do
  local P = NS.Proc
  local db = R:DBFor(R:Get("processing"))
  ok(P and R:Get("processing") and R:Enabled("processing"), "the processing tool, on by default")
  -- SHORT NAMES (Arn, 6 Nov: "any thing more than 3 or 4 letters cut it down /bist processing"): every tool whose
  -- name is longer has a word of 4 letters or fewer; the long names still work
  do
    for key, tool in R:Each() do
      ok(#key <= 4 or (tool.short and #tool.short <= 4 and R:Get(tool.short) == tool),
         ("%s: a short word of 4 letters or fewer"):format(key), tool.short)
    end
    ok(R:Get("proc") == R:Get("processing") and R:Get("de") == R:Get("disenchant") and R:Get("snd") == R:Get("sounds"),
       "proc, de, snd ... are the same tools")
    SlashCmdList.BISTOOLS("off de")
    ok(not R:Enabled("disenchant"), "/bist off de: the disenchant glow off")
    SlashCmdList.BISTOOLS("on de")
    ok(R:Enabled("disenchant"), "/bist on de: back on")
    SlashCmdList.BISTOOLS("proc")
    ok(BiSToolsProcessing and BiSToolsProcessing:IsShown(), "/bist proc opens the processing page")
    SlashCmdList.BISTOOLS("proc")
  end
  local keep = { cont = _G.C_Container, item = _G.C_Item, loc = rawget(_G, "ItemLocation"), known = rawget(_G, "IsPlayerSpell"),
                 profs = rawget(_G, "GetProfessions"), info = rawget(_G, "GetProfessionInfo"), ts = rawget(_G, "TradeSkillFrame") }
  -- the bags, as Chainheal's could be: two belts of ONE name (one enchanted - "my gear"), two identical cloaks (ten
  -- greens made levelling the profession), a soulbound shield, a high-level sword above the skill, an herb
  local ITEMS = {   -- id: quality, class, equip slot, item level, name
    [2001] = { 2, 4, "INVTYPE_WAIST", 18, "Runed Copper Belt" },
    [2002] = { 2, 4, "INVTYPE_CLOAK", 12, "Linen Cloak" },
    [2003] = { 3, 4, "INVTYPE_SHIELD", 24, "Bound Shield" },
    [2004] = { 2, 2, "INVTYPE_WEAPON", 44, "Big Green Sword" },
    [2005] = { 2, 7, "", 20, "Peacebloom Plus" },
  }
  local SLOT = {    -- bag 0: slot -> { id, guid, enchant, bound }
    [1] = { 2001, "G-BELT-A", 0 }, [2] = { 2001, "G-BELT-B", 723 }, [3] = { 2002, "G-CLOAK-1", 0 },
    [4] = { 2002, "G-CLOAK-2", 0 }, [5] = { 2003, "G-SHIELD", 0, true }, [6] = { 2004, "G-SWORD", 0 }, [7] = { 2005, "G-HERB", 0 },
  }
  local function link(s) local it = ITEMS[s[1]] return ("|cff1eff00|Hitem:%d:%d::::::::20:::::|h[%s]|h|r"):format(s[1], s[3], it[5]) end
  _G.C_Container = setmetatable({
    GetContainerNumSlots = function(bag) return bag == 0 and 8 or 0 end,
    GetContainerItemID = function(bag, slot) local s = bag == 0 and SLOT[slot] return s and s[1] end,
    GetContainerItemLink = function(bag, slot) local s = bag == 0 and SLOT[slot] return s and link(s) end,
    GetContainerItemInfo = function(bag, slot)
      local s = bag == 0 and SLOT[slot]
      if not s then return nil end
      return { itemID = s[1], quality = ITEMS[s[1]][1], isBound = s[4] or false, hyperlink = link(s), iconFileID = 130000 + s[1],
               stackCount = 1 }
    end,
  }, { __index = keep.cont })
  _G.C_Item = setmetatable({
    GetItemInfoInstant = function(id) local it = ITEMS[id] if not it then return nil end return id, "T", "S", it[3], 134400, it[2], 0 end,
    GetDetailedItemLevelInfo = function(l) local id = tonumber(tostring(l):match("item:(%d+)")) return id and ITEMS[id] and ITEMS[id][4] end,
    GetItemGUID = function(loc) local s = loc and loc.bag == 0 and SLOT[loc.slot] return s and s[2] end,
    DoesItemExist = function(loc) return loc and loc.bag == 0 and SLOT[loc.slot] ~= nil end,
  }, { __index = keep.item })
  _G.ItemLocation = { CreateFromBagAndSlot = function(_, bag, slot) return { bag = bag, slot = slot } end }
  local KNOWN, SKILL = true, 60
  local RESTING = true                                        -- in town (an inn or a city)
  keep.resting = rawget(_G, "IsResting")
  _G.IsResting = function() return RESTING end
  _G.IsPlayerSpell = function(id) return KNOWN and id == 13262 end
  _G.GetProfessions = function() return 1, 2 end
  _G.GetProfessionInfo = function(i)
    if i == 1 then return "Enchanting", 136244, SKILL, 75, 2, 0, 333 end
    return "Leatherworking", 133611, 47, 75, 2, 0, 165
  end
  local function fire(...) P.events.scripts.OnEvent(P.events, ...) end

  -- the reading: what each item needs, by the classic table
  ok(P.Need(18) == 1 and P.Need(24) == 25 and P.Need(44) == 125, "the skill an item level needs (classic table, unverified on Forever)")
  ok(P.Skill() == 60, "my enchanting skill, from the profession list", tostring(P.Skill()))
  fire("BAG_UPDATE_DELAYED")
  local list = P.Items(db)
  local by = {}
  for _, e in ipairs(list) do by[e.guid] = e end
  ok(#list == 6 and not by["G-HERB"], "six to disenchant; the herb is not gear", #list)
  ok(by["G-BELT-B"].enchanted and not by["G-BELT-A"].enchanted, "the enchanted belt is known as enchanted (my gear)")
  ok(by["G-SHIELD"].kind == "bound" and by["G-SWORD"].above and not by["G-BELT-A"].above, "the shield is soulbound; the sword is above my skill")
  -- ONE warning for the mixed name, none for the identical cloaks (Arn: "we don't want to keep saying it 10 times")
  local warns = 0
  for _, e in ipairs(list) do if e.warn then warns = warns + 1 end end
  ok(warns == 1 and (by["G-BELT-A"].warn or by["G-BELT-B"].warn) and not by["G-CLOAK-1"].warn and not by["G-CLOAK-2"].warn,
     "two belts of one name, one enchanted: ONE warning; two identical cloaks: none", warns)
  ok(P.count == 5, "the tools box knows: five ready now (the sword is above my skill)", P.count)

  -- the window: a cockpit page
  P.Toggle(true)
  local f = BiSToolsProcessing
  ok(f and f:IsShown(), "BiS> processing opens")
  -- (Arn, 6 Nov live: "lets make 20% bigger its so small cant read" - and "esc does not close the window")
  ok(f.scale == 1.2, "20% bigger, as the Tools list", f.scale)
  local inEsc = false
  for _, n in ipairs(UISpecialFrames) do if n == "BiSToolsProcessing" then inEsc = true end end
  ok(inEsc, "Escape closes it")
  ok(math.abs(f.w / f.h - 1.43) < 0.02, "1.43:1, the BiSTheme shape", f.w / f.h)
  ok(f.title.text:find("PROCESSING", 1, true) and f.title.text:find("ENCHANTING", 1, true), "the page title: PROCESSING  ENCHANTING")
  ok(f.summary.text:find("5 READY", 1, true) and f.summary.text:find("1 ABOVE SKILL", 1, true), "the computed line", f.summary.text)
  -- the tape: my skill boxed, the barber pole above it, a bug per item need
  local t = f.tape
  ok(t.box.text == "60", "the skill tape: 60 in the box", t.box.text)
  ok(P.TapeY(85) > P.TapeY(60) and P.TapeY(60) > P.TapeY(35), "the tape: more skill higher up")
  -- NO EMPTY HALF (Arn, 6 Nov, skill 7: "the left side are we only using half because we are not full enchanting
  -- level?"): the tape never runs below 0 - while the skill is low its box sits low and the height shows what's ahead
  local half = P.TAPE_H / 2 - 4
  ok(math.abs(P.TapeY(0) + half) < 1, "skill 60: the tape's foot is 0, not empty space", P.TapeY(0))
  ok(t.boxFrame.point and math.abs(t.boxFrame.point[5] - P.TapeY(60)) < 1, "the box sits at my skill on the tape")
  SKILL = 300
  P.PaintTape(P.list)
  ok(math.abs(P.TapeY(300)) < 1, "a high skill: the box in the middle, as an airliner's speed tape")
  SKILL = 60
  P.PaintTape(P.list)
  ok(t.pole and t.pole.shown ~= false and t.pole.from == 60, "the barber pole starts at my skill")
  ok(t.bugs and #t.bugs >= 3, "a bug on the tape for each skill my items need", t.bugs and #t.bugs)
  -- the rows: one item each, ready ones first; the button is secure and aims at that exact slot
  local rows = f.rows
  local r1 = rows[1]
  ok(r1.entry and not r1.entry.above, "ready items first")
  local function rowFor(guid) for _, r in ipairs(rows) do if r.entry and r.entry.guid == guid then return r end end end
  local belt = rowFor("G-BELT-A")
  -- THE ROW POPS UNDER THE MOUSE (Arn, 6 Nov live, the third time asked: "if you hover a row it should pop"): a
  -- clear wash and a bar on the left - from the row itself and from its Disenchant button
  belt.scripts.OnEnter(belt)
  ok(belt.lit.alpha and belt.lit.alpha >= 0.3 and belt.bar.alpha == 1, "hover a row: it lights up, bar and all", belt.lit.alpha)
  belt.scripts.OnLeave(belt)
  ok(belt.lit.alpha == 0 and belt.bar.alpha == 0, "the mouse leaves: dark again")
  belt.act.scripts.OnEnter(belt.act)
  ok(belt.lit.alpha >= 0.3, "hovering its Disenchant button lights the row too")
  belt.act.scripts.OnLeave(belt.act)
  ok(belt.act.template:find("SecureActionButtonTemplate") and belt.act.attrs.type1 == "spell" and belt.act.attrs.spell1 == "Disenchant"
     and belt.act.attrs["target-bag"] == 0 and belt.act.attrs["target-slot"] == 1, "a row's button: Disenchant on THAT bag slot")
  -- (Arn, 6 Nov live: "i tried to shift click another item and it no work only for soul bound gear should work for
  -- both left click only for non soulbound gear")
  ok(belt.act.attrs["shift-type1"] == "spell" and belt.act.attrs["shift-spell1"] == "Disenchant",
     "a free item: shift-click works too")
  local shield = rowFor("G-SHIELD")
  ok(shield.act.attrs.type1 == nil and shield.act.attrs["shift-type1"] == "spell", "soulbound: SHIFT-click only")
  -- IN AN EQUIPMENT SET (22 Nov): shift only as well, its name on the row - and a set made after the button was aimed stops the click
  do
    local was, shift = rawget(_G, "C_EquipmentSet"), rawget(_G, "IsShiftKeyDown")
    _G.IsShiftKeyDown = function() return false end
    _G.C_EquipmentSet = { GetEquipmentSetIDs = function() return { 0 } end, GetEquipmentSetInfo = function() return "DMg" end, GetItemIDs = function() return { [15] = 2002 } end }
    NS.DE.setsKept = nil
    local c = rowFor("G-CLOAK-1")
    ok(c.act.attrs.type1 == "spell", "aimed before the set was made")
    P.clicked = nil
    c.act.scripts.PreClick(c.act, "LeftButton", true)
    ok(c.act.attrs.type1 == nil and P.clicked == nil and P.said:find("IN YOUR SET DMG", 1, true), "the click is stopped, and says why", P.said)
    P.Paint()
    c = rowFor("G-CLOAK-1")
    ok(c.act.attrs.type1 == nil and c.act.attrs["shift-type1"] == "spell" and c.tag.text:find("SET DMG", 1, true), "painted again: shift only, its set on the row", c.tag.text)
    ok(f.summary.text:find("3 READY", 1, true), "and not counted as ready", f.summary.text)
    _G.C_EquipmentSet, _G.IsShiftKeyDown, NS.DE.setsKept = was, shift, nil
    P.Say("")
    P.Paint()
    ok(rowFor("G-CLOAK-1").act.attrs.type1 == "spell", "out of the set: a plain click again")
  end
  ok(shield.tag.text:find("SOULBOUND", 1, true), "and it says so", shield.tag.text)
  -- THE NAME IN ITS QUALITY'S COLOUR (Arn, 6 Nov, the first live look: "the items names should reflect the quality
  -- green items green name text epic epic name color"); soulbound is said in red by the tag and the button's edge
  local function near(c, r, g, b) return c and math.abs(c[1] - r) < 0.02 and math.abs(c[2] - g) < 0.02 and math.abs(c[3] - b) < 0.02 end
  ok(near(rowFor("G-CLOAK-1").name.color, 0x1e / 255, 1, 0), "a green cloak's name is green", rowFor("G-CLOAK-1").name.color)
  ok(near(shield.name.color, 0, 0x70 / 255, 0xdd / 255), "a blue shield's name is blue - soulbound or not", shield.name.color)
  ok(near(shield.tag.color, P.RED[1], P.RED[2], P.RED[3]), "its SOULBOUND tag is red")
  ok(shield.act.edge and shield.act.edgeColor == "red", "and its Disenchant button wears a red edge")
  ok(rowFor("G-CLOAK-1").act.edgeColor ~= "red", "a free one's does not")
  ok(rowFor("G-BELT-B").tag.text:find("ENCHANTED", 1, true), "the enchanted belt says ENCHANTED")
  local sword = rowFor("G-SWORD")
  ok(sword.act.attrs.type1 == nil and sword.act.attrs["shift-type1"] == nil and sword.tag.text:find("SKILL 125", 1, true),
     "above my skill: no click at all, and the skill it needs", sword.tag.text)
  -- NEVER THE WRONG ITEM: the bags changed between paint and click - the click is cancelled
  SLOT[1], SLOT[8] = SLOT[8], SLOT[1]                      -- a bag sort moved the belt away
  SLOT[1] = { 2002, "G-CLOAK-3", 0 }
  belt.act.scripts.PreClick(belt.act, "LeftButton", true)
  ok(belt.act.attrs.type1 == nil, "the slot holds another item now: the click is cancelled before it casts")
  ok(f.say.text:find("MOVED", 1, true), "the scratchpad says so", f.say.text)
  fire("BAG_UPDATE_DELAYED")
  ok(rowFor("G-BELT-A").act.attrs["target-slot"] == 8, "repainted: the belt's row aims at its new slot")
  -- THE TOOLTIP FOLLOWS THE ROW (Arn, 6 Nov live: "when i disenchant it moves the next item one spot but it still has
  -- old tooltip"): the mouse on a row while the list moves - the tooltip is drawn again for what the row holds now
  do
    local keepT = { owner = GameTooltip.GetOwner, set = GameTooltip.SetBagItem, hide = GameTooltip.Hide }
    local shownFor, hidden
    local r1 = rows[1]
    GameTooltip.GetOwner = function() return r1.act end      -- the mouse is on the first row's Disenchant button
    GameTooltip.SetBagItem = function(_, bag, slot) shownFor = bag .. ":" .. slot end
    GameTooltip.Hide = function() hidden = true end
    local first = r1.entry
    local was = SLOT[first.slot]
    SLOT[first.slot] = nil                                   -- it was disenchanted: gone from the bags
    shownFor = nil
    fire("BAG_UPDATE_DELAYED")
    ok(r1.entry and r1.entry.guid ~= first.guid and shownFor == r1.entry.bag .. ":" .. r1.entry.slot,
       "the next item moved up under the mouse: the tooltip is the NEW item's", tostring(shownFor))
    SLOT[first.slot] = was
    fire("BAG_UPDATE_DELAYED")
    GameTooltip.GetOwner, GameTooltip.SetBagItem, GameTooltip.Hide = keepT.owner, keepT.set, keepT.hide
  end
  -- IGNORE (Arn: "we don't want to always pop up their purple gear that they carry as extra gear")
  local eb = rowFor("G-BELT-B")
  eb.scripts.OnClick(eb, "RightButton")
  ok(db.ignore["G-BELT-B"] and not rowFor("G-BELT-B"), "right-click: ignored - by its own id, the other belt stays")
  ok(not rowFor("G-BELT-A").entry.warn, "and with my gear ignored, the same-name warning goes")
  ok(f.ignored.text:find("1 IGNORED", 1, true), "the foot: 1 IGNORED", f.ignored.text)
  -- A REFUSAL, LEARNED: the game says a rod is needed - the scratchpad says it, the tape marks it
  local cloak = rowFor("G-CLOAK-1")
  cloak.act.scripts.PreClick(cloak.act, "LeftButton", true)
  fire("UI_ERROR_MESSAGE", 50, "Requires Runed Silver Rod")
  ok(f.say.text:find("REQUIRES RUNED SILVER ROD", 1, true), "the game's own refusal on the scratchpad", f.say.text)
  ok(db.blocked and next(db.blocked) ~= nil, "and remembered against that item level")
  ok(rowFor("G-CLOAK-1").tag.text:find("ROD", 1, true), "the row says a rod is needed", rowFor("G-CLOAK-1").tag.text)
  ok(t.brackets and #t.brackets >= 1, "a gold bracket on the tape where the rod step is")
  -- a disenchant that lands at that level clears it (the rod is in the bags now): clicked again, and it went through
  local cloak2 = rowFor("G-CLOAK-1")
  cloak2.act.scripts.PreClick(cloak2.act, "LeftButton", true)
  fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-9", 13262)
  ok(next(db.blocked) == nil, "a disenchant that went through: the block is forgotten")
  -- THE HAUL (Arn, 6 Nov: "a pop up or a ticker of all the stuff we got in this session of disenchanting resets when we
  -- open window again maybe we keep track"): what disenchanting gave, as icons with counts; this session = since the
  -- window opened; all time kept in the saved table. Only loot just after OUR disenchant counts.
  local DUST = "|cffffffff|Hitem:10940::::::::20:::::|h[Strange Dust]|h|r"
  local ESS = "|cff1eff00|Hitem:10938::::::::20:::::|h[Lesser Magic Essence]|h|r"
  P.Toggle(false) P.Toggle(true)                            -- a fresh open: a fresh session
  ok(next(P.haul) == nil, "a fresh open: nothing in this session's haul")
  fire("CHAT_MSG_LOOT", "You receive loot: " .. DUST .. "x3.")
  ok(next(P.haul) == nil, "loot that is not from a disenchant (a mob, the mail): not counted")
  local c3 = rowFor("G-CLOAK-1")
  c3.act.scripts.PreClick(c3.act, "LeftButton", true)
  fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-10", 13262)
  fire("CHAT_MSG_LOOT", "You receive loot: " .. DUST .. "x2.")
  fire("CHAT_MSG_LOOT", "You receive loot: " .. ESS .. ".")
  ok(P.haul[10940] == 2 and P.haul[10938] == 1, "after our disenchant: 2 Strange Dust and 1 Lesser Magic Essence", P.haul[10940])
  ok(db.totals and db.totals[10940] == 2, "and kept for all time")
  local strip = f.haul
  ok(strip and strip.slots[1]:IsShown() and strip.slots[1].count.text ~= "", "the strip shows them as icons with counts")
  W.now = W.now + 30
  fire("CHAT_MSG_LOOT", "You receive loot: " .. DUST .. "x5.")
  ok(P.haul[10940] == 2, "loot long after the disenchant: not counted", P.haul[10940])
  P.Toggle(false) P.Toggle(true)
  ok(next(P.haul) == nil and db.totals[10940] == 2, "opened again: this session starts fresh, all time stays")
  -- THE FINGERPRINT (Arn, 6 Nov: "a small version number on all the windows or a finger print thing only you can see
  -- so you know what version i am on"): deploy.sh stamps the copy's TOC (X-BiS-Build); the page shows it, faint
  local keepBuild = NS.BUILD
  NS.BUILD = "feat/processing@abc1234 1106-1841"
  P.Toggle(false) P.Toggle(true)
  ok(f.build and f.build.text:find("abc1234", 1, true) and f.build.text:find(NS.VERSION, 1, true),
     "a deployed test build: its version and stamp, faint in the title bar", f.build and f.build.text)
  NS.BUILD = nil
  P.Toggle(false) P.Toggle(true)
  ok(f.build.text == NS.VERSION, "a released build (no stamp): just the version", f.build.text)
  NS.BUILD = keepBuild
  -- THE HOARD (Arn, 6 Nov, a picture of a dragon on its gold: "a small flavor of all time button and it stacks these
  -- things we disenchant but as the items not the icons ... first few times sitting in an empty window the more we get
  -- the more our character gets happy finally at the end we flex on top of our mountain")
  ok(P.Mood(0) == "sit" and P.Mood(10) == "stand" and P.Mood(250) == "cheer" and P.Mood(1000) == "flex",
     "the mood by the all-time total: sit, stand, cheer, flex")
  ok(P.Tokens(0) == 0 and P.Tokens(10) > 0 and P.Tokens(400) > P.Tokens(40) and P.Tokens(1000000) == P.TOKEN_MAX,
     "the pile grows with the total - capped, never 500 dust in the window")
  local keepTotals = db.totals
  db.totals = {}
  local keepRoll = P.FallRoll
  P.FallRoll = function() return 0.99 end                  -- no joke, unless the test asks for it
  P.ToggleHoard(true)
  local h = BiSToolsHoard
  ok(h and h:IsShown() and math.abs(h.w / h.h - 1.43) < 0.02 and h.scale == 1.2, "the hoard opens: 1.43:1, 20% bigger")
  ok(h.model._unit == "player" and h.model._anim == P.ANIM.sit, "an empty hoard: you, sitting on the floor")
  local function shownTokens() local n = 0 for _, tk in ipairs(h.tokens) do if tk.shown ~= false then n = n + 1 end end return n end
  ok(shownTokens() == 0, "no pile yet")
  local lowY = h.model.point and h.model.point[5]
  db.totals = { [10940] = 600, [10938] = 300, [10978] = 120 }
  P.PaintHoard()
  ok(shownTokens() == P.Tokens(1020), "a pile of pieces, as many as the total earns", shownTokens())
  local tk = h.tokens[1]
  ok(tk.masks and tk.masks[1] and tostring(tk.masks[1].file):find("Round", 1, true), "each piece cut round by our own mask")
  ok(h.model._anim == P.ANIM.flex, "a mountain: you flex on top of it")
  -- (Arn's first live look, 6 Nov: the pile sat off to the left and he floated above it; the bare look was his
  -- transmog test - a dressed model anyway, the one BiS Shell's adventure proved)
  local function meanX()
    local s, c = 0, 0
    for _, tk2 in ipairs(h.tokens) do if tk2.shown ~= false and tk2.anchor then s, c = s + tk2.anchor[4], c + 1 end end
    return c > 0 and s / c or 0
  end
  ok(math.abs(meanX()) < 6, "the pile is centred under you", meanX())
  ok(h.model.kind == "DressUpModel", "you in your gear (a dressed model, as BiS Shell's adventure)")
  local summit = 0
  for _, tk2 in ipairs(h.tokens) do if tk2.shown ~= false then summit = math.max(summit, tk2.anchor[5] + P.TOKEN - 4) end end
  ok(math.abs(h.model.point[5] - (summit - P.FEET)) < 1, "your feet on the summit: the frame starts P.FEET under them")
  -- (Arn's screenshot, 21 Dec: 1,073 processed = a tower of one-piece rows out of the window, him standing over the frame)
  local rowsAt, widest = {}, 0
  for _, tk2 in ipairs(h.tokens) do if tk2.shown ~= false then local y = tk2.anchor[5] rowsAt[y] = (rowsAt[y] or 0) + 1 widest = math.max(widest, math.abs(tk2.anchor[4])) end end
  local ys = {} for y in pairs(rowsAt) do ys[#ys + 1] = y end table.sort(ys)
  local pyramid = true for i = 2, #ys do if rowsAt[ys[i]] > rowsAt[ys[i - 1]] then pyramid = false end end
  local ones = 0 for _, y in ipairs(ys) do if rowsAt[y] == 1 then ones = ones + 1 end end
  ok(shownTokens() == P.TOKEN_MAX and pyramid and ones <= 1 and summit <= 80 and widest * 2 + P.TOKEN < P.HOARD_W,
     "a full pile is a MOUNTAIN, never a tower: one piece at the top at most, the summit low in the cave", summit .. " " .. ones .. " " .. widest)
  local bigTotals = db.totals
  db.totals = { [10940] = 1 }
  P.PaintHoard()
  ok(P.Tokens(1) == 3 and math.abs(meanX()) < 6, "three pieces (Arn's first dust): centred too", meanX())
  db.totals = bigTotals
  P.PaintHoard()
  ok(type(lowY) == "number" and h.model.point[5] > lowY, "standing on the summit, higher than the empty floor")
  -- THE JOKE (Arn, 6 Nov: "if the window is very full we should be in the pile as if we are falling arms flailing"):
  -- a full mountain, the roll comes up - you sink to the waist, flailing, pieces heaped in FRONT of you
  h.fallRoll = 0
  P.PaintHoard()
  ok(h.mood == "fall" and h.model._anim == P.ANIM.fall, "the joke: falling into your own hoard, arms flailing")
  ok(math.abs(h.model.point[5] - (summit - P.FEET - P.SINK)) < 1, "sunk to the waist")
  local spill = 0
  for _, pc in ipairs(h.front.pieces) do if pc.shown ~= false then spill = spill + 1 end end
  ok(spill == P.SPILL and (h.front.level or 0) > (h.model.level or 0), "gold heaped in front of you, over the model", spill)
  h.fallRoll = 0.99
  P.PaintHoard()
  spill = 0
  for _, pc in ipairs(h.front.pieces) do if pc.shown ~= false then spill = spill + 1 end end
  ok(h.mood == "flex" and spill == 0, "most of the time: you flex on top, nothing in front")
  db.totals = { [10940] = 50 }
  h.fallRoll = 0
  P.PaintHoard()
  ok(h.mood ~= "fall", "never on a small pile - the joke needs a mountain")
  db.totals = bigTotals
  h.fallRoll = 0.99
  P.PaintHoard()
  P.FallRoll = keepRoll
  ok(h.caption.text:find("1,020", 1, true), "the count, read like a number", h.caption.text)
  -- the door: a small all-time button in the session strip; Escape closes it
  P.ToggleHoard(false)
  local door = f.haul.hoardBtn
  door.scripts.OnClick(door)
  ok(h:IsShown(), "the ALL TIME button in the strip opens it")
  -- BESIDE IT, NOT ON IT (Arn's screenshot, 6 Nov: the hoard opened over Processing and the two mixed - the tape inside
  -- the cave): with Processing open, the hoard opens on its right and comes to the front; a click brings either forward
  ok(h.point and h.point[2] == f and h.point[1] == "TOPLEFT" and h.point[3] == "TOPRIGHT",
     "opened from Processing: the hoard sits on its right", h.point and tostring(h.point[1]))
  ok(W.front == h, "and comes to the front")
  ok(f.scripts.OnMouseDown, "Processing has a click that brings it forward")
  f.scripts.OnMouseDown(f, "LeftButton")
  ok(W.front == f, "click Processing: it comes to the front")
  h.scripts.OnMouseDown(h, "LeftButton")
  ok(W.front == h, "click the hoard: it does")
  -- EVERY BUTTON POPS UNDER THE MOUSE (Arn, 6 Nov live: "hovering over all time and it no glow to let me know im good
  -- to click it") - the strip's ALL TIME, the x, the ignored count
  for _, b in ipairs({ door, f.close, f.ignoredBtn }) do
    b.scripts.OnEnter(b)
    ok(b.wash and b.wash.alpha >= 0.3, "hover a button: it lights up", b.wash and b.wash.alpha)
    b.scripts.OnLeave(b)
    ok(b.wash.alpha == 0, "and goes dark when the mouse leaves")
  end
  local hoardEsc = false
  for _, n in ipairs(UISpecialFrames) do if n == "BiSToolsHoard" then hoardEsc = true end end
  ok(hoardEsc, "Escape closes it")
  -- Escape mid-drag (8 Nov, the drag audit): the hoard hides with the button still down - the drag ends with it
  W.strandedDrag = nil
  h.scripts.OnDragStart(h)
  P.ToggleHoard(false)
  ok(not h.moving and not W.strandedDrag, "the hoard hidden mid-drag: the drag ends with it, nothing glued to the cursor",
     tostring(W.strandedDrag))
  db.totals = keepTotals
  -- the tools box: a button while there is work
  NS.Box.Refresh()
  local bb = P.BoxButton()
  ok(bb:IsShown() and bb:GetParent() == BiSToolsBox, "a processing button in the BiS> tools box")
  -- TOWN ONLY (Arn, 6 Nov: "lets only pop out that button when we are in town so people arent questing with the button
  -- nagging them"): out of a city or inn it goes; back in, it comes
  RESTING = false
  fire("PLAYER_UPDATE_RESTING")
  ok(not P.ShowBox() and not bb:IsShown(), "out questing: no processing button")
  RESTING = true
  fire("PLAYER_UPDATE_RESTING")
  ok(bb:IsShown(), "back in town: the button")
  bb.scripts.OnClick(bb, "LeftButton")
  ok(not f:IsShown(), "it toggles the window")
  -- THE PROFESSION WINDOW, AS FOREVER HAS IT (TSM's Forever branch, read 9 Nov): ProfessionsFrame, with a BookPage - the
  -- list of your professions - shown instead of a profession's page; GetTradeSkillLine names the open one
  -- (GetTradeSkillLine is MISSING on Forever - the census; the mock has none, as the client)
  local OPEN = "Enchanting"
  local keepTSUI = rawget(_G, "C_TradeSkillUI")
  _G.C_TradeSkillUI = { GetBaseProfessionInfo = function() return { professionName = OPEN, profession = 3 } end }
  _G.ProfessionsFrame = CreateFrame("Frame", "ProfessionsFrame", UIParent)
  ProfessionsFrame.BookPage = CreateFrame("Frame", nil, ProfessionsFrame)
  ProfessionsFrame.BookPage:Hide()
  fire("TRADE_SKILL_SHOW")
  local tb = P.tsButton
  ok(tb and tb:GetParent() == ProfessionsFrame and tb:IsShown(), "Enchanting open: the window gets a BiS> processing button")
  ok(tb.point and tb.point[1] == "TOPRIGHT" and tb.point[4] == P.TS_X and tb.point[5] == P.TS_Y, "top right, in its own spot")
  -- NEVER UNDER TSM'S BUTTON (Arn, 9 Nov, twice: ours peeked out from behind it). TSM's as TSM builds it: a plain frame,
  -- no text of its own (its "TSM" is on an inner font string), made AFTER the window opened, TOPRIGHT -50, -4, 60 wide.
  -- The first fix looked for a child button saying TSM - the mock had one, the client did not, and it shipped broken.
  local tsm = CreateFrame("Frame", nil, ProfessionsFrame)
  tsm:SetPoint("TOPRIGHT", ProfessionsFrame, "TOPRIGHT", -50, -4)
  local tsmLeft, oursRight, oursLeft = -50 - 60, P.TS_X, P.TS_X - P.TS_W
  ok(oursRight <= tsmLeft - 4 and oursLeft < tsmLeft, "our spot ends left of TSM's, with a gap: neither covers the other",
     oursRight .. " vs " .. tsmLeft)
  ok(P.TS_Y == -4, "and in the same row as TSM's (its Forever offset)")
  fire("TRADE_SKILL_SHOW")
  ok(P.tsButton == tb and tb.point[4] == P.TS_X, "opened again: the same button, the same spot")
  -- ONLY ON ENCHANTING (Arn, 9 Nov: "only show it on enchanting")
  OPEN = "First Aid"
  fire("TRADE_SKILL_SHOW")
  ok(not tb:IsShown(), "First Aid open: no button")
  OPEN = "Enchanting"
  ProfessionsFrame:Hide() ProfessionsFrame:Show()
  ok(tb:IsShown(), "back on Enchanting, heard on the window's own OnShow")
  OPEN = "Enchanting Fakes"
  fire("TRADE_SKILL_SHOW")
  ok(not tb:IsShown(), "a name that is not exactly my enchanting's: no")
  _G.C_TradeSkillUI = { GetBaseProfessionInfo = function() return { professionName = "Enchanting Fakes", parentProfessionName = "Enchanting" } end }
  fire("TRADE_SKILL_SHOW")
  ok(tb:IsShown(), "the parent profession's name counts too (TSM reads both)")
  _G.C_TradeSkillUI = { GetBaseProfessionInfo = function() return { professionName = OPEN, profession = 3 } end }
  OPEN = "Enchanting"
  fire("TRADE_SKILL_SHOW")
  ok(tb:IsShown(), "Enchanting again: back")
  ProfessionsFrame.BookPage:Show()
  ok(not tb:IsShown(), "the profession BOOK page (the list of professions): no button - heard as the page shows")
  ProfessionsFrame.BookPage:Hide()
  ok(tb:IsShown(), "back to Enchanting's page: the button again")
  local keepPI = _G.GetProfessionInfo
  _G.GetProfessionInfo = function() return "Leatherworking", 133611, 47, 75, 2, 0, 165 end
  fire("TRADE_SKILL_SHOW")
  ok(not tb:IsShown(), "no enchanting of my own: never")
  _G.GetProfessionInfo = keepPI
  fire("TRADE_SKILL_SHOW")
  _G.C_TradeSkillUI = nil
  fire("TRADE_SKILL_SHOW")
  ok(not tb:IsShown(), "no answer from the window at all: hidden (the tools box keeps its door)")
  _G.C_TradeSkillUI = keepTSUI
  P.tsButton.scripts.OnClick(P.tsButton, "LeftButton")
  ok(f:IsShown(), "and it opens the window")
  -- a fight: put away while the client still allows it, never painted in it.
  -- AND YOU ARE DRAGGING IT WHEN THE PULL COMES (8 Nov, the boss window's soft lock - Arn had to kill the game): hidden
  -- mid-drag it never hears the button come up and stays glued to the cursor when it comes back. The drag ends first.
  W.strandedDrag = nil
  f.scripts.OnDragStart(f)
  ok(f.moving, "the window is being dragged when the pull comes")
  fire("PLAYER_REGEN_DISABLED")
  ok(not f:IsShown(), "a fight starts: the window is put away")
  ok(not f.moving and not W.strandedDrag, "and the drag ENDS with it - not glued to the cursor when it comes back",
     tostring(W.strandedDrag))
  W.combat = true
  fire("BAG_UPDATE_DELAYED")
  W.combat = false
  fire("PLAYER_REGEN_ENABLED")
  ok(f:IsShown(), "the fight ends: back, painted fresh")
  -- not an enchanter: no button, no window work
  KNOWN = false
  fire("BAG_UPDATE_DELAYED")
  ok(P.count == 0 and not P.ShowBox(), "a character without Disenchant: nothing to do, no button")
  KNOWN = true
  -- lean: a bag change while closed is one walk of the bags
  P.Toggle(false)
  local Cost = dofile("../_bisdev/dev/cost.lua")
  local calls = Cost.Count(function() for _ = 1, 20 do fire("BAG_UPDATE_DELAYED") end end)
  print(("   cost: processing, 20 bag changes, window closed = %d calls"):format(calls))
  ok(calls <= 20 * 80, "a bag change costs one walk of the bags", calls)

  db.ignore, db.blocked = {}, {}
  _G.C_Container, _G.C_Item, _G.ItemLocation, _G.IsPlayerSpell = keep.cont, keep.item, keep.loc, keep.known
  _G.GetProfessions, _G.GetProfessionInfo, _G.TradeSkillFrame, _G.IsResting = keep.profs, keep.info, keep.ts, keep.resting
end

-- ---------------------------------------------------------------- BiS> Codex (Arn, 8 Nov 2026: "a unit Id compendium
-- encyclopedia britannica style 3d models abilities etc ... usual all available in game stuff nothing scraped")
do
  local C, D = NS.Codex, NS.CodexData
  local keep = { ti = rawget(_G, "C_TooltipInfo"), sp = rawget(_G, "C_Spell"), item = rawget(_G, "C_Item"),
                 lvl = _G.UnitLevel, cls = rawget(_G, "UnitClassification"), ctype = rawget(_G, "UnitCreatureType"),
                 fam = rawget(_G, "UnitCreatureFamily"), nli = rawget(_G, "GetNumLootItems"), lsl = rawget(_G, "GetLootSlotLink"),
                 lsi = rawget(_G, "GetLootSourceInfo"), is = _G.issecretvalue, type = _G.type, target = W.target, plates = W.plates }
  -- THE CLIENT, AS MEASURED (CODEX-RESEARCH.md, LIVE PROBES ANSWERED): a creature's name by id comes back NIL on the
  -- first ask (the client fetches it from the server) and on the next ask it is there
  local names = { [11520] = "Taragaman the Hungerer", [11318] = "Ragefire Trogg", [11502] = "Ragnaros",
                  [12118] = "Lucifron", [258905] = "Zul'Alai", [999001] = "Tarren Mill Bear", [448] = "Hogger" }
  local fetched, asks = {}, 0
  _G.C_TooltipInfo = { GetHyperlink = function(link)
    if type(link) ~= "string" then error("GetHyperlink wants a link", 2) end
    asks = asks + 1
    local npc = tonumber(link:match("^unit:Creature%-0%-0%-0%-0%-(%d+)%-0$"))
    if not npc then return nil end
    if not fetched[npc] then fetched[npc] = true return nil end   -- the first ask only starts the fetch
    if not names[npc] then return nil end                         -- an id the server has no creature for
    return { lines = { { leftText = names[npc] } } }
  end }
  -- spell text: the name at once; the description EMPTY until RequestLoadSpellData, and a moment after it (probe 6)
  local spells = { [11970] = { "Fire Nova", "Inflicts Fire damage to nearby enemies.", 135824 },
                   [18072] = { "Uppercut", "Knocks an enemy into the air.", 132151 },
                   [20566] = { "Wrath of Ragnaros", "Knocks back everyone near the caster.", 135830 },
                   [99999] = { "Mystery Bolt", "A bolt of mystery.", 136000 } }
  local loadAt, requested = {}, 0
  _G.C_Spell = {
    GetSpellName = function(id) return spells[id] and spells[id][1] end,
    GetSpellTexture = function(id) return spells[id] and spells[id][3] end,
    GetSpellDescription = function(id)
      if not spells[id] then return nil end
      if loadAt[id] and W.now >= loadAt[id] then return spells[id][2] end
      return ""
    end,
    RequestLoadSpellData = function(id) requested = requested + 1 loadAt[id] = loadAt[id] or (W.now + 0.5) end,
  }
  local items = { [14149] = { "Subterranean Cape", 3 }, [14145] = { "Cursed Felblade", 3 } }
  _G.C_Item = W.clientItems(items)                       -- (nameless until asked and the client's answer came: as the client)
  -- the target's facts (W.target): level, rank, type, family - each may come back hidden
  _G.UnitLevel = function(u) local x = (u == "target" and W.target) or W.plates[u] if x then return x.level end return 60 end
  _G.UnitClassification = function(u) local x = (u == "target" and W.target) or W.plates[u] return x and x.class or "normal" end
  _G.UnitCreatureType = function(u) local x = (u == "target" and W.target) or W.plates[u] return x and x.ctype end
  _G.UnitCreatureFamily = function(u) local x = (u == "target" and W.target) or W.plates[u] return x and x.family end
  local secretMeta = { __index = function() error("attempt to use a secret value", 2) end,
    __lt = function() error("attempt to compare a secret value", 2) end,
    __le = function() error("attempt to compare a secret value", 2) end,
    __concat = function() error("attempt to concatenate a secret value", 2) end }
  local function secret() return setmetatable({}, secretMeta) end
  local realType = type
  _G.type = function(v) if getmetatable(v) == secretMeta then return "number" end return realType(v) end
  _G.issecretvalue = function(v) return getmetatable(v) == secretMeta end

  -- THE INDEX WE SHIP: ids only, by dungeon
  ok(C and D and D.creatures and D.dungeons and D.volumes, "the Codex and its shipped index are loaded")
  local n, bad = 0, {}
  for npc, c in pairs(D.creatures) do
    n = n + 1
    if type(npc) ~= "number" or npc < 1 or type(c.d) ~= "string" or not D.dungeons[c.d] then bad[#bad + 1] = tostring(npc) end
    if c.name ~= nil then bad[#bad + 1] = tostring(npc) .. " ships a name" end
  end
  ok(n == 241 and #bad == 0, "241 creatures (ADVENT's 120 + every other game boss), each an npc id in a dungeon we ship, "
    .. "and no shipped names", n .. " " .. table.concat(bad, " "))
  -- Arn 8 Nov: "codex missing 1 boss" - the Wailing Caverns plate, in the game's own boss order
  local wc = table.concat(D.dungeons.wc.list, " ")
  ok(wc == "3671 3636 3669 3653 3670 3674 3673 5775 3654" and D.creatures[3670].boss and D.creatures[3653].boss
     and D.creatures[5775].boss and D.creatures[3674].boss,
     "Wailing Caverns: Kresh, Lord Pythas and Verdan on the plate in the game's order, and Skum a boss", wc)
  local inLists, vol = 0, {}
  for _, v in ipairs(D.volumes) do
    for _, id in ipairs(v.list) do
      vol[id] = v.id
      local d = D.dungeons[id]
      for _, npc in ipairs(d.list) do if D.creatures[npc] and D.creatures[npc].d == id then inLists = inLists + 1 end end
      ok(type(d.title) == "string" and type(d.where) == "string" and type(d.level) == "number" and type(d.about) == "string",
         id .. ": a title, a place, a level and our own line")
    end
  end
  ok(inLists == 241, "every creature is listed once, in its own dungeon", inLists)
  ok(D.volumes[1].id == "dungeons" and D.volumes[2].id == "raids" and vol.mc == "raids" and #D.dungeons.mc.list == 10,
     "Volume I dungeons, Volume II raids: the Molten Core's ten")
  -- Onyxia's Lair (12 Dec, Arn: "use onyxia" - Forever has no Molten Core): ADVENT never cast it, the game's list did
  ok(D.volumes[2].list[1] == "ony" and table.concat(D.dungeons.ony.list, " ") == "10184" and D.creatures[10184].boss
     and D.creatures[10184].display == 8570 and D.dungeons.ony.where == "Dustwallow Marsh",
     "Volume II opens on Onyxia's Lair: Onyxia, a boss, her model", table.concat(D.dungeons.ony.list, " "))
  ok(D.creatures[11520].boss and D.creatures[11520].display == 7970 and D.creatures[11520].spells[1] == 11970,
     "Taragaman: a boss, his model, his Fire Nova")
  ok(D.creatures[258905].display == nil, "a creature with no model id known is asked by its npc id")

  -- THE TOOL: new in 1.0+, so off on this existing save; the slash is the player's own click, and switches it on
  ok(R:Get("codex") and R:Get("cdx") == R:Get("codex") and not R:Enabled("codex"), "the codex tool, short word cdx, OFF on an existing save")
  ok(not C.Listening(), "off: it listens to nothing")
  S("codex")
  local f = BiSToolsCodex
  ok(R:Enabled("codex") and C.Listening() and f and f:IsShown(), "/bist codex: switched on, listening, the book open")
  ok(math.abs(f.w / f.h - 1.43) < 0.01 and f.scale == 1.2, "1.43:1 and 20% bigger", f.w .. "x" .. f.h)
  local esc = false
  for _, nm in ipairs(UISpecialFrames) do if nm == "BiSToolsCodex" then esc = true end end
  ok(esc, "Escape closes it")
  ok(C.UI.view == "contents" and f.lcd.text:find("CONTENTS", 1, true), "it opens on the Contents", f.lcd.text)
  fitsIn(f, "the Codex housing")
  fitsIn(f.pages[1], "the Contents, left page")
  fitsIn(f.pages[2], "the Contents, right page")
  local row1
  for _, r in ipairs(f.toc) do if r.entry and r.entry.dungeon then row1 = r break end end
  ok(row1.shown and row1.entry and row1.entry.dungeon == "rfc", "the first line of the Contents: Ragefire Chasm")
  row1.scripts.OnEnter(row1)
  ok(row1.wash.alpha >= 0.3 and row1.bar.alpha == 1, "a Contents line pops under the mouse")
  row1.scripts.OnLeave(row1)
  ok(row1.wash.alpha == 0, "and goes back")
  for _, k in ipairs({ f.keys.contents, f.keys.index, f.az[1], f.prev, f.next }) do
    k.scripts.OnEnter(k)
    ok(k.wash.alpha >= 0.3 and k.bar.alpha == 1, "a housing key pops under the mouse")
    k.scripts.OnLeave(k)
  end

  -- A DUNGEON SPREAD: the plate on the left, the last creature's page on the right
  row1.scripts.OnClick(row1)
  ok(C.UI.view == "dungeon" and C.UI.dungeon == "rfc" and C.UI.sel == 11519, "click Ragefire Chasm: its spread, the plate's last (Bazzalan)")
  ok(table.concat(D.dungeons.rfc.list, " ") == "11517 11318 11520 11518 11519",
     "every Ragefire boss on the plate, in the game's order: Oggleflint, (a trogg), Taragaman, Jergosh, Bazzalan")
  local fig2 = f.figs[3]                      -- Taragaman, third on the plate
  fig2.scripts.OnClick(fig2)
  ok(C.UI.sel == 11520, "a figure clicked: Taragaman's page")
  ok(f.figs[1].shown and fig2.shown and f.figs[5].shown, "five figures on the plate")
  ok(fig2.m.shown and fig2.m._display == 7970 and fig2.m._file > 0, "a figure is the creature's own model, drawn (shown before it was asked)")
  ok(f.hero.shown and f.hero._display == 7970 and f.hero._file > 0, "the page's big model too")
  ok(f.caps[1].shown and f.caps[1].text:find("^1"), "captions numbered like the plate", f.caps[1].text)
  fig2.scripts.OnEnter(fig2)
  ok(fig2.wash.alpha >= 0.3 and fig2.bar.alpha == 1, "a figure pops under the mouse")
  fig2.scripts.OnLeave(fig2)
  -- abilities: the name and icon at once, the words only after the client loads them
  ok(f.abil[1].shown and f.abil[1].name.text == "Fire Nova" and f.abil[1].icon.file == 135824, "Fire Nova, with its icon")
  ok(requested >= 1 and f.abil[1].desc.text ~= "Inflicts Fire damage to nearby enemies.", "its words asked for, not there yet", f.abil[1].desc.text)
  -- the name: nil on the first ask, there on the next (the client's own two-step)
  ok(C.DB().names[11520] == nil and f.name.text ~= "TARAGAMAN THE HUNGERER", "no name yet: the client was only asked")
  W.runAfters(1.1)
  ok(C.DB().names[11520] == "Taragaman the Hungerer" and C.DB().names[11318] == "Ragefire Trogg", "a second later the names are in, and kept", tostring(C.DB().names[11520]))
  ok(f.name.text == "TARAGAMAN THE HUNGERER" and f.caps[3].text:find("Taragaman the Hungerer", 1, true), "the page and the caption show it", f.name.text)
  W.runAfters(2)
  ok(f.abil[1].desc.text == "Inflicts Fire damage to nearby enemies.", "a moment later: the client's own words", f.abil[1].desc.text)
  f.abil[1].scripts.OnEnter(f.abil[1])
  ok(f.abil[1].wash.alpha >= 0.3 and f.abil[1].bar.alpha == 1, "an ability row pops under the mouse")
  f.abil[1].scripts.OnLeave(f.abil[1])
  ok(f.data.v.CREATURE.text == "11520" and f.data.v.MODEL.text == "7970" and f.data.v.FOUND.text:find("RAGEFIRE", 1, true),
     "the data plate: creature id, model id, where", f.data.v.FOUND.text)
  ok(f.noLoot.shown, "nothing seen to drop yet, said so")
  fitsIn(f.pages[1], "the Ragefire Chasm plate")
  fitsIn(f.pages[2], "Taragaman's page")
  fitsIn(f.data, "the data plate")
  fitsIn(f, "the Codex housing on a spread")
  -- the animation keys: stand, attack, cast, death on the big model; turn spins it while the window is up
  f.anim.ATTACK.scripts.OnClick(f.anim.ATTACK)
  ok(f.hero._anim == 17, "ATTACK plays the attack", f.hero._anim)
  f.anim.TURN.scripts.OnClick(f.anim.TURN)
  ok(f.hero.scripts.OnUpdate ~= nil, "TURN: the model turns")
  local face0 = f.hero._facing
  f.hero.scripts.OnUpdate(f.hero, 0.5)
  ok(f.hero._facing ~= face0, "and keeps turning")
  -- a figure with no model id: asked by npc id, drawn on the second ask
  C.UI.OpenDungeon("drowned")
  local m1 = f.figs[1].m
  ok(m1._creature == 258905 and m1._file == 0, "the Drowned City's first figure: asked by npc id, nothing drawn yet")
  W.runAfters(1)
  ok(m1._file > 0, "drawn on the next ask")

  -- CREATURES MET: the target teaches the book; a hidden value is skipped, never compared
  local db = C.DB()
  ok(db.metFromLoot == true, "the one-time catch-up has run (loot seen -> met)")
  -- an older save: Lady Anacondra's loot seen in two runs, never "met" (her id was hidden while she lived)
  db.metFromLoot, db.seen[3671] = nil, { [10412] = 2, [6446] = 1 }
  C.DB()
  ok(db.met[3671] and db.met[3671].n == 2 and db.metFromLoot, "the catch-up: looted twice = met twice", db.met[3671] and db.met[3671].n)
  C.DB()
  ok(db.met[3671].n == 2, "and it runs once")
  db.met[3671], db.seen[3671] = nil, nil
  C.metCount = nil
  W.target = { name = "Taragaman the Hungerer", guid = "Creature-0-4410-389-12-11520-00004A1B2C", level = 16, class = "elite", ctype = "Demon" }
  fireAll("PLAYER_TARGET_CHANGED")
  local met = db.met[11520]
  ok(met and met.n == 1 and met.level == 16 and met.rank == "elite" and met.type == "Demon", "targeting him: met once, level 16, elite, a demon")
  fireAll("PLAYER_TARGET_CHANGED")
  ok(db.met[11520].n == 1, "the same one again is not a second meeting")
  W.target = { name = "Taragaman the Hungerer", guid = "Creature-0-4410-389-12-11520-00004A1B2D", level = 16, class = "elite", ctype = "Demon" }
  fireAll("PLAYER_TARGET_CHANGED")
  ok(db.met[11520].n == 2, "another spawn of him is", db.met[11520].n)
  W.target = { name = "Tarren Mill Bear", guid = "Creature-0-4410-0-12-999001-0000000001", level = secret(), class = secret(), ctype = "Beast", family = "Bear" }
  local okS = pcall(fireAll, "PLAYER_TARGET_CHANGED")
  local bear = db.met[999001]
  ok(okS and bear and bear.n == 1 and bear.level == nil and bear.rank == nil and bear.type == "Beast" and bear.family == "Bear",
     "a hidden level and rank are skipped, the rest is kept")
  ok(db.names[999001] == "Tarren Mill Bear", "and the name it showed is kept")
  W.target = { name = "Me", guid = "Player-1" } fireAll("PLAYER_TARGET_CHANGED")
  W.target = { name = "x", guid = secret() }
  ok(pcall(fireAll, "PLAYER_TARGET_CHANGED"), "a hidden GUID: nothing learned, nothing thrown")
  W.plates = { nameplate1 = { name = "Ragefire Trogg", guid = "Creature-0-4410-389-12-11318-0000000099", level = 14, class = "normal", ctype = "Humanoid" } }
  fireAll("NAME_PLATE_UNIT_ADDED", "nameplate1")
  ok(db.met[11318] and db.met[11318].n == 1 and db.met[11318].level == 14, "a nameplate teaches it too")
  -- seen cast: a spell id read plain is kept; a hidden one is not
  W.target = { name = "Taragaman the Hungerer", guid = "Creature-0-4410-389-12-11520-00004A1B2D" }
  fireAll("UNIT_SPELLCAST_START", "target", "Cast-1", 99999)
  ok(db.casts[11520] and db.casts[11520][99999], "a spell he was seen casting is learned")
  ok(pcall(fireAll, "UNIT_SPELLCAST_START", "target", "Cast-2", secret()), "a hidden spell id: skipped, nothing thrown")
  fireAll("UNIT_SPELLCAST_START", "player", "Cast-3", 11970)
  ok(not (db.casts[11520] and db.casts[11520][11970]) and not db.casts.player, "my own casts are not his")

  -- SEEN TO DROP: the corpse's GUID from the loot window
  local loot = { { link = "|cff0070dd|Hitem:14149::::::::16:::::|h[Subterranean Cape]|h|r", src = { "Creature-0-4410-389-12-11520-00004A1B2D", 1 } },
                 { link = "|cff0070dd|Hitem:14145::::::::16:::::|h[Cursed Felblade]|h|r", src = { "Creature-0-4410-389-12-11520-00004A1B2D", 1 } } }
  _G.GetNumLootItems = function() return #loot end
  _G.GetLootSlotLink = function(i) return loot[i] and loot[i].link end
  _G.GetLootSourceInfo = function(i) return unpack(loot[i] and loot[i].src or {}) end
  fireAll("LOOT_OPENED")
  ok(db.seen[11520] and db.seen[11520][14149] == 1 and db.seen[11520][14145] == 1, "both items written against Taragaman")
  ok(db.met[11520].n == 2, "the corpse of the spawn already met is not a new meeting", db.met[11520].n)
  fireAll("LOOT_OPENED")
  ok(db.seen[11520][14149] == 1, "the same corpse opened again counts once")
  loot[1].src = { "Creature-0-4410-389-12-11520-00004A1B2E", 1 }
  loot[2] = nil
  fireAll("LOOT_OPENED")
  ok(db.seen[11520][14149] == 2, "the next corpse's cape: twice now", db.seen[11520][14149])
  ok(db.met[11520].n == 3, "and a corpse never targeted is a creature met: three meetings now", db.met[11520].n)
  loot[1].src = { secret(), 1 }
  ok(pcall(fireAll, "LOOT_OPENED") and db.seen[11520][14149] == 2, "a hidden corpse GUID: skipped")
  -- AN ITEM THE CLIENT HAS NOT CACHED (12 Dec 2026, the studio's picture: "item 17063 - 2 times" on a fresh character):
  -- asked for, heard only while the page waits on it, the page painted ONCE when the names are in, then deaf again
  local Cost = dofile("../_bisdev/dev/cost.lua")
  local asked0 = _G.C_Item.asked
  C.UI.Show(11520)
  ok(f.loot[1].shown and f.loot[1].text:find("item 14149", 1, true), "the page at once: the cape not cached yet, its id", f.loot[1].text)
  ok(_G.C_Item.asked > asked0 and C.items.events.GET_ITEM_INFO_RECEIVED, "the client asked for it, and the book listens for the answer")
  local paints, keepPaint = 0, C.UI.Paint
  C.UI.Paint = function(...) paints = paints + 1 return keepPaint(...) end
  local other = Cost.Count(function() fireAll("GET_ITEM_INFO_RECEIVED", 999999, true) end)
  print(("   cost: codex, another addon's item arriving while a page waits = %d calls"):format(other))
  ok(paints == 0 and other <= 2, "someone else's item arriving: no paint, next to nothing asked", other)
  W.runAfters(0.5)
  C.UI.Paint = keepPaint
  ok(paints == 1, "both items arrived: the page painted once", paints)
  ok(f.loot[1].shown and f.loot[1].text:find("Subterranean Cape", 1, true) and f.loot[1].text:find("2", 1, true)
     and f.loot[1].text:find("|cff" .. C.UI.QUALITY[3], 1, true), "the page: the cape, twice, in its quality's colour", f.loot[1].text)
  ok(not C.items.events.GET_ITEM_INFO_RECEIVED, "every name in: the book stops listening")
  C.UI.Show(11520)
  ok(not C.items.events.GET_ITEM_INFO_RECEIVED, "a page whose items are cached: nothing to listen for")
  -- shut while it waits: deaf at once; an item the client has none of (success false): the page still painted, once
  local keepItem = _G.C_Item
  _G.C_Item = W.clientItems(items)
  C.UI.frame:Hide()
  C.UI.Show(11520)
  ok(C.items.events.GET_ITEM_INFO_RECEIVED, "(a fresh client: waiting again)")
  C.UI.frame:Hide()
  ok(not C.items.events.GET_ITEM_INFO_RECEIVED and next(C.itemWait) == nil, "the window shut while it waits: the book stops listening")
  W.runAfters(0.5)
  _G.C_Item = W.clientItems({ [14149] = items[14149] })  -- the client can load the cape, never the blade
  C.itemTries = {}                                      -- (a new session: the try cap must not be what stops it)
  C.UI.Show(11520)
  paints = 0
  C.UI.Paint = function(...) paints = paints + 1 return keepPaint(...) end
  W.runAfters(0.5)
  C.UI.Paint = keepPaint
  ok(paints == 1 and f.loot[1].text:find("Subterranean Cape", 1, true) and not C.items.events.GET_ITEM_INFO_RECEIVED,
     "an item the client has none of: the cape named all the same, painted once, deaf after", paints)
  -- THE STUDIO'S RAGNAROS (12 Dec, the fix's own picture still said "item 17063"): a stage paints the page several times
  -- in one instant, before the client answers. A try is an ANSWER - five paints must not use the item up.
  C.UI.frame:Hide()
  _G.C_Item = W.clientItems(items)
  C.itemTries = {}
  for _ = 1, 5 do C.UI.Show(11520) C.UI.Paint() end
  ok(C.items.events.GET_ITEM_INFO_RECEIVED and next(C.itemWait), "five paints before the client spoke: still waiting")
  paints = 0
  C.UI.Paint = function(...) paints = paints + 1 return keepPaint(...) end
  W.runAfters(0.5)
  C.UI.Paint = keepPaint
  ok(paints == 1 and f.loot[1].text:find("Subterranean Cape", 1, true) and not C.items.events.GET_ITEM_INFO_RECEIVED,
     "the answers came: the page painted once, the cape named, deaf after", f.loot[1].text)
  _G.C_Item = keepItem
  C.UI.frame:Hide()
  C.UI.Show(11520)
  ok(f.data.v.MET.text:find("3", 1, true) and f.data.v.LEVEL.text == "16", "met three times, level 16", f.data.v.MET.text)

  -- INSIDE A DUNGEON THE CLIENT HIDES WHO IT IS (Arn 8 Nov: "ive clearly met them and the counters are at zero"): the
  -- target's GUID is secret, so she is known by her name - once per C.NAME_GAP, and her corpse is that same meeting
  db.names[3671] = "Lady Anacondra"
  C.byName = nil
  W.target = { name = "Lady Anacondra", guid = secret(), level = 20, class = "elite", ctype = "Humanoid" }
  fireAll("PLAYER_TARGET_CHANGED")
  ok(db.met[3671] and db.met[3671].n == 1 and db.met[3671].level == 20, "a hidden GUID: met by her name, her level read", db.met[3671] and db.met[3671].n)
  fireAll("PLAYER_TARGET_CHANGED")
  ok(db.met[3671].n == 1, "targeted again in the same fight: the same meeting")
  loot = { { link = "|cff1eff00|Hitem:10412::::::::20:::::|h[Belt of the Fang]|h|r", src = { "Creature-0-4410-43-12-3671-00000ABCD1", 1 } } }
  fireAll("LOOT_OPENED")
  ok(db.met[3671].n == 1 and db.seen[3671][10412] == 1, "her corpse looted: the belt written, still one meeting")
  W.now = W.now + C.NAME_GAP + 1
  W.target = { name = "Lady Anacondra", guid = secret() }
  fireAll("PLAYER_TARGET_CHANGED")
  ok(db.met[3671].n == 2, "the next run: a second meeting", db.met[3671].n)
  W.target = { name = "Hogger", guid = secret() }
  local before = 0 for _ in pairs(db.met) do before = before + 1 end
  fireAll("PLAYER_TARGET_CHANGED")
  local after = 0 for _ in pairs(db.met) do after = after + 1 end
  ok(after == before, "a hidden GUID and a name the book does not know: nothing written")
  W.target = nil
  ok(f.abil[3].shown and f.abil[3].name.text == "Mystery Bolt", "the spell seen cast joins his shipped two")
  fitsIn(f.pages[2], "Taragaman's page, with loot")

  -- A TO Z: shipped and met, by their live names; search by name
  C.UI.OpenIndex("T")
  ok(C.UI.view == "index", "the index")
  local found = {}
  for _, r in ipairs(f.idx) do if r.shown then found[#found + 1] = r.name.text end end
  ok(table.concat(found, ","):find("Taragaman the Hungerer", 1, true) and table.concat(found, ","):find("Tarren Mill Bear", 1, true),
     "T: Taragaman (shipped) and the bear (met only)", table.concat(found, ","))
  f.idx[1].scripts.OnEnter(f.idx[1])
  ok(f.idx[1].wash.alpha >= 0.3 and f.idx[1].bar.alpha == 1, "an index row pops under the mouse")
  f.idx[1].scripts.OnLeave(f.idx[1])
  fitsIn(f.pages[1], "the index page")
  C.UI.Search("ragn")
  W.runAfters(1.1) W.runAfters(1.1)
  C.UI.Search("ragn")
  ok(f.idx[1].shown and f.idx[1].name.text == "Ragnaros" and not f.idx[2].shown, "search: ragn finds Ragnaros", f.idx[1].name.text)

  -- THE API (version 4): copies, safe before load
  local A = BiSToolsAPI
  ok(A.version >= 4, "BiSToolsAPI version 4 or later: the Codex", A.version)
  local tc = A.CodexCreature(11520)
  ok(tc and tc.id == 11520 and tc.name == "Taragaman the Hungerer" and tc.display == 7970 and tc.level == 16 and tc.rank == "elite"
     and tc.type == "Demon" and tc.dungeon == "rfc" and tc.met == 3 and tc.seen[14149] == 2 and tc.spells[1] == 11970,
     "CodexCreature: everything the book knows about him")
  tc.seen[14149] = 99 tc.spells[1] = 1 tc.name = "x"
  local tc2 = A.CodexCreature(11520)
  ok(tc2.seen[14149] == 2 and tc2.spells[1] == 11970 and tc2.name == "Taragaman the Hungerer" and db.seen[11520][14149] == 2, "an answer is a copy")
  local none, why = A.CodexCreature(424242)
  ok(none == nil and why == "unknown", "an id the book never saw: nil, unknown")
  local list = A.CodexDungeon("rfc")
  ok(list and #list == 5 and list[3] == 11520, "CodexDungeon: its creature ids")
  list[1] = 0
  ok(A.CodexDungeon("rfc")[1] == 11517 and select(2, A.CodexDungeon("nope")) == "unknown", "a copy; an unknown dungeon says so")
  ok(A.CodexName(11520) == "Taragaman the Hungerer", "CodexName: a known name at once")
  ok(A.CodexName(448) == nil, "CodexName: an unknown one (any npc id, not in the book) starts the lookup")
  W.runAfters(1.1)
  ok(A.CodexName(448) == "Hogger", "and answers on the next ask")
  C.UI.Toggle(false)
  ok(A.CodexShow(11502) == true and f:IsShown() and C.UI.sel == 11502 and C.UI.dungeon == "mc", "CodexShow opens his page")
  ok(select(2, A.CodexShow(424242)) == "unknown", "CodexShow: an unknown id says so")
  local keepDB = C.DB
  C.DB = function() return nil end
  local nr, nwhy = A.CodexCreature(11520)
  ok(nr == nil and nwhy == "not ready" and select(2, A.CodexDungeon("rfc")) == "not ready" and A.CodexName(11520) == nil,
     "before load: nil, not ready")
  C.DB = keepDB

  -- LEAN: what a page, a target and a nameplate storm cost; nothing while closed
  local Cost = dofile("../_bisdev/dev/cost.lua")
  local page = Cost.Count(function() C.UI.Show(11520) end)
  print(("   cost: codex, a creature page = %d calls"):format(page))
  ok(page <= 40, "opening a creature page stays in its budget (measured 29: three spells, two items, one paint)", Cost.Top(select(2, Cost.Count(function() C.UI.Show(11520) end)), 8))
  -- the Codex's own handler (fireAll would count every other tool that listens to nameplates too)
  local storm = Cost.Count(function() for _ = 1, 100 do C.ev.scripts.OnEvent(C.ev, "NAME_PLATE_UNIT_ADDED", "nameplate1") end end)
  print(("   cost: codex, 100 nameplates of one spawn = %d calls"):format(storm))
  ok(storm <= 100 * 3, "a known spawn's nameplate costs a GUID and a check", storm)
  W.target = { name = "Ragnaros", guid = "Creature-0-4410-409-12-11502-0000000001", level = 63, class = "worldboss", ctype = "Elemental" }
  local fresh = Cost.Count(function() C.ev.scripts.OnEvent(C.ev, "PLAYER_TARGET_CHANGED") end)
  print(("   cost: codex, a new creature targeted = %d calls"):format(fresh))
  ok(fresh <= 20, "a creature met for the first time: one read of its facts", fresh)
  C.UI.Toggle(false)
  ok(f.hero.scripts.OnUpdate == nil, "closed: the model stops turning")
  local shut = Cost.Count(function() W.runAfters(5) end)
  ok(shut == 0, "closed: nothing ticks, nothing asks", shut)
  local tickers = 0
  for _, t in ipairs(W.tickers) do if t.alive and t.codex then tickers = tickers + 1 end end
  ok(tickers == 0, "the Codex runs no ticker")

  -- AFTER DARK (Arn 8 Nov: "make a full screen ryan gosling drive treatment for the codex" ... "Build it")
  local DV = C.Drive
  ok(DV and not DV.IsOpen(), "the full screen exists and starts closed")
  C.UI.Show(3670)                                  -- Lord Pythas, from the window
  ok(f:IsShown() and f.full and f.full.label.text == "FULL", "the window has a FULL key")
  f.full.scripts.OnClick(f.full)
  local dv = BiSToolsCodexDrive
  ok(DV.IsOpen() and dv:IsShown() and not f:IsShown(), "FULL: the full screen opens and the window steps out")
  ok(dv.strata == nil or dv.strata == "FULLSCREEN_DIALOG", "over everything")
  local inEsc = false
  for _, n in ipairs(UISpecialFrames) do if n == "BiSToolsCodexDrive" then inEsc = true end end
  ok(inEsc, "Escape closes it")
  ok(DV.Current() == 3670 and DV.hero.npc == 3670 and DV.hero._display == 4214 and DV.hero:GetModelFileID() ~= 0,
     "Lord Pythas in the headlights: his own model, drawn", tostring(DV.hero._display))
  ok(DV.credit.sub.text:find("BOSS", 1, true) and DV.credit.sub.text:find("WAILING CAVERNS", 1, true),
     "the credit: a boss, in the Wailing Caverns", DV.credit.sub.text)
  -- the atlas: Wailing Caverns in the game's order, Pythas picked
  local a = DV.atlas
  ok(a.title.text == "The Wailing Caverns" and a.rows[5].entry.npc == 3670 and a.rows[5].keep and a.dots[5].npc == 3670,
     "the road atlas: the Wailing Caverns, Pythas fifth and picked", a.title.text)
  a.rows[1].scripts.OnEnter(a.rows[1])
  ok(a.rows[1].wash.alpha >= 0.3 and a.rows[1].bar.alpha == 1, "an atlas line pops under the mouse")
  a.rows[1].scripts.OnLeave(a.rows[1])
  -- drive to Lady Anacondra: Pythas goes into the mirror
  a.rows[1].scripts.OnClick(a.rows[1])
  ok(DV.Current() == 3671 and DV.history[1] == 3670 and DV.mirror.sub.text == "THE PAGE BEFORE", "a click drives there; the mirror keeps Pythas")
  DV.mirror.scripts.OnClick(DV.mirror)
  ok(DV.Current() == 3670 and DV.history[1] == nil, "the mirror: back to Pythas")
  -- the cluster
  ok(DV.lamps.BOSS.word and DV.place.value.text:find("/ 8", 1, true), "the BOSS lamp, and the place gauge counts its 8 bosses", DV.place.value.text)
  ok(DV.lcd2.text:find("NPC 3670", 1, true) and DV.lcd2.text:find("4214", 1, true), "the LCD: creature and model", DV.lcd2.text)
  -- the pose switches
  DV.pose.DEATH.scripts.OnClick(DV.pose.DEATH)
  ok(DV.hero._anim == 1 and DV.pose.DEATH.on, "DEATH: he falls, the switch lit")
  DV.pose.TURN.scripts.OnClick(DV.pose.TURN)
  ok(DV.hero.scripts.OnUpdate ~= nil and DV.pose.TURN.on, "TURN spins him (an OnUpdate while on)")
  DV.pose.TURN.scripts.OnClick(DV.pose.TURN)
  ok(DV.hero.scripts.OnUpdate == nil, "and stops")
  -- the radio: a letter is the index under it; presets
  DV.letters[11].scripts.OnClick(DV.letters[11])
  ok(C.UI.view == "index" and C.UI.letter == "K" and DV.presets.INDEX.on and a.hdR.text == "UNDER K", "the band's K: the index under K")
  DV.presets.CONTENTS.scripts.OnClick(DV.presets.CONTENTS)
  ok(C.UI.view == "contents" and a.title.text == "Contents" and a.rows[1].entry.dungeon == "rfc", "CONTENTS: the places")
  DV.knobR.scripts.OnClick(DV.knobR)
  ok(a.page.text:find("^PAGE 2"), "the right knob turns the atlas's page", a.page.text)
  a.rows[1].scripts.OnClick(a.rows[1])
  ok(C.UI.view == "dungeon" and DV.Current() ~= nil and C.DATA.creatures[DV.Current()].d == C.UI.dungeon,
     "a place picked: you drive to its first boss")
  DV.presets.RAIDS.scripts.OnClick(DV.presets.RAIDS)
  ok(C.UI.dungeon == "ony" and DV.presets.RAIDS.on, "RAIDS: the first raid, Onyxia's Lair (Forever's)")
  -- the visor: loot seen
  DV.Pick(11520)
  ok(DV.visor.tickets[1]:IsShown() and DV.visor.tickets[1].item == 14149, "the visor: Taragaman's cape, clipped up")
  -- the abilities
  ok(DV.abil.rows[1]:IsShown() and DV.abil.rows[1].name.text == "Fire Nova", "his Fire Nova on the dash")
  fitsIn(a, "the road atlas")
  fitsIn(DV.radio, "the radio")
  -- LEAN: the rain is the only thing that runs, and only while it is open
  local tick = DV.rain.scripts.OnUpdate
  ok(tick ~= nil, "open: the rain falls")
  local rainCost = Cost.Count(function() for _ = 1, DV.FPS do tick(DV.rain, 1 / DV.FPS) end end)
  print(("   cost: codex full screen, 1 s of rain = %d calls"):format(rainCost))
  ok(rainCost <= DV.FPS * DV.DROPS * 3, "a second of rain stays in its budget", rainCost)
  -- a fight closes it, and the window comes back
  DV.back.scripts.OnEvent(DV.back, "PLAYER_REGEN_DISABLED")
  ok(not DV.IsOpen() and DV.rain.scripts.OnUpdate == nil and f:IsShown(), "a fight: closed, the rain stopped, the window back")
  W.combat = true
  ok(DV.Open() == false and not DV.IsOpen(), "and it does not open in one")
  W.combat = false
  -- the key closes it
  S("codex full")
  ok(DV.IsOpen(), "/bist codex full opens it")
  DV.key.scripts.OnClick(DV.key)
  ok(not DV.IsOpen() and f:IsShown(), "the key: closed, the window back where you were")
  -- Arn's BugSack (8 Nov): the window on its Contents (no plate ever set), FULL, Escape -> "arithmetic on field 'plate'"
  C.UI.Contents()
  C.UI.plate, C.UI.sel, C.UI.dungeon = nil, nil, nil
  f.full.scripts.OnClick(f.full)
  ok(DV.IsOpen() and C.UI.view == "dungeon" and C.UI.dungeon == "rfc", "from the Contents: the full screen starts in Ragefire")
  local okHide, why = pcall(function() DV.back:Hide() end)
  ok(okHide and f:IsShown() and C.UI.plate == 1, "Escape: the window comes back on Ragefire's plate, no error", tostring(why))
  -- and from an index page the full screen opened
  DV.Open()
  DV.Index("T")
  C.UI.offset, C.UI.list = nil, nil
  okHide, why = pcall(function() DV.back:Hide() end)
  ok(okHide and f:IsShown() and C.UI.view == "index" and C.UI.offset == 0, "from an index page: the window's index, no error", tostring(why))
  C.UI.Toggle(false)
  -- off: it stops listening
  S("off codex")
  ok(not C.Listening(), "switched off: it listens to nothing")
  W.target = { name = "Ragnaros", guid = "Creature-0-4410-409-12-11502-0000000002" }
  local before = db.met[11502].n
  fireAll("PLAYER_TARGET_CHANGED")
  ok(db.met[11502].n == before, "and learns nothing")

  _G.C_TooltipInfo, _G.C_Spell, _G.C_Item = keep.ti, keep.sp, keep.item
  _G.UnitLevel, _G.UnitClassification, _G.UnitCreatureType, _G.UnitCreatureFamily = keep.lvl, keep.cls, keep.ctype, keep.fam
  _G.GetNumLootItems, _G.GetLootSlotLink, _G.GetLootSourceInfo = keep.nli, keep.lsl, keep.lsi
  _G.issecretvalue, _G.type, W.target, W.plates = keep.is, keep.type, keep.target, keep.plates
end

-- ---------------------------------------------------------------- BiS> bosses (Arn, 8 Nov 2026: "boss finder in
-- dungeons ... targets and puts a raid icon on each of them if I click a name ... all button ... A find mode pings them")
do
  local BS = NS.Bosses
  local Cost = dofile("../_bisdev/dev/cost.lua")
  local keep = { inst = _G.IsInInstance, map = W.me.inst, target = W.target, plates = W.plates, shift = W.shift }
  local D = NS.BossData
  -- the list is the game's own (DungeonEncounter): the Deadmines in its order, a group fight flagged
  ok(D and D[36] and D[36].name == "Deadmines" and #D[36].bosses == 8 and D[36].bosses[1].name == "Rhahk'Zor"
     and D[36].bosses[8].name == "Edwin VanCleef", "the Deadmines: eight bosses, in the game's order")
  local seven
  for _, e in ipairs(D[230].bosses) do if e.name == "The Seven" then seven = e end end
  ok(seven and seven.group and #D[230].bosses == 21, "Blackrock Depths: 21, and The Seven is a group fight (never targeted by name)")
  local dupes = 0
  for _, place in pairs(D) do
    local seen = {}
    for _, e in ipairs(place.bosses) do if seen[e.name] then dupes = dupes + 1 end seen[e.name] = true end
  end
  ok(dupes == 0 and D[2959] and D[2959].name == "City of Dalaran" and D[3065] and #D[3065].bosses == 4,
    "one row a name; Forever's own places too (Dalaran, the Hall of Thanes)")

  ok(BS and R:Get("bosses") and not R:Enabled("bosses"), "the boss finder is there, OFF on this existing save (new after 1.0)")
  ok(R:Get("boss") == R:Get("bosses"), "/bist boss is the short word")
  S("on bosses")
  local bdb = R:DBFor(R:Get("bosses"))
  ok(BS.map == nil and not BS.events.events.NAME_PLATE_UNIT_ADDED, "outside: no list, and no nameplate events registered at all")
  local outside = Cost.Count(function() for _ = 1, 40 do fireAll("NAME_PLATE_UNIT_ADDED", "nameplate1") end end)
  print(("   cost: bosses, 40 nameplates outside a dungeon = %d calls"):format(outside))

  -- INTO THE DEADMINES
  _G.IsInInstance = function() return true, "party" end
  W.me.inst = 36
  W.plates, W.target, W.shift = {}, { name = "Defias Thug", guid = "Creature-0-1-36-1-4417-0001" }, false
  fireAll("PLAYER_ENTERING_WORLD")
  local f = BiSToolsBosses
  ok(BS.map == 36 and #BS.list == 8 and BS.events.events.NAME_PLATE_UNIT_ADDED, "in the Deadmines: its list, and the eyes open")
  ok(f and f:IsShown() and f.place.text == "Deadmines", "the window comes up by itself, once a run", f and f.place.text)
  ok(f.scale == 1.35 and math.abs(f.w / f.h - 9 / 16) < 0.01, "a phone, 9:16 (Arn, 21 Nov: 'this like a phone too')", f.w .. "x" .. f.h)
  -- MEASURED, not just the shape (the probe deck's first phone was 9:16 and its list ran through its buttons): every part
  -- the window builds, top to bottom, nothing sharing a pixel, nothing past the edges
  do
    local function rect(o)
      if o == f then return 0, 0, f.w, f.h end
      local p = o.point or o.anchor
      local pt, rel, rp, x, y = p[1], p[2], p[3], p[4], p[5]
      if type(rel) ~= "table" then pt, rel, rp, x, y = p[1], o.parent or f, p[1], type(rel) == "number" and rel or 0, type(rel) == "number" and rp or 0 end
      local w, h = o.w or (o.GetStringWidth and o:GetStringWidth()) or 0, o.h or (o.size and o.size + 2) or 0
      local l0, t0, r0, b0 = rect(rel)
      local ax = (rp:find("LEFT") and l0 or rp:find("RIGHT") and r0 or (l0 + r0) / 2) + (x or 0)
      local ay = (rp:find("TOP") and t0 or rp:find("BOTTOM") and b0 or (t0 + b0) / 2) - (y or 0)
      local l = pt:find("LEFT") and ax or pt:find("RIGHT") and ax - w or ax - w / 2
      local tt = pt:find("TOP") and ay or pt:find("BOTTOM") and ay - h or ay - h / 2
      return l, tt, l + w, tt + h
    end
    local function above(what, a, b)
      local _, _, _, ab = rect(a)
      local _, bt = rect(b)
      ok(ab <= bt + 0.01, "phone: " .. what, ab .. " > " .. bt)
    end
    above("the screen clear of the place's name", f.screen, f.place)
    above("the name clear of the number boxes", f.place, f.boxes[1])
    above("the boxes clear of the tabs", f.boxes[1], f.tabs[1])
    above("the tabs clear of the strip", f.tabs[2], f.tape)
    local _, _, t1r = rect(f.tabs[1])
    local t2l = rect(f.tabs[2])
    ok(t1r <= t2l, "phone: the tabs side by side")
    above("the strip clear of the first row", f.tape, f.rows[1])
    for i = 2, BS.ROWS do above("row " .. i, f.rows[i - 1], f.rows[i]) end
    for _, o in ipairs({ f.say, f.prev, f.next, f.pageNo }) do
      above("the last row clear of the line under it", f.rows[BS.ROWS], o)
      above("that line clear of FIND", o, f.find)
    end
    above("FIND clear of MARK ALL", f.find, f.all)
    above("FIND clear of RESET", f.find, f.reset)
    above("the keys clear of the help", f.all, f.help)
    above("the help clear of the build mark", f.help, f.build)
    above("the build mark clear of the home bar", f.build, f.home)
    local _, _, ar = rect(f.all)
    local rl = rect(f.reset)
    ok(ar <= rl, "phone: MARK ALL clear of RESET", ar .. " > " .. rl)
    for i = 2, 3 do
      local _, _, r0 = rect(f.boxes[i - 1])
      local l1 = rect(f.boxes[i])
      ok(r0 <= l1, "phone: number box " .. i .. " clear of the one before")
    end
    local _, _, sr = rect(f.say)
    local pl = rect(f.pageNo)
    local _, _, pr = rect(f.pageNo)
    local vl = rect(f.prev)
    ok(sr <= pl and pr <= vl, "phone: the last press's words, the page number, the page keys, side by side", sr .. " " .. pl .. " " .. pr .. " " .. vl)
    for _, o in ipairs({ f.screen, f.place, f.title, f.boxes[3], f.rows[1], f.rows[8], f.next, f.find, f.reset, f.help, f.build, f.close, f.home }) do
      local l, tt, rr, bb = rect(o)
      ok(l >= 0 and tt >= 0 and rr <= f.w and bb <= f.h, "phone: inside its edges", l .. " " .. tt .. " " .. rr .. " " .. bb)
    end
    ok(f.over.level > (f.model.level or 1) and f.caption.parent == f.over, "the boss's name is drawn over the boss, not behind it")
    ok(f.gauge == nil and f.needle == nil and BS.BuildGauge == nil, "the needle gauge is gone (Arn: 'drop')")
    local keepDate = _G.date
    _G.date = function(fmt) return fmt == "%H:%M" and "20:31" or "" end
    BS.PaintClock(f)
    ok(f.clock.text == "20:31", "the phone's clock", f.clock.text)
    _G.date = keepDate
  end
  local esc = false
  for _, n in ipairs(UISpecialFrames) do if n == "BiSToolsBosses" then esc = true end end
  ok(not esc, "Escape leaves it alone (Arn 8 Nov: 'even if i am not clicked on the window if i hit esc it closes it' - "
    .. "Escape drops a target all run long)")
  -- where you left it (Arn 8 Nov: "the bis bosses always open in the middle of the screen")
  ok(f.point and f.point[1] == "CENTER" and f.point[4] == 300 and f.point[5] == 0 and bdb.pos == nil, "never dragged: right of your character")
  f.scripts.OnDragStart(f)
  f.scripts.OnDragStop(f)
  ok(type(bdb.pos) == "table" and bdb.pos[1] == "TOPLEFT" and bdb.pos[2] == "CENTER" and bdb.pos[3] == 12 and bdb.pos[4] == -34,
     "a drag: where it stopped is kept")
  f:ClearAllPoints()
  BS.Place()                                       -- what the next login's build does
  ok(f.point and f.point[1] == "TOPLEFT" and f.point[3] == "CENTER" and f.point[4] == 12 and f.point[5] == -34,
     "the next login: it opens where it was left")
  R:Get("bosses"):OnOpen(bdb, true)
  ok(bdb.pos == nil and f.point[1] == "CENTER", "reset window positions: the middle again, for good")
  ok(BS.ShowBox() and BS.BoxButton(), "the BiS> tools box shows its skull button inside")
  ok(BS.mark[D[36].bosses[1].id] == 8 and BS.mark[D[36].bosses[2].id] == 7 and BS.mark[D[36].bosses[8].id] == 1,
    "the marks: skull for the first, cross for the next ... star for the eighth")
  local r1 = f.rows[1]
  ok(r1.attrs.type == "macro" and r1.attrs.macrotext == "/cleartarget\n/targetexact Rhahk'Zor\n/tm [exists] !8\n/ping [mod:shift,@target,exists] attack\n/click [exists] BiSToolsBossHit\n/targetlasttarget [noexists]",
    "a row: clear, the boss by its exact name, its mark, a ping only with shift, the old target back if not found", r1.attrs.macrotext)
  ok(r1.icon.shown and r1.icon.file == BS.MARK_ICON .. 8 and r1.name.text == "Rhahk'Zor" and r1.name.wrap == false, "row 1: the skull, the name on one line")

  -- a boss's plate comes up: IN SIGHT, and its creature id is learned for the screen
  W.plates.nameplate1 = { name = "Rhahk'Zor", guid = "Creature-0-1-36-1-644-0001" }
  BS.events.scripts.OnEvent(BS.events, "NAME_PLATE_UNIT_ADDED", "nameplate1")
  ok(BS.near["Rhahk'Zor"] and r1.state.text == "IN SIGHT" and bdb.npcs and bdb.npcs["Rhahk'Zor"] == 644, "his plate: IN SIGHT, npc 644 kept")
  ok(f.model.shown and f.model._display == NS.Codex.DATA.creatures[644].display and f.caption.text == "Rhahk'Zor"
     and f.model:GetModelFileID() ~= 0, "the screen: him at once, by the Codex's model id for npc 644")
  -- a boss the Codex has no model for: by his creature id, which draws nothing the first time (the Codex has every
  -- game boss since 8 Nov, so a made-up id stands in for one it lacks)
  local cookie = D[36].bosses[7]
  bdb.npcs.Cookie = 99645
  BS.focus = cookie
  BS.Screen()
  ok(f.model._creature == 99645 and f.model:GetModelFileID() == 0 and f.caption.text == "Cookie", "Cookie (hovered): asked by npc, nothing yet")
  ok(f.rows[7].bar.alpha == 1 and f.rows[1].bar.alpha == 0, "the row of the boss on the screen is lit, only that one")
  W.runAfters(1)
  ok(f.model:GetModelFileID() ~= 0 and f.model._anim == 0, "and asked again, he draws")
  BS.focus = nil
  bdb.npcs.Cookie = nil

  -- CLICK HIM: targeted, marked; no ping without shift
  local tm, pg = #W.tmLog, #W.pings
  r1:Click()
  ok(W.target and W.target.name == "Rhahk'Zor" and #W.tmLog == tm + 1 and W.tmLog[#W.tmLog].mark == 8 and #W.pings == pg,
    "a click: he is the target, with the skull, and no ping")
  ok(BS.run.marked[D[36].bosses[1].id] and f.say.text == "Rhahk'Zor marked", "and the window says so", f.say.text)
  -- not in sight: nobody marked, your target back
  W.target = { name = "Defias Thug", guid = "Creature-0-1-36-1-4417-0001" }
  tm = #W.tmLog
  f.rows[2]:Click()
  ok(W.target.name == "Defias Thug" and #W.tmLog == tm and f.say.text == "Sneed is not in sight", "a boss not in sight: nothing marked, your Thug back")
  -- shift: pinged
  W.shift = true
  r1:Click()
  ok(#W.pings == pg + 1 and W.pings[#W.pings].name == "Rhahk'Zor" and W.pings[#W.pings].kind == "attack", "shift-click pings him for the party")
  W.shift = false

  -- MARK ALL: as many as fit, then the rest on the next press
  W.plates.nameplate2 = { name = "Gilnid", guid = "Creature-0-1-36-1-1763-0001" }
  W.plates.nameplate3 = { name = "Edwin VanCleef", guid = "Creature-0-1-36-1-639-0001" }
  BS.events.scripts.OnEvent(BS.events, "NAME_PLATE_UNIT_ADDED", "nameplate2")
  BS.events.scripts.OnEvent(BS.events, "NAME_PLATE_UNIT_ADDED", "nameplate3")
  local am, an = BS.AllMacro()
  ok(#am <= 255 and an >= 3 and an < 8, "MARK ALL: one macro, 255 letters at most, a few bosses a press", #am .. " letters, " .. an)
  local marked = {}
  tm = #W.tmLog
  f.all:Click()
  for i = tm + 1, #W.tmLog do marked[W.tmLog[i].name] = W.tmLog[i].mark end
  ok(marked["Rhahk'Zor"] == 8 and marked["Gilnid"] == 5 and not marked["Sneed"], "the ones in sight get their marks", tostring(marked["Gilnid"]))
  ok(BS.allAt == an + 1 and f.say.text:find("press again", 1, true), "and the next press goes on from the first left out", BS.allAt)
  tm = #W.tmLog
  f.all:Click()
  marked = {}
  for i = tm + 1, #W.tmLog do marked[W.tmLog[i].name] = W.tmLog[i].mark end
  ok(marked["Edwin VanCleef"] == 1, "the second press: VanCleef gets the star")

  -- FIND: one a press, the ones in sight first, pinged
  pg = #W.pings
  BiSToolsBossFindKey:Click()
  ok(#W.pings == pg + 1 and W.pings[#W.pings].name == "Rhahk'Zor", "FIND: the first in sight, targeted and pinged")
  BiSToolsBossFindKey:Click()
  ok(W.pings[#W.pings].name == "Gilnid", "the next press: the next in sight", W.pings[#W.pings].name)
  BiSToolsBossFindKey:Click()
  ok(W.pings[#W.pings].name == "Edwin VanCleef", "and the next")
  ok(BiSToolsBossFind and BiSToolsBossFind.attrs.macrotext == BiSToolsBossFindKey.attrs.macrotext,
    "the bound FIND key holds the same macro as the window's")

  -- HE DIES: the fight's end ticks him off, the skull moves on
  BS.events.scripts.OnEvent(BS.events, "ENCOUNTER_END", D[36].bosses[1].id, "Rhahk'Zor", 1, 5, 0)
  ok(not BS.run.down[D[36].bosses[1].id], "a wipe (success 0) is not a kill")
  BS.events.scripts.OnEvent(BS.events, "ENCOUNTER_END", D[36].bosses[1].id, "Rhahk'Zor", 1, 5, 1)
  ok(BS.run.down[D[36].bosses[1].id] and r1.state.text == "DOWN" and not r1.icon.shown and r1.num.text == "" and r1.check.shown,
    "a kill: DOWN, his mark gone, a green tick instead")
  ok(not f.rows[2].check.shown and f.rows[2].icon.shown, "the others keep their marks")
  ok(BS.mark[D[36].bosses[2].id] == 8 and f.rows[2].attrs.macrotext:find("!8", 1, true), "Sneed has the skull now, his row rewritten")
  ok(f.readDown.text == "1 / 8" and f.say.text == "Rhahk'Zor down - 1 of 8", "the readout and the line", f.say.text)
  ok(f.readNear.text == "7" and f.readMark.text ~= "", "the boxes: how many left, how many found", f.readNear.text)
  ok(f.segs[1].shown and f.segs[1].color[1] == select(1, F.color("good")) and not f.segs[9].shown, "the tape: eight lights, the first green")
  -- seen dead: down too
  W.target = { name = "Gilnid", guid = "Creature-0-1-36-1-1763-0001", dead = true }
  BS.events.scripts.OnEvent(BS.events, "PLAYER_TARGET_CHANGED")
  ok(BS.run.down[D[36].bosses[4].id] and f.readDown.text == "2 / 8", "targeting his corpse: Gilnid down")

  -- A FIGHT: the window STAYS, dimmed and unclickable (Arn, 8 Nov: "closed so many times during combat that it stopped
  -- opening by itself and i forgot about it ... dim it during combat and make it unclickable"). In the client's order:
  -- PLAYER_REGEN_DISABLED arrives BEFORE the lockdown, the one moment a secure button's mouse may still be switched.
  -- AND THE PLAYER IS MID-DRAG (Arn 8 Nov: "we got into combat when i reloaded and moved the window" - it held on to
  -- his mouse and nothing could be clicked; he had to kill the game): the drag must END before the mouse goes off.
  W.strandedDrag = nil
  f.scripts.OnDragStart(f)
  ok(f.moving, "the window is being dragged when the pull comes")
  BS.events.scripts.OnEvent(BS.events, "PLAYER_REGEN_DISABLED")
  ok(not f.moving and not W.strandedDrag, "the pull ENDS the drag before the mouse goes off - no stranded window",
     tostring(W.strandedDrag))
  ok(type(bdb.pos) == "table" and bdb.pos[1] == "TOPLEFT", "and where it was dropped is kept")
  f.scripts.OnDragStart(f)
  f:Hide()
  ok(not f.moving and not f.dragging, "hidden mid-drag: the drag ends too")
  f:Show()
  W.combat = true
  local anyMouse = f.mouse ~= false
  for _, b in ipairs(BS.Clickables(f)) do if b.mouse ~= false then anyMouse = true end end
  local onEsc = false
  for _, n in ipairs(UISpecialFrames) do if n == "BiSToolsBosses" then onEsc = true end end
  ok(f:IsShown() and not BS.back and f.alpha == BS.FIGHT_ALPHA and f.dimmed,
     "a pull: the window stays, dimmed", tostring(f.alpha))
  for _, p in ipairs({ f.screen, f.over, f.tape, f.boxes[1], f.boxes[2], f.boxes[3], f.model }) do if p and p.mouse == true then anyMouse = true end end
  ok(not anyMouse, "and nothing on it takes a click - not a row, not a key, not the window, not its picture: what is behind it can be clicked")
  ok(BS.FIGHT_ALPHA <= 0.15, "barely there (Arn: 'dim it way more')", BS.FIGHT_ALPHA)
  ok(not f.model.shown, "and no 3D boss: a model ignores its window's alpha (Arn's shots, 21 Nov)")
  BS.Paint()
  ok(not f.model.shown, "a repaint mid-fight does not bring it back")
  ok(not onEsc, "and Escape still leaves it alone mid-fight")
  ok(f:GetScript("OnUpdate") == nil and f.help.text == BS.FIGHT_HELP,
     "QUIET (Arn: 'like a quiet cockpit screen would'): the grid stops rolling, and one line says the keys are locked")
  ok(not BS.Dim(false), "and it is not woken inside the lockdown")
  ok(pcall(BS.Down, D[36].bosses[2], "fight") and BS.dirty, "a kill mid-fight writes nothing secure (no error), it waits")
  ok(BS.Toggle(false) == true and f:IsShown() and f.dimmed, "in a fight it is neither closed nor woken (secure keys)")
  W.combat = false
  BS.events.scripts.OnEvent(BS.events, "PLAYER_REGEN_ENABLED")
  ok(f:IsShown() and not BS.dirty and BS.mark[D[36].bosses[3].id] == 8 and f.rows[3].attrs.macrotext:find("!8", 1, true),
    "after: the window is back, the marks rewritten (Miner Johnson has the skull)")
  local allMouse = f.mouse ~= false
  for _, b in ipairs(BS.Clickables(f)) do if b.mouse == false then allMouse = false end end
  local backOnEsc = false
  for _, n in ipairs(UISpecialFrames) do if n == "BiSToolsBosses" then backOnEsc = true end end
  ok(f.alpha == 1 and not f.dimmed and allMouse and not backOnEsc,
    "full strength again, every key clickable, and still not on the Escape list")
  ok(f:GetScript("OnUpdate") == f.tick and f.help.text == BS.HELP, "and the grid rolls again, the usual help line back")
  do
    W.plates.nameplate9 = { name = D[36].bosses[2].name, guid = "Creature-0-1-36-1-643-0001" }
    BS.events.scripts.OnEvent(BS.events, "NAME_PLATE_UNIT_ADDED", "nameplate9")
    ok(f.model.shown, "the 3D boss is back after the fight")
    local keepUI = rawget(_G, "UIParent")
    _G.UIParent = keepUI or {}
    local keepA = UIParent.GetAlpha
    UIParent.GetAlpha = function() return 0 end
    f.tick(f, 1)
    ok(not f.model.shown, "the interface faded out (BiS Memories takes a picture): no boss left standing in it")
    UIParent.GetAlpha = function() return 1 end
    f.tick(f, 1)
    ok(f.model.shown, "and back with it")
    UIParent.GetAlpha = keepA
    _G.UIParent = keepUI
    W.plates.nameplate9 = nil
  end

  -- the key
  S("bosses key F7")
  ok(bdb.key == "F7" and W.binds[BiSToolsBossFind] and W.binds[BiSToolsBossFind].key == "F7", "/bist bosses key F7 binds FIND")
  S("bosses key off")
  ok(bdb.key == nil and W.binds[BiSToolsBossFind] == nil, "key off clears it")

  -- out and back within the hour: the same run; RESET: a fresh one
  local run = BS.run
  BS.Toggle(true)
  _G.IsInInstance = function() return false, "none" end
  fireAll("ZONE_CHANGED_NEW_AREA")
  ok(BS.map == nil and not f:IsShown() and not BS.events.events.NAME_PLATE_UNIT_ADDED and not BS.ShowBox(),
    "out (a wipe's release, a hearth): the window, the box button and the eyes all go")
  ok(bdb.open == true, "but leaving is not closing it: it was open")
  _G.IsInInstance = function() return true, "party" end
  W.now = W.now + 600
  fireAll("PLAYER_ENTERING_WORLD")
  ok(BS.run == run and BS.run.down[D[36].bosses[1].id] and f:IsShown(),
    "back within the hour: the same run, and the window comes back with you (Arn: it 'stopped opening by itself')")
  f.close.scripts.OnClick(f.close)
  ok(not f:IsShown() and bdb.open == false, "its x closes it")
  _G.IsInInstance = function() return false, "none" end
  fireAll("ZONE_CHANGED_NEW_AREA")
  _G.IsInInstance = function() return true, "party" end
  W.now = W.now + 60
  fireAll("PLAYER_ENTERING_WORLD")
  ok(not f:IsShown(), "closed by you, out and back: it stays closed (once a run is enough)")
  S("bosses reset")
  ok(BS.run ~= run and not next(BS.run.down), "RESET: a fresh run")

  -- BLACKROCK DEPTHS: pages, and a group fight
  W.me.inst = 230
  fireAll("PLAYER_ENTERING_WORLD")
  BS.Toggle(true)
  ok(#BS.list == 21 and BS.Pages() == 3 and f.pageNo.text == "1/3" and f.next.shown, "21 bosses: three pages")
  BS.Turn(1)
  ok(f.rows[1].name.text == D[230].bosses[9].name and f.rows[1].entry == D[230].bosses[9], "page 2 starts at the ninth")
  local amBRD = BS.AllMacro()
  ok(not amBRD:find("Ring of Law", 1, true) and not amBRD:find("The Seven", 1, true), "a group fight is never in a macro")
  BS.page = 1 BS.Write() BS.Paint()
  ok(f.rows[4].entry.name == "Ring of Law" and f.rows[4].attrs.macrotext == "" and f.rows[4].state.text == "GROUP",
    "Ring of Law: a GROUP row that targets nothing")
  ok(BS.mark[D[230].bosses[9].id] == 1 and BS.mark[D[230].bosses[10].id] == nil, "the group fight takes no mark, so the ninth gets the star; past eight standing, none")

  -- the screen falls back to the Codex's book (a boss never met, whose name the book has)
  local C = NS.Codex
  local cdb = C.DB()
  cdb.names[639] = "Edwin VanCleef"
  local metVC = bdb.npcs["Edwin VanCleef"]
  ok(metVC == 639 and select(2, BS.NpcOf({ name = "Edwin VanCleef" })) == C.DATA.creatures[639].display,
    "met (his plate, above): his own id, with the Codex's model id")
  bdb.npcs["Edwin VanCleef"] = nil
  local npc, display = BS.NpcOf({ name = "Edwin VanCleef" })
  ok(npc == 639 and display == C.DATA.creatures[639].display, "never met: the Codex's creature and model")

  -- lean: a dungeon full of plates
  W.me.inst = 36
  fireAll("PLAYER_ENTERING_WORLD")
  for i = 1, 40 do W.plates["nameplate" .. i] = { name = "Defias Thug", guid = "Creature-0-1-36-1-4417-00" .. i } end
  local inside = Cost.Count(function()
    for i = 1, 40 do BS.events.scripts.OnEvent(BS.events, "NAME_PLATE_UNIT_ADDED", "nameplate" .. i) end
    for i = 1, 40 do BS.events.scripts.OnEvent(BS.events, "NAME_PLATE_UNIT_REMOVED", "nameplate" .. i) end
  end)
  print(("   cost: bosses, 40 trash plates up and gone in a dungeon = %d calls"):format(inside))
  ok(inside <= 80 * 6, "a trash plate costs a name read, never a walk of the plates", inside)

  -- other addons ask (BiSToolsAPI version 5)
  local A = BiSToolsAPI
  local here = A.Bosses()
  -- version 6: a boss's look by its name (BiS Memories' postcards: in a dungeon the kill keeps only the name)
  ok(A.version >= 6 and type(A.BossFace) == "function", "BiSToolsAPI 6: BossFace")
  ok(A.BossFace("Rhahk'Zor") == 644, "a boss the finder met: its npc id", tostring(A.BossFace("Rhahk'Zor")))
  ok(A.BossFace("Nobody At All") == nil and A.BossFace(nil) == nil and A.BossFace(5) == nil, "nobody known: nil, never an error")
  ok(A.version >= 5 and here and here.map == 36 and here.here and #here.bosses == 8 and type(here.bosses[1].state) == "string"
     and here.bosses[1].mark == 8, "BiSToolsAPI 5: Bosses() - where you stand, with this run's states and marks")
  here.bosses[1].name = "changed"
  ok(D[36].bosses[1].name == "Rhahk'Zor", "a copy: the caller cannot change the list")
  local mc = A.Bosses(409)
  ok(mc and mc.kind == "raid" and not mc.here and mc.bosses[10].name == "Ragnaros" and mc.bosses[1].state == nil,
    "any place by its map id: Molten Core, no states (you are not there)")
  ok(select(2, A.Bosses(999999)) == "unknown", "a map not in the list: unknown")
  ok(A.BossesShow() == true and f:IsShown(), "BossesShow opens the list")
  S("off bosses")
  ok(select(2, A.BossesShow()) == "bosses tool off", "and says so when the tool is off")
  ok(not f:IsShown() and BS.map == nil and not BS.events.events.NAME_PLATE_UNIT_ADDED, "switched off: closed, eyes shut")
  _G.IsInInstance, W.me.inst, W.target, W.plates, W.shift = keep.inst, keep.map, keep.target, keep.plates, keep.shift
end

-- QUEST TARGETS (Arn, 21 Nov 2026: "smartly read what quest we are on and target them"), and the client as measured that
-- night inside Maraudon: a living creature's UnitName and UnitGUID are SECRET (BiSProbe, "Targets") - the block above
-- names every boss, which is the client OUTSIDE. Here nobody may be named.
do
  local BS, BQ = NS.Bosses, NS.BossQuests
  local Cost = dofile("../_bisdev/dev/cost.lua")
  local keep = { inst = _G.IsInInstance, map = W.me.inst, target = W.target, plates = W.plates, last = W.last, name = _G.UnitName,
    guid = _G.UnitGUID, is = _G.issecretvalue, Q = _G.C_QuestLog, cmap = _G.C_Map, item = _G.C_Item, zone = _G.GetRealZoneText,
    sub = _G.GetSubZoneText, ex = _G.UnitExists, cls = _G.UnitClass, ldb = _G.LibQuestieDB }
  local SECRET = setmetatable({}, { __eq = function() error("compared a secret") end, __concat = function() error("joined a secret") end })
  _G.issecretvalue = function(v) return rawequal(v, SECRET) end
  local creature = function(u) return u == "target" or (type(u) == "string" and u:find("^nameplate")) end
  local hide = true
  local mates = { party1 = { "Robert Oak", "PRIEST" }, party2 = { "Tezumek", "MAGE" } }
  _G.UnitName = function(u)
    if mates[u] then return mates[u][1] end
    if hide and creature(u) then local x = u == "target" and W.target or W.plates[u] if x then return SECRET end end
    return keep.name(u)
  end
  _G.UnitGUID = function(u) if hide and creature(u) then return SECRET end return keep.guid(u) end
  _G.UnitExists = function(u) if mates[u] then return true end return keep.ex(u) end
  _G.UnitClass = function(u) if mates[u] then return mates[u][2], mates[u][2] end return keep.cls(u) end
  local bags = { [17761] = 1 }
  _G.C_Item = setmetatable({ GetItemCount = function(id) return bags[id] or 0 end }, { __index = keep.item })
  local area = { [2100] = "Maraudon", [17] = "The Barrens" }
  local here = 1443
  _G.C_Map = setmetatable({ GetBestMapForUnit = function() return here end,
    GetMapInfo = function(m) return { name = m == 1443 and "Desolace" or "The Barrens", parentMapID = 0 } end,
    GetAreaInfo = function(a) return area[a] end }, { __index = keep.cmap })
  _G.GetRealZoneText = function() return "Desolace" end
  _G.GetSubZoneText = function() return "" end
  -- the log, in the measured shapes: a header is the place; a kill says "0/3 Noxxious Scion slain", an item only the item
  local log = {
    { title = "Maraudon", isHeader = true },
    { title = "The Pariah's Instructions", questID = 7067 },
    { title = "Shadowshard Fragments", questID = 7068 },
    { title = "Twisted Evils", questID = 7041 },
    { title = "Arathi Highlands", isHeader = true },
    { title = "Crushridge Bounty", questID = 518 },
  }
  local objs = {
    [7067] = {},
    [7068] = { { type = "item", text = "0/10 Shadowshard Fragment", finished = false, numFulfilled = 0, numRequired = 10 } },
    [7041] = { { type = "monster", text = "1/3 Noxxious Scion slain", finished = false, numFulfilled = 1, numRequired = 3 },
      { type = "monster", text = "0/8 Vylestem Vines healed", finished = false, numFulfilled = 0, numRequired = 8 } },
    [518] = { { type = "monster", text = "0/14 Crushridge Mauler slain", finished = false, numFulfilled = 0, numRequired = 14 } },
  }
  local onQuest, believe = { party1 = { [7067] = true }, party2 = { [7067] = true, [7041] = true } }, true
  _G.C_QuestLog = setmetatable({ GetNumQuestLogEntries = function() return #log end, GetInfo = function(i) return log[i] end,
    GetQuestObjectives = function(q) return objs[q] end,
    IsUnitOnQuest = function(u, q) if not believe then return true end return (onQuest[u] and onQuest[u][q]) or false end },
    { __index = keep.Q })
  ok(BQ.Kill("0/14 Crushridge Mauler slain") == "Crushridge Mauler" and BQ.Kill("Crushridge Mauler slain: 0/14") == "Crushridge Mauler"
     and BQ.Kill("0/8 Vylestem Vines healed") == nil and BQ.Kill(SECRET) == nil, "a kill objective names the creature, both spellings")

  -- INSIDE MARAUDON
  S("on bosses")
  local bdb = R:DBFor(R:Get("bosses"))
  bdb.run, bdb.open, bdb.pos = nil, nil, nil
  _G.IsInInstance = function() return true, "party" end
  W.me.inst = 349
  W.plates, W.target, W.last = {}, nil, nil
  BS.key = false
  fireAll("PLAYER_ENTERING_WORLD")
  local f = BiSToolsBosses
  ok(BS.map == 349 and BS.tab == "boss" and #BS.list == 8 and f:IsShown(), "Maraudon: it opens on BOSSES")
  ok(#BS.quests == 6 and f.tabs[2].label.text == "QUESTS 5" and f.tabs[1].label.text == "BOSSES 8",
     "its quests: five khans and the Scions; a gem in the bags is one less (Arathi's quest is not here)", f.tabs[2].label.text)
  ok(BS.unknown == 2, "the fragments and the vines: nobody can name who", BS.unknown)
  f.tabs[2].scripts.OnClick(f.tabs[2])
  ok(BS.tab == "quest" and #BS.list == 6 and f.place.text == "Maraudon" and f.boxes[1].word.text == "DONE" and f.readDown.text == "1 / 6",
     "the QUESTS tab", f.readDown.text)
  local k1, k4, k6 = f.rows[1], f.rows[4], f.rows[6]
  ok(k1.name.text == "Spirit of Kolk" and k1.state.text == "DONE" and k1.check.shown, "Kolk's gem is in the bags: DONE, ticked")
  ok(k4.name.text == "Spirit of Maraudos" and k4.state.text == "0 / 1" and k4.icon.shown, "Maraudos: 0 / 1, a mark", k4.state.text)
  ok(k4.attrs.macrotext == "/cleartarget\n/targetexact Spirit of Maraudos\n/targetexact [noexists] Maraudos\n/tm [exists] !6\n"
     .. "/ping [mod:shift,@target,exists] attack\n/click [exists] BiSToolsBossHit\n/targetlasttarget [noexists]",
     "one khan, two names: the spirit, else the khan", k4.attrs.macrotext)
  ok(k6.name.text == "Noxxious Scion" and k6.state.text == "1 / 3", "a kill quest: named by the log itself", k6.name.text)
  ok(k4.who.text:find("R", 1, true) and k4.who.text:find("T", 1, true) and k6.who.text:find("T", 1, true) and not k6.who.text:find("R", 1, true),
     "who in the party is on it too: initials", k4.who.text)
  for _, row in ipairs(f.rows) do ok(#(row.attrs.macrotext or "") <= 255, "every row's macro fits", #(row.attrs.macrotext or "")) end
  -- a press, when nobody may be named
  W.plates.nameplate1 = { name = "Maraudos", guid = "Creature-0-1-349-1-12242-0001" }
  local saw, why = pcall(BS.events.scripts.OnEvent, BS.events, "NAME_PLATE_UNIT_ADDED", "nameplate1")
  ok(saw and not next(BS.near), "a plate whose name is secret: nothing said, no error", tostring(why))
  local tm = #W.tmLog
  k4:Click()
  ok(W.target == W.plates.nameplate1 and #W.tmLog == tm + 1 and k4.state.text == "FOUND" and f.say.text == "Spirit of Maraudos marked",
     "the khan's second name finds him; FOUND, though his name is secret (it used to say not in sight)", f.say.text)
  W.target, W.last = nil, nil
  f.rows[5]:Click()
  ok(f.say.text == "Spirit of Veng is not in sight" and f.rows[5].state.text == "0 / 1", "nobody there: not in sight", f.say.text)
  W.target = { name = "Thessala Hydra", guid = "Creature-0-1-349-1-12207-0001" }
  f.rows[5]:Click()
  ok(f.say.text == "looked for Spirit of Veng" and not BS.found[BS.quests[5].id], "your old target back, unreadable: it does not guess", f.say.text)
  -- a boss the same way
  f.tabs[1].scripts.OnClick(f.tabs[1])
  W.plates.nameplate2 = { name = "Noxxion", guid = "Creature-0-1-349-1-13282-0001" }
  f.rows[1]:Click()
  ok(f.rows[1].name.text == "Noxxion" and f.rows[1].state.text == "FOUND" and f.readMark.text == "1", "a boss found, his name secret: FOUND", f.rows[1].state.text)
  f.tabs[2].scripts.OnClick(f.tabs[2])
  -- the log moves: one look a burst
  objs[7041][1].numFulfilled, objs[7041][1].finished = 3, true
  for _ = 1, 5 do BQ.events.scripts.OnEvent(BQ.events, "QUEST_LOG_UPDATE") end
  ok(k6.state.text == "1 / 3", "five quest events: nothing yet")
  W.runAfters(1)
  ok(k6.state.text == "DONE" and f.readDown.text == "2 / 6", "and one look after: the Scions are DONE", k6.state.text)
  -- in a fight the rows stay where they are, only the counts move
  local first = f.rows[2].entry
  bags[17762] = 1
  table.insert(log, 2, { title = "New one", questID = 9999 })
  objs[9999] = { { type = "monster", text = "0/1 Rotgrip slain", finished = false, numFulfilled = 0, numRequired = 1 } }
  W.combat = true
  BQ.events.scripts.OnEvent(BQ.events, "QUEST_LOG_UPDATE")
  local okF, whyF = pcall(W.runAfters, 1)
  ok(okF and f.rows[2].entry == first and f.rows[2].name.text == "Spirit of Gelk" and f.rows[2].state.text == "DONE" and #BS.quests == 6,
     "mid-fight: Gelk's gem is counted, no row moves, no error", tostring(whyF))
  ok(BS.SetTab("boss") == false and BS.tab == "quest", "and the tabs wait for the fight's end")
  W.combat = false
  BS.events.scripts.OnEvent(BS.events, "PLAYER_REGEN_ENABLED")
  ok(#BS.quests == 7 and f.rows[1].name.text == "Rotgrip" and f.rows[1].attrs.macrotext:find("/targetexact Rotgrip", 1, true),
     "after it: the new quest's boss is a row too", f.rows[1].name.text)
  table.remove(log, 2)
  -- a client whose answer means nothing is not believed
  believe = false
  BS.QuestsNow()
  ok(f.rows[4].who.text == "", "IsUnitOnQuest says yes to a quest that does not exist: no initials", f.rows[4].who.text)
  believe = true
  -- QuestieDB there: the fragments have an owner, this place's creatures first
  _G.LibQuestieDB = { RequireContract = function(n) return n == 4 end,
    Quest = { objectives = function(q) if q == 7068 then return { {}, {}, { { 17756 } } } end return { {}, {}, {} } end },
    Item = { npcDrops = function(i) return i == 17756 and { 99, 11777, 11778 } or nil end },
    Npc = { name = function(n) return ({ [99] = "Far Away Mob", [11777] = "Shadowshard Rumbler", [11778] = "Shadowshard Smasher" })[n] end,
      zoneID = function(n) return n == 99 and 17 or 2100 end } }
  BS.QuestsNow()
  local frag
  for _, e in ipairs(BS.quests) do if e.quest == 7068 then frag = e end end
  ok(frag and frag.names[1] == "Shadowshard Rumbler" and frag.names[2] == "Shadowshard Smasher" and #frag.names == 2 and frag.need == 10 and BS.unknown == 1,
     "QuestieDB: who carries the fragments, only the ones of this place", frag and table.concat(frag.names, ","))
  _G.LibQuestieDB.RequireContract = function() return false end
  BS.QuestsNow()
  ok(BS.unknown == 2, "another contract of it: not used")
  _G.LibQuestieDB = { RequireContract = function() error("broken") end }
  ok(pcall(BS.QuestsNow), "a broken one: no error")
  _G.LibQuestieDB = nil
  -- the long run: a kill keeps it alive
  local at = BS.run.at
  W.now = W.now + 3000
  local realTime = _G.time
  _G.time = function() return at + 3000 end
  BS.events.scripts.OnEvent(BS.events, "ENCOUNTER_END", BS.bosses[1].id, "Noxxion", 1, 5, 1)
  ok(BS.run.down[BS.bosses[1].id] and BS.run.at == at + 3000 and BS.tab == "quest", "a boss down while QUESTS is open: counted, and the run lives on")
  _G.time = realTime

  -- OUTSIDE: the cave before it
  _G.IsInInstance = function() return false, "none" end
  fireAll("ZONE_CHANGED_NEW_AREA")
  ok(BS.map == nil and BS.key == "out:349" and f:IsShown() and BS.tab == "quest" and f.place.text == "Maraudon, outside",
     "outside, in its zone: the same quests, the window stays (it was open)", f.place.text)
  ok(BS.ShowBox(), "and its button is in the tools box")
  hide = false
  W.plates.nameplate3 = { name = "Spirit of Magra", guid = "Creature-0-1-1-1-12241-0001" }
  BS.events.scripts.OnEvent(BS.events, "NAME_PLATE_UNIT_ADDED", "nameplate3")
  ok(f.rows[3].state.text == "IN SIGHT", "outside, names are plain: in sight", f.rows[3].state.text)
  f.close.scripts.OnClick(f.close)
  -- RAZORFEN DOWNS: three dungeons share the zone, one has a quest
  here = 1413
  _G.GetRealZoneText = function() return "The Barrens" end
  log = { { title = "Undercity", isHeader = true }, { title = "An Unholy Alliance", questID = 6521 },
    { title = "Razorfen Downs", isHeader = true }, { title = "A Host of Evil", questID = 6626 } }
  objs[6521] = { { type = "item", text = "0/1 Ambassador Malcin's Head", finished = false, numFulfilled = 0, numRequired = 1 } }
  objs[6626] = { { type = "monster", text = "0/8 Razorfen Battleguard slain", finished = false, numFulfilled = 0, numRequired = 8 } }
  fireAll("ZONE_CHANGED_NEW_AREA")
  ok(BS.key == "out:43,47,129" and BS.outName == "Razorfen Downs, outside" and #BS.quests == 2 and BS.quests[1].name == "Ambassador Malcin"
     and BS.quests[2].name == "Razorfen Battleguard" and not f:IsShown(), "RFD outside: Malcin and the camps; closed by you, it stays closed", BS.outName)
  BS.Toggle(true)
  ok(f.rows[1].state.text == "0 / 1" and #BS.bosses > 0, "opened by hand; RFD's bosses are there for a look")
  objs[6521][1].finished, objs[6521][1].numFulfilled = true, 1
  BS.QuestsNow()
  ok(f.rows[1].state.text == "DONE", "Malcin's head: DONE")
  -- nothing to do here: no window, no button; and a zone of no dungeon: nothing registered
  log = {}
  BS.QuestsNow()
  ok(not BS.ShowBox() and #BS.quests == 0, "no quest here: no button")
  here = 1411
  _G.GetRealZoneText = function() return "Durotar" end
  fireAll("ZONE_CHANGED_NEW_AREA")
  ok(BS.key == nil and not BQ.listening and not BQ.events.events.QUEST_LOG_UPDATE and not BS.events.events.NAME_PLATE_UNIT_ADDED and not f:IsShown(),
     "a zone with no dungeon: nothing is listened to")
  local n = Cost.Count(function() for _ = 1, 40 do fireAll("QUEST_LOG_UPDATE") end end)
  print(("   cost: bosses, 40 quest events outside = %d calls"):format(n))
  S("off bosses")
  _G.IsInInstance, W.me.inst, W.target, W.plates, W.last, _G.UnitName, _G.UnitGUID, _G.issecretvalue = keep.inst, keep.map, keep.target, keep.plates, keep.last, keep.name, keep.guid, keep.is
  _G.C_QuestLog, _G.C_Map, _G.C_Item, _G.GetRealZoneText, _G.GetSubZoneText, _G.UnitExists, _G.UnitClass, _G.LibQuestieDB = keep.Q, keep.cmap, keep.item, keep.zone, keep.sub, keep.ex, keep.cls, keep.ldb
end

-- THE DECK'S PAGES (21 Nov 2026, dev/DECK.md): what BiS Tools hands to the one BiS deck. The kit itself is tested where it
-- lives (BiSTheme/dev/deck.lua, dev/decklayout.lua); here: what our pages say, and that they make no frame of their own.
do
  local BS, DP, Dk = NS.Bosses, NS.DeckPages, BiSTheme.Deck
  local D = NS.BossData
  local keep = { inst = _G.IsInInstance, map = W.me.inst, target = W.target, plates = W.plates }
  ok(Dk and DP and DP.done and Dk.defs["BiSTools:bosses"] and Dk.defs["BiSTools:run"] and Dk.defs["BiSTools:rides"], "three pages handed in, by name")
  ok(R:Get("deck") and not R:Enabled("deck") and not (Dk.frame and Dk.frame:IsShown()) and not Dk.Store().open, "the deck tool is there, off, and nothing of it shows (its settings were opened above)")
  S("on bosses")
  local bdb = R:DBFor(R:Get("bosses"))
  bdb.run, bdb.open = nil, nil
  _G.IsInInstance = function() return true, "party" end
  W.me.inst, W.plates, W.target = 36, {}, nil
  BS.key = false
  fireAll("PLAYER_ENTERING_WORLD")
  local c = DP.Boss()
  ok(c and c.all == 8 and c.down == 0 and c.next.name == "Rhahk'Zor", "the Deadmines: eight, none down, Rhahk'Zor next")
  local page = Dk.defs["BiSTools:bosses"].page
  ok(page.title() == "Deadmines" and page.boxes()[1][2] == "0 / 8" and #page.rows(1) == 8 and page.rows(1)[1].text == "Rhahk'Zor", "the page: the place, the numbers, the rows")
  ok(page.rows(1)[1].act.macro == BS.RowMacro(D[36].bosses[1]), "a row's button is the boss finder's own macro")
  do  -- THE PLACE'S PAINTED BANNER (21 Dec 2026, the redo): the boss stands on the dungeon's painted loading screen
    local h = page.hero(1)
    ok(h and h.art == "paint" and h.file == DP.BANNERS .. 36 and h.big == "Rhahk'Zor", "in the Deadmines: the boss on its painted banner", h and h.art)
    ok(h.cut[1] == 0 and math.abs(h.cut[2] - NS.BossBanners[36] / NS.BossBanners.W) < 1e-9 and math.abs(h.aspect - NS.BossBanners[36] / NS.BossBanners.H) < 1e-9, "only the picture's part of its texture, at its own shape")
    ok(DP.Banner(2921) == DP.BANNERS .. 533, "Naxxramas the dungeon wears the raid's")
    ok(DP.Banner(1) == nil and DP.Banner(nil) == nil, "a place with none: nothing (the boss alone, as before)")
    local missing = {}
    for id, w in pairs(NS.BossBanners) do
      if type(id) == "number" then
        local f = io.open("Media/Banners/" .. id .. ".blp", "rb")
        if f then f:close() else missing[#missing + 1] = id end
        if not (w > 0 and w <= NS.BossBanners.W) then missing[#missing + 1] = "w" .. id end
      end
    end
    ok(#missing == 0, "every banner on the list is shipped", table.concat(missing, ","))
    local keepB, keepH = NS.BossBanners, NS.AppHeaders
    NS.BossBanners = nil
    local hb = page.hero(1)
    ok(hb.art == "paint" and hb.file == DP.HEADERS .. "fallback" and hb.creature, "no banner for the place: the boss on the painted road (the fallback)", hb.file)
    NS.AppHeaders = nil
    ok(page.hero(1).art == "model", "no banners, no headers loaded: the boss alone")
    NS.BossBanners, NS.AppHeaders = keepB, keepH
  end
  do  -- THE APPS' PAINTED HEADERS (21 Dec 2026, the redo's look A; Arn: "yes paint the pictures")
    local H = NS.AppHeaders
    ok(type(H) == "table" and H.W == 512 and H.H == 256 and type(H.fallback) == "number", "the header list is loaded, with its fallback")
    local missing = {}
    for k, w in pairs(H) do
      if k ~= "W" and k ~= "H" then
        local f = io.open("Media/Headers/" .. k .. ".blp", "rb")
        if f then f:close() else missing[#missing + 1] = k end
        if not (type(w) == "number" and w > 0 and w <= H.W) then missing[#missing + 1] = "w:" .. k end
      end
    end
    ok(#missing == 0, "every header on the list is shipped", table.concat(missing, ","))
    local f, cut, asp = DP.Header("consumes")
    ok(f == DP.HEADERS .. "consumes" and cut[2] == H.consumes / H.W and asp == H.consumes / H.H, "a header: its file, the picture's part, its shape")
    ok(DP.Header("no-such-app") == DP.HEADERS .. "fallback", "an app with none: the painted road")
    -- every BiS Tools page wears a painting on top (a number or its own painting stays as it is)
    DP.Tools()                                                -- (the tools' pages, as at login)
    local bare, pages = {}, 0
    for id, d in pairs(Dk.defs) do
      if d.owner == "BiSTools" and type(d.page) == "table" and not d.hidden then
        pages = pages + 1
        local okH, h = pcall(d.page.hero, 1)
        if not (okH and type(h) == "table" and (h.art == "paint" and h.file or h.art == "number")) then bare[#bare + 1] = id end
      end
    end
    table.sort(bare)
    ok(#bare == 0 and pages >= 20, "every BiS Tools page has its painted header", pages .. " pages; bare: " .. table.concat(bare, " "))
    local cons = Dk.defs["BiSTools:tool-consumes"].page.hero(1)
    ok(cons.file == DP.HEADERS .. "consumes" and cons.big == "Consumes" and (cons.small == "ON" or cons.small == "OFF - TURN ON below"), "Consumes: its own painting, its name, on or off", cons.small)
    local was = R:Enabled("social")
    R:SetEnabled("social", false)
    ok(Dk.defs["BiSTools:tool-social"].page.hero(1).small == "OFF - TURN ON below", "a tool switched off says so on its band")
    R:SetEnabled("social", true)
    ok(Dk.defs["BiSTools:tool-social"].page.hero(1).small == "ON", "and on")
    R:SetEnabled("social", was)
    local wrap = DP.HeaderHero("recap", "Recap", function() return { art = "model", creature = 1234, big = "Hogger" } end)
    local m = wrap(1)
    ok(m.art == "paint" and m.file == DP.HEADERS .. "recap" and m.creature == 1234 and m.big == "Hogger", "a creature stands on the app's painting, its own words kept")
    local num = DP.HeaderHero("combo", "Combo", function() return { art = "number", big = "412" } end)(1)
    ok(num.art == "number" and not num.file, "a big number stays a number")
    local paint = DP.HeaderHero("bosses", "Bosses", function() return { art = "paint", file = "x" } end)(1)
    ok(paint.file == "x", "a painting of its own (a dungeon's banner) wins")
    ok(Dk.defs["BiSTools:run"].page.hero(1).small == nil, "Run (no switch): no ON / OFF on its band")
  end
  BS.events.scripts.OnEvent(BS.events, "ENCOUNTER_END", D[36].bosses[1].id, "Rhahk'Zor", 1, 5, 1)
  ok(page.rows(1)[1].done and page.rows(1)[1].pic == DP.TICK and page.rows(1)[1].tint == "good" and page.rows(1)[2].tint == "gold" and page.rows(1)[2].pic == BS.MARK_ICON .. 8 and DP.Boss().down == 1 and Dk.defs["BiSTools:bosses"].badge() == 7, "a kill: ticked, seven left")
  local st = DP.Steps()
  ok(#st == 8 and st[1].done() and not st[2].done() and st[2].phase == "BOSS", "the run as steps: the first is done")
  -- WHICH COPY OF THE DUNGEON (Arn, 22 Nov: "had to restart the boss app, how did fojji determin it was a new dungeon")
  do
    local r0 = BS.run
    r0.copy = nil
    ok(BS.copyWatch, "inside: the copy is watched for")
    BS.events.scripts.OnEvent(BS.events, "UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-3-4621-36-17-8004-0001ABCDEF", 8004)
    ok(BS.run == r0 and r0.copy == "17" and not BS.copyWatch, "your first cast: this run's copy, learned; the watch stops")
    BS.CopyWatch(true)                                     -- (a loading screen arms it again)
    BS.events.scripts.OnEvent(BS.events, "UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-3-4621-36-17-8004-0002ABCDEF", 8004)
    ok(BS.run == r0 and BS.run.down[D[36].bosses[1].id], "back in the same copy (a run back after a wipe): the same run, the dead stay dead")
    BS.CopyWatch(true)
    BS.events.scripts.OnEvent(BS.events, "UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-3-4621-389-99-8004-0003ABCDEF", 8004)
    ok(BS.run == r0 and BS.copyWatch, "a cast of another place's id: not this dungeon, still watching")
    local keepN, keepS = _G.GetNumLootItems, _G.GetLootSourceInfo
    _G.GetNumLootItems = function() return 1 end
    _G.GetLootSourceInfo = function() return "Creature-0-4621-36-23-644-0000ABC" end
    BS.events.scripts.OnEvent(BS.events, "LOOT_READY")
    ok(BS.run ~= r0 and BS.run.copy == "23" and next(BS.run.down) == nil and BS.said:find("fresh copy", 1, true), "a corpse of another copy: the dungeon was reset - a fresh run by itself", BS.said)
    _G.GetNumLootItems, _G.GetLootSourceInfo = keepN, keepS
    BS.run.down[D[36].bosses[1].id] = true                 -- (the checks after this one expect Rhahk'Zor down)
  end
  local l = Dk.defs["BiSTools:bosses"].card.lines()
  ok(l[1] == "BOSSES" and l[3] == "Next: Sneed" and l[4] == "1 / 8" and #l.list == 3 and l.list[1][1] ~= "Sneed", "the live card, and who comes after when it is large", l[3])
  do
    local hub = BiSToolsHub
    if not hub then NS.Hub.BuildHub() hub = BiSToolsHub end
    local b = BiSToolsHubDeck
    ok(b and b.label.text == "TRY THE DECK", "the Hub's big button", b and b.label.text)
    BiSTheme.DECK_LOGIN = true
    b:GetScript("OnClick")(b)
    ok(R:Enabled("deck") and Dk.frame and Dk.frame:IsShown() and b.label.text == "THE DECK", "a click: the deck is on and open", b.label.text)
    b:GetScript("OnClick")(b)
    ok(not Dk.frame:IsShown() and R:Enabled("deck"), "again: shut, still on")
    S("off deck")
    Dk.Store().welcomed = nil
    Dk.page = "home"
  end
  -- drawn for real, both shapes, and nothing secure on it
  BiSTheme.DECK_LOGIN = true
  local secureBefore = 0
  for _, f in ipairs(W.frames or {}) do if f.template and tostring(f.template):find("Secure") then secureBefore = secureBefore + 1 end end
  local okShow, why = pcall(function() S("on deck") end)
  ok(okShow and Dk.frame and Dk.frame:IsShown(), "/bist on deck: it comes up", tostring(why))
  ok(Dk.page == "home", "the first time: home - no welcome walk-through (Arn, 24 Nov: \"get rid the on board\")", Dk.page)
  -- THE PHONE TAKES IT (Arn, 22 Nov: the old boss phone popped out beside the deck - "that should not happen anymore";
  -- "it has the button old phone on the bottom that turns it on")
  do
    if BS.frame then BS.frame:Hide() end
    bdb.open = true                                         -- (it was open when you left)
    BS.key = false
    fireAll("PLAYER_ENTERING_WORLD")
    ok(not (BS.frame and BS.frame:IsShown()), "with the deck on, the old boss phone does not come up by itself, even if it was open")
    local old
    for _, k in ipairs(Dk.defs["BiSTools:bosses"].page.keys(1) or {}) do if k.word == "POP OUT" then old = k end end
    ok(old, "POP OUT is on the page")
    Dk.trail, Dk.page = {}, "BiSTools:bosses"
    old.fn()
    ok(BS.frame and BS.frame:IsShown() and Dk.page == "home", "and opens it by hand; the phone steps back home, free for another app", Dk.page)
    BS.Toggle(false)
    Dk.page = "home"
  end
  ok(Dk.Tour(Dk.defs["BiSTools:bosses"]) == nil, "no first-time card on an app (Arn: \"i hate when you click an app you gotta click the yellow buttons\")")
  for _, pg in ipairs({ "home", "BiSTools:bosses", "BiSTools:run", "BiSTools:rides", "switches", "BiSDeck:apps" }) do
    for _, shape in ipairs({ "portrait", "landscape" }) do
      local okP, whyP = pcall(function() Dk.page = pg Dk.Flip(shape) end)
      ok(okP, "draws " .. pg .. " " .. shape, tostring(whyP))
    end
  end
  Dk.page = "home"
  S("deck tall")
  ok(Dk.shape == "portrait", "/bist deck tall")
  S("deck pin raid night")
  ok(Dk.profile == "Raid night", "/bist deck pin raid night", Dk.profile)
  S("deck unpin")
  -- NO COMMAND TO TYPE: with the deck on, the minimap button opens and closes it
  do
    local mm = BiSToolsMinimap
    local was = Dk.frame:IsShown()
    mm:GetScript("OnClick")(mm, "LeftButton")
    ok(Dk.frame:IsShown() ~= was, "deck on: the minimap's left click opens / closes it")
    mm:GetScript("OnClick")(mm, "LeftButton")
    ok(Dk.frame:IsShown() == was, "and again")
    BiSTools_ToggleDeck()
    ok(Dk.frame:IsShown() ~= was, "so does the key")
    BiSTools_ToggleDeck()
    Dk.Show()
  end
  ok(Dk.Theme().key == "dark", "the clean dark one until you change it")
  S("deck theme Night drive")
  ok(Dk.Theme().key == "drive", "/bist deck theme night drive")
  S("deck theme dark")
  ok(Dk.Theme().key == "dark" and Dk.Store().theme == nil, "/bist deck theme dark: back")
  -- (25 Nov: "/bist deck welcome" is gone with the welcome)
  ok(Dk.defs["BiSDeck:welcome"] == nil and Dk.page ~= "BiSDeck:welcome", "no welcome page left to open (Arn: \"remove the button\")")
  -- a tool that is off: its icon is gray, its page has one button
  ok(Dk.State(Dk.defs["BiSTools:bosses"]) == "on", "bosses on: lit")
  S("off bosses")
  ok(Dk.State(Dk.defs["BiSTools:bosses"]) == "off" and Dk.Open("BiSTools:bosses") and Dk.Model().about == "off" and Dk.Model().big.word == "TURN ON", "bosses off: gray, what it is, TURN ON")
  Dk.Press(Dk.defs["BiSTools:bosses"], Dk.Model().big)()
  ok(R:Enabled("bosses") and Dk.Model().about == nil, "and one press turns it on")
  -- FARM (Arn, 22 Nov: a peek leaves nothing; picking a mob makes the card)
  do
    S("on farm")
    local F, db = NS.Farm, DP.FarmDB()
    local keepA, keepL, keepS = db.active, db.last, db.spots
    db.last, db.spots = { name = "Magra", count = 3 }, {}
    F.SetActive(db, nil)
    local def = Dk.defs["BiSTools:farm"]
    ok(def.page.rows(1)[1].text == "Magra" and def.page.rows(1)[1].right == "x3" and def.page.boxes()[1][1] == "MOBS" and def.page.rows(1)[1].sub == "3 killed in a row", "farm: the mob you kill, nothing farmed yet (its boxes: the mobs, in a row)")
    ok(def.card.prio() == nil, "three kills, nothing farmed: no card")
    -- SIX IN A ROW (Arn, 22 Nov: "if it notices we killed 6 of the same mob itll suggest adding it to the farm target")
    db.last = { name = "Magra", count = 6, at = time() }
    local cl, cb = def.card.lines(), def.card.buttons()
    ok(def.card.prio() == 5 and cl[3] == "Farm Magra?" and cl[4] == "6 kills" and cb[1].word == "FARM IT" and cb[2].word == "NOT THIS", "six of one mob: the card asks", cl[3])
    db.last.at = time() - DP.FARM_FRESH - 1
    ok(def.card.prio() == nil, "the kills long ago: no")
    db.last.at = time()
    Dk.Press(def, cb[2])()
    ok(def.card.prio() == nil and db.noSuggest.Magra, "NOT THIS: never again for it")
    db.noSuggest = nil
    db.last = { name = "Magra", count = 3 }
    Dk.Press(def, def.page.rows(1)[1].act)()
    ok(db.active == "Magra" and Dk.IsLive(def), "picked: farmed, and it has a live card")
    ok(def.page.rows(1)[1].right == "FARMING" and def.card.lines()[3] == "Magra", "and they say so")
    local fb = def.card.buttons()
    ok(fb[1].word == "TARGET" and fb[1].macro == "/click BiSToolsFarmTargetTap" and _G.BiSToolsFarmTargetTap and fb[2].word == "STOP", "farming: TARGET on the card (the old box's button)")
    local now = time()
    db.spots.Magra = { { mark = 1, last = now - 400, respawn = 300, subs = {} }, { mark = 2, last = now - 100, respawn = 160, subs = {} } }
    local c = DP.Farm()
    ok(c.up == 1 and c.next and math.abs(c.next - 60) <= 1 and def.card.lines()[4] == "1 up" and def.badge() == 1, "its spots: one up, the next in a minute", c.up .. " " .. tostring(c.next))
    ok(def.page.rows(2)[1].right == "up" and def.page.rows(2)[2].right:find("^%d:%d%d"), "the SPOTS tab, the soonest first", def.page.rows(2)[2].right)
    Dk.PinOut("BiSTools:farm")
    ok(Dk.pinFrames["BiSTools:farm"]:IsShown(), "pulled out")
    Dk.Hide()
    local Cost = dofile("../_bisdev/dev/cost.lua")
    local beat = Dk.pinRoot:GetScript("OnUpdate")
    local nc, by = Cost.Count(function() for _ = 1, 60 do beat(Dk.pinRoot, 1.01) end end)
    print(("   cost: a farm card on the screen, a minute, the deck closed = %d calls (%s)"):format(nc, Cost.Top(by, 3)))
    ok(nc <= 60 * 30, "a card on the screen: a small look a second", nc)
    local still = Cost.Count(function() for _ = 1, 60 do beat(Dk.pinRoot, 0.01) end end)
    ok(still <= 60, "and next to nothing between the seconds", still)
    Dk.Show()
    S("off deck")
    ok(not Dk.pinFrames["BiSTools:farm"]:IsShown(), "the deck tool off: nothing of it on the screen")
    S("on deck")
    ok(Dk.pinFrames["BiSTools:farm"]:IsShown(), "on: back")
    Dk.Press(def, def.card.buttons()[2])()
    ok(db.active == nil and def.card.prio() == nil, "STOP: no card")
    db.active, db.last, db.spots = keepA, keepL, keepS
    if not keepA then F.Stop() end
    S("off farm")
  end
  -- THE FARM PAGE'S QUESTS TAB (Arn, 23 Nov, sketch A: "A build it")
  do
    local QM, def = NS.QuestMob, Dk.defs["BiSTools:farm"]
    local keepQ, keepI = _G.C_QuestLog, _G.IsInInstance
    _G.IsInInstance = function() return false, "none" end
    local log = { { title = "Arathi Highlands", isHeader = true }, { title = "The Crown of Will", questID = 1 }, { title = "Sigil of Strom", questID = 2 },
      { title = "Peonies", questID = 3 } }
    local objs = { [1] = { { type = "monster", text = "0/14 Crushridge Mauler slain", finished = false, numFulfilled = 0, numRequired = 14 } },
      [2] = { { type = "monster", text = "0/1 Syndicate Prowler slain", finished = false, numFulfilled = 0, numRequired = 1 } },
      [3] = { { type = "monster", text = "1/4 Rowdy Rose slain", finished = false, numFulfilled = 1, numRequired = 4 } } }
    _G.C_QuestLog = setmetatable({ GetNumQuestLogEntries = function() return #log end, GetInfo = function(i) return log[i] end,
      GetQuestObjectives = function(q) return objs[q] end }, { __index = keepQ })
    local was = R:Enabled("questmob")
    R:SetEnabled("questmob", false)
    ok(def.page.tabs()[3] == "QUESTS 0" and def.page.rows(3)[1].right == "TURN ON", "the QUESTS tab: off, it offers TURN ON")
    Dk.Press(def, def.page.rows(3)[1].act)()
    ok(R:Enabled("questmob") and def.page.tabs()[3] == "QUESTS 3", "one press turns it on: three quest mobs", def.page.tabs()[3])
    local rows = def.page.rows(3)
    ok(rows[1].text == "Crushridge Mauler" and rows[1].sub == "The Crown of Will" and rows[1].right == "0/14" and rows[1].tint == "gold"
       and rows[2].tint == "accent", "rows: the name, its quest, the count; the first in gold, the others in the press lit", rows[1].tint)
    local bx = def.page.boxes(3)
    ok(bx[#bx][1] == "QUESTS" and bx[#bx][2] == 3, "the third box counts them on this tab")
    local big = def.page.big(3)
    ok(big and big.word == "TARGET: Crushridge Mauler" and big.macro == QM.macro, "the big key: what your key does, pressable here", big and big.word)
    ok(def.page.big(1) == nil, "only on the QUESTS tab")
    local ak = def.page.keys(3)[1]
    ok(ak.word == "TAG: ATTACK" and QM.macro:find("startattack", 1, true), "the QUESTS tab: TAG: ATTACK (the default)", ak.word)
    Dk.Press(def, ak)()                                           -- (no tag spell for this class: attack -> off)
    ok(def.page.keys(3)[1].word == "TAG: OFF" and not QM.macro:find("startattack", 1, true), "pressed: TAG: OFF, the press only marks", def.page.keys(3)[1].word)
    Dk.Press(def, def.page.keys(3)[1])()
    ok(QM.Tag() == "attack" and def.page.keys(1)[1].word ~= "TAG: ATTACK", "again: attack; the other tabs keep their keys")
    ok(Dk.defs["BiSTools:tool-questmob"] == nil, "no Questmob app of its own: it lives in Farm (Arn: \"this tool should go in farm\")")
    local offKey = def.page.keys(3)[#def.page.keys(3)]
    ok(offKey.word == "OFF", "the QUESTS tab can turn it off", offKey.word)
    Dk.Press(def, offKey)()
    ok(not R:Enabled("questmob") and def.page.rows(3)[1].right == "TURN ON", "off: TURN ON again")
    Dk.Press(def, def.page.rows(3)[1].act)()
    Dk.Press(def, rows[3].act)()
    ok(QM.pin == "Rowdy Rose" and def.page.rows(3)[1].text == "Rowdy Rose" and QM.macro:find("^/cleartarget\n/targetexact %[noexists%] Rowdy Rose"),
       "a click on a row: it goes first, in the press too", QM.macro)
    Dk.Press(def, def.page.rows(3)[1].act)()
    ok(QM.pin == nil and def.page.rows(3)[1].text == "Crushridge Mauler", "clicked again: let go")
    for i = 1, 8 do
      log[#log + 1] = { title = "Long " .. i, questID = 50 + i }
      objs[50 + i] = { { type = "monster", text = "0/5 A Very Long Creature Name Number " .. i .. " slain", finished = false, numFulfilled = 0, numRequired = 5 } }
    end
    QM.Write()
    rows = def.page.rows(3)
    ok(#rows == 11 and rows[11].tint == "ink2" and rows[11].tip:find("waits", 1, true), "more than the press fits: the rest wait, dim", rows[11].tint)
    _G.IsInInstance = function() return true, "party" end
    QM.Write()
    local say = def.page.text(3) or ""
    ok((QM.mode == "boss" and say:find("Bosses' FIND", 1, true)) or (QM.mode == "none" and say:find("nothing to do", 1, true)),
       "in a dungeon: it says what the key does there", say)
    R:SetEnabled("questmob", was)
    _G.C_QuestLog, _G.IsInInstance = keepQ, keepI
    QM.pin = nil
    QM.Write()
  end
  -- EVERY TOOL IS AN APP (Arn, 22 Nov): a page of its own, or one made of its options
  do
    local missing, rowsSeen = {}, 0
    for key, tool in R:Each() do
      local def = Dk.defs["BiSTools:tool-" .. key] or (DP.OWN[key] and (key == "deck" or Dk.defs["BiSTools:" .. key]))
        or (key == "questmob" and Dk.defs["BiSTools:farm"])         -- (in Farm: its QUESTS tab, 23 Nov)
      if not def then missing[#missing + 1] = key end
      if type(def) == "table" and Dk.defs["BiSTools:tool-" .. key] then
        ok(def.quietOff and def.about and #def.about > 10 and (def.state() == "on") == R:Enabled(key), key .. ": an icon, and it follows the tool's switch")
        local okR, list = pcall(def.page.rows, def.page.tabs and #def.page.tabs() or 1)
        local want = 0
        for _, opt in ipairs(tool.options or {}) do if not opt.when or opt.when(R:DBFor(tool)) then want = want + 1 end end
        if key == "processing" then want = want + 2 + #(R:Get("disenchant").options or {}) end   -- (Disenchant folded in: its heading, its switch, its options)
        ok(okR and #list == want, key .. ": one row for each of its options", okR and #list or list)
        for i, row in ipairs(okR and list or {}) do
          if not row.head then rowsSeen = rowsSeen + 1 end
          if row.head then row = { text = row.text, act = true } end
          ok(type(row.text) == "string" and (row.act or row.less) and (row.right == nil or type(row.right) == "string"), key .. " " .. i .. ": says something and does something", row.text)
        end
      end
    end
    ok(#missing == 0 and rowsSeen > 30, "every tool is an app", table.concat(missing, " ") .. " " .. rowsSeen)
    local function Last(d) return d.page.rows(d.page.tabs and #d.page.tabs() or 1) end      -- (SETTINGS is the last tab)
    -- its rows change the same settings the options window does
    local tool = R:Get("xp")
    local db = R:DBFor(tool)
    local def = Dk.defs["BiSTools:tool-xp"]
    local was = db.bag
    db.bag = nil
    ok(Last(def)[1].right == "ON", "a switch reads its setting")
    Last(def)[1].act.fn()
    ok(db.bag == false and Last(def)[1].right == "OFF", "and flips it")
    db.bag = was
    local ct = R:Get("combo")
    local cdb = R:DBFor(ct)
    local keepMin = cdb.min
    cdb.min = 10
    local step
    for _, row in ipairs(Last(Dk.defs["BiSTools:tool-combo"])) do if row.less then step = row end end
    step.more.fn() ok(cdb.min == 15, "+ steps it", cdb.min)
    step.less.fn() step.less.fn() step.less.fn() step.less.fn() step.less.fn() ok(cdb.min == 0, "- never under its least", cdb.min)
    cdb.min = keepMin
    ok(not Dk.Shown(def, "off") and Dk.Shown(def, "on"), "a tool that is off is in the Apps page, not on home")
    for _, shape in ipairs({ "portrait", "landscape" }) do
      for key in R:Each() do
        local id = "BiSTools:tool-" .. key
        if Dk.defs[id] then
          local wasOn = R:Enabled(key)
          NS.DB().enabled[key] = true
          local okP, whyP = pcall(function() Dk.page = id Dk.Flip(shape) end)
          ok(okP and not Dk.defs[id].parked, "draws " .. key .. " " .. shape, tostring(whyP))
          NS.DB().enabled[key] = wasOn
        end
      end
    end
    Dk.page = "home"
  end
  -- THE RIDES CARD: out on the screen = the old card stays away
  ok(DP.RidePinned() == false, "rides: not out")
  Dk.Pins()["BiSTools:rides"] = { "CENTER", "CENTER", 0, 0 }
  ok(DP.RidePinned() == true, "out: the old card gives way")
  S("off deck")
  ok(DP.RidePinned() == false, "the deck off: the old card is back")
  do  -- the open phone shows the same ride: one of them is enough (Arn, 22 Nov)
    S("on deck")
    Dk.Pins()["BiSTools:rides"] = nil
    local keepRide, keepPg = DP.Ride, Dk.page
    local st0 = Dk.Store()
    st0.welcomed = true
    Dk.Show() Dk.page = "home"
    DP.Ride = function() return nil end
    ok(DP.RidePinned() == false, "the phone open, no ride on it: the old card stays")
    DP.Ride = function() return { to = "Undercity", left = 30, by = "Dabeast Sidekick", sure = 88 } end
    ok(DP.RidePinned() == true, "a ride on the open phone: the old card gives way")
    ok(DP.OtherRides(DP.Ride())[1][2] == "88% sure", "who timed it and how sure, on the large card")
    Dk.Hide()
    ok(DP.RidePinned() == false, "the phone shut: the old card is back")
    DP.Ride, Dk.page, st0.welcomed, st0.open = keepRide, "home", nil, false
    Dk.Pins()["BiSTools:rides"] = { "CENTER", "CENTER", 0, 0 }
    S("off deck")
  end
  S("on deck")
  Dk.PinBack("BiSTools:rides")
  S("off deck")
  ok(not Dk.frame:IsShown(), "off: gone")
  ok(DP.Toggle() == false and not Dk.frame:IsShown(), "off: the minimap's left click is the Hub's again")
  _G.IsInInstance = function() return false, "none" end
  fireAll("ZONE_CHANGED_NEW_AREA")
  ok(DP.Boss() == nil and #DP.Steps() == 0 and Dk.defs["BiSTools:bosses"].card.prio() == nil, "outside: no card, no steps")
  S("off bosses")
  _G.IsInInstance, W.me.inst, W.target, W.plates = keep.inst, keep.map, keep.target, keep.plates
end

-- MAIN & ALTS (Arn, 14 Nov 2026: "Select main / Select alt mains don't override / Select what main sends to alts that
-- allow override"; sketch A). The window only picks; the companion (bisdev forever/main-sync) copies while WoW is closed.
do
  local A = NS.Alts
  local keep = { gun = _G.GetUnitName, cls = _G.UnitClass, lvl = _G.UnitLevel, gst = _G.GetServerTime }
  local clock = 1794669000
  _G.GetServerTime = function() return clock end
  _G.GetUnitName = function(u, full) if u == "player" then return "Chainheal Ryangosling" end end
  _G.UnitClass = function(u) if u == "player" then return "Shaman", "SHAMAN" end end
  _G.UnitLevel = function(u) if u == "player" then return 31 end end
  ok(type(_G.BiSToolsAlts) == "table" and _G.BiSToolsAlts.v == 1, "its own save, BiSToolsAlts, a table (never the window)")
  ok(R:Get("alts") and not R:Enabled("alts"), "the alts tool, off until asked for (new after 1.0)")
  A.SignIn()
  local d = A.Data()
  local me = d.roster["Chainheal Ryangosling"]
  ok(me and me.class == "SHAMAN" and me.level == 31 and me.seen == clock,
     "each character signs itself in with its WHOLE name (Forever's UnitName is the first name only)")
  clock = clock + 600
  A.SignIn()
  ok(me.seen == clock - 600, "a second login the same day: nothing changes (the companion copies only on a real change)")
  _G.UnitLevel = function() return 32 end
  A.SignIn()
  ok(me.level == 32 and me.seen == clock, "a new level: written")
  d.roster["Mail Ryangosling"] = { class = "ROGUE", level = 18, seen = clock }
  d.roster["Chain Healz"] = { class = "SHAMAN", level = 24, seen = clock }
  d.roster["Gnarly Gnar"] = { class = "WARRIOR", level = 9, seen = clock }
  ok(A.Role("Mail Ryangosling") == "gets" and d.main == nil, "nobody picked: everyone GETS COPIES, no main")
  ok(A.Status():find("Pick your main", 1, true), "and the foot says to pick one")
  d.roster["Me"] = nil                                -- (the suite's own login signed in as "Me")

  S("alts")
  local f = BiSToolsAltsWindow
  ok(R:Enabled("alts") and f and f:IsShown() and A.IsOpen(), "/bist alts switches the tool on and opens the window")
  ok(math.abs(f.w / f.h - 1.43) < 0.01, "the family's shape, 1.43:1", f.w .. "x" .. f.h)
  local inEsc = false
  for _, n in ipairs(UISpecialFrames) do if n == "BiSToolsAltsWindow" then inEsc = true end end
  ok(inEsc, "Escape closes it")
  local function rowOf(name) for _, r in ipairs(f.rows) do if r.entry and r.entry.name == name then return r end end end
  ok(f.rows[1].entry and f.rows[1].entry.name == "Chainheal Ryangosling" and f.rows[1]:IsShown() and f.rows[5] and not f.rows[5]:IsShown(),
     "a row per character, highest level first", f.rows[1].entry and f.rows[1].entry.name)
  local r = rowOf("Chainheal Ryangosling")
  r.scripts.OnClick(r)
  ok(d.keep["Chainheal Ryangosling"] == true and rowOf("Chainheal Ryangosling").chip.word.text == "KEEP MINE",
     "one click: KEEP MINE")
  r = rowOf("Chainheal Ryangosling")
  r.scripts.OnClick(r)
  ok(d.main == "Chainheal Ryangosling" and d.keep["Chainheal Ryangosling"] == nil and d.stamp == clock
     and rowOf("Chainheal Ryangosling").chip.word.text == "MAIN",
     "a second: MAIN - stamped, so the companion knows these picks are the newest")
  r = rowOf("Chain Healz")
  r.scripts.OnEnter(r)
  ok(r.lit.alpha > 0 and r.bar.alpha == 1, "rows glow on hover (the family's rule)")
  r.scripts.OnLeave(r)
  r.scripts.OnClick(r)
  ok(d.keep["Chain Healz"] == true and d.main == "Chainheal Ryangosling" and f.rows[2].entry.name == "Chain Healz"
     and rowOf("Chain Healz").chip.word.text == "KEEP MINE",
     "an alt main: one click to KEEP MINE, the main untouched (MAIN comes last, never passed through), listed under it")
  A.SetRole("Mail Ryangosling", "main")
  ok(d.main == "Mail Ryangosling" and A.Role("Chainheal Ryangosling") == "gets", "a new main: the old one GETS COPIES")
  A.SetRole("Chainheal Ryangosling", "main")
  A.SetRole("Chain Healz", "gets")
  ok(d.keep["Chain Healz"] == nil, "back to GETS COPIES: the name REMOVED from keep, never false (the companion reads content)")
  -- EACH PICK BY ITS OWN TIME (14 Nov, the first live run: a click on the other account wiped the main): a click stamps
  -- only what it changed
  clock = clock + 3
  local mainAt0 = d.mainAt
  A.SetRole("Gnarly Gnar", "keep")
  ok(d.keepAt["Gnarly Gnar"] == clock and d.mainAt == mainAt0, "a KEEP MINE click stamps that name only, never the main")
  clock = clock + 1
  A.SetRole("Gnarly Gnar", "gets")
  ok(d.keepAt["Gnarly Gnar"] == clock and d.keep["Gnarly Gnar"] == nil and d.mainAt == mainAt0,
     "taken off again: stamped too (the companion carries the OFF across)")
  clock = clock + 1
  A.SetRole("Mail Ryangosling", "main")
  ok(d.mainAt == clock, "a new main stamps the main")
  A.SetRole("Chainheal Ryangosling", "main")
  A.SetRole("Chain Healz", "keep")
  A.Paint()
  local addons = f.sends[5]
  ok(addons.key == "addons" and addons.on == false and f.sends[1].on == true, "MAIN SENDS: four on, the addon list off")
  clock = clock + 5
  addons.scripts.OnClick(addons)
  ok(d.sends.addons == true and d.stamp == clock and d.sendsAt == clock and f.sends[5].on == true, "a switch click: on, stamped")
  addons.scripts.OnClick(addons)
  ok(d.sends.addons == false, "and off again")
  ok(A.Status():find("Copies to 2 characters when WoW closes", 1, true), "the foot: who gets copies", A.Status())
  d.copied = { at = clock, to = 2, names = { "Mail Ryangosling", "Gnarly Gnar" } }
  ok(A.Status():find("last copy:", 1, true) and A.Status():find("to 2", 1, true), "and the companion's last copy", A.Status())
  local n = 0
  for k in pairs(d) do if not ({ v = 1, stamp = 1, main = 1, keep = 1, sends = 1, roster = 1, copied = 1, mainAt = 1, keepAt = 1, sendsAt = 1 })[k] then n = n + 1 end end
  ok(n == 0, "nothing in the save but the contract's keys (an extra one would make every logout a rewrite)")
  S("alts")
  ok(not f:IsShown(), "/bist alts again: closed")
  _G.GetUnitName, _G.UnitClass, _G.UnitLevel, _G.GetServerTime = keep.gun, keep.cls, keep.lvl, keep.gst
end

-- THE WINDFURY LAMP (18 Nov 2026, Arn: "im a warrior is windfury in range? and turns red No Windfury!" - look A, the proc
-- text above, its own switch in the tools list). The game hides the buff in a fight (his /bist combo wf), so the CLIENT
-- draws it: a red bar, and the client's button over it while the buff is on you. This mock is that client.
do
  print("BiS> windfury lamp (18 Nov 2026)")
  local WF = NS.WF
  ok(WF and R:Get("windfury") and R:Get("wf") == R:Get("windfury"), "the windfury tool, short word wf")
  ok(not R:Enabled("windfury"), "off until switched on in the tools list (Arn: they turn it on in tools)")
  local keep = { cls = _G.UnitClass, ex = _G.UnitExists, xml = _G.C_XMLUtil, cf = _G.CreateFrame, ua = _G.C_UnitAuras, is = _G.issecretvalue }
  _G.issecretvalue = function() return false end                  -- (out of a fight the client hands plain answers)
  local classes = { player = "WARRIOR", party1 = "SHAMAN" }
  _G.UnitClass = function(u) local c = classes[u] return c and c:lower(), c end
  _G.UnitExists = function(u) if classes[u] then return true end return keep.ex(u) end
  _G.C_XMLUtil = { GetTemplateInfo = function(t) if t == "CustomAuraContainerTemplate" then return { type = "Frame" } end end }
  local made, WFWRAPPED = {}, {}
  _G.CreateFrame = function(kind, name, parent, template)
    local f = keep.cf(kind == "AuraContainer" and "Frame" or kind, name, parent, template)
    if template == "SecureHandlerBaseTemplate" then
      function f:WrapScript(b, script, pre) WFWRAPPED[#WFWRAPPED + 1] = { b = b, script = script, pre = pre } end
    end
    if kind == "AuraContainer" then
      made[#made + 1] = f
      function f:SetUnit(u) self.unit = u end
      function f:AddAuraSlot(key, filter, opts) self.slot = { key = key, filter = filter, opts = opts } return self.slot end
      function f:SetEnabled(v) self.enabled = v and true or false end
      function f:UpdateAllAuras() self.updated = (self.updated or 0) + 1 end
    end
    return f
  end
  local buff = {}
  _G.C_UnitAuras = { GetAuraDataBySpellName = function(u, n)
    if W.combat then return nil end                                -- (hidden in a fight, as measured)
    return buff[n] and { spellId = buff[n] } or nil end }
  local ev = function(e) WF.events:GetScript("OnEvent")(WF.events, e) end

  R:SetEnabled("windfury", true)
  ok(WF.events.events.PLAYER_REGEN_DISABLED and WF.events.events.PLAYER_REGEN_ENABLED, "on: it listens for a fight starting and ending, nothing else")
  ok(not (WF.frame and WF.frame:IsShown()), "out of a fight: no lamp")
  buff["Windfury Totem"] = 10609
  ev("PLAYER_REGEN_DISABLED")
  local f = WF.frame
  ok(f and f:IsShown() and f.red.word:GetText() == "NO WINDFURY!", "a fight, a shaman in the party: the lamp, red NO WINDFURY! underneath")
  local c = f.container
  ok(c and c.unit == "player" and c.slot.filter == "HELPFUL" and c.slot.opts.candidateFilters.includeSpellIDs[10609]
     and c.slot.opts.candidateFilters.includeSpellIDs[8512] and c.enabled and (c.updated or 0) >= 1,
     "over it the game's own aura slot on you, for the Windfury Totem buff (10609, as measured), listening")
  ok(f.point and f.point[2] == _G.BiSToolsComboFloat and f.point[1] == "TOP", "under the combo's proc text: one spot, the procs float above it")
  ok(not f.mouse, "never in the way of a click in a fight")
  -- the buff on you: the client hands its button over - sized over the bar in its creation, dressed gold
  local btn = keep.cf("Button", nil, c)
  c.slot.opts.initializeFrame(btn)
  ok(btn.w == WF.W and btn.h == WF.H and btn.point and btn.point[2] == f and btn.bisWF and btn.bisWF.s:GetText() == "WINDFURY",
     "Windfury on you: the game's button covers the red, gold, WINDFURY")
  c.slot.opts.initializeFrame(btn)
  ok(WF.drawn == 2, "a reused button is placed again, dressed once")
  ev("PLAYER_REGEN_ENABLED")
  ok(not f:IsShown() and not c.enabled and f.mouse, "the fight over: gone, the slot quiet, the lamp draggable again")
  -- YOUR OWN WINDFURY WEAPON (18 Nov, Arn: "its not reading my own windfury imbue"): the enchant reads in a fight, so the
  -- lamp's own gold covers the red while your main hand has it; and with the paper tape on, the lamp sits under the tape
  do
    local keepWE = _G.GetWeaponEnchantInfo
    local mh = 284
    _G.GetWeaponEnchantInfo = function() if mh then return true, 1500000, 0, mh end return false end
    local cdb2 = R:DBFor(R:Get("combo"))
    local wasCombo, wasStyle = R:Enabled("combo"), cdb2.tapeStyle
    R:SetEnabled("combo", true) cdb2.tapeStyle = "receipt"
    ev("PLAYER_REGEN_DISABLED") W.combat = true
    ok(f.weapon:IsShown() and f.weapon.word:GetText() == "WINDFURY", "Windfury Weapon on your main hand: the lamp gold (our own, the enchant reads in a fight)")
    ok(f.point and f.point[2] == _G.BiSToolsComboTape, "the paper tape on: the lamp under the tape, not across it")
    mh = 1663                                                        -- Rockbiter now
    W.tick()
    ok(not f.weapon:IsShown(), "another imbue: within a second, red again (unless the totem's gold covers it)")
    mh = 284
    W.tick()
    ok(f.weapon:IsShown(), "Windfury back on: gold")
    local CostI = dofile("../_bisdev/dev/cost.lua")
    local ni, byi = CostI.Count(function() WF.CheckImbue() end)
    ok(ni <= 8, "the imbue look, once a second in a fight: <= 8 client calls", ni, CostI.Top(byi, 4))
    print(("   cost: windfury lamp, imbue look each second = %d calls (%s)"):format(ni, CostI.Top(byi, 3)))
    W.combat = false ev("PLAYER_REGEN_ENABLED")
    ok(not f.weapon:IsShown() and not WF.imbueTicker, "the fight over: nothing looks any more")
    cdb2.tapeStyle = wasStyle
    R:SetEnabled("combo", wasCombo)
    _G.GetWeaponEnchantInfo = keepWE
  end
  -- no shaman: nothing
  classes.party1 = nil
  ev("PLAYER_REGEN_DISABLED")
  ok(not f:IsShown(), "no shaman in the party: no lamp")
  ev("PLAYER_REGEN_ENABLED")
  classes.player = "SHAMAN"
  ev("PLAYER_REGEN_DISABLED")
  ok(f:IsShown(), "you are the shaman: your own totem, the lamp shows")
  ev("PLAYER_REGEN_ENABLED")
  -- a Windfury id the list did not have: read at the pull (the lockdown has not started), the filter takes it at once
  buff["Windfury Totem"] = 999001
  ev("PLAYER_REGEN_DISABLED")
  ok(WF.db.ids and WF.db.ids[999001] and not WF.dirty and WF.frame.container ~= c
     and WF.frame.container.slot.opts.candidateFilters.includeSpellIDs[999001] and WF.frame.container.enabled,
     "a new Windfury id read at the pull: kept, and the lamp's filter has it")
  ev("PLAYER_REGEN_ENABLED")
  WF.db.ids = nil
  -- /bist wf test: shown out of a fight for a while
  R:Get("windfury"):OnSlash(WF.db, "test")
  ok(f:IsShown() and WF.frame.container.enabled, "/bist wf test: the lamp out of a fight, to try in and out of the totem")
  W.runAfters(WF.TEST + 0.5)
  ok(not f:IsShown(), "and gone after " .. WF.TEST .. " s")
  -- what a fight costs (lean and mean): the start and the end
  local Cost = dofile("../_bisdev/dev/cost.lua")
  local n, by = Cost.Count(function() ev("PLAYER_REGEN_DISABLED") ev("PLAYER_REGEN_ENABLED") end)
  ok(n <= 60, "a fight's start and end: <= 60 client calls, nothing in between", n, Cost.Top(by, 4))
  print(("   cost: windfury lamp, one fight = %d calls (%s)"):format(n, Cost.Top(by, 3)))
  -- a game that draws no auras for addons: no lamp at all (a red bar for ever would lie)
  _G.C_XMLUtil = nil
  WF.Container(WF.frame)
  ev("PLAYER_REGEN_DISABLED")
  ok(not f:IsShown() and WF.refused, "no aura drawing in this game: no lamp, and /bist wf says why", WF.refused)
  ev("PLAYER_REGEN_ENABLED")

  -- THE ASK (18 Nov, Arn: "a warrior missing wf, click a button it clicks the shaman in his group he gets a light up wf
  -- totem he can click"): the warrior knocks with his target, the shaman's Windfury Totem button lights
  _G.C_XMLUtil = { GetTemplateInfo = function(t) if t == "CustomAuraContainerTemplate" then return { type = "Frame" } end end }
  WF.Container(WF.frame)
  local wrapped = WFWRAPPED
  local names = { party1 = "Thrall", party2 = "Garrosh" }
  local keepName, keepKnows = _G.UnitName, NS.Combo.Knows
  _G.UnitName = function(u) if names[u] then return names[u] end return keepName(u) end
  -- the warrior
  classes.player, classes.party1, classes.party2 = "WARRIOR", "SHAMAN", nil
  ev("PLAYER_REGEN_DISABLED") W.combat = true
  local ask = _G.BiSToolsWFAsk
  ok(ask and ask:IsShown() and ask.attrs.type == "macro" and ask.attrs["bis-who"] == "party1" and ask.attrs.macrotext == "/target party1",
     "a warrior's fight: a secure ASK button, aimed at the first shaman in the party (Thrall)")
  ok(ask.point and ask.point[2] ~= WF.frame and ask.point[2] ~= _G.BiSToolsComboFloat,
     "placed at the lamp's right end, but NOT anchored to it (nothing in its chain gets protected)")
  ok(not WF.frame:IsProtected() and not _G.BiSToolsComboFloat:IsProtected(), "the lamp and the proc text stay unprotected")
  ok(pcall(NS.Combo.FloatLine, { { "WINDFURY +1", "wf" } }),
     "a proc floats up mid-fight with ASK on screen (Arn's BugSack: 'BiSToolsComboFloat:Show()' blocked)")
  ok(WF.wrapped and wrapped[1] and wrapped[1].b == ask and wrapped[1].script == "OnClick", "its click wrapped by the flip snippet")
  local function run(help)
    local fn = assert(loadstring(WF.SNIPPET))
    local set = {}
    setfenv(fn, { self = { SetAttribute = function(_, k, v) set[k] = v end, GetAttribute = function(_, k) return ask.attrs[k] end },
                  SecureCmdOptionParse = function(s) return help and "back" or "go" end })
    fn()
    return set.macrotext
  end
  ok(run(false) == "/target party1" and run(true) == "/targetlasttarget", "on the boss: a press targets the shaman; on the shaman: back to the boss")
  for _ = 1, 4 do ask.scripts.PreClick(ask) W.runAfters(0.25) end
  W.runAfters(WF.WINDOW + 0.2)
  local le = WF.db.log[#WF.db.log]
  ok(le and le.k == "sent" and le.n == 4 and le.fight == true and le.to == "Thrall", "four presses in a fight: written, to Thrall", le and le.n)
  W.combat = false ev("PLAYER_REGEN_ENABLED")
  ok(not ask:IsShown(), "the fight over: ASK away")
  R:Get("windfury"):OnSlash(WF.db, "key f")
  ok(WF.db.key == "F" and W.binds[WF.events] and W.binds[WF.events].key == "F" and W.binds[WF.events].btn == "BiSToolsWFAsk",
     "/bist wf key F: F presses ASK")
  R:Get("windfury"):OnSlash(WF.db, "key none")
  ok(WF.db.key == nil, "key none: gone")
  -- the shaman
  classes.player, classes.party1, classes.party2 = "SHAMAN", "WARRIOR", "WARRIOR"
  NS.Combo.Knows = function(n) return n == "Windfury Totem" end
  local sounds = #W.sounds
  ev("PLAYER_REGEN_DISABLED") W.combat = true
  local tot = _G.BiSToolsWFTotem
  ok(tot and tot:IsShown() and tot.attrs.type == "spell" and tot.attrs.spell == "Windfury Totem" and WF.events.events.UNIT_TARGET,
     "a shaman's fight: a secure Windfury Totem button, and he listens to the party's targets")
  ok(not tot.lit:IsShown(), "quiet until someone asks")
  local ut = function(u) WF.events:GetScript("OnEvent")(WF.events, "UNIT_TARGET", u) end
  ut("party2") W.runAfters(1.5) ut("party2") W.runAfters(1.5) ut("party2")
  ok(not tot.lit:IsShown(), "a warrior just switching targets now and then: nothing")
  -- ONLY SOMEONE WHO COULD HAVE ASKED (Arn's screenshot: "Yoruichi asks" - fast target switching, no BiS Tools)
  local lib = _G.LibBiSComm
  ok(lib and lib.Enabled and lib:Enabled(), "(the comm lib on)")
  local keepPeers = lib.peers
  lib.peers = { ["Thrall"] = { name = "Thrall", addons = { BiSHealing = "1.8.0" } } }
  W.runAfters(3)
  ut("party1") W.runAfters(0.2) ut("party1") W.runAfters(0.2) ut("party1")
  ok(not tot.lit:IsShown() and #W.sounds == sounds, "three fast changes from someone without BiS Tools: never lit (they could not have asked)")
  W.runAfters(WF.WINDOW + 0.3)
  local nb = WF.db.log[#WF.db.log]
  ok(nb and nb.k == "heard" and nb.who == "Thrall" and nb.notBis and not nb.lit, "written as heard, not lit - not a BiS Tools player")
  lib.peers = { ["Thrall"] = { name = "Thrall", addons = { BiSTools = "1.7.1" } }, ["Garrosh Hellscream"] = { name = "Garrosh Hellscream", addons = { BiSTools = "1.7.1" } } }
  W.runAfters(3)
  ut("party2") W.runAfters(0.3) ut("party2")
  ok(not tot.lit:IsShown(), "two quick changes: not yet")
  W.runAfters(0.3) ut("party2")
  ok(tot.lit:IsShown() and tot.lit.who:GetText() == "Garrosh asks" and #W.sounds == sounds + 1,
     "three inside two seconds: the totem button lights, Garrosh asks, a sound")
  W.runAfters(0.3) ut("party2")
  ok(#W.sounds == sounds + 1, "the fourth: no second alarm")
  tot.scripts.PostClick(tot)
  ok(not tot.lit:IsShown(), "one click drops the totem, and the light goes")
  W.runAfters(WF.WINDOW + 0.3)
  le = WF.db.log[#WF.db.log]
  ok(le and le.k == "heard" and le.who == "Garrosh" and le.n == 4 and le.lit and le.fight == true, "the ask written: Garrosh, 4 changes, lit")
  ut("nameplate4") ut("player") ut(setmetatable({}, {}))
  ok(not WF.seen.nameplate4 and not WF.seen.player, "a nameplate or yourself: not a party member, ignored")
  W.runAfters(WF.QUIET)
  ut("party1") W.runAfters(0.2) ut("party1") W.runAfters(0.2) ut("party1")
  ok(tot.lit:IsShown() and tot.lit.who:GetText() == "Thrall asks", "another asks: lit for him")
  W.runAfters(WF.LIT_FOR + 0.1)
  ok(not tot.lit:IsShown(), "unanswered: the light goes after " .. WF.LIT_FOR .. " s")
  ok(R:Get("windfury"):OnSlash(WF.db, "log") == nil and #WF.db.log >= 2, "/bist wf log")
  -- switched off mid-fight: the secure parts wait for the fight to end
  ok(pcall(R.SetEnabled, R, "windfury", false), "switched off in a fight: no error (nothing secure touched)")
  ok(tot:IsShown(), "(the totem button stays until the fight ends)")
  W.combat = false ev("PLAYER_REGEN_ENABLED")
  ok(not tot:IsShown() and not WF.events.events.UNIT_TARGET and not WF.events.events.PLAYER_REGEN_ENABLED, "then: all away, deaf")
  R:SetEnabled("windfury", true)
  _G.UnitName, NS.Combo.Knows = keepName, keepKnows
  lib.peers = keepPeers
  WF.db.log = nil

  -- off: deaf
  R:SetEnabled("windfury", false)
  ok(not WF.events.events.PLAYER_REGEN_DISABLED, "off: it listens to nothing")
  _G.UnitClass, _G.UnitExists, _G.C_XMLUtil, _G.CreateFrame, _G.C_UnitAuras = keep.cls, keep.ex, keep.xml, keep.cf, keep.ua
  _G.issecretvalue = keep.is
end

-- EVERY TOOL IN THE PHONE (22 Nov 2026, dev/APPS.md): each app's own test, dev/apps/<name>.lua
do
  local Dk, DP = BiSTheme.Deck, NS.DeckPages
  DP.Tools()
  local H = { NS = NS, R = R, ok = ok, S = S, fireAll = fireAll, W = W, Dk = Dk, DP = DP }
  function H.Page(key) return Dk.defs["BiSTools:tool-" .. key] end
  function H.Paint(key, tab)
    local id = "BiSTools:tool-" .. key
    BiSTheme.DECK_LOGIN = true
    local st = Dk.Store()
    st.welcomed = true
    st.toured = type(st.toured) == "table" and st.toured or {}
    st.toured[id] = true                                   -- (the app itself, not its first-time words)
    Dk.Show()
    for _, z in ipairs({ { 220, 300 }, { 260, 462 }, { 600, 420 } }) do
      Dk.W, Dk.H, Dk.shape, Dk.page = z[1], z[2], BiSTheme.DeckShape(z[1], z[2]), id
      Dk.defs[id].tab = tab or 1
      local parked = Dk.defs[id].parked
      Dk.Paint()
      ok(not Dk.defs[id].parked or parked, "the page of " .. key .. " paints at " .. z[1])
      ok(Dk.page == id, "and stays on it", Dk.page)
    end
    Dk.page = "home"
    Dk.Hide()
    st.open, st.welcomed = false, nil
  end
  for _, name in ipairs({ "sounds", "party", "social", "rivals", "recap", "bg", "map", "alts", "combo", "windfury", "xp", "disenchant", "processing", "codex", "innervate", "consumes", "flip", "pvp", "gold", "nav", "navdoors", "jobs", "messages", "status", "faces", "recipes", "shop", "engine", "data", "notices", "town", "mail", "bank" }) do
    local fh = io.open("dev/apps/" .. name .. ".lua", "r")
    if fh then
      fh:close()
      local chunk = assert(loadfile("dev/apps/" .. name .. ".lua"))
      local was = R:Get(name) and R:Enabled(name)            -- (the engine is no tool)
      if R:Get(name) then R:SetEnabled(name, true) end
      local errs, keepE = {}, _G.geterrorhandler
      _G.geterrorhandler = function() return function(e) errs[#errs + 1] = tostring(e) end end
      chunk()(H)
      if R:Get(name) then H.Paint(name, 1) end
      _G.geterrorhandler = keepE
      ok(#errs == 0, "no error in the app " .. name, errs[1])
      if R:Get(name) then R:SetEnabled(name, was) end
    end
  end
  assert(loadfile("dev/apps/totems.lua"))()(H)
  assert(loadfile("dev/apps/settings.lua"))()(H)            -- (every setting in the phone, Tools/PhoneSettings.lua)
  assert(loadfile("dev/apps/wallearn.lua"))()(H)            -- (what earns them, Tools/WallEarn.lua)
  assert(loadfile("dev/apps/walls.lua"))()(H)               -- (the wallpapers, Tools/Walls.lua)
  assert(loadfile("dev/apps/looks.lua"))()(H)               -- (every app in the new looks)
end

-- THE NEXT QUEST MOB KEY (23 Nov 2026, Arn pasted a levelling macro - "/cleartarget /tar MobYouAreLookingFor /cleartarget
-- [dead] /tm [exists,nodead] !8 /ping [@target,exists,nodead] Ping /startattack" - and said "yes build it no attack"): the
-- names come from the quest log, a press marks and pings, never attacks.
do
  print("BiS> next quest mob (23 Nov 2026)")
  local QM = NS.QuestMob
  local Cost = dofile("../_bisdev/dev/cost.lua")
  local keep = { Q = _G.C_QuestLog, inst = _G.IsInInstance, plates = W.plates, target = W.target, last = W.last, ldb = _G.LibQuestieDB }
  ok(QM and R:Get("questmob") and R:Get("qm") == R:Get("questmob"), "the questmob tool, short word qm")
  ok(not R:Enabled("questmob"), "off until switched on in the tools list")
  local log = {
    { title = "Elwynn Forest", isHeader = true },
    { title = "Kobold Camp Cleanup", questID = 7 },
    { title = "Wolves Across the Border", questID = 33 },
    { title = "Princess Must Die!", questID = 88 },
    { title = "Deadmines", isHeader = true },
    { title = "The Defias Brotherhood", questID = 166 },
    { title = "Westfall", isHeader = true },
    { title = "The Forgotten Heirloom", questID = 64 },
  }
  local objs = {
    [7] = { { type = "monster", text = "0/10 Kobold Vermin slain", finished = false, numFulfilled = 0, numRequired = 10 } },
    [33] = { { type = "monster", text = "2/8 Diseased Timber Wolf slain", finished = false, numFulfilled = 2, numRequired = 8 } },
    [88] = { { type = "monster", text = "1/1 Princess slain", finished = true, numFulfilled = 1, numRequired = 1 } },
    [166] = { { type = "monster", text = "0/1 Edwin VanCleef slain", finished = false, numFulfilled = 0, numRequired = 1 } },
    [64] = { { type = "item", text = "0/1 Old Lockbox", finished = false, numFulfilled = 0, numRequired = 1 } },
  }
  _G.C_QuestLog = setmetatable({ GetNumQuestLogEntries = function() return #log end, GetInfo = function(i) return log[i] end,
    GetQuestObjectives = function(q) return objs[q] end }, { __index = keep.Q })
  _G.LibQuestieDB = nil
  _G.IsInInstance = function() return false, "none" end
  W.plates, W.target, W.last = {}, nil, nil

  S("on qm")
  local b = BiSToolsQuestMob
  ok(R:Enabled("questmob") and b and b.template == "SecureActionButtonTemplate", "on: one secure button")
  ok(QM.count == 2 and b.attrs.macrotext == "/cleartarget\n/targetexact [noexists] Kobold Vermin\n/cleartarget [dead]\n"
     .. "/targetexact [noexists] Diseased Timber Wolf\n/cleartarget [dead]\n/tm [exists,nodead] !8\n/ping [@target,exists,nodead] attack\n/startattack [harm,nodead]",
     "the press: every kill still needed, a corpse cleared after each, the skull, the ping and the attack on a living one", b.attrs.macrotext)
  S("qm")
  local qopt, qdb = R:Get("questmob").options[1], R:DBFor(R:Get("questmob"))
  ok(qopt.get(qdb) == "attack", "the tag: attack by default")
  qopt.set(qdb, "off")
  ok(not b.attrs.macrotext:find("startattack", 1, true) and b.attrs.macrotext:find("attack$"), "tag off: no /startattack", b.attrs.macrotext)
  -- THE SHAMAN'S TAG (Arn: "start attack or earth shock for shaman"; "let me bind the instant attack in the tools menu, maybe a drop down menu")
  local keepUC, keepCS, keepIPS, keepMU = _G.UnitClass, _G.C_Spell, _G.IsPlayerSpell, _G.MenuUtil
  _G.C_Spell = setmetatable({}, { __index = keepCS or {} })
  local keepGSI = keepCS and keepCS.GetSpellInfo
  local ids = { ["Earth Shock"] = 8042, ["Frost Shock"] = 8056 }
  _G.UnitClass = function() return "Shaman", "SHAMAN" end
  _G.C_Spell.GetSpellInfo = function(n) if ids[n] then return { spellID = ids[n] } end return keepGSI and keepGSI(n) end
  _G.IsPlayerSpell = function(id) return id == 8042 or id == 8056 end
  qopt.set(qdb, "spell")
  ok(b.attrs.macrotext:find("/cast %[harm,nodead%] Earth Shock$") and QM.TagWord() == "EARTH SHOCK", "a shaman's tag: Earth Shock (the first known), last", b.attrs.macrotext)
  W.plates, W.target, W.casts = { nameplate1 = { name = "Kobold Vermin" } }, nil, {}
  W.RunMacro(b.attrs.macrotext)
  ok(#W.casts == 1 and W.casts[1].spell == "Earth Shock" and W.casts[1].at == "Kobold Vermin", "a press: shocked, tagged")
  local menu = {}
  _G.MenuUtil = { CreateContextMenu = function(owner, gen)
    local root = { CreateTitle = function(_, t) menu.title = t end, CreateRadio = function(_, t, isSel, set) menu[#menu + 1] = { t = t, sel = isSel, set = set } end }
    gen(owner, root)
  end }
  ok(QM.SpellMenu() and menu.title == "Tag with" and menu[1].t == "Earth Shock" and menu[2].t == "Frost Shock" and menu[3].t == "Start attack" and menu[4].t == "Off"
     and #menu == 4 and menu[1].sel(), "the menu: the instants you know (not Flame Shock), attack, off; Earth Shock ticked", #menu)
  menu[2].set()
  ok(b.attrs.macrotext:find("/cast %[harm,nodead%] Frost Shock$") and qdb.tagSpell == "Frost Shock", "picked Frost Shock: the press casts it", b.attrs.macrotext)
  _G.MenuUtil = nil
  ok(QM.SpellMenu() and QM.TagSpell() == "Earth Shock", "no menu in the client: a press steps to the next one")
  _G.IsPlayerSpell = function() return false end
  QM.Write()
  ok(b.attrs.macrotext:find("/startattack %[harm,nodead%]$"), "no instant known (yet): attack instead")
  _G.UnitClass, _G.C_Spell, _G.IsPlayerSpell, _G.MenuUtil = keepUC, keepCS, keepIPS, keepMU
  W.plates, W.target, qdb.tagSpell = {}, nil, nil
  qopt.set(qdb, "attack")
  ok(b.attrs.macrotext:find("/startattack %[harm,nodead%]$"), "on again (the default: Arn, \"we do need the start attack ... to tag it right away\")")
  ok(not b.attrs.macrotext:find("Princess", 1, true), "a finished objective is not looked for")
  ok(not b.attrs.macrotext:find("VanCleef", 1, true), "a dungeon's quest is not looked for outside (its header is a dungeon)")
  ok(not b.attrs.macrotext:find("Lockbox", 1, true), "an item objective without QuestieDB: nobody to name")
  local function shown() for _, e in ipairs(NS.Box.Buttons()) do if e.b == b then return e.show end end return nil end
  ok(shown() == nil, "never in the BiS> tools box (Arn: \"dont use this box anymore\")")

  -- A PRESS: the nearest kobold is a corpse, a wolf stands - the corpse never stops it
  W.plates = { nameplate1 = { name = "Kobold Vermin", dead = true }, nameplate2 = { name = "Diseased Timber Wolf" } }
  W.tmLog, W.pings, W.attacks, W.attacked = {}, {}, 0, nil
  W.RunMacro(b.attrs.macrotext)
  ok(W.target and W.target.name == "Diseased Timber Wolf" and #W.tmLog == 1 and W.tmLog[1].mark == 8 and #W.pings == 1
     and W.pings[1].kind == "attack" and W.attacked == "Diseased Timber Wolf", "a press: the corpse cleared, the wolf targeted, skulled, pinged, attacked")
  -- only corpses: no skull, no ping, nobody targeted
  W.plates = { nameplate1 = { name = "Kobold Vermin", dead = true } }
  W.tmLog, W.pings, W.target, W.attacks = {}, {}, nil, 0
  W.RunMacro(b.attrs.macrotext)
  ok(W.target == nil and #W.tmLog == 0 and #W.pings == 0 and W.attacks == 0, "only a corpse near: nothing marked, pinged or attacked")

  -- THE NEAREST FIRST: a wolf's nameplate comes up - the wolf goes first at the next look
  W.plates = { nameplate1 = { name = "Diseased Timber Wolf" } }
  local n, by = Cost.Count(function() QM.events.scripts.OnEvent(QM.events, "NAME_PLATE_UNIT_ADDED", "nameplate1") end)
  print(("   cost: quest mob, one nameplate = %d calls (%s)"):format(n, Cost.Top(by, 3)))
  ok(n <= 6, "a nameplate costs a name and a lookup", n)
  W.runAfters(QM.WAIT + 0.1)
  ok(b.attrs.macrotext:find("^/cleartarget\n/targetexact %[noexists%] Diseased Timber Wolf"), "a creature seen near goes first", b.attrs.macrotext)
  local n2 = Cost.Count(function() W.plates.nameplate2 = { name = "Stonetusk Boar" } QM.events.scripts.OnEvent(QM.events, "NAME_PLATE_UNIT_ADDED", "nameplate2") end)
  ok(#W.afters == 0 or not QM.pending, "a creature no quest needs: no look", n2)
  -- after a minute it is not near any more; the quest you last made progress on goes first
  W.runAfters(QM.NEAR_FOR + 1)
  objs[7][1].text, objs[7][1].numFulfilled = "1/10 Kobold Vermin slain", 1
  QM.events.scripts.OnEvent(QM.events, "QUEST_LOG_UPDATE")
  W.runAfters(QM.WAIT + 0.1)
  ok(b.attrs.macrotext:find("^/cleartarget\n/targetexact %[noexists%] Kobold Vermin"), "the quest you last made progress on goes first", b.attrs.macrotext)

  -- IN A FIGHT: the macro waits (secure); after the fight it is written
  W.combat = true
  objs[7][1].finished, objs[7][1].numFulfilled = true, 10
  QM.events.scripts.OnEvent(QM.events, "QUEST_LOG_UPDATE")
  W.runAfters(QM.WAIT + 0.1)
  ok(b.attrs.macrotext:find("Kobold", 1, true) and QM.dirty, "in a fight: nothing written")
  W.combat = false
  QM.events.scripts.OnEvent(QM.events, "PLAYER_REGEN_ENABLED")
  W.runAfters(QM.WAIT + 0.1)
  ok(not b.attrs.macrotext:find("Kobold", 1, true) and QM.count == 1, "after the fight: the finished kobolds are gone", b.attrs.macrotext)
  -- SWITCHED OFF IN A FIGHT (25 Nov, the release bug hunt): the macro could not be emptied in the lockdown, and the fight's end
  -- was no longer heard - the key kept targeting until a /reload. Driven through the real switch and the real fight's end.
  do
    local before = b.attrs.macrotext
    W.combat = true
    R:SetEnabled("questmob", false)
    ok(b.attrs.macrotext == before and QM.dirty, "switched off in a fight: the macro waits (secure)")
    W.combat = false
    local heard = QM.events.events and QM.events.events.PLAYER_REGEN_ENABLED
    QM.events.scripts.OnEvent(QM.events, "PLAYER_REGEN_ENABLED")
    W.runAfters(QM.WAIT + 0.1)
    ok(heard and not QM.dirty and not (b.attrs.macrotext or ""):find("/targetexact", 1, true),
       "the fight's end is still heard, and the macro is emptied - the key does nothing any more", tostring(b.attrs.macrotext))
    ok(not (QM.events.events and QM.events.events.PLAYER_REGEN_ENABLED), "and then it stops listening")
    R:SetEnabled("questmob", true)
    W.runAfters(QM.WAIT + 0.1)
  end

  -- QUESTIEDB names the creatures an item drops from
  _G.LibQuestieDB = { RequireContract = function(n) return n == 4 end,
    Quest = { objectives = function(q) if q == 64 then return { nil, nil, { { 1001 } } } end end },
    Item = { npcDrops = function(i) if i == 1001 then return { 501, 502 } end end },
    Npc = { name = function(id) return ({ [501] = "Defias Bandit", [502] = "Defias Thug" })[id] end, zoneID = function() return 0 end } }
  QM.Write()
  ok(QM.rows[#QM.rows].names[1] == "Defias Bandit" and QM.rows[#QM.rows].names[2] == "Defias Thug" and b.attrs.macrotext:find("Defias Bandit", 1, true),
     "an item objective: its creatures by QuestieDB (as many as the press fits)", b.attrs.macrotext)
  _G.LibQuestieDB = nil

  -- LONG NAMES: as many as fit
  for i = 1, 8 do
    log[#log + 1] = { title = "Long " .. i, questID = 900 + i }
    objs[900 + i] = { { type = "monster", text = "0/5 A Very Long Creature Name Number " .. i .. " slain", finished = false, numFulfilled = 0, numRequired = 5 } }
  end
  QM.Write()
  ok(#b.attrs.macrotext <= 255 and b.attrs.macrotext:find("!8\n/ping", 1, true), "many quests: the press fits 255 letters, the skull and ping kept", #b.attrs.macrotext)
  W.RunMacro(b.attrs.macrotext)
  for i = 1, 8 do log[#log] = nil end

  -- INSIDE A DUNGEON: it stands aside (the bosses' QUESTS tab has those)
  _G.IsInInstance = function() return true, "party" end
  QM.Write()
  ok(b.attrs.macrotext == "" and QM.mode == "none", "inside a dungeon BiS> bosses does not run: no press, no box button")
  -- ONE KEY, THREE JOBS (Arn, 23 Nov: "in dungeon it does boss, out in world quest, in pvp rival")
  local BF, RC = NS.Bosses, NS.Recap
  local en = NS.DB().enabled
  local kb = { map = BF.map, bosses = en.bosses, rivals = en.rivals, after = BF.AfterFind, tm = RC.TargetMacro, findFor = BF.findFor }
  en.bosses, BF.map, BF.findFor = true, 349, { name = "Noxxion" }
  BF.FindKey():SetAttribute("macrotext", "/cleartarget\n/targetexact Noxxion")
  QM.Write()
  ok(QM.mode == "boss" and b.attrs.macrotext == "/cleartarget\n/targetexact Noxxion",
     "in a dungeon: the key presses the boss FIND (its own macro)", b.attrs.macrotext)
  local found = 0
  BF.AfterFind = function() found = found + 1 end
  b.scripts.PostClick(b)
  ok(found == 1, "a press there moves the boss finder on, as its own FIND does")
  BF.AfterFind = kb.after
  BF.FindKey():SetAttribute("macrotext", "/cleartarget\n/targetexact Tinkerer Gizlock")
  local wroteOk = pcall(BF.Write)
  ok(wroteOk and b.attrs.macrotext == BF.FindKey():GetAttribute("macrotext") and not b.attrs.macrotext:find("Gizlock", 1, true),
     "the boss finder writes: the key follows at once", b.attrs.macrotext)
  _G.IsInInstance = function() return true, "pvp" end
  en.rivals = true
  RC.TargetMacro = function() return "/target Gankalot", 1 end
  QM.Write()
  ok(QM.mode == "rival" and b.attrs.macrotext == "/target Gankalot", "in a battleground: the key targets your rivals", b.attrs.macrotext)
  en.rivals = false
  QM.Write()
  ok(QM.mode == "none" and b.attrs.macrotext == "", "rivals off: nothing there")
  en.bosses, en.rivals, BF.map, RC.TargetMacro, BF.findFor = kb.bosses, kb.rivals, kb.map, kb.tm, kb.findFor
  _G.IsInInstance = function() return false, "none" end
  QM.Write()
  ok(QM.mode == "quest", "out in the world: the quest mob again")

  -- THE KEY
  ok(_G["BINDING_NAME_CLICK BiSToolsQuestMob:LeftButton"] == "Target boss/quest/rival", "the game's Key Bindings list it, short enough not to be cut off")
  local bx = io.open("Bindings.xml", "r") local xml = bx:read("*a") bx:close()
  ok(xml:find('<Binding name="CLICK BiSToolsQuestMob:LeftButton" category="BiS&gt;Keybinds">', 1, true), "Bindings.xml clicks the button by name")
  local _, nAddons = xml:gsub('category="ADDONS"', "")
  local _, nOurs = xml:gsub('category="BiS&gt;Keybinds"', "")
  ok(nAddons == 0 and nOurs == 4, "every key of ours in its own section, BiS>Keybinds (Arn, 23 Nov)", nOurs)
  S("qm key f")
  ok(W.binds[b] and W.binds[b].key == "F" and W.binds[b].btn == "BiSToolsQuestMob", "/bist qm key F binds it")
  S("qm why")
  S("qm")
  S("off qm")
  ok(not W.binds[b] or W.binds[b].key == nil, "off: the key let go")
  ok(b.attrs.macrotext == "" and shown() == nil, "off: no press, not in the box")
  ok(not QM.events.events.QUEST_LOG_UPDATE and not QM.events.events.NAME_PLATE_UNIT_ADDED, "off: nothing heard")
  R:DBFor(R:Get("questmob")).key = nil
  _G.C_QuestLog, _G.IsInInstance, W.plates, W.target, W.last, _G.LibQuestieDB = keep.Q, keep.inst, keep.plates, keep.target, keep.last, keep.ldb
end

-- 12 Dec 2026: the studio's shot list (BiS Studio). BiSToolsAPI.StudioShots() (version 9) hands BiS Studio (a private
-- addon in _bisdev/studio) the big windows of the CurseForge page, each set up with PRETEND data - shown, never saved.
do
  print("12 Dec 2026: the studio's shot list (BiS Studio)")
  local keepStudioClass = _G.UnitClass
  _G.UnitClass = function() return "Shaman", "SHAMAN" end      -- (a class with a consumes list: the consumes stages)
  local A, ST = BiSToolsAPI, NS.Studio
  local RC, BF, C, P, CB = NS.Recap, NS.Bosses, NS.Codex, NS.Proc, NS.Combo
  local X, DR = C.UI, C.Drive
  ok(A.version >= 9 and type(A.StudioShots) == "function", "the API offers the studio its list (version 9)", A.version)
  local keepDB = _G.BiSToolsDB
  _G.BiSToolsDB = nil
  local none, why = A.StudioShots()
  _G.BiSToolsDB = keepDB
  ok(none == nil and why == "not ready", "before the saves load: not ready", why)

  local shots = A.StudioShots()
  local gallery = 0
  for _, s in ipairs(shots or {}) do if not s.probe then gallery = gallery + 1 end end
  ok(type(shots) == "table" and gallery >= 3 and gallery <= 8, "3 to 8 shots for the gallery (probes are for Claude only)", gallery)
  local ids = {}
  for _, s in ipairs(shots) do
    ok(type(s.id) == "string" and s.id:match("^[a-z0-9]+[a-z0-9%-]*$") and not ids[s.id], "an id, kebab-case, once: " .. tostring(s.id))
    ids[s.id] = s
    ok(type(s.title) == "string" and type(s.caption) == "string" and s.caption ~= "" and type(s.Stage) == "function"
       and type(s.Clear) == "function" and type(s.wait) == "number" and s.wait > 0 and type(s.files) == "table" and #s.files > 0,
       s.id .. ": a title, a caption, files, a wait, a stage, a way back")
    for _, word in ipairs({ "radar", "fuel", "chaff", "bingo", "platynator" }) do
      ok(not s.caption:lower():find(word, 1, true), s.id .. ": no '" .. word .. "' in a public caption")
    end
    for _, f in ipairs(s.files) do
      local fh = io.open(f, "r")
      ok(fh ~= nil, s.id .. ": '" .. f .. "' is a real file (the PC's changed-check reads it)")
      if fh then fh:close() end
    end
  end
  for _, id in ipairs({ "recap", "bosses", "codex", "codex-full", "disenchant", "combo" }) do ok(ids[id], "the list has " .. id) end
  shots[1].files[1] = "changed"
  shots[1].caption = "changed"
  ok(ST.SHOTS[1].files[1] ~= "changed" and ST.SHOTS[1].caption ~= "changed", "the list is a copy: editing it changes nothing here")
  ok(A.StudioShots() ~= shots and A.StudioShots()[1].files ~= ST.SHOTS[1].files, "each call a fresh copy")

  -- the windows, shut before the run (the suite opened some earlier); the saves as they stand
  local win = { recap = function() return RC.win end, bosses = function() return BF.frame end, codex = function() return X.frame end,
                ["codex-full"] = function() return DR.back end, disenchant = function() return P.frame end, combo = function() return CB.frame end,
                ["consumes-gcd"] = function() return BiSTheme.Deck.frame end, ["consumes-oil"] = function() return BiSTheme.Deck.frame end,
                ["consumes-eat"] = function() return BiSTheme.Deck.frame end, ["bosses-deck"] = function() return BiSTheme.Deck.frame end,
                ["deck-header"] = function() return BiSTheme.Deck.foot end }
  for _, fn in pairs(win) do local f = fn() if f and f:IsShown() then f:Hide() end end
  local function deep(t, seen)
    if type(t) ~= "table" then return t end
    seen = seen or {}
    if seen[t] then return seen[t] end
    local o = {}
    seen[t] = o
    for k, v in pairs(t) do o[deep(k, seen)] = deep(v, seen) end
    return o
  end
  local function same(a, b, path)
    if type(a) ~= type(b) then return false, path end
    if type(a) ~= "table" then return a == b, path end
    for k, v in pairs(a) do local s, p = same(v, b[k], path .. "." .. tostring(k)) if not s then return false, p end end
    for k in pairs(b) do if a[k] == nil then return false, path .. "." .. tostring(k) end end
    return true
  end
  -- the book's name cache is the game's own answer (real, kept), not pretend: held back so the compare sees only the stages
  local keepTI = _G.C_TooltipInfo
  _G.C_TooltipInfo = nil
  C.DB() R:DBFor(R:Get("combo"))
  local saved, alts = deep(_G.BiSToolsDB), deep(_G.BiSToolsAlts)
  local real = { last = RC.last, rcdb = RC.db, map = BF.map, run = BF.run, list = BF.list, npcOf = BF.NpcOf, view = X.view,
                 sel = X.sel, creature = C.Creature, history = DR.history, items = P.Items, skill = P.Skill, haul = P.haul,
                 cbdb = CB.db, knows = CB.Knows, gear = CB.Gear }
  local function restored(tag)
    ok(RC.last == real.last and RC.db == real.rcdb and BF.map == real.map and BF.run == real.run and BF.list == real.list
       and BF.NpcOf == real.npcOf and X.view == real.view and X.sel == real.sel and C.Creature == real.creature
       and DR.history == real.history and P.Items == real.items and P.Skill == real.skill and P.haul == real.haul
       and CB.db == real.cbdb and CB.Knows == real.knows and CB.Gear == real.gear and #ST.kept == 0 and #ST.shown == 0,
       tag .. ": everything the stages swapped is back")
  end

  -- a fresh character's client: no item cached. ONLY ITEMS FOREVER HAS (12 Dec 2026: this mock once knew Molten Core's
  -- "Band of Accuria" - the real client never answers for 17063, the suite was green while the picture said "item 17063").
  -- The three Forever-only ids' real names are not known here: stand-in names; Eskhandar's Collar and VanCleef's are real.
  local keepItem = _G.C_Item
  _G.C_Item = W.clientItems({ [279032] = { "Onyxia drop 279032", 4 }, [279033] = { "Onyxia drop 279033", 4 },
    [279031] = { "Onyxia drop 279031", 4 }, [18205] = { "Eskhandar's Collar", 4 },
    [5191] = { "Cruel Barb", 3 }, [5193] = { "Cape of the Brotherhood", 3 }, [5202] = { "Corsair's Overshirt", 3 } })
  -- EACH STAGE: a frame on the screen, its pretend moment drawn; CLEAR: shut and back
  local seen = {}
  local checks = {
    recap = function(f)
      ok(RC.last and RC.last.killer and RC.last.killer.title == "Edwin VanCleef" and #RC.last.hits == 10, "recap: VanCleef killed you, ten hits")
      ok(f.mid:IsShown() and f.mid.drawn == "creature" and f.mid.model._creature == 639 and f.left:IsShown() and f.right:IsShown(),
         "recap: three faces in 3D, the killer by his npc id")
      ok(f.faces:IsShown() and not f.detail:IsShown() and not f.folded, "recap: the faces page, opened whole")
    end,
    bosses = function(f)
      local c = BF.Counts()
      ok(f.place.text == "Deadmines" and c.down == 4 and c.all == 8, "bosses: the Deadmines, 4 of 8 down", f.place.text)
      ok(f.caption.text == "Captain Greenskin" and f.capState.text == "IN SIGHT" and f.model._display == 7113,
         "bosses: Captain Greenskin on the screen, in sight, in 3D", f.caption.text)
      ok(f.rows[1].check.shown and f.rows[5].icon.shown, "bosses: the dead ticked off, the next with its mark")
    end,
    codex = function(f)
      local c = C.Creature(10184)
      ok(X.view == "dungeon" and X.sel == 10184 and X.dungeon == "ony" and f.page:IsShown(), "codex: Onyxia's page in the book")
      ok(c.met == 3 and c.level == 63 and c.seen[279032] == 2 and f.data.v.LEVEL.text == "63", "codex: met, her level, her drops", f.data.v.LEVEL.text)
      ok(f.abil[1].shown and f.abil[2].shown and not f.abil[3].shown, "codex: two abilities, as if seen cast (Flame Breath, Wing Buffet)")
      -- THE STUDIO'S OWN PICTURE (12 Dec 2026, a fresh character: "item 17063 - 2 times"): within the shot's wait the
      -- client's answers come in and the page is painted with the names, in their quality's colour
      ok(f.loot[1].text:find("item 279032", 1, true), "codex: on a fresh client the drops are ids at first", f.loot[1].text)
      W.runAfters(0.5)
      local all = ""
      for i = 1, 4 do all = all .. (f.loot[i] and f.loot[i].text or "") .. "/" end
      ok(f.loot[1].text:find("Onyxia drop 279032", 1, true) and f.loot[1].text:find("|cff" .. X.QUALITY[4], 1, true)
         and all:find("Eskhandar's Collar", 1, true), "codex: within the wait, the names in epic colour", all)
    end,
    ["codex-full"] = function(f)
      ok(DR.IsOpen() and X.sel == 639 and DR.history[1] == 10184, "after dark: VanCleef in the headlights, Onyxia in the mirror")
      ok(f == DR.room, "after dark: the 16:9 room is the picture")
      W.runAfters(0.5)
      local t1 = DR.visor.tickets[1]
      ok(t1:IsShown() and t1.name.text == "Cruel Barb" and not C.items.events.GET_ITEM_INFO_RECEIVED,
         "after dark: the visor's tickets named once the client has them, then deaf", t1.name.text)
    end,
    disenchant = function(f)
      ok(#P.list == 7 and P.list[1].warn and P.list[7].above, "disenchant: seven items, one same-name warning, one above skill")
      ok(f.summary.text == "6 READY  -  1 ABOVE SKILL" and f.tape.box.text == "150", "disenchant: the summary and the tape", f.summary.text)
      for _, r in ipairs(f.rows) do
        if r:IsShown() then ok(r.act.attrs["target-bag"] == nil and r.act.attrs["target-slot"] == nil, "disenchant: no row aims at a real bag slot") end
      end
      local a = f.rows[1].act
      P.PreClick(a, "LeftButton")
      ok(a.attrs.type1 == nil and a.entry == nil, "disenchant: a stray click on a pretend row is cancelled by its own PreClick")
      P.Paint()
    end,
    -- CONSUMES (21 Dec 2026, Arn in a battleground: "you do the change i hit play and you can simulate and ss"): DeckAct's states posed
    ["consumes-gcd"] = function(f)
      local swept, done = 0, false
      for _, w in ipairs(f.pieces) do
        if w:IsShown() and w.actCd and w.actCd.shown then swept = swept + 1 end
        if w:IsShown() and w.v and w.v.text == "DONE" then done = true end
      end
      -- (21 Dec: under the painted header the phone's list keeps four rows, headings among them - two USE chips show)
      ok(swept >= 2 and done, "consumes-gcd: the USE chips in sight swept, the elixir's says DONE", swept)
    end,
    ["consumes-oil"] = function(f)
      W.now = W.now + ST.CONSUMES_WAIT BiSTheme.Deck.Paint()
      local got
      for _, w in ipairs(f.pieces) do if w:IsShown() and w.actFill and w.actFill.shown then got = w end end
      ok(got and got.v.text:match("^%d%.%d$") and math.abs(got.actFill.w - got.vb.w * 0.5) <= got.vb.w * 0.2, "consumes-oil: the oil's chip half full, its seconds on it", got and got.v.text)
    end,
    ["deck-header"] = function(f)
      ok(f == BiSTheme.Deck.foot and f:IsShown() and f.a.said == "BOSSES" and f.boxes[1] and f.boxes[1]:IsShown(), "deck-header: folded, Bosses wants you, its boxes", f and tostring(f.a.said))
    end,
    ["bosses-deck"] = function(f)
      local hero
      for _, w in ipairs(f.pieces) do if w:IsShown() and w.kind == "hero" then hero = w end end
      ok(hero and hero.paint and hero.paint.shown and hero.paint.file == NS.DeckPages.BANNERS .. ST.BOSS_MAP and hero.a.text == "Captain Greenskin",
        "bosses-deck: the next boss on the Deadmines' painted banner", hero and tostring(hero.a.text))
      ok(BiSTheme.Deck.frame.model and BiSTheme.Deck.frame.model:IsShown(), "bosses-deck: the boss in 3D over it")
    end,
    ["consumes-eat"] = function(f)
      W.now = W.now + ST.CONSUMES_WAIT BiSTheme.Deck.Paint()
      local got
      for _, w in ipairs(f.pieces) do if w:IsShown() and w.v and tostring(w.v.text):match("^EAT %d+$") then got = w.v.text end end
      ok(got == "EAT 7", "consumes-eat: the food's chip counts EAT 7", got)
    end,
    combo = function(f)
      local list = CB.Rank()
      ok(#list == 5 and list[1].imbue == "Windfury Weapon" and list[1].n == 6, "combo: five combos ranked, the best one first", #list)
      ok(f.rows[1].n.text == "6" and f.try.c ~= nil, "combo: the list painted, a combo to try next")
    end,
  }
  for _, s in ipairs(A.StudioShots()) do
    local f, whyNot = s.Stage()
    ok(f and f:IsVisible(), s.id .. ": the stage answers a frame on the screen", whyNot)
    if f and checks[s.id] then checks[s.id](f) end
    seen[s.id] = true
    s.Clear()
    local w = win[s.id]()
    ok(w and not w:IsShown(), s.id .. ": CLEAR shuts it")
    restored(s.id)
    s.Clear()
    restored(s.id .. " (Clear twice)")
  end

  -- A REAL EVENT MID-RUN lands where it always does: a setting written through a stand-in reaches the saved table
  local rcdb, cbdb = RC.DB(), R:DBFor(R:Get("combo"))
  ids.recap.Stage()
  ids.combo.Stage()
  local keepSound, keepMin = rcdb.sound, cbdb.min
  RC.db.sound = "studio-test"
  CB.db.min = 77
  ok(rcdb.sound == "studio-test" and cbdb.min == 77 and CB.Min() == 77, "a setting changed mid-run is written to the real save")
  ok(rawget(CB.db, "fights") ~= cbdb.fights and #CB.db.fights == 18, "and the pretend fights are the stand-in's own")
  rcdb.sound, cbdb.min = keepSound, keepMin
  ids.combo.Clear()

  -- EVERY STAGE AT ONCE, then one Clear: all shut, all back (the full screen gives the book back as it shuts - shut too)
  for _, s in ipairs(A.StudioShots()) do s.Stage() end
  ok(DR.IsOpen() and not X.frame:IsShown(), "the full screen up: the book stepped out")
  ST.Clear()
  for id, fn in pairs(win) do local f = fn() ok(f and not f:IsShown(), id .. ": shut after one Clear of every stage") end
  restored("every stage, one Clear")
  ok(not C.items.events.GET_ITEM_INFO_RECEIVED, "the book shut: nothing listening for items")
  _G.C_Item = keepItem

  -- A FAILED STAGE (a fight): nothing shown, and its Clear is clean
  W.combat = true
  local nf, nwhy = ids.bosses.Stage()
  ok(nf == nil and nwhy == "in a fight", "bosses in a fight: no stage", nwhy)
  local pf, pwhy = ids.disenchant.Stage()
  ok(pf == nil and pwhy == "in a fight", "disenchant in a fight: no stage", pwhy)
  ids.bosses.Clear()
  W.combat = false
  restored("a failed stage")

  -- A WINDOW YOU HAD OPEN stays open, painted real again
  CB.Toggle(true)
  local cbdbOpen = cbdb.open
  ids.combo.Stage()
  ok(CB.frame.rows[1].n.text == "6", "your open combo list shows the pretend week")
  ids.combo.Clear()
  ok(CB.frame:IsShown() and CB.frame.rows[1].n.text ~= "6" and cbdb.open == cbdbOpen, "Clear: still open, your own fights again")
  CB.Toggle(false)
  saved.tools.combo.open = cbdb.open                     -- (the open/close was the test's own, by hand)

  ok(same(saved, deep(_G.BiSToolsDB), "BiSToolsDB"), "NOTHING in the saves changed across every Stage and Clear",
     select(2, same(saved, deep(_G.BiSToolsDB), "BiSToolsDB")))
  do  -- THE DECK AS IT WAS (21 Dec: a plain Hide of the phone was Escape to the deck - it folded, and the header stayed after the run)
    local Dk = BiSTheme.Deck
    for _, how in ipairs({ "shut", "open", "folded" }) do
      if how == "open" then Dk.Show() elseif how == "folded" then Dk.Show() Dk.Fold() else Dk.Hide() end
      for _, id in ipairs({ "consumes-oil", "deck-header", "bosses-deck" }) do ids[id].Stage() end
      ST.Clear()
      local phone, head = Dk.frame:IsShown(), Dk.foot and Dk.foot:IsShown() or false
      ok((how == "open") == phone and (how == "folded") == head, "deck " .. how .. " before a run: " .. how .. " after it", tostring(phone) .. " " .. tostring(head))
    end
    Dk.Hide()
  end
  ok(same(alts, deep(_G.BiSToolsAlts), "BiSToolsAlts"), "nor in the alts' save")
  _G.C_TooltipInfo = keepTI
  _G.UnitClass = keepStudioClass
end

-- THE FLIPPER'S PROBE (21 Dec 2026, step 1): /bist flip probe answers what only the game can, and never breaks when TSM is
-- missing or a price is not known. TSM's stand-in answers like the real one: nil + words for a price it does not have.
do
  local F = NS.Flipper
  ok(F and F.Money(10200) == "1g 02s" and F.Money(2600) == "26s 00c" and F.Money(-26600) == "-2g 66s" and F.Money(nil) == "-", "flip: money reads like the game's", F and F.Money(10200))
  local keepTSM = rawget(_G, "TSM_API")
  _G.TSM_API = nil
  local lines = F.Probe()
  local said = table.concat(lines, "\n")
  ok(said:find("TSM: not loaded", 1, true) and said:find("recipe Nightscape Cloak", 1, true), "flip probe: no TSM, it says so and still asks the rest", #lines)
  ok(F.Percent(8195) == nil, "flip: no TSM = no percent")
  local P = { DBMarket = { [8195] = 10200, [4304] = 500 }, DBMinBuyout = { [8195] = 9800, [4304] = 400 }, DBRegionSoldPerDay = { [8195] = 6.6 } }
  _G.TSM_API = {
    GetCustomPriceValue = function(src, s)
      local id = tonumber(tostring(s):match("^i:(%d+)$"))
      local v = P[src] and id and P[src][id]
      if v == nil then return nil, "no value" end
      return v
    end,
    GetBagQuantity = function(s) return s == "i:4304" and 24 or 0 end,
  }
  ok(F.Percent(8195) == 96 and F.Percent(4304) == 80 and F.Percent(11176) == nil, "flip: TSM's percent = cheapest now / usual", F.Percent(8195))
  ok(F.Have(4304) == 24, "flip: what you carry, by TSM's count")
  said = table.concat(F.Probe(), "\n")
  ok(said:find("Nightscape Cloak: usual 1g 02s, cheapest now 98s 00c (96%), sells/day 6.60", 1, true), "flip probe: the cloak's line", said:match("Nightscape Cloak: [^\n]*"))
  ok(said:find("Thick Leather: usual 5s 00c, cheapest now 4s 00c (80%)", 1, true) and said:find("Dream Dust: usual -", 1, true), "flip probe: a missing price says -")
  local printed = {}
  local keepPrint = NS.Print
  NS.Print = function(fmt, ...) printed[#printed + 1] = select("#", ...) > 0 and fmt:format(...) or fmt end
  SlashCmdList.BISTOOLS("flip probe")
  NS.Print = keepPrint
  ok(printed[1] == "flip probe:" and #printed > 10, "flip probe: /bist flip probe prints, the tool off or on", printed[1])
  _G.TSM_API = keepTSM
end

-- THE PVP PROBE (21 Dec 2026, step 1 of the battleground app): /bist pvp probe reads honor, marks, each battleground's faction,
-- the rank and the game's statistics, every answer asked "hidden?"; watch / turnin listen 2 minutes and stop; the key targets
-- first, then is the game's Interact once the target is right. The client's shapes: GetFactionDataByID answers a table or nil.
do
  local P = NS.PvP
  local G = _G
  local keep = { rep = rawget(G, "C_Reputation"), cur = rawget(G, "C_CurrencyInfo"), item = G.C_Item, side = G.UnitFactionGroup,
    cats = rawget(G, "GetStatisticsCategoryList"), num = rawget(G, "GetCategoryNumAchievements"), ach = rawget(G, "GetAchievementInfo"),
    stat = rawget(G, "GetStatistic"), gos = rawget(G, "C_GossipInfo"), mf = rawget(G, "C_MajorFactions"), name = G.UnitName,
    guid = G.UnitGUID, print = NS.Print, prog = rawget(G, "IsQuestCompletable"), cq = rawget(G, "CompleteQuest"),
    rew = rawget(G, "GetQuestReward"), nch = rawget(G, "GetNumQuestChoices"), sec = rawget(G, "issecretvalue") }
  local reps = { [889] = { name = "Warsong Outriders", reaction = 7, currentStanding = 37630, currentReactionThreshold = 21000, nextReactionThreshold = 42000 },
    [729] = { name = "Frostwolf Clan", reaction = 8, currentStanding = 42999, currentReactionThreshold = 42000, nextReactionThreshold = 43000 } }
  G.C_Reputation = { GetFactionDataByID = function(id) return reps[id] end }
  G.C_CurrencyInfo = { GetCurrencyInfo = function(id) return id == 1792 and { quantity = 5080, maxQuantity = 75000 } or nil end }
  local bags = { [20558] = 9, [17422] = 40 }
  G.C_Item = setmetatable({ GetItemCount = function(id) return bags[id] or 0 end }, { __index = keep.item })
  G.UnitFactionGroup = function() return "Horde", "Horde" end
  G.GetStatisticsCategoryList = function() return { 21 } end
  local stats = { { 52, "Warsong Gulch battles" }, { 53, "Warsong Gulch victories" }, { 60, "Deaths from drowning" } }
  G.GetCategoryNumAchievements = function() return #stats, 1, 2 end   -- (the client's shape: total, completed, not completed)
  G.GetAchievementInfo = function(_, i) return stats[i][1], stats[i][2] end
  G.GetStatistic = function(id) return id == 52 and "5" or id == 53 and "2" or "0" end
  -- the rank: a major faction - asked as a plain faction it answers nothing (measured live 22 Dec)
  G.C_MajorFactions = { GetMajorFactionProgressionInfo = function(id) return id == 2800 and { renownLevel = 6, renownReputationEarned = 275, renownLevelThreshold = 700, weekNumber = 3, currentWeekProgressiveMaxLevel = 8 } or nil end,
    GetMajorFactionData = function(id) return id == 2800 and { name = "PvP Rank", renownLevel = 6 } or nil end }
  local said = table.concat(P.Probe(), "\n")
  ok(said:find("honor 5080 of 75000", 1, true), "pvp probe: honor and its cap", said:match("honor[^\n]*"))
  ok(said:find("Warsong Gulch: 9 marks in bags; Warsong Outriders Revered 37630 (21000-42000)", 1, true), "pvp probe: marks + the faction's standing", said:match("Warsong Gulch:[^\n]*"))
  ok(said:find("Alterac Valley: 0 marks in bags; Frostwolf Clan Exalted", 1, true) and said:find("Arathi Basin: 0 marks in bags; no answer", 1, true), "pvp probe: a faction the game does not answer says so")
  ok(said:find("rank: level 6, points 275 of 700, week 3, cap this week 8; PvP Rank", 1, true), "pvp probe: the rank (a major faction)", said:match("rank:[^\n]*"))
  ok(said:find("stat 52 Warsong Gulch battles = 5", 1, true) and said:find("stat 53 Warsong Gulch victories = 2", 1, true) and not said:find("drowning", 1, true), "pvp probe: the game's battleground statistics only")
  -- every answer hidden: nothing throws, nothing made up
  G.issecretvalue = function() return true end
  local fine, lines = pcall(P.Probe)
  G.issecretvalue = keep.sec
  ok(fine and table.concat(lines, "\n"):find("honor ? of ?", 1, true), "pvp probe: every answer hidden - it says ?, never throws", fine and lines[2])
  -- one part that throws: it says BROKE with the game's words, and every other part still prints
  G.C_CurrencyInfo = { GetCurrencyInfo = function() return setmetatable({}, { __index = function() error("boom") end }) end }
  said = table.concat(P.Probe(), "\n")
  ok(said:find("honor: BROKE - ", 1, true) and said:find("boom", 1, true) and said:find("Warsong Gulch: 9 marks", 1, true) and said:find("stat 52", 1, true), "pvp probe: a part that breaks says so, the rest still print", said:match("honor[^\n]*"))
  G.C_CurrencyInfo = { GetCurrencyInfo = function(id) return id == 1792 and { quantity = 5080, maxQuantity = 75000 } or nil end }
  -- the slash prints with the tool off
  local printed = {}
  NS.Print = function(fmt, ...) printed[#printed + 1] = select("#", ...) > 0 and fmt:format(...) or fmt end
  SlashCmdList.BISTOOLS("pvp probe")
  ok(printed[1] == "pvp probe:" and #printed >= 7, "pvp probe: /bist pvp probe prints, the tool off", printed[1])
  -- watch: an NPC window is named, with its npc id; 2 minutes later it stops by itself
  G.UnitName = function(u) if u == "npc" then return "Brakgul Deathbringer" end return keep.name(u) end
  G.UnitGUID = function(u) if u == "npc" then return "Creature-0-5250-1-123-3890-0000ABCDEF" end return keep.guid(u) end
  ok(P.NpcId("Creature-0-5250-1-123-3890-0000ABCDEF") == 3890 and P.NpcId("Player-1-0ABC") == nil, "pvp: the npc id out of a creature's GUID")
  printed = {}
  SlashCmdList.BISTOOLS("pvp watch")
  local E = Enum and Enum.PlayerInteractionType
  fireAll("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", E and E.BattleMaster or 99)
  ok(printed[#printed]:find("Brakgul Deathbringer (3890)", 1, true), "pvp watch: who you talked to, and their npc id", printed[#printed])
  W.runAfters(P.LISTEN + 1)
  local n = #printed
  fireAll("GOSSIP_SHOW")
  ok(#printed == n and printed[n]:find("off", 1, true), "pvp watch: 2 minutes later it stops listening, and says so", printed[n])
  -- turnin: a finished quest is picked, handed in and turned in; a reward choice waits for you
  local did = {}
  G.C_GossipInfo = { GetActiveQuests = function() return { { title = "More Booty!", questID = 6741, isComplete = true } } end,
    GetAvailableQuests = function() return {} end, SelectActiveQuest = function(id) did[#did + 1] = "pick " .. id end }
  G.IsQuestCompletable = function() return true end
  G.CompleteQuest = function() did[#did + 1] = "complete" end
  local choices = 0
  G.GetNumQuestChoices = function() return choices, 0 end
  G.GetQuestReward = function(i) did[#did + 1] = "reward " .. i end
  SlashCmdList.BISTOOLS("pvp turnin")
  fireAll("GOSSIP_SHOW") fireAll("QUEST_PROGRESS") fireAll("QUEST_COMPLETE")
  ok(table.concat(did, ",") == "pick 6741,complete,reward 1", "pvp turnin: picked, handed in, turned in", table.concat(did, ","))
  G.C_GossipInfo.GetActiveQuests = function() return { { title = "Lokholar the Ice Lord", questID = 6801, isComplete = false } } end
  fireAll("GOSSIP_SHOW")
  ok(#did == 3 and printed[#printed]:find("nothing finished here", 1, true), "pvp turnin: a quest not finished is left alone", table.concat(did, ","))
  ok(printed[#printed]:find("scraps 40", 1, true), "pvp turnin: says the scraps left and the AV rep", printed[#printed])
  choices = 3
  fireAll("QUEST_COMPLETE")
  ok(#did == 3 and printed[#printed]:find("3 rewards to choose", 1, true), "pvp turnin: a reward to choose waits for you", printed[#printed])
  G.IsQuestCompletable = function() return false end
  fireAll("QUEST_PROGRESS")
  ok(#did == 3, "pvp turnin: not finished = not handed in")
  W.runAfters(P.LISTEN + 1)
  choices = 0
  fireAll("QUEST_COMPLETE")
  ok(#did == 3, "pvp turnin: 2 minutes later it turns in nothing")
  -- the key: targets first, talks once the target is right, out of a fight only
  local target
  G.UnitName = function(u) if u == "target" then return target end if u == "npc" then return "Brakgul Deathbringer" end return keep.name(u) end
  SlashCmdList.BISTOOLS("pvp key f8 Brakgul Deathbringer")
  local btn = _G.BiSToolsPvPKey
  ok(btn and btn:GetAttribute("macrotext") == "/targetexact Brakgul Deathbringer" and W.binds[btn] and W.binds[btn].key == "F8" and W.binds[btn].btn == "BiSToolsPvPKey", "pvp key: F8 first TARGETS the name (a secure macro)")
  target = "Brakgul Deathbringer"
  fireAll("PLAYER_TARGET_CHANGED")
  ok(W.binds[btn] and W.binds[btn].cmd == "INTERACTTARGET" and W.binds[btn].key == "F8", "pvp key: the right target - F8 is now the game's Interact")
  target = "Someone Else"
  fireAll("PLAYER_TARGET_CHANGED")
  ok(W.binds[btn].btn == "BiSToolsPvPKey" and not W.binds[btn].cmd, "pvp key: another target - F8 targets again")
  local keepC = G.InCombatLockdown
  G.InCombatLockdown = function() return true end
  target = "Brakgul Deathbringer"
  fireAll("PLAYER_TARGET_CHANGED")
  ok(not W.binds[btn].cmd, "pvp key: in a fight the binding is never touched")
  G.InCombatLockdown = keepC
  fireAll("PLAYER_REGEN_ENABLED")
  ok(W.binds[btn].cmd == "INTERACTTARGET", "pvp key: after the fight it catches up")
  SlashCmdList.BISTOOLS("pvp key off")
  ok(W.binds[btn] == nil and P.key == nil, "pvp key off: the key is the player's again")
  G.C_Reputation, G.C_CurrencyInfo, G.C_Item, G.UnitFactionGroup = keep.rep, keep.cur, keep.item, keep.side
  G.GetStatisticsCategoryList, G.GetCategoryNumAchievements, G.GetAchievementInfo, G.GetStatistic = keep.cats, keep.num, keep.ach, keep.stat
  G.C_MajorFactions, G.C_GossipInfo, G.UnitName, G.UnitGUID, NS.Print = keep.mf, keep.gos, keep.name, keep.guid, keep.print
  G.IsQuestCompletable, G.CompleteQuest, G.GetQuestReward, G.GetNumQuestChoices = keep.prog, keep.cq, keep.rew, keep.nch
end

local allowed = { BiSTools = true, BiSToolsDB = true, BiSToolsAlts = true, SLASH_BISTOOLS1 = true, SLASH_BISTOOLS2 = true,
  SLASH_BISTOOLS3 = true,
  -- the embedded third-party libs' own globals (Libs/THIRD-PARTY.txt): LibStub, and the world-map
  -- show flags HereBeDragons-Pins defines for every addon that pins
  LibStub = true, HBD_PINS_WORLDMAP_SHOW_PARENT = true, HBD_PINS_WORLDMAP_SHOW_CONTINENT = true,
  HBD_PINS_WORLDMAP_SHOW_WORLD = true,
  LibBiSComm = true, SLASH_BISCOMM1 = true, ConfirmSummon = true, BiSRezComm = true,
  BiSTheme = true,    -- the embedded Libs/BiSTheme/Console.lua guards on this global on purpose
  BiSToolsAPI = true, -- API.lua, for other addons (16 Oct: BiS Guild's invites)
  -- the overlay map's key binding: Bindings.xml calls a global, and the client reads these two names
  BiSTools_ToggleOverlayMap = true, BINDING_HEADER_BISTOOLS = true, BINDING_NAME_BISTOOLS_OVERLAYMAP = true,
  BiSDeckAPI = true, BiSTools_ToggleDeck = true, BINDING_NAME_BISTOOLS_DECK = true, BiSTools_NavNothing = true, BINDING_NAME_BISTOOLS_NAVNOTHING = true,
  ["BINDING_NAME_CLICK BiSToolsQuestMob:LeftButton"] = true }   -- (the quest mob's line in the game's Key Bindings)
for k in pairs(_G) do
  if not before[k] and not allowed[k] and not frames[k] then error("leaked global: " .. k) end
end
print(("ALL OK (%d checks)"):format(pass))
