--[[
  BiSTheme / Ask.lua  --  WHAT CAN BE ASKED: ONE REGISTER FOR EVERY ADDON, AND AUTOFILL FROM IT (30 Dec 2026).

  Arn: "lets turn the search bar to anythining we can ask ... build an engine to learn auto and then we put into the other addons" - "also auto fill
  like names and commands". Studied first: 138 typed sentences, 39 answered rightly; some 500 things already carry their own name and words and no
  line could reach them (_wt/tablet/pages/ask-anything.md). So nobody writes sentences here: whoever HAS something hands it in as it describes itself.

    Ask.Sign{ owner = "BiSGamba", order = 40, list = fn -> entries }        -- again = instead of the last. An entry:
        key, name            what it is called; `key` never changes (what was learned hangs on it)
        about                a few words under it; a function: asked when it is shown ("Rivals, it is on")
        also = { "words" }   other names it REALLY has (a command's alias): never a guess at what somebody might say
        takes                nil, "player", "item", "place", "onoff", "choice" (with values = { names }), or any kind handed in
        run = fn(value) -> { text, back = fn }     nil = whoever owns the line answers it (Shell's talk)
        care                 "free" / "press": Enter on the whole line is that press. "ask", or none with a `run`: not from a line.
                             "never" is thrown away here: it cannot be reached by any word
    Ask.Kind("player", { owner =, values = fn -> { { name, sub, on = false (not there now), order } } })      -- several may know the same kind
    Ask.Kind("place", { owner =, find = fn(words) -> the same })                  -- too many to list: asked with the words
    Ask.Fill(typed, max) -> { { text, sub, line, more, at, to, e, value } }       -- `more`: the line wants something behind it; at, to: the letters that fit
    Ask.Read(line) -> entry, value        only a WHOLE name with a whole value behind it: nothing is guessed
    Ask.Do(line) -> nil (nobody's) / { text, back, ink }
    Ask.Took(entry, value, n)             chosen from the list 1, done 2: what you use stands higher; it halves every 14 days
    Ask.store = fn -> table               the host's saved table, for that. Names stay on this computer
    Ask.Old() / Ask.Rest()                something changed / nobody types: thrown away

  ONE ANSWER FOR EVERY ADDON (minor 2; Arn: "saving for one addon saves for all addons"): "keep" = may what happens be written down to be searched, "pull" = may
  the data of other addons be read. Whoever has a saved table lends it, the answer stands in all of them and the newest counts, so nobody is asked twice.
    Ask.Hold("BiSGamba", fn -> saved table, changed = fn(what, yes))              Ask.Said("keep") -> true / false / nil = never asked        Ask.Say("keep", true)

  PICKING ONLY FILLS THE LINE. Nothing runs by itself, nothing is kept while nobody types (Rest); the index is built at the first letter, people are
  read once for KEEP seconds. In a fight there is nothing (the painters ask, and Do refuses).
]]
BiSTheme = BiSTheme or {}
local T = BiSTheme
local MINOR = 2
if (T.ASK_MINOR or 0) >= MINOR then return end
T.ASK_MINOR = MINOR
T.Ask = T.Ask or { by = {}, kinds = {} }
local Q = T.Ask
Q.KEEP, Q.HALF, Q.ENTRIES, Q.PEOPLE, Q.FIRST = 30, 14, 200, 100, "used"      -- s, days, how many are remembered; who stands first ("used" / "near")
local CARE = { free = true, press = true }

local function call(fn, ...)
  if type(fn) ~= "function" then return fn end
  local ok, a, b = pcall(fn, ...)
  if ok then return a, b end
  if geterrorhandler then pcall(geterrorhandler(), a) end
end
local function ask(fn, ...) if type(fn) ~= "function" then return nil end local ok, a = pcall(fn, ...) if ok then return a end end
local function plain(v) if v ~= nil and issecretvalue and issecretvalue(v) then return nil end return v end
local function G(name) return rawget(_G, name) end
local function trim(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end
local function now() return GetTime and GetTime() or 0 end
local function day() return math.floor((G("time") and ask(G("time")) or 0) / 86400) end
function Q.Fight() return ask(G("InCombatLockdown")) == true end

------------------------------------------------------------------------------------------------------------------- who has what --
function Q.Sign(o)
  if type(o) ~= "table" or type(o.owner) ~= "string" or (type(o.list) ~= "function" and type(o.list) ~= "table") then return nil, "owner and list" end
  Q.by[o.owner] = o
  Q.Old()
  return true
end
function Q.Kind(name, o)
  if type(name) ~= "string" or type(o) ~= "table" or type(o.owner) ~= "string" or not (o.values or o.find) then return nil, "name, owner and values" end
  Q.kinds[name] = Q.kinds[name] or {}
  Q.kinds[name][o.owner] = o
  Q.Old()
  return true
end
function Q.Old() Q.index, Q.lists = nil, nil end
Q.Rest = Q.Old

--- Everything there is, once: { e, low, owner, order }. Two of one name get their owner before it, or neither could be told apart in a line.
function Q.Index()
  if Q.index then return Q.index end
  local out, names = {}, {}
  local owners = {}
  for o in pairs(Q.by) do owners[#owners + 1] = o end
  table.sort(owners, function(a, b) local x, y = Q.by[a].order or 50, Q.by[b].order or 50 if x ~= y then return x < y end return a < b end)
  for _, o in ipairs(owners) do
    local list = call(Q.by[o].list)
    for _, e in ipairs(type(list) == "table" and list or {}) do
      local name = type(e) == "table" and type(e.key) == "string" and plain(e.name)
      name = type(name) == "string" and trim(name) or ""
      local twin = names[name:lower()]                       -- (two know the same thing by the same key: the first of them)
      for _, x in ipairs(twin or {}) do if x.e.key == e.key then name = "" end end
      if name ~= "" and e.care ~= "never" then
        local x = { e = e, name = name, low = name:lower(), id = o .. ":" .. e.key, order = #out + 1, of = type(e.of) == "string" and e.of or nil }
        out[#out + 1] = x
        names[x.low] = names[x.low] or {}
        table.insert(names[x.low], x)
      end
    end
  end
  for _, same in pairs(names) do
    if #same > 1 then for _, x in ipairs(same) do if x.of then x.name = x.of .. " " .. x.name:sub(1, 1):lower() .. x.name:sub(2) x.low = x.name:lower() end end end
  end
  Q.index = out
  return out
end

------------------------------------------------------------------------------------------------------------------------- values --
local ONOFF = { { "on" }, { "off" } }
--- What can stand behind an entry, those with `words` in them.
local function values(x, words)
  local kind = x.e.takes
  if kind == "onoff" then return ONOFF end
  if kind == "choice" then
    local out = {}
    for i, v in ipairs(call(x.e.values) or {}) do out[i] = { tostring(v) } end
    return out
  end
  Q.lists = Q.lists or {}
  local kept = Q.lists[kind]
  local out
  if kept and now() - kept.at < Q.KEEP and now() >= kept.at then out = kept
  else
    out = { at = now() }
    local had = {}
    local owners = {}
    for o, k in pairs(Q.kinds[kind] or {}) do if k.values then owners[#owners + 1] = o end end
    table.sort(owners, function(a, b) local p, q = Q.kinds[kind][a].order or 50, Q.kinds[kind][b].order or 50 if p ~= q then return p < q end return a < b end)
    for _, o in ipairs(owners) do
      for _, v in ipairs(call(Q.kinds[kind][o].values) or {}) do
        local name = plain(v[1])
        if type(name) == "string" and name ~= "" and not had[name:lower()] then
          had[name:lower()] = true
          out[#out + 1] = v
        end
      end
    end
    Q.lists[kind] = out
  end
  if words == "" then return out end
  local found
  for _, k in pairs(Q.kinds[kind] or {}) do
    if k.find then
      if not found then found = {} for i, v in ipairs(out) do found[i] = v found[v[1]:lower()] = true end end
      for _, v in ipairs(call(k.find, words) or {}) do
        local name = plain(v[1])
        if type(name) == "string" and name ~= "" and not found[name:lower()] then found[name:lower()] = true found[#found + 1] = v end
      end
    end
  end
  return found or out
end
--- Where these letters begin a word of the name: 1 = the name itself, more = a later word, nil = nowhere (never inside a word).
local function begins(low, words)
  if words == "" then return 1 end
  if low:sub(1, #words) == words then return 1 end
  local from = 1
  while true do
    local at = low:find(words, from, true)
    if not at then return nil end
    if low:sub(at - 1, at - 1):find("[%s%-:]") then return at end
    from = at + 1
  end
end

------------------------------------------------------------------------------------------------------------------------ learned --
local function book()
  local s = type(Q.store) == "function" and call(Q.store)
  if type(s) ~= "table" then Q.own = Q.own or {} s = Q.own end
  s.did, s.who = s.did or {}, s.who or {}
  return s
end
local function score(t, id)
  local u = id and t[id]
  if type(u) ~= "table" then return 0 end
  return (tonumber(u[1]) or 0) * 0.5 ^ (math.max(0, day() - (tonumber(u[2]) or 0)) / Q.HALF)
end
local function add(t, id, n, most)
  local all, least, low = 0, nil, nil
  t[id] = { math.min(99, score(t, id) + n), day() }
  for k in pairs(t) do
    all = all + 1
    local s = k ~= id and score(t, k)
    if s and (not low or s < low) then least, low = k, s end
  end
  if all > most and least then t[least] = nil end
end
function Q.Took(x, value, n)
  local b = book()
  if x and x.id then add(b.did, x.id, n or 1, Q.ENTRIES) end
  if x and value and x.e.takes == "player" then add(b.who, value:lower(), n or 1, Q.PEOPLE) end
end
function Q.Forget() local b = book() b.did, b.who = {}, {} end

------------------------------------------------------------------------------------------------------------ one answer for all --
Q.holds = Q.holds or {}
local function saidIn(o)
  local s = call(o.store)
  if type(s) ~= "table" then return nil end
  if type(s.said) ~= "table" then return {}, s end            -- (looking writes nothing)
  return s.said, s
end
local function newest(what)
  local best
  for _, o in pairs(Q.holds) do
    local said = saidIn(o)
    local x = said and said[what]
    if type(x) == "table" and type(x.on) == "boolean" and (not best or (tonumber(x.at) or 0) > (tonumber(best.at) or 0)) then best = x end
  end
  return best
end
local function put(what, on, at)
  for _, o in pairs(Q.holds) do
    local said, s = saidIn(o)
    if s then
      local x = said[what]
      if type(x) ~= "table" or x.on ~= on or x.at ~= at then said[what] = { on = on, at = at } s.said = said end
    end
  end
end
function Q.Hold(owner, store, changed)
  if type(owner) ~= "string" or type(store) ~= "function" then return nil, "owner and store" end
  Q.holds[owner] = { store = store, changed = changed }
  return true
end
--- What was answered, in whichever addon; one that was not there then gets it written down now.
function Q.Said(what)
  local x = newest(what)
  if not x then return nil end
  put(what, x.on, x.at)
  return x.on
end
function Q.Say(what, on)
  local at, was = tonumber(ask(G("GetServerTime")) or ask(G("time"))) or 0, newest(what)
  if was then at = math.max(at, (tonumber(was.at) or 0) + 1) end
  put(what, on and true or false, at)
  for _, o in pairs(Q.holds) do if o.changed then call(o.changed, what, on and true or false) end end
end

------------------------------------------------------------------------------------------------------------------------ autofill --
--- The values behind an entry, the best first: there now before away, then what begins so, then whom you use most (or who is closest), then as handed in.
local function sorted(x, words, max)
  local b, out = book(), {}
  for i, v in ipairs(values(x, words)) do
    local name = v[1]
    local at = begins(name:lower(), words)
    if at and name:lower() ~= words then
      out[#out + 1] = { v = v, at = at, s = x.e.takes == "player" and Q.FIRST == "used" and score(b.who, name:lower()) or 0, i = i, o = v.order or 50 }
    end
  end
  table.sort(out, function(p, q)
    if (p.v.on == false) ~= (q.v.on == false) then return q.v.on == false end
    if (p.at == 1) ~= (q.at == 1) then return p.at == 1 end
    if p.s ~= q.s then return p.s > q.s end
    if p.o ~= q.o then return p.o < q.o end
    return p.i < q.i
  end)
  for i = #out, max + 1, -1 do out[i] = nil end
  return out
end
local function about(x) local s = call(x.e.about) return type(plain(s)) == "string" and s or nil end
local function whole(x, value) return x.name .. " " .. value end

function Q.Fill(typed, max)
  typed = tostring(typed or ""):gsub("^%s+", "")
  max = max or 6
  local low, out = typed:lower():gsub("%s+", " "), {}
  if not low:find("%S") or Q.Fight() then return out end
  local index, b = Q.Index(), book()
  -- (a) the line begins with what wants something behind it: that
  local head
  for _, x in ipairs(index) do
    if x.e.takes and #low > #x.low and low:sub(1, #x.low + 1) == x.low .. " " and (not head or #x.low > #head.low) then head = x end
  end
  if head then
    local words = trim(low:sub(#head.low + 2))
    for _, p in ipairs(sorted(head, words, max)) do
      out[#out + 1] = { text = p.v[1], sub = p.v.sub, line = whole(head, p.v[1]), at = p.at, to = p.at + #words - 1, x = head, value = p.v[1], away = p.v.on == false or nil }
    end
  end
  -- (b) what is called so
  local words, list = trim(low), {}
  for _, x in ipairs(index) do
    local at = begins(x.low, words)
    local by
    if not at then for _, a in ipairs(x.e.also or {}) do if a:lower():sub(1, #words) == words then at, by = 2, a break end end end
    if at and not (x.low == words and (not x.e.takes or head == x)) then list[#list + 1] = { x = x, at = at, by = by, s = score(b.did, x.id) } end
  end
  table.sort(list, function(p, q)
    if (p.at == 1) ~= (q.at == 1) then return p.at == 1 end
    if p.s ~= q.s then return p.s > q.s end
    return p.x.order < q.x.order
  end)
  for _, p in ipairs(list) do
    if #out >= max then break end
    local x = p.x
    out[#out + 1] = { text = x.name, sub = about(x), line = x.name .. (x.e.takes and " " or ""), more = x.e.takes and true or nil, at = not p.by and p.at or nil, to = not p.by and p.at + #words - 1 or nil, x = x }
  end
  -- (c) a name first: what can be done with them
  if #words >= 2 and not head and #out < max then
    local can = {}
    for _, x in ipairs(index) do if x.e.takes == "player" then can[#can + 1] = { x = x, s = score(b.did, x.id) } end end
    table.sort(can, function(p, q) if p.s ~= q.s then return p.s > q.s end return p.x.order < q.x.order end)
    for _, p in ipairs(can[1] and sorted(can[1].x, words, 2) or {}) do
      if p.v.on ~= false then
        for i = 1, math.min(2, #can) do
          local x = can[i].x
          local at = #x.name + 1 + p.at
          if #out < max then out[#out + 1] = { text = whole(x, p.v[1]), sub = p.v.sub, line = whole(x, p.v[1]), at = at, to = at + #words - 1, x = x, value = p.v[1] } end
        end
      end
    end
  end
  return out
end

---------------------------------------------------------------------------------------------------------------- the whole line --
function Q.Read(line)
  local low = trim(line):lower():gsub("%s+", " ")
  if low == "" then return nil end
  local best, rest
  for _, x in ipairs(Q.Index()) do
    if low == x.low then
      if not x.e.takes then return x end
      best, rest = best or x, rest or ""
    elseif x.e.takes and low:sub(1, #x.low + 1) == x.low .. " " and (not best or rest == "" or #x.low > #best.low) then best, rest = x, low:sub(#x.low + 2) end
  end
  if not best or rest == "" then return nil, nil, best end
  for _, v in ipairs(values(best, rest)) do if v[1]:lower() == rest then return best, v[1] end end
  if best.e.any then return best, rest end                   -- (anything may stand there: Nav looks for it itself)
  return nil, nil, best
end
--- Your Enter on a whole line. nil = not one of these (or its owner answers itself).
function Q.Do(line)
  local x, value = Q.Read(line)
  if not x then return nil end
  if type(x.e.run) ~= "function" or not CARE[x.e.care or ""] then Q.Took(x, value, 2) return nil end
  if Q.Fight() then return { text = "Not in a fight.", ink = "warn" } end
  local got = call(x.e.run, value)
  if got == nil then return { text = x.name .. " did not answer.", ink = "warn" } end
  Q.Took(x, value, 2)
  Q.Old()                                                    -- (a switch says something else now)
  return type(got) == "table" and got or { text = type(got) == "string" and got or "Done." }
end

--------------------------------------------------------------------------------------------------- people: what every addon may read --
--- Who you point at, your group, your friends, your guild. Names the game hides are left out. (Linked phones, messages: BiS>OS hands them in, before these.)
function Q.Near()
  local out = {}
  local me = plain(ask(G("UnitName"), "player"))
  local name = G("GetUnitName") or G("UnitName")
  local function put(n, sub, on, order)
    n = plain(n)
    if type(n) ~= "string" or n == "" or n == me then return end
    out[#out + 1] = { (n:gsub("%-.*$", "")), sub = sub .. (on == false and ", not online" or ""), on = on, order = order }
  end
  if plain(ask(G("UnitIsPlayer"), "target")) == true then put(ask(name, "target", false), "your target", nil, 10) end
  local raid = plain(ask(G("IsInRaid"))) == true
  local n = tonumber(plain(ask(G("GetNumGroupMembers")))) or 0
  for i = 1, raid and n or n - 1 do
    local u = (raid and "raid" or "party") .. i
    local on                                                 -- (nil = nobody says; never "x and nil or false": that is always false)
    if plain(ask(G("UnitIsConnected"), u)) == false then on = false end
    put(ask(name, u, false), "your group", on, 20)
  end
  local F = G("C_FriendList")
  for i = 1, F and tonumber(plain(ask(F.GetNumFriends))) or 0 do
    local x = ask(F.GetFriendInfoByIndex, i)
    if type(x) == "table" then put(x.name, "your friend", plain(x.connected) and true or false, 30) end
  end
  for i = 1, tonumber(plain(ask(G("GetNumGuildMembers")))) or 0 do
    local ok, who, _, _, _, _, _, _, _, on = pcall(G("GetGuildRosterInfo"), i)
    if ok then put(who, "your guild", plain(on) and true or false, 40) end
  end
  return out
end
Q.Kind("player", { owner = "BiSTheme", order = 50, values = Q.Near })
--- What is in your bags, by name.
function Q.Bags()
  local out, had, C, I = {}, {}, G("C_Container"), G("C_Item")
  if not C or not I then return out end
  for bag = 0, 5 do
    for s = 1, tonumber(plain(ask(C.GetContainerNumSlots, bag))) or 0 do
      local x = ask(C.GetContainerItemInfo, bag, s)
      local id = type(x) == "table" and plain(x.itemID)
      if id and not had[id] then
        had[id] = true
        local n = plain(ask(I.GetItemNameByID, id))
        if type(n) == "string" then out[#out + 1] = { n, sub = (plain(ask(I.GetItemCount, id)) or 1) .. " in your bags", id = id, order = 20 } end
      end
    end
  end
  return out
end
Q.Kind("item", { owner = "BiSTheme", order = 50, values = Q.Bags })
