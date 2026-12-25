--[[
  BiSTheme / DeckNotify.lua  --  WHAT WAITS FOR YOU, AND WHEN YOU HEAR OF IT (23 Dec 2026).

  Arn, 23 Dec: "i want the phone notifications ... like doordash" - picked "A, pull down" of the sketch page, out of the black pill.
  DeckRing.lua draws it (the small card, the red light, the list); here is what goes in and the quiet rules.

  A KIND first, then its notes:
    D.Kind{ key = "repair", name = "Worn gear", about = "a few words",
            level = "card" | "list" | "off" (its start; "ring" = it rings by D.Ring itself),
            app = "BiSTools:tool-consumes" (its page: while that is in front of you, no card),
            dungeon = true (may show in a dungeon, between pulls), town = true (its card only in town) }
    D.Notify{ kind = "repair", id = "repair" (nil = the kind), title = "Repair", line = "Worst piece 28%", number = "1g 20s",
              pic = file, coords = {}, face = {}, yes = { word = "GO", fn = fn }, open = fn (a press on the line), ends = server time, alive = fn,
              no = { word, fn } (a second answer; else LATER), again = true (its next card needs no half hour),
              once = true (its button, pressed, is all there was to do: the note is over then; fn -> false = it did not work, it stays),
              seen = true (its button or the line only SHOWS it: seen, it is put away until it has something new to say),
              quiet = true (list only, this once), past = true (straight to EARLIER) }
      -> "card" (in a moment), "list", "away", "held", why; nil, why ("off" | "kind" | "words" | "not ready"). The same id again = its new words, no second card.
    D.NotifyDone(id, "drop")        it is over: down to EARLIER ("drop" = without a trace; "away" = the player put it away: the same id
                                    stays away until it has something new to say - its title or line, or a key in `look = { ... }` that was
                                    not there - or until it was over in between. `again = true` always comes)
    D.NotifyList() -> now, past     D.NotifyCount()     D.NotifyClear()
    D.NotifyLevel(kind)             D.SetNotifyLevel(kind, level or nil)
  THE RULES: nothing in a fight, dead, away or typing; nothing in a raid or a battleground until you leave; a dungeon only what a kind allows.
  What it held back comes as ONE card afterwards. Two or more at once are ONE card ("3 things to do here"). At most N.CAP cards an hour, N.GAP s
  apart; the same thing not twice in N.AGAIN s (over a /reload). Ignored N.MISS times in a row = that kind goes to the list, it says so, UNDO.
  Nothing is lost: it is all in the list. Whisper words are never handed in here (what is kept is on disk).
  LEAN: events only; one C_Timer while something waits to be shown.
]]
BiSTheme = BiSTheme or {}
local T = BiSTheme
local D = T.Deck
if not D or not T.DECK_READY or not D.Ring then return end
local MINOR = 8                                             -- 6 (24 Dec): D.NoteTap; 4 (24 Dec): NotifyClear = all of it; 3 (23 Dec): put away stays away; what is in NOW is not in EARLIER too
if (T.DECKNOTIFY_MINOR or 0) >= MINOR then return end
T.DECKNOTIFY_MINOR = MINOR

local N = { CAP = 6, HOUR = 3600, GAP = 60, TOWN = 5, SOON = 0.3, RETRY = 15, AGAIN = 1800, MISS = 3, KEEP = 50, DAY = 86400 }
D.NOTE = N
D.kinds = D.kinds or {}
D.notes, D.noteWait, D.noteShown, D.noteHeld = {}, {}, {}, {}
D.LEVELS = { { "ring", "Ring" }, { "card", "Card" }, { "list", "List" }, { "off", "Off" } }

