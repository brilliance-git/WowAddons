# BiS Tracker changelog

## 1.26.2
- Fixed: a BiS pick could say "(have better)" because you own something that isn't on the list with a higher item level. Item level alone no longer outranks a list's BiS pick (the top two for rings and trinkets).
- Further down a list, gear that isn't on it now hides an item only when it also beats everything ranked below that item, so an item is no longer hidden while a lower-ranked one still shows. Some items that were hidden come back, in the lists, tooltips, alerts, highlights and dungeon targets.

## 1.26.1
- Fixed: a list could be given the name of another built-in list (Arms named Fury, say), and saved copies of the two could then replace each other. `/bis name` and the import window no longer allow it. Your own first list can still be named Prot or Prot pre-raid; it then replaces the copy saved under that name.

## 1.26.0
- **Prot now has a raid and a pre-raid order too**, switched with the same **Order** button (or `/bis stage raid|preraid`) as Arms and Fury. Raid is ordered in the best raid set, pre-raid has only gear you can get before raids.
- **Prot is ordered by balanced gear: threat and survival together.** The set that reached 440 defense no longer goes first in every slot; it cost about 15% of the threat for defense the sims already count. Items still show `+N def` if you want to build for it.
- Five pieces of Battlegear of Glory are the core of the Prot raid set. The bonus is no longer spread over single pieces; they say `wear 5 of the set`, since they're that good only together.
- The "upgrade your Valor piece" hint also covers Spaulders, Bracers and Belt of Heroism.
- Missing Prot items are on the list, such as Amalgamation Splitter and Gloomrunner's Ring. Guide tiers come from Wowhead's December 23 update. Felstriker stays third, as set by hand.
- The Prot raid sims now use raid consumables (they used the pre-raid ones).
- The pre-raid lists leave out The Watchers' signet rings on Arms and Fury as well: that reputation only comes from The Barrow Deeps.
- Your saved lists that changed are replaced once on login. `/bis restore Prot last` brings back the copy this update replaced (`/bis restore Prot` if it's the first one).

## 1.25.0
- **Arms and Fury now have two orders: raid and pre-raid.** The **Order** button next to the spec tabs switches them (also in Options, or `/bis stage raid|preraid`). Raid has every item, simmed in the best raid set. Pre-raid has only gear you can get before raids, simmed in the best pre-raid set. Tooltips, glows, alerts, Dungeon targets and the dungeon panel follow the one you pick. Prot is unchanged.
- **The order is fixed.** The old one averaged pre-raid and raid sims, which put items like Titanic Leggings first although they aren't best in raid gear. Each list is now ordered in one set of gear, on current WoWSims data (January 1).
- Arms raid tops now match the guides' raid lists, PvP gear aside: Pauldrons of Shattered Summits, Destructive Bindings, Mortal King Legguards and Direclaw Greaves are first. Fury's off hand gets Quel'Shalla, the Perfect Darkness.
- Tier pieces no longer get a share of a six-piece bonus you may not be wearing. Rings and trinkets are simmed as pairs.
- Guide tiers on Arms and Fury come from Wowhead's December 29 update.
- Forest Stalker's Bracers are off the lists: the Warsong Gulch quartermasters sell them.
- Your saved Arms and Fury lists are replaced once on login. `/bis restore Arms last` (or `Fury last`) brings back the copy this update replaced, with any edits you made; `/bis restore Arms` still brings back your list from before the first rebuild.

## 1.24.5
- The glass look comes from `GlassLook.lua`, shared with the other addons. Windows look the same as before.
- Fix: `/bis opacity` also changes the Options window while it's open.
- New file: restart the game after updating.

## 1.24.4
- Dungeon names, boss loot and item quality are read through `JournalData.lua`, shared with LFG Rivals. Lists, drops and wings work as before.
- New file: restart the game after updating.

## 1.24.3
- The minimap button comes from `MinimapButton.lua`, shared with the other addons. Its position and hidden state carry over.
- Fix: hiding the button didn't stick when EllesmereUI collects the minimap buttons.
- Fix: dragging the button while a minimap addon has collected it no longer pulls it out of that addon's group.
- On a square minimap the button follows the edge, and it adjusts to the minimap's size.
- New file: restart the game after updating.

## 1.24.2
- Internal: checks for values the game hides now come from `Util.lua`, shared with the other addons. New file: restart the game after updating.

## 1.24.1
- Fix: shift-clicking an item while the import box has focus inserts its link again. It was hooked to an old function name Blizzard's code no longer calls.
- Loot chat the game hides from addons in combat is skipped instead of risking an error.

## 1.24.0
- **Dungeon targets shows only upgrades.** A target you already have, or one ranked below gear you own for that slot (two worn for rings and trinkets; your Valor upgrades and higher-item-level gear off the list count too), is left out, whatever the "hide lower" option says. The header counts the dungeon upgrades left for the picked spec.

## 1.23.0
- **New Dungeon targets tab**, between Compare and Dungeons: for the spec picked with the Prot / Arms / Fury sub-tabs, one row per slot (two for rings and trinkets) with the dungeon item to farm, whether you have it, and the boss and dungeon that drop it. These are the sims' `dungeon pick`s: the best-simming non-epic 5-man boss drop per slot. Lists without those labels use their highest-ranked journal dungeon drops. Slots fold here as on Compare (remembered separately).

## 1.22.0
- **The BiS tab is gone; Compare is the main view.** It now has **Prot / Arms / Fury** sub-tabs, all three always visible, and shows the picked spec's full list across the whole window width. Picking Arms or Fury also makes it the active second list (what the old "Use Fury" button did), so tooltips, bag glows and the dungeon panel follow it.
- **Felstriker is now Prot's #3 one-hander** (after Stormwraith's Talon and Ironfoe), set by hand and labelled `ranked 3rd by hand`; the list builder keeps it there on rebuilds. The Prot list is replaced once on login (version 4); `/bis restore Prot` brings the old one back.
- The *(dungeon fallback)* rows went with the BiS tab, while a better way to show dungeon targets is worked out. The `dungeon pick` labels stay on the lists.

