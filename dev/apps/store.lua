-- dev/apps/store.lua - what the store says of each tool (24 Dec 2026, Tools/Store.lua; the kit's DeckStore.lua is tested in BiSTheme/dev/deck.lua)
return function(H)
  local ok, NS, R, W = H.ok, H.NS, H.R, H.W
  local D, F, DP = BiSTheme.Deck, NS.Store.FACTS, NS.DeckPages
  local on, combat = {}, W.combat                          -- (each switch as it was: put back at the end)
  W.combat = false
  DP.Tools()
  local n, KNOWN = 0, { wants = 1, isNew = 1, tells = 1, needs = 1, met = 1, news = 1, level = 1, upto = 1 }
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
      ok(e.about and #e.about <= 60, "one line about " .. e.key, e.about)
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
  for key, v in pairs(on) do R:SetEnabled(key, v) end
  D.setList, W.combat = nil, combat
end
