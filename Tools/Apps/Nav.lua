-- BiSTools / Tools / Apps / Nav.lua - the navigation in the phone (dev/APPS.md; 23 Dec 2026). Phone 2 of the sketches
-- (https://claude.ai/artifact/SsYWpD1z53Ebe1Q7Mc57pt): one huge arrow, one number, a strip of map. Three pages in one: SEARCH (type,
-- or press a place everybody needs), WHAT WAS FOUND (nearest, best loop, whole zone, each seller), THE TRIP. The work is Nav.lua's.
-- SEVERAL THINGS (25 Dec 2026, Arn: "he wants to track multiple herbs in a zone"): ADD puts what was found on a list, the next one is typed, GO goes round
-- all of it. On the way the page is the same big arrow, its words say which one is next; LIST = what is on it, what each gave, OUT takes one off.
local _, NS = ...
local DP = NS.DeckPages
if not (DP and DP.App) then return end

DP.App.nav = function()
  local N, Q, Hm, Tq = NS.Nav, NS.NavFind, NS.NavHome, NS.NavQuests
  local open                                               -- the thing you look into (its places)
  local list                                               -- (on the way: LIST is open; a fight has the arrow back)
  local function listing(t) return list and t.thing.parts and Q.ask(InCombatLockdown) ~= true end
  -- the reels' pictures (the kit's DeckNav.lua, THE REELS; Arn, 24 Dec: "make a painted grapics and use the gems"): six gems, painted for them
  -- (dev/reelart.py cuts them out of the one painting), each its own colour and cut
  local Deck = BiSTheme and BiSTheme.Deck
  if Deck then
    Deck.REELS = {}
    for i, gem in ipairs({ "crystal", "sapphire", "diamond", "emerald", "ruby", "opal" }) do Deck.REELS[i] = { "Interface\\AddOns\\BiSTools\\Media\\Reels\\" .. gem } end
  end
  local function top() local Dk = BiSTheme and BiSTheme.Deck if Dk then Dk.skip = 0 end end
  local function yards(d) return d and ("%s yd"):format(BreakUpLargeNumbers and BreakUpLargeNumbers(math.floor(d + 0.5)) or math.floor(d + 0.5)) or Q.Me() and "other continent" or "no position in here" end
  local function time(s) if not s then return "-" end return s < 60 and ("%d s"):format(s) or ("%.0f min"):format(s / 60) end
  local function far(p) return p.d and yards(p.d) or p.by and "by " .. p.by or yards() end
  local function clock(s) return ("%d:%02d"):format(math.floor(s / 60), math.floor(s % 60)) end
  local function where(p) return Q.MapName(p.m) or "?" end
  local function go(thing, opts) return { word = "GO", fn = function() if N.Go(thing, opts) then open = nil end top() end } end
  local function blur() for _, e in ipairs(Deck and Deck.lines or {}) do if e.ClearFocus then e:ClearFocus() end end end      -- (a line you still write on keeps its words)
  local function lookup(words) return function() N.Words(words) open = nil blur() top() end end
  local function clear() N.Clear() open = nil blur() top() end
  --- "Lately": one thing is looked up again, several are the list again.
  local function again(line) return line:find(",", 1, true) and function() N.list = nil N.Add(line) open = nil top() end or lookup(line) end
  --- Can it go on the list? (Something on the ground, not on it yet.)
  local function adds(t)
    if not (t and t.kind == "node" and t.spots and #t.spots > 0 and (N.words or open)) then return nil end
    if t.parts and not N.list or N.Listed(t.title) then return nil end      -- (several typed are a list already; onto one that is there they can go)
    return { word = "ADD", peek = true, fn = function() N.Add(t.title) open = nil blur() top() end, tip = "On one trip with others: then type the next one" }
  end

  --- The ways home that beat going to this spot from here (Tools/NavHome.lua); your click uses one.
  local function quicker(out, p, start)
    for i, x in ipairs(Hm.For(p)) do
      if i == 1 then out[#out + 1] = { head = true, text = "Quicker", card = "home" } end
      local w = x.way
      out[#out + 1] = { text = w.name, right = w.left > 0 and "in " .. Hm.Time(w.left) or nil, sub = "to " .. w.to .. (x.saves and ", saves about " .. Hm.Time(x.saves) or ""), act = w.fly and { word = "GO", fn = function() if start() ~= false then N.Fly() open = nil end top() end, tip = "To the flight master of " .. w.fly.a.name .. " first" } or Hm.Act(w, "USE") }
    end
  end
  --- What you can hand in: a line a person, nearest first (Tools/NavQuests.lua).
  local function handIn(out)
    local list, lost = Tq.List()
    out[#out + 1] = { head = true, text = #list + #lost > 0 and "Hand in" or "Nothing to hand in", right = #list > 1 and #list .. " places" or nil, card = "hand", cardInk = "gold" }
    if #list + #lost == 0 then out[#out + 1] = { text = "No finished quest", sub = "in your quest log" } end
    for _, s in ipairs(list) do
      local p = s.thing.spots[1]
      out[#out + 1] = { text = s.title, right = far(p), sub = Tq.Names(s) .. ", " .. where(p), tip = table.concat(s.quests, "\n") .. "\n" .. s.title .. ", " .. where(p), act = { word = "GO", fn = function() if Tq.Go(s) then open = nil end top() end } }
    end
    for _, q in ipairs(lost) do out[#out + 1] = { text = Tq.Short(q.title), sub = q.name and q.name .. " takes it, nobody says where" or "Nobody says where" } end
    if list[1] then quicker(out, list[1].thing.spots[1], function() return Tq.Go(list[1]) end) end
  end

  --- How long a zone's loop takes, riding ("-" = a list's is still being summed).
  local function long(t, z, loop)
    local len
    if t.parts then len = N.Round(t, z.spots, loop).len else len = N.LoopYards(t.key, z, loop == "best" and Q.LOOP or nil) end
    return time(len and len / N.RIDE)
  end
  --- OUT: one off the list.
  local function off(name, tip) return { word = "OUT", peek = true, fn = function() N.Off(name) open = nil top() end, tip = tip or "Off the list" } end
  --- What is on the list, and how much of it is in this zone.
  local function listed(out, t, z, say)
    local n = {}
    for _, p in ipairs(z and z.spots or {}) do for _, k in ipairs(p.of) do n[k] = (n[k] or 0) + 1 end end
    out[#out + 1] = { head = true, text = t.trade and "At your skill" or "On the list", right = say and z and z.name or nil, card = "list" }      -- (the loops above name the zone)
    if t.trade and not t.skill then out[#out].text = "All there is here" end
    for _, p in ipairs(t.parts) do
      out[#out + 1] = { text = p.title, right = n[p.key] and tostring(n[p.key]) or "none", ink = not n[p.key] and "dim" or nil, side = #t.parts > 1 and off(p.title) or nil }
    end
    for _, w in ipairs(t.lost or {}) do out[#out + 1] = { text = w, right = "?", ink = "dim", tip = "Nobody knows a spot on the ground for it", side = off(w) } end
    if t.above and #t.above > 0 then
      out[#out + 1] = { text = #t.above .. " above your skill", sub = table.concat(t.above, ", "), tip = table.concat(t.above, "\n") .. "\nBy Classic's numbers: what each asks" }
    end
  end

  --- One thing's places as rows.
  local function places(out, t)
    if t.quests then return handIn(out) end
    if t.nodoor then
      out[#out + 1] = { head = true, text = t.title, card = "it", cardInk = "gold" }
      out[#out + 1] = { text = "No addon knows its door yet", sub = "walk in and out once: Nav keeps it" }
      return
    end
    local kept, gone = N.Kept(t.key, t.spots or {})
    if t.trade and #t.spots == 0 then
      out[#out + 1] = { head = true, text = t.title, right = t.skill and "skill " .. t.skill or nil, card = "it", cardInk = "gold" }
      out[#out + 1] = { text = "None here" .. (#t.above > 0 and " at your skill" or ""), sub = Q.MapName(t.map) }
    end
    if t.spots and #t.spots > 0 then
      out[#out + 1] = { head = true, text = t.parts and not t.trade and "One trip" or t.title, right = gone > 0 and gone .. " circled out" or t.skill and "skill " .. t.skill or nil, card = "it", cardInk = "gold" }
      if #kept == 0 then out[#out + 1] = { text = "Your circles cover every spot", sub = "MAP below shows them" } end
      local near = kept[1]
      if near then out[#out + 1] = { text = t.kind == "place" and (t.sub or "Go there") or "Nearest", right = far(near), sub = (near.of and t.by[near.of[1]].title .. ", " or "") .. where(near), act = go(t) } end
      if t.kind ~= "place" then
        local first, here = true, nil
        for _, z in ipairs(Q.ByZone(kept)) do
          if #z.spots >= 5 then
            if first and near and near.m ~= z.map then
              for _, y in ipairs(Q.ByZone(kept)) do if y.map == near.m and #y.spots >= 5 then z = y end end        -- (your own zone's loop first)
            end
            if first then
              first = false
              here = z
              local best = N.Stops(t, z.spots, "best")
              out[#out + 1] = { text = "Best loop, " .. best .. " spots", right = long(t, z, "best"), sub = z.name, act = go(t, { spots = z.spots, loop = "best" }) }
              if #z.spots > best then
                out[#out + 1] = { text = "Whole zone, " .. #z.spots .. " spots", right = long(t, z, "all"), sub = z.name, act = go(t, { spots = z.spots, loop = "all" }) }
              end
            end
          end
        end
        if t.parts then listed(out, t, here or Q.ByZone(kept)[1], not here) end
        local head
        local zones = Q.ByZone(kept)
        for _, z in ipairs(t.parts and #zones < 2 and {} or zones) do      -- (a list in one zone: its loop says it all)
          if not head then head = true out[#out + 1] = { head = true, text = "By zone", card = "zones" } end
          out[#out + 1] = { text = z.name, right = tostring(#z.spots), sub = z.d and "nearest " .. yards(z.d) or z.spots[1].by and far(z.spots[1]) or yards(), act = go(t, { spots = z.spots, loop = #z.spots >= 5 and "best" or nil }) }
        end
      end
    end
    local function people(list, title, card, most)
      for i, p in ipairs(list or {}) do
        if i == 1 then out[#out + 1] = { head = true, text = title, right = tostring(#list), card = card, cardInk = not t.item and "gold" or nil } end
        if i > most then break end
        out[#out + 1] = { text = p.title, right = far(p.spots[1]), sub = (p.sub and p.sub .. ", " or "") .. where(p.spots[1]), act = go(p) }
      end
    end
    people(t.sellers, "Sold by", "sold", 12)
    people(t.people, t.title, "who", 12)
    people(t.mobs, "Dropped by", "mobs", Q.MOBS)
    local first = t.spots and t.spots[1] or t.people and t.people[1] and t.people[1].spots[1] or t.sellers and t.sellers[1] and t.sellers[1].spots[1]
    if first then
      local to = t.spots and t.spots[1] and t or t.people and t.people[1] or t.sellers[1]
      quicker(out, first, function() return N.Go(to) end)
    end
    for i, n in ipairs(t.inside or {}) do
      if i == 1 then out[#out + 1] = { head = true, text = "Inside", card = "in" } end
      if i > 6 then break end
      local d = NS.NavDoors and NS.NavDoors.Of(n)
      out[#out + 1] = { text = n, sub = d and "GO takes you to its door" or "no arrow in there: the game hides where you stand",
        act = d and (d.kind == "place" and go(d) or { word = ">", peek = true, fn = function() open = d top() end }) or nil }
    end
  end

  --- The thing whose places stand on the page (nil = a choice, or nothing typed).
  local function looked()
    if open then return open end
    if N.Asked() == "" or Q.Lib() and not Q.Ready() then return nil end
    local l = N.Found()
    return l[1] and (#l == 1 or l[1].score >= 95) and l[1] or nil
  end

  -- WITHOUT QUESTIE (25 Dec 2026, Arn: "Tests of apps if don't have the third party database"): towns, zones, dungeon doors and quests to hand in
  -- need nobody's names. It takes you there, and one card says what QuestieDB adds.
  local function more(out)
    if Q.Lib() then return end
    out[#out + 1] = { head = true, text = "It could know more", card = "need", cardInk = "gold" }
    out[#out + 1] = NS.Data.Need("Items, people, mailboxes", (NS.Data.State(NS.Data.LIST[1])) == "next" and "QuestieDB: after a /reload" or "With QuestieDB", "need")
  end
  local searched
  local function searchRows(out) searched(out) more(out) end
  function searched(out)
    if open then return places(out, open) end
    local words = N.Asked()
    if words == "" then
      local l, n = N.DB().lately, #Tq.Finished()
      if n > 0 then
        out[#out + 1] = { head = true, text = "Quests", card = "hand", cardInk = "gold" }
        out[#out + 1] = { text = n == 1 and "1 to hand in" or n .. " to hand in", act = { word = ">", peek = true, fn = function() open = Tq.Thing() top() end } }
      end
      for i, n in ipairs(l) do
        if i == 1 then out[#out + 1] = { head = true, text = "Lately", card = "late", cardInk = "gold" } end
        out[#out + 1] = { text = n, tip = n:find(",", 1, true) and n:gsub(", ", "\n") or nil, act = { word = ">", peek = true, fn = again(n) } }
      end
      out[#out + 1] = { head = true, text = "Near you", card = "near" }
      for _, k in ipairs({ "herb", "ore" }) do               -- (whoever has the trade)
        local d = Q.TRADES[k]
        if Q.Lib() and Q.Skill(d.line) then out[#out + 1] = { text = d.name, act = { word = ">", peek = true, fn = lookup(d.word .. (k == "herb" and "s" or "")) } } end
      end
      for _, s in ipairs(Q.SERVICES) do if not s.quests and (Q.Lib() or s.doors) then out[#out + 1] = { text = s[2], act = { word = ">", peek = true, fn = lookup((s[1]:match("^%S+"))) } } end end
      return
    end
    local l = N.Found()
    if Q.Lib() and not Q.Ready() then
      out[#out + 1] = { head = true, text = "Reading the names", right = ("%d%%"):format(Q.Share() * 100), card = "read", cardInk = "gold" }
      out[#out + 1] = { text = "Once per login", sub = "a few seconds", frac = Q.Share() }
      return
    end
    if #l == 0 and not Q.Lib() then
      out[#out + 1] = { head = true, text = "No place by that name", card = "no", cardInk = "gold" }
      out[#out + 1] = { text = "It knows towns, zones and dungeons", sub = "and quests to hand in" }
      return
    end
    if #l == 0 then
      local none = N.found and N.found.none
      out[#out + 1] = { head = true, text = none or "Nothing by that name", card = "no", cardInk = "gold" }
      out[#out + 1] = { text = none and "Nobody knows a place for it" or "Try fewer letters", sub = none and "it may drop from almost anything" or "one word of the name is enough" }
      return
    end
    local first = l[1]
    if #l == 1 or first.score >= 95 then
      if first.guess then out[#out + 1] = { head = true, text = "Did you mean " .. first.title .. "?", card = "mean", cardInk = "gold" } end
      places(out, first)
      if #l > 1 then out[#out + 1] = { head = true, text = "Also", card = "also" } end
    else out[#out + 1] = { head = true, text = "Which one?", card = "also", cardInk = "gold" } end
    for i, t in ipairs(l) do
      if i > 1 or not (#l == 1 or first.score >= 95) then
        local near = t.spots and t.spots[1] or t.sellers and t.sellers[1] and t.sellers[1].spots[1] or t.people and t.people[1].spots[1] or t.mobs and t.mobs[1] and t.mobs[1].spots[1]
        local what = t.kind == "place" and (t.sub or "a place") or t.door and t.sub or t.kind == "mob" and "a mob" or t.sellers and #t.sellers > 0 and "sold" or t.spots and #t.spots > 1 and #t.spots .. " spots" or nil
        out[#out + 1] = { text = t.title, right = near and far(near) or nil, sub = what, act = { word = ">", peek = true, fn = function() open = t top() end }, side = adds(t) }
      end
    end
  end

  local WORDS = { seen = "Here it is", got = "Got it. Next one.", empty = "Not here. Next one.", here = "You are here", dock = "At the dock", ride = "On board", spot = "You are at the spot" }
  local INK = { seen = "good", got = "good", here = "good", empty = "dim", spot = "good" }
  return {
    name = "Nav",
    badge = function() local t = N.trip return t and t.order and #t.order or nil end,
    page = {
      tick = true,
      two = true,                                           -- (four keys on a loop: two lines, never one left out)
      fight = function() return N.trip ~= nil and N.trip.state ~= "here" end,      -- (farming, with mobs on you: it stays, and these keys work)
      kicker = function() return N.trip and (N.trip.body and "YOU DIED" or NS.NavFly.Up() and "IN THE AIR" or "ON THE WAY") or "NAVIGATION" end,
      tabs = function() return { "GO" } end,
      tour = { { text = "Type what you want: Blood of Heroes, Ankh, a town, a trainer. It finds the nearest one and the arrow takes you there.",
        note = "HUD draws the way on the ground. MAP is where you circle out bad ground." } },
      find = function()
        if N.trip then return nil end
        return { hint = N.list and "and what else?" or "what do you need?", get = function() return N.words or "" end, set = function(w) N.Words(w or "") open = nil end,
          enter = function() open = nil end }
      end,
      hero = function()
        local t = N.trip
        if not t or listing(t) then return nil end
        local d = N.Left()
        local dock = t.at and t.at.dock
        if dock and dock.fly and t.state == "dock" then
          return { art = "nav", share = 0.55, file = "Interface\\AddOns\\BiSTools\\Media\\NavArrow", ink = "good", dim = true, look = N.Look(), big = "Fly", small = "to " .. dock.toName }
        end
        if dock and (t.state == "dock" or t.state == "ride") then
          local left, leaves, sure = N.Ride()
          return { art = "nav", share = 0.55, file = "Interface\\AddOns\\BiSTools\\Media\\NavArrow", ink = "good", dim = true, look = N.Look(),
            big = t.state == "ride" and "On board" or left and (sure and "" or "~") .. clock(left) or "Wait here",
            small = t.state == "ride" and "to " .. dock.toName or left and (leaves and "it leaves" or "until it is here") or N.Title() }
        end
        return { art = "nav", share = 0.55, file = "Interface\\AddOns\\BiSTools\\Media\\NavArrow", ink = INK[t.state] or "accent",
          big = t.state == "here" and "Arrived" or d and yards(d) or t.at and where(t.at) or "-",
          small = t.no and N.Said(t) or t.state == "seen" and t.thing.parts and "Here: " .. N.Title() or WORDS[t.state] or (not d and (Q.Me() and "another continent" or "no position in here")) or t.state == "go" and NS.NavLuck and NS.NavLuck.Words(t) or N.Title(),      -- ("Dreamfoil 40%, 5 looks")
          dim = t.state == "here" or not d, turn = N.Turn, look = N.Look(), reels = d and t.state ~= "here" or nil }
      end,
      boxes = function()
        local t = N.trip
        if not t or listing(t) then return {} end
        local out = { { "ARRIVE", t.state == "here" and "now" or time(N.Eta()), "gold", tip = N.Lab() and "PathLab's way" or "In a straight line. PathLab would find the way round" } }
        local fly = t.at and t.at.dock and t.at.dock.fly
        if fly then out[#out + 1] = { "FLIGHT", "~" .. Hm.Time(fly.secs), "ink", tip = fly.a.name .. " to " .. fly.b.name } return out end
        if t.at and t.at.dock then                           -- (the way to a ride: its clock instead of the counts)
          local left, leaves, sure = N.Ride()
          out[#out + 1] = { leaves and "LEAVES" or "DOCKS", left and (sure and "" or "~") .. clock(left) or "?", "ink",
            tip = left and "From everybody who rode it with a BiS addon" or "Nobody with a BiS addon has timed it yet" }
          return out
        end
        if t.order then out[#out + 1] = { "STOP", (t.i - 1) % #t.order + 1 .. " of " .. #t.order, "ink" } end
        if t.kind == "node" then
          out[#out + 1] = { "GOT", tostring(t.got), "good" }
          out[#out + 1] = { "EMPTY", tostring(t.empty), "dim" }
        end
        return out
      end,
      rows = function()
        local out = {}
        local t = N.trip
        if not t then
          list = nil
          if N.said then
            out[#out + 1] = { head = true, text = N.said, card = "said", cardInk = "gold", tip = N.sums }
          end
          searchRows(out)
        elseif listing(t) then
          out[1] = { mark = "<", text = "Back", act = { word = "back", peek = true, fn = function() list = nil top() end } }
          local next_ = {}
          for _, p in ipairs(N.Of(t)) do next_[p.key] = true end
          for _, p in ipairs(t.thing.parts) do
            out[#out + 1] = { text = p.title, right = t.had[p.key] and "got " .. t.had[p.key] or next_[p.key] and "next" or nil, ink = t.had[p.key] and "good" or nil, card = "list",
              side = #t.thing.parts > 1 and off(p.title, "Off this trip: the rest of the way stays") or nil }
          end
        end
        local card, ink
        for _, r in ipairs(out) do if r.head then card, ink = r.card, r.cardInk else r.card, r.cardInk = card, ink end end
        return out
      end,
      big = function()
        local t = N.trip
        if not t then
          local f = looked()
          local list = f and f.quests and Tq.List() or {}
          return #list > 1 and { word = "GO TO ALL " .. #list, fn = function() if Tq.Round() ~= false then open = nil end top() end, tip = "The nearest first, the next one as soon as it is handed in" } or nil
        end
        if not (t and t.kind == "node" and t.at and not t.at.dock) or t.body or listing(t) then return nil end
        return { word = "NOTHING THERE", fight = true, fn = function() N.Nothing() end, tip = "You can see it is empty: on to the next spot. Works in a fight. A key for it: BiS> Keybinds, Nav: next spot" }
      end,
      say = function()                                      -- (what for: "20 Sacred Candle for ..."; a dungeon: how to get in)
        local t = N.trip
        if t then
          local note = t.note or t.goal and t.goal.note or nil
          local mark = NS.NavMarks and t.state ~= "here" and not t.body and NS.NavMarks.Say(t)      -- (gloves to change before the first plant; Cultivation)
          if mark then note = mark .. (note and ". " .. note or "") end
          local x = t.goal and t.state ~= "here" and not t.body and Hm.For(t.goal)[1]
          if t.at and t.at.dock and t.at.dock.fly then return (note and note .. ". " or "") .. "Fly to " .. t.at.dock.toName .. " first" end
          return x and (note and note .. ". " or "") .. Hm.Words(x) or note
        end
        local f = looked()
        return f and f.kind == "place" and f.spots and f.spots[1] and f.spots[1].note or nil
      end,
      keys = function()
        local t = N.trip
        local out = {}
        if t then
          if t.goal and t.state ~= "here" and not t.body then
            local on = t.at and t.at.dock and t.at.dock.fly
            -- (the first is the quickest there is: it glows. Arn, 24 Dec, RECALL beside FLY: "it should glow the best choice")
            for i, x in ipairs(Hm.For(t.goal)) do
              local k = not (on and x.way.fly) and Hm.Act(x.way) or nil
              if k then k.best = i == 1 or nil out[#out + 1] = k end
            end
            if on then out[#out + 1] = { word = "RIDE", fn = function() N.Aim(t.goal) top() end, tip = "No flight after all: the arrow goes straight there" } end
          end
          if t.thing.hand and Tq.round then out[#out + 1] = { word = "SKIP", fn = function() Tq.Skip() top() end, tip = "Not this one: on to the next" } end
          if t.state ~= "here" then
            if t.kind ~= "node" and not t.thing.hand and not t.body and not (t.at and t.at.dock) and (t.kind ~= "place" or #t.spots > 1) then out[#out + 1] = { word = t.state == "spot" and "NEXT" or "SKIP", fight = true, fn = function() N.On() end, tip = "On to the next spot" } end
            out[#out + 1] = { word = N.DB().hud and "HUD OFF" or "HUD ON", fight = true, fn = function() N.Hud() end, tip = "The line on the ground" }
          end
          if t.order and #t.order > 1 and t.state ~= "here" and not t.body and not (t.at and t.at.dock) then
            out[#out + 1] = { word = "REVERSE", fight = true, fn = function() N.Reverse() end, tip = "The loop the other way round. Again: the first way" }
          end
          if t.thing.parts and not listing(t) then out[#out + 1] = { word = "LIST", peek = true, fn = function() list = true top() end, tip = "What you are after, what each gave. OUT takes one off" } end
          if t.kind ~= "place" then out[#out + 1] = { word = "MAP", fn = function() NS.NavMap.Open(t.thing) end, tip = "Draw circles round ground to stay out of" } end
          out[#out + 1] = { word = t.state == "here" and not t.thing.hand and "DONE" or "END", fight = true, fn = function() N.Stop() top() end }
          return out
        end
        local first = looked()
        if open then out[#out + 1] = { word = "BACK", peek = true, fn = function() open = nil top() end }
        elseif N.Asked() ~= "" then out[#out + 1] = { word = "CLEAR", peek = true, fn = clear } end
        local add = adds(first)
        if add then out[#out + 1] = add end
        if first and first.kind ~= "place" and first.spots and #first.spots > 0 then
          out[#out + 1] = { word = "MAP", peek = true, fn = function() NS.NavMap.Open(first) end, tip = "Its spots on the map. Draw circles round ground to stay out of" }
        end
        return out
      end,
    },
  }
end

-- WHAT NAV GIVES THE ENGINE (Tools/Engine.lua; Arn, 23 Dec: "can you get me some candles ... a button to nav to the nearest place to get them
-- and how many"): the way to whoever sells an item, and to a place somebody names.
if NS.Engine then
  local A = NS.Engine
  local function go(thing, note)
    return function()
      if NS.Nav.Go(thing) then NS.Nav.trip.note = note end
      DP.OpenApp("nav")
    end
  end
  A.Doer({ key = "nav", kinds = { "item", "place" }, order = 30, does = function(t, ctx)
    local N, Q = NS.Nav, NS.NavFind
    if not NS.Registry:Enabled("nav") then return nil end
    local who = tostring(ctx.name or ""):match("^%S+") or "them"
    if t.kind == "place" then return { text = t.name, sub = who .. " is there, or wants you there", word = "GO", tip = "Nav takes you there", fn = go(t.go, "To " .. who) } end
    local many, have = A.HowMany(t)
    local enough = have > 0 and have >= (t.n or 1)
    local s = Q.Sellers(t.id)[1]
    if not s then return have > 0 and { text = t.name, sub = many } or nil end
    local at = s.spots[1]
    local far = at.d and ("%d yd"):format(at.d) or at.by and "by " .. at.by
    return { text = (t.n and t.n .. " " or "") .. t.name, sub = many .. ". " .. (enough and "Enough. " or "") .. s.title .. ", " .. (Q.MapName(at.m) or "?") .. (far and ", " .. far or ""), word = "GO", card = "GO BUY",
      tip = "Nav takes you to the nearest seller: " .. s.title, fn = go(s, "Buy " .. (t.n and t.n .. " " or "") .. t.name .. " for " .. who) }
  end })
end
