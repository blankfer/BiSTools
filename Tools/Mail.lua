-- BiSTools / Tools / Mail.lua - YOUR MAILBOX IN THE PHONE (NS.Mail, 23 Dec 2026; Arn: "now do mail and bank", the YES on the BiS> OS page:
-- "the phone opens beside the game's own window and never replaces it"). The study: dev/os/3-mail-ah-bank.md (tools-redo). The page: Apps/Mail.lua.
--
-- THE KINDS (ML.KINDS): what the auction house sends (sold, on its way, won, expired, cancelled, outbid), letters, pay to open, the game's own.
--   Sold / won / on its way = the client's invoice; the others = the client's OWN subject lines (AUCTION_EXPIRED_MAIL_SUBJECT...), never English words.
-- TAKING = one press of yours, then one thing at a time, the way the game's own "Open All" does it: ask for one, wait until nothing is pending AND the
--   inbox shows it gone, look again (the places shift), next. Only the kinds you pressed. NEVER a mail that asks for gold, never the game's own, a letter
--   only from its own page. Stops: the box shut, a fight, the bags full, STOP. What will not come is left after ML.TRIES tries, the rest goes on.
-- LETTERS are read here; WRITE waits with a name and puts it into the game's own Send Mail window when you open that: the sending stays yours.
-- KEPT per character (names of things, never the words of a letter): how much waits, and when mail with something in it is deleted or goes back.
-- WHEN IT SPEAKS UP (Arn, 23 Dec: "a lot of people just float mail and never open it because they use the mail as storage really should only alert
--   when its gold from the auction house"): ML.Waits() - gold from the auction house, nothing else. Known from the last look at the box (sold, a bid
--   given back), from what was on its way then, and from the game's word as something sells (gold comes an hour later: ML.HOUR). Sold while you
--   were away: nobody says so, only that unread mail is there and who from - then "From the auction house", unless mail of theirs floats there anyway.
--   What is about to be DELETED still speaks up: that is the storage you would lose.
-- LEAN: events only; the short timer runs only while a press is carried out.
local _, NS = ...
local R, DP = NS.Registry, NS.DeckPages
local ML = { GAP = 0.15, LOOK = 0.1, WAIT = 30, TRIES = 2, MOST = 400, SOON = 3, OLD = 45, LAST = 12, HOUR = 3600 }
NS.Mail = ML

local function plain(v) if v == nil or (issecretvalue and issecretvalue(v)) then return nil end return v end
local function G(n) return rawget(_G, n) end
local function asks(fn, ...)                                 -- (every answer, each one plain; nil when it breaks)
  if type(fn) ~= "function" then return {} end
  local t = { pcall(fn, ...) }
  if not t[1] then return {} end
  local out = {}
  for i = 2, 18 do out[i - 1] = plain(t[i]) end
  return out
end
local function ask(fn, ...) return asks(fn, ...)[1] end
local function num(v) return type(v) == "number" and v or nil end
local function str(v) return type(v) == "string" and v ~= "" and v or nil end
local function deck() local T = G("BiSTheme") local D = T and T.Deck return D and D.Notify and D or nil end
local function dirty() local D = deck() if D then D.Dirty(true) end end
local function fighting() return ask(G("InCombatLockdown")) and true or false end
local function wall() return num(ask(G("GetServerTime"))) or 0 end
function ML.Money(c) return NS.Town.Money(c) end
function ML.Me() return str(ask(G("GetUnitName"), "player", false)) or str(ask(G("UnitName"), "player")) or "?" end
function ML.DB()
  local db = R:DBFor(R:Get("mail"))
  db.chars = type(db.chars) == "table" and db.chars or {}
  return db
end
function ML.Say(words) ML.said = words dirty() end

---------------------------------------------------------------------------------------------------------------------------------
-- WHAT A MAIL IS
---------------------------------------------------------------------------------------------------------------------------------
ML.KINDS = {                                                 -- (as they stand on the page; `take` = may be in "take all")
  { "sold", "Sold", take = true }, { "outbid", "Outbid", take = true }, { "won", "Won", take = true }, { "expired", "Not sold", take = true },
  { "cancelled", "Taken down", take = true }, { "way", "On its way" }, { "letter", "Letters" }, { "cod", "Pay to open" }, { "gm", "From the game" },
}
ML.KIND = {}
for _, k in ipairs(ML.KINDS) do ML.KIND[k[1]] = k end
local SUBJECTS = { { "AUCTION_EXPIRED_MAIL_SUBJECT", "expired" }, { "AUCTION_REMOVED_MAIL_SUBJECT", "cancelled" }, { "AUCTION_OUTBID_MAIL_SUBJECT", "outbid" },
  { "AUCTION_SOLD_MAIL_SUBJECT", "sold" }, { "AUCTION_WON_MAIL_SUBJECT", "won" }, { "AUCTION_INVOICE_MAIL_SUBJECT", "way" } }
