# RaidPot changelog

## 1.6.0
- **Fix mistakes by hand:** an **Edit** button on every item, sale, income, expense, roster member, deposit and spending. Change a sale's quantity or amount, an item's Sold and Earned, or what someone was paid.
- **Set pot** on the Money tab (or `/rpot pot 97g21s`) makes the pot exactly the amount you type. The difference shows as one line you can remove.
- Changing an item's Sold or Earned adds a **Correction** line to the Money tab, so the pot and the item keep matching. The export lists corrections apart from sales.
- An item's Sold and Earned are now always the sum of its sales. Older raids where too many sales were counted show the real number, like 6/4, instead of stopping at 4/4.
- Removing a sale changes the right item when two have the same name, or when the item was removed and added again.

## 1.5.1
- Fix: a mail sale larger than what the raid had left added all of its gold to the pot. Only the units the raid still has are credited now, with their part of the gold, and chat says how many weren't counted. If a later raid has the item too, the rest goes there.
- Fix: one sale mail could be counted twice when a mail addon asked for its gold again. Separate sales that look the same and are collected together still count one by one.
- Set the quantity of an item to what you're really selling: a stack of 8 sold for an item listed as 1 now credits only 1.
- Sales already in a ledger aren't changed.

## 1.5.0
- **Sidebar:** every group with its raid bank, and every raid by week, newest first. Click one to open it. It replaces the arrows in the window, and a group's page replaces the Account tab. Archived raids are folded away at the bottom.
- **Whole pot kept for the raid bank:** Each, Mailed and Still owed are hidden for that raid, in the window, the payout panel and the export. A group's page hides Mailed and Still owed when none of its raids split anything. Gold you had already mailed before keeping the whole pot still shows.
- The Keep/Sell button on items is gone: what you add is for sale. Items you had already set to Keep still show as kept and don't take sales; remove them with the x.
- The raid bank amount is the same everywhere: shares mailed before you set it are taken off.
- Glass look for the window, the edit dialog and the payout panel.
- New file: restart the game after updating.

## 1.4.1
- The minimap tooltip shows only the total raid bank of each group, the same number as on the Account tab. The latest raid's pot, shares and amounts owed are gone from it; they are still in the window.

## 1.4.0
- **Account tab** (`/rpot account`): all raids with the same group name together, entry by entry, with totals for the pots, what was mailed and the raid bank. Archived ledgers count too.
- Add your own deposits and spending (consumables, repairs...) per group; they change the raid bank balance, not any raid's pot.
- The first page lists every group with its totals.

## 1.3.0
- **Raid bank:** keep some or all of the pot for raid costs. On the Money tab, set a share (`25%`), an amount (`50g`) or the whole pot; or use `/rpot bank`. It comes off the pot first and the rest is split. Set per ledger, off by default.
- The amount kept shows in the window, the payout panel, the minimap tooltip, the export and the payout mails.

## 1.2.4
- The minimap button comes from `MinimapButton.lua`, shared with the other addons. Its position and hidden state carry over.
- Fix: hiding the button didn't stick when EllesmereUI collects the minimap buttons.
- New file: restart the game after updating.

## 1.2.3
- Internal: name handling moved to `Util.lua`, shared with the other addons. New file: restart the game after updating.

## 1.2.2
- Shared log updated: setting the log up twice with saved errors no longer freezes the game.

## 1.2.1
- Fix: `/rpot add` and the Items tab (shift-click, typed links) didn't recognise item links on this client, which colours them by name (`|cnIQ4:`) instead of by hex code. Both forms work now.

## 1.2.0
- Shared log: `/rpot log` opens one window with the logs of all these addons (also `/alog`). This session, last session and an error list that is kept across sessions with counts.
- Logs credited and skipped mail sales, vendor sales, and each payout mail with the game's answer.
- `/rpot log clear | verbose | chat`.

## 1.1.0
- **Edit** button, `/rpot rename` and `/rpot date`: change a ledger's group name and raid date. Ledgers are ordered by raid date.
- Selling a ledger item to a vendor is credited like an AH sale; buying it back removes the sale. The export lists vendor money separately.
- Minimap button (`/rpot minimap` shows or hides it).

## 1.0.0
- Weekly raid loot ledgers: items, roster snapshot, income and expenses, an even split of the pot.
- AH sales credited from "Auction successful" mails.
- Payout panel at the mailbox: one confirmed mail per click.
- Export tab for Discord.
- Icon in the in-game AddOns list (a pot of gold, on purple) and listed under the **Custom** category.
