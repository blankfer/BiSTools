-- the cards after a battleground (Tools/MatchCards.lua, Tools/Apps/MatchCards.lua)
return function(H)
  local NS, ok, R, Dk, W = H.NS, H.ok, H.R, H.Dk, H.W
  local MC, MD, B, DP = NS.MatchCards, NS.DeckPages.Match, NS.BG, NS.DeckPages
  local G = _G
  local keep = {}
  local GLOBALS = { "C_PvP", "GetNumBattlefieldScores", "UnitFactionGroup", "GetBattlefieldArenaFaction", "SortBattlefieldScoreData", "issecretvalue", "C_Timer", "GetRealZoneText", "UnitName", "InCombatLockdown", "C_PartyInfo", "UnitTokenFromGUID", "UnitIsVisible" }
  for _, k in ipairs(GLOBALS) do keep[k] = rawget(G, k) end
  local db, was = MC.DB(), { MC.last, MC.mine, B.Ask, B.Board, B.InBG, NS.Comm.Lib, MC.DB().match, DP.OpenMatch, NS.Messages.Start }
  local after, secret = {}, setmetatable({}, { __concat = function() error("secret") end, __index = function() error("secret") end })
  G.C_Timer = { After = function(s, fn) after[#after + 1] = { s, fn } end }
  local function run(upto) local l = after after = {} for _, a in ipairs(l) do if a[1] <= upto then a[2]() else after[#after + 1] = a end end end
  G.issecretvalue = function(v) return rawequal(v, secret) end
  G.UnitFactionGroup = function() return "Alliance" end
  G.GetBattlefieldArenaFaction = function() return 1 end
  G.GetRealZoneText = function() return "Arathi Basin" end
  G.UnitName = function() return "Perrin Holloway" end
  G.InCombatLockdown = function() return false end
  -- the board: { name, faction, class, kills, heal, dmg, deaths, goals }
  local shut, rows = true, {
    { "Thalgrim Stone", 1, "WARRIOR", 31, 0, 188000, 4, 1 }, { "Kestra Vale", 1, "DRUID", 2, 3000, 90000, 5, 4 }, { "Oswin Grey", 1, "PALADIN", 1, 212000, 21000, 1, 0 }, { "Perrin Holloway", 1, "MAGE", 9, 0, 99000, 9, 0 },
    { "Osric Pale", 0, "WARRIOR", 27, 0, 171000, 6, 1 }, { "Wilma Thorne", 0, "MAGE", 9, 0, 120000, 7, 3 }, { "Dorrin Ashby", 0, "SHAMAN", 0, 188000, 30000, 3, 0 }, { "Hollis Greer", 0, "ROGUE", 5, 0, 50000, 8, 0 },
  }
  local sorted = {}
  G.GetNumBattlefieldScores = function() return #rows end
  G.C_PvP = { GetActiveMatchWinner = function() return 1 end, GetScoreInfo = function(i)
    local r = rows[i]
    local function v(x) if shut then return secret end return x end
    return { name = r[1], faction = r[2], classToken = r[3], raceName = "Human", gender = 0, guid = v("Player-1-" .. i), killingBlows = v(r[4]), healingDone = v(r[5]), damageDone = v(r[6]), deaths = v(r[7]),
      stats = { { name = "Bases Assaulted", pvpStatValue = v(r[8]) } } }
  end }
  local asked, open = 0, false
  B.Ask, B.Board, B.InBG = function() asked = asked + 1 end, function() return open end, function() return true end
  local opened, real = 0, DP.OpenMatch
  DP.OpenMatch = function() opened = opened + 1 return true end
  db.cardopen, db.cardspin, db.cardemote, db.cardvote, db.cardmvp, db.cardhow = nil, nil, nil, nil, nil, nil
  MC.last, MC.reading = nil, nil

  -- nothing yet
  local p = H.Page("bg").page
  ok(p.tabs()[3] == "MATCH" and p.hero(3).art ~= "match" and p.text(3):find("After a battleground", 1, true) and p.keys(3)[1].word == "SHOW ME", "match: nobody yet, it says so and can show it")
  ok(#p.rows(3) == 0 and #p.boxes(3) == 0 and p.big(3) == nil and p.say(3) == nil and p.find(3) == nil, "match: nothing of the other tabs")
  H.Paint("bg", 3)

  -- the end: read again until the numbers are open
  MC.ev:GetScript("OnEvent")(MC.ev, "PVP_MATCH_COMPLETE", 1, 1080)
  run(1) ok(MC.last == nil and asked == 2 and #after == 3, "hidden: asked again, nothing made up", asked)
  MC.OnVote("Orla Finch", "Kestra Vale")
  shut = false run(2)
  local m = MC.last
  ok(m and #m.cards == 6 and opened == 1 and m.won and m.map == "Arathi Basin" and not m.order, "open: six cards, and the phone opens once", opened)
  run(7) ok(MC.last == m and opened == 1, "the later looks do nothing")
  local function line() local t = {} for i, c in ipairs(m.cards) do t[i] = MC.Short(c.name) .. (c.best and "*" or "") end return table.concat(t, " ") end
  ok(line() == "Thalgrim* Kestra Oswin Osric Wilma Dorrin", "a job each, killer goals healer; one MVP", line())
  ok(m.cards[1].said == "31 kills" and m.cards[2].said == "4 bases" and m.cards[2].full == "4 bases assaulted" and m.cards[3].said == "212k healed" and m.cards[3].why == "Most healing of all 8" and m.cards[4].why == "Best killer on their side", "what they did, in words", m.cards[2].said .. " " .. m.cards[4].why)
  ok(m.cards[1].row == nil and db.match == m, "kept for a /reload")
  ok(MC.Votes("Kestra Vale") == 1, "a vote that came before your board opened counts")
  local th = rows[1] rows[1] = { th[1], 1, th[3], 9, 0, 60000, 9, 0 } MC.Complete(1, 60) run(7) m = MC.last ok(MC.Best().name == "Oswin Grey", "a healer can be it", line()) rows[1] = th MC.Complete(1, 1080) run(7) m = MC.last MC.OnVote("Orla Finch", "Kestra Vale")
  MC.Set("mvp", "two") ok(line() == "Thalgrim* Kestra Oswin Osric* Wilma Dorrin", "one a side", line()) MC.Set("mvp", "one") ok(db.cardmvp == nil, "the usual is not written down")
  MC.Set("how", "score") local n = 0 for _, c in ipairs(m.cards) do if c.name == "Perrin Holloway" then n = n + 1 end end ok(#m.cards == 6 and m.cards[1].score >= m.cards[2].score and n == 0, "the best three by all they did", line()) MC.Set("how", "jobs")

  -- goals said in the singular; no goals = the most damage; few people
  for _, r in ipairs(rows) do r[8] = r[8] > 0 and 1 or 0 end MC.Complete(1, 60) run(7)
  m = MC.last ok(m.cards[2].said == "1 base", "one base", m.cards[2].said)
  for _, r in ipairs(rows) do r[8] = 0 end MC.Complete(0, 60) run(7) m = MC.last
  ok(not m.won and m.cards[2].job == "dmg" and m.cards[2].name == "Perrin Holloway", "no goals: the most damage, nobody twice", line())
  local all = rows rows = { all[1] } MC.last = nil MC.Complete(1, 60) run(7) ok(MC.last == nil, "one person is no match") rows = {} MC.Complete(1, 60) run(7) ok(MC.last == nil and MC.reading == nil, "an empty board") rows = all
  -- never open: the order of the board, never under your eyes
  shut = true
  G.SortBattlefieldScoreData = function(col) sorted[#sorted + 1] = col local k = ({ name = 1, kills = 4, healing = 5, damage = 6 })[col] table.sort(rows, function(a, b) if k == 1 then return a[1] < b[1] end return a[k] > b[k] end) end
  open = true MC.Complete(1, 60) run(7) ok(MC.last == nil and #sorted == 0, "the scoreboard is open: it is left alone")
  open = false MC.Complete(1, 60) run(7) m = MC.last
  ok(m and m.order and sorted[1] == "name" and m.cards[1].said == "Best killer" and not m.cards[1].said:find("%d"), "by the order: who, never how much", m and m.cards[1].said)
  shut = false
  -- off, never, an arena
  MC.last = nil B.InBG = function() return false end ok(not MC.Complete(1, 60), "not in a battleground") B.InBG = function() return true end
  MC.Set("open", "no") ok(not MC.Complete(1, 60), "never") MC.Set("open", "pill") opened = 0 MC.Complete(1, 60) run(7) ok(MC.last and opened == 0, "only the pill") MC.Set("open", "yes")
  -- a fight at the end: afterwards, but not much later
  G.InCombatLockdown = function() return true end MC.Complete(1, 60) run(7) ok(opened == 0 and MC.want == MC.last, "in a fight: not now") ok(MC.ev.events.PLAYER_REGEN_ENABLED, "it heard the fight's end all along")
  G.InCombatLockdown = function() return false end MC.ev:GetScript("OnEvent")(MC.ev, "PLAYER_REGEN_ENABLED") ok(opened == 1, "when it is over")
  MC.want = MC.last W.now = W.now + 100 ok(not MC.Calm() and opened == 1, "a long time later: not any more") MC.last.at = W.now

  -- votes
  local sent = {}
  NS.Comm.Lib = function() return { Enabled = function() return true end, Send = function(_, ...) sent[#sent + 1] = table.concat({ ... }, " ") end, RegisterHandler = function() end } end
  local a, b = MC.last.cards[1].name, MC.last.cards[2].name
  ok(MC.Vote(a) and not MC.Vote(a) and sent[1] == "MVP VOTE " .. a and #sent == 1, "your vote, once") MC.Vote(b) ok(MC.Votes(a) == 0 and MC.Votes(b) == 1, "moved, not doubled")
  MC.OnVote("Orla Finch", a) MC.OnVote("Orla Finch", a) MC.OnVote("Orla Finch", b) MC.OnVote("Wren Marsh", b) local k, who = MC.Votes(b) ok(k == 3 and table.concat(who, " ") == "You Orla Wren", "one each, with their name", k)
  ok(not MC.OnVote("Orla Finch", "Nobody Here") and not MC.OnVote(secret, a) and not MC.OnVote("Orla Finch", secret) and not MC.OnVote("Perrin Holloway", a), "a name on no card, a hidden one, your own echo: nothing")
  ok(MD.TipWords(MC.Card(b)):find("Votes: You, Orla, Wren", 1, true) and not MD.TipWords(MC.Card(a)):find("Votes", 1, true), "whose they are, under the mouse", MD.TipWords(MC.Card(b)))
  MC.Set("vote", "crowd") ok(not MC.Vote(a), "no real votes wanted") MC.Set("vote", "mix") W.now = W.now + MC.OPEN ok(not MC.Vote(a) and not MC.OnVote("Hollis Greer", a), "too late") MC.last.at = W.now

  -- drawn
  DP.OpenMatch = real
  MC.last.spun = nil MC.mine = nil
  local id = "BiSTools:tool-bg"
  G.BiSTheme.DECK_LOGIN = true
  local st0 = Dk.Store() st0.welcomed = true st0.toured = type(st0.toured) == "table" and st0.toured or {} st0.toured[id] = true
  Dk.Show() Dk.W, Dk.H, Dk.shape = 260, 462, G.BiSTheme.DeckShape(260, 462)
  local function paint() Dk.page = id Dk.defs[id].tab = 3 Dk.Paint() end
  paint()
  local st = MD.stage
  ok(st and st:IsShown() and st.run and st:GetScript("OnUpdate"), "the first time it is seen it rolls")
  local function tick(s) for _ = 1, math.ceil(s / 0.05) do local f = st:GetScript("OnUpdate") if f then f(st, 0.05) end end end
  local best
  for _, c in ipairs(st.cards) do if c.who.best then best = c end end
  ok(best.tag:GetText() == "" and best:GetWidth() == st.cards[best.nth == 1 and 2 or 1]:GetWidth(), "nothing gives the MVP away")
  local calls = dofile("../_bisdev/dev/cost.lua").Count(function() for _ = 1, 5 do st:GetScript("OnUpdate")(st, 0.02) end end) ok(calls <= 10, "a frame while it rolls asks the game next to nothing", calls)
  tick(MD.FIRST + 4 * MD.EACH + 0.2) local up = 0 for _, c in ipairs(st.cards) do if c.still then up = up + 1 end end ok(up == 5 and not best.still and best.name.alpha == 0 and best.said.alpha == 0, "five stand, one keeps going", up)
  tick(MD.EACH + 0.3) ok(not best.still, "it goes on alone, longer than its turn")
  tick(MD.LONG + 1) ok(best.still and best.tag:GetText() == "MVP" and best:GetWidth() > st.cards[best.nth == 1 and 2 or 1]:GetWidth() * 1.1, "the MVP: told, and bigger") ok(best.anim == MD.FLEX, "it flexes")
  tick(MD.STEP * (MD.STEPS + 6)) ok(not st:GetScript("OnUpdate") and MC.last.crowd[best.who.name] > 0 and best.anim == 0, "then it rests: nothing runs")
  -- (the mock's letters are a quarter wider than the real ones: 0.6 of their size and a pixel each)
  -- all inside, nobody over another, letters that fit
  local function rect(f) local q = f.point or f.anchor local pt, x, y = q[1], q[4], q[5] return x, pt == "TOPLEFT" and -y or -y - f:GetHeight(), f:GetWidth(), f:GetHeight() end
  for _, z in ipairs({ { 220, 300 }, { 260, 462 }, { 600, 420 } }) do
    Dk.W, Dk.H, Dk.shape = z[1], z[2], G.BiSTheme.DeckShape(z[1], z[2]) paint()
    local bad = {}
    for i, c in ipairs(st.cards) do
      local x, y, w, h = rect(c)
      if x < -0.5 or y < -0.5 or x + w > st.w + 0.5 or y + h > st.h - MD.SAY + 0.5 then bad[#bad + 1] = i .. " out" end
      if c.name:IsShown() and (c.name:GetStringWidth() > c.cw * 1.25 or c.said:GetStringWidth() > c.cw * 1.25) then bad[#bad + 1] = i .. " " .. c.said:GetText() end
      for j = i + 1, #st.cards do local X, Y, U, V = rect(st.cards[j]) if x < X + U and X < x + w and y < Y + V and Y < y + h then bad[#bad + 1] = i .. " over " .. j end end
    end
    ok(#bad == 0, "the cards at " .. z[1], table.concat(bad, ", ") .. " " .. st.w .. "x" .. st.h)
  end
  Dk.W, Dk.H, Dk.shape = 260, 462, G.BiSTheme.DeckShape(260, 462) paint()
  -- presses
  for _, c in ipairs(st.cards) do local w = MC.Short(c.who.name) .. ": " .. c.who.why ok(#w <= 48, "the line at the foot fits a phone", w) end ok(p.kicker() == "the last match", "over its name")
  sent = {} st.cards[1]:Click() ok(MC.mine == st.cards[1].who.name and #sent == 1 and st.say:GetText():find("Your vote goes to", 1, true) and st.cards[1].star:IsShown(), "a press = your vote", st.say:GetText())
  st.cards[1]:Click() local keys = p.keys(3) ok(#keys == 3 and keys[1].word == "WHISPER" and keys[2].word == "INVITE" and keys[3].word == "PAL" and #sent == 1, "again: what to do with them")
  local msg, inv NS.Messages.Start = function(x) msg = x end G.C_PartyInfo = { InviteUnit = function(x) inv = x end }
  keys[1].fn() keys[2].fn() ok(msg == st.cards[1].who.name and inv == msg, "by their whole name", tostring(msg))
  G.InCombatLockdown = function() return true end inv = nil keys[2].fn() ok(inv == nil, "no invite in a fight") G.InCombatLockdown = function() return false end
  local rdb = R:DBFor(R:Get("recap")) keys[3].fn() ok(NS.Recap.PalNamed(rdb, msg) and p.keys(3)[3].word == "NOT A PAL", "a pal") p.keys(3)[3].fn() ok(not NS.Recap.PalNamed(rdb, msg), "and not")
  local nm = G.UnitName G.UnitName = function() return st.cards[2].who.name end MD.sel = st.cards[2].who.name ok(p.keys(3)[1].word == "SPIN", "your own card: no whisper to yourself") MD.sel = nil G.UnitName = nm
  st.cards[4]:Click() st.cards[4]:Click() keys = p.keys(3) ok(#keys == 1 and keys[1].word == "RIVAL", "theirs: a rival") local inpvp = NS.Recap.InPvP NS.Recap.InPvP = function() return true end keys[1].fn() NS.Recap.InPvP = inpvp
  local foe = st.cards[4].who.name ok(NS.Recap.Rivals(rdb)[foe] and NS.Recap.Rivals(rdb)[foe].bg == nil and p.keys(3)[1].word == "NOT A RIVAL", "kept, not for a match that is over") p.keys(3)[1].fn() ok(not NS.Recap.Rivals(rdb)[foe], "and off")
  -- a press while it rolls
  MD.sel = nil p.keys(3)[1].fn() paint() ok(st.run and not st.run.landed, "SPIN") sent = {} st.cards[2]:Click() ok(st.run.landed and #sent == 0, "a press: there at once, no vote")
  MC.OnVote("Hollis Greer", b) ok(st.say:GetText():find("Hollis votes for", 1, true), "a real vote is told", st.say:GetText()) tick(20)
  -- the switches
  MC.Set("spin", "none") MD.Spin() paint() tick(0.1) ok(st.run and st.run.landed, "no spin: they stand") tick(20)
  MC.Set("spin", "all") MD.Spin() paint() tick(MD.FIRST + 0.1) ok(st.run.landed, "all at once") tick(20) MC.Set("spin", "long")
  MC.Set("emote", "mvp") MD.Spin() paint() tick(5) local moving = 0 for _, c in ipairs(st.cards) do if c.anim ~= 0 then moving = moving + 1 end end ok(moving == 1, "only the MVP moves", moving) tick(20) MC.Set("emote", "yes")
  MC.Set("vote", "real") MD.Spin() paint() tick(20) ok(next(MC.last.crowd) == nil and st.cards[2].crowd:GetText() == "", "no crowd") MC.Set("vote", "mix")
  -- the body: in sight = their own, else one of their class; hidden and shown = asked for again
  G.UnitTokenFromGUID = function(g) return g == st.cards[1].who.guid and "raid3" or nil end G.UnitIsVisible = function() return true end
  st:Hide() paint() ok(st.cards[1].body._unit == "raid3" and st.cards[2].body._display and st.cards[2].body._display > 0, "somebody in sight as they are") G.UnitTokenFromGUID = keep.UnitTokenFromGUID
  -- another tab, another page: our stage is gone
  Dk.defs[id].tab = 1 Dk.Paint() ok(not st:IsShown(), "another tab: away") paint() ok(st:IsShown(), "and back") Dk.page = "home" Dk.Paint() ok(not st:IsShown(), "home: away")
  -- a pretend one in front of the real one
  local mine = MC.last MC.ShowMe(true) MC.ShowMe(true) ok(MC.last.pretend and line() and #MC.last.cards == 6, "six made-up people") paint() sent = {} tick(20) st.cards[1]:Click() ok(#sent == 0 and #p.keys(3) == 2, "no vote leaves the computer") MD.sel = st.cards[1].who.name ok(p.keys(3)[1].word == "SPIN" and p.keys(3)[2].word == "DONE", "nobody whispers a made-up one") MD.sel = nil MC.ShowMe(false) ok(MC.last == mine and not mine.pretend, "the real one is back")
  -- the studio's picture: made-up people, and yours back
  local ison = R:Enabled("deck") R:SetEnabled("deck", true)
  local shot
  for _, s in ipairs(NS.Studio.Phone and NS.Studio.Phone.Shots() or {}) do if s.id == "phone-app-bg-3" then shot = s end end
  if shot then local f = shot.Stage() ok(f and MC.last.pretend and MC.last ~= mine and not MC.last.cards[7], "the studio shows made-up people") shot.Clear() ok(MC.last == mine, "and gives yours back") else ok(false, "no studio shot of the match tab") end
  if not ison then R:SetEnabled("deck", false) end
  -- a /reload
  db.match = mine MC.last, MC.mine = nil, nil MC.ev:GetScript("OnEvent")(MC.ev, "PLAYER_LOGIN") ok(MC.last == mine and mine.at == nil and not MC.VotesOpen(), "over a /reload: there, its votes closed") paint() ok(not st.run, "and it does not roll again") st.cards[3]:Click() ok(MC.mine == nil and #p.keys(3) >= 1, "no vote any more")
  local on = R:Enabled("deck") R:SetEnabled("deck", false) Dk.defs[id].tab = 1 ok(DP.OpenMatch() == false and Dk.defs[id].tab == 1 and not MC.Pill(), "the phone is off: nothing opens")
  R:SetEnabled("deck", true) Dk.page = "home" ok(DP.OpenMatch() and Dk.page == id and Dk.defs[id].tab == 3, "its door", Dk.page)
  local lives, live = {}, Dk.Live Dk.Live = function(l) lives[l.id] = l return true end ok(MC.Pill() and lives.match.look().word == MC.Short(MC.Best().name) and lives.match.look().sub == "MVP", "the black pill has the MVP") Dk.Live = live
  if not on then R:SetEnabled("deck", false) end
  -- settings
  local tool, seen = R:Get("bg"), 0 for _, o in ipairs(tool.options) do if o.group == "Match cards" then seen = seen + 1 local v = o.get(db) o.set(db, o.values[2]) ok(o.get(db) == o.values[2], "the switch " .. o.label) o.set(db, v) end end ok(seen == 6, "six switches", seen)

  Dk.page = "home" Dk.Hide() st0.open, st0.welcomed = false, nil
  MC.last, MC.mine, B.Ask, B.Board, B.InBG, NS.Comm.Lib, db.match, DP.OpenMatch, NS.Messages.Start = was[1], was[2], was[3], was[4], was[5], was[6], was[7], was[8], was[9]
  for _, k in ipairs(GLOBALS) do G[k] = keep[k] end
  MD.sel, MC.want, MC.reading = nil, nil, nil
end
