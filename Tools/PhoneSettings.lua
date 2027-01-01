-- BiSTools / Tools / PhoneSettings.lua - every setting of BiS Tools in the phone (22 Dec 2026).
--
-- Arn, of the big see-through options window (72 settings in three columns, half the words cut off): "can we redo all these in the
-- new ui?" - "maybe we can put it in the phone" - "build the tiles one in the phone" (sketch A of
-- https://claude.ai/artifact/VEJG5UPnKe8FXgtYP89qkG). The pages are the kit's (Libs\BiSKit\Deck.lua, D.SettingsFrom); this file
-- hands it the tools, and says every setting in a few words. The settings themselves are the tools' own option tables, the same
-- each app's SETTINGS tab reads: one place to change them, no copy.
local _, NS = ...
local R, DP = NS.Registry, NS.DeckPages
local T = BiSTheme
local D = T and T.Deck
if not DP then return end

-- THE WORDS. [tool] = { name on its tile (nil = its app's), what it is, { [the option's label] = { the label here, a few words } } }.
-- The long `help` stays under the mouse. The suite asks every option for its words, and measures them: nothing here is ever cut.
DP.GENERAL = "general"
DP.WORDS = {
  general = { "Addon", "BiS>OS itself.", {
    ["minimap button"] = { "Minimap button", "Off: /bist opens the phone" },
    ["BiS channel (/biscomm)"] = { "Talk to other BiS addons", "Shares rivals and ride clocks" },
    ["the phone"] = { "The phone", "Off: only these settings open" }, } },
  recap = { nil, "Who killed you, and with what.", { ["say who killed you"] = { "When you die", "Who killed you, in the pill" } } },
  rivals = { nil, "Marks the good and the bad.", {
    ["sound when a rival is near"] = { "Sound when a rival is near" },
    ["crosshair"] = { "Crosshair", "On rivals and farm mobs" },
    ["needs nameplates on"] = { "Enemy nameplates", "The marks sit on them" },
    ["pal nearby note"] = { "Note when a pal is near", "A green line in chat" },
    ["griefer alerts"] = { "Griefer alerts", "They come near, join or invite" },
    ["griefer sound"] = { "Griefer sound" },
    ["guild rivals (amber)"] = { "Your guild's rivals", "An amber crosshair" },
    ["guildmates (crest, alone)"] = { "Guildmates", "A teal crest, when alone" },
    ["recruits (gold crest)"] = { "Recruits", "A gold crest" } } },
  sounds = { nil, "Hear any sound in the game." },
  xp = { nil, "Bag, food and tent in time.", {
    ["sleeping bag button"] = { "Sleeping bag", "When Well-Rested runs low" },
    ["XP food button"] = { "XP food", "When your food runs out" },
    ["camp tent button"] = { "Camp tent", "When rested XP is low" } } },
  processing = { nil, "Disenchant, a click a piece." },
  alts = { nil, "Your other characters." },
  gold = { nil, "Gold an hour for each run." },
  nav = { nil, "An arrow to anything you type.", { ["line on the ground"] = { "Line on the ground", "Off: only the phone's arrow" },
    ["arrows on the ground"] = { "Arrows on the ground", "Off: two faint lines" }, ["sounds"] = { "Sounds", "Found, got it, empty, arrived" },
    ["reticle"] = { "Show it", "Over what you came for" }, ["breathing"] = { "Breathing", "Off: it stands still" }, ["name"] = { "Name", "Under the arms" },
    ["count"] = { "Count", "How many you picked" }, ["skill dot"] = { "Skill dot", "Orange, yellow, green, grey" }, ["warnings"] = { "Warnings", "Skill, full bags, no pick" },
    ["lotus claw"] = { "Lotus Claw gloves", "For herbs in Mount Hyjal" }, ["cultivation"] = { "Cultivation", "Ready, or how long" },
    ["remember spots"] = { "Remember spots", "How often it was there" }, ["forget all spots"] = { "Forget all spots", "Press twice: gone for good" } } },
  messages = { nil, "Every whisper, by person.", { ["keep them for"] = { "Keep them for", "Only on this PC" }, ["show how i am"] = { "Show how I am", "Fight, away, busy" }, ["and where"] = { "And where", "Which zone I am in" }, ["real faces"] = { "Real faces", "Their head in 3D" }, ["tell them i read it"] = { "Tell them I read it", "Only people with the phone" } } },
  town = { nil, "What there is to do in a town." },
  mail = { nil, "What sold, what came back.", { ["opens at a mailbox"] = { "Open at a mailbox", "And back when you close it" } } },
  bank = { nil, "Put away, get, find.", { ["opens at the bank"] = { "Open at the bank", "And back when you close it" } } },
  calls = { "Phone", "Call people. Link two phones.", { ["ringtone"] = { "Ringtone", "A press plays it" } } },
  jobs = { nil, "Rings when your guild needs you." },
  shop = { nil, "One button for each customer.", {
    ["bar at the trade window"] = { "Bar at the trade window", "The one button, under it" },
    ["whisper the mats and your spot"] = { "Whisper mats and your spot", "When you invite them" },
    ["say thanks at the end"] = { "Say thanks at the end" } } },
  farm = { nil, "Spawn timers for your mob.", {
    ["crosshair on the mob"] = { "Crosshair on the mob", "Green on a fresh one" },
    ["find sound"] = { "Sound when one is found" },
    ["spot radius"] = { "Spot size", "This close = one spot" },
    ["burst window"] = { "Pull window", "This fast = another mob" },
    ["prune after"] = { "Forget a spot", "Up this long, no kill" } } },
  social = { nil, "Thanks people for their buffs.", {
    ["groupmates too"] = { "Groupmates too" } } },
  party = { nil, "Your list, invited in one click.", {
    ["save my group as the list"] = { "Save my group", "Everyone here is the list" },
    ["add from the guild window"] = { "Add from the guild window", "On a right-click there" },
    ["accept invites from the guild"] = { "Accept guild invites", "Says yes for you" },
    ["accept invites from friends"] = { "Accept friends' invites", "Says yes for you" },
    ["invite on a whispered keyword"] = { "Invite on a whispered word", "Whisper it, get an invite" },
    ["keyword"] = { "The word" },
    ["keyword from"] = { "Who may whisper it", "Known: your guild and friends" },
    ["clear the list"] = { "Clear the list" } } },
  rides = { "Rides", "When the boat or zeppelin goes.", {
    ["the card"] = { "At the dock", "In the pill, while one waits" },
    ["all rides"] = { "All rides", "A card with every ride" },
    ["who timed it"] = { "Who timed it", "And how sure the time is" },
    ["the card's place"] = { "The card's place", "Back to the top left" } } },
  disenchant = { nil, "Shows what can be disenchanted.", { ["key to hold"] = { "Key to hold", "With the mouse on your bags" } } },
  questmob = { "Quest mobs", "A key that finds quest mobs.", {
    ["tag it"] = { "Tag it with", "So the kill is yours" },
    ["tag spell"] = { "Tag spell" } } },
  windfury = { nil, "Tells melee Windfury is missing." },
  flip = { nil, "What to craft and sell today." },
  recipes = { nil, "The recipes you still miss.", { ["hands in sealed crates"] = { "Hand in crates", "One talk hands in all" } } },
  bg = { nil, "Marks healers and top killers.", {
    ["mark look"] = { "Mark look", "Six shapes" },
    ["mark size"] = { "Mark size" },
    ["mark spot"] = { "Mark spot", "On the body, or over the head" },
    ["mark height"] = { "Mark height", "Up or down a little" },
    ["after a battleground"] = { "Match cards open", "When the match is over" },
    ["how the reels stop"] = { "How the reels stop" },
    ["votes on the cards"] = { "Votes", "Gold = real, grey = a made-up crowd" },
    ["who cheers"] = { "Who cheers", "Only the bodies on the cards" },
    ["who gets a card"] = { "Who gets a card" },
    ["how many MVPs"] = { "MVPs", "The numbers decide it" } } },
  map = { nil, "A see-through map over the game.", {
    ["show group"] = { "Show group", "Dots, with their names" },
    ["lock the map"] = { "Lock the map", "It does not drag" },
    ["map shows"] = { "It shows", "Where you have been, or all" },
    ["map size"] = { "Size", "Of the screen's height" },
    ["map faintness"] = { "How solid", "Low is barely there" },
    ["grey map"] = { "Grey map", "Off: its own colours" },
    ["trail"] = { "Trail", "Dots where you walked" } } },
  codex = { nil, "The book of creatures." },
  bosses = { "Bosses", "Finds and marks the bosses.", {
    ["open when you walk into a dungeon"] = { "Open in a dungeon", "When you walk in" } } },
  combo = { nil, "The imbue and totems that fit.", {
    ["card after each fight"] = { "Your dps after a fight", "In the phone's black pill" },
    ["proc text in a fight"] = { "Proc words in a fight", "What your weapon just did" },
    ["shortest fight counted"] = { "Shortest fight", "0 = they all count" },
    ["fights that count"] = { "Fights that count" },
    ["totem card on screen"] = { "Totem card on screen" } } },
  innervate = { nil, "Who may ask you for mana.", {
    ["the bar on your screen"] = { "The bar on your screen", "The faces of who may ask" },
    ["how people look on it"] = { "How people look on it" } } },
  consumes = { nil, "What your raid list still needs.", { ["cheaper ones count"] = { "Cheaper ones count", "Lesser counts for Greater" } } },
  pvp = { nil, "Queues, marks and your record.", {} },
}
--- What an option is called here, and its few words (nil = none).
function DP.OptionWords(key, opt)
  local w = DP.WORDS[key]
  local o = w and w[3] and w[3][opt.label]
  if o then return o[1], o[2] end
  return opt.label, nil
