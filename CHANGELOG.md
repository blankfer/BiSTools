## Unreleased

- **A whisper you answered is read.** Also when you answered in the game's chat: it does not come back as unread.
- **"LF fishing enchant" is a customer.** An enchant that goes on one thing only is understood without naming that thing.
- **A doubtful line is a guess.** "LF skinning knife enchant" or "i have 15 agi on my gloves already" no longer stands in line as a sure customer.
- **The reagent bag counts.** What lies in it is in your bags: for the gold app, for what you can make, for smelting and for how much room is left.

## 2.3.0

**Type it, and the phone does it.** The search bar on the phone's home page finishes names, places, commands and settings while you type. "orgrimmar" shows the way there. "make the phone bigger" finds the setting. One press does it, and home comes back by itself.

**With Power Word: Shell installed it answers questions too,** like "mats for spell blasting". Without it, the search still finds your apps, places and settings.

- **Cards after a battleground.** The top three of each side and one most valuable player. They roll in when the fight is over, and never in a fight.
- **Who killed you, kept.** A KILLERS list in Rivals: how often, where, when last. Add one to your rivals with a press.
- **The rival key tries all of them.** Keep pressing it and it walks through every gold rival until one is near.
- **The phone stays as it is in a fight.** It doesn't fade, you can move it and use it. Only what the game itself forbids is locked.
- **A new character gets the right spec** in the consumables list: it reads your talents.
- **Every recipe says how to get it.** Which trainer, vendor, drop or quest, and the standing it needs.
- **Sealed crates hand themselves in.** Talk to the trader once and every sealed crate you carry is turned in. One press fills the next crate.
- **Hold the phone's side button** and "slide to power off" comes up. Slide it to log out.
- **YES, 5 MIN and NO in Messages can sound like you.** With Power Word: Shell 3.0, they use the words you type yourself.
- **Jobs rings for "strats"** in guild chat, not just "Stratholme" or "strat".
- **A minimap button you can tell apart:** a green arrow instead of a small phone.

**Also fixed**

- The last kill on the lock screen is this character's own, not your alt's, and the raids of Forever count too.
- Every crate has its name, even one the game hasn't shown you yet.
- Your own Hellfire is no longer written down as somebody who killed you.
- Nav puts every town in the right zone. Camp Mojache was in Ashenvale.
- A bubble in Messages is as high as its words, with no empty line under them.

**For addon authors:** ask what somebody wants out of a line of trade chat, or how a recipe is learned. Also: which mats bind, what things are made of, every profession's link, and who killed you. See API.md (version 35).

Close the game completely before you play. New files don't load with a /reload.

## 2.2.0

**You can't ride past that herb any more.** On a Nav trip, the purple ring now lifts off the ground, flies to the plant and opens into two tall brackets around it. The plant itself stays free. Ore too. It only marks what's on your list or your trip, not every node in the zone.

- It breathes, so it catches your eye, and snaps in when you're close enough to pick.
- Under it: the name, how many you got on this trip, and a dot in the game's own skill colours.
- It goes grey when picking will fail: your skill is too low, your bags are full, or you have no mining pick.
- In Mount Hyjal it goes gold when your gloves don't have Lotus Claw. Tauren also see whether Cultivation is ready.
- Don't want all of that? Every piece has its own switch: Settings > Nav > Reticle.

**Nav remembers what grew where.** After a few visits it tells you how often the herb was there: "Dreamfoil 40%, 5 looks". Empty spots count too. It stays on your PC, and you can switch it off or forget it all.

**New letters, easier to read when they're small.** The phone now uses Atkinson, where a 0 has a slash so you never take it for an O. Prefer another look, or the old letters? Pick one on the phone's Look page. A line that's too long gets a little smaller instead of being cut off.

**Also fixed**

- Big bosses on the wallpaper stand in the middle now, not half off the screen.
- A whisper note you cleared doesn't come back when your phones link again.
- Looking up all your missing consumables in TSM's auction window works without clicking its search box first.

**For addon authors:** your addon can now send its own lines between two linked phones, and ask what goes into any recipe. See API.md (version 27).

Close the game completely before you play. New files don't load with a /reload.

## 2.1.0

**Nav takes you round several herbs in one trip.** Farming Dreamfoil and Golden Sansam in the same zone? Type `dreamfoil, golden sansam` and Nav makes one loop through the spots of both. It works for ore too.

- Not sure how it's spelled? Look one up, press ADD, then type the next.
- Type `herbs` or `ore` and Nav offers everything in your zone that your skill can gather. The skill numbers are Classic's, so tell me if one is off.
- The arrow says which one is next. See another one from your list on the way? Nav takes you there first.
- LIST shows what each one gave you. Had enough of one? Press OUT, and the rest of the trip stays as it was.

For herbs and ore you need QuestieDB installed. It comes with Questie, and GatherMate2 adds more spots to it.

**Also fixed:** words that were cut off on a few pages of the phone.

## 2.0.0

You're in a dungeon and a friend whispers for candles. You're out of flasks, your bags are full of cloth, and the zeppelin leaves in a minute. That used to be six addons and a notepad. Now it's one phone.

**BiS Tools is called BiS>OS now.** Same addon, same folder: your settings, your keys and `/bist` stay as they are, and `/bisos` works too. It has a new icon, also on the minimap, and a page of its own in the game's options (Esc > Options > AddOns > BiS>).

**New on the phone.** Each one is a tool with its own switch, and new tools start switched off.

- **Nav.** Type what you want and it takes you there: a mailbox, a trainer, a dungeon's door, a herb. An arrow on the phone, two faint lines on the ground, and boats and zeppelins when there is sea in the way.
  - Farming a thing? It makes a loop, moves on when a spot is empty, and you can draw circles to stay out of.
- **Messages.** Every whisper by person, with their face, and you write back from there. Blue means they have the phone too. "Can you get me 20 candles?" gets a button that takes you to the seller.
- **Phone.** Ring a friend, a guildmate or your group from the green telephone. You talk in the game's party voice, and your microphone stays off until you press it. It rings like a phone: pick harp, bell or wood in the app's settings.
  - Play on two accounts? Link their phones, and whispers, calls, jobs and full bags show on both. You link once; a green link sign by the clock says the other phone is there.
- **Jobs.** Guild chat says "lfm need heals" and your phone rings. ACCEPT whispers them; silence it for five minutes, an hour, or for good.
- **Consumes.** Your raid consumables for your class and spec: on you, missing, or running low. One press uses them, looks them up at the auction house, or takes them out of the bank.
- **Gold.** What a dungeon run was worth, your gold an hour, and the best place to farm.
- **Flipper.** What to buy, make and sell with your professions, and whether it makes money.
  - With Journalator installed it also knows what you paid and how many of a thing you sold.
- **Recipes.** Every enchanting and leatherworking recipe you miss, and the best one to get next.
- **Shop.** For enchanters: one button through each customer, from the invite to the thank-you.
- **PvP.** Your rank, a card for each battleground, and how many more games to the next goal.
- **Town, Mail and Bank.** You walk into a town and one card says what there is to do. Take everything that sold in one press, and put cloth and herbs away in another.

**The phone itself**

- **No other addon needed.** Without Questie, TradeSkillMaster or Auctionator the apps do what they can: Nav still takes you to towns, zones and dungeons. Where something is missing it says so once, and its button shows which addon knows it and where to get it. It never shows a price nobody knows.
- **A store.** New here? Press GET APPS, pick a look and a wallpaper, say what you are and what you like, and your phone is ready. After that, STORE at the bottom of the home page shows what fits you, and every app there is.
  - Each app has a page: what it looks like, what it needs, and what other players get to see through it. GET puts it on the phone, and it can go again.
  - Apps from other addons stand in the same list, always with the addon's name.
- **Notifications.** Worn gear, full bags, a whisper you missed. They grow out of the black pill at the top, and never in a fight.
- **It locks.** Two quick clicks on the home bar and it shows a wallpaper with the time. There are 83, painted for this: some are open, most you earn by playing. Right-click for the next one.
  - Hold right-click on the locked phone to see all of them as small pictures. Point at one for its name, or for what earns it, and click one of yours to put it on.
  - One of them grows. Disenchant 100 dusts, essences and shards and you stand on the heap of all of them. The next ones fall onto it.
  - Three show something live. **Departures** is a station board that counts down the zeppelins and boats nearest you. **Last kill** is the last boss you killed, standing there in 3D. **Wanted** is your worst rival on a poster, stamped when you get them.
- **More in the black pill.** The next spawn while you farm, your dps after a fight, and a griefer nearby. Click it for the rest.
- **Seven old windows are gone:** disenchanting, alts, sounds, the death recap, rivals and pals, the party list and farm. What they showed is on the phone. If you switch the phone off, there is no window for these any more.
- **Looks.** Glass, Cards, Quiet or your wallpaper, each light, dark, or by your PC's clock.
- **Lists glide** and bounce at the end.
- **Every setting is in the phone.** SETTINGS at the bottom of an app is that app's own. The word Settings on the home page is the phone's: how it looks, what rings, its size.
- **Fifteen words instead of thirty-two.** Tools that belong together are one word on the phone's home page: Maps, Workshop, Dungeon, Contacts, Health, PvP, and one named after your class.
  - Open one and its parts stand in a bar at the bottom. A click goes to another part, and next time it opens on the one you used last.
  - Every tool keeps its own switch and settings, and searching for a tool's name still finds it.
- **Pop out, three ways.** Take an app out of the phone and it asks how you want it: a second phone, just enough room for what is in it, or a bar with one line. It remembers your answer for each app.
  - The key next to the x changes it: phone, just enough, bar, and round again.
  - **The farm arrow is that bar now.** An arrow that turns to the next spawn, its mark, how long, how many yards, and TARGET. It stays in sight while you fight. `/bist farm arrow` puts it out and back; if you had the old floating arrow on, the bar comes by itself where the arrow stood.
  - **So is the shop's ticket.** Trade a customer and the shop comes out as a bar under the trade window: who, what, how far along, and the one button. It goes back when the window shuts.
