# Character To-Do changelog

## 1.6.1
- The glass look comes from `GlassLook.lua`, shared with the other addons. Windows look the same as before.
- New file: restart the game after updating.

## 1.6.0
- `/todo minimap` hides or shows the minimap button.
- The minimap button comes from `MinimapButton.lua`, shared with the other addons. Its position and hidden state carry over.
- Fix: dragging the button while a minimap addon has collected it no longer pulls it out of that addon's group.
- On a square minimap the button follows the edge, and it adjusts to the minimap's size.
- New file: restart the game after updating.

## 1.5.2
- Fix: shift-clicking an item, quest or spell while typing a task inserts its link again. It was hooked to an old function name Blizzard's code no longer calls.

## 1.5.1
- Shared log updated: setting the log up twice with saved errors no longer freezes the game.

## 1.5.0
- Shared log: `/todo log` opens one window with the logs of all these addons (also `/alog`). This session, last session and an error list that is kept across sessions with counts.
- `/todo errors` opens the shared window's error list. The old separate error file (`CharacterToDoErrors`) is gone.
- `/todo log clear | verbose | chat`.

## 1.4.0
- Glass look to match BiS Tracker and LFG Rivals: see-through dark window with a soft sheen and thin bright edges, flat buttons and checkboxes, an ice-blue accent, and a slim scroll bar that only shows when the list is long. The error log window matches.
- `/todo opacity 20-100` sets how solid the glass is (default 80, saved per character).

## 1.3.0
- Ticking a task off moves it to a separate **Done** list, newest first with the time you finished it. The **Show done** / **Show to-do** button switches lists, and `/todo done` opens the Done list. Tasks already ticked off are moved over automatically.
- Un-ticking a task on the Done list puts it back at its old spot.
- **Clear done** is now only on the Done list. **Hide done** is gone, since finished tasks no longer stay on the to-do list.

## 1.2.1
- Listed under a **Custom** category in the in-game AddOns list.

## 1.2.0
- Error log: handler errors are caught, de-duplicated with counts and saved to `CharacterToDoErrors` instead of popping the Lua error window. One chat warning per session. `/todo errors` shows a copyable log; `/todo errors clear` empties it. An `OnUpdate` that errors turns itself off.

## 1.1.0
- Open tasks are numbered by priority and renumber automatically.
- Drag a task to reorder it, with a drop line and auto-scroll. Shift-click an arrow to move a task to the top or bottom.

## 1.0.0
- First version: per-character list, add/edit/tick/delete, move up/down, Clear done, Hide done, item links in tasks, minimap button, `/todo`.
