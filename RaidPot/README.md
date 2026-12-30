# RaidPot

A weekly raid loot ledger: list the items the raid is selling, track their Auction House sales, split the pot evenly and mail everyone their share.

Version 1.6.0 · interface 16001 (WoW Forever 1.60.1)

## Install

Run `.\scripts\deploy.ps1 RaidPot` from the repo root (see the [repo README](../README.md)), or copy this `RaidPot` folder into `World of Warcraft\_forever_\Interface\AddOns\`.

## Use

1. **Start a ledger** for the week: `/rpot new <group name>` makes one named `<group> - <date>`.
2. **Roster:** `/rpot snapshot` adds everyone in your raid (you included). Existing members stay.
3. **Items:** `/rpot add <shift-click item> [x3]`, or add them in the Items tab. Only add what you mean to sell.
4. **Sales are credited by themselves.** When you take the gold from an "Auction successful" mail, by hand or through any mail addon, the sale goes to the oldest open ledger that still has that item unsold. The amount credited is the sale price minus the AH cut. Only as many units as the raid has left are credited; the rest of a larger sale isn't counted, so set each item's quantity to what the raid is selling. Items that aren't in a ledger are ignored. Sales are matched by item name, so your own auction of an item the raid is still selling counts as the raid's.
5. **Income and expenses:** `/rpot income 12g50s [note]`, `/rpot expense 5g [note]`. Add deposits lost on expired auctions as an expense.
6. **Raid bank (optional):** funding a raid bank or raid costs? On the **Money** tab, set what to keep: a share (`25%`), an amount (`50g`) or **Whole pot**. It comes off the pot first and only the rest is split and mailed. It's set per ledger and off for each new one. The export and the payout mails say how much was kept. Set it before you start mailing: shares already sent aren't recalculated. With **Whole pot**, the shares, mailed and owed amounts are hidden, since there's nothing to split (unless you had already mailed some).
7. **Payout:** open a mailbox and click **RaidPot payout** next to it. Each click sends one mail to the next member still owed. A member is only marked paid once the game confirms the mail went out, or your gold drops by exactly that amount. Members can be set to keep their share.

## Fixing mistakes

Every line has an **Edit** button. Change what's wrong and press Save; what you don't touch stays as it is.

| Wrong | Where | What you can change |
|---|---|---|
| A sale | Money tab | Quantity and amount. The item's Sold and Earned follow. |
| An income or expense | Money tab | Amount and note. The sign stays as it was unless you type `+` or `-`. |
| An item | Items tab | Quantity, Sold and Earned. A changed Sold or Earned adds a **Correction** line to the Money tab, and Earned changes the pot. |
| What someone was paid | Roster tab | Name and Paid, for example after paying by trade. Anything below their share is owed again and can be mailed. |
| A deposit or spending | Group page | Amount and note |
| The whole pot | Money tab, or `/rpot pot 97g21s` | Type the right amount and click **Set pot**. The difference is added as one line; remove that line to undo it. |

If you lower an item's Sold, the raid has units left again, so the next sale of that item counts.

The pot is sales + income − expenses. What's left after the raid bank is split evenly over the roster. The **Export** tab gives a plain-text summary to paste into Discord.

## Sidebar

The left side of the window lists your groups with their raid bank, then every raid by week, newest first, with its pot. Click a raid to open it, or a group for its account. Weeks start on the realm's reset day. Archived raids are folded away at the bottom. **New week** is below the list. `/rpot use <ledger name>` opens a raid too.

## Account

A group's page (click it in the sidebar) puts every raid with the same group name together, so all your `Wildcard` ledgers are one account (upper and lower case don't matter, any other difference makes a separate group). It lists each raid with its pot and what it kept for the raid bank, and totals the pots, the mailed gold and the raid bank. With more than one group, **All groups** in the sidebar shows them together.

At the bottom, **+ Deposit** and **- Spent** record money that isn't part of a raid's pot, such as consumables you bought. They only change the raid bank balance.

- Archived ledgers still count. Deleted ones don't, so archive old weeks instead of deleting them.
- If some shares were mailed before you set the raid bank, only what was really left counts.
- Rename a group's last ledger and its deposits and spending move along to the new name.

## Commands

| Command | What it does |
|---|---|
| `/rpot` or `/raidpot` | Open the window |
| `/rpot new <group name>` | Start this week's ledger |
| `/rpot account` | Open the current group's account |
| `/rpot use <ledger name>` | Switch ledger |
| `/rpot rename <group name>` | Change the ledger's group name |
| `/rpot date <12/18>` | Change the raid date (also `2026-12-18`, `Dec 18`) |
| `/rpot minimap` | Show or hide the minimap button |
| `/rpot add <item link> [x3]` | Add items |
| `/rpot snapshot` | Add everyone in your raid |
| `/rpot income <12g50s> [note]`, `/rpot expense <5g> [note]` | Money in or out of the pot |
| `/rpot pot <97g21s>` | Correct the pot to this amount |
| `/rpot bank <all \| 25% \| 50g \| off>` | Keep some or all of the pot for the raid bank (alone: show the setting) |
| `/rpot log` | Troubleshooting log (`log errors`, `clear`, `verbose`, `chat`) |

Data is saved in `RaidPotDB`.

## Files

| File | What it does |
|---|---|
| `Core.lua` | Database, ledgers, roster, money, slash commands |
| `Sales.lua` | Reads "Auction successful" mails and credits sales, and corrects them |
| `Payout.lua` | One-mail-per-click payouts, confirmed before marking paid |
| `UI.lua` | Main window: sidebar, raid tabs (Items, Roster, Money, Export) and the group page |
| `MailUI.lua` | Payout panel next to the mailbox |
| `GlassLook.lua` | The glass look, shared with the other addons (edit `shared/GlassLook.lua`) |
| `MinimapButton.lua` | The button itself, shared with the other addons (edit `shared/MinimapButton.lua`) |
| `Minimap.lua` | Minimap button |
