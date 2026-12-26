-- BiSTools / Tools / Notices.lua - WHAT YOUR PHONE TELLS YOU BY ITSELF (NS.Notices, 23 Dec 2026; Arn: "i want the phone notifications").
-- The rules (when a card may show, one card for many things, quiet, the list under the black pill) are the kit's: Libs/BiSKit/DeckNotify.lua.
-- Here: the first kinds, and what makes each one true or not any more.
--   repair     a worn piece at W.WORN % or less; over again above W.FINE %.        GO = Nav, the nearest repair
--   bags       W.FULL free slots or fewer; over again above W.ROOM.                VENDOR = Nav, the nearest one
--   consumes   in town, in a raid group: a kind of your list you have none of.     BANK = Nav; with no Nav, the app
--   messages   whispers you have not read. Who and how many, never the words (they are in the app).
--   jobs       a guild job that rang and got no answer: a line in EARLIER.
--   others     another addon, by API.lua's NoticeKind / Notice: list only, never a card, and only once you said ALLOW.
-- With an app in front of you its own things show in the app, not on the pill (Arn: "if in the jobs app come in regular in the app").
-- LEAN: events only, looked at once W.GAP s after the last of them; nothing in a fight.
local _, NS = ...
local R = NS.Registry
local W = { WORN = 30, FINE = 50, FULL = 3, ROOM = 6, GAP = 2 }
NS.Notices = W

