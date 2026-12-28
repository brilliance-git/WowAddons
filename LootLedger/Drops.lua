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
  LL.Log.Add("plus", d.link, "for", d.winner, d.plus and "counts" or "doesn't count", "| now at", Drops.Plus(L, d.winner))
  LL.Refresh()
end

-- Back to undecided. Out of the pot too, unless it has been sold.
function Drops.Undo(L, d)
  if not Valid(L, d) or d.status == "open" then return end
  if d.status == "pot" then
    local found
    for i, it in ipairs(L.items) do
      if it.itemID == d.itemID and it.name == d.name then
        found = true
        if (it.qty or 0) > (it.sold or 0) then
          it.qty = it.qty - 1
          if it.qty <= 0 then table.remove(L.items, i) end
          found = "removed"
          break
        end
      end
    end
    if found == true then return LL.Error(d.name .. " has already been sold from the pot. Remove the sale on the Money tab first.") end
  end
  LL.Log.Add("loot", "undo", d.status, d.link, d.winner)
  d.status = "open"
  d.winner, d.class, d.roll, d.spec, d.plus, d.delivered, d.awardedAt = nil, nil, nil, nil, nil, nil, nil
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

local warnedNoLedger, warnedHidden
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
  if q and q < LL.db.quality then return LL.Log.Debug("loot", "below the quality limit:", link, q) end
  if not q then LL.Log.Warn("loot", "unknown quality, added anyway:", link) end
  local L = LL.RaidLedger()
  if not L then
    LL.Log.Add("loot", "no ledger for today, skipped", link)
    if not warnedNoLedger then
      warnedNoLedger = true
      LL.Print("|cffff9933No ledger is dated today, so loot isn't being tracked.|r Start one with /ll new <group name>.")
    end
    return
  end
  for _ = 1, count do Drops.Add(L, link, true) end
  LL.Print(("Loot: %s%s"):format(link, count > 1 and " x" .. count or ""))
end)
