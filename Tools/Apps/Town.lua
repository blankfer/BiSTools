-- BiSTools / Tools / Apps / Town.lua - the town in the phone (dev/APPS.md; 23 Dec 2026): what there is to do here, how far, the way to one or
-- to all of it; at an open shop what can be done right there. Below: what to keep in your bags, what it looks for. The work is Town.lua's.
local _, NS = ...
local DP = NS.DeckPages
if not (DP and DP.App) then return end

DP.App.town = function()
  local TN = NS.Town
  local function list() return TN.Here() and TN.List() or {} end
  local function yards(t) local p = TN.Place(t) return p and p.d and ("%d yd"):format(math.floor(p.d + 0.5)) or nil end
  local function near()                                    -- the list, nearest first (those nobody knows a place for last, in their own order)
    local l, at = list(), {}
    for i, t in ipairs(l) do local p = TN.Place(t) at[t] = { p and p.d or math.huge, i } end
    table.sort(l, function(a, b) if at[a][1] ~= at[b][1] then return at[a][1] < at[b][1] end return at[a][2] < at[b][2] end)
    return l
  end
  local function mine(l) local n = 0 for _, t in ipairs(l) do if not t.guest then n = n + 1 end end return n end
  local function deck() return BiSTheme.Deck end
  local function ring() local D = deck() return D.RingIn and D.RingIn("shop") end

  return {
    name = "Town",
    badge = function() local n = TN.Here() and TN.now and mine(TN.now) or 0 return n > 0 and n or nil end,
    page = {
      title = function() return TN.Here() and TN.Name() or "Town" end,
      kicker = function()
        if TN.CanGo() and not NS.NavFind.Ready() and NS.NavFind.reading then return ("READING THE MAP %d%%"):format(NS.NavFind.Share() * 100) end
        if TN.at and TN.at.ready then return "AT THE SHOP" end
        if not TN.Here() then return "NOT IN A TOWN" end
        local n = mine(list())
        return n == 0 and "ALL DONE" or n .. " TO DO"
      end,
      tour = { { text = "You walk into a town: one card says what there is to do. Here is the list, with the way to each.",
        note = "At a shop one button sells your greys, repairs and buys what your spells use up. Only when you press it." } },
      boxes = function()
        local D = deck()
        local worst = D.Gear()
        local _, free = D.Bags()
        return { { "WORST PIECE", worst and worst .. "%" or "-", worst and worst <= TN.WORN and "warn" or "good" }, { "FREE SLOTS", free and tostring(free) or "-", free and free <= TN.ROOM and "warn" or "good" } }
      end,
      rows = function()
        local out, shop = {}, false
        if TN.at and TN.at.ready then
          local offers = TN.Offers()
          local _, _, said = ring()
          said = said or TN.did and TN.did.at == TN.at and TN.did.words
          shop = #offers > 0 or said
          if shop then out[#out + 1] = { head = true, text = TN.vendor or "At this shop", card = "shop", cardInk = "gold" } end
          if said then out[#out + 1] = { text = said, ink = "good", card = "shop", flush = true } end
          do
            for _, o in ipairs(offers) do
              out[#out + 1] = { text = o.title, sub = o.sub or o.gain and "only the grey ones" or "all your gear", right = o.gain and "+" .. TN.Money(o.gain) or TN.Money(o.cost), ink = o.gain and "good" or nil, pic = o.pic, card = "shop",
                act = { word = o.word, peek = true, chip = true, tip = o.word .. ": your press, for this price", fn = function() local w = TN.Do(o.key, o.cost or 0) TN.did = { at = TN.at, words = w } deck().Dirty(true) end } }
            end
          end
        end
        if TN.Here() and not shop then
          local l = near()
          out[#out + 1] = { head = true, text = #l == 0 and "Nothing to do here" or "To do", card = "todo", cardInk = #l > 0 and "gold" or nil }
          local r = TN.round
          for _, t in ipairs(l) do
            local on = r and r.key == t.key
            local row = { text = t.title, pic = t.pic, card = "todo", ink = on and "gold" or nil, sub = on and "on the way" or t.sub or (t.number and t.number .. " " or "") .. (t.line or ""), right = yards(t), gone = function() TN.Dismiss(t.key, t.look, t.more) end }
            if TN.CanGo() and (t.words or t.item or t.place) then row.act = { word = "GO", peek = true, fn = function() TN.Go(t) end } row.verb = "GO"
            elseif t.app then row.act = { word = "OPEN", peek = true, fn = function() DP.OpenApp(t.app) end } row.verb = "OPEN" end
            out[#out + 1] = row
          end
          local put = TN.Hidden()
          if put > 0 then out[#out + 1] = { text = put .. " put away", card = "todo", ink = "dim", flush = true, verb = "SHOW", act = { word = "SHOW", peek = true, fn = TN.Back } } end
          if #l > 0 and not TN.CanGo() then                 -- (what is missing, and the key that gets it)
            if NS.Registry:Enabled("nav") then out[#out + 1] = NS.Data.Need("The way there", "Nav needs QuestieDB for it", "todo")
            else out[#out + 1] = { text = "The way there", sub = "With the Nav app", card = "todo", verb = "NAV", act = { word = "NAV", peek = true, tip = "Its page in the store", fn = function() deck().StoreOpen("set:BiSTools:nav") end } } end
          end
        end
        local keeps = TN.Keeps()
        if #keeps > 0 then
          out[#out + 1] = { head = true, text = "Keep in your bags", card = "keep" }
          for _, k in ipairs(keeps) do
            out[#out + 1] = { text = k.name, sub = k.want == 0 and "never asked for" or "you have " .. k.have, right = tostring(k.want), pic = nil, card = "keep", tip = "How many you want to have. The town card asks at a third of it, the shop fills it up. 0 = never.",
              less = { word = "-", fn = function() TN.Keep(k.item, -1) end }, more = { word = "+", fn = function() TN.Keep(k.item, 1) end } }
          end
        end
        out[#out + 1] = { head = true, text = "What it looks for", card = "looks" }
        for _, x in ipairs(TN.looks) do
          local is = not TN.DB().off[x.key]
          out[#out + 1] = { text = x.name, sub = x.key == "quests" and not NS.NavFind.Lib() and "Needs QuestieDB" or x.about, sw = is, card = "looks", act = { word = is and "off" or "on", peek = true, fn = function() TN.Switch(x.key, not is) end } }
        end
        return out
      end,
      big = function()
        local o, _, said = ring()
        if o and not said then return { word = o.row[1].word, tip = o.need, fn = function() deck().RingRow(1) end } end
        if TN.at and TN.at.ready and not said then
          local offers, cost, gain = TN.Offers()
          if #offers > 1 then return { word = "DO ALL  " .. (cost > 0 and TN.Money(cost) or "+" .. TN.Money(gain)), tip = "Everything in the list above, for this price", fn = function() TN.did = { at = TN.at, words = TN.Do(nil, cost) } deck().Dirty(true) end } end
          if #offers == 1 then return nil end
        end
        if TN.round then return { word = "NEXT ONE", tip = "Leave this one, on to the next nearest", fn = TN.Skip } end
        local n = mine(list())
        if n >= 2 and TN.CanGo() then return { word = "TAKE ME TO ALL " .. n, tip = "The nearest first, the next one as soon as one is done", fn = TN.Round } end
      end,
      keys = function() return TN.round and { { word = "END", peek = true, tip = "Stop the round", fn = function() TN.End() end } } or {} end,
    },
  }
end
