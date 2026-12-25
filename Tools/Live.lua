-- BiSTools / Tools / Live.lua - what goes on, in the phone's black pill (24 Dec 2026; the kit's DeckLive.lua draws it).
--
-- Arn: "maybe the trip if i close the app but still navigating somewhere" - and yes to the other two, which used to open windows of their own:
--   THE TRIP   the arrow, how far, to what, while its app is not in front of you
--   WHO KILLED YOU   from your death until you stand; a click = that death in the Recap app
--   THE RIDE   while a zeppelin or a boat waits at the dock you stand at: where to, how long
-- Each tool says when (Nav.lua N.Listen, Recap.lua PLAYER_DEAD, Rides.lua RD.Paint); no phone = false, and it does what it did before.
-- And the bare command of a tool: /bist party = its app, again = away (DP.Command).
local _, NS = ...
local DP, R = NS.DeckPages, NS.Registry
local LV = {}
NS.Live = LV
local ARROW = "Interface\\AddOns\\BiSTools\\Media\\NavArrow"

local function deck() local T = rawget(_G, "BiSTheme") return T and T.Deck end
--- The phone's pill, when the phone is on.
local function pill()
  local D = deck()
  return D and D.Live and DP and DP.IsOn() and D or nil
end
local function plain(v) if v == nil or (issecretvalue and issecretvalue(v)) then return nil end return v end
local function dead()
  local ok, v = pcall(UnitIsDeadOrGhost, "player")
  return ok and plain(v) and true or false
end
local function clock(s) s = math.max(0, math.floor(s or 0)) return ("%d:%02d"):format(math.floor(s / 60), s % 60) end

-- THE TRIP ----------------------------------------------------------------------------------------------------------------------------
function LV.TripLook()
  local N = NS.Nav
  local t = N and N.trip
  if not t then return nil end
  if t.state == "here" then                                 -- (said for a moment; the trip itself waits for DONE, or for your walking off)
    local at = plain(GetTime()) or 0
    t.thereAt = t.thereAt or at
    return at - t.thereAt < deck().LIVE.last and { word = "You are there", short = "There", sub = N.Title(), ink = "good" } or nil
  end
  local dock = t.at and t.at.dock
  if dock and t.state == "ride" then return { word = "On board", sub = "to " .. tostring(dock.toName) } end
  if dock and dock.fly and t.state == "dock" then return { word = "Fly", sub = "to " .. tostring(dock.toName), short = "Fly", ink = "gold" } end
  if dock and t.state == "dock" then
    local left, _, sure = N.Ride()
    return { word = left and (sure and "" or "~") .. clock(left) or "Wait here", sub = "to " .. tostring(dock.toName), short = left and clock(left) or "Wait", ink = "gold" }
  end
  local d = N.Left()
  local n = d and math.floor(d + 0.5)
  return { word = n and (BreakUpLargeNumbers and BreakUpLargeNumbers(n) or n) .. " yd" or "No way known", short = not n and "-" or nil, sub = N.Title(), turn = N.Turn, arrow = ARROW }
end
function LV.Trip(on)
  local D = deck()
  if not (D and D.Live) then return false end
  if on then
    if not pill() then return false end
    return D.Live{ id = "trip", order = 20, app = "BiSTools:tool-nav", look = LV.TripLook, tip = function() return (NS.Nav.Title() or "Your trip") .. "\nClick: the Nav app" end }
  end
  return D.LiveDone("trip")
end
--- You got there: said for a moment.
function LV.There(title)
  local D = pill()
  if D then D.LiveDone("trip", { word = "You are there", short = "There", sub = title, ink = "good" }) end
end

-- A GRIEFER IS NEAR (his yes, 25 Dec 2026; it was a card of its own near the top of the screen) ---------------------------------------------
LV.GRIEF_FOR = 20                                            -- s in the pill
function LV.GriefLook()
  local g = LV.grief
  return g and { word = g.key, sub = tostring(g.line):lower(), short = "Griefer", ink = "red" } or nil
end
--- key = who, line = what ("NEARBY", "INVITED YOU"), why = your own note about them.
function LV.Grief(key, line, why)
  local D = pill()
  if not D then return false end                             -- (the alert on the screen and the line in the chat say it either way)
  local g = { key = key, line = line, why = why }
  LV.grief = g
  D.LiveDone("grief")                                        -- (put away the last time: this is another one)
  if C_Timer and C_Timer.After then C_Timer.After(LV.GRIEF_FOR, function() if LV.grief == g then LV.grief = nil D.LiveDone("grief") end end) end
  return D.Live{ id = "grief", order = 25, app = "BiSTools:tool-rivals", look = LV.GriefLook, open = function() DP.OpenGriefer(key) end,
    tip = function() return ((type(why) == "string" and why ~= "") and why or "No note yet") .. "\nClick: what you know about them" end } or false
