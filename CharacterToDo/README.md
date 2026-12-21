# Character To-Do

A running to-do list for each character, numbered in priority order. `/todo`

## Install

Run `.\scripts\deploy.ps1 CharacterToDo` from the repo root (see the [repo README](../README.md)), or copy the `CharacterToDo` folder into `World of Warcraft/_forever_/Interface/AddOns/`. Restart the game fully the first time so it picks up the icon (`/reload` doesn't load new files).

## Using it

- **Add:** type in the box at the top and press Enter (or click **Add**). Shift-click an item, quest or spell while the box has focus to put its link in the task.
- **Priority numbers:** tasks are numbered 1, 2, 3… from the top and renumber whenever you move, finish or delete one.
- **Reorder:** drag a task up or down (a gold line shows where it lands; dragging near the edge scrolls). The arrow buttons move it one place; Shift-click an arrow to send it to the top or bottom.
- **Done / edit / delete:** left-click a task to tick it off (it moves to the Done list), right-click to edit it, red button to delete.
- **Done list:** the **Show done** button switches to your finished tasks, newest first; hover one to see when you finished it. Click a task there to put it back on the to-do list at its old spot. **Clear done** empties the Done list for good.
- **Minimap button:** click to open or close; hover to see your open tasks; drag to move it round the minimap.

Each character has its own list (`CharacterToDoDB`, saved per character). The window remembers where you put it and whether it was open.

## Commands

- `/todo`: open or close the window
- `/todo add <text>`: add a task without opening the window
- `/todo done`: open the Done list
- `/todo clear`: empty the Done list
- `/todo opacity <20-100>`: how solid the glass window is (default 80)
- `/todo errors`: open the error log (Ctrl+A, Ctrl+C to copy it)
- `/todo errors clear`: empty the error log

## Error log

Every script handler runs inside an error catcher. An error doesn't pop up the Lua error window; it's saved instead, and the first one each session prints a chat line pointing to `/todo errors`. The same error repeated is one entry with a count, first/last time, character and build. The log keeps the 50 latest unique errors in `CharacterToDoErrors` (account-wide, in `WTF\Account\<account>\SavedVariables\CharacterToDo.lua`). A per-frame `OnUpdate` that errors switches itself off after the first failure.
