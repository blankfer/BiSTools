-- BiSTools / Tools / Status.lua - HOW SOMEBODY IS, FOR MESSAGES (NS.Status, 23 Dec 2026): in a fight, away, busy, dead, offline, and where.
--
-- Arn, 23 Dec: "addon to addon can the addon tell my addon that he is in combat and it shows a busy sign , afk offline and all that other
-- stuff" - "maybe a location line".
--
--   from their phone:  1S<code>:<place>  code f online, c in a fight, a away, b busy, d dead; place m<map id> / i<instance id> / nothing.
--                      Numbers, not names: each reads it in the language of their own game.   1Q = how are you? (the conversation was opened)
--   from the game:     the friends list, the guild list and Battle.net know online / away / busy and the zone, phone or not.
-- WHO HEARS HOW I AM: only somebody with the phone I am writing with (the last St.NEAR s, St.MOST of them), or who opened our conversation.
-- WHERE I AM only goes to friends, my guild and my group (his switch: everybody / nobody). Never to somebody I have no conversation with.
-- A BOSS FIGHT: "in a fight" goes out as it begins; while chat is locked nothing is sent, the rest goes after it.
-- An addon line to somebody offline makes the game print "No player named ..." in the chat: 1Q is only sent to somebody who is there.
-- LEAN: a few rare events, only while Messages is on. No ticker; the lists are read at most every St.LOOK s, and only when a page asks.
local _, NS = ...
local M = NS.Messages
local St = { theirs = {}, told = {}, asks = {}, asked = {}, bn = {} }
NS.Status = St

St.NEAR, St.MOST = 900, 5
St.FRESH = 900               -- s: what their phone said is believed for so long
St.HEARD = 120               -- s: somebody who just wrote is not offline, whatever a list says
St.GAP = 5                   -- s between two lines to one person; the last word always goes
St.SETTLE = 1                -- s: a new zone, a flag: told once it stands
St.LOOK, St.ROSTER = 10, 30  -- s: the lists are read again; the guild's is asked for anew
St.IS = { f = { "online", "Online", "good" }, c = { "fight", "In a fight", "red" }, a = { "away", "Away", "gold" }, b = { "busy", "Busy", "red" }, d = { "dead", "Dead", "dim" }, o = { "offline", "Offline", "dim" } }

