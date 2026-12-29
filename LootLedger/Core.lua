local ADDON, LL = ...
local CreateFrame = LL.Log.CreateFrame   -- scripts on our frames log their errors
_G.LootLedger = LL

LL.MAIL_COST = 30 -- copper per mail

---------------------------------------------------------------------------
-- Chat output
---------------------------------------------------------------------------
function LL.Print(msg)
  DEFAULT_CHAT_FRAME:AddMessage("|cff33ff99LootLedger|r: " .. tostring(msg))
  LL.Log.Add("chat", msg)
end

function LL.Error(msg)
  DEFAULT_CHAT_FRAME:AddMessage("|cff33ff99LootLedger|r: |cffff5555" .. tostring(msg) .. "|r")
  LL.Log.Warn("message", msg)
  if UIErrorsFrame then UIErrorsFrame:AddMessage(tostring(msg), 1, 0.3, 0.3) end
end

---------------------------------------------------------------------------
-- Money
---------------------------------------------------------------------------
function LL.Money(c)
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
function LL.MoneyPlain(c)
  c = math.floor(tonumber(c) or 0)
  local g, s, cc = math.floor(c / 10000), math.floor(c / 100) % 100, c % 100
  local out = {}
  if g > 0 then out[#out + 1] = g .. "g" end
  if s > 0 then out[#out + 1] = s .. "s" end
  if cc > 0 or #out == 0 then out[#out + 1] = cc .. "c" end
  return table.concat(out, " ")
end

-- "12g50s", "12g 50s 3c", "12.5" (gold) -> copper, or nil
function LL.ParseMoney(str)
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
-- Player names (Util.lua). Stored as "First Last"; mail wants "First-Last".
---------------------------------------------------------------------------
local Util = LL.Util
function LL.StoredName(name) return Util.FullName(name) or "" end
function LL.NameKey(name) return Util.NameKey(name) or "" end
function LL.MailName(name) return Util.MailName(name) or "" end
LL.UnitFullName = Util.UnitFullName
LL.IsMe = Util.IsMe

---------------------------------------------------------------------------
-- Database
---------------------------------------------------------------------------
local DEFAULTS = {
  duration = 15,     -- roll timer in seconds; 0 = stop by hand
  autoTrade = true,  -- put awarded loot into the trade window
  shadow = false,    -- only watch QuickRoll and RaidPot, and compare
  whisper = false,   -- whisper winners who can't be traded right away
  capture = true,    -- add loot you pick up in a raid
  quality = 3,       -- lowest quality captured (3 = rare)
  opacity = 80,      -- how solid the glass windows are, percent
}

function LL.SetOption(key, value)
  if LL.db[key] == value then return end
  LL.Log.Add("option", key, LL.db[key], "->", value)
  LL.db[key] = value
  LL.Refresh()
end

-- Fills in anything a ledger lacks, e.g. one copied from RaidPot
function LL.FixLedger(L)
  for _, k in ipairs({ "items", "sales", "adjust", "roster", "payouts", "drops", "plusAdjust" }) do
    if type(L[k]) ~= "table" then L[k] = {} end
  end
end

function LL.InitDB()
  LootLedgerDB = type(LootLedgerDB) == "table" and LootLedgerDB or {}
  local db = LootLedgerDB
  db.ledgers = type(db.ledgers) == "table" and db.ledgers or {}
  db.nextId = tonumber(db.nextId) or 1
  for k, v in pairs(DEFAULTS) do if db[k] == nil then db[k] = v end end
  for _, L in pairs(db.ledgers) do LL.FixLedger(L) end
  LL.db = db
  if db.current and not db.ledgers[db.current] then db.current = nil end
end

function LL.Ledgers(includeArchived)
  local out = {}
  for _, L in pairs(LL.db.ledgers) do
    if includeArchived or not L.archived then out[#out + 1] = L end
  end
  table.sort(out, function(a, b)
    local da, db_ = LL.RaidDate(a), LL.RaidDate(b)
    if da ~= db_ then return da < db_ end
    return (a.created or 0) < (b.created or 0)
  end)
  return out
end

function LL.Current()
  local L = LL.db.current and LL.db.ledgers[LL.db.current]
  if L then return L end
  local list = LL.Ledgers(false)
  L = list[#list]
  LL.db.current = L and L.id or nil
  return L
end

function LL.SetCurrent(L)
  LL.db.current = L and L.id or nil
  LL.Log.Add("ledger", "viewing", L and L.name)
  LL.Refresh()
end

-- Step through ledgers (dir = 1 / -1); archived ledgers included at the end
function LL.CycleLedger(dir)
  local list = LL.Ledgers(true)
  if #list == 0 then return end
  local cur, idx = LL.Current(), 1
  for i, L in ipairs(list) do if L == cur then idx = i end end
  idx = ((idx - 1 + dir) % #list) + 1
  LL.SetCurrent(list[idx])
end

function LL.FindLedgerByName(name)
  name = strlower(strtrim(name or ""))
  for _, L in pairs(LL.db.ledgers) do
    if strlower(L.name) == name then return L end
  end
  for _, L in pairs(LL.db.ledgers) do
    if strlower(L.name):find(name, 1, true) then return L end
  end
end

---------------------------------------------------------------------------
-- Raid date and ledger name. The name is always "<group> - <Mon DD>", built
-- from the group name and the raid date, both editable.
---------------------------------------------------------------------------
function LL.RaidDate(L)
  return L.raidDate or L.created or 0
end

local MONTHS = { jan = 1, feb = 2, mar = 3, apr = 4, may = 5, jun = 6, jul = 7, aug = 8, sep = 9, oct = 10, nov = 11, dec = 12 }

-- "2026-12-18", "12/18", "12/18/2026", "Dec 18", "18 Dec", "today", "yesterday" -> timestamp (noon), or nil
function LL.ParseDate(str)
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
  for _, L in pairs(LL.db.ledgers) do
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

-- An imported ledger can have the name of one that's already here
function LL.KeepNameUnique(L)
  if NameTaken(L.name, L) then L.name = UniqueName(L.group or L.name, LL.RaidDate(L), L) end
end

-- Change a ledger's group name and/or raid date (nil keeps the current value)
function LL.EditLedger(L, group, ts)
  if not L then return LL.Error("No ledger selected.") end
  if LL.db.ledgers[L.id] ~= L then return LL.Error("That ledger was deleted.") end
  group = group and strtrim(group) or L.group
  if group == "" then return LL.Error("The group name can't be empty.") end
  ts = ts or LL.RaidDate(L)
  local old = L.name
  LL.Log.Add("ledger", "edited", old, "| group", group, "date", date("%Y-%m-%d", ts))
  L.group, L.raidDate = group, ts
  L.name = UniqueName(group, ts, L)
  if L.name ~= old then LL.Print(("Renamed |cffffff00%s|r to |cffffff00%s|r."):format(old, L.name)) end
  LL.Drops.FileHeld(L)
  LL.Refresh()
  return true
end

function LL.NewLedger(group, ts)
  group = strtrim(group or "")
  if group == "" then return LL.Error("Give the ledger a group name.") end
  ts = ts or LL.ParseDate("today")
  local name = UniqueName(group, ts)
  local id = "L" .. LL.db.nextId
  LL.db.nextId = LL.db.nextId + 1
  local L = {
    id = id, group = group, name = name, created = time(), raidDate = ts, archived = false,
    items = {},    -- { link, name, itemID, qty, sold, net, kept }
    sales = {},    -- { item, count, gross, cut, net, ts, char }
    adjust = {},   -- { amount (+income / -expense), note, ts }
    roster = {},   -- { name, paid, keep }
    payouts = {},  -- { to, amount, ts, char }
    drops = {},      -- loot, see Drops.lua
    plusAdjust = {}, -- +1 corrections by hand: [name key] = n
  }
  LL.db.ledgers[id] = L
  LL.Print("Created ledger |cffffff00" .. name .. "|r.")
  LL.Drops.FileHeld(L)
  LL.SetCurrent(L)
  return L
end

function LL.DeleteLedger(L)
  if not L then return end
  LL.db.ledgers[L.id] = nil
  if LL.db.current == L.id then LL.db.current = nil end
  LL.Print("Deleted ledger " .. L.name .. ".")
  LL.Refresh()
end

function LL.SetArchived(L, flag)
  L.archived = flag and true or false
  LL.Log.Add("ledger", L.archived and "archived" or "unarchived", L.name)
  LL.Drops.FileHeldTonight()
  LL.Refresh()
end

---------------------------------------------------------------------------
-- Items
---------------------------------------------------------------------------
-- First full item link in the text, colour included. Forever colours links by
-- name ("|cnIQ4:|Hitem:..."), older clients by hex ("|cffa335ee|Hitem:...").
function LL.FindItemLink(text)
  if type(text) ~= "string" then return nil end
  local link = text:match("|c[^|]+|Hitem:[^|]*|h%[[^|]*%]|h|r")
  if link then return link end
  -- Chat rejects a link without its colour, so look a bare one up
  local bare = text:match("|Hitem:[^|]*|h%[[^|]*%]|h")
  local info = (C_Item and C_Item.GetItemInfo) or GetItemInfo
  return bare and info and (select(2, info(bare))) or nil
end

-- Text without colours and links
function LL.Plain(text)
  return (text:gsub("|H.-|h(.-)|h", "%1"):gsub("|cn[^:|]*:", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
end

function LL.ItemNameFromLink(link)
  return type(link) == "string" and link:match("%[(.-)%]") or nil
end

function LL.AddItem(L, link, qty)
  if not L then return LL.Error("Create a ledger first (/ll new <group name>).") end
  local name = LL.ItemNameFromLink(link)
  if not name then return LL.Error("That isn't an item link.") end
  qty = math.max(1, math.floor(tonumber(qty) or 1))
  local itemID = tonumber(link:match("item:(%d+)"))
  for _, it in ipairs(L.items) do
    if it.itemID == itemID and it.name == name and not it.kept then
      it.qty = it.qty + qty
      LL.Print(("Added %dx %s to %s (now %d)."):format(qty, link, L.name, it.qty))
      LL.Refresh()
      return it
    end
  end
  local it = { link = link, name = name, itemID = itemID, qty = qty, sold = 0, net = 0, kept = false }
  L.items[#L.items + 1] = it
  LL.Print(("Added %dx %s to %s."):format(qty, link, L.name))
  LL.Refresh()
  return it
end

function LL.RemoveItem(L, index)
  local it = table.remove(L.items, index)
  if it then LL.Drops.LeftPot(L, it) end
  LL.Log.Add("pot", "removed", it and it.link, "x", it and it.qty, "sold", it and it.sold, "from", L.name)
  LL.Refresh()
end

function LL.ToggleItemKept(L, it)
  it.kept = not it.kept
  LL.Log.Add("pot", it.link, it.kept and "kept" or "for sale", "in", L.name)
  LL.Refresh()
end

function LL.ItemRemaining(it)
  if it.kept then return 0 end
  return math.max(0, (it.qty or 0) - (it.sold or 0))
end

---------------------------------------------------------------------------
-- Roster
---------------------------------------------------------------------------
function LL.FindMember(L, name)
  local key = LL.NameKey(name)
  for i, m in ipairs(L.roster) do
    if LL.NameKey(m.name) == key then return m, i end
  end
end

function LL.AddMember(L, name, keep)
  if not L then return end
  name = LL.StoredName(name)
  if name == "" then return end
  if LL.FindMember(L, name) then return nil end
  local m = { name = name, paid = 0, keep = keep and true or false }
  L.roster[#L.roster + 1] = m
  LL.Log.Add("roster", "added", name, "to", L.name)
  return m
end

-- Add everyone currently in your group (you included). Existing members stay.
function LL.Snapshot(L)
  if not L then return LL.Error("Create a ledger first.") end
  local added = 0
  local function consider(unit)
    local name = LL.UnitFullName(unit)
    if name and LL.AddMember(L, name, UnitIsUnit(unit, "player")) then added = added + 1 end
  end
  consider("player")
  if IsInRaid() then
    for i = 1, GetNumGroupMembers() do consider("raid" .. i) end
  elseif IsInGroup() then
    for i = 1, GetNumSubgroupMembers() do consider("party" .. i) end
  end
  LL.Print(("Snapshot: added %d member(s) to %s (%d total)."):format(added, L.name, #L.roster))
  LL.Refresh()
end

function LL.RemoveMember(L, index)
  local m = L.roster[index]
  if not m then return end
  if (m.paid or 0) > 0 then
    return LL.Error(m.name .. " has already been paid " .. LL.Money(m.paid) .. " from this ledger; can't remove them.")
  end
  table.remove(L.roster, index)
  LL.Log.Add("roster", "removed", m.name, "from", L.name)
  LL.Refresh()
end

function LL.ToggleMemberKeep(L, m)
  m.keep = not m.keep
  LL.Log.Add("roster", m.name, m.keep and "keeps their share" or "is paid by mail", "in", L.name)
  LL.Refresh()
end

---------------------------------------------------------------------------
-- Money: adjustments and totals
---------------------------------------------------------------------------
function LL.AddAdjust(L, amount, note)
  if not L then return LL.Error("Create a ledger first.") end
  if not amount or amount == 0 then return LL.Error("Enter an amount, e.g. 12g50s.") end
  L.adjust[#L.adjust + 1] = { amount = amount, note = note ~= "" and note or nil, ts = time() }
  LL.Log.Add("money", amount > 0 and "income" or "expense", amount, note, "in", L.name)
  LL.Refresh()
end

function LL.RemoveAdjust(L, index)
  local a = table.remove(L.adjust, index)
  LL.Log.Add("money", "removed", a and a.amount, a and a.note, "from", L.name)
  LL.Refresh()
end

-- What the payout list says when nobody is owed anything
function LL.NobodyOwedText(t)
  if t.bank > 0 and t.bank == t.pot then return "The pot goes to the raid bank. Nothing to mail." end
  return "Everyone is paid up."
end

-- pot, bank, each, and the numbers around them. L.bank is RaidPot's raid bank
-- setting, held back before the split: nil, { pct = 25 } or { amount = copper }.
function LL.Totals(L)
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
    t.owed = t.owed + LL.Owed(L, m, t.each)
  end
  return t
end

function LL.Owed(L, m, each)
  if m.keep then return 0 end
  each = each or LL.Totals(L).each
  return math.max(0, each - (m.paid or 0))
end

---------------------------------------------------------------------------
-- Refresh hooks (UI files register here)
---------------------------------------------------------------------------
LL.refreshers = {}
function LL.Refresh()
  for _, fn in ipairs(LL.refreshers) do
    LL.Log.Guard("refresh", fn)()
  end
end

---------------------------------------------------------------------------
-- Loot capture setting
---------------------------------------------------------------------------
local QUALITIES = { uncommon = 2, rare = 3, epic = 4 }

function LL.SetCapture(what)
  local db = LL.db
  if QUALITIES[what] then
    LL.SetOption("capture", true)
    LL.SetOption("quality", QUALITIES[what])
  elseif what == "on" or what == "off" then
    LL.SetOption("capture", what == "on")
  elseif what ~= "" then
    return LL.Error("Usage: /ll capture on | off | uncommon | rare | epic")
  end
  local name = "quality " .. db.quality
  for k, v in pairs(QUALITIES) do if v == db.quality then name = k end end
  LL.Print(db.capture and ("Raid loot you pick up is added when it's " .. name .. " or better.") or "Raid loot isn't added by itself.")
end

---------------------------------------------------------------------------
-- Slash commands
---------------------------------------------------------------------------
local HELP = {
  "/ll - open the window",
  "/ll new <group name> - start this week's ledger (named '<group> - <date>')",
  "/ll use <ledger name> - switch ledger",
  "/ll rename <group name> - change the current ledger's group name",
  "/ll date <12/18 | 2026-12-18 | Dec 18> - change the current ledger's raid date",
  "/ll add <item link> [x3] - add items",
  "/ll snapshot - add everyone in your raid to the ledger",
  "/ll minimap - show or hide the minimap button",
  "/ll roll [item] - open the roll window, or load an item and start rolling",
  "/ll stop | award | clear - stop the roll, award it, clear the window",
  "/ll loot <item link> - add an item to the loot list",
  "/ll capture [on | off | uncommon | rare | epic] - which raid loot is added by itself",
  "/ll shadow [on | off | report | clear] - only watch QuickRoll and RaidPot, and compare",
  "/ll whisper [on | off] - whisper winners you can't trade right away (off by default)",
  "/ll opacity <20-100> - how solid the glass windows are",
  "/ll import - copy new ledgers from RaidPot (import update refreshes the ones you have)",
  "/ll log - troubleshooting log (log clear | verbose | chat)",
  "/ll income <12g50s> [note]  /  /ll expense <5g> [note]",
}

SLASH_LOOTLEDGER1 = "/ll"
SLASH_LOOTLEDGER2 = "/lootledger"
SLASH_LOOTLEDGER3 = "/ledger"
SlashCmdList.LOOTLEDGER = LL.Log.Guard("/ll", function(msg)
  LL.Log.Debug("command", msg)
  msg = strtrim(msg or "")
  local cmd, rest = msg:match("^(%S+)%s*(.-)$")
  cmd = cmd and strlower(cmd) or ""
  if cmd == "" then
    LL.ToggleWindow()
  elseif cmd == "log" then
    LL.Log.Command(rest)
  elseif cmd == "roll" then
    local link = LL.FindItemLink(rest)
    if link then
      LL.Roll.SetItem(link, nil, nil, true)
    else
      LL.Roll.ToggleWindow()
    end
  elseif cmd == "stop" then
    LL.Roll.Stop()
  elseif cmd == "award" then
    LL.Roll.Award()
  elseif cmd == "clear" then
    LL.Roll.Clear()
  elseif cmd == "loot" then
    local link = LL.FindItemLink(rest)
    if not link then return LL.Error("Usage: /ll loot <shift-click item>") end
    LL.Drops.Add(LL.Current(), link)
  elseif cmd == "capture" then
    LL.SetCapture(strlower(strtrim(rest)))
  elseif cmd == "shadow" then
    LL.Shadow.Command(rest)
  elseif cmd == "whisper" then
    local what = strlower(strtrim(rest))
    if what == "on" or what == "off" then LL.SetOption("whisper", what == "on")
    elseif what ~= "" then return LL.Error("Usage: /ll whisper on | off") end
    LL.Print("Whispers to winners you can't trade are " .. (LL.db.whisper and "on." or "off."))
  elseif cmd == "opacity" then
    local n = tonumber(rest)
    if not n then return LL.Error("Usage: /ll opacity 20-100 (now " .. LL.db.opacity .. ")") end
    LL.SetOption("opacity", math.max(20, math.min(100, math.floor(n))))
    LL.Glass.ApplyOpacity()
    LL.Print("Glass opacity " .. LL.db.opacity .. "%.")
  elseif cmd == "import" then
    LL.Import.Command(rest)
  elseif cmd == "new" then
    LL.NewLedger(rest)
  elseif cmd == "use" then
    local L = LL.FindLedgerByName(rest)
    if L then LL.SetCurrent(L) LL.Print("Using " .. L.name .. ".") else LL.Error("No ledger matches '" .. rest .. "'.") end
  elseif cmd == "minimap" then
    LL.ToggleMinimapButton()
  elseif cmd == "rename" then
    if strtrim(rest) == "" then return LL.Error("Usage: /ll rename <group name>") end
    LL.EditLedger(LL.Current(), rest, nil)
  elseif cmd == "date" then
    local ts = LL.ParseDate(rest)
    if not ts or strtrim(rest) == "" then return LL.Error("Usage: /ll date 12/18  (or 2026-12-18, Dec 18)") end
    LL.EditLedger(LL.Current(), nil, ts)
  elseif cmd == "add" then
    local link = LL.FindItemLink(rest)
    if not link then return LL.Error("Usage: /ll add <shift-click item> [x3]") end
    local qty = rest:gsub("|H.-|h.-|h", ""):gsub("|c[^|]*", ""):gsub("|r", ""):match("(%d+)")
    LL.AddItem(LL.Current(), link, qty)
  elseif cmd == "snapshot" then
    LL.Snapshot(LL.Current())
  elseif cmd == "income" or cmd == "expense" then
    local amt, note = rest:match("^(%S+)%s*(.-)$")
    local c = LL.ParseMoney(amt)
    if not c then return LL.Error("Usage: /ll " .. cmd .. " 12g50s [note]") end
    LL.AddAdjust(LL.Current(), cmd == "income" and c or -c, note or "")
  else
    for _, line in ipairs(HELP) do LL.Print(line) end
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
  LL.InitDB()
  LL.Log.snapshot = function()
    local L = LL.Current()
    local t = LL.Totals(L)
    LL.Log.Add("snapshot", "ledger", L and L.name, "of", #LL.Ledgers(true), "| pot", t.pot, "bank", t.bank, "each", t.each, "owed", t.owed,
      "members", t.members, "| items", L and #L.items, "sales", L and #L.sales, "| mailbox open", LL.mailOpen,
      "| drops", L and #L.drops, "rolling", LL.Roll.state.active, "| RaidPot", LL.RaidPotLoaded(), "QuickRoll", LL.QuickRollLoaded(), "Gargul", LL.GargulLoaded())
    local R, db = LL.Roll.state, LL.db
    LL.Log.Add("snapshot", "item", R.link, "on", R.ledger and R.ledger.name, "rolls", #R.rolls, "picked", R.selected,
      "awarded", R.awardedTo, "| still to trade", #LL.Trade.Owed(), "| tonight", (LL.RaidLedger() or {}).name)
    LL.Log.Add("snapshot", "capture", db.capture, "quality", db.quality, "auto-trade", db.autoTrade, "whisper", db.whisper, "shadow", db.shadow, "timer", db.duration,
      "opacity", db.opacity, "| raid", IsInRaid(), "group", IsInGroup(), "leader", UnitIsGroupLeader("player"))
  end
  LL.Log.Attach(LL.db, "/ll")
  LL.Glass.ApplyOpacity()
  LL.Refresh()
end)

-- By login every addon has loaded, so RaidPot's ledgers are there if it's enabled
local login = CreateFrame("Frame")
login:RegisterEvent("PLAYER_LOGIN")
login:SetScript("OnEvent", function()
  if not LL.db then return end
  LL.Import.Auto()
  LL.Import.SyncPaid()
  LL.Drops.FileHeldTonight()
  if LL.db.pendingPay then
    LL.Print(("|cffff9933The mail of %s to %s was never confirmed.|r Open a mailbox and use the payout panel to say whether it went out."):format(
      LL.Money(LL.db.pendingPay.amount), LL.db.pendingPay.name))
  end
  if LL.db.rolling then
    LL.Print(("|cffff9933The roll for %s was cut off by a reload or logout and its rolls are lost.|r Roll it again from the Loot tab."):format(LL.db.rolling))
    LL.db.rolling = nil
  end
  if LL.RaidPotLoaded() then
    LL.Print("RaidPot is enabled too, so payouts are switched off here: nobody can be paid twice.")
  end
  LL.Refresh()
end)

-- Last look at RaidPot's payouts before it may be switched off
local logout = CreateFrame("Frame")
logout:RegisterEvent("PLAYER_LOGOUT")
logout:SetScript("OnEvent", function() if LL.db then LL.Import.SyncPaid() end end)
