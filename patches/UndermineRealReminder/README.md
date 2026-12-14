# Undermine Real Reminder: slim toast patch

A personal patch for the WoW addon **Undermine Real Reminder** (by Shax). It replaces the large "LOOT THE COIN!" alert banner with a slim, one-line toast.

Made against addon **v2.3**. Only one file changes: `UndermineRealReminder.lua`.

## What the patch changes

- **Layout:** a 30px-tall bar that sizes itself to its text. It shows a small coin icon, `Undermine Real on <Boss>` (the boss name in gold) and a muted `78/165` count. When the coin is already in the loot window, the text reads `Undermine Real is in the loot window`.
- **Removed:** the protruding medallion and its glow aura, the "BOSS LOOT" badge, the title and description lines, the bottom progress bar, the faction crest watermark, the breathing pulse and the × close button. The objects still exist but are hidden, so the rest of the addon keeps working.
- **Dimming:** after 6 seconds the toast fades to 35% opacity instead of hiding, because hiding it would stop the coin polling in `OnUpdate`. Hovering restores full opacity, and the tooltip names the boss. The tuning values are `SLIM_DIM_DELAY` and `SLIM_DIM_ALPHA`.
- **Other states:** the looted, near-cap and cap states reuse the same one-line bar, colored green, orange or red.
- **Unchanged:** right-click to dismiss, Shift-drag to move, the sounds, the scale setting and the saved position.

## Reapply after an addon update

From the `UndermineRealReminder` addon folder:

```powershell
git -c core.autocrlf=false apply --check <WowAddons>\patches\UndermineRealReminder\slim-toast.patch
```

```powershell
git -c core.autocrlf=false apply <WowAddons>\patches\UndermineRealReminder\slim-toast.patch
```

Then type `/reload` in game and press **Test Alert Banner** in the addon's options.

If `--check` fails, the update moved the code. Redo the change by hand in the alert frame section of `UndermineRealReminder.lua`, which starts at the `UI Frame Creation` comment. Use the patch as the reference.

1. Shrink the frame to 300x30, hide `bgGlow`, `topLine`, `barTrack`, `progressBar`, `medallionAura`, `badgeFrame`, `descText`, `statusText` and `closeBtn`, and keep `factionCrest` hidden in `RefreshAlertTheme`.
2. Make the icon 22px and place it inside the bar on the left. Anchor `titleText` (the single line) to the right of the icon, and anchor `bagPillText` (the count) to the right of `titleText`.
3. Add `SetSlimLine` and `ResizeSlimToast`, then route `TriggerAlert`, `LootSuccess` and `TestCapWarning` through `SetSlimLine`.
4. Add `ScheduleSlimDim` and `CancelSlimDim`. Call them in `TriggerAlert`, `LootSuccess`, `TestCapWarning` and `DismissAlert`, and in the `OnEnter` and `OnLeave` handlers.
5. Remove the color pulse from `OnUpdate`, but keep the coin polling.

After that, regenerate the patch against the new version and commit it.
