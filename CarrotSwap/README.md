# CarrotSwap

Equips **Carrot on a Stick** (item 11122) when you mount and puts your old trinket back when you dismount.

## Install

Run `.\scripts\deploy.ps1 CarrotSwap` from the repo root (see the [repo README](../README.md)), or copy the `CarrotSwap` folder into `World of Warcraft/_forever_/Interface/AddOns/`. Restart the game fully the first time so it picks up the icon (`/reload` doesn't load new files).

The TOC lists interface `16001`. If the client says "Incompatible" or "out of date", run `/dump (select(4, GetBuildInfo()))` in game and put that number in `CarrotSwap.toc`.

## How it works

- **Mount:** the carrot goes into the bottom trinket slot (14) by default. Nothing happens if it isn't in your bags.
- **Dismount:** the last trinket you wore in that slot goes back on. If the slot was empty before, the carrot goes back into your bags.
- **Combat:** gear can't be changed in combat, so a swap waits until combat ends.
- **Flight paths** don't count as mounted.
- Mount state is checked on aura events and twice a second as a backup, so dismounts the events miss still swap.
- Equipping an on-use trinket starts its 30-second cooldown, so put the carrot in the slot of your less important trinket.

## Commands

- `/carrot`: shows the version, whether it's on, and the slot it uses
- `/carrot on` / `/carrot off`
- `/carrot 13` / `/carrot 14`: top or bottom trinket slot
- `/carrot debug`: prints a grey line in chat for each swap it tries

## Log

`/carrot log` opens the log window shared by all these addons (`/carrot log errors | clear | verbose | chat`). Errors are logged there instead of popping up.