## 1.21.1
- A folded slot is now a full item-sized row that still shows each list's top item for the slot (icon, name, rank), with *(+N more)* for what's folded away, instead of a thin row with only "N items". Collapse all no longer leaves you with item counts and nothing to look at.

## 1.21.0
- **Fold slots on the BiS and Compare tabs.** Click a slot's name (`[-] Head`) to fold it to one short line with each list's item count; click `[+] Head` to open it. **Collapse all** / **Expand all**, above the slot names, does every slot at once. Folded slots are remembered (per character) and shared by both tabs, so you can fold away what you're not looking at.

## 1.20.0
- **Every slot on every built-in list has a dungeon fallback.** The sims now also try the best non-epic drops from 5-man dungeon bosses for each slot (epics are left out: dungeon-boss epics are the rare ~1% drops), and the best one per slot (two for rings and trinkets) stays on Prot, Arms and Fury, labelled `dungeon pick`. When you have nothing from a list for a slot, the BiS tab shows it under the BiS pick, marked *(dungeon fallback)*. Examples: Arms Eye of Rend, Battleborn Armbraces, Bloodmail Boots, Hand of Justice, Satyr's Bow; Fury Dal'Rend's Sacred Charge and Talon of Tor'Rel; Prot Ribsteel Footguards, Intricately Runed Shield, Band of Flesh. Every pick is in `tools/bislists/reports/<spec>.md`.
- Your own lists (no tags) keep 1.19.0's rule: the highest-ranked item the journal says drops from a 5-man boss.
- All three lists re-simmed (Prot version 3, Arms 5, Fury 3) and replaced once on login; `/bis restore Prot`, `Arms` or `Fury` brings an old one back.

## 1.19.0
- **Best dungeon drop on the BiS tab.** When you have nothing from a list for a slot (two for rings and trinkets), that list's column adds its highest-ranked item for the slot that drops from a boss in a 5-man dungeon, marked *(best dungeon drop)*, under the BiS pick. Most BiS picks are raid drops now, so this is the target you can farm. Prot's column uses the Prot list and the other uses Arms or Fury, whichever is active. It isn't shown when the BiS itself drops in a dungeon, when nothing on the list does, or when you already have better. Needs ForeverDungeonJournal (or drops you've seen) to know where items drop.

