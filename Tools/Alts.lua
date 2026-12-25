-- BiSTools / Tools / Alts.lua - MAIN & ALTS (14 Nov 2026), `/bist alts`.
--
-- Arn, 14 Nov 2026: "make chainheal ryangosling my main character and all interface changes propagate to all the other
-- characters like the name plates and all that on top of the keybinds" - then the shape: "an interface in the addon /
-- Select main / Select alt mains don't override / Select what main sends to alts that allow override". Of three
-- sketches (https://claude.ai/artifact/RBL13YL8ENtUdAsQdgiycU) he picked A: one list, a tag per character, the switches
-- on the right.
--
-- THE PAGE ONLY PICKS. The game cannot write another character's files, so the copying is done on Arn's PC by the
-- companion (`_bisdev/forever/main-sync.ps1`, in the "BiS aura sync" task) while WoW is closed. This file's whole
-- contract with it is the second SavedVariable, `BiSToolsAlts` (account-wide, its own block in BiSTools.lua so the
-- companion rewrites that block and nothing else):
--   v = 1, stamp = GetServerTime() when the picks last changed, main = whole name ("Name Surname" on Forever),
--   keep = { [name] = true } (KEEP MINE: never touched), sends = { settings, editmode, chat, spots, addons = bool },
--   roster = { [name] = { class, level, seen } } (each character signs itself in at login),
--   copied = { at, to, names } (written by the companion after a copy).
--   EACH PICK BY ITS OWN TIME (14 Nov, the first live run: a click on an account that had not seen the main yet wiped
--   him): mainAt (the main set or cleared), keepAt = { [name] = time } (KEEP MINE on or off), sendsAt (a switch).
--   The companion merges by these, one pick at a time; `stamp` stays as the newest of them.
-- Everyone in the roster who is not the main and not kept GETS COPIES. The companion merges both accounts' blocks
-- (newest picks, every character), so after WoW has been closed once each account's window lists every character.
--
-- WHAT IT COSTS: one small write at login (and on a level up). No ticker. Its page is Tools/Apps/Alts.lua; the old window went on 25 Dec 2026.
local _, NS = ...
local R = NS.Registry
local A = {}
NS.Alts = A

A.SENDS = {
  { key = "settings", label = "Nameplates & game settings", sub = "plates, soft target, bars" },
  { key = "editmode", label = "Edit Mode layout",           sub = "this character's own" },
  { key = "chat",     label = "Chat windows",               sub = "tabs and channels" },
  { key = "spots",    label = "Addon window spots",         sub = "where addon frames sit" },
  { key = "addons",   label = "Addons switched on",         sub = "the AddOns list" },
}
A.DEFAULT_SENDS = { settings = true, editmode = true, chat = true, spots = true, addons = false }
A.ROLE_WORD = { main = "MAIN", keep = "KEEP MINE", gets = "GETS COPIES" }
A.ROLE_SHORT = { main = "MAIN", keep = "KEEP", gets = "COPIES" }      -- (beside a name: the boxes' own words)
A.SEEN_EVERY = 86400           -- a character's "seen" time is written once a day at most (A.SignIn)

local function plain(v)
  if v == nil then return nil end
  if issecretvalue and issecretvalue(v) then return nil end
  return v
end
local function ask(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a, b = pcall(fn, ...)
  if not ok then return nil end
  return plain(a), plain(b)
end
local function now()
  return ask(rawget(_G, "GetServerTime")) or ask(rawget(_G, "time")) or 0
end

--- The save, made whole: every key there, whatever an older (or empty) block held.
function A.Data()
  local d = rawget(_G, "BiSToolsAlts")
  if NS.visit then NS.visit.alts = NS.visit.alts or {} d = NS.visit.alts end      -- ("/bist new": a new player has none)
  if type(d) ~= "table" then d = {} _G.BiSToolsAlts = d end
  d.v = 1
  if type(d.keep) ~= "table" then d.keep = {} end
  if type(d.roster) ~= "table" then d.roster = {} end
  if type(d.sends) ~= "table" then d.sends = {} end
  if type(d.keepAt) ~= "table" then d.keepAt = {} end
  for k, v in pairs(A.DEFAULT_SENDS) do if d.sends[k] == nil then d.sends[k] = v end end
  if type(d.main) ~= "string" then d.main = nil end
  return d
end

--- This character's whole name ("Chainheal Ryangosling" - UnitName is the first name only on Forever).
function A.Me()
  local name = ask(rawget(_G, "GetUnitName"), "player", false) or ask(rawget(_G, "UnitName"), "player")
  return type(name) == "string" and name ~= "" and name or nil
end

--- THE ROSTER: this character signs itself in (class, level, when). Always, the tool on or off - it is one line in the
--- save, and a list that only fills while a switch is on would miss the alts logged in before it was turned on.
function A.SignIn()
  local me = A.Me()
  if not me then return nil end
  local d = A.Data()
  local _, class = ask(rawget(_G, "UnitClass"), "player")
  local e = d.roster[me] or {}
  local level = ask(rawget(_G, "UnitLevel"), "player") or e.level
  class = type(class) == "string" and class or e.class
  -- QUIET UNLESS SOMETHING CHANGED (the companion rewrites the block, with a backup, whenever its content differs): the
  -- time is written for a new character, a new level or class, and otherwise once a day at most
  local t = now()
  if not e.seen or e.level ~= level or e.class ~= class or t - (tonumber(e.seen) or 0) >= A.SEEN_EVERY then e.seen = t end
  e.class, e.level = class, level
  d.roster[me] = e
  return me
end

function A.Role(name, d)
  d = d or A.Data()
  if d.main and name == d.main then return "main" end
  if d.keep[name] then return "keep" end
  return "gets"
end

--- Give a character a role. One main only: a new main turns the old one into GETS COPIES. Every pick is stamped, so the
--- companion knows which account's picks are newest.
function A.SetRole(name, role, d)
  d = d or A.Data()
  if not (name and A.ROLE_WORD[role]) then return nil end
  local t = now()
  local wasMain, wasKeep = d.main, d.keep[name] and true or false
  if role == "main" then
    d.main = name
    d.keep[name] = nil
  elseif role == "keep" then
    if d.main == name then d.main = nil end
    d.keep[name] = true
  else
    if d.main == name then d.main = nil end
    d.keep[name] = nil
  end
  if d.main ~= wasMain then d.mainAt = t end
  if (d.keep[name] and true or false) ~= wasKeep then d.keepAt[name] = t end
  d.stamp = t
  return role
end

function A.SetSend(key, on)
  local d = A.Data()
  if A.DEFAULT_SENDS[key] == nil then return nil end
  d.sends[key] = on and true or false
  d.stamp = now()
  d.sendsAt = d.stamp
  return d.sends[key]
end

--- The list, in order: the main first, then KEEP MINE, then the rest; highest level first within each, then by name.
function A.List(d)
  d = d or A.Data()
  local out = {}
  for name, e in pairs(d.roster) do
    if type(name) == "string" and type(e) == "table" then
      out[#out + 1] = { name = name, class = e.class, level = tonumber(e.level) or 0, role = A.Role(name, d) }
    end
  end
  local rank = { main = 1, keep = 2, gets = 3 }
  table.sort(out, function(a, b)
    if rank[a.role] ~= rank[b.role] then return rank[a.role] < rank[b.role] end
    if a.level ~= b.level then return a.level > b.level end
    return a.name < b.name
  end)
  return out
end

--- The foot's words: the last copy, or what happens next.
function A.Status(d)
  d = d or A.Data()
  if not d.main then return "Pick your main: click it in the list, then MAIN." end
  local c = d.copied
  local gets = 0
  for _, e in ipairs(A.List(d)) do if e.role == "gets" then gets = gets + 1 end end
  local when = ""
  if type(c) == "table" and tonumber(c.at) then
    local df = rawget(_G, "date")
    when = ("   last copy: %s, to %d"):format(df and df("%d %b %H:%M", c.at) or tostring(c.at), tonumber(c.to) or 0)
  end
  return ("Copies to %d character%s when WoW closes.%s"):format(gets, gets == 1 and "" or "s", when)
end

-- the sign-in: at login and on a level up, whatever the switch says (A.SignIn's note)
do
  local ev = CreateFrame("Frame")
  ev:RegisterEvent("PLAYER_LOGIN")
  ev:RegisterEvent("PLAYER_LEVEL_UP")
  ev:SetScript("OnEvent", function() A.SignIn() end)
  A.events = ev
end

R:Register({
  name = "alts",
  desc = "pick your main; when WoW closes your alts take its nameplates, layout and chat",
  usage = "/bist alts",
  slashWhenOff = true, slashTurnsOn = true,
  defaultOff = true,          -- new after 1.0: an existing save starts it off too (the codex rule)
  defaults = {},
  OnSlash = function()
    if not R:Enabled("alts") then R:SetEnabled("alts", true) end
    if not (NS.DeckPages and NS.DeckPages.IsOn()) then return NS.NeedPhone("main & alts") end
    NS.Print("alts: %s", A.Status())
  end,
})
