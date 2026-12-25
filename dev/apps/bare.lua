-- dev/apps/bare.lua - A PLAYER WITH NONE OF THE OTHER ADDONS (25 Dec 2026, Arn: "Tests of apps if don't have the third party database").
-- No Questie, TSM, Auctionator, Journalator, Nova, PathLab, Syndicator, dungeon journal, transport clock, nor another BiS addon. Every page of
-- the phone, every tab: it draws, it never shows a number nobody knows, what is missing is said ONCE and its key ends at the Data page.
return function(H)
  local ok, NS, R, W = H.ok, H.NS, H.R, H.W
  local E, D, DP = _G, BiSTheme.Deck, NS.DeckPages
  local THEIRS = { "TSM_API", "Auctionator", "Journalator", "NITdatabase", "ForeverTransportDB", "Syndicator", "PathlabAPI", "GetLibQuestieDB", "LibQuestieDB", "ForeverDungeonJournal_NS", "RXPGuides",
    "BiSGuildAPI", "BiSHealingAPI", "BiSShellAPI", "BiSGambaAPI", "BiSMemoriesAPI" }
  local keep, on, combat, addons, class = {}, {}, W.combat, rawget(E, "C_AddOns"), E.UnitClass
  for _, k in ipairs(THEIRS) do keep[k] = rawget(E, k) E[k] = nil end
  E.C_AddOns = setmetatable({ IsAddOnLoaded = function(n) return n == "BiSTools" end,
    GetAddOnInfo = function(n) if n == "BiSTools" then return n, n, "", true end return n, nil, nil, false, "MISSING" end }, { __index = addons })
  E.UnitClass = function() return "Shaman", "SHAMAN" end
  -- (what the tests before this one read from pretend addons is forgotten: this player just logged in)
  local Q, F = NS.NavFind, NS.Flipper
  local was = { lib = Q.lib, book = Q.book, prices = NS.Recipes.prices, kept = NS.Recipes.kept, crate = NS.Recipes.crate, vals = NS.Gold.vals, afford = NS.Gold.afford, doors = NS.NavDoors.list, words = NS.Nav.words, trip = NS.Nav.trip }
  Q.lib, Q.book, NS.Recipes.prices, NS.Recipes.kept, NS.Recipes.crate, NS.Gold.vals, NS.Gold.afford, NS.NavDoors.list, NS.Nav.words, NS.Nav.trip = nil, nil, nil, nil, nil, nil, nil, nil, nil, nil
  W.combat = false
  for key in R:Each() do on[key] = R:Enabled(key) R:SetEnabled(key, true) end
  D.Unlock(true) D.setList = nil D.page = "home" D.Show()
  ok(not Q.Lib() and not F.HasPrices() and not F.HasJournal() and NS.Data.Missing() == #NS.Data.LIST, "really none of them", tostring(Q.Lib()) .. " " .. tostring(F.HasPrices()) .. " " .. tostring(F.HasJournal()) .. " " .. NS.Data.Missing() .. " of " .. #NS.Data.LIST)

  -- EVERY PAGE, EVERY TAB
  local NEEDS = { ["BiSTools:tool-nav"] = true, ["BiSTools:tool-flip"] = true, ["BiSTools:tool-gold"] = true, ["BiSTools:tool-recipes"] = true }
  local pages, bad, asked = 0, {}, {}
  local ids = {}
  for id, d in pairs(D.defs) do if type(d.page) == "table" and not d.open and not d.parked then ids[#ids + 1] = id end end
  table.sort(ids)
  for _, id in ipairs(ids) do
    local d = D.defs[id]
    local tab, errors = d.tab, d.errors
    d.errors = nil
    local tabs = d.page.tabs and d.page.tabs() or { "" }
    for i = 1, #tabs - (d.page.setTab and 1 or 0) do
      d.tab, D.page = i, id
      local at = id .. " " .. tostring(tabs[i])
      local fine, m = pcall(D.Model)
      if not fine then bad[#bad + 1] = at .. ": " .. tostring(m)
      else
        pages = pages + 1
        local needs, said = 0, {}
        local function say(v) if v ~= nil and v ~= false and type(v) ~= "table" and type(v) ~= "function" then said[#said + 1] = tostring(v) end end
        say(m.title) say(m.kicker) say(m.text)
        if type(m.hero) == "table" then say(m.hero.big) say(m.hero.small) end
        for _, b in ipairs(m.boxes or {}) do say(b[1]) say(b[2]) end
        for _, r in ipairs(m.rows or {}) do
          say(r.text) say(r.sub) say(r.right) say(r.tip)
          if r.act and r.act.fn == NS.Data.Open then
            needs = needs + 1 asked[id] = r
            if #r.text > 31 or #(r.sub or "") > 32 then bad[#bad + 1] = at .. ": too long beside its key: " .. r.text end
          end
        end
        if #(m.rows or {}) == 0 and (m.text or "") == "" and not m.hero then bad[#bad + 1] = at .. ": an empty page that says nothing" end
        if needs ~= (NEEDS[id] and 1 or 0) then bad[#bad + 1] = at .. ": says what is missing " .. needs .. " times" end
        for _, s in ipairs(said) do
          if s:find("%f[%a]nil%f[%A]") or s:find("none up") or s:find("last seen") or s:find("nothing worth making") or id == "BiSTools:tool-flip" and s:find("%d+[gsc]%f[%W]") then bad[#bad + 1] = at .. ": \"" .. s .. "\"" end
        end
        local drawn, why = pcall(D.Paint)
        if not drawn then bad[#bad + 1] = at .. " paint: " .. tostring(why) end
      end
      if (d.errors or 0) > 0 then bad[#bad + 1] = at .. ": " .. d.errors .. " errors" end
    end
    d.tab, d.errors = tab, errors
  end
  ok(#bad == 0 and pages > 50, "every page without any other addon", pages .. " pages; " .. table.concat(bad, " / "))
  for id in pairs(NEEDS) do
    D.page = id
    asked[id].act.fn()
    ok(D.page == "set:BiSTools:data", "its key ends at the Data page: " .. id, D.page)
  end
  -- RECIPES: what nobody looked up is not "none up"; that is said only by who looked (TSM), and Auctionator has its own word
  do
    local d = D.defs["BiSTools:tool-recipes"]
    local function words(w)
      W.now = W.now + 100 NS.Recipes.prices, NS.Recipes.kept, NS.Recipes.crate = nil, nil, nil
      local n = 0
      for i = 1, #d.page.tabs() do for _, r in ipairs(d.page.rows(i) or {}) do for _, s in ipairs({ r.text or "", r.sub or "", r.right or "" }) do if tostring(s):find(w, 1, true) then n = n + 1 end end end end
      return n
    end
    ok(words("auction") > 0 and words("none up") == 0 and words("not seen") == 0, "no price addon: at the auction house, no more", words("auction"))
    E.TSM_API = { GetCustomPriceValue = function() end, ToItemString = function() end }
    ok(words("none up") > 0 and words("What they cost") == 0, "TSM looked: none up", words("none up")) E.TSM_API = nil
    E.Auctionator = { API = { v1 = { GetAuctionPriceByItemID = function() end } } }
    ok(words("not seen") > 0 and words("none up") == 0 and words("What they cost") == 0, "Auctionator alone: not seen yet") E.Auctionator = nil
    NS.Recipes.prices, NS.Recipes.kept, NS.Recipes.crate = nil, nil, nil
  end
  -- FLIPPER still says what to get and make; its Librams too
  local fdb = R:DBFor(R:Get("flip"))
  local goal, n = fdb.goal, fdb.n
  local function flip(want) fdb.goal = want D.defs["BiSTools:tool-flip"].tab = 1 D.page = "BiSTools:tool-flip" return D.Model() end
  local m, buys, money = flip(12655), 0, 0
  for _, r in ipairs(m.rows) do if r.act and r.act.word == "FIND" then buys = buys + 1 end if r.text and (r.text:find("WHERE TO STOP", 1, true) or r.text:find("the cheapest way", 1, true)) then money = money + 1 end end
  ok(buys >= 2 and money == 0 and #(m.boxes or {}) == 0 and F.Plan(12655, 10).verdict == nil, "what to get, with FIND; no verdict, no money", buys)
  W.now = W.now + 1 m = flip(8195)                          -- (a green you make: the dust in it has a cheapest way, for those who know prices)
  for _, r in ipairs(m.rows) do ok(not (r.text and r.text:find("the cheapest way", 1, true)), "no way called cheapest", r.text) end
  W.now = W.now + 1
  m = flip(18329) local clean, need = true, 0
  for _, r in ipairs(m.rows) do if tostring(r.right):find("%d[gsc]") then clean = r.text end if r.act and r.act.fn == NS.Data.Open then need = need + 1 end end
  ok(clean == true and need == 1, "a Libram: the same", clean)
  fdb.goal, fdb.n = goal, n

  -- THE STORE: "make gold" and "find my way" still offer them, and what is missing has a key
  local shop, st = D.Mine().shop, {}
  for _, k in ipairs({ "nav", "gold", "flip" }) do R:SetEnabled(k, false) end
  D.Mine().shop = { ready = true, wants = { gold = true, way = true } }
  D.setList, D.paints = nil, (D.paints or 0) + 1
  D.StoreOpen(nil, 1)
  for _, e in ipairs(D.StorePicks(true)) do st[e.key or e.id] = e end
  for _, k in ipairs({ "nav", "gold", "flip" }) do
    ok(st[k] and st[k].met == false, "offered to somebody without the data: " .. k)
    D.StoreOpen("set:BiSTools:" .. k)
    local how for _, r in ipairs(D.Model().rows) do if r.act and r.act.word == "HOW" then how = r end end
    ok(how and how.sub == "Not here yet" and how.text:find("^Needs: "), "its page says what is missing: " .. k)
    how.act.fn()
    ok(D.page == "set:BiSTools:data", "HOW = where to get it: " .. k, D.page)
  end
  D.StoreEnd() D.Mine().shop = shop

  -- (as it was)
  D.page = "home" D.Close()
  for k, v in pairs(on) do R:SetEnabled(k, v) end
  for _, k in ipairs(THEIRS) do E[k] = keep[k] end
  E.C_AddOns, E.UnitClass, W.combat, D.setList = addons, class, combat, nil
  Q.lib, Q.book, NS.Recipes.prices, NS.Recipes.kept, NS.Recipes.crate, NS.Gold.vals, NS.Gold.afford = was.lib, was.book, was.prices, was.kept, was.crate, was.vals, was.afford
  NS.NavDoors.list, NS.Nav.words, NS.Nav.trip = was.doors, was.words, was.trip
end
