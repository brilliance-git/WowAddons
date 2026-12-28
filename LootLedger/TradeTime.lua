local _, LL = ...
local CreateFrame = LL.Log.CreateFrame   -- scripts on our frames log their errors
local C_Timer = LL.Log.Timer

---------------------------------------------------------------------------
-- How long bound loot can still be traded. The game only shows that in the
-- item's tooltip ("You may trade this item with ... for the next 1 hour 54 min"),
-- so a hidden tooltip is filled in and read, and only for loot that's undecided
-- or still owed.
---------------------------------------------------------------------------
local TradeTime = {}
LL.TradeTime = TradeTime

local RECENT = 6 * 3600        -- trade windows are far shorter; older loot can't have one
local WARN = { 30 * 60, 10 * 60 }
local ends = {}                -- { [drop] = time() at which it can't be traded any more }
local warned = {}              -- { [drop] = the last warning given, in seconds }

local function Escape(s) return (s:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")) end

-- The words of a unit, from "%d |4hour:hrs;" or "%d min"
local function Words(format, ...)
  local out = { ... }
  for w in (format or ""):gsub("%%d", ""):gsub("|4", " "):gmatch("[^%s:;]+") do out[#out + 1] = strlower(w) end
  return out
end
local UNITS = {
  { 3600, Words(INT_SPELL_DURATION_HOURS, "hour", "hr") },
  { 60, Words(INT_SPELL_DURATION_MIN, "min") },
  { 1, Words(INT_SPELL_DURATION_SEC, "sec") },
}

local before, after
do
  local text = BIND_TRADE_TIME_REMAINING or "You may trade this item with players that were also eligible to loot this item for the next %s (including time offline)."
  before, after = text:match("^(.-)%%s(.*)$")
end

-- Seconds in a tooltip line, or nil if it isn't the trade line
function TradeTime.Parse(line)
  local span = before and line:match(Escape(before) .. "(.-)" .. Escape(after))
  if not span then return nil end
  local total = 0
  for n, unit in strlower(span):gsub("|4", ""):gmatch("(%d+)([^%d]*)") do
    for _, u in ipairs(UNITS) do
      local hit
      for _, w in ipairs(u[2]) do hit = hit or unit:find(w, 1, true) end
      if hit then total = total + tonumber(n) * u[1] break end
    end
  end
  return total > 0 and total or nil
end

local tip
local function ReadSlot(bag, slot)
  tip = tip or CreateFrame("GameTooltip", "LootLedgerScanTip", nil, "GameTooltipTemplate")
  tip:SetOwner(WorldFrame or UIParent, "ANCHOR_NONE") -- hiding a tooltip drops its owner
  tip:ClearLines()
  tip:SetBagItem(bag, slot)
  local bound = false
  for i = 1, tip:NumLines() or 0 do
    local fs = _G["LootLedgerScanTipTextLeft" .. i]
    local line = LL.Util.Plain(fs and fs:GetText())
    if type(line) == "string" then
      if line == ITEM_SOULBOUND then bound = true end
      local left = TradeTime.Parse(line)
      if left then return left end
    end
  end
  return bound and 0 or nil
end

-- Seconds left to trade the item in a bag slot; 0 if it's bound for good, nil if
-- it isn't bound or the tooltip can't be read
local readFailed
function TradeTime.Slot(bag, slot)
  local ok, left = pcall(ReadSlot, bag, slot)
  if ok then return left end
  if not readFailed then
    readFailed = true
    LL.Log.Warn("tradetime", "couldn't read a bag item's tooltip:", left)
  end
end

function TradeTime.Left(d)
  return ends[d] and math.max(0, ends[d] - time()) or nil
end

function TradeTime.Short(seconds)
  local m = math.floor(seconds / 60)
  if m < 1 then return "<1m" end
  return m >= 60 and ("%dh%02dm"):format(math.floor(m / 60), m % 60) or m .. "m"
end

-- " 1h54m" for the Loot tab: orange in the last 30 minutes, red in the last 10
function TradeTime.Label(d)
  local left = TradeTime.Left(d)
  if not left then return "" end
  local col = left <= WARN[2] and "ff5555" or left <= WARN[1] and "ff9933" or "888888"
  return (" |cff%s%s|r"):format(col, TradeTime.Short(left))
end

local function Warn(d, left)
  local due
  for _, at in ipairs(WARN) do if left <= at then due = at end end
  if not due or (warned[d] and warned[d] <= due) then return end
  warned[d] = due
  LL.Print(("|cffff9933%s left to trade %s|r - %s"):format(TradeTime.Short(left), d.link,
    d.status == "awarded" and "owed to " .. d.winner or "still undecided"))
end

-- Loot this matters for, by item, oldest first
local function Wanted()
  local out, any = {}, false
  for _, L in ipairs(LL.Ledgers(true)) do
    for _, d in ipairs(L.drops) do
      if (d.status == "open" or (d.status == "awarded" and not d.delivered)) and time() - (d.ts or 0) < RECENT then
        out[d.itemID] = out[d.itemID] or {}
        table.insert(out[d.itemID], d)
        any = true
      end
    end
  end
  return any and out or nil
end

function TradeTime.Scan()
  if not LL.db or InCombatLockdown() then return end
  local wanted, had = Wanted(), next(ends) ~= nil
  local fresh = {}
  for id, drops in pairs(wanted or {}) do
    local times = {}
    for _, s in ipairs(LL.Trade.FindInBags(id, true)) do
      if (s.left or 0) > 0 then times[#times + 1] = s.left end
    end
    table.sort(times)
    table.sort(drops, function(a, b) return (a.ts or 0) < (b.ts or 0) end)
    for i, left in ipairs(times) do
      if drops[i] then fresh[drops[i]] = time() + left end
    end
  end
  ends = fresh
  for d in pairs(warned) do if not ends[d] then warned[d] = nil end end
  for d in pairs(ends) do Warn(d, TradeTime.Left(d)) end
  if had or next(ends) then LL.Refresh() end
end

-- The shortest time left on anything still owed or undecided
function TradeTime.Soonest()
  local best
  for d in pairs(ends) do
    local left = TradeTime.Left(d)
    if not best or left < best then best = left end
  end
  return best
end

local queued
local function ScanSoon()
  if queued then return end
  queued = true
  C_Timer.After(1, function() queued = false TradeTime.Scan() end)
end

local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "BAG_UPDATE_DELAYED", "PLAYER_REGEN_ENABLED" }) do pcall(ev.RegisterEvent, ev, e) end
ev:SetScript("OnEvent", function(_, event)
  if event == "PLAYER_LOGIN" then C_Timer.NewTicker(30, TradeTime.Scan) end
  ScanSoon()
end)
