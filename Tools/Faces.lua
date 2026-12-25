-- BiSTools / Tools / Faces.lua - WHOSE HEAD, FOR MESSAGES (NS.Faces, 23 Dec 2026; Arn: "real 3d faces" - small in a round frame since 24 Dec).
--
--   near you or in your group (in sight)   their own character: the game gives the body of a unit it can see (UnitTokenFromGUID).
--   anybody else                           a plain body of their race and sex. The game tells both from the GUID a whisper carries, never their
--                                          own hair or face. Forever cannot dress a body as a race (no SetCustomRace), so an innkeeper of that
--                                          race and sex stands in, by display number.
--   nobody knows                           no head: the letter, or the round picture of their class.
-- The kit draws them (Libs/BiSTheme/DeckFace.lua, a row's `face`). `/bist msg faces` = all sixteen stand-ins, to see that each one draws;
-- what drew is kept in the save (heads), so it can be read after a /reload.
-- LEAN: no event, no ticker. Asked while the page paints; a GUID is looked up once, the group at most every F.LOOK s.
local _, NS = ...
local M, St = NS.Messages, NS.Status
local F = { asked = {} }
NS.Faces = F
do -- (the round frame's rim, 24 Dec; painted once by hand: white, the kit gives it its colour. New file = a full restart of the game)
  local T = rawget(_G, "BiSTheme")
  if T and T.Deck and T.Deck.FACE then T.Deck.FACE.rim = "Interface\\AddOns\\BiSTools\\Media\\FaceRing" end
  if T and T.Deck then T.Deck.HOST = "BiSTools" end          -- (the phone lives here: no app of that name on it)
  -- the phone's round corners and its status signs (24 Dec, Arn: "no more jagged lines"; drawn by dev/phoneart.py)
  local A, P = T and T.Deck and T.Deck.ART, "Interface\\AddOns\\BiSTools\\Media\\Phone\\"
  if A then
    A.disc = { [8] = P .. "Disc16", [16] = P .. "Disc32", [32] = P .. "Disc64", [64] = P .. "Disc128" }
    A.sign = P .. "Sign"                                     -- (a family's apps in the bar at the foot: Families.lua FO.SIGN)
    A.wifi, A.bed, A.battery, A.link = P .. "Wifi", P .. "Bed", P .. "Battery", P .. "Link"
  end
end

F.LOOK, F.AGAIN = 5, 30      -- s: the group is walked again; somebody whose race nobody knew is asked again
-- (man, woman. Each race and sex read from the model data, not from memory: BiS Shell's Games/Probe3D.lua P.FOLK, 19 Oct 2026)
F.BODY = {
  Human = { 1291, 5444 }, Orc = { 5705, 5706 }, Dwarf = { 3434, 3066 }, NightElf = { 5440, 5439 },
  Scourge = { 5449, 8190 }, Tauren = { 5486, 5487 }, Gnome = { 7028, 7119 }, Troll = { 4072, 4358 },
}
-- Who leans so far forward that a turned head slides out of the round frame: these look straight ahead (24 Dec 2026, Arn's picture: a
-- troll's shoulder where his face should be). Read from the models' own portrait cameras: how far the head stands in front of the feet,
-- as a part of the picture, turned by D.FACE.side: these five 14 to 28%, the other eleven 8% at most.
F.AHEAD = { Orc2 = true, Scourge2 = true, Tauren2 = true, Tauren3 = true, Troll2 = true }
F.ORDER = { "Human", "Orc", "Dwarf", "NightElf", "Scourge", "Tauren", "Gnome", "Troll" }

local function plain(v) if v == nil or (issecretvalue and issecretvalue(v)) then return nil end return v end
local function G(n) return rawget(_G, n) end
local function ask(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a = pcall(fn, ...)
  if ok then return plain(a) end
end
local function now() return ask(G("GetTime")) or 0 end
local function player(guid) return type(guid) == "string" and guid:find("^Player%-") and guid or nil end

--- "Orc3" (race, sex: 2 a man, 3 a woman) from a GUID; nil = this client does not know them yet.
function F.Look(guid)
  if type(G("GetPlayerInfoByGUID")) ~= "function" then return nil end
  local ok, _, _, _, race, sex = pcall(G("GetPlayerInfoByGUID"), guid)
  if not ok then return nil end
  race, sex = plain(race), plain(sex)
  if F.BODY[race or ""] and (sex == 2 or sex == 3) then return race .. sex end
end
function F.Display(look)
  local race, sex = tostring(look or ""):match("^(%a+)([23])$")
  local b = F.BODY[race or ""]
  return b and b[tonumber(sex) - 1] or nil
end
--- key -> GUID of your group and your target: for somebody whose whispers are older than this.
function F.Group()
  local t = now()
  if F.near and t - F.nearAt < F.LOOK then return F.near end
  local out = {}
  local function look(u)
    local name = St.UnitName(u)
    if not name then return false end
    out[M.Key(name)] = player(ask(G("UnitGUID"), u))
    return true
  end
  if ask(G("UnitIsPlayer"), "target") then look("target") end
  local raid = ask(G("IsInRaid"))
  for i = 1, raid and 40 or 4 do if not look((raid and "raid" or "party") .. i) then break end end
  F.near, F.nearAt = out, t
  return out
end
function F.Guid(key, p)
  if p.tag then St.Of(key, p) return player(St.bn[key] and St.bn[key].guid) end      -- (whoever they play tonight: never kept)
  if player(p.guid) then return p.guid end
  local l = St.Lists()[key]
  p.guid = player(l and l.guid) or F.Group()[key]
  return p.guid
end
--- One person's `face` for a row; no unit and no display in it = the room for a head, and their picture in it. nil = switched off.
function F.Of(key, p)
  if M.DB().faces == false then return nil end
  local out = { key = key }
  if p.test then out.unit = "player" return out end        -- (the pretend friend wears your own)
  local guid = F.Guid(key, p)
  if not guid then return out end
  local unit = ask(G("UnitTokenFromGUID"), guid)
  if type(unit) == "string" and ask(G("UnitIsVisible"), unit) == true then out.unit = unit end
  local look = p.look
  if not look or p.tag then
    local was = F.asked[guid]
    if not was or not was.look and now() - was.at >= F.AGAIN then was = { at = now(), look = F.Look(guid) } F.asked[guid] = was end
    look = was.look
    if not p.tag then p.look = look end
  end
  out.display = F.Display(look)
  out.side = F.AHEAD[look or ""] and 0 or nil
  return out
end
--- The same for the head over a conversation: nil when there is nobody to draw.
function F.Top(key, p)
  local f = F.Of(key, p)
  return f and (f.unit or f.display) and f or nil
end

--- ALL SIXTEEN, one under the other (`/bist msg faces`): does each one draw on this client?
function F.Probe()
  local out = { { mark = "<", text = "Back", act = { word = "back", peek = true, fn = function() M.Open(nil) end } } }
  local D = BiSTheme and BiSTheme.Deck
  local db = M.DB()
  db.heads = db.heads or {}
  for _, race in ipairs(F.ORDER) do
    for sex = 2, 3 do
      local look = race .. sex
      local drew = D and D.FaceDrawn and D.FaceDrawn("probe" .. look)
      if drew ~= nil then db.heads[look] = drew end
      out[#out + 1] = { text = race, sub = sex == 2 and "man" or "woman", right = db.heads[look] == true and "drawn" or db.heads[look] == false and "NOTHING" or "", ink = db.heads[look] and "good" or "red",
        pic = "Interface\\Icons\\INV_Letter_15", face = { key = "probe" .. look, display = F.Display(look) }, act = { chip = false, peek = true, fn = function() end } }
    end
  end
  return out
end
