-- BiS Tracker: the two lists, and where an item sits on each.
-- Pure Lua (the item lookups are passed in) so it can be tested outside the game.

local ADDON, ns = ...
ns = ns or {}
local Lists = {}
ns.Lists = Lists

Lists.COUNT = 2
Lists.COLORS = { "66ccff", "ff9933" }   -- list 1 blue, list 2 orange
Lists.BOTH = "ffd100"                   -- gold when an item is on both

-- Equip slot -> the slot group a BiS list fills. Rings and trinkets are one
-- group each (you wear two), and every main-hand weapon competes with the others.
local SLOT_OF = {
  INVTYPE_HEAD = "HEAD", INVTYPE_NECK = "NECK", INVTYPE_SHOULDER = "SHOULDER",
  INVTYPE_CLOAK = "BACK", INVTYPE_CHEST = "CHEST", INVTYPE_ROBE = "CHEST",
  INVTYPE_WRIST = "WRIST", INVTYPE_HAND = "HANDS", INVTYPE_WAIST = "WAIST",
  INVTYPE_LEGS = "LEGS", INVTYPE_FEET = "FEET", INVTYPE_FINGER = "FINGER",
  INVTYPE_TRINKET = "TRINKET",
  INVTYPE_WEAPON = "MAINHAND", INVTYPE_2HWEAPON = "MAINHAND", INVTYPE_WEAPONMAINHAND = "MAINHAND",
  INVTYPE_WEAPONOFFHAND = "OFFHAND", INVTYPE_SHIELD = "OFFHAND", INVTYPE_HOLDABLE = "OFFHAND",
  INVTYPE_RANGED = "RANGED", INVTYPE_RANGEDRIGHT = "RANGED", INVTYPE_THROWN = "RANGED",
  INVTYPE_RELIC = "RANGED",
}

-- The journal addon labels loot "Head, Plate" / "One-Hand, Sword" / "Finger".
local SLOT_OF_LABEL = {
  head = "HEAD", neck = "NECK", shoulder = "SHOULDER", shoulders = "SHOULDER", back = "BACK",
  cloak = "BACK", chest = "CHEST", robe = "CHEST", wrist = "WRIST", wrists = "WRIST",
  hands = "HANDS", hand = "HANDS", waist = "WAIST", legs = "LEGS", feet = "FEET",
  finger = "FINGER", ring = "FINGER", trinket = "TRINKET",
  ["one-hand"] = "MAINHAND", ["two-hand"] = "MAINHAND", ["main hand"] = "MAINHAND",
  ["off hand"] = "OFFHAND", ["held in off-hand"] = "OFFHAND", ["held in off hand"] = "OFFHAND",
  shield = "OFFHAND", ranged = "RANGED", thrown = "RANGED", relic = "RANGED", wand = "RANGED",
  libram = "RANGED", idol = "RANGED", totem = "RANGED",
}

Lists.SLOT_ORDER = { "HEAD", "NECK", "SHOULDER", "BACK", "CHEST", "WRIST", "HANDS", "WAIST", "LEGS",
                     "FEET", "FINGER", "TRINKET", "MAINHAND", "OFFHAND", "RANGED", "OTHER" }
Lists.SLOT_NAME = {
  HEAD = "Head", NECK = "Neck", SHOULDER = "Shoulder", BACK = "Back", CHEST = "Chest",
  WRIST = "Wrist", HANDS = "Hands", WAIST = "Waist", LEGS = "Legs", FEET = "Feet",
  FINGER = "Ring", TRINKET = "Trinket", MAINHAND = "Main Hand", OFFHAND = "Off Hand",
  RANGED = "Ranged/Relic", OTHER = "Other",
}

-- Set by the addon: function(itemID) -> equipLoc or nil (item not cached yet).
Lists.equipLocOf = nil
-- Set by the addon: function(itemID) -> journal label ("Head, Plate") or nil.
Lists.labelOf = nil

-- Which slot group an item fills; "OTHER" when we can't tell (yet).
function Lists.SlotOf(itemID)
  local loc = Lists.equipLocOf and Lists.equipLocOf(itemID)
  if loc and SLOT_OF[loc] then return SLOT_OF[loc] end
  local label = Lists.labelOf and Lists.labelOf(itemID)
  if type(label) == "string" then
    local first = label:lower():match("^%s*([^,]+)")
    if first then
      first = first:gsub("%s+$", "")
      if SLOT_OF_LABEL[first] then return SLOT_OF_LABEL[first] end
    end
  end
  return "OTHER"
end

---------------------------------------------------------------------------
-- Import text -> item IDs
---------------------------------------------------------------------------

