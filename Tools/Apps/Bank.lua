-- BiSTools / Tools / Apps / Bank.lua - the bank in the phone (dev/APPS.md; 23 Dec 2026): put away, get what tonight needs, find a thing; away from
-- the bank what was in it. The work is Bank.lua's and ConsumesBank.lua's.
local _, NS = ...
local DP, R = NS.DeckPages, NS.Registry
if not (DP and DP.App) then return end

DP.App.bank = function()
  local BK, C = NS.Bank, NS.Consumes
  local PIC = "Interface\\Icons\\"
  local function cdb() return R:DBFor(R:Get("consumes")) end
  local function list() return R:Enabled("consumes") and C.List(cdb()) or nil end
  local function stacks(n) return n .. (n == 1 and " stack" or " stacks") end
  local function carried() local n = 0 for _, row in ipairs(list() or {}) do if row[1] ~= "ammo" then for _, k in ipairs(C.Keys(row, cdb().cheap == true)) do n = n + (C.Count(k) or 0) end end end return n end
  local function short() local n = 0 for _, s in ipairs(list() and C.Short(cdb(), C.Count) or {}) do n = n + s.want end return n end
  local function ago(at)
    local s = math.max(0, (GetServerTime and GetServerTime() or 0) - (at or 0))
    return s < 3600 and math.max(1, math.floor(s / 60)) .. " MIN AGO" or s < 86400 and math.floor(s / 3600) .. " H AGO" or math.floor(s / 86400) .. " D AGO"
  end
  local function lower(w) return w:sub(1, 1) .. w:sub(2):lower() end      -- (ConsumesBank speaks in capitals)
  local function stop() return { word = "STOP", peek = true, chip = true, fn = function() C.Carry() end } end

  return {
    name = "Bank",
    page = {
      title = function() return "Bank" end,
      kicker = function()
        if C.getting then return C.Said() or "MOVING" end
        if BK.Open() then return "AT THE BANK" end
        local k = BK.Kept()
        return k and "LAST LOOK " .. ago(k.at) or "NOT AT THE BANK"
      end,
      tour = { { text = "At the bank one press puts your consumables or your cloth and herbs away, or gets what tonight needs.", note = "Away from it, search what is in it." } },
      find = function()
        return { hint = "find in your banks", get = function() return BK.typed or "" end, set = function(w) BK.typed = w ~= "" and w or nil end, enter = function(w) BK.typed = w ~= "" and w or nil end }
      end,
      boxes = function()
        if BK.typed then return nil end
        local k = BK.Kept()
        local f = NS.Mail.Free()
        return { { "BANK FREE", k and k.free .. "/" .. k.slots or "-", k and k.free <= 3 and "warn" or "ink2" }, { "BAG SLOTS", f, f <= 3 and "warn" or "ink2" } }
      end,
      rows = function()
        local out = {}
        if BK.typed then
          local l, more = BK.Find(BK.typed)
          for _, x in ipairs(l) do
            out[#out + 1] = { text = x.name, sub = x.who and "in the bank of " .. x.who or "in this bank", right = "x" .. x.n, pic = BK.Pic(x.id), card = "found",
              act = BK.Open() and not x.who and (C.getting and stop() or { word = "GET", peek = true, chip = true, tip = "One stack into your bags", fn = function() BK.GetOne(x.id) end }) or nil }
          end
          if more > 0 then out[#out + 1] = { text = more .. " more: type a little more of the name", ink = "dim", card = "found", flush = true } end
          if #out == 0 then out[1] = { text = BK.Kept() and "Nothing by that name in your banks" or "Open your bank once: then this knows it", ink = "dim" } end
          return out
        end
        if BK.Open() then
          if not C.getting and C.Said() then out[#out + 1] = { text = lower(C.Said()), ink = "good", card = "said", flush = true } end
          local goods, n = BK.Goods()
          if list() then
            local have, need = carried(), short()
            local _, g = C.GetPick(cdb())
            out[#out + 1] = { head = true, text = "Raid consumables", card = "cons" }
            out[#out + 1] = { text = "Get what you need", sub = need == 0 and "you have it all" or need .. " short", right = lower(g[1]), pic = PIC .. "INV_Potion_54", card = "cons",
              act = need > 0 and { word = "GET", peek = true, chip = true, fn = function() C.GetConsumes(cdb()) end } or nil,
              less = { word = "-", fn = function() C.GetStepBy(cdb(), -1) end }, more = { word = "+", fn = function() C.GetStepBy(cdb(), 1) end }, tip = "- / + = how many to have: a night's, two, or so many of each" }
            out[#out + 1] = { text = "Put them away", sub = have == 0 and "none on you" or have .. " on you", pic = PIC .. "INV_Crate_03", card = "cons",
              act = have > 0 and { word = "PUT", peek = true, chip = true, fn = function() C.GetConsumes(cdb(), true) end } or nil }
          end
          out[#out + 1] = { head = true, text = "Cloth, herbs, ore", card = "goods" }
          out[#out + 1] = { text = n > 0 and "Put " .. stacks(n) .. " away" or "Nothing to put away", sub = n > 0 and "but what you keep, below" or nil, pic = PIC .. "INV_Fabric_Linen_01", card = "goods",
            act = n > 0 and { word = "PUT", peek = true, chip = true, fn = BK.PutGoods } or nil }
          for _, g in ipairs(goods) do
            out[#out + 1] = { text = g.name, sub = g.mine and "stays with you" or "goes", right = "x" .. g.n, pic = BK.Pic(g.id), ink = g.mine and "dim" or nil, card = "goods",
              act = { word = g.mine and "LET GO" or "KEEP", peek = true, fn = function() BK.Mine(g.id, not g.mine) end }, tip = g.mine and "Put it away with the rest again" or "Keep this in your bags, now and next time" }
          end
          NS.Mail.GuestRows(BK.guests, out)
        else
          local k = BK.Kept()
          if not k then return { { text = "Open your bank once: then this knows what is in it", ink = "dim" } } end
          out[1] = { head = true, text = "In your bank", card = "in" }
          local l = {}
          for id, x in pairs(k.items) do l[#l + 1] = { id = id, n = x[1], name = BK.Name(id) or x[2] or "Item " .. id } end
          table.sort(l, function(a, b) return a.name < b.name end)
          for _, x in ipairs(l) do out[#out + 1] = { text = x.name, right = "x" .. x.n, pic = BK.Pic(x.id), card = "in" } end
          if #l == 0 then out[2] = { text = "Nothing", ink = "dim", card = "in" } end
        end
        return out
      end,
      big = function()
        if C.getting then return { word = "STOP", tip = "What is moved stays moved", fn = function() C.Carry() end } end
        if not BK.Open() then return NS.Notices.Way("TAKE ME TO THE BANK", "bank") end
        if BK.typed then return nil end
        local have = list() and carried() or 0
        if have > 0 then return { word = "PUT " .. have .. " CONSUMES AWAY", fn = function() C.GetConsumes(cdb(), true) end } end
        local _, n = BK.Goods()
        if n > 0 then return { word = "PUT " .. n .. (n == 1 and " STACK AWAY" or " STACKS AWAY"), fn = BK.PutGoods } end
      end,
      keys = function() return BK.typed and { { word = "CLEAR", peek = true, fn = function() BK.typed = nil end } } or {} end,
    },
  }
end
