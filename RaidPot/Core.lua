local ADDON, RP = ...
local CreateFrame = RP.Log.CreateFrame   -- scripts on our frames log their errors
_G.RaidPot = RP

RP.MAIL_COST = 30 -- copper per mail

---------------------------------------------------------------------------
-- Chat output
---------------------------------------------------------------------------
function RP.Print(msg)
  DEFAULT_CHAT_FRAME:AddMessage("|cff33ff99RaidPot|r: " .. tostring(msg))
  RP.Log.Add("chat", msg)
end

function RP.Error(msg)
  DEFAULT_CHAT_FRAME:AddMessage("|cff33ff99RaidPot|r: |cffff5555" .. tostring(msg) .. "|r")
  RP.Log.Warn("message", msg)
  if UIErrorsFrame then UIErrorsFrame:AddMessage(tostring(msg), 1, 0.3, 0.3) end
end

---------------------------------------------------------------------------
-- Money
---------------------------------------------------------------------------
function RP.Money(c)
  c = math.floor(tonumber(c) or 0)
  local sign = ""
  if c < 0 then sign, c = "-", -c end
  local g, s, cc = math.floor(c / 10000), math.floor(c / 100) % 100, c % 100
  local out = {}
  if g > 0 then out[#out + 1] = (BreakUpLargeNumbers and BreakUpLargeNumbers(g) or g) .. "|cffffd700g|r" end
  if s > 0 then out[#out + 1] = s .. "|cffc7c7cfs|r" end
  if cc > 0 or #out == 0 then out[#out + 1] = cc .. "|cffeda55fc|r" end
  return sign .. table.concat(out, " ")
end

-- Gold only, for narrow columns; the full amount below 1 gold
function RP.MoneyShort(c)
  c = math.floor(tonumber(c) or 0)
  if math.abs(c) < 10000 then return RP.Money(c) end
  local gold = math.floor(math.abs(c) / 10000) * 10000
  return RP.Money(c < 0 and -gold or gold)
end

-- Plain text (for mail bodies and exports)
function RP.MoneyPlain(c)
  c = math.floor(tonumber(c) or 0)
  local sign = ""
  if c < 0 then sign, c = "-", -c end
  local g, s, cc = math.floor(c / 10000), math.floor(c / 100) % 100, c % 100
  local out = {}
  if g > 0 then out[#out + 1] = g .. "g" end
  if s > 0 then out[#out + 1] = s .. "s" end
  if cc > 0 or #out == 0 then out[#out + 1] = cc .. "c" end
  return sign .. table.concat(out, " ")
end

-- "12g50s", "12g 50s 3c", "12.5" (gold) -> copper, or nil
function RP.ParseMoney(str)
  if type(str) ~= "string" then return nil end
  str = strlower((str:gsub("%s", "")))
  if str == "" then return nil end
  if str:match("^%d+%.?%d*$") then
    return math.floor(tonumber(str) * 10000 + 0.5)
  end
  local mult = { g = 10000, s = 100, c = 1 }
  local total, any = 0, false
  for num, unit in str:gmatch("(%d+%.?%d*)([gsc])") do
    any = true
    total = total + tonumber(num) * mult[unit]
  end
  local rest = str:gsub("%d+%.?%d*[gsc]", "")
  if not any or rest ~= "" then return nil end
  return math.floor(total + 0.5)
end

-- The same with a "-" or "+" in front
function RP.ParseSigned(str)
  local sign, rest = tostring(str or ""):match("^%s*([%+%-]?)(.*)$")
  local amount = RP.ParseMoney(rest)
  return amount and (sign == "-" and -amount or amount)
end

---------------------------------------------------------------------------
-- Player names (Util.lua). Stored as "First Last"; mail wants "First-Last".
---------------------------------------------------------------------------
local Util = RP.Util
function RP.StoredName(name) return Util.FullName(name) or "" end
function RP.NameKey(name) return Util.NameKey(name) or "" end
function RP.MailName(name) return Util.MailName(name) or "" end
RP.UnitFullName = Util.UnitFullName
RP.IsMe = Util.IsMe

---------------------------------------------------------------------------
-- Database
---------------------------------------------------------------------------
-- Sold and Earned of an item are always the sum of its sales and corrections:
-- items have an id, and each sale names its item's (row).
function RP.RowSums(L, row)
  local sold, net = 0, 0
  for _, s in ipairs(L.sales) do
    if row and s.row == row then sold, net = sold + (s.count or 1), net + (s.net or 0) end
  end
  return sold, net
end

function RP.Recount(L, row)
  for _, it in ipairs(L.items) do
    if it.id == row then it.sold, it.net = RP.RowSums(L, row) end
  end
end

-- Ledgers from before 1.6.0 get the ids here. Sales of an item that was removed
-- keep no row: when it was added again, only the newest sales, those that make
-- up its Earned, are its own. Before 1.5.1 Sold stopped at the quantity; now it
-- shows every unit that was counted.
local function LinkSales(L)
  if L.nextRow then return end
  L.nextRow = 1
  local rows = {} -- kept items last: they rarely have sales
  for pass = 1, 2 do
    for _, it in ipairs(L.items) do
      if (it.kept and 2 or 1) == pass then rows[#rows + 1] = it end
    end
  end
  for _, it in ipairs(L.items) do it.id, L.nextRow = L.nextRow, L.nextRow + 1 end
  for _, it in ipairs(rows) do
    if (it.sold or 0) > 0 or (it.net or 0) > 0 then
      local net, own, count, atLeast = 0, {}, nil, nil
      for i = #L.sales, 1, -1 do
        local s = L.sales[i]
        if not s.row and s.item == it.name and (s.link or it.link) == it.link then
          own[#own + 1] = s
          net = net + (s.net or 0)
          if net == (it.net or 0) then count = #own break end
          if net > (it.net or 0) and not atLeast then atLeast = #own end
        end
      end
      for i = 1, count or atLeast or #own do own[i].row = it.id end
    end
    RP.Recount(L, it.id)
  end
end

function RP.InitDB()
  RaidPotDB = type(RaidPotDB) == "table" and RaidPotDB or {}
  local db = RaidPotDB
  db.ledgers = type(db.ledgers) == "table" and db.ledgers or {}
  db.nextId = tonumber(db.nextId) or 1
  db.accounts = type(db.accounts) == "table" and db.accounts or {} -- see Accounts below
  RP.db = db
  for _, L in pairs(db.ledgers) do LinkSales(L) end
  if db.current and not db.ledgers[db.current] then db.current = nil end
end

function RP.Ledgers(includeArchived)
  local out = {}
  for _, L in pairs(RP.db.ledgers) do
    if includeArchived or not L.archived then out[#out + 1] = L end
  end
  table.sort(out, function(a, b)
    local da, db_ = RP.RaidDate(a), RP.RaidDate(b)
    if da ~= db_ then return da < db_ end
    return (a.created or 0) < (b.created or 0)
  end)
  return out
end

function RP.Current()
  local L = RP.db.current and RP.db.ledgers[RP.db.current]
  if L then return L end
  local list = RP.Ledgers(false)
  L = list[#list]
  RP.db.current = L and L.id or nil
  return L
end

function RP.SetCurrent(L)
  RP.db.current = L and L.id or nil
  RP.Refresh()
end

-- Step through ledgers (dir = 1 / -1); archived ledgers included at the end
function RP.CycleLedger(dir)
  local list = RP.Ledgers(true)
  if #list == 0 then return end
  local cur, idx = RP.Current(), 1
  for i, L in ipairs(list) do if L == cur then idx = i end end
  idx = ((idx - 1 + dir) % #list) + 1
  RP.SetCurrent(list[idx])
end

function RP.FindLedgerByName(name)
  name = strlower(strtrim(name or ""))
  for _, L in pairs(RP.db.ledgers) do
    if strlower(L.name) == name then return L end
  end
  for _, L in pairs(RP.db.ledgers) do
    if strlower(L.name):find(name, 1, true) then return L end
  end
end

---------------------------------------------------------------------------
-- Raid date and ledger name. The name is always "<group> - <Mon DD>", built
-- from the group name and the raid date, both editable.
---------------------------------------------------------------------------
function RP.RaidDate(L)
  return L.raidDate or L.created or 0
end

local MONTHS = { jan = 1, feb = 2, mar = 3, apr = 4, may = 5, jun = 6, jul = 7, aug = 8, sep = 9, oct = 10, nov = 11, dec = 12 }

-- "2026-12-18", "12/18", "12/18/2026", "Dec 18", "18 Dec", "today", "yesterday" -> timestamp (noon), or nil
function RP.ParseDate(str)
  str = strlower(strtrim(str or ""))
  local now = date("*t")
  if str == "" or str == "today" then return time({ year = now.year, month = now.month, day = now.day, hour = 12 }) end
  if str == "yesterday" then return time({ year = now.year, month = now.month, day = now.day - 1, hour = 12 }) end
  local y, m, d = str:match("^(%d%d%d%d)%-(%d%d?)%-(%d%d?)$")
  if not y then
    m, d, y = str:match("^(%d%d?)/(%d%d?)/?(%d*)$")
  end
  if not m then
    local mon, day = str:match("^(%a+)%.?%s*(%d%d?)$")
    if not mon then day, mon = str:match("^(%d%d?)%s*(%a+)%.?$") end
    if mon and MONTHS[mon:sub(1, 3)] then m, d = MONTHS[mon:sub(1, 3)], day end
  end
  m, d, y = tonumber(m), tonumber(d), tonumber(y)
  if not m or not d or m < 1 or m > 12 or d < 1 or d > 31 then return nil end
  if not y then y = now.year elseif y < 100 then y = 2000 + y end
  local ts = time({ year = y, month = m, day = d, hour = 12 })
  if tonumber(date("%d", ts)) ~= d then return nil end -- e.g. Feb 30
  return ts
end

-- Noon on the first day of the raid week that a time falls in. Weeks turn over
-- on the realm's reset day, or on Tuesday when the game doesn't say.
function RP.WeekStart(ts)
  local reset = 2 -- 0 = Sunday
  local Until = C_DateAndTime and C_DateAndTime.GetSecondsUntilWeeklyReset
  local secs = Until and tonumber(Until())
  if secs and secs > 0 and secs <= 7 * 86400 then reset = tonumber(date("%w", time() + secs)) end
  local d = date("*t", ts)
  return time({ year = d.year, month = d.month, day = d.day - (d.wday - 1 - reset) % 7, hour = 12 })
end

local function NameTaken(name, except)
  for _, L in pairs(RP.db.ledgers) do
    if L ~= except and strlower(L.name) == strlower(name) then return true end
  end
end

local function UniqueName(group, ts, except)
  local base = group .. " - " .. date("%b %d", ts)
  local name, n = base, 2
  while NameTaken(name, except) do
    name = base .. " (" .. n .. ")"
    n = n + 1
  end
  return name
end

-- Change a ledger's group name and/or raid date (nil keeps the current value)
function RP.EditLedger(L, group, ts)
  if not L then return RP.Error("No ledger selected.") end
  local oldGroup = RP.GroupOf(L)
  group = group and strtrim(group) or oldGroup
  if group == "" then return RP.Error("The group name can't be empty.") end
  ts = ts or RP.RaidDate(L)
  local old = L.name
  L.group, L.raidDate = group, ts
  L.name = UniqueName(group, ts, L)
  if L.name ~= old then RP.Print(("Renamed |cffffff00%s|r to |cffffff00%s|r."):format(old, L.name)) end
  RP.MoveAccount(oldGroup, group)
  RP.Refresh()
  return true
end

function RP.NewLedger(group, ts)
  group = strtrim(group or "")
  if group == "" then return RP.Error("Give the ledger a group name.") end
  ts = ts or RP.ParseDate("today")
  local name = UniqueName(group, ts)
  local id = "L" .. RP.db.nextId
  RP.db.nextId = RP.db.nextId + 1
  local L = {
    id = id, group = group, name = name, created = time(), raidDate = ts, archived = false,
    nextRow = 1,   -- id for the next item
    items = {},    -- { id, link, name, itemID, qty, sold, net }; kept = true on some from before 1.5.0: not for sale
    sales = {},    -- { row (item id), item, count, gross, cut, net, ts, char, source }; source "vendor", or "fix": a correction, can be negative
    adjust = {},   -- { amount (+income / -expense), note, ts }
    roster = {},   -- { name, paid, keep }
    payouts = {},  -- { to, amount, ts, char, source }; source "fix": paid amount changed by hand, amount is the change
    -- bank: held back from the split, see RP.ParseBank (nil = off)
  }
  RP.db.ledgers[id] = L
  RP.Print("Created ledger |cffffff00" .. name .. "|r.")
  RP.SetCurrent(L)
  return L
end

function RP.DeleteLedger(L)
  if not L then return end
  RP.db.ledgers[L.id] = nil
  if RP.db.current == L.id then RP.db.current = nil end
  RP.Print("Deleted ledger " .. L.name .. ".")
  RP.Refresh()
end

function RP.SetArchived(L, flag)
  L.archived = flag and true or false
  RP.Refresh()
end

---------------------------------------------------------------------------
-- Items
---------------------------------------------------------------------------
-- First full item link in the text, colour included. Forever colours links by
-- name ("|cnIQ4:|Hitem:..."), older clients by hex ("|cffa335ee|Hitem:...").
function RP.FindItemLink(text)
  return type(text) == "string" and text:match("|c[^|]+|Hitem:[^|]*|h%[[^|]*%]|h|r") or nil
end

function RP.ItemNameFromLink(link)
  return type(link) == "string" and link:match("%[(.-)%]") or nil
end

function RP.AddItem(L, link, qty)
  if not L then return RP.Error("Create a ledger first (/rpot new <group name>).") end
  local name = RP.ItemNameFromLink(link)
  if not name then return RP.Error("That isn't an item link.") end
  qty = math.max(1, math.floor(tonumber(qty) or 1))
  local itemID = tonumber(link:match("item:(%d+)"))
  for _, it in ipairs(L.items) do
    if it.itemID == itemID and it.name == name and not it.kept then
      it.qty = it.qty + qty
      RP.Print(("Added %dx %s to %s (now %d)."):format(qty, link, L.name, it.qty))
      RP.Refresh()
      return it
    end
  end
  local it = { id = L.nextRow, link = link, name = name, itemID = itemID, qty = qty, sold = 0, net = 0 }
  L.nextRow = L.nextRow + 1
  L.items[#L.items + 1] = it
  RP.Print(("Added %dx %s to %s."):format(qty, link, L.name))
  RP.Refresh()
  return it
end

function RP.RemoveItem(L, index)
  table.remove(L.items, index)
  RP.Refresh()
end

function RP.ItemRemaining(it)
  if it.kept then return 0 end
  return math.max(0, (it.qty or 0) - math.max(0, it.sold or 0))
end

---------------------------------------------------------------------------
-- Roster
---------------------------------------------------------------------------
function RP.FindMember(L, name)
  local key = RP.NameKey(name)
  for i, m in ipairs(L.roster) do
    if RP.NameKey(m.name) == key then return m, i end
  end
end

function RP.AddMember(L, name, keep)
  if not L then return end
  name = RP.StoredName(name)
  if name == "" then return end
  if RP.FindMember(L, name) then return nil end
  local m = { name = name, paid = 0, keep = keep and true or false }
  L.roster[#L.roster + 1] = m
  return m
end

-- Add everyone currently in your group (you included). Existing members stay.
function RP.Snapshot(L)
  if not L then return RP.Error("Create a ledger first.") end
  local added = 0
  local function consider(unit)
    local name = RP.UnitFullName(unit)
    if name and RP.AddMember(L, name, UnitIsUnit(unit, "player")) then added = added + 1 end
  end
  consider("player")
  if IsInRaid() then
    for i = 1, GetNumGroupMembers() do consider("raid" .. i) end
  elseif IsInGroup() then
    for i = 1, GetNumSubgroupMembers() do consider("party" .. i) end
  end
  RP.Print(("Snapshot: added %d member(s) to %s (%d total)."):format(added, L.name, #L.roster))
  RP.Refresh()
end

function RP.RemoveMember(L, index)
  local m = L.roster[index]
  if not m then return end
  if (m.paid or 0) > 0 then
    return RP.Error(m.name .. " has already been paid " .. RP.Money(m.paid) .. " from this ledger; can't remove them. If that's wrong, Edit them and set Paid to 0 first.")
  end
  table.remove(L.roster, index)
  RP.Refresh()
end

---------------------------------------------------------------------------
-- Money: adjustments and totals
---------------------------------------------------------------------------
function RP.AddAdjust(L, amount, note)
  if not L then return RP.Error("Create a ledger first.") end
  if not amount or amount == 0 then return RP.Error("Enter an amount, e.g. 12g50s.") end
  L.adjust[#L.adjust + 1] = { amount = amount, note = note ~= "" and note or nil, ts = time() }
  RP.Refresh()
end

---------------------------------------------------------------------------
-- Corrections by hand. In every Edit function nil leaves a value as it is.
-- They return true when saved. Sales are corrected in Sales.lua.
---------------------------------------------------------------------------
function RP.IndexOf(list, value)
  for i, v in ipairs(list or {}) do if v == value then return i end end
end

-- An income/expense line, or a deposit/spent line of an account
function RP.EditEntry(list, entry, amount, note)
  if not RP.IndexOf(list, entry) then return RP.Error("That line is gone.") end
  if amount == 0 then return RP.Error("The amount can't be 0. Remove the line with its x instead.") end
  RP.Log.Add("fix", "entry", entry.amount, entry.note, "->", amount, note)
  entry.amount = amount or entry.amount
  if note then entry.note = note ~= "" and note or nil end
  RP.Refresh()
  return true
end

function RP.EditMember(L, m, name, paid)
  if not RP.IndexOf(L.roster, m) then return RP.Error("That person is no longer on the roster.") end
  if RP.Payout.sending and RP.Payout.sending.member == m then
    return RP.Error("A mail to " .. m.name .. " is still being sent. Try again in a moment.")
  end
  if name then
    name = RP.StoredName(name)
    if name == "" then return RP.Error("Enter a name.") end
    local other = RP.FindMember(L, name)
    if other and other ~= m then return RP.Error(name .. " is already on the roster.") end
  end
  if paid and paid < 0 then return RP.Error("Paid can't be below 0.") end
  RP.Log.Add("fix", "member", m.name, m.paid, "->", name, paid)
  m.name = name or m.name
  local change = paid and paid - (m.paid or 0) or 0
  if change ~= 0 then
    m.paid = paid
    L.payouts[#L.payouts + 1] = { to = m.name, amount = change, ts = time(), char = RP.UnitFullName("player"), source = "fix" }
  end
  RP.Refresh()
  return true
end

-- Makes the pot exactly this much, with one income or expense line for the difference
function RP.SetPot(L, amount)
  if not L then return RP.Error("Create a ledger first.") end
  if not amount or amount < 0 then return RP.Error("Enter what the pot should be, e.g. 97g21s.") end
  local t = RP.Totals(L)
  local change = amount - (t.sales + t.income - t.expenses)
  if change == 0 then RP.Print("The pot is already " .. RP.Money(amount) .. ".") return true end
  RP.Log.Add("fix", "pot", t.pot, "->", amount)
  RP.AddAdjust(L, change, "Pot set to " .. RP.MoneyPlain(amount))
  RP.Print(("Pot of |cffffff00%s|r set to %s. Remove the line on the Money tab to undo it."):format(L.name, RP.Money(amount)))
  return true
end

---------------------------------------------------------------------------
-- Raid bank: money you hold back from the pot before the split, for raid
-- costs. L.bank is nil (off), { pct = 25 } or { amount = copper }.
---------------------------------------------------------------------------
-- "all", "25%", "50g" -> setting; "off", "none", "0" -> false; nil if unreadable
function RP.ParseBank(str)
  str = strlower((tostring(str or ""):gsub("%s", "")))
  if str == "off" or str == "none" then return false end
  if str == "all" then return { pct = 100 } end
  local pct = tonumber(str:match("^(%d+%.?%d*)%%$"))
  if pct then
    if pct > 100 then return nil end
    return pct > 0 and { pct = pct }
  end
  local amount = RP.ParseMoney(str)
  if not amount then return nil end
  return amount > 0 and { amount = amount }
end

-- The whole pot goes to the raid bank, so there are no shares to show
function RP.KeepsAll(L)
  return L ~= nil and L.bank ~= nil and (L.bank.pct or 0) >= 100
end

function RP.BankText(L)
  local b = L and L.bank
  if not b then return "off" end
  if b.amount then return RP.Money(b.amount) end
  return b.pct >= 100 and "the whole pot" or (b.pct .. "% of the pot")
end

function RP.SetBank(L, str)
  if not L then return RP.Error("Create a ledger first.") end
  local bank = RP.ParseBank(str)
  if bank == nil then return RP.Error("Raid bank: all, a share like 25%, an amount like 50g, or off.") end
  L.bank = bank or nil
  local t = RP.Totals(L)
  RP.Print(("Raid bank for |cffffff00%s|r: %s."):format(L.name, RP.BankText(L))
    .. (RP.KeepsAll(L) and "" or (" Each share is now %s."):format(RP.Money(t.each))))
  if t.paid > 0 then
    RP.Print(("|cffff9933%s was already mailed from this ledger.|r Those payouts stay as they are, so the raid bank can end up with less than shown."):format(RP.Money(t.paid)))
  end
  RP.Refresh()
  return true
end

-- What the payout list says when nobody is owed anything
function RP.NobodyOwedText(L, t)
  if t.bank > 0 and t.bank == t.pot then return "The pot goes to the raid bank. Nothing to mail." end
  return "Everyone is paid up."
end

-- pot, bank (held back), each, and the numbers around them
function RP.Totals(L)
  local t = { sales = 0, income = 0, expenses = 0, paid = 0, owed = 0, members = 0, each = 0, bank = 0 }
  if not L then t.pot = 0 return t end
  for _, s in ipairs(L.sales) do t.sales = t.sales + (s.net or 0) end
  for _, a in ipairs(L.adjust) do
    if a.amount >= 0 then t.income = t.income + a.amount else t.expenses = t.expenses - a.amount end
  end
  t.pot = math.max(0, t.sales + t.income - t.expenses)
  if L.bank then
    t.bank = math.min(t.pot, L.bank.amount or math.floor(t.pot * L.bank.pct / 100))
  end
  t.members = #L.roster
  local split = t.pot - t.bank
  t.each = t.members > 0 and math.floor(split / t.members) or 0
  t.remainder = split - t.each * t.members
  for _, m in ipairs(L.roster) do
    t.paid = t.paid + (m.paid or 0)
    t.owed = t.owed + RP.Owed(L, m, t.each)
  end
  return t
end

function RP.Owed(L, m, each)
  if m.keep then return 0 end
  each = each or RP.Totals(L).each
  return math.max(0, each - (m.paid or 0))
end

---------------------------------------------------------------------------
-- Accounts: all ledgers of one group name taken together, plus money you put
-- in or spent outside any ledger. db.accounts[lower-case group] =
-- { name, entries = { { amount (+deposit / -spent), note, ts } } }
---------------------------------------------------------------------------
-- The oldest ledgers have no group, only "<group> - <Mon DD>" as their name
function RP.GroupOf(L)
  return L.group or L.name:match("^(.-) %- %a+ %d+") or L.name
end

local function GroupKey(group) return strlower(strtrim(group)) end
RP.GroupKey = GroupKey

-- What a ledger really kept for the raid bank: shares mailed before the bank
-- was set or raised came out of it.
function RP.BankKept(L, t)
  if t.bank == 0 then return 0 end
  local over = 0
  for _, m in ipairs(L.roster) do over = over + math.max(0, (m.paid or 0) - t.each) end
  return math.max(0, t.bank - over)
end

-- One group's account. rows are newest first: { ts, ledger, pot, amount } for
-- a raid, { ts, entry, amount } for money in or out. split counts the raids that
-- share out some of their pot.
local function NewAccount(key, name)
  return { key = key, name = name, raids = 0, split = 0, pot = 0, paid = 0, owed = 0, kept = 0, moved = 0, balance = 0, rows = {} }
end

-- Every account, by name
function RP.Accounts()
  local byKey, out = {}, {}
  local function Get(key, name)
    local A = byKey[key]
    if not A then
      A = NewAccount(key, name)
      byKey[key], out[#out + 1] = A, A
    end
    return A
  end
  for _, L in ipairs(RP.Ledgers(true)) do
    local group, t = RP.GroupOf(L), RP.Totals(L)
    local A = Get(GroupKey(group), group)
    local kept = RP.BankKept(L, t)
    A.name = group -- spelled as in the newest raid
    if not RP.KeepsAll(L) then A.split = A.split + 1 end
    A.raids, A.pot, A.paid, A.owed, A.kept = A.raids + 1, A.pot + t.pot, A.paid + t.paid, A.owed + t.owed, A.kept + kept
    A.rows[#A.rows + 1] = { ts = RP.RaidDate(L), ledger = L, pot = t.pot, amount = kept }
  end
  for key, acc in pairs(RP.db.accounts) do
    local A = Get(key, acc.name)
    for _, e in ipairs(acc.entries) do
      A.moved = A.moved + e.amount
      A.rows[#A.rows + 1] = { ts = e.ts, entry = e, amount = e.amount }
    end
  end
  for _, A in ipairs(out) do
    A.balance = A.kept + A.moved
    for i, row in ipairs(A.rows) do row.order = i end
    table.sort(A.rows, function(a, b)
      if a.ts ~= b.ts then return a.ts > b.ts end
      return a.order > b.order
    end)
  end
  table.sort(out, function(a, b) return a.key < b.key end)
  return out
end

function RP.AddAccountEntry(group, amount, note)
  if not amount or amount == 0 then return RP.Error("Enter an amount, e.g. 12g50s.") end
  local key = GroupKey(group)
  local acc = RP.db.accounts[key] or { name = group, entries = {} }
  RP.db.accounts[key] = acc
  acc.entries[#acc.entries + 1] = { amount = amount, note = note ~= "" and note or nil, ts = time() }
  RP.Log.Add("account", group, amount, note)
  RP.Refresh()
  return true
end

function RP.RemoveAccountEntry(key, entry)
  local acc = RP.db.accounts[key]
  for i, e in ipairs(acc and acc.entries or {}) do
    if e == entry then
      table.remove(acc.entries, i)
      RP.Log.Add("account", "removed", acc.name, e.amount, e.note)
      break
    end
  end
  if acc and #acc.entries == 0 then RP.db.accounts[key] = nil end
  RP.Refresh()
end

-- After a rename: once no raid uses the old group name, its entries follow
function RP.MoveAccount(from, to)
  local old, new = GroupKey(from), GroupKey(to)
  local acc = RP.db.accounts[old]
  if old == new or not acc then return end
  for _, L in pairs(RP.db.ledgers) do
    if GroupKey(RP.GroupOf(L)) == old then return end
  end
  local target = RP.db.accounts[new] or { name = to, entries = {} }
  for _, e in ipairs(acc.entries) do target.entries[#target.entries + 1] = e end
  RP.db.accounts[new], RP.db.accounts[old] = target, nil
  RP.Print(("Moved the account entries of |cffffff00%s|r to |cffffff00%s|r."):format(from, to))
end

---------------------------------------------------------------------------
-- Refresh hooks (UI files register here)
---------------------------------------------------------------------------
RP.refreshers = {}
function RP.Refresh()
  for _, fn in ipairs(RP.refreshers) do
    RP.Log.Guard("refresh", fn)()
  end
end

---------------------------------------------------------------------------
-- Slash commands
---------------------------------------------------------------------------
local HELP = {
  "/rpot - open the window",
  "/rpot new <group name> - start this week's ledger (named '<group> - <date>')",
  "/rpot account - all raids of a group together, with the raid bank balance",
  "/rpot use <ledger name> - switch ledger",
  "/rpot rename <group name> - change the current ledger's group name",
  "/rpot date <12/18 | 2026-12-18 | Dec 18> - change the current ledger's raid date",
  "/rpot add <item link> [x3] - add items",
  "/rpot snapshot - add everyone in your raid to the ledger",
  "/rpot minimap - show or hide the minimap button",
  "/rpot log - troubleshooting log (log clear | verbose | chat)",
  "/rpot income <12g50s> [note]  /  /rpot expense <5g> [note]",
  "/rpot pot <97g21s> - correct the pot to this amount",
  "/rpot bank <all | 25% | 50g | off> - keep some or all of the pot for the raid bank",
}

SLASH_RAIDPOT1 = "/rpot"
SLASH_RAIDPOT2 = "/raidpot"
SlashCmdList.RAIDPOT = RP.Log.Guard("/rpot", function(msg)
  msg = strtrim(msg or "")
  local cmd, rest = msg:match("^(%S+)%s*(.-)$")
  cmd = cmd and strlower(cmd) or ""
  if cmd == "" then
    RP.ToggleWindow()
  elseif cmd == "log" then
    RP.Log.Command(rest)
  elseif cmd == "new" then
    RP.NewLedger(rest)
  elseif cmd == "use" then
    local L = RP.FindLedgerByName(rest)
    if L then RP.OpenRaid(L) RP.Print("Using " .. L.name .. ".") else RP.Error("No ledger matches '" .. rest .. "'.") end
  elseif cmd == "minimap" then
    RP.ToggleMinimapButton()
  elseif cmd == "rename" then
    if strtrim(rest) == "" then return RP.Error("Usage: /rpot rename <group name>") end
    RP.EditLedger(RP.Current(), rest, nil)
  elseif cmd == "date" then
    local ts = RP.ParseDate(rest)
    if not ts or strtrim(rest) == "" then return RP.Error("Usage: /rpot date 12/18  (or 2026-12-18, Dec 18)") end
    RP.EditLedger(RP.Current(), nil, ts)
  elseif cmd == "add" then
    local link = RP.FindItemLink(rest)
    if not link then return RP.Error("Usage: /rpot add <shift-click item> [x3]") end
    local qty = rest:gsub(link:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"), ""):match("(%d+)")
    RP.AddItem(RP.Current(), link, qty)
  elseif cmd == "snapshot" then
    RP.Snapshot(RP.Current())
  elseif cmd == "account" then
    RP.OpenAccount()
  elseif cmd == "bank" then
    local L = RP.Current()
    if rest == "" and L then
      RP.Print(("Raid bank for |cffffff00%s|r: %s (now %s). Change it with /rpot bank all, 25%%, 50g or off."):format(
        L.name, RP.BankText(L), RP.Money(RP.Totals(L).bank)))
    else
      RP.SetBank(L, rest)
    end
  elseif cmd == "pot" then
    local amount = RP.ParseMoney(rest)
    if not amount then return RP.Error("Usage: /rpot pot 97g21s") end
    RP.SetPot(RP.Current(), amount)
  elseif cmd == "income" or cmd == "expense" then
    local amt, note = rest:match("^(%S+)%s*(.-)$")
    local c = RP.ParseMoney(amt)
    if not c then return RP.Error("Usage: /rpot " .. cmd .. " 12g50s [note]") end
    RP.AddAdjust(RP.Current(), cmd == "income" and c or -c, note or "")
  else
    for _, line in ipairs(HELP) do RP.Print(line) end
  end
end)

---------------------------------------------------------------------------
-- Boot
---------------------------------------------------------------------------
local boot = CreateFrame("Frame")
boot:RegisterEvent("ADDON_LOADED")
boot:SetScript("OnEvent", function(self, _, name)
  if name ~= ADDON then return end
  self:UnregisterEvent("ADDON_LOADED")
  RP.InitDB()
  RP.Log.snapshot = function()
    local L = RP.Current()
    local t = RP.Totals(L)
    RP.Log.Add("snapshot", "ledger", L and L.name, "of", #RP.Ledgers(true), "| pot", t.pot, "bank", t.bank, "each", t.each, "owed", t.owed,
      "members", t.members, "| items", L and #L.items, "sales", L and #L.sales, "| mailbox open", RP.mailOpen)
  end
  RP.Log.Attach(RP.db, "/rpot")
  RP.Refresh()
end)
