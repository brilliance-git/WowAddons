# QuickRoll changelog

## 1.0.1
- Fix "attempt to call a nil value" (QuickRoll.lua:509) when loading an item: WoW Forever has no global `GetItemInfo`, so the item icon now comes from `C_Item.GetItemInfoInstant`.

## 1.0.0
- Roll-off for one item: load it (drag, Alt+Click or `/qr [item]`), collect `/roll` results, award the winner, auto-fill the trade window.
- Minimap button, roll timer, tie handling.
- Icon in the in-game AddOns list (a die, on green) and listed under the **Custom** category.
