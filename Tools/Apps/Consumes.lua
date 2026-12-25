-- BiSTools / Tools / Apps / Consumes.lua - the consumes tool in the phone (dev/APPS.md), Arn's pick A (15 Dec 2026): ONE LIST,
-- grouped - flask and elixirs, food and extras, the weapon, then what is in your bags. Each row wears the game's ready-check mark:
-- green tick on you, red cross missing, the orange wait under 2 minutes left. A missing one you carry has a USE chip (secure, out of
-- a fight; an oil is put on the weapon by the same press). SPEC walks your class's specs, AUTO goes back to your talents.
local _, NS = ...
local DP, R = NS.DeckPages, NS.Registry
if not (DP and DP.App) then return end

DP.App.consumes = function(tool, db)
  local C, CD = NS.Consumes, NS.ConsumesData
  local ID = "BiSTools:tool-consumes"
  local D = BiSTheme.Deck

  local HEADS = { flask = "FLASK & ELIXIRS", elixir = "FLASK & ELIXIRS", food = "FOOD & EXTRAS", drink = "FOOD & EXTRAS",
    extra = "FOOD & EXTRAS", weapon = "WEAPON", potion = "IN YOUR BAGS", ammo = "IN YOUR BAGS" }
  local function head(row) return row[2] == "bag" and "IN YOUR BAGS" or HEADS[row[1]] or "OTHER" end
  C.Head = head                                            -- (the studio keeps what stands under one heading together)
  local function name(row, s)
    if row.label then return row.label end
    if row.any and s.st ~= "on" and s.st ~= "low" then return row.any end      -- (missing: the elixir, no level)
    local _, n = C.Item(s.item or row[3][1])
    return n or "?"
  end
  local function need(row, s) return C.Need(row, s.item or row[3][1]) end
  local function words(row, s)
    if s.st == "?" then return "?" end
    if row[2] == "bag" then return s.n > 0 and ("x" .. s.n) or "NONE" end
    -- (you carry it, it is not on you: his shot, 22 Dec, "MISSING x26" reads as 26 missing)
    if s.st == "off" then return s.n > 0 and ("IN BAGS " .. s.n) or "MISSING" end
    return C.Left(s.left)
  end
  local function use(row, s)
    if not s.use or C.Fighting() then return nil end
    local id = C.Item(s.use)
    if not id then return nil end
    if row[2] == "weapon" or row[2] == "offhand" then
      return { word = "USE", macro = ("/use item:%d\n/use %d"):format(id, row[2] == "offhand" and 17 or 16) }
    end
    -- food: the chip counts the 10 s of eating to Well Fed (BiSTheme DeckAct.lua; Arn, 21 Dec: "the 10 seconds I need to wait")
    return { word = "USE", item = "item:" .. id, eat = row[2] == "fed" and C.EAT or nil }
  end

  -- AH (22 Dec): a missing or low one you do not carry gets a chip while the auction house is open
  local function ahAct(row, s)
    if not (s.st == "off" or s.st == "low") or C.Fighting() or not (NS.AH and NS.AH.Open()) then return nil end
    return { word = "AH", peek = true, tip = "Look it up at the auction house", fn = function() C.FindAtAH(db(), row) end }
  end

  -- WHERE (22 Dec, Syndicator): a missing or low one you do not carry, in your bank or mail - say where, amber not red
  local function where(row, s, cheap)
    if not ((s.st == "off" or s.st == "low") and s.n == 0) then return nil end
    local w = C.Where(C.Keys(row, cheap))
    if not (w and (w.bank > 0 or w.mail > 0 or w.alts > 0)) then return nil end
    return w, w.bank > 0 and ("IN BANK " .. w.bank) or w.mail > 0 and ("IN MAIL " .. w.mail) or nil
  end
  local function whereTip(w)
    if not w then return "" end
    local t = {}
    if w.bank > 0 then t[#t + 1] = "bank " .. w.bank end
    if w.mail > 0 then t[#t + 1] = "mail " .. w.mail end
    if w.alts > 0 then t[#t + 1] = "alts: " .. w.alts end
    return " Syndicator: " .. table.concat(t, ", ") .. "."
  end
  -- GET (22 Dec): from the bank into your bags, with the counter; shown at the bank, or when Syndicator says the bank or mail has some
  -- (shift = PUT AWAY: Arn, 22 Dec, "a put to put them away in the bank when done maybe a shift click on get")
  local function shift() return IsShiftKeyDown and IsShiftKeyDown() and true or false end
  local function getOrPut() C.GetConsumes(db(), shift()) end
  local function getWord() return C.getting and "STOP" or shift() and "PUT" or "GET" end          -- (held: the key says so at its next paint)
  local PUT = " Shift-click: put your whole list back in the bank."
  local function getRows(out)
    local d = db()
    local bank, mail = C.ShortIn(d)
    if not (C.bankOpen or C.getting or (bank or 0) > 0 or (mail or 0) > 0) then return end
    local _, g = C.GetPick(d)
    out[#out + 1] = { head = true, text = "FROM THE BANK", right = "" }
    out[#out + 1] = { text = C.getting and ((C.getting.put and "PUTTING AWAY... " or "GETTING... ") .. C.getting.moved) or (bank and bank > 0) and ("GET " .. bank .. " FROM BANK") or "GET FROM BANK",
      right = g[1], ink = "gold",
      act = { word = getWord(), peek = true, fn = getOrPut },
      less = { word = "-", fn = function() C.GetStepBy(db(), -1) end }, more = { word = "+", fn = function() C.GetStepBy(db(), 1) end },
      tip = "Click: take what your list is short of from the bank into your bags (the bank open). - / + = how many: one night's, two, or so many each." .. PUT }
    if mail and mail > 0 then out[#out + 1] = { text = mail .. " IN MAIL - OPEN YOUR MAILBOX", right = "", ink = "gold" } end
  end

  local function rows()
    local look, out, last = C.Look(db()), {}, nil
    for i, row in ipairs(look.list or {}) do
      local s = look[i]
      local h = head(row)
      if h ~= last then out[#out + 1] = { head = true, text = h, right = "" } last = h end
      local alts = {}
      for _, k in ipairs(C.Keys(row, look.cheap)) do local _, n = C.Item(k) alts[#alts + 1] = n end
      local w, place = where(row, s, look.cheap)
      local right = words(row, s)
      if place then right = s.st == "low" and (right .. "  " .. place) or place end
      local go = use(row, s)
      local ah = not go and ahAct(row, s) or nil
      out[#out + 1] = {
        pic = C.Painted(row, s) or C.ICON[s.st], mark = s.st == "?" and "?" or nil, state = s.st,   -- (painted: the state is in the words)
        text = name(row, s), right = right, ink = s.stale and "dim" or (place or s.st == "off" and s.n > 0) and "gold" or C.INK[s.st],
        act = go or ah, verb = ah and "AH" or nil,               -- (a plain press shows ">" unless told its word)
        tip = (s.other and "Another enchant is on the weapon (an imbue?): USE puts this over it. " or "")
          .. ((row[2] == "weapon" or row[2] == "offhand") and s.use and "USE = the oil, then the weapon, one press. " or "")
          .. (#alts > 1 and ("Any of: " .. table.concat(alts, ", ") .. ". ") or "") .. "Tonight: " .. need(row, s) .. " (one raid, about 10 wipes)."
          .. (s.stale and " The game hides your buffs in a fight: this is the last look before it." or "") .. whereTip(w),
      }
    end
    getRows(out)
    return out
  end

  return {
    name = "Consumes",
    art = "Interface\\Icons\\INV_Potion_97",       -- the Flask of Distilled Wisdom's own picture (a first-game icon)
    badge = function()
      if not R:Enabled("consumes") or not C.List(db()) then return nil end
      local _, low, off = C.Tally(C.Look(db()))
      return (low + off) > 0 and (low + off) or nil
    end,
    card = {
      tick = true,
      prio = function(out)
        if not R:Enabled("consumes") or not C.List(db()) then return nil end
        local _, low, off = C.Tally(C.Look(db()))
        if C.Due() and (low + off) > 0 then return 6 end
        return out and 2 or nil
      end,
      lines = function()
        local look = C.Look(db())
        local on, low, off = C.Tally(look)
        local list = {}
        for i, row in ipairs(look.list or {}) do
          local s = look[i]
          if #list < 3 and (s.st == "off" or s.st == "low") then list[#list + 1] = { name(row, s), words(row, s) } end
        end
        if off > 0 then return { "CONSUMES", "", off .. " not on you", low > 0 and (low .. " LOW") or "", "warn", hot = true, list = list } end
        if low > 0 then return { "CONSUMES", "", low .. " running low", "", "gold", hot = true, list = list } end
        return { "CONSUMES", "", "All on you", on .. " ON", "good", list = list }
      end,
      buttons = function() return { { word = "OPEN", peek = true, fn = function() D.Open(ID) end } } end,
    },
    page = {
      tick = true,
      tour = { { text = "Your raid consumables for your class and spec: a green tick is on you, a red cross is not, orange is under 2 minutes left.",
        note = "SPEC picks another of your class's lists; AUTO goes back to your talents." } },
      kicker = function()                                  -- (which list, and why this one: said once, here)
        local title = C.Title(db())
        local _, how = C.Spec(db())
        return title and (title .. (how == "picked" and ", your pick" or how == "talents" and ", your talents" or "")) or "no list"
      end,
      tabs = function() return { "TONIGHT" } end,
      boxes = function()
        if not C.List(db()) then return {} end
        local on, low, off, bags = C.Tally(C.Look(db()))
        local none = off - bags
        return { { "ON YOU", on, on > 0 and "good" or "dim" }, { "LOW", low, low > 0 and "gold" or "dim" },
          { "IN BAGS", bags, bags > 0 and "gold" or "dim", tip = "You carry these: USE puts them on" }, { "MISSING", none, none > 0 and "red" or "dim", tip = "Not on you and none in your bags" } }
      end,
      rows = function() return C.List(db()) and rows() or {} end,
      text = function()
        if not C.ClassToken() then return "The game has not said your class yet." end
        if not C.List(db()) then return "No list for your class and spec." end
      end,
      say = function()
        if C.Said() then return C.Said() end
        local look = C.List(db()) and C.Look(db())
        if look and look.fight then return "In a fight: the last look before it" end
      end,
      keys = function()
        local out = {}
        if CD.PICKS[C.ClassToken() or ""] then
          out[1] = { word = "SPEC", tip = "The next of your class's lists", fn = function() C.NextSpec(db()) end }
          local _, how = C.Spec(db())
          if how == "picked" then out[2] = { word = "AUTO", tip = "Back to the spec your talents say", fn = function() C.SetSpec(db(), nil) end } end
        end
        if C.List(db()) and (C.bankOpen or C.getting) then   -- GET (22 Dec): from the bank into your bags
          out[#out + 1] = { word = getWord(), peek = true, fn = getOrPut,
            tip = "Take what your list is short of from the bank into your bags (the counter is on the FROM THE BANK line)." .. PUT }
        end
        if C.List(db()) and #C.Wanted(db()) > 0 then          -- AH (22 Dec): look up what is missing or low
          out[#out + 1] = { word = "AH", peek = true, fn = function() C.FindAtAH(db()) end,
            tip = "Look up what is missing or low at the auction house (open it first). TSM's empty search box takes them all at once; else one a press." }
        end
        return out
      end,
    },
  }
end
