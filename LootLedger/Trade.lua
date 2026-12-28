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
local fillGen = 0      -- a newer Fill or trade window stops an older one's next step
local flight           -- the item just put in: { bag, slot, id, had, waits }, until it shows up

-- Off unless switched on (/ll whisper on, or the box in the roll window)
local function Whisper(name, link)
  if not LL.db.whisper or LL.db.shadow then return end
  local msg = ("You won %s, but I can't trade you right now. Come and trade me to get it."):format(link)
  local send = C_ChatInfo and C_ChatInfo.SendChatMessage or SendChatMessage
  local ok, err = pcall(send, msg, "WHISPER", nil, LL.MailName(name))
  if ok then LL.Log.Add("trade", "whispered", name, "about", link)
  else LL.Log.Warn("trade", "whisper to", name, "failed:", err) end
end

-- link: what they just won
function Trade.Open(name, link)
  if LL.IsMe(name) or LL.db.shadow then return end
  if not LL.db.autoTrade then return end
  local function Cant()
    LL.Print(name .. " can't be traded right now. The item will be added when you trade them.")
    if link then Whisper(name, link) end
  end
  if TradeFrame and TradeFrame:IsShown() then
    if partner and LL.Util.SameName(partner, name) then return Trade.Fill() end
    return Cant()
  end
  local unit = LL.Util.FindInGroup(name)
  if not (unit and not InCombatLockdown() and CheckInteractDistance(unit, 2)) then return Cant() end
  LL.Log.Add("trade", "opening with", name)
  local gen = fillGen
  InitiateTrade(unit)
  C_Timer.After(3, function() -- they're busy, or declined: no window came up
    if gen == fillGen and not (TradeFrame and TradeFrame:IsShown()) then Cant() end
  end)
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