-- One item per line. Anything with an item ID in it works: an item link,
-- a Wowhead URL (".../item=19019/..."), "Head: 16866", or a bare number.
-- Lines with no number go to resolve(line) -> itemID, which looks for an
-- item *name* in the line, so a gear table copied from a guide page works.
-- Lines starting with # or -- are comments. Duplicates are dropped.
-- Returns ids, and the lines that looked like items but couldn't be matched.
function Lists.Parse(text, resolve)
  local ids, seen, missed = {}, {}, {}
  if type(text) ~= "string" then return ids, missed end
  for line in (text .. "\n"):gmatch("([^\r\n]*)\r?\n") do
    local trimmed = line:match("^%s*(.-)%s*$")
    if trimmed ~= "" and not trimmed:find("^#") and not trimmed:find("^%-%-") then
      -- A bare number only counts at the start ("16866  Lionheart Helm") or
      -- after a label ("Head: 16866"); elsewhere in a copied table row it's
      -- more likely an item level or a stat.
      local id = trimmed:match("|Hitem:(%d+)") or trimmed:match("[?&/]item=(%d+)")
        or trimmed:match("^item:(%d+)") or trimmed:match("^(%d+)%f[%D]")
        or trimmed:match("^[%a%s%-]+:%s*(%d+)%s*$")
      id = tonumber(id)
      if not id and resolve then id = resolve(trimmed) end
      if id and id > 0 then
        if not seen[id] then
          seen[id] = true
          ids[#ids + 1] = id
        end
      elseif trimmed:find("%a%a%a") then
        missed[#missed + 1] = trimmed
      end
    end
  end
  return ids, missed
end

-- Find an item name inside a line of text. `names` = { [lowercased name] = id }.
-- The longest name that appears as whole words wins, so "Lionheart Helm"
-- beats "Helm". Header lines ("Slot  Item  Source") simply match nothing.
function Lists.MatchName(line, names)
  local l = " " .. line:lower():gsub("[%c]", " ") .. " "
  local best, bestLen
  for name, id in pairs(names) do
    if #name >= 4 and (not bestLen or #name > bestLen) then
      local s, e = l:find(name, 1, true)
      if s and not l:sub(s - 1, s - 1):find("[%w']") and not l:sub(e + 1, e + 1):find("[%w']") then
        best, bestLen = id, #name
      end
    end
  end
  return best
end

-- Item IDs -> text the import box shows (one per line, with the name when known).
function Lists.Format(ids, nameOf)
  local out = {}
  for _, id in ipairs(ids or {}) do
    local name = nameOf and nameOf(id)
    out[#out + 1] = name and (id .. "  " .. name) or tostring(id)
  end
  return table.concat(out, "\n")
end

---------------------------------------------------------------------------
-- Lookups
---------------------------------------------------------------------------

-- lists = { { name = "Pre-raid", items = { id, id, ... } }, { ... } }
Lists.data = nil

local index   -- [itemID] = { [listIndex] = position in the list }
function Lists.Invalidate() index = nil end

local function buildIndex()
  index = {}
  for li, l in ipairs(Lists.data or {}) do
    for pos, id in ipairs(l.items or {}) do
      index[id] = index[id] or {}
      if not index[id][li] then index[id][li] = pos end
    end
  end
end

function Lists.Name(li)
  local l = Lists.data and Lists.data[li]
  return (l and l.name and l.name ~= "" and l.name) or ("List " .. li)
end

function Lists.Colored(li, text)
  return "|cff" .. Lists.COLORS[li] .. (text or Lists.Name(li)) .. "|r"
end

-- Items of one list in one slot group, in list order (= priority).
function Lists.InSlot(li, slot)
  local out = {}
  local l = Lists.data and Lists.data[li]
  for _, id in ipairs((l and l.items) or {}) do
    if Lists.SlotOf(id) == slot then out[#out + 1] = id end
  end
  return out
end

-- Is the item on any list? Returns { [li] = true } or nil.
function Lists.On(itemID)
  if not itemID then return nil end
  if not index then buildIndex() end
  return index[itemID]
end

-- Where an item sits on each list:
-- { slot = "HEAD", [li] = { rank = 1, of = 2 } or { rank = nil, others = { ids in that slot } } }
-- Returns nil when it's on neither list.
function Lists.Where(itemID)
  if not Lists.On(itemID) then return nil end
  local slot = Lists.SlotOf(itemID)
  local res = { slot = slot }
  for li = 1, Lists.COUNT do
    local inSlot = Lists.InSlot(li, slot)
    local rank
    for i, id in ipairs(inSlot) do
      if id == itemID then rank = i; break end
    end
    if rank then
      res[li] = { rank = rank, of = #inSlot }
    elseif index[itemID] and index[itemID][li] then
      -- On the list but its slot isn't known yet (item not cached): still say so.
      res[li] = { rank = 1, of = 1 }
    else
      res[li] = { others = inSlot }
    end
  end
  return res
end

-- Color for an item's highlight: gold on both lists, else that list's color.
function Lists.HighlightColor(itemID)
  local on = Lists.On(itemID)
  if not on then return nil end
  local hex
  if on[1] and on[2] then hex = Lists.BOTH
  else
    for li = 1, Lists.COUNT do if on[li] then hex = Lists.COLORS[li] end end
  end
  return tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255
end

-- Short tag naming the lists an item is on: "[1]", "[2]" or "[1+2]", each
-- number in its list's color.
function Lists.Tag(itemID)
  local on = Lists.On(itemID)
  if not on then return "" end
  local parts = {}
  for li = 1, Lists.COUNT do
    if on[li] then parts[#parts + 1] = Lists.Colored(li, tostring(li)) end
  end
  return "[" .. table.concat(parts, "+") .. "]"
end

return Lists