## 1.18.1
- **Your BiS items stay visible.** An item you have that's the top pick of its slot on a list (for example the top Prot boots) used to vanish from the dungeon panel, the raid boss panel and the Dungeons tab, since only items you still need were shown. It now stays, dimmed with your "have" mark, and the raid panel opens for a boss that drops it. It doesn't count as needed, so dungeon rankings and counts don't change. Other owned items, and items ranked below what you have, are still hidden. (The BiS and Compare tabs already showed them.)

## 1.18.0
- **Raids: the panel shows only the boss you're fighting.** Inside a raid it stays hidden until you pull a boss (encounter start, boss frames, or a boss you target in combat), then shows that boss's drops you still need, and only if it has any. It stays up after the kill so you can see what to roll on, and hides after a wipe or reset (not when you die while the raid fights on). Entering a raid prints one line with how many BiS items it holds. Dungeons work as before. Turn it off in Options ("In raids, show only the boss I'm fighting") or with `/bis raidfocus`.
- **Set bonuses count in the sims.** For each item set with pieces in two or more slots, the set's best pieces are simmed together; the gain beyond the pieces' own gains is split over the set's pieces and shown as `set +X.X` in the tier. Biggest: Battlegear of Glory (+39 DPS Arms, +35 Fury, +59 EP Prot), Battlegear of Heroism (+43 DPS Fury), Spirit of Eskhandar (+21 Fury), Dal'Rend's Arms (+15 Fury). New tops: Arms Shoulders of Glory and Greaves of Glory.
- All three lists re-simmed (Prot version 2, Arms 4, Fury 2): your saved copies are replaced once on login; `/bis restore Prot`, `Arms` or `Fury` brings an old one back. Prot's 440 defense set is unchanged.

## 1.17.0
- **Fury is now ordered by WoWSims sims**, like Arms and Prot: every slot is simmed in WoWSims Forever's Pre-BiS and BiS Fury (dual wield) gear as a Tauren, with the off-hand imbue, and sorted by DPS. Tiers read `sim best` or `sim -X.X DPS`, then the guide's tier or `new pick`. Every guide item stays; new picks are added when they beat one.
- New tops include Deathbringer (main hand), Eskhandar's Left Claw (off hand, Flurry Axe 0.4 DPS behind), Thaloruun, Crown of the Wild King, Nightwarden Bindings and Band of Fallen Ambition. Heart of Wyrmthalak stays the best trinket.
- One-handers are listed once (the list keeps one slot per item): WoWSims' main-hand weapons in Main Hand, its off-hand weapons and the rest in Off Hand.
- Your saved Fury list is replaced once on login; `/bis restore Fury` (or `/bis restore` while Fury is active) brings your old one back.
- The list builder (`tools/bislists`) supports `--spec fury`, with an Off hand section and the off-hand imbue in the sim.

## 1.16.0
- **Prot is now ordered by WoWSims sims, aiming for 440 defense.** Every slot is simmed in WoWSims Forever's Pre-BiS and BiS Balanced Protection gear (Tauren), on WoWSims' own Protection measure: threat and TMI blended as its Protection EP weights are. Tiers read `sim best` or `sim -X.X EP`, then the guide's tier or `new pick`.
- **440 defense set.** 440 defense means a level 63 boss can't crit you: 300 base + 20 from Anticipation 5/5 + 120 from gear. The best-simming set whose gear has exactly 120 defense goes first in each slot, labelled `440 set` (Greathelm of Glory, Thundercrest Pauldrons, Cloak of the Verdant Conclave, Warden's Resolve, Armplates of Dominion, Handguards of Glory, Fallen World Girdle, Talusguard Legplates, Sabatons of Glory, Great Bear's Mark, Basaltus' Seal, Warden's Signet of Vigilance, Seed of Eternity, The Lion Horn of Stormwind, Stormwraith's Talon, Bulwark of Lost Seasons, Starlight Throwing Knives). Every item with defense shows `+N def`, so you can mix in what you own and still count to 120. Hitting 440 costs about 48 EP against the best set that ignores defense.
- Your saved Prot list is replaced once on login; `/bis restore Prot` brings your old one back. The rebuilt-list message now names the list to restore, since `/bis restore` alone restores Arms or Fury.
- The list builder (`tools/bislists`) supports `--spec prot`, with One-handed and Shields sections, the defense target (`--defense`, `--talent-defense`) and the items with the most defense per slot as extra candidates.

