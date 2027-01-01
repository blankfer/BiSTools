-- BiSTools / Tools / Apps / Messages.lua - the messages tool in the phone (23 Dec 2026): the list, newest first, and one person's
-- conversation - bubbles (blue = they have the phone too, green = everybody else), quick answers, a line to write on. The hearing and
-- the sending are Tools/Messages.lua's; the bubbles are the kit's (a row's `bubble`).
local _, NS = ...
local DP, R = NS.DeckPages, NS.Registry
if not (DP and DP.App) then return end
local M, St, Fc = NS.Messages, NS.Status, NS.Faces
local CIRCLES, LETTER = "Interface\\TargetingFrame\\UI-Classes-Circles", "Interface\\Icons\\INV_Letter_15"
local GAP = 900              -- s of silence: the time stands between two lines
local CUT = 255              -- letters: as long as a whisper gets: one whisper, one bubble (24 Dec 2026; it was 110, and one of his stood there as two)

local function held(name) local ok, v = pcall(rawget(_G, name)) return ok and v and true or false end
local function wall() local ok, n = pcall(rawget(_G, "GetServerTime")) return ok and type(n) == "number" and n or 0 end
local function ago(t)
  local s = math.max(0, wall() - (t or 0))
  if s < 60 then return "now" end
  return s < 3600 and ("%d min"):format(s / 60) or s < 86400 and ("%d h"):format(s / 3600) or ("%d d"):format(s / 86400)
end
local function clock(t) return date and (wall() - t > 86400 and date("%a %H:%M", t) or date("%H:%M", t)) or "" end
local function person() local p = M.open and M.Person(M.open) if not p then M.open = nil end return p end
local function said(code) for _, x in ipairs(M.REACT) do if x[1] == code then return x[2] end end end
--- A long line in bubbles, cut between words.
local function pieces(s)
  local out = {}
  while #s > CUT do
    local cut = s:sub(1, CUT):match("^.*()%s") or CUT
    while cut > 1 and (s:byte(cut + 1) or 0) >= 128 and (s:byte(cut + 1) or 0) < 192 do cut = cut - 1 end
    out[#out + 1] = s:sub(1, cut)
    s = s:sub(cut + 1)
  end
  out[#out + 1] = s
  return out
end

--- A line as its bubbles: { text, link, full }, one link a bubble at most, so what you point at is what the tooltip shows
--- (Arn, 23 Dec: "yeah need tool tip"). link = "item:18332:...", full = as it came, to hand on.
local SHOWS = { item = true, spell = true, enchant = true, quest = true, talent = true }      -- (what the game's tooltip can show)
local function bubbles(l)
  local out, x, at, from = {}, l.x, 1, 1
  local link, full, name
  local function done(to)
    local s = x:sub(from, to):match("^%s*(.-)%s*$")
    if s ~= "" or not link and #out == 0 then
      local parts = pieces(s)
      local on = #parts
      for i, t in ipairs(parts) do if name and t:find(name, 1, true) then on = i break end end
      for i, t in ipairs(parts) do out[#out + 1] = { text = t, link = i == on and link or nil, full = i == on and full or nil } end
    end
    from, link, full, name = to + 1, nil, nil, nil
  end
  local k, p = l.k or "", 1
  while true do
    local a, b, h, n = k:find("|H(.-)|h(.-)|h", p)
    if not a then break end
    local ink = k:sub(p, a - 1):match("|c.*$")
    p = b + 1
    n = NS.Messages.Clean(n)
    local i, j
    if n == "[]" then i, j = x:find("%[.-%]", at) else i, j = x:find(n, at, true) end      -- ("[]": kept without its name until 23 Dec)
    if i and SHOWS[h:match("^%a+")] then
      if link then done(at - 1) end
      link, full, name, at = h, (ink or "") .. k:sub(a, b) .. (ink and "|r" or ""), x:sub(i, j), j + 1
    end
  end
  done(#x)
  return out
end
--- A press on a linked thing: Shift or Ctrl = what the game does with a link (into the line you write in, the dressing room); else its own window.
local function linked(b)
  if held("IsShiftKeyDown") or held("IsControlKeyDown") then
    local fn = rawget(_G, "HandleModifiedItemClick")
    if fn then pcall(fn, b.full) end
    return true
  end
end

local function list()
  local out = {}
  if M.missed > 0 then
    out[#out + 1] = { text = M.missed == 1 and "Somebody wrote" or M.missed .. " wrote", sub = "While you fought: they are in the chat window", right = ago(M.missedAt), ink = "gold", card = "missed", cardInk = "gold", flush = true,
      tip = "In a boss fight the game hides whispers from addons, the words and the name.", act = { word = "ok", peek = true, fn = function() M.missed = 0 end } }
  end
  local tc = rawget(_G, "CLASS_ICON_TCOORDS")
  for _, e in ipairs(M.List(M.find)) do
    local p, l = e.p, e.p.lines[#e.p.lines]
    local n = p.new or 0
    local how, dot = St.Line(e.key, p)
    local c = p.class and type(tc) == "table" and tc[p.class] or nil
    out[#out + 1] = { text = p.name, sub = l and ((l.me and "You: " or "") .. l.x) or "Nothing yet", dots = true, right = n > 0 and "NEW " .. n or l and ago(l.t) or "", ink = n > 0 and "gold" or "dim",
      tint = p.class, pic = c and CIRCLES or LETTER, coords = c, dot = dot, face = Fc.Of(e.key, p), verb = ">",
      tip = p.name .. (p.tag and " (Battle.net)" or p.blue and " (has the phone too)" or "") .. (how and "\n" .. how or ""), act = { word = "read", peek = true, fn = function() M.Open(e.key) end } }
  end
  if #out == 0 then out[1] = { text = M.find and "Nobody by that name yet. Enter = write to them." or "Every whisper you get from now on lands here.", ink = "dim" } end
  return out
end

local function talk(p)
  local out = { { mark = "<", text = "Back", act = { word = "back", peek = true, fn = function() M.Open(nil) end } } }
  local mine = p.blue and "blue" or "green"
  local last, lastMine = 0, nil
  for i, l in ipairs(p.lines) do if l.me then lastMine = i end end
  local offers = M.Offered(p)
  for i, l in ipairs(p.lines) do
    if l.t - last > GAP then out[#out + 1] = { bubble = "time", text = clock(l.t) } end
    last = l.t
    for _, b in ipairs(bubbles(l)) do
      local react = not l.me and p.blue
      out[#out + 1] = { bubble = l.me and mine or "them", text = b.text, link = b.link,
        tip = (react or b.link) and (react and "Press: a heart, a like, a laugh" or "Press: keep it open") .. (b.link and ". Shift: link it" or "") or nil,
        act = (react or b.link) and { peek = true, fn = function()
          if b.link and linked(b) then return end
          if react then M.pick = M.pick ~= l and l or nil return end
          local fn = rawget(_G, "SetItemRef")
          if fn then pcall(fn, b.link, b.full, "LeftButton") end
        end } or nil }
    end
    local re = l.me and l.re or l.my
    if re then out[#out + 1] = { bubble = "note", mine = l.me, text = (l.me and p.name:match("^%S+") .. ": " or "You: ") .. (said(re) or ""), ink = "gold" } end
    for _, o in ipairs(offers[l] or {}) do                  -- (what another app can do with this line)
      out[#out + 1] = { text = o.text, sub = l.did and l.did[o.key] and "You opened it" or o.sub, card = "offer" .. o.key, cardInk = "gold", verb = o.word, tip = o.tip,
        act = o.press and { word = o.word, peek = true, fn = o.press } or nil }
    end
    if i == lastMine and p.blue and l.st then out[#out + 1] = { bubble = "note", mine = true, text = l.st == "r" and "Read" or "Delivered" } end
  end
  if #p.lines == 0 then out[#out + 1] = { bubble = "note", text = "Say hello." } end
  if p.away then out[#out + 1] = { bubble = "note", text = p.away } end
  if p.off then out[#out + 1] = { bubble = "note", mine = true, ink = "warn", text = "Not online. Your words are still in the line." } end
  if p.why then out[#out + 1] = { bubble = "note", mine = true, ink = "warn", text = p.why } end
  if M.typing[M.open] and GetTime() - M.typing[M.open] < M.SHOWN then out[#out + 1] = { bubble = "them", text = ". . ." } end
  return out
end

DP.App.messages = function()
  return {
    name = "Messages",
    art = "Interface\\Icons\\INV_Letter_15",
    badge = function() local n = M.Unread() + M.missed return n > 0 and n or nil end,
    card = {
      tick = true,
      prio = function(out) return R:Enabled("messages") and M.Unread() > 0 and 7 or out and 2 or nil end,
      lines = function()
        local n, e = M.Unread()
        if not e then return { "MESSAGES", "", "Nothing new", "", "ink2" } end
        local l = e.p.lines[#e.p.lines]
        return { "MESSAGES", "", e.p.name, n .. " NEW", "gold", hot = true, list = { { l and l.x or "", "" } } }
      end,
      buttons = function()
        local _, e = M.Unread()
        return { { word = e and "READ" or "OPEN", peek = true, fn = function() if e then M.Open(e.key) end DP.OpenApp("messages") end } }
      end,
    },
    page = {
      tick = true,
      tour = { { text = "Every whisper, by person. Press one to read it and write back. Blue bubbles: they have the phone too.", note = "Green: everybody else. The words are always a normal whisper." } },
      title = function() local p = person() return p and p.name or "Messages" end,
      kicker = function()
        local p = person()
        if p then return p.gm and "GAME MASTER" or St.Line(M.open, p) or p.tag and "Battle.net" or p.blue and "has the phone" or p.class and (p.class:sub(1, 1) .. p.class:sub(2):lower()) or "" end
        local n = M.Unread()
        return n > 0 and n .. " new" or "all read"
      end,
      face = function() local p = person() return p and Fc.Top(M.open, p) end,
      kickInk = function() local p = person() if p and not p.gm then return select(2, St.Line(M.open, p)) end end,
      tel = function()                                       -- (the green telephone beside the name: Tools/Call.lua)
        local p, C = person(), NS.Call
        if not (p and C and C.On()) or p.gm or p.test or C.now then return nil end
        return { fn = function() C.Dial{ name = not p.tag and p.name or nil, tag = p.tag } end, tip = "Call " .. p.name }
      end,
      last = function() return M.open or false end,
      find = function()
        local p = person()
        if not p then
          return { hint = "a name, or words", get = function() return M.find or "" end, set = function(v) M.find = v ~= "" and v or nil end,
            enter = function(v) local hit = M.List(v)[1] if v ~= "" then if hit then M.Open(hit.key) else M.Start(v) end end M.find = nil end }
        end
        local key = M.open
        return { low = true, max = 2 * M.MOST, hint = "write to " .. p.name, get = function() return M.draft[key] or "" end, set = function(v) M.Typing(key, v) end, enter = function(v) M.Typed() M.Send(key, v) end }
      end,
      keys = function()
        local p = person()
        if not p then return {} end
        local out, key = {}, M.open
        if M.pick and p.blue then
          for i, x in ipairs(M.REACT) do local l = M.pick out[i] = { word = x[1], tip = "They see: " .. x[2], peek = true, fn = function() M.React(key, l, x[1]) M.pick = nil end } end
          return out
        end
        for i, q in ipairs(M.Quick(p)) do out[i] = { word = q[1], tip = "Whispers: " .. q[2], fn = function() M.Send(key, q[2]) end } end
        if not p.tag and not p.test and NS.Party and NS.Party.InviteNames then
          out[#out + 1] = { word = "INVITE", tip = "Into your group", fn = function() NS.Party.InviteNames(NS.Party.db or R:DBFor(R:Get("party")), { p.name }, true) end }
        end
        return out
      end,
      rows = function() local p = person() if p then if (p.new or 0) > 0 and M.Watching(M.open) then M.Told(p) end return talk(p) end return M.probe and Fc.Probe() or list() end,
    },
  }
end
