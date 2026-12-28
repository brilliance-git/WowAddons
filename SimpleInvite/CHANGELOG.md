# Changelog

## 1.3.0
- **Shadow priests go with healers.** Their Dark Inspiration talent gives their own group 15% Spirit. Holy priests and Restoration druids come first, then Discipline, Restoration shamans, and last Holy paladins and mages. Two shadow priests in one group don't stack, so they are spread over the healer groups.
- Vampiric Embrace counts for less: it was halved to 10% on November 16.
- Restoration shamans are preferred for healer groups (Mana Tide, better Mana Spring).
- With *Fear fight* off, tanks also get some value from a shaman's Stoneskin Totem.
- The text under the groups shows how many healers are with a shadow priest.

## 1.2.4
- A whisper only has to start with the keyword: `invite`, `inv pls` and `INV me` now work, not just `inv`.

## 1.2.3
- The minimap button comes from `MinimapButton.lua`, shared with the other addons. Its position and hidden state carry over.
- `/si minimap` hides or shows the button, like the other addons. `/si button` still works.
- Fix: dragging the button while a minimap addon has collected it no longer pulls it out of that addon's group.
- On a square minimap the button follows the edge.
- New file: restart the game after updating.

## 1.2.2
- Internal: checks for values the game hides now come from `Util.lua`, shared with the other addons. New file: restart the game after updating.

## 1.2.1
- Shared log updated: setting the log up twice with saved errors no longer freezes the game.

## 1.2.0
- Shared log: `/si log` opens one window with the logs of all these addons (also `/alog`). This session, last session and an error list that is kept across sessions with counts.
- Logs keyword whispers, invites, who is waiting and raid conversion. `log` can no longer be used as a keyword through `/si log`.
- `/si log clear | verbose | chat`.

## 1.1.0
- **Converts to a raid** when a sixth player whispers the keyword (you must be the party leader). Anyone who does not fit yet waits and is invited once the group is a raid. `/si raid` turns this off.
- **Raid groups window** (`/si groups`, or right-click the minimap button): sorts the raid by spec and by the buffs that still reach only your own group on Forever. Tremor Totem comes first for fear fights (Onyxia), then Mana Spring, Blood Pact, paladin auras and Vampiric Embrace.
- Reads specs by inspecting raid members out of combat; you can change a spec or lock a player in the window.
- Shows the proposed groups and what changes before anything moves; Apply moves players one at a time (leader or assistant, out of combat).
- `/si test`: the window with an example 40-player raid.
- Whispers whose text the game hides from addons are skipped instead of causing an error.
- Right-click on the minimap button now opens the raid groups window (the tooltip shows the status).

## 1.0.1
- Listed under a **Custom** category in the in-game AddOns list.

## 1.0.0

- Auto-invite on a whispered keyword (default `inv`), toggled with `/si`.
- Minimap button: left-click toggles, right-click shows status, drag to move.