## 1.15.2
- **No Darkspear Islands reputation gear.** Theramore Expeditionary Force (Alliance) and Darkspear Raiders (Horde) are the Darkspear Islands battleground reputations, so their gear counts as PvP: Theramore / Darkspear Epaulets and Theramore / Raider Gauntlets are off every list, and removed once from your saved lists.
- Arms re-simmed without them (Tauren). Gloves of Bitter Service and Godhunter Grips drop out too, since new picks must beat a guide item and the weakest guide gloves left are Gauntlets of Glory.
- The list builder (`tools/bislists`) now leaves out Darkspear Islands reputation items along with honor-rank gear and Arathi Basin, Alterac Valley and Warsong Gulch reputation items.

## 1.15.1
- **Arms list re-simmed as a Tauren** (was Orc). Small moves across most slots; three new picks swapped (Warbelt of the Wildlord, Windreaver Greaves and Smolderweb's Eye in; Beads of Ogre Might, Frozen Heart of the Mountain and Precisely Calibrated Boomstick out).
- Two-handers: Blackmaw Chopper now sims just above the Runeblade of Baron Rivendare (-53.2 vs -54.2 DPS behind Wyr'raendor, within sim noise), so the Runeblade hides only Arcanite Reaper and Barbarous Blade.
- Your saved Arms list is replaced once more; `/bis restore` still brings back your list from before the first rebuild (a rebuild replacing a rebuilt list keeps the older backup).

## 1.15.0
- **Arms list rebuilt from WoWSims Forever sims.** Every slot is now ordered by simmed DPS instead of the guide's order: each item is simmed in WoWSims' Pre-BiS and BiS Arms gear in place of that slot's item, and the list is sorted by the average gain. Tiers read `sim best` or `sim -X.X DPS` (behind the slot's best), then the guide's tier, so you can see both.
  - Kept every Wowhead guide item, and added 29 Phase 1 items the sim rates above some of them, e.g. Pauldrons of Shattered Summits, Titanic Leggings, Armplates of Dominion, Strataspike and Worldspine Maul. Later-phase items (AQ, Naxx) are left out, and so is PvP and battleground-rep gear.
  - Two-handers by sim: Wyr'raendor, Temerabor, Destiny (its Strength proc sims it level with the raid weapons), Drazhuul, Hexcalibur, Strataspike, Abysswalker, Worldspine Maul, then your Runeblade of Baron Rivendare, then Blackmaw Chopper, Arcanite Reaper and Barbarous Blade.
  - Rings and trinkets are simmed one at a time, so Hand of Justice, Heart of Wyrmthalak and Blackhand's Breadth are compared properly now.
  - Drop sources for the new items come from the WoWSims item database.
- **Your saved Arms list is replaced once** on login by the rebuilt one; `/bis restore` puts your old list back (and keeps it).
- `tools/bislists/build.py` rebuilds the list (see its README); `tools/bislists/reports/arms.md` has every candidate's numbers.
- Shared log: attaching the log twice to the same saved table no longer copies the error list into itself forever.

## 1.14.0
- Shared log: `/bis log` opens one window with the logs of all these addons (also `/alog`). This session, last session and an error list that is kept across sessions with counts.
- `/bis verbose` still prints log lines in chat (same as `/bis log chat`).
- `/bis log clear | verbose | chat`.

## 1.13.2
- **Runeblade of Baron Rivendare re-placed by weapon DPS and top damage** (from Wowhead tooltips). It's 59.4 DPS, 171–257, with no stats, so it now sits below every ilvl 70 two-hander (67.0–67.1 DPS, 266–306 top, plus stats) and above Barbarous Blade (53.9 DPS, 207 top). Hexcalibur, Abysswalker Greathammer and Blackmaw Chopper are upgrades over it and show again; only Barbarous Blade hides.
- Destiny keeps its guide spot (3rd): its +200 Strength proc is why the guide ranks it with the raid weapons, though on raw DPS (53.9) and top end (233) the Runeblade beats it.
- Saved lists that picked up 1.13.1's spot are moved once on login.

## 1.13.1
- **Runeblade of Baron Rivendare** (Stratholme, Baron Rivendare) added to the Arms two-handers. It isn't on the Wowhead guide, so it's placed by judgement: after Temerabor, Wyr'raendor, Destiny and Drazhuul, ahead of Hexcalibur, Abysswalker, Blackmaw Chopper and Barbarous Blade. With it equipped or in your bags, those four lower picks hide.
- Saved lists pick it up once on login (no need to reload the guide lists); your own reordering is kept.

## 1.13.0
- **Settings panel**: the **Options** button in the window's title bar (or `/bis options`, or Game Menu > Options > AddOns > BiS Tracker) opens a glass panel next to the window with everything that used to need a slash command:
  - Lists: Arms / Fury for the second list, hide items below your gear, show them dimmed on BiS / Compare, reload the guide lists (asks twice), import list 1 or 2.
  - Dungeons: show Dungeons / Raids / Both, auto-open the dungeon panel, drop alerts, current wing.
  - Look: glass or Blizzard frames, glass opacity, minimap button.
  - Data: journal status, how much gear is counted as yours, and buttons for What I own, Top dungeons and the log.
- Slash commands still work for all of it.

## 1.12.0
- **Glass look** (same style as LFG Rivals): see-through dark windows with a soft sheen and thin bright edge, flat translucent buttons, gold-underlined selected tab, row hover highlights and striped slots. Applies to the main window, dungeon panel and import window. `/bis opacity 20-100` sets the see-through amount; `/bis classic` switches back to Blizzard's frame art (`/bis glass` to return; both after `/reload`).
- **Minimap button** (left-click: window, right-click: dungeon panel, drag to move, `/bis minimap` hides it) and **keybinds** under Key Bindings > BiS Tracker.
- Fixes from a code review:
  - Drops whose links use the newer `|cnIQ` quality format were never learned and didn't trigger alerts; any item link counts now, with quality from the game.
  - Item tooltips in bag addons and other non-standard tooltips lost their BiS lines on the second hover of the same item.
  - Target health is now watched only for your target, and event errors are logged once instead of repeating.
  - Much less work per refresh: item positions are cached, owned gear is gathered once per refresh, and item-info events for unrelated items are ignored.
  - Saving an empty import box asks for a second click instead of wiping the list; Escape closes the import window.
  - The dungeon panel stops growing past 28 lines (the Dungeons tab has the rest); boss tooltips are logged once per boss.
  - The PvP clean-up is versioned so future additions get removed from saved lists too.
  - Out-of-date text: README colours and tiers for Arms, the bank and quality rule, the first-run hint.

## 1.11.0
- Dungeons tab: a **Showing: Both / Dungeons / Raids** button (top left) picks whether raids, normal dungeons or both are listed, including Top dungeons. `/bis dungeons`, `/bis raids` and `/bis both` do the same and also apply to `/bis where`. Raids are tagged [raid].
- A dungeon counts as a raid if the journal says so, if it's a known raid (Molten Core, Onyxia's Lair, Blackwing Lair, Zul'Gurub, Ahn'Qiraj, Naxxramas, Hyjal Summit), or once you've been inside and the game called it a raid. `/bis raid <name>` flips one that's guessed wrong.
- The log records what fields the journal keeps per dungeon, to improve raid detection.

