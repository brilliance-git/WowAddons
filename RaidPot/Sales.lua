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
-- and mails have no id. So remember each take, and tell mails with the same
-- subject and gold apart by the time they have left. When that can't separate
-- them, at most as many takes count as there are such mails holding gold.
local pending = {} -- mail key -> { n = such mails in the inbox, takes = { { index, size, days, at, visit, stale } } }
local visit, openedAt = 0, 0 -- times the mailbox was opened, and when it last was
local SECOND, SLACK = 1 / 86400, 600 / 86400 -- in days, like daysLeft

local function InboxSize() return GetInboxNumItems and GetInboxNumItems() or 0 end

-- daysLeft of every mail with this key that still holds gold
local function LookAlikes(key)
  local out = {}
  for i = 1, InboxSize() do
    local _, _, _, subject, money, _, daysLeft = GetInboxHeaderInfo(i)
    money = tonumber(money) or 0
    if money > 0 and MailKey(subject, money) == key then out[#out + 1] = tonumber(daysLeft) or 0 end
  end
  return out
end

-- Could a mail with this much time left be the one taken then? The time left
-- only goes down, and may stand still while the mailbox is open.
local function CouldBe(take, days)
  local elapsed = (GetTime() - take.at) / 86400
  local newest = take.visit == visit and take.days + SECOND or take.days - elapsed + SLACK
  return days >= take.days - elapsed - take.stale - SLACK and days <= newest
end

local function AnyCouldBe(takes, days)
  for _, take in ipairs(takes) do
    if CouldBe(take, days) then return true end
  end
  return false
end

-- Forget one take for each mail that has lost its gold: first the takes whose mail is gone
local function Settle(key)
  local p = pending[key]
  if not p then return end
  if InboxSize() == 0 then
    -- Emptied during this visit: those takes went through. Older ones stay, the list may just be loading.
    for i = #p.takes, 1, -1 do
      if p.takes[i].visit == visit then table.remove(p.takes, i) end
    end
    if #p.takes == 0 then pending[key] = nil end
    return
  end
  local mails = LookAlikes(key)
  for _ = 1, math.min(p.n - #mails, #p.takes) do
    local gone = 1
    for i, take in ipairs(p.takes) do
      local found = false
      for _, days in ipairs(mails) do found = found or CouldBe(take, days) end
      if not found then gone = i break end
    end
    table.remove(p.takes, gone)
  end
  p.n = #mails
  if #p.takes == 0 then pending[key] = nil end
end

function Sales.OnInboxUpdate()
  for key in pairs(pending) do Settle(key) end
end

-- True the first time this mail's gold is taken
local function FirstTake(index, sale)
  Settle(sale.key)
  local p = pending[sale.key] or { takes = {} }
  local days, size, same = tonumber(sale.daysLeft) or 0, InboxSize(), {}
  for _, take in ipairs(p.takes) do
    if CouldBe(take, days) then
      if take.visit == visit and take.index == index and take.size == size then return false end
      same[#same + 1] = take
    end
  end
  local mails = LookAlikes(sale.key)
  if #same > 0 then
    local n = 0
    for _, d in ipairs(mails) do
      if AnyCouldBe(same, d) then n = n + 1 end
    end
    if #same >= n then return false end
  end
  p.n = #mails
  p.takes[#p.takes + 1] = { index = index, size = size, days = days, at = GetTime(), visit = visit,
    stale = (GetTime() - openedAt) / 86400 } -- how old daysLeft can be
  pending[sale.key] = p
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
      row = it.id, item = sale.item, link = it.link, count = sale.count and n, gross = partGross, cut = partGross - partNet,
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

-- A correction that took units or gold off a sale makes no sense once that sale
-- is gone, so shrink corrections until the item is no longer below 0. Also when
-- the item itself was removed: its sales still count in the pot.
local function TrimCorrections(L, row)
  local sold, net = RP.RowSums(L, row)
  if sold >= 0 and net >= 0 then return end
  local units, money = math.max(0, -sold), math.max(0, -net)
  for i = #L.sales, 1, -1 do
    local s = L.sales[i]
    if s.row == row and s.source == "fix" then
      local u, m = math.min(units, math.max(0, -s.count)), math.min(money, math.max(0, -s.net))
      units, money = units - u, money - m
      s.count, s.net, s.gross = s.count + u, s.net + m, s.net + m
      if u + m > 0 then RP.Log.Add("fix", "correction reduced", s.item, "by", u, m) end
      if s.count == 0 and s.net == 0 then table.remove(L.sales, i) end
    end
  end
  RP.Recount(L, row)
end

function Sales.RemoveSale(L, index)
  local s = L.sales[index]
  if not s then return end
  RP.Log.Add("fix", "sale removed", s.item, "x", s.count or 1, "net", s.net)
  table.remove(L.sales, index)
  RP.Recount(L, s.row)
  TrimCorrections(L, s.row)
  for _, c in ipairs(L.sales) do
    if s.row and c.row == s.row and c.source == "fix" and s.source ~= "fix" then
      RP.Print(("%s still has a correction on the Money tab. If it was for the sale you removed, remove it too."):format(s.link or s.item))
      break
    end
  end
  RP.Refresh()
end

---------------------------------------------------------------------------
-- Corrections by hand (see Core.lua): nil leaves a value as it is
---------------------------------------------------------------------------
function Sales.EditSale(L, s, count, net)
  if not RP.IndexOf(L.sales, s) then return RP.Error("That sale is gone.") end
  if s.source ~= "fix" then
    if count and count < 1 then return RP.Error("The quantity must be at least 1. Remove the sale with its x instead.") end
    if net and net < 0 then return RP.Error("A sale can't be below 0. Remove it with its x instead.") end
  end
  local units, money = RP.RowSums(L, s.row)
  if s.row and (units + (count or s.count or 1) - (s.count or 1) < 0 or money + (net or s.net) - s.net < 0) then
    return RP.Error("With this item's corrections, that would put its Sold or Earned below 0. Change or remove the correction first.")
  end
  RP.Log.Add("fix", "sale", s.item, "x", s.count or 1, "net", s.net, "->", count, net)
  s.count = count or s.count
  if net then
    s.net = net
    s.gross = net + (s.cut or 0)
  end
  RP.Recount(L, s.row)
  RP.Refresh()
  return true
end

-- A changed Sold or Earned adds a correction to the sales for the difference,
-- which can be edited or removed like a sale.
function Sales.EditItem(L, it, qty, sold, net)
  if not RP.IndexOf(L.items, it) then return RP.Error("That item is gone.") end
  if qty and qty < 1 then return RP.Error("The quantity must be at least 1. Remove the item with its x instead.") end
  if sold and sold < 0 or net and net < 0 then return RP.Error("Sold and Earned can't be below 0.") end
  RP.Log.Add("fix", "item", it.name, it.qty, it.sold, it.net, "->", qty, sold, net)
  local units = sold and sold - (it.sold or 0) or 0
  local change = net and net - (it.net or 0) or 0
  if units ~= 0 or change ~= 0 then
    L.sales[#L.sales + 1] = {
      row = it.id, item = it.name, link = it.link, count = units, gross = change, cut = 0, net = change,
      ts = time(), char = RP.UnitFullName("player"), source = "fix",
    }
  end
  it.qty = qty or it.qty
  RP.Recount(L, it.id)
  RP.Refresh()
  return true
end

if hooksecurefunc then
  if TakeInboxMoney then hooksecurefunc("TakeInboxMoney", RP.Log.Guard("Sales.OnTake", function(i) Sales.OnTake(i) end)) end
  if AutoLootMailItem then hooksecurefunc("AutoLootMailItem", RP.Log.Guard("Sales.OnTake", function(i) Sales.OnTake(i) end)) end
end

local ev = RP.Log.CreateFrame("Frame")
ev:RegisterEvent("MAIL_INBOX_UPDATE")
ev:RegisterEvent("MAIL_SHOW")
ev:SetScript("OnEvent", function(_, event)
  if event == "MAIL_SHOW" then visit, openedAt = visit + 1, GetTime() else Sales.OnInboxUpdate() end
end)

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
    row = it.id, item = name, link = it.link, count = count, gross = net, cut = 0, net = net,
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