--- "Auction expired: %s" as something to find a name with.
function ML.Like(s)
  if not str(s) then return nil end
  s = s:gsub("%%%%", "\2"):gsub("%%%d*%$?[sd]", "\1"):gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"):gsub("\1", "(.-)"):gsub("\2", "%%%%")
  return "^" .. s .. "$"
end
local function bySubject(subject)
  for _, s in ipairs(SUBJECTS) do
    local p = subject and ML.Like(plain(G(s[1])))
    local m = p and p ~= "^(.-)$" and subject:match(p)
    if m then return s[2], str(m) end
  end
end
local INVOICE = { seller = "sold", buyer = "won", seller_temp_invoice = "way" }
--- One mail of the open box.
function ML.Mail(i)
  local h = asks(G("GetInboxHeaderInfo"), i)
  if h[3] == nil and h[4] == nil and h[5] == nil and h[7] == nil then return nil end      -- (not there yet)
  local m = { i = i, from = str(h[3]) or "Somebody", subject = str(h[4]) or "", gold = num(h[5]) or 0, cod = num(h[6]) or 0, left = num(h[7]) or 0, items = num(h[8]) or 0, read = h[9] and true or nil }
  m.del = ask(G("InboxItemCanDelete"), i) and true or nil
  if h[13] then m.kind = "gm"
  elseif m.cod > 0 then m.kind = "cod"
  else
    local v = asks(G("GetInboxInvoiceInfo"), i)
    m.kind = INVOICE[v[1] or ""]
    if m.kind then
      m.name, m.cut = str(v[2]), num(v[7])
      if m.kind == "way" then
        m.coming = math.max(0, (num(v[4]) or 0) + (num(v[6]) or 0) - (m.cut or 0))      -- (the price, the deposit back, less the house's share)
        if num(v[9]) then m.eta = ("%d:%02d"):format(v[9], num(v[10]) or 0) end
      end
    else m.kind, m.name = bySubject(m.subject) end
    m.kind = m.kind or "letter"
  end
  m.key = table.concat({ m.kind, m.from, m.subject, m.gold, m.items }, "\1")      -- (a mail has no number of its own)
  return m
end
--- The open box: every mail, and each kind's { n, gold, coming, items, eta, names }.
function ML.Read()
  local list, sum = {}, {}
  local c = asks(G("GetInboxNumItems"))
  for i = 1, num(c[1]) or 0 do
    local m = ML.Mail(i)
    if m then
      list[#list + 1] = m
      local s = sum[m.kind] or { n = 0, gold = 0, coming = 0, items = 0, names = {} }
      sum[m.kind] = s
      s.n, s.gold, s.coming, s.items, s.eta = s.n + 1, s.gold + m.gold, s.coming + (m.coming or 0), s.items + m.items, s.eta or m.eta
      if m.name and not s.names[m.name] then s.names[m.name] = true s.names[#s.names + 1] = m.name end
    end
  end
  ML.list, ML.sum, ML.more = list, sum, math.max(0, (num(c[2]) or 0) - (num(c[1]) or 0))
  return list, sum
end
local function free() local D = deck() if not D then return 0 end local _, f = D.Bags() return num(f) or 0 end
ML.Free = free

---------------------------------------------------------------------------------------------------------------------------------
-- KEPT, FOR WHEN YOU ARE NOT AT THE BOX
---------------------------------------------------------------------------------------------------------------------------------
local HOUSE = { sold = true, way = true, won = true, expired = true, cancelled = true, outbid = true }
--- { ah = gold of the auction house not taken yet, way = when more of it is there, floats = unread mail of theirs without gold }
--- { at, n, gold, coming, items, lost = { first end, how many }, back = { the same: it goes back to who sent it } }; only mail with something in it ends badly.
function ML.Keep()
  if not ML.list then return end
  local k, t = { at = wall(), n = #ML.list + (ML.more or 0), gold = 0, coming = 0, items = 0, ends = {}, ah = 0 }, wall()
  local due = ML.Due()                                     -- (what was there by now, you have seen)
  for i = #due, 1, -1 do if due[i] <= t then table.remove(due, i) end end
  for _, m in ipairs(ML.list) do
    if m.kind ~= "cod" then k.gold, k.items = k.gold + m.gold, k.items + m.items end
    k.coming = k.coming + (m.coming or 0)
    if HOUSE[m.kind] then
      ML.DB().house = m.from                                 -- (what the auction house is called here)
      if m.kind == "way" then k.way = t + ML.HOUR            -- (an hour from the sale at the very most)
      elseif m.gold > 0 then k.ah = k.ah + m.gold
      elseif not m.read then k.floats = true end
    end
    if m.kind ~= "way" and m.left > 0 and (m.gold > 0 or m.items > 0) then k.ends[#k.ends + 1] = { math.floor(t + m.left * 86400), m.del and 1 or 0 } end
  end
  table.sort(k.ends, function(a, b) return a[1] < b[1] end)
  for i = #k.ends, ML.LAST + 1, -1 do k.ends[i] = nil end
  ML.DB().chars[ML.Me()] = k
end
--- When this character's gold is there, as the game told it (apart from the look at the box: you may sell without ever having opened it).
function ML.Due()
  local db, me = ML.DB(), ML.Me()
  db.due = type(db.due) == "table" and db.due or {}
  db.due[me] = type(db.due[me]) == "table" and db.due[me] or {}
  return db.due[me]
end
--- The game says something of yours sold: its gold is in the box an hour from now.
function ML.Sold()
  local due = ML.Due()
  due[#due + 1] = wall() + ML.HOUR
  while #due > ML.LAST do table.remove(due, 1) end
end
--- Gold from the auction house in this character's box? gold (0 = how much nobody can say), a word that changes when more came; nil = nothing to say.
function ML.Waits()
  local k, t = ML.DB().chars[ML.Me()], wall()
  k = type(k) == "table" and k or {}
  local ah, there = num(k.ah) or 0, num(k.way) and k.way <= t and k.way or 0
  for _, due in ipairs(ML.Due()) do if due <= t and due > there then there = due end end
  if ask(G("HasNewMail")) ~= true then return ah > 0 and ah or nil, "g" .. ah end
  if there > 0 then return ah > 0 and there == k.way and ah + (num(k.coming) or 0) or 0, "t" .. there end
  if ah > 0 then return ah, "g" .. ah end
  if k.floats then return nil end
  local names, house = asks(G("GetLatestThreeSenders")), { str(ML.DB().house) or false, str(plain(G("BUTTON_LAG_AUCTIONHOUSE"))) or false }
  for i = 1, 3 do for h = 1, 2 do if str(names[i]) and house[h] and names[i]:find(house[h], 1, true) then return 0, "s" .. (k.at or 0) end end end
end
--- What ends within ML.SOON days in somebody's box: how many are deleted, how many go back, days until the first of them. (Ended already = gone, not counted.)
function ML.Ends(k)
  local lost, back, first, t = 0, 0, nil, wall()
  for _, e in ipairs(type(k) == "table" and type(k.ends) == "table" and k.ends or {}) do
    local days = (e[1] - t) / 86400
    if days > 0 and days <= ML.SOON then
      first = first or days
      if e[2] == 1 then lost = lost + 1 else back = back + 1 end
    end
  end
  return lost, back, first
end
--- Every character of yours with a box we saw: { { name, k, me } }, you first, then A to Z. Forgotten after ML.OLD days: mail does not live longer.
function ML.Chars()
  local out, me, t = {}, ML.Me(), wall()
  for name, k in pairs(ML.DB().chars) do
    if type(k) ~= "table" or not num(k.at) or t - k.at > ML.OLD * 86400 then ML.DB().chars[name] = nil
    else out[#out + 1] = { name = name, k = k, me = name == me or nil } end
  end
  table.sort(out, function(a, b) if a.me ~= b.me then return a.me or false end return a.name < b.name end)
  return out
end
function ML.Days(d) return d < 1 and "today" or d < 2 and "tomorrow" or "in " .. math.floor(d) .. " days" end

---------------------------------------------------------------------------------------------------------------------------------
-- TAKING
---------------------------------------------------------------------------------------------------------------------------------
local function pending() local C = G("C_Mail") return ask(C and C.IsCommandPending) == true end
local function later(g) C_Timer.After(ML.GAP, function() if ML.run == g then ML.Step() end end) end
--- What a run brought, in words.
function ML.Receipt(g)
  local w = {}
  if g.gold > 0 then w[#w + 1] = "+" .. ML.Money(g.gold) .. (g.sales > 0 and not g.other and " from " .. g.sales .. (g.sales == 1 and " sale" or " sales") or "") end
  if g.items > 0 then w[#w + 1] = g.items .. (g.items == 1 and " item" or " items") end
  if g.cut > 0 then w[#w + 1] = "the house kept " .. ML.Money(g.cut) end
  return table.concat(w, ", ")
end
local function stop(why)
  local g = ML.run
  if not g then return end
  ML.run = nil
  local got = ML.Receipt(g)
  if next(g.bad) and not why then why = "Some would not come" end
  ML.said = why and (got ~= "" and why .. ": " .. got or why) or got ~= "" and got or "Nothing to take"
  dirty()
end
--- Your press: everything in these kinds ({ sold = true }), or in this one letter (its key). Pressed while it runs = STOP.
function ML.Take(kinds, key)
  if ML.run then stop("Stopped") return false end
  if not ML.at or fighting() then ML.Say("Not now") return false end
  ML.run = { kinds = kinds or {}, key = key, gold = 0, items = 0, cut = 0, sales = 0, done = 0, steps = 0, tries = 0, bad = {} }
  ML.said = nil
  local g = ML.run
  g.of = 0
  for _, m in ipairs((ML.Read())) do if ML.Mine(m) then g.of = g.of + 1 end end
  ML.Step()
  return true
end
--- Does the run want this mail? Never one that asks for gold; the game's own (gm) and "pay to open" have no `take` in ML.KINDS.
function ML.Mine(m)
  local g = ML.run
  if m.cod > 0 or (m.gold == 0 and m.items == 0) or g.bad[m.key] then return false end
  if g.key then return m.kind == "letter" and m.from .. "\1" .. m.subject == g.key end
  return g.kinds[m.kind] == true and ML.KIND[m.kind].take == true
end
local function slotOf(i) for s = num(G("ATTACHMENTS_MAX_RECEIVE")) or 16, 1, -1 do if ask(G("HasInboxItem"), i, s) then return s end end end
function ML.Step()
  local g = ML.run
  if not g then return end
  if fighting() then return stop("A fight") end
  local p = g.pending
  ML.Read()
  if p then
    local now = ML.list[p.i]
    -- (the answer: its gold gone, an item less, or another mail in its place because it went away)
    local same = #ML.list == p.count and now and now.from == p.from and now.subject == p.subject and now.gold == p.gold and now.items == p.items
    if pending() or same then
      p.waits = p.waits + 1
      if p.waits <= ML.WAIT and not p.no then return later(g) end
      g.tries = g.tries + 1
      if g.tries >= ML.TRIES or p.no then g.bad[p.key] = true g.tries = 0 end      -- (one of a kind you have already, a question of the game's: leave it, go on)
      g.pending = nil
      return later(g)
    end
    if p.money then g.gold = g.gold + p.gold else g.items = g.items + 1 end
    if p.money and p.kind == "sold" then g.sales, g.cut = g.sales + 1, g.cut + (p.cut or 0) elseif p.money then g.other = true end
    if #ML.list < p.count or now and now.gold == 0 and now.items == 0 then g.done = g.done + 1 end
    g.pending, g.tries = nil, 0
  end
  if pending() then g.idle = (g.idle or 0) + 1 if g.idle > ML.WAIT then return stop("The mailbox does not answer") end return later(g) end
  g.idle = 0
  if g.steps >= ML.MOST then return stop("Press it again for more") end
  local full
  for _, m in ipairs(ML.list) do
    if ML.Mine(m) then
      local money = m.gold > 0
      local s = not money and slotOf(m.i)
      if not money and free() <= 0 then full = true
      elseif money or s then
        g.pending = { i = m.i, key = m.key, kind = m.kind, from = m.from, subject = m.subject, gold = m.gold, items = m.items, cut = m.cut, money = money, count = #ML.list, waits = 0 }
        g.steps = g.steps + 1
        if money then ask(G("TakeInboxMoney"), m.i) else ask(G("TakeInboxItem"), m.i, s) end
        dirty()
        return later(g)
      end
    end
  end
  return stop(full and "Bags full" or nil)
end

---------------------------------------------------------------------------------------------------------------------------------
-- A LETTER, AND WRITING ONE
---------------------------------------------------------------------------------------------------------------------------------
--- Open a letter on the page (nil = back to the list). The game marks it as read, as its own window does.
function ML.Open(m)
  ML.letter = m and { from = m.from, subject = m.subject, i = m.i } or nil
  ML.people = nil
  ML.Letter()
  dirty()
end
--- The open letter's mail, wherever it stands now: mail, its words (nil = on their way).
function ML.Letter()
  local l = ML.letter
  if not l then return nil end
  local at
  for _, m in ipairs(ML.list or {}) do if m.kind == "letter" and m.from == l.from and m.subject == l.subject and (not at or m.i == l.i) then at = m end end
  if not at then return nil, l.text end
  l.i, l.text = at.i, l.text or ML.at and str(ask(G("GetInboxText"), at.i)) or nil
  return at, l.text
end
--- Who you may want to write to: your own characters, then who wrote to you.
function ML.People()
  local out, seen = {}, { [ML.Me()] = true }
  for _, c in ipairs(ML.Chars()) do if not seen[c.name] then seen[c.name] = true out[#out + 1] = { name = c.name, own = true } end end
  for _, m in ipairs(ML.list or {}) do if m.kind == "letter" and not seen[m.from] then seen[m.from] = true out[#out + 1] = { name = m.from } end end
  return out
end
--- The name waits; the game's own window takes it when its Send Mail side is up. We never send, and never press that window's buttons.
function ML.Write(name)
  if not str(name) then return false end
  ML.to, ML.people, ML.letter = name, nil, nil
  ML.Fill()
  dirty()
  return true
end
function ML.Fill()
  local f, box = G("SendMailFrame"), G("SendMailNameEditBox")
  if not ML.to or not ML.at or type(f) ~= "table" or type(box) ~= "table" then return false end
  if not ML.hooked and f.HookScript then ML.hooked = true f:HookScript("OnShow", function() ML.Fill() end) end
  if not f:IsShown() then return false end
  box:SetText(ML.to)
  ML.said, ML.to = ML.to .. " is in the game's window: add your things, press Send there", nil
  dirty()
  return true
end

---------------------------------------------------------------------------------------------------------------------------------
-- A LINE OF ANOTHER ADDON'S, AT THE BOX (API 15) - and Bank.lua's too
---------------------------------------------------------------------------------------------------------------------------------
--- key, { name, look = fn -> nil or { title, line, number, word, press } }: a button of yours while the box (the bank) is open.
function ML.GuestList(list, key, def)
  if type(key) ~= "string" or key == "" or type(def) ~= "table" or type(def.name) ~= "string" or type(def.look) ~= "function" then return nil, "key, name and look" end
  for i, g in ipairs(list) do if g.key == key then table.remove(list, i) break end end
  list[#list + 1] = { key = key, name = def.name:sub(1, 24), look = def.look }
  dirty()
  return true
end
function ML.GuestRows(list, out)
  local n = 0
  for _, g in ipairs(list) do
    local ok, t = pcall(g.look)
    if ok and type(t) == "table" and str(t.title) then
      n = n + 1
      if n == 1 then out[#out + 1] = { head = true, text = "From your addons", card = "guests" } end
      out[#out + 1] = { text = t.title:sub(1, 40), sub = "from " .. g.name .. (str(t.line) and ": " .. t.line:sub(1, 60) or ""), right = t.number and tostring(t.number):sub(1, 10) or nil, card = "guests",
        act = type(t.press) == "function" and { word = (str(t.word) or "GO"):sub(1, 8), peek = true, chip = true, fn = function() pcall(t.press) dirty() end } or nil }
    end
  end
end
ML.guests = {}
function ML.Guest(key, def) return ML.GuestList(ML.guests, key, def) end

---------------------------------------------------------------------------------------------------------------------------------
-- THE NOTES (Notices.lua's one look calls it)
---------------------------------------------------------------------------------------------------------------------------------
function ML.Notes(D)
  if not R:Enabled("mail") then D.NotifyDone("mail", "drop") return end
  -- (in a town the Town card says it instead)
  local gold, look = ML.Waits()
  if gold and not ML.at then
    D.Notify{ kind = "mail", title = "Auction gold", line = gold > 0 and ML.Money(gold) .. " in your mailbox" or "From the auction house", look = { look }, pic = "Interface\\Icons\\INV_Misc_Coin_01", yes = NS.Notices.Way("GO", "mailbox"),
      open = function() DP.OpenApp("mail") end }
  else D.NotifyDone("mail", "drop") end
  -- about to be thrown away, on any of your characters
  for _, c in ipairs(ML.Chars()) do
    local lost, back, first = ML.Ends(c.k)
    local id = "lost:" .. c.name
    if lost + back == 0 or c.me and ML.at then D.NotifyDone(id, "drop")
    else
      local n = lost > 0 and lost or back
      D.Notify{ kind = "lost", id = id, title = (c.me and "Your mail" or c.name), line = n .. (n == 1 and " mail " or " mails ") .. (lost > 0 and (n == 1 and "is deleted " or "are deleted ") or (n == 1 and "goes back " or "go back ")) .. ML.Days(first),
        pic = "Interface\\Icons\\INV_Letter_18", seen = not c.me or nil, yes = c.me and NS.Notices.Way("GO", "mailbox") or { word = "SHOW ME", fn = function() DP.OpenApp("mail") end }, open = function() DP.OpenApp("mail") end }
    end
  end
end

---------------------------------------------------------------------------------------------------------------------------------
-- THE BOX
---------------------------------------------------------------------------------------------------------------------------------
function ML.Look() ML.due = nil if ML.at and not ML.run then ML.Read() ML.Keep() dirty() end end
function ML.Shut()
  DP.Left("mail")
  if not ML.at then return end
  if ML.run then stop("The mailbox closed") end
  ML.Keep()
  ML.at, ML.letter, ML.people, ML.to = nil, nil, nil, nil
  if R:Enabled("mail") then DP.VisitEnd("mail") end
  NS.Notices.Soon()
  dirty()
end
ML.EVENTS = { "MAIL_SHOW", "MAIL_CLOSED", "MAIL_INBOX_UPDATE", "MAIL_FAILED", "AUCTION_HOUSE_SHOW_FORMATTED_NOTIFICATION" }
ML.ev = CreateFrame("Frame")
for _, e in ipairs(ML.EVENTS) do pcall(ML.ev.RegisterEvent, ML.ev, e) end
ML.ev:SetScript("OnEvent", function(_, e, a, b, c)
  if not NS.DB() then return end
  local on = R:Enabled("mail")
  if not on and not R:Enabled("town") then return end        -- (the Town card says it too: with Mail off the box is still read, no page of it)
  if e == "MAIL_SHOW" then
    ML.at, ML.said, ML.list, ML.sum, ML.more = {}, nil, nil, nil, 0
    DP.Stand("mail", "MailInfo", ML.Shut, "Mailbox", "Interface\\Icons\\INV_Letter_15")
    if not on then return end
    ML.Fill()
    if ML.DB().stay ~= true then DP.Visit("mail") end
  elseif e == "MAIL_CLOSED" then ML.Shut()
  elseif e == "MAIL_INBOX_UPDATE" then
    if ML.at and not ML.run and not ML.due then ML.due = true C_Timer.After(ML.LOOK, ML.Look) end
  elseif e == "MAIL_FAILED" then
    local p = ML.run and ML.run.pending
    if p then p.no = true end
  elseif e == "AUCTION_HOUSE_SHOW_FORMATTED_NOTIFICATION" then      -- (what the game says as something sells; written down too, for the "your parcel" card to come. Untested live)
    local l = ML.DB().heard or {}
    ML.DB().heard = l
    l[#l + 1] = { wall(), num(plain(a)), str(plain(b)), num(plain(c)) }
    while #l > ML.LAST do table.remove(l, 1) end
    local kinds = plain(G("Enum"))
    kinds = type(kinds) == "table" and kinds.AuctionHouseNotification
    if num(plain(a)) == (type(kinds) == "table" and num(kinds.AuctionSold) or 4) then ML.Sold() end
  end
end)

R:Register({
  name = "mail",
  desc = "your mailbox in the phone: what sold, what came back, letters; one press takes a kind of it",
  usage = "/bist mail",
  defaults = {},
  defaultOff = true,
  OnDisable = function() ML.run, ML.at, ML.letter, ML.people, ML.to = nil, nil, nil, nil, nil local D = deck() if D then D.NotifyDone("mail", "drop") for name in pairs(ML.DB().chars) do D.NotifyDone("lost:" .. name, "drop") end end end,
  options = {
    { kind = "toggle", label = "opens at a mailbox", help = "The phone opens on Mail when you open a mailbox, and goes back to what it was when you close it.",
      get = function(db) return db.stay ~= true end, set = function(db, on) db.stay = not on and true or nil end },
  },
  OnSlash = function()
    if DP.OpenApp("mail") then return end
    local k = ML.DB().chars[ML.Me()]
    if not k then return NS.Print("mail: open a mailbox once") end
    NS.Print("mail: %d waiting, %s, %d items", k.n, ML.Money(k.gold), k.items)
  end,
})
