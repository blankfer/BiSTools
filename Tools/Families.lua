--[[ BiSTools / Families.lua - 32 TOOLS, 15 WORDS (24 Dec 2026).
  Arn: "There is a lot of redundancy , we must consolidate, Steve Jobs would not stand for this" - "yes fold to 15"; the list is the
  one of https://claude.ai/artifact/DUKkrtb2DFPvKktEksThhK. The kit (BiSTheme's DeckFamily.lua) does the work: a family is a word on
  home, its parts stand in a bar at the foot, a sign over each word. Every tool keeps its switch, its settings and its `/bist <tool>`.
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
  { key = "contacts", name = "Contacts", about = "Phone, Party, Summon, Social.", of = { { "tool-calls", "Phone" }, "tool-party", "tool-summon", "tool-social" } },
  { key = "health", name = "Health", about = "Consumes, XP, and what killed you.", of = { "tool-consumes", "tool-xp", "tool-recap" } },
  { key = "pvpall", name = "PvP", about = "Battlegrounds, healers, rivals.", of = { "tool-pvp", "tool-bg", "tool-rivals" } },
  { key = "class", name = mine, about = "Totems, Windfury, Innervate.", of = { { "tool-combo", "Totems" }, "tool-windfury", "tool-innervate" } },
}
-- Their signs (Media/Phone/Sign<name>.tga, drawn by dev/phoneart.py SIGNS). A new tool gets one there and its line here.
FO.SIGN = { ["tool-nav"] = "Nav", rides = "Rides", farm = "Farm", ["tool-map"] = "Map", ["tool-shop"] = "Shop", ["tool-recipes"] = "Recipes", ["tool-flip"] = "Flipper", ["tool-processing"] = "Processing",
  bosses = "Bosses", run = "Run", ["tool-codex"] = "Codex", ["tool-calls"] = "Phone", ["tool-party"] = "Party", ["tool-summon"] = "Summon", ["tool-social"] = "Social", ["tool-consumes"] = "Consumes", ["tool-xp"] = "XP", ["tool-recap"] = "Recap",
  ["tool-pvp"] = "PvP", ["tool-bg"] = "BG", ["tool-rivals"] = "Rivals", ["tool-combo"] = "Totems", ["tool-windfury"] = "Windfury", ["tool-innervate"] = "Innervate" }
function FO.Hand()
  local D = BiSTheme and BiSTheme.Deck
  if FO.done or not (D and D.Family) then return false end
  FO.done = true
  for i, f in ipairs(FO.LIST) do
    local of = {}
    for k, x in ipairs(f.of) do
      local id, word = x, nil
      if type(x) == "table" then id, word = x[1], x[2] end
      of[k] = { "BiSTools:" .. id, word, FO.SIGN[id] }
    end
    D.Family{ owner = "BiSTools", key = f.key, name = f.name, about = f.about, order = 39 + i / 100, of = of }
  end
  return true
end
