# EllesmereUI Cooldown Manager: Forever spec swap patch

A personal patch for the WoW addon **EllesmereUI Cooldown Manager** (by Ellesmere). On WoW Forever it switches the Cooldown Manager to the right Prot or Fury layout when you swap spec, then repopulates Ellesmere's bars, so you no longer press **Repopulate from Blizzard CDM** by hand.

Made against addon **v9.7.3**. Two files change in the `EllesmereUICooldownManager` folder:

- `EUI_CDM_ForeverSpecSwap.lua` is new and holds all of the code.
- `EllesmereUICooldownManager.toc` gets two small edits: the new file is added at the end of the `# Main Lua` list, and `CDMSpecSwapFixDB` is added to `## SavedVariables`.

## Why it's needed

WoW Forever gives each class one spec, so a warrior is spec `71` as Prot and as Fury. Ellesmere stores its bars by spec and only rebuilds when the spec changes, so a dual-spec swap ("Activate Primary/Secondary Spec") looks like a plain talent change to it. Blizzard's Cooldown Manager doesn't switch either: both of your layouts belong to the same spec, so it stays on whichever one was active.

## What the patch does

- **Detects the swap:** when the active talent group (1 = primary, 2 = secondary) or talent config ID changes. As a fallback, it also counts a change of 4 or more spells in Blizzard's Essential and Utility cooldown viewers.
- **Switches the layout:** it remembers one Blizzard CDM layout per talent group and picks it up when you choose a layout from Blizzard's Cooldown Manager dropdown (or type `/cdmswap bind`). On a swap it saves that layout as the active one (the layout manager's `SetActiveLayoutByID` and `SaveLayouts`, with notifications locked), then pops up a **Reload UI** button so Blizzard loads it itself (WoW only lets an addon reload the UI from a click). Choosing **Later** leaves the new layout saved; type `/reload` when ready. Switching the live viewers from addon code taints them, which caused "attempted to index a table that cannot be accessed while tainted" errors in `CooldownViewer.lua` when a tracked buff such as Battle Stance was active. In combat the popup waits until combat ends. Within 30 seconds of its own reload it shows a `/reload` hint instead, so a layout that won't stick can't loop.
- **Repopulates:** it waits until Blizzard's viewers stop changing, then calls Ellesmere's own `ns.RepopulateFromBlizzard()`, the same code the options button runs. In combat it waits until combat ends.
- **At login:** it repopulates after its own reload, or if anything changed since the last session. If the wrong layout is active it saves the right one and reloads.
- **Chat:** silent when a swap works, apart from the reload popup. It prints an orange warning only when something goes wrong: a layout it can't switch to, no layout set yet for a spec (once per session), or a failed repopulate. `/cdmswap quiet` turns success messages back on.
- **Retail:** it does nothing. It only runs when `EllesmereUI.IS_FOREVER` is true.
- **Log:** it records swap events to `CDMSpecSwapFixDB.log`. The log is written to `WTF\Account\<account>\SavedVariables\EllesmereUICooldownManager.lua` on `/reload` or logout. Turn it off with `/cdmswap log`.

Commands: `/cdmswap` (status), `layouts`, `bind`, `unbind`, `now`, `auto`, `log`, `quiet`, `show`, `clear`, `diff N`.

## Reapply after an addon update

Exit WoW first: a new file in a `.toc` is only picked up when the game starts.

From the `EllesmereUICooldownManager` addon folder:

```powershell
git -c core.autocrlf=false apply --check <WowAddons>\patches\EllesmereUICooldownManager\forever-spec-swap.patch
```

```powershell
git -c core.autocrlf=false apply <WowAddons>\patches\EllesmereUICooldownManager\forever-spec-swap.patch
```

Ignore the "trailing whitespace" warnings: they come from the Windows line endings, which match Ellesmere's own files.

Then start WoW and swap spec. The bars should change with no chat message; an orange `CDMSpecSwap:` line means something went wrong. Your layout pairing survives updates because it's saved data, not addon code.

If `--check` fails, the update most likely changed the `.toc`. Copy `EUI_CDM_ForeverSpecSwap.lua` out of the patch, which adds it whole, then redo the two `.toc` edits by hand. If Ellesmere has since renamed `ns.RepopulateFromBlizzard` or no longer exposes `ns` to the addon's own files, update the calls in the new file to match. After that, regenerate the patch against the new version and commit it.
