# LootLedger changelog

## 0.1.0
- First test version. Combines RaidPot (ledgers, sales, payouts) and QuickRoll (roll-offs, auto-trade) in a separate addon; neither of those is changed.
- Loot tab: raid loot you pick up is added by itself, then rolled, sent to the pot or kept.
- +1s per ledger: the fewest +1s wins an MS roll, and the roll decides between equal counts. OS rolls ignore +1s.
- Copies RaidPot's ledgers the first time both are enabled. `/ll import` copies newer ones.
- Loot still owed to a winner survives a `/reload`, and is only marked as given if it was in the trade.