- **The paper tape of the combo tool is gone.** Your procs float up in big letters instead, with the gauge under them. The setting "Proc words in a fight" turns the letters off.
- **Messages:** one whisper is one bubble, one "<" takes you back, and the list is there at once when you go back. Faces of trolls, tauren, orcs and undead stay inside their round frame.
- **The death page no longer goes missing** when the game hides what hit you.
- **What goes on stands in the phone's black pill.** With the phone shut it is a small pill at the top of your screen; drag it where you like, right-click puts it away.
  - On your way with Nav: the arrow, how far, and to what. Click it for the app.
  - When you die: who killed you. Click it to see what hit you. The recap window no longer jumps open (without the phone it still does).
  - A zeppelin or a boat waiting where you stand: where it goes and how long you have. This replaces the card at the top left.
  - With ForeverTransport installed, the rides it has timed count here too.
- **`/bist <tool>` opens that tool's app in the phone**, and again puts it away. `/bist <tool> say` gives the old answer in the chat.
- **Logging out switches the phone off.** While the game counts down for `/camp`, `/logout` or `/quit`, an open phone goes dark with a turning ring. Stand up, and it wakes where it was.
- **Going AFK locks the phone.** The switch is in the phone's settings.
- **CLEAR ALL** on the pulled-down notifications.
- **The phone's size:** the same on every screen, whatever the game's UI scale says. SETTINGS > The phone has a - and a + for SIZE and HEIGHT.
- **One SETTINGS.** In an app, SETTINGS at the foot opens that app's own, and DONE brings you back. The extra tab is gone, so most apps have more room.
- **Everything is in the phone now.** The old tools list, the old options window and the little "BiS> tools" box are gone.
  - The minimap button: left-click opens and closes the phone, right-click its settings. `/bist` alone opens the phone too; `/bist help` lists the commands.
  - What sat in the box is on the phone: the XP buffs on the XP card, TARGET on the Rivals card and in the BG app, invite and disband in the Party app. Your keys keep working.
- **Too many apps? Start over.** Settings > Reset. START OVER takes the apps off and asks you again, like a new phone: a look, a wallpaper, what you like. What your apps collected stays, and is there when you get them back.
  - Or put one thing back: the home screen, the look and settings, or windows you dragged out of reach (they only move now; it used to pop five of them open).
- **One switch for one thing.** Cards for whispers, how long the phone is quiet and whether it makes a sound are all in Settings > Notifications.
- **Other addons can plug in:** API.md has every door, with examples.

**Good to know:** some tools read addons you may already have, and say so when one is missing: Questie and GatherMate2 for places, TradeSkillMaster or Auctionator for prices, Journalator for your own sales. Nothing of theirs is copied. The wallpapers make this a bigger download than before.

## 1.10.0

- **The overlay map shows your group only.** Guildmates' amber dots are gone, along with "Show guild" in the map tab's menu, the "share my spot" switch, and the guildmates on the phone's Map app. No BiS addon sends where you are any more (`/biscomm share` now says so). The zeppelin and boat card keeps working as before.
- **Battlegrounds mark their healers and our MVPs again.** The game changed how it reports a match's running time, so the tool thought every match had "only just started" and never marked anyone. It now works out the clock for itself.

## 1.9.0

- **New: a raid loot recorder.** In a raid with your guild, it writes down every epic that drops, who got it and from which boss. It keeps the last 10 raid nights.
  - Nothing is sent during the raid. Shortly after you leave, guildmates with any BiS addon share what they saw, so everyone ends up with the whole night, even from a raid you weren't in.
  - A short or empty list from someone never erases anything. When two people saw different things, both are kept and marked.
  - Only from raids that are mostly your guild. Pug loot keeps only your own items, marked as your own, and is never shared.
  - Type `/biscomm loot` to see the newest night. `/biscomm loot green` records blues and greens too.

## 1.8.1

- **Totem card: let go of Shift to pick.** Hold Shift over a totem on the card, move onto another one in the pop-out and let go of Shift: it goes on the row and nothing is cast. Shift + click still drops it. In a fight too.

## 1.8.0

- **Every tool is an app on the BiS deck.** Open the deck and each tool has its icon; a click opens it right there. Apps open straight to themselves - no cards to click through first.
- **New: the next quest mob, on one key.** It targets the nearest creature your quests still need, puts a skull on it and pings it, then starts your attack (or casts an instant spell you pick, or does nothing more). Set the key in the game's Key Bindings under AddOns. In a dungeon the same key is BiS> Bosses' FIND; in a battleground it goes for your rivals. The Farm page has a QUESTS tab with what it goes for, in order.
- **The death recap opens small:** who killed you on top, the rest when you move the mouse over it.
- **Battlegrounds: our MVPs reach BiS Healing,** so its deck can show them.
- **Shift-click works** on deck buttons and the totem card.
- **Windows stay under your mouse when you drag them.** On some screens a window could jump across the screen at the grab; the game no longer keeps its own copy of where you put a window, so the spot you choose is the only one.
- **Fixed:** app icons on the deck were sometimes drawn zoomed in or cut off.
- **BiS> Bosses is a phone.** The boss finder is tall and narrow now: the boss in 3D on top with its name, how many are down, in sight and marked in boxes, the list under it, and FIND as the biggest button. A dead boss gets a green tick. It opens right of your character until you drag it.
- **BiS> Bosses: quest targets.** A QUESTS tab lists who your quests need in this dungeon - and outside its entrance, in the same zone (Maraudon's khans, Razorfen Downs' camps and Ambassador Malcin). Click a row to target and mark them; the quest itself ticks the row off. Who in your party is on the quest too shows as initials. Kill quests work alone; with Questie installed, item quests know who carries the item.
- **BiS> Bosses: FOUND works inside.** Inside a dungeon the game hides creatures' names from addons, so a press always said "not in sight". It now knows when it hit without reading a name.
- **BiS> Bosses: the 3D boss goes away in a fight** with the dimmed window, and stays out of screenshots taken with the interface hidden.
- A few bosses go by another name than their fight's (Kirtonos the Herald, Ras Frostwhisper, Gelihast, War Handler Ashka, Overlord Mugg): both are tried. A /reload late in a long run no longer forgets who is dead.
- **New: the totem card** (`/bist combo bar`, or SETTINGS in BiS>totems). BiS>totems' top two rows, small, on your screen over your bars: the imbue and four totems, the Calls, Bring and Recall. A click drops it. Hold Shift over a totem and the others of its kind pop out - in a fight too, the way the game's own totem bar does it; a click there drops that one, and the card's icon drops it from then on. A small tab at the left shows the set-up's dps after each fight and is what you drag it by; with BiS Healing, a tab at the right sends the four totems to its deck. Roll the mouse wheel over a totem (or the imbue) on the card to pick a lower rank you know - cheaper on mana - and an R2 on the icon says so; roll back up for the newest. (The game's totem bar and the Calls only ever take the newest rank.)
- **Processing: smelt your ore.** Ore in your bags shows under SMELT at the top of READY: click to smelt it all, Shift-click for one bar. Stand at a forge. The first click may open Mining for you; then click again.
- **Disenchant glow: the key is yours.** With Gargul installed (it uses Alt) the bags light with Ctrl instead; or pick Alt, Ctrl or Shift in its settings.
- **Processing: click an item to disenchant it** (Shift-click for soulbound gear or gear in one of your sets), and hover it for the game's own item tooltip with what you wear beside it. Soulbound gear sits at the bottom of the list. SKIP moves an item to the new KEEP tab: never disenchanted, out of the list; BACK or ALL BACK there brings it back.
- **Totems move up to their newest rank** (with the combo tool on). After a level (or anything that changes your spells) every Call's totem and BiS>totems' row move up to the newest rank of the same totem, and say so in chat. In a fight it waits for the end.
- **BiS>totems: pick from a pop-out.** Click a totem on the row and the others of its kind pop out over it, the way the game's totem bar does; the imbue too. One click puts it on the row. **Recall** sits next to Bring.
- **Social: world buffs are left out.** Warchief's Blessing, Rallying Cry, Songflower, the Dire Maul tributes, Spirit of Zandalar and the Darkmoon fortunes come from the game, not a person: no more "Someone - NO NAME" rows for them.

## 1.7.3

- **Combo: your party's procs are no longer counted as yours.** In a fight the game hides your weapon speed, and the combo tape fell back to a guess - with a slow weapon, a party member's hits could pass as your swings and procs. Your real speed is now read at the pull. And after each fight the damage meter has the last word: Windfury or Flametongue procs it says weren't yours come off that fight.
- Fights saved before keep their counts - shift-click a row twice in the combo list to forget one that looks too high.

## 1.7.2

- **Windfury ASK: no more false asks.** The shaman's Windfury Totem button now lights only for party members who run BiS Tools (the only ones who can press ASK). Someone without it switching targets quickly no longer lights it up.

## 1.7.1

- **Fixed:** with the Windfury lamp on, the combo's floating proc text could be blocked in a fight (a "protected function" error, BiSToolsComboFloat). The ASK and Windfury Totem buttons no longer hang off the lamp.

## 1.7.0

- **New: the Windfury lamp** (switch on **windfury** in the BiS Tools list, or `/bist on wf`). In a fight with a shaman in your party, a small bar under your proc text: gold **WINDFURY** while a Windfury Totem (or your own Windfury Weapon) is on you, a blinking red **NO WINDFURY!** when it isn't - step out of the totem's range and you see it at once. The game draws it, so it works in the middle of a fight. `/bist wf test` shows it out of a fight; drag it to move it.
- **ASK the shaman for Windfury.** Beside the lamp, an **ASK** button: press it about twice a second, 4 times. Your target flips to the shaman and back, and the shaman's **Windfury Totem** button lights up red with your name and a sound - one click drops the totem. Works in a fight. **Needs BiS Tools on both players**, with windfury switched on. A key can press ASK too: `/bist wf key F`.
- **Combo: forget a row.** Shift-click a combo in the list (it turns pink), then shift-click it again: its fights are gone, the rest stay.
- **Combo: fixed rows with missing totems.** A totem dropped or swapped mid-fight could file the rest of the fight as "no totems" (the game hides the totem slots in a fight). It no longer does.
- **Combo: the bar under the clean proc text names your proc** - FROSTBRAND DUE or FLAMETONGUE DUE when there's no Windfury, in its own colour; no bar with Rockbiter alone.

## 1.6.0

- **SET DECK: try a combo on BiS Healing's deck.** On the combo list's TRY NEXT strip, SET DECK puts the suggestion's imbue on your weapon and sends its totems to BiS Healing's totem boxes, each under its element (fire, earth, air; water is left alone). Right-click any combo in the list to send that combo's totems the same way. Out of a fight only; a chat line says what the boxes now drop, or why it couldn't.
- Needs a BiS Healing that can take totems (its next update). Until then the button is dimmed and a click says so.

## 1.5.0

- **Clean proc text.** For a calm screen: no paper - each swing's procs float up on one line in big letters and fade (WINDFURY +2 in gold, FT +1 in orange, FB +1 in blue, with their icons). No setup, cut or total lines. Switch it in the combo list's SET (proc text style), in the options, or with `/bist combo clean` (`/bist combo receipt` for the paper tape).
- **Windfury due:** with clean proc text and Windfury up, a small gauge under the words fills with each of your swings that doesn't proc (from your own lifetime Windfury rate) and empties on a proc - "any second..." when it's full. Just for fun: every swing is its own roll. Drag it to move the floating text.

## 1.4.0

- **The combo list in icons you can click.** Every imbue and totem shows as its spell icon (names on hover). Out of a fight, click an icon to cast it: the imbue goes on your weapon, the totem drops.
- **TRY NEXT:** the list suggests the combo you have the fewest fights with, from the imbues and totems you know (Flametongue Totem for fire, so every suggestion is a set of 5-minute totems). Its icons are clickable too.
- **The numbers in boxes:** for the combo you click (or the best one) - Windfury, Flametongue and Frostbrand procs as a share of your own swings, your swings, fights, average and best dps, the mobs' level, and you now (crit, attack power, weapon speed and damage). Hover a box for what it means.
- **Higher and lower level mobs:** a new "adj" column - each fight's dps as if the mob were your level (Classic's miss, dodge and glancing rules) - and the list ranks by it.
- **Only your own swings count.** Another player's hits on your target no longer show up as your procs; with no Windfury source up, nothing counts as Windfury; Frostbrand's frost hits are their own proc. After the fight, the damage meter double-checks.
- **The receipt tape in icons:** one short line a swing (Windfury +2, Flametongue +1), your setup as a line of icons, a "BiS> Procs" footer, a small grip to make it bigger, and one CUT per burst of totem drops.
- **Resize the list by its corner.**
- **Fixed:** an error when resizing the list during a fight.

