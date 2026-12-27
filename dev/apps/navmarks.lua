-- dev/apps/navmarks.lua - the reticle (Tools/NavMarks.lua, 26 Dec 2026): the shape at every moment of the flight (its middle open, the ring at one end, four
-- arms at the other), only what is on the list, the ring taking off and coming back, the snap, the pick, the warnings, the gloves, Cultivation, every switch
-- alone and all of them off, what we listen to, the client's settings given back, and the cost. The client here is strict: a plate of its own class, an
-- error for a setting in a fight, secrets that cannot be read, vertices only by number.
return function(H)
  local ok, NS, R, W = H.ok, H.NS, H.R, H.W
  local N, Q, Hud, M = NS.Nav, NS.NavFind, NS.NavHud, NS.NavMarks
  local Mo, Cost = BiSTheme.Motion, dofile("../_bisdev/dev/cost.lua")
  local E, p = _G, H.Page("nav").page
  local db, wasOn = N.DB(), R:Enabled("nav")
  R:SetEnabled("nav", true)

  -- THE SHAPE -------------------------------------------------------------------------------------------------------------------
  do
    -- the ring as NavHud lays it, at three distances and tilts (and turned nowhere: it is the same seen from any side)
    local worst, swap, back, joint = 1e9, 0, 0, 0
    local function inside(q)                                 -- (is the middle inside this piece?)
      local pts, pos, neg = { { q[1], q[2] }, { q[3], q[4] }, { q[7], q[8] }, { q[5], q[6] } }, 0, 0
      for i = 1, 4 do
        local a, b = pts[i], pts[i % 4 + 1]
        local c = a[1] * b[2] - a[2] * b[1]
        if c > 0 then pos = pos + 1 elseif c < 0 then neg = neg + 1 end
      end
      return pos == 4 or neg == 4
    end
    for _, look in ipairs({ { 11, 0.45, 20 }, { 25, 0.3, 15 }, { 6, 0.9, 28 } }) do
      local cp, sp, cut, k = math.cos(look[2]), math.sin(look[2]), {}, 1440
      for i = 1, Hud.SIDES do
        local a = 2 * math.pi * i / Hud.SIDES
        local x1, y1 = Hud.Show(look[1] + math.cos(a) * Hud.RING, math.sin(a) * Hud.RING, cp, sp, look[3])
        local x2, y2 = Hud.Show(look[1] + math.cos(a) * (Hud.RING - Hud.RIM), math.sin(a) * (Hud.RING - Hud.RIM), cp, sp, look[3])
        cut[i] = { x1 * k, y1 * k, x2 * k, y2 * k }
      end
      local hx, hy = Hud.Show(look[1], 0, cp, sp, look[3])
      hx, hy = hx * k, hy * k
      local cx, cy = hx + 60, hy + 140                       -- (the plant's plate: over the ring and a little beside it)
      for s = 0, 50 do
        local e = s / 50
        local mx, my = (hx - cx) * (1 - e), (hy - cy) * (1 - e)      -- (the middle on its way)
        for i = 1, Hud.SIDES do
          local q = { M.Mix(i, e, cut, cx, cy, M.GAP, M.TALL, M.LIP, M.THICK, 0) }
          for v = 1, 7, 2 do q[v], q[v + 1] = q[v] - mx, q[v + 1] - my worst = math.min(worst, math.sqrt(q[v] ^ 2 + q[v + 1] ^ 2)) end
          if inside(q) then back = back + 1 end
          if s == 0 then
            local a, b = M.Cuts(i)
            for v = 1, 4 do
              local at = v % 2 == 1 and hx or hy
              if math.abs(q[v] + at - cut[a][v]) > 1e-6 or math.abs(q[v + 4] + at - cut[b][v]) > 1e-6 then swap = swap + 1 end
            end
          end
        end
      end
    end
    ok(swap == 0, "at its start it is the ring, point by point", swap)
    local side = 0
    for i = 1, Hud.SIDES do                                  -- (each bracket is made of its own half of the ring: nothing crosses over)
      local a, b = M.Cuts(i)
      local mid, q = ((a % Hud.SIDES) + b) * math.pi / Hud.SIDES, { M.Piece(i, M.GAP, M.TALL, M.LIP, M.THICK, 0) }
      if math.sin(mid) * (q[1] + q[5]) <= 0 or math.cos(mid) * (q[2] + q[6]) < -1e-9 then side = side + 1 end
    end
    ok(side == 0, "a bracket comes from its own half, its upper part from the upper one", side)
    ok(back == 0 and worst > 5, "nothing in the middle at any moment of the flight", back .. " " .. worst)
    -- its end: two brackets, as six quads would draw them
    for k = 1, 2 do
      local function piece(j) return { M.Piece((k - 1) * M.EACH + j, M.GAP, M.TALL, M.LIP, M.THICK, 0) } end
      local function leg(j) return { M.Leg((k - 1) * 3 + j, M.GAP, M.TALL, M.LIP, M.THICK, 0) } end
      local lip, side, last = leg(1), leg(2), leg(3)
      for v = 1, 8 do if math.abs(piece(1)[v] - lip[v]) > 1e-9 or math.abs(piece(M.EACH)[v] - last[v]) > 1e-9 then joint = joint + 1 end end
      for v = 1, 4 do if math.abs(piece(2)[v] - side[v]) > 1e-9 or math.abs(piece(M.EACH - 1)[v + 4] - side[v + 4]) > 1e-9 then joint = joint + 1 end end
      for j = 2, M.EACH - 2 do for v = 1, 4 do if math.abs(piece(j)[v + 4] - piece(j + 1)[v]) > 1e-9 then joint = joint + 1 end end end
      ok((side[1] > 0) == (k == 1) and side[1] == side[5] and math.abs(side[2] + side[6]) < 1e-9 and math.abs(side[2] - side[6]) > 2 * M.GAP, "bracket " .. k .. " stands upright on its side, taller than they are apart")
    end
    ok(joint == 0, "at its end the pieces are the two brackets, without a gap", joint)
    -- what stands between them is free: as wide as the plant is on the screen, up to the most they move
    for _, p in ipairs({ { 10, 1 }, { 26, 1.45 }, { 60, 1.45 }, { 110, 1.45 }, { 40, 0.8 } }) do
      ok((M.GAP - M.TIGHT + M.Room(p[1], p[2]) - M.THICK / 2) * p[2] >= p[1] + M.CLEAR * p[2] - 1e-6, "snapped in they still leave the plant free", p[1] .. " at " .. p[2])
    end
    ok(M.Room(5, 1) == 0 and M.Room(9999, 1) == M.ROOM and M.Room(nil, 1) == 0, "a small one: as they are; a huge one: no farther than that")
    -- the breath: open at every moment, one breath in 1.4 s, snapped in = closer but open
    local lo, hi = 1e9, 0
    for i = 0, 280 do for _, tight in ipairs({ 0, 0.5, 1 }) do lo = math.min(lo, M.GapAt(i / 100, 1, tight)) hi = math.max(hi, M.GapAt(i / 100, 1, tight)) end end
    ok(lo >= 12 and hi == M.GAP + M.AMP and M.GapAt(0, 1, 0) == M.GAP and math.abs(M.GapAt(M.BREATH, 1, 0) - M.GAP) < 1e-9, "a breath: out and in, the middle open", lo .. " " .. hi)
    ok(M.GapAt(0.7, 0, 0) == M.GAP and M.GapAt(0.7, 0, 1) == M.GAP - M.TIGHT, "still = no breath; snapped = closer")
  end

  -- THE CLIENT ------------------------------------------------------------------------------------------------------------------
  local names = { "GetLibQuestieDB", "CreateVector2D", "C_Map", "C_TaxiMap", "UnitPosition", "UnitFactionGroup", "GetPlayerFacing", "GetServerTime", "UnitGUID", "C_Item", "C_CVar", "IsMounted",
    "GetUnitSpeed", "InCombatLockdown", "PathlabAPI", "C_Navigation", "C_SuperTrack", "UiMapPoint", "GetCameraZoom", "IsMouselooking", "UnitClass", "issecretvalue", "debugprofilestop", "UIParent",
    "C_NamePlate", "UnitIsInInteractRange", "GetProfessions", "GetProfessionInfo", "C_Container", "GetInventoryItemLink", "IsPlayerSpell", "C_Spell", "C_SpellBook", "PM_Settings", "CreateFrame", "IsMouseButtonDown" }
  local keep, keepList = {}, { hud = db.hud, arrows = db.arrows, marks = db.marks }
  for _, n in ipairs(names) do keep[n] = rawget(E, n) end
  db.skip, db.lately, db.hud, db.arrows, db.marks, db.cv = {}, {}, false, false, nil, nil
  local SECRET = setmetatable({}, { __eq = function() error("secret") end, __lt = function() error("secret") end, __tostring = function() error("secret") end })
  E.issecretvalue = function(v) return rawequal(v, SECRET) end
  local ZONE = { [1423] = { "Eastern Plaguelands", 0, 0, 0 }, [2482] = { "Mount Hyjal", 0, 9000, 0 } }
  local AREA = { [139] = "Eastern Plaguelands", [616] = "Mount Hyjal" }
  local vec = {} vec.__index = vec
  function vec:GetXY() return self.x, self.y end
  local function V(x, y) return setmetatable({ x = x, y = y }, vec) end
  E.CreateVector2D = V
  local me, here = { n = -500, w = -500, face = 0 }, 1423
  E.C_Map = {
    GetWorldPosFromMapPos = function(m, v) local z = ZONE[m] if not z then return nil end return z[2], V(z[3] - v.y * 1000, z[4] - v.x * 1000) end,
    GetMapInfo = function(m) return ZONE[m] and { name = ZONE[m][1], mapID = m, mapType = 3 } or nil end,
    GetAreaInfo = function(a) return AREA[a] end,
    GetMapChildrenInfo = function(top) if top ~= 947 then return nil end local o = {} for id, z in pairs(ZONE) do o[#o + 1] = { mapID = id, name = z[1], mapType = 3 } end return o end,
    GetBestMapForUnit = function(u) if u ~= "player" then error("who") end return here end,
    CanSetUserWaypointOnMap = function() return true end, SetUserWaypoint = function() end, GetUserWaypoint = function() end, ClearUserWaypoint = function() end,
  }
  E.UiMapPoint = { CreateFromCoordinates = function(m, x, y) return { uiMapID = m, position = V(x, y) } end }
  E.C_SuperTrack, E.C_TaxiMap, E.PathlabAPI = { SetSuperTrackedUserWaypoint = function() end }, {}, nil
  E.UnitPosition = function() return me.n, me.w, 0, 0 end
  E.GetPlayerFacing = function() return me.face end
  E.UnitFactionGroup = function() return "Horde", "Horde" end
  E.UnitClass = function() return "Shaman", "SHAMAN", 7 end
  E.GetServerTime = function() return 2000000 + math.floor(W.now) end
  E.InCombatLockdown = function() return W.combat end
  E.IsMounted, E.GetUnitSpeed = function() return false end, function() return 0 end
  E.IsMouselooking, E.IsMouseButtonDown = function() return false end, function() return false end
  local ms = 0
  E.debugprofilestop = function() ms = ms + 0.02 return ms end
  local bags, stack, free = {}, 20, 10
  E.C_Item = setmetatable({ GetItemCount = function(id) if type(id) ~= "number" then error("an item") end return bags[id] or 0 end, GetItemMaxStackSizeByID = function(id) return id and stack end }, { __index = keep.C_Item })
  local links = {}
  E.C_Container = { GetContainerNumFreeSlots = function(b) if type(b) ~= "number" then error("a bag") end if b == 0 then return free, 0 elseif b == 4 then return bags.herbbag or 0, 32 end return 0, 0 end,
    GetContainerNumSlots = function(b) return b == 0 and 4 or 0 end, GetContainerItemLink = function(b, s) if b == 0 then return links[s] end end }
  local gloves
  E.GetInventoryItemLink = function(u, s) if u ~= "player" or s ~= 10 then error("the hands") end return gloves end
  local trades = { [182] = 300, [186] = 300 }
  E.GetProfessions = function() return 1, 2 end
  E.GetProfessionInfo = function(i) local line = i == 1 and 182 or 186 return "a trade", 1, trades[line], 300, 0, 0, trades[line] and line or nil, 0 end
  local DEFAULTS = { SoftTargetInteract = "1", SoftTargetInteractArc = "0", SoftTargetIconGameObject = "0", SoftTargetInteractRange = "10" }
  local cv, writes = {}, 0
  local function fresh() for k, v in pairs(DEFAULTS) do cv[k] = v end end
  fresh()
  E.C_CVar = { GetCVar = function(k) return cv[k] end, SetCVar = function(k, v) if W.combat then error("a fight") end if cv[k] == nil then error("no such setting") end writes = writes + 1 cv[k] = tostring(v) return true end }
  E.PM_Settings = nil
  -- the plates: only for units that have one; one we may not touch answers nothing but that
  local plates, guids, soft, near = {}, {}, nil, {}
  E.UnitGUID = function(u) if u == "softinteract" then return soft end if u == "player" then return "Player-1-1" end return guids[u] end
  E.UnitIsInInteractRange = function(u) if type(u) ~= "string" then error("a unit") end return near[u] or false end
  E.C_NamePlate = { GetNamePlateForUnit = function(u) return plates[u] end, GetNamePlates = function() local o = {} for _, x in pairs(plates) do o[#o + 1] = x end return o end }
  local knows, cool = {}, { startTime = 0, duration = 0, isEnabled = true, modRate = 1 }
  E.IsPlayerSpell = function(id) if type(id) ~= "number" then error("a spell") end return knows[id] or false end
  E.C_Spell = setmetatable({ GetSpellCooldown = function(id) if not knows[id] then return nil end return cool end }, { __index = keep.C_Spell })
  -- the screen
  local sw, sh = 1720, 720
  local offs = 0
  local function strict(t)
    t.SetVertexOffset = function(self, i, x, y) if type(i) ~= "number" or i < 1 or i > 4 or type(x) ~= "number" or type(y) ~= "number" or x ~= x or y ~= y then error("SetVertexOffset") end
      offs = offs + 1 self.at = self.at or {} self.at[i] = { x, y } end
    return t
  end
  local realFrame = keep.CreateFrame
  E.CreateFrame = function(...)
    local f = realFrame(...)
    local was = f.CreateTexture
    f.CreateTexture = function(...) return strict(was(...)) end
    return f
  end
  E.UIParent = realFrame("Frame")
  UIParent.GetWidth, UIParent.GetHeight, UIParent.GetEffectiveScale = function() return sw end, function() return sh end, function() return 1 end
  E.GetCameraZoom = function() return 20 end
  local pin = {}
  E.C_Navigation = { HasValidScreenPosition = function() return true end, WasClampedToScreen = function() return false end,
    GetFrame = function() return { GetCenter = function() return pin.x, pin.y end, GetEffectiveScale = function() return 1 end } end }
  local TILT = 0.4
  local function place(n, w)                                 -- (where a place on the ground is on the screen)
    local rel, flat = math.atan2(w - me.w, n - me.n) - me.face, math.sqrt((n - me.n) ^ 2 + (w - me.w) ^ 2)
    local x, y = Hud.Show(flat * math.cos(rel), -flat * math.sin(rel), math.cos(TILT), math.sin(TILT), 20)
    return sw / 2 + (x or 0) * sh, sh / 2 + (y or 0) * sh
  end

  -- THE BOOK
  local ob = { [176584] = { name = "Dreamfoil", spawns = { [139] = { { 50, 47 }, { 50, 40 }, { 60, 40 } } } }, [176583] = { name = "Golden Sansam", spawns = { [139] = { { 50, 46 }, { 20, 30 } } } },
    [566786] = { name = "Demonsage", spawns = { [616] = { { 50, 47 }, { 50, 30 } } } }, [175404] = { name = "Rich Thorium Vein", spawns = { [139] = { { 50, 47 } }, [616] = { { 50, 47 } } } },
    [176213] = { name = "Blood of Heroes", spawns = { [139] = { { 50, 47 } } } }, [1617] = { name = "Silverleaf", spawns = { [139] = { { 80, 80 } } } } }
  local BOOK = { Item = { [13463] = { name = "Dreamfoil", objectDrops = { 176584 } }, [13464] = { name = "Golden Sansam", objectDrops = { 176583 } }, [10620] = { name = "Thorium Ore", objectDrops = { 175404 } },
      [13500] = { name = "Blood of Heroes", objectDrops = { 176213 } }, [765] = { name = "Silverleaf", objectDrops = { 1617 } }, [274000] = { name = "Demonsage", objectDrops = { 566786 } } }, Npc = {}, Object = ob }
  local lib = {}
  for t, d in pairs(BOOK) do
    local ids = {} for id in pairs(d) do ids[#ids + 1] = id end table.sort(ids)
    lib[t] = { Get = function(id, f) return d[id] and d[id][f] end, GetAllIds = function() return ids end }
  end
  E.GetLibQuestieDB = function() return lib end
  Q.lib, Q.book, Q.zones, Q.zoneBy, Q.areas, Q.rects, Q.towns, Q.jobs = nil, nil, nil, nil, nil, nil, nil, {}
  N.list, N.words, N.found, N.looked, N.said = nil, nil, nil, {}, nil
  Q.Start() while Q.reading do Q.reader:GetScript("OnUpdate")(Q.reader, 0.01) end
  ok(Q.Ready() and not N.trip and not M.live, "(names read, nothing wanted)")

  -- helpers
  local born = 0
  local function tick(f, el) if f and f:IsShown() and f:GetScript("OnUpdate") then f:GetScript("OnUpdate")(f, el) end end
  local function pinAt() local g = N.trip and N.trip.at if g then pin.x, pin.y = place(g.n, g.w) end end
  local function frame(el) el = el or 0.016 W.now = W.now + el pinAt() if Hud.on then tick(Hud.frame, el) end tick(M.tick, el) end
  local function run(s) for _ = 1, math.ceil(s / 0.016) do frame() end end
  local function fire(ev, a) if M.ev and M.ev.events[ev] then M.OnEvent(M.ev, ev, a) return true end return false end
  --- A plate comes: an object (its number) at a spot of the ground, or straight on the screen.
  local function plate(u, id, n, w, o)
    o = o or {}
    born = born + 1
    guids[u] = o.guid or ("GameObject-0-4000-0-1-%d-%05d"):format(id, born)
    local x, y = place(n or me.n + 25, w or me.w)
    local f = realFrame("Frame")
    f.namePlateUnitToken = u
    f.GetCenter = function() if o.blind then return SECRET, SECRET end return x, y + 30 end
    f.GetEffectiveScale = function() return 1 end
    f.IsForbidden = function() return o.forbidden or false end
    f.GetRegions, f.GetChildren = function() return unpack(f.regions or {}) end, function() return unpack(f.kids or {}) end
    if o.forbidden then f.GetCenter = function() error("forbidden") end f.GetRegions = f.GetCenter end
    if o.dress then o.dress(f) end
    plates[u] = f
    fire("NAME_PLATE_UNIT_ADDED", u)
    return f
  end
  local function gone(u) fire("NAME_PLATE_UNIT_REMOVED", u) plates[u], guids[u], near[u] = nil, nil, nil end
  local function clean() for u in pairs(plates) do gone(u) end N.Stop(nil, true) N.list, N.words, N.found, soft = nil, nil, nil, nil N.looked = {} M.Check() if M.tick then run(2) end end
  local function thing(w) local t = Q.Things(w)[1] ok(t and t.title, "(" .. w .. " is in the book)") return t end
  local function text(i) local m = M.main local fs = m and m.f.words.text[i] return fs and fs:IsShown() and fs:GetText() or "" end
  local function shown(l) local n = 0 for _, t in ipairs(l) do if t:IsShown() then n = n + 1 end end return n end
  local dream, sansam, thorium = thing("dreamfoil"), thing("golden sansam"), thing("thorium ore")
  local function there(t) me.n, me.w = t.spots[1].n - 25, t.spots[1].w end

  -- NOTHING WANTED = NOTHING ------------------------------------------------------------------------------------------------------
  M.Check() ok(not M.ev or next(M.heard) == nil, "an empty list and no trip: not one event")
  plate("nameplate1", 176584) ok(next(M.near) == nil and writes == 0 and cv.SoftTargetInteractRange == "10", "and not one setting of the client's touched")
  gone("nameplate1")

  -- THE LIST, OFF A TRIP ----------------------------------------------------------------------------------------------------------
  N.Add("Dreamfoil")
  ok(M.live and M.ev.events.NAME_PLATE_UNIT_ADDED and cv.SoftTargetInteract == "3" and cv.SoftTargetIconGameObject == "1" and cv.SoftTargetInteractRange == "30", "one thing on the list: it looks, without a trip")
  ok(db.cv.SoftTargetInteractRange == "10" and db.cv.SoftTargetIconGameObject == "0", "what was there is kept")
  plate("nameplate1", 1617) ok(next(M.near) == nil, "a herb that is not on it: no mark")
  plate("nameplate2", 176584) ok(M.near.nameplate2 and M.main == M.near.nameplate2 and M.tick:IsShown(), "the one that is: marked")
  local m = M.main
  ok(m.f.alpha ~= 0 and m.f.ink[1]:IsShown() and not m.fly and m.p == 0, "not navigating: no ring to come from")
  frame() local far1 = m.sig[1] run(0.4) ok(m.p == 1 and m.sig[1] < far1 and m.f.ink[1].alpha == 1, "the brackets come in from outside", far1 .. " " .. m.sig[1])
  ok(text(1) == "Dreamfoil" and m.f.words.alpha == 1, "its name under it", text(1))
  -- it breathes
  local a, b = 1e9, 0 for _ = 1, 100 do frame() a, b = math.min(a, m.sig[1]), math.max(b, m.sig[1]) end
  ok(b - a > 0.95 * M.AMP * m.scale and a >= M.GAP * m.scale - 0.01, "it breathes", b - a)
  ok(M.share == 0, "and the ground's ring has nothing to do with it", M.share)
  -- a second: smaller, quieter, no words; the client names it: that is the one
  plate("nameplate3", 176584, me.n + 12, me.w + 8) run(0.5)
  local q = M.near.nameplate3
  ok(q and M.main == m and math.abs(q.scale - M.base * M.QUIET) < 1e-9 and q.f.ink[1].alpha == M.FAINT and not q.f.words.text[1]:IsShown() and q.amp == 0, "another near: smaller, fainter, still, without words")
  soft = guids.nameplate3 fire("PLAYER_SOFT_INTERACT_CHANGED") run(0.5) ok(M.main == q and q.scale > m.scale and text(1) == "", "the client names that one: they change places, and it says the name itself", text(1))
  gone("nameplate3") soft = nil run(0.6) ok(M.main == m and #M.going == 0 and #M.pool == 1, "it goes: the other again")
  -- its colours, its corners
  ok(m.inkOf == "accent" and shown(m.f.ink) == 6 and shown(m.f.rim) == 6, "Nav's own colour, two brackets and their dark rims")
  local right = 0 for k = 1, 6 do local at = m.f.ink[k].at right = right + (((at[2][1] - at[1][1]) * (at[4][2] - at[1][2]) - (at[2][2] - at[1][2]) * (at[4][1] - at[1][1])) > 0 and 1 or 0) end
  ok(right == 6, "no piece is laid inside out", right)
  -- off the list: all of it goes, the settings are mine again
  N.Clear() run(1) ok(not M.live and next(M.near) == nil and next(M.heard) == nil and not M.tick:IsShown() and #M.going == 0, "off the list: nothing left that runs")
  ok(cv.SoftTargetInteract == "1" and cv.SoftTargetInteractArc == "0" and cv.SoftTargetIconGameObject == "0" and cv.SoftTargetInteractRange == "10" and not db.cv, "and the client's settings are mine again")
  -- plates that were up before
  N.Add("Dreamfoil") ok(M.near.nameplate2 and not M.near.nameplate1, "put on the list while it is in sight: marked at once") clean()
  -- a trade's word
  here = 1423 N.Add("herbs") ok(M.live and M.ids[176584] and M.ids[1617] and not M.ids[175404] and M.ev.events.ZONE_CHANGED_NEW_AREA, "'herbs' on the list: the herbs of this zone, no ore") clean()

  -- PLATES WE CANNOT HAVE ---------------------------------------------------------------------------------------------------------
  N.Add("Dreamfoil")
  plate("nameplate1", 176584, nil, nil, { forbidden = true }) ok(next(M.near) == nil, "a plate we may not touch: left alone") gone("nameplate1")
  plate("nameplate1", 176584, nil, nil, { guid = SECRET }) ok(next(M.near) == nil, "a GUID we may not read: no mark, no error") gone("nameplate1")
  plate("nameplate1", 176584, nil, nil, { guid = "Creature-0-4000-0-1-176584-00001" }) ok(next(M.near) == nil, "a creature with the same number: no") gone("nameplate1")
  clean()

  -- ON A TRIP: THE RING TAKES OFF ---------------------------------------------------------------------------------------------------
  db.hud = true
  there(dream) N.Go(dream) pinAt() frame() frame()
  local hf = Hud.frame
  for _, l in ipairs({ hf.ring, hf.lane, hf.chev }) do for _, t in ipairs(l) do strict(t) end end
  hf.drawn = nil frame()
  ok(Hud.on and hf.ring:IsShown() and hf.ring.up and hf.lane[1]:IsShown() and hf.word:IsShown(), "a trip: the ring and the lane on the ground")
  local g = N.trip.at
  plate("nameplate1", 176584, g.n, g.w)
  m = M.main
  ok(m and m.fly and shown(m.f.ink) == Hud.SIDES, "the plate comes: the ring's pieces are the reticle's")
  local miss = 0
  for i = 1, Hud.SIDES do
    local c1, c2 = M.Cuts(i)
    c1, c2 = hf.ring.cut[c1], hf.ring.cut[c2]
    local at = m.f.ink[i].at
    if math.abs(at[2][1] + m.x - c1[1]) > 0.01 or math.abs(at[1][1] + m.x - c2[1]) > 0.01 or math.abs(at[2][2] + m.y - c1[2]) > 0.01 then miss = miss + 1 end
  end
  ok(miss == 0 and hf.ring:IsShown(), "drawn in the same moment, over the ring, exactly where it lies", miss)
  local function light() local x = 0 for _, l in ipairs(hf.lane) do if l:IsShown() then x = x + l.alpha end end return x end
  local holes, bright, wasE, late = 0, light(), 0, 0
  for _ = 1, 30 do
    frame()
    if not (shown(m.f.ink) >= 4 or hf.ring:IsShown()) then holes = holes + 1 end
    if (m.e or 0) < wasE - 1e-9 then holes = holes + 100 end
    wasE = m.e
    if M.share > 0.3 and M.share < 1 then late = late + 1 if light() > bright * (1.25 - M.share) then holes = holes + 10000 end end
  end
  ok(holes == 0 and late > 5, "never a frame with neither, it never turns back, and the lane fades with it", holes)
  ok(M.share == 1 and not m.fly and shown(m.f.ink) == 6 and not hf.ring:IsShown() and not hf.word:IsShown(), "after a third of a second: two brackets, the ground is clear")
  ok(bright > 0 and shown(hf.lane) == 0, "the lane is gone from under it", bright)
  run(0.3) ok(text(1) == "Dreamfoil" and m.scale == M.base and m.amp == 1, "it breathes, its name under it")
  -- the plate goes (a turn of the camera): the same backwards; and back in the air
  local guid1 = guids.nameplate1
  gone("nameplate1") ok(M.back == m and m.way == "ring", "the plate goes: back to the ground") frame()
  for _ = 1, 8 do frame() end
  ok(M.share > 0 and M.share < 1 and shown(m.f.ink) == Hud.SIDES and not hf.ring:IsShown(), "on its way", M.share)
  local e0 = m.e
  plate("nameplate1", 176584, g.n, g.w, { guid = guid1 }) ok(M.main == m and not M.back, "seen again on its way down: it turns in the air") frame()
  ok(m.e > e0 and m.e < e0 + 0.3, "from where it was, not from the start", e0 .. " " .. m.e) run(0.6) ok(M.share == 1, "and up")
  gone("nameplate1") holes = 0
  for _ = 1, 30 do frame() if not (m.f and shown(m.f.ink) >= 4 and m.f:IsShown() or hf.ring:IsShown()) then holes = holes + 1 end end
  ok(holes == 0 and M.share == 0 and hf.ring:IsShown() and shown(hf.ring) == Hud.SIDES and hf.lane[1]:IsShown() and hf.word:IsShown() and #M.going == 0, "down: the ring lies there again, with its lane", holes)
  -- a plate whose place nobody tells: the ring shrinks while the arms close in
  plate("nameplate1", 176584, g.n, g.w, { blind = true }) m = M.main ok(m and not m.fly, "a plate's place is hidden: nothing can travel")
  local wide = hf.ring[4].at[2][1] for _ = 1, 8 do frame() end
  ok(M.how == "cross" and M.share > 0.2 and M.share < 0.9 and hf.ring:IsShown() and hf.ring[4].at[2][1] < wide and m.f.ink[1]:IsShown() and m.sig, "they change over: the ring shrinks, the arms come in", M.share)
  run(0.6) ok(M.share == 1 and not hf.ring:IsShown() and m.f.ink[1].alpha == 1, "and it is the reticle all the same")
  gone("nameplate1") run(0.6) ok(M.share == 0 and hf.ring:IsShown() and #M.going == 0, "and back again")

  -- THE TWO MOMENTS ---------------------------------------------------------------------------------------------------------------
  plate("nameplate1", 176584, g.n, g.w) run(1) m = M.main
  near.nameplate1 = true run(0.4) ok(m.reach and m.tight == 1 and m.amp == 0 and math.abs(m.sig[1] - (M.GAP - M.TIGHT) * m.scale) < 0.01, "you can pick it: they snap in and hold", m.sig[1])
  local held = offs run(0.5) ok(offs == held, "and nothing is drawn again while they hold", offs - held)
  near.nameplate1 = nil run(0.5) ok(not m.reach and m.amp == 1 and m.tight == 0, "too far again: it breathes")
  soft = guids.nameplate1 near.softinteract = true fire("PLAYER_SOFT_INTERACT_CHANGED") run(0.3) ok(m.reach, "or the client says it of the one it names")
  near.softinteract, soft = nil, nil fire("PLAYER_SOFT_INTERACT_CHANGED")
  E.UnitIsInInteractRange = function() return SECRET end run(0.3) ok(not m.reach, "the client will not say: it just breathes")
  E.UnitIsInInteractRange = function(u) return near[u] or false end
  -- named by the client: Nav's own colour for "here it is"
  soft = guids.nameplate1 N.OnEvent(N.ev, "PLAYER_SOFT_INTERACT_CHANGED") ok(N.trip.state == "seen" and m.inkOf == "good" and M.main == m, "the client names it: the colour the ring has then", m.inkOf)
  -- picked
  bags[13463] = 1 N.Bags() ok(N.trip.state == "got" and m.way == "pick" and M.hold and next(M.near) == nil, "picked: they let go of it")
  local out1 = m.sig[1] for _ = 1, 8 do frame() end ok(m.sig[1] > out1 + 10 and m.f.ink[1].alpha < 1 and not hf.ring:IsShown(), "they fly off; no ring comes back to a place that is done")
  gone("nameplate1") soft = nil run(0.6) ok(#M.going == 0 and M.share == 1, "gone")
  while N.trip.state == "got" do N.Tick() frame(0.1) end
  run(0.5) ok(N.trip.state == "go" and M.share == 0 and hf.lane[1]:IsShown(), "and the lane comes in for the next one", N.trip.state .. " " .. M.share)
  g = N.trip.at me.n, me.w = g.n - 25, g.w plate("nameplate1", 176584, g.n, g.w) run(1) ok(text(1):find("^Dreamfoil") and text(1):find("1 picked"), "the next: how many so far", text(1))
  -- the same one is not marked again; and one that vanishes while you stand at it was picked
  near.nameplate1 = true run(0.3) local was = guids.nameplate1 m = M.main gone("nameplate1") ok(m.way == "ring" and not M.done[was], "gone while you could pick it: ridden past, or picked? Nobody knows yet", m.way) run(0.1)
  plate("nameplate1", 176584, g.n, g.w, { guid = was }) ok(M.main and M.main.guid == was and M.last == nil, "back a moment later (PLAY, 26 Dec: he rode past, and it was not marked for two minutes): marked again") near.nameplate1 = true run(1)
  m = M.main ok(m.reach, "at it") gone("nameplate1") run(0.1) bags[13463] = 2 N.Bags() ok(N.trip.state == "got" and m.way == "pick" and M.back == nil and M.hold and M.done[was], "its plate goes first, then it is in the bags: picked all the same") run(0.8)
  ok(#M.going == 0 and M.last == nil, "and gone")
  plate("nameplate1", 176584, g.n, g.w, { guid = was }) ok(next(M.near) == nil, "its plate comes once more: it is done") gone("nameplate1") bags = {} clean()
  there(dream) N.Go(dream) g = N.trip.at me.n, me.w = g.n - 25, g.w plate("nameplate1", 176584, g.n, g.w) run(0.5) near.nameplate1 = true run(0.3) was = guids.nameplate1 m = M.main gone("nameplate1") run(M.LATE + 0.2)
  bags[13463] = 1 N.Bags() ok(not M.done[was], "in the bags long after you left one: not that one") bags = {} clean()

  -- IT STANDS ON THE PLANT (26 Dec, his pictures: it hung over it, higher the closer the camera) ------------------------------------
  do
    local kz, kon, ktilt, kzoom, kflat, km = rawget(E, "GetCameraZoom"), Hud.on, Hud.tilt, Hud.zoom, Hud.flat, M.zoom
    local z = 0
    E.GetCameraZoom = function() return z end
    N.Add("Dreamfoil") plate("nameplate1", 176584) local m = M.main or M.near.nameplate1
    local at, sets, put = nil, 0, m.f.SetPoint
    function m.f.SetPoint(s, ...) at, sets = { ... }, sets + 1 return put(s, ...) end
    local function low() return at and at[1] == "CENTER" and at[3] == "CENTER" and at[2] == m.plate and at[4] == 0 and -at[5] end
    z = 1
    run(0.3) local near = low() z = 20 run(0.3) local far = low()
    local foot = M.Foot(m.plate)
    ok(near and far and near - foot > 3 * (far - foot) and far - foot > 5 and m.drop == far and sets < 5, "hung under its plate, less the farther the camera is", tostring(near) .. " " .. tostring(far))
    -- the plate stands with its foot there: half of it more, on the screen, however far off (his pictures of the evening)
    local h, es, us = m.plate.GetHeight, m.plate.GetEffectiveScale, UIParent.GetEffectiveScale
    m.plate.GetHeight, m.plate.GetEffectiveScale, UIParent.GetEffectiveScale = function() return 50 end, function() return 1 end, function() return 1 end ok(M.Foot(m.plate) == 25, "half a plate") m.foot = nil local d25 = M.Drop(m)
    UIParent.GetEffectiveScale = function() return 2 end ok(M.Foot(m.plate) == 12.5, "in the screen's points") UIParent.GetEffectiveScale = us
    m.plate.GetHeight = function() return 30 end m.foot = nil UIParent.GetEffectiveScale = function() return 1 end ok(math.abs(d25 - M.Drop(m) - 10) < 1e-6, "and the mark goes down by it") UIParent.GetEffectiveScale = us
    m.plate.GetHeight = function() return 900 end ok(M.Foot(m.plate) == M.HIGH, "a giant one: no farther than that")
    m.plate.GetHeight = function() return SECRET end ok(M.Foot(m.plate) == M.FOOT and M.Foot(nil) == M.FOOT, "not told: what his own were")
    m.plate.GetHeight, m.plate.GetEffectiveScale, m.foot = h, es, nil
    -- as far apart as it is big: the camera at it, wide; far off, as they are; the words stay under them
    z = 0 run(0.5) local wide, low1, tall1 = m.room, m.f.low, m.sig[2]
    local wp, down = m.f.words.SetPoint, nil function m.f.words.SetPoint(s, ...) down = select(5, ...) return wp(s, ...) end
    z = 30 run(0.5)
    ok(wide > 20 and m.room < 5 and m.sig[2] < (M.TALL + 5) * m.scale + 0.01 and low1 == wide * m.scale and m.f.low == m.room * m.scale, "they stand round it, near and far", wide .. " " .. m.room)
    ok(math.abs(tall1 - (M.TALL + wide) * m.scale) < 0.01, "and as much taller", tall1) ok(down == -m.f.low and down > -low1, "the words come up again with them", tostring(down)) m.f.words.SetPoint = wp
    local _, herb = M.Drop(m) local was = m.id m.id, m.big = 175404, nil local _, ore = M.Drop(m) m.id, m.big = was, nil ok(math.abs(ore / herb - M.BIG.ore / M.BIG.herb) < 1e-6, "a vein is wider than a plant", ore / herb)
    Hud.on = true
    local tall = UIParent:GetHeight()
    local function at(tilt, zoom, flat, reach) Hud.tilt, Hud.zoom, Hud.flat, m.reach = tilt, zoom, flat, reach return (M.Drop(m) - M.Foot(m.plate)) / tall end
    -- his own pictures, seen out of his eyes: how far under the mark the flowers were (of the screen's height)
    for _, p in ipairs({ { 0.42, 4.3, 0.167 }, { 0.43, 4.65, 0.145 }, { 0.42, 6.2, 0.104 }, { 0.96, 1.5, 0.356 } }) do
      local d = at(p[1], 0, p[2]) ok(math.abs(d - p[3]) < 0.05, "as far as in his picture", d .. " for " .. p[3])
    end
    ok(at(0.3, 15, 4) < at(0.3, 0, 4) / 3, "the camera far behind: less") ok(at(0.4, 0, 12, true) == at(0.4, 0, 5), "in reach = near, whatever the list says")
    ok(at(0.4, 0, 0, false) == at(0.4, 0, 5) and at(0.4, 0, 900) > 0 and at(0.4, 0, 900) < 0.05, "out of reach = not at my feet; and never past the client's own range")
    local worst, least = 0, 1 for tilt = -1.5, 1.5, 0.1 do for z = 0, 30, 3 do for f = 0, 30, 1.5 do local d = at(tilt, z, f) worst, least = math.max(worst, d), math.min(least, d) if d ~= d then worst = 9 end end end end
    ok(least >= 0 and worst <= M.LOW, "whatever the camera does it is never thrown off the screen", least .. " " .. worst)
    m.reach = nil
    m.f.SetPoint = put
    Hud.on, Hud.tilt, Hud.zoom, Hud.flat, M.zoom = kon, ktilt, kzoom, kflat, km E.GetCameraZoom = kz gone("nameplate1") clean()
  end
  -- NO TRADE FOR IT AT ALL (he walks to herbs and is no herbalist) -------------------------------------------------------------------
  do
    local ki, kp = E.GetProfessionInfo, E.GetProfessions
    E.GetProfessionInfo = function(i) return "a trade", 1, 150, 300, 0, 0, i == 1 and 333 or 165, 0 end M.know = nil
    N.Add("Dreamfoil") plate("nameplate1", 176584) run(0.5) local m = M.main
    ok(text(2) == "you have no Herbalism" and m.inkOf ~= "dim" and m.amp > 0 and M.Facts(m).dot == nil, "no herbalist: said, and it stays lit, you looked for it", text(2))
    M.Set("warn", false) M.know = nil M.Refresh() ok(text(2) == "", "warnings off: not said") M.Set("warn", true)
    E.GetProfessions = function() end M.know = nil M.Refresh() ok(text(2) == "" and Q.Lacks(182) == nil, "no trade to be read: may be a slow client, nothing said")
    E.GetProfessions = kp E.GetProfessionInfo = function() return SECRET, 1, SECRET, 1, 0, 0, SECRET, 0 end M.know = nil M.Refresh() ok(text(2) == "" and Q.Lacks(182) == nil, "not told: nothing said")
    E.GetProfessionInfo = ki M.know = nil M.Refresh() ok(text(2) == "" and Q.Lacks(182) == false and Q.Lacks(333) == true, "a herbalist: nothing to say") gone("nameplate1") clean()
  end
  -- NEVER THE NAME TWICE ------------------------------------------------------------------------------------------------------------
  N.Add("Dreamfoil")
  local function line(words, vis) return { GetText = function() return words end, IsShown = function() return vis ~= false end } end
  local function own(words, vis) return function(f) f.UnitFrame = { name = line(words, vis) } end end
  plate("nameplate1", 176584, nil, nil, { dress = function(f) f.regions = { line("Dreamfoil") } end }) W.runAfters(0.2) ok(text(1) == "" and M.main.named, "the plate writes the name: we do not") gone("nameplate1")
  plate("nameplate1", 176584, nil, nil, { dress = function(f) f.kids = { { IsShown = function() return true end, GetRegions = function() return line("Dreamfoil") end, GetChildren = function() end } } end })
  W.runAfters(0.2) ok(text(1) == "", "also a little way down in it") gone("nameplate1")
  plate("nameplate1", 176584, nil, nil, { dress = own(SECRET) }) W.runAfters(0.2) ok(text(1) == "", "the game's own line, its words hidden from us: it is there") gone("nameplate1")
  plate("nameplate1", 176584, nil, nil, { dress = own("Dreamfoil", false) }) W.runAfters(0.2) ok(text(1) == "Dreamfoil", "its line is not shown: ours is") gone("nameplate1")
  E.PM_Settings = { nodeSparkles = true } plate("nameplate1", 176584) W.runAfters(0.2) ok(text(1) == "", "another addon's star is on and writes it: we do not") gone("nameplate1") E.PM_Settings = nil clean()

  -- the game writes it when it names the thing, on the same event and AFTER us (his picture, 26 Dec: "Peacebloom" twice)
  do
    N.Add("Dreamfoil")
    local writes = false
    plate("nameplate1", 176584, nil, nil, { dress = function(f) f.UnitFrame = { name = { GetText = function() return "Dreamfoil" end, IsShown = function() return writes end } } end }) W.runAfters(0.2)
    ok(text(1) == "Dreamfoil", "not named by the game yet: we say it")
    soft = guids.nameplate1 fire("PLAYER_SOFT_INTERACT_CHANGED") writes = true W.runAfters(0.2) ok(text(1) == "" and M.main.named, "it names it, and writes: ours goes", text(1))
    soft = nil fire("PLAYER_SOFT_INTERACT_CHANGED") writes = false W.runAfters(0.2) ok(text(1) == "Dreamfoil", "it lets go of it: ours is back", text(1)) gone("nameplate1") clean()
    -- and it writes in words nobody can read off the plate (PLAY #36: twice, for 13 s)
    N.Add("Dreamfoil")
    guids.nameplate1 = nil plate("nameplate1", 176584) W.runAfters(0.2) ok(text(1) == "Dreamfoil", "seen, not locked on: we say it", text(1))
    soft = guids.nameplate1 fire("PLAYER_SOFT_INTERACT_CHANGED") W.runAfters(0.2) ok(text(1) == "" and M.main.named, "locked on: the game says it, though its plate shows nothing to read", text(1))
    soft = "GameObject-0-1-1-1-999-0000000001" fire("PLAYER_SOFT_INTERACT_CHANGED") W.runAfters(0.2) ok(text(1) == "Dreamfoil", "locked on to something else: ours is back", text(1)) gone("nameplate1") clean()
  end

  -- THE DOT AND THE WARNINGS ----------------------------------------------------------------------------------------------------------
  ok(M.Dot(270, 270) == "orange" and M.Dot(270, 294) == "orange" and M.Dot(270, 295) == "yellow" and M.Dot(250, 300) == "green" and M.Dot(200, 300) == "grey", "the dot's four colours")
  ok(M.Dot(270, 269) == nil and M.Dot(nil, 300) == nil and M.Dot(270, nil) == nil, "one number not known, or too hard: no dot")
  for line2, d in pairs(NS.NavNeeds) do for id, n in pairs(d) do if type(id) ~= "number" or n < 1 or n > 300 then ok(false, line2 .. " " .. id) end end end
  local differ, both = {}, 0                                 -- (Nav's own list against the game's locks)
  for kind, d in pairs(Q.TRADES) do for _, x in ipairs(d) do
    local it = BOOK.Item[x[1]]
    for _, o in ipairs(it and it.objectDrops or {}) do local n = NS.NavNeeds[kind][o] if n then both = both + 1 if n ~= (d.vein and d.vein[o] or x[2]) then differ[#differ + 1] = o end end end
  end end
  ok(both >= 4 and #differ == 0, "Nav's numbers are the game's own", table.concat(differ, ","))
  local function dot() local w = M.main and M.main.f.words return w and w.dot:IsShown() and w.dotOf or nil end
  local function mark(words, id, map) here = map or 1423 N.Add(words) plate("nameplate1", id) run(0.6) return M.main end
  m = mark("Dreamfoil", 176584) ok(dot() == "yellow" and not m.fail, "300 for a 270 one: yellow", dot())
  trades[182] = 150 fire("SKILL_LINES_CHANGED") run(0.5) ok(text(2) == "needs 270" and m.inkOf == "dim" and m.amp == 0 and dot() == nil, "too low: grey, still, and why", text(2))
  near.nameplate1 = true run(0.3) ok(m.tight == 0, "no snap for one you cannot pick") near.nameplate1 = nil
  free = 0 fire("BAG_UPDATE_DELAYED") ok(text(2) == "needs 270", "one at a time: the skill first")
  trades[182] = 300 fire("SKILL_LINES_CHANGED") ok(text(2) == "bags are full" and m.inkOf == "dim", "then the bags", text(2))
  bags[13463] = 7 fire("BAG_UPDATE_DELAYED") ok(text(2) == "", "a begun stack still takes one") bags[13463] = 20 fire("BAG_UPDATE_DELAYED") ok(text(2) == "bags are full", "a full one does not")
  bags.herbbag = 3 fire("BAG_UPDATE_DELAYED") ok(text(2) == "" and m.inkOf == "accent", "room in the herb bag: a herb goes there") bags = {} free = 10 fire("BAG_UPDATE_DELAYED")
  trades[182] = nil fire("SKILL_LINES_CHANGED") ok(dot() == nil and text(2) == "", "no word of my skill: no dot, no warning") trades[182] = 300 clean()
  m = mark("Thorium Ore", 175404) ok(text(1) == "Rich Thorium Vein" and text(2) == "no mining pick" and m.inkOf == "dim", "ore without a pick", text(1) .. " / " .. text(2))
  bags.herbbag, free = 3, 0 fire("BAG_UPDATE_DELAYED") ok(text(2) == "bags are full", "a herb bag is no room for ore; and the bags come before the pick", text(2)) bags.herbbag, free = nil, 10
  bags[260811] = 1 fire("BAG_UPDATE_DELAYED") ok(text(2) == "" and m.inkOf == "accent" and dot() == "yellow", "the army knife is one", text(2)) bags = {} clean()
  m = mark("Blood of Heroes", 176213) ok(m and dot() == nil and text(2) == "", "a thing of no trade: neither") clean()

  -- LOTUS CLAW --------------------------------------------------------------------------------------------------------------------------
  local CLAW, PLAIN = "|cffa335ee|Hitem:16827:8695:0:0:0:0:0:0:60|h[Gloves]|h|r", "|cffa335ee|Hitem:16827:2564:0:0:0:0:0:0:60|h[Gloves]|h|r"
  gloves = PLAIN m = mark("Demonsage", 566786, 2482)
  ok(text(2) == "Lotus Claw gloves not on" and m.inkOf == "gold" and m.amp == 1 and not m.fail, "a herb in Hyjal without them: gold, still breathing", text(2))
  ok(M.ev.events.PLAYER_EQUIPMENT_CHANGED and M.ev.events.ZONE_CHANGED_NEW_AREA and M.ev.events.BAG_UPDATE_DELAYED, "it hears the gloves, the bags and the map")
  links[2] = CLAW fire("BAG_UPDATE_DELAYED") ok(text(2) == "put your Lotus Claw gloves on", "they are in the bags", text(2))
  gloves, links[2] = CLAW, PLAIN fire("PLAYER_EQUIPMENT_CHANGED") ok(text(2) == "" and m.inkOf == "accent", "on: not a word")
  gloves = nil fire("PLAYER_EQUIPMENT_CHANGED") ok(text(2) == "Lotus Claw gloves not on", "bare hands")
  gloves = SECRET fire("PLAYER_EQUIPMENT_CHANGED") ok(text(2) == "", "not told: nothing said") gloves = PLAIN
  trades[182] = 200 fire("PLAYER_EQUIPMENT_CHANGED") M.know = nil M.Refresh() ok(text(2) == "needs 300" and m.inkOf == "dim", "what will fail comes first") trades[182] = 300 M.know = nil
  here = 1423 fire("ZONE_CHANGED_NEW_AREA") ok(text(2) == "", "never outside Hyjal", text(2)) clean()
  bags[2901] = 1 m = mark("Thorium Ore", 175404, 2482) ok(text(2) == "" and not M.ev.events.PLAYER_EQUIPMENT_CHANGED, "never for ore") clean() bags = {}
  -- said early, on the phone's page
  here = 1423 N.Go(thing("demonsage")) ok(p.say(1) and p.say(1):find("Lotus Claw gloves not on", 1, true) and M.ev.events.PLAYER_EQUIPMENT_CHANGED, "a trip to a Hyjal herb: the phone says it before you are there", p.say(1))
  gloves = CLAW fire("PLAYER_EQUIPMENT_CHANGED") ok(not (p.say(1) or ""):find("Lotus"), "gloves on: gone from the page", p.say(1)) N.Stop(nil, true)
  gloves = PLAIN N.Go(dream) ok(not (p.say(1) or ""):find("Lotus") , "a trip elsewhere: nothing") clean()

  -- CULTIVATION --------------------------------------------------------------------------------------------------------------------------
  m = mark("Dreamfoil", 176584) ok(text(3) == "" and not M.ev.events.SPELL_UPDATE_COOLDOWN and M.Cult() == nil, "a character without it: nothing, and nothing listened to") clean()
  knows[20552] = true
  m = mark("Dreamfoil", 176584) ok(text(3) == "Cultivation ready" and M.ev.events.SPELL_UPDATE_COOLDOWN and m.amp == 1 and m.inkOf == "accent", "ready; the arms do not care", text(3))
  cool = { startTime = W.now, duration = 1.5, isEnabled = true } fire("SPELL_UPDATE_COOLDOWN") ok(text(3) == "Cultivation ready", "what every cast costs is not its own")
  cool = { startTime = W.now, duration = 3, isEnabled = true, isOnGCD = true } fire("SPELL_UPDATE_COOLDOWN") ok(text(3) == "Cultivation ready", "the client says so too")
  W.afters = {} cool = { startTime = W.now, duration = 725, isEnabled = true } fire("SPELL_UPDATE_COOLDOWN") ok(text(3) == "Cultivation 13 min" and #W.afters == 1, "how long: whole minutes", text(3))
  for _ = 1, 20 do fire("SPELL_UPDATE_COOLDOWN") end ok(#W.afters == 1, "one look ahead, not one for every cast", #W.afters)
  W.runAfters(4) ok(text(3) == "Cultivation 13 min", "still") W.runAfters(2) ok(text(3) == "Cultivation 12 min" and #W.afters == 1, "rewritten when the minute is over", text(3))
  cool = { startTime = W.now - 680, duration = 725.5, isEnabled = true } fire("SPELL_UPDATE_COOLDOWN") ok(text(3) == "Cultivation 46 s", "the last minute in seconds", text(3))
  W.runAfters(0.6) ok(text(3) == "Cultivation 45 s", "one by one", text(3))
  cool = { startTime = SECRET, duration = SECRET } fire("SPELL_UPDATE_COOLDOWN") ok(text(3) == "", "hidden in a fight: the line is away", text(3))
  cool = { startTime = 0, duration = 0 } W.runAfters(11) ok(text(3) == "Cultivation ready", "asked again by itself", text(3))
  gloves = PLAIN here = 2482 M.Refresh() ok(text(2):find("Lotus") and text(3) == "Cultivation ready", "a warning comes before it") here = 1423 clean()
  bags[2901] = 1 m = mark("Thorium Ore", 175404) ok(text(3) == "" and not M.ev.events.SPELL_UPDATE_COOLDOWN, "never on ore") clean() bags = {}
  N.Go(dream) ok((p.say(1) or ""):find("Cultivation ready", 1, true) and M.ev.events.SPELL_UPDATE_COOLDOWN, "on the phone between two plants too", p.say(1)) clean()

  -- EVERY SWITCH ALONE ---------------------------------------------------------------------------------------------------------------------
  do
    local opt = {}
    for _, o in ipairs(R:Get("nav").options) do opt[o.label] = o end
    local function set(l, v) opt[l].set(db, v) ok(opt[l].get(db) == v, "the switch " .. l .. " holds") end
    for _, x in ipairs(M.PIECES) do ok(opt[x[2]] and opt[x[2]].get(db) and opt[x[2]].group == "Reticle", x[2] .. ": there, and on") end
    ok(opt.cultivation.when(db), "Cultivation's switch: he has the spell") knows = {} ok(not opt.cultivation.when(db), "not shown to anybody else") knows = { [20552] = true }
    gloves, here = PLAIN, 2482
    local sage = thing("demonsage")
    there(sage) N.list = nil N.Go(sage) N.trip.got = 3 pinAt() frame() plate("nameplate1", 566786) run(1) m = M.main
    local function all() return { name = text(1):find("Demonsage") and true or false, count = text(1):find("3 picked") and true or false, dot = dot() ~= nil, claw = text(2):find("Lotus") and true or false,
      cult = text(3) ~= "", breath = m.amp > 0 } end
    local full = all()
    for k, v in pairs(full) do ok(v, "all on: " .. k) end
    for label, k in pairs({ name = "name", count = "count", ["skill dot"] = "dot", ["lotus claw"] = "claw", cultivation = "cult", breathing = "breath" }) do
      set(label, false) run(0.5)
      local is, wrong = all(), {}
      for x, v in pairs(is) do if v ~= (x ~= k) then wrong[#wrong + 1] = x end end
      ok(#wrong == 0, label .. " off: that and nothing else", table.concat(wrong, " "))
      set(label, true) run(0.5)
    end
    set("lotus claw", false) ok(not M.ev.events.PLAYER_EQUIPMENT_CHANGED and M.ev.events.BAG_UPDATE_DELAYED and m.inkOf ~= "gold" and not (p.say(1) or ""):find("Lotus"), "the gloves are not listened to, and off the page too") set("lotus claw", true)
    set("cultivation", false) ok(not M.ev.events.SPELL_UPDATE_COOLDOWN and not (p.say(1) or ""):find("Cultivation"), "nor the spell") set("cultivation", true)
    free = 0 M.know = nil M.Refresh() ok(text(2) == "bags are full" and m.inkOf == "dim", "(full bags)") set("warnings", false) run(0.5) ok(text(2):find("Lotus") and m.inkOf ~= "dim" and m.amp == 1, "warnings off: never grey")
    set("lotus claw", false) set("skill dot", false) ok(not M.ev.events.BAG_UPDATE_DELAYED and not M.ev.events.SKILL_LINES_CHANGED, "with those off nobody listens to bags or skill")
    -- all of them off but the reticle: bare still arms, three events
    for _, l in ipairs({ "breathing", "name", "count", "cultivation" }) do set(l, false) end run(0.6)
    local n = 0 for _ in pairs(M.heard) do n = n + 1 end
    ok(n == 3 and text(1) == "" and text(2) == "" and text(3) == "" and not dot() and m.amp == 0 and shown(m.f.ink) == 6 and M.share == 1, "all pieces off: two still brackets, nothing else", n)
    -- the reticle itself: the plain ring exactly as it was, the client's settings as a trip had them before
    set("reticle", false) run(1)
    pinAt() frame()
    ok(not M.live and next(M.near) == nil and next(M.heard) == nil and M.share == 0 and not M.tick:IsShown() and hf.ring:IsShown() and hf.word:IsShown() and hf.lane[1]:IsShown(), "the reticle off: the ring on the ground, and nothing runs")
    ok(cv.SoftTargetInteract == "3" and cv.SoftTargetInteractRange == "10" and cv.SoftTargetIconGameObject == "0", "only what a trip needs stays set")
    ok(not opt.name.when(db) and opt.reticle.when == nil, "its pieces are out of the list with it")
    local ringA = { hf.ring[1].at[1][1], hf.ring[1].alpha } gone("nameplate1") plate("nameplate1", 566786) run(0.3) ok(next(M.near) == nil and hf.ring[1].at[1][1] == ringA[1] and hf.ring[1].alpha == ringA[2], "a plate comes: not a dot moves")
    set("reticle", true) ok(M.live and M.main and cv.SoftTargetInteractRange == "30", "on again, in the middle of the trip: there it is")
    for _, x in ipairs(M.PIECES) do set(x[2], true) end ok(db.marks == nil, "all on: nothing kept in the save")
    free, gloves, here = 10, nil, 1423 clean()
    R:SetEnabled("nav", false) N.Add("Dreamfoil") ok(not M.live, "Nav switched off: nothing") N.list = nil R:SetEnabled("nav", true)
  end

  -- THE CLIENT'S SETTINGS -------------------------------------------------------------------------------------------------------------------
  fresh() cv.SoftTargetInteract, cv.SoftTargetInteractRange = "3", "10000"
  N.Add("Dreamfoil") ok(cv.SoftTargetInteractRange == "10000" and db.cv.SoftTargetInteractRange == nil, "somebody's bigger range stays") clean() ok(cv.SoftTargetInteractRange == "10000" and cv.SoftTargetInteract == "3" and cv.SoftTargetInteractArc == "0", "and is his afterwards")
  fresh() N.Add("Dreamfoil") cv.SoftTargetInteractRange = "45" cv.SoftTargetInteract = "0" clean() ok(cv.SoftTargetInteractRange == "45" and cv.SoftTargetInteract == "0" and cv.SoftTargetIconGameObject == "0" and not db.cv, "changed by somebody since: theirs stays")
  fresh() N.Add("Dreamfoil") cv.SoftTargetInteractRange = "30.000000" clean() ok(cv.SoftTargetInteractRange == "10", "the same number written differently is still ours")
  fresh() N.Add("Dreamfoil") E.PM_Settings = { nodeSparkles = true } clean() ok(cv.SoftTargetIconGameObject == "1" and cv.SoftTargetInteractRange == "30" and not db.cv, "another addon marks nodes: what it needs stays") E.PM_Settings = nil
  fresh() cv.SoftTargetInteractRange = nil N.Add("Dreamfoil") ok(M.live and cv.SoftTargetInteractRange == nil, "a client without one of them: no error") clean()
  fresh() W.combat = true writes = 0 N.Add("Dreamfoil") ok(writes == 0 and N.ev.events.PLAYER_REGEN_ENABLED, "in a fight: not one is written") W.combat = false N.OnEvent(N.ev, "PLAYER_REGEN_ENABLED") ok(cv.SoftTargetInteractRange == "30", "after it they are")
  N.Go(dream) N.Stop(nil, true) ok(cv.SoftTargetInteractRange == "30" and cv.SoftTargetInteract == "3", "a trip ends, the list still looks: they stay")
  R:Get("nav"):OnLogout() ok(cv.SoftTargetInteractRange == "10" and cv.SoftTargetInteract == "1" and db.cv, "logging out: mine again, and written down in case it was not kept")
  R:Get("nav"):OnLogin(db) ok(cv.SoftTargetInteractRange == "10" and not db.cv, "the next login: nothing left to do")
  cv.SoftTargetInteractRange, cv.SoftTargetInteract, db.cv = "30", "3", { SoftTargetInteractRange = "10", SoftTargetInteract = "1" } R:Get("nav"):OnLogin(db) ok(cv.SoftTargetInteractRange == "10" and cv.SoftTargetInteract == "1", "not kept (a crash): that login does it") clean()

  -- WHAT IT COSTS ---------------------------------------------------------------------------------------------------------------------------
  do
    db.hud = false fresh()
    local n, by = Cost.Count(function() for _ = 1, 500 do N.Dirty() end end) ok(n == 0, "BUDGET: nothing wanted, 500 changes elsewhere = nothing asked", Cost.Top(by))
    N.Add("Dreamfoil")
    for i = 1, 40 do guids["nameplate" .. i] = ("Creature-0-4000-0-1-%d-%05d"):format(i, i) end
    n, by = Cost.Count(function() for i = 1, 40 do fire("NAME_PLATE_UNIT_ADDED", "nameplate" .. i) fire("NAME_PLATE_UNIT_REMOVED", "nameplate" .. i) end end)
    ok(n <= 40 * 5 and by.UnitGUID == 40 and not M.tick:IsShown(), "BUDGET: a pull of 40 mobs = one GUID each and whether we may read it", n .. " " .. Cost.Top(by))
    for i = 1, 40 do guids["nameplate" .. i] = nil end
    plate("nameplate1", 176584) run(1)
    offs = 0
    n, by = Cost.Count(function() for _ = 1, 60 do W.now = W.now + 1 / 60 tick(M.tick, 1 / 60) end end)
    ok(n <= 110 and by.GetCameraZoom == 10, "BUDGET: a second with a reticle up (ten looks: in reach, how far the camera)", n .. " " .. Cost.Top(by))
    ok(offs > 500 and offs <= M.FPS * 4 * M.LEGS * 4 + 64, "drawn thirty times, not sixty", offs)
    M.Set("breath", false) run(0.6) offs = 0 run(1) ok(offs == 0, "breathing off: drawn once, then never", offs) M.Set("breath", true)
    clean() ok(not M.tick:IsShown(), "and with none up the script is off")
    for i = 1, 12 do N.list = N.list or { "Dreamfoil" } M.Check() plate("nameplate" .. i, 176584) end
    local up = 0 for _ in pairs(M.near) do up = up + 1 end ok(up == M.MOST, "a field of them: six at most", up) clean()
  end

  -- A PICTURE OF IT -------------------------------------------------------------------------------------------------------------------------
  do
    local f = realFrame("Frame")
    local s = M.Stage(f, { name = "Demonsage", count = 3, dot = "orange", cult = "Cultivation ready", ready = true })
    ok(s.f:IsShown() and shown(s.f.ink) == 6 and s.f.words.text[1]:GetText():find("Demonsage") and s.f.words.dot:IsShown() and next(M.heard) == nil and not M.main, "staged for a picture: nothing listens")
    s = M.Stage(f, { name = "Demonsage", fail = "needs 300" }) ok(s.inkOf == "dim" and s.f.words.text[2]:GetText() == "needs 300" and #M.staged == 2, "and grey, beside it") M.Unstage() ok(not M.staged, "cleared")
    local pool = #M.pool
    local ST = NS.Studio
    local r = ST.Reticle() ok(r and r:IsShown() and #M.staged == 4, "the studio's picture: four of them") ST.Clear() ok(not r:IsShown() and not M.staged and #M.pool >= pool, "and put away")
  end

  -- THE SKETCH PAGE moves by the same numbers
  do
    local fh = io.open("dev/reticle.html", "r") local html = fh and fh:read("*a") or "" if fh then fh:close() end
    local bad = {}
    for _, k in ipairs({ "GAP", "TALL", "LIP", "THICK", "AMP", "TIGHT", "EDGE", "QUIET", "FAINT", "WIDE", "BURST", "BREATH", "FLY", "SNAP", "OFF", "TURN" }) do
      if tonumber((html:match('"' .. k .. '": ([%d%.]+)'))) ~= M[k] then bad[#bad + 1] = k end
    end
    ok(#bad == 0, "dev/reticle.html has the addon's numbers", table.concat(bad, " ")) ok(not html:find("https?://"), "and no link out")
  end

  clean()
  R:SetEnabled("nav", wasOn)
  for _, n in ipairs(names) do E[n] = keep[n] end
  db.hud, db.arrows, db.marks, db.cv, db.skip, db.lately = keepList.hud, keepList.arrows, keepList.marks, nil, {}, {}
  Q.lib, Q.book, Q.zones, Q.zoneBy, Q.areas, Q.rects, Q.towns = nil, nil, nil, nil, nil, nil, nil
  N.found, N.said, N.looked, N.list, N.words = nil, nil, {}, nil, nil
end
