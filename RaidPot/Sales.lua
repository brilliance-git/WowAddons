local _, RP = ...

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
RP.Sales = Sales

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
  for _, L in ipairs(RP.Ledgers(false)) do
    for _, it in ipairs(L.items) do
      if it.name == itemName and RP.ItemRemaining(it) > 0 then return L, it end
    end
  end
end

-- Same key with the same inbox size = the same mail taken twice before the server removed it
local taken = {}

function Sales.OnTake(index)
  if not RP.db or type(index) ~= "number" then return end
  local ok, sale = pcall(Sales.Read, index)
  if not ok or not sale then return end
  local inboxSize = GetInboxNumItems and GetInboxNumItems() or 0
  if taken[sale.key] == inboxSize then return end
  taken[sale.key] = inboxSize

  local L, it = Sales.Match(sale.item)
  if not L then return end
  local count = sale.count or 1
  it.sold = math.min(it.qty, (it.sold or 0) + count)
  it.net = (it.net or 0) + sale.net
  L.sales[#L.sales + 1] = {
    item = sale.item, link = it.link, count = sale.count, gross = sale.gross, cut = sale.cut,
    net = sale.net, ts = time(), char = RP.UnitFullName("player"),
  }
  RP.Print(("Sold %s%s: +%s to |cffffff00%s|r."):format(it.link or sale.item,
    sale.count and (" x" .. sale.count) or "", RP.Money(sale.net), L.name))
  RP.Refresh()
end

function Sales.RemoveSale(L, index)
  local s = L.sales[index]
  if not s then return end
  for _, it in ipairs(L.items) do
    if it.name == s.item then
      it.sold = math.max(0, (it.sold or 0) - (s.count or 1))
      it.net = math.max(0, (it.net or 0) - (s.net or 0))
      break
    end
  end
  table.remove(L.sales, index)
  RP.Refresh()
end

if hooksecurefunc then
  if TakeInboxMoney then hooksecurefunc("TakeInboxMoney", function(i) Sales.OnTake(i) end) end
  if AutoLootMailItem then hooksecurefunc("AutoLootMailItem", function(i) Sales.OnTake(i) end) end
end
