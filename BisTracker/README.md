# BiS Tracker

Tracks two BiS lists side by side (say Prot and Fury). Item tooltips tell you where an item sits on each list, list items glow in your bags and loot windows, and inside a dungeon a panel lists the bosses that drop something you want.

Version 1.25.0 · interface 16001 (WoW Forever 1.60.1) · optional: ForeverDungeonJournal for boss loot tables.

## Install

Run `scripts\deploy.ps1 BisTracker` from the repo root (see the [repo README](../README.md)), or copy this `BisTracker` folder into `World of Warcraft\_forever_\Interface\AddOns\`. Restart the game fully the first time (new files and the icon need it).

## Files

| File | What it does |
|---|---|
| `Log.lua` | Troubleshooting log and its viewer |
| `GlassLook.lua` | The glass windows and buttons, shared with the other addons (edit `shared/GlassLook.lua`) |
| `Glass.lua` | BiS Tracker's gold glass, or Blizzard's look (`/bis classic`, `/bis opacity`) |
| `Options.lua` | The settings panel |
| `MinimapButton.lua` | The button itself, shared with the other addons (edit `shared/MinimapButton.lua`) |
| `Minimap.lua` | Minimap button and keybinds (`Bindings.xml`) |
| `Lists.lua` | The two lists: import parsing, slot groups, rank of an item on each list |
| `Seed.lua` | Built-in lists (Warrior: Prot, Fury and Arms ordered by WoWSims sims, starting from the Wowhead WoW: Forever guides; built by `tools/bislists`) and each item's source |
| `JournalData.lua` | Reads dungeons, wings and boss loot from ForeverDungeonJournal, shared with LFG Rivals (edit `shared/JournalData.lua`) |
| `Sources.lua` | Who drops what: ForeverDungeonJournal boss loot plus drops you've seen |
| `Core.lua` | Settings, events, loot and roll alerts, slash commands |
| `Tooltip.lua` | Item tooltip lines and boss tooltip lines |
| `Highlight.lua` | Colored borders in bags, the loot window and roll frames |
| `Dungeon.lua` | The in-dungeon boss panel |
| `UI.lua` | Main window (BiS, Compare, Dungeons) and the Import box |

## Setting up your lists

**Warriors start with lists already loaded:** Prot (list 1, blue) and Arms (list 2, red; switch to Fury, orange, with `/bis spec fury`), always shown in that order, from Wowhead's WoW: Forever BiS guides (patch 1.60.1, Nov 2026). Each item has the guide's tier (BiS, Offensive BiS, Amazing, Great, Good, Fine, Option, Pre-BiS...) in the guide's order. **Arms and Fury are ordered by WoWSims sims** instead (WoWSims Forever, Tauren, full raid buffs, one target), with two orders each: **Raid** has every item, simmed in the best raid set; **Pre-raid** has only gear you can get before raids, simmed in the best pre-raid set. Switch with the **Order** button next to the spec tabs, in Options, or with `/bis stage raid|preraid`. Tiers read `sim best` or `sim -X.X DPS` behind the best set, then the guide's tier or `new pick` (`tools/bislists/reports/arms.md` and `fury.md` have every number; about 2 DPS apart is level). Set bonuses count as far as the best set wears them. Fury is dual wield; a one-hander is listed once. **Prot is simmed too**, on WoWSims' Protection measure (threat and TMI blended the way its Protection EP weights are, so tiers read `sim -X.X EP`), over its Pre-BiS and BiS Balanced gear. It also aims for **440 defense** (a level 63 boss can't crit you): 300 base + 20 from Anticipation 5/5 + 120 from gear. The best-simming set that reaches exactly that goes first in each slot, labelled `440 set`, and every item with defense shows `+N def`, so you can swap in what you own and still add up to 120 (`tools/bislists/reports/prot.md` lists the set). Fury is set up for dual wield, so the guide's two-handers aren't on it; Arms is the two-hander list. They load on first login when both lists are empty. `/bis reset confirm` reloads them later, which replaces any edits you made.

To use other lists, or another class: type `/bis import 1` (or `/bis import prot`, `/bis import 2`, `/bis import fury`), name the list, paste the items and click **Save**. One item per line, best first within each slot. Any of these work:

- item IDs: `12640` or `Head: 12640`
- Wowhead item URLs: `https://www.wowhead.com/forever/item=12640/lionheart-helm`
- item links: shift-click items while the import box has focus
- a gear table copied from a guide page (select the table in your browser, copy, paste). Lines are matched by item name against ForeverDungeonJournal's loot and the items your client has cached. Anything it can't match is printed in chat after saving, so you can add those by ID.

Two optional extras per line:

