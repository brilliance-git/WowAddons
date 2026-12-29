# LootLedger changelog

## 0.6.1
- Ledgers copied from RaidPot keep RaidPot's raid bank (new in RaidPot 1.3.0): that money is held back here too, instead of being split and mailed. It's set in RaidPot and read at login, logout, `/ll import update` and in shadow mode.

## 0.6.0
- **Shadow mode** (`/ll shadow on`, off by default): run the raid with QuickRoll and RaidPot while LootLedger only watches, then see where it agrees and where it doesn't with `/ll shadow report`. It covers rolls, trades, loot capture, sales and payouts, and sends nothing.

## 0.5.1
- The glass look comes from `GlassLook.lua`, shared with the other addons. Windows look the same as before.
- New file: restart the game after updating.

## 0.5.0
From a comparison with Gargul.
- **Payouts:** the game's own "someone you don't know" pop-up can't lead to paying twice. Nothing is asked while it's open, and a mail that leaves after you answered "Not sent" is still recorded as paid.
- **Trades:** items go in one at a time, and one the game throws back out is tried again.
- **Time left to trade:** shown on the Loot tab and in the roll window for bound loot that's undecided or owed, with warnings at 30 and 10 minutes. The copy that runs out first is traded first, and your own bound copy last.
- **Whisper to winners you can't trade**, off by default: a box in the roll window, or `/ll whisper on`.
- Alt+Click is left to Gargul while it's enabled. Loot isn't added to a trade while the auction house or guild bank is open.

## 0.4.0
Fixes from a full code review.

Payouts:
- Payouts made in RaidPot are read at every login and logout, and the first payout on a copied ledger asks before paying. `/ll import update` keeps payouts made in LootLedger.
- The mail being sent is saved. After a reload, disconnect or timeout you're asked whether it went out, instead of the person going back in the list.
- Taking mail from the inbox can't be mistaken for a payout's result. Nothing is sent if the game doesn't attach the gold.

Loot and rolls:
- Loading an item that's already awarded asks whether it's another copy. An item rolled off the corpse isn't listed twice when you loot it.
- Loading another item or pressing Clear asks before throwing away rolls. An old question can't act on a different item.
- Undo after a tie re-roll brings back everyone's rolls.
- Held loot is also added when tonight's ledger is imported or unarchived.
- Trades: loot isn't added while a vendor, bank or mailbox is open, or on a guess when the game hides who you're trading. If the game refuses one copy of the item, the next is tried.

Pot:
- An auction stack bigger than the ledger's share only credits that share.
- Undo and removing a sale no longer change a kept item of the same name. Removing an item from the pot makes its loot undecided again.
- `/ll add` reads the quantity right with any item link. Imported ledgers can't share a name.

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
