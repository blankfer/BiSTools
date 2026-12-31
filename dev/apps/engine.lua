-- dev/apps/engine.lua - words -> things -> what your apps can do (Tools/Engine.lua, 23 Dec 2026): the readers against lines people really
-- write, the doers of the shop and Nav, a kind nobody planned, broken halves, the message card with an app's button, the doors for others.
return function(H)
  local ok, NS, R, W, fireAll = H.ok, H.NS, H.R, H.W, H.fireAll
  local En, M, S, Rc, N, Q, Dk, E = NS.Engine, NS.Messages, NS.Shop, NS.Recipes, NS.Nav, NS.NavFind, H.Dk, _G
  local names = { "C_Item", "C_Spell", "GetTime", "GetServerTime", "InCombatLockdown", "UnitFactionGroup", "GetLibQuestieDB", "issecretvalue", "C_ChatInfo", "PlaySound" }
  local keep, on = {}, {}
  for _, n in ipairs(names) do keep[n] = rawget(E, n) end
  for _, t in ipairs({ "deck", "messages", "shop", "nav", "party" }) do on[t] = R:Enabled(t) R:SetEnabled(t, true) end
  BiSTheme.DECK_LOGIN = true
  local clock, combat, bags = 9000, false, {}
  E.GetTime = function() return clock end
  E.GetServerTime = function() return 1000000 + math.floor(clock) end
  E.InCombatLockdown = function() return combat end
  E.UnitFactionGroup = function() return "Horde", "Horde" end
  E.issecretvalue = function() return false end
  E.PlaySound = function() end
  local ITEM = { [17029] = "Sacred Candle", [17028] = "Holy Candle", [17030] = "Ankh", [21177] = "Symbol of Kings", [17032] = "Rune of Portals", [12804] = "Powerful Mojo", [17020] = "Something Else" }
  E.C_Item = setmetatable({ GetItemNameByID = function(id) return ITEM[id] end, GetItemCount = function(id) return bags[id] or 0 end }, { __index = keep.C_Item })
  local sent = {}
  E.C_ChatInfo = setmetatable({ SendChatMessage = function(t, _, _, to) sent[#sent + 1] = to .. ">" .. t end, SendAddonMessage = function() end, RegisterAddonMessagePrefix = function() return true end, InChatMessagingLockdown = function() return false end }, { __index = keep.C_ChatInfo })

  -- NAV'S SIDE: two sellers, one of the other side
  local kq = { Get = Q.Get, Mine = Q.Mine, Sellers = Q.Sellers, Towns = Q.Towns, Zones = Q.Zones, Thing = Q.Thing, MapName = Q.MapName, book = Q.book, Go = N.Go, trip = N.trip }
  Q.book = nil
  local seller = { title = "Horthus", kind = "place", key = "n3", spots = { { m = 1454, d = 340 } } }
  Q.Sellers = function(id) return (id == 17029 or id == 17030) and { seller } or {} end
  Q.MapName = function() return "Orgrimmar" end
  Q.Towns = function() return { { name = "Orgrimmar", spot = {} }, { name = "Light's Hope Chapel", spot = {} }, { name = "Brill", spot = {} } } end
  Q.Zones = function() return { { id = 1, name = "Winterspring" } } end
  Q.Thing = function(h) return { key = "town" .. h.id, title = h.name, kind = "place", spots = { { m = 1, d = 10 } } } end
  local went
  N.Go = function(t) went = t N.trip = { thing = t, title = t.title, kind = t.kind, spots = t.spots, state = "go" } return true end

  -- THE READERS
  local function things(text) local out = {} for i, t in ipairs(En.Things({ raw = text, name = "Totemguy Storm" })) do out[i] = t.kind .. (t.id and " " .. t.id or "") .. (t.n and " x" .. t.n or "") .. (t.kind == "place" and " " .. t.name or "") end table.sort(out) return table.concat(out, ", ") end
  local function reads(text, want) local got = things(text) ok(got == want, "reads: " .. text, got) end
  local rme = { known = Rc.Me().known, have = Rc.Me().have, all = Rc.Me().all }
  Rc.Me().have = nil
  reads("can you get me some candles", "item 17029") reads("can you get me 20 candles?", "item 17029 x20") reads("could you grab a stack of candles", "item 17029 x20") reads("need 2 stacks of sacred candles pls", "item 17029 x40")
  reads("got any holy candles? x10", "item 17028") reads("need candles x15", "item 17029 x15") reads("any chance you have 5 more candles", "item 17029 x5") reads("can u bring onks", "item 17030") reads("can you grab ankhs and candles", "item 17029, item 17030")
  reads("i lit a candle", "") reads("the candle bag was funny lol", "") reads("can you get arcane powder", "") -- (the game's name for that number says something else: not believed)
  reads("|cffffffff|Hitem:12804::::|h[Powerful Mojo]|h|r x3", "item 12804 x3") reads("lol |Hitem:12804|h[Powerful Mojo]|h", "item 12804")
  reads("meet me in org", "place Orgrimmar") reads("come to light's hope", "place Light's Hope Chapel") reads("we're at brill", "place Brill") reads("im in winterspring come", "place Winterspring")
  reads("org is laggy today", "") reads("i brilliantly wiped, come on", "") reads("inv", "invite") reads("inv me pls", "invite") reads("invite?", "invite") reads("want inv?", "") reads("i'll send you an inv", "") reads("can i come?", "invite")
  reads("ty!", "") reads("", "") reads("what's your ilvl?", "")
  Q.book = { done = true, nm = { "powerful mojo", "mojo", "powerful mojo bag" }, kd = { 1, 1, 2 }, id = { 12804, 1, 2 } }
  reads("can you farm? i need 4 powerful mojos", "item 12804 x4") reads("i need mojo", "") Q.book = nil
  ok(#En.Things({ raw = "need |Hitem:|h[|h |H|h" }) == 0, "a torn link is nothing")

  -- THE DOERS
  local function look(text, name) return En.Look({ raw = text, name = name or "Totemguy Storm", from = "whisper" }) end
  bags[17029] = 5
  local o = look("can you get me 20 candles?")
  ok(#o == 1 and o[1].text == "20 Sacred Candle" and o[1].word == "GO" and o[1].sub == "They want 20, you carry 5. Horthus, Orgrimmar, 340 yd", "candles: how many, what you carry, the nearest seller", o[1] and o[1].sub)
  ok(not went, "nothing happens by itself") o[1].fn(false) ok(went == seller and N.trip.note == "Buy 20 Sacred Candle for Totemguy" and Dk.page == "BiSTools:tool-nav", "a press: on the way, and what for", N.trip and N.trip.note)
  ok(H.Page("nav").page.say() == "Buy 20 Sacred Candle for Totemguy", "Nav's page says it")
  bags[17029] = 40 ok(look("got 20 candles?")[1].sub:find("Enough", 1, true), "you have them already: it says so") bags[17029] = nil
  ok(look("some candles pls")[1].sub:find("They did not say how many", 1, true), "no number: it says so")
  ok(#look("need a symbol of kings") == 0, "nobody sells it, you have none: nothing to offer") bags[21177] = 7 local sy = look("need a symbol of kings")[1] ok(sy and not sy.fn and sy.sub:find("carry 7", 1, true), "you carry some: said, no button") bags[21177] = nil
  o = look("meet me in org") o[1].fn() ok(o[1].word == "GO" and went.title == "Orgrimmar" and N.trip.note == "To Totemguy", "a place: the way there")
  R:SetEnabled("nav", false) ok(#look("can you get me 20 candles?") == 0, "Nav is off: it offers nothing") R:SetEnabled("nav", true)
  combat = true ok(#look("can you get me 20 candles?") == 0, "never in a fight") combat = false

  -- THE SHOP
  local kIdx, kKnows, kReads, kShort = S.Index, Rc.Knows, S.Reads, S.Short
  Rc.Me().have = 113
  S.Reads = function(text, toMe) local l = text:lower() if l:find("agi", 1, true) and (toMe or l:find("lf", 1, true)) then return { 906 } elseif l:find("crusader", 1, true) then return { 20034 } end return {} end
  Rc.Knows = function(id) return id == 906 end
  S.Short = function(id) return id == 906 and "Gloves Agility" or "Crusader" end
  S.line, S.cur = { { name = "Early Bird", orders = {}, at = clock, whisper = true } }, nil
  o = look("can you do 15 agi on gloves? got mats")
  ok(o[1].by == "shop" and o[1].text == "Gloves Agility" and o[1].card == "OPEN SHOP", "an enchant asked for: the shop", o[1] and o[1].text)
  ok(#S.line == 1, "and nobody is in line before you press")
  o[1].fn(false) local first = S.Sorted()[1] ok(first.name == "Totemguy Storm" and first.orders[1].spell == 906 and Dk.page == "BiSTools:tool-shop", "a press: the shop, that order in, them next", first.name)
  o[1].fn(true) ok(#S.line == 2 and #first.orders == 1, "pressed again: only opened")
  first.orders[1].done = true o[1].fn(true) ok(#first.orders == 1, "served, then pressed again: no second order") first.orders[1].done = nil
  local cr = look("lf crusader")[1] ok(cr and not cr.fn and cr.sub == "You don't have it yet", "one you do not know: said, no button")
  ok(#look("i have agi gear") == 0, "chatting about agility is no order")
  local kErr, heard = _G.geterrorhandler, nil _G.geterrorhandler = function() return function(e) heard = e end end
  local own = En.Look({ raw = "lf agi gloves", from = "addon" }) _G.geterrorhandler = kErr
  ok(#own == 0 and heard == nil, "typed into the terminal by yourself (Arn, 30 Dec: an error about a missing name): nobody to serve, and no error", tostring(heard))
  ok(#En.Look({ raw = "lf agi gloves", name = "Mike", bnet = true }) == 0, "a Battle.net name cannot stand in the line")

  -- WHAT NOBODY PLANNED: a new kind, a new app; neither knows the other
  local A = BiSToolsAPI
  ok(A.version >= 11 and A.Reader({ key = "duel", read = function(ctx, add) if ctx.low:find("duel", 1, true) then add({ kind = "duel", name = "a duel" }) end end }) == true, "another addon reads a new thing")
  ok(#look("duel me") == 0, "nobody does anything with it yet") local dueled
  ok(A.Doer({ key = "arena", kinds = { "duel" }, does = function(t, ctx) return { text = "Wants " .. t.name, word = "DUEL", fn = function() dueled = ctx.name end } end }) == true, "a second addon can")
  o = look("duel me") ok(o[1] and o[1].text == "Wants a duel") o[1].fn() ok(dueled == "Totemguy Storm", "and there it is")
  A.Doer({ key = "ah", kinds = { "item" }, does = function(t) return { text = t.name .. " on the auction house", word = "FIND", fn = function() end } end })
  o = look("can you get me 20 candles?") ok(#o == 2 and o[1].by == "nav" and o[2].by == "ah", "one thing, two apps: ours first, both offered", #o)
  ok(select(2, A.Doer({ key = "nav", kinds = {}, does = function() end })) == "taken" and select(2, A.Reader({ key = "items", read = function() end })) == "taken" and not A.Reader({}) and not A.Doer({ key = "x" }) and not A.Doer(nil), "never over one of ours, never half a one")
  local errs, kE = 0, E.geterrorhandler
  E.geterrorhandler = function() return function() errs = errs + 1 end end
  A.Reader({ key = "bad", read = function() error("no") end }) A.Doer({ key = "worse", kinds = { "*" }, does = function() error("no") end }) A.Doer({ key = "odd", kinds = { "item" }, does = function() return { text = 5 } end })
  ok(#look("can you get me 20 candles?") == 2 and errs == 2, "a broken half is skipped, the rest stands", errs)
  E.geterrorhandler = kE
  for _, l in ipairs({ En.readers, En.doers }) do for i = #l, 1, -1 do if l[i].guest and l[i].key ~= "ah" then table.remove(l, i) end end end
  local c = A.Look("can you get me 20 candles?", "Bob") ok(#c == 2 and c[1].word == "GO" and not c[1].by and #A.Look(nil) == 0, "another addon asks what these words can do")
  for i = #En.doers, 1, -1 do if En.doers[i].guest then table.remove(En.doers, i) end end

  -- IN A CONVERSATION, AND ON THE CARD
  local db = M.DB()
  db.people, db.quiet, M.open, M.read = {}, nil, nil, nil
  Dk.page = "home" Dk.Hide()
  local function hears(text, who) fireAll("CHAT_MSG_WHISPER", text, who, nil, nil, nil, nil, nil, nil, nil, nil, 1, nil) end
  hears("can you do 15 agi on gloves? got mats", "Glovey Mcglove")
  local f, r = Dk.ringFrame, Dk.ring
  ok(f and f:IsShown() and r.title == "Glovey Mcglove" and r.row[1].word == "OPEN SHOP" and r.row[2].word == "READ" and #r.row == 4 and r.rings == 0, "a whisper: a card, the shop's button first", r and r.row[1].word)
  hears("you there?", "Glovey Mcglove") ok(Dk.ring.need == "you there?" and Dk.ring.head == "2 messages" and Dk.ring.row[1].word == "READ", "their next line: the same card, its words", Dk.ring.need)
  sent = {} clock = clock + 1 Dk.RingRow(2) ok(sent[1] == "Glovey Mcglove>Yes, inv me!" and M.Person("glovey mcglove").new == 0, "a quick answer from the card", sent[1])
  clock = clock + 5 Dk.RingNext()
  hears("ok", "Glovey Mcglove") clock = clock + 1 Dk.RingRow(1) ok(M.open == "glovey mcglove" and Dk.page == "BiSTools:tool-messages" and not Dk.ring, "READ: their conversation")
  local rows = H.Page("messages").page.rows() local shop for i, x in ipairs(rows) do if x.verb == "SHOP" then shop = i end end
  ok(shop and rows[shop - 1].bubble == "them" and rows[shop].text == "Gloves Agility", "the button stands under the line that asks")
  S.line = {} rows[shop].act.fn() ok(S.line[1] and S.line[1].name == "Glovey Mcglove", "and does the same")
  rows = H.Page("messages").page.rows() for _, x in ipairs(rows) do if x.verb == "SHOP" then ok(x.sub == "You opened it", "it remembers the press", x.sub) end end
  M.Open(nil) hears("lf |cffffffff|Henchant:20034|h[Enchant Weapon - Crusader]|h|r", "Linky Link") ok(M.Person("linky link").lines[1].k:find("enchant:20034", 1, true), "a link is kept as what it is")
  Dk.RingClear("messages") Dk.SetNotifyLevel("messages", "list") hears("hello?", "Silent One") ok(not Dk.ring, "Settings > Notifications > Whispers on List: no card, only the number") Dk.SetNotifyLevel("messages", nil)
  -- an old "card when they write" that was off goes there, once
  db.quiet = true H.R:Get("messages").OnLogin(nil, db) ok(db.quiet == nil and Dk.NotifyLevel("messages") == "list", "the old switch became that line") Dk.SetNotifyLevel("messages", nil)
  Dk.RingQuiet("messages", 5) hears("hello?", "Silent One") ok(not Dk.ring, "silenced: none") Dk.RingQuiet("messages", nil)
  ok(A.MessageUnread() >= 2 and A.MessageTo("bob marley", "your enchant is ready") == true and M.open == "bob marley" and M.draft["bob marley"] == "your enchant is ready" and #sent == 1, "another addon opens a conversation: nothing is sent", #sent)
  ok(select(2, A.MessageTo("123")) == "name", "a name it must be") combat = true ok(select(2, A.MessageTo("Bob")) == "fight", "not in a fight") combat = false
  ok(A.NavTo("ankh") == true and N.words == "ankh" and select(2, A.NavTo("")) == "words", "and Nav with words typed")

  -- THE COST: one line, asked once
  local n = 0 local kThings = En.Things En.Things = function(...) n = n + 1 return kThings(...) end
  M.Open("glovey mcglove") for _ = 1, 50 do H.Page("messages").page.rows() end En.Things = kThings
  ok(n <= M.OFFER_L, "fifty paints read each line once", n)

  N.Words("") N.trip = kq.trip
  for _, k in ipairs({ "Get", "Mine", "Sellers", "Towns", "Zones", "Thing", "MapName" }) do Q[k] = kq[k] end
  Q.book, N.Go = kq.book, kq.Go
  S.Index, Rc.Knows, S.Reads, S.Short, S.line, S.cur = kIdx, kKnows, kReads, kShort, {}, nil
  Rc.Me().known, Rc.Me().have, Rc.Me().all = rme.known, rme.have, rme.all
  db.people, db.quiet, M.open, M.read, M.draft = {}, nil, nil, nil, {}
  Dk.RingClear() Dk.page = "home" Dk.Hide()
  for t, v in pairs(on) do R:SetEnabled(t, v) end
  for _, nme in ipairs(names) do rawset(E, nme, keep[nme]) end
end