- `Off Hand: 871` puts the item in that slot on this list. Use it for one-handers you want in your off hand, since the game can't tell main hand from off hand for most of them.
- `; Great` at the end gives the item a tier label. When you paste a guide table, a line that starts with BiS / Offensive BiS / Great / Good / Option gets that tier automatically.

Saving replaces the whole list. Reopening it shows the current list as `Slot: ID  Name ; Tier` lines you can edit.

Or one item at a time: `/bis add 1 [item]`, `/bis remove [item]`, `/bis name 1 Prot`.

Slots: rings and trinkets are one group each (you wear two). One-handers go in **Main Hand** unless a list puts them in **Off Hand**. Two-handers get their own **Two-Hand** group, and shields and held-in-off-hand items go in **Off Hand**.

## What you get

- **Item tooltips** on anything on either list:
  ```
  BiS  (you have it)
    Prot: Main Hand - Great (3 of 11)
    Fury: Main Hand - BiS (1 of 7)
    Drops: ...
  ```
  or, for an item only one list wants, `Prot: wants Wristguards of Heroism` (the other list's top pick for that slot). The rank is the item's tier and its place among that list's items for the slot. Items you imported without tiers read `BiS`, `alt #1`, ... (`pick 2 of 3` for rings and trinkets).
- **Outgrown items drop out:** once you own an item ranked higher for a slot on a list, everything below it on that list stops showing: in the Dungeons tab, the dungeon panel, boss tooltips, alerts and highlights. Rings and trinkets need two better ones (you wear two), and co-BiS picks count as equal. The BiS and Compare tabs hide them too; **Show hidden** (or `/bis hidden`) shows them dimmed with "(have better)". Item tooltips say which better item you own. `/bis filter` turns this off.
- **Your BiS stays visible:** an item you have that's the top pick of its slot on a list (say the top Prot boots) still shows in the dungeon panel, the raid boss panel and the Dungeons tab, dimmed with your "have" mark, so a boss's best drop is never missing. It doesn't count as needed, so dungeon rankings don't change. Other items you have, and ones ranked below what you have, stay hidden.
- **Raids:** the panel shows only the boss you're fighting, and only when it drops something you still need. It appears on the pull (encounter start, boss frames, or a boss you target in combat), stays up after the kill so you can see what to roll on, and hides after a wipe. Entering a raid prints one line with how many BiS items it has. Turn it off (every boss, like a dungeon) in Options or with `/bis raidfocus`.
- **Fury or Arms:** the first list is Prot (WoWSims sims); the second is Fury or Arms (both WoWSims sims). When a built-in list is rebuilt, your saved copy is replaced once on login and `/bis restore Prot` (or `Fury`, `Arms`) puts your old one back. Add `last` (`/bis restore Arms last`) for the copy the newest rebuild replaced. Switch with `/bis spec arms|fury` or the button next to the tabs; your edits to each are kept.
- **Raid or pre-raid:** `/bis stage raid|preraid` picks the order Arms and Fury use. Tooltips, glows, alerts, Dungeon targets and the dungeon panel follow it, so in pre-raid mode raid drops aren't marked for Arms or Fury. Prot has one order.
- **No PvP gear:** honor-rank items and battleground reputation rewards (Warsong Gulch, Alterac Valley, Arathi Basin) are left off the built-in lists.
- **Raids or dungeons:** the Dungeons tab button (or `/bis dungeons`, `/bis raids`, `/bis both`) picks which are listed. `/bis raid <name>` fixes a wrong guess.
- **Settings:** the **Options** button on the window, `/bis options`, or Game Menu > Options > AddOns > BiS Tracker. Every setting is also a slash command.
- **Look:** glass windows by default (see-through dark panels, flat buttons). `/bis opacity 20-100` sets how see-through; `/bis classic` switches to Blizzard's frame art and `/bis glass` back (after `/reload`).
- **Minimap button:** left-click opens the window, right-click the dungeon panel, drag to move; `/bis minimap` hides it. Keybinds are under Key Bindings > BiS Tracker.
- **Wings:** Stratholme (Living / Undead), Blackrock Spire (Lower / Upper), Scarlet Monastery and Dire Maul are one instance to the game but several dungeons in the journal. The addon tells them apart by your sub-zone and the bosses you meet, shows every wing until it knows, and `/bis wing <name>` or `/bis wing auto` overrides it.
- **Off-list gear counts too:** gear you own (equipped, in bags, or in the bank as last seen) that isn't on a list hides list items in the same slot with a lower item level and no better quality (a blue never hides an epic). Items you already own are left out of the dungeon panel, Dungeons tab and boss tooltips.
- **`/bis owned`:** what the addon counts as yours (worn, bags, bank as last seen) per slot, and how many list items that hides. Changes are written to `/bis log` under `[owned]`.
- **Valor counts toward Heroism:** a Tier 0 Valor piece you own upgrades into that slot's Tier 0.5 Heroism pieces through the 0.5 quest chain, so those Heroism pieces are marked "(upgrade your Valor: T0.5 quests)" and count as owned when deciding what you've outgrown.
- **Highlights:** blue border = Prot (list 1), red = Arms or orange = Fury (list 2), gold = both. Shown in Blizzard's bags, the loot window and Need/Greed roll frames. Bag addons replace Blizzard's bag buttons, so those only get the tooltip.
- **Alerts** (chat plus the on-screen text line, no sound): a list item in your loot window, a roll on one ("Roll on this!"), you looting one, or someone else looting one. `/bis alerts` turns them off.
- **Compare tab** (opens first): one spec's full list at a time, picked with the **Prot / Arms / Fury** sub-tabs (all three always shown). Slot by slot, with each item's rank, whether you have it, and where it drops; the header counts how many you have. Picking Arms or Fury also makes it your second list, the one tooltips, bag glows and the dungeon panel use alongside Prot. Shift-click links an item, Ctrl-click moves it up within its slot, right-click removes it.
- **Dungeon targets tab:** what to farm in 5-man dungeons, one row per slot (two for rings and trinkets) for the spec picked with the same **Prot / Arms / Fury** sub-tabs: the item and which boss drops it where. Only upgrades are shown: a target you already have, or one ranked below gear you own (with two worn for rings and trinkets, and higher-item-level gear off the list counting too), is left out, so a slot disappears once a dungeon can't improve it. On the built-in lists these are the sims' `dungeon pick`s: the best-simming 5-man boss drop for the slot that isn't epic (dungeon-boss epics are the rare ~1% drops). On your own lists it's the highest-ranked items the journal says drop from a 5-man boss. Slots fold here too, separately from Compare.
- **Fold slots:** click a slot's name (`[-] Head`) to fold it to one row with the top item and how many more are folded away; click `[+] Head` to open it. **Collapse all** (left of the sub-tabs) folds every slot, then reads **Expand all**. Folded slots are remembered.
- **Tags** like `[BiS | 3]` show the item's ranking on each list, Prot first then Arms or Fury, each in its list's color (blue Prot, red Arms, orange Fury): `BiS` for the top pick (and co-BiS items), otherwise its position in that slot (2, 3, 4...). `-` means that list doesn't have it.
- **Dungeons tab** (also `/bis where`): starts with **Top dungeons for you**, the 5 dungeons ranked by how many BiS drops you still need there, then #2 picks, then total upgrades, shown as "3 BiS, 2 #2, 7 total [Prot | Fury]" (the bracket is upgrades per list). Below that, every dungeon that still has something for you in the same order, with the bosses and items, epics first. Click a dungeon's name to collapse it (remembered), or use **Collapse all**. Items no dungeon boss drops are grouped below by source (crafted, quest rewards, reputation, vendor/currency, PvP, world drops...), with where each comes from.
- **Dungeon panel:** when you zone into a dungeon with list items you don't have yet, a small panel opens listing just the bosses that matter and their items (`[1]`, `[2]` or `[1+2]` = which list), and chat gets a one-line-per-boss summary. Bosses grey out as they die (from the encounter ending, your target dying, or looting the corpse). Bosses with nothing for you are counted, not listed. Drag it to move it, `/bis dungeon` hides/shows it.
- **Boss tooltips:** inside a dungeon, mousing over a boss lists the BiS items it drops.

## Where drop info comes from

1. **ForeverDungeonJournal** (if installed): its boss loot tables, read live in game.
2. **Drops you've seen:** every green-or-better equippable item in a loot window inside a dungeon is saved with the dungeon and the boss you were looting (your dead target), so custom or missing dungeons fill in as you run them.

## Troubleshooting

- `/bis log` opens the log window shared by all these addons (`/bis log errors | clear | verbose | chat`): Ctrl+A, Ctrl+C to copy it. **Last session** shows the one before (handy after a crash or relog). **Add snapshot** (or `/bis snapshot`) adds the current state: lists, whether ForeverDungeonJournal is found, the instance and its journal match, and which hooks have run.
- `/bis verbose` also prints each log line in chat as it happens.
- It logs startup (client version, which tooltip and bag/loot hooks got installed), entering a dungeon (journal match and bosses with list items), boss kills, loot windows, rolls, learned drops, alerts, imports, and any error in the addon's hooks.
- "BisTracker has been blocked from an action" popup: chat names the blocked function, and the log line also lists which of the addon's hooks ran in the 2 seconds before, which points at the cause. `/bis blocked` lists the last 10. Copy `/bis log` and report it.
- The log is also saved in `WTF\Account\<account>\<realm>\<character>\SavedVariables\BisTracker.lua` (`log`, `logPrev`).

Lists and learned drops are saved per character in `WTF\Account\<account>\<realm>\<character>\SavedVariables\BisTracker.lua`.
