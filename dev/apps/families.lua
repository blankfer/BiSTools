-- dev/apps/families.lua - 32 tools, 15 words on home (24 Dec 2026, Tools/Families.lua): every tool is somewhere, once, and its page says where.
return function(H)
  local ok, NS, R, W = H.ok, H.NS, H.R, H.W
  local D, FO, DP = BiSTheme.Deck, NS.Families, NS.DeckPages
  local on, combat, st = {}, W.combat, D.Store()
  W.combat = false D.fight = nil
  DP.Tools()
  local keepAt, keepTop, keepPin, page, trail = st.familyAt, st.top, st.familyPin, D.page, D.trail
  st.familyAt, st.top, st.familyPin = nil, {}, {}
  for key in R:Each() do on[key] = R:Enabled(key) if key ~= "deck" then R:SetEnabled(key, true) end end
  local ALONE = { Alts = 1, Bank = 1, Gold = 1, Jobs = 1, Mail = 1, Messages = 1, Sounds = 1, Town = 1 }
  local class = D.defs["BiSTools:class"].name               -- (your own class, or the plain word while the game does not say)
  local FAM = { Maps = 1, Workshop = 1, Dungeon = 1, Contacts = 1, Health = 1, PvP = 1, [class] = 1 }
  D.page, D.trail, D.appFind = "home", {}, nil
  local home, ours = {}, 0
  ok(D.HOST == "BiSTools", "the phone lives in this addon: no word for itself on home")
  for _, d in ipairs(D.Model().apps) do
    if d.owner == "BiSTools" then
      ours = ours + 1 home[d.name] = d
      ok(ALONE[d.name] or FAM[d.name] and d.family, "a word on home that is one of the fifteen (a new tool goes in Families.lua): " .. tostring(d.name))
    end
  end
  ok(ours == 15, "32 tools, 15 words", ours)
  local parts, signs, n = {}, {}, 0
  for _, f in ipairs(FO.LIST) do
    local fam = D.defs["BiSTools:" .. f.key]
    local ps = D.FamilyParts(fam)
    ok(#ps == #f.of, "all its parts are there: " .. fam.name, #ps)
    for _, p in ipairs(ps) do
      n = n + 1
      ok(not parts[p.def.id], "in one family only: " .. p.def.id) parts[p.def.id] = true
      D.page, D.trail = "home", {} D.FamilyGo(p.def.id)
      local m = D.Model()
      ok(D.page == p.def.id and m.parts and #m.parts == #ps and m.parts[m.partAt] and m.parts[m.partAt].def.id == p.def.id and m.title ~= "" and not m.title:find("BiS>", 1, true), "a title, and its bar at the foot: " .. p.def.id, m.title)
      local art = p.sign and io.open("Media/Phone/Sign" .. p.sign .. ".tga", "rb")
      ok(art and not signs[p.sign] and D.ART.sign:find("Media\\Phone\\Sign", 1, true), "a sign of its own: " .. p.def.id, p.sign) if art then art:close() signs[p.sign] = 1 end
      ok(#p.word <= 10 and not p.word:find("BiS>", 1, true), "a short plain word: " .. p.word)
      ok(tostring(m.kicker):lower() ~= p.word:lower() and tostring(m.kicker):lower() ~= fam.name:lower(), "nothing said twice: " .. p.word, m.kicker)
      if os.getenv("FAMILIES") then print(fam.name, p.word, "|", m.kicker) end
      -- typed: the part itself, first
      local found = D.Find(p.def.name:lower())
      local at for i, x in ipairs(found) do if x == p.def then at = i end end
      ok(at, "the search line finds it by its own name: " .. p.def.name)
      D.page = "home" D.Open(fam.id) ok(D.page == p.def.id, "the word opens the one you used last: " .. p.word, D.page)
    end
  end
  ok(n == 24, "24 of them fold", n)
  -- off: out of the bar, the others stay; the Apps page still has it with TURN ON
  R:SetEnabled("nav", false) D.page = "home" D.Open("BiSTools:rides")
  local m = D.Model() ok(#m.parts == 3 and m.parts[1].def.id == "BiSTools:rides", "a tool that is off is not in the bar", #m.parts)
  local found for _, r in ipairs(D.AppRows()) do if r.text == "Nav" and r.right == "OFF" then found = true end ok(r.text ~= "Workshop", "no family on the Apps page") end
  ok(found, "the Apps page has it, to turn on")
  ok(not FO.Hand(), "handed in once")
  for key, v in pairs(on) do if key ~= "deck" then R:SetEnabled(key, v) end end
  st.familyAt, st.top, st.familyPin = keepAt, keepTop, keepPin
  D.page, D.trail = page, trail
  W.combat = combat
end
