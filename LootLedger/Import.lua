local _, LL = ...

---------------------------------------------------------------------------
-- Copies ledgers from RaidPot. RaidPotDB is only ever read: everything here is
-- a deep copy, so testing LootLedger can't change RaidPot's data. The game only
-- loads RaidPotDB while RaidPot is enabled.
---------------------------------------------------------------------------
local Import = {}
LL.Import = Import

local POT_FIELDS = { "items", "sales", "adjust", "roster", "payouts" }

local function Source()
  local db = _G.RaidPotDB
  return type(db) == "table" and type(db.ledgers) == "table" and db or nil
end

-- True while the old addon runs next to this one
function LL.RaidPotLoaded() return _G.RaidPot ~= nil end
function LL.QuickRollLoaded() return _G.QuickRollDB ~= nil end
function LL.GargulLoaded()
  local loaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
  return loaded and loaded("Gargul") and true or false
end

-- RaidPot numbers its ledgers and never reuses a number, so this names one for good
local function SourceKey(id, old) return "RaidPot:" .. tostring(id) .. ":" .. tostring(old.created or 0) end

local function FindImported(key)
  for _, L in pairs(LL.db.ledgers) do
    if L.importedFrom == key then return L end
  end
end

-- Payouts are never dropped, whichever addon made them: both lists are joined,
-- and nobody counts as paid less than what was mailed to them.
local function PayKey(p) return LL.NameKey(p.to) .. "|" .. p.amount .. "|" .. (p.ts or 0) end

