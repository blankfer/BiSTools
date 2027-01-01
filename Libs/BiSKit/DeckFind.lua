--[[
  BiSTheme / DeckFind.lua  --  THE SEARCH LINE OFFERS WHAT YOU MAY MEAN (30 Dec 2026).

  Arn: "lets turn the search bar to anythining we can ask" - "also auto fill like names and commands"; picked on the sketch
  (https://claude.ai/artifact/WKhXs1Rb22mESGx73ymY9b): icons, then the list; grey letters that finish the word; who you use most first. What he turned
  down stays a choice (Settings > Search line). What there is to offer: Ask.lua, handed in by whoever has it. This file hands in what the phone knows
  of itself (every settings page, every switch and choice on them, the pages inside the apps, invite) and draws the offers on home:
    D.FindHome(m, found, brain) -> true = the page's rows / keys are set       D.FindBest() -> the line Tab writes
    D.FindTake(i, go)   a press on an offer (go): whole = DONE AT ONCE ("i click the box ... then i have to click enter", Arn 31 Dec), half a line = written
                        and it waits for the rest; Tab only writes             D.FindClose()  home again, by itself after F.SHOWN s
                                                                                D.FindMove(by)  the arrows        D.FindDo(words)  Enter on a whole line
  LEAN: nothing while nobody types; one look at the register a letter; thrown away when the line is empty (D.FindRest).
]]
BiSTheme = BiSTheme or {}
local T = BiSTheme
local D, Q = T.Deck, T.Ask
if not D or not T.DECK_READY or not Q then return end
local MINOR = 4
if (T.DECKFIND_MINOR or 0) >= MINOR then return end
T.DECKFIND_MINOR = MINOR

D.FIND = { rows = 5, list = 7, keys = 6, icons = 4 }         -- how many of each at most
local F = D.FIND
F.SHOWN, F.UNDO = 2, 6                                      -- s an answer stands before home comes back; with an UNDO on it
F.LOOKS = { { "both", "Icons, list", "Apps as icons, everything else in a list under them." }, { "list", "One list", "Apps, commands and names in one list." },
  { "keys", "Small keys", "Short keys under the line, your home stays where it is." }, { "apps", "Apps only", "It finds apps and nothing else." } }
F.FIRST = { { "used", "Who you use most" }, { "near", "Who is closest" } }

local function trim(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end
--- What was picked for it: { look, ghost = false, first }.
function D.FindHow() local s = D.Store() s.find = type(s.find) == "table" and s.find or {} return s.find end
Q.store = function() local s = D.Store() s.used = type(s.used) == "table" and s.used or {} return s.used end

---------------------------------------------------------------------------------------------------------------- the phone's own --
local function pages() return D.HasSettings() and D.SettingsList() or {} end
local function rowsOf(e) return e.rows and e.id ~= "set:reset" and D.Call(D.SetDef(e.id, e.name), "rows", e.rows) or {} end
--- That row as it is now: its page is asked again, so an old answer is never pressed.
local function rowNow(id, text)
  D.setList = nil
  for _, e in ipairs(pages()) do
    if e.id == id then for _, r in ipairs(rowsOf(e)) do if type(r) == "table" and r.text == text then return r end end end
  end
end
local function where(id) return function()                   -- (its page in the settings, on the phone)
  if D.fight then return { text = "Not in a fight.", ink = "warn" } end
  if not (D.frame and D.frame:IsShown()) then D.Show() end
  D.appFind = nil D.page, D.setApp = id, nil D.Dirty(true)
  return { text = "", gone = true }
end end
local function press(r, to)
  if not r or not r.act or D.IsSecure(r.act) or type(r.act.fn) ~= "function" then return false end
  if (r.sw and true or false) ~= to then r.act.fn() end
  return true
end
local function toolNow(name)
  D.setList = nil
  for _, e in ipairs(pages()) do if e.on and e.set and e.name:lower() == name:lower() then return e end end
end
local function turn(to) return function(name)
  local e = toolNow(name)
  if not e then return nil end
  e.set(to)
  return { text = e.name .. " is " .. (to and "on" or "off") .. ".", back = function() local x = toolNow(name) if x then x.set(not to) end end }
end end
function D.FindOwn()
  local out = {}
  local function put(e) out[#out + 1] = e end
  put{ key = "invite", name = "Invite", about = "somebody into your group", takes = "player", care = "press", run = function(who)
    local P = rawget(_G, "C_PartyInfo")
    local fn = P and P.InviteUnit or rawget(_G, "InviteUnit")
    if not fn or not pcall(fn, who) then return nil end
    return { text = "Asked " .. who .. " into your group." }
  end }
  put{ key = "turn off", name = "Turn off", about = "a tool", takes = "toolon", care = "press", run = turn(false) }
  put{ key = "turn on", name = "Turn on", about = "a tool", takes = "tooloff", care = "press", run = turn(true) }
  for _, x in ipairs(D.Icons()) do                           -- (the pages inside an app)
    local d = x[1]
    local p = x[2] == "on" and not d.hidden and not d.family and type(d.page) == "table" and d.page
    local tabs = p and p.tabs and D.Call(d, "tabs", p.tabs)
    if type(tabs) == "table" and #tabs > 1 then
      for i, t in ipairs(tabs) do
        local word = trim(tostring(t):gsub("%s*%d+$", "")):lower()
        if word ~= "" and word ~= "settings" and word ~= tostring(d.name or d.key):lower() then      -- (those two have their own word already)
          put{ key = "tab:" .. d.id .. ":" .. i, name = (d.name or d.key) .. " " .. word, about = "a page of " .. (d.name or d.key), care = "free", run = function()
            if not D.Open(d.id) then return nil end
            d.tab = i
            return { text = "", gone = true }
          end }
        end
      end
    end
  end
  -- the phone's own: what stands on "The phone" as sliders and switches (a sentence finds them)
  put{ key = "size", name = "Phone size", quiet = true, care = "free", amount = true, where = "Settings", tip = "How big the phone is, and everything on it.", words = "bigger smaller scale large window read", go = where("switches"),
    now = function() return math.floor((D.Store().scale or 1) * 100 + 0.5) .. "%" end, by = function(n) D.SetScale((D.Store().scale or 1) + n * D.SCALES.step) end }
  put{ key = "height", name = "Phone height", quiet = true, care = "free", amount = true, where = "Settings", tip = "Taller or shorter, the words stay as they are.", words = "taller shorter longer", go = where("switches"),
    now = function() return D.H and tostring(math.floor(D.H)) or nil end, by = function(n) if D.H then D.Size(D.W, D.H + n * 20) D.Save() end end }
  if D.WallNow and D.WallNow() then
    put{ key = "wall", name = "Wallpaper and lock screen", quiet = true, care = "free", where = "Look", tip = "Two quick clicks on the bar at the foot lock the phone. Hold right-click there: all the pictures.", words = "background picture locked", go = where("set:look") }
  end
  for _, g in ipairs(D.SwitchGroups()) do
    for _, s in ipairs(g[2]) do
      if not s.theme then
        local function isOn() local st = D.Store() if s.easy then return type(st.easy) == "table" and st.easy[s[1]] == true end return st.sw[s[1]] ~= false end
        put{ key = "own:" .. s[1], name = s[2], page = g[1], quiet = true, takes = "onoff", care = "press", where = "Settings", go = where("switches"), sw = isOn, now = function() return isOn() and "on" or "off" end, run = function(v)
          local st = D.Store()
          if s.easy then st.easy = type(st.easy) == "table" and st.easy or {} st.easy[s[1]] = v == "on" or nil
          elseif v == "on" then st.sw[s[1]] = nil else st.sw[s[1]] = false end
          D.Save() D.Dirty(true)
          return { text = s[2] .. ": " .. v .. "." }
        end }
      end
    end
  end
  for _, x in ipairs(D.Icons()) do                           -- (the apps themselves: the line finds them by their letters, a sentence by what they say they do)
    local d = x[1]
    if not d.hidden then
      put{ key = "app:" .. d.id, name = d.name or d.key, tip = type(d.about) == "string" and d.about or nil, quiet = true, care = "free", where = "an app", go = function()
        if D.fight or not D.Open(d.id) then return nil end
        return { text = "", gone = true }
      end }
    end
  end
  for _, e in ipairs(pages()) do
    local id, of = e.id, e.name
    put{ key = "page:" .. id, name = of .. " settings", about = type(e.about) == "string" and e.about or nil, care = "free", where = "Settings", go = where(id), run = function()
      if id == "switches" or id:sub(1, 4) == "set:" then D.appFind = nil D.page, D.setApp = id, nil D.Dirty(true) return { text = "", gone = true } end
    end }
    for _, r in ipairs(rowsOf(e)) do
      local text = type(r) == "table" and not r.head and type(r.text) == "string" and r.text or nil
      if text and r.sw ~= nil and r.ask ~= false and r.act and not D.IsSecure(r.act) then
        put{ key = "sw:" .. id .. ":" .. text, name = text, of = of, about = of .. ", now " .. (r.sw and "on" or "off"), takes = "onoff", care = "press", tip = { tostring(r.sub or ""), type(r.tip) == "string" and r.tip or "" }, where = of, go = where(id),
          sw = function() local x = rowNow(id, text) return x and x.sw and true or false end, now = function() local x = rowNow(id, text) return x and (x.sw and "on" or "off") or nil end, run = function(v)
          local to = v == "on"
          if not press(rowNow(id, text), to) then return nil end
          return { text = text .. ": " .. v .. ".", back = function() press(rowNow(id, text), not to) end }
        end }
      elseif text and r.ask ~= false and type(r.seg) == "table" and type(r.seg.values) == "table" and type(r.seg.pick) == "function" then
        local now = r.seg.at and r.seg.values[r.seg.at]
        put{ key = "seg:" .. id .. ":" .. text, name = text, of = of, about = of .. (now and ", now " .. tostring(now) or ""), takes = "choice", values = r.seg.values, care = "press", tip = { tostring(r.sub or ""), type(r.tip) == "string" and r.tip or "" }, where = of, go = where(id),
          now = function() local x = rowNow(id, text) local v = x and x.seg and x.seg.at and x.seg.values[x.seg.at] return v and tostring(v) or nil end, run = function(v)
          local x = rowNow(id, text)
          if not x or not x.seg then return nil end
          local was = x.seg.at
          for i, name in ipairs(x.seg.values) do
            if tostring(name) == v then
              x.seg.pick(i)
              return { text = text .. ": " .. v .. ".", back = was and function() local y = rowNow(id, text) if y and y.seg then y.seg.pick(was) end end or nil }
            end
          end
        end }
      elseif text and (r.less or r.more or r.ask == false) then      -- (a number, or `ask = false`: what throws something away or takes this line with it. Its page, where you press it)
        put{ key = "num:" .. id .. ":" .. text, name = text, of = of, about = "a setting of " .. of, care = "free", tip = { tostring(r.sub or ""), type(r.tip) == "string" and r.tip or "" }, where = of, amount = r.less and true or nil, go = where(id), run = where(id) }
      end
    end
  end
  return out
end
Q.Sign{ owner = "BiSDeck", order = 60, title = "the phone", called = "phone", root = "BiSDeck", go = where("switches"), list = D.FindOwn }
local function tools(on) return function()
  local out = {}
  for _, e in ipairs(pages()) do
    if e.on and e.set and (D.Call(D.SetDef(e.id, e.name), "on", e.on) and true or false) == on then out[#out + 1] = { e.name, sub = type(e.about) == "string" and e.about or nil } end
  end
  return out
end end
Q.Kind("toolon", { owner = "BiSDeck", values = tools(true) })
Q.Kind("tooloff", { owner = "BiSDeck", values = tools(false) })

------------------------------------------------------------------------------------------------------------------------ the line --
function D.FindRest() D.findMemo, D.findAt, D.findSaid = nil, nil, nil Q.Rest() end
--- The offers for what stands in the line, asked once a letter.
local function offers(words, most)
  local m = D.findMemo
  if not m or m.words ~= words or m.most ~= most then
    Q.FIRST = D.FindHow().first == "near" and "near" or "used"
    m = { words = words, most = most, list = Q.Fill(words, most) }
    D.findMemo, D.findAt = m, nil
  end
  return m.list
end
--- A sentence: the settings and things it can mean, each with its key (Ask.lua, Q.Answer). Kept as long as the line stands.
local function meant(words)
  local m = D.findMemo
  if not m or m.words ~= words or not trim(words):find("%s") then return nil end
  if m.ans == nil then m.ans = Q.Answer(words) or false end
  return m.ans or nil
end
local function answered(rows, words)
  local a = meant(words)
  for _, r in ipairs(a and a.rows or {}) do
    local function key(k) return k and { word = k.word, peek = true, fn = function() local got = k.fn() if type(got) == "table" and got.gone then D.appFind = nil end D.Dirty(true) end } or nil end
    -- (a number has - and +, a switch is the switch, anything else ONE key that says what it does: with two, only SHOW was seen)
    rows[#rows + 1] = { text = r.text, sub = r.sub, right = r.right, tip = r.tip, flush = true, sw = r.sw, less = key(r.less), more = key(r.more), verb = r.act and r.sw == nil and r.act.word or nil, act = key(r.act) }
  end
  return a ~= nil
end
local function called(d, low) return tostring(d.name or d.key):lower():find(low, 1, true) end
--- Home while something is typed. `found` = the apps D.Find has, `brain` / `bd` = who may be asked what is nothing here.
function D.FindHome(m, found, brain, bd)
  local words = D.appFind or ""
  local low, look = trim(words):lower(), D.FindHow().look or "both"
  local said = D.findSaid
  if said and said.words ~= words then said, D.findSaid = nil, nil end
  if said then
    m.rows = { { text = said.text, sub = said.sub, tint = said.ink, flush = true, verb = said.back and not D.fight and "UNDO" or nil,
      act = said.back and not D.fight and { word = "UNDO", peek = true, fn = function() local b = said.back D.findSaid = nil D.Call(D.homeDef, "undo", b) D.FindWrite("") end } or nil } }
    m.apps = {}
    return true
  end
  if look == "apps" or D.fight then return false end
  local list = offers(words, look == "both" and F.rows or look == "keys" and F.keys or F.list)
  local apps = {}
  for _, d in ipairs(found) do if called(d, low) then apps[#apps + 1] = d end end
  F.apps, m.offers = apps, list
  if #list == 0 then
    local rows = {}
    if answered(rows, words) then
      if brain then rows[#rows + 1] = { text = "Ask \"" .. trim(words) .. "\"", sub = brain.by, flush = true, act = { peek = true, fn = function() D.AskBrain(words) end } } end
      m.rows, m.apps = rows, {}
      return true
    end
    if #found == 0 and not brain then m.rows, m.apps = { { text = "Nothing is called that.", tint = "dim", flush = true } }, {} return true end
    return false
  end
  local tab = select(2, D.FindBest())
  local rows = {}
  if look == "list" then
    for i, d in ipairs(apps) do if i <= 3 then rows[i] = { text = d.name or d.key, sub = "app", flush = true, act = { peek = true, fn = function() D.trail = {} D.Open(d.id) end } } end end
  end
  for i, x in ipairs(list) do
    if #rows < (look == "list" and F.list or 99) then
      rows[#rows + 1] = { text = x.text, sub = x.sub, tint = x.away and "dim" or nil, flush = true, lit = D.findAt == i or nil, right = tab == i and "Tab" or nil, tip = D.FindWhole(x) and "One press does it. Tab only writes it into the line." or "Writes it into the line.",
        act = { peek = true, fn = function() D.FindTake(i, true) end } }
    end
  end
  if look == "keys" then
    m.keys = {}
    for i, x in ipairs(list) do m.keys[i] = { word = x.text, tip = x.sub, peek = true, fn = function() D.FindTake(i, true) end } end
    m.apps = #apps > 0 and apps or m.apps
    if brain then m.apps[#m.apps + 1] = bd end
    return true
  end
  if brain then rows[#rows + 1] = { text = "Ask \"" .. trim(words) .. "\"", sub = brain.by, flush = true, act = { peek = true, fn = function() D.AskBrain(words) end } } end
  m.rows, m.apps = rows, {}
  if look == "both" then for i = 1, math.min(F.icons, #apps) do m.apps[i] = apps[i] end end
  return true
end
--- What the grey letters finish and Tab writes: the offer you stand on, else an app that begins so, else the first offer. -> line, which offer.
function D.FindBest()
  local memo = D.findMemo
  local words = D.appFind or ""
  if not memo or memo.words ~= words or words == "" then return nil end
  local low = words:lower()
  if D.findAt and memo.list[D.findAt] then return memo.list[D.findAt].line, D.findAt end
  for _, d in ipairs(F.apps or {}) do
    local name = tostring(d.name or d.key)
    if #name > #words and name:lower():sub(1, #low) == low then return name end
  end
  local x = memo.list[1]
  if x and x.line:lower() ~= low then return x.line, 1 end
end
--- The grey letters behind what is typed, nil = none.
function D.FindGhost()
  if D.FindHow().ghost == false or D.fight or D.findSaid then return nil end
  local line, words = D.FindBest(), D.appFind or ""
  if line and #line > #words and line:lower():sub(1, #words) == words:lower() then return line:sub(#words + 1) end
end
local function box() return D.mainSurf.frame and D.mainSurf.frame.find or D.frame and D.frame.find end
function D.FindWrite(line)
  D.appFind, D.appSkip, D.findAt = line ~= "" and line or nil, nil, nil
  local e = box()
  if e then
    e.quiet = true
    e:SetText(line)
    e.quiet = nil
    if not D.fight then e:SetFocus() end
    if e.SetCursorPosition then e:SetCursorPosition(#line) end
  end
  D.Dirty(true)
end
--- Is this offer all there is to say? A name or a thing stands behind it, or it only opens a page. A bare command is written first
--- (it may send something), and so is any entry that says `written = true` (a terminal's commands: some of them forget things).
function D.FindWhole(x) return not x.x.e.written and x.value ~= nil or not x.more and x.x.e.care == "free" end
function D.FindTake(i, go)
  local x = D.findMemo and D.findMemo.list[i]
  if not x then return false end
  Q.Took(x.x, x.value, 1)
  D.FindWrite(x.line)
  if go and D.FindWhole(x) then
    local e = box()
    if e then e:ClearFocus() end
    D.FindEnter()
  end
  return true
end
--- Said and done: the line is empty and home is whole again.
function D.FindClose()
  D.findSaid, D.appFind, D.appSkip = nil, nil, nil
  local e = box()
  if e then
    e:ClearFocus()
    e.quiet = true
    e:SetText("")
    e.quiet = nil
  end
  D.Dirty(true)
end
--- Tab.
function D.FindTab()
  local line, i = D.FindBest()
  if i then return D.FindTake(i) end
  if line then D.FindWrite(line) return true end
  return false
end
--- The arrows: which offer you stand on. false = there are none.
function D.FindMove(by)
  local n = D.findMemo and D.findMemo.words == (D.appFind or "") and #D.findMemo.list or 0
  if n == 0 then return false end
  if D.findAt then D.findAt = (D.findAt - 1 + by) % n + 1 else D.findAt = by > 0 and 1 or n end
  D.Dirty(true)
  return true
end
--- Enter. true = it was for the offer you stand on, or for a whole line that somebody here knows how to do.
function D.FindEnterPick() return D.findAt and D.FindTake(D.findAt, true) or false end
function D.FindDo(words)
  if D.FindHow().look == "apps" then return false end
  local low = trim(words):lower()
  for _, x in ipairs(D.Icons()) do if tostring(x[1].name or x[1].key):lower() == low then return false end end      -- (an app is called just that)
  local got = Q.Do(words)
  if not got then return false end
  if got.gone then D.appFind = nil D.Dirty(true) return true end
  local said = { words = D.appFind or "", text = got.text, sub = got.sub, ink = got.ink, back = got.back }
  D.findSaid = said
  if got.ink ~= "warn" and C_Timer and C_Timer.After then      -- (what did not work stays; a letter typed or an UNDO pressed before: this one is gone)
    C_Timer.After(got.back and F.UNDO or F.SHOWN, function() if D.findSaid == said and D.appFind == said.words then D.FindClose() end end)
  end
  D.Dirty(true)
  return true
end

--------------------------------------------------------------------------------------------------------------------- its settings --
function D.FindRows()
  local how = D.FindHow()
  local function seg(text, list, key)
    local names, at, about = {}, 1, nil
    for i, x in ipairs(list) do names[i] = x[2] if x[1] == how[key] then at = i end end
    about = list[at][3]
    return { text = text, sub = about, flush = true, card = text, seg = { values = names, at = at, pick = function(i) how[key] = i > 1 and list[i][1] or nil D.findMemo = nil D.Dirty(true) end } }
  end
  local ghost = how.ghost ~= false
  return { seg("While you type", F.LOOKS, "look"),
    { text = "Grey letters", sub = "They finish the word, Tab writes it", sw = ghost, right = ghost and "ON" or "OFF", flush = true, card = "ghost", act = { word = "switch", peek = true, fn = function() if ghost then how.ghost = false else how.ghost = nil end D.Dirty(true) end } },
    seg("Names", F.FIRST, "first"),
    { text = "What it learned", sub = "Whom and what you use most", flush = true, card = "learned", tip = "Kept on this computer only.", verb = "FORGET", act = { word = "FORGET", peek = true, fn = function() Q.Forget() D.Dirty(true) end } } }
end
