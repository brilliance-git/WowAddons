# Character To-Do changelog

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
