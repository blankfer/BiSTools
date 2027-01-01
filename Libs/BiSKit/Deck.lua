--[[
  BiSTheme / Deck.lua  --  ONE DECK FOR EVERY BiS ADDON (21 Nov 2026, v0: the skin).

  Arn, 21 Nov: "unifed ui", "this makes api our apps way easier", "we can put a bis memoris live cardd", "from the start
  rezisable and toggles", "in raid nights it changes profiles to raid bis guild and other stuff", "landscape can scale things to
  fulll screen and portrait can be our minimized mode". The plan: BiSTools/dev/DECK.md; where everything goes: DeckLayout.lua
  (pure, swept by dev/decklayout.lua); the research: BiSTools/dev/DECK-RESEARCH-KIT.md.

  AN ADDON HANDS IN DATA, NEVER A FRAME - that is its API:
    local H = BiSTheme.Deck.Register{
      owner = "BiSTools", key = "bosses", name = "Bosses", icon = "Bo", order = 10,
      card = { prio = fn -> number | nil (nil = no card now), lines = fn -> { title, note, value, right, ink, hot = true, list = { { left, right }, ... } (a large card's own lines, three at most) },
               buttons = fn -> { { word, fn }, ... }, profiles = { Dungeon = true } },
      page = { title = fn, kicker = fn, boxes = fn -> { { word, value, ink, fn = a press on it, tip } }, tabs = fn -> { "BOSSES", "QUESTS" },
               rows = fn(tab) -> { { text, right, mark | pic = the game's picture, ink, done, act = button, verb = the word on its chip, side = button, less, more, tip, head = true (a heading), gone = fn (right-click puts it away), card = key (rows in one rounded box), cardInk,
                 frac = 0-1 (a thin bar under its words), fracInk, squares = { ink, ... } + pick = fn(i) + lit = i (a line of D.SQUARES small squares, a press picks one) } },
               big = fn(tab) -> button, keys = fn(tab) -> { button }, find = fn(tab) -> { hint, get, set, enter } (a search line),
               text = fn -> string, say = fn -> string, tick = true (its words change by the second while it is open),
               hero = fn -> { art = "radio", big, small, left, right, frac 0-1, ticks, at (the needle), on, fn } (ours only: the picture on top),
                 art = "nav": the big arrow (DeckNav.lua),
                 art = "paint": { file, aspect = the picture's own width / height, cut = { l, r, t, b } (where it sits in its file),
                 focus = { x, y } 0-1 (what stays in view), big, small, right, creature / display (a 3D one stood on it) },
               steps = fn -> { { phase, text, note, button, done } } },
      dock = { word = "FIND", fn = fn, hot = fn }, badge = fn -> number, store = fn -> table (its own saved table),
      card.when = "news" (default: it comes by itself when prio answers) | "use" (only after you did something in the app - opening
        it and leaving is a peek), card.alive = fn -> is there still something to show?, card.tick = true (its words change by
        the second); prio / lines are handed `true` when the card is pulled out; a button with peek = true is not "use"
      state = fn -> "on" | "off" | "missing" (default on), about = words, turnOn = button,   -- not on: gray, opens what it is
      open = fn (the icon runs this instead of a page), dev = true (a tool of ours: gray, last), hidden = true (no icon),
      page.tour = { { text, note }, ... }                  -- IGNORED since MINOR 4 (24 Nov 2026: no first-visit card)
    }
    H:Dirty()                                            -- something changed: painted at the next beat, only while shown
  THE SEARCH LINE'S BRAIN (26 Dec 2026, Arn: "if shell is installed i want to be able to do from this window too - it powers up the search bar - powered by pws"):
    BiSTheme.Deck.Brain{ id = "BiSShell:ask" (a registered app: its page is where the answer stands), ask = fn(words), hint = "search or ask", by = "powered by PWS" }
  Nobody did: home's line finds apps, as before.
  A button = { word, fn = function } - or macro / item / spell: those are SECURE and wait for the overlay (below).

  THE SKIN IS PLAIN. Nothing secure stands on it or hangs from it, so it may resize, flip, dim and hide in a fight - the boss
  phone holds its secure rows itself and freezes at every pull. The macro / item / spell buttons will stand on their own
  root on UIParent, laid over the skin by numbers, hidden by the client in a fight (research: "the one decision that shapes
  the rest"; probed by Arn, 22 Nov: DeckOverlay.lua). With the switch "Cast and target buttons" off, such a button is drawn but dim.

  WHOEVER LOADS FIRST ONLY REGISTERS. The frame is built at the first Show after PLAYER_LOGIN, by the newest copy (a frame an
  older copy built is retired). Every callback of an addon is pcalled: an error is counted, said once to the error handler
  with the owner's name, and after three the card or page says so - it never takes the deck down. Hidden, nothing runs.
]]
BiSTheme = BiSTheme or {}
local T = BiSTheme
local MINOR = 65                        -- 65 (1 Jan 2027): a labelled row with a switch or a key says its line whole, on two lines when it has to (D.Deep); 64 (30 Dec): the search line offers what you may mean (DeckFind.lua): rows on home, grey letters, Tab, arrows; 63 (29 Dec): in a fight it stays as it is and can be used (D.Fight); 62 (27 Dec): a bubble is as high as its words really are (D.BubbleLines); 61 (26 Dec): the search line may have a brain (D.Brain), the side key held = slide to power off; 60 (26 Dec): the letters are Letters.lua's: every line written there, fitted, the choice on the Look page; 59 (25 Dec): a surface may draw itself (DeckScreen.lua); 58 (25 Dec): round corners are Glass.lua's, a look that changes is told to every window; 57 (25 Dec): the words on a painted picture have all the room its number leaves; 56 (25 Dec): a row's words fit their room (rowRoom, underLine, `bits`); 55 (25 Dec): Settings > Reset, one door to the store; 54 (25 Dec): it opens where its header lies (D.FromHead); 53 (25 Dec): how it looks is picked on the Look page alone (D.SwitchGroups); 52 (25 Dec): a picture that goes with its list (hero.ride); an addon you do not have is in the store, not on home; D.alone; 51 (25 Dec): SETTINGS and back for an app without any; clean pictures without figures; 50 (25 Dec): a bar with an arrow, a picture, how far; page.fight is told the kind; 49 (24 Dec): THE STORE (DeckStorePage.lua): the foot of home says STORE, Settings = the phone's own; 48 (24 Dec): a sign of an app's own by the clock (PAINT.mark, D.StatusMark); 47 (24 Dec): a family's apps = a bar of signs over the foot (PAINT.part), the folded card opens its app and its x puts it away; 46 (24 Dec): a key's `best` = it glows, the one to press (D.Halo); 45 (24 Dec): a key's and a row's `tel` = the green telephone; room for the call in the pill (DeckTalk.lua); 37 (24 Dec): smooth edges, whole dots, one SETTINGS; 36 (24 Dec): SIZE and HEIGHT have keys (D.SetScale); no corner on a locked phone; its own layers, nothing of another window between them; class names readable at night; 35 (24 Dec): a picture that only says the title again rolls away whole (hero.gone); 34 (24 Dec): heads small, in a round frame; what goes on stands in the pill (DeckLive.lua), AFK locks it; 33 (24 Dec): two quick clicks on the home bar lock it; 32 (24 Dec): the list stands and is painted once, not twice in one frame; 31 (23 Dec): the wallpaper as glass, the locked phone (DeckWall.lua); 30 (23 Dec): a row that comes in is drawn alone; steps and switches glide; 29 (23 Dec): a list of rows glides (DeckScroll.lua); 28 (23 Dec): a row's `gone` = right-click puts it away; the page you were on is there again after a /reload; 26 (23 Dec): the pill pulls down (DeckRing 5, DeckNotify): notifications; 25 (23 Dec): a bubble's `link` = the game's own tooltip; 24 (23 Dec): shift-click puts a link in the line you type in (D.TakeLink); 23 (23 Dec): a row's and a page's `face`, a real head (DeckFace.lua); 22 (23 Dec): a row's `dot` (a colour on its picture's corner), a page's kickInk; 21 (23 Dec): a page that stays in a fight (page.fight, a key's `fight`); 20 (23 Dec, several apps at once): POP OUT, D.Showing, an app that is out comes to the front; 19 (23 Dec, Messages): bubbles (a row's `bubble`), a line to write on (find.low), a page that opens at its end (page.last)
-- 18                                          -- 18 (23 Dec, BiS> OS): the body and the looks (DeckLook.lua: Glass, Cards, Quiet, light / dark / auto); the Look page
--                                          -- 17 (23 Dec): the phone rings (DeckRing.lua; a fight silences it); 16 (23 Dec): the big arrow (DeckNav.lua; hero.share); 15 (22 Dec, Arn: "build the tiles one in the phone"): every setting in the phone (D.SettingsFrom, D.OpenSettings), a row with a switch pill (row.sw), its choices in sight (row.seg), words from the left edge (row.flush); 14 (22 Dec, his screenshot): a card's edge and its fill on one frame, a bar's fill over its ground, a pressed square inside its edge: all in a sure order; 13 (22 Dec, the Recipes app): a number box may be pressed (box.fn / box.tip), a row may carry a thin bar (row.frac 0-1) or be a line of squares (row.squares, row.pick); 12 (22 Dec, Arn: "why are some white and some blue, and in the mock up they are red and green"): a row's right words may carry colour codes, measured without them (D.Bare); rows sharing `card` sit in one rounded box ("rounded boxes so i know where one card starts and one ends", D.CardBoxes); 11 (22 Dec, Arn: "after being in the screen for 5 sec auto hide the picture"): a painted picture rolls up (D.RollTo); 10 (21 Dec, Arn: "alphabetical order please also somehing to pin to top of the list"): apps A to Z, right-click pins one on top (D.Pinned / D.TogglePin), a catalogue icon steps aside for the addon's own app of that name; 9 (21 Dec, home in words): apps as WORDS, SETTINGS said, ROUND corners (D.Rounded); 8 (21 Dec, redo step 2): folded = THE HEADER (D.Foot, SURVIVOR's look); 7 (21 Dec, the BiS Tools redo): a PAINTED picture on top (hero art = "paint", D.Cover); 2 (23 Nov): an icon's pop-out list (b.fly); 3: x / Escape fold it to its foot; 4 (24 Nov): no first-visit card; 5 (25 Nov): every picture sets its own crop (D.Crop); 6 (21 Dec): a 3D model hides while the deck or the interface is faded (D.ModelAway)
if (T.DECK_MINOR or 0) >= MINOR and T.DECK_READY then return end
if not T.DeckLayout or not T.DeckLook or not T.Letters then return end      -- the layout, the looks and the letters go first
T.DECK_MINOR, T.DECK_READY = MINOR, nil

local D = T.Deck or {}
T.Deck = D
D.defs = D.defs or {}                                     -- owner:key -> def (kept across copies)
D.MINOR = MINOR
-- THE SURFACES: the phone (D.mainSurf) and every app pulled out of it (DeckWindows.lua) are painted by the same code. What belongs
-- to one of them stands in D while it is its turn; D.On(surface, fn) is the only way to take a turn.
D.mainSurf = D.mainSurf or {}
D.surf = D.surf or D.mainSurf
local SURF = { "frame", "page", "W", "H", "shape", "skip", "skipAt", "grip", "dirty", "ticking", "cardSkip", "appSkip",
  -- (23 Dec, Arn on a page's picture: "clicking this is not rolling it up": Nav's window, painted each second, wiped the phone's)
  "roll", "fly", "flyAt", "flyPlate", "lastAt", "list", "glide", "barAt" }
local function turn(from, to)
  for _, k in ipairs(SURF) do from[k] = D[k] D[k] = to[k] end
  if from.def then from.tab = from.def.tab from.def.tab = from.keepTab end      -- (a window has its own tab of the app)
  if to.def then to.keepTab = to.def.tab to.def.tab = to.tab end
  D.surf = to
end
function D.On(s, fn, ...)
  local cur = D.surf
  if cur == s or not s then return fn(...) end
  turn(cur, s)
  local fine, a, b = pcall(fn, ...)
  turn(s, cur)
  if not fine then error(a, 0) end
  return a, b
end
--- Run by the phone itself, whoever asks.
function D.Phone(fn, ...) return D.On(D.mainSurf, fn, ...) end
D.LEVEL = 100                                             -- (its pieces take the next few levels: the game's AddOn List, on the same layer, stood BETWEEN them, 24 Dec)
D.STRATA, D.FIGHT_STRATA = "HIGH", "LOW"                   -- over the bars and cards (22 Nov: the healing bars drew through it); in a fight under them
local HOMES = { portrait = { 260, 462 }, landscape = { 600, 420 } }
D.HOME = HOMES.portrait                                   -- (a pulled-out window is as wide: DeckWindows.lua)
D.PROFILES = { "Leveling", "Dungeon", "Raid night", "Town", "PvP" }
D.BEAT = 1                                                -- seconds between paints of a dirty, shown deck
-- A PAINTED PICTURE ROLLS UP (Arn, 22 Dec 2026: "the picture actually takes a lot of space if i click the consume words under the
-- picture roll it up ... after being in the screen for 5 sec auto hide the picture cool animation"): a page's painting shows for
-- D.ROLL_AFTER s, then rolls up to its band of words (DeckLayout's ROLL_BAND), dimming as it goes, the page sliding up under it.
-- A click on it rolls it up or down; rolled down by you, it stays for this visit. Every page visit starts with the whole picture.
-- COST: nothing extra while still (the auto roll is looked at in the deck's own 1 s beat); a paint a frame for D.ROLL_SECS.
-- Never in a fight (secure keys would move).
D.ROLL_AFTER, D.ROLL_SECS, D.ROLL_DIM = 0.25, 0.45, 0.55   -- (0.25: Arn, 23 Dec: "cut it down to 0.25 seconds it almost never needs to show"; it was 5)
D.AFTER_FIGHT = "Locked by the game in a fight. It is back right after."
D.LEAVE, D.TOWN_WAIT, D.RAID_KEEP = 10, 5, 600            -- seconds: before an instance's profile is dropped; into town; after a raid
D.ERRORS = 3
D.SCALE = 1.25                                            -- (the screen not told: this)
D.FONT = "Fonts\\ARIALN.TTF"                              -- (for who asks from outside; the phone itself writes with T.Letters.Set)
local LT = T.Letters

-- the deck's black and its card, and any name an older palette lacks (a name T.rgb does not know would come out as ink)
T.hex = T.hex or {}
for k, v in pairs({ ground = "08060d", card = "151020", sunken = "221d3c", line = "2a2446", line2 = "3a3260", ink = "ece8f6", ink2 = "c6bedd",
  dim = "8e86a6", accent = "b980ff", accentSoft = "2c2148", good = "4fd0cf", green = "8fe3a8", gold = "e5c04a", warn = "f08cb0", red = "ff6b5a",
  uncommon = "5fd06f", rare = "5fa8f0", epic = "c08cff" }) do   -- (an item's quality: BiSTheme.lua's own; an embedded kit had only the blue)
  if not T.hex[k] then T.hex[k] = v end
end
-- THE LOOKS (DeckLook.lua has them all: colours, grounds, corners, where the parts stand). Every look is the same names in other
-- colours, so nothing on the deck knows which is on; dev/deck.lua measures each one's contrast. Kept: st.theme = the look (none =
-- Dark), st.mode = "light" / "dark" (none = auto, the PC's clock), st.clear = High contrast. A FIGHT HOLDS A CHANGE: it would move
-- the drawing out from under the secure buttons, so it waits for the fight's end.
local LK = T.DeckLook
D.THEMES = LK.THEMES
--- Light or dark now: what you picked, else the PC's clock.
function D.IsDay()
  local mode = D.Store().mode
  if mode == "light" or mode == "dark" then return mode == "light" end
  if D.dayNow == nil then D.dayNow = LK.Day(tonumber(date and date("%H"))) end
  return D.dayNow
end
--- Easier to read, one setting: picked on the Look page (`clear`), or by the switch of a kit alone (`easy.strong`, also what an older save has).
function D.IsClear() local st = D.Store() return (st.clear or type(st.easy) == "table" and st.easy.strong) and true or false end
function D.Theme() local st = D.Store() return LK.Resolve(st.theme, D.IsDay(), D.IsClear()) end
local NONE = { r = {}, faces = {} }
--- The shapes of the look that is on (never nil: a look from before has none of its own).
function D.Shape() return D.Theme().shape or NONE end
--- The corner of a kind of piece.
function D.Rad(kind, was) local r = D.Shape().r return r[kind] or r.piece or was or D.RADIUS[kind] or D.RADIUS.piece end
--- One change of the look (`what` = "theme", "mode", "clear"): at once, or after the fight. Answers false for a name it does not know.
function D.SetLook(what, value)
  if D.fight then
    D.lookWant = D.lookWant or {}
    D.lookWant[what] = value == nil and false or value
    return true
  end
  local st = D.Store()
  if what == "mode" then st.mode = value ~= "auto" and value or nil else st[what] = value or nil end
  if what == "clear" and type(st.easy) == "table" then st.easy.strong = nil end
  D.dayNow = nil
  D.Save()
  D.Skin()
  D.Dirty(true)
  return true
end
function D.SetTheme(key)
  for _, t in ipairs(D.THEMES) do if t.key == key then return D.SetLook("theme", key ~= "dark" and key or nil) end end
  return false
end
LT.OnChange(function() D.Dirty(true) end)
--- What waited for the fight's end, and the clock: day became night. Looked at on the deck's own slow beat and its rare events.
function D.LookCheck()
  if D.fight then return false end
  D.ScaleLook()
  local want = D.lookWant
  D.lookWant = nil
  if want then for what, value in pairs(want) do D.SetLook(what, value or nil) end end
  local was = D.dayNow
  D.dayNow = nil
  if was == nil or was == D.IsDay() or D.Store().mode or not D.Theme().shape then return want and true or false end
  D.Skin()
  D.Dirty(true)
  return true
end
local skin                                                -- the colours of the look that is on (nil = the family's own)
local readable = {}                                       -- a class's colour by day, worked out once
local rgb
function rgb(name)
  -- a CLASS as a colour (22 Nov 2026, the colour pass: names in their class's colour, the class always said in words too)
  local cc = type(name) == "string" and name:match("^%u+$") and RAID_CLASS_COLORS and RAID_CLASS_COLORS[name]
  if type(cc) == "table" and type(cc.r) == "number" then
    if not skin or not D.dayLook and not D.nightOn then return cc.r, cc.g, cc.b end
    local x, on = readable[name], D.dayLook and skin.sunken or D.nightOn      -- (a priest's white on a white phone: made dark enough to read; a shaman's blue at night: light enough)
    if not x or x.on ~= on then x = { LK.Readable(cc.r, cc.g, cc.b, on, not D.dayLook) } x.on = on readable[name] = x end
    return x[1], x[2], x[3]
  end
  local over = skin and skin[name]
  if not over and LK.ALIAS[name] then return rgb(LK.ALIAS[name]) end
  if T.rgb and not over then return T.rgb(name) end
  local h = over or T.hex[name] or T.hex.ink
  return tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255
end
--- A ground by its name: solid, or (the look "Wallpaper") a pane of white the picture shows through. r, g, b, alpha.
local function ground(name, a)
  local p = D.glassy and D.Shape().pane
  p = p and p[name]
  local r, g, b = rgb(p and "pane" or name)
  return r, g, b, p and p[D.dayLook and 2 or 1] or a or 1
end
local function own(hex) return tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255 end

D.ICON_CROP = { 0.08, 0.92, 0.08, 0.92 }                       -- art (texture coords, not a colour)
--- EVERY PICTURE SAYS ITS OWN CROP (25 Nov 2026, Arn's shot: Rivals black, Social and BG zoomed blocks, Party a cyan
--- slash, "the icons sometimes"). The pieces are pooled across kinds: a row that showed a class's circle cut out of the
--- class sheet (r.coords) kept that crop, and the app or icon painted next into the same piece drew ITS art through the
--- leftover corner. Each painter now sets the crop it wants, every time (cached, so a repaint costs nothing).
function D.Crop(pic, co)
  co = co or D.ICON_CROP
  if pic.crop ~= co then pic.crop = co pic:SetTexCoord(co[1], co[2], co[3], co[4]) end
end
D.WHOLE = { 0, 1, 0, 1 }                                   -- art
D.CLASS_SHEET = "Interface\\TargetingFrame\\UI-Classes-Circles"
--- A class's picture for a row: pic, coords (nil, nil when the client has no sheet for it).
function D.ClassPic(class)
  local co = type(class) == "string" and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class:upper()]
  if type(co) ~= "table" then return nil, nil end
  return D.CLASS_SHEET, { co[1], co[2], co[3], co[4] }
end

local function plain(v) if v == nil or (issecretvalue and issecretvalue(v)) then return nil end return v end
--- words as they show: colour codes (|cffRRGGBB ... |r) take no room, so a measure never counts them
function D.Bare(s) return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function ask(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a, b = pcall(fn, ...)
  if not ok then return nil end
  return plain(a), plain(b)
end
local function fighting() return ask(InCombatLockdown) and true or false end

-- WHAT THE ADDONS HANDED IN -----------------------------------------------------------------------------------------

--- An addon's answer, caught: nil when it broke (counted; said once; parked after D.ERRORS).
function D.Call(def, part, fn, ...)
  if type(fn) ~= "function" then return fn end
  if def.parked then return nil end
  local ok, a, b = pcall(fn, ...)
  if ok then return a, b end
  if D.trying then D.trying = tostring(a) return nil end      -- (the store's look at an app you do not have: nothing is counted against it)
  def.errors = (def.errors or 0) + 1
  if def.errors == 1 and geterrorhandler then pcall(geterrorhandler(), "BiS> Deck, " .. tostring(def.owner) .. " " .. tostring(def.key) .. " " .. part .. ": " .. tostring(a)) end
  if def.errors >= D.ERRORS then def.parked = true end
  return nil
end

--- Hand a page / card / dock button in. Answers a handle, or nil + why.
function D.Register(def)
  if type(def) ~= "table" or type(def.owner) ~= "string" or type(def.key) ~= "string" then return nil, "owner and key" end
  local id = def.owner .. ":" .. def.key
  def.id = id
  D.defs[id] = def
  D.sorted, D.familyMap = nil, nil
  local H = {}
  function H:Dirty() D.Dirty() end
  function H:Open() D.Open(id) end
  if D.frame and D.frame:IsShown() then D.Dirty() end
  return H
end

local function sorted()
  if D.sorted then return D.sorted end
  local out = {}
  for _, d in pairs(D.defs) do out[#out + 1] = d end
  table.sort(out, function(a, b)
    local x, y = a.order or 100, b.order or 100
    if x ~= y then return x < y end
    return a.id < b.id
  end)
  D.sorted = out
  return out
end

--- "on", "off" or "missing": may it do its work? An icon that is not on is gray, says so in a word, and opens what it is.
function D.State(def)
  local s = def.state and D.Call(def, "state", def.state) or "on"
  return (s == "off" or s == "missing") and s or "on"
end

-- SAVED: each addon lends a table; the newest stamp wins at the first read, and every one is written --------------------
-- D.alone = one owner's only: a pretend new phone (BiS>OS's "/bist new") must not be written over the real one in the other addons' saves.

function D.Store()
  if D.store then return D.store end
  local best
  for _, d in ipairs(sorted()) do
    local s = type(d.store) == "function" and (not D.alone or d.owner == D.alone) and D.Call(d, "store", d.store) or nil
    if type(s) == "table" then
      s.deck = type(s.deck) == "table" and s.deck or {}
      if not best or (s.deck.at or 0) > (best.at or 0) then best = s.deck end
    end
  end
  D.store = best or {}
  local st = D.store
  st.sw = type(st.sw) == "table" and st.sw or {}
  st.apps = type(st.apps) == "table" and st.apps or {}
  return st
end
function D.Save()
  local st = D.Store()
  st.at = ask(GetServerTime) or ask(time) or 0
  for _, d in ipairs(sorted()) do
    local s = type(d.store) == "function" and (not D.alone or d.owner == D.alone) and D.Call(d, "store", d.store) or nil
    if type(s) == "table" then s.deck = st end
  end
end

-- WHO IS LIVE (Arn, 22 Nov: "they open farm app they click around in it it'll show up as a live card if it makes sense if they
-- just looks at it and exit they just took a peek"): an app whose card is "use" gets its card when you press something that DOES
-- something in it, and keeps it until x, until the app says there is nothing left, or a long time. Per character.
D.LIVE_KEEP = 12 * 3600
function D.Mine()
  local st = D.Store()
  st.mine = type(st.mine) == "table" and st.mine or {}
  local who = ask(UnitGUID, "player")
  who = type(who) == "string" and who or "all"
  st.mine[who] = type(st.mine[who]) == "table" and st.mine[who] or {}
  local m = st.mine[who]
  m.live = type(m.live) == "table" and m.live or {}
  return m
end
D.WHENS = { "use", "news", "off" }
--- When this card may show: your own pick (HomeRows, DeckStorePage.lua), else what the app asked for.
function D.When(def)
  local st = D.Store()
  local mine = type(st.cardWhen) == "table" and st.cardWhen[def.id]
  return mine or (def.card and def.card.when) or "news"
end
function D.SetWhen(def, when)
  local st = D.Store()
  st.cardWhen = type(st.cardWhen) == "table" and st.cardWhen or {}
  st.cardWhen[def.id] = when ~= ((def.card and def.card.when) or "news") and when or nil
  D.Save()
end
function D.IsLive(def)
  if not def.card or (def.guest and not (D.Added and D.Added(def))) then return false end
  local when = D.When(def)
  if when ~= "use" then return when == "news" end
  local live = D.Mine().live
  local at = live[def.id]
  if not at then return false end
  local now = ask(GetServerTime) or 0
  if (def.card.alive and not D.Call(def, "alive", def.card.alive)) or (type(at) == "number" and now - at > D.LIVE_KEEP) then
    live[def.id] = nil
    return false
  end
  return true
end
--- Something was DONE in this app: from now on it has a card, if it has anything to show.
function D.Used(def)
  if not (def and def.card and D.defs[def.id] == def) or D.When(def) ~= "use" then return false end
  if def.card.alive and not D.Call(def, "alive", def.card.alive) then return false end
  D.Mine().live[def.id] = ask(GetServerTime) or 0
  D.Save()
  return true
end
function D.EndLive(def) D.Mine().live[def.id] = nil D.Save() D.Dirty(true) end

-- THE PROFILE -------------------------------------------------------------------------------------------------------

--- Which profile these facts mean. Pure: the test asks it everything.
function D.Detect(f)
  if f.pvp then return "PvP" end
  if f.raid then return "Raid night" end
  if f.dungeon then return "Dungeon" end
  if f.raidGroup and f.raidSoon then return "Raid night" end
  if f.resting then return "Town" end
  return "Leveling"
end

--- The facts, asked of the game; a hidden answer is no answer.
function D.Facts()
  local f = {}
  local inside, kind = ask(IsInInstance)
  if inside == true then
    f.pvp = kind == "pvp" or kind == "arena"
    f.raid = kind == "raid"
    f.dungeon = kind == "party" or kind == "scenario"
  end
  f.resting = ask(IsResting) == true
  f.raidGroup = ask(IsInRaid) == true
  local api = rawget(_G, "BiSGuildAPI")
  if f.raidGroup and type(api) == "table" and type(api.RaidNight) == "function" then
    local ok, n = pcall(api.RaidNight)
    local start = ok and type(n) == "table" and plain(n.start) or nil
    local now = ask(GetServerTime)
    if type(start) == "number" and type(now) == "number" then f.raidSoon = now > start - 3600 and now < start + 4 * 3600 end
  end
  f.ghost = ask(UnitIsGhost, "player") == true
  return f
end

--- Look again: into an instance at once; out of one after D.LEAVE, into town after D.TOWN_WAIT; as a ghost never; in a fight
--- never; pinned never. Answers the profile now.
function D.Look()
  local st = D.Store()
  if st.pin then D.profile = st.pin return D.profile end
  local f = D.Facts()
  local want = D.Detect(f)
  if not D.profile then D.profile = want return want end
  if want == D.profile then D.want = nil return want end
  if fighting() or f.ghost then return D.profile end
  local into = f.pvp or f.raid or f.dungeon
  if into then D.profile, D.want = want, nil D.Dirty() return want end
  local wait = (want == "Town" and D.profile == "Leveling") and D.TOWN_WAIT or (D.profile == "Raid night" and D.RAID_KEEP or D.LEAVE)
  if D.want ~= want then
    D.want = want
    if C_Timer and C_Timer.After then
      C_Timer.After(wait, function()
        if D.want ~= want then return end
        D.want = nil                                        -- (a fight, a ghost, back inside: the next look asks afresh)
        if fighting() then return end
        local g = D.Facts()
        if g.ghost or D.Detect(g) ~= want then return end
        D.profile, D.want = want, nil
        D.Dirty()
      end)
    end
  end
  return D.profile
end
function D.Pin(name) local st = D.Store() st.pin = name or nil D.profile = nil D.Look() D.Save() D.Dirty(true) end

-- THE VIEW: what the layout needs to know (counts), and what the boxes say ---------------------------------------------

--- Every icon there could be, in its place (MINOR 10, Arn 21 Dec: "alphabetical order please also somehing to pin to top of the list"):
--- the ones you pinned first, then all the rest, each A to Z by name. Gray ones stay gray where their name puts them. A catalogue
--- icon (DeckApps.lua) steps aside when the addon has handed in its own app of the same name (Arn's phone had Gamba, Memories and
--- Nebbinator twice).
function D.TopList()
  local st = D.Store()
  st.top = type(st.top) == "table" and st.top or {}
  return st.top
end
function D.Pinned(id) return D.TopList()[id] == true end
function D.TogglePin(id)
  local top = D.TopList()
  top[id] = not top[id] and true or nil
  D.Save()
  D.Dirty(true)
  return top[id] == true
end
function D.Icons()
  local list, own = {}, {}
  for _, d in ipairs(sorted()) do
    if not d.hidden and (d.page or d.open or d.about) and not (d.guest and not (D.Added and D.Added(d))) then
      list[#list + 1] = { d, d.dev and "dev" or D.State(d) }
      if not d.catalog then own[tostring(d.name or d.key):lower()] = true end
    end
  end
  local out, top = {}, D.TopList()
  for _, x in ipairs(list) do
    if not (x[1].catalog and own[tostring(x[1].name or x[1].key):lower()]) then out[#out + 1] = x end
  end
  table.sort(out, function(a, b)
    local pa, pb = top[a[1].id] == true, top[b[1].id] == true
    if pa ~= pb then return pa end
    local na, nb = tostring(a[1].name or a[1].key):lower(), tostring(b[1].name or b[1].key):lower()
    if na ~= nb then return na < nb end
    return a[1].id < b[1].id
  end)
  return out
end
--- Is this icon on the home screen? (hidden by hand, or the switch for what you do not have)
function D.Shown(def, state)
  local st = D.Store()
  if def.guest and not (D.Added and D.Added(def)) then return false end              -- (another addon's app: when you pressed ADD)
  if def.quietOff and state == "off" then return st.apps[def.id] == true end        -- (a tool that is off: the store has it)
  if st.apps[def.id] == false then return false end
  -- (an addon of ours that is not here or switched off: the STORE has it. Six gray words stood on Arn's second phone, 25 Dec 2026, and a new player's would
  -- have been full of them. By hand - "On the home screen" on its page there - it comes back.)
  if def.catalog and state ~= "on" then return st.apps[def.id] == true end
  return true
end
local function shownApps()
  local out = {}
  if D.FamilyPins then D.FamilyPins() end
  for _, x in ipairs(D.Icons()) do                           -- (a family stands for its parts: DeckFamily.lua)
    if D.Shown(x[1], x[2]) and not (x[1].family and x[2] ~= "on") and not (D.FamilyOf and D.FamilyOf(x[1].id)) then out[#out + 1] = x[1] end
  end
  return out
end
--- The apps called that: the ones that begin with it first, then the rest, then those that only say it (off ones too). nil = nothing typed.
function D.Find(words)
  words = tostring(words or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
  if words == "" then return nil end
  local a, b, c = {}, {}, {}
  for _, x in ipairs(D.Icons()) do
    local d, st = x[1], x[2]
    if not d.hidden and (not d.guest or D.Shown(d, st)) and not (d.family and (st ~= "on" or D.FamilySame(d))) then
      local at = tostring(d.name or d.key):lower():find(words, 1, true)
      local to = at == 1 and a or at and b or not d.family and tostring(type(d.about) == "string" and d.about or ""):lower():find(words, 1, true) and c
      if to then to[#to + 1] = d end
    end
  end
  for _, t in ipairs({ b, c }) do for _, d in ipairs(t) do a[#a + 1] = d end end
  return a
end
--- Who answers what is no app's name (see the top). One; the last that came.
function D.Brain(o)
  if type(o) ~= "table" or type(o.id) ~= "string" or type(o.ask) ~= "function" then return nil, "id and ask" end
  D.brain = o
  D.Dirty()
  return true
end
function D.BrainNow()
  local b = D.brain
  local d = b and D.defs[b.id]
  if d and d.page and D.State(d) == "on" then return b, d end
end
--- Words for the brain, and its page. No words: the page, as you left it.
function D.AskBrain(words)
  local b, d = D.BrainNow()
  if not b then return false end
  D.appFind = nil
  if (words or ""):find("%S") then D.Call(d, "ask", b.ask, words) end
  return D.Open(b.id)
end
--- Enter on home's line: the app that is called that; anything else is for the brain.
function D.FindEnter()
  if D.appFind and D.FindDo and D.FindDo(D.appFind) then return true end      -- (a whole line that somebody here knows how to do: DeckFind.lua)
  local f, words = D.Find(D.appFind), (D.appFind or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
  local first = f and f[1]
  if D.BrainNow() and not (first and tostring(first.name or first.key):lower():find(words, 1, true)) then return D.AskBrain(D.appFind) end
  return first and D.Open(first.id) or false
end
--- The icons' next page, or the one before (`by` -1 / 1).
function D.AppPage(by)
  local room, n = D.appRoom or 0, D.appN or 0
  if room <= 0 then return false end
  local pages = math.max(1, math.ceil(n / room))
  local page = math.max(0, math.min(pages - 1, math.floor((D.appSkip or 0) / room)))
  local to = math.max(0, math.min(pages - 1, page + by))
  if to == page then return false end
  D.appSkip = to * room
  D.Dirty(true)
  return true
end
--- The cards that have something to say now, the most urgent first (a tie keeps its order).
-- A RIGHT-CLICK HIDES A LIVE TILE UNTIL IT HAS SOMETHING NEW (Arn, 22 Nov: "its also instinctive if i right click a live tile it
-- hides it until next time it needs to say something"): other words, more urgent than it was, or nothing to say and then something
-- again. Kept per character, so a /reload does not bring it back. A pulled-out tile is the same tile (its place is kept).
local function sig(l) return tostring(l[1]) .. "|" .. tostring(l[3]) .. "|" .. tostring(l.hot and 1 or 0) end
function D.Hushes()
  local m = D.Mine()
  m.hush = type(m.hush) == "table" and m.hush or {}
  return m.hush
end
function D.Hush(id, p, l)
  D.Hushes()[id] = { sig = sig(l), p = type(p) == "number" and p or 0 }
  D.Save()
  D.HushWatch()
  if D.PinsPaint then D.PinsPaint() end
  D.Dirty(true)
end
function D.HushEnd(id)
  if D.Hushes()[id] == nil then return end
  D.Hushes()[id] = nil
  D.Save()
end
function D.Hushed(id, p, l)
  local h = D.Hushes()[id]
  if not h then return false end
  if type(h) ~= "table" or sig(l) ~= h.sig or (type(p) == "number" and p > (h.p or 0)) then D.HushEnd(id) return false end
  return true
end
--- A hidden tile that has nothing to say is heard again when it has (also with the phone shut): one look in 30 s, only while one is hidden.
function D.HushLook()
  for id in pairs(D.Hushes()) do
    local d = D.defs[id]
    if d and d.card and not d.parked and type(D.Call(d, "prio", d.card.prio or 1, D.IsPinned and D.IsPinned(id) or nil)) ~= "number" then D.HushEnd(id) end
  end
end
function D.HushWatch()
  if D.hushTick or next(D.Hushes()) == nil or not (C_Timer and C_Timer.NewTicker) then return end
  D.hushTick = C_Timer.NewTicker(30, function()
    if next(D.Hushes()) == nil then
      if D.hushTick and D.hushTick.Cancel then D.hushTick:Cancel() end
      D.hushTick = nil
      return
    end
    D.HushLook()
  end)
end
--[[ WHERE YOU ARE, AND WHAT YOU USE THERE (22 Nov 2026, Arn: "build infrastructure that infers when it should pop stuff out so i
  dont have to go through every single one of them").
  MOMENTS: a few things the client says plainly - in town, a dungeon, a raid, a battleground, dead, in a group, on a flight, just
  after a fight, just after dying - asked again only on the deck's own rare events (and the two "just after" by the clock).
  LEARNED: opening an app or pressing something in it gives that app a tally in every moment you are in (per character, once a
  minute an app, halved when it grows big). INFERRED: in a moment where an app is mostly used - D.GUESS_MIN uses there and
  D.GUESS_SHARE of its uses - its card comes by itself, quietly (D.GUESS_PRIO, under every card with news). An app with no card
  of its own gets a plain one with OPEN. A right-click hides it, and takes from its tally there: it learns "not here".
  An app may also say where it belongs: card.moments = { town = true }. The switch: HOME "Cards where you use them". ]]
D.GUESS_MIN, D.GUESS_SHARE, D.GUESS_PRIO, D.GUESS_GAP, D.GUESS_CAP = 3, 0.6, 1.5, 60, 60
D.AFTER_FIGHT, D.AFTER_DEATH = 30, 120
local function inst() local i, k = ask(IsInInstance) return i == true and k or nil end
D.MOMENTS = {
  { key = "town", name = "in town", test = function() return ask(IsResting) == true end },
  { key = "dungeon", name = "in a dungeon", test = function() return inst() == "party" end },
  { key = "raid", name = "in a raid", test = function() return inst() == "raid" end },
  { key = "pvp", name = "in a battleground", test = function() local k = inst() return k == "pvp" or k == "arena" end },
  { key = "dead", name = "dead", test = function() return ask(UnitIsDeadOrGhost, "player") == true end },
  { key = "group", name = "in a group", test = function() return ask(IsInGroup) == true end },
  { key = "flight", name = "on a flight", test = function() return ask(UnitOnTaxi, "player") == true end },
  { key = "fought", name = "after a fight", test = function() return D.foughtAt ~= nil and (ask(GetTime) or 0) - D.foughtAt < D.AFTER_FIGHT end },
  { key = "died", name = "after dying", test = function() return D.diedAt ~= nil and (ask(GetTime) or 0) - D.diedAt < D.AFTER_DEATH end },
}
--- The moments you are in now: { key = true }. Kept until an event (or a "just after" running out) asks again.
function D.Moments()
  local t = ask(GetTime) or 0
  if D.momentsNow and not (D.momentsTill and t >= D.momentsTill) then return D.momentsNow end
  local now, till = {}, nil
  for _, m in ipairs(D.MOMENTS) do
    local fine, yes = pcall(m.test)
    if fine and yes then now[m.key] = true end
  end
  if now.fought then till = D.foughtAt + D.AFTER_FIGHT end
  if now.died then local d = D.diedAt + D.AFTER_DEATH till = till and math.min(till, d) or d end
  D.momentsNow, D.momentsTill = now, till
  return now
end
function D.MomentsChanged() D.momentsNow = nil end
function D.Habits()
  local m = D.Mine()
  m.habits = type(m.habits) == "table" and m.habits or {}
  return m.habits
end
--- You used this app here: a tally in each moment you are in (once per D.GUESS_GAP seconds an app).
function D.Learn(def)
  if not (def and def.id and D.defs[def.id] == def) or def == D.homeDef or D.fight then return false end
  local t = ask(GetTime) or 0
  D.learnedAt = D.learnedAt or {}
  if D.learnedAt[def.id] and t - D.learnedAt[def.id] < D.GUESS_GAP then return false end
  D.learnedAt[def.id] = t
  local all = D.Habits()
  local h = type(all[def.id]) == "table" and all[def.id] or { n = 0 }
  all[def.id] = h
  h.n = (h.n or 0) + 1
  for k in pairs(D.Moments()) do h[k] = (h[k] or 0) + 1 end
  if h.n > D.GUESS_CAP then for k, v in pairs(h) do if type(v) == "number" then h[k] = math.floor(v / 2) end end end
  return true
end
--- "Not here": a right-click on a guessed card takes its tally there down to under the line.
function D.Unlearn(id, key)
  local h = D.Habits()[id]
  if type(h) == "table" and key then h[key] = math.min(h[key] or 0, D.GUESS_MIN - 1) - 1 if h[key] <= 0 then h[key] = nil end end
end
--- The moment this app belongs to now, if any: said by the app, or learned from you.
function D.Guess(def)
  local sw = D.Store().sw
  if (sw and sw.guess == false) or not def or def.hidden or def.dev or (D.State and D.State(def) ~= "on") then return nil end
  local now = D.Moments()
  local said = def.card and type(def.card.moments) == "table" and def.card.moments
  if said then for k in pairs(said) do if now[k] then return k, true end end end
  local h = D.Habits()[def.id]
  if type(h) ~= "table" or (h.n or 0) < D.GUESS_MIN then return nil end
  local best, bv
  for k in pairs(now) do
    local v = h[k] or 0
    if k ~= "group" or not now.dungeon then                 -- (in a dungeon, "in a group" says nothing more)
      if v >= D.GUESS_MIN and v / h.n >= D.GUESS_SHARE and (not bv or v > bv) then best, bv = k, v end
    end
  end
  return best
end
--- A guessed card's words: the app's own (asked as if pulled out). None of its own to say = no card (24 Dec 2026, Arn: "yes remove the town
--- cards": "You use it in town" stood on home twice while six cards with news were hidden; the app's word is right under them).
local function guessCard(d, key, i)
  local c = d.card
  local l, b
  if c then
    local p = D.Call(d, "prio", c.prio or 1, true)
    if type(p) == "number" then l = D.Call(d, "lines", c.lines, true) b = D.Call(d, "buttons", c.buttons) end
  end
  if type(l) ~= "table" then return nil end
  if type(b) ~= "table" or #b == 0 then b = { { word = "OPEN", peek = true, fn = function() D.Open(d.id) end } } end
  return { def = d, p = D.GUESS_PRIO, i = i, lines = l, buttons = b, guess = key }
end

function D.Cards()
  local st, out, seen = D.Store(), {}, {}
  for i, d in ipairs(sorted()) do
    local c = d.card
    local out1 = D.IsOut and D.IsOut(d.id)                    -- (on the screen already: its word says OUT, that is enough)
    if out1 then seen[d.id] = true
    elseif c and st.apps[d.id] ~= false and D.IsLive(d) and not (c.profiles and not c.profiles[D.profile or ""]) then
      local p = D.Call(d, "prio", c.prio or 1)
      local l = type(p) == "number" and D.Call(d, "lines", c.lines) or nil
      if d.parked then out[#out + 1] = { def = d, p = -1, i = i, lines = { d.name or d.key, "", "stopped after errors", "", "dim" } }
      elseif type(l) == "table" and D.Hushed(d.id, p, l) then seen[d.id] = true   -- (hidden by a right-click)
      elseif type(l) == "table" then out[#out + 1] = { def = d, p = p, i = i, lines = l, buttons = D.Call(d, "buttons", c.buttons) or {} } seen[d.id] = true end
      if d.parked then seen[d.id] = true end
    end
    if not seen[d.id] and not d.parked and st.apps[d.id] ~= false and not (c and D.When(d) == "off") then
      local key = D.Guess(d)                                 -- (nothing of its own to say now: is this where you use it?)
      if key then
        local g = guessCard(d, key, i)
        if g and not D.Hushed(d.id, g.p, g.lines) then out[#out + 1] = g end
      end
    end
  end
  table.sort(out, function(a, b) if a.p ~= b.p then return a.p > b.p end return a.i < b.i end)
  return out
end
-- HOW BIG (DeckLayout's T.DeckCards decides; here: what it is told). A card keeps the size it has for D.SIZE_HOLD seconds, so the
-- deck does not breathe; your own pick (HomeRows) is kept for good.
D.SIZES = { "auto", "S", "M", "L" }
D.SIZE_HOLD = 10
function D.SizePick(id)
  local st = D.Store()
  local s = type(st.cardSize) == "table" and st.cardSize[id]
  return (s == "S" or s == "M" or s == "L") and s or "auto"
end
function D.SetSize(id, size)
  local st = D.Store()
  st.cardSize = type(st.cardSize) == "table" and st.cardSize or {}
  st.cardSize[id] = size ~= "auto" and size or nil
  D.sizeHeld = nil
  D.Save()
  D.Dirty(true)
end
function D.CardSizes(cards)
  local out, t = {}, GetTime and ask(GetTime) or 0
  for i, c in ipairs(cards) do
    local pick = D.SizePick(c.def.id)
    local held = D.sizeHeld and D.sizeHeld[c.def.id]
    local size = pick ~= "auto" and pick or nil
    if not size and held and held.at + D.SIZE_HOLD > t and held.n == #cards then size = held.size end
    local list = c.lines and c.lines.list
    out[i] = { p = c.p, lines = type(list) == "table" and #list or 0, btn = #(c.buttons or {}) > 0, size = size }
  end
  return out
end
local function dockList()
  local st, out = D.Store(), {}
  for _, d in ipairs(sorted()) do if d.dock and st.apps[d.id] ~= false then out[#out + 1] = d end end
  return out
end

D.SWITCHES = {
  -- EASIER TO USE (Arn, 22 Nov: "let's make it easy for people with accessibility and gamepad support"): off until asked for
  { "EASIER TO USE", { { "speak", "Read aloud", easy = true }, { "strong", "Stronger words", easy = true, look = true } } },
  { "THEME", look = true, { { "dark", "Dark", theme = true }, { "drive", "Night drive", theme = true }, { "light", "Light", theme = true }, { "contrast", "High contrast", theme = true },
    { "glass", "Glass", theme = true }, { "cards", "Cards", theme = true }, { "quiet", "Quiet", theme = true } } },
  { "HOME", { { "cards", "Live cards" }, { "apps", "Apps" }, { "words", "Apps as words (off: icons)" }, { "search", "Search line" }, { "small", "Small icons when they do not all fit" }, { "dock", "Dock" }, { "pinfight", "Pinned cards in a fight" }, { "guess", "Cards where you use them" }, { "casts", "Cast and target buttons" } } },
  { "PAGES", { { "hero", "Pictures" }, { "boxes", "Number boxes" }, { "tabs", "Tabs" }, { "strip", "Progress strip" }, { "say", "Last action line" }, { "keys", "Small buttons" } } },
  { "STEPS", { { "list", "Step list" } } },
  { "EVERYWHERE", { { "signs", "Signal, WiFi, battery" }, { "away", "Lock when you go AFK" }, { "code", "Faint code line" } } },
}

--- The data of the open page, asked once a paint.
--- how far the page's picture is rolled up now (0 whole .. 1 rolled), moving it on while it rolls
function D.RollK(now)
  local r = D.roll
  if not r then return 0 end
  if r.t0 then
    local t = (now - r.t0) / D.ROLL_SECS
    local out = T.Motion and T.Motion.Out or function(x) return x end
    if t >= 1 then r.k, r.t0 = r.to, nil else r.k = r.from + (r.to - r.from) * out(t) end
  end
  return r.k
end
--- roll the picture up (true) or down; down by you = it stays down this visit
--- Shown long enough, and nobody asked to keep it?
function D.RollDue(r) return r and not r.to and (ask(GetTime) or 0) - r.at >= D.ROLL_AFTER or false end
function D.RollTo(up, now)
  local r = D.roll
  if not r then return false end
  now = now or ask(GetTime) or 0
  r.from, r.to, r.t0 = D.RollK(now), up and 1 or 0, now
  if not up then r.keep = true end
  D.Dirty(true)
  return true
end
-- WHERE YOU WERE (Arn, 23 Dec: "it does not remember what app i was in every reload"): the phone's page and its tab, per character, written down as you
-- log out or reload. An addon may hand its app in a moment later: asked for D.BACK s from the first look; you opening something ends it.
D.BACK = 10
function D.Leave()
  local p = not D.visit and D.page or nil
  D.Mine().at = p and p ~= "home" and { page = p, tab = D.defs[p] and D.defs[p].tab or nil } or nil
end
function D.Return()
  local b, t = D.back, ask(GetTime) or 0
  if not b or D.surf ~= D.mainSurf then return end
  b.t = b.t or t
  local d = D.defs[b.page]
  if (D.page or "home") ~= "home" or t - b.t > D.BACK then D.back = nil
  elseif d or b.page == "settings" or b.page == "switches" or D.SetPage(b.page) then
    D.page, D.back = b.page, nil
    if d and type(b.tab) == "number" then d.tab = b.tab end
  end
end
function D.Model()
  if D.findMemo and not D.appFind then D.FindRest() end      -- (nobody types: what was read for it is thrown away)
  if D.back then D.Return() end
  local m = { page = D.page or "home" }
  if D.roll and D.roll.page ~= m.page then D.roll = nil end      -- (another page: the next visit starts with the whole picture)
  m.status = D.Status and D.Status() or nil
  m.mark = D.MarkNow and D.Store().sw.signs ~= false and D.MarkNow() or nil
  m.apps = shownApps()
  if m.page == "home" then
    m.cards, m.dock = D.Cards(), dockList()
    for _, c in ipairs(m.cards) do if c.def.card and c.def.card.tick then D.ticking = true end end
    if (D.cardSkip or 0) >= #m.cards then D.cardSkip = nil end
    local found = D.Find(D.appFind)                          -- (typed: what is called that, nothing else in its way)
    local brain, bd = D.BrainNow()
    if found then
      m.apps, m.cards = found, {}
      if not (D.FindHome and D.FindHome(m, found, brain, bd)) and brain then found[#found + 1] = bd end      -- (always the last: ask it)
    end
    m.find = { hint = brain and brain.hint or "search your apps", by = brain and brain.by, get = function() return D.appFind or "" end, set = function(v) D.appFind, D.appSkip = v ~= "" and v or nil, nil end,
      enter = function() D.FindEnter() end, stay = D.FindEnterPick, tab = D.FindTab, move = D.FindMove, ghost = D.FindGhost }
    m.view = { kind = "home", find = true, rows = m.rows and #m.rows or nil, chips = m.keys and #m.keys or nil, cards = D.CardSizes(m.cards), apps = #m.apps, dock = found and 0 or #m.dock, appSkip = D.appSkip, cardSkip = D.cardSkip }
    m.title, m.kicker = "BiS>", (D.profile or "") .. (D.Store().pin and " - pinned" or "")
    local fresh, had = false, 0
    if D.StoreNew then fresh, had = D.StoreNew() end
    if fresh and had == 0 and not found then                 -- (nothing on it yet: one big key - DeckStorePage.lua)
      m.big, m.text, m.cards, m.find = { word = "GET APPS", peek = true, fn = function() D.StoreOpen() end }, "Your phone is new. Pick what you like and it is ready in a minute.", {}, nil
      m.view.cards, m.view.find, m.view.big, m.view.textLines = {}, nil, true, math.ceil(#m.text / D.Letters())
    end
  elseif m.page == "switches" then
    local groups = {}
    for i, g in ipairs(D.SwitchGroups()) do groups[i] = #g[2] end
    m.view = { kind = "switches", groups = groups, skip = D.skip or 0 }
    m.title, m.kicker = D.HasSettings() and "The phone" or "Switches", "PER CHARACTER"
  else
    local d = D.defs[m.page] or D.SetPage(m.page)
    local p = d and d.page
    local state = d and not d.parked and not D.trying and D.State(d) or "on"
    if d and not d.parked and d.about and (state ~= "on" or not p) then
      -- what it is, and one button to have it: a gray icon's page
      m.def, m.about = d, state
      m.title, m.kicker = d.name or d.key, state == "missing" and "not installed" or state == "off" and "off" or "on"
      m.text = tostring(D.Call(d, "about", d.about) or "")
      m.big = state == "off" and d.turnOn or nil
      if state == "missing" then m.text = m.text .. " Get it: in the CurseForge app, search for " .. (d.find or d.owner) .. "." end
      m.boxes, m.tabs, m.rows, m.keys, m.tab = {}, {}, {}, {}, 1
      m.view = { kind = "page", boxes = 0, tabs = 0, rows = 0, keys = 0, big = m.big and true or nil, textLines = math.ceil(#m.text / D.Letters()), apps = #m.apps, appSkip = D.appSkip }
      return m
    end
    if not p or d.parked then D.page = "home" if d and d.parked then d.parkedSaid = true end return D.Model() end
    m.def = d
    m.title = D.Call(d, "title", p.title) or d.name
    m.kicker = D.Call(d, "kicker", p.kicker) or m.title ~= d.name and (d.name or ""):upper() or ""          -- (an app that has nothing to say over its name does not say its name twice)
    if d.card and D.When(d) == "use" and D.IsLive(d) then m.kicker = tostring(m.kicker) .. " - live" end
    m.face = p.face and D.Face and D.Call(d, "face", p.face) or nil
    m.tel = p.tel and D.RingKit and D.Call(d, "tel", p.tel) or nil
    m.kickInk = p.kickInk and D.Call(d, "kickInk", p.kickInk) or nil
    m.steps = p.steps and D.Call(d, "steps", p.steps) or nil
    local tour = D.Tour(d)
    if tour then m.def, m.steps, m.kicker = tour, tour.steps, "first time here" end
    if D.FamilyModel then D.FamilyModel(m, d) end
    m.tabs = p.tabs and D.Call(d, "tabs", p.tabs) or {}
    -- ONE "SETTINGS" (24 Dec 2026, Arn: "more cleaner look"): an app whose last tab is its settings (`page.setTab`) shows it only in a window
    -- of its own; on the phone the word at the foot goes there. One tab left = no tabs, and the page has their line.
    if p.setTab and (D.surf == D.mainSurf or D.surf.live) and D.SetOf(d) then
      m.tabs[#m.tabs] = nil
      if #m.tabs == 1 then m.tabs = {} end
    end
    m.tab = math.max(1, math.min(#m.tabs, d.tab or 1))
    m.big = p.big and D.Call(d, "big", p.big, m.tab) or nil
    m.keys = p.keys and D.Call(d, "keys", p.keys, m.tab) or {}
    if D.SetOf(d) then                                       -- (its big old window: under its settings, not a second POP OUT on every page)
      for i = #m.keys, 1, -1 do if type(m.keys[i]) == "table" and m.keys[i].old then table.remove(m.keys, i) end end
    end
    if type(m.steps) == "table" and #m.steps > 0 then
      m.cur = D.StepAt(m.def, m.steps)
      local s = m.steps[m.cur]
      m.big = s.button
      m.view = { kind = "steps", steps = #m.steps, textLines = math.min(4, math.ceil(#tostring(s.text or "") / 34)), note = s.note and true or nil, keys = 0,
        skip = math.max(0, m.cur - 3 + (D.skip or 0)), base = m.cur - 3 }                 -- (the step you are on stays in sight)
    else
      m.boxes = p.boxes and D.Call(d, "boxes", p.boxes, m.tab) or {}
      m.find = p.find and D.Call(d, "find", p.find, m.tab) or nil
      if type(m.find) ~= "table" then m.find = nil end
      m.rows = D.trying and d.sampleRows and D.Call(d, "rows", d.sampleRows, m.tab) or p.rows and D.Call(d, "rows", p.rows, m.tab) or {}
      -- ONE WAY BACK (24 Dec 2026, his picture of a conversation: "<" beside the name and a whole "< Back" row under it): a page inside an
      -- app says so with its first row (mark "<", act.word "back"); that row is never drawn, the title's "<" is it.
      local r1 = m.rows[1]
      if type(r1) == "table" and r1.mark == "<" and type(r1.act) == "table" and r1.act.word == "back" then
        m.inside = r1.act.fn
        local rest = {}
        for i = 2, #m.rows do rest[i - 1] = m.rows[i] end
        m.rows = rest
      end
      m.text = p.text and D.Call(d, "text", p.text, m.tab) or nil
      if m.text == "" then m.text = nil end
      m.tiles = p.tiles and D.Call(d, "tiles", p.tiles, m.tab) or nil
      m.hero = p.hero and D.Call(d, "hero", p.hero, m.tab) or nil
      local roll
      if type(m.hero) == "table" and m.hero.art == "paint" then
        local now = ask(GetTime) or 0
        if not D.roll then D.roll = { page = m.page, at = now, k = 0 } end
        roll = D.RollK(now)
      else D.roll = nil end
      m.icons = p.icons and D.Call(d, "icons", p.icons, m.tab) or nil
      if type(m.icons) ~= "table" then m.icons = nil end
      local lines = {}
      for i, l in ipairs(m.icons or {}) do lines[i] = #l end
      local iconRows = 0
      for _, r in ipairs(m.rows) do if type(r) == "table" and r.icons and not r.low then iconRows = iconRows + 1 end end
      if p.tick then D.ticking = true end
      m.say = p.say and D.Call(d, "say", p.say, m.tab) or nil
      m.view = { kind = "page", tiles = m.tiles and #m.tiles or nil, find = m.find and true or nil, write = m.find and m.find.low and true or nil, two = p.two and true or nil, boxes = #m.boxes, tabs = #m.tabs, rows = #m.rows, keys = #m.keys, big = m.big and true or nil,
        say = m.say and true or nil, hero = m.hero and true or nil, share = type(m.hero) == "table" and tonumber(m.hero.share) or nil, ride = type(m.hero) == "table" and m.hero.ride and true or nil, number = type(m.hero) == "table" and m.hero.art == "number" or nil, icons = #lines > 0 and lines or nil, iconRows = iconRows > 0 and iconRows or nil, textLines = m.text and math.max(1, math.ceil(#m.text / D.Letters())) or 0, apps = #m.apps, appSkip = D.appSkip, skip = D.skip or 0, roll = roll, rollOff = roll and m.hero.gone and true or nil }
    end
  end
  return m
end

--[[ EVERY SETTING IN ONE PLACE, IN THE PHONE (Deck MINOR 15, 22 Dec 2026; Arn, of the big see-through options window: "can we redo
  all these in the new ui?" - "maybe we can put it in the phone" - "build the tiles one in the phone"; sketch
  https://claude.ai/artifact/VEJG5UPnKe8FXgtYP89qkG, A). The foot's SETTINGS opens a page of word tiles, one a tool: a green dot =
  on, the word OFF = off; a click = its page (its picture, its switch, its settings), a right-click = on / off. The first tile is
  the phone's own switches. The search line finds a setting in every tool.
  An addon hands its list in: D.SettingsFrom(owner, fn), fn() -> { { key, name, about, own (no switch, its name gold, first),
  on = fn, set = fn(bool), rows = fn -> rows, hero = fn -> hero }, ... }, in the order shown. Nobody did = the switches, as before.
  The pages are defs like an app's, never registered (no icon, no card, no guess): "settings", "set:<owner>:<key>".
  VISIT: the phone is switched off and only its settings were asked for (D.OpenSettings(key, true)): DONE, back and x close it, and
  the save never says it was open. ]]
D.setFrom = D.setFrom or {}
D.setDefs = {}
function D.SettingsFrom(owner, fn) D.setFrom[owner], D.setList = fn, nil D.Dirty() end
function D.HasSettings() return next(D.setFrom) ~= nil end
--- ONE OF EACH (25 Dec 2026, Arn, the themes on two pages: "kinda repetative"): what the Look page has (`look`) is on "The phone" only where there is no
--- Look page - a kit alone, nobody handed a list of settings in.
function D.SwitchGroups()
  if not D.HasSettings() then return D.SWITCHES end
  if not D.switchFew then
    D.switchFew = {}
    for _, g in ipairs(D.SWITCHES) do
      if not g.look then
        local l = {}
        for _, s in ipairs(g[2]) do if not s.look then l[#l + 1] = s end end
        D.switchFew[#D.switchFew + 1] = { g[1], l }
      end
    end
  end
  return D.switchFew
end
--- Is this page one of the settings'?
function D.IsSettings(page) return page == "settings" or page == "switches" or type(page) == "string" and page:sub(1, 4) == "set:" end
--- Everything handed in: the phone itself first. A list that breaks is counted against its own owner only. Asked once a paint.
function D.SettingsList()
  if D.setList and D.setListAt == (D.paints or 0) then return D.setList end
  local out = { { id = "switches", name = "The phone", about = "Its size, what it shows.", own = true },
    { id = "set:look", key = "look", name = "Look", about = "Glass, Cards or Quiet. Light, dark, or by the clock.", own = true, plain = true, rows = D.LookRows } }
  if D.FindRows then out[#out + 1] = { id = "set:find", key = "find", name = "Search line", short = "Search", about = "What it offers while you type.", own = true, plain = true, rows = D.FindRows } end
  if D.NotifyRows then out[#out + 1] = { id = "set:notify", key = "notify", name = "Notifications", short = "Notify", about = "What rings, what only waits in the list, and quiet.", own = true, plain = true, rows = D.NotifyRows } end
  local owners = {}
  for o in pairs(D.setFrom) do owners[#owners + 1] = o end
  table.sort(owners)
  for _, o in ipairs(owners) do
    local list = D.Call(D.SetDef("from:" .. o, o), "settings", D.setFrom[o])
    for _, e in ipairs(type(list) == "table" and list or {}) do
      e.id = "set:" .. o .. ":" .. tostring(e.key)
      out[#out + 1] = e
    end
  end
  if D.ResetRows then out[#out + 1] = { id = "set:reset", key = "reset", name = "Reset", about = "Start over, or put one thing back.", own = true, plain = true, rows = D.ResetRows } end
  D.setList, D.setListAt = out, D.paints or 0
  return out
end
--- The Look page's rows: every choice in sight, the change shows at once (Arn's sketch: "One page in Settings, called Look").
function D.LookRows()
  local st, th = D.Store(), D.Theme()
  local function seg(words, sub, list, now, pick)
    local names, at = {}, nil
    for i, x in ipairs(list) do names[i] = x[2] if x[1] == now then at = i end end
    return { text = words, sub = sub, flush = true, card = words, seg = { values = names, at = at, pick = function(i) pick(list[i][1]) end } }
  end
  local news, olds = {}, {}
  for _, t in ipairs(D.THEMES) do local to = t.shape and news or olds to[#to + 1] = { t.key, t.short or t.name, t.about } end
  local about
  for _, x in ipairs(news) do if x[1] == th.key then about = x[3] end end
  local mode = st.mode or "auto"
  local out = { seg("Theme", about or "Pick one to try it.", news, th.key, D.SetTheme) }
  if th.shape then
    out[#out + 1] = seg("Light or dark", mode == "auto" and ("Auto: light from %d to %d, by your PC's clock"):format(LK.DAY[1], LK.DAY[2]) or "Always " .. mode,
      { { "light", "Light" }, { "dark", "Dark" }, { "auto", "Auto" } }, mode, function(v) D.SetLook("mode", v) end)
  end
  -- (the older looks have no High contrast of their own: there it is the stronger words)
  out[#out + 1] = seg("Easier to read", nil, { { false, "Normal" }, { true, th.shape and "High contrast" or "Stronger words" } }, D.IsClear(), function(v) D.SetLook("clear", v) end)
  -- THE LETTERS (26 Dec 2026, Arn: "can we put them all in game and let the people choose"): each name in its own, what is said of it under the words
  local fonts, now = {}, LT.Now()
  for i, x in ipairs(LT.List()) do fonts[i] = { x.key, x.name, x.about } LT.Need(x) end
  if #fonts > 1 then
    local r = seg("Letters", now and now.about or "Pick one to try it.", fonts, now and now.key, function(v) D.SetLook("letters", v) end)
    r.seg.one = {}
    for i, x in ipairs(fonts) do r.seg.one[i] = x[1] end
    out[#out + 1] = r
  end
  if D.WallRows then for _, r in ipairs(D.WallRows()) do out[#out + 1] = r end end
  out[#out + 1] = seg("Older looks", nil, olds, th.key, D.SetTheme)
  return out
end
function D.SetDef(id, name)
  local d = D.setDefs[id]
  if not d then d = { owner = "BiSDeck", key = id, id = id, name = name or "Settings" } D.setDefs[id] = d end
  return d
end
local function flipSetting(e)
  return function()
    local d = D.SetDef(e.id, e.name)
    D.Call(d, "switch", e.set, not D.Call(d, "on", e.on))
    D.Dirty(true)
  end
end
--- The settings called that, from every tool: its row as it is on its own page, the tool's name under it.
function D.FindSettings(words)
  local out = {}
  words = words:lower()
  for _, e in ipairs(D.SettingsList()) do
    for _, r in ipairs(e.rows and D.Call(D.SetDef(e.id, e.name), "rows", e.rows) or {}) do
      if type(r) == "table" and not r.head and (tostring(r.text) .. " " .. tostring(r.sub or "") .. " " .. e.name):lower():find(words, 1, true) then
        r.sub = e.name
        out[#out + 1] = r
      end
    end
  end
  return out
end
--- The settings page of an app (`page.settings` = "<owner>:<key>" of D.SettingsFrom's list), nil = it has none.
function D.SetOf(def)
  local k = def and def.page and def.page.settings
  if not k then return nil end
  for _, e in ipairs(D.SettingsList()) do if e.id == "set:" .. k then return e.id end end
end
--- The window an app had before the phone (`old = true` on one of its keys), nil = none.
function D.OldWindow(def)
  local p = def and def.page
  for tab = 1, p and p.keys and 4 or 0 do
    for _, b in ipairs(D.Call(def, "keys", p.keys, tab) or {}) do if type(b) == "table" and b.old then return b end end
  end
end
--- The page behind a settings id, or nil.
function D.SetPage(id)
  if not D.IsSettings(id) or id == "switches" then return nil end
  local d = D.SetDef(id)
  if id == "settings" then
    d.page = d.page or {
      title = function() return "Settings" end,
      kicker = function()
        if D.StoreOpen then return "the phone's own" end
        local on, all = 0, 0
        for _, e in ipairs(D.SettingsList()) do if e.on then all = all + 1 if D.Call(D.SetDef(e.id, e.name), "on", e.on) then on = on + 1 end end end
        return on .. " of " .. all .. " on"
      end,
      find = function() return { hint = "search every setting", get = function() return D.setWords or "" end, set = function(v) D.setWords = v ~= "" and v or nil end } end,
      -- (24 Dec 2026: the phone's own only, and the way to the apps: a tool's settings are behind its own SETTINGS and its page in the store)
      tiles = function()
        if D.setWords then return nil end
        local out = {}
        for _, e in ipairs(D.SettingsList()) do if e.own or not D.StoreOpen then out[#out + 1] = e end end
        -- (ONE DOOR: STORE stands at the foot of home, a step from here; where only the settings are open there is no home to go to)
        if D.StoreOpen and D.visit then out[#out + 1] = { id = "store", name = "Apps", about = "Every app: get one, set it, take it off.", own = true, go = function() D.StoreOpen(nil, 2) end } end
        return out
      end,
      rows = function() D.setFound = D.setWords and D.FindSettings(D.setWords) or {} return D.setFound end,
      text = function() return D.setWords and #D.setFound == 0 and "Nothing is called that." or nil end,
      say = function() return not D.setWords and (D.StoreOpen and "An app's own settings: SETTINGS at its foot." or "Click: its settings. Right-click: on or off.") or nil end,
    }
    return d
  end
  local e
  for _, x in ipairs(D.SettingsList()) do if x.id == id then e = x end end
  if not e then return nil end
  d.name = e.name
  local hero = e.hero and D.Call(d, "hero", e.hero) or nil
  local rows = e.rows and D.Call(d, "rows", e.rows) or {}
  local n = #rows
  if e.on then
    local is = D.Call(d, "on", e.on) and true or false
    table.insert(rows, 1, { text = is and "Switched on" or "Switched off", sw = is, right = is and "ON" or "OFF", tint = not is and "dim" or nil, flush = true, card = "switch",
      cardInk = is and "accent" or nil, tip = "The whole tool, on or off", act = { word = "switch", peek = true, fn = function() e.set(not is) end } })
  end
  local app = D.setApp and D.defs[D.setApp]
  local mine = e.app and D.defs[D.Call(d, "app", e.app) or ""]
  if mine and D.HomeRows and (not e.on or D.Call(d, "on", e.on)) then for _, r in ipairs(D.HomeRows(mine)) do rows[#rows + 1] = r end end
  local old = app and D.SetOf(app) == id and D.State(app) == "on" and D.OldWindow(app)
  if old then rows[#rows + 1] = { text = "The big window", sub = "On your screen, not the phone", flush = true, tip = old.tip, verb = "OPEN", act = { word = "open", peek = true, fn = old.fn } } end
  d.page = {
    title = function() return e.name end,
    kicker = function() return "settings" end,
    hero = function() return hero end,
    rows = function() return rows end,
    text = function() return (not hero and not e.plain and e.about or "") .. (n == 0 and (hero and "" or " ") .. "Nothing to set: it just works while it is on." or "") end,
  }
  return d
end
--- Where DONE / back go from a settings page.
local function leaveSettings(to)
  if to == "home" and D.visit then return D.Close() end
  local app = D.setApp                                       -- (from an app's page: back to it)
  D.setApp = nil
  if app and app == D.STORE then to = app                     -- (opened from an app's page in the store)
  elseif app and D.defs[app] and D.page == D.SetOf(D.defs[app]) and D.State(D.defs[app]) == "on" then to = app end
  D.page = to
  if to == "home" then D.setWords = nil end
  D.Dirty(true)
  return to
end
--- Open them: all of them, or one tool's ("BiSTools:rivals"). `visit` = the phone itself is switched off.
function D.OpenSettings(key, visit)
  if D.surf ~= D.mainSurf then return D.Phone(D.OpenSettings, key, visit) end
  if D.fight then return false end
  D.visit = visit and true or nil
  D.trail, D.setWords, D.setApp = {}, nil, nil
  D.page = not D.HasSettings() and "switches" or key and "set:" .. key or "settings"
  return D.Show()
end

--- NO FIRST-VISIT CARD (MINOR 4, 24 Nov 2026). Arn: "i hate when you click an app you gotta click the yellow buttons i dont
--- even read them and other people wont either, best thing we can do it just have a easy to read ui". A click on an app
--- opens the app itself, every time. `page.tour` is ignored now (an app may still carry one; nothing shows it).
function D.Tour() return nil end

--- The step shown: the one picked by hand, else the first not done and not skipped.
function D.StepAt(def, steps)
  def.skipped = def.skipped or {}
  for i, s in ipairs(steps) do
    if type(s.done) == "function" then s.isDone = D.Call(def, "done", s.done) and true or false else s.isDone = s.done and true or false end
  end
  local at = def.stepAt
  -- moved on by itself: the one you were on is done now
  if at and steps[at] and steps[at].isDone and not def.stepHeld then at = nil end
  if not at or not steps[at] then
    at = #steps
    for i, s in ipairs(steps) do if not s.isDone and not def.skipped[i] then at = i break end end
  end
  def.stepAt = at
  return at
end
function D.Step(def, steps, how)
  local at = def.stepAt or 1
  if how == "skip" and def.over then def.over()              -- (a tour's skip = enough of it)
  elseif how == "skip" then def.skipped[at] = true def.stepAt, def.stepHeld = nil, nil
  else def.stepAt, def.stepHeld = math.max(1, math.min(#steps, at + (how == "back" and -1 or 1))), true end
  D.Dirty(true)
end

-- THE SKIN ----------------------------------------------------------------------------------------------------------

local CLICK = { pill = 1, kind = 1, barwords = 1, barkey = 1, clock = 1, icon = 1, out = 1, tel = 1, close = 1, shape = 1, gear = 1, status = 1, back = 1, part = 1, home = 1, hero = 1, card = 1, app = 1, railapp = 1, dock = 1, tab = 1, row = 1, big = 1, key = 1,
  link = 1, step = 1, preset = 1, nudge = 1, switch = 1, cardbtn = 1, more = 1, appprev = 1, appnext = 1, cardout = 1, cardend = 1, less = 1, plus = 1, side = 1, morecards = 1, box = 1, settile = 1, seg = 1 }
local NOBAR = { tab = 1, seg = 1 }                        -- (in a look with shapes: the filled one says it, no bar at its left)
local LOOK = {                                            -- kind -> ground colour, alpha
  card = { "card", 1 }, dockbar = { "card", 0.7 }, dock = { "sunken", 0.8 }, box = { "card", 1 }, tab = { "card", 1 }, out = { "sunken", 0.8 }, tel = { "sunken", 0.8 }, appprev = { "sunken", 0.8 }, appnext = { "sunken", 0.8 }, row = { "sunken", 0.55 }, find = { "sunken", 1 },
  step = { "sunken", 0.55 }, switch = { "sunken", 0.55 }, big = { "gold", 0.22 }, key = { "sunken", 0.8 }, preset = { "sunken", 0.8 }, nudge = { "sunken", 0.8 }, more = { "sunken", 0.8 },
  icon = { "card", 1 }, hero = { "card", 1 }, text = { "card", 1 }, progress = { "sunken", 1 }, stepcard = { "card", 1 }, strip = { "line", 1 },
  cardbtn = { "sunken", 1 }, cardout = { "sunken", 1 }, cardend = { "sunken", 1 }, less = { "sunken", 1 }, plus = { "sunken", 1 }, side = { "sunken", 1 }, morecards = { "sunken", 0.8 }, gear = { "sunken", 0.8 }, grip = { "line", 0 }, app = { "card", 1 }, railapp = { "card", 1 },
  flyplate = { "line2", 1 }, settile = { "card", 1 }, seg = { "card", 1 },
}

local function text(parent, size, colour)
  local s = parent:CreateFontString(nil, "OVERLAY")
  LT.Set(s, size)
  local r, g, b = rgb(colour or "ink")
  s:SetTextColor(r, g, b, 1)
  s:SetWordWrap(false)
  return s
end

--- ROUNDED CORNERS (Arn, 21 Dec 2026: "no more hard corners lets do rounded corners"): a ground that answers like a texture
--- (SetColorTexture, SetAlpha, Show, Hide; its points are always its owner's) drawn as a rounded box - a middle band, a strip
--- above and under it, and a quarter of the game's own round mask in each corner, so a see-through colour is even everywhere.
--- The corner is `radius`, never more than half the owner's short side (measured at each colour).
D.DISC = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
-- SMOOTH EDGES (24 Dec 2026, Arn: "is it going to look normal like no more jagged lines"): the game's round picture has black hidden in its
-- soft edge (a dotted rim on a light page) and was squeezed far too much. The addon hands in its own: D.ART = { disc = { [radius in dots] =
-- file, ... }, wifi = file without its 0 to 3, bed = file, battery = file }; none = the game's, as before.
D.ART = D.ART or {}
--- The round picture for a corner of `r` units: the size next above it, never one far too big.
function D.Disc(r)
  local want, best, most = r * D.Dots(), nil, nil
  for px in pairs(D.ART.disc or {}) do
    if px >= want and (not best or px < best) then best = px end
    if not most or px > most then most = px end
  end
  return best and D.ART.disc[best] or most and D.ART.disc[most] or D.DISC
end
--- A round light on its own: its picture, its size.
function D.Dot(t, size) t:SetTexture(D.Disc(size / 2)) t:SetSize(size, size) end
--- A picture that lies between the screen's dots is drawn soft, not pulled onto them.
function D.Soft(t) if t.SetTexelSnappingBias then pcall(t.SetTexelSnappingBias, t, 0) end return t end
D.RADIUS = { piece = 6, phone = 14, head = 10, box = 6, btn = 6, window = 12 }
--- (drawn by Glass.lua since 25 Dec 2026: every addon's windows have the same; the phone answers for its own dots and pictures)
function D.Rounded(owner, layer, radius, inset, sub) return T.Glass.Rounded(owner, layer, radius, inset, sub, D) end

--- One drawn piece, used again for whatever the next paint needs there. All plain: a Button with a ground, a left bar, three
--- words (a: main, b: right, c: small over it).
local function piece(parent)
  local w = CreateFrame("Button", nil, parent)
  w.bg = D.Rounded(w, "BACKGROUND", D.RADIUS.piece)
  w.bar = w:CreateTexture(nil, "BORDER")
  w.bar:SetPoint("TOPLEFT", w, "TOPLEFT", 0, -D.RADIUS.piece)      -- (inside the round corners)
  w.bar:SetPoint("BOTTOMLEFT", w, "BOTTOMLEFT", 0, D.RADIUS.piece)
  w.bar:SetWidth(2)
  w.wash = D.Rounded(w, "ARTWORK", D.RADIUS.piece)
  local r, g, b = rgb("accent")
  w.wash:SetColorTexture(r, g, b, 0.22)
  w.wash:Hide()
  w.a, w.b, w.c = text(w, 13), text(w, 12), text(w, 10, "dim")
  w:SetScript("OnEnter", function(self)
    if self.act and not self.noWash then self.wash:Show() end
    if self.over then pcall(self.over, true) end      -- (a row that shows something while the mouse is on it)
    self.overOn = self.over
    if self.head then D.FaceTurn(self.head, true) end
    D.Speak(self)
    -- AN ITEM IN YOUR BAGS (Arn, 23 Nov, Processing: "give me the item tooltip so i can compare it to my currently equiped item"):
    -- `bagItem = { bag, slot }` on a row or an icon = the game's own item tooltip, your worn one beside it, our words under it
    -- (`link` on a bubble = the same for something somebody linked: "item:18332:...")
    local show = GameTooltip and (self.bagItem and GameTooltip.SetBagItem or self.link and GameTooltip.SetHyperlink)
    if show then
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      local a, b = self.link, nil
      if self.bagItem then a, b = self.bagItem[1], self.bagItem[2] end
      if pcall(show, GameTooltip, a, b) then
        self.compared = true
        if self.tip then local r, g, b = rgb("dim") GameTooltip:AddLine(self.tip, r, g, b, true) end
        GameTooltip:Show()
        if GameTooltip_ShowCompareItem then pcall(GameTooltip_ShowCompareItem, GameTooltip) end
        return
      end
    end
    local tip = self.tip
    for _, fs in ipairs({ self.a, self.c, self.b }) do             -- (cut off: said in full under the mouse)
      if fs.IsTruncated and ask(fs.IsTruncated, fs) == true and type(fs.said) == "string" and fs.said ~= tip then tip = fs.said .. (tip and "\n" .. tip or "") end
    end
    if tip and GameTooltip then
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:SetText(tip, 1, 1, 1, 1, true)
      for _, x in ipairs(self.tips or {}) do GameTooltip:AddDoubleLine(tostring(x[1]), tostring(x[2]), 0.78, 0.75, 0.87, 1, 1, 1) end   -- art: the game's own tooltip
      GameTooltip:Show()
    end
  end)
  w:SetScript("OnLeave", function(self)
    self.wash:Hide()
    if self.overOn then pcall(self.overOn, false) self.overOn = nil end
    if self.head then D.FaceTurn(self.head) end
    if GameTooltip then GameTooltip:Hide() end
    if self.compared and GameTooltip_HideShoppingTooltips and GameTooltip then self.compared = nil pcall(GameTooltip_HideShoppingTooltips, GameTooltip) end
  end)
  w:RegisterForDrag("LeftButton")                          -- (a card is pulled out by dragging it: DeckPins.lua)
  w:SetScript("OnDragStart", function(self)                -- (... and an app by its icon or its OUT key: DeckWindows.lua)
    if self.dragWin then D.WinTake(self.dragWin)            -- (a bar: held anywhere on it)
    elseif self.dragApp and D.WinOut then D.WinOut(self.dragApp, true) end
  end)
  w:SetScript("OnDragStop", function() if D.WinDrop then D.WinDrop() end end)
  w:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  w:SetScript("OnClick", function(self, b)
    if b == "RightButton" then                              -- (a live tile: hidden until it has something new; nothing else has one)
      if self.hush then D.Phone(self.hush)
      elseif self.appId then D.TogglePin(self.appId) end
      return
    end
    if not self.act or D.Waits(self) then return end
    local s = self.surf or D.mainSurf
    if D.InSight and D.On(s, D.InSight, self) == false then return end      -- (slid under the edge of its list)
    D.On(s, self.act)
    if s.id and D.WinAfter then D.WinAfter(s) end
  end)
  return w
end

-- one of ours hides the phone: its OnHide must not take it for Escape (D.Fold)
local function hush(fn) D.quiet = true local ok, err = pcall(fn) D.quiet = nil if not ok then error(err, 0) end end
local function say(fs, words, size, colour, justify)
  fs.hit = true
  colour, justify = colour or "ink", justify or "LEFT"
  if D.strong and (colour == "dim" or colour == "ink2") then colour = "ink" end
  words = plain(words) ~= nil and tostring(words) or ""
  -- (other words in a line that had to get smaller: from its full size again)
  if fs.px ~= size or fs.one ~= D.one or fs.less and fs.said ~= words then fs.px, fs.one = size, D.one LT.Set(fs, size, "", nil, D.one) end
  if fs.tone ~= colour or fs.worn ~= D.worn then           -- (the same name in another look is another colour)
    fs.tone, fs.worn = colour, D.worn
    local r, g, b = rgb(colour)
    fs:SetTextColor(r, g, b, 1)
  end
  if fs.just ~= justify then fs.just = justify fs:SetJustifyH(justify) end
  if fs.said ~= words then fs.said = words fs:SetText(words) end
end

-- Words that wrap (Arn, 22 Nov: "dont like how stuff is cutoff" - "Your usual group: invite them all, or disband, i..." on one line
-- of a box two lines high): the wrap used to go off and on at every paint with the words never set again after it, and the client
-- lays words out when they are SET. So: touched only when it changes, and the words are set again.
local WRAPS = { text = 1, steptext = 1, say = 1 }
local function wrap(fs, on)
  if fs.wraps == on then return end
  fs.wraps = on
  fs.said = nil
  fs:SetWordWrap(on)
end

--- How wide the words are, whatever box they stand in (nil = the client does not say).
local function wide(fs)
  local v = ask(fs.GetUnboundedStringWidth or fs.GetStringWidth, fs)
  return type(v) == "number" and v or nil
end
--- Say it in the first of these sizes that fits the room (Arn, 22 Nov: "cut off again"): never cut while a smaller one would do.
local function fit(fs, words, sizes, colour, justify, room)
  local key = tostring(words) .. "|" .. sizes[1] .. "|" .. math.floor(room) .. "|" .. LT.n
  if fs.fitKey == key and wide(fs) then say(fs, words, fs.fitPx, colour, justify) return fs.fitPx end       -- (measured once, not at every paint)
  local got, asked = sizes[#sizes], false
  for _, px in ipairs(sizes) do
    say(fs, words, px, colour, justify)
    local v = wide(fs)
    asked = v ~= nil
    if not v or v <= room then got = px break end
  end
  fs.fitKey, fs.fitPx = asked and key or nil, got
  return got
end
--- What a row leaves its words: from `x` to the word at its right, a key or the ">" (the same numbers as where they are put, one to spare).
local function rowRoom(w, o, r, x)
  return o.w - x - ((r.less or r.more or r.side) and 62 or w.chip and w.chip + 5 or 6) - (wide(w.b) or 0) - 7
end
--- THE LINE UNDER A NAME IS NOT CUT WHILE THERE IS ANOTHER WAY (25 Dec 2026, the probe on Arn's phone: "Warrior, Eastern Plaguelands, seen 1d" and six
--- more): a size smaller when that is enough; else, of a row that gave its line in parts (`bits`, the most important first), the last parts are left
--- out, whole. What nothing helps stays in its size and ends in "..." (a message on a phone does too). true = something was left out.
local function underLine(fs, r, room)
  fs.dots = r.dots or nil                                  -- (a line that may end in "...": somebody's own words in a list; the studio's look at the words asks)
  local full = plain(r.sub) ~= nil and tostring(r.sub) or ""
  local key = full .. "|" .. math.floor(room) .. "|" .. (type(r.bits) == "table" and #r.bits or 0) .. "|" .. LT.n
  if fs.lineKey == key and wide(fs) then say(fs, fs.lineSaid, fs.linePx, "ink2") return fs.lineShort end
  local words, px, short, asked = full, 11, nil, true
  local function fits(s)
    for _, size in ipairs({ 11, 10 }) do
      say(fs, s, size, "ink2")
      local v = wide(fs)
      if not v then asked = false return size end
      if v <= room then return size end
    end
  end
  local got = fits(full)
  if not got and type(r.bits) == "table" then
    for n = #r.bits - 1, 1, -1 do
      local s = table.concat(r.bits, ", ", 1, n)
      got = fits(s)
      if got or n == 1 then words, short = s, true break end
    end
  end
  px = got or 11
  say(fs, words, px, "ink2")
  fs.lineKey, fs.lineSaid, fs.linePx, fs.lineShort = asked and key or nil, words, px, short
  return short
end

--- Read aloud what the mouse or the pad is on (the PC's own voice; a switch, off until asked for; never in a fight).
function D.Speak(w)
  if D.fight or not (D.Store().easy or {}).speak then return false end
  if not (C_VoiceChat and C_VoiceChat.SpeakText) then return false end
  local out = { w.aloud }
  for _, fs in ipairs(w.aloud and {} or { w.c, w.a, w.b }) do
    local s = fs.said
    if type(s) == "string" and s ~= "" and #s > 1 then out[#out + 1] = s end
  end
  if #out == 0 then return false end
  local line = table.concat(out, ", ")
  if line == D.spoken and D.spokenAt and GetTime and GetTime() - D.spokenAt < 2 then return false end
  D.spoken, D.spokenAt = line, GetTime and GetTime() or nil
  return (pcall(C_VoiceChat.SpeakText, 0, line, 0, 100))
end

--- A button an addon handed in: what a click does, and whether it may (a secure one waits for the overlay).
local function press(def, b)
  def = def or D.homeDef                                    -- (home has rows and keys of its own while you type)
  if type(b) ~= "table" then return nil end
  if type(b.fn) == "function" then
    return function()
      D.fly = nil                                           -- (any other press puts an open pop-out away)
      D.Call(def, "button", b.fn)
      if not b.peek then D.Used(def) end
      if def ~= D.homeDef then D.Learn(def) end            -- (where you use it: the inferred cards)
      if D.PinsPaint then D.PinsPaint() end
      D.Dirty(true)
    end
  end
  return nil
end
D.Press = press
function D.IsSecure(b) return type(b) == "table" and (b.macro or b.item or b.spell) and true or false end

--- What each kind says and does. `w` = the piece, `o` = its box, `m` = the model.
local PAINT = {}
function PAINT.clock(w, o, m)
  if D.List and not D.surf.id then w.act, w.tip = function() D.List() end, "Pull down: what waits for you" end
  say(w.a, date and date("%H:%M") or "", 11, "ink")
  if m.status and m.status.resting and D.Store().sw.signs ~= false then D.DrawBed(w, 31, math.floor(o.h / 2) - 5) end
end
function PAINT.mark(w, o, m)
  local k = m.mark
  if not k then return end
  D.DrawMark(w, k, o.h)
  if D.surf.id then return end
  w.act = type(k.fn) == "function" and function() D.Call({ id = "mark", owner = "mark" }, "mark", k.fn) D.Dirty(true) end or nil
  w.tip, w.aloud = k.tip, k.tip
end
function PAINT.status(w, o, m)
  local s = m.status
  if not s then return end
  D.DrawStatus(w, s, o.h)
  local words = D.StatusWords(s)
  if D.surf.id then return end                             -- (a window in a phone's shape: its signs say it, no more)
  w.act = function() D.page = D.page == "BiSDeck:status" and "home" or "BiSDeck:status" D.Dirty(true) end
  w.tip = table.concat(words, "\n")
  w.aloud = table.concat(words, ", ")
end
function PAINT.close(w)
  say(w.a, "x", 12, "ink2", "CENTER")
  local id = D.surf.id
  w.dragWin = id
  w.act = id and function() D.WinClose(id) end or function() D.Fold() end
  w.tip = id and "Back into the phone" or "Fold it to its foot (the foot's x closes it)"
end
--- The key that makes a window another kind (Arn, 24 Dec: "a button on the pop out to swtch beteween phone just enough and bar"): it
--- shows the shape that comes next.
function PAINT.kind(w)
  local id = D.surf.id
  local to = D.KindNext(D.surf.kind)
  D.KindSign(w, to, 15, "ink2")
  w.dragWin = id
  w.act = function() D.Phone(D.WinKind, id, to) end
  w.tip = "Make it: " .. D.KIND[to]:lower()
  w.aloud = "Make it " .. D.KIND[to]
end
--- A bar's words and their number: a click = more of it.
function PAINT.barwords(w, o, m)
  local b, id = m.bar, D.surf.id
  local only = D.BarOnly(m.def)
  if o.two then
    fit(w.b, b.right, { 12, 11, 10 }, b.ink or "ink2", "LEFT", o.w - 8)
    fit(w.a, b.text or "", { 14, 13, 12, 11, 10 }, "ink", "LEFT", o.w - 8)
  else
    fit(w.b, b.right or "", { 15, 13, 11 }, b.ink or "ink2", "RIGHT", o.w * 0.45)
    fit(w.a, b.text or "", { 15, 14, 13, 12, 11 }, "ink", "LEFT", o.w - 12 - (wide(w.b) or 0))
  end
  w.hot, w.dragWin = b.hot, id
  local far = type(b.frac) == "number" and D.Bits and D.Bits.bar and math.max(0, math.min(1, b.frac)) or nil      -- (how far it is: a thin line at its foot)
  if far then
    D.Bits.bar(w, 1, 4, o.h - 2, o.w - 8, 2, "line2")
    if far > 0 then D.Bits.bar(w, 2, 4, o.h - 2, (o.w - 8) * far, 2, "accent", 1, 1) end
  end
  if not only then w.act = function() D.Phone(D.WinKind, id, "hug", true) end
  elseif m.def.open then w.act = function() D.Phone(D.Open, id) end end
  w.tip = tostring(m.title) .. (only and "" or "\nClick: more of it")
end
function PAINT.barpic(w, o, m) D.BarPic(w, o, m.bar) end
--- page.tel = fn -> { fn =, tip = } or nil: somebody who can be rung.
function PAINT.tel(w, o, m)
  w.act, w.tip = press(m.def, m.tel), m.tel.tip
  D.Tel(w, true)
  w.rad = 12 w.bg:Corner(12) w.wash:Corner(12)             -- (round ends in every look; another kind of piece asks for its own again)
  w.aloud = "Call"
end
function PAINT.out(w, o, m)
  say(w.a, "POP OUT", 11, "accent", "CENTER")               -- (Arn, 23 Dec, looking at the word OUT: "pop this window out so i can use other apps")
  local id = m.def.id
  w.dragApp = id
  w.act = function() D.PopOut(id) end
  w.hush = function() D.Ask(id) end                         -- (asked once an app; this asks again)
  w.tip = "A window of its own, and the phone is free for other apps. (Or drag this out.) Its x puts it back.\nRight-click: as something else"
  w.aloud = "Pop out, a window of its own"
end
function PAINT.gear(w, o)        -- (a word: Arn, 21 Dec 2026, of the "*": "i didnt even know it was settings")
  local there = D.IsSettings(D.page)
  -- (24 Dec 2026, his picks: at home it says STORE; in the store DONE; in an app SETTINGS, that app's own)
  local page = D.page or "home"
  local shop = D.StoreOpen and not there and (page == "home" and "STORE" or page == D.STORE and "DONE") or nil
  fit(w.a, shop or there and "DONE" or "SETTINGS", { 11, 10, 9 }, (there or shop) and "accent" or "ink2", "CENTER", o.w - 6)
  w.wait = not there and shop ~= "DONE" or nil              -- (they turn apps on and off: after the fight)
  if shop then
    w.act = function() if page == "home" then return D.StoreOpen() end D.StoreEnd() end
    w.tip = page == "home" and "Every app there is: get one, set it, take it off" or D.visit and "Close" or D.storeApp and "Back to the app" or "Back to the phone"
    return
  end
  w.act = function()
    if there then return leaveSettings("home") end
    local def = D.defs[D.page or ""]
    local own = D.SetOf(def)
    if not own and def and D.StoreOpen and D.StoreFor(def.id) then return D.StoreOpen(D.StoreFor(def.id), nil, def.id) end
    D.setApp = own and def.id or nil
    D.page = own or D.HasSettings() and "settings" or "switches"
    D.Dirty(true)
  end
  w.tip = there and (D.setApp and "Back to the app" or "Back to the phone") or D.SetOf(D.defs[D.page or ""]) and "Settings of this app. Everybody's: SETTINGS on the home page" or D.HasSettings() and "Settings: every tool's, and the phone's own" or "Settings: what the phone shows, and its size"
end
--- BACK GOES WHERE YOU CAME FROM (Arn, 22 Nov, Combo > Totems: "why from this page if i press back it sends me to the home screen"):
--- a page inside an app (its first row is "<") first, then the app that opened this one, then home.
D.trail = D.trail or {}
function D.Back()
  if D.surf ~= D.mainSurf then                              -- (in a window: only out of a page inside its app; else it is the phone's)
    local def = D.defs[D.page or ""]
    local inside = def and def.page and D.Model().inside
    if inside then D.Call(def, "back", inside) D.Dirty(true) return "inside" end
    return D.Phone(D.Back)
  end
  if D.IsSettings(D.page) then return leaveSettings(D.page ~= "settings" and (D.HasSettings() or D.StoreOpen) and "settings" or "home") end
  local def = D.defs[D.page or ""]
  if def and def.page then
    local inside = D.Model().inside
    if inside then
      D.Call(def, "back", inside)
      D.Dirty(true)
      return "inside"
    end
  end
  if D.page == D.STORE and D.storeBack then
    D.page, D.storeBack = D.storeBack, nil
    D.Dirty(true)
    return D.page
  end
  while #D.trail > 0 do
    local t = table.remove(D.trail)
    local d = D.defs[t.id]
    if d and d.page and not d.parked and t.id ~= D.page then
      if t.tab then d.tab = t.tab end
      D.page = t.id
      D.Dirty(true)
      return t.id
    end
  end
  if D.visit then return D.Close() end
  D.page = "home"
  D.Dirty(true)
  return "home"
end
function PAINT.back(w) say(w.a, "<", 15, "accent", "CENTER") w.act = function() D.Back() end w.tip = #D.trail > 0 and "Back" or nil end
--- A thin drawn bar on a piece whose click area is bigger than it looks (the home bar, the corner, the progress).
local function stripe(w, key, point, x, y, wide, high, colour, a)
  local t = w[key]
  if not t then t = w:CreateTexture(nil, "OVERLAY") w[key] = t end
  t:ClearAllPoints()
  t:SetPoint(point, w, point, x, y)
  t:SetSize(wide <= 4 and D.Px(wide) or wide, high <= 4 and D.Px(high) or high)
  local r, g, b = rgb(colour)
  t:SetColorTexture(r, g, b, a or 1)
  t:Show()
end
function PAINT.pill(w, o) w.bg:Corner(math.floor(o.h / 2)) w.bg:SetColorTexture(own(D.Theme().hex.pill or LK.BODY.hex.pill)) 
  if D.surf.id then return end
  -- (Arn, 23 Dec: "that is also how i minimized the phone": the red light = pull down, no light = folds; the clock always pulls down)
  w.act, w.tip = function() if D.List and (D.listOpen or D.NotifyCount and D.NotifyCount() > 0) then D.List() else D.Fold() end end, "Fold the phone"
  if D.surf == D.mainSurf then D.pillAt = { x = o.x + o.w / 2, y = o.y, w = o.w, h = o.h } end      -- (DeckRing.lua grows out of it)
end   -- (the camera)
function PAINT.home(w, o) 
  local body = D.Shape().body
  stripe(w, "fill", "CENTER", 0, 0, o.w, 4, body and "ink" or "dim", body and 1 or 0.6)
  if D.Locked and D.Locked() then                            -- (on the picture: white, whatever the look)
    w.fill:SetColorTexture(1, 1, 1, 1)
    w.act, w.hush, w.tip = function() D.LockOpen() end, D.WallNext, D.wallAll and "Back to the picture" or "Open\nRight-click: the next wallpaper"
    return
  end
  local id = D.surf.id
  if id then w.act, w.tip = function() D.WinClose(id) end, "Back into the phone" return end
  w.act = function()
    if D.visit then return D.Close() end
    if D.surf == D.mainSurf and D.LockTap and D.LockTap() then return end      -- (the second of two quick ones)
    D.trail, D.setWords = {}, nil
    D.page = "home"
    D.Dirty(true)
  end
  w.tip = "Home" .. (D.walls and #D.walls > 0 and "\nTwo quick clicks: lock the phone" or "")
end
--- The title: a size down when it would be cut (the game says how wide the words are).
function PAINT.title(w, o, m)
  fit(w.a, m.title or "", o.h >= 28 and { 26, 23, 20, 17, 14, 12 } or { 20, 17, 14, 12 }, "ink", nil, o.w - 4)
  if m.face and D.Face then
    local t = D.FACE.title
    local y = (o.h - (o.under and T.DECK_L.KICK or 0)) / 2
    D.FaceRound(w, -t.room / 2, y, t.disc)
    D.Face(w, m.face, t.hole, -t.room, t.room, y - t.hole / 2)
  end
end
--- One of a family's apps in the bar over the foot (DeckFamily.lua): its sign, its word. The one you are in has the accent and a short line over it
--- (never the colour alone); its number stands at the sign's corner.
D.PART = { sign = 17, top = 5, line = 22 }
function PAINT.part(w, o, m)
  local p = m.parts and m.parts[o.i]
  if not p then return end
  local P, is = D.PART, o.i == m.partAt
  local away = not is and D.IsOut and D.IsOut(p.def.id)
  local ink = is and "accent" or "ink2"
  stripe(w, "fill", "TOPLEFT", 0, 0, o.w, 1, "line2")
  if is then stripe(w, "fill2", "TOP", 0, 0, P.line, 2, "accent") end
  local own, art = p.sign and D.ART.sign and D.ART.sign .. p.sign, p.def.art or D.ART[p.def.id]
  local file = own or art
  if file then
    if not w.pic then w.pic = w:CreateTexture(nil, "ARTWORK") end
    local t = w.pic
    if t.art ~= file then t.art = file t:SetTexture(file) end
    D.Crop(t, own and D.WHOLE or nil)
    t:ClearAllPoints() t:SetPoint("TOP", w, "TOP", 0, -P.top) t:SetSize(P.sign, P.sign)
    if own then t:SetVertexColor(rgb(ink)) w.tinted = true end
    t:Show()
  end
  w.signOn = file and true or nil
  fit(w.a, away and p.word .. " out" or p.word, file and { 10, 9, 8 } or { 12, 11, 10, 9, 8 }, ink, "CENTER", o.w - 2)
  local n = p.def.badge and D.Call(p.def, "badge", p.def.badge)
  if n then say(w.b, tostring(n), 10, "gold", "LEFT") end
  w.aloud = p.word .. (is and ", open" or "")
  if is then return end
  local id = p.def.id
  w.act = function() D.FamilyGo(id) end
  w.tip = p.word .. (type(p.def.about) == "string" and "\n" .. p.def.about or "") .. (away and "\nOut on your screen: a click shows where, its x puts it back" or "")
end
function PAINT.kicker(w, o, m)
  if D.Shape().body then                                   -- (said once: an app whose line is only its own name again)
    local k = tostring(m.kicker or "")
    return fit(w.a, k:lower() == tostring(m.title or ""):lower() and "" or k, { 12, 11, 10, 9 }, m.kickInk or "dim", o.left and "LEFT" or "RIGHT", o.w - 4)
  end
  fit(w.a, (m.kicker or ""):upper(), { 11, 10, 9 }, m.kickInk or "accent", o.left and "LEFT" or "RIGHT", o.w - 4)
end
function PAINT.code(w, o) say(w.a, (D.Shape().body or o.w < 90) and "deck " .. MINOR or "deck " .. MINOR .. " " .. (D.profile or "?"):sub(1, 2):lower() .. " " .. math.floor(D.W) .. "x" .. math.floor(D.H) .. ((D.overN or 0) > 0 and " c" .. D.overN or ""), 9, "dim", "RIGHT") end
function PAINT.size(w)
  if D.listOpen then return end                             -- (the pulled-down list lies over it, its corner peeked out)
  stripe(w, "fill", "BOTTOMRIGHT", -2, 2, 14, 3, "accent") stripe(w, "fill2", "BOTTOMRIGHT", -2, 2, 3, 14, "accent")
end
function D.HushOf(c) return function() if c.guess then D.Unlearn(c.def.id, c.guess) end D.Hush(c.def.id, c.p, c.lines or {}) end end
function PAINT.card(w, o, m)
  local c = m.cards[o.i]
  local l = c and c.lines or {}
  fit(w.c, (l.hot and "! " or "") .. (l[1] or ""), { 11, 10, 9 }, "accent", nil, o.w - (o.size == "S" and 36 or 78))        -- (never by colour alone: the gold bar and a mark)
  if o.size == "S" then
    local short = l[4] ~= nil and l[4] ~= "" and l[4] or l[3] or ""
    fit(w.a, short, { 15, 13, 11 }, l[4] ~= nil and l[4] ~= "" and l[5] or "ink", nil, o.w - 14)
    w.tip = l[3] ~= nil and l[3] ~= "" and tostring(l[1] or "") .. ": " .. tostring(l[3]) or nil
  else
    say(w.b, l[4] or "", 15, l[5] or "ink2", "RIGHT")
    fit(w.a, l[3] or "", { 16, 14, 12 }, "ink", nil, o.w - 24 - (wide(w.b) or 0))
  end
  w.hot = l.hot
  if c then w.hush = D.HushOf(c) end
  w.tip = w.tip or "Right-click: hidden until it has something new"
  if c and c.def.card and D.WinCan and D.WinCan(c.def.id) then w.dragApp = c.def.id end
  if c and (c.def.page or c.def.open) then w.act, w.wait = function() D.Open(c.def.id) end, D.OpenWaits(c.def) end
end
function PAINT.app(w, o, m)
  local d = m.apps[o.i]
  if not d then return end
  local state = d.dev and "dev" or D.State(d)
  local gray = state ~= "on"
  if o.words then return D.WordTile(w, o, d, state, gray) end
  local art = d.art or (D.ART and D.ART[d.id])
  if art then
    if not w.pic then
      w.pic = w:CreateTexture(nil, "ARTWORK")
      w.pic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    end
    if w.pic.art ~= art then w.pic.art = art w.pic:SetTexture(art) end
    D.Crop(w.pic)                                         -- (never a row's leftover crop)
    local s = o.wide and 26 or o.bare and o.h - 15 or o.kind == "app" and math.floor(math.min(34 * math.max(0.75, o.k or 1), o.h - 20)) or 34
    w.pic:ClearAllPoints()
    if o.wide then w.pic:SetPoint("LEFT", w, "LEFT", 5, 0)
    elseif o.kind == "app" then w.pic:SetPoint("TOP", w, "TOP", 0, o.bare and -2 or (o.k or 1) < 1 and -4 or -5)
    else w.pic:SetPoint("CENTER", w, "CENTER", 0, 0) end
    w.pic:SetSize(s, s)
    if w.pic.SetDesaturated then w.pic:SetDesaturated(gray) end
    w.pic:SetAlpha(gray and 0.55 or 1)
    w.pic:Show()
  end
  say(w.a, art and "" or d.icon or (d.name or "?"):sub(1, 2), math.floor(15 * (o.k or 1)), gray and "dim" or "ink", "CENTER")
  local big = o.k and o.k > 1.3
  fit(w.c, (o.kind == "app" or o.wide) and (d.name or "") or "", o.bare and { 9, 8, 7 } or big and { 13, 11, 10 } or (o.k or 1) < 1 and { 10, 9, 8 } or { 11, 10, 9 }, D.Pinned(d.id) and "gold" or gray and "dim" or "ink2", o.wide and "LEFT" or "CENTER", o.w - (o.wide and 66 or o.bare and 0 or 2))
  local n = (state == "on" or state == "dev") and d.badge and D.Call(d, "badge", d.badge)
  if type(n) == "number" and n > 0 then say(w.b, tostring(n), 11, gray and "dim" or "gold", "RIGHT")
  else say(w.b, o.kind == "app" and not o.bare and (o.k or 1) >= 1 and ({ off = "OFF", missing = "GET", dev = "DEV" })[state] or "", 10, "dim", "RIGHT") end   -- (a word, never the gray alone)
  w.wait = D.OpenWaits(d)
  w.act = function() D.trail = {} D.page = D.page ~= d.id and "home" or D.page D.Open(d.id) end      -- (from an icon: an app of its own, not the next one of a trail)
  if D.WinCan and D.WinCan(d.id) then w.dragApp = d.id end
  w.tip = (d.name or d.key) .. (({ off = " - off: what it is, and a button to turn it on", missing = " - you do not have it: what it is", dev = " - a tool of ours" })[state] or "")
    .. (o.kind == "app" and (D.Pinned(d.id) and "\nPinned to the top. Right-click: unpin" or "\nRight-click: pin to the top") or "")
  if o.kind == "app" then w.appId = d.id end
end
PAINT.railapp = PAINT.app
--- AN APP AS A WORD (Arn, 21 Dec 2026: "lets just use words?"): its name at the left, its number (or OFF / GET / DEV) at the right,
--- what it does under the mouse.
function D.WordTile(w, o, d, state, gray)
  local n = (state == "on" or state == "dev") and d.badge and D.Call(d, "badge", d.badge)
  local right = type(n) == "number" and n > 0 and tostring(n) or ({ off = "OFF", missing = "GET", dev = "DEV" })[state] or ""
  say(w.b, right, 11, type(n) == "number" and n > 0 and not gray and "gold" or "dim", "RIGHT")
  local rw = right ~= "" and (wide(w.b) or #right * 7) + 4 or 0
  local pin = D.Pinned(d.id)
  -- (a long name beside a number: the number gives way first, so the words of a page keep one size)
  if fit(w.a, d.name or d.key or "?", { 12, 11, 10, 9 }, pin and "gold" or gray and "dim" or "ink", "LEFT", o.w - 14 - rw) < 11 and type(n) == "number" and n > 0 then
    say(w.b, right, 9, gray and "dim" or "gold", "RIGHT")
    fit(w.a, d.name or d.key or "?", { 11, 10, 9 }, pin and "gold" or gray and "dim" or "ink", "LEFT", o.w - 16 - (wide(w.b) or #right * 6))
  end
  w.act = function() D.trail = {} D.page = D.page ~= d.id and "home" or D.page D.Open(d.id) end
  w.wait = D.OpenWaits(d)
  w.appId = d.id
  if D.WinCan and D.WinCan(d.id) then w.dragApp = d.id end
  -- (out on the screen: the word says so. Arn, 24 Dec: Maps only blinked at a Rides window - "no indication that thats why")
  local away = state == "on" and D.AppOut and D.AppOut(d)
  if away then
    say(w.b, "OUT", 11, "accent", "RIGHT")
    fit(w.a, d.name or d.key or "?", { 12, 11, 10, 9 }, pin and "gold" or "ink", "LEFT", o.w - 16 - (wide(w.b) or 24))
  end
  local about = type(d.about) == "string" and d.about or nil
  w.tip = (d.name or d.key or "?") .. (about and "\n" .. about or "") .. (away and "\nOut on your screen: a click shows where, its x puts it back" or "") .. (({ off = "\nOff: a click shows what it is, and a button to turn it on", missing = "\nYou do not have it: a click shows what it is", dev = "\nA tool of ours" })[state] or "")
    .. (pin and "\nPinned to the top. Right-click: unpin" or "\nRight-click: pin to the top")
end
--- A TOOL AS A TILE ON THE SETTINGS PAGE: its name, and a green dot when it is on - or the word OFF (never the colour alone).
function PAINT.settile(w, o, m)
  local e = m.tiles[o.i]
  if not e then return end
  local is = e.on and D.Call(D.SetDef(e.id, e.name), "on", e.on) and true or false
  if e.on and is then
    if not w.dot then w.dot = w:CreateTexture(nil, "ARTWORK") D.Dot(D.Soft(w.dot), 7) w.dot:SetPoint("RIGHT", w, "RIGHT", -6, 0) end
    w.dot:SetVertexColor(rgb("good"))
    w.dot:Show()
  end
  say(w.b, e.on and not is and "OFF" or "", 10, "dim", "RIGHT")
  fit(w.a, e.short or e.name or "?", { 12, 11, 10, 9 }, e.own and "gold" or (e.on and not is) and "dim" or "ink", "LEFT", o.w - 14 - (not e.on and 0 or is and 9 or 22))
  w.act = e.go or function() D.setApp = nil D.page = e.id D.Dirty(true) end
  if e.on and e.set then w.hush = flipSetting(e) end
  w.aloud = (e.name or "") .. (e.on and (is and ", on" or ", off") or "")
  w.tip = (e.name or "?") .. (e.about and "\n" .. e.about or "") .. (e.on and "\nRight-click: turn it " .. (is and "off" or "on") or "")
end
--- A SWITCH ON A ROW (`sw` = true / false): a round pill with its knob and its word. Its own little frame, no mouse: the row is pressed.
D.PAIR = 7.5                                              -- (a row of two lines: each this far from its middle)
D.PILL = { w = 42, h = 17, knob = 11 }
function D.Pill(w, is)
  local P, p = D.PILL, w.pill
  if not p then
    p = CreateFrame("Frame", nil, w)
    w.pill = p
    p:SetSize(P.w, P.h)
    p:SetPoint("RIGHT", w, "RIGHT", -7, 0)
    p.edge = D.Rounded(p, "BACKGROUND", P.h, 0, 0)
    p.fill = D.Rounded(p, "BACKGROUND", P.h, 1, 1)
    p.knob = p:CreateTexture(nil, "ARTWORK")
    D.Dot(D.Soft(p.knob), P.knob)
    p.a = text(p, 10)
  end
  p:SetFrameLevel((w:GetFrameLevel() or 1) + 1)
  local solid = D.Shape().solid and is                      -- (the new looks: on = filled)
  local r, g, b = rgb(solid and "fill" or is and "accent" or "line2") p.edge:SetColorTexture(r, g, b, 1)
  r, g, b = rgb(solid and "fill" or is and "accentSoft" or "sunken") p.fill:SetColorTexture(r, g, b, 1)
  p.knob:SetVertexColor(rgb(solid and "onFill" or is and "accent" or "dim"))
  if p.is ~= is then
    p.is = is
    p.knob:ClearAllPoints() p.knob:SetPoint(is and "RIGHT" or "LEFT", p, is and "RIGHT" or "LEFT", is and -3 or 3, 0)
    p.a:ClearAllPoints() p.a:SetPoint(is and "LEFT" or "RIGHT", p, is and "LEFT" or "RIGHT", is and 8 or -6, 0)
  end
  say(p.a, is and "ON" or "OFF", 10, solid and "onFill" or is and "ink" or "dim", is and "LEFT" or "RIGHT")
  p:Show()
  w.chip = P.w + 7
end
--- One of a row's choices (`seg` = { values, at, pick = fn(i) }): all of them in sight, the one that counts lit.
function PAINT.seg(w, o)
  D.one = o.one                                            -- (a font's name in its own letters)
  fit(w.a, o.word, { 12, 11, 10, 9 }, o.on and (D.Shape().solid and "onFill" or "ink") or "ink2", "CENTER", o.w - 6)
  D.one = nil
  w.lit, w.act, w.tip, w.over = o.on, o.act, o.tip, o.over
end
function PAINT.morecards(w, o, m)
  local n = o.i or 0
  say(w.a, n > 0 and (n .. " MORE CARDS") or "BACK TO THE FIRST", 11, "accent", "CENTER")
  w.act = function()
    local at = (D.cardSkip or 0) + math.max(1, o.n or 1)
    D.cardSkip = n > 0 and at < #m.cards and at or nil
    D.Dirty(true)
  end
end
function PAINT.cardline(w, o)
  say(w.a, o.left or "", 12, "ink2")
  say(w.b, o.right or "", 12, "ink2", "RIGHT")
end
function PAINT.appprev(w, o, m)
  D.appRoom, D.appN = o.room, #m.apps
  local there = o.i > 1
  say(w.a, "<", 15, there and "accent" or "dim", "CENTER")
  w.act = there and function() D.AppPage(-1) end or nil
  w.tip = there and "The icons before" or nil
end
function PAINT.appnext(w, o, m)
  D.appRoom, D.appN = o.room, #m.apps
  local there = o.i < o.n
  say(w.a, ">", 15, there and "accent" or "dim", "CENTER")
  w.act = there and function() D.AppPage(1) end or nil
  w.tip = there and "More icons" or nil
end
function PAINT.appinfo(w, o) say(w.a, o.i .. " / " .. o.n, 12, "ink2", "CENTER") end
function PAINT.dock(w, o, m)
  local d = m.dock[o.i]
  if not d then return end
  local hot = D.Call(d, "dock", d.dock.hot)
  fit(w.a, (hot and "! " or "") .. (d.dock.word or ""), { 11, 10, 9 }, hot and "gold" or "ink2", "CENTER", o.w - 4)
  w.act = press(d, d.dock)
end
function PAINT.box(w, o, m)
  local b = m.boxes[o.i] or {}
  fit(w.c, b[1] or "", { 11, 10, 9 }, "dim", nil, o.w - 10)
  fit(w.a, b[2] == 0 and "0" or tostring(b[2] or ""), { 17, 14, 12, 10 }, b[3] or "ink", nil, o.w - 10)
  w.tip = b.tip
  if b.fn then w.act = press(m.def, b) say(w.b, ">", 11, "accent", "RIGHT") end   -- (it can be pressed: it looks like it)
end
function PAINT.tab(w, o, m)
  local onTab = m.tab == o.i
  fit(w.a, m.tabs[o.i] or "", { 12, 11, 10, 9 }, onTab and "ink" or "dim", "CENTER", o.w - 4)
  w.lit = onTab
  if onTab and D.Shape().under then stripe(w, "fill", "BOTTOM", 0, 2, math.min(o.w - 8, (wide(w.a) or 30) + 4), 2, "accent") end
  w.act = function() m.def.tab = o.i D.Dirty(true) end
end
--- A search line (page.find = fn(tab) -> { hint, get = fn -> words, set = fn(words), enter = fn(words) }): one EditBox a deck, laid
--- over its box. Typing paints at the next beat; Enter and Esc let go; a fight takes it away.
D.homeDef = D.homeDef or { owner = "BiSDeck", key = "home", id = "home", name = "Home" }
--- SHIFT-CLICK A LINK INTO THE LINE (Arn, 23 Dec: "i cant shift click to link stuff in messages app"). The game puts a link only into
--- boxes of its own (ChatFrameUtil.InsertLink) and answers false for ours; so we listen AFTER it (hooksecurefunc: nothing of the game's
--- is replaced). The line that has the cursor takes it: whole on a line to write on (find.low), its name on a search line. Because the
--- game heard "false", a stack opens the split window in the same click: that one is shut again and the cursor comes back.
D.lines = D.lines or {}                                   -- every EditBox made: the phone's, the pulled-out windows'
D.SPLIT = { "StackSplitFrame", "EUI_BagsStackSplitFrame" }  -- the game's, EllesmereUI's in its place
local function focused(e) return e.HasFocus and ask(e.HasFocus, e) == true end
local function shown(name) local w = rawget(_G, name) return type(w) == "table" and w.IsShown and ask(w.IsShown, w) == true and w or nil end
local linkAt, linkWas                                     -- (one click can come by both doors)
function D.TakeLink(link)
  link = plain(link)
  if type(link) ~= "string" or link == "" then return false end
  local e
  for _, x in ipairs(D.lines) do if focused(x) then e = x end end
  if not (e and e.x) then return false end
  local t = GetTime and GetTime() or 0
  if linkAt == t and linkWas == link then return false end
  linkAt, linkWas = t, link
  if e.x.low then
    if #(e:GetText() or "") + #link > (e.most or 120) then return false end     -- (half a link is no link)
    e:Insert(link)
  else e:SetText(link:match("|h%[(.-)%]|h") or link) end
  e.typed(e)
  local open, C = {}, rawget(_G, "C_Timer")
  for _, name in ipairs(D.SPLIT) do open[name] = shown(name) ~= nil end
  if C and C.After then C.After(0, function()
    local shut
    for _, name in ipairs(D.SPLIT) do
      local w = not open[name] and shown(name)
      if w then shut = pcall(w.Hide, w) end
    end
    if shut and e.IsVisible and ask(e.IsVisible, e) then e:SetFocus() end
  end) end
  return true
end
function D.LinkDoor()
  if D.linkDoor or not hooksecurefunc then return end
  D.linkDoor = true                                       -- (once a session: a newer copy of this file answers the same hook)
  local U = rawget(_G, "ChatFrameUtil")
  if type(U) == "table" and type(U.InsertLink) == "function" then hooksecurefunc(U, "InsertLink", function(l) D.TakeLink(l) end) end
  if type(rawget(_G, "ChatEdit_InsertLink")) == "function" then hooksecurefunc(_G, "ChatEdit_InsertLink", function(l) D.TakeLink(l) end) end
end
function PAINT.find(w, o, m)
  local f, x = D.frame, m.find
  local e = f.find
  if not e then
    e = CreateFrame("EditBox", nil, f)
    f.find = e
    D.lines[#D.lines + 1] = e
    D.LinkDoor()
    e:SetAutoFocus(false)
    e:SetMaxLetters(120)
    e:SetTextInsets(7, 7, 0, 0)
    LT.Set(e, 13)
    e.surf = D.surf
    function e.typed(self)
      local words = self:GetText() or ""
      D.On(self.surf, function()
        if self.x and self.x.set then D.Call(self.def, "find", self.x.set, words) end
        D.skip = 0
        if self.hint then self.hint:SetShown(words == "") end
        if self.by then self.by:SetShown(words == "" and self.x and self.x.by ~= nil or false) end
        if self.surf.id then D.winSoon = true else D.soon = true end
        D.Dirty()
      end)
    end
    e:SetScript("OnTextChanged", function(self, user)
      if self.quiet or user == false then return end
      self:typed()
    end)
    -- (Tab writes what the grey letters say, the arrows go through the offers, Enter on one of them writes it: DeckFind.lua)
    e:SetScript("OnTabPressed", function(self) if self.x and self.x.tab then D.On(self.surf, self.x.tab) end end)
    e:SetScript("OnArrowPressed", function(self, key) if (key == "UP" or key == "DOWN") and self.x and self.x.move then D.On(self.surf, self.x.move, key == "UP" and -1 or 1) end end)
    e:SetScript("OnEnterPressed", function(self)
      if self.x and self.x.stay and D.On(self.surf, self.x.stay) then return end
      local go, words = self.x and self.x.enter, self:GetText() or ""
      self:ClearFocus()
      D.On(self.surf, function()
        if go then D.Call(self.def, "find", go, words) if self.def and self.def ~= D.homeDef then D.Used(self.def) end end
        D.Dirty(true)
      end)
    end)
    e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    e:SetScript("OnHide", function(self) self:ClearFocus() end)
    e.hint = text(e, 12, "dim")
    e.hint:SetPoint("LEFT", e, "LEFT", 7, 0)
    e.ghost, e.wide = text(e, 13, "dim"), text(e, 13)        -- (the grey letters; the typed ones once more, unseen, to know how wide they are)
    e.wide:SetPoint("LEFT", e, "LEFT", 7, 0)
    e.wide:Hide()
    e.by = text(e, 10, "accent")
    e.by:SetPoint("RIGHT", e, "RIGHT", -8, 0)
  end
  e.def, e.x = m.def or D.homeDef, x
  local most = tonumber(x.max) or 120
  if e.most ~= most then e.most = most e:SetMaxLetters(most) end
  local now = x.get and D.Call(e.def, "find", x.get) or ""
  now = type(now) == "string" and now or ""
  if (e:GetText() or "") ~= now and not (e.HasFocus and ask(e.HasFocus, e) == true) then
    e.quiet = true
    e:SetText(now)
    e.quiet = nil
  end
  local r, g, b = rgb("ink")
  e:SetTextColor(r, g, b, 1)
  say(e.hint, x.hint or "search", 12, "dim")
  e.hint:SetShown((e:GetText() or "") == "")
  say(e.by, x.by or "", 10, "accent", "RIGHT")
  e.by:SetShown(x.by ~= nil and (e:GetText() or "") == "")
  local grey = x.ghost and D.Call(e.def, "find", x.ghost) or nil
  if grey then
    say(e.wide, e:GetText() or "", 13, "ink")
    e.wide:SetAlpha(0)                                      -- (after every colour: SetTextColor brings the letters back, Arn's "Invite" stood there twice)
    say(e.ghost, grey, 13, "dim")
    e.ghost:ClearAllPoints()
    e.ghost:SetPoint("LEFT", e, "LEFT", 7 + (ask(e.wide.GetStringWidth, e.wide) or 0), 0)
    e.ghost:SetPoint("RIGHT", e, "RIGHT", -7, 0)
  end
  e.ghost:SetShown(grey ~= nil)
  e.wide:SetShown(grey ~= nil)
  e:ClearAllPoints()
  e:SetAllPoints(w)
  e:SetFrameLevel((f:GetFrameLevel() or 1) + 6)
  e:Show()
  f.findAt = D.paints
end
--- A CONVERSATION (Arn, 23 Dec: "two people with the phone app show as different better messages ... blue chat and green chat
--- bubbles"): a row with `bubble = "blue" / "green"` (yours, at the right), "them" (at the left), or "note" / "time" (small words,
--- `mine = true` = under yours). The ground is one of the page's boxes (D.CardBoxes), as wide as its words.
D.BUBBLE_LINES = 12                                       -- a bubble is as high as its words: one whisper (250 letters at most) = one bubble
D.BUBBLE = 0.8                                            -- the most of the page one takes
--- How many lines a bubble's words take on a row `room` wide (nil = the client does not say how wide words are: the layout guesses from the letters).
-- (Arn's picture, 27 Dec: "gl big pumper i want to see you in the top 10 in the world" on two lines, with room for a third left empty.) Broken word by word as the
-- client does it, measured once per words, width and letters.
local function ruler()
  local f = D.frame
  local fs = f and f.ruler
  if f and not fs then
    fs = f:CreateFontString(nil, "BACKGROUND")
    f.ruler = fs
    fs:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
    fs:SetAlpha(0)
    fs:SetWordWrap(false)
  end
  return fs
end
--- A ROW THAT SAYS ITS LINE WHOLE (`whole`, the hub's switches, steps and keys; 1 Jan 2027, Gamba's first night on the phone: "Lucky, Golden Hand or The
--- House, by your na..."). True = its line needs two, beside what stands at its right. Asked by the layout (how high) and by the paint, so they agree.
local deep, deepN = {}, 0
function D.Deep(r)
  if not (r.whole and plain(r.sub) ~= nil) then return false end
  local words = tostring(r.sub)
  local right = (r.sw ~= nil and D.PILL.w + 12 or (r.less or r.more or r.side) and 62 or 6) + ((r.less or r.more) and #D.Bare(r.right) * 6 or 0)
  local room = math.floor(D.W - 28 - 8 - 7 - right)
  local key = words .. "|" .. room .. "|" .. LT.n .. (D.one and "|1" or "")
  if deep[key] ~= nil then return deep[key] end
  local fs = ruler()
  if fs then say(fs, words, 10, "ink2", "LEFT") end
  local v = fs and wide(fs)
  if fs then say(fs, "", 10, "ink2", "LEFT") end
  if not v or v <= 0 then return #words * 5 > room end       -- (the client does not say yet: a guess, asked again next time)
  if deepN >= 300 then deep, deepN = {}, 0 end
  deep[key], deepN = v > room, deepN + 1
  return deep[key]
end
local ruled, ruledN = {}, 0
function D.BubbleLines(text, room)
  local f = D.frame
  text, room = tostring(text or ""), math.floor(math.floor(room) * D.BUBBLE) - 20      -- (the ground's edges: 11 and 9)
  if not f or room < 20 then return nil end
  local key = text .. "|" .. room .. "|" .. LT.n .. (D.one and "|1" or "")
  if ruled[key] then return ruled[key] end
  local fs = ruler()
  local function long(words) say(fs, words, 13, "ink", "LEFT") return wide(fs) end
  local all = long(text)
  if not all or all <= 0 then say(fs, "", 13, "ink", "LEFT") return nil end
  local n, line = 1, ""
  if all > room then
    for word in text:gmatch("%S+") do
      local more = line == "" and word or line .. " " .. word
      if (long(more) or 0) <= room then line = more
      else
        if line ~= "" then n = n + 1 end
        local own = long(word) or 0                          -- (a word longer than a line is broken anywhere)
        if own > room then n = n + math.ceil(own / room) - 1 end
        line = word
      end
    end
  end
  say(fs, "", 13, "ink", "LEFT")
  if ruledN >= 300 then ruled, ruledN = {}, 0 end
  ruled[key], ruledN = n, ruledN + 1
  return n
end
local function bubble(w, o, r, m)
  local mine = r.bubble == "blue" or r.bubble == "green"
  w.bg:SetColorTexture(0, 0, 0, 0)
  say(w.b, "", 11) say(w.c, "", 11)
  w.bubble = r.bubble
  if r.bubble == "note" or r.bubble == "time" then
    fit(w.a, r.text or "", { 11, 10, 9 }, r.ink or "dim", r.bubble == "time" and "CENTER" or r.mine and "RIGHT" or "LEFT", o.w - 20)
    return
  end
  local most = math.floor(o.w * D.BUBBLE)
  w.a:SetWordWrap(false)
  say(w.a, r.text or "", 13, mine and "onShade" or "ink", "LEFT")
  local need = math.ceil((wide(w.a) or #tostring(r.text) * 6) + 26)
  w.a:SetWordWrap(o.two and true or false)
  w.bubW = o.two and most or math.max(34, math.min(most, need))
  w.bubX = mine and o.w - w.bubW or 0
  w.act, w.tip, w.link = press(m.def, r.act), r.tip, r.link
end
--- WHAT CAN BE PRESSED LOOKS LIKE IT (Arn, 22 Nov: "need a way were stuff is distinguished this is clickable or this is just
--- information"): a row that does something has a ground and a chip at its right with the word of what it does (its `verb`, a secure
--- button's word, a switch's own value) or ">"; a row that only says something has neither.
local function chip(w, word, ink, off)
  if not w.v then
    w.vb = CreateFrame("Frame", nil, w)
    w.vb.bg = D.Rounded(w.vb, "BORDER", 9)
    w.v = text(w.vb, 11)
  end
  -- (24 Dec 2026, Arn: "more cleaner look": where rows stand in a box, a plain ">" has no ground - the row itself is the key)
  local bare = word == ">" and D.Shape().group
  local px = fit(w.v, word, { 11, 10, 9 }, bare and "dim" or ink or "accent", "CENTER", 78)
  local cw = bare and 16 or math.max(24, math.min(90, (wide(w.v) or #word * 6.4) + 16))
  w.vb:SetFrameLevel((w:GetFrameLevel() or 1) + 1)
  w.vb:ClearAllPoints()
  w.vb:SetPoint("RIGHT", w, "RIGHT", (bare and -4 or -6) - (off or 0), 0)
  w.vb:SetSize(cw, 20)
  w.vb.bg:Corner(D.Shape().group and 10 or D.RADIUS.btn)
  w.vb.bg:SetColorTexture(ground("accentSoft"))
  w.vb.bg:SetShown(not bare)
  w.v:ClearAllPoints()
  w.v:SetPoint("CENTER", w.vb, "CENTER", 0, 0)
  w.vb:Show()
  w.v:Show()
  w.chip = cw + 6
  return px
end
--- The word on a row's chip, and whether its right words moved onto it (nil = no chip).
function D.Verb(r)
  local a = r.act
  if not a or r.side or r.less or r.more or r.sw ~= nil then return nil end
  if r.verb then return r.verb end
  if a.chip and r.right then return r.right, true end
  if D.IsSecure(a) then return a.word end
  return ">"
end
--- A LINE OF SQUARES (22 Dec 2026, the Recipes app, Arn's pick "A, C behind the recipe tap": every recipe a square that turns green):
--- one piece, its squares plain textures on it (225 of them are 15 pieces, not 225 frames); which one was pressed = where the
--- mouse is over it. Their size comes from the layout (T.DeckSquare).
D.SQUARES = 15
function D.SquareAt(w, n)
  local x = GetCursorPosition()
  local s, l = ask(w.GetEffectiveScale, w) or 1, ask(w.GetLeft, w)
  if type(x) ~= "number" or type(l) ~= "number" or s <= 0 then return nil end
  local size, gap, pad = T.DeckSquare(ask(w.GetWidth, w) or 0)
  local i = math.floor((x / s - l - pad) / (size + gap)) + 1
  return i >= 1 and i <= n and i or nil
end
function D.SquareRow(w, o, m, r)
  w.bg:SetColorTexture(0, 0, 0, 0)
  local bar = D.Bits and D.Bits.bar
  if not bar then return end
  local size, gap, pad = T.DeckSquare(o.w)
  for i, ink in ipairs(r.squares) do
    local x = pad + (i - 1) * (size + gap)
    if r.lit == i then bar(w, i, x - 1, 0, size + 2, size + 2, "ink") bar(w, 50 + i, x + 1, 2, size - 2, size - 2, ink, 1, 1)
    else bar(w, i, x, 1, size, size, ink) end
  end
  w.act = r.pick and press(m.def, { fn = function() local i = D.SquareAt(w, #r.squares) if i then r.pick(i) end end }) or nil
  w.tip, w.noWash = r.tip, true
end
function PAINT.row(w, o, m)
  local r = m.rows[o.i] or {}
  if r.squares then return D.SquareRow(w, o, m, r) end
  if r.bubble then return bubble(w, o, r, m) end
  local verb, moved = D.Verb(r)
  w.bagItem = type(r.bagItem) == "table" and r.bagItem or nil
  if not (r.act or r.side or r.less or r.more) then w.bg:SetColorTexture(0, 0, 0, 0) end
  if r.head then
    w.bg:SetColorTexture(0, 0, 0, 0)
    w.flush = D.Shape().solid
    say(w.c, "", 11)
    say(w.a, r.text or "", 11, "accent")
    say(w.b, r.right or "", 11, r.ink or "ink2", "RIGHT")
    w.tip = r.tip
    return
  end
  local sh = D.Shape()
  w.flush, w.over = r.flush or sh.solid and not r.pic and (r.mark == nil or r.mark == "" or r.sub ~= nil) or nil, r.over
  if o.seg then verb = nil w.tall = true end
  if verb then chip(w, verb, moved and r.ink or r.verbInk) if r.tel then D.Tel(w.vb, true) w.v:Hide() end end
  if r.sw ~= nil then D.Pill(w, r.sw and true or false) w.aloud = tostring(r.text) .. (r.sw and ", on" or ", off") end
  if r.pic then
    if not w.pic then
      w.pic = w:CreateTexture(nil, "ARTWORK")
      w.pic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    end
    if w.pic.art ~= r.pic then w.pic.art = r.pic w.pic:SetTexture(r.pic) end
    -- (a picture cut out of a sheet - a class's circle: r.coords; else the icon's own edge trimmed)
    D.Crop(w.pic, type(r.coords) == "table" and r.coords or nil)
    w.pic:ClearAllPoints()
    local px = r.face and D.Face and D.FACE.hole + 1 or w.sub and 28 or o.h >= 28 and (not o.two or sh.solid) and 22 or 18
    w.pic:SetPoint("LEFT", w, "LEFT", r.face and D.Face and (D.FACE.room - px) / 2 or sh.group and 7 or 3, 0)
    w.pic:SetSize(px, px)
    if r.face and D.Face then D.FaceRound(w, D.FACE.room / 2, o.h / 2, D.FACE.disc) end
    w.picBig = px == 22 or nil
    if w.pic.SetDesaturated then w.pic:SetDesaturated(r.done and true or false) end
    w.pic:SetAlpha(r.done and 0.55 or 1)
    w.pic:Show()
    if r.face and D.Face and o.cut then w.room = D.FACE.room      -- (not all of the row in sight: their picture)
    elseif r.face and D.Face then                          -- (their head over the picture; the words keep its room whether it is there or not)
      w.room = D.FACE.room
      local v, ready = D.Face(w, r.face, D.FACE.hole, 0, w.room, (o.h - D.FACE.hole) / 2)
      w.head = v
      if v and o.glides then D.list.heads = D.list.heads or {} D.list.heads[o.i] = v end
      if ready then w.pic:Hide() end
    end
    if r.dot then                                          -- (how somebody is: a small light on the picture's corner)
      if not w.how then                                    -- (on a frame of its own: a head is a model, over every texture of the row)
        local on = CreateFrame("Frame", nil, w)
        w.howOn = on
        w.howRim, w.how = on:CreateTexture(nil, "OVERLAY", nil, 1), on:CreateTexture(nil, "OVERLAY", nil, 2)
        for i, x in ipairs({ w.howRim, w.how }) do D.Dot(D.Soft(x), i == 1 and 12 or 8) x:SetPoint("CENTER", w.pic, "BOTTOMRIGHT", -3, 3) end
      end
      w.howOn:SetFrameLevel((w:GetFrameLevel() or 1) + 4)
      w.howRim:SetVertexColor(rgb("bg"))
      w.how:SetVertexColor(rgb(r.dot))
      w.howRim:Show() w.how:Show()
    end
    w.picOn = true
  end
  local short                                               -- (parts of its line were left out: they are under the mouse)
  local ink = r.done and "dim" or r.tint or "ink"           -- (tint: an item's quality, always said in words too)
  say(w.b, (moved or r.sw ~= nil or o.seg) and "" or r.right or "", 11, r.ink or "ink2", "RIGHT")
  if w.iconRow then                                         -- its words, small, left of its icons (D.RowKeys puts those)
    fit(w.a, r.text or "", { 12, 11, 10, 9 }, r.tint or "accent", nil, 62)
    fit(w.c, r.sub or "", { 10, 9, 8 }, r.ink or "ink2", nil, 62)
    say(w.b, "", 11)
  elseif w.tall then                                        -- (its choices stand under it: the row is all its own)
    say(w.c, r.sub, 11, "ink2")
    fit(w.a, r.text or "", { 13, 12, 11 }, ink, nil, o.w - 15)
  elseif w.sub then                                         -- its name, and a line of its own under it
    local room = rowRoom(w, o, r, w.room or r.pic and (sh.group and 41 or 36) or w.flush and 8 or 24)
    if w.deep then w.c.lineKey, w.c.dots = nil, nil say(w.c, r.sub, 11, "ink2") else short = underLine(w.c, r, room) end
    fit(w.a, r.text or "", { 13, 12, 11 }, ink, nil, room)
  else
    say(w.c, r.pic and "" or r.mark or "", 11, "dim")
    if not o.two then fit(w.a, r.text or "", { 13, 12, 11 }, ink, nil, rowRoom(w, o, r, w.picBig and (sh.group and 35 or 31) or w.flush and 8 or 24))
    else say(w.a, r.text or "", 13, ink) end
  end
  w.act = press(m.def, r.act)
  w.tip, w.lit = r.tip, r.lit
  if type(r.gone) == "function" then                        -- (Arn, 23 Dec, the town's list: "right click these to dismiss")
    w.hush = function() D.Call(m.def, "gone", r.gone) D.Dirty(true) end
    w.tip = (r.tip and r.tip .. "\n" or "") .. "Right-click: put it away"
  end
  if short and not (w.tip or ""):find(tostring(r.sub), 1, true) then w.tip = tostring(r.sub) .. (w.tip and "\n" .. w.tip or "") end
  -- (its own keys keep their room: Arn, 23 Nov, "skip does not hide the item" - the row's secure click lay over SKIP too)
  if D.IsSecure(r.act) then w.sec, w.secDef, w.secRight = r.act, m.def, (r.side and 57) or ((r.less or r.more) and 59) or nil end
  w.keys = (r.less or r.more or r.side) and true or nil
  if type(r.frac) == "number" and D.Bits and D.Bits.bar then  -- (how far: a thin bar at the row's foot)
    local wide_ = o.w - 14
    D.Bits.bar(w, 1, 7, o.h - 5, wide_, 3, "line2")
    if r.frac > 0 then D.Bits.bar(w, 2, 7, o.h - 5, math.max(2, wide_ * math.min(1, r.frac)), 3, r.fracInk or "gold", 1, 1) end
  end
end
local function button(w, b, def, size, room)
  local sec = D.IsSecure(b)
  local live = sec and D.OverlayOn and D.OverlayOn()       -- (a secure button is laid over it: DeckOverlay.lua)
  fit(w.a, b and b.word or "", { size, size - 2, size - 3 }, sec and not live and "dim" or "ink", "CENTER", (room or 999) - 6)
  w.act = press(def, b)
  w.tip = sec and not live and "Switched off: switches > Cast and target buttons" or (b and b.tip)
  if sec then w.sec, w.secDef = b, def end
end
function PAINT.big(w, o, m)
  button(w, m.big, m.def or D.homeDef, 16, o.w)
  if not D.Shape().solid then return end                    -- (a solid button, its word on it; one that cannot be pressed now is not)
  if w.a.tone == "dim" then w.bg:SetColorTexture(ground("sunken"))
  else say(w.a, w.a.said, w.a.px, "onFill", "CENTER") end
end
function PAINT.key(w, o, m)
  local b = m.keys[o.i]
  button(w, b, m.def, 12, o.w)
  if b and b.tel then D.Tel(w, true) say(w.a, "", 12, "ink", "CENTER") end
  w.best = b and b.best and not D.fight and w.a.tone ~= "dim" and true or nil
  if w.best then                                             -- (its ground is solid: only the rim breathes, the word stays clear)
    local r, g, b = rgb("accent")
    w.bg:SetColorTexture(r, g, b, 1)
    say(w.a, w.a.said, w.a.px, D.InkOn(r, g, b), "CENTER")
  end
end
--- The name of the colour that reads best on this one.
function D.InkOn(r, g, b)
  local on, best, far = 0.3 * r + 0.59 * g + 0.11 * b, "ink", -1
  for _, name in ipairs({ "ink", "ground", "bg" }) do
    local x, y, z = rgb(name)
    local d = math.abs(0.3 * x + 0.59 * y + 0.11 * z - on)
    if d > far + 0.001 then best, far = name, d end
  end
  return best
end
--- THE BEST CHOICE GLOWS (24 Dec 2026, Arn on Nav's keys, RECALL to Orgrimmar beside FLY: "it should glow the best choice"): a key's `best` = true.
--- A soft light round it that breathes by the client's own animation. One a page, and the page says in words why.
D.HALO = { out = 3, least = 0.2, most = 0.75, secs = 1.1 }
function D.Halo(w)
  local h = w.halo
  if not w.best then if h and h:IsShown() then h:Hide() end return end
  if not h then
    h = CreateFrame("Frame", nil, w)
    w.halo = h
    h:SetPoint("CENTER", w, "CENTER", 0, 0)
    h.t = D.Rounded(h, "BACKGROUND", (w.rad or 0) + D.HALO.out)
    h:SetAlpha(D.HALO.most)
    local g = ask(h.CreateAnimationGroup, h)
    local a = g and ask(g.CreateAnimation, g, "Alpha")
    if a then
      a:SetFromAlpha(D.HALO.least) a:SetToAlpha(D.HALO.most) a:SetDuration(D.HALO.secs)
      if a.SetSmoothing then a:SetSmoothing("IN_OUT") end
      g:SetLooping("BOUNCE")
      h:SetScript("OnShow", function() g:Play() end)         -- (hidden with the phone it stops; seen again it goes on)
      h.anim = g
    end
    h:Hide()
  end
  if w.GetFrameLevel then h:SetFrameLevel(math.max(0, (w:GetFrameLevel() or 1) - 1)) end      -- (behind the key: its word stays clear)
  h:SetSize((w.wide0 or 0) + 2 * D.HALO.out, (w.high0 or 0) + 2 * D.HALO.out)
  h.t:Corner((w.rad or 0) + D.HALO.out) h.t:Fit()
  h.t:SetColorTexture(rgb("accent"))
  if not h:IsShown() then h:Show() end
end
--- THE GREEN TELEPHONE (24 Dec 2026, Arn's pick: "a green telephone in the conversation and on somebody's page"): on a key, or on a row's chip.
function D.Tel(w, on)
  local K = D.RingKit
  if on and K and not w.lines_ then
    local was = w.lines                                      -- (a piece may hold the signal's lines already)
    K.receiver(w, math.pi * 0.75)
    w.lines_, w.lines = w.lines, was
  end
  for _, l in ipairs(w.lines_ or {}) do l:SetShown(on and true or false) end
  if on and K then w.bg:SetColorTexture(K.hue("green")) end
end
function PAINT.barkey(w, o, m)
  button(w, m.bar.button, m.def, 13, o.w)
  w.dragWin = D.surf.id
  local face = D.Shape().faces.big or LOOK.big
  w.bg:SetColorTexture(ground(face[1], face[2]))
  if not D.Shape().solid then return end
  if w.a.tone == "dim" then w.bg:SetColorTexture(ground("sunken")) else say(w.a, w.a.said, w.a.px, "onFill", "CENTER") end
end
--- The picture on top of a page. One kind so far: a RADIO - the song big, the dial with its needle, the time, bars that step once
--- a second while it plays (never faster, none in a fight: the deck is not painted then).
D.HERO = {}
function D.HERO.radio(w, o, h)
  local bar, rgbx = D.Bits and D.Bits.bar, rgb
  say(w.c, h.small or "", 11, "accent")
  fit(w.a, h.big or "", { 18, 15, 13 }, "ink", nil, o.w - 20)
  say(w.b, (h.left or "") .. ((h.left and h.right) and "  /  " or "") .. (h.right or ""), 11, "ink2", "RIGHT")
  if not bar then return end
  local W, H, pad = o.w, o.h, 10
  -- how far: a thin line under the words
  local y = math.floor(H * 0.62)
  bar(w, 1, pad, y, W - 2 * pad, 2, "line2")
  if (h.frac or 0) > 0 then bar(w, 2, pad, y, math.max(2, (W - 2 * pad) * math.min(1, h.frac)), 2, "accent", 1, 1) end
  -- the dial: a tick a station, the needle on ours
  local n, base = math.max(2, math.min(60, h.ticks or 12)), H - 9
  for i = 1, n do
    local long = (i - 1) % 5 == 0
    bar(w, 10 + i, pad + (W - 2 * pad - 1) * (i - 1) / (n - 1), base - (long and 10 or 6), 1, long and 10 or 6, long and "ink2" or "line2")
  end
  bar(w, 3, pad + (W - 2 * pad - 2) * ((math.max(1, math.min(n, h.at or 1)) - 1) / (n - 1)), base - 15, 2, 17, "gold", 1, 2)
  -- the bars, top right
  local t = math.floor(GetTime and ask(GetTime) or 0)
  for i = 1, 9 do
    local high = h.on and 3 + ((t * 7 + i * i * 5 + (t % 3) * i) % 13) or 2
    bar(w, 80 + i, W - pad - 9 * 5 + (i - 1) * 5, 10 + 16 - high, 3, high, h.on and (high > 11 and "gold" or "accent") or "line2")
  end
end
--- A 3D MODEL IGNORES ITS FRAME'S ALPHA (MINOR 6, 21 Dec 2026; BiS Tools' boss phone learned it 21 Nov, BF.ModelAway). The deck
--- faded for a fight (until MINOR 63) and BiS Memories' clean shot (UIParent faded to 0 for the instant of the picture) both left
--- the boss standing bright on the screen - in every one of Arn's dungeon screenshots. Away = the model hidden by hand.
function D.ModelAway()
  local ua = UIParent and ask(UIParent.GetAlpha, UIParent)
  return type(ua) == "number" and ua < 0.5
end
function D.WallGone(k) if k and D.WallAway then D.WallAway(k) end end
--- The interface's alpha moved (the hook below - no timer): faded = every shown model of the phone and the pulled-out apps hidden
--- at once (the picture is taken the same moment); back = painted again, which dresses them again.
function D.UiAlpha()
  local ua = UIParent and ask(UIParent.GetAlpha, UIParent)
  local faded = type(ua) == "number" and ua < 0.5
  if faded == (D.uiFaded or false) then return end
  D.uiFaded = faded
  local surfs = { D.mainSurf }
  for _, s in pairs(D.winSurfs or {}) do surfs[#surfs + 1] = s end
  for _, s in ipairs(surfs) do
    local f = (s == D.surf) and D.frame or s.frame
    local m = f and f.model
    if faded and m and m:IsShown() then m:Hide() f.modelKey = nil end
    if faded and f and D.FaceAway then D.FaceAway(f) end
  end
  if faded then
    if D.mainSurf.frame or D.frame then D.WallGone((D.mainSurf.frame or D.frame).lock) end
    if D.LiveAway then D.LiveAway() end
    return
  end
  D.dirtyN, D.winSoon, D.mainSurf.dirty = (D.dirtyN or 0) + 1, true, true
  D.Phone(function() if D.frame and D.frame:IsShown() then D.Paint() end end)
end
if not T.DECK_UI_HOOK and UIParent and type(hooksecurefunc) == "function" then    -- (once for every copy: it calls whichever deck is newest)
  T.DECK_UI_HOOK = pcall(hooksecurefunc, UIParent, "SetAlpha", function() local d = T.Deck if d and d.UiAlpha then d.UiAlpha() end end) or nil
end
--- A creature, in 3D at the right, its name at the left (h.creature = npc id or h.display). One model a deck; a model that was
--- hidden is loaded again (a hidden one may lose its picture), never at every paint.
function D.HERO.model(w, o, h)
  say(w.c, h.small or "", 11, "accent")
  fit(w.a, h.big or "", { 18, 15, 13 }, "ink", nil, o.w - 20)
  say(w.b, "", 11)
  local f = D.frame
  local v = f.model
  if not v then
    v = CreateFrame("PlayerModel", nil, f)
    f.model = v
    v:EnableMouse(false)
  end
  f.modelAt = D.paints
  v:ClearAllPoints()
  -- A TALL PICTURE (Arn's wide-phone shot, 22 Nov: the boss cut off at its right - a box 55% wide and the whole height is
  -- tall and thin, and the model fits its height): the model goes UNDER the words, the full width, as square as it can be
  if o.h > o.w * 0.8 then
    v:SetPoint("BOTTOM", w, "BOTTOM", 0, 2)
    local side = math.max(40, math.min(o.w - 4, o.h - 44))
    v:SetSize(math.max(40, o.w - 4), side)
  else
    v:SetPoint("TOPRIGHT", w, "TOPRIGHT", -2, -2)
    v:SetSize(math.max(40, math.floor(o.w * 0.55)), math.max(40, o.h - 4))
  end
  v:SetFrameLevel((f:GetFrameLevel() or 1) + 3)
  local key = h.display and "d" .. h.display or h.creature and "c" .. h.creature or nil
  if not key or D.ModelAway() then v:Hide() f.modelKey = nil return end      -- (away: dressed again when it comes back)
  v:Show()
  -- (a creature this client never met draws nothing on the first ask: asked again, a second apart, five times at most)
  local now = GetTime and ask(GetTime) or 0
  local again = f.modelKey == key and (f.modelTry or 9) < 5 and now - (f.modelSince or 0) >= 0.9 and (ask(v.GetModelFileID, v) or 0) == 0
  if f.modelKey ~= key or again then
    f.modelTry = again and f.modelTry + 1 or 0
    f.modelKey, f.modelSince = key, now
    pcall(v.ClearModel, v)
    if h.display then pcall(v.SetDisplayInfo, v, h.display) else pcall(v.SetCreature, v, h.creature) end
  end
  if (f.modelTry or 9) < 5 and (ask(v.GetModelFileID, v) or 0) == 0 then D.ticking = true end
end
--- A PAINTED PICTURE ON TOP (21 Dec 2026, the BiS Tools redo: "use painted pictures where needed", look A = the phone with a
--- painted picture across its top). Drawn COVER: cut to the slot's shape, never stretched (BiS Shell's PT.Cut way) - the
--- part that stays is h.focus (the middle by default). The words sit on a dark band at its foot; a creature (h.creature /
--- h.display) stands on it as D.HERO.model draws one.
--- The texture coords that show a picture of aspect (w / h) in a slot sw x sh, COVER: base = where it sits in its file.
function D.Cover(sw, sh, aspect, base, fx, fy)
  base = base or { 0, 1, 0, 1 }
  local l, r, t, b = base[1], base[2], base[3], base[4]
  aspect = (type(aspect) == "number" and aspect > 0) and aspect or 1
  if not (sw and sh and sw > 0 and sh > 0) then return { l, r, t, b } end
  local slot = sw / sh
  fx, fy = fx or 0.5, fy or 0.5
  if aspect > slot then                                     -- (wider than the slot: its sides go)
    local keep = (r - l) * slot / aspect
    local from = l + ((r - l) - keep) * math.max(0, math.min(1, fx))
    return { from, from + keep, t, b }
  end
  local keep = (b - t) * aspect / slot                      -- (taller: its top and foot go)
  local from = t + ((b - t) - keep) * math.max(0, math.min(1, fy))
  return { l, r, from, from + keep }
end
D.PAINT_SHADE = 0.55                                        -- the band under the words (black, this strong)
function D.HERO.paint(w, o, h)
  if not w.paint then
    w.paint = w:CreateTexture(nil, "BACKGROUND", nil, 2)    -- (over the piece's own ground, under its bar and its words)
    w.shade = w:CreateTexture(nil, "BORDER", nil, -1)
  end
  local pic = w.paint
  pic:ClearAllPoints()
  pic:SetPoint("TOPLEFT", w, "TOPLEFT", 0, 0)
  pic:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", 0, 0)
  if h.file and pic.art ~= h.file then pic.art = h.file pic:SetTexture(h.file) end
  local key = tostring(h.file) .. o.w .. "x" .. o.h .. tostring(h.aspect) .. (h.focus and (tostring(h.focus.x) .. tostring(h.focus.y)) or "")
    .. (h.cut and table.concat(h.cut, ",") or "")
  if pic.coverKey ~= key then
    pic.coverKey = key
    pic.cover = D.Cover(o.w, o.h, h.aspect, h.cut, h.focus and h.focus.x, h.focus and h.focus.y)
  end
  D.Crop(pic, pic.cover)
  if h.file then pic:Show() else pic:Hide() end
  w.shade:ClearAllPoints()
  w.shade:SetPoint("BOTTOMLEFT", w, "BOTTOMLEFT", 0, 0)
  w.shade:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", 0, 0)
  w.shade:SetHeight(math.min(o.h, 44))
  w.shade:SetColorTexture(0, 0, 0, D.PAINT_SHADE)
  w.shade:Show()
  if h.creature or h.display then D.HERO.model(w, o, h) end  -- (its words too; placed for a painting by words())
  say(w.c, h.small or "", 11, "onShadeAccent")             -- (on the black band, whatever the look)
  -- (25 Dec 2026, the probe: "cut: The book of creatures." on 31 settings pages. The size was picked for the whole width, the box always
  -- kept 70 free for the word at the right, also when there was none: one number for both now, words() puts the box there)
  say(w.b, h.right or "", 11, "onShade2", "RIGHT")
  local right = tostring(h.right or "")
  w.kept = right ~= "" and math.ceil(wide(w.b) or #right * 6) + 8 or 0
  fit(w.a, h.big or "", { 18, 15, 13 }, "onShade", nil, o.w - 20 - w.kept)
end
--- ONE HUGE NUMBER (Arn, 22 Nov, Combo: "DPS number huge of current selected set up, all the break down numbers when hover over it"):
--- h.small over it, h.right and h.under at its right, h.lines = { { left, right }, ... } on hover.
function D.HERO.number(w, o, h)
  if not w.e1 then w.e1, w.e2 = text(w, 12), text(w, 12) end
  say(w.b, h.right or "", 13, h.rightInk or "ink2", "RIGHT")
  say(w.e1, h.under or "", 11, "ink2", "RIGHT")
  fit(w.c, h.small or "", { 12, 11, 10, 9 }, "accent", nil, o.w - 16 - (h.corner and #h.corner * 6 + 8 or 0))
  local side = math.max(wide(w.b) or #tostring(h.right or "") * 7, wide(w.e1) or #tostring(h.under or "") * 6)
  fit(w.a, h.big or "-", o.h >= 80 and { 56, 48, 40, 32, 24 } or { 38, 32, 26, 22 }, h.ink or "ink", nil, math.max(40, o.w - side - 30))
  w.e1:ClearAllPoints()
  w.e1:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", -10, 8)
  w.e1:Show()
  say(w.e2, h.corner or "", 11, "dim", "RIGHT")             -- (a small word at the top right)
  w.e2:ClearAllPoints()
  w.e2:SetPoint("TOPRIGHT", w, "TOPRIGHT", -10, -6)
  w.e2:Show()
end
--- A line of icons (page.icons = fn(tab) -> { { icon, ... }, { icon, ... } }, icon = { pic, word = its small name, act = button, lit,
--- glow = a colour of its own over it (soft = only a breath of it), flat = a word and no picture, ink, tip }): each a picture with its name under it; a press does its button.
function PAINT.icon(w, o, m)
  local b = o.b or m.icons[o.line] and m.icons[o.line][o.i] or {}
  if b.pic then
    if not w.pic then
      w.pic = w:CreateTexture(nil, "ARTWORK")
      w.pic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    end
    if w.pic.art ~= b.pic then w.pic.art = b.pic w.pic:SetTexture(b.pic) end
    D.Crop(w.pic)                                         -- (never a row's leftover crop)
    w.pic:ClearAllPoints()
    w.pic:SetPoint("TOP", w, "TOP", 0, -3)
    local side = (o.b2 and o.h < 36) and o.h - 6 or o.b and o.h - 13 or o.h - 16   -- (a squeezed pop-out: the picture alone)
    w.pic:SetSize(side, side)
    if w.pic.SetDesaturated then w.pic:SetDesaturated(false) end
    w.pic:SetAlpha(b.done and 0.45 or 1)
    w.pic:Show()
  end
  w.soft = b.soft
  if b.flat then
    fit(w.a, b.word or "", { 12, 11, 10, 9 }, b.ink or "ink", "CENTER", o.w - 4)
    say(w.c, "", 9)
  else
  say(w.a, b.pic and "" or "-", 15, "dim", "CENTER")
  fit(w.c, (o.b2 and o.h < 36) and "" or b.word or "", o.b and { 8, 7, 6 } or { 10, 9, 8, 7 }, b.ink or (b.lit or b.glow) and "ink" or "ink2", "CENTER", o.w - 2)
  end
  w.flat = b.flat
  w.bagItem = type(b.bagItem) == "table" and b.bagItem or nil
  w.act = press(m.def, b.act)
  w.tip, w.lit, w.glow = b.tip, b.lit and true or nil, b.glow
  if D.IsSecure(b.act) then w.sec, w.secDef = b.act, m.def end
  -- A POP-OUT (Arn, 23 Nov, the game's own totem bar: "when i click bis totem make it pop out like this to select another one" -
  -- "imbue too"): an icon with `fly` = { icon, ... } opens a column of them over itself; a press there does that one's button
  -- and puts the column away, as does a press anywhere else or the icon again.
  if type(b.fly) == "table" and #b.fly > 0 and not o.b2 then
    local key = tostring(D.page or "home") .. ":" .. tostring(b.flyKey or (tostring(o.line) .. ":" .. tostring(o.i)))
    w.sec, w.secDef = nil, nil
    w.act = function() D.fly = D.fly ~= key and key or nil D.Dirty(true) end
    if D.fly == key then
      w.lit = true
      D.flyAt = { o = o, list = b.fly, def = m.def }
    end
  end
end
D.FLY_GAP, D.FLY_TOP, D.FLY_FOOT, D.FLY_MIN = 2, 34, 8, 30                -- between its icons; kept clear of the status line and the foot
--- An icon of the pop-out, made from the app's: its button puts the column away after it (a cast: once the click is done).
local function flyItem(e)
  local x = {}
  for k, v in pairs(e) do x[k] = v end
  local a = e.act
  if type(a) == "table" then
    local c = {}
    for k, v in pairs(a) do c[k] = v end
    if D.IsSecure(a) then
      local after = a.after
      local s = D.surf                                      -- (a cast tells it outside any turn: the pop-out of the surface it stood on)
      c.after = function(...) D.On(s, function() D.fly = nil end) if type(after) == "function" then return after(...) end end
    end
    x.act = c
  end
  x.fly, x.b2 = nil, true
  return x
end
--- The open pop-out, over everything: up from its icon when it fits (the game's way), else to the side with more room; the
--- icons shrink to fit, never past the deck's edge.
function D.FlyPaint(put, f)
  local at = D.flyAt
  local o, list = at.o, at.list
  local n = #list
  local gap = D.FLY_GAP
  local roomUp, roomDown = o.y - D.FLY_TOP, D.H - D.FLY_FOOT - (o.y + o.h)
  local up = n * (D.FLY_MIN + gap) + gap <= roomUp or roomUp >= roomDown      -- (up while its pictures stay a fair size)
  local room = up and roomUp or roomDown
  local h = math.max(8, math.min(o.h, math.floor((room - gap) / n) - gap))      -- (a long list: smaller, never past the edge)
  local tall = n * (h + gap) + gap
  local top = up and (o.y - tall) or (o.y + o.h)
  local plate = put({ kind = "flyplate", x = o.x - 2, y = top, w = o.w + 4, h = tall })
  plate:SetFrameLevel((f:GetFrameLevel() or 1) + 7)
  plate:EnableMouse(true)                                   -- (a click between its icons lands on nothing behind)
  D.flyPlate = plate                                        -- (DeckOverlay: no secure click under it - D.UnderFly)
  for k = 1, n do
    local i = up and (n - k + 1) or k                       -- (the first nearest its icon, either way)
    local w = put({ kind = "icon", b = flyItem(list[i]), b2 = true, x = o.x, y = top + gap + (k - 1) * (h + gap), w = o.w, h = h })
    w:SetFrameLevel((f:GetFrameLevel() or 1) + 8)
  end
end
function PAINT.hero(w, o, m)
  local h = m.hero
  if type(h) ~= "table" or not D.HERO[h.art or "radio"] then return end
  if h.gone and o.h < T.DECK_L.ROLL_BAND then h = setmetatable({ big = "", small = "", right = "" }, { __index = h }) end      -- (rolling away: no words cut in half)
  D.HERO[h.art or "radio"](w, o, h)
  w.act = h.fn and press(m.def, { fn = h.fn, peek = h.peek }) or nil
  w.tip, w.tips, w.heroArt = h.tip, h.lines, h.art
  if h.art == "paint" and D.roll then
    local k = m.view.roll or 0
    if w.paint then w.paint:SetAlpha(1 - D.ROLL_DIM * k) end
    if not h.fn then
      local up = D.roll.to == 1
      w.act = function() D.RollTo(not up) end
      w.tip = w.tip or (up and "Click: show the picture" or "Click: roll the picture up")
    end
  end
end
function PAINT.say(w, o, m) say(w.a, m.say or "", 11, "ink2") end
function PAINT.text(w, o, m) say(w.a, m.text or "", 12, "ink2") end
function PAINT.stephead(w, o, m) local s = m.steps[m.cur] say(w.a, "STEP " .. m.cur .. " - " .. tostring(s.phase or ""), 11, "accent") say(w.b, s.isDone and "done" or "watching", 11, "dim", "RIGHT") end
function PAINT.steptext(w, o, m) say(w.a, tostring(m.steps[m.cur].text or ""), 15, "ink") end
function PAINT.stepnote(w, o, m) fit(w.a, tostring(m.steps[m.cur].note or ""), { 11, 10, 9 }, "ink2", nil, o.w - 4) end
function PAINT.link(w, o, m)
  say(w.a, ({ "< back", "skip", "next >" })[o.i], 12, "accent", "CENTER")
  local how = ({ "back", "skip", "next" })[o.i]
  w.act = function() D.Step(m.def, m.steps, how) end
end
function PAINT.step(w, o, m)
  local s = m.steps[o.i]
  if not s then return end
  local sk = m.def.skipped[o.i]
  say(w.c, s.isDone and "v" or sk and "-" or tostring(o.i), 11, s.isDone and "good" or "dim")
  say(w.a, tostring(s.text or ""), 13, (s.isDone or sk) and "dim" or "ink")
  say(w.b, m.onePhase and "" or tostring(s.phase or ""), 10, "dim", "RIGHT")      -- (every step the same: said once, on the step's own page)
  w.lit = m.cur == o.i
  w.act = function() m.def.stepAt, m.def.stepHeld = o.i, true D.Dirty(true) end
end
function PAINT.progress(w, o, m)
  local n = 0
  for i, s in ipairs(m.steps) do if s.isDone or m.def.skipped[i] then n = n + 1 end end
  stripe(w, "fill", "TOPLEFT", 0, 0, math.max(1, o.w * n / math.max(1, #m.steps)), o.h, "good")
end
function PAINT.more(w, o)
  say(w.a, o.i < 0 and "BACK TO THE TOP" or "MORE ...", 12, "accent", "CENTER")
  w.act = function() D.Scroll(o.i < 0 and -999 or math.max(1, o.i)) end
end
function PAINT.preset(w, o)
  say(w.a, ({ "ALL", "LEAN", "BARE" })[o.i], 12, "ink2", "CENTER")
  w.act = function() D.Preset(o.i) end
end
function PAINT.swhead(w, o) say(w.a, D.SwitchGroups()[o.group][1], 11, "gold") end
function PAINT.switch(w, o)
  local s = D.SwitchGroups()[o.group][2][o.i]
  local st0 = D.Store()
  st0.easy = type(st0.easy) == "table" and st0.easy or {}
  local isOn
  if s.theme then
    isOn = D.Theme().key == s[1]
    say(w.a, s[2], 13, isOn and "ink" or "ink2")
    say(w.b, isOn and "ON" or "", 12, "good", "RIGHT")
    w.lit = isOn
    w.act = function() D.SetTheme(s[1]) end
    return
  end
  if s.easy then isOn = st0.easy[s[1]] == true else isOn = st0.sw[s[1]] ~= false end
  say(w.a, s[2], 13, isOn and "ink" or "dim")
  say(w.b, isOn and "ON" or "OFF", 12, isOn and "good" or "dim", "RIGHT")
  w.act = function()
    local st = D.Store()
    if s.easy then st.easy[s[1]] = not isOn or nil
    elseif isOn then st.sw[s[1]] = false
    else st.sw[s[1]] = nil end
    D.Save()
    D.Dirty(true)
  end
end
function PAINT.slider(w, o)
  local st = D.Store()
  say(w.a, o.i == 1 and "SIZE" or "HEIGHT", 12, "ink2")
  say(w.b, o.i == 1 and (math.floor((st.scale or 1) * 100 + 0.5) .. "%") or math.floor(D.H), 12, "ink", "RIGHT")
end
function PAINT.nudge(w, o)
  local by = o.i == 1 and -1 or 1
  say(w.a, by < 0 and "-" or "+", 14, "ink", "CENTER")
  w.tip = o.group == 1 and (by < 0 and "Everything on it smaller" or "Everything on it bigger") or by < 0 and "Shorter" or "Taller"
  w.act = function()
    if o.group == 1 then D.SetScale((D.Store().scale or 1) + by * D.SCALES.step) else D.Size(D.W, D.H + by * 20) D.Save() end
  end
end

D.Kit = { piece = piece, say = say, rgb = rgb, fit = fit, wide = wide }            -- (DeckPins.lua draws with the same)

--- Where a piece's words stand, by what it is.
local function words(w, o)
  w.a:ClearAllPoints() w.b:ClearAllPoints() w.c:ClearAllPoints()
  w.a:SetJustifyV("MIDDLE")
  if o.kind == "card" and o.size == "S" then
    w.c:SetPoint("TOPLEFT", w, "TOPLEFT", 8, -5) w.c:SetPoint("TOPRIGHT", w, "TOPRIGHT", -28, -5)
    w.a:SetPoint("BOTTOMLEFT", w, "BOTTOMLEFT", 8, 5) w.a:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", -6, 5)
  elseif o.kind == "card" then
    -- (from the top: the kicker, the words and the number; its lines and its buttons come under them)
    w.c:SetPoint("TOPLEFT", w, "TOPLEFT", 8, -5) w.c:SetPoint("TOPRIGHT", w, "TOPRIGHT", -64, -5)
    w.b:SetPoint("TOPRIGHT", w, "TOPRIGHT", -8, -24)
    w.a:SetPoint("TOPLEFT", w, "TOPLEFT", 8, -23) w.a:SetPoint("TOPRIGHT", w.b, "TOPLEFT", -6, 1)
  elseif o.kind == "barwords" then
    if o.two then w.a:SetPoint("TOPLEFT", w, "TOPLEFT", 4, -4) w.a:SetPoint("TOPRIGHT", w, "TOPRIGHT", 0, -4) w.b:SetPoint("BOTTOMLEFT", w, "BOTTOMLEFT", 4, 4)      -- (a key beside them: the number under its words)
    else w.b:SetPoint("RIGHT", w, "RIGHT", -4, 0) w.a:SetPoint("LEFT", w, "LEFT", 4, 0) w.a:SetPoint("RIGHT", w.b, "LEFT", -6, 0) end
  elseif o.kind == "cardline" then
    w.a:SetPoint("LEFT", w, "LEFT", 0, 0) w.b:SetPoint("RIGHT", w, "RIGHT", 0, 0) w.a:SetPoint("RIGHT", w.b, "LEFT", -6, 0)
  elseif o.kind == "box" then
    w.c:SetPoint("TOPLEFT", w, "TOPLEFT", 6, -3) w.a:SetPoint("BOTTOMLEFT", w, "BOTTOMLEFT", 6, 2)
  elseif o.kind == "app" and o.words or o.kind == "settile" then
    w.b:SetPoint("RIGHT", w, "RIGHT", -6, 0) w.a:SetPoint("LEFT", w, "LEFT", 8, 0) w.a:SetPoint("RIGHT", w.b, "LEFT", -2, 0)
  elseif o.kind == "app" then
    w.a:SetPoint("TOP", w, "TOP", 0, -math.floor(o.h * 0.2))
    if o.bare then w.c:SetPoint("BOTTOMLEFT", w, "BOTTOMLEFT", -1, 2) w.c:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", 1, 2) else w.c:SetPoint("BOTTOM", w, "BOTTOM", 0, 3) end
    w.b:SetPoint("TOPRIGHT", w, "TOPRIGHT", (o.k or 1) < 1 and -2 or -6, (o.k or 1) < 1 and -1 or -3)
  elseif o.kind == "part" then
    if w.signOn then w.a:SetPoint("BOTTOMLEFT", w, "BOTTOMLEFT", 1, 2) w.a:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", -1, 2) else w.a:SetPoint("LEFT", w, "LEFT", 1, 0) w.a:SetPoint("RIGHT", w, "RIGHT", -1, 0) end
    w.b:SetPoint("TOPLEFT", w, "TOP", D.PART.sign / 2, -D.PART.top + 3)
  elseif o.kind == "railapp" and o.wide then
    w.a:SetPoint("LEFT", w, "LEFT", 4, 0) w.a:SetPoint("RIGHT", w, "LEFT", 34, 0) w.b:SetPoint("RIGHT", w, "RIGHT", -6, 0)
    w.c:SetPoint("LEFT", w, "LEFT", 40, 0) w.c:SetPoint("RIGHT", w, "RIGHT", -26, 0)
  elseif o.kind == "railapp" then
    w.a:SetPoint("CENTER", w, "CENTER", 0, 0) w.b:SetPoint("TOPRIGHT", w, "TOPRIGHT", -4, -3) w.c:SetPoint("BOTTOM", w, "BOTTOM", 0, 0)
  elseif o.kind == "row" or o.kind == "step" then
    if w.bubW then w.a:SetPoint("LEFT", w, "LEFT", w.bubX + 11, 0) w.a:SetPoint("RIGHT", w, "LEFT", w.bubX + w.bubW - 9, 0)
    elseif w.bubble then w.a:SetPoint("LEFT", w, "LEFT", 10, 0) w.a:SetPoint("RIGHT", w, "RIGHT", -10, 0) end
    w.b:SetPoint("RIGHT", w, "RIGHT", w.keys and -62 or w.chip and -(w.chip + 5) or -6, 0)
    if w.bubble then
      w.c:SetPoint("LEFT", w, "LEFT", 7, 0)
    elseif w.iconRow then
      w.a:SetPoint("TOPLEFT", w, "TOPLEFT", 5, -5) w.a:SetPoint("TOPRIGHT", w, "TOPLEFT", 68, -5)
      w.c:SetPoint("BOTTOMLEFT", w, "BOTTOMLEFT", 5, 5) w.c:SetPoint("BOTTOMRIGHT", w, "BOTTOMLEFT", 68, 5)
    elseif w.tall then                                       -- (its choices stand under its words: D.RowKeys)
      w.a:SetPoint("TOPLEFT", w, "TOPLEFT", 8, -5) w.a:SetPoint("RIGHT", w, "RIGHT", -6, 0)
      w.c:SetPoint("TOPLEFT", w, "TOPLEFT", 8, -20) w.c:SetPoint("RIGHT", w, "RIGHT", -6, 0)
    elseif w.deep then                                       -- (its line on two lines, beside what stands at its right)
      local right = -((w.keys and 62 or w.chip and w.chip + 5 or 6) + 6 + (wide(w.b) or 0))
      w.a:SetPoint("TOPLEFT", w, "TOPLEFT", 8, -5) w.a:SetPoint("TOPRIGHT", w, "TOPRIGHT", right, -5)
      w.c:SetPoint("TOPLEFT", w, "TOPLEFT", 8, -21) w.c:SetPoint("TOPRIGHT", w, "TOPRIGHT", right, -21)
    elseif w.sub then
      local x = w.room or w.picOn and (D.Shape().group and 41 or 36) or w.flush and 8 or 24
      -- (24 Dec 2026: together in the middle; they stood at the row's two edges, nearer to the next row than to each other)
      w.a:SetPoint("LEFT", w, "LEFT", x, D.PAIR) w.a:SetPoint("RIGHT", w.b, "LEFT", -6, D.PAIR)
      w.c:SetPoint("LEFT", w, "LEFT", x, -D.PAIR) w.c:SetPoint("RIGHT", w.b, "LEFT", -6, -D.PAIR)
    else
      w.c:SetPoint("LEFT", w, "LEFT", 7, 0)
      w.a:SetPoint("LEFT", w, "LEFT", w.picBig and (D.Shape().group and 35 or 31) or w.flush and 8 or 24, 0) w.a:SetPoint("RIGHT", w.b, "LEFT", -6, 0)
    end
  elseif o.kind == "text" or o.kind == "steptext" or o.kind == "say" then
    w.a:SetJustifyV("TOP")
    w.a:SetPoint("TOPLEFT", w, "TOPLEFT", o.kind == "text" and 8 or 0, o.kind == "text" and -5 or 0) w.a:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", o.kind == "text" and -8 or 0, 0)
  elseif o.kind == "switch" or o.kind == "slider" or o.kind == "stephead" then
    w.a:SetPoint("LEFT", w, "LEFT", o.kind == "stephead" and 0 or 8, 0) w.b:SetPoint("RIGHT", w, "RIGHT", o.kind == "stephead" and 0 or -8, 0)
  elseif o.kind == "icon" then
    if w.flat then w.a:SetPoint("CENTER", w, "CENTER", 0, 0) else w.a:SetPoint("TOP", w, "TOP", 0, -10) end
    w.c:SetPoint("BOTTOMLEFT", w, "BOTTOMLEFT", 0, o.b and 1 or 3) w.c:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", 0, o.b and 1 or 3)
  elseif o.kind == "hero" and w.heroArt == "paint" then      -- (the words on the band at its foot)
    w.a:SetPoint("BOTTOMLEFT", w, "BOTTOMLEFT", 10, 5) w.a:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", -10 - (w.kept or 0), 5)
    w.c:SetPoint("BOTTOMLEFT", w.a, "TOPLEFT", 0, 1)
    w.b:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", -10, 7)
  elseif o.kind == "hero" and w.heroArt == "number" then
    w.c:SetPoint("TOPLEFT", w, "TOPLEFT", 10, -6)
    w.a:SetPoint("BOTTOMLEFT", w, "BOTTOMLEFT", 9, 4)
    w.b:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", -10, 24)
  elseif o.kind == "hero" then
    w.c:SetPoint("TOPLEFT", w, "TOPLEFT", 10, -8) w.c:SetPoint("TOPRIGHT", w, "TOPRIGHT", -62, -8)
    w.a:SetPoint("TOPLEFT", w, "TOPLEFT", 10, -24) w.a:SetPoint("TOPRIGHT", w, "TOPRIGHT", -10, -24)
    w.b:SetPoint("TOPRIGHT", w, "TOPRIGHT", -10, -math.floor(o.h * 0.62) - 4)
  elseif o.kind == "status" then
    -- (the battery's number is placed where the battery is drawn)
    w.a:SetPoint("TOPLEFT", w, "TOPLEFT", 38, -(math.floor(o.h / 2) - 6)) w.a:SetPoint("BOTTOMRIGHT", w, "TOPLEFT", 63, -(math.floor(o.h / 2) + 7))
  else
    w.a:SetPoint("LEFT", w, "LEFT", 2, 0) w.a:SetPoint("RIGHT", w, "RIGHT", -2, 0)
  end
end

--- A phone's rim and black edge round a frame, outside its own box.
function D.BodyOf(f)
  local B = LK.BODY
  f.rim = D.Rounded(f, "BACKGROUND", B.screen + B.edge + B.rim, -B.edge - B.rim, -8)
  f.edge = D.Rounded(f, "BACKGROUND", B.screen + B.edge, -B.edge, -7)
  f.rim:SetColorTexture(own(B.hex.rim)) f.edge:SetColorTexture(own(B.hex.edge))
end
--- What a pulled-out window wears, by its kind: a phone's body, a window's round corners, a bar's.
function D.WinSkin(s)
  local f, body = s.frame, s.kind == "phone" and D.Shape().body and true or false      -- (a look without a body: neither has one)
  if body and not f.rim then D.BodyOf(f) end
  if f.rim then f.rim:SetShown(body) f.edge:SetShown(body) end
  local e = body and LK.BODY.edge + LK.BODY.rim or 0
  if f.SetHitRectInsets then f:SetHitRectInsets(-e, -e, -e, -e) end
  if f.SetClampRectInsets then f:SetClampRectInsets(-e, e, e, -e) end
  f.bg:Corner(body and LK.BODY.screen or s.kind == "bar" and D.BAR.corner or s.kind == "phone" and D.RADIUS.phone or D.Rad("window"))
  f.bg:SetColorTexture(rgb("ground"))
  f.bg:SetAlpha(body and 1 or 0.97)
  if D.Glass and not body and f.glass then D.Glass(f, true) end
end

--- Build the plain frame (the newest copy's, at the first Show).
function D.Build()
  if D.frame and D.frame.built == MINOR then return D.frame end
  if D.frame then local old = D.frame hush(function() old:Hide() end) end
  local f = CreateFrame("Frame", "BiSDeck", UIParent)
  f.built = MINOR
  f.pieces = {}
  f:SetFrameStrata(D.STRATA)
  f:SetFrameLevel(D.LEVEL)
  f:SetClampedToScreen(true)
  f:EnableMouse(true)
  f:SetMovable(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", function(self)
    self:StartMoving()
    self.moving = true
    if D.OverlayClear then D.OverlayClear(D.mainSurf) end
  end)
  f:SetScript("OnDragStop", function() D.DragEnd() end)
  -- THE BODY (23 Dec, Arn: "make the phone feel more like a phone like with an actual screen"): a thin light rim, the black edge,
  -- then the screen; a key at the side folds it. All of it stands OUTSIDE the frame's own box, so the screen is as big as ever and
  -- every kept size and place holds. Plain, never anchored to a secure button.
  local B = LK.BODY
  D.BodyOf(f)
  f.bg = D.Rounded(f, "BACKGROUND", D.RADIUS.phone)
  local k = CreateFrame("Button", nil, f)
  f.key = k
  k:SetSize(B.key.hit, B.key.h)
  k:SetPoint("TOPLEFT", f, "TOPRIGHT", B.edge + B.rim, -B.key.y)
  k.t = k:CreateTexture(nil, "ARTWORK")
  k.t:SetPoint("LEFT", k, "LEFT", 0, 0)
  k.t:SetSize(B.key.w, B.key.h)
  k.t:SetColorTexture(own(B.hex.rim))
  k:SetScript("OnEnter", function(self)
    self.t:SetColorTexture(rgb("accent"))
    if GameTooltip then GameTooltip:SetOwner(self, "ANCHOR_RIGHT") GameTooltip:SetText("Fold the phone\nHold it: power off, which logs you out") GameTooltip:Show() end
  end)
  k:SetScript("OnLeave", function(self) self.t:SetColorTexture(own(B.hex.rim)) if GameTooltip then GameTooltip:Hide() end end)
  -- HELD (26 Dec 2026, Arn: "if i hold the side button itll bring the slide to shut down"): DeckOff.lua's slide; let go before that = folded, as ever
  k:SetScript("OnMouseDown", function(self, b)
    self.held = nil
    if D.fight or b ~= nil and b ~= "LeftButton" or not (D.PowerAsk and C_Timer and C_Timer.After) then return end
    local n = (self.press or 0) + 1
    self.press = n
    C_Timer.After(D.KEYHOLD, function() if self.press == n and D.PowerAsk() then self.held = true end end)
  end)
  k:SetScript("OnMouseUp", function(self) self.press = (self.press or 0) + 1 end)
  k:SetScript("OnClick", function(self)
    if self.held then self.held = nil return end
    D.Fold()
  end)
  if f.EnableMouseWheel then f:EnableMouseWheel(true) end
  f:SetScript("OnMouseWheel", function(_, delta) D.Scroll(-(delta or 0)) end)
  f:SetScript("OnHide", function(self)
    D.DragEnd()
    D.Sleep()
    if D.asking and not D.asking.win then D.AskEnd() end
    if D.OverlayClear then D.OverlayClear(D.mainSurf) end
    -- Escape (the game's list hid it - not one of ours, and not the whole screen going: its own flag is off): folded, not gone
    if not D.quiet and not self:IsShown() and self == D.frame then D.Fold() end
  end)
  if T.EscapeCloses then T.EscapeCloses("BiSDeck") end           -- (Pad.lua: never while a gamepad is in use)
  -- THE CORNER IS ITS OWN FRAME, NEVER ONE OF THE PIECES (Arn, 22 Nov, the first look: "when i drag to resize i cant let go" -
  -- 2466 wide): a piece is another box after the next paint, hidden or deaf, and the client tells the letting go to the frame
  -- that was pressed. It also never takes a drag (a Button with RegisterForDrag may get OnDragStop in place of OnMouseUp).
  local c = CreateFrame("Button", nil, f)
  f.corner = c
  c:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
  c:SetSize(30, 30)
  c:EnableMouse(true)
  D.CornerLight(c, "Pull: the size. Double-click: its normal size.")
  c:SetScript("OnMouseDown", function(_, b) if b == nil or b == "LeftButton" then D.GripStart() end end)
  c:SetScript("OnMouseUp", function() D.GripEnd() end)
  c:SetScript("OnDoubleClick", function() D.GripEnd() D.Normal() end)
  f:Hide()
  D.frame = f
  D.Skin()
  return f
end
function D.DragEnd()
  local f = D.frame
  if not (f and f.moving) then return end
  f.moving = nil
  pcall(f.StopMovingOrSizing, f)
  D.Store().headPos = nil                                    -- (you put the phone here: it folds here)
  D.KeepPlace()
end
function D.KeepPlace()
  local f = D.frame
  local ok, p, _, rp, x, y = pcall(f.GetPoint, f, 1)
  if ok and type(plain(p)) == "string" and type(plain(x)) == "number" then
    local st = D.Store()
    st[T.DeckShape(D.W, D.H)] = st[T.DeckShape(D.W, D.H)] or {}
    st[T.DeckShape(D.W, D.H)].pos = { p, plain(rp) or p, x, y }
    D.Save()
    D.Dirty(true)
  end
end

--- As big as the screen lets it be (nil = the client does not say).
function D.Room()
  local f = D.frame
  local u = UIParent or {}
  local w, h = ask(u.GetWidth, u), ask(u.GetHeight, u)
  local s = f and ask(f.GetScale, f)
  if type(w) ~= "number" or type(h) ~= "number" or w < 400 or h < 300 then return nil end
  if type(s) ~= "number" or s <= 0 then s = D.SCALE end
  return w / s * 0.9, h / s * 0.94
end
function D.Fit(w, h)
  local rw, rh = D.Room()
  if rw then
    local tall = h >= w
    w, h = math.min(w, rw), math.min(h, rh)
    if tall then w = math.min(w, h) elseif w <= h then h = w - 1 end
  end
  return T.DeckClamp(w, h)
end
-- ONE SIZE FOR EVERYBODY (24 Dec 2026, Arn: "the phone is huge the 0.53 is a good size lets build it at the size and if people want to go bigger they can scale up"):
-- 100% = a unit of the phone is 1.25 dots on a screen 1440 high, whatever the game's UI scale says; the same share of a bigger screen; on a smaller one never
-- under 1.1 dots, or its words are too small to read.
D.DOTS = T.Glass.DOTS
function D.Base()
  local G = D.DOTS
  local _, high = ask(rawget(_G, "GetPhysicalScreenSize"))
  local ui = UIParent and ask(UIParent.GetEffectiveScale, UIParent)
  if type(high) ~= "number" or high < 400 or type(ui) ~= "number" or ui <= 0 then return D.SCALE end
  return math.max(G.least, G.per * high) * 768 / high / ui
end
--- What its frames are scaled by: that, times your own SIZE.
function D.Scale() return D.Base() * (D.Store().scale or 1) end
--- The game's UI scale changed (another addon may set it after the login, and no event tells): the same size again.
function D.ScaleLook()
  local f = D.frame
  if D.fight or not f or not D.W then return false end
  local s, want = ask(f.GetScale, f), D.Scale()
  if type(s) ~= "number" or math.abs(s - want) < 0.002 then return false end
  D.Rescale()
  return true
end
--- Dots of the screen in one unit of the phone (1 where the screen is not told).
function D.Dots()
  if D.dotsNow then return D.dotsNow end
  local _, high = ask(rawget(_G, "GetPhysicalScreenSize"))
  local ui = UIParent and ask(UIParent.GetEffectiveScale, UIParent)
  if type(high) ~= "number" or high < 400 or type(ui) ~= "number" or ui <= 0 then return 1 end
  D.dotsNow = D.Scale() * ui * high / 768
  return D.dotsNow
end
--- A thin thing `n` units thick, in whole dots, one at least: a line of 1.25 dots is one here and two there (24 Dec 2026, Arn: "jagged lines").
function D.Px(n) local k = D.Dots() return math.max(1, math.floor(n * k + 0.5)) / k end
function D.Rescale()
  D.dotsNow = nil
  D.Phone(D.Place)
  if D.WinsPlace then D.WinsPlace() end
  D.Dirty(true)
end
--- HOW BIG EVERYTHING ON IT IS (24 Dec 2026, Arn, two accounts side by side: "why are the phones different sizes" - the game's own UI scale is another on each; the
--- number stood in the settings and nothing changed it). The corner nearest to the screen's edge stays where it is; the windows, cards and the header go along.
D.SCALES = { least = 0.8, most = 2, step = 0.05 }
function D.SetScale(v)
  if D.surf ~= D.mainSurf then return D.Phone(D.SetScale, v) end
  local K, st, f = D.SCALES, D.Store(), D.frame
  if type(v) ~= "number" or not f then return false end
  v = math.floor(math.max(K.least, math.min(K.most, v)) * 100 + 0.5) / 100
  local was, base = st.scale or 1, D.Base()
  if v == was then return false end
  local l, r, t, b = ask(f.GetLeft, f), ask(f.GetRight, f), ask(f.GetTop, f), ask(f.GetBottom, f)
  local uw, uh = ask(UIParent.GetWidth, UIParent), ask(UIParent.GetHeight, UIParent)
  st.scale = v ~= 1 and v or nil
  local k = was / v
  if l and r and t and b and uw and uh then
    local low, right = (t + b) / 2 * was * base < uh / 2, (l + r) / 2 * was * base > uw / 2
    st.portrait = type(st.portrait) == "table" and st.portrait or {}
    st.portrait.pos = { (low and "BOTTOM" or "TOP") .. (right and "RIGHT" or "LEFT"), "BOTTOMLEFT", (right and r or l) * k, (low and b or t) * k }
  end
  local function move(p, i) if type(p) == "table" and type(p[i]) == "number" and type(p[i + 1]) == "number" then p[i], p[i + 1] = p[i] * k, p[i + 1] * k end end
  move(st.headPos, 3)
  if type(st.ring) == "table" then move(st.ring.spot, 1) end
  for _, p in pairs(D.Wins and D.Wins() or {}) do if type(p) == "table" then move(p.pos, 3) end end
  D.Rescale()
  D.Save()
  D.Skin()
  D.Dirty(true)
  return true
end
--- The corner lights up under the mouse and says what it does: the phone's and every window's (Arn, 24 Dec: "hoving over the pop out did
--- not do the highlight thing"). Round, and inside the round corner of what it stands on.
function D.CornerLight(c, words)
  c.wash = D.Rounded(c, "ARTWORK", 9, 3)
  c.wash:Hide()
  c:SetScript("OnEnter", function(self)
    local r, g, b = rgb("accent")
    self.wash:SetColorTexture(r, g, b, 0.3)
    self.wash:Show()
    if GameTooltip then GameTooltip:SetOwner(self, "ANCHOR_LEFT") GameTooltip:SetText(words) GameTooltip:Show() end
  end)
  c:SetScript("OnLeave", function(self) self.wash:Hide() if GameTooltip then GameTooltip:Hide() end end)
end
function D.Normal() D.Size(HOMES[D.shape][1], HOMES[D.shape][2]) D.Save() end
--- The size and place kept for the phone. ONE SHAPE since 21 Dec 2026 (Arn: "i dont like the wide view i think we can just
--- remove it, we can resize the other tall view"): always the tall phone; a save that was wide comes back tall (its old
--- `landscape` size is left in the save, unread). The pulled-out windows (DeckWindows) still take whatever shape they are.
function D.Place()
  local shape = "portrait"
  local st, f = D.Store(), D.frame
  if st.shape and st.shape ~= shape then st.shape = shape end
  st[shape] = type(st[shape]) == "table" and st[shape] or {}
  local s = st[shape]
  f:SetScale(D.Scale())
  D.W, D.H = D.Fit(s.w or HOMES[shape][1], s.h or HOMES[shape][2])
  D.shape = shape
  f:SetSize(D.W, D.H)
  f:ClearAllPoints()
  if type(s.pos) == "table" then f:SetPoint(s.pos[1], UIParent, s.pos[2], s.pos[3], s.pos[4])
  else f:SetPoint("RIGHT", UIParent, "RIGHT", -180, 10) end
end
--- Kept for its callers: the phone back in its place, tall.
function D.Flip()
  local shape = "portrait"
  D.Place()
  D.Store().shape = shape
  D.Save()
  D.Dirty(true)
end
--- How many letters of a 12 px line fit the words' box (a wide deck has them beside its list).
function D.Letters()
  local W = (D.W or 260) - 20
  return math.max(24, math.floor((W - 16) / 5.6))
end
--- A new size (the corner, the sliders), kept. TALL ONLY since 21 Dec 2026: pulled wider than tall it stops at a square (from
--- 22 Nov to 21 Dec it turned into the wide deck; Arn: "i dont like the wide view").
function D.Size(w, h)
  if w > h then w = h end                                    -- (tall only since 21 Dec: pulled wider, it stops at square)
  w, h = D.Fit(w, h)
  local shape = "portrait"
  local st = D.Store()
  st[shape] = type(st[shape]) == "table" and st[shape] or {}
  local s = st[shape]
  s.w, s.h, D.W, D.H = w, h, w, h
  D.frame:SetSize(w, h)
  D.Dirty(true)
end
function D.Preset(i)
  local st = D.Store()
  st.sw = {}
  local off = i == 2 and { "hero", "strip", "say", "keys" } or i == 3 and { "hero", "strip", "say", "keys", "cards", "boxes", "dock", "code", "signs" } or {}
  for _, k in ipairs(off) do st.sw[k] = false end
  D.Save()
  D.Dirty(true)
end

--- How far the body stands out from the phone's own box (0 = a look without one).
function D.Edge(any) return (any or D.Shape().body or D.Locked and D.Locked()) and LK.BODY.edge + LK.BODY.rim or 0 end
--- The look on what is not drawn afresh each paint: the body, the ground, the hover wash, the words, the header, the sky.
function D.Skin()
  local f, th = D.frame, D.Theme()
  skin = next(th.hex) and th.hex or nil
  D.dayLook = skin and th.day or nil
  D.nightOn = skin and not th.day and th.shape and (th.shape.wall and LK.WALL_LIT or skin.sunken) or nil
  D.worn = (D.worn or 0) + 1                                -- (every word asks for its colour again)
  D.glassy = th.shape and th.shape.pane and not th.strong and true or false
  LT.Look()
  T.Glass.Repaint()                                        -- (the windows of the other addons wear the same)
  if not f then return end
  local body, e = (D.Shape().body or D.Locked and D.Locked()) and true or false, D.Edge()
  f.rim:SetShown(body) f.edge:SetShown(body) f.key:SetShown(body)
  f.bg:Corner(body and LK.BODY.screen or D.RADIUS.phone)
  if f.SetHitRectInsets then f:SetHitRectInsets(-e, -e, -e, -e) end      -- (the edge is held like the rest of it)
  if f.SetClampRectInsets then f:SetClampRectInsets(-e, e, e, -e) end
  f.bg:SetColorTexture(rgb("ground"))
  f.bg:SetAlpha(body and 1 or 0.97)
  if D.Glass then D.Glass(f) end
  local function wear(list)
    for _, w in ipairs(list) do
      local r, g, b = rgb("accent")
      w.wash:SetColorTexture(r, g, b, 0.22)
    end
  end
  wear(f.pieces)
  for _, s in pairs(D.winSurfs or {}) do
    if s.W then D.WinSkin(s) end
    wear(s.frame.pieces)
  end
  if D.PinsPaint then D.PinsPaint() end
  if D.foot and D.foot:IsShown() then D.Foot() end
  if D.RingSkin then D.RingSkin() end
  D.Sky()
end
D.SKY_BAND = 8
local ROOFS = { 5, 9, 3, 7, 11, 4, 8, 3, 10, 6, 4, 9, 5, 12, 3, 7 }       -- a skyline: heights, over and over
--- The sky behind the head of the home screen, when the theme has one: bands, and roofs on the last of them. Never moves.
function D.Sky()
  local f, th = D.frame, D.Theme()
  if not f or not D.W then return end                      -- (the frame is built before it has a size: Arn's login with Night drive on, 22 Nov)
  f.sky = f.sky or {}
  local want = th.sky and (D.page or "home") == "home" and th.key .. ":" .. math.floor(D.W or 0) or ""
  if f.skyIs == want then return end
  f.skyIs = want
  local n = 0
  local function bar(x, y, w, h, hex, layer)
    n = n + 1
    local t = f.sky[n]
    if not t then t = f:CreateTexture(nil, "BORDER") f.sky[n] = t end
    if t.SetDrawLayer then t:SetDrawLayer("BORDER", layer) end
    t:ClearAllPoints()
    t:SetPoint("TOPLEFT", f, "TOPLEFT", x, -y)
    t:SetSize(w, h)
    t:SetColorTexture(tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255, 1)
    t:Show()
  end
  if want ~= "" then
    for i, hex in ipairs(th.sky) do bar(0, (i - 1) * D.SKY_BAND, D.W, D.SKY_BAND, hex, 0) end
    local foot, x, i = #th.sky * D.SKY_BAND, 0, 0
    while x < D.W do
      i = i + 1
      local h, w = ROOFS[(i - 1) % #ROOFS + 1], 6 + (i * 5) % 9
      w = math.min(w, D.W - x)
      bar(x, foot - h, w, h, th.hex.ground, 1)
      x = x + w + (i % 3)
    end
  end
  for i = n + 1, #f.sky do f.sky[i]:Hide() end
end

--- A row's - and + (an option with steps): two keys at its right end, the value left of them.
function D.RowKeys(put, o, m, f)
  local r = m.rows[o.i]
  if r and r.icons and o.icons then                         -- a line of icons: each its own piece, its own press
    local n, x0 = #r.icons, o.x + 70
    local each = (o.x + o.w - x0 - (n - 1) * 3) / math.max(1, n)
    for k, b in ipairs(r.icons) do
      local w = put({ kind = "icon", b = b, x = x0 + (k - 1) * (each + 3), y = o.y, w = each, h = o.h })
      w:SetFrameLevel((f:GetFrameLevel() or 1) + 4)
    end
    return
  end
  if r and r.seg and o.seg then                             -- its choices, all of them in sight, under its words
    local n = math.max(1, #r.seg.values)
    local each = (o.w - 12 - (n - 1) * 3) / n
    for k, v in ipairs(r.seg.values) do
      local w = put({ kind = "seg", x = o.x + 6 + (k - 1) * (each + 3), y = o.y + o.h - 27, w = each, h = 24, word = tostring(v), one = r.seg.one and r.seg.one[k], on = k == r.seg.at,
        act = press(m.def, { fn = function() r.seg.pick(k) end, peek = true }), tip = r.tip, over = r.over })
      w:SetFrameLevel((f:GetFrameLevel() or 1) + 4)
    end
    return
  end
  local high = math.min(24, o.h)                             -- (24 Dec 2026: a small key in the middle of its row, not a block as high as the row)
  if r and r.side then
    local w = put({ kind = "side", x = o.x + o.w - 55, y = o.y + (o.h - high) / 2, w = 50, h = high })
    w:SetFrameLevel((f:GetFrameLevel() or 1) + 4)
    say(w.a, r.side.word or "", 11, "accent", "CENTER")
    w.act, w.tip = press(m.def, r.side), r.side.tip
    if D.IsSecure(r.side) then w.sec, w.secDef = r.side, m.def end
    D.WaitPaint(w)
    w:EnableMouse((w.act or w.tip) and true or false)
    return
  end
  if not (r and (r.less or r.more)) then return end
  for k, b in ipairs({ r.less, r.more }) do
    local w = put({ kind = k == 1 and "less" or "plus", x = o.x + o.w - (k == 1 and 57 or 29), y = o.y + (o.h - high) / 2, w = 24, h = high })
    w:SetFrameLevel((f:GetFrameLevel() or 1) + 4)
    say(w.a, k == 1 and "-" or "+", 14, "accent", "CENTER")
    w.act = press(m.def, b)
    w.tip, w.over = b.tip, r.over
    D.WaitPaint(w)
    w:EnableMouse((w.act or w.tip) and true or false)
  end
end
--- A card's own keys, at its top right: OUT (onto the screen; the same as dragging it), BACK for one that is out, x for one
--- that is live because you used its app.
function D.CardKeys(put, o, m, f)
  local c = m.cards[o.i]
  if not c or not D.PopOut then return end
  local x = o.x + o.w - 3
  local function key(kind, words, wide, fn, tip)
    x = x - wide
    local w = put({ kind = kind, x = x, y = o.y + 2, w = wide, h = 22 })
    x = x - 3
    w:SetFrameLevel((f:GetFrameLevel() or 1) + 4)
    say(w.a, words, 11, "ink2", "CENTER")
    w.act, w.tip = fn, tip
    w:EnableMouse(true)
  end
  if o.size == "S" then
    -- (half a row: only x, and only where x means something; a drag still pulls it out, a click opens it)
    if c.guess then key("cardend", "x", 24, D.HushOf(c), "Not here: it learns")
    elseif D.When(c.def) == "use" then key("cardend", "x", 24, function() D.EndLive(c.def) end, "Done with it") end
    return
  end
  if c.guess then key("cardend", "x", 24, D.HushOf(c), "Not here: it learns")      -- (a guessed card: x = "not here")
  elseif D.When(c.def) == "use" then key("cardend", "x", 24, function() D.EndLive(c.def) end, "Done with it") end
  if c.def.card then key("cardout", "OUT", 30, function() D.PopOut(c.def.id) end, "Onto your screen (or drag the card there)") end
end

--- Draw the deck: the model, its layout, a piece for each box.
-- ONE AT A TIME (24 Dec 2026, Arn: "when i click back its blank for like 2 secongs"): a head the client still had in memory says "loaded"
-- in the middle of the paint that asks for it, and that asked for a paint inside the paint: the inner one put the rows on other pieces,
-- the outer one then hid them. Asked for meanwhile = the next look.
local paint
function D.Paint()
  if D.surf.draw then return D.surf.draw(D.surf) end       -- (another screen's: DeckScreen.lua)
  if D.painting then D.paintAgain = true return 0 end
  D.painting = true
  local fine, n = pcall(paint)
  D.painting = nil
  if D.paintAgain then D.paintAgain, D.dirty, D.soon = nil, true, true end
  if not fine then error(n, 0) end
  if D.WallsShow and D.surf == D.mainSurf then D.WallsShow() end      -- (the wallpapers on a new phone's first page: DeckGallery.lua)
  if D.LiveShow and D.surf == D.mainSurf then D.LiveShow() end      -- (the store's look into an app, under the same roof: DeckStorePage.lua)
  return n
end
function paint()
  local f = D.frame
  if not (f and f:IsShown()) or (D.winHeld and D.surf == D.mainSurf) then return 0 end
  D.ticking = nil
  local at = (D.page or "home") .. ":" .. tostring((D.defs[D.page or ""] or {}).tab)
  if D.skipAt ~= at then D.skipAt, D.skip, D.glide, D.list = at, 0, nil, nil end
  local g = D.glide
  if g and D.skip ~= g.skip then g, D.glide = nil, nil end      -- (an app put the list somewhere itself)
  local shut = D.surf == D.mainSurf and D.Locked and D.Locked()      -- (locked: the picture, and of the phone its pill and its bar)
  local bar = D.surf.id and D.surf.kind == "bar"           -- (one line of it: DeckPins.lua)
  local m = shut and D.LockModel() or bar and D.BarModel() or D.Model()
  local q = D.asking
  if q and not q.win and D.surf == D.mainSurf and (shut or q.page ~= (D.page or "home")) then D.AskEnd() end      -- (you went on: no question)
  -- (a page that opens at its end - a conversation - and stays there when a line comes in: page.last, or fn -> which one it is)
  local last = m.view.kind == "page" and m.def and type(m.def.page) == "table" and m.def.page.last
  if type(last) == "function" then last = D.Call(m.def, "last", last) end
  local ended
  if last then
    local key = at .. tostring(last) .. (D.surf.id or "") .. "#" .. (m.view.rows or 0)
    if D.lastAt ~= key then D.lastAt, ended = key, true m.view.skip = m.view.rows end
  end
  if D.surf.live then m.view.live, m.view.apps = true, 0     -- (an app shown in the store: its name and what is in it, no key of the phone)
  elseif D.surf.id then m.view.win, m.view.apps, m.view.back, m.view.clone = true, 0, m.inside and true or nil, D.surf.kind == "phone" or nil
  elseif m.def and D.WinCan and D.WinCan(m.def.id) and not m.about then m.view.out = true end
  local v = m.view
  v.top = D.surf == D.mainSurf and not shut and D.TalkRoom and D.TalkRoom() or nil
  v.smooth = v.kind ~= "home" and not bar and not D.surf.live and D.ListRoom and D.ListRoom(f) and true or nil
  v.mark = m.mark and not shut and not v.top and (m.status and m.status.resting and 46 or 32) or nil      -- (a call's wide pill lies there)
  v.sayN = #tostring(m.say or "")
  v.titleN, v.kickN = #tostring(m.title or ""), #tostring(m.kicker or "")
  v.face = m.face and D.FACE.title.room or nil
  v.tel = m.tel and true or nil
  if m.parts then
    v.parts = #m.parts
  end
  local slots, sh = D.Theme().slots, D.Shape()
  local rowH = slots and slots.row or T.DECK_L.ROW
  if m.steps and v.kind == "steps" then
    m.onePhase = true
    for _, s in ipairs(m.steps) do if s.phase ~= m.steps[1].phase then m.onePhase = nil end end
    v.lens = function(i) local s = m.steps[i] return #tostring(s and s.text or ""), m.onePhase and 8 or #tostring(s and s.phase or "") * 5.6 + 8 end
  elseif m.rows then
    v.lens = function(i)
      local x = m.rows[i] or {}
      if x.bubble then return x.bubble == "note" and 1 or #tostring(x.text or ""), D.W * (1 - D.BUBBLE), nil, D.RowGap(m.rows, i), D.BUBBLE_LINES, x.bubble ~= "note" and function(w) return D.BubbleLines(x.text, w) end or nil end
      local verb, moved = D.Verb(x)
      return #tostring(x.text or ""), ((x.side or x.less or x.more) and 52 or x.sw ~= nil and D.PILL.w + 5 or verb and math.min(90, #verb * 6.4 + 18) or 0) + ((moved or x.sw ~= nil) and 0 or #D.Bare(x.right) * 6) + 8 + (slots and x.pic and 9 or 0), x.squares and "squares" or x.seg and rowH + (x.sub and T.DECK_L.LINE2 or 0) + T.DECK_L.SEG or x.icons and (x.low and "low" or "icons") or x.sub and (D.Deep(x) and "deep" or true) or nil,
        D.RowGap(m.rows, i)
    end
  end
  D.paints = (D.paints or 0) + 1
  D.strong = D.IsClear()
  -- (a pulled-out window that nobody pulled at: as high as what is in it, never higher than the phone)
  local s = D.surf
  if s.id and s.hug then
    local at = T.DeckHug(v, D.W, s.most, D.Store().sw, slots)
    if at ~= D.H then
      if D.WinPin then D.WinPin(s) end
      D.H = at
      f:SetSize(D.W, at)
    end
    v.list = nil
  elseif s.id and s.hug then v.hug = true end
  D.Sky()
  if D.Glass and (D.surf == D.mainSurf or D.surf.kind == "phone") then D.Glass(f) end      -- (another size: cut again)
  local boxes = shut and D.LockBoxes() or bar and D.BarBoxes(m) or T.DeckLayout(m.view, D.W, D.H, D.Store().sw, slots)
  if shut then D.LockPaint(f) end
  D.list = v.list
  if D.list then
    if ended then D.glide, D.skip = nil, D.ListSkip(D.list, D.list.px) end
  elseif ended then for _, o in ipairs(boxes) do if o.kind == "row" then D.skip = o.over break end end end
  if D.surf == D.mainSurf then D.appRoom = nil end
  local n = 0
  D.flyAt = nil
  if D.surf == D.mainSurf then D.pillAt = nil end
  local within                                             -- (the row whose keys are being drawn: they slide with it)
  local free, took                                         -- (a row that comes in while the list glides takes the pieces of one that left)
  local function put(o)
    local k = free and table.remove(free)
    if not k then n = n + 1 k = n end
    if took then took[#took + 1] = k end
    local w = f.pieces[k]
    if not w then w = piece(f) f.pieces[k] = w end
    w.act, w.tip, w.hot, w.lit, w.dragWin, w.keys, w.aloud, w.wait = nil, nil, nil, nil, nil, nil, nil, nil
    w.dragApp, w.surf, w.sec, w.secDef, w.hush, w.bagItem, w.secRight, w.appId = nil, D.surf, nil, nil, nil, nil, nil, nil
    w.flush, w.tall, w.over, w.fight, w.room, w.head = nil, nil, nil, nil, nil, nil
    if w.dot then w.dot:Hide() end
    if w.how then w.how:Hide() w.howRim:Hide() end
    if w.faceOn then w.faceBack:Hide() w.faceRim:Hide() end
    if w.pill then w.pill:Hide() end
    if (w.bits or w.lines) and D.NoSigns then D.NoSigns(w) end
    if w.hair then w.hair:Hide() end
    if w.lines_ or w.vb and w.vb.lines_ then D.Tel(w) if w.vb then D.Tel(w.vb) end end
    if w.signs then D.NoKindSign(w) end
    w.picBig, w.bubble, w.bubX, w.bubW, w.link = nil, nil, nil, nil, nil
    if w.fill then w.fill:Hide() end
    if w.fill2 then w.fill2:Hide() end
    w.iconRow = o.kind == "row" and o.icons or nil
    w.sub = o.kind == "row" and (o.two or o.icons or o.seg) and m.rows[o.i] and m.rows[o.i].sub or nil
    w.deep = w.sub and o.lines == 3 and m.rows[o.i].whole and true or nil
    wrap(w.c, w.deep or false)
    wrap(w.a, (WRAPS[o.kind] or o.two and not w.sub and not w.iconRow) and true or false)
    local most = o.lines or 0                                -- (never over the row under it)
    if w.a.SetMaxLines and w.most ~= most then w.most = most pcall(w.a.SetMaxLines, w.a, most) w.a.said = nil end
    if w.pic then w.pic:Hide() end
    if w.tinted then w.tinted = nil w.pic:SetVertexColor(1, 1, 1) end      -- (a sign's ink is not left on the next picture)
    if w.v then w.v:Hide() w.vb:Hide() end
    if w.e1 then w.e1:Hide() w.e2:Hide() end
    if w.nav then w.nav:Hide() end                         -- (the big arrow: hidden, it stops turning)
    if w.paint then w.paint:Hide() w.shade:Hide() end      -- (a painted picture is not left on the next piece)
    w.best = nil
    w.chip, w.tips, w.heroArt, w.picOn, w.glow, w.soft, w.flat, w.noWash = nil, nil, nil, nil, nil, nil, nil, nil
    local row = (o.glides or o.rides) and o or within
    local home = row and f.list.body or f
    if (w.home or f) ~= home then w.home = home w:SetParent(home) end
    w:ClearAllPoints()
    w:SetPoint("TOPLEFT", home, "TOPLEFT", o.x, -o.y)
    w.at = w.at or {}
    w.at[1], w.at[2], w.at[3] = home, o.x, o.y               -- (DeckWall.lua brings it up from under there)
    w:SetSize(o.w, o.h)
    -- (what is cut off is not pressed either)
    local up, down = 0, 0
    if row then up, down = math.max(0, D.list.y - o.y), math.max(0, o.y + o.h - D.list.y - D.list.h) end
    if (w.up or 0) ~= up or (w.down or 0) ~= down then w.up, w.down = up, down w:SetHitRectInsets(0, 0, up, down) end
    if w.SetFrameLevel and f.GetFrameLevel then w:SetFrameLevel((f:GetFrameLevel() or 1) + (o.under and 1 or o.lift or 2)) end
    w.a.hit, w.b.hit, w.c.hit = nil, nil, nil
    w.kind = o.kind
    local rad = D.Rad(o.kind, D.RADIUS.piece)
    if w.rad ~= rad then
      w.rad = rad
      w.bg:Corner(rad) w.wash:Corner(rad)
      local at = sh == NONE and 0 or math.min(4, math.floor(rad / 3))      -- (its bar stands inside the round corner)
      w.bar:ClearAllPoints()
      w.bar:SetPoint("TOPLEFT", w, "TOPLEFT", at, -math.min(rad, 12)) w.bar:SetPoint("BOTTOMLEFT", w, "BOTTOMLEFT", at, math.min(rad, 12))
    end
    if w.wide0 ~= o.w or w.high0 ~= o.h then w.wide0, w.high0 = o.w, o.h w.wash:Fit() end
    local look = sh.faces[o.kind]
    if look == nil then look = LOOK[o.kind] end
    if look then w.bg:SetColorTexture(ground(look[1], look[2])) else w.bg:SetColorTexture(0, 0, 0, 0) end
    local fn = PAINT[o.kind]
    if fn then fn(w, o, m) end
    if w.best or w.halo then D.Halo(w) end
    for _, fs in ipairs({ w.a, w.b, w.c }) do if not fs.hit then say(fs, "", 12) end end      -- (what it said for another box)
    words(w, o)
    LT.Fit(w.a, nil, o.h) LT.Fit(w.b, nil, o.h) LT.Fit(w.c, nil, o.h)      -- (what still does not fit gets smaller by itself: Letters.lua)
    local bar = w.hot and "gold" or (w.lit and not (sh.solid and NOBAR[o.kind]) and "accent") or (not w.soft and w.glow) or nil
    if bar then w.bar:SetColorTexture(rgb(bar)) w.bar:Show() else w.bar:Hide() end
    if w.lit and sh.under and o.kind == "tab" then w.bg:SetColorTexture(0, 0, 0, 0)
    elseif w.lit and o.kind == "seg" and sh.solid then w.bg:SetColorTexture(rgb("fill"))      -- (the one you picked, in the colour of a switch that is on: in Glass by day it was white on white)
    elseif w.lit then w.bg:SetColorTexture(ground("tabOn"))
    elseif w.glow then local r, g, b = rgb(w.glow) w.bg:SetColorTexture(r, g, b, w.soft and 0.16 or 0.34) end
    D.WaitPaint(w)
    w:EnableMouse(CLICK[o.kind] and (w.act or w.tip) and true or false)
    w.wash:Hide()
    w:Show()
    return w
  end
  if D.list then
    local l = D.list
    l.on = {}
    function l.draw(o)
      took, within = {}, o
      o.piece = put(o)
      if o.kind == "row" then D.RowKeys(put, o, m, f) end
      o.took, l.on[o.nth], took, within = took, o, nil, nil
    end
    -- one more row on the sheet, from the page as it was painted (nothing asked, nothing else touched) / one that is out of sight
    function l.come(i) local o = l.box(i) l.draw(o) return o end
    function l.leave(i)
      local o, v = l.on[i], l.heads and l.heads[i]
      if not o then return end
      l.on[i], free = nil, free or {}
      for _, k in ipairs(o.took) do f.pieces[k]:Hide() free[#free + 1] = k end
      if v then l.heads[i] = nil v:Hide() end
    end
    function l.boxes() local t = {} for i = l.first, l.last do t[#t + 1] = l.on[i] end D.CardBoxes(t, m, f) end
  end
  for _, o in ipairs(boxes) do
    if o.glides then D.list.draw(o)
    else
      o.piece = put(o)
      if o.kind == "row" then D.RowKeys(put, o, m, f) end
    end
    if o.kind == "card" then
      D.CardKeys(put, o, m, f)
      local c = m.cards[o.i]
      if c then
        D.sizeHeld = D.sizeHeld or {}
        local was = D.sizeHeld[c.def.id]
        if not was or was.size ~= o.size or was.n ~= #m.cards then D.sizeHeld[c.def.id] = { size = o.size, n = #m.cards, at = GetTime and ask(GetTime) or 0 } end
      end
      local list = c and c.lines and type(c.lines.list) == "table" and c.lines.list or {}
      for i = 1, math.min(o.lines or 0, #list) do
        local x = type(list[i]) == "table" and list[i] or { list[i] }
        local w = put({ kind = "cardline", x = o.x + 8, y = o.y + 46 + (i - 1) * 17, w = o.w - 16, h = 16, left = x[1], right = x[2] })
        w:SetFrameLevel((f:GetFrameLevel() or 1) + 3)
      end
    end
    if o.kind == "card" and o.btn then
      local c = m.cards[o.i]
      local bs = c and c.buttons or {}
      local k = math.min(#bs, 3)
      for i = 1, k do
        local each = (o.w - 16 - (k - 1) * 4) / k
        local w = put({ kind = "cardbtn", x = o.x + 8 + (i - 1) * (each + 4), y = o.y + o.h - 24, w = each, h = 20 })
        if w.SetFrameLevel and f.GetFrameLevel then w:SetFrameLevel((f:GetFrameLevel() or 1) + 4) end
        button(w, bs[i], c.def, 12, each)
        w.hush = D.HushOf(c)
        D.WaitPaint(w)
    w:EnableMouse((w.act or w.tip) and true or false)
      end
    elseif o.kind == "size" then
      local w = f.pieces[n]
      w:EnableMouse(false)                                 -- (drawn here; pressed on f.corner, D.Build)
    end
  end
  D.CardBoxes(boxes, m, f)
  if D.ListPlace then D.ListPlace(f) end
  D.flyPlate = nil
  if D.flyAt then D.FlyPaint(put, f) else D.fly = nil end   -- (its icon is gone: another page, a fight)
  for i = n + 1, #f.pieces do f.pieces[i]:Hide() end
  if f.find and f.findAt ~= D.paints then f.find:Hide() end
  if f.model and f.modelAt ~= D.paints then f.model:Hide() f.modelKey = nil end
  if D.FaceEnd then D.FaceEnd(f) end
  f.corner:SetFrameLevel((f:GetFrameLevel() or 1) + 8)
  f.corner:SetShown(not shut and not (D.surf.id and D.surf.kind ~= "hug"))                                -- (a locked phone has no size to pull: its box and its words lay on the picture)
  if D.fight and D.surf == D.mainSurf then f:SetFrameStrata(D.FightStrata(D.page)) end
  if D.OverlayPaint and not D.surf.live then D.OverlayPaint(D.surf, f) end
  if D.lockRun and D.surf == D.mainSurf then D.LockTick(0) end      -- (painted on its way open: still on its way)
  if D.surf == D.mainSurf and D.Light then                 -- (the pill moved: its light, and what stands on it, go along)
    local p = D.pillAt
    local at = p and p.x * 1000 + p.w or 0
    if D.lightAt ~= at then D.lightAt = at D.RingMove() end
  end
  D.dirty = nil
  return n
end

--- CARDS ON A PAGE (Arn, 22 Dec 2026, the PvP page: "also want these rounded boxes so i know where one card starts and one ends"):
--- rows that share `card = <key>` (one after another) sit in one rounded box - a `line` edge, a `card` ground - with `D.CARD_GAP`
--- between boxes; `cardInk` on any of its rows = the edge's colour (gold: something waits on it). A box cut by a page break is
--- drawn around what shows. Grounds behind the rows, a pool on the deck, hidden when not used.
D.CARD_GAP, D.CARD_PAD = 10, 3
--- The box a row stands in: the one its app gave it; in a look with groups every plain row is in one (a heading ends it).
function D.RowGroup(rows, i)
  local r = rows and rows[i]
  if type(r) ~= "table" then return nil end
  if r.card ~= nil then return r.card end
  if r.bubble then return nil end
  if D.Shape().group and not r.head and not r.squares and not r.icons then return "rows" end
  return nil
end
function D.CardStarts(rows, i)
  if i <= 1 or type(rows and rows[i]) ~= "table" then return false end
  return D.RowGroup(rows, i) ~= D.RowGroup(rows, i - 1)
end
--- The room over a row: between two boxes, less under a box's own heading.
function D.RowGap(rows, i)
  local r, p = rows[i], rows[i - 1]
  if type(r) == "table" and r.bubble and type(p) == "table" and p.bubble then      -- (somebody else speaks: a little air)
    local a, b = r.bubble == "them", p.bubble == "them"
    return r.bubble ~= "note" and p.bubble ~= "time" and (a ~= b or p.bubble == "note") and 6 or 0
  end
  if not D.CardStarts(rows, i) then return 0 end
  return D.Shape().group and rows[i - 1] and rows[i - 1].head and 4 or D.CARD_GAP
end
function D.CardBoxes(boxes, m, f)
  f.cardBoxes = f.cardBoxes or {}
  local runs, cur, sh = {}, nil, D.Shape()
  for _, o in ipairs(boxes) do
    local r = o.kind == "row" and m.rows and m.rows[o.i]
    local key = type(r) == "table" and D.RowGroup(m.rows, o.i) or nil
    if key ~= nil and cur and cur.key == key and cur.last == o.i - 1 and cur.x == o.x then
      if sh.line then                                       -- (a hairline between two rows of one box)
        local w = o.piece
        if not w.hair then w.hair = w:CreateTexture(nil, "BORDER") w.hair:Hide() end
        if not w.hair:IsShown() then                        -- (there since the paint: a row that came in while it glides touches only its own)
          w.hair:SetHeight(D.Px(1))
          w.hair:ClearAllPoints()
          w.hair:SetPoint("BOTTOMLEFT", w, "TOPLEFT", w.picOn and 35 or 8, 0) w.hair:SetPoint("BOTTOMRIGHT", w, "TOPRIGHT", -8, 0)
          w.hair:SetColorTexture(rgb("line"))
          w.hair:Show()
        end
      end
      cur.last, cur.y1 = o.i, o.y + o.h
    elseif key ~= nil then
      cur = { key = key, last = o.i, first = o.i, x = o.x, w = o.w, y0 = o.y, y1 = o.y + o.h, glides = o.glides }
      runs[#runs + 1] = cur
    else
      cur = nil
    end
    if cur and key ~= nil and r.cardInk then cur.ink = r.cardInk end
  end
  for _, c in ipairs(runs) do                               -- (its rows go on past the edge: so does the box, no round corner in the middle of it)
    if c.glides then
      if c.first == D.list.first and c.first > 1 and D.RowGroup(m.rows, c.first - 1) == c.key then c.y0 = c.y0 - 24 end
      if c.last == D.list.last and c.last < D.list.n and D.RowGroup(m.rows, c.last + 1) == c.key then c.y1 = c.y1 + 24 end
    end
  end
  if sh.bare then                                           -- (a look without boxes: only one that waits on you has its edge)
    local some = {}
    for _, c in ipairs(runs) do if c.ink then some[#some + 1] = c end end
    runs = some
  end
  for _, o in ipairs(boxes) do                              -- (a conversation: each bubble is a box as wide as its words)
    local w = o.kind == "row" and o.piece
    if w and w.bubW then runs[#runs + 1] = { key = "bubble", x = o.x + w.bubX, w = w.bubW, y0 = o.y, y1 = o.y + o.h, say = w.bubble, glides = o.glides } end
  end
  local P = sh.group and 0 or D.CARD_PAD                    -- (a look of groups: a box is its rows, no wider)
  for i, c in ipairs(runs) do
    local b = f.cardBoxes[i]
    if not b then
      b = CreateFrame("Frame", nil, f)
      -- (both on ONE frame, the fill a step above: as two frames of one level the game drew the edge on top - Arn's screenshot,
      -- 22 Dec, a whole card gold and its gold words gone)
      b.edge = D.Rounded(b, "BACKGROUND", D.RADIUS.box + 2, 0, 0)
      b.fill = D.Rounded(b, "BACKGROUND", D.RADIUS.box + 1, 1, 1)
      f.cardBoxes[i] = b
    end
    local home = c.glides and f.list.body or f
    if (b.home or f) ~= home then b.home = home b:SetParent(home) end
    local lvl = (f:GetFrameLevel() or 1) + 1
    if b.SetFrameLevel then b:SetFrameLevel(lvl) end
    b:ClearAllPoints()
    local out = (sh.group or c.say) and 0 or 1
    local P = c.say and 0 or P
    b:SetPoint("TOPLEFT", home, "TOPLEFT", c.x - out, -(c.y0 - P))
    b:SetSize(c.w + 2 * out, c.y1 - c.y0 + 2 * P)
    b.key, b.ink = c.key, c.ink or sh.solid and "card" or "line"
    local rad = sh.r.group or D.RADIUS.box + 1
    b.edge:Corner(rad + 1) b.fill:Corner(rad)
    if c.say then rad = math.min(14, math.floor((c.y1 - c.y0) / 2)) b.edge:Corner(rad) b.fill:Corner(rad) end
    local r, g, bl, a = rgb(b.ink)
    if c.say then if LK.CHAT[c.say] then r, g, bl = own(LK.CHAT[c.say]) else r, g, bl, a = ground("sunken") end end
    -- (two see-through grounds would show each other: one of them, in the colour of what waits when something does)
    local see = D.glassy and not LK.CHAT[c.say or ""]
    b.edge:SetColorTexture(r, g, bl, see and 0 or 1)
    if see and c.ink then a = 0.24
    elseif not c.say then r, g, bl, a = ground("card") end
    b.fill:SetColorTexture(r, g, bl, a or 1)
    b:Show()
  end
  for i = #runs + 1, #f.cardBoxes do f.cardBoxes[i]:Hide() end
  return #runs
end

-- the corner: the mouse's own travel over the deck's scale (the client's StartSizing cannot hold a shape, and sticks to the
-- mouse when a fight starts)
-- (pinned by its top left first: held in the middle it would grow both ways, away from the mouse)
function D.GripStart()
  local f = D.frame
  D.DragEnd()
  local l, t = ask(f.GetLeft, f), ask(f.GetTop, f)
  if type(l) == "number" and type(t) == "number" then
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", l, t)
  end
  local s = f:GetEffectiveScale()
  local x, y = GetCursorPosition()
  D.grip = { x = x / s, y = y / s, w = D.W, h = D.H, shape = D.shape, s = s, at = 0, pinned = l and t and true }
end
--- Is the button still down? (false = let go; nil = the client does not say)
function D.Held() return ask(IsMouseButtonDown, "LeftButton") end
function D.GripMove()
  local g = D.grip
  if not g then return end
  local x, y = GetCursorPosition()
  D.Size(g.w + (x / g.s - g.x), g.h + (g.y - y / g.s))
end
function D.GripEnd()
  local g = D.grip
  if not g then return end
  D.grip = nil
  if g.pinned or g.shape ~= D.shape then D.KeepPlace() end
  D.Save()
  D.Dirty(true)
end

--- Something changed: painted at the next beat (`now` = at once), only while shown.
function D.Dirty(now)
  D.dirty = true
  D.dirtyN = (D.dirtyN or 0) + 1
  if D.surf ~= D.mainSurf then D.mainSurf.dirty = true end  -- (the phone may show the same thing)
  if D.winHeld and D.surf == D.mainSurf then return end      -- (a window is under the mouse: DeckWindows.lua)
  if now then D.winSoon = true end                         -- (the apps out on the screen: at their next look, not a second later)
  if now and D.frame and D.frame:IsShown() then D.Paint() end
end
--- Is this page in front of your eyes: on the open phone, or out on the screen as its own window?
function D.Showing(id)
  local main = D.surf == D.mainSurf
  local shut = D.Locked and D.Locked()                       -- (behind the wallpaper it is not in front of you)
  local f, page = main and D.frame or D.mainSurf.frame, D.mainSurf.page
  if main then page = D.page end
  if f and f:IsShown() and page == id and not shut then return true end
  if D.ScreenShows and D.ScreenShows(id) then return true end
  local s = D.IsOut and D.IsOut(id) and D.winSurfs[id]
  return s and s.frame:IsShown() and true or false
end

-- THE PAD (Arn, 22 Nov; BiSTheme Pad.lua): the deck stands open all evening, so it must not hold the pad all evening - the
-- character would lose its D-pad. FOCUS is asked for (`/bist deck pad`, a key), shows a tiny frame PadNav holds, and B gives the
-- pad back (first to home, then out). D-pad = nearest piece, A = its click, LB / RB = the tabs, or back / next on a step run.
function D.PadItems()
  local out = {}
  local asks = D.asking and not D.asking.win and D.askFrame      -- (the question lies over the page)
  for _, w in ipairs(asks and asks.pieces or D.frame and D.frame.pieces or {}) do if w:IsShown() and w.act then out[#out + 1] = w end end
  return out
end
function D.PadBack() if D.asking and not D.asking.win then return D.AskEnd() end if D.Locked and D.Locked() then return D.Unlock() end if (D.page or "home") ~= "home" then D.Back() else D.Focus(false) end end
function D.PadTab(by)
  if D.Locked and D.Locked() then return false end
  local m = D.Model()
  local def = m.def
  if not def then return m.page == "home" and D.AppPage(by) or false end
  if m.view.kind == "steps" then D.Step(def, m.steps, by < 0 and "back" or "next") return true end
  local tabs = m.tabs or {}
  if #tabs == 0 then return false end
  def.tab = ((def.tab or 1) - 1 + by) % #tabs + 1
  D.Dirty(true)
  return true
end
function D.Focus(want)
  if want and (D.fight or not T.PadNav or not D.Show()) then return false end
  local p = D.padFrame
  if not p and want then
    p = CreateFrame("Frame", nil, D.frame)
    p:Hide()
    p:SetSize(1, 1)
    p:SetPoint("TOPLEFT", D.frame, "TOPLEFT", 0, 0)
    T.PadNav(p, { items = D.PadItems, back = D.PadBack, tabs = { prev = function() D.PadTab(-1) end, next = function() D.PadTab(1) end },
      scroll = function(delta) D.Scroll(-(delta or 0)) end, ink = function() return rgb("accent") end, alt = function(w) if w.hush then w.hush() elseif w.appId then D.TogglePin(w.appId) end end })
    D.padFrame = p
  end
  if not p then return false end
  if want then p:Show() else p:Hide() end
  D.focused = want and true or false
  return true
end

--- Scroll what is listed: the wheel, the pad's triggers, MORE. Another page or tab starts at its top.
function D.Scroll(by)
  if D.surf == D.mainSurf and D.Locked and D.Locked() then return end
  local at = (D.page or "home") .. ":" .. tostring((D.defs[D.page or ""] or {}).tab)
  if D.skipAt ~= at then D.skipAt, D.skip, D.list, D.glide = at, 0, nil, nil end
  if D.list and D.GlideBy and D.GlideBy(by) then return end      -- (a list of rows glides)
  local was = D.skip or 0
  D.skip = was + by
  if (D.page or "home") == "home" and D.surf == D.mainSurf then D.skip = was return D.AppPage(by > 0 and 1 or -1) end        -- (home: the wheel turns the icons' pages)
  local least, most = 0, 0
  local f = D.frame
  if f and f:IsShown() then
    local m = D.Model()
    if m.view.kind == "steps" then least = -999 end
    local n = m.view.kind == "steps" and (m.view.steps or 0) or m.view.kind == "page" and (m.view.tiles or m.view.rows or 0) or 0
    if m.view.kind == "switches" then for _, k in ipairs(m.view.groups) do n = n + k + 1 end end
    most = n
  end
  D.skip = math.max(least, math.min(D.skip, math.max(0, most - 1)))
  -- (nothing to scroll: painted anew all the same, so Nav's yards run while you turn the wheel. Arn, 24 Dec: "it a funny fidget thing", "lets roll with it")
  D.Dirty(true)
  if D.ReelNotch then D.ReelNotch(D.frame) end               -- (and turned like mad: DeckNav.lua's reels)
end

D.KEYHOLD = 0.5                                             -- s the side key is held for the slide
--- An icon, a card, a handle: its page, or what `open` runs, or (not on) what it is.
function D.Open(id)
  if D.surf.open and D.surf.open(id) then return true end  -- (an app on another screen opens the next one there)
  if D.surf ~= D.mainSurf then return D.Phone(D.Open, id) end
  if D.appFind and D.brain and id == D.brain.id and (D.page or "home") == "home" then return D.AskBrain(D.appFind) end      -- (the last line under what was typed)
  local d = D.defs[id]
  if d and d.family then id = D.FamilyAt(d) d = D.defs[id or ""] end      -- (a family: the part you used last)
  if not d then return false end
  if D.FamilyKeep then D.FamilyKeep(id) end
  if d.open and D.State(d) == "on" then
    if D.fight then return false end
    D.Call(d, "open", d.open)
    return true
  end
  if D.StoreOpen and D.State(d) ~= "on" and D.StoreFor(id) then return D.StoreOpen(D.StoreFor(id)) end      -- (not on the phone: its page in the store)
  if not (d.page or d.about) then return false end
  if D.WinFront and D.WinFront(id) then return true end    -- (it is out: one of it, not two)
  if D.ScreenFront and D.ScreenFront(id) then return true end
  if D.locked and D.Unlock then D.Unlock(true) end
  local was = D.page or "home"
  if was == "home" then D.trail = {}
  elseif was ~= id and D.defs[was] then
    for i, t in ipairs(D.trail) do if t.id == id then for k = #D.trail, i, -1 do table.remove(D.trail, k) end break end end
    D.trail[#D.trail + 1] = { id = was, tab = D.defs[was].tab }
    if #D.trail > 8 then table.remove(D.trail, 1) end
  end
  D.page = id
  D.Learn(d)                                               -- (opened here: a tally for this place - the inferred cards)
  D.appFind = nil                                          -- (found: home is whole again when you come back)
  D.Show()
  D.Dirty(true)
  return true
end
--[[ FOLDED TO ITS HEADER (Deck MINOR 8, 21 Dec 2026 - the BiS Tools redo, step 2; Arn: "Start in a minimized view of just the
  header"). It was a thin foot (23 Nov: "when i close deck with x or esc ..., fold into the footer another x on the footer that
  closes it"); now it is BiS Shell's SURVIVOR header look (Games/SurvivorHeader.lua): a black plate, a 3 px accent edge, the
  app that wants you (the deck's top live card: its picture, its name, its words and up to three of its page's number boxes),
  its own x, the faint code line under it (the clock, the place, the kit). A click on the plate = that app, x = that card put
  away, the next one (Arn, 24 Dec: "kinda cramped i clicked the x thinkging i was dismissing the card but it closed the phone":
  the key OPEN went). Nothing on it: the phone, and x closes it. Right-click on the x = all of it closed. Dragged anywhere, its own spot (st.headPos); the first time it sits where the phone's top was. It drops
  in when it shows (Mo.Out). Plain (no secure part), so it folds and opens in a fight too; in a fight it is faint and the mouse
  goes through. COST: one OnUpdate while it shows - the words at most once a second (each written only on a change), the drop
  each frame only while it drops. Kept names: D.Foot / D.foot / D.FOOT_H (every caller and the fight code use them). ]]
-- AS WIDE AS THE PHONE (Arn, 21 Dec, first look: "its not the same width"): the phone's own width and scale, so it lies where
-- the phone's top was, tall or wide ("if the phone is landscape so should the header"); the number boxes that fit beside
-- at least `words` px of words (260 wide = one, 420 = three).
D.HEAD = { w = 260, h = 48, icon = 28, left = 50, right = 34, words = 120, box = { w = 46, h = 34, gap = 4 },
  btn = { h = 26 }, x = 26, code = 8, codeA = 0.45, every = 1, dropSecs = 0.22, drop = 16, black = 0.94 }
--- How many number boxes fit a header this wide (0-3).
function D.HeadRoom(w)
  local H = D.HEAD
  return math.max(0, math.min(3, math.floor((w - H.left - H.right - 6 - H.words) / (H.box.w + H.box.gap))))
end
D.FOOT_H = D.HEAD.h
--- What the header says: the top live card (not a guess, not a slot), or nil.
function D.HeadCard()
  for _, c in ipairs(D.Cards()) do
    if not c.guess and not c.def.parked and type(c.lines) == "table" then return c end
  end
end
local function headBox(ft, i)
  local H = D.HEAD
  local b = ft.boxes[i]
  if not b then
    b = CreateFrame("Frame", nil, ft)
    b:SetSize(H.box.w, H.box.h)
    b.bg = D.Rounded(b, "BACKGROUND", D.RADIUS.box)
    b.l = b:CreateFontString(nil, "OVERLAY")
    b.l:SetPoint("TOPLEFT", b, "TOPLEFT", 5, -4)
    b.n = b:CreateFontString(nil, "OVERLAY")
    b.n:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 5, 3)
    ft.boxes[i] = b
  end
  return b
end
function D.HeadPaint(ft)
  ft = ft or D.foot
  if not ft then return end
  local H = D.HEAD
  local c = D.HeadCard()
  local d = c and c.def
  local l = c and c.lines or {}
  local art = d and (d.art or (D.ART and D.ART[d.id]))
  if art then
    if ft.icon.art ~= art then ft.icon.art = art ft.icon:SetTexture(art) end
    D.Crop(ft.icon)
    ft.icon:Show() ft.mono:Hide()
  else
    ft.icon:Hide() ft.mono:Show()
    say(ft.mono, d and tostring(d.icon or (d.name or "?"):sub(1, 2)) or "BiS", 11, "accent", "CENTER")
  end
  local boxes = d and d.page and D.Call(d, "boxes", d.page.boxes, 1) or nil
  local n = 0
  if type(boxes) == "table" then
    for i = 1, math.min(D.HeadRoom(ft.w0 or H.w), #boxes) do
      local x = boxes[i]
      if type(x) == "table" then
        n = n + 1
        local b = headBox(ft, n)
        local r, g, bb = rgb("sunken") b.bg:SetColorTexture(r, g, bb, 1)
        say(b.l, tostring(x[1] or ""):upper(), 8, "ink2")
        say(b.n, tostring(x[2] or ""), 15, x[3] or "ink")
        b:ClearAllPoints()
        b:SetPoint("RIGHT", ft.x, "LEFT", -6 - (n - 1) * (H.box.w + H.box.gap), 0)
        b:Show()
      end
    end
  end
  for i = n + 1, #ft.boxes do ft.boxes[i]:Hide() end
  local edge = -(H.right + 6 + n * (H.box.w + H.box.gap))
  ft.a:SetPoint("RIGHT", ft, "RIGHT", edge, 0)
  ft.b:SetPoint("RIGHT", ft, "RIGHT", edge, 0)
  -- the name and words a size smaller before they are cut (Arn's 260 header, 21 Dec: "NEW RECR...")
  local room = (ft.w0 or H.w) + edge - H.left
  fit(ft.a, d and tostring(l[1] or d.name or ""):upper() or "BiS>", { 13, 12, 11, 10 }, d and (l.hot and "gold" or "ink") or "accent", nil, room)
  local note = d and (l[2] ~= "" and l[2] or l[3]) or "nothing needs you"
  if not d and D.StoreNew then                             -- (the very first thing a new player sees of it, 25 Dec 2026)
    local fresh, had = D.StoreNew()
    if fresh and had == 0 then note = D.NEWPHONE end
  end
  fit(ft.b, tostring(note or ""), { 10, 9 }, d and (l[5] or "ink2") or "dim", nil, room)
  local clock = date and date("%H:%M") or ""
  local zone = GetMinimapZoneText and ask(GetMinimapZoneText) or GetZoneText and ask(GetZoneText) or ""
  say(ft.code, ("%s  %s  deck %d"):format(clock, tostring(zone or ""), MINOR), H.code, "dim")
end
--- Where it sits: its own spot, else (the first time) where the phone's top was; dy = the drop, up from there.
function D.HeadPlace(ft, dy)
  local pos = D.Store().headPos
  ft:ClearAllPoints()
  if type(pos) == "table" and pos[1] then
    ft:SetPoint(pos[1], UIParent, pos[2], pos[3], (pos[4] or 0) + (dy or 0))
  elseif D.frame then
    ft:SetPoint("TOPRIGHT", D.frame, "TOPRIGHT", 0, dy or 0)
  else
    ft:SetPoint("TOP", UIParent, "TOP", 0, -8 + (dy or 0))
  end
end
local function headOn(ft, on)
  ft.wash:SetAlpha(on and 0.12 or 0)
end
function D.Foot()
  local ft = D.foot
  local H = D.HEAD
  if not ft then
    ft = CreateFrame("Button", "BiSDeckFoot", UIParent)
    D.foot = ft
    ft:SetFrameStrata(D.STRATA)
    ft:SetClampedToScreen(true)
    ft:SetSize(H.w, H.h)
    ft:SetMovable(true)
    ft:EnableMouse(true)
    ft:RegisterForDrag("LeftButton")
    ft.boxes = {}
    ft.bg = D.Rounded(ft, "BACKGROUND", D.RADIUS.head)
    ft.bg:SetPoint("TOPLEFT") ft.bg:SetPoint("BOTTOMRIGHT")
    ft.wash = D.Rounded(ft, "BORDER", D.RADIUS.head)
    ft.wash:SetPoint("TOPLEFT") ft.wash:SetPoint("BOTTOMRIGHT")
    ft.bar = ft:CreateTexture(nil, "ARTWORK")
    ft.bar:SetPoint("TOPLEFT", ft, "TOPLEFT", 0, -D.RADIUS.head) ft.bar:SetPoint("BOTTOMLEFT", ft, "BOTTOMLEFT", 0, D.RADIUS.head) ft.bar:SetWidth(3)
    ft.icon = ft:CreateTexture(nil, "ARTWORK")
    ft.icon:SetSize(H.icon, H.icon)
    ft.icon:SetPoint("LEFT", ft, "LEFT", 12, 0)
    ft.mono = ft:CreateFontString(nil, "OVERLAY")
    ft.mono:SetPoint("CENTER", ft.icon, "CENTER", 0, 0)
    ft.a = ft:CreateFontString(nil, "OVERLAY")
    ft.a:SetPoint("TOPLEFT", ft, "TOPLEFT", H.left, -9)
    ft.a:SetWordWrap(false)
    ft.b = ft:CreateFontString(nil, "OVERLAY")
    ft.b:SetPoint("TOPLEFT", ft.a, "BOTTOMLEFT", 0, -3)
    ft.b:SetWordWrap(false)
    ft.code = ft:CreateFontString(nil, "OVERLAY")
    ft.code:SetPoint("TOPLEFT", ft, "BOTTOMLEFT", 4, -2)
    ft.code:SetAlpha(H.codeA)
    local function button(word, w, tipWords, onClick)
      local x = CreateFrame("Button", nil, ft)
      x:SetSize(w, H.btn.h)
      x.bg = D.Rounded(x, "BACKGROUND", D.RADIUS.btn)
      x.bg:SetPoint("TOPLEFT") x.bg:SetPoint("BOTTOMRIGHT")
      x.wash = D.Rounded(x, "BORDER", D.RADIUS.btn)
      x.wash:SetPoint("TOPLEFT") x.wash:SetPoint("BOTTOMRIGHT")
      x.a = x:CreateFontString(nil, "OVERLAY")
      x.a:SetPoint("CENTER")
      x.word = word
      x:SetScript("OnClick", onClick)
      x:SetScript("OnEnter", function(self)
        self.wash:SetAlpha(0.35)
        if GameTooltip then GameTooltip:SetOwner(self, "ANCHOR_TOP") GameTooltip:SetText(tipWords()) GameTooltip:Show() end
      end)
      x:SetScript("OnLeave", function(self) self.wash:SetAlpha(0) if GameTooltip then GameTooltip:Hide() end end)
      return x
    end
    ft.x = button("x", H.x, function() return D.HeadCard() and "Put this card away\nRight-click: close the phone" or "Close the phone" end, function(_, b)
      local c = b ~= "RightButton" and D.HeadCard()
      if not c then return D.Close() end
      D.HushOf(c)()
      D.HeadPaint()
    end)
    ft.x:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    ft.x:SetPoint("RIGHT", ft, "RIGHT", -8, 0)
    ft:SetScript("OnClick", function()
      local c = D.HeadCard()
      if not (c and D.Open(c.def.id)) then D.Show() end
    end)
    ft:SetScript("OnDragStart", function(self) self:StartMoving() self.moving = true end)
    ft:SetScript("OnDragStop", function(self)
      if not self.moving then return end
      self.moving = nil
      self:StopMovingOrSizing()
      local p, _, rp, x, y = self:GetPoint()
      D.Store().headPos = { p, rp, x, y }
      D.Save()
    end)
    ft:SetScript("OnHide", function(self) if self.moving then self.moving = nil self:StopMovingOrSizing() end end)
    ft:SetScript("OnEnter", function(self)
      headOn(self, true)
      if GameTooltip then GameTooltip:SetOwner(self, "ANCHOR_TOP") GameTooltip:SetText((D.HeadCard() and "Open it" or "Open the phone") .. " (drag to move)") GameTooltip:Show() end
    end)
    ft:SetScript("OnLeave", function(self) headOn(self, false) if GameTooltip then GameTooltip:Hide() end end)
    ft:SetScript("OnShow", function(self) self.since, self.acc, self.shownAt = 0, H.every, GetTime and ask(GetTime) or 0 end)
    ft:SetScript("OnUpdate", function(self, el)
      el = el or 0
      self.since = (self.since or 0) + el
      if self.since < H.dropSecs then                         -- it drops in (Mo.Out), only while it drops
        local Mo = T.Motion
        local k = Mo and Mo.Out and Mo.Out(self.since / H.dropSecs) or self.since / H.dropSecs   -- (no Motion: straight)
        self:SetAlpha(k)
        self.dropY = (1 - k) * H.drop
        D.HeadPlace(self, self.dropY)
      elseif self.dropY then
        self.dropY = nil
        self:SetAlpha(1)
        D.HeadPlace(self, 0)
      end
      self.acc = (self.acc or 0) + el
      if self.acc >= H.every then self.acc = 0 D.HeadPaint(self) end
    end)
  end
  local r, g, b = rgb("surface")
  local rad = D.Rad("head")
  ft.bg:Corner(rad) ft.wash:Corner(rad)
  ft.bar:ClearAllPoints()
  ft.bar:SetPoint("TOPLEFT", ft, "TOPLEFT", D.Shape().body and 5 or 0, -math.min(rad, 14)) ft.bar:SetPoint("BOTTOMLEFT", ft, "BOTTOMLEFT", D.Shape().body and 5 or 0, math.min(rad, 14))
  if D.dayLook then r, g, b = rgb("ground") ft.bg:SetColorTexture(r, g, b, H.black) else ft.bg:SetColorTexture(0, 0, 0, H.black) end      -- (dark words by day: on a light plate)
  r, g, b = rgb("accent")
  ft.wash:SetColorTexture(r, g, b, 1) ft.wash:SetAlpha(0)
  ft.bar:SetColorTexture(r, g, b, 1)
  local sr, sg, sb = rgb("sunken")
  ft.x.bg:SetColorTexture(sr, sg, sb, 1)
  ft.x.wash:SetColorTexture(r, g, b, 1) ft.x.wash:SetAlpha(0)
  say(ft.x.a, ft.x.word, 13, "ink2", "CENTER")
  D.HeadPlace(ft, 0)
  ft.w0 = D.W or H.w                                          -- (the phone's width and scale: the same size on screen)
  ft:SetScale(D.frame and D.frame:GetScale() or D.Scale())
  ft:SetSize(ft.w0, H.h)
  ft:SetAlpha(1)
  D.HeadPaint(ft)
  return ft
end
--- x / Escape: the phone folds to its foot.
function D.Fold()
  if D.surf ~= D.mainSurf then return D.Phone(D.Fold) end
  if D.visit then return D.Close() end                     -- (only its settings were asked for: no header left behind)
  if not T.DECK_LOGIN then return false end
  D.Build()
  if not D.W then D.Place(D.Store().shape == "landscape" and "landscape" or "portrait") end
  local st = D.Store()
  if D.frame:IsShown() then hush(function() D.frame:Hide() end) end
  st.open, st.folded = false, true
  D.Foot():Show()
  if D.RingMove then D.RingMove() end
  D.Save()
  return true
end
--- The foot's x (and the deck switched off): all of it gone.
function D.Close()
  if D.surf ~= D.mainSurf then return D.Phone(D.Close) end
  local st = D.Store()
  if D.visit then D.visit, D.page = nil, "home" end
  st.open, st.folded = false, false
  if D.foot then D.foot:Hide() end
  if D.frame then hush(function() D.frame:Hide() end) end
  if D.RingMove then D.RingMove() end
  D.Save()
  return true
end

--- ONE PLACE (25 Dec 2026, Arn: "i drag where i want it click it and it opens the phone in the old place"): the phone opens where its header lies, down from
--- it or, low on the screen, up from it. (Both are as wide and in the same scale.) Not in a fight: nothing is moved in one.
function D.FromHead()
  local ft, st = D.foot, D.Store()
  if not (ft and ft:IsShown() and type(st.headPos) == "table") then return false end
  D.HeadPlace(ft, 0)                                         -- (it may still be dropping in)
  local l, t, b, uh = ask(ft.GetLeft, ft), ask(ft.GetTop, ft), ask(ft.GetBottom, ft), ask(UIParent.GetHeight, UIParent)
  if type(l) ~= "number" or type(t) ~= "number" or type(b) ~= "number" or type(uh) ~= "number" then return false end
  local low = (t + b) / 2 * D.Scale() < uh / 2
  st.portrait = type(st.portrait) == "table" and st.portrait or {}
  st.portrait.pos = { low and "BOTTOMLEFT" or "TOPLEFT", "BOTTOMLEFT", l, low and b or t }
  D.Place()
  return true
end
function D.Show()
  if D.surf ~= D.mainSurf then return D.Phone(D.Show) end
  if not T.DECK_LOGIN then return false end
  D.Build()
  local st = D.Store()
  if not D.W then D.Place(st.shape == "landscape" and "landscape" or "portrait") end
  if D.Apps then D.Apps() end                               -- (DeckApps.lua: the other addons' icons, the welcome)
  D.Look()
  D.LookCheck()
  D.FromHead()
  D.frame:Show()
  if D.foot then D.foot:Hide() end
  D.Wake()
  D.Paint()
  if D.RingMove then D.RingMove() end
  st.open, st.folded = not D.visit, false
  return true
end
--- Shut by code (a tool switched off, a test): all of it, the foot too.
function D.Hide()
  if D.surf ~= D.mainSurf then return D.Phone(D.Hide) end
  if D.foot then D.foot:Hide() end
  if D.frame then D.Store().open, D.Store().folded = false, false hush(function() D.frame:Hide() end) D.Save() end
  if D.RingMove then D.RingMove() end end
D.NEWPHONE = "your new phone - click me"
--- The key: open, or fold an open one to its foot.
function D.Toggle()
  if D.surf ~= D.mainSurf then return D.Phone(D.Toggle) end
  if D.frame and D.frame:IsShown() then D.Fold() else D.Show() end end

-- one beat, only while shown: a dirty deck paints, a held corner sizes
function D.Wake()
  local f, acc, slow = D.frame, 0, 0
  f:SetScript("OnUpdate", function(_, el)
    acc = acc + (el or 0)
    -- (let go and never told: the button itself says so. A hold may not outlive the press.)
    if (D.grip or f.moving) and D.Held() == false then D.GripEnd() D.DragEnd() end
    if D.grip then
      if acc >= 0.05 then acc = 0 D.GripMove() end
      return
    end
    if (D.locked or D.lockRun) and D.LockTick then D.LockTick(el) end
    if (D.glide or D.barAt) and D.GlideTick then
      local on = D.glide
      D.GlideTick(el)                                      -- (the list on its way: DeckScroll.lua; a fresh paint waits until it stands)
      if on and not D.glide then acc = 0 return end        -- (it stands and is painted: not a second time in the same frame)
      if D.glide and not (D.roll and D.roll.t0) then return end
    end
    if D.roll and D.roll.t0 then D.Paint() return end      -- (the picture rolling: a paint a frame, D.ROLL_SECS)
    if D.roll and not D.roll.to and D.RollDue(D.roll) then D.RollTo(true) return end      -- (not on the slow beat: it would be a second)
    if acc < (D.soon and 0.15 or D.BEAT) then return end     -- (D.soon: somebody is typing)
    D.soon = nil
    acc = 0
    slow = slow + 1
    if slow >= 10 then slow = 0 D.LookCheck() D.dirty = true end         -- (the clock and the signs; day or night)
    if D.dirty or D.ticking then D.Paint() end
  end)
end
function D.Sleep() D.GripEnd() if D.frame then D.frame:SetScript("OnUpdate", nil) end end

--- A PAGE THAT STAYS IN A FIGHT (Arn, 23 Dec, farming with mobs on him: "buggs out too much in combat let me click the move on to next if i am
--- in combat"): page.fight = fn -> true: it does not fade, and its keys that say `fight = true` can be pressed; the mouse goes through all the
--- rest. For what you use WHILE you fight (Nav on a trip), never for a page that only happens to be open. It keeps its place in front too: under
--- another addon's frame the press would never arrive. (fn is told the kind it is out as: the Farm app stays only as a bar)
function D.Stays(id)
  if D.surf == D.mainSurf and D.Locked and D.Locked() then return false end      -- (behind the wallpaper it is no use)
  local d = id and D.defs[id]
  local p = d and d.page
  return type(p) == "table" and p.fight and D.Call(d, "fight", p.fight, D.KindOf and D.IsOut(id) and D.KindOf(id) or nil) and true or false
end
function D.FightStrata(id) return D.fight and not D.Stays(id) and D.FIGHT_STRATA or D.STRATA end
--- IN A FIGHT IT STAYS AS IT IS (Arn, 29 Dec 2026: "we are probably the only addon that fades in combat but still get in the way" ... "cant we leave
--- it movable and just lock anyhting that cant be clicked in combat"). Until then it went to 12 % and took no click. The phone is a plain window: the
--- game locks none of it. It moves, scrolls, folds, is pulled bigger, its apps open and their keys work. What waits (D.Waits) is grey and says so:
--- a key that casts, targets or uses a thing (its secure button is hidden by the client), whatever turns apps on and off (the store, the
--- settings: a tool that starts may build secure buttons of its own), and an app that opens a window of its own.
local HOLDS = { row = 1, big = 1, key = 1, side = 1, less = 1, plus = 1, cardbtn = 1, preset = 1, nudge = 1, switch = 1, box = 1, seg = 1, icon = 1 }
function D.OpenWaits(d) return (d.open or D.State(d) ~= "on" and D.StoreOpen and D.StoreFor(d.id)) and true or nil end
function D.Waits(w)
  if not D.fight then return false end
  if w.wait or w.sec then return true end
  return HOLDS[w.kind] and (D.IsSettings(D.page) or D.STORE ~= nil and D.page == D.STORE) and true or false
end
--- What waits, grey, and its tip says why. Painted anew when the fight begins and when it ends.
function D.WaitPaint(w)
  if not D.Waits(w) then return end
  if w.a.said and w.a.said ~= "" then say(w.a, w.a.said, w.a.px, "dim", w.a.just) end
  if w.kind == "big" then w.bg:SetColorTexture(ground("sunken")) end
  w.tip = D.AFTER_FIGHT
end
--- Under the health bars while it lasts; whoever was typing gets the keyboard back for walking.
function D.Fight(on)
  D.fight = on and true or false
  if D.PinsPaint then D.PinsPaint() end
  if D.RingFight then D.RingFight(D.fight) end             -- (DeckRing.lua: no job rings in a fight)
  if on then
    for _, s in pairs(D.winSurfs or {}) do if s.frame.find then s.frame.find:ClearFocus() end end
  end
  local f = D.frame
  if not f then return end
  if on then
    D.DragEnd() D.GripEnd() D.Focus(false)
    if f.find then f.find:ClearFocus() end
  end
  f:SetFrameStrata(on and D.FIGHT_STRATA or D.STRATA)
  if not on then D.LookCheck() end
  if f:IsShown() then D.Paint() end
end

-- heard always, all rare: the login, a fight, a zone, a group, resting
local ev = D.events or CreateFrame("Frame")
D.events = ev
for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA",
  "PLAYER_UPDATE_RESTING", "GROUP_ROSTER_UPDATE", "PLAYER_LOGOUT", "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST",
  "PLAYER_CONTROL_LOST", "PLAYER_CONTROL_GAINED" }) do pcall(ev.RegisterEvent, ev, e) end
function D.OnEvent(event)
  if event ~= "PLAYER_LOGIN" then D.LookCheck() end
  D.MomentsChanged()                                       -- (every one of these may change where you are: asked again on the next look)
  if event == "PLAYER_DEAD" then D.diedAt = ask(GetTime) end
  if event == "PLAYER_REGEN_ENABLED" then D.foughtAt = ask(GetTime) end
  if event == "PLAYER_LOGIN" then
    T.DECK_LOGIN = true
    D.HushWatch()
    local at = D.Mine().at
    D.back = type(at) == "table" and type(at.page) == "string" and { page = at.page, tab = at.tab } or nil
    D.locked = D.Mine().locked and true or nil               -- (locked before the /reload: still)
    if D.WallWear then D.WallWear() D.Skin() end
    if D.Store().open then D.Show() elseif D.Store().folded then D.Fold() end
    if D.PinsPaint and not D.Store().off then D.PinsPaint() end
  elseif event == "PLAYER_REGEN_DISABLED" then D.Fight(true)
  elseif event == "PLAYER_REGEN_ENABLED" then D.Fight(false) D.Look() D.Dirty()
  elseif event == "PLAYER_LOGOUT" then if D.store then D.Leave() D.Save() end
  elseif D.frame and D.frame:IsShown() then D.Look() D.Dirty() end
end
ev:SetScript("OnEvent", function(_, event) T.Deck.OnEvent(event) end)
if IsLoggedIn and ask(IsLoggedIn) then T.DECK_LOGIN = true end

T.DECK_READY = MINOR
