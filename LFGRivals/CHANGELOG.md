# LFG Rivals changelog

## 0.8.8
- Fix: any blocked action blamed on this addon (such as copying a name to the clipboard) was treated as a failed search and started one on your next key press. Only a blocked search does that now.
- The log records the call stack of a blocked action, to show which code was stopped.

## 0.8.7
- The glass look comes from `GlassLook.lua`, shared with the other addons. Windows look the same as before.
- New file: restart the game after updating.

## 0.8.6
- Fix: for a listing that covers several wings (Stratholme, Dire Maul, Scarlet Monastery, Blackrock Spire), loot scores and level ranges came from one wing, which could change between sessions. All its wings count now.
- Fix: people asking for one wing in chat are no longer hidden while you search the whole dungeon.
- Dungeon names, boss loot and item quality are read through `JournalData.lua`, shared with BiS Tracker.
- New file: restart the game after updating.

## 0.8.5
- The minimap button comes from `MinimapButton.lua`, shared with the other addons. Its position and hidden state carry over.
- Fix: hiding the button didn't stick when EllesmereUI collects the minimap buttons.
- Fix: dragging the button while a minimap addon has collected it no longer pulls it out of that addon's group.
- On a square minimap the button follows the edge, and it adjusts to the minimap's size.
- New file: restart the game after updating.

## 0.8.4
- Fix: you and your own group members were still listed and suggested, and nobody ever got a `met` tag. The game gives a player's last name separately and it was dropped, so the names never matched. Everyone is now kept by full name.
- `met` entries saved before this only have first names. They can't be matched and expire after 60 days; favorites, avoids and notes already had full names and are unchanged.
- Names and hidden-value checks come from `Util.lua`, shared with the other addons. New file: restart the game after updating.

## 0.8.3
- Fix: channel chat the game hides from addons (boss fights) caused an error. Those messages are skipped.

## 0.8.2
- Shared log updated: setting the log up twice with saved errors no longer freezes the game.

## 0.8.1
- Fix: a Group Finder scan stopped with an error when the game hid a listing's `isDelisted` value from addons. Hidden ("secret") listing, leader and member fields now count as unknown. A listing whose delisted state is hidden stays in the list, and the scan log counts them.
- Fix: drops were not learned from item links coloured by name (`|cnIQ4:`), as this client writes them, neither from loot chat nor the loot window. Both link forms work now.

## 0.8.0
- Shared log: `/rivals log` opens one window with the logs of all these addons (also `/alog`). This session, last session and an error list that is kept across sessions with counts.
- Errors in events, buttons and timers are now caught and logged. `/rivals verbose` still prints log lines in chat (same as `/rivals log chat`).
- `/rivals log clear | verbose | chat`.

## 0.7.0
- Glass look: see-through dark window with a soft sheen, thin bright edges, flat translucent buttons and card-style rows. Opacity is in Options; "Classic Blizzard look" switches back (after /reload).
- The open slot for your role gets a pulsing gold ring.
- Groups with an open slot for your role sort above the rest (after the 0-1 tank rule), with or without the "Needs my role" filter.
- Full groups and groups for dungeons you've outleveled are greyed with the reason.
- A leader listed alone with "LFM ... need heals" shows as a group, not as a solo healer.
- Members whose details haven't loaded show as grey icons instead of empty slots.
- 5-player rows give the note more room; group notes are pale yellow; the group tooltip says what roles are still needed.
- Join's auto-accept skips the invite if you're already in a group, and forgets your other Joins once one is accepted.

## 0.6.6
- Listed under a **Custom** category in the in-game AddOns list.

## 0.6.5
- Groups with 0-1 tanks sort to the top of the Groups tab; groups with 2+ tanks go below them.
- Only one open slot for your role pulses per group, not every one.
- The dungeon list leaves out dungeons you've outleveled (grey).

## 0.6.4
- Icon in the in-game AddOns list (gold magnifying glass, blue vs red).

## 0.6.3
- Removed all sounds; alerts are a chat line and a pulsing minimap button.

## 0.6.2
- Greyed rows show why in the row itself, e.g. `too low (44-54)`.

## 0.6.1
- Mouse-wheel scrolling works on the lists.
- Fixed the "blocked from an action only available to the Blizzard UI" popup: the note editor is now its own window instead of a Blizzard popup.

## 0.6.0
- Zone column, green when someone is in or next to the picked dungeon.
- Friends, guild, favorites, avoid, private notes and a "met" tag; right-click menu.
- Needs my role: open slots for your role pulse; filter groups without one.
- Join button: sends your message and auto-accepts that leader's invite for 5 minutes.
- Sortable Name/Level/Rival/Zone headers; filtered rows greyed instead of hidden.

## 0.5.0
- Uses ForeverDungeonJournal for dungeon level ranges, loot and locations.
- Clear button empties the lists and closes the group suggestion.

## 0.4.0
- Alerts, level filter, dungeon-loot Rival scoring, Build group, whisper templates, contacted marks, group icon tooltips, resizable window.
- Dropdown picks queue a refresh instead of searching (fixes "Interface action failed").

## 0.3 and earlier
- Players and Groups tabs, level column, auto-refresh on key press, troubleshooting log, minimap button, chat LFG parsing, the Rival score.
