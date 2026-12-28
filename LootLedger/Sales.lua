local _, LL = ...

---------------------------------------------------------------------------
-- AH sales. When you take the gold from an "Auction successful" mail (by hand,
-- or through any mail addon: they all call TakeInboxMoney / AutoLootMailItem),
-- we read the invoice and credit the sale to the oldest open ledger that still
-- has that item unsold. Items that aren't in a ledger are ignored, so your
-- personal auctions never mix in.
--
-- Credited amount = sale price - AH cut. The deposit comes back to you in the
-- same mail and isn't pot money. Deposits lost on expired auctions can be added
-- as an expense.
---------------------------------------------------------------------------
local Sales = {}
LL.Sales = Sales

local function Escape(s) return (s:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")) end

-- "Auction successful: Gromsblood (20)" -> "Gromsblood", 20
local function ParseSubject(subject)
  local fmt = type(AUCTION_SOLD_MAIL_SUBJECT) == "string" and AUCTION_SOLD_MAIL_SUBJECT or "Auction successful: %s"
  local a, b = fmt:find("%s", 1, true)
  if type(subject) ~= "string" or not a then return nil end
  local what = subject:match("^" .. Escape(fmt:sub(1, a - 1)) .. "(.+)" .. Escape(fmt:sub(b + 1)) .. "$")
  if not what then return nil end
  local name, count = what:match("^(.-)%s*%((%d+)%)$")
  if name and name ~= "" then return name, tonumber(count) end
  return what
end

function Sales.Read(index)
  local _, _, _, subject, money, _, daysLeft = GetInboxHeaderInfo(index)
  money = tonumber(money) or 0
  if money <= 0 then return nil end
  local sale
  if GetInboxInvoiceInfo then
    local invoiceType, itemName, _, bid, _, _, consignment, _, _, _, count = GetInboxInvoiceInfo(index)
    bid = tonumber(bid) or 0
    if invoiceType == "seller" and type(itemName) == "string" and itemName ~= "" and bid > 0 then
      local cut = math.max(0, tonumber(consignment) or 0)
      count = tonumber(count)
      sale = { item = itemName, count = (count and count > 0) and count or nil, gross = bid, cut = cut, net = bid - cut }
    elseif invoiceType then
      return nil -- a buyer invoice or a pending sale
    end
  end
  if not sale then
    local name, count = ParseSubject(subject)
    if not name then return nil end
    sale = { item = name, count = count, gross = money, cut = 0, net = money }
  end
  sale.key = table.concat({ tostring(subject), money, sale.gross, sale.cut, tostring(daysLeft) }, "|")
  return sale
end

-- Oldest open ledger with this item unsold
function Sales.Match(itemName)
  for _, L in ipairs(LL.Ledgers(false)) do
    for _, it in ipairs(L.items) do
      if it.name == itemName and LL.ItemRemaining(it) > 0 then return L, it end
    end
  end
end

-- Same key with the same inbox size = the same mail taken twice before the server removed it
local taken = {}

function Sales.OnTake(index)
  if not LL.db or type(index) ~= "number" then return end
  local ok, sale = pcall(Sales.Read, index)
  if not ok then LL.Log.Error("sales", "reading mail", index, sale) return end
  if not sale then return end
  local inboxSize = GetInboxNumItems and GetInboxNumItems() or 0
  if taken[sale.key] == inboxSize then return end
  taken[sale.key] = inboxSize

  LL.Shadow.Mirror() -- items just added in RaidPot
  local L, it = Sales.Match(sale.item)
  LL.Log.Add("sales", "mail gold:", sale.item, "x", sale.count or 1, "net", sale.net, "->", L and L.name or "not on a ledger")
  if not L then return end
  local count, left = sale.count or 1, LL.ItemRemaining(it)
  if count > left then
    -- Part of the stack was your own: only the ledger's share goes to the pot
    LL.Print(("%s sold as a stack of %d, but %s only has %d left. Only that part is credited."):format(it.link or sale.item, count, L.name, left))
    local net = math.floor(sale.net * left / count)
    sale.gross = math.floor(sale.gross * left / count)
    sale.net, sale.cut, sale.count, count = net, sale.gross - net, left, left
  end
  it.sold = math.min(it.qty, (it.sold or 0) + count)
  it.net = (it.net or 0) + sale.net
  L.sales[#L.sales + 1] = {
    item = sale.item, link = it.link, count = sale.count, gross = sale.gross, cut = sale.cut,
    net = sale.net, ts = time(), char = LL.UnitFullName("player"),
  }
  LL.Print(("Sold %s%s: +%s to |cffffff00%s|r."):format(it.link or sale.item,
    sale.count and (" x" .. sale.count) or "", LL.Money(sale.net), L.name))
  LL.Refresh()
end

function Sales.RemoveSale(L, index)
  local s = L.sales[index]
  if not s then return end
  for _, it in ipairs(L.items) do
    if it.name == s.item and (it.sold or 0) > 0 then
      it.sold = math.max(0, (it.sold or 0) - (s.count or 1))
      it.net = math.max(0, (it.net or 0) - (s.net or 0))
      break
    end
  end
  table.remove(L.sales, index)
  LL.Log.Add("sales", "removed", s.item, "x", s.count or 1, "net", s.net, "from", L.name)
  LL.Refresh()
end

if hooksecurefunc then
  if TakeInboxMoney then hooksecurefunc("TakeInboxMoney", LL.Log.Guard("Sales.OnTake", function(i) Sales.OnTake(i) end)) end
  if AutoLootMailItem then hooksecurefunc("AutoLootMailItem", LL.Log.Guard("Sales.OnTake", function(i) Sales.OnTake(i) end)) end
end

---------------------------------------------------------------------------
-- Vendor sales. Right-clicking a bag item while a merchant is open sells it
-- (every bag addon ends up in UseContainerItem). If that item is unsold on an
-- open ledger, its vendor price is credited like an AH sale, only for the
-- units the ledger still has. Buying it back from the merchant undoes it.
---------------------------------------------------------------------------
local function BagItem(bag, slot)
  if C_Container and C_Container.GetContainerItemInfo then
    local info = C_Container.GetContainerItemInfo(bag, slot)
    if info then return info.hyperlink, info.stackCount or 1 end
  elseif GetContainerItemInfo then
    local _, count, _, _, _, _, link = GetContainerItemInfo(bag, slot)
    return link, count or 1
  end
end

local vendored = {} -- this session's vendor sales, newest last: { ledger, sale }
local lastUse = {}  -- "bag:slot" -> GetTime(), so a wrapped API firing twice counts once

function Sales.OnVendor(bag, slot)
  if not LL.db or not (MerchantFrame and MerchantFrame:IsShown()) then return end
  if type(bag) ~= "number" or type(slot) ~= "number" then return end
  local key, now = bag .. ":" .. slot, GetTime()
  if lastUse[key] and now - lastUse[key] < 0.5 then return end
  lastUse[key] = now

  LL.Shadow.Mirror()
  local link, stack = BagItem(bag, slot)
  local name = LL.ItemNameFromLink(link)
  if not name then return end
  local ItemInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
  local sellPrice = ItemInfo and select(11, ItemInfo(link))
  if not sellPrice then
    if Sales.Match(name) then LL.Error(("Couldn't get the vendor price of %s, so it isn't credited. Add it with /ll income."):format(link)) end
    return
  end
  if sellPrice <= 0 then return end -- merchant won't buy it

  local L, it = Sales.Match(name)
  if not L then return end
  local count = math.min(stack, LL.ItemRemaining(it))
  local net = sellPrice * count
  it.sold = (it.sold or 0) + count
  it.net = (it.net or 0) + net
  local sale = {
    item = name, link = it.link, count = count, gross = net, cut = 0, net = net,
    ts = time(), char = LL.UnitFullName("player"), source = "vendor",
  }
  L.sales[#L.sales + 1] = sale
  vendored[#vendored + 1] = { ledger = L, sale = sale }
  LL.Print(("Vendored %s x%d: +%s to |cffffff00%s|r."):format(it.link, count, LL.Money(net), L.name))
  LL.Refresh()
end

function Sales.OnBuyback(index)
  local link = GetBuybackItemLink and GetBuybackItemLink(index)
  local name = LL.ItemNameFromLink(link)
  if not name then return end
  for i = #vendored, 1, -1 do
    local v = vendored[i]
    if v.sale.item == name then
      table.remove(vendored, i)
      for j, s in ipairs(v.ledger.sales) do
        if s == v.sale then
          Sales.RemoveSale(v.ledger, j)
          LL.Print(("Bought back %s: vendor sale removed from %s."):format(link, v.ledger.name))
          return
        end
      end
      return
    end
  end
end

if hooksecurefunc then
  if C_Container and C_Container.UseContainerItem then
    hooksecurefunc(C_Container, "UseContainerItem", LL.Log.Guard("Sales.OnVendor", function(bag, slot) Sales.OnVendor(bag, slot) end))
  end
  if UseContainerItem then
    hooksecurefunc("UseContainerItem", LL.Log.Guard("Sales.OnVendor", function(bag, slot) Sales.OnVendor(bag, slot) end))
  end
  if BuybackItem then
    hooksecurefunc("BuybackItem", LL.Log.Guard("Sales.OnBuyback", function(index) Sales.OnBuyback(index) end))
  end
end
