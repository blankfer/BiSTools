-- BiSTools / Tools / FarmArrow.lua
-- ONE ARROW TO THE SPAWN MOST LIKELY UP NEXT (6 Oct 2026).
--
-- Arn, looking at a Spawns window seventeen zones long: "this old window is getting out of hand,
-- i think the minimap function is easier to read ... how about we work on an arrow like the spawn
-- window that directs us to the mark that ... might spawn soon, after a few kills it'll know this
-- marker is spawning every x minutes."
--
-- It already knows: every spot learns its respawn from the gaps between kills there (FarmSpots'
-- `learn`, the median of the gaps). The arrow reads the same order the window sorts by
-- (S.Describe's key): what is UP first, then what is due SOONEST, then - where no respawn is known
-- yet - the one killed LONGEST ago. A tie goes to the nearer spot. Only spots on the map you are
-- on: a bearing across two maps is not a thing the client can give.
--
-- It was a row of the Spawns window, then a big arrow floating on its own; since 25 Dec 2026 it is what the Farm app says as a BAR
-- (POP OUT > Bar; Arn, of the things on his screen: "some can go in pop out small"): the arrow, the mark, the mob, yards and timer,
-- and TARGET. `/bist farm arrow` puts that bar out and back. The kit turns the arrow (BiSTheme's DeckPins.lua, D.BarPic).
local _, NS = ...
local F = NS.Farm
local S = F and F.Spots
local T = NS.T

local A = {}
F.Arrow = A

--- The spot most likely up next, on this map: spot, its timer text, colour, yards, its mark.
function A.Next(db)
  local mob = S and S.Shown(db)
  local list = mob and db.spots and db.spots[mob]
  if not list then return nil end
  local map, px, py = S.Here()
  if not map then return nil end
  local now = time()
  local best, bestKey, bestD, bestText, bestColour, bestMark
  local function consider(sp, parent)
    local spMap = sp.map or (parent and parent.map)
    if spMap ~= map or type(sp.x) ~= "number" or type(sp.y) ~= "number" then return end
    local text, colour, key = S.Describe(sp, now)
    local d = S.Yards(map, px, py, sp.x, sp.y)
    if not bestKey or key < bestKey or (key == bestKey and d < bestD) then
      best, bestKey, bestD, bestText, bestColour = sp, key, d, text, colour
      bestMark = sp.mark or (parent and parent.mark)
    end
  end
  for _, z in ipairs(list) do
    if z.subs and #z.subs > 0 then
      for _, sb in ipairs(z.subs) do consider(sb, z) end
    else
      consider(z, nil)
    end
  end
  if not best then return nil end
  return best, bestText, bestColour, bestD, bestMark, px, py
end

A.ID = "BiSTools:farm"
--- Toward the spot picked last: one position read (the kit asks 20 times a second, the picking is once a second).
function A.Turn()
  local sp = A.current
  if not sp then return nil end
  local map, px, py = S.Here()
  if map ~= A.map then return nil end
  return S.Bearing(px, py, sp.x, sp.y)
end
--- What the bar says, nil = nothing is farmed (then the app's card or page speaks).
function A.Bar()
  local db = NS.DeckPages.FarmDB()
  if not (db and db.active and NS.Registry:Enabled("farm")) then A.current = nil return nil end
  local D = BiSTheme and BiSTheme.Deck
  local b = { text = db.active, button = not (D and D.fight) and NS.DeckPages.FarmTarget() }      -- (a macro cannot be pressed on the phone in a fight)
  local sp, text, colour, d, mark = A.Next(db)
  A.current, A.map = sp, sp and S.Here() or nil
  if not sp then
    b.right = "no spot here yet"
    return b
  end
  b.right, b.ink = ("%s, %d yd"):format(text, d or 0), colour == "muted" and "ink2" or colour
  b.turn, b.arrow = A.Turn, "Interface\\AddOns\\BiSTools\\Media\\NavArrow"
  mark = tonumber(mark)
  if mark and mark >= 1 and mark <= 8 and NS.Bosses then b.pic, b.coords = NS.Bosses.MARK_ICON .. mark, { 0, 1, 0, 1 } end
  return b
end

local function kit() local D = BiSTheme and BiSTheme.Deck return D and D.WinOut and D.KindOf and not D.Store().off and D or nil end
--- /bist farm arrow [on|off]: the Farm app out as a bar, and back. Answers how it is now; nil = the phone cannot (off, or a fight).
function A.Set(_, want)
  local D = kit()
  if not D or D.fight or not D.WinCan(A.ID) then return nil end
  local on = D.IsOut(A.ID) and D.KindOf(A.ID) == "bar"
  if want == nil then want = not on end
  if want == on then return on end
  if not want then D.WinClose(A.ID) return false end
  D.WinOut(A.ID, nil, "bar")
  return true
end
--- Who had the floating arrow on keeps it, as the bar, where it stood (once; `db.arrow` is not used any more).
A.MOVE = 3
function A.Move(db)
  local had, p = db.arrow == true and db.active ~= nil, db.arrowPos
  local D = kit()
  if had and not (D and D.WinCan(A.ID)) then return false end            -- (the phone is off: asked again at the next login)
  db.arrow, db.arrowPos = nil, nil
  if not had or D.IsOut(A.ID) then return false end
  local k = D.Scale()
  D.Wins()[A.ID] = { kind = "bar", pos = type(p) == "table" and type(p[1]) == "string" and { p[1], p[1], (p[2] or 0) / k, (p[3] or 0) / k } or nil }
  D.WinPaint(A.ID, true)
  D.WinsWake()
  return true
end
local hook = F.Hook
function F.Hook(db)
  hook(db)
  if db.arrow ~= nil and C_Timer and C_Timer.After then C_Timer.After(A.MOVE, function() A.Move(db) end) end
end
