# QuickRoll

A lightweight roll-off for one item: load it, collect `/roll` results, award the winner, and the addon puts the item in the trade window when they trade you.

Version 1.1.0 · interface 16001 (WoW Forever 1.60.1)

## Install

Run `.\scripts\deploy.ps1 QuickRoll` from the repo root (see the [repo README](../README.md)), or copy this `QuickRoll` folder into `World of Warcraft\_forever_\Interface\AddOns\`.

## Use

1. **Load an item:** drag it onto the window, Alt+Click it (bags, loot window or a chat link), or type `/qr [item link]`, which also starts the roll.
2. **Start** announces the roll. Rolls are read from the `/roll` messages in chat. The roll stops after 15 seconds by default (0 = no timer, stop it yourself).
3. **Award** gives the item to the highest roll, or to the name you clicked in the list. On a tie, click one of the tied names, then Award.
4. **Auto-trade** (on by default): when the winner opens a trade with you, the item is put in the trade window. Check it and accept. Up to 6 items per trade.

The minimap button toggles the window. Drag it to move it around the minimap.

## Commands

| Command | What it does |
|---|---|
| `/qr` or `/quickroll` | Toggle the window |
| `/qr [item]` | Load the item and start rolling |
| `/qr stop`, `/qr award`, `/qr clear` | Stop the roll, award it, clear the window |
| `/qr trades`, `/qr cleartrades` | List or forget items waiting to be traded |
| `/qr minimap` | Show or hide the minimap button |
| `/qr help` | List the commands |
| `/qr log` | Troubleshooting log (`log errors`, `clear`, `verbose`, `chat`) |

Settings are saved in `QuickRollDB`.
