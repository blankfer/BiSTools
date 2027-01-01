-- BiSTools / Tools / Apps / Recipes.lua - the recipes tool in the phone (dev/APPS.md; 22 Dec 2026). Arn's pick on
-- https://claude.ai/artifact/RzPmnMn1ruqozZqrs5hJSH: "A, C behind the recipe tap". A = one recipe on top, the best to get now and
-- exactly what is missing for it; then what people ask for, the cheap ones, the cheapest favor. A press on the RECIPES box = C: every
-- recipe a square, green once you know it; press a square to see how to get it. A tab each for Enchanting and Leatherworking (22 Dec,
-- "now do the leatherworking recipes too"). All the sums are NS.Recipes'.
local _, NS = ...
local DP = NS.DeckPages
if not (DP and DP.App) then return end

local function money(c)
  c = math.floor((c or 0) + 0.5)
  if c >= 100000 then return math.floor(c / 10000 + 0.5) .. "g" end
  return NS.Flipper.Money(c)
end
local function num(n)
  n = tostring(math.floor(n or 0))
  local k
  repeat n, k = n:gsub("^(%d+)(%d%d%d)", "%1,%2") until k == 0
  return n
end
local function many(n, word) return n .. " " .. word .. (n == 1 and "" or "s") end
local WORD = { rep = "reputation", vendor = "vendor", quest = "quest", drop = "drop", later = "not yet", closed = "not for you" }

