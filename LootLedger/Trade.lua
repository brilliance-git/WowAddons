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

local function SlotInfo(bag, slot) -- how many are in it, and whether it's locked
  if CC and CC.GetContainerItemInfo then
    local info = CC.GetContainerItemInfo(bag, slot)
    return info and info.stackCount or 1, info and info.isLocked
  end
  local _, count, locked = GetContainerItemInfo(bag, slot)
  return count or 1, locked
end

-- Awarded loot not handed over yet; to one player, or to everyone if name is nil
function Trade.Owed(name)
  local out = {}
  for _, L in ipairs(LL.Ledgers(true)) do -- archived too: archiving a raid doesn't hand out its loot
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

local partner          -- who you're trading with
local inWindow         -- { [itemID] = count } on your side at the last accept
local asked, askedAt   -- who Trade.Open last asked, in case the game hides the partner's name

function Trade.Open(name)
  if LL.IsMe(name) then return end
  if not LL.db.autoTrade then return end
  if TradeFrame and TradeFrame:IsShown() then
    if partner and LL.Util.SameName(partner, name) then return Trade.Fill() end
  else
    local unit = LL.Util.FindInGroup(name)
    if unit and not InCombatLockdown() and CheckInteractDistance(unit, 2) then
      LL.Log.Add("trade", "opening with", name)
      asked, askedAt = name, GetTime()
      return InitiateTrade(unit)
    end
  end
  LL.Print(name .. " can't be traded right now. The item will be added when you trade them.")
end

-- Your side of the trade window: { [itemID] = count }, slots used
local function Offered()
  local out, slots = {}, 0
  for i = 1, MAX_ITEMS do
    local id = ItemID(LL.Util.Plain(GetTradePlayerItemLink(i)))
    if id then
      local count = LL.Util.Plain((select(3, GetTradePlayerItemInfo(i))))
      out[id] = (out[id] or 0) + (tonumber(count) or 1)
      slots = slots + 1
    end
  end
  return out, slots
end

-- Bag slots holding this item, biggest stack first
local function FindInBags(itemID)
  local out = {}
  for bag = 0, NUM_BAG_SLOTS do
    for slot = 1, (GetNumSlots(bag) or 0) do
      if ItemID(GetSlotLink(bag, slot)) == itemID then
        local count, locked = SlotInfo(bag, slot)
        if not locked then out[#out + 1] = { bag = bag, slot = slot, count = count } end
      end
    end
  end
  table.sort(out, function(a, b) return a.count > b.count end)
  return out
end

-- Puts in what the partner is owed and isn't in the window yet. Never more than
-- that: a stack bigger than what's owed is left for you to split.
function Trade.Fill()
  if not (TradeFrame and TradeFrame:IsShown()) or not partner then return end
  local offered, slots = Offered()
  local order, need = {}, {}
  for _, d in ipairs(Trade.Owed(partner)) do
    if not need[d.itemID] then
      need[d.itemID] = -(offered[d.itemID] or 0)
      order[#order + 1] = d
    end
    need[d.itemID] = need[d.itemID] + 1
  end
  local added = 0
  for _, d in ipairs(order) do
    local want, tooBig = need[d.itemID], false
    if want > 0 then
      for _, s in ipairs(FindInBags(d.itemID)) do
        if want == 0 or slots >= MAX_ITEMS then break end
        if s.count <= want then
          UseSlot(s.bag, s.slot)
          want, added, slots = want - s.count, added + s.count, slots + 1
        else
          tooBig = true
        end
      end
      if want > 0 and slots >= MAX_ITEMS then
        LL.Print(("The trade window is full: %d x %s still to go in the next trade."):format(want, d.link))
      elseif want > 0 and tooBig then
        LL.Print(("%s is owed %d x %s, but your stack is bigger. Split it (Shift+click the stack) and put %d in the trade."):format(
          partner, want, d.link, want))
      elseif want > 0 then
        LL.Print(("Couldn't find %d x %s in your bags."):format(want, d.link))
      end
    end
  end
  LL.Log.Add("trade", "with", partner, "| added", added)
  if added > 0 then LL.Print(("Added %d item(s) for %s - check and accept."):format(added, partner)) end
end

function Trade.Complete()
  if not partner then return end
  local owed, left, count = Trade.Owed(partner), {}, 0
  for id, n in pairs(inWindow or {}) do left[id] = n end
  for _, d in ipairs(owed) do
    if (left[d.itemID] or 0) > 0 then
      left[d.itemID] = left[d.itemID] - 1
      d.delivered = true
      count = count + 1
    end
  end
  LL.Log.Add("trade", "complete with", partner, "| items", inWindow or "unknown", "| delivered", count)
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
    if not partner and asked and GetTime() - askedAt < 5 then partner = asked end
    asked = nil
    if not partner and #Trade.Owed() > 0 then
      LL.Print("The game is hiding who you're trading with. Put the loot in yourself, then press Owed on the Loot tab.")
    end
    LL.Log.Add("trade", "window opened with", partner or "(hidden)", "| owed", partner and #Trade.Owed(partner))
    if LL.db.autoTrade and partner and #Trade.Owed(partner) > 0 then C_Timer.After(0.3, Trade.Fill) end
  elseif event == "TRADE_ACCEPT_UPDATE" then
    -- Changing an item cancels both accepts, so whatever is in the
    -- window at the last accept is what changes hands
    a1, a2 = LL.Util.Plain(a1), LL.Util.Plain(a2)
    LL.Log.Debug("trade", "accept", a1, a2)
    if a1 == 1 or a2 == 1 then
      inWindow = Offered()
    end
  elseif ERR_TRADE_COMPLETE and (LL.Util.Plain(a1) == ERR_TRADE_COMPLETE or LL.Util.Plain(a2) == ERR_TRADE_COMPLETE) then
    Trade.Complete()
  end
end)
