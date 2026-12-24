-- BiSTools / Tools / Apps / Mail.lua - the mailbox in the phone (dev/APPS.md; 23 Dec 2026): what the auction house sent, a line a kind with its TAKE;
-- letters to read; mail that wants gold (never taken here); far from a box the last look, and your other characters. The work is Mail.lua's.
local _, NS = ...
local DP = NS.DeckPages
if not (DP and DP.App) then return end

DP.App.mail = function()
  local ML = NS.Mail
  local PIC = "Interface\\Icons\\"
  local PICS = { sold = "INV_Misc_Coin_01", outbid = "INV_Misc_Coin_03", won = "INV_Box_02", expired = "INV_Misc_PocketWatch_01", cancelled = "INV_Crate_02", way = "INV_Misc_Coin_17", letter = "INV_Letter_15", cod = "INV_Misc_Coin_05", gm = "INV_Letter_09" }
  local function m(c) return ML.Money(c) end
  local function things(n) return n .. (n == 1 and " item" or " items") end
  local function ago(at)
    local s = math.max(0, (GetServerTime and GetServerTime() or 0) - (at or 0))
    if s < 3600 then return math.max(1, math.floor(s / 60)) .. " min ago" end
    if s < 86400 then return math.floor(s / 3600) .. " h ago" end
    return math.floor(s / 86400) .. " d ago"
  end
  local function names(s)
    if #s.names == 0 then return nil end
    return s.names[1] .. (s.names[2] and ", " .. s.names[2] or "") .. (#s.names > 2 and " +" .. #s.names - 2 or "")
  end
  local function takes()                                     -- (what TAKE ALL would take: mails, gold, items)
    local n, gold, items = 0, 0, 0
    for _, k in ipairs(ML.KINDS) do local s = k.take and ML.sum and ML.sum[k[1]] if s then n, gold, items = n + s.n, gold + s.gold, items + s.items end end
    return n, gold, items
  end
  local function warn(k)                                     -- "2 are deleted in 2 days", or nil
    local lost, back, first = ML.Ends(k)
    if lost > 0 then return lost .. (lost == 1 and " is" or " are") .. " deleted " .. ML.Days(first) end
    if back > 0 then return back .. (back == 1 and " goes" or " go") .. " back " .. ML.Days(first) end
  end
  local function letter()
    local l = ML.letter
    local mail, text = ML.Letter()
    local out = { { mark = "<", text = "Back", act = { word = "back", peek = true, fn = function() ML.Open(nil) end } } }
    out[2] = { bubble = "them", text = text or (mail and mail.read == nil and "..." or "No words in it.") }
    if mail and (mail.gold > 0 or mail.items > 0) then
      out[#out + 1] = { text = (mail.gold > 0 and m(mail.gold) or "") .. (mail.gold > 0 and mail.items > 0 and " and " or "") .. (mail.items > 0 and things(mail.items) or ""), sub = "in the letter", card = "in", cardInk = "gold",
        act = { word = "TAKE", peek = true, chip = true, fn = function() ML.Take(nil, l.from .. "\1" .. l.subject) end } }
    end
    if ML.said then out[#out + 1] = { text = ML.said, ink = "good", card = "in", flush = true } end
    return out
  end
  local function people()
    local out = { { mark = "<", text = "Back", act = { word = "back", peek = true, fn = function() ML.people = nil end } }, { head = true, text = "Write to", card = "who" } }
    for _, p in ipairs(ML.People()) do
      out[#out + 1] = { text = p.name, sub = p.own and "your character" or "wrote to you", card = "who", act = { word = "WRITE", peek = true, fn = function() ML.Write(p.name) end }, verb = ">" }
    end
    if #out == 2 then out[3] = { text = "Nobody yet: your other characters stand here once they opened a mailbox", ink = "dim", card = "who", flush = true } end
    return out
  end
  local function box(out)
    if ML.said then out[#out + 1] = { text = ML.said, ink = "good", card = "said", flush = true } end
    if ML.to then out[#out + 1] = { text = "To " .. ML.to, sub = "Now open Send Mail in the game's window", ink = "gold", card = "to", act = { word = "X", peek = true, chip = true, fn = function() ML.to = nil end } } end
    if not ML.list then out[#out + 1] = { text = "The box is coming in...", ink = "dim" } return end
    local any
    for _, k in ipairs(ML.KINDS) do
      local s = ML.sum[k[1]]
      if s and k[1] ~= "letter" and k[1] ~= "cod" then
        if not any then any = true out[#out + 1] = { head = true, text = "From the auction house", card = "ah", cardInk = takes() > 0 and "gold" or nil } end
        local gold = k[1] == "way" and s.coming or s.gold
        out[#out + 1] = { text = k[2] .. "  " .. s.n, sub = k[1] == "way" and "the gold comes" .. (s.eta and " at " .. s.eta or " soon") or names(s) or s.items > 0 and things(s.items) or nil,
          right = gold > 0 and "+" .. m(gold) or s.items > 0 and things(s.items) or nil, ink = gold > 0 and k[1] ~= "way" and "good" or nil, pic = PIC .. PICS[k[1]], card = "ah",
          tip = k[1] == "gm" and "Open it in the game's own window" or nil,
          act = k.take and (s.gold > 0 or s.items > 0) and { word = "TAKE", peek = true, chip = true, tip = "Only these, one after the other", fn = function() ML.Take({ [k[1]] = true }) end } or nil }
      end
    end
    local head
    for _, x in ipairs(ML.list) do
      if x.kind == "letter" then
        if not head then head = true out[#out + 1] = { head = true, text = "Letters", card = "letters" } end
        out[#out + 1] = { text = x.from, sub = x.subject ~= "" and x.subject or "no title", right = x.gold > 0 and m(x.gold) or x.items > 0 and things(x.items) or nil, ink = not x.read and "gold" or nil, card = "letters",
          verb = ">", act = { word = "read", peek = true, fn = function() ML.Open(x) end } }
      end
    end
    head = nil
    for _, x in ipairs(ML.list) do
      if x.kind == "cod" then
        if not head then head = true out[#out + 1] = { head = true, text = "Pay to open", card = "cod", cardInk = "red" } end
        local link = GetInboxItemLink and x.items > 0 and GetInboxItemLink(x.i, 1)
        local id = type(link) == "string" and tonumber(link:match("item:(%d+)"))
        local F, _, _, _, n = NS.Flipper, GetInboxItem and GetInboxItem(x.i, 1)
        local each = id and x.items == 1 and F and F.SellPrice and F.SellPrice(id)
        out[#out + 1] = { text = x.from, sub = each and "worth about " .. m(each * (tonumber(n) or 1)) or x.subject, right = "asks " .. m(x.cod), ink = "red", pic = PIC .. PICS.cod, card = "cod",
          tip = "Never taken from here: open it in the game's own window if you want it" }
      end
    end
    if #ML.list == 0 then out[#out + 1] = { text = "Your mailbox is empty", ink = "dim" } end
    if (ML.more or 0) > 0 then out[#out + 1] = { text = ML.more .. " more", sub = "They come in as this empties: the game shows 100", ink = "dim" } end
    ML.GuestRows(ML.guests, out)
  end

  return {
    name = "Mail",
    badge = function()
      if ML.at then local n = takes() return n > 0 and n or nil end
      return HasNewMail and HasNewMail() == true and "!" or nil
    end,
    page = {
      title = function() return ML.letter and ML.letter.from or "Mail" end,
      kicker = function()
        local g = ML.run
        if g then return ("TAKING %d OF %d"):format(math.min(g.done + 1, math.max(1, g.of)), math.max(1, g.of)) end
        if ML.letter then return ML.letter.subject end
        if ML.at then local n = ML.list and #ML.list + (ML.more or 0) return n and (n == 0 and "EMPTY" or n == 1 and "1 LETTER" or n .. " LETTERS") or "AT THE MAILBOX" end
        local k = ML.DB().chars[ML.Me()]
        return k and "LAST LOOK " .. ago(k.at):upper() or "NOT AT A MAILBOX"
      end,
      tour = { { text = "Open a mailbox: what sold, what came back and your letters stand here, each with its TAKE.", note = "Mail that asks for gold is never taken from here." } },
      boxes = function()
        if ML.letter or ML.people then return nil end
        local gold, coming = 0, 0
        if ML.at and ML.sum then for k, s in pairs(ML.sum) do if k ~= "cod" then gold, coming = gold + s.gold, coming + s.coming end end
        else local k = ML.DB().chars[ML.Me()] if k then gold, coming = k.gold or 0, k.coming or 0 end end
        local f = ML.Free()
        return { { "WAITING", gold > 0 and m(gold) or "-", gold > 0 and "good" or "dim" }, { "COMING", coming > 0 and m(coming) or "-", coming > 0 and "gold" or "dim", tip = "Sold: the auction house sends it an hour later" }, { "FREE SLOTS", f, f <= 3 and "warn" or "ink2" } }
      end,
      rows = function()
        if ML.at and ML.letter then return letter() end
        if ML.at and ML.people then return people() end
        local out = {}
        if ML.at then box(out) end
        local chars, head = ML.Chars(), nil
        for _, c in ipairs(chars) do
          local w = warn(c.k)
          if not (c.me and ML.at and not w) then
            if not head then head = true out[#out + 1] = { head = true, text = "Your characters", card = "chars" } end
            local has = (c.k.gold or 0) > 0 and m(c.k.gold) or (c.k.items or 0) > 0 and things(c.k.items) or "nothing"
            out[#out + 1] = { text = c.name, sub = w or "seen " .. ago(c.k.at), right = has, ink = w and "red" or nil, card = "chars" }
          end
        end
        if #out == 0 then out[1] = { text = "Open a mailbox: it stands here from then on", ink = "dim" } end
        return out
      end,
      big = function()
        if not ML.at then local w = NS.Notices.Way("TAKE ME TO A MAILBOX", "mailbox") return w end
        if ML.run then return { word = "STOP", tip = "What is taken is yours", fn = function() ML.Take() end } end
        if ML.letter or ML.people then return nil end
        for _, k in ipairs(ML.KINDS) do
          local s = k.take and ML.sum and ML.sum[k[1]]
          if s and (s.gold > 0 or s.items > 0) then
            local what = k[1] == "sold" and "TAKE " .. s.n .. " SOLD" or k[1] == "outbid" and "TAKE GOLD BACK" or k[1] == "won" and "TAKE " .. s.n .. " WON" or "TAKE " .. s.n .. " BACK"
            return { word = what .. (s.gold > 0 and "  +" .. m(s.gold) or ""), tip = "Only these, one after the other", fn = function() ML.Take({ [k[1]] = true }) end }
          end
        end
      end,
      keys = function()
        if not ML.at or ML.run then return {} end
        if ML.letter then return { { word = "ANSWER", peek = true, tip = "Puts the name into the game's own Send Mail window", fn = function() ML.Write(ML.letter.from) end } } end
        if ML.people then return {} end
        local out = { { word = "WRITE", peek = true, tip = "Pick who: the name goes into the game's own Send Mail window", fn = function() ML.people = true end } }
        local kinds = 0
        for _, k in ipairs(ML.KINDS) do local s = k.take and ML.sum and ML.sum[k[1]] if s and (s.gold > 0 or s.items > 0) then kinds = kinds + 1 end end
        if kinds > 1 then
          local _, gold, items = takes()
          out[2] = { word = "TAKE ALL", tip = "Everything from the auction house: " .. m(gold) .. ", " .. things(items) .. (items > ML.Free() and ". More than your bags have room for" or "") .. ". Never letters, never pay to open", fn = function()
            local t = {} for _, k in ipairs(ML.KINDS) do t[k[1]] = k.take end ML.Take(t) end }
        end
        return out
      end,
    },
  }
end
