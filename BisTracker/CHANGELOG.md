# BiS Tracker changelog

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
