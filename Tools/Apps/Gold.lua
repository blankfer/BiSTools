-- BiSTools / Tools / Apps / Gold.lua - the gold tool in the phone (dev/APPS.md; 22 Dec 2026, built overnight in the look of sketch
-- A of https://claude.ai/artifact/2juZrSUgEsM23HEbf4muxV - Arn picks A, B or C in the morning): GOLD AN HOUR on top, then rounded
-- cards - the run you are in, this hour's instances, the best farm (SKIP = "this is too hard"), and SELL IT with Flipper's FLIP.
-- All the sums are NS.Gold's; this file only says them.
local _, NS = ...
local DP = NS.DeckPages
if not (DP and DP.App) then return end

local function money(c)
  local F = NS.Flipper
  return F and F.Money and F.Money(c) or tostring(math.floor((c or 0) / 10000)) .. "g"
end
--- big sums short: "38g", "1g 20s", "45s"
local function short(c)
  c = math.floor((c or 0) + 0.5)
  if c >= 100000 then return math.floor(c / 10000 + 0.5) .. "g" end
  return money(c)
end
local function clock(s)
  s = math.max(0, math.floor(s or 0))
  return ("%d:%02d"):format(math.floor(s / 60), s % 60)
end
local function icon(id)
  local C = rawget(_G, "C_Item")
  local ok, tex = pcall(C and C.GetItemIconByID or error, id)
  return ok and type(tex) ~= "nil" and (not issecretvalue or not issecretvalue(tex)) and tex or nil
end
-- an item's name in its quality's colour, and the word (Arn, 22 Dec: "needs a quality color"; never by colour alone)
local TINT = { [0] = "dim", [2] = "uncommon", [3] = "rare", [4] = "epic", [5] = "gold" }
local WORD = { [0] = "gray", [2] = "green", [3] = "blue", [4] = "epic", [5] = "legendary" }
local HOW = { auction = "auction", vendor = "vendor", disenchant = "disenchant" }

DP.App.gold = function(tool, db)
  local G, F = NS.Gold, NS.Flipper
  return {
    name = "Gold",
    page = {
      tour = { { text = "What a dungeon run is worth: everything you pick up at auction prices, and gold an hour once you have reset once.",
        note = "SKIP a dungeon that is too hard for you; FLIP sends what your haul makes to Flipper." } },
      kicker = function()
        local cur = G.DB().cur
        if cur then return ((cur.inside and "IN " or "") .. (cur.name or "a run")):upper() end
        return nil                                           -- (the box and the first card say it)
      end,
      boxes = function()
        local l = G.Live()
        local best = G.Farms()[1]
        local n, wait = G.Hour()
        -- (the place you are in, once its runs say so; till then the best farm, and the box says that it is)
        local last = G.LastRun()
        local s = last and G.Stats()[last.key or G.Key(last.name)]
        local top = { "GOLD/HR", "-", "gold", tip = "Finish a run and reset once." }
        if s and s.perHour then top[2], top.tip = short(s.perHour), s.name .. ", from your own runs"
        elseif best and best.perHour and not best.skip then
          top[1], top[2] = "BEST FARM", (best.guess and "~" or "") .. short(best.perHour)
          top.tip = best.name .. ", gold an hour" .. (best.guess and " (a guess from the journal)" or "")
        end
        return { top,
          { "THIS RUN", l and short(l.kept) or "-", "ink" },
          { "HOUR", ("%d/%d"):format(n, G.CAP), n >= G.CAP and "warn" or "ink",
            tip = wait > 0 and ("Next instance free in " .. clock(wait)) or "Instances you entered this hour (the game allows 5)." } }
      end,
      rows = function()
        local out = {}
        local stats = G.Stats()
        local cur = G.DB().cur
        local last = G.LastRun()
        -- NOW (Arn, 22 Dec: farm until the hour is full, then craft, post, and put the gold back into flips): outside only
        local used, wait = G.Hour()
        local sell = G.Sell()
        if last and not (cur and cur.inside) then
          out[#out + 1] = { head = true, text = wait > 0 and "While you wait" or "Go farm", right = wait > 0 and clock(wait) or ("%d left"):format(G.CAP - used),
            card = "now", cardInk = "gold" }
          if sell.auction.n > 0 then
            out[#out + 1] = { text = ("Post %d thing%s"):format(sell.auction.n, sell.auction.n == 1 and "" or "s"), right = short(sell.auction.total),
              ink = "gold", tip = "Tonight's loot still in your bags that sells at the auction house." }
          end
          local flips, purse = G.Afford()
          out[#out + 1] = { text = "Your gold", right = purse and short(purse) or "-", ink = "ink" }
          for i = 1, math.min(2, #flips) do
            local x = flips[i]
            out[#out + 1] = { text = ("Make %d %s"):format(x.n, NS.Flipper.Name(x.id)), right = "+" .. short(x.money), ink = "good",
              sub = ("spend %s  ·  %s to make"):format(short(x.spend), clock(x.secs)), act = { word = "FLIP", fn = function() G.Flip(x.id, x.n) end, tip = "Opens Flipper with this many: what to buy and make." },
              tip = "As many as your gold buys and the time allows, never more than sell in a day. At the cheapest price up now: check it as you buy." }
          end
          if #flips == 0 and F.HasTSM() then                 -- (only TSM knows what sells in a day: without it nothing was worked out)
            out[#out + 1] = { text = (wait <= 0 and G.FarmRate()) and "farming pays more than crafting" or "nothing worth making in that time", ink = "dim",
              tip = "Of the things Flipper knows how to make: with your gold, in the time you have, in the black." }
          end
        end
        -- GOLD AN HOUR where you are (or were)
        local key = last and (last.key or G.Key(last.name))
        local s = key and stats[key]
        out[#out + 1] = { head = true, text = "Gold an hour", right = last and (last.name or "") or "", card = "hour" }
        if s and s.perHour then
          out[#out + 1] = { text = short(s.perHour) .. " an hour", ink = "gold",
            sub = ("%s a run  ·  %s each  ·  %d run%s"):format(short(s.perRun), clock(s.cycle), s.n, s.n == 1 and "" or "s"),
            tip = ("Your own runs here: what you kept a run, times the runs an hour (at most %d)."):format(G.CAP) }
          local spare = G.HOUR - s.cycle * G.CAP
          if spare > 0 then
            out[#out + 1] = { text = ("%d runs take %s"):format(G.CAP, clock(s.cycle * G.CAP)), right = clock(spare) .. " to craft", ink = "ink2",
              tip = "The game lets you in 5 times an hour: what is left of the hour is for crafting, posting and buying." }
          end
        else
          out[#out + 1] = { text = "needs one reset", ink = "dim", sub = "finish a run, reset, go back in",
            tip = "A run's time is from going in to going in again, so it is known after the first reset." }
        end
        if not F.HasPrices() then out[#out + 1] = NS.Data.Need("Counted at the vendor's price", "Better: TSM or Auctionator") end
        -- THIS RUN
        if last then
          local l = (last == cur) and G.Live() or nil
          local kept = l and l.kept or last.kept or 0
          out[#out + 1] = { head = true, text = (last == cur) and ("This run  ·  " .. clock(l and l.clock or 0)) or last.n and "Last " .. last.n .. " runs" or "Last run",
            right = short(kept), card = "run", cardInk = (last == cur and last.inside) and "gold" or nil }
          local haul = G.Haul(last.items)
          for i = 1, math.min(G.TOP, #haul) do
            local h = haul[i]
            out[#out + 1] = { text = (h.name or "one moment...") .. (h.n > 1 and (" x" .. h.n) or ""), right = short(h.total),
              pic = icon(h.id), tint = TINT[h.q or 1], sub = (WORD[h.q or 1] and WORD[h.q or 1] .. "  ·  " or "") .. (HOW[h.how] or h.how) .. "  " .. short(h.each) .. (h.n > 1 and " each" or ""),
              ink = h.how == "auction" and "ink" or "ink2" }
          end
          if #haul > G.TOP then out[#out + 1] = { text = ("and %d more"):format(#haul - G.TOP), ink = "dim" } end
          if #haul == 0 then out[#out + 1] = { text = "nothing picked up yet", ink = "dim" } end
          if (last.coin or 0) > 0 then out[#out + 1] = { text = "looted coin", right = short(last.coin), ink = "ink2" } end
          local thrown = l and l.thrown or last.thrownValue or 0
          if thrown > 0 then
            out[#out + 1] = { text = "thrown away", right = "-" .. short(thrown), ink = "red",
              tip = "Things you destroyed that would have sold. Not counted in what you kept." }
          end
        end
        -- THIS HOUR
        out[#out + 1] = { head = true, text = "This hour", card = "hournow",
          cardInk = used >= G.CAP and "warn" or nil }
        out[#out + 1] = { text = wait > 0 and ("next instance free in " .. clock(wait)) or "you can go in now", ink = wait > 0 and "warn" or "good",
          tip = "The game lets you enter 5 instances an hour." }
        -- BEST FARM
        out[#out + 1] = { head = true, text = "Best farm", right = "gold an hour", card = "farm" }
        local farms, shown = G.Farms(), 0
        for _, f in ipairs(farms) do
          if f.skip or shown < 8 then
            if not f.skip then shown = shown + 1 end
            local fk, fname = f.key, f.name
            out[#out + 1] = {
              text = (f.skip and "-" or tostring(shown)) .. "  " .. f.name,
              right = f.skip and "too hard" or f.perHour and ((f.guess and "~" or "") .. short(f.perHour)) or "no reset yet",
              ink = f.skip and "dim" or (shown == 1 and not f.guess) and "good" or f.guess and "ink2" or "ink",
              sub = f.skip and "you skipped it" or f.guess and ("journal: ~%s a run, time guessed"):format(short(f.perRun or 0)) or
                f.perRun and ("%s a run  ·  %s  ·  %d run%s"):format(short(f.perRun), clock(f.secs), f.runs or 0, (f.runs or 0) == 1 and "" or "s") or nil,
              act = { word = f.skip and "UNSKIP" or "SKIP", fn = function() G.Skip(fk, fname, not f.skip) end,
                tip = f.skip and "Back on the board." or "Too hard for you: off the board." } }
          end
        end
        if shown == 0 then out[#out + 1] = { text = G.FDJ() and "nothing at your level yet" or "do a run: it is measured", ink = "dim",
          tip = "The board guesses from the DungeonJournal addon when you have it, and from your own runs." } end
        -- SELL IT
        out[#out + 1] = { head = true, text = "Sell it", right = "tonight's runs", card = "sell" }
        local any = false
        for _, k in ipairs({ "auction", "disenchant", "vendor" }) do
          local g = sell[k]
          if g.n > 0 then
            any = true
            out[#out + 1] = { text = ("%s %d thing%s"):format(k:sub(1, 1):upper() .. k:sub(2), g.n, g.n == 1 and "" or "s"),
              right = short(g.total), ink = k == "auction" and "gold" or "ink" }
          end
        end
        for _, x in ipairs(sell.flip) do
          any = true
          local v = G.Value(x.id)
          local made = NS.Flipper and NS.Flipper.Name and NS.Flipper.Name(x.make) or ("item " .. x.make)
          out[#out + 1] = { text = ("%s x%d"):format(v.name or ("item " .. x.id), x.n), right = "makes " .. made, ink = "gold",
            pic = icon(x.id), tint = TINT[v.q or 1], act = { word = "FLIP", fn = function() G.Flip(x.make) end,
              tip = "Opens Flipper on " .. made .. ": what it costs, what it sells for, in the black or in the red." } }
        end
        if not any then out[#out + 1] = { text = "nothing from tonight in your bags", ink = "dim" } end
        -- (each card's rows sit in its rounded box: the head's card key on every row under it)
        local card, ink
        for _, r in ipairs(out) do
          if r.head then card, ink = r.card, r.cardInk else r.card, r.cardInk = card, ink end
        end
        return out
      end,
      say = function() return G.said end,
    },
  }
end
