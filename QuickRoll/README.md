# QuickRoll

A lightweight roll-off for one item: load it, collect `/roll` results, award the winner, and the addon puts the item in the trade window when they trade you.

Version 1.3.0 · interface 16001 (WoW Forever 1.60.1)

## Install

Run `.\scripts\deploy.ps1 QuickRoll` from the repo root (see the [repo README](../README.md)), or copy this `QuickRoll` folder into `World of Warcraft\_forever_\Interface\AddOns\`.

## Use

1. **Load an item:** drag it onto the window, Alt+Click it (bags, loot window or a chat link), or type `/qr [item link]`, which also starts the roll.
2. **Start** announces the roll. Main spec is `/roll 100` and off spec is `/roll 99`, read from the roll messages in chat. Each player's first MS or OS roll counts; any other range is greyed out and can be corrected once. The roll stops after 15 seconds by default (0 = no timer, stop it yourself).
3. **Award** gives the item to the MS roll with the fewest +1s, then the highest number (or the highest OS roll if nobody rolled MS), or to the name you clicked in the list. On a tie, click one of the tied names, then Award.
4. **Auto-trade** (on by default): when the winner opens a trade with you, the item is put in the trade window. Check it and accept. Up to 6 items per trade.

## +1s

Each MS win gives that player a +1 for the raid: one instance on one day, per character of yours. OS wins don't. Among MS rolls, fewer +1s beats a higher roll, and the list shows each count next to the roll. Untick **Fewest +1s first** to go by the roll alone; wins are still counted.

Everyone starts at +0 in the next raid. A raid that runs past midnight stays the same raid, and so does loot rolled off in a raid group up to 4 hours after leaving the instance. `/qr newraid` starts a new one by hand, for example for a second group in the same instance that day.

## History

`/qr history`, or the **History** button. Pick a raid on the left to see every item rolled off, who got it, and whether QuickRoll saw it traded. Click an item for all its rolls, including earlier rounds if it was rolled again.

- **+1** switches whether that win counts. **Undo** takes the award back, and its +1.
- **Text** shows the raid as plain text to copy into Discord.
- **Delete raid** removes it for good (click twice).

Only roll-offs run through your QuickRoll are recorded. The game writes the file when you log out or `/reload`, so a crash loses what happened since.

The minimap button toggles the window. Drag it to move it around the minimap.

## Commands

| Command | What it does |
|---|---|
| `/qr` or `/quickroll` | Toggle the window |
| `/qr [item]` | Load the item and start rolling |
| `/qr stop`, `/qr award`, `/qr clear` | Stop the roll, award it, clear the window |
| `/qr trades`, `/qr cleartrades` | List or forget items waiting to be traded |
| `/qr history` | Every roll-off by raid, with +1s |
| `/qr newraid` | Start a new raid now, with everyone at +0 |
| `/qr minimap` | Show or hide the minimap button |
| `/qr help` | List the commands |
| `/qr log` | Troubleshooting log (`log errors`, `clear`, `verbose`, `chat`) |

Settings and the history are saved in `QuickRollDB`.
