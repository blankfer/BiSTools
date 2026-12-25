-- BiSTools / Tools / Apps / Map.lua - the tool in the phone (dev/APPS.md). The see-through map itself lies over the game and can not
-- stand on the deck: here is where you are, where your group and your guild are, its quick menu, and the key that shows it.
local _, NS = ...
local DP, R = NS.DeckPages, NS.Registry
if not (DP and DP.App) then return end
local O = NS.Overlay
local SURE = 5

local function plain(v)
  if v == nil then return nil end
  if issecretvalue then
    local ok, s = pcall(issecretvalue, v)
    if not ok or s then return nil end
  end
  return v
end
local function ask(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, v = pcall(fn, ...)
  if not ok then return nil end
  return plain(v)
end
local function at(x, y) return ("%.1f, %.1f"):format(x * 100, y * 100) end
local function mapName(id)
  local ok, info = pcall(function() return C_Map.GetMapInfo(id) end)
  if not ok or type(info) ~= "table" then return nil end
  local okN, name = pcall(function() return info.name end)
  name = okN and plain(name) or nil
  return type(name) == "string" and name ~= "" and name or nil
end

--- Your group, those on your map first: { name, here, right, kind }. (Guildmates sharing their spot were listed
--- here too until 7 Dec 2026, when LibBiSComm minor 22 stopped the sharing - see Overlay.lua, "the guild".)
function O.DeckPeople()
  local out, here = {}, O.MapID()
  for _, u in ipairs(O.GroupUnits()) do
    if ask(UnitIsUnit, u, "player") ~= true then
      local name = ask(GetUnitName, u, false) or ask(UnitName, u)
      if type(name) == "string" and name ~= "" then
        local x, y = O.Where(here, u)
        out[#out + 1] = { name = name, here = x and true or false, right = x and at(x, y) or "elsewhere", kind = "group" }
      end
    end
  end
  table.sort(out, function(a, b)
    if a.here ~= b.here then return a.here end
    return a.name < b.name
  end)
  return out
end

local arm
DP.App.map = function(tool, db)
  local function showing() return O.frame ~= nil and O.frame:IsShown() and true or false end
  return {
    name = "Map",
    page = {
      tick = true,
      tour = { { text = "SHOW THE MAP lays the see-through map over your game. You play through it.",
        note = "Its tab, top left, drags it. Give it a key in Key Bindings, BiS>Keybinds." } },
      title = function()
        local id = O.MapID()
        return id and mapName(id) or "Map"
      end,
      kicker = function() return O.PlaceName() end,
      bar = function() local id, p = O.MapID(), O.PlaceName() return { text = p and p ~= "" and p or id and mapName(id) or "Map" } end,
      boxes = function()
        local x, y = O.Where(O.MapID())
        return { { "X", x and ("%.1f"):format(x * 100) or "-", "gold" }, { "Y", y and ("%.1f"):format(y * 100) or "-", "gold" }, { "GROUP", #O.DeckPeople(), "ink" } }
      end,
      -- (25 Dec 2026, one of each: its switches stood here too; they are behind SETTINGS and on the map's own tab)
      rows = function()
        local out = {}
        for i, p in ipairs(O.DeckPeople()) do
          out[i] = { mark = "+", text = p.name, right = p.right, ink = p.here and "good" or "dim", done = not p.here or nil, tint = p.here and "accent" or nil }
        end
        return out
      end,
      text = function() return #O.DeckPeople() == 0 and "In a group, your people stand here: who is on this map, and where." or nil end,
      say = function()
        if not O.Where(O.MapID()) then return "Your position is hidden here." end
      end,
      big = function()
        local on = showing()
        return { word = on and "HIDE THE MAP" or "SHOW THE MAP", peek = true, fn = function() O.Show(db(), not showing()) end }
      end,
      keys = function()
        local out = { { word = "TO ITS CORNER", peek = true, tip = "The map back at the top left", fn = function() tool.OnSlash(tool, db(), "reset") end } }
        if O.TrailOn(db()) then
          local sure = arm and GetTime() < arm
          out[2] = { word = sure and "SURE?" or "WIPE TRAIL", tip = "Press twice: the dotted trail on this map is gone", fn = function()
            if arm and GetTime() < arm then arm = nil tool.OnSlash(tool, db(), "clear") else arm = GetTime() + SURE end
          end }
        end
        return out
      end,
    },
  }
end
