-- dev/apps/asked.lua - WHAT THE SEARCH LINE CAN BE ASKED (Tools/Asked.lua, the library's Ask.lua and DeckFind.lua; 30 Dec 2026).
-- EVERY entry the whole phone hands in is walked: nothing that sends, spends, throws away or stops the combat log may stand there, and one press does only what has its name or thing behind it.
return function(H)
  local ok, Dk, W, NS = H.ok, H.Dk, H.W, H.NS
  local G, Q, AK, st = _G, _G.BiSTheme.Ask, NS.Asked, Dk.Store()
  local keep = { page = Dk.page, combat = W.combat, used = st.used, find = st.find, start = NS.Messages.Start, dial = NS.Call.Dial, open = NS.DeckPages.OpenApp, words = NS.Nav.words, towns = NS.NavFind.towns,
    pals = NS.Recap.DB().pals, link = NS.Link.List, list = NS.Messages.List, state = Dk.State, on = rawget(NS.Registry, "Enabled"), off = st.off }
  NS.Registry.Enabled = function() return true end
  st.off, Dk.State = nil, function() return "on" end          -- (every app, its tool on or not)
  W.combat = false
  st.used, st.find = nil, nil
  Dk.Show() Dk.page = "home"
  local did = {}
  local function note(w) return function(a) did[#did + 1] = w .. " " .. tostring(type(a) == "table" and a.name or a) return true end end
  NS.Messages.Start, NS.Call.Dial, NS.DeckPages.OpenApp = note("start"), note("dial"), note("open")
  NS.Link.List = function() return { { name = "Oswin", here = true }, { name = "Kestra", here = false } } end
  NS.Messages.List = function() return { { key = "a", p = { name = "Thalgrim-Realm" } }, { key = "b", p = { name = "Hollis", tag = "Hollis#1" } } } end
  NS.Recap.DB().pals = { ["Wilma Thorne"] = {} }
  NS.NavFind.towns = { { name = "Everlook", zone = "Winterspring" } }
  Q.Old() Q.Rest()

  -- who
  local by = {}
  for _, p in ipairs(AK.People()) do by[p[1]] = p end
  ok(by.Oswin and by.Oswin.on == nil and by.Kestra and by.Kestra.on == false and by.Thalgrim and by["Wilma Thorne"] and not by.Hollis, "your linked phones, who you write with, your pals; a Battle.net friend is no character", (function() local t = {} for k, p in pairs(by) do t[#t + 1] = k .. "=" .. tostring(p.on) end return table.concat(t, ",") .. " messages " .. tostring(NS.Registry:Enabled("messages")) .. " nav " .. tostring(NS.Registry:Enabled("nav")) end)())
  local function first(typed) local l = Q.Fill(typed, 6) return l[1] and l[1].line, l end
  ok(first("message os") == "Message Oswin", "message, a name", first("message os"))
  ok(first("go to ever") == "Go to Everlook", "a town", first("go to ever"))
  ok(first("go to flight") == "Go to Flight master", "what a town has", first("go to flight"))
  ok(#did == 0, "an offer runs nothing", table.concat(did, " / "))

  NS.Registry.Enabled = function() return false end Q.Old() Q.Rest()
  ok(#AK.Places() == 0 and #AK.List() == 1 and first("message os") ~= "Message Oswin", "a tool that is off offers nothing") NS.Registry.Enabled = function() return true end Q.Old() Q.Rest()

  -- the whole line
  local r = Q.Do("message Oswin") ok(r and r.gone and did[1] == "start Oswin" and did[2] == "open messages", "message: the conversation, nothing sent", table.concat(did, " / "))
  did = {} r = Q.Do("call Oswin") ok(r and r.text == "Ringing Oswin." and did[1] == "dial Oswin", "call: rings", did[1])
  did = {} ok(Q.Do("call Osw") == nil and #did == 0, "half a name: nobody is rung")
  NS.Call.Dial = function() return nil, "Not online" end r = Q.Do("call Kestra") ok(r.text == "Not online." and r.ink == "warn", "it could not: why", r.text)
  did = {} r = Q.Do("go to blood of heroes") ok(r and did[1] == "open nav" and NS.Nav.words == "blood of heroes", "go to: Nav looks for it itself", NS.Nav.words)
  W.combat = true did = {} local lock = G.InCombatLockdown G.InCombatLockdown = function() return true end
  ok(#Q.Fill("message os", 6) == 0 and Q.Do("message Oswin").text == "Not in a fight." and #did == 0, "nothing in a fight") G.InCombatLockdown = lock W.combat = false

  -- all of them
  local n, bad, line = 0, {}, 0
  for _, x in ipairs(Q.Index()) do
    local e = x.e
    n = n + 1
    local low = e.name:lower()
    if type(e.name) ~= "string" or #e.name > 40 then bad[#bad + 1] = "long: " .. tostring(e.name) end
    if e.run and e.care ~= "free" and e.care ~= "press" then bad[#bad + 1] = "no care: " .. low end
    for _, no in ipairs({ "delete", "erase", "disband", "kick", "destroy", "log out", "start over", "sell all", "buy", "bid", "post ", }) do
      if e.care == "press" and low:find(no, 1, true) == 1 then bad[#bad + 1] = "never: " .. low end
    end
    if e.takes == "onoff" and low:find("combat log", 1, true) then bad[#bad + 1] = "the log: " .. low end
    if e.care == "press" and (low == "keep them for" or low == "the phone") then bad[#bad + 1] = "only on its page: " .. low end
    if low == "keep them for" or low == "the phone" then line = line + 1 end
  end
  if os.getenv("DUMPREG") then assert(loadfile(os.getenv("DUMPREG") .. "/dump.lua"))(Q, os.getenv("DUMPREG") .. "/tools.reg") end
  if os.getenv("SHOWASK") then for _, x in ipairs(Q.Index()) do print(x.e.care or "-", x.e.takes or "-", x.name or x.e.name, type(x.e.about) == "string" and x.e.about or "") end end
  ok(#bad == 0, "none of what may be asked is on the list of what may never", table.concat(bad, " / "))
  ok(n > 150 and line == 2, "(and that was the whole phone)", n .. " " .. line)
  ok(#Q.Unexplained() == 0, "every short word in a name is explained (Ask.Means)", table.concat(Q.Unexplained(), " / "))
  -- a sentence finds the thing it means (Arn: "how do i mark a rival", "how can i make this bigger")
  do
    local a, G = Q.Answer("how do i mark a rival"), _G
    ok(a and a.rows[1].text == "Mark a rival", "how do i mark a rival", a and a.rows[1].text)
    local plr, who, mark = rawget(G, "UnitIsPlayer"), rawget(G, "GetUnitName"), NS.Recap.RivalFromTarget
    local pressed = 0 NS.Recap.RivalFromTarget = function() pressed = pressed + 1 return true end
    G.UnitIsPlayer, G.GetUnitName = function() return true end, function() return "Thalgrim" end
    local r = Q.Answer("how do i mark a rival").rows[1] ok(r.act.word == "MARK" and pressed == 0, "your target, and only by a press", r.act.word) r.act.fn() ok(pressed == 1 and r.sub == "Marked as a rival.", "marked", r.sub)
    G.UnitIsPlayer = function() return false end r = Q.Answer("how do i mark a rival").rows[1] ok(r.sub == "Target them, then ask again." and r.act.word == "SHOW", "nobody targeted: how it is done", r.sub)
    -- the real one: into the tracker's own list, and nobody who stands there is lost (30 Dec: it wrote into another table, and the target key forgot the others)
    do
      local RC, ex, can = NS.Recap, rawget(G, "UnitExists"), rawget(G, "UnitCanAttack") local db = RC.DB() local was, apply, root, with = db.rivals, RC.ApplyButton, NS.DB().rivals, nil
      RC.RivalFromTarget, db.rivals, NS.DB().rivals = mark, { Grisela = { gold = true } }, nil RC.ApplyButton = function(d) with = d end
      G.UnitCanAttack = function() return true end
      G.UnitExists, G.UnitIsPlayer, G.GetUnitName = function() return true end, function() return true end, function() return "Thalgrim" end
      r = Q.Answer("how do i mark a rival").rows[1] r.act.fn() ok(db.rivals.Thalgrim and db.rivals.Grisela and NS.DB().rivals == nil and with == db, "marked in the tracker's list, the others stay", r.sub)
      r.act.fn() ok(db.rivals.Thalgrim and r.sub == "Thalgrim is a rival already.", "twice: still a rival", r.sub)
      db.rivals, RC.ApplyButton, NS.DB().rivals, G.UnitExists, G.UnitCanAttack = was, apply, root, ex, can
    end
    G.UnitIsPlayer, G.GetUnitName, NS.Recap.RivalFromTarget = plr, who, mark
    for _, s in ipairs({ "turn off a tool", "turn on a tool", "how do i move the phone", "log out", "leave the group", "whats my mana", "whos my tank" }) do
      local x = Q.Answer(s) if os.getenv("SHOWASK") then for _, y in ipairs(x and x.rows or {}) do print(s, "->", y.text, y.act and y.act.word) end end
      for _, y in ipairs(x and x.rows or {}) do ok(y.text ~= "Turn off" and y.text ~= "Turn on" or not y.act, "no key that wants a name: " .. s) ok(y.sw == nil, "no switch for: " .. s, y.text) end
    end
    a = Q.Answer("make the phone bigger") ok(a.rows[1].text == "Phone size" and a.rows[1].more and a.rows[1].less, "the phone's size", a.rows[1].text)
    a = Q.Answer("turn off the griefer alerts") ok(a.rows[1].text == "Griefer alerts" and a.rows[1].act.word:find("TURN", 1, true), "a switch of an app", a.rows[1].text)
    ok(Q.Answer("how many wipes did we have on that") == nil, "a fact: no switch")
    -- what Nav has a word for (Arn's picture, 30 Dec: "i want to turn in all my quests" - "I don't know that one", and Nav beside it: "10 to hand in")
    for _, t in ipairs({ { "i want to turn in all my quests", "Hand in your quests" }, { "hand in my finished quests", "Hand in your quests" }, { "where is the nearest mailbox", "Nearest mailbox" }, { "i need to repair", "Nearest repair" }, { "take me to the closest bank", "Nearest bank" },
      { "nearest reagent vendor", "Nearest reagents" }, { "where is the flight master", "Nearest flight master" } }) do
      a = Q.Answer(t[1]) ok(a and a.rows[1].text == t[2] and a.rows[1].act.word == "GO", t[1], a and a.rows[1].text)
    end
    local Tq, l, r0, o0, went = NS.NavQuests, NS.NavQuests.List, NS.NavQuests.Round, NS.DeckPages.OpenApp, 0
    Tq.Round, NS.DeckPages.OpenApp = function() went = went + 1 return true end, function() return true end
    Tq.List = function() return { { quests = { "a", "b" } }, { quests = { "c" } } } end
    r = Q.Answer("i want to turn in all my quests").rows[1] ok(r.right == "3 ready" and went == 0, "how many are ready, and nothing starts by itself", r.right) r.act.fn() ok(went == 1, "GO: the round")
    Tq.List = function() return {} end r = Q.Answer("i want to turn in all my quests").rows[1] r.act.fn() ok(went == 1 and r.sub == "None of your quests is ready to hand in.", "none ready: it says so", r.sub)
    Tq.List, Tq.Round, NS.DeckPages.OpenApp = l, r0, o0
  end
  local t0 = os.clock() for _ = 1, 20 do Q.Old() Q.Rest() Q.Fill("m", 6) end
  if os.getenv("SHOWASK") then print("index + first letter, ms:", (os.clock() - t0) * 1000 / 20, n) end

  NS.Messages.Start, NS.Call.Dial, NS.DeckPages.OpenApp, NS.Link.List, NS.Messages.List, NS.Nav.words, NS.NavFind.towns, NS.Recap.DB().pals = keep.start, keep.dial, keep.open, keep.link, keep.list, keep.words, keep.towns, keep.pals
  st.used, st.find, W.combat, Dk.page = keep.used, keep.find, keep.combat, keep.page or "home"
  NS.Registry.Enabled, Dk.State, st.off = keep.on, keep.state, keep.off
  Q.Old() Q.Rest() Dk.Paint()
end
