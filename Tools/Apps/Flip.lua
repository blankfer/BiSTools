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
  local function goal() local d = db() return F.MAKE[d.goal] and d.goal or F.GOAL end
  local function count() local d = db() return math.max(1, math.min(F.MOST, tonumber(d.n) or F.COUNT)) end
  local kept
  local function plan()                                   -- (one plan a moment: a paint asks several times)
    local at = GetTime and GetTime() or 0
    if kept and kept.at == at and kept.goal == goal() and kept.n == count() then return kept.plan end
    kept = { at = at, goal = goal(), n = count(), plan = F.Plan(goal(), count()) }
    return kept.plan
  end
  local function money(c) return c and ((c >= 0 and "+" or "") .. F.Money(c)) or "-" end
  local function pick(id) local d = db() d.goal = id typed = "" kept = nil F.said = nil end
  local function by(k) local d = db() d.n = math.max(1, math.min(F.MOST, count() + k)) kept = nil end
  local function step(k) return (IsShiftKeyDown and IsShiftKeyDown()) and 10 * k or k end
  local function matches()
    local out, w = {}, typed:lower()
    for id in pairs(F.MAKE) do
      local n = F.Name(id)
      if n:lower():find(w, 1, true) then out[#out + 1] = { id = id, name = n, first = n:lower():find(w, 1, true) == 1 } end
    end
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

  return {
    name = "Flipper",
    page = {
      tour = { { text = "Pick what you want to sell and how many. It works out what to buy, make and disenchant, and if it is in the black.",
        note = "Prices are TSM's. Buying and posting stay your own clicks." } },
      kicker = function() return "auction house flips" end,
      hero = function()
        local p = plan()
        if not F.HasTSM() then return { art = "number", big = "NO PRICES", small = "TURN ON TSM: THE PRICES ARE ITS" } end
        local v = p.verdict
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
        if typed ~= "" then return {} end
        local pct = F.Percent(p.goal)
        local spd = F.TSM("DBRegionSoldPerDay", p.goal)
        return { { "TO SPEND", F.Money(p.spend), "ink" }, { "SOLD A DAY", spd and string.format("%d", spd + 0.5) or "-", "ink2" },
          { "PRICE NOW", pct and (pct .. "%") or "-", pct and (pct > 100 and "good" or pct < 100 and "gold" or "ink2") or "dim" } }
      end,
      rows = function()
        if typed ~= "" then
          local out = {}
          for _, m in ipairs(matches()) do
            out[#out + 1] = { text = m.name, right = F.MAKE[m.id].prof, ink = "dim", act = { word = "PICK", fn = function() pick(m.id) end } }
          end
          if #out == 0 then out[1] = { text = "Nothing called that yet: the leather and enchanting chains for now" } end
          return out
        end
        local p = plan()
        local out = {}
        out[#out + 1] = { text = F.Name(p.goal), right = "x" .. p.n, ink = "gold", tip = "Shift = 10 at a time",
          less = { word = "-", fn = function() by(step(-1)) end }, more = { word = "+", fn = function() by(step(1)) end } }
        local k = 0
        local function head(words, right) k = k + 1 out[#out + 1] = { head = true, text = k .. "  " .. words, right = right or "" } end
        head("BUY", F.Money(p.spend))
        for _, b in ipairs(p.buy) do
          out[#out + 1] = { text = (b.get > 0 and b.get or "0") .. " " .. F.Name(b.id), right = F.Money(b.price) .. (b.pct and ("  " .. b.pct .. "%") or ""),
            ink = b.pct and (b.pct < 100 and "good" or b.pct > 100 and "gold" or "ink2") or "dim", done = b.get == 0 or nil,
            act = { word = "FIND", peek = true, fn = function() F.FindAtAH(b.id) F.said = "LOOKED UP: " .. F.Name(b.id):upper() end },
            tip = ("Need %d, you carry %d. Cheapest now %s, usual %s.%s Under 100%% = cheaper than usual: a good time to buy."):format(
              b.need, b.have, F.Money(F.TSM("DBMinBuyout", b.id)), F.Money(F.TSM("DBMarket", b.id)), b.pct and (" " .. b.pct .. "%.") or "") }
        end
        if p.dust then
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
        if #p.stops > 0 then
          head("WHERE TO STOP")
          for _, s in ipairs(p.stops) do
            out[#out + 1] = { text = s.words, right = money(s.money) .. (s == p.best and #p.stops > 1 and "  BEST" or ""), ink = s.money >= 0 and "good" or "warn" }
          end
        end
        return out
      end,
      say = function() return F.said end,
    },
  }
end