local function ask(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a, b = pcall(fn, ...)
  if not ok or a == nil or (issecretvalue and issecretvalue(a)) then return nil end
  return a, b
end
local function clock() return ask(GetTime) or 0 end
local function wall() return ask(GetServerTime) or 0 end
local function fighting() return D.fight or ask(InCombatLockdown) and true or false end
local function book()                                        -- (what you chose: for all your characters)
  local st = D.Store()
  st.notify = type(st.notify) == "table" and st.notify or {}
  for _, k in ipairs({ "level", "miss", "down" }) do st.notify[k] = type(st.notify[k]) == "table" and st.notify[k] or {} end
  return st.notify
end
local function mine()                                        -- (EARLIER, and what was shown when: per character)
  local m = D.Mine()
  m.past = type(m.past) == "table" and m.past or {}
  m.seen = type(m.seen) == "table" and m.seen or {}
  m.away = type(m.away) == "table" and m.away or {}
  return m
end

function D.Kind(k)
  if type(k) ~= "table" or type(k.key) ~= "string" or type(k.name) ~= "string" then return nil, "key and name" end
  D.kinds[k.key] = k
  return true
end
--- What a kind may do now: your own choice, else what it learned, else its start. nil = nobody named that kind.
function D.NotifyLevel(key)
  local k = key and D.kinds[key]
  if not k then return nil end
  local b = book()
  return b.level[key] or b.down[key] and "list" or k.level or "card"
end
--- Did the player choose it themselves?
function D.NotifyPicked(key) return book().level[key] ~= nil end
function D.SetNotifyLevel(key, level)
  local b = book()
  b.level[key], b.miss[key], b.down[key] = level, nil, nil
  local ring = D.Store().ring
  if type(ring) == "table" and type(ring.quiet) == "table" and ring.quiet[key] == true then ring.quiet[key] = nil end      -- (an old "until I say": this line says it now)
  if level == "off" then for i = #D.notes, 1, -1 do if D.notes[i].kind == key then D.NotifyDone(D.notes[i].id, "drop") end end end
  D.Save()
  D.Dirty(true)
end

-- THE LIST ---------------------------------------------------------------------------------------------------------------------
local function at(id) for i, n in ipairs(D.notes) do if n.id == id then return i, n end end end
local function unpast(n, id)                                -- (id: it is in NOW again, whatever it is called now)
  local l = mine().past
  for i = #l, 1, -1 do if l[i].kind == n.kind and (l[i].title == n.title or id and l[i].id == id) then table.remove(l, i) end end
  return l
end
local function looks(n) return type(n.look) == "table" and n.look or { n.title .. "|" .. tostring(n.line or "") } end
local function away(n)                                      -- (put away, and nothing new to say?)
  local l = mine().away
  for id, a in pairs(l) do if type(a) ~= "table" or type(a.keys) ~= "table" or wall() - (tonumber(a.at) or 0) > N.DAY then l[id] = nil end end
  local a = l[n.id]
  if not a then return false end
  if not n.again then
    local new
    for _, k in ipairs(looks(n)) do new = new or not a.keys[k] end
    if not new then return true end
  end
  l[n.id] = nil
  return false
end
local function past(n)
  local l, c, fc = unpast(n), n.coords, type(n.face) == "table" and n.face or {}
  -- (its picture as it was: which part of the file, and whose body - 25 Dec, Arn's list showed the whole sheet of class signs in one circle.
  -- A body in sight is not kept, it is somebody else's a moment later; `once` = nor is the body's number)
  table.insert(l, 1, { id = n.id, kind = n.kind, title = n.title, line = n.line, pic = type(n.pic) ~= "table" and n.pic or nil, letter = n.letter, at = wall(),
    coords = type(c) == "table" and { c[1], c[2], c[3], c[4] } or nil, face = not fc.once and tonumber(fc.display) and { display = fc.display } or nil })
  for i = #l, 1, -1 do if i > N.KEEP or wall() - (l[i].at or 0) > N.DAY then table.remove(l, i) end end
end
local function show() if D.Light then D.Light() end if D.ListPaint then D.ListPaint() end end
function D.NotifyDone(id, how)
  local i, n = at(id)
  if how ~= "away" then mine().away[id] = nil end
  if not i then return false end
  if how == "away" then
    local a = {}
    for _, k in ipairs(looks(n)) do a[k] = true end
    mine().away[id] = { at = wall(), keys = a }
  end
  table.remove(D.notes, i)
  D.noteWait[id], D.noteHeld[id] = nil, nil
  if how ~= "drop" then past(n) end
  D.RingDrop("note:" .. id)
  show()
  D.NoteTell("done", id, how)
  return true
end
--- The ones whose time is over, or that are not so any more, step down by themselves.
local function prune()
  for i = #D.notes, 1, -1 do
    local n = D.notes[i]
    local over = n and (n.ends and wall() > n.ends or n.alive and select(2, pcall(n.alive)) == false)
    if over then table.remove(D.notes, i) D.noteWait[n.id], D.noteHeld[n.id] = nil, nil past(n) D.NoteTell("done", n.id) end
  end
end
function D.NotifyList() prune() return D.notes, mine().past end
function D.NotifyCount() return #D.notes end
--- All of it: what waits is put away as by its x, what was is forgotten.
function D.NotifyClear()
  for i = #D.notes, 1, -1 do D.NotifyDone(D.notes[i].id, "away") end
  mine().past = {} D.Save() show()
end

-- WHEN --------------------------------------------------------------------------------------------------------------------------
--- Somebody listens: fn("note", n) = new, or it says something new; fn("done", id, how) = it is over (nil), dropped, put away. (Two linked phones.)
D.noteTaps = D.noteTaps or {}
function D.NoteTap(fn) D.noteTaps[#D.noteTaps + 1] = fn end
function D.NoteTell(...) for _, fn in ipairs(D.noteTaps) do local ok, e = pcall(fn, ...) if not ok and geterrorhandler then pcall(geterrorhandler(), e) end end end
--- Why nothing may show now; nil = it may. The second answer: true = one of yours, not a rule (ask again soon).
local function busy()
  if fighting() then return "fight" end
  local m = D.Moments()
  if m.raid or m.pvp then return "mode" end
  if m.dead then return "dead" end
  if ask(UnitIsAFK, "player") == true then return "away" end
  if ask(GetCurrentKeyBoardFocus) then return "typing", true end
  if D.ring or D.listOpen then return "busy", true end
end
local function capped()
  local l, t = D.noteShown, clock()
  while l[1] and t - l[1] > N.HOUR do table.remove(l, 1) end
  if #l >= N.CAP then return N.HOUR - (t - l[1]) end
  local last = l[#l]
  return last and t - last < N.GAP and N.GAP - (t - last) or nil
end
local function holds(k)
  local m = D.Moments()
  if m.dungeon and not k.dungeon or k.town and not m.town then return "mode" end
end
local go = 0
local function later(secs)
  go = go + 1
  local mark = go
  if C_Timer and C_Timer.After then C_Timer.After(secs, function() if mark == go then D.NotifyShow() end end) end
end
local function names(l)
  local out = {}
  for i, n in ipairs(l) do out[i] = n.title end
  return table.concat(out, ", ")
end
local function learned(kind, how)
  local b = book()
  if how == "yes" or how == "no" then b.miss[kind] = nil return end
  if how ~= "missed" or kind == "phone" then return end
  b.miss[kind] = (b.miss[kind] or 0) + 1
  if b.miss[kind] < N.MISS then return end
  b.miss[kind], b.down[kind] = nil, true
  D.Save()
  local id = "down:" .. kind
  D.Notify{ kind = "phone", id = id, title = D.kinds[kind].name .. ": quieter now", line = "You let it pass three times. Only in the list from now on.", letter = "z",
    yes = { word = "UNDO", fn = function() book().down[kind] = nil D.Save() D.NotifyDone(id, "drop") D.Dirty(true) end } }
end
--- What waits to be shown: one card for one thing, one card for several.
function D.NotifyShow()
  prune()
  if not next(D.noteWait) then return end
  local why, soon = busy()
  if why then
    if soon then later(N.RETRY) else for id in pairs(D.noteWait) do D.noteHeld[id] = true end end
    return
  end
  local ready = {}
  for _, n in ipairs(D.notes) do
    if D.noteWait[n.id] then
      local k = D.kinds[n.kind]
      local level = D.NotifyLevel(n.kind)
      if level == "list" or level == "off" or D.RingLeft(n.kind) or k.app and D.Showing(k.app) then D.noteWait[n.id] = nil      -- (silenced: the list has it)
      elseif holds(k) then D.noteHeld[n.id] = true
      else ready[#ready + 1] = n end
    end
  end
  if #ready == 0 then return end
  local wait = capped()
  if wait then later(wait + 1) return end
  local held, seen = false, mine().seen
  for _, n in ipairs(ready) do held = held or D.noteHeld[n.id] D.noteWait[n.id], D.noteHeld[n.id], seen[n.id] = nil, nil, wall() end
  D.noteShown[#D.noteShown + 1] = clock()
  local n = ready[1]
  local function see(id) return function() D.RingDrop(id) D.List(true) end end      -- (the card goes first: the list does not come while one is up)
  if #ready > 1 then
    return D.Ring{ id = "notes", small = true, title = #ready .. (held and " things waited for you" or D.Moments().town and " things to do here" or " things for you"), need = names(ready), letter = tostring(#ready),
      ink = "accent", row = { { word = "SEE THEM", main = true, fn = see("notes") }, { word = "LATER", no = true, fn = function() end } } }
  end
  local row = {}
  if n.yes then row[1] = { word = n.yes.word or "GO", main = true, fn = n.yes.fn } elseif n.open then row[1] = { word = "OPEN", main = true, fn = n.open } else row[1] = { word = "SEE", main = true, fn = function() learned(n.kind, "yes") see("note:" .. n.id)() end } end
  row[2] = n.no and { word = n.no.word, no = true, fn = n.no.fn } or { word = "LATER", no = true, fn = function() end }
  return D.Ring{ id = "note:" .. n.id, kind = n.kind, small = true, title = n.title, need = n.line, number = n.number, pic = n.pic, coords = n.coords, face = n.face, letter = n.letter, ink = n.ink, row = row,
    gone = function(how) learned(n.kind, how) end }
end

function D.Notify(n)
  if not T.DECK_LOGIN then return nil, "not ready" end
  if type(n) ~= "table" or type(n.title) ~= "string" or n.title == "" then return nil, "words" end
  local k = D.kinds[n.kind or ""]
  if not k then return nil, "kind" end
  local level = D.NotifyLevel(n.kind)
  if level == "off" then return nil, "off" end
  n.id, n.at = n.id or n.kind, wall()
  if n.past then past(n) show() return "list" end
  if away(n) then return "away" end
  -- (Arn, 24 Dec 2026, on PUT IT ON: "i put it on and the notification still does not go away")
  if (n.once or n.seen) and not n.ends0 then
    local id, how = n.id, n.seen and "away" or nil
    local function over(fn) return function(...)
      local r = fn(...)
      if r ~= false then D.NotifyDone(id, how) end
      return r
    end end
    n.ends0 = true                                           -- (the same table handed in twice is not wrapped twice)
    if n.yes then n.yes = { word = n.yes.word, fn = over(n.yes.fn) } end
    if n.seen and n.open then n.open = over(n.open) end
  end
  local i = at(n.id)
  unpast(n, n.id)
  D.NoteTell("note", n)
  i = at(n.id)
  if i then D.notes[i] = n show() return "list", "again" end
  table.insert(D.notes, 1, n)
  show()
  if level == "list" or n.quiet then return "list" end
  local seen = mine().seen
  for id, t in pairs(seen) do if wall() - t > N.AGAIN or t > wall() then seen[id] = nil end end
  if seen[n.id] and not n.again then return "list", "again" end
  D.noteWait[n.id] = true
  later(D.Moments().town and N.TOWN or N.SOON)
  local why = busy() or holds(k)
  if why then D.noteHeld[n.id] = true return "held", why end
  return "card"
end

-- a fight over, out of the raid, into town, back from away: what was held comes, a moment later (the next pull may be near)
local ev = D.noteEvents or CreateFrame("Frame")
D.noteEvents = ev
for _, e in ipairs({ "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD", "PLAYER_UPDATE_RESTING", "PLAYER_FLAGS_CHANGED", "ZONE_CHANGED_NEW_AREA", "PLAYER_ALIVE", "PLAYER_UNGHOST" }) do pcall(ev.RegisterEvent, ev, e) end
ev:SetScript("OnEvent", function() if next(D.noteWait) then later(N.TOWN) end end)

D.Kind{ key = "phone", name = "The phone itself", about = "When it changes something by itself.", level = "card" }

--- A pretend one: the card, then the light and the list.
function D.NotifyTest()
  D.NotifyDone("test", "drop")
  return D.Notify{ kind = "phone", id = "test", again = true, title = "This is a note", line = "It waits here until you press OK", letter = "!", yes = { word = "OK", fn = function() D.NotifyDone("test", "drop") end } }
end
--- Settings > Notifications: every kind, every choice in sight.
function D.NotifyRows()
  local s = D.RingLeft()
  local pick = { false, 5, 60, true }
  local out = { { text = "Quiet for", sub = s and D.RingWords() or nil, tip = "Everything, all at once. It still goes in the list.", flush = true, card = "Quiet",
    seg = { values = { "Off", "5 min", "1 hour", "Until I say" }, at = not s and 1 or s == true and 4 or nil, pick = function(i) D.RingQuiet(nil, pick[i] or nil) D.Dirty(true) end } } }
  local function mute() local st = D.Store() st.ring = type(st.ring) == "table" and st.ring or {} return st.ring end
  local loud = not mute().mute
  out[2] = { text = "Sound", sub = "Of a card, a job and a call", sw = loud, right = loud and "ON" or "OFF", flush = true, card = "Quiet", tip = "Off: it comes in without a sound",
    act = { word = "switch", chip = true, fn = function() mute().mute = loud or nil if loud and D.ToneStop then D.ToneStop() end D.Save() D.Dirty(true) end } }
  out[3] = { text = "Show me one", tip = "A pretend note: its card, then the red light on the pill", verb = "TEST", flush = true, card = "Quiet", act = { word = "TEST", peek = true, fn = D.NotifyTest } }
  local keys = {}
  for key in pairs(D.kinds) do if key ~= "phone" then keys[#keys + 1] = key end end
  table.sort(keys, function(a, b) return D.kinds[a].name < D.kinds[b].name end)
  for _, key in ipairs(keys) do
    local k, now = D.kinds[key], D.NotifyLevel(key)
    local names_, vals, on = {}, {}, nil
    for _, l in ipairs(D.LEVELS) do
      if l[1] ~= "ring" and l[1] ~= "card" or l[1] == "ring" and k.level == "ring" or l[1] == "card" and k.level ~= "ring" and not k.low then
        vals[#vals + 1], names_[#names_ + 1] = l[1], l[2]
        if l[1] == now then on = #vals end
      end
    end
    out[#out + 1] = { text = k.name, sub = book().down[key] and "Quieter by itself: you let it pass three times" or nil, tip = k.about, flush = true, card = "kinds",
      seg = { values = names_, at = on, pick = function(i) D.SetNotifyLevel(key, vals[i]) end } }
  end
  return out
end
