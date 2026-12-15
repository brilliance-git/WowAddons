# Character To-Do changelog

## 1.2.1
- Listed under a **Custom** category in the in-game AddOns list.

## 1.2.0
- Error log: handler errors are caught, de-duplicated with counts and saved to `CharacterToDoErrors` instead of popping the Lua error window. One chat warning per session. `/todo errors` shows a copyable log; `/todo errors clear` empties it. An `OnUpdate` that errors turns itself off.

## 1.1.0
- Open tasks are numbered by priority and renumber automatically.
- Drag a task to reorder it, with a drop line and auto-scroll. Shift-click an arrow to move a task to the top or bottom.

## 1.0.0
- First version: per-character list, add/edit/tick/delete, move up/down, Clear done, Hide done, item links in tasks, minimap button, `/todo`.