-- Bag slots holding this item, biggest stack first. Copies that are bound for good
-- (your own) come last, and of the others the one that runs out first goes first.
function Trade.FindInBags(itemID, withLocked)
  local out = {}
  for bag = 0, NUM_BAG_SLOTS do
    for slot = 1, (GetNumSlots(bag) or 0) do
      if ItemID(GetSlotLink(bag, slot)) == itemID then
        local count, locked = SlotInfo(bag, slot)
        if withLocked or not locked then
          out[#out + 1] = { bag = bag, slot = slot, count = count, left = LL.TradeTime.Slot(bag, slot), n = #out }
        end
      end
    end
  end
  table.sort(out, function(a, b)
    if (a.left == 0) ~= (b.left == 0) then return b.left == 0 end
    if a.count ~= b.count then return a.count > b.count end
    if (a.left or math.huge) ~= (b.left or math.huge) then return (a.left or math.huge) < (b.left or math.huge) end
    return a.n < b.n
  end)
  return out
end
local FindInBags = Trade.FindInBags

function Trade.InBags(itemID) return #FindInBags(itemID) > 0 end

-- With one of these open, using a bag item sells, banks or attaches it instead
local function BusyWindow()
  for _, n in ipairs({ "MerchantFrame", "BankFrame", "MailFrame", "GuildBankFrame", "AuctionHouseFrame" }) do
    if _G[n] and _G[n]:IsShown() then return true end
  end
end

-- What the partner is owed and isn't in the window yet: the next slot to use, or
-- nil and why nothing (more) can be added
local MAX_TRIES = 3
local function NextSlot(offered, slots, tries)
  local order, need, problems = {}, {}, {}
  for _, d in ipairs(Trade.Owed(partner)) do
    if not need[d.itemID] then
      need[d.itemID] = -(offered[d.itemID] or 0)
      order[#order + 1] = d
    end
    need[d.itemID] = need[d.itemID] + 1
  end
  for _, d in ipairs(order) do
    local want, tooBig = need[d.itemID], false
    if want > 0 and slots >= MAX_ITEMS then
      problems[#problems + 1] = ("The trade window is full: %d x %s still to go in the next trade."):format(want, d.link)
    elseif want > 0 then
      local refused = false
      for _, s in ipairs(FindInBags(d.itemID)) do
        if s.count > want then
          tooBig = true
        elseif (tries[s.bag .. ":" .. s.slot] or 0) < MAX_TRIES then
          return s, d.itemID
        else
          refused = true
        end
      end
      problems[#problems + 1] = (tooBig
        and "%s is owed %d x %s, but your stack is bigger. Split it (Shift+click the stack) and put that many in the trade."
        or refused and "%s is owed %d x %s, but the game won't let it into the trade window."
        or "%s is owed %d x %s, but it isn't in your bags."):format(partner, want, d.link)
    end
  end
  return nil, problems
end

-- Puts in what the partner is owed, never more than that: a stack bigger than
-- what's owed is left for you to split. One item at a time, because the game can
-- throw items back out when they're added too fast; one that comes back is tried
-- again. Once nothing is left to add, it looks a last time before it reports.
local STEP, MAX_WAITS = 0.3, 8
function Trade.Fill()
  if LL.db.shadow then return end
  fillGen = fillGen + 1
  local gen, tries, settled, startCount = fillGen, {}, false, nil

  local function Step()
    if gen ~= fillGen or not (TradeFrame and TradeFrame:IsShown()) or not partner then return end
    if BusyWindow() then
      return LL.Print("Close the vendor, bank, mailbox or auction house and trade again: loot isn't added while one is open.")
    end
    local offered, slots = Offered()
    local total = 0
    for _, n in pairs(offered) do total = total + n end
    startCount = startCount or total

    if flight then
      local _, locked = SlotInfo(flight.bag, flight.slot)
      if (offered[flight.id] or 0) <= flight.had and locked and flight.waits < MAX_WAITS then
        flight.waits = flight.waits + 1 -- still on its way
        return C_Timer.After(STEP, Step)
      end
      if (offered[flight.id] or 0) <= flight.had then LL.Log.Add("trade", "item", flight.id, "didn't stay in the window") end
      flight = nil
    end

    local s, info = NextSlot(offered, slots, tries)
    if s then
      local key = s.bag .. ":" .. s.slot
      tries[key] = (tries[key] or 0) + 1
      flight = { bag = s.bag, slot = s.slot, id = info, had = offered[info] or 0, waits = 0 }
      settled = false
      UseSlot(s.bag, s.slot)
      return C_Timer.After(STEP, Step)
    end
    if not settled and next(tries) then
      settled = true
      return C_Timer.After(STEP, Step)
    end
    LL.Log.Add("trade", "with", partner, "| in the window", offered)
    if total > startCount then
      LL.Print(("Added %d item(s) for %s - check and accept."):format(total - startCount, partner))
    end
    for _, p in ipairs(info) do LL.Print(p) end
  end
  Step()
end

function Trade.Complete()
  LL.Shadow.OnTrade(partner, inWindow, partner and Trade.Owed(partner) or {})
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
for _, e in ipairs({ "TRADE_SHOW", "TRADE_CLOSED", "TRADE_ACCEPT_UPDATE", "UI_INFO_MESSAGE" }) do ev:RegisterEvent(e) end
ev:SetScript("OnEvent", function(_, event, a1, a2)
  if not LL.db then return end
  if event == "TRADE_SHOW" then
    partner, inWindow, flight = Partner(), nil, nil
    fillGen = fillGen + 1
    if not partner and #Trade.Owed() > 0 then
      LL.Print("The game is hiding who you're trading with. Put the loot in yourself, then press Owed on the Loot tab.")
    end
    LL.Log.Add("trade", "window opened with", partner or "(hidden)", "| owed", partner and #Trade.Owed(partner))
    if LL.db.autoTrade and not LL.db.shadow and partner and #Trade.Owed(partner) > 0 then C_Timer.After(0.3, function() Trade.Fill() end) end
  elseif event == "TRADE_CLOSED" then
    fillGen = fillGen + 1
    LL.Log.Add("trade", "window closed") -- done or cancelled; "complete" follows if it went through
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
