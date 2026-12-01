# BiS Tracker

Tracks two BiS lists side by side (say Fury and Prot). Item tooltips tell you where an item sits on each list, list items glow in your bags and loot windows, and inside a dungeon a panel lists the bosses that drop something you want.

Version 1.0 · interface 16001 (WoW Forever 1.60.1) · optional: ForeverDungeonJournal for boss loot tables.

## Install

Run `scripts\deploy.ps1 BisTracker` from the repo root (see the [repo README](../README.md)), or copy this `BisTracker` folder into `World of Warcraft\_forever_\Interface\AddOns\`. Restart the game fully the first time (new files and the icon need it).

## Files

| File | What it does |
|---|---|
| `Lists.lua` | The two lists: import parsing, slot groups, rank of an item on each list |
| `Sources.lua` | Who drops what: ForeverDungeonJournal boss loot plus drops you've seen |
| `Core.lua` | Settings, events, loot and roll alerts, slash commands |
| `Tooltip.lua` | Item tooltip lines and boss tooltip lines |
| `Highlight.lua` | Colored borders in bags, the loot window and roll frames |
| `Dungeon.lua` | The in-dungeon boss panel |
| `UI.lua` | Main window (Compare, Dungeons) and the Import box |

## Setting up your lists

`/bis` opens the window. Click **Import list 1** (or 2), name the list, paste the items and click **Save**. One item per line, best first within each slot. Any of these work:

- item IDs: `12640` or `Head: 12640`
- Wowhead item URLs: `https://www.wowhead.com/forever/item=12640/lionheart-helm`
- item links: shift-click items while the import box has focus
- a gear table copied from a guide page (select the table in your browser, copy, paste). Lines are matched by item name against ForeverDungeonJournal's loot and the items your client has cached. Anything it can't match is printed in chat after saving, so you can add those by ID.

Saving replaces the whole list. Reopening Import shows the current list as `ID  Name` lines you can edit.

Or one item at a time: `/bis add 1 [item]`, `/bis remove [item]`, `/bis name 1 Fury`.

Slots: rings and trinkets are one group each (you wear two), every main-hand or two-hand weapon competes in **Main Hand**, and shields and off-hand items go in **Off Hand**.

## What you get

- **Item tooltips** on anything on either list:
  ```
  BiS  (you have it)
    Fury: Head - BiS
    Prot: wants Helm of Valor
    Drops: Warchief Rend Blackhand - Blackrock Spire
  ```
  Ranks read `BiS`, `alt #1`, `alt #2`... For rings and trinkets it's `pick 2 of 3`.
- **Highlights:** blue border = list 1, orange = list 2, gold = both. Shown in Blizzard's bags, the loot window and Need/Greed roll frames. Bag addons replace Blizzard's bag buttons, so those only get the tooltip.
- **Alerts** (chat plus the on-screen text line, no sound): a list item in your loot window, a roll on one ("Roll on this!"), you looting one, or someone else looting one. `/bis alerts` turns them off.
- **Compare tab:** both lists slot by slot, side by side, with icon, rank, whether you have it, and where it drops. Shift-click links an item, Ctrl-click moves it up within its slot, right-click removes it.
- **Dungeons tab** (also `/bis where`): every dungeon that drops something on your lists, sorted by how many of those you still need, with the bosses and items. Items with no known dungeon source (quests, crafting, raids) are listed at the bottom.
- **Dungeon panel:** when you zone into a dungeon with list items you don't have yet, a small panel opens listing just the bosses that matter and their items (`[1]`, `[2]` or `[1+2]` = which list), and chat gets a one-line-per-boss summary. Bosses grey out as they die. Bosses with nothing for you are counted, not listed. Drag it to move it, `/bis dungeon` hides/shows it.
- **Boss tooltips:** inside a dungeon, mousing over a boss lists the BiS items it drops.

## Where drop info comes from

1. **ForeverDungeonJournal** (if installed): its boss loot tables, read live in game.
2. **Drops you've seen:** every green-or-better equippable item in a loot window inside a dungeon is saved with the dungeon and the boss you were looting (your dead target), so custom or missing dungeons fill in as you run them.

Lists and learned drops are saved per character in `WTF\Account\<account>\<realm>\<character>\SavedVariables\BisTracker.lua`.
