--[[
  BiSTheme / DeckLayout.lua  --  WHERE EVERYTHING GOES ON THE DECK (21 Nov 2026).

  Arn, 21 Nov: "our next big project is making bis tools a deck, this time we are going 9:16"; "from the start rezisable and
  toggles"; "unifed ui"; "i like some landcape imax 70mm and others make more sense 9:16"; "maybe landscape can scale things
  to fulll screen and portrait can be our minimized mode. everyhting smartly resizable".

  This file knows no frame and no game: T.DeckLayout(view, w, h, sw, slots) answers a list of BOXES, each { kind, x, y, w, h, i, ... }
  in the deck's own units (x right, y DOWN from the top left). Deck.lua draws that list and nothing else, so the test can ask
  for every size, both shapes and every switch, and prove that nothing touches, nothing leaves the deck and the one big button
  is always there - without the client. (The probe deck's first phone was 9:16 and its list ran through its buttons; the
  test of the day only asked for the shape.)

  THE SHAPE IS THE SIZE: wider than tall = LANDSCAPE (1.43:1, IMAX's; it grows to full screen), else PORTRAIT (9:16, the
  minimized mode). The words keep their size; more room = more rows, more columns, more cards. Less room = the least
  important part goes (L.DROP, in order), never a smaller letter and never an overlap.

  THE VIEW is data a page handed in (Deck.lua asks it), counts only:
    { kind = "home",  cards = n or { { p = urgency, lines = n, size = "S"|"M"|"L"|nil (auto), btn = bool }, ... most urgent first }, apps = n, dock = n }
    { kind = "page",  find = true, boxes = n, tabs = n, rows = n, keys = n, big = true, hero = true, say = true, strip = true, textLines = n }
    { kind = "steps", steps = n, textLines = n, note = true, keys = n, hero = true }
    { kind = "switches", groups = { n, n, ... } }           `skip` = how far a list is scrolled (all kinds)
  SWITCHES (sw[key] == false hides): cards, apps, words (off = icons), dock, hero, boxes, tabs, strip, say, keys, list, code.
]]
BiSTheme = BiSTheme or {}
local T = BiSTheme
if (T.DECKLAYOUT_MINOR or 0) >= 32 then return end
T.DECKLAYOUT_MINOR = 32                                     -- 32 (1 Jan 2027): a row whose own line needs two (`deep`); 31 (30 Dec 2026): home with what may be meant (v.rows, v.chips); 30 (27 Dec 2026): a bubble says itself how many lines it takes (lens's 6th answer); 28 (25 Dec 2026): v.ride = the picture goes with its list; 27 (24 Dec 2026): v.live = an app shown in the store (its name, no key of the phone); home's v.big = a new phone; 26 (24 Dec 2026): v.mark = a sign of an app's own, that far from the clock's left; 25 (24 Dec 2026): v.parts = a bar over the foot; 24 (24 Dec 2026): v.top = room under the status line while you are on the phone (DeckTalk.lua); 17 (24 Dec 2026): v.rollOff = a picture that rolls away whole; no v.headroom; 16 (23 Dec 2026): steps and switches too; 15 (23 Dec 2026): v.smooth = the rows by the pixel; 14 (23 Dec 2026): 37 settings tiles still on one page (L.TILE_MIN); 13 (23 Dec 2026): v.face, v.headroom = room for real heads; 12 (23 Dec 2026): words over a list that does not fit stand close; 11 (23 Dec 2026): v.two = keys on two lines; 10 (23 Dec 2026): the OUT key says POP OUT; 9 (23 Dec 2026, Messages): a line to write on stands at the foot (v.write); 8 (23 Dec 2026, BiS> OS): where the parts stand in a look (`slots`, DeckLook.lua); 7 (23 Dec 2026): a picture may ask for more of the page (v.share); 6 (22 Dec 2026): the settings - a page of tiles (v.tiles), a row with its choices under it (lens's third answer a number); 5 (22 Dec 2026, the Recipes app): a row of squares (T.DeckSquare); 4 (22 Dec 2026, Arn: "rounded boxes so i know where one card starts and one ends"): room above a row that starts a card (lens's 4th answer); 3 (22 Dec 2026): a painted picture rolled up (v.roll, ROLL_BAND); 2 (21 Dec 2026): the apps as words (WORD_*), SETTINGS in the foot

local L = {
  PORTRAIT = 9 / 16, LANDSCAPE = 1.43,
  MIN_W = 220, MIN_H = 300, MIN_LW = 420, MIN_LH = 294,
  PAD = 10, GAP = 4,
  STATUS = 22, CLOCK = 44, SIGNS = 66, TITLE = 24, KICK = 13,            -- the top: clock and x, the name, what it belongs to
  CARD = 48, CARD_BTN = 28, CARD_MIN_W = 210,    -- a live card; its buttons
  APP_W = 62, APP_H = 60, DOCK_H = 42, DOCK_W = 46,
  BOX_H = 36, TAB_H = 24, PICK = 34, CHIP_W = 78, STRIP = 4, ROW = 24, ROW_MIN_W = 170, SAY = 14,
  BIG = 36, KEY = 24, LINK = 24,
  LINE = 18, NOTE = 15, PROG = 5,
  FOOT = 24, BAR = 36, RAIL = 60, OUT = 54, TEL = 36,
  RAIL_WIDE = 132, RAIL_WIDE_H = 34, RAIL_NAMES = 380, RAIL_PAGE = 640,   -- the rail says the names from this width on (home; beside a page)
  ROW2 = 38, LINE2 = 14, TIGHT = 14, ROW_LINES = 5, LETTER = 5.4, TITLE_LETTER = 9.2, KICK_LETTER = 7, WIDER = 1,      -- a row of two lines; how wide a letter is (a row's, the title's, the kicker's)
  SEARCH_H = 340,                                -- home has its search line from this height on
  GRID_ROWS = 2,                                 -- a wide home is a home screen (icons with names) when this many rows of them fit under its cards
  -- the icons are the largest of these with which ALL of them fit; the last one is a quarter: the picture, its name very small
  -- (Arn, 22 Nov: "apps maybe 1/4 of their size? its just a button but there is room for a lot more apps there"; "small names on the new small icons")
  APP_SIZES = { { 105, 102, 1.7 }, { 87, 84, 1.4 }, { 74, 72, 1.2 }, { 62, 60, 1 }, { 44, 46, 0.75 }, { 36, 42, 0.6, bare = true } },
  HERO_MIN = 70, HERO_SHARE = 0.28, NUMBER_MIN = 56, LOW = 26,      -- (LOW: a row of flat buttons) a picture; one huge number
  ROLL_LEAST = 6,                               -- (one that rolls away whole: the last strip of it)
  ROLL_BAND = 40,                                -- a painted picture ROLLED UP: only its band with the words (Arn, 22 Dec)
  -- EVERYTHING FITS AT THE NORMAL SIZE (Arn, 22 Nov: "lets always make stuff fit the 100% size when i double click the resize drag corner
  -- we make the icons smaller"): the largest of these with which the whole page stands: the number, a line of icons, a row of icons
  ICON_FITS = { { 86, 46, 40 }, { 80, 44, 38 }, { 72, 42, 36 }, { 64, 40, 36 }, { 60, 38, 34 }, { 56, 36, 32 }, { 56, 34, 30 } },
  MAX_CARDS = 6,
  HIT = 24,                                      -- nothing to click is smaller than this (Arn, 22 Nov: "easy for people with accessibility")
  -- THE APPS AS WORDS (Arn, 21 Dec 2026: "i liked the icons but half the time i dont even know what they do, lets just use words?";
  -- "no more pages of apps only 1 page"; picked A): a tile = the app's name, three across (more on a wider phone), every one
  -- on the home screen - the cards give up the room first. The switch "words" off = the icons again.
  WORD_W = 70, WORD_H = 24, WORD_MAX = 4, GEAR_W = 72, TILE_MIN = 22,      -- (TILE_MIN: a settings tile gets this low before there is a second page)
  TILE_MAX = 32, SEG = 26,                       -- a settings tile grows up to this high when there is room; a row's line of choices
}
T.DECK_L = L
-- WHERE A LOOK PUTS THINGS (23 Dec 2026, DeckLook.lua `slots`): the measures that differ, `Z` while one page is laid out. Without a
-- look every page is laid out exactly as before. body = the phone has a camera and round corners: the status line stands lower and
-- leaves its middle free; tabs = a bar of them at the foot, this high; bigTop = the one big button under the title.
local ASWAS = { pad = L.PAD, row = L.ROW, title = L.TITLE, letter = L.TITLE_LETTER, big = L.BIG, homeTitle = true }
local Z = ASWAS
L.TOP, L.PILL, L.PILL_MIN, L.PILL_H, L.HOME_BAR = 8, 66, 34, 18, 92

local floor, max, min, ceil = math.floor, math.max, math.min, math.ceil

--- "portrait" or "landscape", by the size itself.
local hugs = false                                          -- (a window as high as what is in it is never laid out wide: T.DeckHug)
function T.DeckShape(w, h) return w > h and not hugs and "landscape" or "portrait" end

--- A size the deck may have: never under the least, portrait or landscape.
function T.DeckClamp(w, h)
  if w > h then return max(w, L.MIN_LW), max(h, L.MIN_LH) end
  return max(w, L.MIN_W), max(h, L.MIN_H)
end

local function on(sw, key) return not sw or sw[key] ~= false end

--- A column being filled from both ends: `top` takes the next piece down, `bottom` the next one up; `left()` is what is free.
local function column(out, x, y, w, h)
  local c = { x = x, w = w, y0 = y, y1 = y + h, out = out }
  function c:left() return self.y1 - self.y0 end
  function c:top(kind, ph, extra)
    local b = { kind = kind, x = self.x, y = self.y0, w = self.w, h = ph }
    if extra then for k, v in pairs(extra) do b[k] = v end end
    out[#out + 1] = b
    self.y0 = self.y0 + ph + L.GAP
    return b
  end
  function c:bottom(kind, ph, extra)
    self.y1 = self.y1 - ph
    local b = { kind = kind, x = self.x, y = self.y1, w = self.w, h = ph }
    if extra then for k, v in pairs(extra) do b[k] = v end end
    out[#out + 1] = b
    self.y1 = self.y1 - L.GAP
    return b
  end
  return c
end

--- n boxes of one kind side by side inside a band.
local function spread(out, kind, n, x, y, w, h, first)
  if n <= 0 then return end
  local each = (w - (n - 1) * L.GAP) / n
  for i = 1, n do out[#out + 1] = { kind = kind, i = (first or 0) + i, x = x + (i - 1) * (each + L.GAP), y = y, w = each, h = h } end
end

--- The number boxes: one line, or two when they do not fit one (`two` = there is room). Answers how high they are.
local function boxLines(out, n, x, y, w, least, two)
  local per = 1
  while per < n and (w - per * 4) / (per + 1) >= least do per = per + 1 end
  if n <= per or not two then
    spread(out, "box", min(n, per), x, y, w, L.BOX_H)
    return L.BOX_H + L.GAP
  end
  local a = min(per, ceil(n / 2))
  local b = min(per, n - a)
  spread(out, "box", a, x, y, w, L.BOX_H)
  local at = #out
  spread(out, "box", b, x, y + L.BOX_H + L.GAP, w, L.BOX_H)
  for i = at + 1, #out do out[i].i = out[i].i + a end
  return 2 * (L.BOX_H + L.GAP)
end

--- How many side-by-side pieces of at least `least` fit in w (never 0).
local function fit(n, w, least)
  return max(1, min(n, floor((w + L.GAP) / (least + L.GAP))))
end

--- THE GREEN TELEPHONE BESIDE THE NAME (v.tel; 24 Dec 2026, Arn's pick): the name, the telephone right of it, the kicker under them - and POP OUT, where it
--- stood in this row, beside the kicker. `keys` = what stands at the right end already, `low` = POP OUT goes under. Answers the y under it.
local function telRow(out, x, y, w, v, h, bw, keys, low)
  local room = w - bw - keys - L.TEL - L.GAP
  out[#out + 1] = { kind = "tel", x = x + bw + room + L.GAP, y = y + (h - L.HIT) / 2, w = L.TEL, h = L.HIT }
  out[#out + 1] = { kind = "title", x = x + bw, y = y, w = room, h = h, under = v.face and true or nil }
  local high, kick = low and L.STATUS or L.KICK, (v.kickN or 0) > 0
  if low then out[#out + 1] = { kind = "out", x = x + w - L.OUT, y = y + h, w = L.OUT, h = L.STATUS } end
  if kick then out[#out + 1] = { kind = "kicker", x = x + bw, y = y + h + (low and 2 or 0), w = w - bw - (low and L.OUT + L.GAP or 0), h = L.KICK, left = true } end
  return y + h + ((kick or low or v.face) and high or 0) + L.GAP
end
--- The top of every view: clock left, x right; the kicker and the title. Answers the y under it.
local bodyHead
local function head(out, x, y, w, back, sw, v)
  if v and v.live then                                       -- (an app shown in the store: its name, and what it says of itself)
    local kw = min(w * 0.5, (v.kickN or 0) * L.KICK_LETTER * L.WIDER + 4)
    if (v.titleN or 0) * L.TITLE_LETTER * L.WIDER + kw + 8 > w then kw = 0 end
    out[#out + 1] = { kind = "title", x = x, y = y, w = w - kw - 4, h = L.TITLE }
    if kw > 4 then out[#out + 1] = { kind = "kicker", x = x + w - kw, y = y + (L.TITLE - L.KICK) / 2, w = kw, h = L.KICK } end
    return y + L.TITLE + L.GAP
  end
  if Z.body and not (v and v.win and not v.clone) then return bodyHead(out, x, L.TOP, w, back, sw, v) end
  -- how wide the kicker is; both do not fit on one line: it goes under the title
  local function parts(room)
    if not (v and v.titleN) then return min(110, w * 0.36), false end
    local kw = min(room * 0.7, (v.kickN or 0) * L.KICK_LETTER * L.WIDER + 4)
    return kw, (v.face or v.titleN * L.TITLE_LETTER * L.WIDER + kw + 8 > room) and (v.kickN or 0) > 0
  end
  if v and v.win then                                        -- an app out on the screen: its name, whose it is, x
    local face = (v.face or 0) + (v.back and L.HIT + 2 or 0)
    if v.back then out[#out + 1] = { kind = "back", x = x, y = y, w = L.HIT, h = L.TITLE } end
    -- (24 Dec 2026: beside the x the key that makes it another kind of window: DeckPins.lua)
    local two = 2 * L.HIT + 2
    local room = w - two - L.GAP - face
    local kw, under = parts(room)
    if v.tel then
      out[#out + 1] = { kind = "kind", x = x + w - two, y = y, w = L.HIT, h = L.TITLE }
      out[#out + 1] = { kind = "close", x = x + w - L.HIT, y = y, w = L.HIT, h = L.TITLE }
      return telRow(out, x, y, w, v, L.TITLE, face, two + L.GAP)
    end
    out[#out + 1] = { kind = "kind", x = x + w - two, y = y, w = L.HIT, h = L.TITLE }
    if under then
      out[#out + 1] = { kind = "close", x = x + w - L.HIT, y = y, w = L.HIT, h = L.TITLE }
      out[#out + 1] = { kind = "title", x = x + face, y = y, w = room, h = L.TITLE, under = v.face and true or nil }
      out[#out + 1] = { kind = "kicker", x = x + face, y = y + L.TITLE, w = room, h = L.KICK, left = true }
      return y + L.TITLE + L.KICK + L.GAP
    end
    out[#out + 1] = { kind = "close", x = x + w - L.HIT, y = y, w = L.HIT, h = L.TITLE }
    out[#out + 1] = { kind = "kicker", x = x + w - two - L.GAP - kw, y = y + (L.TITLE - L.KICK) / 2, w = kw, h = L.KICK }
    out[#out + 1] = { kind = "title", x = x + face, y = y, w = w - kw - two - 3 * L.GAP - face, h = L.TITLE }
    return y + L.TITLE + L.GAP
  end
  -- (the signs - signal, WiFi, battery - between the grip and the two keys: DeckStatus.lua)
  local signs = on(sw, "signs") and L.SIGNS + L.GAP or 0
  local ow = v and v.out and L.OUT + L.GAP or 0              -- OUT: this app as a window of its own
  if ow > 0 and w < 236 then signs = 0 end
  local mark = v and v.mark and w >= 236 and v.mark or nil
  local cw = mark and mark + L.HIT or L.CLOCK
  out[#out + 1] = { kind = "clock", x = x, y = y, w = mark or L.CLOCK, h = L.STATUS }
  if mark then out[#out + 1] = { kind = "mark", x = x + mark, y = y, w = L.HIT, h = L.STATUS } end
  -- (no tall / wide key since 21 Dec - Arn: "i dont like the wide view ... we can resize the other tall view")
  out[#out + 1] = { kind = "grip", x = x + cw + L.GAP, y = y, w = max(20, w - cw - L.HIT - 3 * L.GAP - signs - ow), h = L.STATUS }
  if ow > 0 then out[#out + 1] = { kind = "out", x = x + w - L.HIT - L.GAP - signs - L.OUT, y = y, w = L.OUT, h = L.STATUS } end
  if signs > 0 then out[#out + 1] = { kind = "status", x = x + w - L.HIT - L.GAP - L.SIGNS, y = y, w = L.SIGNS, h = L.STATUS } end
  out[#out + 1] = { kind = "close", x = x + w - L.HIT, y = y, w = L.HIT, h = L.STATUS }
  y = y + L.STATUS + 2 + (v and v.top or 0)
  local bw = (back and L.HIT + 2 or 0) + (v and v.face or 0)      -- (v.face: a head stands left of the name, the words under each other)
  if back then out[#out + 1] = { kind = "back", x = x, y = y, w = L.HIT, h = L.TITLE } end
  if v and v.tel then return telRow(out, x, y, w, v, L.TITLE, bw, 0) end
  local kw, under = parts(w - bw)
  if under then
    out[#out + 1] = { kind = "title", x = x + bw, y = y, w = w - bw, h = L.TITLE, under = v.face and true or nil }
    out[#out + 1] = { kind = "kicker", x = x + bw + 2, y = y + L.TITLE, w = w - bw - 2, h = L.KICK, left = true }
    return y + L.TITLE + L.KICK + L.GAP
  end
  out[#out + 1] = { kind = "title", x = x + bw, y = y, w = w - bw - kw - 4, h = L.TITLE }
  out[#out + 1] = { kind = "kicker", x = x + w - kw, y = y + (L.TITLE - L.KICK) / 2, w = kw, h = L.KICK }
  return y + L.TITLE + L.GAP
end

--- The same on a phone with a body: clock, camera and signs on one line (no x: the key at its side
--- and the camera fold it); the title under it, bigger. `back` = a page (not home).
function bodyHead(out, x, y, w, back, sw, v)
  local signs = on(sw, "signs") and w >= 208 and L.SIGNS + L.GAP or 0
  local left, right = x + 4 + L.CLOCK + L.GAP, x + w - 4 - signs
  local mid = x + w / 2
  local pw = min(L.PILL, 2 * floor(min(mid - left, right - mid)))
  local mark = v and v.mark                                  -- (only where it stands clear of the pill)
  if mark and x + 4 + mark + L.HIT > mid - pw / 2 then mark = nil end
  out[#out + 1] = { kind = "clock", x = x + 4, y = y, w = mark or L.CLOCK, h = L.STATUS }
  if mark then out[#out + 1] = { kind = "mark", x = x + 4 + mark, y = y, w = L.HIT, h = L.STATUS } end
  if pw >= L.PILL_MIN then out[#out + 1] = { kind = "pill", x = mid - pw / 2, y = y + (L.STATUS - L.PILL_H) / 2, w = pw, h = L.PILL_H } end
  if signs > 0 then out[#out + 1] = { kind = "status", x = right, y = y, w = L.SIGNS, h = L.STATUS } end
  y = y + L.STATUS + 2 + (v and v.top or 0)
  if not back and not Z.homeTitle then return y + 2 end
  local kn, tn = v and v.kickN or 0, v and v.titleN or 0
  local bw = (back and L.HIT + 2 or 0) + (v and v.face or 0)      -- (v.face: a head stands left of the name, the words under each other)
  local ow = v and v.out and L.OUT + L.GAP or 0
  if v and v.clone then                                      -- (a window in a phone's shape: its two keys where POP OUT was)
    back, ow = v.back, 2 * L.HIT + 2 + L.GAP
    bw = (back and L.HIT + 2 or 0) + (v.face or 0)
    for i, k in ipairs({ "kind", "close" }) do out[#out + 1] = { kind = k, x = x + w - (3 - i) * L.HIT - (i == 1 and 2 or 0), y = y + (Z.title - L.HIT) / 2, w = L.HIT, h = L.HIT } end
  end
  if back then out[#out + 1] = { kind = "back", x = x, y = y, w = L.HIT, h = Z.title } end
  if v and v.tel then return telRow(out, x, y, w, v, Z.title, bw, v.clone and ow or 0, ow > 0 and not v.clone) + 2 end
  if ow > 0 and not v.clone then out[#out + 1] = { kind = "out", x = x + w - L.OUT, y = y + (Z.title - L.STATUS) / 2, w = L.OUT, h = L.STATUS } end
  local room = w - bw - ow
  local kw = min(room * 0.6, kn * L.KICK_LETTER * L.WIDER + 4)
  if kn > 0 and (Z.kick == "under" or v.face or tn * Z.letter * L.WIDER + kw + 8 > room) then
    out[#out + 1] = { kind = "title", x = x + bw, y = y, w = room, h = Z.title, under = v.face and true or nil }
    out[#out + 1] = { kind = "kicker", x = x + bw, y = y + Z.title, w = w - bw, h = L.KICK, left = true }
    return y + Z.title + L.KICK + L.GAP + 2
  end
  out[#out + 1] = { kind = "title", x = x + bw, y = y, w = kn > 0 and room - kw - 4 or room, h = Z.title }
  if kn > 0 then out[#out + 1] = { kind = "kicker", x = x + bw + room - kw, y = y + (Z.title - L.KICK) / 2, w = kw, h = L.KICK } end
  return y + Z.title + L.GAP
end

--- The foot: the switches key left, the home bar middle, the faint code right. Answers the y of its top.
local function footRow(out, x, bottom, w, sw, v)
  if v and v.live then return bottom end
  local y = bottom - L.FOOT
  if v and v.clone then                                      -- (a phone's likeness: the bar, which puts it back)
    local hw = min(L.HOME_BAR, w)
    out[#out + 1] = { kind = "home", x = x + (w - hw) / 2, y = y, w = hw, h = L.FOOT }
    return y - L.GAP
  end
  if v and v.win then
    local cw = min(120, w * 0.5)
    if on(sw, "code") then out[#out + 1] = { kind = "code", x = x + w - cw - L.HIT - 4, y = y, w = cw, h = L.FOOT } end
    out[#out + 1] = { kind = "size", x = x + w - L.HIT, y = y, w = L.HIT, h = L.FOOT }
    return y - L.GAP
  end
  -- (the word SETTINGS, not a "*": Arn, 21 Dec 2026: "the switch at the bottom i didnt even know it was settings")
  local gw = min(L.GEAR_W, max(L.HIT, floor(w * 0.3)))
  out[#out + 1] = { kind = "gear", x = x, y = y, w = gw, h = L.FOOT }
  if Z.body then                                             -- (the home bar in the middle, as a phone has it)
    local hw = min(L.HOME_BAR, w - 2 * (gw + L.GAP))
    out[#out + 1] = { kind = "home", x = x + (w - hw) / 2, y = y, w = hw, h = L.FOOT }
    local cx = x + (w + hw) / 2 + L.GAP
    local cw = x + w - L.HIT - L.GAP - cx
    if on(sw, "code") and cw >= 30 then out[#out + 1] = { kind = "code", x = cx, y = y, w = cw, h = L.FOOT } end
    out[#out + 1] = { kind = "size", x = x + w - L.HIT, y = y, w = L.HIT, h = L.FOOT }
    return y - L.GAP
  end
  local cw = min(120, w * 0.3)
  out[#out + 1] = { kind = "home", x = x + gw + 4, y = y, w = max(20, w - gw - cw - L.HIT - 12), h = L.FOOT }
  if on(sw, "code") then out[#out + 1] = { kind = "code", x = x + w - cw - L.HIT - 4, y = y, w = cw, h = L.FOOT } end
  out[#out + 1] = { kind = "size", x = x + w - L.HIT, y = y, w = L.HIT, h = L.FOOT }
  return y - L.GAP
end

--- A FAMILY'S APPS, A BAR OF THEM OVER THE FOOT (v.parts = how many; 24 Dec 2026, Arn on their names beside the title: "need these to look like
--- tabs or something maybe something like this", with a phone whose tabs stand at the bottom, a sign over each word). All as wide, no gaps.
local function foot(out, x, bottom, w, sw, v)
  local y, n = footRow(out, x, bottom, w, sw, v), v and v.parts or 0
  if n < 2 then return y end
  y = y + 1 - L.BAR
  for i = 1, n do out[#out + 1] = { kind = "part", i = i, x = x + (i - 1) * w / n, y = y, w = w / n, h = L.BAR } end
  return y - L.GAP
end

--- The apps as a grid in a band: `per` across; more than fit = pages (`more`).
-- (more icons than fit: the last place is MORE, and the next press starts where this page ended - none is out of reach)
-- (more icons than fit: pages, with < and > - Arn, 22 Nov: "instead of more need left or right navigation i have to do a whole rotation
-- to get back so something")
local function pageOf(n, room, skip)
  local pages = max(1, ceil(n / room))
  local page = max(0, min(pages - 1, floor((skip or 0) / room)))
  return page * room, min(room, n - page * room), page + 1, pages
end
local function nav(out, x, y, w, page, pages, room)
  local bw = min(64, max(L.HIT, floor(w * 0.3)))
  out[#out + 1] = { kind = "appprev", i = page, n = pages, room = room, x = x, y = y, w = bw, h = L.HIT }
  if w - 2 * bw - 2 * L.GAP >= 30 then out[#out + 1] = { kind = "appinfo", i = page, n = pages, x = x + bw + L.GAP, y = y, w = w - 2 * bw - 2 * L.GAP, h = L.HIT } end
  out[#out + 1] = { kind = "appnext", i = page, n = pages, room = room, x = x + w - bw, y = y, w = bw, h = L.HIT }
end
-- the smallest icon there may be (the switch "Small icons" off: the smallest that says its name)
local function leastApp(sw) return L.APP_SIZES[#L.APP_SIZES - (on(sw, "small") and 0 or 1)] end
--- How high all `n` icons are at their smallest, in this width.
local function appsHigh(n, w, sw) local z = leastApp(sw) return ceil(n / fit(99, w, z[1])) * (z[2] + L.GAP) end
local function appGrid(out, n, x, y, w, h, skip, sw)
  local z = leastApp(sw)
  if n <= 0 or h < z[2] then return 0 end
  local per, rows = fit(99, w, z[1]), max(1, floor((h + L.GAP) / (z[2] + L.GAP)))
  for _, s in ipairs(L.APP_SIZES) do
    if s.bare and not on(sw, "small") then break end
    local pp, rr = fit(99, w, s[1]), floor((h + L.GAP) / (s[2] + L.GAP))
    if rr >= 1 and pp * rr >= n then z, per, rows = s, pp, rr break end
  end
  local k, ah = z[3], z[2]
  local side
  if per * rows < n then
    local under = floor((h - L.HIT) / (ah + L.GAP))
    if under >= 1 then rows = under
    else                                                     -- (one row and no more room: < and > at its two sides)
      side = L.HIT + L.GAP
      x, w = x + side, w - 2 * side
      per = fit(99, w, z[1])
    end
  end
  local room = per * rows
  local at, show, page, pages = pageOf(n, room, skip)
  local each = (w - (per - 1) * L.GAP) / per
  for i = 1, show do
    local cx, cy = (i - 1) % per, floor((i - 1) / per)
    out[#out + 1] = { kind = "app", i = at + i, x = x + cx * (each + L.GAP), y = y + cy * (ah + L.GAP), w = each, h = ah, k = k, bare = z.bare }
  end
  if side then
    out[#out + 1] = { kind = "appprev", i = page, n = pages, room = room, x = x - side, y = y, w = L.HIT, h = ah }
    out[#out + 1] = { kind = "appnext", i = page, n = pages, room = room, x = x + w + L.GAP, y = y, w = L.HIT, h = ah }
  elseif pages > 1 then nav(out, x, y + rows * (ah + L.GAP), w, page, pages, room) end
  return ceil(show / per) * (ah + L.GAP)
end

--- How high all `n` word tiles are in this width (nil: no words); how many go across.
local function wordsAcross(w) return max(2, min(L.WORD_MAX, floor((w + L.GAP) / (L.WORD_W + L.GAP)))) end
local function wordsHigh(n, w) return ceil(n / wordsAcross(w)) * (L.WORD_H + L.GAP) end
--- The apps as word tiles: all of them when they fit (they always should: the cards make room); else pages, as the icons did.
local function wordGrid(out, n, x, y, w, h, skip)
  if n <= 0 or h < L.WORD_H then return 0 end
  local per = wordsAcross(w)
  local rows = max(1, floor((h + L.GAP) / (L.WORD_H + L.GAP)))
  if per * rows < n then rows = max(1, floor((h - L.HIT) / (L.WORD_H + L.GAP))) end
  local room = per * rows
  local at, show, page, pages = pageOf(n, room, skip)
  local each = (w - (per - 1) * L.GAP) / per
  for i = 1, show do
    local cx, cy = (i - 1) % per, floor((i - 1) / per)
    out[#out + 1] = { kind = "app", i = at + i, x = x + cx * (each + L.GAP), y = y + cy * (L.WORD_H + L.GAP), w = each, h = L.WORD_H, k = 1, words = true }
  end
  if pages > 1 then nav(out, x, y + rows * (L.WORD_H + L.GAP), w, page, pages, room) end
  return ceil(show / per) * (L.WORD_H + L.GAP)
end
T.DeckWordsHigh = wordsHigh

--- The dock, centred.
local function dock(out, n, x, y, w)
  local show = min(n, fit(99, w - 8, L.DOCK_W))
  local each = min(L.DOCK_W + 20, (w - 8 - (show - 1) * L.GAP) / show)
  local all = show * each + (show - 1) * L.GAP
  out[#out + 1] = { kind = "dockbar", x = x, y = y, w = w, h = L.DOCK_H, under = true }
  for i = 1, show do out[#out + 1] = { kind = "dock", i = i, x = x + (w - all) / 2 + (i - 1) * (each + L.GAP), y = y + 4, w = each, h = L.DOCK_H - 8 } end
end

--- The rail of apps down the left side (landscape). Answers the x after it.
local function rail(out, n, x, y, h, skip, wide)
  local rw, rh = wide and L.RAIL_WIDE or L.RAIL - 8, wide and L.RAIL_WIDE_H or L.RAIL - 8
  local room = max(1, floor((h + L.GAP) / (rh + L.GAP)))
  if n > room then room = max(1, floor((h - L.HIT) / (rh + L.GAP))) end
  local at, show, page, pages = pageOf(n, room, skip)
  for i = 1, show do
    out[#out + 1] = { kind = "railapp", i = at + i, x = x, y = y + (i - 1) * (rh + L.GAP), w = rw, h = rh, wide = wide or nil }
  end
  if pages > 1 then nav(out, x, y + room * (rh + L.GAP), rw, page, pages, room) end
  return x + rw + 8
end

--- A line of 15 squares in this width: how big each is, the room between two, the room at the left.
function T.DeckSquare(w)
  local gap, pad = 3, 6
  return max(6, min(18, floor((w - 2 * pad - 14 * gap) / 15))), gap, pad
end

--- Rows filling a band from the `skip`th on (the wheel, the pad's triggers): never past the end, so the last row is always
--- reachable and the band is never half empty. Answers how many; a row knows how many there are over and under what shows.
-- A ROW IS AS MANY LINES HIGH AS ITS WORDS (Arn, 22 Nov: "dont like how stuff is cutoff"; two at first, and a first-time page's five
-- lines stood over the next row: now up to ROW_LINES, and never more than its band holds): `lens(i)` = how many letters it
-- says, and how much of its width its right side takes (nil = not asked, every row is one line); a third answer = it has a line of
-- its own under its name, so it is always two.
local function sizes(w, h, lens, iconRow)
  iconRow = iconRow or L.ICON_FITS[2][3]
  local room1 = floor((h - Z.row) / L.LINE2) + 1
  local function lines(i)
    if not lens then return 1 end
    local letters, right, under, _, up, own = lens(i)       -- (its 5th answer: a row that may be higher than the others, a bubble; its 6th: lines, measured)
    local most = max(1, min(up or L.ROW_LINES, room1))
    if under == "icons" or under == "low" or under == "squares" or type(under) == "number" and h >= under then return 1 end
    if type(under) == "number" then under = under > Z.row + L.SEG end      -- (no room for its choices: a plain row)
    if under == "deep" then return min(3, most) end          -- (its name, and a line of its own that needs two)
    if under then return min(2, most) end
    own = own and own(w)
    if own then return max(1, min(most, own)) end
    local room, long = max(40, w - 32 - (right or 0)), (letters or 0) * L.LETTER * L.WIDER
    if long <= room then return 1 end
    return max(1, min(most, ceil(long * 1.1 / room)))            -- (a tenth more: words break where words end)
  end
  -- (a row that is a line of icons - its words at the left - has its own height)
  local function icons(i) if not lens then return false end local _, _, under = lens(i) return type(under) == "number" and h >= under and under or under == "squares" and T.DeckSquare(w) + 2 or under == "low" and h >= L.LOW and L.LOW or under == "icons" and h >= iconRow and iconRow end
  local function high(i) return icons(i) or Z.row + (lines(i) - 1) * L.LINE2 end
  -- (room above a row that starts a card - lens's 4th answer; never above the first row shown)
  local function gap(i) if not lens then return 0 end local _, _, _, g = lens(i) return g or 0 end
  return high, gap, lines, icons
end
local function rowList(out, kind, n, x, y, w, h, first, skip, lens, iconRow)
  local high, gap, lines, icons = sizes(w, h, lens, iconRow)
  local function lies(a)
    local k, used = 0, 0
    while a + k <= n do
      local extra = high(a + k) + (k > 0 and gap(a + k) or 0)
      if used + extra > h then break end
      used, k = used + extra + 2, k + 1
    end
    return k
  end
  -- never past the end: the last page starts as early as it can
  local last, used = n + 1, 0
  while last > 1 do
    local extra = high(last - 1) + (last <= n and gap(last) or 0)
    if used + extra > h then break end
    last, used = last - 1, used + extra + 2
  end
  skip = max(0, min(skip or 0, last - 1))
  local show = lies(skip + 1)
  local at = y
  for i = 1, show do
    if i > 1 then at = at + gap(skip + i) end
    local hh = high(skip + i)
    local seg = false
    if lens then local _, _, under = lens(skip + i) seg = type(under) == "number" and h >= under end
    out[#out + 1] = { kind = kind, i = (first or 0) + skip + i, x = x, y = at, w = w, h = hh, two = hh > Z.row and not icons(skip + i) or nil, icons = not seg and icons(skip + i) and true or nil, seg = seg or nil, lines = lines(skip + i), over = skip, under_ = n - show - skip }
    at = at + hh + 2
  end
  return show
end
-- THE SAME ROWS BY THE PIXEL (Arn, 23 Dec: "ios style scrolling"; DeckScroll.lua): v.skip may stand between two rows, every row that is at
-- least partly in sight gets its box (`cut` = not all of it), and v.list says how it all lies: tops / high of every row, total, max, px.
-- `high(i)`, `gap(i)` = room above it, `make(i)` = its box without a place; `pad` = room over the first one.
local function glide(out, v, n, x, y, w, h, pad, high, gap, make)
  local l = { n = n, w = w, h = h, pad = pad, tops = {}, high = {}, base = v.base or 0 }
  local at = 0
  for i = 1, n do
    if i > 1 then at = at + 2 + gap(i) end
    l.tops[i], l.high[i] = at, high(i)
    at = at + l.high[i]
  end
  l.total = at + pad
  l.max = max(0, l.total - h)                                -- (the last one's foot at the foot of the list: further it only gives)
  v.list = l
  l.x, l.y = x, y
  local skip = max(0, v.skip or 0)
  local k = floor(skip)
  local top = l.tops[k + 1]
  l.px = top and min(l.max, top + (skip - k) * ((l.tops[k + 2] or l.total) - top)) or l.max
  -- one of them, wherever it stands on the sheet (DeckScroll.lua asks for the ones that come in on the way)
  function l.box(i)
    local o = make(i)
    o.nth, o.x, o.y, o.w, o.h, o.glides = i, x, y + pad + l.tops[i] - l.px, w, l.high[i], true
    return o
  end
  for i = 1, n do
    local a, hh = l.tops[i] - l.px, l.high[i]
    if a >= h - pad then break end
    if a + hh + pad > 0 then                                 -- (`pad` = what rides over the first row: that far down it still is in sight)
      l.first, l.last = l.first or i, i
      local o = l.box(i)
      o.cut = (a + pad < 0 or a + hh > h - pad) and true or nil
      out[#out + 1] = o
    end
  end
end
local function glideList(out, kind, n, v, x, y, w, h, iconRow, pad)
  local high, gap, lines, icons = sizes(w, h, v.lens, iconRow)
  glide(out, v, n, x, y, w, h, pad or 0, high, gap, function(i)
    local under, seg = nil, false
    if v.lens then under = select(3, v.lens(i)) seg = type(under) == "number" and h >= under end
    return { kind = kind, i = i, two = high(i) > Z.row and not icons(i) or nil, icons = not seg and icons(i) and true or nil, seg = seg or nil, lines = lines(i) }
  end)
end

-- THE VIEWS ----------------------------------------------------------------------------------------------------------

--- HOW BIG EACH CARD IS (Arn, 22 Nov: "we need to make all the tools into apps and smarty size them for live cards"): every card
--- starts S (half a row: a word and a number); the most urgent one grows to L (with its own lines) first, then everything that
--- says something now (p >= 3) to M (a row, with its buttons), then a second L - always only while the rest still fits. A size
--- asked for (`size`) is kept. Too many, or no room: the least urgent wait behind MORE. Answers the list, how many are left.
L.CARD_S, L.CARD_M, L.CARD_LINE, L.CARD_L, L.CARD_LINES, L.CARD_BIG = 44, 76, 17, 82, 3, 2
local function tall(c) return c.s == "S" and L.CARD_S or c.s == "L" and L.CARD_L + L.CARD_LINE * min(c.lines, L.CARD_LINES) - (c.btn and 0 or L.CARD_BTN) or L.CARD_M - (c.btn and 0 or L.CARD_BTN) end
local function cardsHigh(list, per)
  local y, small = 0, 0
  for _, c in ipairs(list) do if c.s == "S" then small = small + 1 else y = y + tall(c) + L.GAP end end
  return y + ceil(small / per) * (L.CARD_S + L.GAP)
end
function T.DeckCards(cards, w, room, skip)
  local list, per = {}, max(1, floor((w + L.GAP) / (106 + L.GAP)))
  for i, c in ipairs(cards) do
    if i > (skip or 0) then list[#list + 1] = { i = i, p = c.p or 5, lines = c.lines or 0, btn = c.btn ~= false, held = c.size, s = c.size or "S" } end
  end
  local rest = 0
  while #list > 0 and (#list > L.MAX_CARDS or cardsHigh(list, per) > room) do
    -- the least urgent goes; one whose size you hold only when nothing else is left to go
    local out
    for i = #list, 1, -1 do if not list[i].held then out = i break end end
    table.remove(list, out or #list)
    rest = rest + 1
  end
  local function grow(c, s)
    local was = c.s
    c.s = s
    if cardsHigh(list, per) > room then c.s = was return false end
    return true
  end
  local big = 0
  for _, c in ipairs(list) do if c.s == "L" then big = big + 1 end end
  local first = list[1]
  if first and not first.held and first.lines > 0 and first.p >= 5 and big < L.CARD_BIG and grow(first, "L") then big = big + 1 end
  for _, c in ipairs(list) do if not c.held and c.s == "S" and c.p >= 3 then grow(c, "M") end end
  for _, c in ipairs(list) do if not c.held and c.s == "M" and c.p >= 5 and c.lines > 0 and big < L.CARD_BIG and grow(c, "L") then big = big + 1 end end
  -- (nothing urgent at all: the first still gets its buttons when there is room)
  if first and not first.held and first.s == "S" then grow(first, "M") end
  return list, rest, per
end

local function home(out, v, w, h, sw)
  local x, W = Z.pad, w - 2 * Z.pad
  local y = head(out, x, 6, W, false, sw, v)
  local bottom = foot(out, x, h - 5, W, sw)
  local cards = v.cards
  if type(cards) ~= "table" then
    cards = {}
    for i = 1, v.cards or 0 do cards[i] = { p = 6 - min(i, 5), lines = 2 } end
  end
  if not on(sw, "cards") then cards = {} end
  local nCards = min(#cards, L.MAX_CARDS)
  local nApps = on(sw, "apps") and (v.apps or 0) or 0
  local nDock = on(sw, "dock") and (v.dock or 0) or 0
  if nDock > 0 and bottom - y >= L.DOCK_H + L.CARD then
    dock(out, nDock, x, bottom - L.DOCK_H, W)
    bottom = bottom - L.DOCK_H - L.GAP
  end
  if v.find and on(sw, "search") and h >= L.SEARCH_H then    -- the search line, over everything
    out[#out + 1] = { kind = "find", x = x, y = y, w = W, h = L.TAB_H }
    y = y + L.TAB_H + L.GAP
  end
  if (v.chips or 0) > 0 then                                 -- (what may be meant, as small keys: home goes on under them)
    local per = fit(v.chips, W, L.CHIP_W)
    for i = 1, v.chips, per do spread(out, "key", min(per, v.chips - i + 1), x, y, W, L.KEY, i - 1) y = y + L.KEY + L.GAP end
  end
  if (v.rows or 0) > 0 then                                  -- (what may be meant: the apps' icons, then a line each - DeckFind.lua)
    if nApps > 0 then
      local words = on(sw, "words")
      local high = words and wordsHigh(nApps, W) or appsHigh(nApps, W, sw)
      if bottom - y - high >= L.PICK then
        if words then wordGrid(out, nApps, x, y, W, high, 0) else appGrid(out, nApps, x, y, W, high, 0, sw) end
        y = y + high + L.GAP
      end
    end
    for i = 1, v.rows do
      if y + L.PICK > bottom then break end
      out[#out + 1] = { kind = "row", i = i, x = x, y = y, w = W, h = L.PICK, two = true, lines = 1 }
      y = y + L.PICK
    end
    return
  end
  if v.big then                                              -- (a new phone: a few words, one big key, then what is on it)
    local th = max(1, v.textLines or 1) * L.LINE + 8
    y = y + 2 * L.GAP
    out[#out + 1] = { kind = "text", x = x, y = y, w = W, h = th }
    out[#out + 1] = { kind = "big", x = x, y = y + th + L.GAP, w = W, h = Z.big }
    y = y + th + Z.big + 4 * L.GAP
  end
  if T.DeckShape(w, h) == "landscape" then
    -- A HOME SCREEN when it is tall enough (cards on top, the icons with their names under them), else cards beside a rail
    -- (Arn, 22 Nov, at 879 wide: "i gotta go this far for the shelf to open on the side to see the names plenty of room")
    local cardRows = nCards > 0 and ceil(nCards / fit(nCards, W, L.CARD_MIN_W)) or 0
    local spare = bottom - y - cardRows * (L.CARD + L.CARD_BTN + 2 * L.GAP)
    local cols, gridRows = fit(99, W, L.APP_W), floor(spare / (L.APP_H + L.GAP))
    local grid = nApps > 0 and (gridRows >= L.GRID_ROWS or cols * gridRows >= nApps or spare >= appsHigh(nApps, W, sw))
    if nApps > 0 and W >= 360 and not grid then
      local nx = rail(out, nApps, x, y, bottom - y, v.appSkip, W >= L.RAIL_NAMES)
      W, x = W - (nx - x), nx
    end
    local floorY = bottom
    if grid then
      -- (what the icons need, at least two rows of them, never more than two thirds)
      local need = ceil(nApps / fit(99, W, L.APP_W)) * (L.APP_H + L.GAP)
      floorY = bottom - min(max(need, L.GRID_ROWS * (L.APP_H + L.GAP)), max(spare, 0))
    end
    if nCards > 0 then
      local per = fit(nCards, W, L.CARD_MIN_W)
      local ch = L.CARD + L.CARD_BTN + L.GAP
      local rows = max(1, floor((floorY - y + L.GAP) / (ch + L.GAP)))
      local show = min(nCards, per * rows)
      local each = (W - (per - 1) * L.GAP) / per
      -- room to spare: the cards grow taller, evenly - as far as one of them has lines to show
      local used = ceil(show / per)
      local lines = 0
      for i = 1, show do lines = max(lines, cards[i].size == "M" and 0 or min(cards[i].lines or 0, L.CARD_LINES)) end
      local tall = min(L.CARD_L + L.CARD_LINE * lines, (floorY - y - (used - 1) * L.GAP) / used)
      if lines > 0 then ch = max(ch, floor(tall)) end
      for i = 1, show do
        local c = cards[i]
        local lines = c.size == "M" and 0 or min(c.lines or 0, L.CARD_LINES, max(0, floor((ch - L.CARD_L + 4) / L.CARD_LINE)))
        out[#out + 1] = { kind = "card", i = i, x = x + ((i - 1) % per) * (each + L.GAP), y = y + floor((i - 1) / per) * (ch + L.GAP), w = each, h = ch, btn = c.btn ~= false, size = lines > 0 and "L" or "M", lines = lines }
      end
      y = y + used * (ch + L.GAP)
    end
    if grid then appGrid(out, nApps, x, y + L.GAP, W, bottom - y - L.GAP, v.appSkip, sw) end
    return
  end
  -- portrait: cards on top, then the icons: room for all of them small (up to a share of the deck), never less than one row
  local least = leastApp(sw)
  local words = on(sw, "words")
  local all = nApps > 0 and (words and wordsHigh(nApps, W) or appsHigh(nApps, W, sw)) or 0
  local appsNeed = nApps > 0 and least[2] + L.GAP + (all > least[2] + L.GAP and L.HIT + L.GAP or 0) or 0
  -- (every word before any card - but one small card and MORE always stay, or no card could ever be reached)
  if words then appsNeed = max(0, min(all, bottom - y - (#cards > 0 and L.CARD_S + L.GAP or 0) - (#cards > 1 and L.ROW + L.GAP or 0))) end
  local room = bottom - y - max(appsNeed, min(all, floor((bottom - y) * 0.6)))
  local skip = v.cardSkip or 0
  if skip >= #cards then skip = 0 end
  local list, rest, perRow = T.DeckCards(cards, W, room, skip)
  if (rest > 0 or skip > 0) and #cards > 0 then list, rest, perRow = T.DeckCards(cards, W, room - L.ROW - L.GAP, skip) end
  local small = {}
  for _, c in ipairs(list) do
    if c.s == "S" then small[#small + 1] = c
    else
      local ch = tall(c)
      out[#out + 1] = { kind = "card", i = c.i, x = x, y = y, w = W, h = ch, btn = c.btn, size = c.s, lines = c.s == "L" and min(c.lines, L.CARD_LINES) or 0 }
      y = y + ch + L.GAP
    end
  end
  for k, c in ipairs(small) do
    local col, row = (k - 1) % perRow, floor((k - 1) / perRow)
    local inRow = min(perRow, #small - row * perRow)
    local each = (W - (inRow - 1) * L.GAP) / inRow
    out[#out + 1] = { kind = "card", i = c.i, x = x + col * (each + L.GAP), y = y + row * (L.CARD_S + L.GAP), w = each, h = L.CARD_S, btn = false, size = "S", lines = 0 }
  end
  y = y + ceil(#small / perRow) * (L.CARD_S + L.GAP)
  if (rest > 0 or skip > 0) and bottom - y >= L.ROW + L.GAP + (appsNeed > 0 and appsNeed or 0) then
    out[#out + 1] = { kind = "morecards", i = rest, n = #list, x = x, y = y, w = W, h = L.ROW }
    y = y + L.ROW + L.GAP
  end
  if words then wordGrid(out, nApps, x, y, W, bottom - y, v.appSkip)
  else appGrid(out, nApps, x, y, W, bottom - y, v.appSkip, sw) end
end

--- The right side of a page (or the bottom of a tall one): the big button over its keys, from the bottom up.
local function actions(c, v, sw)
  local nk = on(sw, "keys") and (v.keys or 0) or 0
  if nk > 0 and c:left() >= L.KEY + Z.big + 2 * L.GAP then
    local per = fit(nk, c.w, 64)
    if (v.write or v.two) and nk > per and c:left() >= 8 * L.KEY then   -- (a conversation's answers, a page with `two`: all of them, on two lines)
      local first = ceil(nk / 2)
      if nk - first <= per then
        spread(c.out, "key", nk - first, c.x, c.y1 - L.KEY, c.w, L.KEY)
        for i = #c.out - (nk - first) + 1, #c.out do c.out[i].i = c.out[i].i + first end
        c.y1, nk = c.y1 - L.KEY - L.GAP, first
      end
    end
    local y = c.y1 - L.KEY
    c.y1 = y - L.GAP
    spread(c.out, "key", min(nk, per), c.x, y, c.w, L.KEY)
  end
  if v.big and not v.bigUp then c:bottom("big", Z.big) end
end

-- the line under a list: as many lines as it says (three at most)
local function sayHigh(v, w) return L.SAY * max(1, min(3, ceil((v.sayN or 0) * 5.4 / max(1, w - 4)))) end
--- Lines of icons (v.icons = how many in each), from the top down, while `keep` is left under them.
local function iconLines(c, v, keep, ih)
  for line, n in ipairs(v.icons or {}) do
    if n > 0 and c:left() >= ih + L.GAP + keep then
      local y = c.y0
      c.y0 = y + ih + L.GAP
      local each = (c.w - (n - 1) * L.GAP) / n
      for i = 1, n do c.out[#c.out + 1] = { kind = "icon", i = i, line = line, x = c.x + (i - 1) * (each + L.GAP), y = y, w = each, h = ih } end
    end
  end
end
--- The sizes of the number, the lines and the rows of icons with which the page stands in `room` (`more` = what else is in it).
local function iconFit(v, room, more)
  if not (v.icons or v.iconRows or v.number) then return L.ICON_FITS[2] end
  local ir, _ = v.iconRows or 0
  local rows, n = 0, 0                                                     -- (of a longer list its icons and three rows; the rest rolls)
  for i = 1, v.rows or 0 do
    if n == 3 then break end
    local under
    if v.lens then _, _, under = v.lens(i) end
    if under == "low" then rows = rows + L.LOW + 2 elseif under ~= "icons" then n, rows = n + 1, rows + (under and Z.row + L.LINE2 or Z.row) + 2 end
  end
  for _, z in ipairs(L.ICON_FITS) do
    if (v.number and z[1] + L.GAP or 0) + #(v.icons or {}) * (z[2] + L.GAP) + ir * (z[3] + 2) + rows + more <= room then return z end
  end
  return L.ICON_FITS[#L.ICON_FITS]
end
--- The settings: the search line, then a tile a tool, a little taller when there is room. More than fit: MORE, and back to the top.
local function tiles(out, v, x, y, W, bottom, sw)
  local c = column(out, x, y, W, bottom - y)
  if v.find then c:top("find", L.TAB_H) end
  local n, per = v.tiles, wordsAcross(W)
  local rows = ceil(n / per)
  local sh = sayHigh(v, W)
  if v.say and on(sw, "say") and c:left() - sh - L.GAP >= rows * (L.WORD_H + L.GAP) then c:bottom("say", sh) end
  local room = floor((c:left() + L.GAP) / (L.TILE_MIN + L.GAP))
  local high, skip, show = L.WORD_H, 0, rows
  if room >= rows then high = min(L.TILE_MAX, floor((c:left() + L.GAP) / rows) - L.GAP)
  else
    show = max(1, floor((c:left() - L.ROW) / (L.WORD_H + L.GAP)))
    skip = max(0, min(v.skip or 0, rows - show))
  end
  local each = (W - (per - 1) * L.GAP) / per
  for i = skip * per + 1, min(n, (skip + show) * per) do
    local k = i - skip * per - 1
    out[#out + 1] = { kind = "settile", i = i, x = x + (k % per) * (each + L.GAP), y = c.y0 + floor(k / per) * (high + L.GAP), w = each, h = high }
  end
  if show < rows then out[#out + 1] = { kind = "more", i = skip + show < rows and show or -1, x = x, y = c.y0 + show * (high + L.GAP), w = W, h = L.ROW } end
end
local function page(out, v, w, h, sw)
  v.bigUp = nil
  local x, W = Z.pad, w - 2 * Z.pad
  local y = head(out, x, 6, W, true, sw, v)
  local bottom = foot(out, x, h - 5, W, sw, v)
  if (v.tiles or 0) > 0 then return tiles(out, v, x, y, W, bottom, sw) end
  local nb = on(sw, "boxes") and (v.boxes or 0) or 0
  local nt = on(sw, "tabs") and (v.tabs or 0) or 0
  local hero = v.hero and (v.number or on(sw, "hero"))       -- (a number is not a picture: always there)
  if T.DeckShape(w, h) == "landscape" then
    if (v.apps or 0) > 0 and W >= 560 then
      local nx = rail(out, v.apps, x, y, bottom - y, v.appSkip, W >= L.RAIL_PAGE)
      W, x = W - (nx - x), nx
    end
    -- the list left, the detail right
    local lw = (v.rows or 0) > 0 and max(L.ROW_MIN_W, floor(W * (W >= 620 and 0.40 or 0.46))) or 0
    if lw > 0 then
      local c = column(out, x, y, lw, bottom - y)
      if nt > 0 then local ty = c.y0 c.y0 = ty + L.TAB_H + L.GAP spread(out, "tab", nt, x, ty, lw, L.TAB_H) end
      if v.find then c:top("find", L.TAB_H) end
      if v.strip and on(sw, "strip") then c:top("strip", L.STRIP) end
      if v.say and on(sw, "say") then c:bottom("say", sayHigh(v, lw)) end
      local ih = iconFit({ rows = v.rows, iconRows = v.iconRows, lens = v.lens }, c:left(), 0)[3]
      if v.smooth then glideList(out, "row", v.rows, v, x, c.y0, lw, c:left(), ih)
      else rowList(out, "row", v.rows, x, c.y0, lw, c:left(), 0, v.skip, v.lens, ih) end
      x, W = x + lw + L.GAP * 2, W - lw - L.GAP * 2
    end
    local c = column(out, x, y, W, bottom - y)
    actions(c, v, sw)
    if lw == 0 then                                          -- (no list: its tabs and its search stand over the words)
      if nt > 0 and c:left() >= L.TAB_H then local ty = c.y0 c.y0 = ty + L.TAB_H + L.GAP spread(out, "tab", nt, x, ty, W, L.TAB_H) end
      if v.find and c:left() >= L.TAB_H then c:top("find", L.TAB_H) end
    end
    local z = iconFit({ number = v.number, icons = v.icons }, c:left(), nb > 0 and L.BOX_H + L.GAP or 0)
    if hero and v.number and c:left() >= L.NUMBER_MIN then c:top("hero", z[1]) hero = nil end
    iconLines(c, v, 0, z[2])
    if nb > 0 and c:left() >= L.BOX_H then
      c.y0 = c.y0 + boxLines(out, nb, x, c.y0, W, 62, c:left() >= 2 * (L.BOX_H + L.GAP) + L.LINE)
    end
    if (v.textLines or 0) > 0 and c:left() >= L.LINE + 8 then c:top("text", min(v.textLines * L.LINE + 8, c:left() - (hero and L.HERO_MIN or 0) > L.LINE + 8 and c:left() - (hero and L.HERO_MIN or 0) or c:left())) end
    if hero and c:left() >= L.HERO_MIN then c:top("hero", c:left()) end
    return
  end
  local c = column(out, x, y, W, bottom - y)
  if Z.tabs and nt > 0 then                                  -- (the look has them at the foot, where the thumb is)
    c.y1 = c.y1 - Z.tabs
    out[#out + 1] = { kind = "tabbar", x = x, y = c.y1, w = W, h = Z.tabs, under = true }
    spread(out, "tab", nt, x + 3, c.y1 + 3, W - 6, Z.tabs - 6)
    c.y1, nt = c.y1 - L.GAP - 2, 0
  end
  v.bigUp = Z.bigTop and v.big and not hero or nil           -- (over a picture it stays at the foot)
  if v.bigUp then c:top("big", Z.big) c.y0 = c.y0 + 2 end
  local low = v.write and v.find and c:left() >= 3 * L.TAB_H or nil      -- (a line to WRITE on: at the foot, under its quick answers)
  if low then c:bottom("find", L.TAB_H) end
  actions(c, v, sw)
  local sh = sayHigh(v, W)
  local worth = v.icons and 2 or 4
  if hugs then worth = min(worth, v.rows or 0) end          -- (a window as high as its rows need not keep room for more)
  if v.say and on(sw, "say") and c:left() >= sh + (hugs and worth or 4) * (Z.row + 2) then c:bottom("say", sh) c.y1 = c.y1 - 3 end      -- (3: a row cut at the edge stood on it)
  -- what the list needs to be worth having; the picture takes what is over
  local need = (v.rows or 0) > 0 and worth * (Z.row + 2) or 0       -- (lines of icons go first: the list still rolls)
  local mids = (nb > 0 and L.BOX_H + L.GAP or 0) + (nt > 0 and L.TAB_H + L.GAP or 0) + (v.find and not low and L.TAB_H + L.GAP or 0) + ((v.strip and on(sw, "strip")) and L.STRIP + L.GAP or 0)
  local fitted
  -- A PICTURE THAT GOES WITH ITS LIST (25 Dec 2026, Arn in the store: "when i scroll down the picture stays on top"): it and the words under it lie
  -- on the sheet over the first row (`rides`), so a turn of the wheel takes them along.
  local ride = hero and v.ride and v.smooth and not v.number and (v.rows or 0) > 0 and W < 2 * L.ROW_MIN_W + 160 or nil
  if hero and v.number then
    fitted = iconFit(v, c:left(), mids)
    if c:left() >= fitted[1] + need then c:top("hero", fitted[1]) end
    iconLines(c, v, need + mids, fitted[2])
  elseif hero and not ride then
    local room = c:left() - need - mids
    local k = v.roll or 0                                    -- (0 = the whole picture, 1 = rolled up to its band; between = rolling)
    if v.rollOff and k >= 1 then                             -- (its words only say the title again: rolled up = gone, the page has the room)
    elseif room >= L.HERO_MIN then
      local full = min(floor(h * (v.share or L.HERO_SHARE)), room - L.GAP)
      if v.rollOff and k > 0 then c:top("hero", max(L.ROLL_LEAST, floor(full * (1 - k) + 0.5))) else
      c:top("hero", k > 0 and max(L.ROLL_BAND, floor(full - (full - L.ROLL_BAND) * k + 0.5)) or full) end
    elseif k >= 1 and room >= L.ROLL_BAND + L.GAP then c:top("hero", L.ROLL_BAND) end
  end
  if nb > 0 and c:left() >= L.BOX_H + need then
    c.y0 = c.y0 + boxLines(out, nb, x, c.y0, W, 56, c:left() >= 2 * (L.BOX_H + L.GAP) + need + L.TAB_H)
  end
  if nt > 0 then
    local ty = c.y0
    c.y0 = ty + L.TAB_H + L.GAP
    spread(out, "tab", nt, x, ty, W, L.TAB_H)
  end
  if v.find and not low and c:left() >= L.TAB_H then c:top("find", L.TAB_H) end
  if v.strip and on(sw, "strip") then c:top("strip", L.STRIP) end
  if (v.textLines or 0) > 0 and not ride and c:left() >= L.LINE + 8 then
    local th = min(v.textLines * L.LINE + 8, c:left())
    -- (a row cut off under airy words, 23 Dec: the third of Nav's settings, 2 px short. Not all of them fit: the words stand close)
    if (v.rows or 0) > 0 and rowList({}, "row", v.rows, x, 0, W, c:left() - th - L.GAP, 0, 0, v.lens) < v.rows then th = min(th, v.textLines * L.TIGHT + 6) end
    c:top("text", th)
  end
  if (v.rows or 0) > 0 and c:left() >= Z.row then
    -- a wide portrait deck lists in two columns
    if W >= 2 * L.ROW_MIN_W + 160 then
      local half = (W - L.GAP) / 2
      local room = max(1, floor((c:left() + 2) / (Z.row + 2)))
      local skip = max(0, min(v.skip or 0, v.rows - 2 * room))
      rowList(out, "row", min(v.rows - skip, room), x, c.y0, half, c:left(), skip)
      if v.rows - skip > room then rowList(out, "row", min(v.rows - skip - room, room), x + half + L.GAP, c.y0, half, c:left(), skip + room) end
    else
      if v.smooth then
        local on_, pad = {}, 0
        if ride then
          local full = min(floor(h * (v.share or L.HERO_SHARE)), c:left() - Z.row)
          if full >= L.HERO_MIN then on_[1], pad = { kind = "hero", y = 0, h = full }, full + L.GAP end
          if (v.textLines or 0) > 0 then on_[#on_ + 1] = { kind = "text", y = pad, h = v.textLines * L.LINE + 8 } pad = pad + v.textLines * L.LINE + 8 + L.GAP end
        end
        glideList(out, "row", v.rows, v, x, c.y0, W, c:left(), fitted and fitted[3], pad)
        for _, o in ipairs(on_) do o.x, o.w, o.y, o.rides = x, W, c.y0 + o.y - v.list.px, true out[#out + 1] = o end
        return
      end
      rowList(out, "row", v.rows, x, c.y0, W, c:left(), 0, v.skip, v.lens, fitted and fitted[3])      -- (headroom: the first head stands up too)
    end
  end
end

--- One step at a time (the probe deck's flow): the progress, the card (its words, its button, back / skip / next), the list.
local function stepCard(out, c, v, sw)
  local inner = 8
  local lines = max(1, min(v.textLines or 2, 5))
  local noteH = v.note and L.NOTE + 2 or 0
  local nk = min(v.keys or 0, 3)
  local need = inner + L.NOTE + 4 + lines * L.LINE + noteH + L.BIG + L.GAP + (nk > 0 and L.KEY + L.GAP or 0) + L.LINK + inner
  while need > c:left() and lines > 1 do lines, need = lines - 1, need - L.LINE end
  if need > c:left() and noteH > 0 then need, noteH = need - noteH, 0 end
  if need > c:left() and nk > 0 then need, nk = need - L.KEY - L.GAP, 0 end
  local x, w = c.x + inner, c.w - 2 * inner
  local y = c.y0 + inner
  out[#out + 1] = { kind = "stepcard", x = c.x, y = c.y0, w = c.w, h = need, under = true }
  out[#out + 1] = { kind = "stephead", x = x, y = y, w = w, h = L.NOTE }
  y = y + L.NOTE + 4
  out[#out + 1] = { kind = "steptext", x = x, y = y, w = w, h = lines * L.LINE, lines = lines }
  y = y + lines * L.LINE
  if noteH > 0 then out[#out + 1] = { kind = "stepnote", x = x, y = y, w = w, h = L.NOTE } y = y + noteH end
  out[#out + 1] = { kind = "big", x = x, y = y, w = w, h = L.BIG }
  y = y + L.BIG + L.GAP
  if nk > 0 then spread(out, "key", nk, x, y, w, L.KEY) y = y + L.KEY + L.GAP end
  spread(out, "link", 3, x, y, w, L.LINK)
  c.y0 = c.y0 + need + L.GAP
end

local function steps(out, v, w, h, sw)
  local x, W = Z.pad, w - 2 * Z.pad
  local y = head(out, x, 6, W, true, sw, v)
  local bottom = foot(out, x, h - 5, W, sw, v)
  local list = on(sw, "list")
  if T.DeckShape(w, h) == "landscape" then
    local lw = list and max(L.ROW_MIN_W, floor(W * 0.40)) or 0
    out[#out + 1] = { kind = "progress", x = x, y = y, w = W, h = L.PROG }
    y = y + L.PROG + L.GAP
    if list then
      if v.smooth then glideList(out, "step", v.steps or 0, v, x, y, lw, bottom - y)
      else rowList(out, "step", v.steps or 0, x, y, lw, bottom - y, 0, v.skip, v.lens) end
      x, W = x + lw + 2 * L.GAP, W - lw - 2 * L.GAP
    end
    local c = column(out, x, y, W, bottom - y)
    stepCard(out, c, v, sw)
    if v.hero and on(sw, "hero") and c:left() >= L.HERO_MIN then c:top("hero", c:left()) end
    return
  end
  local c = column(out, x, y, W, bottom - y)
  c:top("progress", L.PROG)
  local lineCard = 8 + L.NOTE + 4 + min(v.textLines or 2, 5) * L.LINE + (v.note and L.NOTE + 2 or 0) + L.BIG + L.GAP + L.LINK + 8 + ((v.keys or 0) > 0 and L.KEY + L.GAP or 0)
  if v.hero and on(sw, "hero") then
    local room = c:left() - lineCard - L.GAP - (list and 3 * (Z.row + 2) or 0)
    if room >= L.HERO_MIN then c:top("hero", min(floor(h * (v.share or L.HERO_SHARE)), room - L.GAP)) end
  end
  stepCard(out, c, v, sw)
  if list and c:left() >= Z.row then
    if v.smooth then glideList(out, "step", v.steps or 0, v, x, c.y0, W, c:left())
    else rowList(out, "step", v.steps or 0, x, c.y0, W, c:left(), 0, v.skip, v.lens) end
  end
end

--- The switches: presets, a group head and its rows, the size sliders at the bottom.
local function switches(out, v, w, h, sw)
  local x, W = Z.pad, w - 2 * Z.pad
  local y = head(out, x, 6, W, true, sw, v)
  local bottom = foot(out, x, h - 5, W, sw, v)
  local c = column(out, x, y, W, bottom - y)
  local py = c.y0
  c.y0 = py + L.KEY + L.GAP
  spread(out, "preset", 3, x, py, W, L.KEY)
  for i = 2, 1, -1 do                                        -- (its number, a key less and a key more: 24 Dec, they could only be read)
    local b = c:bottom("slider", L.ROW, { i = i })
    b.w = b.w - 2 * (L.ROW + L.GAP)
    for k = 1, 2 do out[#out + 1] = { kind = "nudge", group = i, i = k, x = b.x + b.w + L.GAP + (k - 1) * (L.ROW + L.GAP), y = b.y, w = L.ROW, h = L.ROW } end
  end
  -- the rows flow down, then into the next column
  local all = {}
  for g, n in ipairs(v.groups or {}) do
    all[#all + 1] = { head = g }
    for i = 1, n do all[#all + 1] = { group = g, i = i } end
  end
  local cols = fit(4, W, 200)
  -- (one under another: they glide. Arn, 23 Dec: "it should start bouncing when the last thing on the list is at the bottom, not when its the only line")
  if v.smooth and cols == 1 then
    return glide(out, v, #all, x, c.y0, W, c:left(), 0, function(k) return all[k].head and L.NOTE or L.ROW end, function() return 0 end,
      function(k) local a = all[k] return { kind = a.head and "swhead" or "switch", group = a.head or a.group, i = a.i } end)
  end
  local each = (W - (cols - 1) * L.GAP) / cols
  local col, yy = 0, c.y0
  -- what does not fit is one press away: the last place says MORE (the wheel and the pad's triggers do the same)
  local skip = max(0, min(v.skip or 0, #all - 1))
  for k = skip + 1, #all do
    local a = all[k]
    local ph = a.head and L.NOTE or L.ROW
    if yy + ph > c.y1 then col, yy = col + 1, c.y0 end
    local lastCol = col == cols - 1
    local rest = #all - k
    if col >= cols or yy + ph > c.y1 or (lastCol and rest > 0 and yy + ph + 2 + L.ROW > c.y1) then
      col = min(col, cols - 1)
      local ry = min(yy, c.y1 - L.ROW)
      if col < cols and ry >= c.y0 then out[#out + 1] = { kind = "more", i = k - skip - 1, x = x + col * (each + L.GAP), y = ry, w = each, h = L.ROW } end
      break
    end
    out[#out + 1] = { kind = a.head and "swhead" or "switch", group = a.head or a.group, i = a.i, x = x + col * (each + L.GAP), y = yy, w = each, h = ph }
    yy = yy + ph + 2
  end
end

local VIEWS = { home = home, page = page, steps = steps, switches = switches }

--- The boxes of a view at a size. The size is clamped first; the second and third answers say what it became.
function T.DeckLayout(view, w, h, sw, slots)
  hugs = view and view.hug or false
  if hugs then w, h = max(w, L.MIN_W), max(h, L.HUG_H) else w, h = T.DeckClamp(w, h) end
  Z = slots or ASWAS
  local out = {}
  local fn = VIEWS[view and view.kind or "home"] or home
  fn(out, view or {}, w, h, sw)
  hugs = false
  return out, w, h
end

--- AS HIGH AS WHAT IS IN IT (24 Dec 2026, Arn on a pulled-out window: "the pop out window has a lot of empty space"): the page laid out in
--- `h`, its widest empty band taken out, and laid out again: every box must still be there and as high as it was. A page that fills its
--- room (a picture, a list that rolls, a conversation) keeps `h`.
L.HUG_H = 90
function T.DeckHug(view, w, h, sw, slots)
  if view.write then return h end
  local function try(at) view.hug, view.list = true, nil return T.DeckLayout(view, w, at, sw, slots), view.list end
  local was, list = try(h)
  if list and list.max > 0 then return h end
  local bands = {}
  for _, o in ipairs(was) do if not o.under then bands[#bands + 1] = o end end
  table.sort(bands, function(a, b) return a.y < b.y end)
  local low, gap = 0, 0
  for i, o in ipairs(bands) do
    if i > 1 then gap = max(gap, o.y - low) end
    low = max(low, o.y + o.h)
  end
  local spare = gap - 2 * L.GAP
  if spare < 8 then return h end
  for _, share in ipairs({ 1, 0.85, 0.65, 0.4 }) do                 -- (some pages spread out where there is room: a little less then)
    local at = ceil(h - spare * share)
    local now, l = try(at)
    local same = at >= L.HUG_H and #now == #was and not (l and l.max > 0)
    for i = 1, same and #now or 0 do
      local a, b = now[i], was[i]
      if a.kind ~= b.kind or a.i ~= b.i or math.abs(a.h - b.h) > 0.5 or a.cut then same = false break end
    end
    if same then return at end
  end
  return h
end
