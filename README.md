# WoW Addons

My addons for **WoW Forever** (client 1.60.1, interface `16001`). Each top-level folder is one addon, ready to drop into `Interface\AddOns`.

| Addon | Version | What it does |
|---|---|---|
| [LFG Rivals](LFGRivals/README.md) | 0.8.8 | Looking-For-Group as a recruiting list: healers first, then DPS ranked by how little they'd compete with you for loot. Groups tab, group builder, alerts, friends/favorites/avoid, one-click Join. |
| [BiS Tracker](BisTracker/README.md) | 1.24.5 | Simmed Prot, Arms and Fury BiS lists with a tab per spec, plus each slot's best dungeon target: tooltips show where an item sits, list items glow in bags and loot, and a dungeon panel lists the bosses that drop your BiS. `/bis` |
| [CarrotSwap](CarrotSwap/README.md) | 1.3.2 | Wears Carrot on a Stick while you're mounted and puts your old trinket back when you dismount. `/carrot` |
| [Warrior Rotation Helper](WarriorRotationHelper/README.md) | 1.11.4 | Next Fury ability to press (single target + execute), and glows your EllesmereUI CDM Overpower icon after a dodge in any stance. `/wrh` |
| [Character To-Do](CharacterToDo/README.md) | 1.6.1 | A running to-do list per character, numbered by priority: drag to reorder, tick off to a separate Done list, edit, link items. Glass look, minimap button, error log. `/todo` |
| [Simple Invite](SimpleInvite/README.md) | 1.3.0 | Invites anyone whose whisper starts with a keyword (default `inv`), and sorts raid groups by spec and party-only buffs (Tremor first for fear fights). `/si`, `/si groups` |
| [QuickRoll](QuickRoll/README.md) | 1.2.3 | Roll-off for one item: collects MS (`/roll 100`) and OS (`/roll 99`) rolls, awards the winner and puts the item in the trade window. `/qr` |
| [RaidPot](RaidPot/README.md) | 1.4.0 | Weekly raid loot ledger: tracks AH sales from your mail and vendor sales, keeps a cut for the raid bank if you want, splits the pot evenly and mails everyone their share. Totals per group over all raids. `/rpot` |
| [LootLedger](LootLedger/README.md) | 0.6.1 | Test version of RaidPot and QuickRoll in one: raid loot, rolls with +1 priority, trades and the pot in one ledger per raid. Glass look. Runs next to both. `/ll` |
| [Auto Replace Enchant](AutoReplaceEnchant/README.md) | 1.0.0 | Presses Yes on the "replace existing enchant?" pop-up for you while it's on. `/are` |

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
| EllesmereUI Cooldown Manager | [forever-spec-swap](patches/EllesmereUICooldownManager/README.md) | Makes the cooldown bars follow a spec swap on Forever. |

## Logs

Every addon here writes to the same kind of log. `/alog` opens one window with all of them (`/alog quick` picks one, `/alog errors` lists errors), and each addon's own command opens it too: `/qr log`, `/todo log`, `/wrh log`...

- **This session / Last session / Errors:** errors are kept across sessions, with a count and a stack trace.
- `<command> log clear`, `log verbose` (more detail) and `log chat` (also print lines in chat).
- On disk: `log`, `logPrev` and `logErrors` in the addon's file under `WTF\Account\<account>\...\SavedVariables\`, written on `/reload` or logout.

The code is `shared/Log.lua`; each addon carries an identical `Log.lua` so it also works alone. Edit only the shared one: `deploy.ps1` copies it into the addons before installing.

## Layout

```
<Addon>/
  <Addon>.toc       metadata, load order, ## IconTexture, ## Category: Custom
  <Addon>.tga       AddOns-list icon: 64x64, 32-bit, uncompressed TGA
  README.md         how to use it
  CHANGELOG.md      what changed per version
  *.lua, *.xml
shared/Log.lua      the log every addon uses (copied into each as Log.lua)
shared/Util.lua     player names and hidden values (copied into the addons that use it)
shared/MinimapButton.lua   the minimap button (copied into the addons that have one)
shared/JournalData.lua   dungeons, boss loot and item quality (copied into the addons that use it)
shared/GlassLook.lua   the glass windows and buttons (copied into the addons that use it)
scripts/deploy.ps1  sync shared files, install, zip
scripts/check.py    checks every pull request must pass (run by .github/workflows/pr.yml)
tools/bislists/     builds BiS Tracker lists from WoWSims sims (see its README)
```

## Adding an addon

1. Make a folder named like the addon, with `<Name>.toc` (`## Interface: 16001`, `## Version:`, `## IconTexture: Interface\AddOns\<Name>\<Name>`, `## Category: Custom` so it sits in the Custom group of the AddOns list).
2. List `Log.lua` first in the `.toc` and copy `shared/Log.lua` in. Call `ns.Log.Attach(db, "/cmd")` once the saved variables load, and start each file with `local CreateFrame = ns.Log.CreateFrame` and `local C_Timer = ns.Log.Timer` so errors are caught.
3. Add `README.md` and `CHANGELOG.md`, and a row in the table above.
4. Bump `## Version` in the `.toc` (and the table) with every change, then run `.\scripts\deploy.ps1 <Name>`.
