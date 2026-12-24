# CarrotSwap changelog

## 1.3.2
- Less work in combat: buff changes no longer start a timer and a log entry each. One check runs when combat ends.

## 1.3.1
- Shared log updated: setting the log up twice with saved errors no longer freezes the game.

## 1.3.0
- Shared log: `/carrot log` opens one window with the logs of all these addons (also `/alog`). This session, last session and an error list that is kept across sessions with counts.
- Logs each swap, and why a swap waited or didn't happen.
- `/carrot log clear | verbose | chat`.

## 1.2.2
- Fixed the "attempt to call a nil value" error that repeated every half second while mounted, and the carrot never going on. The Forever client has `GetItemCount` (and possibly `EquipItemByName`) only under `C_Item`, so the addon now uses those, falling back to the old globals.

## 1.2.1
- Listed under a **Custom** category in the in-game AddOns list.

## 1.2
- Mount state is also checked twice a second, so dismounts the events miss still swap the trinket back.
- Icon in the in-game AddOns list.

## 1.1
- Always takes the carrot off when you dismount, even if it was put on by hand or before a /reload.

## 1.0
- Equips Carrot on a Stick when you mount and restores your old trinket when you dismount; swaps wait for combat to end. Interface 16001 for the Forever client.
- Moved here from the auctionhouse repo on 2026-12-01.
