--[[ BiSTools / Families.lua - 31 TOOLS, 15 WORDS (24 Dec 2026).
  Arn: "There is a lot of redundancy , we must consolidate, Steve Jobs would not stand for this" - "yes fold to 15"; the list is the
  one of https://claude.ai/artifact/DUKkrtb2DFPvKktEksThhK. The kit (BiSTheme's DeckFamily.lua) does the work: a family is a word on
  home, its parts' names stand in the title row. Every tool keeps its switch, its settings and its `/bist <tool>`.
  A NEW TOOL: does it belong to one of these? Then it goes in the list here, not on home. The rest stand alone: Alts, Bank, Gold, Jobs,
  Mail, Messages, Sounds, Town. After every app in the TOC. ]]
local _, NS = ...
local DP = NS.DeckPages
local FO = {}
NS.Families = FO

local function mine()                                        -- (your own class, as the game writes it)
  local name = UnitClass and UnitClass("player")
  return type(name) == "string" and name ~= "" and name or "Class"
end
FO.LIST = {
  { key = "maps", name = "Maps", about = "Nav, Rides, Farm, Map.", of = { "tool-nav", "rides", "farm", "tool-map" } },
  { key = "workshop", name = "Workshop", about = "Shop, Recipes, Flipper, Processing.", of = { "tool-shop", "tool-recipes", "tool-flip", "tool-processing" } },
  { key = "dungeon", name = "Dungeon", about = "Bosses, Run, Codex.", of = { "bosses", "run", "tool-codex" } },
  { key = "contacts", name = "Contacts", about = "Party, Summon, Social.", of = { "tool-party", "tool-summon", "tool-social" } },
  { key = "health", name = "Health", about = "Consumes, XP, and what killed you.", of = { "tool-consumes", "tool-xp", "tool-recap" } },
  { key = "pvpall", name = "PvP", about = "Battlegrounds, healers, rivals.", of = { "tool-pvp", "tool-bg", "tool-rivals" } },
  { key = "class", name = mine, about = "Totems, Windfury, Innervate.", of = { { "tool-combo", "Totems" }, "tool-windfury", "tool-innervate" } },
}
function FO.Hand()
  local D = BiSTheme and BiSTheme.Deck
  if FO.done or not (D and D.Family) then return false end
  FO.done = true
  for i, f in ipairs(FO.LIST) do
    local of = {}
    for k, x in ipairs(f.of) do of[k] = type(x) == "table" and { "BiSTools:" .. x[1], x[2] } or "BiSTools:" .. x end
    D.Family{ owner = "BiSTools", key = f.key, name = f.name, about = f.about, order = 39 + i / 100, of = of }
  end
  return true
end