## 1.3.1

- **Proc text is now a receipt tape.** A small strip of warm paper under the combo card prints each proc as it happens (`0:12  +1 EXTRA HIT`, `FLAMETONGUE`), newest at the bottom, the paper rolling up. It starts with your imbue and totems; when the fight ends it prints the total and what it was made of (`4  FLAMETONGUE`, `1  WF IMBUE`). After 30 seconds with nothing new it tears off and is tossed aside (and once in a while it jams). Scroll back through the whole fight with the mouse wheel; drag it anywhere out of a fight.
- **Switch mid-fight:** drop a new totem or change your imbue and the tape prints a CUT with the new set. The fight is filed under whatever was up the longest, and the card says "(mixed)" when something else was up for a good part of it.
- **The weapon's Windfury alone reads +2** even when the game splits its two extra swings.
- **The card grows to fit** a long combo, and its procs say how many were Windfury and how many Flametongue.
- **Fixed: proc text often stayed blank.** Forever hands out hits in small batches, so the extra swings land up to half a second after the swing. Hits that close now count as one proc.
- **Fixed: the combo list closed on every reload,** and went back to the middle of the screen. It now comes back where you left it.

## 1.3.0

- **NEW: which imbue and totems hit hardest.** Turn it on with `/bist combo` (it starts off). After each fight a small card shows your weapon imbue and totems (for example WF · SoE · GoA), your damage per second, and where that combo ranks. Click it for the full list: every combo you've fought with, best first, in columns (imbue, fire, earth, air), with how many fights each is based on. Click a combo to see its last fight spell by spell, so the weapon's Windfury and the totem's show apart now that they stack on Forever.
  - **Damage per second over the time you're actually swinging**, not the whole fight: a mob that runs away in fear, or a wait between pulls, doesn't drag the number down. Your swing rhythm tells it; the card says "19 of 22 s swinging".
  - **Proc text while you fight:** "+1 extra hit" (Windfury Totem), "+2 extra hits" (Windfury Weapon) and "Flametongue" rise above the card's spot as they happen. Read from hits landing in the same instant, so in a group another player's hit can now and then read as one.
  - **SET** on the list: the card and the proc text on or off, the shortest fight counted, the list's width and height, RESET. `/bist combo why` says why a fight wasn't kept.
- **NEW: griefers.** Right-click a player of your own faction and pick **Add griefer...** - it asks why ("ninja looted the belt"). From then on you're warned when they come into view, join your group, invite you, or talk near you: a red line, a sound, and a small card with who, your note, and where you are. `/bist rivals griefers` lists them; `/bist rivals grief Name Surname - why` adds one by name. Each warning comes at most once every five minutes per person, and each part has its own switch.
- **Fixed: the farm's voice line was a whisper on Forever.** The skull's spoken mark name now plays at full volume.
- **The ride card knows Forever's Tanaris - Riverglades boat.**
- **Fixed: a gamepad could get "action blocked" with BiS Tools running.**

## 1.2.1

- **The tools box docks around BiS Healing's radar.** With the radar look up, shift-click on the box's header walks it right, below, left and above the radar - clear of it, not on top of it - and it follows when you move or resize the radar. Auto puts it on the right, or the left when the right would run off your screen. Needs BiS Healing 1.4.0; with classic or cockpit it docks to BiS> now as before.
- **Fixed: some XP food never got its button.** Food whose details the game hadn't loaded yet at login (Bristle Whisker Catfish, for one) was written off as "not XP food" for the whole session. It now waits for the game to load it and looks again.

## 1.2.0

- **BiS> processing button: Enchanting only, and out of TSM's way.** The button on the profession window now shows only when your Enchanting is open - not on First Aid, Cooking or the others, and not on the page that lists all your professions. It sits just left of TSM's button instead of under it, so both can be clicked.
- **Retired: the threat beta and the pup finder** (Arn, 9 Nov). `/bist threat` and `/bist pups` are gone, and so is the pups button on the tools box. Your other tools and settings are untouched.

## 1.1.0

- **Fixed: BiS> processing could stick to your mouse.** If a fight started while you were dragging the window, it was put away with the drag still on, and when it came back after the fight it followed your cursor. A fight now ends the drag first. The hoard window, closed with Escape mid-drag, lets go too.
- **Fixed: the BiS> tools box and the summon list could stick to your mouse.** Both hold buttons the game locks during a fight, so if a fight started while you were dragging one, letting go of the mouse did nothing until the fight was over. Now the drag ends the moment the fight starts, and the window stays where it was.
- **For other addons:** `BiSToolsAPI.FoodNow()` (API version 7): the food the XP buttons would show right now, by the same rule. BiS Healing uses it.
- **BiS> Codex counts dungeon creatures you've met.** Inside a dungeon the game hides which creature is which, so the Codex wrote down the loot but never counted the meeting. It now knows them by name instead, and a corpse you loot counts as met. Runs you'd already done are caught up once, from the loot they left behind.
- **BiS> Codex, after dark: the book full screen.** Press FULL on the Codex (or type `/bist codex full`) and you're behind the wheel at night, with the creature standing in your headlights on a wet road and its name in pink over the night like an opening title. Drag it to turn it; switches on the dash make it stand, attack, cast or fall.
  - **Rear-view mirror:** the page you read before. Click it to go back.
  - **Sun visor:** what it was seen to drop, clipped up like tickets. Shift-click one to link it.
  - **Gauges:** its level, how many of this place's bosses you've met, times met on the odometer, and BOSS / ELITE / MET lamps.
  - **The radio is the index.** The tuning band is A to Z, the green display is the search, the knobs turn the atlas's pages, and the presets are Contents, Dungeons, Raids and Index.
  - **The road atlas** on the passenger seat is the dungeon's page: its creatures on a dotted route in room order. Click one to drive to it.
  - **Turn the key to close** (Escape does too). It closes when a fight starts and doesn't open in one. The window comes back where you were.
  - It fits any screen: one 16:9 picture, scaled to fit.
