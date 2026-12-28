-- Shared dungeon and loot data for the addons in this repo.
--
-- The master copy is shared/JournalData.lua. Each addon that uses it carries an
-- identical JournalData.lua, so it still works installed on its own. Edit the
-- master only: scripts/deploy.ps1 copies it into every addon that has one.
--
-- Dungeons and boss loot come from the ForeverDungeonJournal addon, when it's
-- installed. It exposes its namespace as _G.ForeverDungeonJournal_NS, with:
--   DB[dungeon] = { level = "40-47", location = "...", bosses = {
--     { name = "...", loot = { { itemID, name, "Slot, Type", quality }, ... } } } }
--   DUNGEON_SEARCH_ALIASES[dungeon] = { "rfk", "kraul", ... }
-- It's read live (nothing copied), so it stays as current as that addon.
--
--   JournalData.Addon()        the journal's namespace, or nil when not installed
--   JournalData.Norm(name)     "The Dead-mines" -> "deadmines", for comparing names
--   JournalData.BossName(b)    name of a DB boss entry
--   JournalData.Find(name)     any dungeon name or nickname -> the journal's name, or nil
--   JournalData.Wings(name)    every journal dungeon a name covers, sorted:
--                              "Stratholme" -> { "Stratholme: Living", "Stratholme: Undead" };
--                              {} when the journal doesn't know it. Don't change the result.
--   JournalData.EachItem(dungeon, fn)  fn(itemID, bossName, itemName, label, quality)
--                              for all boss loot of a journal dungeon
--
-- Drops seen in the game:
--   JournalData.Instance()     name, "party" / "raid" of the instance you're in, or nil
--   JournalData.ItemID(link)   item ID in a link, or nil
--   JournalData.Quality(id)    quality number, or nil while the client hasn't loaded the item
--   JournalData.IsGood(link)   true for green or better

local _, ns = ...
local JournalData = {}
ns.JournalData = JournalData

---------------------------------------------------------------------------
-- The journal addon
---------------------------------------------------------------------------
function JournalData.Addon()
  local f = _G.ForeverDungeonJournal_NS
  if type(f) == "table" and type(f.DB) == "table" then return f end
  return nil
end
local Addon = JournalData.Addon

-- Same normalising the journal uses for its own LFG button.
function JournalData.Norm(s)
  if type(s) ~= "string" then return "" end
  return (s:lower():gsub("^the ", ""):gsub("[^%w]", ""))
end
local Norm = JournalData.Norm

function JournalData.BossName(boss)
  return boss.name or boss[1] or "?"
end

-- Every journal dungeon `test(normalised name)` accepts, sorted, so an unclear
-- name always gives the same answer (pairs has no fixed order).
local function matching(f, test)
  local out = {}
  for n in pairs(f.DB) do
    if test(Norm(n)) then out[#out + 1] = n end
  end
  table.sort(out)
  return out
end

local found = {}
function JournalData.Find(name)
  local f = Addon()
  if not f or not name or name == "" then return nil end
  if found[name] ~= nil then return found[name] or nil end
  local want = Norm(name)
  local hit = matching(f, function(k) return k == want end)[1]
  if not hit then
    for n, aliases in pairs(f.DUNGEON_SEARCH_ALIASES or {}) do
      for _, a in ipairs(aliases) do
        if Norm(a) == want then hit = n; break end
      end
      if hit then break end
    end
  end
  if not hit then
    -- Names that differ a little ("The Stockade" / "Stormwind Stockades").
    local stem = want:gsub("s$", "")
    if #stem >= 5 then
      hit = matching(f, function(k)
        k = k:gsub("s$", "")
        return k ~= "" and (k:find(stem, 1, true) or stem:find(k, 1, true)) ~= nil
      end)[1]
    end
  end
  found[name] = hit or false
  return hit
end

local wings = {}
function JournalData.Wings(name)
  local f = Addon()
  if not f or not name or name == "" then return {} end
  if wings[name] then return wings[name] end
  local want = Norm(name)
  local out = matching(f, function(k) return k == want end)
  if #out == 0 and #want >= 5 then
    out = matching(f, function(k) return k:find(want, 1, true) ~= nil end)
  end
  if #out == 0 then out[1] = JournalData.Find(name) end
  wings[name] = out
  return out
end

function JournalData.EachItem(dungeon, fn)
  local f = Addon()
  local d = f and f.DB[dungeon]
  if type(d) ~= "table" then return end
  for _, boss in ipairs(d.bosses or {}) do
    if type(boss) == "table" then
      for _, it in ipairs(boss.loot or {}) do
        local id = type(it) == "table" and tonumber(it[1])
        if id then fn(id, JournalData.BossName(boss), it[2], it[3], tonumber(it[4])) end
      end
    end
  end
end

---------------------------------------------------------------------------
-- Drops seen in the game
---------------------------------------------------------------------------
function JournalData.Instance()
  if not (IsInInstance and GetInstanceInfo) then return nil end
  local inside, kind = IsInInstance()
  if not inside or (kind ~= "party" and kind ~= "raid") then return nil end
  return (GetInstanceInfo()), kind
end

function JournalData.ItemID(link)
  return type(link) == "string" and tonumber(link:match("|Hitem:(%d+)")) or nil
end

local getInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
local qualityByID = C_Item and C_Item.GetItemQualityByID
function JournalData.Quality(id)
  if qualityByID then
    local ok, q = pcall(qualityByID, id)
    if ok and type(q) == "number" then return q end
  end
  if getInfo then
    local ok, name, _, q = pcall(getInfo, id)
    if ok and name and type(q) == "number" then return q end
  end
  return nil
end

-- Asks the client first. Links carry it too: Forever writes a number
-- ("|cnIQ4:"), older clients a colour.
local GOOD_COLOURS = { "|cff1eff00", "|cff0070dd", "|cffa335ee", "|cffff8000" }
function JournalData.IsGood(link)
  local id = JournalData.ItemID(link)
  local q = id and JournalData.Quality(id) or type(link) == "string" and tonumber(link:match("|cnIQ(%d+)"))
  if q then return q >= 2 end
  for _, c in ipairs(GOOD_COLOURS) do
    if type(link) == "string" and link:find(c, 1, true) then return true end
  end
  return false
end
