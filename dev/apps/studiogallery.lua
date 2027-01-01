-- dev/apps/studiogallery.lua - the pictures for the store page (25 Dec 2026, Core/StudioGallery.lua): every one stands on its place, as big as it says, with words
-- beside it and nobody real in it, and everything is as it was after.
return function(H)
  local ok, NS, R, W = H.ok, H.NS, H.R, H.W
  local D, ST, G = BiSTheme.Deck, NS.Studio, NS.Studio.Gallery
  local keepUI = rawget(_G, "UIParent")                    -- (the suite has none here; the client always does)
  _G.UIParent = keepUI or CreateFrame("Frame")
  if not (UIParent.GetWidth and (UIParent:GetWidth() or 0) > 0) then UIParent:SetSize(2415, 1358) end
  local combat, had = W.combat, R:Enabled("deck")
  W.combat = false
  R:SetEnabled("deck", true)
  D.Unlock(true) D.ring, D.listOpen = nil, nil
  for id in pairs(D.lives) do D.lives[id] = nil end
  D.page = "home" D.Close()
  local function flat(v, out, path, deep)
    if type(v) ~= "table" or deep > 9 then out[path] = tostring(v) return out end
    for k, x in pairs(v) do flat(x, out, path .. "." .. tostring(k), deep + 1) end
    return out
  end
  D.Store() D.Mine()
  local mineWas = D.Store().mine
  D.Mine().live.pretend = true      -- (somebody who used it: what is his must not be in the pictures)
  local real = D.store
  local was, words = flat(_G.BiSToolsDB, {}, "db", 0), {}
  local pages = {}
  for id, d in pairs(D.defs) do pages[id] = d.page end
  local list, bad = G.Shots(), {}
  -- (what the first run in the game had on it, 25 Dec: a note that waits, a guildmate's name on the ride, another addon's app)
  local rides, notes = NS.DeckPages.Rides, D.notes
  NS.DeckPages.Rides = function() return { { kind = "zeppelin", to = "Undercity", timed = true, left = 60, sure = 0, by = "Somebody Real" } } end
  local rideWas = NS.DeckPages.Rides
  table.insert(D.notes, 1, { id = "real", kind = "phone", title = "A real one", at = 0 })
  D.Register{ owner = "BiSOther", key = "app", name = "Othello", page = { rows = function() return {} end } }
  ok(#list == 14 and #ST.Shots() > #list, "fourteen pictures for the page, handed to the studio with the rest", #list)
  local function said(f, out, deep)                        -- every word on the phone's pieces
    for _, w in ipairs(f.pieces or {}) do if w:IsShown() then for _, k in ipairs({ "a", "b", "c", "v", "e1", "e2" }) do local s = w[k] local t = s and s.GetText and s:GetText() if type(t) == "string" then out[#out + 1] = t end end end end
    return out
  end
  local people, pp = 0, ST.Phone.People
  ST.Phone.People = function(open, cast) people = people + (cast == G.CAST and 1 or -100) return pp(open, cast) end
  for _, s in ipairs(list) do
    local set = s.set
    ok(s.id:match("^gallery%-%d%d%-%l+$") and not s.probe and #s.caption < 300 and #set.head <= 28 and #set.sub <= 95 and set.brand == "BiS>OS", "its words fit: " .. s.id, #set.sub)
    ok(not (s.caption .. set.head .. set.sub):find("\226\128\148"), "no long dash: " .. s.id)
    local handler, err = geterrorhandler and geterrorhandler(), nil
    local ring = D.Ring
    D.ring, D.ringSaid = { id = "real", kind = "phone", title = "A real one", secs = 11 }, nil      -- (31 Dec: one was up, and nine pictures were not taken)
    local fine, f, why = pcall(s.Stage)
    if D.ring and D.ring.id == "real" then bad[#bad + 1] = s.id .. ": a real card is still up" end
    if fine and f and D.Ring{ id = "late", kind = "phone", title = "Another real one" } then bad[#bad + 1] = s.id .. ": a card that comes now gets in" end
    if not (fine and f) then bad[#bad + 1] = s.id .. ": " .. tostring(fine and why or f)
    else
      local p = f.point
      if not f:IsVisible() then bad[#bad + 1] = s.id .. ": not in sight" end
      if p[1] ~= "CENTER" or p[3] ~= "BOTTOMLEFT" then bad[#bad + 1] = s.id .. ": not on its place" end
      local uw, x = UIParent:GetWidth(), p[4] * D.Scale()
      local right = x > uw / 2
      if (set.side == "right") == right then bad[#bad + 1] = s.id .. ": the phone stands on its words" end
      if math.abs((D.Store().scale or 1) - (s.id:find("windows") and 1.45 or 1.75)) > 0.001 then bad[#bad + 1] = s.id .. ": not that big" end
      for id, d in pairs(D.defs) do if d.errors and d.errors ~= 0 and next(type(d.errors) == "table" and d.errors or {}) then bad[#bad + 1] = s.id .. ": an error in " .. id end end
      local all = table.concat(said(f, {}), " | ")
      if D.Mine().live.pretend then bad[#bad + 1] = s.id .. ": what is yours is in it" end
      if math.abs(D.H - 560) > 1 then bad[#bad + 1] = s.id .. ": not that tall " .. D.H end
      words[s.id:match("%d%d%-(%l+)")] = all
      if D.light and D.light:IsShown() or #D.notes > 0 then bad[#bad + 1] = s.id .. ": a red light on it" end
      if all:find("Somebody Real") then bad[#bad + 1] = s.id .. ": a real name on it" end
      if D.surf ~= D.mainSurf then bad[#bad + 1] = s.id .. ": the wrong surface" end
      if all:find("Test Friend") or all:find("Longname") then bad[#bad + 1] = s.id .. ": a test name on the page" end
      if s.id:find("windows") then
        local n = 0
        for id, x in pairs(D.winSurfs) do if x.frame:IsShown() then n = n + 1 end end
        ok(n == 2 and D.KindOf("BiSTools:tool-nav") == "bar" and D.KindOf("BiSTools:tool-messages") == "phone", "a second phone and a bar beside it", n)
      end
      if s.id:find("lock") then ok(D.Locked() and D.WallNow().key == "fire", "locked, the campfire on it") end
      if s.id:find("recap") then ok(D.defs["BiSTools:tool-recap"].page.text == nil, "five hits, and not the words of an evening without any") end
      if NS.Live.Ride({ { stop = { id = "x" }, sched = { left = 5 } } }) or next(D.lives) and D.lives.ride then bad[#bad + 1] = s.id .. ": a real ride in the pill" end
      if s.id:find("consumes") then
        local at, twice, last = {}, nil, nil
        for _, row in ipairs(NS.Consumes.Look().list) do local h = NS.Consumes.Head(row) if h ~= last and at[h] then twice = h end at[h], last = true, h end
        ok(not twice and NS.Consumes.Look().list[1][2] == "fed", "what is eaten first, every heading once", twice)
      end
      if s.id:find("jobs") then ok(D.ring and D.ring.title == "Scholomance", "the job's card is up") end
    end
    s.Clear()
    if D.Ring ~= ring then bad[#bad + 1] = s.id .. ": the phone does not ring any more" end
    if #ST.kept > 0 or #ST.shown > 0 or D.store ~= real then bad[#bad + 1] = s.id .. ": not all put back" end
    if D.locked or D.ring or D.frame:IsShown() or D.foot and D.foot:IsShown() then bad[#bad + 1] = s.id .. ": left something behind" end
    for _, x in pairs(D.winSurfs) do if x.frame:IsShown() then bad[#bad + 1] = s.id .. ": a window stayed" end end
    if math.abs(D.frame:GetScale() - D.Scale()) > 1e-6 then bad[#bad + 1] = s.id .. ": the phone kept its size" end
  end
  ST.Phone.People = pp
  ok(people == 4, "wherever people are seen, it is this cast", people)
  ok(#bad == 0, "every picture stands and goes again", table.concat(bad, "  |  "):sub(1, 1500))
  for id, d in pairs(D.defs) do if pages[id] and d.page ~= pages[id] then bad[#bad + 1] = id end end
  ok(#bad == 0, "every app has its own page back", table.concat(bad, " "))
  local now, d = flat(_G.BiSToolsDB, {}, "db", 0), nil
  for k, v in pairs(was) do if now[k] ~= v then d = k end end
  for k in pairs(now) do if was[k] == nil then d = k end end
  ok(not d, "nothing of yours is changed", d)
  ok(words.messages:find("10 agi", 1, true) and words.messages:find("SHOP", 1, true) and words.consumes:find("FOOD & EXTRAS", 1, true) and words.bosses:find("Greenskin", 1, true) and words.gold:find("Righteous Orb", 1, true) and words.recap:find("killing blow", 1, true) and words.nav:find("NOTHING THERE", 1, true), "each shows what it says")
  ok(words.home:find("Grom'gol", 1, true) and words.home:find("Tahu Longmeadow", 1, true) and words.home:find("Workshop", 1, true) and not words.home:find("Othello", 1, true), "home: a ride nobody real timed, only our own words", words.home)
  ok(words.search:find("Phone size", 1, true) and words.search:find("175%", 1, true), "the sentence on the picture finds its setting", words.search)
  ok(words.killers:find("Kestra Dawnmere", 1, true) and words.killers:find("6 times, you 4 times", 1, true) and words.killers:find("- RIVAL", 1, true) and words.killers:find("+ RIVAL", 1, true), "who killed you: one of them a rival already", words.killers)
  ok(words.cards:find("the last match", 1, true) and words.cards:find("SPIN", 1, true) and not (NS.MatchCards.last and NS.MatchCards.last.pretend), "the cards were dealt, and the pretend match is gone", words.cards)
  ok(select(2, words.consumes:gsub("Shaman", "")) == 1, "your list is named once", words.consumes)
  ok(not words.store:find("TURN ON", 1, true) and words.store:find("GET", 1, true) and words.store:find("Messages", 1, true), "the store, somebody who has only begun: Messages first", words.store)
  ok(D.notes == notes and notes[1].id == "real" and NS.DeckPages.Rides == rideWas and not D.defs["BiSOther:app"].hidden, "what waits, the rides and the others are back")
  table.remove(D.notes, 1) NS.DeckPages.Rides = rides D.defs["BiSOther:app"] = nil
  D.Light()
  do -- the shop's button is what the shop really says when you know the enchant
    local Rc, name, knows, me, on = NS.Recipes, NS.Recipes.Name, NS.Recipes.Knows, NS.Recipes.Me, R:Enabled("shop")
    Rc.Me = function() return { have = 1, known = { [20012] = true } } end
    Rc.Name = function(id) return id == 20012 and "Gloves - Greater Agility" or "recipe " .. id end
    Rc.Knows = function(id) return id == 20012 end
    NS.Shop.index = nil
    R:SetEnabled("shop", true)
    local l = G.CAST[1][#G.CAST[1]]
    local o = NS.Engine.Look({ raw = l, low = l:lower(), name = "Brakka Emberhand", from = "whisper" })[1]
    ok(o and o.text == G.OFFER.text and o.sub == G.OFFER.sub and o.word == G.OFFER.word and o.key == G.OFFER.key, "Brakka's button, word for word", o and table.concat({ o.key, o.text, tostring(o.sub), tostring(o.word) }, " / "))
    Rc.Name, Rc.Knows, Rc.Me, NS.Shop.index = name, knows, me, nil
    R:SetEnabled("shop", on)
  end
  -- THE SUMS on the gold page are sums (a picture people read closely)
  local g = G.Gold()
  local sum = 0
  for _, r in ipairs(g.rows) do if r.card == "run" and not r.head then sum = sum + tonumber(r.right:match("%d+")) end end
  ok(sum == 69 and g.boxes[2][2] == "69g" and math.floor(69 * 60 / 34 + 0.5) == 122 and g.boxes[1][2] == "122g", "the run adds up")
  local dmg = 0
  for _, r in ipairs(G.DEATH.rows) do dmg = dmg + tonumber(r.right) end
  ok(dmg == G.DEATH.boxes[1][2] and G.DEATH.boxes[3][2] == #G.DEATH.rows, "the death too", dmg)
  D.Store().mine = mineWas
  D.Mine().live.pretend = nil
  R:SetEnabled("deck", had)
  W.combat = combat
  _G.UIParent = keepUI
end
