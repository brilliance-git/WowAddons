# LootLedger changelog

## 0.3.0
Fixes from a simulated Onyxia loot night:
- A stack is no longer traded whole when fewer were won: you're asked to split it. Winning a whole stack marks all of it given.
- After Undo, the same rolls can go to the next player.
- **Re-roll tie**: only the tied players roll again.
- Start asks before throwing away rolls, and is ignored for 2 seconds after the timer ends, so a late click on Stop can't restart the roll. It no longer invents a copy when none are left.
- A +1 removed by hand can't cancel a later win once the first award is undone. **Give +1** is ticked again for each copy.
- If the game hides chat during a roll, the raid isn't told a result that may be wrong.
- The Onyxia Hide Backpack is always captured. Loot picked up before the ledger exists is held and added when you start it.
- Loot awarded while the winner's trade is open is added to it. Archived ledgers still hand out loot they owe.
- You're told when a `/reload` cut off a roll, when an undone item was already handed over, and when the game hides who you're trading with.
- A typed timer value counts without pressing Enter. The export marks loot that hasn't been traded yet.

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
