-- LFG Rivals: level ranges, loot and locations from the ForeverDungeonJournal
-- addon, when it's installed (read through JournalData.lua). Without it, level
-- ranges fall back to the client's LFG activity info.
-- A listing can cover several journal dungeons ("Stratholme" is Living and
-- Undead); then all of them count.

local ADDON, ns = ...
local J = {}
ns.Journal = J

local JD = ns.JournalData
local fdj, norm = JD.Addon, JD.Norm

function J.Available() return fdj() ~= nil end

-- Could a listing for `name` be the journal dungeon `jname`? True when the
-- journal doesn't know the listing's dungeon.
function J.Covers(name, jname)
  local wings = JD.Wings(name)
  for _, w in ipairs(wings) do
    if w == jname then return true end
  end
  return #wings == 0
end

-- lo, hi, source ("journal" | "client") for an LFG activity.
local rangeCache = {}
function J.Range(activityID, name)
  local key = activityID or name
  if not key then return nil end
  local c = rangeCache[key]
  if c ~= nil then
    if c then return c[1], c[2], c[3] end
    return nil
  end
  local lo, hi, src
  local f = fdj()
  for _, jname in ipairs(JD.Wings(name)) do
    local a, b = tostring(f.DB[jname].level):match("(%d+)%s*%-%s*(%d+)")
    if a then
      a, b = tonumber(a), tonumber(b)
      lo, hi, src = math.min(lo or a, a), math.max(hi or b, b), "journal"
    end
  end
  if not lo and activityID and C_LFGList and C_LFGList.GetActivityInfoTable then
    local ok, t = pcall(C_LFGList.GetActivityInfoTable, activityID)
    if ok and type(t) == "table" then
      local a = t.minLevelSuggestion or t.minLevel
      local b = t.maxLevelSuggestion or t.maxLevel
      if a and a > 0 and b and b > 0 then lo, hi, src = a, b, "client" end
    end
  end
  rangeCache[key] = lo and { lo, hi, src } or false
  return lo, hi, src
end

-- Every boss's loot for a dungeon: { {id, label}, ... }, plus whether the
-- journal marks the list as incomplete.
function J.Loot(name)
  local wings = JD.Wings(name)
  if #wings == 0 then return nil end
  local out, partial = {}, false
  for _, jname in ipairs(wings) do
    if fdj().DB[jname].fullItemsTBD then partial = true end
    JD.EachItem(jname, function(id, _, _, label) out[#out + 1] = { id = id, label = label } end)
  end
  return out, partial
end

-- Where a zone is relative to a dungeon: "in" (inside it), "near" (the
-- dungeon's zone, from the journal's location text), or nil.
function J.Proximity(zone, dungeonName)
  if not zone or zone == "" or not dungeonName then return nil end
  local z = norm(zone)
  if z == "" then return nil end
  local wings = JD.Wings(dungeonName)
  for _, n in ipairs(#wings > 0 and wings or { dungeonName }) do
    local dn = norm(n)
    if dn ~= "" and (dn:find(z, 1, true) or z:find(dn, 1, true)) then return "in" end
  end
  for _, n in ipairs(wings) do
    local loc = fdj().DB[n].location
    if type(loc) == "string" and norm(loc):find(z, 1, true) then return "near" end
  end
  return nil
end

local AMBIGUOUS = { st = true, ht = true, rl = true, gy = true, arm = true, lib = true, halls = true,
                    dal = true, zul = true, cath = true, downs = true, depths = true, sunken = true }

-- Which dungeon a chat message names, using the journal's nicknames
-- ("LFG rfk heal" -> Razorfen Kraul). Returns the journal name or nil.
function J.DungeonInText(lower)
  local f = fdj()
  if not (f and f.DUNGEON_SEARCH_ALIASES) then return nil end
  local padded = " " .. lower:gsub("[^%w' ]", " ") .. " "
  local best, bestLen
  for n, aliases in pairs(f.DUNGEON_SEARCH_ALIASES) do
    local all = { n:lower() }
    for _, a in ipairs(aliases) do all[#all + 1] = a end
    for _, a in ipairs(all) do
      a = a:lower()
      -- Whole words only, longest match wins. Nicknames that are everyday
      -- chat words ("st", "rl", "arm", "lib", "halls"...) are skipped.
      if not AMBIGUOUS[a] and padded:find(" " .. a .. " ", 1, true) and (not bestLen or #a > bestLen) then
        best, bestLen = n, #a
      end
    end
  end
  return best
end
