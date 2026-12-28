local _, LL = ...
local C_Timer = LL.Log.Timer
local CreateFrame = LL.Log.CreateFrame   -- scripts on our frames log their errors

---------------------------------------------------------------------------
-- Handing loot over. What's still owed is read from the ledgers (awarded, not
-- delivered), so it survives a /reload. Loot is only marked delivered if it was
-- in the trade window when the trade went through.
---------------------------------------------------------------------------
local Trade = {}
LL.Trade = Trade

local MAX_ITEMS = 6
local CC = C_Container
local GetNumSlots = (CC and CC.GetContainerNumSlots) or GetContainerNumSlots
local GetSlotLink = (CC and CC.GetContainerItemLink) or GetContainerItemLink
local UseSlot = (CC and CC.UseContainerItem) or UseContainerItem

local function ItemID(link) return type(link) == "string" and tonumber(link:match("|Hitem:(%d+)")) or nil end

local function IsLocked(bag, slot)
  if CC and CC.GetContainerItemInfo then
    local info = CC.GetContainerItemInfo(bag, slot)
    return info and info.isLocked
  end
  return (select(3, GetContainerItemInfo(bag, slot)))
end

-- Awarded loot not handed over yet; to one player, or to everyone if name is nil
function Trade.Owed(name)
  local out = {}
  for _, L in ipairs(LL.Ledgers(false)) do
    for _, d in ipairs(L.drops) do
      if d.status == "awarded" and not d.delivered and (not name or LL.Util.SameName(d.winner, name)) then
        out[#out + 1] = d
      end
    end
  end
  return out
end

local function Partner()
  local name = LL.Util.UnitFullName("NPC")
  local _, full = LL.Util.FindInGroup(name)
  return full or name
end

function Trade.Open(name)
  if not LL.db.autoTrade or LL.IsMe(name) then return end
  if TradeFrame and TradeFrame:IsShown() then return end
  local unit = LL.Util.FindInGroup(name)
  if unit and not InCombatLockdown() and CheckInteractDistance(unit, 2) then
    LL.Log.Add("trade", "opening with", name)
    InitiateTrade(unit)
  else
    LL.Print(name .. " can't be traded right now. The item will be added when you trade them.")
  end
end

local function FindInBags(itemID, used)
  for bag = 0, NUM_BAG_SLOTS do
    for slot = 1, (GetNumSlots(bag) or 0) do
      local key = bag .. ":" .. slot
      if not used[key] and ItemID(GetSlotLink(bag, slot)) == itemID and not IsLocked(bag, slot) then
        return bag, slot, key
      end
    end
  end
end

local partner, inWindow -- who, and { itemID, ... } on your side at the last accept

function Trade.Fill()
  if not (TradeFrame and TradeFrame:IsShown()) then return end
  partner = partner or Partner()
  if not partner then return end
  local used, added = {}, 0
  for _, d in ipairs(Trade.Owed(partner)) do
    if added >= MAX_ITEMS then break end
    local bag, slot, key = FindInBags(d.itemID, used)
    if bag then
      used[key] = true
      UseSlot(bag, slot)
      added = added + 1
    else
      LL.Print("Couldn't find " .. d.link .. " in your bags.")
    end
  end
  LL.Log.Add("trade", "with", partner, "| added", added)
  if added > 0 then LL.Print(("Added %d item(s) for %s - check and accept."):format(added, partner)) end
end

function Trade.Complete()
  if not partner then return end
  local owed = Trade.Owed(partner)
  local count = 0
  for _, id in ipairs(inWindow or {}) do
    for _, d in ipairs(owed) do
      if d.itemID == id and not d.delivered then
        d.delivered = true
        count = count + 1
        break
      end
    end
  end
  LL.Log.Add("trade", "complete with", partner, "| items", inWindow and #inWindow or "unknown", "| delivered", count)
  if not inWindow and #owed > 0 then
    LL.Print("Couldn't see what was traded. If " .. partner .. " got their loot, press Owed on the Loot tab.")
  end
  partner, inWindow = nil, nil
  LL.Refresh()
end

local ev = CreateFrame("Frame")
for _, e in ipairs({ "TRADE_SHOW", "TRADE_ACCEPT_UPDATE", "UI_INFO_MESSAGE" }) do ev:RegisterEvent(e) end
ev:SetScript("OnEvent", function(_, event, a1, a2)
  if not LL.db then return end
  if event == "TRADE_SHOW" then
    partner, inWindow = Partner(), nil
    LL.Log.Add("trade", "window opened with", partner or "(hidden)", "| owed", partner and #Trade.Owed(partner))
    if LL.db.autoTrade and partner and #Trade.Owed(partner) > 0 then C_Timer.After(0.3, Trade.Fill) end
  elseif event == "TRADE_ACCEPT_UPDATE" then
    -- Changing an item cancels both accepts, so whatever is in the
    -- window at the last accept is what changes hands
    a1, a2 = LL.Util.Plain(a1), LL.Util.Plain(a2)
    LL.Log.Debug("trade", "accept", a1, a2)
    if a1 == 1 or a2 == 1 then
      inWindow = {}
      for i = 1, MAX_ITEMS do
        local id = ItemID(LL.Util.Plain(GetTradePlayerItemLink(i)))
        if id then inWindow[#inWindow + 1] = id end
      end
    end
  elseif ERR_TRADE_COMPLETE and (LL.Util.Plain(a1) == ERR_TRADE_COMPLETE or LL.Util.Plain(a2) == ERR_TRADE_COMPLETE) then
    Trade.Complete()
  end
end)
