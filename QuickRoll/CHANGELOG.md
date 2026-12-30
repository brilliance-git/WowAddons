# QuickRoll changelog

## 1.3.0
- History: every roll-off is saved with its instance and day, everyone's rolls, who got the item and whether it was traded. `/qr history` or the **History** button opens it, with a text version to copy.
- +1s: each MS win gives the player a +1 for that raid and day. Among MS rolls the fewest +1s goes first, then the highest roll. Untick **Fewest +1s first** to go by the roll alone; wins are still counted.
- In the history window you can undo an award, or change whether it gives a +1. `/qr newraid` starts everyone at +0 again.
- Pressing Award again for the same winner no longer announces it twice. Click another name to give them a second copy.
- After a trade, only what was in the trade window is taken off the pending list.
- New files: restart the game after updating.

## 1.2.3
- The minimap button comes from `MinimapButton.lua`, shared with the other addons. Its position and hidden state carry over.
- Fix: hiding the button didn't stick when EllesmereUI collects the minimap buttons.
- Fix: dragging the button while a minimap addon has collected it no longer pulls it out of that addon's group.
- New file: restart the game after updating.

## 1.2.2
- Players are kept by full name, so two people with the same first name can both roll and can't get each other's item. Auto-trade compares full names too.
- If the game only gives a first name that several group members share, you get a warning.
- Names and hidden-value checks come from `Util.lua`, shared with the other addons. New file: restart the game after updating.

## 1.2.1
- Shared log updated: setting the log up twice with saved errors no longer freezes the game.

## 1.2.0
- Main spec and off spec: `/roll 100` is MS, `/roll 99` is OS. Any MS roll beats any OS roll; an OS roll wins only if nobody rolled MS.
- The roll announcement says how to roll for each, and the list, the result and the award show MS or OS.

## 1.1.0
- Shared log: `/qr log` opens one window with the logs of all these addons (also `/alog`). This session, last session and an error list that is kept across sessions with counts.
- Logs item loads, every roll (and why one was ignored), announcements chat rejected, awards and trades. `/qr log verbose` also logs each modified item click.
- `/qr log clear | verbose | chat`.

## 1.0.3
- Fix rolls failing in a party or raid ("SendChatMessage(): Invalid escape code in chat message"): WoW Forever colours item links by name (`|cnIQ4:`), which QuickRoll did not recognise, so Alt+Click loaded a broken link and `/qr [item]` only toggled the window.
- If chat still rejects a message, QuickRoll resends it without the link, and the roll carries on either way.

## 1.0.2
- Fix "attempt to index local 'a1' (a secret string value)" on system chat: WoW Forever hides some chat text from addons (for example in combat). QuickRoll now skips it, and warns once per roll-off that /roll results can't be read right now. Trade checks got the same guard.

## 1.0.1
- Fix "attempt to call a nil value" (QuickRoll.lua:509) when loading an item: WoW Forever has no global `GetItemInfo`, so the item icon now comes from `C_Item.GetItemInfoInstant`.

## 1.0.0
- Roll-off for one item: load it (drag, Alt+Click or `/qr [item]`), collect `/roll` results, award the winner, auto-fill the trade window.
- Minimap button, roll timer, tie handling.
- Icon in the in-game AddOns list (a die, on green) and listed under the **Custom** category.
