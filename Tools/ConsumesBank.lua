-- BiSTools / Tools / ConsumesBank.lua - the consumes tool (NS.Consumes) from the bank: GET CONSUMES, and WHERE they are (22 Dec 2026).
--
-- Arn, 22 Dec: "i want to select get consumes and it gets the consume from my bank to my bags with a counter for it 10 of each 20 each
-- etc", then (his shot: the flask MISSING while Syndicator's tooltip says 1 in Mail, 4 Greater Cleric's in the Bank) "maybe we can
-- read what they read its either tsm or syndicator or baganator".
--
-- HOW TSM MOVES ITEMS (read in its Banking code 22 Dec - learned, nothing copied):
--   * one move = C_Container.SplitContainerItem(bag, slot, n) (the whole stack too), then C_Container.PickupContainerItem onto an EMPTY
--     slot it picked first (never onto a stack - that would swap), then ClearCursor;
--   * one move at a time from a coroutine that yields between moves; a move is DONE when the source slot's count has dropped to what
--     should be left (it looks again, it does not count events);
--   * no hardware click past the first press: nothing in a move is protected;
--   * on Forever (as retail) there is no BANK_CONTAINER (-1: the census says missing): the bank is tabs, bag ids after the bags and
--     the reagent bag (NUM_BAG_SLOTS + NumReagentBagSlots + 1, NumCharacterBankSlots of them); open/shut = BANKFRAME_OPENED/_CLOSED.
-- OURS: the same moves, one every C.GET_GAP s on C_Timer.After (only while a GET runs), the next only after the last left the bank AND shows in the bag; one that never lands
-- is tried again (C.GET_TRIES). The
-- tabs from C_Bank.FetchPurchasedBankTabIDs(Enum.BankType.Character), else TSM's range. Into bags 0..NUM_BAG_SLOTS that take
-- anything (a quiver or soul bag is skipped). Stops: bank shut, a fight, bags full, the cursor holding something, a move that never
-- lands (C.GET_WAIT looks), C.GET_MOST moves. Nothing here buys, sells, posts or mails.
--
-- PUT AWAY (shift-click GET) = the same moves the other way: a stack begun in the bank is filled up first, then empty slots. Never
-- C_Container.UseContainerItem: with the bank shut a moment too early that would DRINK the elixir.
--
-- WHERE: Syndicator's PUBLIC API only (Syndicator.API.GetInventoryInfoByItemID(id, sameConnectedRealm, sameFaction) -> { characters =
-- { { character, realmNormalized, bags, bank, mail, equipped, void, auctions, ... } }, guilds, warband }; GetCurrentCharacter()
-- -> "Name-realm"; IsReady()). Not there / not ready / an error = nothing (the page is as before). Asked once a second at most.
local _, NS = ...
local C, CD = NS.Consumes, NS.ConsumesData
if not C then return end

local function plain(v)
  if issecretvalue and issecretvalue(v) then return nil end
  return v
end
local function ask(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a, b, c = pcall(fn, ...)
  if not ok then return nil end
  return a, b, c
end
local function now() return (GetTime and GetTime()) or 0 end

--------------------------------------------------------------------
-- how many: the counter (Arn: "10 of each 20 each etc")
--------------------------------------------------------------------
C.GETS = { { "1 NIGHT", night = 1 }, { "2 NIGHTS", night = 2 }, { "5 EACH", each = 5 }, { "10 EACH", each = 10 }, { "20 EACH", each = 20 } }
--- The night's amount for a row (the bot's: 10 elixirs, 20 food, 1 flask...); k = the item shown.
function C.Need(row, k)
  k = k or row[3][1]
  return CD.ONE[k] and 1 or CD.FEW[k] or CD.NEED[row[1]] or 10
end
--- The counter's pick: index, { word, night | each }.
function C.GetPick(db)
  local i = tonumber(db and db.get) or 1
  if not C.GETS[i] then i = 1 end
  return i, C.GETS[i]
