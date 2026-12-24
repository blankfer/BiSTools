-- BiSTools / Tools / Bank.lua - YOUR BANK IN THE PHONE (NS.Bank, 23 Dec 2026; Arn: "now do mail and bank"). The page: Apps/Bank.lua.
-- The moving is ConsumesBank.lua's (seen working 22 Dec): one press, then a stack at a time, STOP, a fight or a shut bank ends it, nothing is ever USED.
-- Here: one more thing to put away (cloth, herbs, ore...: the game's own "trade goods", but what you KEEP with you and what is on your consumables
--   list), one stack out of the bank, and WHAT IS IN IT for when you are not there, each character's.
-- LEAN: events only; the bank is counted when it opens and when your bags changed while it is open.
local _, NS = ...
local R, DP, C = NS.Registry, NS.DeckPages, NS.Consumes
local BK = { LOOK = 0.4, GOODS = 7, GEAR = { [2] = true, [3] = true }, FOUND = 14 }      -- (GEAR = trade goods that are used, not kept: explosives and devices)
NS.Bank = BK

local function plain(v) if v == nil or (issecretvalue and issecretvalue(v)) then return nil end return v end
local function G(n) return rawget(_G, n) end
local function ask(fn, ...)
  if type(fn) ~= "function" then return nil end
  local t = { pcall(fn, ...) }
  if not t[1] then return nil end
  return plain(t[2]), plain(t[3]), plain(t[4]), plain(t[5]), plain(t[6]), plain(t[7]), plain(t[8])
end
local function num(v) return type(v) == "number" and v or nil end
local function deck() local T = G("BiSTheme") local D = T and T.Deck return D and D.Notify and D or nil end
local function dirty() local D = deck() if D then D.Dirty(true) end end
function BK.DB()
  local db = R:DBFor(R:Get("bank"))
  db.chars, db.mine = type(db.chars) == "table" and db.chars or {}, type(db.mine) == "table" and db.mine or {}
  return db
end
function BK.Name(id) local I = G("C_Item") local n = ask(I and I.GetItemNameByID, id) return type(n) == "string" and n ~= "" and n or nil end
function BK.Pic(id) local I = G("C_Item") return ask(I and I.GetItemIconByID or G("GetItemIcon"), id) end
function BK.Open() return C.bankOpen and true or false end

---------------------------------------------------------------------------------------------------------------------------------
-- CLOTH, HERBS, ORE
---------------------------------------------------------------------------------------------------------------------------------
local function onList()                                      -- (your raid consumables: they have their own button)
  local out, db = {}, R:DBFor(R:Get("consumes"))
  for _, row in ipairs(R:Enabled("consumes") and C.List(db) or {}) do for _, k in ipairs(C.Keys(row, db.cheap == true)) do local id = C.Item(k) if id then out[id] = true end end end
  return out
end
function BK.IsGoods(id)
  local I = G("C_Item")
  local _, _, _, _, _, class, sub = ask(I and I.GetItemInfoInstant or G("GetItemInfoInstant"), id)
  return class == BK.GOODS and not BK.GEAR[sub or 0]
