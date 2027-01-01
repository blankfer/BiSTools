-- BiSTools / Tools / Town.lua - THE TOWN CARD (NS.Town, 23 Dec 2026): you walk into a town, ONE card says what there is to do in it.
--
-- Arn said yes to "3 things to do in Orgrimmar instead of three separate pop-ups" (the BiS> OS page) and, the notes seen live: "build the town
-- card, it works exactly how i thought it would". The words and the walls: the study dev/os/4-town.md (tools-redo).
--
-- WHAT IT LOOKS FOR = a small list of looks (TN.Look_), each its own few lines, nothing else knows them; another addon adds one (API.lua TownThing).
--   repair   the worst worn piece at TN.WORN % or less           sell     few free slots, or TN.GREYS greys and more
--   keep     what your spells use up and a vendor sells (Ankhs, candles...), at a third of what you want to have or less
--   mail     gold from the auction house (NS.Mail.Waits)           quests   finished ones whose taker stands on this map (Questie)
--   flight   a flight point of your side here you do not know     consumes in a raid: kinds of your list you have none of
-- THE WAY: Nav, the nearest one that does it. ALL OF IT = one after the other, the next nearest as soon as one is done (TN.Round).
-- AT A SHOP: what can be done right here with what it costs, a button each and one for all (TN.Shop). Our button may not talk to a vendor (the game
--   keeps that for you), so it begins when the shop is open. NOTHING IS SOLD, BOUGHT OR REPAIRED WITHOUT YOUR PRESS, and a price that went up
--   since you saw it stops the press. It waits TN.WAIT s first: an addon that sells and repairs by itself goes first, then there is nothing to ask.
-- RIGHT-CLICK PUTS ONE AWAY (Arn, 23 Dec: "right click these to dismiss"; TN.Dismiss): off the page, the card and the round until you come to a town
--   again (TN.AWAY s out of one, TN.GONE s at most) or until it was done and is there anew (other mail). Per character. SHOW brings them back.
-- LEAN: no ticker, no events of its own but the shop's; Notices.lua's one look (W.GAP s after the last event) calls TN.Say in a town.
local _, NS = ...
local R = NS.Registry
local TN = { WORN = 60, ROOM = 6, GREYS = 8, THIRD = 0.3, TOP = 0.7, WAIT = 0.6, PLACE = 20, QUESTS = 25,
  GONE = 4 * 3600, AWAY = 600, SURE = 10 }
NS.Town = TN

