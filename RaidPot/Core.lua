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

-- Plain text (for mail bodies and exports)
function RP.MoneyPlain(c)
  c = math.floor(tonumber(c) or 0)
  local g, s, cc = math.floor(c / 10000), math.floor(c / 100) % 100, c % 100
  local out = {}
  if g > 0 then out[#out + 1] = g .. "g" end
  if s > 0 then out[#out + 1] = s .. "s" end
  if cc > 0 or #out == 0 then out[#out + 1] = cc .. "c" end
  return table.concat(out, " ")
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

---------------------------------------------------------------------------
-- Player names. Forever has no realms: every character has a last name
-- ("Cline Gloomhaunt"). UnitName returns it where the realm usually goes.
-- We store "First Last"; mail wants "First-Last".
---------------------------------------------------------------------------
local function IsRealmLabel(value)
  if type(value) ~= "string" or value == "" then return false end
  local realm = (GetRealmName() or ""):gsub("[%s%-]", "")
  return realm ~= "" and strlower((value:gsub("[%s%-]", ""))) == strlower(realm)
end

local function Capitalize(name)
  return (name:gsub("(%S+)", function(w) return w:sub(1, 1):upper() .. w:sub(2) end))
end

-- Normalize any spelling ("cline-gloomhaunt", "Cline Gloomhaunt-Server") to "Cline Gloomhaunt"
function RP.StoredName(name)
  if type(name) ~= "string" then return "" end
  name = strtrim(name)
  local before, after = name:match("^(.*)%-(.+)$")
  if before and before ~= "" and IsRealmLabel(after) then name = before end
  if not name:find(" ", 1, true) then
    local first, last = name:match("^([^%-]+)%-(.+)$")
    if first and last then name = first .. " " .. last end
  end
  return Capitalize(name)
end

function RP.NameKey(name)
  return strlower(RP.StoredName(name))
end

function RP.MailName(name)
  local stored = RP.StoredName(name)
  local first, last = stored:match("^(%S+)%s+(.+)$")
  if first and last then return first .. "-" .. last end
  return stored
end

function RP.UnitFullName(unit)
  local first, last = UnitName(unit)
  if not first or first == "" or first == UNKNOWNOBJECT then return nil end
  if type(last) == "string" and last ~= "" and not IsRealmLabel(last)
      and not first:find(" ", 1, true) and not first:find("-", 1, true) then
    return RP.StoredName(first .. " " .. last)
  end
  return RP.StoredName(first)
end

function RP.IsMe(name)
  local me = RP.UnitFullName("player")
  return me ~= nil and RP.NameKey(me) == RP.NameKey(name)
end

---------------------------------------------------------------------------
-- Database
---------------------------------------------------------------------------
function RP.InitDB()
  RaidPotDB = type(RaidPotDB) == "table" and RaidPotDB or {}
  local db = RaidPotDB
  db.ledgers = type(db.ledgers) == "table" and db.ledgers or {}
  db.nextId = tonumber(db.nextId) or 1
  RP.db = db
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
  group = group and strtrim(group) or L.group
  if group == "" then return RP.Error("The group name can't be empty.") end
  ts = ts or RP.RaidDate(L)
  local old = L.name
  L.group, L.raidDate = group, ts
  L.name = UniqueName(group, ts, L)
  if L.name ~= old then RP.Print(("Renamed |cffffff00%s|r to |cffffff00%s|r."):format(old, L.name)) end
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
    items = {},    -- { link, name, itemID, qty, sold, net, kept }
    sales = {},    -- { item, count, gross, cut, net, ts, char }
    adjust = {},   -- { amount (+income / -expense), note, ts }
    roster = {},   -- { name, paid, keep }
    payouts = {},  -- { to, amount, ts, char }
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
  local it = { link = link, name = name, itemID = itemID, qty = qty, sold = 0, net = 0, kept = false }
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
  return math.max(0, (it.qty or 0) - (it.sold or 0))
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
    return RP.Error(m.name .. " has already been paid " .. RP.Money(m.paid) .. " from this ledger; can't remove them.")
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

-- pot, each, and the numbers around them
function RP.Totals(L)
  local t = { sales = 0, income = 0, expenses = 0, paid = 0, owed = 0, members = 0, each = 0 }
  if not L then t.pot = 0 return t end
  for _, s in ipairs(L.sales) do t.sales = t.sales + (s.net or 0) end
  for _, a in ipairs(L.adjust) do
    if a.amount >= 0 then t.income = t.income + a.amount else t.expenses = t.expenses - a.amount end
  end
  t.pot = math.max(0, t.sales + t.income - t.expenses)
  t.members = #L.roster
  t.each = t.members > 0 and math.floor(t.pot / t.members) or 0
  t.remainder = t.pot - t.each * t.members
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
  "/rpot use <ledger name> - switch ledger",
  "/rpot rename <group name> - change the current ledger's group name",
  "/rpot date <12/18 | 2026-12-18 | Dec 18> - change the current ledger's raid date",
  "/rpot add <item link> [x3] - add items",
  "/rpot snapshot - add everyone in your raid to the ledger",
  "/rpot minimap - show or hide the minimap button",
  "/rpot log - troubleshooting log (log clear | verbose | chat)",
  "/rpot income <12g50s> [note]  /  /rpot expense <5g> [note]",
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
    if L then RP.SetCurrent(L) RP.Print("Using " .. L.name .. ".") else RP.Error("No ledger matches '" .. rest .. "'.") end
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
    RP.Log.Add("snapshot", "ledger", L and L.name, "of", #RP.Ledgers(true), "| pot", t.pot, "each", t.each, "owed", t.owed,
      "members", t.members, "| items", L and #L.items, "sales", L and #L.sales, "| mailbox open", RP.mailOpen)
  end
  RP.Log.Attach(RP.db, "/rpot")
  RP.Refresh()
end)
