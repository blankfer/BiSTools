--[[
  BiSTheme / DeckScreen.lua  --  ANOTHER SCREEN TAKES AN APP (MINOR 1, 25 Dec 2026).

  Arn: "the same way we did an operating system for the phone ... we could send apps from the phone to the laptop and they just kind of get
  built very beautifully as if they were native apps". And of the tablet: "the phone does not grow into a tablet it'll hand off the app".

  A page is only DATA (D.Model says what is on it). So another screen - BiS Shell's laptop, one day a tablet - can draw it its own way, big, and the
  app never knows. This file is the door; it draws nothing.

    D.Screen{ key = "laptop", ask = "On the laptop",      one more answer to "pop out as what?", kept like the others
      ready = fn -> true,                                 may it take one now? (nil = always)
      take = fn(id),                                      it has the app from now on, and shows it
      has = fn(id) -> true, shows = fn(id) -> true,       is it there? is it in front of your eyes there?
      front = fn(id) -> true,                             asked for on the phone: brought forward there (only while the screen is in sight)
      under = fn -> true }                                is the mouse over it? (an app dragged off the phone lands on it)
    D.HandOver(id, key)                                   an app goes there; its window, if it had one, is shut
    D.ScreenSurface(id, { frame, draw, open })            a surface (D.On) that draws ITSELF: `draw(s)` in place of D.Paint, `open(id)` in place of D.Open:
                                                          an app that opens another app opens it on the same screen
  One of an app, not two: while the other screen shows it, its word on the phone goes there. The screen away: the phone has it, as ever.
]]
BiSTheme = BiSTheme or {}
local T = BiSTheme
local D = T.Deck
if not D or not T.DECK_READY or not D.On then return end
local MINOR = 1
if (T.DECKSCREEN_MINOR or 0) >= MINOR then return end
T.DECKSCREEN_MINOR = MINOR

D.screens = D.screens or {}

local function yes(fn, ...)
  if type(fn) ~= "function" then return nil end
  local fine, a = pcall(fn, ...)
  if not fine then if geterrorhandler then pcall(geterrorhandler(), a) end return nil end
  return a and true or false
end

function D.Screen(o)
  if type(o) ~= "table" or type(o.key) ~= "string" or type(o.take) ~= "function" then return nil, "key and take" end
  for i, s in ipairs(D.screens) do if s.key == o.key then D.screens[i] = o return o end end
  D.screens[#D.screens + 1] = o
  return o
end
function D.ScreenOf(key) for _, s in ipairs(D.screens) do if s.key == key then return s end end end
--- The screens that would take this app now.
function D.ScreensFor(id)
  local out, def = {}, D.WinCan and D.WinCan(id)
  if not def or not def.page or D.fight then return out end
  for _, s in ipairs(D.screens) do if s.ready == nil or yes(s.ready) then out[#out + 1] = s end end
  return out
end
function D.HandOver(id, key)
  local s, def = D.ScreenOf(key), D.WinCan and D.WinCan(id)
  if not (s and def and def.page) or D.fight or s.ready and not yes(s.ready) then return false end
  if D.asking then D.AskEnd() end
  if D.IsOut(id) then D.WinClose(id) end
  if not yes(function() s.take(id) return true end) then return false end
  D.Phone(function() if D.page == id then D.page = "home" end end)
  D.Phone(D.Dirty, true)
  return true
end
--- Does another screen show this app right now?
function D.ScreenShows(id) for _, s in ipairs(D.screens) do if yes(s.shows, id) then return s end end end
function D.ScreenFront(id)
  for _, s in ipairs(D.screens) do if yes(s.has, id) and yes(s.front, id) then return true end end
  return false
end
function D.ScreenUnder() for _, s in ipairs(D.screens) do if yes(s.under) then return s end end end

function D.ScreenSurface(id, o)
  local def = D.defs[id]
  if not def then return nil end
  return { id = id, def = def, page = id, frame = o.frame, draw = o.draw, open = o.open, skip = 0, tab = def.tab, screen = true, W = 0, H = 0 }
end
