local _, RP = ...

---------------------------------------------------------------------------
-- AH sales. When you take the gold from an "Auction successful" mail (by hand,
-- or through any mail addon: they all call TakeInboxMoney / AutoLootMailItem),
-- we read the invoice and credit the sale to the oldest open ledger that still
-- has that item unsold, but never for more units than ledgers have left. Items
-- that aren't in a ledger are ignored. Sales are matched by item name: your own
-- auction of an item the raid is still selling counts as the raid's.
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

local function MailKey(subject, money) return tostring(subject) .. "|" .. money end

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
  sale.key = MailKey(subject, money)
  sale.daysLeft = daysLeft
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

-- Mail addons ask for the same mail's gold again until the server has taken it,
-- and mails have no id. So count look-alikes (same subject and gold): with n of
-- them holding gold in the inbox, at most n takes can be real. A take is settled
-- when one of them loses its gold.
local pending = {} -- mail key -> { n = in the inbox, open = takes not settled yet, last = { index, size, daysLeft } }

local function InboxSize() return GetInboxNumItems and GetInboxNumItems() or 0 end

local function CountMails(key)
  local n = 0
  for i = 1, InboxSize() do
    local _, _, _, subject, money = GetInboxHeaderInfo(i)
    money = tonumber(money) or 0
    if money > 0 and MailKey(subject, money) == key then n = n + 1 end
  end
  return n
end

local function Settle(key)
  local p = pending[key]
  if not p then return end
  local n = CountMails(key)
  if n < p.n then
    p.open = math.max(0, p.open - (p.n - n))
    p.last = nil
  end
  p.n = n
  if p.open == 0 then pending[key] = nil end
end

function Sales.OnInboxUpdate()
  for key in pairs(pending) do Settle(key) end
end

-- True the first time this mail's gold is taken
local function FirstTake(index, sale)
  Settle(sale.key)
  local p = pending[sale.key]
  if not p then
    p = { n = CountMails(sale.key), open = 0 }
    pending[sale.key] = p
  end
  local size, last = InboxSize(), p.last
  if last and last.index == index and last.size == size and last.daysLeft == sale.daysLeft then return false end
  if p.open >= math.max(1, p.n) then return false end
  p.open = p.open + 1
  p.last = { index = index, size = size, daysLeft = sale.daysLeft }
  return true
end

function Sales.OnTake(index)
  if not RP.db or type(index) ~= "number" then return end
  local ok, sale = pcall(Sales.Read, index)
  if not ok then RP.Log.Error("sales", "reading mail", index, sale) return end
  if not sale then return end
  if not FirstTake(index, sale) then
    RP.Log.Add("sales", "same mail again, not counted:", sale.item, "x", sale.count or 1, "net", sale.net)
    return
  end

  -- Fill what the ledgers have left, oldest first, each with its part of the gold
  local count = sale.count or 1
  local left, gross, net = count, sale.gross, sale.net
  local lastLink
  while left > 0 do
    local L, it = Sales.Match(sale.item)
    if not L then break end
    local n = math.min(left, RP.ItemRemaining(it))
    local partGross, partNet = math.floor(gross * n / left), math.floor(net * n / left)
    left, gross, net = left - n, gross - partGross, net - partNet
    lastLink = it.link
    it.sold = (it.sold or 0) + n
    it.net = (it.net or 0) + partNet
    L.sales[#L.sales + 1] = {
      item = sale.item, link = it.link, count = sale.count and n, gross = partGross, cut = partGross - partNet,
      net = partNet, ts = time(), char = RP.UnitFullName("player"),
    }
    RP.Log.Add("sales", "mail gold:", sale.item, "x", n, "of", count, "net", partNet, "->", L.name)
    RP.Print(("Sold %s%s: +%s to |cffffff00%s|r."):format(it.link or sale.item,
      sale.count and (" x" .. n) or "", RP.Money(partNet), L.name))
  end
  if left > 0 then
    RP.Log.Add("sales", "mail gold:", sale.item, "x", left, "of", count, "net", net, "-> not on a ledger")
  end
  if left == count then return end
  if left > 0 then
    RP.Print(("%d of the %d %s sold weren't on a ledger, so their %s isn't in any pot."):format(
      left, count, lastLink or sale.item, RP.Money(net)))
  end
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
  if TakeInboxMoney then hooksecurefunc("TakeInboxMoney", RP.Log.Guard("Sales.OnTake", function(i) Sales.OnTake(i) end)) end
  if AutoLootMailItem then hooksecurefunc("AutoLootMailItem", RP.Log.Guard("Sales.OnTake", function(i) Sales.OnTake(i) end)) end
end

local ev = RP.Log.CreateFrame("Frame")
ev:RegisterEvent("MAIL_INBOX_UPDATE")
ev:SetScript("OnEvent", function() Sales.OnInboxUpdate() end)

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
  if not RP.db or not (MerchantFrame and MerchantFrame:IsShown()) then return end
  if type(bag) ~= "number" or type(slot) ~= "number" then return end
  local key, now = bag .. ":" .. slot, GetTime()
  if lastUse[key] and now - lastUse[key] < 0.5 then return end
  lastUse[key] = now

  local link, stack = BagItem(bag, slot)
  local name = RP.ItemNameFromLink(link)
  if not name then return end
  local ItemInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
  local sellPrice = ItemInfo and select(11, ItemInfo(link))
  if not sellPrice or sellPrice <= 0 then return end -- merchant won't buy it

  local L, it = Sales.Match(name)
  if not L then return end
  local count = math.min(stack, RP.ItemRemaining(it))
  local net = sellPrice * count
  it.sold = (it.sold or 0) + count
  it.net = (it.net or 0) + net
  local sale = {
    item = name, link = it.link, count = count, gross = net, cut = 0, net = net,
    ts = time(), char = RP.UnitFullName("player"), source = "vendor",
  }
  L.sales[#L.sales + 1] = sale
  vendored[#vendored + 1] = { ledger = L, sale = sale }
  RP.Print(("Vendored %s x%d: +%s to |cffffff00%s|r."):format(it.link, count, RP.Money(net), L.name))
  RP.Refresh()
end

function Sales.OnBuyback(index)
  local link = GetBuybackItemLink and GetBuybackItemLink(index)
  local name = RP.ItemNameFromLink(link)
  if not name then return end
  for i = #vendored, 1, -1 do
    local v = vendored[i]
    if v.sale.item == name then
      table.remove(vendored, i)
      for j, s in ipairs(v.ledger.sales) do
        if s == v.sale then
          Sales.RemoveSale(v.ledger, j)
          RP.Print(("Bought back %s: vendor sale removed from %s."):format(link, v.ledger.name))
          return
        end
      end
      return
    end
  end
end

if hooksecurefunc then
  if C_Container and C_Container.UseContainerItem then
    hooksecurefunc(C_Container, "UseContainerItem", RP.Log.Guard("Sales.OnVendor", function(bag, slot) Sales.OnVendor(bag, slot) end))
  end
  if UseContainerItem then
    hooksecurefunc("UseContainerItem", RP.Log.Guard("Sales.OnVendor", function(bag, slot) Sales.OnVendor(bag, slot) end))
  end
  if BuybackItem then
    hooksecurefunc("BuybackItem", RP.Log.Guard("Sales.OnBuyback", function(index) Sales.OnBuyback(index) end))
  end
end
