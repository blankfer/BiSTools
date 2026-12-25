-- BiSTools / Tools / Apps / Flip.lua - the flip tool in the phone (dev/APPS.md), Arn's pick A (21 Dec 2026,
-- https://claude.ai/artifact/9LuBF6pr1fq3XTsfdWQPGH): ONE PAGE, top to bottom. The verdict on top (in the black / in the red), the item
-- you want and how many (type its name: it fills in), then the steps, each with its button: BUY (every material, its price, TSM's
-- percent, how many to buy - FIND puts it in the auction house search), MAKE, DISENCHANT (one click each), MAKE, and WHERE TO STOP.
-- All the sums are NS.Flipper's (F.Plan); this file only says them. Buying and posting stay your own clicks at the auction house.
local _, NS = ...
local DP = NS.DeckPages
if not (DP and DP.App) then return end

DP.App.flip = function(tool, db)
  local F = NS.Flipper
  local typed = ""
  local function goal() local d = db() return F.Known(d.goal) and d.goal or F.GOAL end
  local function turning() return F.TURNIN[goal()] ~= nil end
  local function count()
    local d = db()
    if turning() then return math.max(1, math.min(F.MOST, tonumber(d.turns) or 1)) end
    return math.max(1, math.min(F.MOST, tonumber(d.n) or F.COUNT))
  end
  local function pay() local g = db().get return type(g) == "table" and tonumber(g[goal()]) or nil end
  local kept
  local function plan()                                   -- (one plan a moment: a paint asks several times)
    local at = GetTime and GetTime() or 0
    if kept and kept.at == at and kept.goal == goal() and kept.n == count() then return kept.plan end
    kept = { at = at, goal = goal(), n = count(), plan = turning() and F.TurnPlan(goal(), count(), pay()) or F.Plan(goal(), count()) }
    return kept.plan
  end
  local function money(c) return c and ((c >= 0 and "+" or "") .. F.Money(c)) or "-" end
  local function pick(id) local d = db() d.goal = id typed = "" kept = nil F.said = nil end
  local function by(k) db()[turning() and "turns" or "n"] = math.max(1, math.min(F.MOST, count() + k)) kept = nil end
  local function payBy(k)
    local d, c = db(), math.max(0, math.min(F.GET_MOST, (pay() or 0) + k * 10000))
    if type(d.get) ~= "table" then d.get = {} end
    d.get[goal()] = c > 0 and c or nil
    kept = nil
  end
  local function step(k) return (IsShiftKeyDown and IsShiftKeyDown()) and 10 * k or k end
  local function matches()
    local out, w = {}, typed:lower()
    local function look(id, also)
      local n = F.Name(id)
      local at = n:lower():find(w, 1, true) or also and also:lower():find(w, 1, true)
      if at then out[#out + 1] = { id = id, name = n, first = at == 1 } end
    end
    for id in pairs(F.MAKE) do look(id) end
    for id, t in pairs(F.TURNIN) do look(id, F.Name(t.parts[1][1])) end     -- (typed by its Libram too)
    table.sort(out, function(a, b) if a.first ~= b.first then return a.first end return a.name < b.name end)
    return out
  end
  local function deAct(x)
    local bag, slot = F.NextIn(x)
    local P = NS.Proc
    if not (bag and P and P.SpellName) then return nil end
    return { word = "DISENCHANT", spell = P.SpellName(), bag = bag, slot = slot, tip = "The next " .. F.Name(x) .. " in your bags",
      ok = function()
        local K = C_Container or {}
        local fine, id = pcall(K.GetContainerItemID, bag, slot)
        if not (fine and id == x) then F.said = "IT MOVED - CLICK AGAIN" kept = nil return false end
        return true
      end }
  end
  local function craftAct(id, n)
    return { word = "MAKE " .. n, tip = "Open " .. F.MAKE[id].prof .. " first; one click makes them all",
      fn = function() local _, words = F.Craft(id, n) F.said = words end }
  end

  local function each(id) return F.HasPrices() and " Each: " .. F.PriceWords(id) or "" end
  --- A TURN-IN's rows: how many, what you get for one, what to buy, what to farm, who takes it.
  local function turnRows(p)
    local out, t = {}, p.turn
    out[1] = { text = F.Name(p.goal), right = "x" .. p.n, ink = "gold", tip = "Shift = 10 at a time",
      less = { word = "-", fn = function() by(step(-1)) end }, more = { word = "+", fn = function() by(step(1)) end } }
    out[2] = { text = "You get for one", right = p.get and F.Money(p.get) or "not set", ink = p.get and "ink" or "dim",
      tip = "What somebody pays you for one, or what it is worth to you. The Arcanum binds, so the auction house has no price. 1 gold a click, Shift = 10.",
      less = { word = "-", fn = function() payBy(step(-1)) end }, more = { word = "+", fn = function() payBy(step(1)) end } }
    out[3] = { head = true, text = "1  BUY", right = F.HasPrices() and F.Money(p.spend) or "" }
    local farm
    for _, b in ipairs(p.buy) do
      if b.farm then farm = b else
        local have = b.get == 0
        out[#out + 1] = { text = (have and b.need or b.get) .. " " .. F.Name(b.id), done = have or nil,
          right = have and (b.paid and "paid " .. F.Money(b.paid) or "have it") or not F.HasPrices() and "" or F.Money(b.price) .. (b.pct and ("  " .. b.pct .. "%") or ""),
          ink = b.pct and (b.pct < 100 and "good" or b.pct > 100 and "gold" or "ink2") or "dim",
          act = not have and { word = "FIND", peek = true, fn = function() F.FindAtAH(b.id) F.said = "LOOKED UP: " .. F.Name(b.id):upper() end } or nil,
          tip = ("Need %d, you own %d (bags, bank, mail).%s%s."):format(b.need, b.have,
            each(b.id), b.paid and ", you paid " .. F.Money(b.paid) or "") }
      end
    end
    local function nav(words)
      return NS.Nav and { word = "GO", tip = "Opens Nav on it", fn = function()
        local api = rawget(_G, "BiSToolsAPI")
        local fine, why
        if api and api.NavTo then fine, why = api.NavTo(words) end
        if not fine then F.said = tostring(why or "NAV IS NOT THERE"):upper() end
      end } or nil
    end
    out[#out + 1] = { head = true, text = "2  FARM", right = "" }
    out[#out + 1] = { text = farm.need .. " " .. F.Name(farm.id), right = math.min(farm.have, farm.need) .. " of " .. farm.need, done = farm.get == 0 or nil,
      sub = p.perFarm and ("each one earns you " .. F.Money(p.perFarm)) or nil, tip = "It binds: nobody can sell it to you, so it costs nothing here.",
      act = farm.id == 12938 and nav(F.Name(farm.id)) or nil }
    out[#out + 1] = { head = true, text = "3  TURN IN", right = "" }
    out[#out + 1] = { text = F.TURN_WHO, right = F.TURN_WHERE, sub = p.n > 1 and "you can carry one Libram at a time" or nil,
      tip = "The Libram is unique: turn one in before you take the next out of the mail.", act = nav(F.TURN_WHERE) }
    return out
  end

  return {
    name = "Flipper",
    page = {
      tour = { { text = "Pick what you want to sell and how many. It works out what to buy, make and disenchant, and if it is in the black.",
        note = "Prices come from TSM or Auctionator. Buying and posting stay your own clicks." } },
      kicker = function() return "auction house flips" end,
      hero = function()
        local p = plan()
        if not F.HasPrices() then return { art = "number", big = "NO PRICES", small = "IT NEEDS TSM OR AUCTIONATOR" } end
        if p.turn and not (p.get or p.missing) then
          return { art = "number", big = F.Money(p.each), ink = "ink", small = "WHAT ONE COSTS YOU", tip = "Set what you get for one, and this says black or red." }
        end
        local v = p.verdict
        if p.turn then
          return { art = "number", big = money(v), ink = v == nil and "dim" or v >= 0 and "good" or "warn",
            small = v == nil and "SOME PRICES MISSING" or (v >= 0 and "IN THE BLACK" or "IN THE RED") .. "  ·  " .. p.n .. " TURNED IN",
            tip = "What you get, less what the parts cost you. What you own counts at what you paid for it." }
        end
        local black = v and v >= 0
        -- (22 Dec, Arn's first look: the step's words sat right up against the big number - they ride on the small line now)
        local how = p.judged and ("  ·  " .. p.judged.words .. ((p.goal ~= p.e and p.best == p.judged) and " (best)" or "")) or ""
        return { art = "number", big = money(v), ink = v == nil and "dim" or black and "good" or "warn",
          small = v == nil and "SOME PRICES MISSING" or ((black and "IN THE BLACK" or "IN THE RED") .. how:upper()),
          tip = "After the auction house's 5%. The deposit is not counted. A disenchant gives an average: yours may be more or less." }
      end,
      find = function()
        return { hint = "what to make (type a name)", get = function() return typed end, set = function(w) typed = w or "" end,
          enter = function(w) typed = w or "" local m = matches()[1] if m then pick(m.id) end end }
      end,
      boxes = function()
        local p = plan()
        if typed ~= "" or not F.HasPrices() then return {} end
        if p.turn then
          return { { "TO SPEND", F.Money(p.spend), "ink" }, { "ONE COSTS", p.missing and "-" or F.Money(p.each), "ink2" }, { "YOU GET", F.Money(p.get), p.get and "gold" or "dim" } }
        end
        if not F.HasTSM() then return { { "TO SPEND", F.Money(p.spend), "ink" }, { "SELLS FOR", F.Money(F.SellPrice(p.goal)), "ink2" } } end      -- (Auctionator: a price, not how it sells)
        local pct = F.Percent(p.goal)
        local spd = F.TSM("DBRegionSoldPerDay", p.goal)
        return { { "TO SPEND", F.Money(p.spend), "ink" }, { "SOLD A DAY", spd and string.format("%d", spd + 0.5) or "-", "ink2" },
          { "PRICE NOW", pct and (pct .. "%") or "-", pct and (pct > 100 and "good" or pct < 100 and "gold" or "ink2") or "dim" } }
      end,
      rows = function()
        if typed ~= "" then
          local out = {}
          for _, m in ipairs(matches()) do
            out[#out + 1] = { text = m.name, right = F.MAKE[m.id] and F.MAKE[m.id].prof or "Turn-in", ink = "dim", act = { word = "PICK", fn = function() pick(m.id) end } }
          end
          if #out == 0 then out[1] = { text = "Nothing called that yet: the leather and enchanting chains and the Dire Maul Librams" } end
          return out
        end
        local p = plan()
        local priced = F.HasPrices()
        local need = not priced and NS.Data.Need("What it costs and brings", NS.Data.PRICES) or nil      -- (nobody has a price: no money on the page at all)
        if p.turn then local out = turnRows(p) if need then table.insert(out, 1, need) end return out end
        local out = { need }
        local mine = F.Sales(p.goal)                         -- (Journalator: how it went the times you tried)
        out[#out + 1] = { text = F.Name(p.goal), right = "x" .. p.n, ink = "gold", tip = "Shift = 10 at a time" .. (mine and "\nYour own auctions, from Journalator" or ""),
          sub = mine and ("you sold " .. mine.sold .. " of " .. mine.sold + mine.back .. (mine.last and ", last " .. F.Money(mine.last) or "")) or nil,
          less = { word = "-", fn = function() by(step(-1)) end }, more = { word = "+", fn = function() by(step(1)) end } }
        local k = 0
        local function head(words, right) k = k + 1 out[#out + 1] = { head = true, text = k .. "  " .. words, right = right or "" } end
        head("BUY", priced and F.Money(p.spend) or nil)
        for _, b in ipairs(p.buy) do
          out[#out + 1] = { text = (b.get > 0 and b.get or "0") .. " " .. F.Name(b.id), right = priced and F.Money(b.price) .. (b.pct and ("  " .. b.pct .. "%") or "") or nil,
            ink = b.pct and (b.pct < 100 and "good" or b.pct > 100 and "gold" or "ink2") or "dim", done = b.get == 0 or nil,
            act = { word = "FIND", peek = true, fn = function() F.FindAtAH(b.id) F.said = "LOOKED UP: " .. F.Name(b.id):upper() end },
            tip = ("Need %d, you carry %d.%s%s"):format(b.need, b.have, priced and each(b.id) .. "." or "",
              b.pct and " " .. b.pct .. "%. Under 100% = cheaper than usual: a good time to buy." or "") }
        end
        if p.dust and priced then
          local ways, best, bought = {}, nil, nil
          for _, s in ipairs(F.Sources(p.dust)) do
            ways[#ways + 1] = (s.how == "buy" and "Buy it" or F.Name(s.item)) .. ": " .. F.Money(s.per)
            best = best or s
            if s.how == "buy" then bought = s end
          end
          -- (22 Dec: the whole list ran off the row - the best way on it, every way in the tooltip)
          local sub = best and ((best.how == "buy" and "buying it" or F.Name(best.item)) .. " " .. F.Money(best.per) ..
            ((bought and bought ~= best) and ("  ·  buy " .. F.Money(bought.per)) or "")) or nil
          out[#out + 1] = { text = F.Name(p.dust) .. ", the cheapest way", sub = sub,
            tip = "One " .. F.Name(p.dust) .. ", every way:\n" .. table.concat(ways, "\n") ..
              "\n(make something you know and disenchant it - what else it gives is sold)" }
        end
        if p.x and p.nx > 0 then
          head("MAKE")
          out[#out + 1] = { text = p.nx .. " " .. F.Name(p.x), act = craftAct(p.x, p.nx) }
          head("DISENCHANT")
          local words = {}
          for _, y in ipairs(p.yield) do if y[2] >= 0.5 then words[#words + 1] = "~" .. math.floor(y[2] + 0.5) .. " " .. F.Name(y[1]) end end
          local de = deAct(p.x)
          out[#out + 1] = { text = table.concat(words, ", "), right = not de and ("none in bags (" .. F.Have(p.x) .. ")") or nil, ink = "dim",
            act = de, tip = "One click each: it takes the next " .. F.Name(p.x) .. " in your bags. Averages: yours may be more or less." }
        end
        if p.e and p.ne and p.ne > 0 and p.e ~= p.x then
          head("MAKE")
          out[#out + 1] = { text = p.ne .. " " .. F.Name(p.e), act = craftAct(p.e, p.ne) }
        end
        if #p.stops > 0 and priced then
          head("WHERE TO STOP")
          for _, s in ipairs(p.stops) do
            out[#out + 1] = { text = s.words, right = money(s.money) .. (s == p.best and #p.stops > 1 and "  BEST" or ""), ink = not s.money and "dim" or s.money >= 0 and "good" or "warn",
              tip = not s.money and "Nobody has a price for one of the things in it yet" or nil }
          end
        end
        return out
      end,
      say = function() return F.said end,
    },
  }
end