local function MergePaid(L, roster, payouts)
  local seen, sum = {}, {}
  for _, p in ipairs(L.payouts) do
    seen[PayKey(p)] = true
  end
  local added = 0
  for _, p in ipairs(payouts or {}) do
    if not seen[PayKey(p)] then
      L.payouts[#L.payouts + 1] = LL.Util.PlainCopy(p)
      added = added + 1
    end
  end
  for _, p in ipairs(L.payouts) do
    local key = LL.NameKey(p.to)
    sum[key] = (sum[key] or 0) + (p.amount or 0)
  end
  for _, m in ipairs(roster or {}) do
    local mine = LL.FindMember(L, m.name)
    if mine then
      mine.paid = math.max(mine.paid or 0, m.paid or 0)
    elseif (m.paid or 0) > 0 then
      L.roster[#L.roster + 1] = LL.Util.PlainCopy(m)
    end
  end
  for _, m in ipairs(L.roster) do m.paid = math.max(m.paid or 0, sum[LL.NameKey(m.name)] or 0) end
  return added
end

-- RaidPot's ledgers with our copy of each: { L, old }
function Import.Pairs()
  local out, src = {}, Source()
  for id, old in pairs(src and src.ledgers or {}) do
    local L = type(old) == "table" and FindImported(SourceKey(id, old))
    if L then out[#out + 1] = { L = L, old = old } end
  end
  return out
end

function Import.HasNew()
  local src = Source()
  for id, old in pairs(src and src.ledgers or {}) do
    if type(old) == "table" and not FindImported(SourceKey(id, old)) then return true end
  end
  return false
end

-- RaidPot's payouts our copy doesn't have yet, oldest first
function Import.NewPayouts(L, old)
  local seen, out = {}, {}
  for _, p in ipairs(L.payouts) do seen[PayKey(p)] = true end
  for _, p in ipairs(old.payouts or {}) do if not seen[PayKey(p)] then out[#out + 1] = p end end
  return out
end

-- The raid bank is only set in RaidPot, so its value always wins. True if it changed.
function Import.TakeBank(L, old)
  local a, b = L.bank or {}, old.bank or {}
  if a.pct == b.pct and a.amount == b.amount then return false end
  L.bank = LL.Util.PlainCopy(old.bank)
  LL.Log.Add("import", "raid bank of", L.name, "is now", b.pct or b.amount or "off", b.pct and "%" or "")
  return true
end

function Import.TakePayout(L, p) MergePaid(L, {}, { p }) end

-- Takes over who RaidPot has paid. Runs at login and logout while RaidPot is
-- enabled, so the copies are right once it's switched off.
function Import.SyncPaid()
  LL.Shadow.Mirror() -- compares new payouts before they're taken over
  local src = Source()
  if not src then return end
  for id, old in pairs(src.ledgers) do
    local L = type(old) == "table" and FindImported(SourceKey(id, old))
    if L then
      Import.TakeBank(L, old)
      local n = MergePaid(L, old.roster, old.payouts)
      if n > 0 then LL.Log.Add("import", "took over", n, "RaidPot payouts for", L.name) end
      L.paidSynced, L.payHere = time(), nil
    end
  end
end

-- Copies ledgers that aren't here yet. Returns how many, or nil if RaidPot isn't loaded.
function Import.New()
  local src = Source()
  if not src then return nil end
  local ids, added = {}, 0
  for id, old in pairs(src.ledgers) do
    if type(old) == "table" then ids[#ids + 1] = id end
  end
  table.sort(ids, function(a, b) return (src.ledgers[a].created or 0) < (src.ledgers[b].created or 0) end)
  for _, id in ipairs(ids) do
    local key = SourceKey(id, src.ledgers[id])
    if not FindImported(key) then
      local L = LL.Util.PlainCopy(src.ledgers[id])
      L.id = "L" .. LL.db.nextId
      LL.db.nextId = LL.db.nextId + 1
      L.importedFrom, L.paidSynced = key, time()
      LL.FixLedger(L)
      LL.db.ledgers[L.id] = L
      LL.KeepNameUnique(L)
      if src.current == id and not LL.db.current then LL.db.current = L.id end
      added = added + 1
    end
  end
  LL.Log.Add("import", "copied", added, "of", #ids, "RaidPot ledgers")
  LL.Drops.FileHeldTonight()
  return added
end

-- Brings imported ledgers up to date with RaidPot: items, sales, roster
-- are replaced and payouts joined; loot and +1s are LootLedger's own and stay. Loot sent
-- to the pot here goes back to undecided, since the pot it was in is replaced.
function Import.Update()
  local src = Source()
  if not src then return nil end
  local updated, reopened = 0, 0
  for id, old in pairs(src.ledgers) do
    local L = type(old) == "table" and FindImported(SourceKey(id, old))
    if L then
      local copy = LL.Util.PlainCopy(old)
      local roster, payouts = L.roster, L.payouts
      for _, k in ipairs(POT_FIELDS) do L[k] = copy[k] end
      L.name, L.group, L.raidDate, L.archived = copy.name, copy.group, copy.raidDate, copy.archived
      Import.TakeBank(L, old)
      LL.FixLedger(L)
      LL.KeepNameUnique(L)
      MergePaid(L, roster, payouts)
      L.paidSynced, L.payHere = time(), nil
      for _, d in ipairs(L.drops) do
        if d.status == "pot" then d.status = "open"; reopened = reopened + 1 end
      end
      updated = updated + 1
    end
  end
  LL.Drops.FileHeldTonight()
  LL.Log.Add("import", "updated", updated, "ledgers, reopened", reopened, "drops")
  return updated, reopened
end

-- The first time RaidPot is there to copy from
function Import.Auto()
  if LL.db.importedOnce then return end
  local n = Import.New()
  if not n then return LL.Log.Add("import", "RaidPot isn't enabled, nothing to copy yet") end
  LL.db.importedOnce = true
  if n > 0 then LL.Print(("Copied %d ledger(s) from RaidPot. RaidPot's own data is untouched."):format(n)) end
end

local function UpdateAll()
  local added = Import.New()
  local n, reopened = Import.Update()
  if not n then return LL.Error("RaidPot isn't enabled, so its ledgers can't be read.") end
  LL.Print(("Updated %d ledger(s) from RaidPot, %d of them new."):format(n, added or 0))
  if reopened > 0 then LL.Print(reopened .. " item(s) you had sent to the pot here are undecided again.") end
  LL.Refresh()
end

function Import.Command(rest)
  if not Source() then
    return LL.Error("Enable RaidPot and /reload first: its ledgers can only be read while it's enabled.")
  end
  if strlower(strtrim(rest or "")) == "update" then
    LL.Glass.Confirm("Replace the items, sales and roster of your imported ledgers with RaidPot's current ones?\n\n"
      .. "Loot, +1s and all payouts are kept. Any pot changes you made to those ledgers in LootLedger are lost.", "Replace", UpdateAll)
  else
    LL.Print(("Copied %d new ledger(s) from RaidPot. Use /ll import update to refresh ones you already have."):format(Import.New()))
    LL.Refresh()
  end
end