end
--- What of it is in your bags: { { id, n, stacks, name, mine } }, most stacks first; how many stacks would go.
function BK.Goods()
  local out, stacks, list = {}, 0, onList()
  local mine = BK.DB().mine
  for id, at in pairs(C.Index(C.Bags())) do
    if not list[id] and BK.IsGoods(id) then
      local g = { id = id, n = 0, stacks = #at, name = BK.Name(id) or "Item " .. id, mine = mine[id] }
      for _, a in ipairs(at) do g.n = g.n + a.n end
      out[#out + 1] = g
      if not g.mine then stacks = stacks + #at end
    end
  end
  table.sort(out, function(a, b) if a.stacks ~= b.stacks then return a.stacks > b.stacks end return a.name < b.name end)
  return out, stacks
end
--- This one stays with you (or not any more), for all your characters.
function BK.Mine(id, on) BK.DB().mine[id] = on and true or nil dirty() end
local function most(id) local I = G("C_Item") return num(ask(I and I.GetItemMaxStackSizeByID, id)) or 1 end
--- One of these ids from there to here: a stack begun is filled up first, then an empty slot (ConsumesBank.lua's order).
local function move(from, to, ids)
  local have, lies = C.Index(from), C.Index(to)
  for _, id in ipairs(ids) do
    for _, at in ipairs(have[id] or {}) do
      if not at.locked then
        for _, b in ipairs(lies[id] or {}) do
          if not b.locked and b.n < most(id) then return at, id, math.min(at.n, most(id) - b.n), b.bag, b.slot, b.n end
        end
        local bag, slot = C.FreeSlot(to)
        if not bag then return nil, to[1] == 0 and "BAGS FULL" or "BANK FULL" end
        return at, id, at.n, bag, slot, 0
      end
    end
  end
end
--- Your press: all of it into the bank (pressed again = STOP).
function BK.PutGoods()
  return C.Carry(function()
    local ids = {}
    for _, g in ipairs((BK.Goods())) do if not g.mine then ids[#ids + 1] = g.id end end
    return move(C.Bags(), C.BankBags(), ids)
  end, true)
end
--- Your press: one stack of this out of the bank (the biggest).
function BK.GetOne(id)
  local gone
  return C.Carry(function()
    if gone then return nil end
    local best
    for _, at in ipairs(C.BankIndex()[id] or {}) do if not at.locked and (not best or at.n > best.n) then best = at end end
    if not best then return nil end
    local bag, slot = C.FreeSlot()
    if not bag then return nil, "BAGS FULL" end
    gone = true
    return best, id, best.n, bag, slot, 0
  end)
end

---------------------------------------------------------------------------------------------------------------------------------
-- WHAT IS IN IT
---------------------------------------------------------------------------------------------------------------------------------
--- Count the open bank: { at, free, slots, items = { [id] = { n, name } } }. An empty answer from a bank that is still coming in is not kept.
function BK.Count()
  BK.due = nil
  if not C.bankOpen then return end
  local bags = C.BankBags()
  local k, K = { at = num(ask(G("GetServerTime"))) or 0, free = 0, slots = 0, items = {} }, G("C_Container") or {}
  for _, b in ipairs(bags) do k.slots, k.free = k.slots + (num(ask(K.GetContainerNumSlots, b)) or 0), k.free + (num(ask(K.GetContainerNumFreeSlots, b)) or 0) end
  if k.slots == 0 then return end
  for id, at in pairs(C.Index(bags)) do
    local n = 0
    for _, a in ipairs(at) do n = n + a.n end
    k.items[id] = { n, BK.Name(id) }
  end
  BK.DB().chars[NS.Mail.Me()] = k
  dirty()
  return k
end
function BK.Kept(name) local k = BK.DB().chars[name or NS.Mail.Me()] return type(k) == "table" and type(k.items) == "table" and k or nil end
--- In the bank by name, yours first: { { id, n, name, who (nil = this character) } }, the first BK.FOUND, and how many more there are.
function BK.Find(words)
  words = (words or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
  local out, me = {}, NS.Mail.Me()
  if words == "" then return out, 0 end
  for who, k in pairs(BK.DB().chars) do
    for id, x in pairs(BK.Kept(who) and k.items or {}) do
      local name = BK.Name(id) or x[2]
      if name and name:lower():find(words, 1, true) then out[#out + 1] = { id = id, n = x[1], name = name, who = who ~= me and who or nil } end
    end
  end
  table.sort(out, function(a, b)
    if (a.who == nil) ~= (b.who == nil) then return a.who == nil end
    if a.name ~= b.name then return a.name < b.name end
    return (a.who or "") < (b.who or "")
  end)
  local more = math.max(0, #out - BK.FOUND)
  for i = #out, BK.FOUND + 1, -1 do out[i] = nil end
  return out, more
end
--- How many of an item lie in this character's bank, and when we looked (nil = never seen).
function BK.Has(id) local k = BK.Kept() if not k then return nil end return k.items[id] and k.items[id][1] or 0, k.at end

BK.guests = {}
function BK.Guest(key, def) return NS.Mail.GuestList(BK.guests, key, def) end

function BK.Shut() DP.Left("bank") C.bankOpen, BK.typed = false, nil DP.VisitEnd("bank") dirty() end
BK.ev = CreateFrame("Frame")
for _, e in ipairs({ "BANKFRAME_OPENED", "BANKFRAME_CLOSED", "BAG_UPDATE_DELAYED" }) do pcall(BK.ev.RegisterEvent, BK.ev, e) end
BK.ev:SetScript("OnEvent", function(_, e)
  if not NS.DB() or not R:Enabled("bank") then return end
  if e == "BANKFRAME_CLOSED" then return BK.Shut() end
  if e == "BANKFRAME_OPENED" then
    C.said = nil
    DP.Stand("bank", "Banker", BK.Shut, "Bank", "Interface\\Icons\\INV_Misc_Bag_10")
    if BK.DB().stay ~= true then DP.Visit("bank") end
  elseif not C.bankOpen then return end
  if not BK.due then BK.due = true C_Timer.After(BK.LOOK, BK.Count) end
end)

R:Register({
  name = "bank",
  desc = "your bank in the phone: put consumables, cloth and herbs away, get tonight's, find what is in it",
  usage = "/bist bank [name of a thing]",
  defaults = {},
  defaultOff = true,
  options = {
    { kind = "toggle", label = "opens at the bank", help = "The phone opens on Bank when you open your bank, and goes back to what it was when you close it.",
      get = function(db) return db.stay ~= true end, set = function(db, on) db.stay = not on and true or nil end },
  },
  OnSlash = function(_, _, args)
    args = tostring(args or "")
    BK.typed = args ~= "" and args or nil
    if DP.OpenApp("bank") then return end
    if args == "" then return NS.Print("bank: /bist bank <name of a thing>") end
    local l = BK.Find(args)
    if #l == 0 then NS.Print("bank: nothing by that name") end
    for _, x in ipairs(l) do NS.Print("  %s x%d%s", x.name, x.n, x.who and " - " .. x.who or "") end
  end,
})