end

-- WHO KILLED YOU ----------------------------------------------------------------------------------------------------------------------
function LV.DeathLook()
  local N, s = NS.Nav, NS.Recap.last
  if not (s and dead()) or N and N.trip and N.trip.body then return nil end      -- (a trip leads your ghost to its body: that way first)
  local k = s.killer
  local who = k and k.names and k.names[1] and plain(k.title)
  return { word = who or "You died", sub = who and "killed you" or "see what hit you", short = "Recap", ink = "red" }
end
function LV.Death()
  local D = pill()
  if not D then return false end
  D.LiveDone("death")                                        -- (put away the last time: this is another one)
  return D.Live{ id = "death", order = 30, app = "BiSTools:tool-recap", dead = true, look = LV.DeathLook, open = DP.OpenDeath, tip = function() return "Click: what hit you" end } or false
end
function LV.Alive()
  local D = deck()
  if D and D.LiveDone and not dead() then D.LiveDone("death") end
end

-- THE RIDE ----------------------------------------------------------------------------------------------------------------------------
--- `e` = the ride that leaves first, `list` = all that wait here. Asked once a second by RD.Paint.
function LV.Ride(list)
  local D = pill()
  if not (D and list[1]) then return false end
  local first = list[1]
  for _, e in ipairs(list) do if e.sched.left < first.sched.left then first = e end end
  if LV.ride and LV.ride.stop.id ~= first.stop.id then D.LiveDone("ride") end      -- (another one: put away no more)
  local new = not LV.ride or not D.lives.ride
  LV.ride, LV.rides = first, list
  if new or LV.rideId ~= first.stop.id then
    LV.rideId = first.stop.id
    D.Live{ id = "ride", order = 10, app = "BiSTools:rides", look = LV.RideLook, tip = LV.RideTip }
  end
  return true
end
function LV.RideLook()
  local e, lib = LV.ride, NS.Rides.Lib()
  if not (e and lib) then return nil end
  local s = lib:RideSched(e.stop)
  if not (s and s.docked) then return nil end
  local more = #LV.rides > 1 and "  +" .. #LV.rides - 1 or ""
  return { word = tostring(e.stop.toName or e.stop.name), sub = clock(s.left) .. more, short = clock(s.left), ink = "gold" }
end
function LV.RideTip()
  local RD, out = NS.Rides, {}
  local lib = RD.Lib()
  for _, e in ipairs(LV.rides or {}) do
    local s = lib and lib:RideSched(e.stop)
    if s then
      out[#out + 1] = lib:RideLine(e.stop, s)
      local sure = RD.Confidence(s, e.stop)
      if s.by and RD.db.who ~= false then out[#out + 1] = "timed by " .. tostring(s.by) .. (sure and ", " .. sure .. "% sure" or "") end
    end
  end
  out[#out + 1] = "Click: every ride from here"
  return table.concat(out, "\n")
end
function LV.RideOver()
  if not LV.ride then return end
  LV.ride, LV.rides, LV.rideId = nil, nil, nil
  local D = deck()
  if D and D.LiveDone then D.LiveDone("ride") end
end

-- THE BARE COMMAND --------------------------------------------------------------------------------------------------------------------
--- The map stays the map: it lies over the game, the app only has its switches.
LV.OWN = { map = true, deck = true }
--- /bist <tool>, no words after it: its app on the phone; there already = the phone folds. false = no phone, no app: the tool's own way.
function DP.Command(key)
  local D = deck()
  local short = R:Get(key)
  key = short and short.name or key                       -- (/bist proc is /bist processing: the same app, and away again)
  local id = DP.AppId(key)
  local d = id and D and D.defs[id]
  if LV.OWN[key] or not d or d.hidden or not (DP.App[key] or id == "BiSTools:" .. key) then return false end
  local tool = R:Get(key)
  if tool and tool.slashTurnsOn and not R:Enabled(key) then R:SetEnabled(key, true) end
  local f = D.mainSurf and D.surf ~= D.mainSurf and D.mainSurf.frame or D.frame
  if D.page == id and f and f:IsShown() and not (D.Locked and D.Locked()) then D.Toggle() return true end
  return D.Open(id) and true or false
end