local function plain(v) if v == nil or (issecretvalue and issecretvalue(v)) then return nil end return v end
local function G(n) return rawget(_G, n) end
local function ask(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a = pcall(fn, ...)
  if ok then return plain(a) end
end
local function deck() local T = G("BiSTheme") local D = T and T.Deck return D and D.Notify and D or nil end
W.Deck = deck

function W.Kinds()
  local D = deck()
  if not D or W.named then return D and true or false end
  W.named = true
  D.Kind{ key = "repair", name = "Worn gear", about = "A piece is close to broken.", dungeon = true }
  D.Kind{ key = "bags", name = "Bags almost full", about = W.FULL .. " slots free, or fewer.", dungeon = true }
  D.Kind{ key = "consumes", name = "Raid consumables", about = "In town with a raid group: what you have none of.", town = true, app = "BiSTools:tool-consumes" }
  D.Kind{ key = "town", name = "In a town", about = "What there is to do there, one card.", town = true, app = "BiSTools:tool-town" }
  D.Kind{ key = "shop", name = "At a shop", about = "Sell greys, repair, buy what you use up." }
  D.Kind{ key = "mail", name = "Auction gold", about = "Your gold from the auction house is in the mailbox.", town = true, app = "BiSTools:tool-mail" }
  D.Kind{ key = "lost", name = "Mail about to go", about = "Deleted or sent back soon, any character.", app = "BiSTools:tool-mail" }
  D.Kind{ key = "link", name = "Connection lost", about = "You walked away from the mailbox or the bank." }
  D.Kind{ key = "wall", name = "New wallpaper", about = "You earned one for the phone." }
  D.Kind{ key = "talent", name = "No-reagents talent", about = "It may stop after a death: log out and in." }
  D.Kind{ key = "messages", name = "Whispers", about = "The card when somebody writes." }
  D.Kind{ key = "jobs", name = "Guild jobs", about = "Somebody needs what you are.", level = "ring", app = "BiSTools:tool-jobs" }
  return true
end

--- A press on GO: Nav on its way to the nearest one of these; the words typed in when it is not that simple. nil = Nav is off, or nobody knows where these are (no Questie).
function W.Way(word, words)
  local N, Q = NS.Nav, NS.NavFind
  if not (N and Q and R:Enabled("nav") and NS.DeckPages and Q.Lib()) then return nil end
  return { word = word, fn = function()
    N.Words(words)
    local function go() local thing = Q.First(words) if thing then N.Go(thing) end NS.DeckPages.OpenApp("nav") end
    if NS.Town then NS.Town.Read(go) if not Q.Ready() then NS.DeckPages.OpenApp("nav") end else go() end
  end }
end

function W.Gear(D)
  local worst = D.Gear()
  if not worst then return end
  if worst > W.FINE then D.NotifyDone("repair", "drop") return end
  if worst > W.WORN then return end
  D.Notify{ kind = "repair", title = worst == 0 and "Something is broken" or "Repair", line = "Your worst piece", number = worst .. "%",
    pic = "Interface\\Icons\\Trade_BlackSmithing", yes = W.Way("GO", "repair") }
end
function W.Bags(D)
  local _, free = D.Bags()
  if not free then return end
  if free > W.ROOM then D.NotifyDone("bags", "drop") return end
  if free > W.FULL then return end
  D.Notify{ kind = "bags", title = free == 0 and "Bags full" or "Bags almost full", line = free == 1 and "slot free" or "slots free", number = tostring(free),
    pic = "Interface\\Icons\\INV_Misc_Bag_08", yes = W.Way("VENDOR", "vendor") }
end
--- In town with a raid: how many kinds of your list you have none of.
function W.Short(D)
  local C = NS.Consumes
  if not (C and R:Enabled("consumes") and D.Moments().town and ask(G("IsInRaid")) == true and (ask(G("UnitLevel"), "player") or 0) >= C.LEVEL) then return nil end
  local _, _, off, bags = C.Tally(C.Look(R:DBFor(R:Get("consumes"))))
  return off - bags
end
function W.Consumes(D)
  local short = W.Short(D) or 0
  if not D.Moments().town and ask(G("IsInRaid")) == true then return end      -- (it stays true out of town: only the card waits for one)
  if short <= 0 then D.NotifyDone("consumes", "drop") return end
  local function app() NS.DeckPages.OpenApp("consumes") end
  D.Notify{ kind = "consumes", title = "Raid consumables", line = short == 1 and "kind you have none of" or "kinds you have none of", number = tostring(short),
    pic = "Interface\\Icons\\INV_Potion_54", yes = W.Way("BANK", "bank") or { word = "OPEN", fn = app }, open = app }
end
--- REAGENT ECONOMY ("your class abilities no longer require reagents") stops after a death until you log out and in (Arn, 23 Dec: "the fix is to log out
--- and in"). After a death of a character that has it and uses reagents: said once, until the next login. What the game answers then is written down
--- (`eco.read` = { when, dead | alive, the talent's answer }): whether it can be SEEN to be off is not known yet.
function W.Eco()
  local all, me = NS.DB(), NS.Mail.Me()
  all.eco = type(all.eco) == "table" and all.eco or {}
  all.eco[me] = type(all.eco[me]) == "table" and all.eco[me] or {}
  return all.eco[me]
end
local function noted(e, how, on)
  e.read = type(e.read) == "table" and e.read or {}
  local l = e.read[#e.read]
  if l and l[2] == how and l[3] == on then return end
  e.read[#e.read + 1] = { ask(G("GetServerTime")) or 0, how, on }
  while #e.read > 12 do table.remove(e.read, 1) end
end
function W.Talent(D)
  if not (NS.Town and NS.Mail) then return end
  local e, on = W.Eco(), NS.Town.Free()
  if not e.died then e.had = on or nil D.NotifyDone("talent", "drop") return end
  local dead = ask(G("UnitIsDeadOrGhost"), "player") and true or false
  noted(e, dead and "dead" or "alive", on)
  if dead or e.ok then return end
  D.Notify{ kind = "talent", title = "Log out and in", line = on and "Your no-reagents talent may be off" or "Your no-reagents talent is off", pic = "Interface\\Icons\\INV_Jewelry_Talisman_06",
    yes = { word = "OK", fn = function() e.ok = true D.NotifyDone("talent", "drop") end } }
end
function W.Died()
  if not (NS.Town and NS.Mail and NS.DB()) then return end
  local e = W.Eco()
  if (e.had or NS.Town.Free()) and #NS.Town.Keeps() > 0 then if not e.died then e.ok = nil end e.died = true end
end

--- All of it, now. Nothing in a fight: the end of it asks again.
function W.Look()
  W.due = nil
  local D = deck()
  if not D or not G("BiSTheme").DECK_LOGIN or ask(G("InCombatLockdown")) or not R:Enabled("deck") then return end
  W.Kinds()
  if NS.Mail then NS.Mail.Notes(D) end
  W.Talent(D)
  if NS.Town and NS.Town.Say() then for _, id in ipairs({ "repair", "bags", "consumes", "mail" }) do D.NotifyDone(id, "drop") end return end      -- (in a town: one card for all of it, Town.lua)
  W.Gear(D) W.Bags(D) W.Consumes(D)
end
function W.Soon()
  if W.due then return end
  W.due = true
  if C_Timer and C_Timer.After then C_Timer.After(W.GAP, W.Look) else W.Look() end
end

--- Somebody's whispers nobody read: one line a person. `shown` = the card with their words is up already.
function W.Whisper(key, p, shown)
  local D, M = deck(), NS.Messages
  if not D or (p.new or 0) == 0 then return nil end
  W.Kinds()
  local function read() M.Open(key) NS.DeckPages.OpenApp("messages") end
  local tc = p.class and G("CLASS_ICON_TCOORDS")
  local c = type(tc) == "table" and tc[p.class] or nil
  local fc = NS.Faces and NS.Faces.Of(key, p) or nil
  if fc and p.tag then fc.once = true end                  -- (a Battle.net friend's face is never kept)
  return D.Notify{ kind = "messages", id = "msg:" .. key, title = p.name, line = p.new == 1 and "1 message" or p.new .. " messages", again = true, quiet = shown or nil,
    face = fc, pic = c and "Interface\\TargetingFrame\\UI-Classes-Circles" or nil, coords = c, yes = { word = "READ", fn = read },
    alive = function() return (p.new or 0) > 0 end }
end
--- PUT AWAY STAYS AWAY (26 Dec 2026, Arn: "this always comes up when i link i think i cleared it before"): a whisper you cleared and never opened is
--- still unread in Messages, but its note does not come back at every login (and from there onto the linked phone). It comes when they write again.
function W.PutAway(what, id, how)
  local key = what == "done" and how == "away" and tostring(id):match("^msg:(.+)$")
  local M = NS.Messages
  local p = key and M and NS.DB() and M.Person(key)
  if p then p.shut = p.new or 0 end
end
--- Unread since last time: in the list, no cards.
function W.Unread()
  for _, x in ipairs(NS.Messages.List()) do if (x.p.new or 0) > (x.p.shut or 0) then W.Whisper(x.key, x.p, true) end end
end
--- In a boss fight the game hides who wrote and what: only that somebody did.
function W.Hidden(n)
  local D = deck()
  if not D then return nil end
  W.Kinds()
  return D.Notify{ kind = "messages", id = "msg:?", title = n == 1 and "Somebody wrote" or n .. " wrote", line = "While you fought: in the chat window", letter = "?", again = true,
    yes = { word = "OK", fn = function() NS.Messages.missed = 0 D.NotifyDone("msg:?", "drop") end }, alive = function() return NS.Messages.missed > 0 end }
end
--- A job that rang and nobody took.
function W.Job(id, title, who)
  local D = deck()
  if not D then return nil end
  W.Kinds()
  return D.Notify{ kind = "jobs", id = id, title = title, line = who .. ", no answer", past = true, letter = title:sub(1, 1):upper() }
end

---------------------------------------------------------------------------------------------------------------------------------
-- OTHER ADDONS (API.lua)
---------------------------------------------------------------------------------------------------------------------------------
W.guests, W.held = {}, {}
function W.GuestKind(k)
  local D = deck()
  if not D then return nil, "not ready" end
  W.Kinds()
  if type(k) ~= "table" or type(k.key) ~= "string" or k.key == "" or type(k.name) ~= "string" or k.name == "" then return nil, "key and name" end
  local key = "x:" .. k.key
  D.Kind{ key = key, name = k.name:sub(1, 24), about = type(k.about) == "string" and k.about:sub(1, 60) or "From another addon.", level = "off", low = true }
  W.guests[k.key] = key
  return true
end
--- Its first note asks you; the newest one is kept till you answered.
function W.Guest(name, n)
  local D, key = deck(), W.guests[name or ""]
  if not D then return nil, "not ready" end
  if not key then return nil, "no such kind" end
  if type(n) ~= "table" or type(n.title) ~= "string" or n.title == "" then return nil, "title" end
  local function button(b) return type(b) == "table" and type(b.fn) == "function" and { word = tostring(b.word or "OPEN"):sub(1, 8), fn = b.fn } or nil end
  local note = { kind = key, id = key .. ":" .. tostring(n.id or "one"), title = n.title:sub(1, 40), line = type(n.line) == "string" and n.line:sub(1, 80) or nil, pic = n.pic,
    number = n.number and tostring(n.number):sub(1, 8) or nil, yes = button(n.yes), open = type(n.open) == "function" and n.open or nil, ends = tonumber(n.ends), quiet = true, once = n.once == true or nil, seen = n.seen == true or nil }
  if D.NotifyPicked(key) then return D.Notify(note) end
  W.held[key] = note
  local id = "allow:" .. key
  local function answer(yes)
    D.SetNotifyLevel(key, yes and "list" or "off")
    D.NotifyDone(id, "drop")
    local was = W.held[key]
    W.held[key] = nil
    if yes and was then D.Notify(was) end
  end
  D.Notify{ kind = "phone", id = id, title = D.kinds[key].name, line = "wants to put notes in your list", yes = { word = "ALLOW", fn = function() answer(true) end },
    no = { word = "NO", fn = function() answer(false) end } }
  return "asked"
end
function W.GuestDone(name, id)
  local D, key = deck(), W.guests[name or ""]
  if not (D and key) then return false end
  if W.held[key] then W.held[key] = nil end
  return D.NotifyDone(key .. ":" .. tostring(id or "one"), "drop")
end

-- what can change any of it
W.EVENTS = { "UPDATE_INVENTORY_DURABILITY", "BAG_UPDATE_DELAYED", "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD", "PLAYER_UPDATE_RESTING", "GROUP_ROSTER_UPDATE",
  "PLAYER_CONTROL_GAINED", "ZONE_CHANGED_NEW_AREA", "UPDATE_PENDING_MAIL", "QUEST_TURNED_IN", "TAXIMAP_OPENED", "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST" }      -- (landed, new town, mail, a quest handed in, a flight point learned: Town.lua)
W.ev = CreateFrame("Frame")
for _, e in ipairs(W.EVENTS) do pcall(W.ev.RegisterEvent, W.ev, e) end
W.ev:SetScript("OnEvent", function(_, e, login)
  if e == "PLAYER_DEAD" then W.Died() end
  if e == "PLAYER_ENTERING_WORLD" and login == true and NS.DB() and NS.Mail then local x = W.Eco() x.died, x.ok = nil, nil end      -- (a real login, not a /reload)
  if e == "PLAYER_ENTERING_WORLD" and not W.first and NS.Messages and NS.DB() and R:Enabled("messages") then      -- (unread since last time: in the list, no cards)
    W.first = true
    local D = deck()
    if D and D.NoteTap then D.NoteTap(W.PutAway) end
    W.Unread()
  end
  if not W.due and not ask(G("InCombatLockdown")) then W.Soon() end
end)
W.Kinds()
