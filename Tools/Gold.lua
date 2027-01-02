-- BiSTools / Tools / Gold.lua - the `gold` tool (NS.Gold, 22 Dec 2026): WHAT A DUNGEON RUN IS WORTH, AND THE BEST FARM.
--
-- Arn, 22 Dec (before sleeping): "use everything we learned at flipper and we are going to make a gold app". Entering an instance it
-- records everything picked up and everything deleted that could sell, adds up the value, tracks how many instances an hour
-- (a run ends when you get out and reset, or enter another one), gives a GOLD AN HOUR number once it has seen one reset, ranks the
-- instances (the dungeon journal's loot values until your own runs say better), takes "this is too hard, skip this", and at the end
-- says what to auction, what to vendor, what to disenchant - and what Flipper could make of it.
--
-- HOW IT KNOWS (no chat parsing: inside a dungeon the client may hide chat text - BiS Memories met a secret CHAT_MSG_LOOT there):
--   picked up = your bags counted when a run starts, then on BAG_UPDATE_DELAYED: what went UP is what you picked up (a merchant or
--     a trade window open = not a pickup, the count is just taken again).
--     GEAR is told apart piece by piece (its GUID): one that was on you or in your bags is never a pickup, however often you change
--     (Arn, 22 Dec, in Stratholme: "its thinking the gear i took off as something that dropped"). A /reload inside takes the bags
--     again first, or everything you carry would have dropped. Runs from before that (no `v`) are kept, never counted.
--   deleted  = the game's own "destroy?" popup (DELETE_ITEM_CONFIRM, the item still on the cursor: GetCursorInfo), then
--     DeleteCursorItem (a hooksecurefunc after it: only a confirmed destroy counts; the stack size from the bag slot it came from).
--   coin     = PLAYER_MONEY going up inside, no merchant open.
--   a run    = entering an instance map. Out and back in (a corpse run, a vendor) is the same run; a reset ("X has been reset.",
--     CHAT_MSG_SYSTEM against the game's own INSTANCE_RESET_SUCCESS), another map, or G.NEW_AFTER outside = a new one. A run's
--     CYCLE = from its start to the next run's start (walking out, resetting, walking in): the real cost of one run.
--     THE COPY (Arn, 23 Dec: "my alt resets the instance when i log out but gold still thinks its the same instance"): no words come then. Every
--     creature's GUID names the copy of the dungeon it stands in ("Creature-0-server-map-COPY-npc-spawn"; Nova keeps the same number, two Maraudons of
--     his that evening had two): after each way in - a login, the portal - two creatures of ANOTHER copy than the run's = a new run, from that way in on.
--     NOVA AS A SECOND WITNESS (his shot, 23 Dec: Nova 5 this hour, Gold 1/5): when Nova Instance Tracker is there its list is read (never changed):
--     the HOUR is the bigger count of the two, and a run Nova saw end is closed (`G.Witness`), however many of them Gold had taken for one (`run.n`).
--   values   = TSM (Flipper's F.TSM): the auction price after the cut when it sells (DBRegionSoldPerDay >= G.MIN_SOLD) and is not
--     bound; else the vendor price; a green or better you could disenchant (an enchanter: Flipper's skill check) at TSM's "Destroy".
--   the journal = the ForeverDungeonJournal addon you have (/dj), READ while the game runs, never shipped: the client has no loot
--     tables (wago: no Journal* tables on Forever). Its DB by dungeon name, each boss's loot { id, name, kind, quality } and the
--     level band; a boss drops about one thing from its list, so a run's guess = the middle thing x the bosses. Runs, skips and
--     the board are by DUNGEON NAME (the journal's key; GetInstanceInfo's name), not map id.
--   gold an hour = a dungeon's average kept value (picked up - thrown away + coin) x runs an hour (3600 / its average cycle, never past
--     G.CAP, the game's instance limit an hour).
-- LEAN: events only while the tool is on, the bag count only inside a run (one per bag burst), the farm board's journal sums a
--   few instances a look and kept G.KEEP_EST s. Nothing spends gold: the auction house stays your click.
local _, NS = ...
local R = NS.Registry
local G = {}
NS.Gold = G

G.CAP = 5                    -- instances an hour (Forever's hotfix of 20 Nov 2026: "a maximum of 5 times per hour (was 10)")
G.HOUR = 3600
G.NEW_AFTER = 1800           -- outside this long, the next entry is a new run (the dungeon has reset itself)
G.KEEP = 200                 -- runs kept
G.MIN_SOLD = 0.5             -- sold a day (region) to call it "sells at the auction house"
G.CUT = 0.95                 -- the auction house keeps 5%
G.GUESS_BASE, G.GUESS_BOSS = 6 * 60, 3 * 60   -- a run's time before you have done one: 6 min + 3 a boss (a guess, said as one)
G.KEEP_EST, G.EST_EACH = 600, 3                -- the journal's sums are kept 10 min; at most 3 instances worked out a look
G.KNOWN = 0.9                -- of a dungeon's loot the client must know this much before there is a guess
G.SITTING = 4 * 3600         -- runs this fresh are "tonight's": what SELL IT looks for in your bags
G.CRAFT_SECS, G.DE_SECS = 60, 3   -- one craft when the game does not say ("10 cloaks takes like 10 min"), one disenchant
G.SPARE = 600                -- the time a craft may take when you could go in now
G.KEEP_FLIP = 30             -- what your gold can flip is worked out again this often at most
G.TOP = 6                    -- rows of a run's haul shown

local function plain(v)
  if issecretvalue and issecretvalue(v) then return nil end
  return v
end
local function ask(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a, b, c, d, e, f, g, h, i, j, k = pcall(fn, ...)
  if not ok then return nil end
  return plain(a), plain(b), plain(c), plain(d), plain(e), plain(f), plain(g), plain(h), plain(i), plain(j), plain(k)
end
G.ask = ask
local function now() return tonumber((ask(rawget(_G, "GetServerTime")))) or tonumber((ask(rawget(_G, "time")))) or 0 end
G.Now = now

function G.DB()
  local tool = R:Get("gold")
  local db = tool and R:DBFor(tool) or {}
  db.runs = db.runs or {}
  db.skip = db.skip or {}
  db.entries = db.entries or {}
  return db
end

---------------------------------------------------------------------------------------------------------------------------------
-- WHERE YOU ARE
---------------------------------------------------------------------------------------------------------------------------------
--- inside a dungeon or raid: map id, its name; else nil
function G.Here()
  local inside, kind = ask(rawget(_G, "IsInInstance"))
  if not inside or (kind ~= "party" and kind ~= "raid") then return nil end
  local gi = rawget(_G, "GetInstanceInfo")
  local ok, name, _, _, _, _, _, _, map = pcall(gi or error)
  if not ok then return nil end
  map = tonumber(plain(map))
  if not map then return nil end
  return map, plain(name)
end
function G.Name(map)
  local b = NS.BossData and NS.BossData[map]
  return b and b.name or ("instance " .. tostring(map))
end
--- a dungeon's key: its name, small letters, nothing but letters and digits ("Scarlet Monastery: Library" = "scarletmonasterylibrary")
function G.Key(name) return type(name) == "string" and name:lower():gsub("[^%w]", "") or nil end

---------------------------------------------------------------------------------------------------------------------------------
-- YOUR BAGS
---------------------------------------------------------------------------------------------------------------------------------
G.V = 2                      -- a run recorded with gear told apart
G.SETTLE = 2                 -- seconds after a login or /reload in which the bags are only looked at, never counted
G.GEAR = { [1] = true, [2] = true, [4] = true }              -- item classes you wear: bags, weapons, armor
G.WORN = 34                  -- the last slot a worn thing may be in (gear 1-19, the bags' own after it)
--- a thing you wear? (its class, kept)
function G.Wearable(id)
  G.classes = G.classes or {}
  local c = G.classes[id]
  if c == nil then
    local _, _, _, _, _, class = ask(C_Item and C_Item.GetItemInfoInstant or rawget(_G, "GetItemInfoInstant"), id)
    if type(class) ~= "number" then return false end
    c = G.GEAR[class] or false
    G.classes[id] = c
  end
  return c
end
local function guidOf(maker, a, b)
  local L = rawget(_G, "ItemLocation")
  local loc = L and ask(L[maker], L, a, b)
  local guid = loc and ask(C_Item and C_Item.GetItemGUID, loc)
  return type(guid) == "string" and guid or nil
end
--- { [item id] = count } over bags 0-5; `gear` (a table) gets every wearable piece in them: { id, guid }
function G.Bags(gear)
  local K = C_Container or {}
  local out = {}
  for bag = 0, 5 do                                       -- (5 = the reagent bag)
    for slot = 1, tonumber((ask(K.GetContainerNumSlots, bag))) or 0 do
      local info = ask(K.GetContainerItemInfo, bag, slot)
      local id = type(info) == "table" and tonumber(plain(info.itemID))
      if id then out[id] = (out[id] or 0) + (tonumber(plain(info.stackCount)) or 1) end
      if id and gear and G.Wearable(id) then gear[#gear + 1] = { id = id, guid = guidOf("CreateFromBagAndSlot", bag, slot) } end
    end
  end
  return out
end
--- All you have now is yours, not loot: the bags' count, and every piece of gear in them and on you. `more` = only the bags again
--- (you bought something), the pieces known so far stay known.
function G.Know(more)
  local gear = {}
  G.seen = G.Bags(gear)
  if not more or not G.known then G.known, G.owned, G.unread = {}, {}, {} end
  local count = {}
  for _, g in ipairs(gear) do
    if g.guid then G.known[g.guid] = true end
    count[g.id] = (count[g.id] or 0) + 1
  end
  if not more then
    for slot = 1, G.WORN do
      local id = tonumber((ask(rawget(_G, "GetInventoryItemID"), "player", slot)))
      if id then
        local guid = guidOf("CreateFromEquipmentSlot", slot)
        if guid then G.known[guid] = true else G.unread[id] = (G.unread[id] or 0) + 1 end
        count[id] = (count[id] or 0) + 1
      end
    end
  end
  for id, n in pairs(count) do G.owned[id] = math.max(G.owned[id] or 0, n) end
end
--- the bags looked at again: what went up is picked up (not with a merchant or trade window open)
function G.Count()
  local cur = G.DB().cur
  if not (cur and cur.inside) then return end
  if not G.seen or not G.known or now() < (G.settle or 0) then return G.Know() end      -- (a /reload: what you carry did not just drop)
  local gear = {}
  local was, is = G.seen, G.Bags(gear)
  local function got(id, up) cur.items[id] = (cur.items[id] or 0) + up cur.last = { id = id, n = up, at = now() } end
  for id, n in pairs(is) do                           -- (a merchant or trade window open: OnEvent only takes the count again)
    local up = n - (was[id] or 0)
    if up > 0 and not G.Wearable(id) then got(id, up) end
  end
  local blind = {}
  for _, g in ipairs(gear) do
    if not g.guid then blind[g.id] = (blind[g.id] or 0) + 1
    elseif not G.known[g.guid] then
      G.known[g.guid] = true
      if (G.unread[g.id] or 0) > 0 then G.unread[g.id] = G.unread[g.id] - 1      -- (one you wore, its GUID not told then)
      else got(g.id, 1) end
    end
  end
  for id, n in pairs(blind) do                        -- (no GUID told: only more of them than you ever had at once)
    local up = n - (G.owned[id] or 0)
    if up > 0 then G.owned[id] = n got(id, up) end
  end
  G.seen = is
  G.dirty = true
end

---------------------------------------------------------------------------------------------------------------------------------
-- RUNS
---------------------------------------------------------------------------------------------------------------------------------
function G.NewRun(map, t, name)
  local db = G.DB()
  name = name or G.Name(map)
  local run = { map = map, name = name, key = G.Key(name), at = t, inside = true, inAt = t, secs = 0, items = {}, thrown = {}, coin = 0, v = G.V }
  db.cur = run
  db.entries[#db.entries + 1] = t
  while #db.entries > 0 and t - db.entries[1] > G.HOUR do table.remove(db.entries, 1) end
  G.Know()
  G.money = tonumber((ask(rawget(_G, "GetMoney"))))
  return run
end
--- a run is over: its value frozen at today's prices, kept
function G.Finish(run, nextAt)
  if not run then return end
  local db = G.DB()
  if run.inside then run.secs = run.secs + math.max(0, (nextAt or now()) - (run.inAt or run.at)) run.inside = false end
  run.cycle = nextAt and nextAt - run.at <= G.NEW_AFTER + run.secs and nextAt - run.at or nil
  run.value, run.thrownValue = G.Worth(run.items), G.Worth(run.thrown)
  run.kept = run.value - run.thrownValue + (run.coin or 0)
  run.done = true
  db.runs[#db.runs + 1] = run
  while #db.runs > G.KEEP do table.remove(db.runs, 1) end
  if db.cur == run then db.cur = nil end
  G.statsAt = nil
end
--- THE CALL BACK: the hour is full and you are out - one timer, one line on the screen when the next instance is free
function G.Nudge()
  local _, wait = G.Hour()
  if G.Here() or wait <= 0 or G.nudgeAt == now() + wait then return end
  local at = now() + wait
  G.nudgeAt = at
  C_Timer.After(wait + 1, function()
    if G.nudgeAt ~= at then return end                       -- (a later wait took over)
    G.nudgeAt = nil
    if G.on and not G.Here() then NS.Alert("An instance is free - go farm") end
  end)
end
--- THE COPY. You came in (again): what the run had until then is kept beside it, until a creature says whether this is still the same copy.
local function copy(t) local o = {} for k, v in pairs(t or {}) do o[k] = v end return o end
local function less(t, was) local o = {} for k, v in pairs(t or {}) do local n = v - (was[k] or 0) if n > 0 then o[k] = n end end return o end
function G.Back()
  local cur = G.DB().cur
  G.maybe = nil
  if cur and cur.inside then cur.back = { at = now(), items = copy(cur.items), thrown = copy(cur.thrown), coin = cur.coin or 0 } end
end
--- Your own dungeon runs in Nova Instance Tracker's list, newest first: { { at, map, uid } } of the last few hours; empty without that addon.
function G.Nova()
  local nit, me = rawget(_G, "NITdatabase"), NS.Mail and NS.Mail.Me()
  local out, t = {}, now()
  for _, realm in pairs(type(nit) == "table" and type(nit.global) == "table" and nit.global or {}) do
    local list = type(realm) == "table" and type(realm.instances) == "table" and realm.instances or {}
    for i = 1, #list do
      local e = list[i]
      local at = type(e) == "table" and tonumber(plain(e.enteredTime))
      if at and t - at > G.SITTING then break end
      if at and e.type == "party" and (e.playerName == nil or me and tostring(me):gsub("[^%a]", "") == tostring(e.playerName):gsub("[^%a]", "")) then
        local uid = tonumber(plain(e.zoneID))
        out[#out + 1] = { at = at, map = tonumber(e.instanceID), uid = uid and uid > 0 and ("%d"):format(uid) or nil }
      end
    end
  end
  table.sort(out, function(a, b) return a.at > b.at end)
  for i = #out, 2, -1 do if out[i].uid and out[i].uid == out[i - 1].uid then table.remove(out, i - 1) end end      -- (one copy written down twice: the first time counts)
  return out
end
--- The run ended at `b.at` (b = what it had then), and there was a new one from that moment on; `uid` = its copy, `n` = how many runs the old one was.
local function part(cur, b, uid, n)
  local items, thrown, coin = less(cur.items, b.items), less(cur.thrown, b.thrown), math.max(0, (cur.coin or 0) - b.coin)
  cur.items, cur.thrown, cur.coin, cur.back, cur.n = b.items, b.thrown, b.coin, nil, n
  G.Finish(cur, b.at)
  local run = G.NewRun(cur.map, b.at, cur.name)
  run.uid, run.items, run.thrown, run.coin = uid, items, thrown, coin
  G.said, G.dirty = "A NEW RUN", true
  return run
end
--- Nova saw you go into another copy of this dungeon since the run began. It joins two entries of one copy at its first creature, so an entry that has
--- a number, not the number of the one before it, is a run of its own.
G.NEAR = 60                                                  -- (the two addons' clocks for one way in)
function G.Witness(cur)
  local l = {}
  for _, e in ipairs(G.Nova()) do if e.map == cur.map and e.at > cur.at - G.NEAR then l[#l + 1] = e end end
  local new, old = l[1], l[2]
  if not (new and old and new.uid and new.at > cur.at + G.NEAR) then return end
  local b = cur.back
  if not (b and b.at > new.at - G.NEAR) then b = { items = cur.items, thrown = cur.thrown, coin = cur.coin or 0 } end      -- (what lay between is not known: it stays with the old one)
  b.at = new.at
  return part(cur, b, new.uid, #l > 2 and #l - 1 or nil)
end
--- a creature in sight. Yours (pets, totems) say nothing: they may come from the last copy.
function G.Saw(unit)
  local cur = G.DB().cur
  if not (cur and cur.inside) then return end
  if (G.askedNova or 0) ~= now() then G.askedNova = now() local run = G.Witness(cur) if run then return run end end
  if cur.uid and not cur.back then return end
  local guid = ask(rawget(_G, "UnitGUID"), unit)
  local uid, spawn = (type(guid) == "string" and guid or ""):match("^Creature%-%d+%-%d+%-%d+%-(%d+)%-%d+%-(%x+)$")
  if not uid or uid == "0" or ask(rawget(_G, "UnitPlayerControlled"), unit) then return end
  if uid == cur.uid then cur.back, G.maybe = nil, nil return end
  if not (G.maybe and G.maybe.uid == uid and G.maybe.spawn ~= spawn) then
    if not (G.maybe and G.maybe.uid == uid) then G.maybe = { uid = uid, spawn = spawn } end
    return
  end
  G.maybe = nil
  if not cur.uid then cur.uid, cur.back = uid, nil return end
  -- another copy: the run ended when you came in, and what you picked up since is the new one's
  return part(cur, cur.back, uid)
end
--- you log out (or /reload) inside: the time away is no time in the dungeon
function G.Gone() local cur = G.DB().cur if cur and cur.inside then cur.gone = now() end end
local function awake()
  local cur = G.DB().cur
  if not (cur and cur.gone) then return end
  if cur.inside then cur.secs, cur.inAt = cur.secs + math.max(0, cur.gone - (cur.inAt or cur.gone)), now() end
  cur.gone = nil
end

--- you arrived somewhere (PLAYER_ENTERING_WORLD, a new zone)
function G.Enter()
  local run = G.Arrive()
  G.Nudge()
  return run
end
function G.Arrive()
  local db, t = G.DB(), now()
  local map, name = G.Here()
  awake()
  local cur = db.cur
  if map then
    if cur and cur.map == map and not cur.reset and (cur.inside or t - (cur.outAt or t) < G.NEW_AFTER) then
      if not cur.inside then cur.inside, cur.inAt = true, t G.seen = nil end
      if not G.seen then G.Know() G.money = tonumber((ask(rawget(_G, "GetMoney")))) end      -- (back in, or a /reload inside)
      return cur
    end
    if cur then G.Finish(cur, t) end
    return G.NewRun(map, t, name)
  end
  if cur and cur.inside then
    cur.secs = cur.secs + math.max(0, t - (cur.inAt or t))
    cur.inside, cur.outAt = false, t
  elseif cur and not cur.inside and t - (cur.outAt or t) >= G.NEW_AFTER then
    G.Finish(cur)
  end
  return nil
end
-- the game's words, as patterns (any client language): "%s has been reset."
local function pattern(fmt)
  if type(fmt) ~= "string" then return nil end
  local p = fmt:gsub("([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1")
  p = p:gsub("%%s", "(.+)"):gsub("%%d", "(%%d+)")
  return "^" .. p .. "$"
end
G.pattern = pattern
function G.System(text)
  text = plain(text)
  if type(text) ~= "string" then return end
  local db = G.DB()
  local reset = pattern(rawget(_G, "INSTANCE_RESET_SUCCESS") or "%s has been reset.")
  local name = reset and text:match(reset)
  if name then
    local cur = db.cur
    if cur and not cur.inside then cur.reset = true end
    G.said = (name .. " RESET"):upper()
    G.dirty = true
    return "reset"
  end
  local many = rawget(_G, "TRANSFER_ABORT_TOO_MANY_INSTANCES") or "You have entered too many instances recently."
  if text == many or text:find("too many instances", 1, true) then
    db.capped = now()
    G.said = "TOO MANY INSTANCES - WAIT"
    return "capped"
  end
end
--- a destroy popup came up: what is on the cursor, and how many (the slot it came from)
function G.Destroying()
  local kind, id = ask(rawget(_G, "GetCursorInfo"))
  id = kind == "item" and tonumber(id) or nil
  if not id then G.pending = nil return end
  local held = G.held
  G.pending = { id = id, n = held and held.id == id and held.n or 1 }
end
--- the destroy happened (after DeleteCursorItem)
function G.Destroyed()
  local p, cur = G.pending, G.DB().cur
  G.pending = nil
  if not (p and cur and cur.inside) then return end
  cur.thrown[p.id] = (cur.thrown[p.id] or 0) + p.n
  if G.seen and G.seen[p.id] then G.seen[p.id] = math.max(0, G.seen[p.id] - p.n) end
  G.dirty = true
end
--- a bag slot picked up: remember the stack, for a destroy that may follow
function G.Picked(bag, slot)
  local info = ask(C_Container and C_Container.GetContainerItemInfo, bag, slot)
  local id = type(info) == "table" and tonumber(plain(info.itemID))
  G.held = id and { id = id, n = tonumber(plain(info.stackCount)) or 1 } or nil
end
function G.Money()
  local cur = G.DB().cur
  local m = tonumber((ask(rawget(_G, "GetMoney"))))
  if cur and cur.inside and m and G.money and m > G.money and not G.busy then cur.coin = (cur.coin or 0) + (m - G.money) G.dirty = true end
  G.money = m
end

---------------------------------------------------------------------------------------------------------------------------------
-- VALUES
---------------------------------------------------------------------------------------------------------------------------------
local function tsm(source, id) local F = NS.Flipper return F and F.TSM and F.TSM(source, id) or nil end
--- what one is worth to you, and how: { each, how = "auction"|"vendor"|"disenchant", ah, vendor, de, name, q } (kept per minute)
function G.Value(id)
  G.vals = G.vals or {}
  local t = now()
  local v = G.vals[id]
  if v and t - v.at < (v.name and 60 or 5) then return v end      -- (no name = the client is still fetching the item: soon again)
  local info = C_Item and C_Item.GetItemInfo or rawget(_G, "GetItemInfo")
  local ok, name, _, q, _, minLevel, _, _, _, _, _, sell, class, _, bind = pcall(info or error, id)
  if not ok then name = nil end
  name, q, minLevel, sell, class, bind = plain(name), plain(q), plain(minLevel), plain(sell), plain(class), plain(bind)
  local sold = tsm("DBRegionSoldPerDay", id)
  local market = tsm("DBMarket", id)
  local F = NS.Flipper
  if F and not F.HasTSM() then
    -- (Auctionator: the last price somebody ASKED, not whether it sells. Gear counts only when you sold one before, or one silly
    -- price makes a run worth 500 gold; cloth, herbs and the like do sell.)
    market = F.Seen(id)
    local gear = class == 2 or class == 4
    local mine = gear and F.Sales(id)
    sold = (not gear or mine and mine.sold > 0) and G.MIN_SOLD or 0
  end
  local ah = (bind ~= 1 and market and (sold or 0) >= G.MIN_SOLD) and math.floor(market * G.CUT) or nil
  local vendor = tonumber(sell) or 0
  local de = (q and q >= 2 and (class == 2 or class == 4) and G.Enchanter()) and tsm("Destroy", id) or nil
  local best, how = vendor, "vendor"
  if ah and ah > best then best, how = ah, "auction" end
  if de and de > best then best, how = de, "disenchant" end
  v = { at = t, each = best, how = how, ah = ah, vendor = vendor, de = de, name = name, q = q, minLevel = minLevel }
  G.vals[id] = v
  return v
end
--- can you disenchant? (Flipper's recipe check: the Disenchant spell known)
function G.Enchanter()
  local F = NS.Flipper
  if F and F.Knows and F.DISENCHANT then return F.Knows(F.DISENCHANT) == true end
  return false
end
function G.Worth(items)
  local sum = 0
  for id, n in pairs(items or {}) do sum = sum + (G.Value(id).each or 0) * n end
  return sum
end
--- the run going now, valued now (kept for the second)
function G.Live()
  local cur = G.DB().cur
  if not cur then return nil end
  local t = now()
  if G.live and G.live.at == t and G.live.run == cur and not G.dirty then return G.live end
  local value, thrown = G.Worth(cur.items), G.Worth(cur.thrown)
  local secs = cur.secs + (cur.inside and math.max(0, t - (cur.inAt or t)) or 0)
  G.live = { at = t, run = cur, value = value, thrown = thrown, kept = value - thrown + (cur.coin or 0), secs = secs, clock = t - cur.at }
  G.dirty = nil
  return G.live
end
--- a haul's items, best first: { { id, n, each, how, total } }
function G.Haul(items)
  local out = {}
  for id, n in pairs(items or {}) do
    local v = G.Value(id)
    out[#out + 1] = { id = id, n = n, each = v.each, how = v.how, total = (v.each or 0) * n, name = v.name, q = v.q }
  end
  table.sort(out, function(a, b) if a.total ~= b.total then return a.total > b.total end return a.id < b.id end)
  return out
end

---------------------------------------------------------------------------------------------------------------------------------
-- GOLD AN HOUR
---------------------------------------------------------------------------------------------------------------------------------
--- this hour's entries, and when the next is free at the cap (seconds; 0 = now)
function G.Hour()
  local db, t = G.DB(), now()
  local n, oldest = 0, nil
  for _, e in ipairs(db.entries) do if t - e < G.HOUR then n = n + 1 oldest = oldest or e end end
  local m, first = 0, nil
  for _, e in ipairs(G.Nova()) do if t - e.at < G.HOUR then m, first = m + 1, e.at end end
  if m > n then n, oldest = m, first end
  local wait = (n >= G.CAP and oldest) and math.max(0, oldest + G.HOUR - t) or 0
  return n, wait
end
--- your own runs by dungeon: { [key] = { name, n, all, perRun, cycle, perHour } } (n = runs with a known cycle)
function G.Stats()
  if G.statsAt and G.statsAt == #G.DB().runs then return G.stats end
  local by = {}
  for _, r in ipairs(G.DB().runs) do if r.v == G.V then
    local k = r.key or G.Key(r.name) or tostring(r.map)
    local s = by[k] or { name = r.name or G.Name(r.map), n = 0, all = 0, sum = 0, time = 0 }
    by[k] = s
    s.all = s.all + (r.n or 1)
    if r.cycle and r.cycle > 0 then s.n = s.n + (r.n or 1) s.sum = s.sum + (r.kept or 0) s.time = s.time + r.cycle end
  end end
  for _, s in pairs(by) do
    if s.n > 0 then
      s.perRun, s.cycle = s.sum / s.n, s.time / s.n
      s.perHour = s.perRun * math.min(G.HOUR / s.cycle, G.CAP)
    end
  end
  G.stats, G.statsAt = by, #G.DB().runs
  return by
end
--- WHAT A TRIP THERE PAYS, by your own last G.FARES runs (Arn, 23 Dec: "lets use the history of our runs to say +5g for this run as
--- if it's an uber job"): the average copper kept, the average seconds inside, how many runs; nil = none on record. By the map where
--- it is known (both halves of Blackrock Spire are one map to the game), else by name. The one you just walked out of counts.
G.FARES = 10
function G.Fare(name, map)
  local db, key = G.DB(), G.Key(name)
  local sum, secs, n = 0, 0, 0
  local function add(r, kept, s)
    if n >= G.FARES or r.v ~= G.V or type(kept) ~= "number" or not (r.map and r.map == map or key and r.key == key) then return end
    sum, secs, n = sum + kept, secs + (s or 0), n + (r.n or 1)
  end
  local cur = db.cur
  if cur and not cur.inside then local l = G.Live() add(cur, l.kept, l.secs) end
  for i = #db.runs, 1, -1 do add(db.runs[i], db.runs[i].kept, db.runs[i].secs) end
  if n == 0 then return nil end
  return sum / n, secs / n, n
end
--- THE JOURNAL: ForeverDungeonJournal's dungeons by key (read, never changed; nil when that addon is not there)
function G.FDJ()
  local ns = rawget(_G, "ForeverDungeonJournal_NS")
  local db = type(ns) == "table" and type(ns.DB) == "table" and ns.DB or nil
  if not db then return nil end
  if G.fdj and G.fdj.db == db then return G.fdj.by end
  local by = {}
  for name, d in pairs(db) do if type(name) == "string" and type(d) == "table" then by[G.Key(name)] = { name = name, d = d } end end
  G.fdj = { db = db, by = by }
  return by
end
--- what the journal says a run there is worth to you, and a guessed time: { value, secs, bosses, low } (nil while unknown)
function G.Journal(key)
  G.est = G.est or {}
  local e, t = G.est[key], now()
  if e and t - e.at < (e.whole and G.KEEP_EST or 10) then return e end
  if (G.estBudget or 0) <= 0 then return e end                -- (this look has worked out enough: next second)
  G.estBudget = G.estBudget - 1
  local j = (G.FDJ() or {})[key]
  local d = j and j.d
  if not d then G.est[key] = { at = t, whole = true } return G.est[key] end
  local low = tonumber(tostring(d.level or ""):match("^(%d+)"))
  local value, bosses, known, all = 0, 0, 0, 0
  for _, b in ipairs(type(d.bosses) == "table" and d.bosses or {}) do
    if type(b) == "table" and not b.trash and type(b.loot) == "table" then
      local each = {}
      for _, it in ipairs(b.loot) do
        local id = type(it) == "table" and tonumber(it[1])
        if id then
          local v = G.Value(id)
          if v.name then each[#each + 1] = v.each or 0 known = known + 1 end
          all = all + 1
        end
      end
      bosses = bosses + 1
      table.sort(each)                                        -- (a boss drops about one thing from its list: the MIDDLE one - Arn's shot, 23 Dec: "~1273g", one 200g thing in a list had lifted them all)
      if #each > 0 then value = value + (each[math.floor((#each + 1) / 2)] + each[math.ceil((#each + 1) / 2)]) / 2 end
    end
  end
  -- (just logged in the client knows a handful of items: one dear one must not stand for a whole list. No guess until nearly all are in.)
  local whole = known >= all * G.KNOWN
  e = { at = t, whole = whole, name = j.name, low = low, bosses = bosses,
    value = whole and bosses > 0 and value or nil, secs = G.GUESS_BASE + G.GUESS_BOSS * bosses }
  G.est[key] = e
  return e
end
--- The place as the phone's own list has it (JobsWords.lua: kind, size, max), or nil.
function G.Place(key)
  if not G.places then
    G.places = {}
    for _, p in ipairs(NS.JobsWords and NS.JobsWords.places or {}) do if p.kind == "dungeon" or p.kind == "raid" then G.places[G.Key(p.name)] = p end end
  end
  return G.places[key]
end
--- THE FARM BOARD: every dungeon you could farm, best gold an hour first; yours where you have runs, the journal's guess where
--- not (below your level only); skipped ones last. { { key, name, perHour, perRun, secs, runs, guess, skip } }
function G.Farms()
  local db = G.DB()
  local stats = G.Stats()
  local me = tonumber((ask(rawget(_G, "UnitLevel"), "player"))) or 60
  G.estBudget = G.EST_EACH
  local out, seen = {}, {}
  local function add(key, name)
    if not key or seen[key] then return end
    seen[key] = true
    local s = stats[key]
    local f = { key = key, name = s and s.name or name, skip = db.skip[key] and true or nil }
    if s and s.perHour then
      f.perHour, f.perRun, f.secs, f.runs = s.perHour, s.perRun, s.cycle, s.n
    else
      local p = G.Place(key)
      if p and p.kind == "raid" and not s then return end      -- (a raid is no farm: once a week, and its loot is everybody's. Arn's PLAY, 26 Dec: "Barrow Deeps, 603g in half an hour")
      local j = G.Journal(key)
      if j and j.low and j.low > me then return end           -- (above your level: not yet)
      if j and j.value then f.perRun, f.secs, f.guess = j.value, j.secs, true f.perHour = j.value * math.min(G.HOUR / j.secs, G.CAP)
      elseif s then f.runs = 0 else return end
    end
    out[#out + 1] = f
  end
  for key in pairs(stats) do add(key) end
  local names = {}
  for key, j in pairs(G.FDJ() or {}) do names[#names + 1] = { key, j.name } end
  table.sort(names, function(a, b) return a[2] < b[2] end)
  for _, x in ipairs(names) do add(x[1], x[2]) end
  table.sort(out, function(a, b)
    if (a.skip or false) ~= (b.skip or false) then return not a.skip end
    if (a.perHour or -1) ~= (b.perHour or -1) then return (a.perHour or -1) > (b.perHour or -1) end
    return a.name < b.name
  end)
  return out
end
function G.Skip(key, name, on)
  local db = G.DB()
  db.skip[key] = on and true or nil
  G.said = (on and "SKIPPED " or "BACK IN: ") .. tostring(name or key):upper()
end

---------------------------------------------------------------------------------------------------------------------------------
-- SELL IT: the last run's haul still in your bags, by what to do with it; and what Flipper makes of it
---------------------------------------------------------------------------------------------------------------------------------
function G.LastRun()
  local db = G.DB()
  return db.cur or db.runs[#db.runs]
end
--- everything picked up this sitting: every run that started in the last G.SITTING, the one going now too (Arn, 22 Dec: farm until
--- the hour is full, THEN craft, post and buy - so selling is about five runs, not the last one)
function G.Pool()
  local db, t, out = G.DB(), now(), {}
  local function add(run)
    if run and run.v == G.V and t - run.at < G.SITTING then for id, n in pairs(run.items) do out[id] = (out[id] or 0) + n end end
  end
  for _, r in ipairs(db.runs) do add(r) end
  add(db.cur)
  return out
end
--- { auction = { n, total, ids }, vendor = ..., disenchant = ..., flip = { { id, make, words } } }
function G.Sell()
  local bags = G.Bags()
  local out = { auction = { n = 0, total = 0, ids = {} }, vendor = { n = 0, total = 0, ids = {} }, disenchant = { n = 0, total = 0, ids = {} }, flip = {} }
  local F = NS.Flipper
  local parts = {}
  for made, m in pairs(F and F.MAKE or {}) do for _, p in ipairs(m.parts) do parts[p[1]] = parts[p[1]] or made end end
  for id, n in pairs(G.Pool()) do
    local have = math.min(n, bags[id] or 0)
    if have > 0 then
      if parts[id] then
        out.flip[#out.flip + 1] = { id = id, n = have, make = parts[id] }
      else
        local v = G.Value(id)
        local g = out[v.how]
        g.n, g.total = g.n + have, g.total + (v.each or 0) * have
        g.ids[#g.ids + 1] = id
      end
    end
  end
  table.sort(out.flip, function(a, b) return a.id < b.id end)
  return out
end
--- how long one craft takes: the game's own cast time (a talent or a patch moves it), else Arn's minute
function G.CastSecs(spell)
  local info = ask(rawget(_G, "C_Spell") and C_Spell.GetSpellInfo, spell)
  local ms = type(info) == "table" and tonumber(plain(info.castTime)) or 0
  return ms > 0 and ms / 1000 or G.CRAFT_SECS
end
--- how long a Flipper plan keeps you standing there, up to the stop it is judged at (make, disenchant one by one, make)
function G.PlanSecs(plan)
  local MAKE, stop, secs = NS.Flipper.MAKE, plan.judged and plan.judged.key, 0
  if plan.x and plan.nx then secs = plan.nx * (G.CastSecs(MAKE[plan.x].spell) + (stop ~= "x" and G.DE_SECS or 0)) end
  if stop == "e" and plan.e and plan.ne then secs = secs + plan.ne * G.CastSecs(MAKE[plan.e].spell) end
  return secs
end
--- your own gold an hour where you farm (nil = no reset seen there yet)
function G.FarmRate()
  local last = G.LastRun()
  local s = last and G.Stats()[last.key or G.Key(last.name)]
  return s and s.perHour or nil
end
--- WHAT TO MAKE NOW. Arn, 22 Dec: "usually I use all the gold that I earned to buy stuff", and "to craft 10 cloaks it takes like
--- 10 min ... that's why I go farm and only craft a few things". So the count is the most that fits ALL of: your purse, the time
--- (the wait for the next instance; G.SPARE when you could go in now), and what sells in a day. In the black only; and when you
--- could be farming, only what pays more an hour than your farm does. Best profit first: { { id, n, spend, money, secs } }.
--- Kept G.KEEP_FLIP s, or until your gold changes or the wait ends.
function G.Afford()
  local F, t = NS.Flipper, now()
  local purse = tonumber((ask(rawget(_G, "GetMoney"))))
  if not (F and F.Plan and purse) then return {}, purse end
  local _, wait = G.Hour()
  local k = G.afford
  if k and k.purse == purse and k.waiting == (wait > 0) and t - k.at < G.KEEP_FLIP then return k.list, purse end
  local time = wait > 0 and wait or G.SPARE
  local beat = wait <= 0 and G.FarmRate() or 0
  local out = {}
  for id, m in pairs(F.MAKE) do
    local lo, hi, best = 1, math.min(F.MOST, math.floor(tsm("DBRegionSoldPerDay", id) or 0)), nil
    while lo <= hi and F.Knows(m.spell) ~= false do      -- (spend and time only grow with the count: halve the range)
      local mid = math.floor((lo + hi) / 2)
      local plan = F.Plan(id, mid)
      if plan.missing then break end
      if plan.spend <= purse and G.PlanSecs(plan) <= time then best, lo = plan, mid + 1 else hi = mid - 1 end
    end
    local money, secs = best and best.verdict or 0, best and G.PlanSecs(best) or 0
    if money > 0 and secs > 0 and money * G.HOUR / secs > beat then
      out[#out + 1] = { id = id, n = best.n, spend = best.spend, money = money, secs = secs }
    end
  end
  table.sort(out, function(a, b) if a.money ~= b.money then return a.money > b.money end return a.id < b.id end)
  G.afford = { at = t, purse = purse, waiting = wait > 0, list = out }
  return out, purse
end
--- FLIP: Flipper's page on what your haul makes (its goal set; its count too when one is given)
function G.Flip(make, n)
  local F, tool = NS.Flipper, R:Get("flip")
  if not (F and tool and make) then return false end
  local fdb = R:DBFor(tool)
  fdb.goal = make
  if n then fdb.n = n end
  if not R:Enabled("flip") then R:SetEnabled("flip", true) end
  local D = BiSTheme and BiSTheme.Deck
  if D and D.Open then D.Open("BiSTools:flip") end
  return true
end

---------------------------------------------------------------------------------------------------------------------------------
-- EVENTS (only while the tool is on)
---------------------------------------------------------------------------------------------------------------------------------
G.EVENTS = { "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "BAG_UPDATE_DELAYED", "CHAT_MSG_SYSTEM", "PLAYER_MONEY",
  "MERCHANT_SHOW", "MERCHANT_CLOSED", "TRADE_SHOW", "TRADE_CLOSED", "DELETE_ITEM_CONFIRM", "PLAYER_LOGOUT", "NAME_PLATE_UNIT_ADDED", "UPDATE_MOUSEOVER_UNIT", "PLAYER_TARGET_CHANGED" }
function G.OnEvent(_, ev, a1, a2)
  if ev == "PLAYER_ENTERING_WORLD" then
    local was = G.DB().cur
    if G.Enter() == was and was and a2 ~= true then G.Back() end      -- (a way in, not a /reload)
  elseif ev == "ZONE_CHANGED_NEW_AREA" then G.Enter()
  elseif ev == "NAME_PLATE_UNIT_ADDED" then G.Saw(a1)
  elseif ev == "UPDATE_MOUSEOVER_UNIT" then G.Saw("mouseover")
  elseif ev == "PLAYER_TARGET_CHANGED" then G.Saw("target")
  elseif ev == "PLAYER_LOGOUT" then G.Gone()
  elseif ev == "BAG_UPDATE_DELAYED" then if G.busy then G.Know(true) else G.Count() end
  elseif ev == "CHAT_MSG_SYSTEM" then G.System(a1)
  elseif ev == "PLAYER_MONEY" then G.Money()
  elseif ev == "MERCHANT_SHOW" or ev == "TRADE_SHOW" then G.busy = true
  elseif ev == "MERCHANT_CLOSED" or ev == "TRADE_CLOSED" then
    G.busy = nil
    if G.DB().cur and G.DB().cur.inside then G.Know(true) G.money = tonumber((ask(rawget(_G, "GetMoney")))) end
  elseif ev == "DELETE_ITEM_CONFIRM" then G.Destroying()
  end
end
function G.Listen(on)
  if not G.ev then
    G.ev = CreateFrame("Frame")
    G.ev:SetScript("OnEvent", G.OnEvent)
  end
  for _, e in ipairs(G.EVENTS) do
    if on then pcall(G.ev.RegisterEvent, G.ev, e) else pcall(G.ev.UnregisterEvent, G.ev, e) end
  end
  G.on = on and true or false
  if on and not G.hooked and hooksecurefunc then           -- (after the game's own: read-only, never in its way)
    G.hooked = true
    if rawget(_G, "DeleteCursorItem") then hooksecurefunc("DeleteCursorItem", function() if G.on then G.Destroyed() end end) end
    if C_Container and C_Container.PickupContainerItem then
      hooksecurefunc(C_Container, "PickupContainerItem", function(bag, slot) if G.on then G.Picked(bag, slot) end end)
    end
  end
end

R:Register({
  name = "gold",
  desc = "what a dungeon run is worth: every pickup at auction prices, gold an hour, and the best instance to farm",
  usage = "/bist gold",
  defaults = {},
  defaultOff = true,
  OnLogin = function() G.settle = now() + G.SETTLE G.Listen(true) G.Enter() end,
  OnEnable = function() G.seen = nil G.Listen(true) G.Enter() end,
  OnDisable = function() G.Listen(false) end,
  OnSlash = function()
    local l = G.Live()
    local n = G.Hour()
    NS.Print("gold: %s this run, %d of %d instances this hour", l and NS.Flipper.Money(l.kept) or "no run", n, G.CAP)
  end,
})