- **BiS> Codex has every boss.** The Codex only knew the creatures from ADVENT, so dungeons were missing bosses (Wailing Caverns had no Kresh, Lord Pythas or Verdan). Now every boss the game lists for each of its 25 dungeons and the Molten Core is on the plate, 120 more, in the game's own order. Skum, Gilnid, Gelihast, Plugger Spazzring and Guard Mol'dar are marked as bosses too. A few of the new bosses have no model number yet and are drawn by their creature number instead.
- **For other addons:** `BiSToolsAPI.BossFace(name)` (API version 6) - a boss's creature and model by its name, from the boss finder and the Codex. BiS Memories uses it to draw dungeon bosses on their postcards.
- **BiS> bosses, a boss finder.** Walk into a dungeon or raid and the list of its bosses comes up, in the game's own order, each with the raid mark it will get (skull first, then cross, square, moon...).
  - **Click a boss** to target it and put its mark on it. Shift-click also pings it for your party. If the boss isn't nearby, nothing is marked and you keep your old target.
  - **MARK ALL** looks for every boss and marks each one it finds. A long list takes a second or third press, and each press carries on from where the last one stopped.
  - **FIND** goes one boss at a time, the ones in sight first: targeted, marked and pinged. `/bist bosses key F7` puts it on a key.
  - **A cockpit to watch it on:** a gauge whose needle climbs as bosses go down, a strip with one light per boss (green down, gold in sight, purple marked), and a screen with the boss in 3D over a synthwave sunset.
  - A boss is ticked off when its fight ends, and its mark passes to the next one. Leave and come back within the hour and it's the same run; RESET starts a new one. During a fight the window stays where it is, like a quiet cockpit screen: faded almost away, nothing moving, and clicks go straight through it to whatever is behind, and one gold line saying the keys are locked. It wakes up when the fight ends.
  - **It stays put:** Escape no longer closes it (in a dungeon Escape gets pressed all the time, to drop a target or stop a cast); its x, the skull button or `/bist bosses` do. If it was open when you died and released, or hearthed out, it comes back when you walk back in. Close it yourself and it stays closed.
  - **No more "blocked" errors when a boss dies mid-fight.** The list updated by showing its buttons again, which the game forbids during a fight. Now the words change at once and the buttons wait for the fight to end.
  - **Fixed a lock-up:** if a fight started while you were dragging the window, it kept hold of your mouse and nothing could be clicked, not even to quit. A fight now ends the drag first.
  - **It opens where you left it.** Drag it somewhere and it comes back there, even after a reload. "Reset window positions" puts it back in the middle.
  - It knows every dungeon and raid on WoW Forever (43 of them, 335 bosses), from the game's own data. Fights of several, like The Seven or Ring of Law, are listed and ticked off but never targeted.
  - Starts off; switch it on in the Hub or with `/bist on bosses`. Short word: `/bist boss`. Options: open by itself in a dungeon, and a skull button in the BiS> tools box.
  - For other addons: BiSToolsAPI version 5 answers `Bosses` and `BossesShow`.
- **BiS> Codex, an illustrated book of creatures.** `/bist codex` (or the Hub) opens a two-page book set inside a cockpit panel: a Contents page by volumes (I Dungeons, II Raids), each dungeon's plate of its creatures in 3D with numbered captions, and a page for every creature - its model (turn it, or play its stand, attack, cast and death moves), a data plate (level, type, rank, where it lives, its creature and model ids, how often you have met it), its abilities in the game's own words, and what you have seen it drop. An A to Z index and a search by name cover every creature in the book.
  - **Everything comes from the game.** BiS Tools ships only the creatures' ids; their names, the spell texts and the models come from your game client, and nothing is copied from a website.
  - **It learns as you play** (while the tool is on): every creature you target or see a nameplate of joins the book with its level and type, the spells you see it cast, and the loot you take from its corpse.
  - Starts off; switch it on in the Hub or with `/bist codex`. `/bist codex <name>` searches, `/bist codex <creature id>` opens that page. Short word: `/bist cdx`.
  - For other addons: BiSToolsAPI version 4 answers `CodexCreature`, `CodexDungeon`, `CodexShow` and `CodexName`.

## 1.0.3

- **Fixed: the XP food button kept turning into the sleeping bag.** The bag (and the camp tent) talk about experience in their own text, so the food button took them for XP food - and using the bag while fed made it "your" food. The food button now only ever holds real food; the bag and tent keep their own buttons. If an older version had already saved the bag as your food, it is forgotten.

## 1.0.2

- **The pup finder starts off if you're updating from before 1.0**, like every other new tool. 1.0.0 switched it on for anyone who already had BiS Tools, because it treated a tool they'd never had like one they'd left on. If you already have it on, it stays on - turn it off in the Hub (or `/bist off pups`) if you don't want the button while you fly.

## 1.0.1

- **The "Target a rival" button only shows when it can matter:** while you're flagged for PvP, inside a battleground or arena, or for 5 minutes after a fight with another player (a duel counts). Out questing, unflagged, it stays out of your way - your rivals are still remembered, and it comes back the moment you flag or fight.

## 1.0.0 - Forever 1.0

