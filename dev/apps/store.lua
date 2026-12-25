-- dev/apps/store.lua - what the store says of each tool (24 Dec 2026, Tools/Store.lua; the kit's DeckStore.lua is tested in BiSTheme/dev/deck.lua)
return function(H)
  local ok, NS, R, W = H.ok, H.NS, H.R, H.W
  local D, F, DP = BiSTheme.Deck, NS.Store.FACTS, NS.DeckPages
  local on, combat = {}, W.combat                          -- (each switch as it was: put back at the end)
  W.combat = false
  DP.Tools()
  local n, KNOWN = 0, { wants = 1, isNew = 1, tells = 1, needs = 1, met = 1, news = 1, level = 1, upto = 1, begin = 1, roles = 1, sample = 1, how = 1 }
  for key in R:Each() do
    on[key] = R:Enabled(key)
    if key ~= "deck" then
      n = n + 1
      local f = F[key]
      ok(f, "the store has a line for " .. key .. " (Tools/Store.lua)")
      f = f or {}
      ok(type(f.tells) == "string" and #f.tells > 0 and #f.tells <= 60, key .. ": what others get to know", f.tells)
      for k in pairs(f) do ok(KNOWN[k], key .. ": a fact the kit knows", k) end
      ok(not f.needs or #f.needs <= 40, key .. ": what it needs, not cut", f.needs)
      ok(not f.news or #f.news <= 160, key .. ": the news, not cut")
      ok(not f.isNew or f.news, key .. ": new, so it says what it does")
      ok(not f.how or f.met and f.needs, key .. ": where to get it only when it looks for it")
      ok(not f.met or f.needs, key .. ": it looks for what it says it needs")
    end
  end
  for key in pairs(F) do ok(R:Get(key), "a line for a tool there is: " .. key) end
  on.deck = R:Enabled("deck") R:SetEnabled("deck", true)     -- (a tool's page is there while the phone is)
  D.setList = nil
  local list, tools, wants = D.StoreList(), 0, {}
  for _, e in ipairs(list) do
    if e.kind == "tool" then
      tools = tools + 1
      ok(e.tells == F[e.key].tells and (e.key == "questmob" and e.app == nil or e.app and D.defs[e.app]) and e.set, "it opens its page (questmob is a key: its settings): " .. e.key, e.app)
      for w in pairs(e.wants) do wants[w] = (wants[w] or 0) + 1 end
      ok(e.about and #e.about <= 32, "one line about it, not cut beside its GET key: " .. e.key, e.about)
    end
  end
  ok(tools == n, "every tool is in the store once", tools .. " of " .. n)
  for _, w in ipairs(D.WANTS) do ok((wants[w[1]] or 0) >= 3, "something for: " .. w[2], wants[w[1]]) end
  -- GET is the tool's own switch
  R:SetEnabled("sounds", false) D.setList = nil
  ok(D.StoreOf("set:BiSTools:sounds").state == "get" and D.StoreGet("set:BiSTools:sounds") == "have" and R:Enabled("sounds"), "GET = its switch")
  ok(D.StoreDrop("set:BiSTools:sounds") and not R:Enabled("sounds"), "off the phone = off")
  -- what it needs
  local keepC, keepG, keepL = _G.UnitClass, _G.IsInGuild, _G.UnitLevel
  _G.UnitClass = function() return "Shaman", "SHAMAN" end ok(F.combo.met() == true, "a shaman has totems")
  _G.UnitClass = function() return "Mage", "MAGE" end ok(F.combo.met() == false, "a mage has none")
  _G.UnitClass = nil ok(F.combo.met() == nil, "the game does not say: nobody knows")
  _G.UnitClass = keepC
  _G.IsInGuild = function() return false end ok(F.jobs.met() == false, "no guild, no jobs")
  _G.IsInGuild = keepG
  _G.UnitLevel = function() return 60 end D.setList = nil
  ok(not D.StoreFits(D.StoreOf("set:BiSTools:xp")), "60: nothing to level") _G.UnitLevel = keepL
  -- THE LOOK INTO EACH (the kit's D.LiveShow): every tool's real page, while it is off; no error, nothing switched on, nothing saved
  do
    local keepShop, keepShown, page, w, h = D.Mine().shop, D.frame and D.frame:IsShown(), D.page, D.W, D.H
    for key in R:Each() do if key ~= "deck" then R:SetEnabled(key, false) end end
    D.Mine().shop, D.setList = nil, nil
    local fresh, had = D.StoreNew() ok(fresh and had == 0, "every tool off: a new phone, GET APPS", had)
    D.Mine().shop = { ready = true }
    local function flat(t, seen) if type(t) ~= "table" then return tostring(t) end if seen[t] then return "~" end seen[t] = true
      local k = {} for x in pairs(t) do k[#k + 1] = x end table.sort(k, function(a, b) return tostring(a) < tostring(b) end)
      for i, x in ipairs(k) do k[i] = tostring(x) .. "=" .. flat(t[x], seen) end seen[t] = nil return "{" .. table.concat(k, ",") .. "}" end
    local own, drawn, blind = {}, 0, {}
    D.Show() D.page = "home" D.W, D.H = 300, 620 D.Paint()
    local time0, clock = _G.GetTime, _G.GetTime() _G.GetTime = function() return clock end
    for _, e in ipairs(D.StoreList()) do
      if e.kind == "own" and e.def and e.def.owner == "BiSTools" then own[#own + 1] = e.id ok(e.about and #e.about <= 33 and e.tells, "an app without a switch of its own has its line and its facts: " .. e.id) end
      if e.kind == "tool" and e.app then
        local db = R:DBFor(R:Get(e.key)) local before = flat(db, {})
        clock, D.liveBad = clock + 10, nil
        D.StoreOpen(e.id) D.Paint()
        local lf = D.storeLive() local seen = 0
        for _, x in ipairs(lf.pieces) do if x:IsShown() then seen = seen + 1 end end
        ok(D.page == D.STORE and D.Model().title == e.name, "its page: " .. e.key, D.page)
        ok(not D.liveBad and lf:IsShown() and seen >= 2, "it can be looked into while it is off: " .. e.key, tostring(D.liveBad) .. " " .. seen)
        ok(not R:Enabled(e.key) and (D.defs[e.app].errors or 0) == 0, "and is still off: " .. e.key)
        ok(flat(db, {}) == before, "nothing of it is saved by a look: " .. e.key)
        if e.key == "messages" then
          local who for _, x in ipairs(lf.pieces) do if x:IsShown() and x.kind == "row" and x.a.said == "Test Friend" then who = true end end
          ok(who and not next(db.people or {}) and #NS.Studio.kept == 0, "Messages: pretend people in it, and none of them stays")
        end
        drawn = drawn + 1
      end
    end
    ok(drawn == n - 1, "all of them but the one that is only a key", drawn)
    ok(table.concat(own, " ") == "BiSTools:run", "and there is only the one", table.concat(own, " "))
    _G.GetTime = time0
    D.StoreEnd() D.Mine().shop, D.W, D.H, D.page = keepShop, w, h, page
    if not keepShown then D.Hide() end
  end
  for key, v in pairs(on) do R:SetEnabled(key, v) end
  D.setList, W.combat = nil, combat
end