DP.App.recipes = function()
  local Rc, F = NS.Recipes, NS.Flipper
  local on, skill, prof = 1, Rc.PROFS[1], Rc.P[Rc.PROFS[1]]                       -- the tab looked at, its profession
  local grid, slot, picked = false, nil, nil              -- C open? one slot only? the square pressed { at, x = a missing one | word, text }
  local function deck() return BiSTheme and BiSTheme.Deck or nil end
  local function top() local Dk = deck() if Dk then Dk.skip = 0 end end          -- (show it from the top)
  --- (another tab: its own squares, none pressed)
  local function tab(i)
    i = Rc.PROFS[i] and i or 1
    if i == on then return end
    on, skill, prof, picked, slot = i, Rc.PROFS[i], Rc.P[Rc.PROFS[i]], nil, nil
  end
  local function flip()
    grid, picked, slot = not grid, nil, nil
    top()
  end
  local function find(x)
    return { word = "FIND", peek = true, fn = function() Rc.FindRecipe(x) end, tip = "Looks it up at the auction house. Buying stays your click." }
  end
  local function look(id, words, exact) return { word = "FIND", peek = true, fn = function() Rc.Find(id, words, exact) end } end
  local function cost(x)
    if x.favor then return x.favor .. " favor" end
    if x.how == "ah" then return x.gold and money(x.gold) or F.HasTSM() and "none up" or F.HasScan() and "not seen" or "auction" end      -- ("none up" = somebody looked)
    return WORD[x.how] or ""
  end
  local function why(x)
    return x.asks > 0 and ("asked " .. many(x.asks, "time")) or x.want >= 5 and prof.often or x.want > 0 and prof.some or nil
  end
  --- everything one recipe takes, as rows
  local function takes(out, x)
    if x.how == "favor" then
      local fav, st = Rc.Favor() or 0, Rc.Standing()
      local short, to = math.max(0, x.favor - fav), Rc.RepTo(x.need)
      out[#out + 1] = { text = x.name, right = x.favor .. " favor", tint = "gold", ink = "gold", frac = math.min(1, fav / x.favor), sub = "you have " .. num(fav),
        tip = "Sold by " .. prof.vendor .. ". It binds to you: only your own favor buys it." }
      if short > 0 then
        local c = Rc.Crate()
        local n = math.ceil(short / (c and c.favor or Rc.CRATE))
        out[#out + 1] = { text = short .. " more favor", sub = many(n, "crate") .. (c and (", about " .. money(c.cost * n)) or ""),
          act = look(c and c.id or 248711, "Waylaid Crate"), verb = "FIND",
          tip = "Buy an empty Waylaid Crate, fill it with one of the bundles it asks for, hand it in at the camp outside the Crossroads." }
      end
      if to > 0 then
        out[#out + 1] = { text = Rc.StandName(x.need) .. " first", sub = (st and ("you are " .. Rc.StandName(st) .. ", ") or "") .. num(to) .. " to go",
          right = many(math.ceil(to / Rc.WRIT), "writ"), ink = "warn", act = look(264011, "Craftsman's Writ:"), verb = "FIND",
          tip = "Durotar Supply and Logistics. Three one-time quests at the camp come first: together 9,000, all of Neutral to Honored. " ..
            "Then writs: each kind once a character, up to 300." }
      end
      if short == 0 and to == 0 then out[#out + 1] = { text = "You can buy it now", sub = prof.vendor, tint = "green" } end
    elseif x.how == "ah" then
      out[#out + 1] = { text = x.name, right = cost(x), tint = "gold", ink = "gold", sub = x.where or "auction house", act = find(x), verb = "FIND" }
    else
      out[#out + 1] = { text = x.name, right = cost(x), tint = "gold", ink = (x.how == "later" or x.how == "closed") and "dim" or "gold" }
      out[#out + 1] = { text = x.where or "somewhere in the world", tint = "ink2" }
    end
  end
  local function first(out)
    out[#out + 1] = { head = true, text = "First", card = "read", cardInk = "gold" }
    out[#out + 1] = { text = "Open your " .. prof.name .. " window once", sub = "it reads what you know", tip = "It looks once each time you open it, and keeps it." }
  end

  local function nextRows(out)
    NS.Crates.Rows(out)
    if not Rc.Me(skill).have then first(out) end
    local x = Rc.Next(skill)
    if not x then
      out[#out + 1] = { head = true, text = "Every one of them", card = "next", cardInk = "green" }
      out[#out + 1] = { text = "You have every recipe there is today" }
      return
    end
    out[#out + 1] = { head = true, text = "Next to get", right = why(x) or "", card = "next", cardInk = "gold" }
    takes(out, x)
    local shown = 0
    for _, y in ipairs(Rc.Missing(skill)) do
      if y ~= x and y.want > 0 and y.how ~= "later" and shown < 3 then
        if shown == 0 then out[#out + 1] = { head = true, text = "People ask for", card = "ask" } end
        shown = shown + 1
        local ah = y.how == "ah"
        out[#out + 1] = { text = y.name, right = cost(y), ink = y.ready and "green" or "gold", sub = why(y), act = ah and find(y) or nil, verb = ah and "FIND" or nil,
          tip = y.favor and "For Merchant's Favor, at the camp outside the Crossroads." or y.where }
      end
    end
    local cheap, sum = Rc.Cheap(skill)
    if #cheap > 0 then
      out[#out + 1] = { head = true, text = "Cheap right now", right = #cheap .. " for " .. money(sum), card = "cheap" }
      for i = 1, math.min(4, #cheap) do
        out[#out + 1] = { text = cheap[i].name, right = money(cheap[i].gold), ink = "gold", act = find(cheap[i]), verb = "FIND" }
      end
    end
    local c = Rc.Crate()
    if c then
      out[#out + 1] = { head = true, text = "Cheapest favor", right = "1g = " .. math.floor(10000 / c.per + 0.5) .. " favor", card = "crate" }
      out[#out + 1] = { text = (F.Name(c.id):gsub("^Waylaid Crate: ", "")), right = "+" .. c.favor, ink = "green",
        sub = c.fill[2] .. " " .. F.Name(c.fill[1]) .. ", " .. money(c.cost) .. " in all", act = look(c.id, F.Name(c.id), true), verb = "FIND",
        tip = "The empty crate and what goes in it, at the cheapest price up now." }
    end
    if not F.HasPrices() then
      out[#out + 1] = { head = true, text = "What they cost", card = "need" }
      out[#out + 1] = NS.Data.Need("The cheap ones, the best crate", NS.Data.PRICES, "need")
    end
  end

  local INK = { favor = "gold", later = "sunken", closed = "sunken" }
  -- green, then favor, then the other ways, then what your trainer still has, then what you cannot have, then not in the game yet
  local ORDER = { favor = 1, ah = 2, vendor = 3, rep = 3, quest = 3, drop = 4, closed = 6, later = 7 }
  local function gridRows(out)
    if not Rc.Me(skill).have then return first(out) end
    local count = Rc.Count(skill)
    local slots = count.slots
    local k = slot and slots[slot]
    local have, all = k and k[1] or count.have, k and k[2] or count.all
    -- (the pressed one goes on top: under fifteen lines of squares nobody would see it)
    if picked then
      out[#out + 1] = { head = true, text = picked.x and "How to get it" or picked.word, card = "pick", cardInk = "gold" }
      if picked.x then takes(out, picked.x) else out[#out + 1] = { text = picked.text } end
    end
    local list = {}
    for _, x in ipairs(Rc.Missing(skill)) do if not slot or x.slot == slot then list[#list + 1] = x end end
    table.sort(list, function(a, b)
      local p, q = ORDER[a.how] or 5, ORDER[b.how] or 5
      if p ~= q then return p < q end
      if a.want ~= b.want then return a.want > b.want end
      return a.spell < b.spell
    end)
    local cells, later = {}, {}
    for i = 1, have do cells[i] = { ink = "green", word = "You have it", text = "One of the " .. have .. " you know" } end
    for _, x in ipairs(list) do
      local to = (x.how == "later" or x.how == "closed") and later or cells
      to[#to + 1] = { ink = INK[x.how] or "line2", x = x }
    end
    for _, x in ipairs(Rc.Untaught(skill)) do
      if not slot or x.slot == slot then
        if x.closed then table.insert(later, 1, { ink = "sunken", word = x.name, text = x.closed })
        elseif x.new then cells[#cells + 1] = { ink = "accent", word = x.name, text = "New: we do not know yet where it comes from" }
        else cells[#cells + 1] = { ink = "accent", word = x.name, text = prof.trainer } end
      end
    end
    for _, c in ipairs(later) do cells[#cells + 1] = c end
    out[#out + 1] = { head = true, text = (slot and (prof.slotName[slot] .. "  ") or "") .. have .. " of " .. all, ink = "gold", card = "grid",
      right = all > 0 and (math.floor(have / all * 100) .. "%") or "" }
    local Dk = deck()
    local wide = Dk and Dk.SQUARES or 15
    for from = 1, #cells, wide do
      local inks, lit = {}, nil
      for i = from, math.min(#cells, from + wide - 1) do
        inks[#inks + 1] = cells[i].ink
        if picked and picked.at == i then lit = #inks end
      end
      out[#out + 1] = { squares = inks, lit = lit, pick = function(i)
        local c = cells[from + i - 1]
        if c then
          picked = { at = from + i - 1, x = c.x, word = c.word, text = c.text }
          top()
        end
      end }
    end
    out[#out + 1] = { text = "green: you have it   gold: favor", done = true,
      tip = "Grey: auction house, vendor, quest or drop. Purple: a trainer teaches it. Dark: not for this character, or not in the game yet." }
    out[#out + 1] = { head = true, text = "By slot", right = "have / all", card = "slot" }
    for _, s in ipairs(prof.slots) do
      local n = slots[s]
      if n and n[2] > 0 then
        out[#out + 1] = { text = prof.slotName[s], right = n[1] .. " / " .. n[2], frac = n[1] / n[2], fracInk = "green", verb = slot == s and "ALL" or "SHOW",
          act = { word = "SHOW", peek = true, fn = function()
            if slot == s then slot = nil else slot = s end
            picked = nil
            top()
          end } }
      end
    end
  end

  return {
    name = "Recipes",
    page = {
      tabs = function() local t = {} for i, s in ipairs(Rc.PROFS) do t[i] = Rc.P[s].tab end return t end,
      kicker = function() return grid and "EVERY RECIPE" or nil end,
      boxes = function(i)
        tab(i)
        local st, fav, count = Rc.Standing(), Rc.Favor(), Rc.Me(skill).have and Rc.Count(skill)
        return { { "RECIPES", count and (count.have .. " / " .. count.all) or "-", "ink", fn = flip, tip = grid and "Back to what to get next" or "Every recipe, one square each" },
          { "FAVOR", fav and num(fav) or "-", "gold", tip = "Merchant's Favor" },
          { "STANDING", st and Rc.StandName(st) or "-", "ink", tip = "Durotar Supply and Logistics" } }
      end,
      rows = function(i)
        tab(i)
        local out = {}
        if grid then gridRows(out) else nextRows(out) end
        -- (each card's rows sit in its rounded box: the head's card key on every row under it)
        local card, ink
        for _, r in ipairs(out) do
          if r.head then card, ink = r.card, r.cardInk else r.card, r.cardInk = card, ink end
        end
        return out
      end,
      keys = function() return grid and { { word = "BACK", peek = true, fn = flip } } or {} end,
      say = function() return Rc.said end,
    },
  }
end
