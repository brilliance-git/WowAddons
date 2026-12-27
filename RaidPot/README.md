# RaidPot

A weekly raid loot ledger: list the items the raid is selling, track their Auction House sales, split the pot evenly and mail everyone their share.

Version 1.2.2 · interface 16001 (WoW Forever 1.60.1)

## Install

Run `.\scripts\deploy.ps1 RaidPot` from the repo root (see the [repo README](../README.md)), or copy this `RaidPot` folder into `World of Warcraft\_forever_\Interface\AddOns\`.

## Use

1. **Start a ledger** for the week: `/rpot new <group name>` makes one named `<group> - <date>`.
2. **Roster:** `/rpot snapshot` adds everyone in your raid (you included). Existing members stay.
3. **Items:** `/rpot add <shift-click item> [x3]`, or add them in the Items tab.
4. **Sales are credited by themselves.** When you take the gold from an "Auction successful" mail, by hand or through any mail addon, the sale goes to the oldest open ledger that still has that item unsold. The amount credited is the sale price minus the AH cut. Items that aren't in a ledger are ignored, so your own auctions never mix in.
5. **Income and expenses:** `/rpot income 12g50s [note]`, `/rpot expense 5g [note]`. Add deposits lost on expired auctions as an expense.
6. **Payout:** open a mailbox and click **RaidPot payout** next to it. Each click sends one mail to the next member still owed. A member is only marked paid once the game confirms the mail went out, or your gold drops by exactly that amount. Members can be set to keep their share.

The pot is sales + income − expenses, split evenly over the roster. The **Export** tab gives a plain-text summary to paste into Discord. Older ledgers stay available: use the arrows in the window or `/rpot use <ledger name>`.

## Commands

| Command | What it does |
|---|---|
| `/rpot` or `/raidpot` | Open the window |
| `/rpot new <group name>` | Start this week's ledger |
| `/rpot use <ledger name>` | Switch ledger |
| `/rpot rename <group name>` | Change the ledger's group name |
| `/rpot date <12/18>` | Change the raid date (also `2026-12-18`, `Dec 18`) |
| `/rpot minimap` | Show or hide the minimap button |
| `/rpot add <item link> [x3]` | Add items |
| `/rpot snapshot` | Add everyone in your raid |
| `/rpot income <12g50s> [note]`, `/rpot expense <5g> [note]` | Money in or out of the pot |
| `/rpot log` | Troubleshooting log (`log errors`, `clear`, `verbose`, `chat`) |

Data is saved in `RaidPotDB`.

## Files

| File | What it does |
|---|---|
| `Core.lua` | Database, ledgers, roster, money, slash commands |
| `Sales.lua` | Reads "Auction successful" mails and credits sales |
| `Payout.lua` | One-mail-per-click payouts, confirmed before marking paid |
| `UI.lua` | Main window: Items, Roster, Money and Export tabs |
| `MailUI.lua` | Payout panel next to the mailbox |
| `MinimapButton.lua` | The button itself, shared with the other addons (edit `shared/MinimapButton.lua`) |
| `Minimap.lua` | Minimap button |