## 1.10.0
- The BiS and Compare tabs now hide items ranked below gear you have, instead of dimming them. Each column header says how many are hidden. **Show hidden** (top right, or `/bis hidden`) brings them back dimmed with "(have better)"; **Hide lower** hides them again. The setting is saved.

## 1.9.1
- Fixed: nothing you owned was counted as yours ("0/87 have"), so ranked items below your gear were never hidden and nothing showed "(have)". This client moved the item-count and equipped checks under `C_Item`; the addon now uses its own ownership record first, then those.
- Fixed: gear that isn't on a list hid epics with a lower item level, e.g. Helm of Valor (blue, 62) hid Lionheart Helm. That rule now needs at least the list item's quality, and a Valor piece never hides the Heroism piece it upgrades into.

## 1.9.0
- The addon keeps a record of the gear you have (worn, bags, and the bank as last seen) and filters from it. Bank items still count after you close the bank. Every change is logged (`[owned] + Item (ilvl)` / `- Item`), and login logs how much it counted.
- **`/bis owned`** lists what it counts as yours per slot, with item levels, and how many items on each list that hides.
- Item levels for every list item are requested at login and remembered, so the "higher item level hides lower list items" rule works without having seen the items first. Before, most list items had no item level yet, so gear that isn't on a list rarely hid anything.
- Valor pieces are also recognised by name, in case this client numbers them differently from the original game.

