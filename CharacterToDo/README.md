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
- **Minimap button:** click to open or close; hover to see your open tasks; drag to move it round the minimap. `/todo minimap` hides it.

Each character has its own list (`CharacterToDoDB`, saved per character). The window remembers where you put it and whether it was open.

## Commands

- `/todo`: open or close the window
- `/todo add <text>`: add a task without opening the window
- `/todo done`: open the Done list
- `/todo clear`: empty the Done list
- `/todo opacity <20-100>`: how solid the glass window is (default 80)
- `/todo minimap`: show or hide the minimap button
- `/todo log`: the log (`/todo log errors | clear | verbose | chat`)
- `/todo errors`: the error list

## Error log

Every script handler runs inside an error catcher: an error is logged instead of popping up the Lua error window, and chat says so the first time. See `/todo log`.
