# LootLedger

One ledger per raid: track the loot, roll it off with +1 priority, trade the winner, and split the pot from everything sold. It combines [RaidPot](../RaidPot/README.md) and [QuickRoll](../QuickRoll/README.md).

Version 0.6.1 (test version) · interface 16001 (WoW Forever 1.60.1)

## Install

Run `.\scripts\deploy.ps1 LootLedger` from the repo root (see the [repo README](../README.md)), or copy this `LootLedger` folder into `World of Warcraft\_forever_\Interface\AddOns\`. Restart the game, since the addon is new.

## Next to RaidPot and QuickRoll

LootLedger has its own saved data and only ever reads RaidPot's.

- **Your RaidPot ledgers are copied** the first time you log in with both enabled. After that the copies are separate: `/ll import` adds newer RaidPot ledgers, `/ll import update` refreshes the items, sales and roster of the ones you already have. Who RaidPot has paid, and what each ledger keeps for the raid bank (set in RaidPot), is read at every login and logout while both are enabled.
- **Payouts are off in LootLedger while RaidPot is enabled**, so nobody is paid twice.
- **Alt+Click stays with QuickRoll or Gargul** while one of them is enabled. Use the Loot tab, drag the item, or `/ll roll [item]`.
- Both addons credit a sale, each to its own copy of the ledger.

To switch over for good: finish any RaidPot payouts, run `/ll import update`, log out, then disable RaidPot and QuickRoll in the AddOns list. The first payout on each copied ledger asks whether RaidPot has paid anyone since. From then on pay only from LootLedger: payouts made there aren't known to RaidPot.

## Shadow mode: try it without using it

Type `/ll shadow on`, then run the raid with QuickRoll and RaidPot as usual. LootLedger only watches: it sends no chat, whispers, trades or mail, and its own roll buttons are off. It applies its rules to what it sees and compares. `/ll shadow report` opens the Shadow tab, and the Export tab has the same list as text.

| Line | Meaning |
|---|---|
| **Match** | LootLedger agrees |
| **Expected** | It differs because of a rule QuickRoll or RaidPot doesn't have: +1s, tie re-rolls, or crediting only the ledger's share of a stack |
| **Your call** | You picked someone who wasn't first |
| **Check** | They disagree about something they should agree on. This is the one to look into. |
| **Not seen** | Hidden by the game, or it hasn't happened yet, such as a trade |

- It compares who won each roll, the rolls both addons read, what you traded to whom, loot that was never captured, sales, and payouts.
- Awards and +1s follow who really got the item, so one difference doesn't upset the rest of the night.
- Items, roster and income follow RaidPot while it's on. Turning it on replaces those in the copied ledgers; loot, +1s and payouts stay.
- It can't test what it doesn't do: filling trades, sending mail and whispering. Hand out loot through QuickRoll, or its rolls can't be followed. You have to be in a group.

## Use

1. **Start a ledger** for the raid: `/ll new <group name>`, then **Snapshot raid** on the Roster tab.
2. **Loot** you pick up in a raid (rare or better, and the Onyxia Hide Backpack) lands on the Loot tab as undecided. It goes on the ledger dated today, whichever one you're viewing. Loot picked up before you start one is held and added when you do. For each item choose:
   - **Roll:** opens the roll window. Press Start, then Award.
   - **To pot:** it will be sold for the raid. Its auction or vendor sale is credited to the pot.
   - **Keep:** neither.
3. **Trade:** the item is put in the trade window when you trade the winner, up to 6 at a time. If your stack is bigger than what they won, you're asked to split it first. If you can't trade the winner right away, tick **Whisper winners I can't trade** in the roll window (or `/ll whisper on`) to have them told to come to you. It's off by default.
   - **Time left:** bound loot that's undecided or still owed shows how long you can still trade it. You're warned at 30 and 10 minutes.
4. **Pot, payouts, export:** as in RaidPot, with one difference. If the game never confirms a payout mail, or you disconnect while it's being sent, LootLedger asks you whether it went out before it pays anyone else. For someone you may not know, the game can ask you to confirm the mail in its own pop-up. Accept or cancel that first; the payout waits for it.

Pressing Roll for another item, Start or Clear asks first if there are rolls you haven't awarded. Loot isn't added to a trade while a vendor, bank, mailbox or auction house is open.

## Who wins

Main spec is `/roll 100`, off spec is `/roll 99`. Each player's first MS or OS roll counts.

1. MS rolls come before OS rolls.
2. Among MS rolls, the fewest +1s comes first, and the highest roll decides between equal counts.
3. OS rolls go by the roll alone.
4. On a tie, **Re-roll tie** lets only the tied players roll again. You can also click a name and press Award.

An MS win gives a +1; an OS win doesn't. Untick **Give +1** in the roll window to award without one, click **+1** on the Loot tab to change it later, or use **-** and **+** on the Roster tab. **Undo** takes back an award and its +1, and keeps the rolls so you can award the next player. Every new ledger starts at +0.

## Commands

| Command | What it does |
|---|---|
| `/ll`, `/ledger` or `/lootledger` | Open the window |
| `/ll roll [item]` | Open the roll window, or load the item and start rolling |
| `/ll stop`, `/ll award`, `/ll clear` | Stop the roll, award it, clear the window |
| `/ll loot <item>` | Add an item to the loot list of the ledger you're viewing |
| `/ll capture on`, `off`, `uncommon`, `rare`, `epic` | Which raid loot is added by itself |
| `/ll shadow on`, `off`, `report`, `clear` | Only watch QuickRoll and RaidPot, and compare |
| `/ll whisper on`, `off` | Whisper winners you can't trade right away (off by default) |
| `/ll opacity <20-100>` | How solid the glass windows are (default 80) |
| `/ll import`, `/ll import update` | Copy new RaidPot ledgers, or refresh the copied ones |
| `/ll new`, `use`, `rename`, `date`, `add`, `snapshot`, `income`, `expense`, `minimap` | Same as in [RaidPot](../RaidPot/README.md#commands) |

## Log

`/ll log` opens the shared log window on LootLedger (`log errors`, `clear`, `verbose`, `chat`). It records every roll, award, +1 change, trade, pot and roster change, sale, payout, import and setting, and any error. **Add snapshot** writes down the current state. `log verbose` adds item clicks, commands and loot below the quality limit. See [Logs](../README.md#logs).

## Where it's saved

On your computer, in `WTF\Account\<account>\SavedVariables\LootLedger.lua`. The game writes that file when you log out or `/reload`, so a crash loses what happened since. Type `/reload` after a raid to be safe.

## Files

| File | What it does |
|---|---|
| `Core.lua` | Database, ledgers, roster, money, slash commands |
| `Glass.lua` | LootLedger's green glass and the "are you sure?" window |
| `Import.lua` | Copies ledgers from RaidPot |
| `Drops.lua` | Loot records, +1 counts, automatic capture |
| `Roll.lua`, `RollUI.lua` | Roll-offs and their window |
| `Trade.lua` | Puts won loot in the trade window and marks it given |
| `Shadow.lua` | Shadow mode: watches QuickRoll and RaidPot and compares |
| `TradeTime.lua` | Time left to trade bound loot |
| `Sales.lua`, `Payout.lua` | Sale credits and payout mails |
| `UI.lua`, `MailUI.lua`, `Minimap.lua` | Main window, mailbox panel, minimap button |
| `Log.lua`, `Util.lua`, `MinimapButton.lua`, `GlassLook.lua` | Shared with the other addons (edit the ones in `shared/`) |
