-- BiSTools / Tools / WallShow.lua - THREE LIVING WALLPAPERS (NS.WallShow, 25 Dec 2026). Arn's yes on "Stray windows", word for word what he said yes to:
-- DEPARTURES: the ship with a station board that counts down, the rides nearest you, timed by us or by ForeverTransport. LAST KILL: the last boss
-- you killed stands on your phone in 3D with the time it died; the next kill takes its place. WANTED: your worst rival on a poster; when you get
-- them it is stamped and the next name goes up. The kit draws them (BiSTheme's DeckShow.lua); here is what stands on them.
-- LEAN: nothing runs while the phone is not locked with one of them on it; three events (a boss fight's two ends, a kill by you or your group).
local _, NS = ...
local R = NS.Registry
local V = { PLACES = 5, HERE = 60, NEAR = 1500, LINES = 7, SURE = 50, GOT = 3600, PEEK = 2, RUN = 21600 }      -- s the places are kept; yards that are "here"; yards that are still told;
NS.WallShow = V                                            -- lines on the board; % sure it takes to be told in gold; s a poster stays stamped; s into a boss fight it is looked at; s a run lasts at most

local function plain(v) if v == nil or (issecretvalue and issecretvalue(v)) then return nil end return v end
local function G(n) return rawget(_G, n) end
local function ask(fn, ...) if type(fn) ~= "function" then return nil end local ok, v = pcall(fn, ...) return ok and plain(v) or nil end
local function wall() return ask(G("GetServerTime")) or ask(G("time")) or 0 end
local function now() return ask(G("GetTime")) or 0 end
local function DB() return NS.Walls and NS.Walls.DB() end

-- DEPARTURES -----------------------------------------------------------------------------------------------------------------------------
--- The docks of your own side on this continent, the nearest place first: { { name, far, stops } }. nil = nobody knows where you are.
function V.Places(lib)
  local t, Q = now(), NS.NavFind
  if V.places and t >= V.placesAt and t - V.placesAt < V.PLACES then return V.places or nil end
  V.places, V.placesAt = false, t
  if not (Q and Q.Me()) then return nil end
  local side, by, out = ask(G("UnitFactionGroup"), "player"), {}, {}
  for _, s in ipairs(lib.RIDE_STOPS or {}) do
    local o = lib.ridePartner and lib.ridePartner[s.id]
    local a = o and s.map > 0 and Q.Spot(s.map, s.x / 100, s.y / 100)
    local far = a and (Q.SIDE[s.group] or side) == side and (Q.SIDE[o.group] or side) == side and Q.Far(a)
    if far then
      local p = by[s.name]
      if not p then p = { name = s.name, far = far, stops = {} } by[s.name] = p out[#out + 1] = p end
      p.far = math.min(p.far, far)
      p.stops[#p.stops + 1] = s
    end
  end
  table.sort(out, function(x, y) if x.far ~= y.far then return x.far < y.far end return x.name < y.name end)
  V.places = out
  return out
end
--- The board, now. nil = no ride from here.
function V.Board()
  local RD = NS.Rides
  local lib = RD and RD.Lib()
  local places = lib and V.Places(lib)
  if not places then return nil end
  RD.Theirs()                                              -- (ForeverTransport's clock, if you have it: at most every few seconds)
  local out = {}
  for _, p in ipairs(places) do
    if #out + 2 > V.LINES then break end
    out[#out + 1] = { p.name, p.far <= V.HERE and "here" or p.far < V.NEAR and math.floor(p.far + 0.5) .. " yd" or nil, "dim", head = true }
    for _, s in ipairs(p.stops) do
      if #out >= V.LINES then break end
      local c = lib:RideSched(s)
      local sure = c and (RD.Confidence(c, s) or 0) >= V.SURE
      if not c then out[#out + 1] = { s.toName, "not timed yet", "dim" }
      elseif c.docked then out[#out + 1] = { s.toName, "leaves in " .. lib.RideClock(c.left), sure and "good" or "dim" }
      else out[#out + 1] = { s.toName, (sure and "" or "about ") .. lib.RideClock(c.left), sure and "gold" or "dim" } end
    end
  end
  return #out > 0 and out or nil
end

-- THE LAST KILL ----------------------------------------------------------------------------------------------------------------------------
-- Where he stands: one of the paintings we have with nobody in it, by the dungeon he died in; its colours and its glass go along.
V.SCENE = "warlock"
V.SCENES = { [230] = "rag", [409] = "rag", [229] = "rag", [249] = "rag", [389] = "rag", [469] = "rag", [36] = "mine", [47] = "mine", [70] = "mine", [90] = "mine", [2998] = "mine",
  [3065] = "mine", [43] = "priest", [109] = "priest", [309] = "priest", [349] = "priest", [429] = "priest", [2832] = "priest", [3001] = "priest", [48] = "epic", [531] = "epic",
  [2959] = "epic", [2970] = "epic", [2784] = "heal", [2789] = "heal" }
--- What is kept of YOUR kills: { kill = the last one, kills = how often each }. (26 Dec 2026, Arn: "on an alt it shows a kill by another alt": it was one book for
--- the whole account.) nil = the client does not say who you are.
function V.Mine(make)
  local db, me = DB(), ask(G("UnitGUID"), "player")
  if not (db and type(me) == "string") then return nil end
  db.by = type(db.by) == "table" and db.by or {}
  if make and type(db.by[me]) ~= "table" then db.by[me] = {} end
  return type(db.by[me]) == "table" and db.by[me] or nil
end
function V.Kill() local m = V.Mine() return m and type(m.kill) == "table" and m.kill or nil end
--- The one kill of the old book had no name on it. Nova Instance Tracker (read, never written) knows who was in that dungeon then: yours = it is yours again.
function V.Adopt()
  local db, nit, P = DB(), G("NITdatabase"), NS.PvP
  local k, me = db and db.kill, P and P.Letters(P.Me())
  if type(k) ~= "table" or not me or type(nit) ~= "table" or type(nit.global) ~= "table" then return false end
  for _, realm in pairs(nit.global) do
    for _, g in ipairs(type(realm) == "table" and type(realm.instances) == "table" and realm.instances or {}) do
      local from, to = tonumber(g.enteredTime), tonumber(g.leftTime) or 0
      if from and to < from then to = from + V.RUN end      -- (still inside when it was written down)
      if from and tonumber(g.instanceID) == k.map and from <= k.at and k.at <= to and P.Letters(g.playerName) == me then
        local m = V.Mine(true)
        if not m then return false end
        if not m.kill then m.kill, m.kills = k, { [k.id] = k.n } end
        db.kill, db.kills = nil, nil
        return true
      end
    end
  end
  return false
end
function V.Scene() local k = V.Kill() return V.SCENES[k and k.map or 0] or V.SCENE end
local function model()
  if V.eye == nil then
    V.eye = ask(CreateFrame, "PlayerModel", nil, UIParent) or false
    if V.eye then V.eye:SetSize(8, 8) V.eye:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 0, 0) V.eye:SetAlpha(0) if V.eye.EnableMouse then V.eye:EnableMouse(false) end end
  end
  return V.eye or nil
end
local function number(m) local d = m and ask(m.GetDisplayInfo, m) return type(d) == "number" and d > 0 and d or nil end
--- Two seconds into the fight: what he looks like, from the boss himself. A client that will not say it leaves it to the book (V.Display).
-- Who the boss is: Forever's raids name no "boss1" (Onyxia and Kathris, 29 Dec 2026): then whoever you, your target or a name plate shows
-- that the client itself calls a boss.
function V.BossUnit()
  local is, class = G("UnitExists"), G("UnitClassification")
  if ask(is, "boss1") == true then return "boss1" end
  local function boss(u) return ask(is, u) == true and ask(class, u) == "worldboss" end
  if boss("target") then return "target" end
  if boss("targettarget") then return "targettarget" end
  for i = 1, 40 do if boss("nameplate" .. i) then return "nameplate" .. i end end
end
-- Forever's own raid bosses: the fight -> how he looks. The fight has a longer name than the creature ("Kathris the Haunted" is "Kathris"),
-- so no name finds him. Read from the client's own creature cache, 29 Dec 2026.
V.LOOKS = {
  [1084] = 8570, [3337] = 136071, [3338] = 140148, [3343] = 136167, [3345] = 138177, [3346] = 136184, [3348] = 137726, [3483] = 144287,
  [3484] = 144670, [3486] = 145087, [3487] = 142070, [3489] = 144154, [3490] = 142071, [3491] = 141938,
}
function V.Peek()
  local f = V.fight
  local u = f and V.BossUnit()
  local m = u and model()
  if not m then return end
  m:Show()
  ask(m.SetUnit, m, u)
  f.display = number(m)
  m:Hide()
end
--- His looks as a number: seen in the fight, else the Codex's book, else what the client says of that creature. Asked when the phone is locked.
function V.Display(k)
  if k.display then return k.display end
  local BF = NS.Bosses
  local npc, d
  if BF then local ok, a, b = pcall(BF.NpcOf, { id = k.id, name = k.name }) if ok then npc, d = plain(a), plain(b) end end
  d = d or V.LOOKS[k.id]
  if not d and npc then
    local m = model()
    if m then m:Show() ask(m.SetCreature, m, npc) d = number(m) m:Hide() end
  end
  if type(d) == "number" then k.display = d end
  return k.display
end
local NTH = { "first kill", "second kill", "third kill" }
function V.KillShow(fresh)
  local k = V.Kill()
  if not k then return { name = "Nobody yet", line = "your next boss stands here" } end      -- (earned by another of your characters)
  if fresh then V.Display(k) end
  local day = ask(date, "%d %b", k.at) ~= ask(date, "%d %b", wall()) and (ask(date, "%d %b, ", k.at) or ""):gsub("^0", "") or ""
  return { stand = k.display and { display = k.display } or nil, name = k.name, line = "down " .. day .. (ask(date, "%H:%M", k.at) or "") .. ", " .. (NTH[k.n] or k.n .. " kills") }
end
function V.Start(id) V.fight = { id = plain(id) } if C_Timer and C_Timer.After then C_Timer.After(V.PEEK, function() pcall(V.Peek) end) end end
function V.End(id, name, won)
  id, name, won = plain(id), plain(name), plain(won)
  local f, m = V.fight, V.Mine(true)
  V.fight = nil
  if not (m and (won == 1 or won == true) and type(id) == "number" and type(name) == "string" and name ~= "") then return false end
  m.kills = type(m.kills) == "table" and m.kills or {}
  m.kills[id] = (tonumber(m.kills[id]) or 0) + 1
  local ok, _, _, _, _, _, _, _, map = pcall(G("GetInstanceInfo") or function() end)
  m.kill = { id = id, name = name, at = wall(), n = m.kills[id], map = ok and plain(map) or nil, display = f and f.id == id and f.display or nil }
  if NS.Walls.on then NS.Walls.LastKill() NS.Walls.Soon() end
  return true
end

-- WANTED -----------------------------------------------------------------------------------------------------------------------------------
local function rivals() local RC = NS.Recap return RC and RC.Rivals(RC.DB()) or {} end
--- How often they killed you since you last got them.
function V.Owed(r) return math.max(0, (tonumber(r.kills) or 0) - (tonumber(r.paid) or 0)) end
--- The worst of them: name, what is kept about them. The one you just got stays up for a while, stamped (third answer).
function V.Worst()
  local best, who, got, gone
  local t = wall()
  for name, r in pairs(rivals()) do
    if type(r) == "table" then
      if type(r.got) == "number" and t - r.got < V.GOT and V.Owed(r) == 0 and (not got or r.got > got.got) then gone, got = name, r end
      local n = V.Owed(r)
      if n > 0 and (not best or n > V.Owed(best) or n == V.Owed(best) and name < who) then who, best = name, r end
    end
  end
  if got then return gone, got, true end
  return who, best, false
end
function V.Times(n) return n == 1 and "once" or n == 2 and "twice" or n .. " times" end
function V.Poster()
  local name, r, got = V.Worst()
  if not name then return { word = "WANTED", name = "Nobody", line = "all quiet", icon = "Interface\\Icons\\INV_Misc_QuestionMark" } end
  local F = NS.Faces
  if not r.look and type(r.guid) == "string" and F then r.look = F.Look(r.guid) end
  local class = type(r.class) == "string" and r.class:lower() or nil
  return { word = "WANTED", name = name, display = r.look and F and F.Display(r.look) or nil, icon = class and "Interface\\Icons\\ClassIcon_" .. class or "Interface\\Icons\\INV_Misc_QuestionMark",
    line = got and "settled " .. (ask(date, "%H:%M", r.got) or "") or "killed you " .. V.Times(V.Owed(r)), stamp = got and "GOT THEM" or nil }
end
--- You got them: the poster is stamped, what they did is paid. Your own press (Rivals), or the game saying it.
function V.Got(name)
  local r = rivals()[name]
  if type(r) ~= "table" or V.Owed(r) == 0 then return false end
  r.paid, r.got = tonumber(r.kills) or 0, wall()
  return true
end
--- The game's word for a kill comes as two GUIDs or as the one who died (TargetFarming.lua has the story); a hidden one says nothing.
function V.Died(a1, a2)
  a1, a2 = plain(a1), plain(a2)
  if type(a1) ~= "string" then return false end
  local guid = a2
  if a1:find("-", 1, true) then if not NS.Farm.OwnGUID(a1) then return false end
  else guid = ask(G("UnitGUID"), a1) end
  if type(guid) ~= "string" or not guid:find("^Player%-") then return false end
  for name, r in pairs(rivals()) do if type(r) == "table" and r.guid == guid then return V.Got(name) end end
  return false
end

V.RULES = {
  departures = { how = "One ride on a zeppelin or boat", got = function() return NS.Walls.RULES.ship.got() end, sign = "Interface\\Icons\\INV_Misc_PocketWatch_01",
    show = function() local b = V.Board() return b and { board = b } or nil end },
  lastkill = { how = "Kill a dungeon or raid boss", got = function() return V.Kill() ~= nil end, sign = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_8", show = V.KillShow },
  wanted = { how = "Be killed by one of your rivals", got = function() for _, r in pairs(rivals()) do if type(r) == "table" and (tonumber(r.kills) or 0) > 0 then return true end end return false end,
    sign = "Interface\\Icons\\INV_Scroll_03", show = function() return { poster = V.Poster() } end },
}

V.ev = CreateFrame("Frame")
for _, e in ipairs({ "ENCOUNTER_START", "ENCOUNTER_END", "PARTY_KILL", "PLAYER_ENTERING_WORLD" }) do pcall(V.ev.RegisterEvent, V.ev, e) end
V.ev:SetScript("OnEvent", function(_, e, a1, a2, _, _, a5)
  if not NS.DB() then return end
  if e == "PLAYER_ENTERING_WORLD" then
    V.ev:UnregisterEvent(e)
    if V.Adopt() and NS.Walls.on then NS.Walls.LastKill() end
  elseif e == "ENCOUNTER_START" then V.Start(a1)
  elseif e == "ENCOUNTER_END" then V.End(a1, a2, a5)
  elseif e == "PARTY_KILL" and R:Enabled("rivals") then V.Died(a1, a2) end
end)
