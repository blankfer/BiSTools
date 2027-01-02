-- BiSTools / Tools / NavMarks.lua - THE RETICLE (NS.NavMarks, 26 Dec 2026): what is on Nav's list, marked where it stands.
--
-- Arn, 26 Dec: "i dont want all nodes i want to only the ones we put on a list, if navigating i want a smooth transision with the purple nav
-- circle to turn into some kind of reticle like a x or cross with open center breathing to be catchy, the idea is you cant miss it if you see this".
--
-- HOW: with soft interact on, the client gives a thing on the ground a nameplate (NAME_PLATE_UNIT_ADDED), and a frame can hang on a plate. So
--   the client itself holds the mark on the plant: no sums, no lag. Which plant = the object number in its GUID against the trip and the list,
--   never its name. A plate we may not touch (inside instances) and a GUID we may not read = no mark.
-- THE SHAPE (26 Dec, in the evening: "i dont want the herb or node to be blocked by the reticle, can we do a square or []", then "a taller
--   rectangle with not top or bottom closing so the hight wont matter as much"): two tall brackets, [  ], the plant between them, as far apart as it is
--   big on the screen (M.Room). It was an X.
-- THE FLIGHT: NavHud's ring is H.SIDES pieces. Half of it is one bracket: its pieces bend into a lip, a side and a lip while the whole of it travels
--   from the ground to the plant (M.FLY s, eased, M.Mix). At its start it IS the ring, at its end it IS the two brackets, and there is never a
--   frame with neither. The plate gone = the same backwards. Where the client will not say the plate's place on the screen nothing can travel:
--   the hoop shrinks while the brackets close in (`M.share`, `M.how`: NavHud asks).
-- NOTHING IN THE MIDDLE, at any moment (his word of 23 Dec about the ring): the suite walks all of it.
-- WHAT STANDS ON IT is little, and every piece has its switch (M.PIECES, db.marks). A piece that is off listens to nothing.
-- OTHERS MARK NODES TOO (ProfessionMaster has a star and the name): theirs is left alone, the name is not said twice, ours has an open middle so
--   both can be seen, and ours is only on what you asked for. While theirs is on, what the client needs for it stays set when we leave (N.Eyes, M.Other).
-- LEAN: nothing wanted = no event, no frame script. One script while a mark is up, M.FPS a second once it has landed; one that stands still is
--   not drawn again.
local _, NS = ...
local N, Q, H, R = NS.Nav, NS.NavFind, NS.NavHud, NS.Registry
local Mo = BiSTheme.Motion
local M = { near = {}, going = {}, pool = {}, done = {}, share = 0, how = "cross", live = false }
NS.NavMarks = M

-- the shape, in the kit's own pixels (BiSTheme.Deck.Base: the same size on every screen)
M.EACH, M.LEGS = H.SIDES / 2, 6         -- pieces a bracket has on the way; both of them once they stand (a lip, a side, a lip)
M.GAP, M.TALL, M.LIP, M.THICK = 32, 44, 11, 5      -- from the middle to a side, up to its lips, how far a lip reaches in, how thick
M.AMP, M.TIGHT = 6, 7                  -- a breath out; how much closer they snap when you can pick it
M.BIG, M.CLEAR, M.ROOM = { herb = 0.6, ore = 0.9 }, 5, 90      -- yards from a plant's middle to its edge, a vein's; what stays free round it; the most they move apart (and grow taller)
M.EDGE = 1.5                           -- the dark rim round each: seen on grass, snow and at night
M.QUIET, M.FAINT = 0.6, 0.55           -- the others near: how big, how strong
M.WIDE, M.BURST = 1.6, 1.4             -- they come in from this much farther out; picked: they fly off this far
M.BREATH, M.FLY, M.SNAP, M.OFF, M.TURN = 1.4, 0.35, 0.18, 0.45, 0.25      -- seconds: a breath, the flight, the snap, picked, small to big
M.FPS, M.ASK = 30, 0.1                 -- draws a second once it stands on it; s between two "can I pick it?"
M.MOST = 6
M.WORDS = 13                           -- the name's size
M.NAMED = 0.12                         -- s after a plate came: does it draw the name itself?
-- IT STANDS ON THE PLANT, not over it (his pictures, 26 Dec: the closer the camera, the higher it hung): the client hangs a plate over a thing's head, a
-- fixed way up in the world. So back down to the flowers, seen from where the camera is. MEASURED off his six pictures: 0.66 to 0.9 yards.
M.PLATE, M.HEART = 1.05, 0.25          -- yards over the ground: where a plate hangs, the middle of a plant
M.NEAR, M.ARM = 8, 5                   -- yards: how far off a thing is that no trip leads to; how far an arm reaches
-- And its plate stands with its FOOT on that point, so its middle is half a plate higher, on the screen, near or far (his pictures, 26 Dec: 25 points; the
-- mark hung that much too high, most to be seen with the camera far off). M.FOOT = where the client will not say how tall a plate is; never more than M.HIGH.
M.FOOT, M.HIGH = 24, 34
M.LOW = 0.4                            -- of the screen's height: never lower than this under its plate
M.DONE = 120                           -- s a picked one is not marked again
M.LATE = 1.5                           -- s after its plate went that "it is in the bags" still means that one
M.RANGE = 30                           -- yards: how far the client may name things (N.Eyes; never less than somebody set)

-- WHAT THE GAME'S OWN TABLES SAY (Forever 1.60.1.71619, read as data 26 Dec 2026)
M.LOTUS = 8695                         -- "Lotus Claw" on gloves: what spell 1294054 puts on (SpellItemEnchantment)
M.HYJAL = 2482                         -- Mount Hyjal (UiMap): it has no maps under it
M.PICKS = { 2901, 6206, 259229, 260811 }      -- all that counts as a mining pick (TotemCategory 165, and the army knife that is one)
M.CULT = { 20552, 1312643 }            -- Cultivation, a tauren's (a nearby herb gets a twin that needs no Herbalism); which one he has the client says
M.HAND = 10
M.LUCK = { 25, 50, 100 }               -- points over what it asks: yellow, green, grey (Classic's steps, not measured on Forever)
M.DOT = { orange = { 1, 0.5, 0.25 }, yellow = { 1, 1, 0 }, green = { 0.25, 0.75, 0.25 }, grey = { 0.5, 0.5, 0.5 } }

local ask, plain = Q.ask, Q.plain
local min, max, floor, abs, cos, sin = math.min, math.max, math.floor, math.abs, math.cos, math.sin
local function G(k) return rawget(_G, k) end
local function now() return ask(G("GetTime")) or 0 end

---------------------------------------------------------------------------------------------------------------------------------
-- THE SHAPE: sums only
---------------------------------------------------------------------------------------------------------------------------------
--- How far out a breath is: 0 at rest, 1 at its widest.
function M.Swell(t) return Mo.Swell(t, M.BREATH) end
--- From the middle to an arm: `amp` 1 = breathing, 0 = still; `tight` 1 = snapped in.
function M.GapAt(t, amp, tight) return M.GAP + M.AMP * M.Swell(t) * amp - M.TIGHT * tight end
--- The pieces are the kit's (BiSTheme Motion.lua: his word, "save them because we can use them in other palces").
function M.Leg(n, gap, tall, lip, thick, rim) return Mo.Bracket(n, 3, gap, tall, lip, thick, rim) end
--- Which two cuts of the ring piece i lies between.
function M.Cuts(i) return i == 1 and H.SIDES or i - 1, i end
--- Piece i of the ring as a piece of its bracket (`rim` = that much bigger all round).
function M.Piece(i, gap, tall, lip, thick, rim) return Mo.Bracket(i, M.EACH, gap, tall, lip, thick, rim) end
--- Piece i on its way: 0 = where the ring has it (`cut`, measured from the plant at cx, cy), 1 = in its bracket.
function M.Mix(i, e, cut, cx, cy, gap, tall, lip, thick, rim) return Mo.Bend(i, e, M.EACH, cut, cx, cy, gap, tall, lip, thick, rim) end
--- How much farther apart they stand so that a thing `half` points from its middle to its edge stays free, drawn at scale `s`.
function M.Room(half, s) return min(M.ROOM, max(0, (half or 0) / s + M.CLEAR + M.THICK / 2 - (M.GAP - M.TIGHT))) end

---------------------------------------------------------------------------------------------------------------------------------
-- THE SWITCHES
---------------------------------------------------------------------------------------------------------------------------------
--- Is this piece on? (`db.marks[piece] == false` = off; the reticle itself is the piece "on".)
function M.Wants(piece)
  if not R:Enabled("nav") then return false end
  local l = N.DB().marks
  return not l or l.on ~= false and l[piece] ~= false
end
function M.Set(piece, on)
  local db = N.DB()
  local l = db.marks or {}
  if on then l[piece] = nil else l[piece] = false end
  db.marks = next(l) ~= nil and l or nil
  M.know = nil
  M.Check(true)
  N.Dirty(true)
end
--- Does another addon mark nodes by itself just now?
function M.Other()
  local s = G("PM_Settings")
  return type(s) == "table" and s.nodeSparkles == true
end

---------------------------------------------------------------------------------------------------------------------------------
-- WHAT WE LOOK FOR
---------------------------------------------------------------------------------------------------------------------------------
local OBJECT = 3
function M.Id(g)
  if type(g) ~= "string" then return nil end
  return tonumber((g:match("^GameObject%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")))
end
--- The things of the list, off a trip too (by their names, once these are read). A trade's word = what of it is here at your skill.
local function listed()
  if not (N.list and Q.Ready()) then return nil end
  local out = {}
  for _, w in ipairs(N.list) do
    local q, toks = Q.Clean(w)
    local trade = Q.Trading(toks)
    local t = trade and Q.Gatherable(trade) or not trade and Q.Node(q)
    for _, p in ipairs(t and (t.parts or { t }) or {}) do out[#out + 1] = p end
  end
  return out
end
--- Object ids to mark; nil = nothing to look for.
local function wanted()
  if not M.Wants("on") then M.idsKey = nil return nil end
  local t = N.trip
  local trip = t and t.kind == "node" and t.ids or nil
  local names = N.list and table.concat(N.list, ",") or ""
  local key = tostring(trip) .. names .. tostring(names ~= "" and Q.Ready()) .. tostring(M.zone)
  if key == M.idsKey then return M.ids end
  M.idsKey, M.ids, M.things = key, nil, listed()
  local ids = {}
  for id in pairs(trip or {}) do ids[id] = true end
  for _, p in ipairs(M.things or {}) do for id in pairs(p.ids) do ids[id] = true end end
  M.ids = next(ids) ~= nil and ids or nil
  return M.ids
end
--- The trip the ring is out for; nil = none (no trip, a person's, on a dock, dead, or the stop is over).
local function trip()
  local t = N.trip
  if t and t.kind == "node" and t.at and not t.at.dock and not t.body and (t.state == "go" or t.state == "seen") then return t end
end
--- What of the trip or the list this object is.
local function thingOf(id)
  local t = N.trip
  if t and t.kind == "node" and t.ids[id] then
    for _, p in ipairs(t.thing.parts or {}) do if p.ids[id] then return p, t end end
    return t.thing, t
  end
  for _, p in ipairs(M.things or {}) do if p.ids[id] then return p end end
end
--- "herb" / "ore" / nil = neither, as far as we know.
function M.Trade(id, item)
  for k, d in pairs(Q.TRADES) do
    if NS.NavNeeds[k][id] then return k end
    for _, x in ipairs(item and d or {}) do if x[1] == item then return k end end
  end
end
--- Is this trip for herbs? (worked out once a thing)
function M.Herbs(t)
  if not (t and t.kind == "node") then return false end
  if M.herbOf ~= t.thing then
    M.herbOf, M.herb = t.thing, false
    for id in pairs(t.ids) do if M.Trade(id) == "herb" then M.herb = true end end
    for _, p in ipairs(t.thing.parts or { t.thing }) do if M.Trade(0, p.item) == "herb" then M.herb = true end end
  end
  return M.herb
end

---------------------------------------------------------------------------------------------------------------------------------
-- WHAT IT SAYS. Every answer is kept (M.know) until the event that can change it; never asked from the frame script.
---------------------------------------------------------------------------------------------------------------------------------
local function know(k, fn, ...)
  M.know = M.know or {}
  local v = M.know[k]
  if v == nil then v = fn(...) if v == nil then v = "?" end M.know[k] = v end
  if v ~= "?" then return v end
end
--- Your skill in a trade; nil = the client does not say, and then nothing is said of it.
local function skill(kind) return know("skill" .. kind, Q.Skill, Q.TRADES[kind].line) end
--- You do not have the trade at all (he walks to herbs and is no herbalist, 26 Dec). It stays lit, it is what you looked for: only said.
M.TRADE = { herb = "Herbalism", ore = "Mining" }
function M.Lacks(kind) return kind and M.Wants("warn") and know("lacks" .. kind, Q.Lacks, Q.TRADES[kind].line) and "you have no " .. M.TRADE[kind] or nil end
--- What a node asks for; only the game's own numbers.
function M.Need(id) return NS.NavNeeds.herb[id] or NS.NavNeeds.ore[id] end
--- The dot's colour; nil = one of the two numbers is not known, or it cannot be picked at all.
function M.Dot(need, have)
  if not (need and have) or have < need then return nil end
  local over, l = have - need, M.LUCK
  return over < l[1] and "orange" or over < l[2] and "yellow" or over < l[3] and "green" or "grey"
end
local FAMILY = { herb = 32, ore = 1024 }                    -- (a herb bag's room is for herbs)
--- Free slots something of this trade can go into; nil = not told.
local function room(kind)
  local C, n, told = G("C_Container"), 0, false
  for bag = 0, 5 do                                       -- (5 = the reagent bag: herbs and ore go there)
    local free, family = ask(C and C.GetContainerNumFreeSlots, bag)
    if type(free) == "number" then
      told = true
      family = tonumber(family) or 0
      if family == 0 or bag == 5 or FAMILY[kind] and floor(family / FAMILY[kind]) % 2 == 1 then n = n + free end
    end
  end
  return told and n or nil
end
local function count(item)
  local C = G("C_Item")
  return tonumber((ask(C and C.GetItemCount or G("GetItemCount"), item)))
end
--- Is there a begun stack of it? (then full bags still take one)
local function begun(item)
  if not item then return false end
  local C, have = G("C_Item"), count(item)
  local most = ask(C and C.GetItemMaxStackSizeByID, item)
  return type(most) == "number" and have ~= nil and have % most ~= 0
end
local function picks()
  local n
  for _, id in ipairs(M.PICKS) do local c = count(id) if c then n = (n or 0) + c end end
  return n
end
--- The one thing that will stop you here; nil = nothing we know of.
function M.Fail(id, item)
  if not M.Wants("warn") then return nil end
  local kind = M.Trade(id, item)
  local need, have = M.Need(id), kind and skill(kind)
  if need and have and have < need then return "needs " .. need end
  if know("room" .. tostring(kind), room, kind) == 0 and not begun(item) then return "bags are full" end
  if kind == "ore" and know("picks", picks) == 0 then return "no mining pick" end
end
--- The number in a link that says what is enchanted on it.
local function enchant(link) return type(link) == "string" and tonumber((link:match("item:%d+:(%d+)"))) or nil end
--- Your gloves: "on" / "bags" / "off"; nil = the client does not say.
local function claw()
  local own = G("GetInventoryItemLink")
  if type(own) ~= "function" then return nil end
  local ok, link = pcall(own, "player", M.HAND)
  if not ok or (link ~= nil and plain(link) == nil) then return nil end
  if enchant(link) == M.LOTUS then return "on" end
  local C = G("C_Container")
  for bag = 0, 4 do
    for slot = 1, tonumber((ask(C and C.GetContainerNumSlots, bag))) or 0 do
      if enchant((ask(C.GetContainerItemLink, bag, slot))) == M.LOTUS then return "bags" end
    end
  end
  return "off"
end
--- Hyjal's herbs give a Death Lotus now and then, to gloves with Lotus Claw only: a reminder, the herb itself comes without. nil = fine.
function M.Claw(map)
  if not M.Wants("claw") then return nil end
  local C = G("C_Map")
  if (map or ask(C and C.GetBestMapForUnit, "player")) ~= M.HYJAL then return nil end
  local is = know("claw", claw)
  return is == "off" and "Lotus Claw gloves not on" or is == "bags" and "put your Lotus Claw gloves on" or nil
end
--- Cultivation, if this character has it; his race alone says nothing.
function M.CultId()
  local C = G("C_SpellBook")
  for _, id in ipairs(M.CULT) do if ask(G("IsPlayerSpell") or C and C.IsSpellKnown, id) == true then return id end end
end
--- Its words, whether it is ready, and in how many seconds they change; nil = does not have it, or the client will not say.
function M.Cult()
  local id = M.Wants("cult") and M.CultId()
  if not id then return nil end
  local C = G("C_Spell")
  local c = ask(C and C.GetSpellCooldown, id)
  if type(c) ~= "table" then return nil end
  local at, long, shared = plain(c.startTime), plain(c.duration), plain(c.isOnGCD)
  if type(at) ~= "number" or type(long) ~= "number" then return nil end
  local left = at + long - now()
  if at == 0 or left <= 0 or shared == true or long <= 1.5 then return "Cultivation ready", true end      -- (1.5 s = what every cast costs, not its own)
  if left <= 60 then return ("Cultivation %d s"):format(math.ceil(left)), false, left - (math.ceil(left) - 1) end
  local m = math.ceil(left / 60)
  return ("Cultivation %d min"):format(m), false, left - (m - 1) * 60
end
--- One line for the phone's page on a trip for herbs, early enough to change gloves.
function M.Say(t)
  if not (M.live and M.Herbs(t)) then return nil end
  local a, b = M.Claw(t.goal and t.goal.m), M.Cult()
  return a and b and a .. ". " .. b or a or b
end
--- How many of it this trip gave.
local function picked(p, t)
  local n = t and (t.had and t.had[p.key] or not t.had and t.got) or 0
  return n > 0 and n or nil
end
--- All that stands on a mark.
function M.Facts(m)
  if m.fake then return m.fake end
  local p, t = thingOf(m.id)
  if not p then return {} end
  local kind = M.Trade(m.id, p.item)
  local out = { fail = M.Fail(m.id, p.item) }
  out.name = M.Wants("name") and not m.named and (m.name or p.title) or nil
  out.count = M.Wants("count") and picked(p, t) or nil
  out.dot = M.Wants("dot") and kind and M.Dot(M.Need(m.id), skill(kind)) or nil
  if not out.fail then out.lacks = M.Lacks(kind) end
  if kind == "herb" and not out.lacks then
    if not out.fail then out.claw = M.Claw() end
    out.cult, out.ready = M.Cult()
  end
  return out
end

---------------------------------------------------------------------------------------------------------------------------------
-- DRAWING
---------------------------------------------------------------------------------------------------------------------------------
local put, LEGS = Mo.Put, M.LEGS
local function build()
  local f = CreateFrame("Frame", nil, UIParent)
  f:SetSize(2, 2)
  f:SetFrameStrata("BACKGROUND")
  f:EnableMouse(false)
  f.glow, f.rim, f.ink = Mo.Quads(f, 2 * LEGS, "BACKGROUND", true), Mo.Quads(f, H.SIDES, "BORDER"), Mo.Quads(f, H.SIDES, "ARTWORK")
  for _, t in ipairs(f.rim) do t:SetVertexColor(0.02, 0.01, 0.04) end
  local w = CreateFrame("Frame", nil, f)
  w:SetSize(2, 2)
  w:SetPoint("CENTER", f, "CENTER", 0, 0)
  f.words = w
  w.text = {}
  for i = 1, 3 do w.text[i] = w:CreateFontString(nil, "OVERLAY") BiSTheme.Letters.Set(w.text[i], M.WORDS, "OUTLINE") end      -- (a line without a font refuses even no words)
  w.dot = w:CreateTexture(nil, "OVERLAY")
  w.dot:SetTexture(H.ART .. "Phone\\Disc16")
  w.dot:Hide()
  return f
end
local function shown(l, n) for i = 1, #l do l[i]:SetShown(i <= n) end end
--- The brackets where they stand. `far` = how much farther out than that (coming in, flying off).
local function arms(m, gap, far, a, glow)
  local f, s = m.f, m.scale
  local room = m.room or 0
  local g, tall, lip, th, rim = (gap + room + (M.GAP + M.LIP + room) * far) * s, (M.TALL + room) * s, M.LIP * s, M.THICK * s, M.EDGE * s
  if m.sig and m.sig[1] == g and m.sig[2] == tall and m.sig[3] == a and m.sig[4] == glow then return end
  if m.pieces ~= LEGS then m.pieces = LEGS shown(f.ink, LEGS) shown(f.rim, LEGS) end
  m.sig = m.sig or {}
  m.sig[1], m.sig[2], m.sig[3], m.sig[4] = g, tall, a, glow
  for k = 1, LEGS do
    put(f.ink[k], M.Leg(k, g, tall, lip, th, 0))
    put(f.rim[k], M.Leg(k, g, tall, lip, th, rim))
    f.ink[k]:SetAlpha(a)
    f.rim[k]:SetAlpha(a * 0.85)
  end
  if (glow > 0.01) ~= (m.lit or false) then m.lit = glow > 0.01 shown(f.glow, m.lit and 2 * LEGS or 0) end
  if m.lit then
    for k = 1, LEGS do                                       -- (two wide ones on top of each other: soft enough)
      for j = 0, 1 do
        local t, by = f.glow[k + j * LEGS], (3 + 5 * j) * s
        put(t, M.Leg(k, g, tall, lip, th, by))
        t:SetAlpha(glow * a * (j == 0 and 0.22 or 0.12))
      end
    end
  end
end
--- The ring on its way to being the brackets, `e` of it done.
local function fly(m, e, gap)
  local f, s, r = m.f, m.scale, H.frame.ring
  if m.pieces ~= H.SIDES then m.pieces, m.sig = H.SIDES, nil shown(f.ink, H.SIDES) shown(f.rim, H.SIDES) shown(f.glow, 0) m.lit = false end
  local a, room = (r.a or 1) * (1 - e) + e, m.room or 0
  local g, tall, lip = (gap + room) * s, (M.TALL + room) * s, M.LIP * s
  for i = 1, H.SIDES do
    put(f.ink[i], M.Mix(i, e, r.cut, m.x, m.y, g, tall, lip, M.THICK * s, 0))
    put(f.rim[i], M.Mix(i, e, r.cut, m.x, m.y, g, tall, lip, M.THICK * s, M.EDGE * s))
    f.ink[i]:SetAlpha(a)
    f.rim[i]:SetAlpha(e * 0.85)
  end
end
local function ink(m)
  local name = m.fail and "dim" or m.claw and "gold" or m == M.main and N.trip and H.INK[N.trip.state] or "accent"
  if m.inkOf == name then return end
  m.inkOf = name
  local r, g, b = BiSTheme.rgb(name)
  for _, t in ipairs(m.f.ink) do t:SetVertexColor(r, g, b) end
  for _, t in ipairs(m.f.glow) do t:SetVertexColor(r, g, b) end
end
--- The words under it: only on the one you go for.
local function write(m)
  local w, x = m.f.words, m == M.main and M.Facts(m) or {}
  m.fail, m.claw = x.fail, x.claw
  m.cultSays = x.cult
  local s = M.base
  local y = -(M.TALL + M.THICK / 2 + 6) * s          -- (`words` itself goes down as they grow: draw)
  local lines = { (x.name or "") .. (x.name and x.count and "  " or "") .. (x.count and NS.T.text("good", x.count .. " picked") or ""), x.fail or x.claw or x.lacks or "", x.cult or "" }
  for i, fs in ipairs(w.text) do
    if lines[i] ~= "" then
      BiSTheme.Letters.Set(fs, (i == 1 and M.WORDS or M.WORDS - 1) * s, "OUTLINE")
      fs:SetText(lines[i])
      fs:SetTextColor(BiSTheme.rgb(i == 1 and "ink" or i == 2 and (x.fail and "warn" or "gold") or x.ready and "good" or "dim"))
      fs:ClearAllPoints()
      fs:SetPoint("TOP", w, "CENTER", 0, y)
      fs:Show()
      y = y - (M.WORDS + 4) * s
    else fs:SetText("") fs:Hide() end
  end
  local c = x.dot and M.DOT[x.dot]
  if c then
    w.dot:SetVertexColor(c[1], c[2], c[3])
    w.dot:SetSize(8 * s, 8 * s)
    w.dot:ClearAllPoints()
    if lines[1] ~= "" then w.dot:SetPoint("RIGHT", w.text[1], "LEFT", -4 * s, 0)
    else w.dot:SetPoint("CENTER", w, "CENTER", 0, -(M.TALL + M.THICK / 2 + 12) * s) end
  end
  w.dot:SetShown(c and true or false)
  w.dotOf = x.dot
  ink(m)
end

---------------------------------------------------------------------------------------------------------------------------------
-- A MARK'S LIFE
---------------------------------------------------------------------------------------------------------------------------------
--- Where a plate stands on the screen (UIParent's points from its lower left corner); nil = the client will not say.
function M.Place(plate)
  local x, y = ask(plate.GetCenter, plate)
  local s, u = ask(plate.GetEffectiveScale, plate), ask(UIParent.GetEffectiveScale, UIParent)
  if not (type(x) == "number" and type(y) == "number" and type(s) == "number" and type(u) == "number" and u > 0) then return nil end
  return x * s / u, y * s / u
end
--- How high on the screen (from its middle, in its heights) a point `h` yards over the ground is, `flat` yards ahead.
local function height(h, flat, zoom, cp, sp)
  local down = H.EYE - h
  return (flat * sp - down * cp) / max(0.8, zoom + flat * cp + down * sp) * H.LENS
end
--- How far a plate's middle is over the point it stands on (UIParent's points).
function M.Foot(plate)
  local h = plate and plate.GetHeight and ask(plate.GetHeight, plate)
  local u = ask(UIParent.GetEffectiveScale, UIParent)
  local s = h and ask(plate.GetEffectiveScale, plate)
  if not (type(h) == "number" and h > 1 and type(s) == "number" and type(u) == "number" and u > 0) then return M.FOOT end
  return min(M.HIGH, h / 2 * s / u)
end
--- How far under its plate's middle the plant itself is on the screen (UIParent's points); how many of them it is from its middle to its edge.
function M.Drop(m)
  local on, cp, sp = H.on and H.tilt, 0.94, 0.34              -- (the line is on: it looked at the camera this very frame; else M.Step asks now and then)
  if on then cp, sp = cos(H.tilt), sin(H.tilt) end
  local zoom, flat = on and H.zoom or M.zoom or 15, on and m == M.main and min(M.RANGE, H.flat) or M.NEAR
  if m.reach then flat = min(flat, M.ARM) elseif m.reach == false then flat = max(flat, M.ARM) end      -- (the list's spot is a yard or two beside the plant)
  flat = max(flat, 1.5)
  local up, low = height(M.PLATE, flat, zoom, cp, sp), height(M.HEART, flat, zoom, cp, sp)
  m.foot = m.foot or M.Foot(m.plate)                         -- (asked once a plate: neither changes while it is up)
  m.big = m.big or M.BIG[M.Trade(m.id, (thingOf(m.id) or {}).item) == "ore" and "ore" or "herb"]
  local tall = UIParent:GetHeight()
  local yard = 1 / max(0.8, zoom + flat * cp + (H.EYE - M.HEART) * sp) * H.LENS      -- (a yard there, seen square on: a plant is as wide from above)
  return max(0, min(M.LOW, up - low)) * tall + m.foot, yard * m.big * tall
end
--- Hung on its plate, that much lower; moved only when it is a point off.
local function hang(m)
  local d, half = M.Drop(m)
  if not m.half or abs(half - m.half) > max(1, m.half * 0.03) then m.half = half end
  if m.drop and abs(d - m.drop) < 1 then return end
  m.drop = d
  m.f:SetPoint("CENTER", m.plate, "CENTER", 0, -d)
end
--- Where the mark itself is: the plate's place, less the drop.
local function spot(m)
  local x, y = M.Place(m.plate)
  if x then return x, y - (m.drop or 0) end
end
--- NavHud's ring, if it lies on the ground now.
local function ring()
  local r = H.on and H.frame and H.frame.ring
  return r and r.up and r or nil
end
local function drop(m)
  shown(m.f.glow, 0)
  m.f:Hide()
  m.f:ClearAllPoints()
  M.pool[#M.pool + 1] = m.f
  m.f = nil
end
--- Off with it: "ring" = back to the ground, "pick" = picked, "fade".
local function leave(m, how)
  if M.near[m.unit] == m then M.near[m.unit] = nil end
  if M.main == m then M.main = nil end
  local x, y = spot(m)
  if how == "ring" and not (x and ring() and not M.back) then how = "fade" end
  if x then                                                  -- (its plate goes to somebody else: from here on it stands by itself)
    m.x, m.y = x, y
    m.f:ClearAllPoints()
    m.f:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x, y)
  end
  m.way, m.q = how, 0
  if how == "ring" then M.back = m end
  M.going[#M.going + 1] = m
  M.tick:Show()
end
--- Does the plate draw the name by itself? Its own words are read a little way down, nothing is changed.
function M.Named(plate, name)
  local left = 60
  local function look(f, deep)
    if left <= 0 or ask(f.IsShown, f) == false or f.IsForbidden and ask(f.IsForbidden, f) ~= false then return false end
    for _, r in ipairs({ f:GetRegions() }) do
      left = left - 1
      if r.GetText and r ~= plate and ask(r.IsShown, r) == true and ask(r.GetText, r) == name then return true end
    end
    if deep > 0 then for _, c in ipairs({ f:GetChildren() }) do if look(c, deep - 1) then return true end end end
    return false
  end
  local u = rawget(plate, "UnitFrame")
  local own = type(u) == "table" and u.name
  if own and own.GetText and ask(own.IsVisible or own.IsShown, own) == true then
    local ok, words = pcall(own.GetText, own)
    if ok and words ~= nil and (plain(words) == nil or plain(words) == name) then return true end      -- (the game's own name line; hidden from us: it is there)
  end
  local ok, yes = pcall(look, plate, 3)
  return ok and yes or false
end
--- Has the client locked on to it? Then it draws its star and the name over it BY ITSELF, in words no addon can read off the plate (PLAY #36, 26 Dec 2026: "Peacebloom"
--- stood there twice for 13 s, and M.Named found nothing). So no reading: locked on = it is named.
function M.Locked(m)
  local g = ask(G("UnitGUID"), "softinteract")
  return g ~= nil and g == m.guid
end
local function nameLook()
  local m = M.main
  if not (m and m.plate) or not M.Wants("name") then return end
  local p = thingOf(m.id)
  local is = p and (M.Locked(m) or M.Other() or M.Named(m.plate, m.name or p.title) or m.name ~= p.title and M.Named(m.plate, p.title)) or false
  if is ~= m.named then m.named = is write(m) end
end
--- In a moment, when the plate has done its own writing.
function M.NameSoon()
  local C = G("C_Timer")
  if C and C.After then C.After(M.NAMED, nameLook) end
end
--- Which one you go for: the one the client names, else the one it was, else the one nearest to the ring.
local function choose()
  local t = trip()
  local ids
  if t then
    ids = t.thing.parts and {} or t.ids
    for _, p in ipairs(t.thing.parts and N.Of(t) or {}) do for id in pairs(p.ids) do ids[id] = true end end
  elseif N.trip and N.trip.kind == "node" then return nil end
  local soft = t and t.seen or not t and M.soft or nil
  local best, bd
  local r = t and ring() or nil
  for _, m in pairs(M.near) do
    if m.guid == soft then return m end
    if not ids or ids[m.id] then
      local x, y
      if r then x, y = spot(m) end
      local d = m == M.main and -1 or x and (x - r.x) ^ 2 + (y - r.y) ^ 2 or 1e9 + m.n
      if not bd or d < bd then best, bd = m, d end
    end
  end
  return best
end
--- Everything as it is now: who is the one, what it says.
function M.Refresh()
  if M.hold and not (N.trip and N.trip.state == "got") then M.hold = nil end
  local m = M.live and choose() or nil
  local was = M.main
  if m ~= was then
    M.main = m
    if was then was.reach = nil write(was) end
    if m and trip() then
      if M.back and M.back ~= m then M.back.way, M.back.q, M.back = "fade", 0, nil end
      local x, y = spot(m)
      if m.p == 0 and M.share == 0 and x and ring() then m.fly, m.w, m.x, m.y = true, 1, x, y end      -- (the ring takes off)
    end
    if m and m.p == 0 then m.w = 1 end
    if m and M.Locked(m) then m.named = true end             -- (at once: not twice for the first moment either)
    if m then M.NameSoon() end
  end
  if m then write(m) end
  M.Ears()
  M.CultAgain()
  if M.tick and (next(M.near) or #M.going > 0 or M.Aim() ~= M.share) then
    M.tick:Show()
    if m and m.p == 0 then M.Step(M.tick, 0) end              -- (its first drawing in the same frame: never one with neither)
  end
end
function M.Added(unit)
  local g = ask(G("UnitGUID"), unit)
  local id = M.Id(g)
  if not (id and M.ids and M.ids[id]) or M.near[unit] or M.done[g] and now() - M.done[g] < M.DONE then return end
  local n = 0
  for _ in pairs(M.near) do n = n + 1 end
  if n >= M.MOST then return end
  local C = G("C_NamePlate")
  local plate = ask(C and C.GetNamePlateForUnit, unit)
  if type(plate) ~= "table" or plate.IsForbidden and ask(plate.IsForbidden, plate) ~= false then return end
  local b, m = M.back, nil
  if b and b.guid == g then                                  -- (turned round and back: it turns in the air)
    M.back, m = nil, b
    for i, x in ipairs(M.going) do if x == b then table.remove(M.going, i) break end end
    m.p, m.way, m.over = 1 - (1 - (m.e or 0)) ^ (1 / 3), nil, nil
    m.plate = plate
    m.x, m.y = spot(m)
    m.fly = m.x and true or nil
  else
    m = { guid = g, id = id, p = 0, w = 0, amp = 0, tight = 0, clock = 0, f = table.remove(M.pool) or build() }
  end
  if M.last and M.last.guid == g then M.last = nil end       -- (it is back: it was not picked)
  M.n = (M.n or 0) + 1
  m.unit, m.plate, m.n = unit, plate, M.n
  m.name = m.name or Q.Lib() and Q.Get(OBJECT, id, "name") or nil
  M.base = BiSTheme.Deck and BiSTheme.Deck.Base and BiSTheme.Deck.Base() or 1
  m.f:ClearAllPoints()
  m.drop, m.half, m.foot = nil, nil, nil
  hang(m)
  m.f.words:SetAlpha(0)
  m.f:Show()
  M.near[unit] = m
  if m.p > 0 then M.main = m end
  write(m)
  return m
end
function M.Lost(unit)
  local m = M.near[unit]
  if not m then return end
  leave(m, m == M.main and trip() and "ring" or "fade")
  if m.reach then M.last, m.lost = m, now() end              -- (picked, or only walked past? Nav says so, a moment later: M.Picked)
  M.Refresh()
end
--- Nav says it is in the bags: they fly off, and the lane comes in with the next stop.
--- A plate gone while you stood at it is no pick by itself: he rode past a Peacebloom and it was not marked again for two minutes (PLAY, 26 Dec).
function M.Picked()
  local m, l = M.main, M.last
  M.last = nil
  if M.share > 0 then M.hold = true end                      -- (the ring does not come back to a place that is done)
  if not M.live then return end
  if l and now() - l.lost < M.LATE and not (m and m.reach) then      -- (its plate went first: the one that is on its way out)
    M.done[l.guid] = now()
    if M.back == l then M.back = nil end
    if l.f and l.way and not l.over then l.way, l.q, l.e0 = "pick", 0, l.e or 1 end
    return
  end
  if not m then return end
  M.done[m.guid] = now()
  leave(m, "pick")
end
--- Where the ring's share is going: 1 = all of it is up on the plant.
function M.Aim() return (M.hold or M.main and trip()) and 1 or 0 end
local toward = Mo.Toward
function M.Reach(m)
  local fn = G("UnitIsInInteractRange")
  if type(fn) ~= "function" then return nil end
  if ask(fn, m.unit) == true then return true end
  return M.soft == m.guid and ask(fn, "softinteract") == true or false
end
local function draw(m, el)
  local main = m == M.main
  local breathe = main and not m.way and not m.fail and M.Wants("breath")
  if m.p < 1 and not m.way then m.p = min(1, m.p + el / M.FLY) end
  if not m.way then m.w = toward(m.w, main and 1 or 0, el / M.TURN) end
  m.amp = toward(m.amp, breathe and not m.reach and 1 or 0, el / M.TURN)
  m.tight = toward(m.tight, main and m.reach and not m.fail and 1 or 0, el / M.SNAP)
  if m.amp > 0 then m.clock = (m.clock + el) % M.BREATH else m.clock = 0 end
  local big = Mo.Out(m.w)
  m.scale = M.base * (M.QUIET + (1 - M.QUIET) * big)
  m.room = M.Room(m.half, m.scale)
  if m.f.low ~= m.room * m.scale then m.f.low = m.room * m.scale m.f.words:SetPoint("CENTER", m.f, "CENTER", 0, -m.f.low) end      -- (the words stay under it)
  local gap = M.GapAt(m.clock, m.amp, Mo.Out(m.tight))
  local a = M.FAINT + (1 - M.FAINT) * big
  local glow = max(M.Swell(m.clock) * m.amp, m.tight)
  if m.way then
    m.q = min(1, m.q + el / (m.way == "pick" and M.OFF or m.way == "ring" and M.FLY or M.TURN))
    local o = Mo.Out(m.q)
    m.f.words:SetAlpha(big * max(0, 1 - 2 * m.q))
    if m.way == "ring" then
      m.e = (m.e0 or 1) * (1 - o)
      fly(m, m.e, gap)
    else arms(m, gap, m.way == "pick" and M.BURST * o or 0, a * (1 - m.q) * (m.e0 or 1), glow * (1 - m.q)) end
    return
  end
  m.e = Mo.Out(m.p)
  m.e0 = m.e
  if m.fly and m.p < 1 then
    local x, y = spot(m)
    if x then m.x, m.y = x, y end
    fly(m, m.e, gap)
  else
    m.fly = nil
    arms(m, gap, M.WIDE * (1 - m.e), a * m.e, glow)
  end
  m.f.words:SetAlpha(big * max(0, 2 * m.e - 1))
end
--- The one frame script: every frame while something flies, else M.FPS a second.
function M.Step(self, el)
  local m, busy = M.main, #M.going > 0 or M.Aim() ~= M.share
  for _, x in pairs(M.near) do busy = busy or x.p < 1 end
  M.acc = (M.acc or 0) + el
  if not busy and M.acc < 1 / M.FPS then return end
  el, M.acc = M.acc, 0
  M.asked = (M.asked or 0) + el
  if m and M.asked >= M.ASK then
    M.asked = 0
    m.reach = M.Reach(m)
    if not H.on then M.zoom = ask(G("GetCameraZoom")) end
  end
  for _, x in pairs(M.near) do hang(x) draw(x, el) end
  for i = #M.going, 1, -1 do
    local x = M.going[i]
    if x.over or x.q >= 1 and x.way ~= "ring" then
      table.remove(M.going, i)
      if M.back == x then M.back = nil end
      drop(x)
    else
      draw(x, el)
      if x.q >= 1 then x.over = true end                     -- (back on the ground: it stays this one frame more, until NavHud has drawn its own)
    end
  end
  local r = M.back or m and m.fly and m or nil
  if r then M.share, M.how = r.e, "ring"
  else M.share, M.how = toward(M.share, M.Aim(), el / M.FLY), "cross" end
  if not next(M.near) and #M.going == 0 and M.share == M.Aim() then self:Hide() end
end

---------------------------------------------------------------------------------------------------------------------------------
-- EARS
---------------------------------------------------------------------------------------------------------------------------------
--- What we listen to now: nothing wanted = nothing; a piece that is off = not its events; bags, gloves and skill only while a mark is up or
--- a trip for it is on.
function M.Hears()
  local on = {}
  if not M.live then return on end
  on.NAME_PLATE_UNIT_ADDED, on.NAME_PLATE_UNIT_REMOVED, on.PLAYER_SOFT_INTERACT_CHANGED = true, true, true
  local up, herb = next(M.near) ~= nil, M.Herbs(N.trip)
  for _, m in pairs(M.near) do herb = herb or M.Trade(m.id, (thingOf(m.id) or {}).item) == "herb" end
  local gloves = herb and M.Wants("claw")
  if up and M.Wants("warn") or gloves then on.BAG_UPDATE_DELAYED = true end
  if gloves then on.PLAYER_EQUIPMENT_CHANGED = true end
  if gloves or M.byZone then on.ZONE_CHANGED_NEW_AREA = true end
  if up and (M.Wants("warn") or M.Wants("dot")) then on.SKILL_LINES_CHANGED = true end
  if herb and M.Wants("cult") and M.CultId() then on.SPELL_UPDATE_COOLDOWN = true end
  return on
end
M.CLEARS = { BAG_UPDATE_DELAYED = { "roomherb", "roomore", "roomnil", "picks", "claw" }, PLAYER_EQUIPMENT_CHANGED = { "claw" }, SKILL_LINES_CHANGED = { "skillherb", "skillore" } }
local function forget(ev) for _, k in ipairs(M.CLEARS[ev] or {}) do if M.know then M.know[k] = nil end end end
function M.Ears()
  local on = M.Hears()
  M.heard = M.heard or {}
  for ev in pairs(M.heard) do if not on[ev] then M.heard[ev] = nil pcall(M.ev.UnregisterEvent, M.ev, ev) end end
  for ev in pairs(on) do
    if not M.heard[ev] then
      M.heard[ev] = true
      forget(ev)                                             -- (nobody told us while we were deaf)
      pcall(M.ev.RegisterEvent, M.ev, ev)
    end
  end
end
function M.OnEvent(_, ev, a)
  if ev == "NAME_PLATE_UNIT_ADDED" then if M.Added(a) then M.Refresh() end return
  elseif ev == "NAME_PLATE_UNIT_REMOVED" then return M.Lost(a) end
  forget(ev)
  if ev == "SPELL_UPDATE_COOLDOWN" then return M.CultLook()
  elseif ev == "PLAYER_SOFT_INTERACT_CHANGED" then
    M.soft = ask(G("UnitGUID"), "softinteract")
    if next(M.near) then M.Refresh() M.NameSoon() end         -- (the game writes the name on this same event, after us: his picture of 26 Dec had it twice)
    return
  elseif ev == "ZONE_CHANGED_NEW_AREA" then return M.Check() end
  if M.main then write(M.main) end
  if ev ~= "SKILL_LINES_CHANGED" and M.Herbs(N.trip) then N.Dirty() end      -- (the page's line about the gloves)
end
--- Its line anew when its words changed; the next look when they will.
function M.CultLook()
  local m = M.main
  local words = M.Cult()
  if m and not m.fake and words ~= m.cultSays then write(m) end
  M.CultAgain()
end
function M.CultAgain()
  local C = G("C_Timer")
  if not (M.heard and M.heard.SPELL_UPDATE_COOLDOWN and M.main and C and C.After) then M.cultAt = nil return end
  local _, ready, wait = M.Cult()
  if ready then M.cultAt = nil return end
  local at = now() + (wait or 10)                            -- (not told, in a fight: asked again)
  if M.cultAt and M.cultAt > now() and M.cultAt <= at + 0.1 then return end
  M.cultAt = at
  C.After((wait or 10) + 0.05, function() if M.cultAt == at then M.cultAt = nil M.CultLook() end end)
end
local function unitOf(p)
  return plain(p.namePlateUnitToken) or plain(p.unitToken) or p.GetUnit and ask(p.GetUnit, p) or nil
end
local function scan()
  local C = G("C_NamePlate")
  local l = ask(C and C.GetNamePlates)
  for _, p in ipairs(type(l) == "table" and l or {}) do
    local u = type(p) == "table" and not (p.IsForbidden and ask(p.IsForbidden, p) ~= false) and unitOf(p)
    if type(u) == "string" then M.Added(u) end
  end
end
--- Something of the trip, the list or the switches changed (N.Dirty says so): is there anything to look for, and is it still the same?
function M.Check(again)
  if not (N.trip or N.list or M.live) then return end
  M.byZone = false
  for _, w in ipairs(N.list or {}) do local _, toks = Q.Clean(w) if Q.Trading(toks) then M.byZone = true end end
  M.zone = M.byZone and Q.Zone() or nil
  local was, ids = M.ids, wanted()
  local live = ids ~= nil
  local turned = live ~= M.live
  if turned then
    M.live, M.know = live, nil
    if live and not M.ev then
      M.ev, M.tick = CreateFrame("Frame"), CreateFrame("Frame")
      M.ev:SetScript("OnEvent", M.OnEvent)
      M.tick:Hide()
      M.tick:SetScript("OnUpdate", M.Step)
    end
    M.soft = live and ask(G("UnitGUID"), "softinteract") or nil
    M.Ears()
  end
  if turned or again then N.Eyes(N.trip and N.trip.kind == "node" or false) end
  if ids ~= was or turned then
    local gone = {}
    for _, m in pairs(M.near) do if not (ids and ids[m.id]) then gone[#gone + 1] = m end end
    for _, m in ipairs(gone) do leave(m, "fade") end
    if live then scan() end
    if not live then M.done, M.hold = {}, nil end
  end
  if M.ev then M.Refresh() end
end

---------------------------------------------------------------------------------------------------------------------------------
-- FOR A PICTURE: the reticle on any frame, with the words we give it (the studio; nothing real is asked or listened to)
---------------------------------------------------------------------------------------------------------------------------------
function M.Stage(at, facts, tight)
  M.base = BiSTheme.Deck and BiSTheme.Deck.Base and BiSTheme.Deck.Base() or 1
  local m = { unit = "stage", plate = at, p = 1, w = 1, amp = 0, tight = tight and 1 or 0, reach = tight, clock = M.BREATH / 2, f = table.remove(M.pool) or build(), fake = facts, n = 0 }
  local was = M.main
  M.staged = M.staged or {}
  M.staged[#M.staged + 1], M.main = m, m
  m.f:ClearAllPoints()
  m.f:SetPoint("CENTER", at, "CENTER", 0, 0)
  m.f:Show()
  write(m)
  m.amp = (m.fail or tight) and 0 or 1
  draw(m, 0)
  M.main = was
  return m
end
function M.Unstage()
  for _, m in ipairs(M.staged or {}) do drop(m) end
  M.staged = nil
end

---------------------------------------------------------------------------------------------------------------------------------
-- THE SWITCHES, in Nav's settings under their own heading
---------------------------------------------------------------------------------------------------------------------------------
M.PIECES = {
  { "on", "reticle", "Two brackets round the thing you came for, right where it stands. The purple ring flies up to it. Only what is on your list or your trip. Off: the ring stays on the ground." },
  { "breath", "breathing", "The brackets move slowly out and in, so that you cannot miss it. Off: the same, but still." },
  { "name", "name", "What it is, under the brackets. Never twice: not when the game writes it there already." },
  { "count", "count", "How many of it this trip gave you." },
  { "dot", "skill dot", "A dot in the game's own colours: orange, yellow, green, grey. Only where your skill and what it asks are both known." },
  { "warn", "warnings", "The brackets go grey and stand still when picking it will fail: your skill, full bags, no mining pick." },
  { "claw", "lotus claw", "Herbs in Mount Hyjal can give a Death Lotus, but only to gloves with the Lotus Claw enchant. The brackets go gold when yours are not on." },
  { "cult", "cultivation", "Cultivation gives a herb a twin. Whether it is ready, or how long until it is." },
}
do
  local opts = R:Get("nav").options
  for _, p in ipairs(M.PIECES) do
    local k = p[1]
    opts[#opts + 1] = { kind = "toggle", group = "Reticle", label = p[2], help = p[3],
      get = function(db) return not (db.marks and db.marks[k] == false) end, set = function(_, v) M.Set(k, v) end,
      when = k ~= "on" and function(db) return not (db.marks and db.marks.on == false) and (k ~= "cult" or M.CultId() ~= nil) end or nil }
  end
end