local function plain(v) if v == nil or (issecretvalue and issecretvalue(v)) then return nil end return v end
local function G(n) return rawget(_G, n) end
local function ask(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a, b = pcall(fn, ...)
  if ok then return plain(a), plain(b) end
end
local function num(v) return type(v) == "number" and v or nil end
local function deck() local T = G("BiSTheme") local D = T and T.Deck return D and D.Notify and D or nil end
local function dirty() local D = deck() if D then D.Dirty(true) end end
local function now() return num(ask(G("GetTime"))) or 0 end
local function fighting() return ask(G("InCombatLockdown")) and true or false end
function TN.DB()
  local db = R:DBFor(R:Get("town"))
  db.off, db.keep = type(db.off) == "table" and db.off or {}, type(db.keep) == "table" and db.keep or {}
  return db
end
function TN.Money(c)
  c = math.floor((c or 0) + 0.5)
  local g, s, k = math.floor(c / 10000), math.floor(c / 100) % 100, c % 100
  if g > 0 then return s > 0 and ("%dg %ds"):format(g, s) or g .. "g" end
  return s > 0 and (k > 0 and s < 10 and ("%ds %dc"):format(s, k) or s .. "s") or k .. "c"
end

---------------------------------------------------------------------------------------------------------------------------------
-- WHERE YOU ARE
---------------------------------------------------------------------------------------------------------------------------------
--- In a town and on your feet (over a city on a flight you are "resting" too).
function TN.Here()
  local D = deck()
  if not D or not R:Enabled("town") then return false end
  return D.Moments().town and not ask(G("UnitOnTaxi"), "player") and not (ask(G("IsInInstance"))) and true or false
end
function TN.Map() local C = G("C_Map") return ask(C and C.GetBestMapForUnit, "player") end
--- "Orgrimmar"; in a village its own name, not the zone's.
function TN.Name()
  local sub, zone = ask(G("GetSubZoneText")), ask(G("GetRealZoneText"))
  local map = TN.Map()
  local city = map and map >= 1453 and map <= 1458
  local name = not city and type(sub) == "string" and sub ~= "" and sub or zone
  return type(name) == "string" and name ~= "" and name or "town"
end

---------------------------------------------------------------------------------------------------------------------------------
-- WHAT YOUR SPELLS USE UP: { class, item, how many to have, a buy goes up by, spells (any known one) }.
-- Items and spells read off Forever's own table (SpellReagents, 1.60.1.71619); the numbers to have are ours, yours to change on the page (0 = never ask).
---------------------------------------------------------------------------------------------------------------------------------
TN.REAGENTS = {
  { "SHAMAN", 17030, 10, 5, { 20608 } },                                             -- Ankh
  { "SHAMAN", 17058, 0, 5, { 546 } }, { "SHAMAN", 17057, 0, 5, { 131 } },            -- Fish Oil, Shiny Fish Scales
  { "PRIEST", 17029, 40, 20, { 21564, 27681, 27683 } },                              -- Sacred Candle
  { "PRIEST", 17028, 20, 20, { 21562 }, 21564 },                                     -- Holy Candle (6th = the higher rank that uses another one)
  { "PRIEST", 17056, 0, 5, { 1706 } }, { "MAGE", 17056, 0, 5, { 130 } },             -- Light Feather
  { "MAGE", 17020, 40, 20, { 23028 } },                                              -- Arcane Powder
  { "MAGE", 17031, 10, 5, { 3561, 3562, 3563, 3565, 3566, 3567 } },                  -- Rune of Teleportation
  { "MAGE", 17032, 10, 5, { 10059, 11416, 11417, 11418, 11419, 11420 } },            -- Rune of Portals
  { "DRUID", 17026, 40, 20, { 21850 } }, { "DRUID", 17021, 20, 20, { 21849 }, 21850 },   -- Wild Thornroot, Wild Berries
  { "DRUID", 17038, 10, 5, { 20748 } }, { "DRUID", 17037, 10, 5, { 20747 }, 20748 }, -- Rebirth's seeds, highest rank only
  { "DRUID", 17036, 10, 5, { 20742 }, 20747 }, { "DRUID", 17035, 10, 5, { 20739 }, 20742 }, { "DRUID", 17034, 10, 5, { 20484 }, 20739 },
  { "PALADIN", 21177, 100, 20, { 25782, 25894, 25898, 25916, 25918 } },              -- Symbol of Kings
  { "PALADIN", 17033, 5, 1, { 19752 } },                                             -- Symbol of Divinity
  { "WARLOCK", 5565, 0, 1, { 1122 } }, { "WARLOCK", 16583, 0, 1, { 18540 } },        -- Infernal Stone, Demonic Figurine
  { "ROGUE", 5140, 20, 5, { 1856, 1857 } },                                          -- Flash Powder
}
TN.TREE, TN.NODE = 1189, 110309                              -- the legacy talent Reagent Economy (ids from Forever's tables, untested live)
--- "Your class abilities no longer require reagents": then nothing is asked for, Ankhs neither (Arn, 23 Dec: "i have ressurected with out ankhs so i dont need to buy more").
function TN.Free()
  local C = G("C_Traits")
  local config = ask(C and C.GetConfigIDByTreeID, TN.TREE)
  local n = config and ask(C.GetNodeInfo, config, TN.NODE)
  return type(n) == "table" and (num(plain(n.activeRank)) or 0) > 0 or false
end
local function knows(spell) return ask(G("IsPlayerSpell"), spell) == true or ask(G("IsSpellKnown"), spell) == true end
local function count(item) local C = G("C_Item") return num(ask(C and C.GetItemCount or G("GetItemCount"), item)) or 0 end
local function itemName(item) local C = G("C_Item") local n = ask(C and C.GetItemNameByID, item) return type(n) == "string" and n or ask(C and C.GetItemInfo or G("GetItemInfo"), item) end
local function itemPic(item) local C = G("C_Item") return ask(C and C.GetItemIconByID or G("GetItemIcon"), item) end
--- What this character uses up: { { item, have, want, step, name }, ... }, wanted or not.
function TN.Keeps()
  local _, class = ask(G("UnitClass"), "player")
  local out, free, keep = {}, nil, TN.DB().keep
  for _, r in ipairs(TN.REAGENTS) do
    if r[1] == class and not (r[6] and knows(r[6])) then
      local known
      for _, s in ipairs(r[5]) do known = known or knows(s) end
      if known then
        if free == nil then free = TN.Free() end
        local want = num(keep[r[2]]) or free and 0 or r[3]
        out[#out + 1] = { item = r[2], have = count(r[2]), want = want, step = r[4], name = itemName(r[2]) or "Reagent" }
      end
    end
  end
  return out
end
function TN.Keep(item, by)
  for _, k in ipairs(TN.Keeps()) do
    if k.item == item then TN.DB().keep[item] = math.max(0, math.min(200, k.want + by * k.step)) end
  end
  TN.Say()
  dirty()
end
local function low(k) return k.want > 0 and k.have <= math.floor(k.want * TN.THIRD) end

--- Your greys: { { bag, slot, count } }, how many, what they bring.
function TN.Greys()
  local C, I = G("C_Container"), G("C_Item")
  local out, n, worth = {}, 0, 0
  for bag = 0, 4 do
    for slot = 1, num(ask(C and C.GetContainerNumSlots, bag)) or 0 do
      local i = ask(C.GetContainerItemInfo, bag, slot)
      if type(i) == "table" and plain(i.quality) == 0 and not plain(i.hasNoValue) and not plain(i.isLocked) and num(plain(i.itemID)) then
        local ok, _, _, _, _, _, _, _, _, _, _, price = pcall(I and I.GetItemInfo or G("GetItemInfo"), i.itemID)
        price = ok and num(plain(price)) or 0
        if price > 0 then
          local c = num(plain(i.stackCount)) or 1
          out[#out + 1], n, worth = { bag = bag, slot = slot, item = i.itemID }, n + 1, worth + price * c
        end
      end
    end
  end
  return out, n, worth
end

---------------------------------------------------------------------------------------------------------------------------------
-- THE LOOKS: fn(add) -> add{ key, title, line, number, pic, short (its word on the card), words (what Nav is asked) | item (who sells it) | place = fn -> a Nav thing }
---------------------------------------------------------------------------------------------------------------------------------
local PIC = "Interface\\Icons\\"
TN.looks = {
  { key = "repair", name = "Worn gear", about = "A piece at " .. TN.WORN .. "% or less", fn = function(add, D)
    local worst = D.Gear()
    if worst and worst <= TN.WORN then add{ title = "Repair", short = "Repair", line = "your worst piece", sub = "your worst piece " .. worst .. "%", number = worst .. "%", pic = PIC .. "Trade_BlackSmithing", words = "repair" } end
  end },
  { key = "keep", name = "What your spells use", about = "Ankhs, candles, seeds", fn = function(add)
    for _, k in ipairs(TN.Keeps()) do
      if low(k) then add{ key = "keep" .. k.item, title = k.name, short = k.name, line = "you want " .. k.want, sub = "you have " .. k.have .. ", you want " .. k.want, number = tostring(k.have), pic = itemPic(k.item), item = k.item, words = k.name } end
    end
  end },
  { key = "sell", name = "Bags and greys", about = TN.ROOM .. " free slots, or " .. TN.GREYS .. " greys", fn = function(add, D)
    local _, free = D.Bags()
    if not free then return end
    local _, n = TN.Greys()
    if free > TN.ROOM and n < TN.GREYS then return end
    add{ title = n > 0 and "Sell " .. n .. (n == 1 and " grey" or " greys") or "Make room", short = n > 0 and n .. (n == 1 and " grey" or " greys") or "Bags full", line = free == 1 and "slot free" or "slots free", number = tostring(free),
      pic = PIC .. "INV_Misc_Bag_08", words = "vendor" }
  end },
  { key = "mail", name = "Mail", about = "Gold from the auction house", fn = function(add)
    local gold, more = NS.Mail.Waits()
    if gold then add{ title = "Auction gold", short = "Auction gold", line = "at the mailbox", sub = gold > 0 and TN.Money(gold) .. " at the mailbox" or nil, more = more, pic = PIC .. "INV_Misc_Coin_01", words = "mailbox" } end
  end },
  { key = "quests", name = "Quests to hand in", about = "Their taker is right here", fn = function(add) TN.Quests(add) end },
  { key = "flight", name = "Flight points", about = "One here you do not know", fn = function(add) TN.Flights(add) end },
  { key = "consumes", name = "Raid consumables", about = "With a raid group: what you have none of", fn = function(add, D)
    local n = NS.Notices and NS.Notices.Short(D) or 0
    if n > 0 then add{ title = "Raid consumables", short = "Consumables", line = n == 1 and "kind you have none of" or "kinds you have none of", number = tostring(n), pic = PIC .. "INV_Potion_54", words = "bank", app = "consumes" } end
  end },
}
--- Finished quests whose taker stands on this map: one line a person.
function TN.Quests(add)
  local L, Q = G("C_QuestLog"), NS.NavFind
  local map = TN.Map()
  if not (L and L.GetInfo and Q and map and Q.Lib()) then return end
  TN.enders = TN.enders or {}
  local by, order = {}, {}
  for _, q in ipairs(NS.NavQuests.Finished()) do
    local id = q.id
    if TN.enders[id] == nil then
      local f = Q.Quest(id, "finishedBy")
      TN.enders[id] = type(f) == "table" and type(f[1]) == "table" and f[1] or false
    end
    local got
    for _, npc in ipairs(TN.enders[id] or {}) do
      local at = not got and Q.On(npc, map)
      if at then
        got = true
        if not by[npc] then by[npc] = { at = at, npc = npc, quests = {} } order[#order + 1] = by[npc] end
        by[npc].quests[#by[npc].quests + 1] = q.title
      end
    end
  end
  for _, x in ipairs(order) do
    local n = #x.quests
    add{ key = "quest" .. x.npc, title = Q.Name(x.npc) or "Hand in", short = n == 1 and "a quest" or n .. " quests", line = n == 1 and x.quests[1] or n .. " quests to hand in", pic = PIC .. "INV_Misc_Note_01", hand = n,
      place = function() return Q.Person(x.npc) end }
  end
end
--- A flight point on this map your side can use and you do not have.
function TN.Flights(add)
  local C, Q, map = G("C_TaxiMap"), NS.NavFind, TN.Map()
  local side = ask(G("UnitFactionGroup"), "player")
  local ok = side == "Horde" and 1 or side == "Alliance" and 2 or -1
  for _, t in ipairs(map and ask(C and C.GetTaxiNodesForMap, map) or {}) do
    local name, at = type(t) == "table" and plain(t.name), type(t) == "table" and plain(t.position)
    local f = type(t) == "table" and plain(t.faction)
    local ax, ay
    if type(at) == "table" then if at.GetXY then ax, ay = ask(at.GetXY, at) else ax, ay = plain(at.x), plain(at.y) end end
    -- (the game's list for one zone holds the whole continent: only what is here)
    local here = type(name) == "string" and num(ax) and num(ay) and (not Q or Q.Fits(name, { name = Q.MapName(map) }, ax, ay) > 1)
    if here and plain(t.isUndiscovered) == true and (f == 0 or f == ok) then
      local short = name:match("^([^,]+)") or name
      add{ key = "fly" .. tostring(t.nodeID), title = "New flight point", short = "Flight point", line = short, pic = PIC .. "Ability_Mount_Wyvern_01",
        place = function()
          local x, y
          if at.GetXY then x, y = ask(at.GetXY, at) else x, y = plain(at.x), plain(at.y) end
          local p = Q and num(x) and num(y) and Q.Spot(map, x, y)
          return p and { key = "fly" .. tostring(t.nodeID), title = short, kind = "place", spots = { p }, sub = "Flight master" } or nil
        end }
    end
  end
end

--- Other addons' looks (API.lua): on the page only, never on the card.
function TN.Guest(key, def)
  if type(key) ~= "string" or key == "" or type(def) ~= "table" or type(def.name) ~= "string" or type(def.look) ~= "function" then return nil, "key, name and look" end
  local k = "x:" .. key
  for i, l in ipairs(TN.looks) do if l.key == k then table.remove(TN.looks, i) break end end
  TN.looks[#TN.looks + 1] = { key = k, name = def.name:sub(1, 24), about = type(def.about) == "string" and def.about:sub(1, 60) or "From another addon", guest = true, fn = function(add)
    local t = def.look()
    if type(t) ~= "table" or type(t.title) ~= "string" or t.title == "" then return end
    add{ title = t.title:sub(1, 40), short = t.title:sub(1, 16), line = type(t.line) == "string" and t.line:sub(1, 60) or nil, number = t.number and tostring(t.number):sub(1, 8) or nil, pic = t.pic,
      words = type(t.words) == "string" and t.words:sub(1, 40) or nil, item = num(t.item) }
  end }
  return true
end

--- What you put away: { [key] = { at, look } }, how many of them there are to do now, all of it back.
local function clock() return num(ask(G("time"))) or 0 end
function TN.Gone()
  local D = deck()
  local m = D and D.Mine and D.Mine() or TN
  m.townGone = type(m.townGone) == "table" and m.townGone or {}
  return m.townGone, m
end
function TN.Dismiss(key, look, more)
  TN.Gone()[key] = { at = clock(), look = look, more = more }      -- (`more` = a word of the look that changes when more came: news again)
  if not TN.Say() then TN.Follow(TN.List()) end              -- (it was the one you were on the way to: on to the next)
  dirty()
end
function TN.Hidden() local all = TN.List(true) return #all - #TN.List() end
function TN.Back() local g = TN.Gone() for k in pairs(g) do g[k] = nil end TN.Say() dirty() end
--- Out of town for a while = the next town begins anew; done meanwhile = the next one of its kind is news. (Quests and flight points hang on the map you
--- stand on and on Questie: one of them missing says nothing. The first TN.SURE s after a login the game does not know your mail yet.)
function TN.GoneLook()
  local g, m = TN.Gone()
  if not TN.Here() then m.townLeft = m.townLeft or clock() return end
  if m.townLeft and clock() - m.townLeft > TN.AWAY then for k in pairs(g) do g[k] = nil end end
  m.townLeft = nil
  TN.first = TN.first or now()
  if not next(g) then return end
  local is = {}
  if now() - TN.first > TN.SURE then for _, t in ipairs(TN.List(true)) do is[t.key] = true end else is = nil end
  for k, x in pairs(g) do
    if type(x) ~= "table" or clock() - (num(x.at) or 0) > TN.GONE or is and not is[k] and x.look ~= "quests" and x.look ~= "flight" then g[k] = nil end
  end
end
--- Everything there is to do here now, in the looks' order (`all` = what you put away too).
function TN.List(all)
  local D, out, off, gone = deck(), {}, TN.DB().off, TN.Gone()
  if not D then return out end
  for _, l in ipairs(TN.looks) do
    if not off[l.key] then
      local ok, err = pcall(l.fn, function(t) t.key, t.look, t.guest = t.key or l.key, l.key, l.guest if all or not gone[t.key] or gone[t.key].more ~= t.more then out[#out + 1] = t end end, D)
      if not ok and not TN.said then TN.said = true if G("geterrorhandler") then pcall(geterrorhandler(), err) end end
    end
  end
  return out
end
function TN.Switch(key, on) TN.DB().off[key] = not on and true or nil TN.Say() dirty() end

---------------------------------------------------------------------------------------------------------------------------------
-- THE WAY
---------------------------------------------------------------------------------------------------------------------------------
local function nav() return NS.Nav and NS.NavFind and R:Enabled("nav") and NS.NavFind.Lib() and true or false end
TN.CanGo = nav
--- The names have to be read once for "the nearest vendor" (a second or two): then fn.
function TN.Read(fn)
  local Q = NS.NavFind
  if Q.Ready() then return fn and fn() end
  if fn then TN.after = fn end
  local function done() local f = TN.after TN.after = nil if f then f() end dirty() end
  if not Q.Start(done, dirty) and C_Timer and C_Timer.After and not TN.waits then     -- (Nav is reading them already)
    TN.waits = true
    C_Timer.After(1, function() TN.waits = nil if Q.Ready() then done() elseif TN.after then TN.Read() end end)
  end
end
--- The nearest place that does this one: a Nav thing with .d (yards), or nil. Kept TN.PLACE s (a page asks at every paint); a guest's own words
--- longer: they may mean a walk through 47,000 names.
TN.kept = {}
function TN.Place(t)
  if not nav() then return nil end
  local k = TN.kept[t.key]
  if k and now() - k.at < (t.guest and TN.PLACE * 15 or TN.PLACE) then return k.thing or nil end
  local Q, thing = NS.NavFind, nil
  if t.place then thing = t.place()
  elseif t.item then thing = Q.Sellers(t.item)[1]
  elseif t.words then
    if not Q.Ready() then return nil end
    thing = Q.First(t.words)
  end
  if thing and thing.spots and #thing.spots > 0 then
    Q.Sort(thing.spots)
    thing.d = thing.spots[1].d
  else thing = nil end
  TN.kept[t.key] = { at = now(), thing = thing or false }
  return thing
end
--- On the way to this one. Answers false when nobody knows a place (Nav opens with its words then).
function TN.Go(t, quiet)
  if not nav() then return false end
  TN.kept[t.key] = nil
  if t.words and not t.item and not NS.NavFind.Ready() then TN.Read(function() TN.Go(t, quiet) end) return true end
  local thing = TN.Place(t)
  if not thing then
    if t.words then NS.Nav.Words(t.words) NS.DeckPages.OpenApp("nav") end
    return false
  end
  if not NS.Nav.Go(thing) then return false end
  TN.trip = { key = t.key, thing = thing, way = NS.Nav.trip }
  if not quiet then NS.DeckPages.OpenApp("nav") end
  return true
end
--- ALL OF IT: the nearest first, the next one as soon as one is done.
function TN.Nearest(list, but)
  local best, d
  for _, t in ipairs(list) do
    local p = t.key ~= but and not t.guest and not (TN.round and TN.round.skip[t.key]) and TN.Place(t)
    if p and p.d and (not d or p.d < d) then best, d = t, p.d end
  end
  return best
end
function TN.Round()
  if not nav() then return false end
  TN.round = { skip = {}, done = 0 }
  TN.Read(function() if TN.round then TN.kept = {} TN.On(TN.List()) end end)
  return true
end
function TN.On(list)
  local t = TN.Nearest(list)
  if not t then return TN.End(TN.round.done > 0 and "All done here" or "Nobody here does that") end
  if TN.Go(t, TN.round.done > 0) then TN.round.key = t.key else TN.round.skip[t.key] = true return TN.On(list) end
end
function TN.Skip()
  local r = TN.round
  if not r then return end
  if r.key then r.skip[r.key] = true end
  TN.On(TN.List())
end
function TN.End(words)
  local r = TN.round
  TN.round = nil
  local N = NS.Nav
  if r and N.trip and TN.trip and N.trip.thing == TN.trip.thing then N.Stop(words) end
  TN.trip = nil
  dirty()
end
--- Something changed: is the one you were on the way to done? (You went somewhere else by yourself: the round is over.)
function TN.Follow(list)
  local r = TN.round
  if not r or not r.key then return end
  local still
  for _, t in ipairs(list) do still = still or t.key == r.key end
  if not still then
    r.done, r.key = r.done + 1, nil
    if TN.at then r.wait = true return end                    -- (the shop is open: go on when you close it)
    TN.kept = {}
    return TN.On(list)
  end
  local N = NS.Nav
  local here = not N.trip and TN.trip and TN.trip.way and TN.trip.way.state == "here"      -- (DONE pressed at the vendor, before talking to him)
  if not here and (not N.trip or TN.trip and N.trip.thing ~= TN.trip.thing) then TN.round, TN.trip = nil, nil dirty() end
end

---------------------------------------------------------------------------------------------------------------------------------
-- THE CARD (Notices.lua's look calls this; true = the town speaks for worn gear, bags and consumables)
---------------------------------------------------------------------------------------------------------------------------------
function TN.Say()
  local D = deck()
  if not D then return false end
  if TN.at then TN.Shop() end
  TN.GoneLook()
  if not TN.Here() or D.NotifyLevel("town") == "off" then
    D.NotifyDone("town", "drop")
    if TN.round and not TN.Here() then TN.round, TN.trip = nil, nil end
    return false
  end
  local all, list = TN.List(), {}
  TN.now = all
  TN.Follow(all)
  for _, t in ipairs(all) do if not t.guest then list[#list + 1] = t end end
  if #list == 0 then D.NotifyDone("town", "drop") dirty() return true end
  local function open() TN.Open() end
  local look = {}                                           -- (put away = until there is one more thing to do, not one less)
  for i, x in ipairs(list) do look[i] = x.key .. ":" .. tostring(x.look or "") .. tostring(x.more or "") end
  local t = list[1]
  if #list == 1 then
    D.Notify{ kind = "town", id = "town", title = t.title, line = t.line, number = t.number, pic = t.pic, open = open, look = look,
      yes = nav() and { word = "GO", fn = function() if t.app and not t.words then NS.DeckPages.OpenApp(t.app) else TN.Go(t) end end } or { word = "SHOW ME", fn = open } }
  else
    local names = {}
    for i, x in ipairs(list) do names[i] = x.short end
    D.Notify{ kind = "town", id = "town", title = #list .. " things in " .. TN.Name(), line = table.concat(names, ", "), letter = tostring(#list), open = open, look = look, seen = true, yes = { word = "SHOW ME", fn = open } }
  end
  dirty()
  return true
end
function TN.Open()
  if nav() then TN.Read() end
  return NS.DeckPages and NS.DeckPages.OpenApp("town") or false
end

---------------------------------------------------------------------------------------------------------------------------------
-- AT A SHOP
---------------------------------------------------------------------------------------------------------------------------------
--- What can be done at the open shop: { { key, word, title, cost (copper out), gain (copper in), run = fn -> words } }, all of the cost, all of the gain.
function TN.Offers()
  local out, cost, gain = {}, 0, 0
  if not TN.at then return out, 0, 0 end
  local M, D = G("C_MerchantFrame"), deck()
  local list, n, worth = TN.Greys()
  if n > 0 and not TN.DB().off.sell then
    gain = worth
    out[#out + 1] = { key = "sell", word = "SELL", title = "Sell " .. n .. (n == 1 and " grey" or " greys"), done = "sold " .. n, gain = worth, pic = PIC .. "INV_Misc_Bag_08", run = function()
      if M and M.SellAllJunkItems and ask(M.IsSellAllJunkEnabled) == true then return pcall(M.SellAllJunkItems) end
      local C = G("C_Container")
      for _, g in ipairs(list) do
        local i = TN.at and ask(C.GetContainerItemInfo, g.bag, g.slot)
        if type(i) == "table" and plain(i.itemID) == g.item and plain(i.quality) == 0 then pcall(C.UseContainerItem, g.bag, g.slot) end      -- (still that grey, still a shop)
      end
      return true
    end }
  end
  if ask(G("CanMerchantRepair")) == true then
    local c, can = ask(G("GetRepairAllCost"))
    if num(c) and c > 0 and can ~= false then
      cost = cost + c
      out[#out + 1] = { key = "repair", word = "REPAIR", title = "Repair everything", done = "repaired", cost = c, pic = PIC .. "Trade_BlackSmithing", run = function() return pcall(G("RepairAllItems")) end }
    end
  end
  local short = {}
  if not TN.DB().off.keep then for _, k in ipairs(TN.Keeps()) do if k.want > 0 and k.have <= k.want * TN.TOP then short[k.item] = k end end end
  if next(short) then
    local _, free = D.Bags()
    free = free or 0
    for i = 1, num(ask(G("GetMerchantNumItems"))) or 0 do
      local id = num(ask(G("GetMerchantItemID"), i))
      local k = id and short[id]
      local x = k and ask(M and M.GetItemInfo, i)
      local each = type(x) == "table" and num(plain(x.price))
      if each and each > 0 and plain(x.isPurchasable) ~= false and not plain(x.hasExtendedCost) then
        local pack = math.max(1, num(plain(x.stackCount)) or 1)
        local most = math.max(1, num(ask(G("GetMerchantItemMaxStack"), i)) or 1)
        local want = math.ceil((k.want - k.have) / pack) * pack
        local has = num(plain(x.numAvailable)) or -1
        if has >= 0 then want = math.min(want, has * pack) end
        want = math.floor(math.min(want, free * math.max(most, pack)) / pack) * pack      -- (what your bags take)
        if want > 0 then
          short[id], free = nil, free - math.ceil(want / math.max(most, pack))
          local c = each * want / pack
          cost = cost + c
          out[#out + 1] = { key = "buy" .. id, word = "BUY", title = "Buy " .. want .. " " .. k.name, done = want .. " " .. k.name, cost = c, pic = itemPic(id), sub = "you have " .. k.have .. ", you want " .. k.want, run = function()
            if num(ask(G("GetMerchantItemID"), i)) ~= id then return false end      -- (the shop's page is another one now)
            local left, step = want, math.max(pack, math.floor(most / pack) * pack)
            while left > 0 do
              if not pcall(G("BuyMerchantItem"), i, math.min(left, step)) then return false end
              left = left - step
            end
            return true
          end }
        end
      end
    end
  end
  return out, cost, gain
end
--- Your press: these offers (nil = all), for no more than the price you were shown. Answers what it did.
function TN.Do(key, shown)
  if not TN.at or fighting() then return "Not now" end
  local list, cost, gain = TN.Offers()
  local did, spend = {}, 0
  for _, o in ipairs(list) do if not key or o.key == key then spend = spend + (o.cost or 0) else gain = gain - (o.gain or 0) end end
  if shown and spend > shown then TN.Shop("The price changed") return "The price changed: look again" end
  local purse = num(ask(G("GetMoney")))
  if purse and spend > purse + gain then return "You are " .. TN.Money(spend - purse - gain) .. " short" end
  for _, o in ipairs(list) do if (not key or o.key == key) and o.run() then did[#did + 1] = o.done end end
  if #did == 0 then return "Nothing to do" end
  local words = table.concat(did, ", ")
  return words:sub(1, 1):upper() .. words:sub(2)
end
--- The card at the shop: out of the pill, or on the Town page when that is in front of you.
function TN.Shop(again)      -- (again = why the card comes back by itself, its head)
  local D = deck()
  if not (D and TN.at and TN.at.ready) or D.ring and D.ring.id == "shop" and D.ringSaid then return end      -- (what it did is being said)
  local list, cost, gain = TN.Offers()
  if #list == 0 or not R:Enabled("town") then D.RingDrop("shop") dirty() return end
  local up = D.ring and D.ring.id == "shop"
  if TN.asked and not up and not again then dirty() return end      -- (one card a visit: the page has it all the time)
  local need, sum = {}, 0
  for i, o in ipairs(list) do need[i] = o.title .. " " .. (o.gain and "+" .. TN.Money(o.gain) or TN.Money(o.cost)) sum = sum + (o.cost or 0) end
  local sign = table.concat(need, ", ")
  if up and TN.sign == sign and not again then return end
  TN.sign = sign
  local function press() local w = TN.Do(nil, sum) dirty() return w end
  local one = #list == 1 and list[1]
  local got = D.Ring{ id = "shop", kind = "shop", kindName = "At a shop", app = "BiSTools:tool-town", head = again or "At the shop", title = TN.vendor or "Shop", need = sign, number = one and (one.gain and "+" .. TN.Money(one.gain) or TN.Money(one.cost)) or cost > 0 and TN.Money(cost) or "+" .. TN.Money(gain),
    pic = one and one.pic or PIC .. "INV_Misc_Coin_02", secs = 45, rings = 0, renew = true, ink = "accent",
    row = { { word = one and one.word or "DO ALL", main = true, fn = press }, { word = "PICK", fn = function() TN.Open() end }, { word = "NO", no = true, fn = function() end } } }
  if got then TN.asked = true end
  dirty()
end
TN.ev = CreateFrame("Frame")
for _, e in ipairs({ "MERCHANT_SHOW", "MERCHANT_CLOSED" }) do pcall(TN.ev.RegisterEvent, TN.ev, e) end
TN.ev:SetScript("OnEvent", function(_, e)
  if e == "MERCHANT_CLOSED" then
    TN.at, TN.asked, TN.sign = nil, nil, nil
    local D = deck()
    if D and D.RingDrop then D.RingDrop("shop") end
    if TN.round and TN.round.wait then TN.round.wait = nil TN.kept = {} TN.On(TN.List()) end
    dirty()
    return
  end
  if not deck() or not R:Enabled("town") or not R:Enabled("deck") then return end
  local mark = {}
  TN.at, TN.asked, TN.sign = mark, nil, nil
  TN.vendor = ask(G("UnitName"), "npc")
  local function look() mark.ready = true if not fighting() then TN.Shop() end end      -- (shut and opened again: that one is not ready yet)
  if C_Timer and C_Timer.After then C_Timer.After(TN.WAIT, look) else look() end
end)

R:Register({
  name = "town",
  desc = "you walk into a town: one card says what there is to do, the way to all of it, and one button at the shop",
  usage = "/bist town [go]",
  defaults = {},
  defaultOff = true,
  OnDisable = function() TN.round, TN.trip, TN.at = nil, nil, nil local D = deck() if D then D.NotifyDone("town", "drop") D.RingClear("shop") end end,
  OnSlash = function(_, _, args)
    if args == "go" then if not TN.Round() then NS.Print("town: the way needs the Nav app and Questie") end return end
    if not TN.Open() then
      local l = TN.List()
      NS.Print("town: %s", #l == 0 and "nothing to do" or #l .. " to do")
      for _, t in ipairs(l) do NS.Print("  %s%s%s", t.title, t.number and " " .. t.number or "", t.line and " " .. t.line or "") end
    end
  end,
})
