# LootLedger changelog

## 0.2.0
- Glass look on every window, matching BiS Tracker, LFG Rivals and Character To-Do, with a green accent. `/ll opacity 20-100` sets how solid it is.
- New ledger, delete and import questions use LootLedger's own windows instead of Blizzard's pop-ups, which are shared with protected actions. A new ledger's date can be set when you create it.
- The log now covers every change made by hand (pot, roster, +1s, given or owed, sales, settings), when a roll closes and trades open, and roll messages the game hides. Snapshots include the roll, trades and settings.
- The minimap button comes from the shared `MinimapButton.lua`.
- New files: restart the game after updating.

## 0.1.0
- First test version. Combines RaidPot (ledgers, sales, payouts) and QuickRoll (roll-offs, auto-trade) in a separate addon; neither of those is changed.
- Loot tab: raid loot you pick up is added by itself, then rolled, sent to the pot or kept.
- +1s per ledger: the fewest +1s wins an MS roll, and the roll decides between equal counts. OS rolls ignore +1s.
- Copies RaidPot's ledgers the first time both are enabled. `/ll import` copies newer ones.
- Loot still owed to a winner survives a `/reload`, and is only marked as given if it was in the trade.