## 1.8.0
- Gear you own that isn't on a list now counts. If something you have equipped or in your bags sits in the same slot with a higher item level than a list item, that list item is treated as outgrown and stops showing (two such pieces for rings and trinkets; shields and off-hand weapons don't replace each other). Before, only higher-ranked list items you owned did this, so off-list pieces like dungeon blues or quest rewards never hid anything.
- Items you already own no longer show in the dungeon panel, Dungeons tab, Top dungeons or boss tooltips: those are for what's left to collect. The BiS and Compare tabs still list them with "(have)".
- `/bis filter` still turns all of this off.

## 1.7.0
- PvP gear and battleground reputation rewards are off every list: honor-rank items (Marshal's / General's Plate Girdle, the Premier rank 14 two-handers, Premier Mortarplate Shoulders) and Warsong Gulch, Alterac Valley and Arathi Basin rep items (Berserker Bracers, Sentinel's / Outrider's Plate Legguards, Don Julio's Band, The Immovable Object, The Unstoppable Force, Stormstrike Hammer, Frostbite, Bloodseeker, Talisman of Arathor). Items below them move up a rank. Your saved lists lose them once, automatically; the list is `Seed.EXCLUDE`.

## 1.6.0
- Arms list: the Wowhead Arms guide (Phase 1, 95 items, two-handers included). Your second list is now a choice between Fury and Arms: `/bis spec arms` / `/bis spec fury`, or the "Use Fury" / "Use Arms" button next to the tabs. Edits you made to one are kept when you switch. Arms shows in red, Fury stays orange; Prot is always the first list.
- Existing characters switch to Arms once, automatically (your Fury list is kept). `/bis reset confirm` reloads all three guide lists.
- Guide sources for the new Arms items (bosses, reputation, vendor, PvP, crafted) show in tooltips and the Dungeons tab.

## 1.5.0
- Knows which wing you're in. The game calls both halves of Stratholme "Stratholme" and both halves of Blackrock Spire "Blackrock Spire" (same for Scarlet Monastery and Dire Maul), and the addon used to pick one of the journal's wings at random. It now works out the wing from the sub-zone you're standing in and from bosses you target, mouse over, fight or kill, and follows you if you cross into the other wing in the same run. Until it knows, the panel shows every wing's bosses. `/bis wing living|undead|lower|upper|...` picks one by hand, `/bis wing auto` goes back to detecting.
- Drops you see are now remembered under the wing they came from.
- The log records each wing decision and any sub-zone it couldn't place, so wrong guesses can be fixed.

## 1.4.1
- Listed under a **Custom** category in the in-game AddOns list.

## 1.4.0
- Valor counts toward Heroism: owning a Tier 0 Valor piece means that slot's Tier 0.5 Heroism pieces are a quest chain away, not a drop. Those Heroism pieces are marked "(upgrade your Valor: T0.5 quests)", and drops ranked below them on a list are treated as outgrown (hidden from the Dungeons tab, dungeon panel and Top dungeons; dimmed in BiS and Compare). Only one Heroism variant per slot stays listed: the higher-ranked one.

## 1.3.2
- Fixed "error in tooltipUnit ... Secret values are only allowed during untainted execution" when mousing over units. This client hides some unit data from addons (always the unit a tooltip reports, often names and health in combat); boss tooltips now ask about your mouseover directly, and boss-kill detection skips any hidden values instead of erroring.

## 1.3.1
- Dungeons (Top dungeons, the full list and `/bis where`) are ranked by how many BiS drops you still need, then #2 picks, then total upgrades, instead of a weighted total. Each shows "3 BiS, 2 #2, 7 total [Prot | Fury]".

## 1.3.0
- Outgrown items drop out: once you own an item ranked higher for a slot on a list, everything ranked below it on that list is hidden (two higher for rings and trinkets; co-BiS picks count as equal). Applies to the Dungeons tab, the dungeon panel, boss tooltips, drop/roll alerts and bag/loot highlights. Compare and BiS dim them with "(have better)", tags grey that list's rank, and item tooltips name the better item you own. `/bis filter` turns it off.
- **Top dungeons** section at the top of the Dungeons tab: the 5 dungeons with the most upgrades you still need, BiS weighted highest (BiS 3, #2 pick 2, others 1), with upgrade and BiS counts per list. Dungeons are sorted the same way, and `/bis where` lists the top 8.
- Dungeons with nothing left for you are hidden.

## 1.2.0
- Prot is list 1 (blue) and Fury list 2 (orange), so everything reads Prot | Fury. Lists saved the old way round are swapped once, automatically.
- New **BiS** tab (opens by default): only the BiS pick(s) for each slot, both lists side by side.
- Import buttons removed from the window; use `/bis import 1` / `/bis import prot` (or 2 / fury).
- Cleanup: tabs on the left and window actions on the right; column headers and the footer show how many items / BiS items you have per list; the footer only mentions ForeverDungeonJournal when it's missing; dropped the redundant "both" label; shorter Dungeons legend; "Ranged/Relic" is now "Ranged".

## 1.1.1
- Tags show each list's ranking instead of the tier word: `BiS`, then the item's position in that slot (`[BiS | 3]`). Items the guide marks plain BiS (co-BiS) stay `BiS`. The Compare tab uses the same ranking; tooltips still show the full tier, e.g. "Great (3 of 11)".

## 1.1.0
- Tags show the item's tier on each list in that list's color, split by a pipe: `[BiS | Great]`, `[Good | -]` (Fury | Prot), instead of `[1+2]`. A legend sits at the top of the Dungeons tab and the dungeon panel.
- Dungeons tab: click a dungeon to collapse it (remembered), plus a Collapse all / Expand all button.
- Items are sorted best quality first (epic, then blue) under each boss and in every group.
- Items no journal boss drops are grouped by source: boss drops not in the journal, dungeon trash, crafted, quest rewards, reputation, vendor/currency, PvP, world drops; each group collapsible, with the guide's source text.
- Tooltips and the Compare tab show the guide's source (e.g. "Blacksmithing", "Alterac Valley Revered") when no dungeon boss drops the item.

## 1.0.3
- Fix the "blocked from an action" popup on login: the addon no longer registers the combat log (`COMBAT_LOG_EVENT_UNFILTERED`), which this client (build 71139) forbids for addons. Bosses now count as dead from encounter-end events, your target dying, or looting the corpse.
- Blocked actions during login name the startup step that was running.

## 1.0.2
- Troubleshooting log: `/bis log` opens it (copyable), `/bis verbose` echoes it to chat, `/bis snapshot` adds a state dump. It records startup (client, hooks installed, lists, journal), dungeon entry and the boss list, boss kills, loot and rolls, learned drops, alerts, imports, errors in our hooks, and blocked actions. Saved per character; the previous session's log is kept too.
- Blocked actions now also record which of the addon's hooks ran in the 2 seconds before, and blocks blamed on other addons are logged too.
- Errors inside tooltip/bag/loot hooks are caught and logged instead of breaking Blizzard's code.

## 1.0.1
- Fix "BisTracker has been blocked from an action only available to the Blizzard UI": the addon no longer writes its own fields onto Blizzard's tooltips, bag, loot or roll buttons, no longer re-shows tooltips the client sizes itself, and leaves unit tooltips alone outside dungeons.
- If the game ever blocks an action again, the chat says which one and `/bis blocked` lists the last 10.

## 1.0
- Built-in Warrior lists: Fury and Prot from Wowhead's WoW: Forever BiS guides (patch 1.60.1), with the guides' tiers. Fury is dual-wield only (the guide's two-handers are left out). `/bis reset confirm` reloads them.
- Tier labels (`; Great`) and per-list slots (`Off Hand: 871`) in the import format; two-handers have their own slot group.
- Two named BiS lists per character, imported from item IDs, links, Wowhead item URLs or a pasted guide table (matched by item name).
- Item tooltips show the item's slot and rank on each list, what the other list wants in that slot, whether you have it, and which boss drops it.
- Blue/orange/gold borders on list items in bags, the loot window and roll frames; chat alerts when one drops, is rolled on or is looted.
- Compare tab (both lists slot by slot) and Dungeons tab (dungeons ranked by list items still needed).
- In-dungeon panel with the bosses worth watching, greyed as they die, and boss mouseover tooltips with their BiS drops.
- Boss loot from ForeverDungeonJournal when installed, plus drops you see yourself.
