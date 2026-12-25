-- BiSTools / Core / Slash.lua
-- /bist              the phone, open / close
-- /bist help         list the tools and their commands
-- /bist <tool>       its app on the phone (24 Dec 2026; Tools/Live.lua DP.Command); no phone or no app = the tool's own answer
-- /bist <tool> say   that answer, in the chat
-- /bist <tool> ...   hand the rest to that tool
-- /bist on|off <tool>
-- /bist new          the next /reload shows what a new player gets, the one after it your own phone (Core/Init.lua)
local _, NS = ...
local T, R = NS.T, NS.Registry

local function List()
  NS.Print("v%s - tools:", NS.VERSION)
  for key, tool in R:Each() do
    local state = R:Enabled(key) and T.text("good", "on") or T.text("warn", "off")
    DEFAULT_CHAT_FRAME:AddMessage(("  %s %s%s - %s  %s"):format(
      state, T.text("accent", key), tool.short and T.text("gold", " (" .. tool.short .. ")") or "", tool.desc or "",
      T.text("muted", tool.usage or "")))
  end
  DEFAULT_CHAT_FRAME:AddMessage(T.text("muted", "  /bist <tool> its app  |  /bist on|off <tool>  |  /bist the phone  |  /bist options | minimap"))
end

-- /bist since 0.4.0 (Arn, 6 Oct 2026: "let's make it consistent" - /bish is Healing, /bisg is
-- Guild). /bt stays as an alias so a macro or a habit from 0.3.x keeps working.
SLASH_BISTOOLS1 = "/bist"
SLASH_BISTOOLS2 = "/bistools"
SLASH_BISTOOLS3 = "/bt"
SLASH_BISTOOLS4 = "/bisos"
SlashCmdList.BISTOOLS = function(msg)
  msg = (msg or ""):match("^%s*(.-)%s*$")
  if msg == "" then return NS.HubSlash("") end
  local cmd, rest = msg:match("^(%S+)%s*(.-)$")
  cmd = cmd:lower()
  if cmd == "on" or cmd == "off" then
    local tool = R:Get(rest)
    if not tool then return NS.Print("no tool '%s'", rest) end
    R:SetEnabled(rest, cmd == "on")
    return NS.Print("%s %s", tool.name, cmd == "on" and T.text("good", "on") or T.text("warn", "off"))
  end
  if cmd == "new" then
    if NS.visit then return NS.Print("you are in it. /reload, and your own phone is back") end
    return NS.VisitNext() and NS.Print("now /reload: you see what a new player gets. The /reload after that brings your own phone back, nothing is lost")
  end
  if cmd == "help" or cmd == "list" or cmd == "?" then return List() end
  if NS.HubSlash(cmd) then return end
  -- SHORT WORDS for the lists (Arn, 14 Oct: rivals and pals "be its own thing ... dont need to write
  -- to command all the time"): /bist rival is /bist recap rival, and so on. They live in the recap
  -- tool still - its death cards add rivals - but nobody should have to know that to use them.
  -- since 14 Oct they are their own tool, "rivals": /bist rivals is the tool, the rest its words
  local short = { rival = "rival", pal = "pal", pals = "pals", surname = "surname" }
  if short[cmd] then
    rest = short[cmd] .. ((rest ~= "" and (" " .. rest)) or "")
    cmd = "rivals"
  end
  local tool = R:Get(cmd)
  if not tool then return NS.Print("no tool '%s' - /bist help for the list", cmd) end
  -- a tool may keep its slash alive while off (codex: the bare command
  -- switches it on)
  if not R:Enabled(cmd) and not tool.slashWhenOff then return NS.Print("%s is off - /bist on %s", tool.name, cmd) end
  if rest == "" and NS.DeckPages and NS.DeckPages.Command and NS.DeckPages.Command(cmd) then return end
  if rest:lower() == "say" then rest = "" end
  if not tool.OnSlash then return NS.Print("%s has no commands", tool.name) end
  tool:OnSlash(R:DBFor(tool), rest)
end
