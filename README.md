# WoW Addons

My addons for **WoW Forever** (client 1.60.1, interface `16001`). Each top-level folder is one addon, ready to drop into `Interface\AddOns`.

| Addon | Version | What it does |
|---|---|---|
| [LFG Rivals](LFGRivals/README.md) | 0.7.0 | Looking-For-Group as a recruiting list: healers first, then DPS ranked by how little they'd compete with you for loot. Groups tab, group builder, alerts, friends/favorites/avoid, one-click Join. |
| [BiS Tracker](BisTracker/README.md) | 1.14.0 | Two BiS lists side by side: tooltips show where an item sits on each, list items glow in bags and loot, and a dungeon panel lists the bosses that drop your BiS. `/bis` |
| [CarrotSwap](CarrotSwap/README.md) | 1.2.2 | Wears Carrot on a Stick while you're mounted and puts your old trinket back when you dismount. `/carrot` |
| [Warrior Rotation Helper](WarriorRotationHelper/README.md) | 1.9 | Next Fury ability to press (single target + execute), and glows your EllesmereUI CDM Overpower icon after a dodge in any stance. `/wrh` |
| [Character To-Do](CharacterToDo/README.md) | 1.3.0 | A running to-do list per character, numbered by priority: drag to reorder, tick off to a separate Done list, edit, link items. Minimap button, error log. `/todo` |
| [Simple Invite](SimpleInvite/README.md) | 1.1.0 | Invites anyone who whispers you a keyword (default `inv`), and sorts raid groups by spec and party-only buffs (Tremor first for fear fights). `/si`, `/si groups` |
| [QuickRoll](QuickRoll/README.md) | 1.0.3 | Roll-off for one item: collects `/roll`s, awards the winner and puts the item in the trade window. `/qr` |
| [RaidPot](RaidPot/README.md) | 1.0.0 | Weekly raid loot ledger: tracks AH sales from your mail, splits the pot evenly and mails everyone their share. `/rpot` |

## Install

From the repo root in PowerShell:

```powershell
.\scripts\deploy.ps1              # install/update every addon
.\scripts\deploy.ps1 LFGRivals    # just one
.\scripts\deploy.ps1 -Zip         # also build dist\<Addon>.zip
```

It copies into `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns` (change it with `-AddOnsPath`) and makes each installed addon folder match the repo. Saved settings in `WTF\` are never touched.

Or copy an addon's folder into `Interface\AddOns` by hand.

`/reload` picks up changed files; **new** files (like an icon `.tga`) need a full game restart.

## Patches to other people's addons

`patches/<Addon>/` holds tweaks to third-party addons as `git apply` patches, because an addon update overwrites them. These folders have no `.toc`, so `deploy.ps1` skips them.

| Addon | Patch | What it does |
|---|---|---|
| Undermine Real Reminder (Shax) v2.3 | [slim-toast](patches/UndermineRealReminder/README.md) | Replaces the big "LOOT THE COIN!" banner with a one-line toast that dims after 6s. |

## Layout

```
<Addon>/
  <Addon>.toc       metadata, load order, ## IconTexture, ## Category: Custom
  <Addon>.tga       AddOns-list icon: 64x64, 32-bit, uncompressed TGA
  README.md         how to use it
  CHANGELOG.md      what changed per version
  *.lua, *.xml
scripts/deploy.ps1  install / zip
tools/bislists/     builds BiS Tracker lists from WoWSims sims (see its README)
```

## Adding an addon

1. Make a folder named like the addon, with `<Name>.toc` (`## Interface: 16001`, `## Version:`, `## IconTexture: Interface\AddOns\<Name>\<Name>`, `## Category: Custom` so it sits in the Custom group of the AddOns list).
2. Add `README.md` and `CHANGELOG.md`, and a row in the table above.
3. Bump `## Version` in the `.toc` (and the table) with every change, then run `.\scripts\deploy.ps1 <Name>`.
