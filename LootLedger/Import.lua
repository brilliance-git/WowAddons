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

-- RaidPot numbers its ledgers and never reuses a number, so this names one for good
local function SourceKey(id, old) return "RaidPot:" .. tostring(id) .. ":" .. tostring(old.created or 0) end

local function FindImported(key)
  for _, L in pairs(LL.db.ledgers) do
    if L.importedFrom == key then return L end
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
      L.importedFrom = key
      LL.FixLedger(L)
      LL.db.ledgers[L.id] = L
      if src.current == id and not LL.db.current then LL.db.current = L.id end
      added = added + 1
    end
  end
  LL.Log.Add("import", "copied", added, "of", #ids, "RaidPot ledgers")
  return added
end

-- Brings imported ledgers up to date with RaidPot: items, sales, roster and
-- payouts are replaced; loot and +1s are LootLedger's own and stay. Loot sent
-- to the pot here goes back to undecided, since the pot it was in is replaced.
function Import.Update()
  local src = Source()
  if not src then return nil end
  local updated, reopened = 0, 0
  for id, old in pairs(src.ledgers) do
    local L = type(old) == "table" and FindImported(SourceKey(id, old))
    if L then
      local copy = LL.Util.PlainCopy(old)
      for _, k in ipairs(POT_FIELDS) do L[k] = copy[k] end
      L.name, L.group, L.raidDate, L.archived = copy.name, copy.group, copy.raidDate, copy.archived
      LL.FixLedger(L)
      for _, d in ipairs(L.drops) do
        if d.status == "pot" then d.status = "open"; reopened = reopened + 1 end
      end
      updated = updated + 1
    end
  end
  LL.Log.Add("import", "updated", updated, "ledgers, reopened", reopened, "drops")
  return updated, reopened
end

-- The first time RaidPot is there to copy from
function Import.Auto()
  if LL.db.importedOnce then return end
  local n = Import.New()
  if not n then return end
  LL.db.importedOnce = true
  if n > 0 then LL.Print(("Copied %d ledger(s) from RaidPot. RaidPot's own data is untouched."):format(n)) end
end

StaticPopupDialogs["LOOTLEDGER_IMPORT_UPDATE"] = {
  text = "Replace the items, sales, roster and payouts of your imported ledgers with RaidPot's current ones?\n\nLoot and +1s are kept. Any pot changes you made to those ledgers in LootLedger are lost.",
  button1 = "Replace", button2 = CANCEL,
  timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
  OnAccept = function()
    local added = Import.New()
    local n, reopened = Import.Update()
    if not n then return LL.Error("RaidPot isn't enabled, so its ledgers can't be read.") end
    LL.Print(("Updated %d ledger(s) from RaidPot, %d of them new."):format(n, added or 0))
    if reopened > 0 then LL.Print(reopened .. " item(s) you had sent to the pot here are undecided again.") end
    LL.Refresh()
  end,
}

function Import.Command(rest)
  if not Source() then
    return LL.Error("Enable RaidPot and /reload first: its ledgers can only be read while it's enabled.")
  end
  if strlower(strtrim(rest or "")) == "update" then
    StaticPopup_Show("LOOTLEDGER_IMPORT_UPDATE")
  else
    LL.Print(("Copied %d new ledger(s) from RaidPot. Use /ll import update to refresh ones you already have."):format(Import.New()))
    LL.Refresh()
  end
end
