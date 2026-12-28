local _, LL = ...
local CreateFrame = LL.Log.CreateFrame   -- scripts on our frames log their errors

---------------------------------------------------------------------------
-- Loot. Each ledger has L.drops, one record per copy of an item:
--   { link, name, itemID, status, ts,
--     winner, class, roll, spec, plus, delivered, awardedAt }   (once awarded)
-- status: "open" (undecided), "awarded", "pot" or "kept".
--
-- Loot is kept apart from L.items (the pot) because an auction or vendor sale is
-- credited to any unsold pot item with that name. An item only reaches the pot
-- through SendToPot.
--
-- +1s are never stored as a total: a player's count is their awards with
-- plus = true, plus a manual correction in L.plusAdjust. Undoing an award
-- therefore always puts the count right.
---------------------------------------------------------------------------
local Drops = {}
LL.Drops = Drops

local function Valid(L, d)
  if not L or LL.db.ledgers[L.id] ~= L then return false end
  for i, x in ipairs(L.drops) do if x == d then return true, i end end
  return false
end
Drops.Valid = Valid

function Drops.Add(L, link, quiet)
  if not L then return LL.Error("Create a ledger first (/ll new <group name>).") end
  local name = LL.ItemNameFromLink(link)
  if not name then return LL.Error("That isn't an item link.") end
  local d = { link = link, name = name, itemID = tonumber(link:match("item:(%d+)")), status = "open", ts = time() }
  L.drops[#L.drops + 1] = d
  LL.Log.Add("loot", "added", link, "to", L.name)
  if not quiet then LL.Print(("Added %s to the loot of %s."):format(link, L.name)) end
  LL.Refresh()
  return d
end

function Drops.FindOpen(L, link)
  local id, name = tonumber(link:match("item:(%d+)")), LL.ItemNameFromLink(link)
  for _, d in ipairs(L.drops) do
    if d.status == "open" and d.itemID == id and d.name == name then return d end
  end
end

-- Shadow mode: loot that RaidPot's pot decided, but which was rolled off after all
function Drops.FindMirrored(L, link)
  local id = tonumber(link:match("item:(%d+)"))
  for _, d in ipairs(L.drops) do
    if d.status == "pot" and d.mirrored and d.itemID == id then
      d.status, d.mirrored = "open", nil
      return d
    end
  end
end

function Drops.Listed(L, link)
  local id = tonumber(link:match("item:(%d+)"))
  for _, d in ipairs(L.drops) do if d.itemID == id then return d end end
end

-- Only undecided loot can be removed; undo the rest first, so counts and the pot stay right
function Drops.Remove(L, d)
  local ok, i = Valid(L, d)
  if ok and d.status == "open" then
    table.remove(L.drops, i)
    LL.Log.Add("loot", "removed", d.link, "from", L.name)
    LL.Refresh()
  end
end

---------------------------------------------------------------------------
-- +1s
---------------------------------------------------------------------------
local function Earned(L, key)
  local n = 0
  for _, d in ipairs(L.drops) do
    if d.status == "awarded" and d.plus and LL.NameKey(d.winner) == key then n = n + 1 end
  end
  return n
end

function Drops.Plus(L, name)
  local key = LL.NameKey(name)
  if not L or key == "" then return 0 end
  return math.max(0, Earned(L, key) + (L.plusAdjust[key] or 0))
end

-- A correction can't take away more than was earned, or it would swallow the
-- player's next +1 once the award it corrected is gone.
local function TrimAdjust(L, name)
  local key = LL.NameKey(name)
  local adjust, earned = L.plusAdjust[key], Earned(L, key)
  if adjust and earned + adjust < 0 then L.plusAdjust[key] = earned > 0 and -earned or nil end
end

function Drops.AdjustPlus(L, name, delta)
  local key = LL.NameKey(name)
  if key == "" then return end
  local want = math.max(0, Drops.Plus(L, name) + delta)
  local adjust = want - Earned(L, key)
  L.plusAdjust[key] = adjust ~= 0 and adjust or nil
  LL.Log.Add("plus", name, "set to", want, "by hand")
  LL.Refresh()
end

-- Everyone with a +1: { name, plus }, most first
function Drops.PlusList(L)
  local names, out = {}, {}
  for _, m in ipairs(L.roster) do names[LL.NameKey(m.name)] = m.name end
  for _, d in ipairs(L.drops) do if d.winner then names[LL.NameKey(d.winner)] = d.winner end end
  for key in pairs(L.plusAdjust) do names[key] = names[key] or LL.StoredName(key) end
  for _, name in pairs(names) do
    local n = Drops.Plus(L, name)
    if n > 0 then out[#out + 1] = { name = name, plus = n } end
  end
  table.sort(out, function(a, b)
    if a.plus ~= b.plus then return a.plus > b.plus end
    return a.name < b.name
  end)
  return out
end

---------------------------------------------------------------------------
-- Decisions
---------------------------------------------------------------------------
function Drops.Award(L, d, winner, class, roll, spec, plus)
  if not Valid(L, d) or d.status ~= "open" then return false end
  d.status, d.winner, d.class, d.roll, d.spec = "awarded", winner, class, roll, spec
  d.plus = plus and true or false
  d.delivered = LL.IsMe(winner) or false
  d.awardedAt = time()
  LL.Log.Add("award", d.link, "to", winner, spec or "", roll, d.plus and "+1" or "no +1", "in", L.name)
  LL.Refresh()
  return true
end

function Drops.SendToPot(L, d)
  if not Valid(L, d) or d.status ~= "open" then return end
  if not LL.AddItem(L, d.link, 1) then return end
  d.status = "pot"
  LL.Log.Add("loot", d.link, "sent to the pot of", L.name)
  LL.Refresh()
end

function Drops.Keep(L, d)
  if not Valid(L, d) or d.status ~= "open" then return end
  d.status = "kept"
  LL.Log.Add("loot", d.link, "kept, in", L.name)
  LL.Refresh()
end

function Drops.ToggleDelivered(L, d)
  if not Valid(L, d) or d.status ~= "awarded" then return end
  d.delivered = not d.delivered
  LL.Log.Add("trade", d.link, "for", d.winner, "marked", d.delivered and "given" or "owed", "by hand")
  LL.Refresh()
end

function Drops.TogglePlus(L, d)
  if not Valid(L, d) or d.status ~= "awarded" then return end
  d.plus = not d.plus
  TrimAdjust(L, d.winner)
  LL.Log.Add("plus", d.link, "for", d.winner, d.plus and "counts" or "doesn't count", "| now at", Drops.Plus(L, d.winner))
  LL.Refresh()
end

-- An item was taken off the Pot tab: the unsold copies that came from here are undecided again
function Drops.LeftPot(L, it)
  local n = math.max(0, (it.qty or 0) - (it.sold or 0))
  for _, d in ipairs(L.drops) do
    if n > 0 and d.status == "pot" and d.itemID == it.itemID and d.name == it.name then
      d.status = "open"
      n = n - 1
    end
  end
end

-- Back to undecided. Out of the pot too, unless it has been sold.
function Drops.Undo(L, d)
  if not Valid(L, d) or d.status == "open" then return end
  if d.status == "pot" then
    local found
    for _, kept in ipairs({ false, true }) do -- the row for sale first, a kept one only if there's no other
      for i, it in ipairs(L.items) do
        if found ~= "removed" and it.itemID == d.itemID and it.name == d.name and (it.kept or false) == kept then
          found = true
          if (it.qty or 0) > (it.sold or 0) then
            it.qty = it.qty - 1
            if it.qty <= 0 then table.remove(L.items, i) end
            found = "removed"
            break
          end
        end
      end
    end
    if found == true then return LL.Error(d.name .. " has already been sold from the pot. Remove the sale on the Money tab first.") end
  end
  LL.Log.Add("loot", "undo", d.status, d.link, d.winner)
  local winner = d.winner
  if d.status == "awarded" and d.delivered and not LL.IsMe(winner) then
    LL.Print(("|cffff9933%s was already given %s. Get it back before you award it again.|r"):format(winner, d.link))
  end
  d.status = "open"
  d.notLooted = nil
  d.winner, d.class, d.roll, d.spec, d.plus, d.delivered, d.awardedAt = nil, nil, nil, nil, nil, nil, nil
  if winner then
    TrimAdjust(L, winner)
    LL.Roll.Undone(d)
  end
  LL.Refresh()
end

---------------------------------------------------------------------------
-- The ledger tonight's loot belongs to: dated today, or yesterday until noon
-- (raids run past midnight). The one you're viewing wins if it qualifies, so
-- browsing an old ledger never sends loot there.
---------------------------------------------------------------------------
function LL.IsTonight(L)
  local age = time() - LL.RaidDate(L) -- raid dates are stored as noon
  return age >= -12 * 3600 and age < 24 * 3600
end

function LL.RaidLedger()
  local cur = LL.Current()
  if LL.db.shadow then -- the one RaidPot is using, if it has one tonight
    for _, L in ipairs(LL.Ledgers(false)) do
      if L.importedFrom and LL.IsTonight(L) then return L end
    end
  end
  if cur and not cur.archived and LL.IsTonight(cur) then return cur end
  local list = LL.Ledgers(false)
  for i = #list, 1, -1 do if LL.IsTonight(list[i]) then return list[i] end end
end

---------------------------------------------------------------------------
-- Capture: "You receive loot: [item]" while in a raid
---------------------------------------------------------------------------
local function LootPattern(fmt)
  if type(fmt) ~= "string" then return nil end
  local p = fmt:gsub("[%(%)%.%-%+%[%]%*%?%^%$]", "%%%0")
  return "^" .. p:gsub("%%s", "(.+)"):gsub("%%d", "(%%d+)") .. "$"
end
local ONE, MANY = LootPattern(LOOT_ITEM_SELF), LootPattern(LOOT_ITEM_SELF_MULTIPLE)

local function Quality(link)
  local q = tonumber(link:match("|cnIQ(%d+)"))
  if q then return q end
  local info = (C_Item and C_Item.GetItemInfo) or GetItemInfo
  return info and (select(3, info(link))) or nil
end

-- "You receive loot: ..." -> link, count
function Drops.ParseLoot(msg)
  local what, n
  if MANY then what, n = msg:match(MANY) end
  if not what and ONE then what = msg:match(ONE) end
  local link = what and LL.FindItemLink(what)
  if link then return link, tonumber(n) or 1 end
end

-- Captured whatever the quality limit: raid loot people roll for
local ALWAYS = { [17966] = true } -- Onyxia Hide Backpack (uncommon)

-- Loot picked up before tonight's ledger exists waits in LL.db.held
local HELD_FOR = 12 * 3600
function Drops.FileHeldTonight()
  local L = LL.db.held and LL.RaidLedger()
  if L then Drops.FileHeld(L) end
end

function Drops.FileHeld(L)
  local held = LL.db.held
  if not held or not LL.IsTonight(L) then return end
  LL.db.held = nil
  local n = 0
  for _, h in ipairs(held) do
    if time() - h.ts < HELD_FOR then
      Drops.Add(L, h.link, true)
      n = n + 1
    else
      LL.Log.Warn("loot", "held too long, dropped:", h.link)
    end
  end
  if n > 0 then LL.Print(("Added %d item(s) you looted before starting %s."):format(n, L.name)) end
end

-- Rolled off the corpse and picked up afterwards: that's the copy already awarded
local function TookAwarded(L, link)
  local id = tonumber(link:match("item:(%d+)"))
  for _, d in ipairs(L.drops) do
    if d.notLooted and d.status == "awarded" and d.itemID == id then
      d.notLooted = nil
      LL.Log.Add("loot", link, "is the one awarded to", d.winner)
      return true
    end
  end
end

local warnedHidden
local ev = CreateFrame("Frame")
ev:RegisterEvent("CHAT_MSG_LOOT")
ev:SetScript("OnEvent", function(_, _, msg)
  if not LL.db or not LL.db.capture or not IsInRaid() then return end
  if LL.Util.IsSecret(msg) then
    LL.Log.Add("loot", "a loot message was hidden by the game")
    if not warnedHidden then
      warnedHidden = true
      LL.Print("|cffff9933The game is hiding loot messages right now, so some loot may be missing. Add it on the Loot tab.|r")
    end
    return
  end
  local link, count = Drops.ParseLoot(msg)
  if not link then return end
  local q = Quality(link)
  if q and q < LL.db.quality and not ALWAYS[tonumber(link:match("item:(%d+)"))] then return LL.Log.Debug("loot", "below the quality limit:", link, q) end
  if not q then LL.Log.Warn("loot", "unknown quality, added anyway:", link) end
  LL.Shadow.Mirror()
  local L = LL.RaidLedger()
  if not L then
    local held = {}
    for _, h in ipairs(LL.db.held or {}) do
      if time() - h.ts < HELD_FOR then held[#held + 1] = h
      else LL.Log.Warn("loot", "held too long, dropped:", h.link) end
    end
    LL.db.held = held
    for _ = 1, count do held[#held + 1] = { link = link, ts = time() } end
    LL.Log.Add("loot", "no ledger for today, holding", link, "x", count)
    LL.Print(("|cffff9933No ledger is dated today.|r %s will be added when you start one: /ll new <group name>."):format(link))
    return
  end
  Drops.FileHeldTonight()
  for _ = 1, count do
    if not TookAwarded(L, link) then Drops.Add(L, link, true) end
  end
  LL.Print(("Loot: %s%s"):format(link, count > 1 and " x" .. count or ""))
end)
