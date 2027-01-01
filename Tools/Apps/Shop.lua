-- BiSTools / Tools / Apps / Shop.lua - the shop in the phone (dev/APPS.md; 22 Dec 2026): THE COUNTER, B of Arn's "B and C" on
-- https://claude.ai/artifact/N8RzgeHvjWDcXNNGBuDUbd. Who is served now, who waits and for what, what you cannot do yet, and the one
-- button. WHAT opens the list of enchants you know: when the words were read wrong, or they said it out loud. All the work is NS.Shop's.
local _, NS = ...
local DP = NS.DeckPages
if not (DP and DP.App) then return end

DP.App.shop = function()
  local S, Rc = NS.Shop, NS.Recipes
  local who, slot, more = nil, nil, false              -- picking for whom? which slot? one more, or instead of what we read?
  local function top() local Dk = BiSTheme and BiSTheme.Deck if Dk then Dk.skip = 0 end end
  local function pick(e, add) return function() who, slot, more = e, nil, add or false top() end end
  local function back() if slot then slot = nil else who = nil end top() end
  local function ago(e)
    local m = math.floor(((GetTime and GetTime() or 0) - e.at) / 60)
    return (e.whisper and "whispered" or "in chat") .. (m < 1 and " just now" or " " .. m .. " min ago")
  end
  local function wants(e)
    local out = {}
    for _, o in ipairs(e.orders) do out[#out + 1] = S.Short(o.spell) .. (o.done and " (done)" or not Rc.Knows(o.spell) and " (not yours)" or "") end
    return #out > 0 and table.concat(out, ", ") or "has not said what yet"
  end
  -- one press, one step: only while the step is still what the button said, and never for a person who took the place of another under
  -- your finger (a click is done when it is let go: by then the button may already say the next one)
  local seen, since
  local function press(s, word, tip)
    local id, e = S.ID(s), S.cur or S.Top()
    if e ~= seen then seen, since = e, seen and GetTime() or nil end
    local function go()
      if since and GetTime() - since < S.NEW_FACE then return S.Changed() end
      S.running = true
      S.Press(id)
    end
    if s.macro then return { word = word, macro = s.macro, after = go, tip = tip } end
    return { word = word, fn = go, tip = tip }
  end
  local function skip(e, word) return { word = word or "SKIP", fn = function() S.Skip(e) end, tip = "Out of the line" } end

  local function lineRows(out)
    local first = S.cur or S.Top()
    if not Rc.Me().have then
      out[#out + 1] = { head = true, text = "First", card = "read", cardInk = "gold" }
      out[#out + 1] = { text = "Open your Enchanting window once", sub = "it reads what you know" }
    end
    if first then
      local s = S.Step()
      out[#out + 1] = { head = true, text = S.cur and "Now" or "Next", right = s.wait and "their turn" or "your turn", card = "now", cardInk = "gold" }
      out[#out + 1] = { text = first.name, tint = "gold", sub = wants(first), act = { word = "WHAT", peek = true, fn = pick(first) }, verb = "WHAT", frac = S.cur and S.Along(s) / #S.PATH or nil,
        tip = "Read wrong, or they said it out loud? Pick the enchant yourself." }
    end
    local n, no = 0, {}
    for _, e in ipairs(S.Sorted()) do
      if e ~= first then
        if S.Can(e) then
          if n == 0 then out[#out + 1] = { head = true, text = "In line", card = "line" } end
          n = n + 1
          out[#out + 1] = { text = e.name, sub = wants(e) .. ", " .. ago(e), side = skip(e) }
        else no[#no + 1] = e end
      end
    end
    for i, e in ipairs(no) do
      if i == 1 then out[#out + 1] = { head = true, text = "You don't have it", right = "see Recipes", card = "no" } end
      out[#out + 1] = { text = e.name, sub = wants(e):gsub(" %(not yours%)", "") .. ", " .. ago(e), tint = "ink2", side = skip(e, "OK") }
    end
    if not first and #no == 0 then
      out[#out + 1] = { text = S.town and "Listening to town chat" or "Go to a town", sub = S.town and "Advertise, and wait for a whisper" or "it only listens where people trade" }
    end
  end

  local function pickRows(out)
    local known = {}
    for _, r in ipairs(S.Index()) do
      if Rc.Knows(r.spell) then
        known[r.slot] = known[r.slot] or {}
        table.insert(known[r.slot], r)
      end
    end
    out[#out + 1] = { head = true, text = slot and Rc.SLOT_NAME[slot] or ("What does " .. S.First(who) .. " want?"), card = "pick", cardInk = "gold" }
    if not slot then
      for _, s in ipairs(Rc.SLOTS) do
        if known[s] then out[#out + 1] = { text = Rc.SLOT_NAME[s], right = tostring(#known[s]), act = { word = ">", peek = true, fn = function() slot = s top() end } } end
      end
      return
    end
    table.sort(known[slot] or {}, function(a, b) if a.key ~= b.key then return a.key < b.key end if a.tier ~= b.tier then return a.tier > b.tier end return a.spell < b.spell end)
    for _, r in ipairs(known[slot] or {}) do
      out[#out + 1] = { text = (Rc.Name(r.spell):gsub("^.- %- ", "")), verb = "THIS", act = { word = "THIS", peek = true, fn = function()
        S.Pick(who, r.spell, more)
        who, slot = nil, nil
        top()
      end } }
    end
  end

  return {
    name = "Shop",
    badge = function() local n = S.cur and 1 or 0 for _, e in ipairs(S.line) do if S.Can(e) then n = n + 1 end end return n > 0 and n or nil end,
    page = {
      tick = true,
      tabs = function() return { "SHOP" } end,
      kicker = function() return who and "PICK" or "ENCHANTING" end,
      tour = { { text = "People who ask for an enchant in town line up here. One button takes you through each: invite, mark, trade, enchant, thank.",
        note = "Grey = it is their turn. Nothing happens without your press." } },
      boxes = function()
        local d = S.Day()
        return { { "SERVED", tostring(d.served), "ink", tip = "Today" }, { "TIPS", NS.Flipper.Money(d.tips), "gold", tip = "Today" }, { "IN LINE", tostring(#S.line + (S.cur and 1 or 0)), "ink" } }
      end,
      rows = function()
        local out = {}
        if who and who ~= S.cur and not S.InLine(who.name) then who, slot = nil, nil end       -- (they left the line while you looked)
        if who then pickRows(out) else lineRows(out) end
        local card, ink
        for _, r in ipairs(out) do if r.head then card, ink = r.card, r.cardInk else r.card, r.cardInk = card, ink end end
        return out
      end,
      big = function()
        if who then return nil end
        local s = S.Step()
        if s.wait then return { word = s.word, peek = true, fn = function() S.Changed() end, tip = s.hint } end
        return press(s, s.word, s.hint)
      end,
      -- who, what, what is asked of you, how far, the one button in a word (the old ticket, 25 Dec 2026)
      bar = function()
        local e = S.cur or S.Top()
        if not e then return { text = "Nobody in line", right = S.town and "Listening to town chat" or "Go to a town", button = false } end
        local s, o = S.Step(), S.Order(e)
        return { text = S.First(e) .. ": " .. (o and S.Short(o.spell) or #e.orders > 0 and "done" or "has not said what yet"), right = S.Said() or s.hint,
          frac = S.cur and S.Along(s) / #S.PATH or nil, button = not s.wait and press(s, S.WORD[s.key] or s.word, s.word .. "\n" .. tostring(s.hint)) }
      end,
      keys = function()
        if who then return { { word = "BACK", peek = true, fn = back } } end
        local out = { { word = "ADVERTISE", fn = S.Advertise, tip = "Puts your advert in the chat box for the Trade channel. You press Enter. /bist shop ad <your words> changes it." } }
        if S.cur then
          out[#out + 1] = { word = "ONE MORE", peek = true, fn = pick(S.cur, true), tip = "They want another enchant too" }
          out[#out + 1] = skip(S.cur)
        end
        return out
      end,
      say = function()
        if who then return nil end
        if S.Said() then return S.Said() end
        if S.cur or S.Top() then return S.Step().hint end
        return S.adAt and ("Last advert " .. math.floor(((GetTime and GetTime() or 0) - S.adAt) / 60) .. " min ago") or nil
      end,
    },
  }
end

-- WHAT THE SHOP GIVES THE ENGINE (Tools/Engine.lua; Arn, 23 Dec: "someone asking for an enchant will have a button to open the shop with that
-- order in there"): it reads an enchant out of words, and it takes an enchant's order. Only on an enchanter.
if NS.Engine then
  NS.Engine.Reader({ key = "enchants", read = function(ctx, add)
    if not NS.Recipes.Me().have then return end
    local want = NS.Shop.Order4Me(ctx.raw)
    if #want > 0 then add({ kind = "enchant", spells = want, key = table.concat(want, "+") }) end
  end })
  NS.Engine.Doer({ key = "shop", kinds = { "enchant" }, order = 20, does = function(t, ctx)
    local S, Rc = NS.Shop, NS.Recipes
    if not NS.Registry:Enabled("shop") or ctx.bnet or not ctx.name then return nil end      -- (no name = you asked it yourself: nobody to put in the line)
    local can, no = {}, {}
    for _, id in ipairs(t.spells) do local into = Rc.Knows(id) and can or no into[#into + 1] = S.Short(id) end
    if #can == 0 then return { text = table.concat(no, ", "), sub = "You don't have it yet" } end
    return { text = table.concat(can, ", "), sub = #no > 0 and "Not yours: " .. table.concat(no, ", ") or "Wants an enchant", word = "SHOP", card = "OPEN SHOP", tip = "Opens the shop with this order in, " .. ctx.name .. " next",
      fn = function(again)
        if not again then S.From(ctx.name, t.spells) end
        DP.OpenApp("shop")
      end }
  end })
end