local function plain(v) if v == nil or (issecretvalue and issecretvalue(v)) then return nil end return v end
local function G(n) return rawget(_G, n) end
local function ask(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a, b = pcall(fn, ...)
  if ok then return plain(a), plain(b) end
end
local function now() return ask(G("GetTime")) or 0 end
local function wall() return tonumber((ask(G("GetServerTime")))) or 0 end
local function after(s, fn) local C = G("C_Timer") if C and C.After then C.After(s, fn) return true end end
local function word(s) return type(s) == "string" and s ~= "" and s or nil end

--- A unit's whole name. On Forever UnitName is the FIRST name only (the surname stands where the realm was): never compare that.
function St.UnitName(u) return word(ask(G("GetUnitName"), u, false)) or word(ask(G("UnitName"), u)) end

---------------------------------------------------------------------------------------------------------------------------------
-- ME
---------------------------------------------------------------------------------------------------------------------------------
function St.Me()
  if ask(G("UnitIsDeadOrGhost"), "player") then return "d" end
  if St.fight then return "c" end
  return ask(G("UnitIsDND"), "player") and "b" or ask(G("UnitIsAFK"), "player") and "a" or "f"
end
local function here()                                      -- (kind, instance id)
  local fn = G("GetInstanceInfo")
  if type(fn) ~= "function" then return nil end
  local ok, _, kind, _, _, _, _, _, id = pcall(fn)
  if ok then return plain(kind), tonumber(plain(id)) end
end
function St.Here()
  local kind, id = here()
  if kind and kind ~= "none" and id then return "i" .. id end
  local C = G("C_Map")
  local map = tonumber((ask(C and C.GetBestMapForUnit, "player")))
  return map and "m" .. map or ""
end
--- A place by its number, in this game's language.
function St.Place(s)
  local kind, id = tostring(s or ""):match("^([mi])(%d+)$")
  id = tonumber(id)
  if not id then return nil end
  if kind == "m" then
    local C = G("C_Map")
    local i = ask(C and C.GetMapInfo, id)
    return type(i) == "table" and word(plain(i.name)) or nil
  end
  local name = word(ask(G("GetRealZoneText"), id))
  local _, mine = here()
  -- (a client that does not know the number says where I am: that is not where they are)
  if name and mine ~= id and name == ask(G("GetRealZoneText")) then name = nil end
  return name or "a dungeon"
end

---------------------------------------------------------------------------------------------------------------------------------
-- THE GAME'S OWN LISTS
---------------------------------------------------------------------------------------------------------------------------------
--- key -> { on, code, place }: friends and guild.
function St.Lists()
  local t = now()
  if St.list and t - St.listAt < St.LOOK then return St.list end
  local out, n = {}, 0
  if ask(G("IsInGuild")) then
    if t - (St.rosterAt or -99) >= St.ROSTER then
      St.rosterAt = t
      local C = G("C_GuildInfo")
      ask(C and C.GuildRoster or G("GuildRoster"))
    end
    n = tonumber((ask(G("GetNumGuildMembers")))) or 0
    for i = 1, n do
      local ok, name, _, _, _, _, zone, _, _, on, flag, _, _, _, _, _, _, guid = pcall(G("GetGuildRosterInfo"), i)
      name = ok and plain(name)
      if type(name) == "string" then
        flag = plain(flag)
        out[M.Key(name)] = { on = plain(on) and true or false, code = flag == 1 and "a" or flag == 2 and "b" or "f", place = word(plain(zone)), guid = plain(guid) }
      end
    end
  end
  local F = G("C_FriendList")
  for i = 1, F and tonumber((ask(F.GetNumFriends))) or 0 do
    local f = ask(F.GetFriendInfoByIndex, i)
    local name = type(f) == "table" and plain(f.name)
    if type(name) == "string" then
      out[M.Key(name)] = { on = plain(f.connected) and true or false, code = plain(f.dnd) and "b" or plain(f.afk) and "a" or "f", place = word(plain(f.area)), guid = plain(f.guid) }
    end
  end
  St.list, St.listAt = out, t
  return out
end
local function battle(key, p)
  local was, t = St.bn[key], now()
  if was and t - was.at < St.LOOK then return was.code, was.place end
  was = { at = t }
  St.bn[key] = was
  local B = G("C_BattleNet")
  local id = M.BNid(p.tag, p.bn)
  local a = id and ask(B.GetAccountInfoByID, id)
  local g = type(a) == "table" and plain(a.gameAccountInfo)
  if type(g) == "table" and plain(g.isOnline) ~= nil then
    if not plain(g.isOnline) then was.code = "o"
    else
      was.code = (plain(a.isDND) or plain(g.isGameBusy)) and "b" or (plain(a.isAFK) or plain(g.isGameAFK)) and "a" or "f"
      was.guid = plain(g.playerGuid)                       -- (in WoW: who they play now)
      was.place = word(plain(g.areaName)) or word(plain(g.richPresence))
    end
  end
  return was.code, was.place
end
function St.Group(key)                                      -- (in my group now? Link.lua and Call.lua ask it too)
  for _, u in ipairs({ "party", "raid" }) do
    for i = 1, u == "party" and 4 or 40 do
      local n = St.UnitName(u .. i)
      if not n then break end
      if M.Key(n) == key then return true end
    end
  end
  return false
end
--- May they know where I am?
function St.Trusts(key)
  local to = M.DB().where
  if to == "no" then return false end
  return to == "all" or St.Lists()[key] ~= nil or St.Group(key)
end

---------------------------------------------------------------------------------------------------------------------------------
-- TELLING
---------------------------------------------------------------------------------------------------------------------------------
--- One person hears how I am, if it is news to them.
function St.Tell(key)
  local p = M.Person(key)
  if M.DB().how == false or not (p and p.blue) or p.tag or p.test then return false end
  local t, T0 = St.told[key], now()
  if not t then t = { at = -99 } St.told[key] = t end
  if T0 - t.at < St.GAP then
    if not t.wait then t.wait = after(St.GAP, function() t.wait = nil St.Tell(key) end) end
    return false
  end
  local words = St.Me() .. ":" .. (St.Trusts(key) and St.Here() or "")
  if words == t.words or not M.Small(p.name, "1S" .. words) then return false end
  t.words, t.at = words, T0
  return true
end
function St.Near()
  local out, t = {}, wall()
  for _, e in ipairs(M.List()) do
    local p = e.p
    if p.blue and not p.tag and not p.test and #out < St.MOST and math.min(t - (p.at or 0), now() - (St.asks[e.key] or -St.NEAR)) < St.NEAR then out[#out + 1] = e.key end
  end
  return out
end
function St.TellAll() for _, key in ipairs(St.Near()) do St.Tell(key) end end
--- The conversation was opened: how are they? Only somebody who is there is asked.
function St.Ask(key)
  local p, t = M.Person(key), now()
  if not (p and p.blue) or p.tag or p.test or t - (St.asked[key] or -99) < St.ROSTER then return false end
  local l = St.Lists()[key]
  if not (l and l.on or St.Heard(key, p) < St.NEAR) then return false end
  St.asked[key] = t
  return M.Small(p.name, "1Q")
end
--- s since they were last heard: a line of theirs, or their phone.
function St.Heard(key, p)
  local s = St.theirs[key] and now() - St.theirs[key].at or math.huge
  for i = #p.lines, 1, -1 do if not p.lines[i].me then return math.min(s, wall() - (p.lines[i].t or 0)) end end
  return s
end
--- 1S / 1Q from another phone (Messages has counted it and knows them).
function St.Hear(kind, key, rest)
  if kind == "Q" then
    St.asks[key] = now()
    if St.told[key] then St.told[key].words = nil end      -- (they ask: said again even when it is the same)
    St.Tell(key)
  else
    local code, place = rest:match("^(%l):([mi]?%d*)$")
    if code and code ~= "o" and St.IS[code] then St.theirs[key] = { code = code, place = place, at = now() } end
  end
end

---------------------------------------------------------------------------------------------------------------------------------
-- WHAT THE PAGE SAYS
---------------------------------------------------------------------------------------------------------------------------------
--- One person: their code (St.IS) and the place's name; nil = nobody knows.
function St.Of(key, p)
  if p.tag then return battle(key, p) end
  local t, l = St.theirs[key], not p.test and St.Lists()[key] or nil
  if p.off or l and not l.on and St.Heard(key, p) > St.HEARD then return "o" end
  if t and now() - t.at < St.FRESH then return t.code, St.Place(t.place) or l and l.place end
  if l and l.on then return l.code, l.place end
  if p.away then return p.away:find("^Busy") and "b" or "a" end
end
--- "In a fight, Tirisfal Glades" and its colour.
function St.Line(key, p)
  local code, place = St.Of(key, p)
  if not code then return nil end
  return St.IS[code][2] .. (place and ", " .. place or ""), St.IS[code][3]
end

---------------------------------------------------------------------------------------------------------------------------------
St.EVENTS = { "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST", "ZONE_CHANGED_NEW_AREA", "PLAYER_ENTERING_WORLD" }
function St.OnEvent(event)
  if event == "PLAYER_REGEN_DISABLED" then St.fight = true return St.TellAll() end      -- (now: a boss locks the chat a moment later)
  if event == "PLAYER_REGEN_ENABLED" then St.fight = false end
  if not St.soon then St.soon = after(St.SETTLE, function() St.soon = nil St.TellAll() end) end
end
function St.Listen(on)
  if not St.ev then
    St.ev = CreateFrame("Frame")
    St.ev:SetScript("OnEvent", function(_, event) St.OnEvent(event) end)
  end
  St.fight = ask(G("InCombatLockdown")) == true
  for _, e in ipairs(St.EVENTS) do pcall(on and St.ev.RegisterEvent or St.ev.UnregisterEvent, St.ev, e) end
  if on then pcall(St.ev.RegisterUnitEvent, St.ev, "PLAYER_FLAGS_CHANGED", "player") else pcall(St.ev.UnregisterEvent, St.ev, "PLAYER_FLAGS_CHANGED") end
end