end

-- THE LIST ------------------------------------------------------------------------------------------------------------------

--- The addon's own settings: the phone's switch first.
function DP.OwnOptions()
  local out = NS.Hub and NS.Hub.OwnOptions() or {}
  table.insert(out, 1, { kind = "toggle", label = "the phone", ask = false,
    help = "The BiS phone itself. Off: it goes away; a right-click on the minimap button still opens these settings.",
    get = function() return R:Enabled("deck") end, set = function(_, on) R:SetEnabled("deck", on) end })
  return out
end
local function named(key)
  local w, def = DP.WORDS[key], D.defs["BiSTools:tool-" .. key]
  local tool = R:Get(key)
  local name = tool and (tool.title or tool.name) or key
  return w and w[1] or def and def.name or (name:sub(1, 1):upper() .. name:sub(2)), w and w[2] or tool and tool.desc or nil
end
--- { key, name, about, own, on, set, rows, hero } of the addon and of every tool, A to Z (the kit's shape).
function DP.SettingsList()
  local out = {}
  for key, tool in R:Each() do
    if key ~= "deck" then
      local name, about = named(key)
      out[#out + 1] = { key = key, name = name, about = about, on = function() return R:Enabled(key) end, set = function(v) R:SetEnabled(key, v and true or false) end,
        rows = function() return DP.ToolRows(tool) end, hero = DP.HeaderHero(key, about),
        shop = NS.Store and NS.Store.FACTS[key], app = function() return DP.AppId(key) end }      -- (the store asks: DeckStore.lua)
    end
  end
  table.sort(out, function(a, b) return a.name:lower() < b.name:lower() end)
  local name, about = named(DP.GENERAL)
  table.insert(out, 1, { key = DP.GENERAL, name = name, about = about, own = true, hero = DP.HeaderHero("home", about),
    rows = function() return DP.ToolRows({ name = DP.GENERAL, options = DP.OwnOptions() }) end })
  if NS.Data then table.insert(out, 2, { key = "data", name = "Data", about = "What it reads from other addons.", own = true, plain = true, rows = NS.Data.Rows }) end
  return out
end
if D and D.SettingsFrom then D.SettingsFrom("BiSTools", DP.SettingsList) end

-- OPENING THEM ----------------------------------------------------------------------------------------------------------------

--- The minimap button's right-click, /bist options, the map's "All settings...": the tiles, or one tool's page.
--- Again closes them (Arn, 7 Nov: "when i right click the minimap again it should close that option window"), and the phone is as it
--- was before: gone, folded, or on the page it had. A phone that is switched off opens for this only (D.visit).
--- Answers true / "closed" / "fight", or false when the kit cannot.
function DP.OpenSettings(key, want)
  if not (D and D.OpenSettings) then return false end
  if InCombatLockdown and InCombatLockdown() then NS.Print("settings: after the fight") return "fight" end
  local up = D.mainSurf.frame or D.frame
  local shown = up and up:IsShown() and true or false
  local page = D.Phone(function() return D.page end)
  if shown and D.IsSettings(page) and not want then
    local was = DP.wasPage
    DP.wasPage = nil
    if D.visit then D.Close()
    elseif was == "folded" then D.Phone(function() D.page = "home" end) D.Fold()
    elseif was == "gone" then D.Phone(function() D.page = "home" end) D.Close()
    else D.Phone(function() D.page = was or "home" D.Dirty(true) end) end
    return "closed"
  end
  if not (shown and D.IsSettings(page)) then DP.wasPage = shown and page or D.foot and D.foot:IsShown() and "folded" or "gone" end
  return D.OpenSettings(key and "BiSTools:" .. key or nil, not DP.IsOn()) and true or false
end