- **A quiet start.** A new install now starts with **every tool off** - no sounds, no windows opening by themselves, nothing on your screen until you ask for it. Left-click the minimap button for the tools list and click the ones you want (or tick them in the options). Already using BiS Tools? **Nothing changes for you** - every tool and setting stays exactly as you had it.
- **The tools you switch on later start quiet too:** the farm window waits for a click instead of opening at every login, the summon nag, the rival ping and the guildmate / recruit crests start off (each has its own tick in the options).
- **A dashboard in the game's options.** Esc > Options > AddOns > **BiS>** > **BiS> Tools**: every tool down the left with its lamp, the one you pick on the right with a big ON/OFF switch, what it does in full words, a button to its window and all its settings as big rows. Point at anything and the strip along the bottom says what it does. The BiS> front page shows "N of 15 tools on".
- **Minimap button, same as every BiS addon:** left-click = the tools, right-click = the options window (right-click again closes it), drag = move.
- **Fixed: the XP food button could go missing for a whole session** after a slow login, with the food right there in your bags. The food you were seen eating now stays on the button, and the game gets another chance to say what a food is.
- **The summon nag listens to the summon tool's switch.** Turn the tool off and the reminder (warning, sound and voice) stops too.
- **Fixed: a Blizzard raid warning error** ("RaidWarning.lua:233 ... tainted by BiSTools"). Rival and summon call-outs now use BiS Tools' own big fading line in the same spot.
- **Fixed: errors from hidden game values** in the summon list (in raid fights, at the summoning stone's tooltip) and the minimap button.
- Rows in the tools list light up under the mouse.

## 0.20.2

- **Which BiS versions your guild runs:** `/biscomm ver` lists every BiS addon around you, who has the newest, and which release is marked critical. Nothing is said unless an update is critical (or your copy is too old to talk to a guildmate's) - then one line, once, never in a fight.

## 0.20.1

- **Clearer windows.** In the options window every button, box and row lights up under the mouse, the window is 20% bigger, and the bottom strip shows which version you are on until you hover a setting.

## 0.20.0

- **The disenchant glow.** Hold Alt with your mouse over your bags: gear you can disenchant glows **purple**, and soulbound gear glows **red**, so you think twice before destroying something you might still want. Works with Blizzard's bags, EllesmereUI and Baganator. Let go of Alt and it's gone. Nothing runs until you press Alt. `/bist off disenchant` turns it off.
- **BiS> processing (enchanting first).** One window lists every piece of gear in your bags you can disenchant, with a Disenchant button on each row. Built like a cockpit page: a skill tape down the left shows your enchanting skill boxed, a red-and-black pole above it for what you can't reach yet, a mark for each skill your items need, and a gold bracket where the game asked for a rod. One line counts what's ready; a line at the foot says what the game said. Opens from the BiS> tools box (when something is ready) or a button on your profession window.
  - **Never the wrong item.** Each row is one exact item. Just before the click it checks that item is still in that slot; if your bags moved, the click is cancelled and the list refreshes. Enchanted items say ENCHANTED, two items of one name where one differs get one SAME NAME warning (ten identical greens get none), a plain click works on gear that isn't soulbound and Shift-click on everything, and right-click hides one item for good. Alt-click is never used, so Gargul's roll-outs are safe.
  - **Names in their quality colour**, and the tooltip follows the row when the list moves after a disenchant.
  - **What you got:** a strip shows this session's dust, essences and shards as icons with counts (hover for all time). It starts fresh each time you open the window, and counts only loot from your own disenchants.
  - **The build in the corner:** the window's title bar shows its version, faint.
  - **The hoard (ALL TIME).** Everything you've ever disenchanted, piled up in a little cave with you on top in 3D. Empty, you sit on the floor; as the pile grows you stand, wave, cheer, and at the end you flex on top of your mountain. Each piece of the pile is the item itself, cut round. Only your own disenchants count, never the mail or a trade.
  - Rows light up under the mouse, the window is 20% bigger, Escape closes it, and the tools-box button only shows in town.
- **Short words for every tool:** `/bist proc`, `de`, `snd`, `ride`, `riv`, `rcap`, `soc`, `sum`, `thr`, `pty`. The long names still work; `/bist` lists both.
- The XP food button no longer keeps a water it learned before 0.19.1: a favourite whose text has not loaded yet is checked again on the next look.
- The camp tent's debuff is confirmed: Boosted Rest (1229451), as the tent button already checked.
- Escape closes the windows; every button and row lights up under the mouse.

## 0.19.1

- **The XP food button never offers water.** Drink while you eat and 0.19.0 could take your water for "the food you last ate" and put it on the button. It now learns only food whose own text gives the experience bonus, and a water it already learned is ignored.

## 0.19.0

- **XP buff buttons, while you level.** Two buttons come into the BiS> tools box when an XP buff needs you, and one click fixes it:
  - **Cozy Sleeping Bag:** when Well-Rested is gone, short of its 3 stacks, or under 10 minutes left, and the bag is in your bags. Rest inside a minute for each stack.
  - **XP food:** when Well Fed (with the +5% from kills that most cooked food gives on Forever) is gone or under 2 minutes left. Any cooked XP food in your bags will do, with nothing to set up; vendor food has no XP buff and is never picked. The XP food you last ate goes first while you have it, then whichever you carry most of. `/bist xp food` + a shift-clicked food sets your favourite by hand.
  - **One stop for both.** You sit down to eat anyway, and the bag tops a live Well-Rested back up to 3 stacks instead of letting it drop. So when it's time to eat and Well-Rested would run low before your next meal, the bag button comes too (once it's off cooldown). And when the bag is due with your food under 5 minutes from low, the food comes too.
  - **Camp Tent, first in the stop.** When the sleeping bag or food button comes up, your Camp Tent (Leatherworking) comes first, if your rested XP is under 5% of a level and neither the tent's own cooldown nor the hour-long debuff from its buff is on. Tent down, then the bag, then eat. It never shows on its own while you quest. It needs a campfire nearby; `/bist xp tent off` turns it off.
  - **The buttons glow.** A gold ring around each one breathes while it's up, so you don't miss it. The game runs the pulse itself, and it stops when the button goes.
  - Out of combat only, nothing at level 60, and `/bist xp` says where both buffs stand. Off in the options ("sleeping bag button", "XP food button"). It costs nothing in a fight and a few calls when your buffs change.

## 0.18.1

- **The death recap shows faces.** Instead of a wall of text, it opens on up to three 3D models: whoever killed you in the middle, the two biggest assists either side. Under each: what they hit you with (the killer: the killing blow itself, "Fireball 312 +40") and how much they did in all, with their share. A player who killed you and is still nearby shows as themselves, gear and all; one who's already gone shows their class icon. Their nicknames are in the card's tooltip. The rest - who hit you, physical or magic, your health, the last ten hits - is one click away behind **details** at the bottom.

## 0.18.0

- **The sound explorer (`/bist sounds`, or "sounds" in the BiS Tools list).** Every sound the game has a name for, in one searchable list: type a word (`bell`, `click`, `chime`) or an id, click a row to hear it. A box plays any sound id the list doesn't name, and another plays your own .ogg from anywhere in your AddOns folder (`BiSHealing\Media\click.ogg`), so you can hold your sound up against the game's. Shift-click to star a sound; `/bist sounds favs` lists your stars with their ids. Everything plays on the sound-effects channel. Nothing runs until you open it.

## 0.17.1

- **Clicking rides in the BiS Tools list always shows something.** After the card's X it used to do nothing at all, with no word why, and with no ride waiting it did nothing either. Now the click turns the card back on and shows every zeppelin, boat or tram from where you stand, waiting or not. It stays up until you walk away, then the card goes back to popping up only when a ride waits. Nowhere near a ride, or inside an instance, one line says where the card shows.
- **A long line on the ride card no longer runs into "timed by".** "Zeppelin to Zephras Isle - here now, leaves in 0:47" wrapped onto a second line that sat on top of the line under it. Each ride's row now grows to fit its text.

## 0.17.0

- **The farm's find sound is off by default.** The whisper ping for "a fresh copy of your mob turned up" kept going off in busy cities. It is now off for everyone once, unless you had picked "always". Want it back: `/bist farm sound first` (or the farm's options).
- **The farm's spawn arrow is off by default too.** The big floating arrow to the next spawn now shows only once you ask for it: `/bist farm arrow on`. Anyone who had switched it on keeps it.
- **The ride card says how sure it is.** Its last line used to say how long ago the ride was timed ("634:12 ago"). Now it says how likely the countdown still is to be right, within 10 seconds: "timed by Chain Healz - BiSGamba - 67% sure", green, gold or red. A fresh timing is 100%; every lap the zeppelin runs since lowers it, faster on routes the clock only learned from rides than on the ones it has measured. Six hours on it says 0%: a server restart resets every zeppelin, and the game can't tell us one happened.
- **RIDE-TRAK: shift-click the ride card.** Each ride gets a little line map right under its announcer, inside the card: here on the left, where it goes on the right, and the zeppelin or boat a gold block moving along it - docked here, on its way, docked over there, coming back - with how long until the next thing happens. A ride nobody has timed yet shows SCANNING. While it is open the card stays up for every ride from here, not only the one waiting, and each keeps its announcer: once his ride has left he tells you when the next one is in. Shift-click again to close it (or `/bist rides trak`).
- **Your face on RIDE-TRAK.** Standing on a platform, your round portrait sits at the dock end of that ride's line; once you're aboard it rides along on the zeppelin or boat. Anywhere else it stays off rather than guess wrong.
- **The announcers' faces are zoomed out a little** - some goblins showed as thin slices. Try your own: `/bist rides zoom 0.6` (0.3 far, 1 close).
- **The Deeprun Tram on the ride card** (with the shared BiS lib's next version). On a tram platform the card says when the tram to Ironforge or Stormwind rolls, timed by your guild like the zeppelins - anyone with a BiS addon who rides it once sets it for everyone. RIDE-TRAK shows both trams on the line, and your face exactly where you are in the tunnel. With BiS Shell installed its own TRAM-TRAK takes the tram, and this card stays out of its way. How sure it is now comes from the shared lib, so every BiS addon says the same number.
- **The ride card has an X.** Close it and it stops popping up - it says how to bring it back: `/bist rides on`.

## 0.16.0

- **Hands-off invites, in the party tool's options** (all off until you turn them on):
  - **accept invites from the guild** - a guildmate's party invite is accepted for you;
  - **accept invites from friends** - character friends and Battle.net friends;
  - **invite on a whispered keyword** - whoever whispers you the word (`inv`, `invite` or `123`, or your own: `/bist party keyword <word>`) gets an invite. **keyword from**: known (your guild and friends) or anyone. You must lead, or be on your own; past five the party becomes a raid by itself.
  - Matched by who people really are, not by first name - Forever has surnames, and two players can share a first name.
- **Inviting more than a party holds makes the raid by itself.** The game counts invites still waiting for an answer, so on your own only four can go out, and a party can only become a raid once someone is in it. Now the first four go out, the rest wait, and when the first person joins the party turns into a raid and the rest are invited. Already in a party, it becomes a raid before the invite that would be the sixth. Invites sent one at a time (BiS Guild's raid-night pop-up) count too. If nobody joins within two minutes, the waiting ones are dropped with a line saying who - press Invite again.
- **You show up in FojjiCore's windows.** A party member running FojjiCore now sees your level and experience in its Experience window and your campfire in its Campfires window, instead of "No Addon" (the shared BiS lib, version 16 - quiet if you run FojjiCore's Dungeon Journal yourself, which says the same).

## 0.15.0

- **The ride card.** At a zeppelin tower or a boat dock - or in its capital: Orgrimmar, Thunder Bluff, Undercity - a little card pops up at the top left while a ride waits at the dock: "Zeppelin to Grom'gol - leaves in 0:58". It hides again when the ride leaves. The clock is your guild's: anyone with a BiS addon who rides one times it, and everyone in the guild gets it; the card's last line says who timed it. Options under **rides**: the card on or off, **all rides** (every ride from here, coming and going), who timed it, its place (drag it anywhere). `/bist rides` lists the rides from where you stand.
- **For other addons:** BiSToolsAPI version 3 adds `Rides(map)` and `RideCard()`.
- The shared BiS lib is version 15 (the ride clock).

## 0.14.0

- **Fixed: the Friends list blamed BiS Tools for a blocked action** ("tried to call the protected function SearchFriends()"). BiS Tools no longer adds its lines to menus opened from the Friends list. To add a friend as a pal or rival, right-click their name in chat or target them.
- **A friends picker in the party window.** The new **friends** button lists your friends who are online, and your Battle.net friends playing WoW on your side. Click one to put them on the party list, and click again to take them off.
- **Guild online, in rivals & pals.** The rivals & pals window has two tabs now: **rivals**, and **guild online** - everyone in your guild who is on. Right-click a guildmate to add them as a pal (or take them off), or to whisper them.
- **The recruit crest.** With BiS> Nebbinator 4.0, anyone your guild is recruiting wears a gold version of the guild crest under their nameplate, and a line in chat says who in the guild is talking to them - so you can put in a good word. Option: "recruits (gold crest)".
- **Social:** `/bist social why` lists the last five buffs that made you wave, not just the last one.
- **For other addons:** BiSToolsAPI version 2 adds `IsRival(name)` (BiS Memories uses it to keep a picture when a rival kills you).

## 0.13.2

- **Every tool in the BiS Tools list opens and closes the same way.** Click a tool to open its window, click it again to close it. Some used to close and some only opened. Shift-click still brings a window to the middle of the screen. **social** and **bg**, which have no window, open the options where their settings are.

## 0.13.1

- **BiS addons can talk to other players on Forever again.** The game wrongly says addon messages are restricted, and the shared BiS code believed it, so nothing this addon sends to other players went out. It does now - and your guild's BiS Guild map shows where you are (outside instances; `/biscomm share off` turns that off).
- **Names with surnames work.** The shared code now uses your whole "Name Surname": you no longer show up twice on your own guild map, and party members with surnames are recognised.

## 0.13.0

- **Disband takes a shift-click**, like Invite, so you can't leave the group by mistake. A plain click only says how. Both the button in the BiS> tools box and "disband" in the party window; `/bist party disband` is unchanged.
- **The party window's invite checks first.** It no longer sends straight away: the little progress bar runs, then the list shows who'd be invited, by class, with an x on each. Guildmates and friends who are offline sit apart at the bottom and aren't invited; anyone outside your guild and friends list (the game can't say if they're on) is listed under Unknown; Refresh moves anyone who has logged on since up into the list. Then Send.
- **Pick several ranks.** In the guild view a click ticks a rank instead of inviting it. Tick Officer and Raider, press invite, and both ranks' people come up on one list, an x on each.
- **One list, added to.** With the invite list open, inviting your party list or ticked ranks adds them to it - nobody twice, one Send - and the top says what came in ("added <Officer>: 2 new").
- **The party window shows classes.** Names are in their class colour (from your group, guild or friends list), grey when offline, and whoever is with you now has a faint green bar.
- **No more "clear" button in the party window** - one click emptied the whole list. Take names off with the x beside each; `/bist party clear` or the button in the options still empties it on purpose.
- **When you last grouped.** Each name on the list shows how long since you were last in a group together ("3d", "5h"), and hovering it shows the day and the zone. BiS Tools keeps this itself, from today on, while the party tool is on.

## 0.12.0

- **BiSToolsAPI - other addons can use your party list's invites.** BiS Guild's raider terminal hands its raid lists to the confirm list (by class, an x per person, the inviting box, refusals in red). Nothing in it can change your settings; with the party tool off it simply says so.
- **Refresh you can see.** The confirm list sweeps back in line by line, the button reads "Refresh...", and the top says what changed for a few seconds ("2 new, 1 joined you", or "no change"). It also works now on a list that came from your party list or from another addon - whoever joined you moves down to "already with you".
- **Every button lights up under the mouse** - Send, Refresh, Close, Cancel, and the party window's buttons - so you can tell it's clickable.
- **`/bist pal <name> <surname>`** adds a pal without targeting them; type it again to take them off.
- **Shift-click** the tools-box Invite to open the party window and look the list over first. The row under the mouse lights up; the window's toggle reads party / guild.
- The addon list shows **BiS>Tools**, like its category.

## 0.11.0

- **A party list (new tool, off until you switch it on: `/bist on party`).** Your usual group, in its own window: click "party" in the tools list or type `/bist party`.
  - **Fill it** with "save" (whoever you're grouped with now), by typing a name, or with **Add to party list** on any friendly player's right-click - in the world, in chat, or in your Friends list (a Battle.net friend adds the character they're playing).
  - **Invite** asks everyone on it who isn't with you yet; **disband** clears your group (or leaves it, if you're not the leader). Invites go to the whole name, surname and all - that's how WoW Forever finds a player.
  - **guild** lists your guild's ranks: click one and it reads the roster, then shows everyone online with that rank, **by class, with an x** to leave out who isn't raiding tonight. **Send** invites them - and the list stays open: it rebuilds as people log on or join, so the next wave is one more Send. **Refresh**, **Close**.
  - **The inviting box**: a little loading window talks you through the invites and shows the game's real answers - received, declined, already in a group, can't find. Drag it where you like; switch the show off in the options if you'd rather not.
  - **In the BiS> tools box**: green Invite (shift-click - it opens the list to look over first; never shown in battlegrounds) and red Disband.
- **One BiS section on right-click menus.** Every BiS line - pal, rival, party list, "Track in farm" - now sits together under a "BiS" title, the way the game groups its own.
- **The overlay map shows where you are**, Diablo style: the zone and subzone in capitals in its corner.
- **Newly explored places fill in at once** on the overlay map - no more closing and opening it.

## 0.10.1

- **The overlay map fades out at its edges** instead of ending in a hard box, so it melts into the game. Your arrow and the dots stay sharp. (A new file: restart the game once after updating, a /reload won't pick it up.)
- **Capital cities lose their empty parchment.** A city map is one painted picture, so each of the six capitals now has its own measured frame - the empty paper and most of the crest go, the city and its name stay.
- **No more torn paper edge** around any map, and the map's name banner at the top is never cut off.
- **A faint line marks the map's tab** while it's hidden, so you can always find where to grab it.
- **"No map for this place"** (inside dungeons) sits in the map's corner under the tab, not over your character.

## 0.10.0

- **Your guild on the map.** Guildmates running any BiS addon show on the overlay map as small amber dots with their first names, on the zone you're looking at (your group keeps its class-coloured dots, and nobody is drawn twice). "Show guild" in the map tab's right-click menu hides them.
- **Sharing your spot is on by default, and one switch rules every BiS addon**: "share my spot" in the map options, or `/biscomm share off` / `on`. It's sent only while you move - every 15 seconds in a small guild, 30 with more than 20 online, once a minute past 50 - and never from inside an instance.

## 0.9.0

- **An overlay map, Diablo style.** Give it a key (Key Bindings > AddOns > BiS Tools > Overlay map - Alt+M works well) or type `/bist map`, and a faint map of your zone sits over the game. Clicks go straight through it, so you keep playing and fighting.
  - **It sits top-left** and hangs from a small tab that only shows when your mouse is over it - drag the tab to put the map anywhere; `/bist map reset` puts it back.
  - **Right-click the tab** for a quick menu: Show group, Lock map, Show all of the map, Grey, Opacity and Size with - and +, and All settings.
  - **Your arrow** in gold, turning as you turn. **Show group**: your party and raid as dots in class colours, with their first names.
  - **What it shows**: all of the zone (the explored parts painted over, as on the world map), or only what you've explored - the rest stays see-through and fills in as you go. A city is always shown whole.
  - Defaults: all, grey, 30% of the screen, 50% solid. A dotted trail of where you walked is there too, off by default.
- **Pals from the Friends list.** Right-click a friend and "BiS: add pal" is there - a Battle.net friend is added by their character's name, not their BattleTag. Same faction is a pal, the other faction a rival; when nothing says friend or foe (a name in chat), you get both lines and pick.
- BiS Tools has an icon in the addon list (a wrench).
- The shared BiS channel no longer hooks the summon popup on Forever, where hooking Blizzard's code can break it until a restart.

## 0.8.0

- **The death recap, remade** (the BiS shape, 1.43:1): the three cards, then **who hit you** - a bar per attacker with their damage and share - and **what kind** (physical or magic, and which school), your health across the hits, all ten hits in two columns, and the total. The rivals list is no longer tucked under it.
- **Rivals & pals have their own window**: rivals on the left (gold, the guild's, silver), your pals and the surnames you crown on the right. `/bist rivals`, the rivals & pals row in the tools list, or "rivals >" on the recap opens it; `/bist rivals list` still prints them in chat.
- **Your own side's MVPs**: in a battleground, your team's best healer and best killer wear a **>MVP<** tag - the same white box, the word in gold - read off the same scoreboard as theirs.
- **Marks above the nameplate, if you like them there**: "mark spot" under bg - on (on the body, under the nameplate) or above (on top of the nameplate, over the name). "mark height" nudges from either.
- **The minimap button sits on the minimap's edge, whatever its size.** It was placed for the default map, so on a bigger one (a minimap addon, or a scaled-up map) it landed inside; it now measures the map, and moves again when an addon resizes it after login.
- **The saber button in the tools box: left-click targets, right-click marks.** A left-click now only targets one of their marked players (nearest first); a right-click reads the scoreboard and marks them.
- **A pal nearby, a small note**: when one of your pals comes into view, out of combat, a green "<3 *Name* is nearby" in chat - once every ten minutes each, no sound. "pal nearby note" in the options switches it off.
- **Rivals & pals get the same preview**: hover the crosshair, sound, pal note, guild rivals or guildmates settings and your two characters wear a rival's crosshair (in the style you pick) with a surname crown, and a pal's heart with the guild crest.
- **See the marks on yourself before a battleground.** Hover "mark look", "mark size" or "mark height" in the options and a panel rolls out beside the window: two 3D models of your own character, a nameplate over each, wearing the healer mark and the killer mark - redrawn as you click through.
- **A sixth battleground mark: the tag.** A white box with **>Healer<** over their top healers and **>Killer<** over their top killer - white arrows, a red word, nothing behind it. "mark look" in the options, under bg.
- **Rivals & pals are their own tool.** A row of their own in the tools list, their own settings section in the options (sound, crosshair, guild rivals, guildmates, the target button) and their own commands: `/bist rivals`, `/bist rival`, `/bist pal`, `/bist pals`, `/bist surname`. Switching the death recap off no longer turns them off; switching rivals & pals off takes every crosshair, heart, crown and crest down but keeps your lists. Clicking a killer on the recap still makes them a rival, and the old `/bist recap rival` commands still work. Your rivals and pals are where they always were - nothing to set up again.

## 0.7.0

- **Battlegrounds: their healers and their top killer, marked** (new tool `bg`, on by default, battlegrounds only). The enemy's **top three healers** wear **white crossed sabers** on them, and their player with the **most killing blows** wears **red** ones - glowing and pulsing, right on the body under the nameplate. Forever hides the scoreboard's numbers mid-match, but it still sorts by them: BiS Tools reads the order, every 10 seconds while your scoreboard is closed (never while you're looking at it). Nothing in the first 90 seconds, while everyone is still at 0.
  - **A saber button** in the BiS> tools box (battlegrounds only): one click **targets** one of the marked players - those near you first - and reads the board right then. Also a **"BiS> mark"** button under the scoreboard window, and `/bist bg mark`.
  - **It remembers** their healers and killers across battlegrounds - a known healer is marked the moment they show up in your next one. `/bist bg why`, `/bist bg forget <name>`, `/bist bg clear`.
  - **Five looks** - X, saber, arrow, diamond, corners - with **size** and **height** settings under "bg".
- **Rivals are enemies; pals are friends.** A friendly player can no longer be made a rival or wear a rival's crosshair. Instead, right-click a friendly player for **"BiS: add pal"**: a little **green heart** over them, out of combat. A rival named "Terry Lin" no longer marks a "Terry Daviss" - whole names and player IDs are checked.
- **A whole surname at once**: `/bist surname Foreverpvp` - everyone named "*something* Foreverpvp" gets a small **gold crown**: enemies any time (one call-out a minute for the whole surname, not one per player), friends out of combat. The same again turns it off.
- **Battleground rivals are for that match**: a rival you add inside a battleground is let go when you leave - unless they kill you 10 times in that match, then they're kept for good.
- **Guildmates wear a small guild crest** instead of the plain +.
- **Shorter commands**: `/bist rival`, `/bist rivals`, `/bist pal`, `/bist pals`, `/bist surname`.
- **Thank-you emotes now catch a re-cast buff** (someone refreshing a Blessing of Kings you already had), and `/bist social why` keeps its real answer instead of "nothing new on you".
- **Options windows**: every setting says what it does in a help strip at the bottom when you hover it; windows are the BiS shape (1.43:1) with settings in even columns, and two BiS windows no longer open on top of each other.

## 0.6.0

- **Adding a rival in a battleground: a "+" button** appears in the BiS> tools box in battlegrounds and arenas - target an enemy player and click it ("-" takes them off again). `/bist recap rival` does the same from a macro. Inside battlegrounds and dungeons the game's right-click menu breaks if an addon adds a line to it, so BiS Tools no longer adds one there; out in the world "BiS: add rival" is still on the menu, now on target and focus menus too (players only). A rival saved as just "Grape" is still found as "Grape Sprite". `/bist recap why` says which menu opened last and what the rival line decided.
- **Threat marks - BETA, off by default** (new tool; turn it on with `/bist on threat`, then `/bist threat` opens its window): what each mob's threat is doing, on its nameplate.
  - **Tank:** purple on you, grey on another tank, red and flashing on a non-tank, orange as a groupmate closes in on a mob you hold. Yellow out of combat if you want it (off by default).
  - **DPS and healers:** nothing until your threat on a mob reaches 60% of a pull, then it fades in yellow -> orange -> red; it flashes only from 95%, and when it turns on you.
  - **Three looks:** a bar down the **left side** of the plate (default - readable when plates stack), a small **glow** down the sides and under it (open at the top, so the name stays clear), or your **crosshair**. Drawn beside the plate, so it works with any nameplate addon.
  - **The window:** pick the look, tank or dps (or auto), switch each situation on or off, pick each colour from a palette, set where it starts showing and where it starts flashing, preview it on a fake plate, reset the colours.
  - Ideas from the guild. A crowd-controlled mob cannot be shown: the game hides a mob's debuffs in combat.

- **Farm a mob from its right-click menu**: right-click a mob's portrait and pick **BiS: track in farm** - no typing its name, no killing one first. On the mob you are already farming it says **BiS: stop farming**. Only on mobs you can attack, never on players.

## 0.5.1

- **Which button is which, at a glance**: in the BiS> tools box the farm's skull has a **purple** edge (mobs) and the rival button a **red** edge with **crossed swords** (players) - the same colours as their crosshairs.

- **The BiS> tools box's bar looks like every other BiS> bar**: the family prompt (purple BiS>, the word, the blinking _) at BiS Healing's size and height.

## 0.5.0

- **Death recap.** When you die, a BiS window opens: the **killer** in the middle and the two biggest **assists** either side, each with their damage and share, the killing blow and its overkill; your **health** falling across the last hits, gold on crits; the **hits**, newest first; and "306 damage in 6.0 seconds". Mobs are grouped by who they really are - Forever gives a mob a new nickname on every hit. It closes when you are back in your body; `/bist recap` opens your last death again; "open when you die" in the options. Costs nothing until you die. Killed by players: their names in **class colour**, each card says what they mostly hit you with ("Arcane Shot 281"), and when more damage landed than you had health, it says you healed through some of it. **Click a player's card to make them a rival** (click again to undo) - the PvP tracker will watch for them; a rival who kills you again is counted. `/bist recap rivals` lists them, `/bist recap forget <name>` drops one.
- **Rivals drawer and tracker.** The **+** on the recap opens every rival: **gold** = hunting, **silver** = remembered and quiet; click to switch, shift-click to forget, with how often they killed you and where you last saw them. When a **gold** rival comes into sight - their nameplate, your target, your mouse - you get a raid-warning "Rival nearby: name", a sound (switch in the options) and the zone, at most once a minute each. Costs nothing while nobody is gold. A gold rival in nameplate range also gets **red rails down both sides of their body** (half the nameplate's width, centred) under the nameplate, a tick in at the middle of each, pulsing - pinned to the nameplate, so the game carries them as they move; gone with the nameplate, or when you send them to silver.
- **Rival target button.** A small button (right-drag to move) appears while you have gold rivals: one click targets one that is in range, the most recently seen first - `/target` for each, the way you would type it. `/bist recap key F6` binds it to a key; "rival target button" in the options hides it. A rival who turns gold mid-fight is added when the fight ends.
- **Crosshair styles.** "crosshair" in the options (or `/bist recap style <name>`): **rails** (the default), **L** (corner brackets), **aim** (a scope sight), **box** (an outline). A rival already on screen is redrawn at once, so you can compare.
- **Social: a thank-you for buffs.** A friendly player buffs you, out of combat: a random friendly emote at them (thank, hug, kiss, cheer, bow, salute). 2-5 minutes between emotes, never the same person twice in ten, groupmates left alone unless you ask. **Off until you switch it on**: `/bist social on`. `/bist social why` says who it saw and why.
- **Crosshair "none"**, and a "needs nameplates on" line in the options with a button that turns enemy nameplates on.
- **"stop showing this"** at the bottom of the recap: it stops opening when you die (and offers "show when I die" to bring it back); `/bist recap` still opens your last death.
- **The Tools list and Options window are 20% bigger.**
- **Fixed: the minimap icon going dark after a click** under EllesmereUI's minimap collector (its black backing was lifted over the icon); and the icon now sits where every other addon's does, above the button's backing.
- **Eight crosshairs.** Besides rails, L, aim and box: **scope** (posts, thin lines, range ticks, a dot), **drop** (a chevron over a little ladder), **chevron** and **tee**. "crosshair" in the options is a stepper now - each step redraws a rival on screen.
- **Purple crosshairs on mobs.** The mob you farm, and the mobs RestedXP's guide has on its Active Targets, wear the crosshair too - in purple (players are red). Only clean copies (alive, not tapped by someone else). Farming something else, or the guide moving on, takes the old ones down. "crosshair on the mob" in the farm options.
- **The BiS> tools box.** The farm's target button (with the skull) and the rival target button live together in one small box, each shown only when it has something to do. With BiS Healing's "BiS> now" up, the box docks beside it and moves with it - to its right, or below it when the right would cover the healing grid. Its header works like BiS> now's: **drag** it anywhere (it stays where you drop it), **shift-click** to send it round BiS> now (auto, right, below, left, top).
- **Guild rivals.** "BiS: add guild rival" on the right-click menu puts a player on the whole guild's list (everyone running BiS Tools learns it). A guild rival in sight wears an **amber** crosshair - yours stay red - and your addon tells the guild where you saw them, once a minute at most; the drawer shows them in amber with "seen 1m ago, Tarren Mill (Tyrone)". Click a guild row to make them yours, shift-click to take them off the guild's list. "guild rivals (amber)" in the options turns it off.
- **Guildmates in passing.** Alone (not in a party, raid, battleground or arena), a guildmate's nameplate gets a small teal **+** - no sound, no text. It goes the moment you group. "guildmates (+, alone)" in the options. Needs friendly nameplates on.
- **"BiS: add rival" on the right-click menu** of an enemy (or any player, a name in chat, a party or raid member): adds them as a gold rival with their class; "BiS: remove rival" when they already are one. Never in the guild roster menus. `/bist recap raw` prints exactly what the game recorded.

- Res claims (RezComm minor 4) are never sent into the chat lockdown, and a claim the game asks to retry is sent once more.

- Shared messaging library updated (LibBiSComm minor 10): after a boss, when the game lifts its chat lockdown, BiS addons say hello again so group lists stay current; it respects a realm that blocks addon messages, picks the raid channel only when the game confirms you are in a raid, and ignores anyone flooding it.

## 0.4.0

- **Lighter while you farm.** The Spawns window no longer keeps rebuilding itself after you close
  the farm window; the arrow turns 20 times a second but works out its spot 4 times a second;
  sweeping the mouse across a pack starts one scan, not one per mob.

- **Your farm spots on the minimap and the world map**, each wearing its own raid mark - bright
  when it is up, dim while it waits to respawn; hover for the mob, the kills and the time left.
  `/bist farm pins off` hides them. Drawn with HereBeDragons, the library Questie uses (BSD; see
  `Libs/THIRD-PARTY.txt`).
- **A big floating arrow, RestedXP-style,** to the spot most likely up next: what is up
  first, then what is due soonest by its learned respawn time, then the one killed longest ago.
  Its mark (or #number) and timer under it, then the distance. Drag it anywhere; it shows only
  while you farm a mob. `/bist farm arrow off` hides it.
- **RestedXP's Active Targets in the farm window**: whatever your guide step wants killed shows
  under your own kills, tagged RXP; click one to farm it. It follows the guide as it moves on.
  `/bist farm guide off` hides them. Needs RestedXP installed; without it nothing changes.
- **Nothing runs out of the windows**: the Spawns window's empty lines were too long for it. The
  test suite now measures every line of text against its window.
- **Every spot is on the map now**, not only the eight that have a raid mark: the rest are gold dots.
- **Clicking the farmed mob again clears its pins and the Spawns window**; clicking it back brings
  them back. What the spots learned is kept - the window's `r` button is what forgets a mob.
- **The farm key hands out the next mark**: skull, then cross, square and down, remembering which
  mob has which; a kill frees its mark.
- **The command is `/bist` now**, to match the family (`/bish` BiS Healing, `/bisg` BiS Guild).
  `/bt` and `/bistools` still work, so old macros keep going.

- **Runs clean on WoW Forever.** The farm tool used to hear kills through the combat log, and on
  Forever even asking for it is blocked - every login showed "BiSTools tried to call the
  protected function". On Forever it now counts kills from the game's own kill event instead.
  TBC is unchanged.
- **On WoW Forever the farm key does the marking.** Forever does not let an addon place a raid
  mark on its own (it showed as "BiSTools tried to call the protected function SetRaidTarget").
  The scanner still finds the next clean copy and tells you; your farm key then targets it and
  marks it with the game's own /tm - the spot's mark where you stand at one, the skull otherwise.
  TBC still marks automatically.
- **The summon tool is off on WoW Forever** - there are no summoning stones there. No window, no
  nag, no `/bt summon`. On TBC it is unchanged.
- All BiS addons sit under one **BiS>Addons** heading in the addon list.
- The shared comm layer sends at the pace the client allows (one message a second) and waits out
  chat lockdown, so a burst of summon traffic no longer goes missing.
- The release zip holds only files the project tracks - nothing stray can ship.

## 0.3.4

- LibBiSComm minor 6: summon API moved to C_SummonInfo on 2.5.6 — the phantom-summon filter works again.
- Summon accept hook on C_SummonInfo.

## 0.3.3

- Shared console minor 4: the blinking cursor in the `BiS>` header is its own text now, so
  the words beside it no longer shift a hair every half second.

## 0.3.2

- The farm window's header is the `BiS>` prompt now, like Summon and the Hub: `BiS> Farm_`
  cycling `farming <mob>` and `N spots`, "farming X" said in the header instead of chat. The
  skull logo and the old title are gone.
- Shared console minor 3: a slot that toggles on and off no longer gets a second (third,
  sixth) turn in the rotation. Summon's `N asking` and `summon incoming` were the ones bleeding.

## 0.3.1

- Fix: the Hub and the options window threw `attempt to call field 'Options'` for anyone
  without the BiSTheme addon installed. `Libs\BiSTheme\Options.lua` was embedded but never
  listed in the TOC, so it only ever loaded off Arn's own BiSTheme. It is in the TOC now, and
  the harness asserts the line is there.
- Options window: Escape closes it (shared kit minor 2, synced from BiSTheme).

## 0.3.0

- **Minimap button** (Arn: "the / commands are so convoluted between all the addons"). Left
  click: the **Hub** - every tool on one list; click a row to open its window (shift-click
  drags the window to the middle of the screen - "I have no idea where the farm window is
  at"), right-click a row to switch the tool on/off. Right click on the button: **Options** -
  on/off per tool, farm find-sound / spot radius / burst / prune, summon window mode / nag /
  summoner mode / interact key / at-stone yards / rows / linger, the minimap button itself, the BiS
  channel switch, and "reset window positions". Drag the button around the minimap rim.
  `/bt hub`, `/bt options`, `/bt minimap` are the slash fallbacks.

- Fix: "SUMMON from someone" raid warning when somebody ELSE got summoned. The client fires
  `CONFIRM_SUMMON` on bystanders too, with no summoner, area or clock; the nag took it as an
  offer and the lib announced a phantom OFFER to every summoner. LibBiSComm minor 5 asks the
  client whether a summon is really pending (`HasPendingSummon`) and both now stay quiet.

- Drift guard: `release.ps1` refuses to zip if an embedded lib differs from its canonical
  copy; the harness asserts the same bytes; `_bisdev\sync.ps1` pushes the canonical libs into
  every addon. A phantom OFFER from a peer still on an older lib is ignored on this side too.

## 0.2.0

- **LibBiSComm** embedded (`Libs/LibBiSComm-1.0`): the shared BiS raid channel. Just having
  BiSTools installed makes you answer "where are you" and "did the summon go through" to any
  BiS summoner, with nothing to configure. `/biscomm` shows status; `/biscomm off` is the only mute
  and is remembered across sessions.
- `summon` tool: SummonScan folded in. `/bt summon` pins the window, auto mode brings it up
  when you mouse over a summoning stone. Furthest first; click a name to target, right-click
  to skip, shift-drag to move. Raid members with any BiS addon are shown as fact (they say
  where they are and whether they accepted); everyone else is a guess with a `?`. A decline
  pops the name back to the top the second it happens.
- Summon nag: when someone summons YOU, a raid-warning line, the raid-warning sound and a
  voice line, every 20 s until you answer. Works even with the summon tool switched off;
  `/bt summon nag off` is its switch.
- **Request a summon**: the button at the bottom of the summon window (or `/bt summon me`)
  puts you on top of every BiS summoner's list marked `asks`, with a ping on their side.
  Click again to cancel; clears itself when an offer reaches you.
- Summoning stones are learned, not looked up: hover one (or a peer lands on one after
  accepting) and its position is saved and shared with the raid. "At the stone" is then a
  distance to the stone, wherever the summoner stands; the header shows `N at stone`.
- **Summoner mode** (`S` on the header, `/bt summon summoner`): you are the summoner tonight - window
  pinned, every request reaches you as a raid warning + sound + voice, wherever you are.
- Summon list order: whoever asked, then the other world (Azeroth/Outland, named in the row),
  then same world other zone (`far`), then same zone by yards, furthest first. People inside
  an instance, at the stone or next to you are hidden; `all` on the footer unrolls the whole
  raid with `inside` / `here`.
- Yards in the summon list only show while you stand at (or look at) a stone - then they are
  yards from the stone. Away from it a same-zone name shows nothing, another zone `far`.
  Raid members already inside an instance are listed last as `inside`.
- LibBiSComm minor 2: WHERE now carries the map id outdoors too, so a peer standing next to
  you no longer reads as `far`. Tools also falls back to what the client can see for peers
  still on minor 1.
- **Spam the key**: stand at the stone, mouse on the summon window, press Interact With
  Target: first press targets the top name, next press is the real interact - the stone. The
  top changes, the key targets the next one. `/bt summon key off` to disable.
- Positions stay fresh: stepping on or off a known stone pushes your position to the raid,
  and an open summon window re-asks when a name's position is older than 30 s.
- Two people at a stone: the summon window opens on every BiSTools client in the raid. Far
  from the stone it is compact - `N at the stone` and the request button; `all` unrolls the
  list. At the stone you get the full list.
- The summon window talks like a shell, in its header: the title is a `BiS> _` prompt with a
  blinking cursor that cycles what matters - `Summon`, `2 at stone` (green, you counted),
  `1 asking`, `requesting...`, `summon incoming` - and says events over it for a few seconds:
  `X asks`, `X accepted`, `X declined`, `request now`, `no summons`. Nothing of that goes to
  chat any more. The prompt is `BiSTheme.Console`, shared by every BiS window from here on
  (a copy ships in `Libs/BiSTheme/Console.lua`, so it works without BiSTheme installed).
- LibBiSComm minor 3: a client no longer listens to its own echo. The game hands every group
  addon message back to the sender; minor 2 took it and made you your own peer, so a summoner
  at the stone counted himself twice (`2 at stone` with one person there) and a requester saw
  his own `1 asking`. `N asking` now shows only to summoners (at a stone, or summoner mode).
- 25-man rehearsal (`_bisdev/comm/raid25.lua`, 41 checks; Tools harness gained a 25-man block):
  forming a raid is one HI per client; a zone line is one WHERE and never a HI; a roster tick
  that changes nobody costs nothing; only the man who joined says HI and only the people he is
  short of answer him (minor 2 had 8 people zoning into Karazhan turn into 30 HIs and every
  promote into 22); a throttled answer now waits instead of being dropped (a reload right
  after a join lost a third of the raid). Whole simulated night: ~140 messages, ~4 KB.
- **RezComm** embedded (`Libs/RezComm-1.0`, byte-identical to `_bisdev`): a BiSTools priest,
  paladin or shaman now puts rez claims on BiSInnervate's wire (`4|RCLAIM|name`, `RFREE`, `RDONE`
  on prefix `BiSInn`) the instant the cast starts, so an Innervate raid coordinates around them
  without them running Innervate. Announce-only, no rez code in Tools, stands down when Innervate
  is installed. Rebirth excluded on purpose.
- LibBiSComm minor 4: the lib's slash is `/biscomm` (`/bis` belongs to LoonBestInSlot).
- House standard: version read from the TOC (the lib announces the real one); the harness loads
  exactly what the TOC lists, in TOC order; no toggle can gate the comm lib (every one is
  flipped in the suite); `dev/theme.lua` runs the suite with a poisoned accent and caught two
  hardcoded purples in the farm titles - now `T.text("accent", ...)` like everything else.
- Pin button dropped: the window opens itself when summons are available; `/bt summon
  show|auto|hide` is the manual way. Logo dropped too - the prompt is the brand.
- Summon window header drags without shift now.
- `/bt summon peers` lists who the channel can see. `/bt summon testaccept` is a live probe
  for whether an addon may accept a summon without a click.

## 0.1.0

- `farm` (Target Farming): small Innervate-style window showing your last kill. Click it once and a 0.5s scanner
  marks every free copy nearby: the nameplate scanner deals star..cross (1-7) one per mob and
  respects marks already on them, skull is for whatever you mouse over (works from the air, never overwrites a mark);
  skips dead / in-combat / tapped. Click
  again to stop. Type any mob name in the box to farm that instead. `/bt farm key <KEY>` binds a key that
  targets the skulled mob. Voice line (FojjiCore pack or client TTS) on the first find, whisper
  ping after; `/bt farm sound first|always|off`. `/bt farm` toggles, `/bt farm clear`, `/bt farm add <name>`.
- `farm` lock: once you are farming a mob, kills of anything else do not swap the row; the
  farmed mob keeps counting. Click it again to unlock and the last-kill tracker resumes.
- `farm` spawn timers, two levels: a **zone** is where a cluster lives (radius = the option,
  default 20 yd, `/bt farm radius 5-60`) and owns one raid mark for good from the first kill
  there. Its **spots** (radius 35% of the zone) sit indented under it on the shelf; each gets a
  mark while you are in the zone - the zone's own first, then marks no zone owns - and gives
  it back when you leave. Skull is never used; it is the cursor's. A kill is matched by the
  mark the mob died wearing first, then by distance, then to the nearest zone with a spot that
  is up. Kills within 60 s of each other at one spot (`/bt farm burst 5-300`) are
  different mobs and get their own spots, as is a kill on a spot still counting down. Up to 16
  zones and 12 spots each; past 7 marks they show as numbers. A spot that sits up for 10 min
  with no kill folds into its neighbour (`/bt farm prune 60-3600|off`). A second kill at a spot teaches its respawn; 15 s before it is due the mark is called
  out. `t` on the header (or `/bt farm spots`) opens the shelf: arrow from where you stand,
  mark, countdown, yards; a zone's timer is its soonest spot; the zone you stand in is tinted. `r` resets this mob; `/bt farm
  spots clear` wipes every mob.
- Skeleton: tool registry, `/bt` dispatcher, per-tool saved settings, BiSTheme palette with fallback.