end
function C.GetStepBy(db, by)
  db.get = math.max(1, math.min(#C.GETS, C.GetPick(db) + by))
  if db.get == 1 then db.get = nil end
  return C.GetPick(db)
end
--- How many of a row to have in your bags.
function C.Target(row, db)
  local _, g = C.GetPick(db)
  return g.each or C.Need(row) * g.night
end
--- The rows short in your bags: { { row, keys (best first), want } }. have(k) = how many of item key k you carry.
function C.Short(db, have)
  local out = {}
  local cheap = db and db.cheap == true or false
  for _, row in ipairs(C.List(db) or {}) do
    local keys, n = C.Keys(row, cheap), 0
    for _, k in ipairs(keys) do n = n + (have(k) or 0) end
    local want = C.Target(row, db) - n
    if want > 0 then out[#out + 1] = { row = row, keys = keys, want = want } end
  end
  return out
end

--------------------------------------------------------------------
-- where: Syndicator
--------------------------------------------------------------------
C.whereKept = {}
--- What Syndicator knows of one item: { bags, bank, mail, alts } for this character (alts = every other one's bags + bank + mail,
--- same realm and side), or nil when it cannot say.
function C.WhereItem(id)
  if type(id) ~= "number" then return nil end
  local t = math.floor(now())
  if C.whereKept.at ~= t then C.whereKept = { at = t } end
  local hit = C.whereKept[id]
  if hit ~= nil then return hit or nil end
  local S = rawget(_G, "Syndicator")
  local api = type(S) == "table" and type(S.API) == "table" and S.API or nil
  local out = false
  if api and ask(api.IsReady) then
    local info = ask(api.GetInventoryInfoByItemID, id, true, true)
    local me = ask(api.GetCurrentCharacter)
    if type(info) == "table" and type(info.characters) == "table" and type(me) == "string" then
      out = { bags = 0, bank = 0, mail = 0, alts = 0 }
      for _, ch in ipairs(info.characters) do
        if type(ch) == "table" then
          local name, realm = ch.character, ch.realmNormalized
          local full = type(name) == "string" and (name .. ((type(realm) == "string" and realm ~= "") and ("-" .. realm) or "")) or nil
          local function n(v) return type(v) == "number" and v or 0 end
          if full == me or name == me then
            out.bags, out.bank, out.mail = out.bags + n(ch.bags), out.bank + n(ch.bank), out.mail + n(ch.mail)
          else
            out.alts = out.alts + n(ch.bags) + n(ch.bank) + n(ch.mail)
          end
        end
      end
    end
  end
  C.whereKept[id] = out
  return out or nil
end
--- A row's items together (C.Keys). nil = Syndicator cannot say.
function C.Where(keys)
  local sum
  for _, k in ipairs(keys) do
    local w = C.WhereItem((C.Item(k)))
    if w then
      sum = sum or { bags = 0, bank = 0, mail = 0, alts = 0 }
      for f, v in pairs(w) do sum[f] = sum[f] + v end
    end
  end
  return sum
end
--- For the GET line: how many of what is short sit in your bank / your mail (Syndicator). nil, nil = cannot say.
function C.ShortIn(db)
  local bank, mail, known = 0, 0, false
  for _, s in ipairs(C.Short(db, C.Count)) do
    local w = C.Where(s.keys)
    if w then
      known = true
      bank = bank + math.min(s.want, w.bank)
      mail = mail + math.min(s.want, w.mail)
    end
  end
  if not known then return nil, nil end
  return bank, mail
end

--------------------------------------------------------------------
-- the bank, open or not
--------------------------------------------------------------------
C.bankOpen = false
C.bank = CreateFrame("Frame")
C.bank:RegisterEvent("BANKFRAME_OPENED")
C.bank:RegisterEvent("BANKFRAME_CLOSED")
C.bank:SetScript("OnEvent", function(_, ev) C.bankOpen = ev == "BANKFRAME_OPENED" end)

local function bagsTop() return tonumber(rawget(_G, "NUM_BAG_SLOTS")) or 4 end
--- Your bags (the ones that take anything are found when moving).
function C.Bags()
  local out = {}
  for b = 0, bagsTop() do out[#out + 1] = b end
  return out
end
--- Your bank's bag ids: the tabs you bought, else after the bags and the reagent bag (TSM's way). Never a bag of yours.
function C.BankBags()
  local B, E = rawget(_G, "C_Bank"), rawget(_G, "Enum")
  local kind = type(E) == "table" and type(E.BankType) == "table" and E.BankType.Character or nil
  local ids = kind ~= nil and type(B) == "table" and ask(B.FetchPurchasedBankTabIDs, kind) or nil
  local out = {}
  if type(ids) == "table" then
    for _, id in ipairs(ids) do if type(id) == "number" and id > bagsTop() then out[#out + 1] = id end end
  end
  if #out > 0 then return out end
  local K = rawget(_G, "Constants")
  local inv = type(K) == "table" and type(K.InventoryConstants) == "table" and K.InventoryConstants or {}
  local first = bagsTop() + (tonumber(inv.NumReagentBagSlots) or 1) + 1
  for b = first, first + (tonumber(inv.NumCharacterBankSlots) or 6) - 1 do out[#out + 1] = b end
  return out
end

local K = function() return rawget(_G, "C_Container") or {} end
local function slots(bag) return tonumber(plain(ask(K().GetContainerNumSlots, bag))) or 0 end
-- one slot: id, count, locked (nil = empty or cannot say)
local function slot(bag, s)
  local t = ask(K().GetContainerItemInfo, bag, s)
  if type(t) ~= "table" then return nil end
  local id, n = plain(t.itemID), plain(t.stackCount)
  if type(id) ~= "number" or type(n) ~= "number" then return nil end
  return id, n, plain(t.isLocked) and true or false
end
local function empty(bag, s) return ask(K().GetContainerItemID, bag, s) == nil and ask(K().GetContainerItemInfo, bag, s) == nil end
--- What your bags hold: { [item id] = count }.
function C.BagCounts()
  local out = {}
  for _, b in ipairs(C.Bags()) do
    for s = 1, slots(b) do
      local id, n = slot(b, s)
      if id then out[id] = (out[id] or 0) + n end
    end
  end
  return out
end
--- Where each item sits in these bags: { [item id] = { { bag, slot, n, locked }, ... } }.
function C.Index(bags)
  local out = {}
  for _, b in ipairs(bags) do
    for s = 1, slots(b) do
      local id, n, locked = slot(b, s)
      if id then out[id] = out[id] or {} table.insert(out[id], { bag = b, slot = s, n = n, locked = locked }) end
    end
  end
  return out
end
function C.BankIndex() return C.Index(C.BankBags()) end
--- An empty slot in a bag (yours, or these) that takes anything: bag, slot (nil = full).
function C.FreeSlot(bags)
  for _, b in ipairs(bags or C.Bags()) do
    local _, family = ask(K().GetContainerNumFreeSlots, b)
    if b == 0 or plain(family) == 0 or family == nil then
      for s = 1, slots(b) do if empty(b, s) then return b, s end end
    end
  end
  return nil
end

--------------------------------------------------------------------
-- GET CONSUMES
--------------------------------------------------------------------
C.GET_GAP = 0.25            -- seconds between looks while getting (TSM: a frame; ours: a quarter second)
C.GET_WAIT = 12             -- looks a move may take to land (3 s) before we try it again
C.GET_TRIES = 3             -- tries in a row that may fail before we stop
C.GET_MOST = 80             -- moves in one GET at most
C.getting = nil             -- the run: { db, put, moved, steps, waits, tries, pending = { bag, slot, id, n, left, to = { bag, slot, n } } }

local function later(g) C_Timer.After(C.GET_GAP, function() if C.getting == g then C.GetStep() end end) end
local function stop(words) C.getting = nil C.Say(words) return false end
local function cursor() return ask(rawget(_G, "GetCursorInfo")) end
local function so(g) return (g.put and "PUT AWAY " or "GOT ") .. g.moved end

--- The same moves for another list (Bank.lua, 23 Dec): next(g) answers what nextGet below answers; put = bags to bank. Pressed while one runs = STOP.
function C.Carry(next, put)
  if C.getting then return stop("STOPPED - " .. so(C.getting)) end
  if type(next) ~= "function" then return false end
  if C.Fighting() then C.Say("NOT IN A FIGHT") return false end
  if not C.bankOpen then C.Say("OPEN YOUR BANK FIRST") return false end
  if cursor() ~= nil then C.Say("PUT DOWN WHAT YOUR CURSOR HOLDS") return false end
  C.getting = { next = next, put = put and true or nil, moved = 0, steps = 0, waits = 0, tries = 0 }
  C.GetStep()
  return true
end
--- Start (or, while one runs, stop) getting your list from the bank into your bags. put = the other way: PUT AWAY (Arn, 22 Dec: "need
--- a put to put them away in the bank when done maybe a shift click on get"): everything on your list, but for a hunter's arrows.
function C.GetConsumes(db, put)
  if C.getting then return stop("STOPPED - " .. so(C.getting)) end
  if C.Fighting() then C.Say("NOT IN A FIGHT") return false end
  if not C.bankOpen then C.Say("OPEN YOUR BANK FIRST") return false end
  if not C.List(db) then return false end
  if cursor() ~= nil then C.Say("PUT DOWN WHAT YOUR CURSOR HOLDS") return false end
  C.getting = { db = db, put = put and true or nil, moved = 0, steps = 0, waits = 0, tries = 0 }
  C.GetStep()
  return true
end

--- The next move of a GET: from = { bag, slot, n }, id, how many, to bag, to slot, how many lie there. nil = none left; nil, words = no room.
local function nextGet(g)
  local have, bank = C.BagCounts(), C.BankIndex()
  for _, s in ipairs(C.Short(g.db, function(k) return have[(C.Item(k))] or 0 end)) do
    for _, k in ipairs(s.keys) do
      local id = C.Item(k)
      for _, at in ipairs(bank[id] or {}) do
        if not at.locked then
          local bag, to = C.FreeSlot()
          if not bag then return nil, "BAGS FULL" end
          return at, id, math.min(at.n, s.want), bag, to, 0
        end
      end
    end
  end
end
--- The next move of a PUT AWAY: a stack begun in the bank is filled first, then an empty slot.
local function nextPut(g)
  local cheap, mine, bank = g.db and g.db.cheap == true, C.Index(C.Bags()), C.BankIndex()
  for _, row in ipairs(C.List(g.db) or {}) do
    for _, k in ipairs(row[1] ~= "ammo" and C.Keys(row, cheap) or {}) do
      local id = C.Item(k)
      for _, at in ipairs(mine[id] or {}) do
        if not at.locked then
          local most = tonumber(plain(ask(C_Item and C_Item.GetItemMaxStackSizeByID, id))) or 1
          for _, b in ipairs(bank[id] or {}) do
            if not b.locked and b.n < most then return at, id, math.min(at.n, most - b.n), b.bag, b.slot, b.n end
          end
          local bag, to = C.FreeSlot(C.BankBags())
          if not bag then return nil, "BANK FULL" end
          return at, id, at.n, bag, to, 0
        end
      end
    end
  end
end

--- One look: wait for the last move to land, then the next move (or the end).
function C.GetStep()
  local g = C.getting
  if not g then return end
  if not C.bankOpen then return stop("BANK CLOSED - " .. so(g)) end
  if C.Fighting() then return stop("A FIGHT - STOPPED, " .. so(g)) end
  local p = g.pending
  if p then
    local id, n, locked = slot(p.bag, p.slot)
    local there, got = slot(p.to.bag, p.to.slot)
    -- (gone from the one AND there in the other: Arn, 22 Dec, "THE GAME DID NOT MOVE IT - GOT 20", a second press got the rest. With
    -- the first half alone the next one could be aimed at the same slot, which does not look full yet)
    if id == p.id and (locked or n > p.left) or there ~= p.id or got < p.to.n + p.n then
      g.waits = g.waits + 1
      if g.waits <= C.GET_WAIT then return later(g) end
      g.tries = g.tries + 1
      if cursor() ~= nil then ask(rawget(_G, "ClearCursor")) end
      if g.tries >= C.GET_TRIES then return stop("THE GAME DID NOT MOVE IT - " .. so(g)) end
      g.pending, g.waits = nil, 0                                     -- (looked at afresh: what is to move is counted again)
      return later(g)
    end
    g.moved, g.pending, g.waits, g.tries = g.moved + p.n, nil, 0, 0
  end
  if g.steps >= C.GET_MOST then return stop(so(g) .. " - PRESS IT AGAIN FOR MORE") end
  if cursor() ~= nil then return stop("YOUR CURSOR HOLDS SOMETHING - " .. so(g)) end
  local at, id, n, bag, to, lies = (g.next or g.put and nextPut or nextGet)(g)
  if not at then
    if id then return stop(id .. " - " .. so(g)) end
    if g.put then return stop(g.moved > 0 and (so(g) .. " IN THE BANK") or "NOTHING OF IT IN YOUR BAGS") end
    return stop(g.moved > 0 and (so(g) .. " FROM THE BANK") or "NOTHING OF IT IN THE BANK")
  end
  local Kc = K()
  if n < at.n then ask(Kc.SplitContainerItem, at.bag, at.slot, n) else ask(Kc.PickupContainerItem, at.bag, at.slot) end
  if cursor() ~= nil then ask(Kc.PickupContainerItem, bag, to) end
  if cursor() ~= nil then ask(rawget(_G, "ClearCursor")) end
  g.pending = { bag = at.bag, slot = at.slot, id = id, n = n, left = at.n - n, to = { bag = bag, slot = to, n = lies } }
  g.steps = g.steps + 1
  C.Say((g.put and "PUTTING AWAY... " or "GETTING... ") .. (g.moved + n))
  return later(g)
end
