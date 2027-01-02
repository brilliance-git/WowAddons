-- BiS Tracker: the two lists, and where an item sits on each.
-- Pure Lua (the item lookups are passed in) so it can be tested outside the game.

local ADDON, ns = ...
ns = ns or {}
local Lists = {}
ns.Lists = Lists

Lists.COUNT = 2
Lists.COLORS = { "66ccff", "ff9933" }   -- list 1 blue (Prot); list 2 red for Arms, orange for Fury (Core.SetSpec)
Lists.BOTH = "ffd100"                   -- gold when an item is on both

-- Equip slot -> the slot group a BiS list fills. Rings and trinkets are one
-- group each (you wear two). One-handers are Main Hand unless a list puts
-- them in Off Hand ("Off Hand: 871"); two-handers are their own group.
local SLOT_OF = {
  INVTYPE_HEAD = "HEAD", INVTYPE_NECK = "NECK", INVTYPE_SHOULDER = "SHOULDER",
  INVTYPE_CLOAK = "BACK", INVTYPE_CHEST = "CHEST", INVTYPE_ROBE = "CHEST",
  INVTYPE_WRIST = "WRIST", INVTYPE_HAND = "HANDS", INVTYPE_WAIST = "WAIST",
  INVTYPE_LEGS = "LEGS", INVTYPE_FEET = "FEET", INVTYPE_FINGER = "FINGER",
  INVTYPE_TRINKET = "TRINKET",
  INVTYPE_WEAPON = "MAINHAND", INVTYPE_2HWEAPON = "TWOHAND", INVTYPE_WEAPONMAINHAND = "MAINHAND",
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
  ["one-hand"] = "MAINHAND", ["two-hand"] = "TWOHAND", ["main hand"] = "MAINHAND", mainhand = "MAINHAND",
  ["2h"] = "TWOHAND", twohand = "TWOHAND", ["two hand"] = "TWOHAND", ["1h"] = "MAINHAND",
  ["off hand"] = "OFFHAND", offhand = "OFFHAND", ["off-hand"] = "OFFHAND",
  ["held in off-hand"] = "OFFHAND", ["held in off hand"] = "OFFHAND",
  shield = "OFFHAND", ranged = "RANGED", thrown = "RANGED", relic = "RANGED", wand = "RANGED",
  libram = "RANGED", idol = "RANGED", totem = "RANGED", ["ranged/relic"] = "RANGED", other = "OTHER",
}

Lists.SLOT_ORDER = { "HEAD", "NECK", "SHOULDER", "BACK", "CHEST", "WRIST", "HANDS", "WAIST", "LEGS",
                     "FEET", "FINGER", "TRINKET", "MAINHAND", "TWOHAND", "OFFHAND", "RANGED", "OTHER" }
Lists.SLOT_NAME = {
  HEAD = "Head", NECK = "Neck", SHOULDER = "Shoulder", BACK = "Back", CHEST = "Chest",
  WRIST = "Wrist", HANDS = "Hands", WAIST = "Waist", LEGS = "Legs", FEET = "Feet",
  FINGER = "Ring", TRINKET = "Trinket", MAINHAND = "Main Hand", TWOHAND = "Two-Hand", OFFHAND = "Off Hand",
  RANGED = "Ranged", OTHER = "Other",
}

-- Set by the addon: function(itemID) -> equipLoc or nil (item not cached yet).
Lists.equipLocOf = nil
-- Set by the addon: function(itemID) -> journal label ("Head, Plate") or nil.
Lists.labelOf = nil

-- A slot label ("Off Hand", "ring", "2h") -> slot group, or nil.
function Lists.SlotFromLabel(label)
  if type(label) ~= "string" then return nil end
  return SLOT_OF_LABEL[label:lower():match("^%s*(.-)%s*$")]
end

-- Which slot group an item fills on list li (its override there, if any);
-- "OTHER" when we can't tell (yet).
function Lists.SlotOf(itemID, li)
  local l = li and Lists.data and Lists.data[li]
  if l and l.slots and l.slots[itemID] then return l.slots[itemID] end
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
-- "Off Hand: 871" pins the item to a slot on this list; "; Great" after the
-- item (or a line starting with BiS/Great/Good/Option, as guide tables do)
-- sets its tier label.
-- Lines starting with # or -- are comments. Duplicates are dropped.
-- Returns ids, missed lines, slots { [id] = slot }, tiers { [id] = label }.
local TIER_WORDS = { "Offensive BiS", "Defensive BiS", "BiS", "Great", "Good", "Option" }
function Lists.Parse(text, resolve)
  local ids, seen, missed, slots, tiers = {}, {}, {}, {}, {}
  if type(text) ~= "string" then return ids, missed, slots, tiers end
  for line in (text .. "\n"):gmatch("([^\r\n]*)\r?\n") do
    local trimmed = line:match("^%s*(.-)%s*$")
    if trimmed ~= "" and not trimmed:find("^#") and not trimmed:find("^%-%-") then
      -- A bare number only counts at the start ("16866  Lionheart Helm") or
      -- after a label ("Head: 16866"); elsewhere in a copied table row it's
      -- more likely an item level or a stat.
      local tier = trimmed:match(";%s*([^;]-)%s*$")
      if tier then trimmed = trimmed:gsub("%s*;[^;]*$", "") end
      if not tier then
        for _, w in ipairs(TIER_WORDS) do
          local lw = trimmed:lower()
          if lw:sub(1, #w) == w:lower() and not lw:sub(#w + 1, #w + 1):find("[%w']") then tier = w; break end
        end
      end
      if tier == "" then tier = nil end
      local label, lid = trimmed:match("^([%a%s%-/]+):%s*(%d+)")
      local slot = label and Lists.SlotFromLabel(label)
      local id = trimmed:match("|Hitem:(%d+)") or trimmed:match("[?&/]item=(%d+)")
        or trimmed:match("^item:(%d+)") or trimmed:match("^(%d+)%f[%D]") or lid
      id = tonumber(id)
      if not id and resolve then id = resolve(trimmed) end
      if id and id > 0 then
        if not seen[id] then
          seen[id] = true
          ids[#ids + 1] = id
          slots[id] = slot
          tiers[id] = tier
        end
      elseif trimmed:find("%a%a%a") then
        missed[#missed + 1] = trimmed
      end
    end
  end
  return ids, missed, slots, tiers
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

-- A list -> text the import box shows: "[Slot: ]ID  Name[ ; Tier]" per line.
function Lists.Format(list, nameOf)
  local out = {}
  for _, id in ipairs(list.items or {}) do
    local name = nameOf and nameOf(id)
    local slot = list.slots and list.slots[id]
    local tier = list.tiers and list.tiers[id]
    out[#out + 1] = (slot and (Lists.SLOT_NAME[slot] .. ": ") or "") .. id .. (name and ("  " .. name) or "")
      .. (tier and ("  ; " .. tier) or "")
  end
  return table.concat(out, "\n")
end

---------------------------------------------------------------------------
-- Lookups
---------------------------------------------------------------------------

-- lists = { { name = "Pre-raid", items = { id, id, ... } }, { ... } }
Lists.data = nil

local index   -- [itemID] = { [listIndex] = position in the list }
local outgrownCache = {}   -- ["li:id"] = better owned item id, or false
local whereCache = {}      -- [itemID] = Lists.Where result (false = not on a list)
function Lists.Invalidate() index = nil; wipe(outgrownCache); wipe(whereCache) end
-- Call when bags/gear change: who owns what affects Outgrown().
local ownedCache          -- { itemID, ... } you own (equipped and bags), see ownedFn
function Lists.InvalidateOwned() wipe(outgrownCache); ownedCache = nil end
-- Owned gear list, built once per refresh.
local function owned()
  if not ownedCache then ownedCache = Lists.ownedFn() or {} end
  return ownedCache
end

-- Set by the addon: function() -> { itemID, ... } of gear you own (equipped
-- and in bags), and function(itemID) -> item level or nil (not cached yet).
-- Used to count gear that isn't on a list (see Lists.Outgrown).
Lists.ownedFn = function() return {} end
Lists.nameOf = nil   -- function(itemID) -> name, when the game has it
Lists.levelOf = function() return nil end
Lists.qualityOf = function() return nil end

-- Set by the addon: function(itemID) -> true if you own it (equipped, bags, bank).
Lists.haveFn = function() return false end
-- Set by the addon from the /bis filter setting.
Lists.filterEnabled = true

-- Tier 0 (Valor) upgrades into Tier 0.5 (Heroism) through the 0.5 quest
-- chain, so owning a Valor piece puts that slot's Heroism pieces within reach
-- without a drop. Valor item ID -> slot group.
Lists.VALOR = {
  [16731] = "HEAD", [16733] = "SHOULDER", [16730] = "CHEST", [16735] = "WRIST",
  [16737] = "HANDS", [16736] = "WAIST", [16732] = "LEGS", [16734] = "FEET",
}
-- Heroism pieces on the guide lists (every variant: tank and damage).
Lists.HEROISM = {
  [226869] = true, [226860] = true, [226867] = true, [226862] = true, [226872] = true,
  [226865] = true, [226870] = true, [226861] = true, [226866] = true, [226868] = true,
  [226859] = true, [226871] = true, [226857] = true, [226858] = true, [226863] = true, [226864] = true,
}

-- A Heroism piece you don't own but can reach by upgrading a Valor piece you
-- do own: returns that Valor item's ID, else nil.
function Lists.ValorFor(itemID)
  if not Lists.HEROISM[itemID] or Lists.haveFn(itemID) then return nil end
  local slot = Lists.SlotOf(itemID)
  for vid, vslot in pairs(Lists.VALOR) do
    if vslot == slot and Lists.haveFn(vid) then return vid end
  end
  -- Also by name, in case this client numbers the Valor set differently.
  for _, x in ipairs(owned()) do
    local n = Lists.nameOf and Lists.nameOf(x)
    if type(n) == "string" and n:find(" of Valor$") and Lists.SlotOf(x) == slot then return x end
  end
  return nil
end

-- Owned, or as good as: a Heroism piece your Valor piece upgrades into.
local function secured(id) return Lists.haveFn(id) or Lists.ValorFor(id) ~= nil end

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
    if Lists.SlotOf(id, li) == slot then out[#out + 1] = id end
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
-- { slot = "HEAD", [li] = { slot, rank = 1, of = 2, tier = "BiS" }
--                       or { slot, others = { ids that list wants in that slot } } }
-- Returns nil when it's on neither list.
function Lists.Where(itemID)
  if not itemID then return nil end
  local c = whereCache[itemID]
  if c ~= nil then return c or nil end
  local res = Lists.WhereUncached(itemID)
  whereCache[itemID] = res or false
  return res
end

function Lists.WhereUncached(itemID)
  local on = Lists.On(itemID)
  if not on then return nil end
  local slot = Lists.SlotOf(itemID)
  for li = 1, Lists.COUNT do
    if on[li] then slot = Lists.SlotOf(itemID, li); break end
  end
  local res = { slot = slot }
  for li = 1, Lists.COUNT do
    local mySlot = on[li] and Lists.SlotOf(itemID, li) or slot
    local inSlot = Lists.InSlot(li, mySlot)
    local rank
    for i, id in ipairs(inSlot) do
      if id == itemID then rank = i; break end
    end
    local tier = Lists.data[li].tiers and Lists.data[li].tiers[itemID]
    if rank then
      res[li] = { slot = mySlot, rank = rank, of = #inSlot, tier = tier }
    elseif on[li] then
      -- On the list but its slot isn't known yet (item not cached): still say so.
      res[li] = { slot = mySlot, rank = 1, of = 1, tier = tier }
    else
      res[li] = { slot = mySlot, others = inSlot }
    end
  end
  return res
end

-- How an item ranks, for display: the guide's tier when the list has one
-- ("Great"), else "BiS" / "alt #2", or "pick 2 of 3" for rings and trinkets.
function Lists.RankText(r)
  if not (r and r.rank) then return nil end
  local pos = r.of > 1 and (" (" .. r.rank .. " of " .. r.of .. ")") or ""
  if r.tier then return r.tier .. pos end
  if r.of <= 1 then return "BiS" end
  if r.slot == "FINGER" or r.slot == "TRINKET" then return "pick " .. r.rank .. " of " .. r.of end
  return r.rank == 1 and ("BiS" .. pos) or ("alt #" .. (r.rank - 1) .. pos)
end

---------------------------------------------------------------------------
-- What you still need
---------------------------------------------------------------------------

local WORN_TWO = { FINGER = true, TRINKET = true }

-- Does owned item x fill the same slot as list item id on list li? Shields
-- and weapons both sit in the off hand but don't replace each other; a
-- one-hander you own can fill either hand.
local function sameSlot(li, x, id, slot)
  local xs = Lists.SlotOf(x, li)
  local xloc = Lists.equipLocOf and Lists.equipLocOf(x)
  if slot == "OFFHAND" then
    if xs ~= "OFFHAND" and xloc ~= "INVTYPE_WEAPON" then return false end
    local iloc = Lists.equipLocOf and Lists.equipLocOf(id)
    return (xloc == "INVTYPE_SHIELD") == (iloc == "INVTYPE_SHIELD")
  end
  return xs == slot
end

-- Is owned item x clearly better than list item id, going by item level and
-- quality? Quality matters: a blue with a higher item level (Helm of Valor)
-- isn't better than an epic (Lionheart Helm).
local function beats(x, id)
  local xl, xq, l, q = Lists.levelOf(x), Lists.qualityOf(x), Lists.levelOf(id), Lists.qualityOf(id)
  return (xl and xq and l and q and xl > l and xq >= q) and true or false
end

local function isValor(x)
  return Lists.VALOR[x] or (Lists.nameOf and (Lists.nameOf(x) or ""):find(" of Valor$"))
end

-- Owned gear that isn't on list li but is likely better than the item at
-- `rank` in `inSlot`. The list doesn't rank it, so item level stands in, and
-- that's only a rough guide: lists often put a lower item level first. So it
-- never outranks a BiS pick (the top two for rings and trinkets), and it has
-- to beat everything ranked below the item too. That way the list's order
-- holds: an item is never outgrown while one ranked below it isn't.
-- A Valor piece never hides Heroism, or anything ranked above it: it upgrades
-- into Heroism.
local function betterOffList(li, r, inSlot, worn, out)
  if r.rank <= worn or r.tier == "BiS" then return end
  if not index then buildIndex() end
  local id = inSlot[r.rank]
  for _, x in ipairs(owned()) do
    if not (index[x] and index[x][li]) and sameSlot(li, x, id, r.slot) and beats(x, id) then
      local better = true
      for i = r.rank, #inSlot do
        local y = inSlot[i]
        -- Skip what x can't replace (a shield for a weapon) and what the game
        -- hasn't loaded yet.
        if sameSlot(li, x, y, r.slot) and Lists.levelOf(y) and Lists.qualityOf(y)
          and (not beats(x, y) or (Lists.HEROISM[y] and isValor(x))) then
          better = false
          break
        end
      end
      if better then out[#out + 1] = x end
    end
  end
end

-- Have you outgrown this item on list li? True when you don't own it but own
-- something ranked higher for the same slot on that list (two higher for
-- rings and trinkets, since you wear two). Items the guide marks plain "BiS"
-- count as equal, so owning either co-BiS pick covers the other.
-- Gear you own that isn't on the list can count too, by item level, but never
-- against a BiS pick (see betterOffList).
-- A Heroism piece you can reach from your Valor piece counts as owned here
-- (Lists.ValorFor), so drops ranked below it drop out too.
-- Returns the better item you own (or will upgrade into), or false.
-- Always false with the filter off.
function Lists.Outgrown(li, itemID)
  if not Lists.filterEnabled then return false end
  local key = li .. ":" .. itemID
  local c = outgrownCache[key]
  if c ~= nil then return c end
  local result = false
  local w = Lists.Where(itemID)
  local r = w and w[li]
  if r and r.rank and not Lists.haveFn(itemID) then
    local tiers = Lists.data[li].tiers or {}
    local worn = WORN_TWO[r.slot] and 2 or 1
    local count = 0
    local inSlot = Lists.InSlot(li, r.slot)
    for i, x in ipairs(inSlot) do
      if x ~= itemID and secured(x) and (i < r.rank or (tiers[x] == "BiS" and r.tier == "BiS")) then
        count = count + 1
        if count == 1 then result = x end
      end
    end
    if count < worn then
      local off = {}
      betterOffList(li, r, inSlot, worn, off)
      for _, x in ipairs(off) do
        count = count + 1
        if not result then result = x end
        if count >= worn then break end
      end
    end
    if count < worn then result = false end
  end
  outgrownCache[key] = result
  return result
end

-- Still worth getting for list li: on it, not owned, not outgrown.
function Lists.Needed(li, itemID)
  local w = Lists.Where(itemID)
  return (w and w[li] and w[li].rank and not Lists.haveFn(itemID) and not Lists.Outgrown(li, itemID)) and true or false
end

-- Still worth getting for at least one list.
function Lists.NeededAny(itemID)
  for li = 1, Lists.COUNT do
    if Lists.Needed(li, itemID) then return true end
  end
  return false
end

-- You own it and it's the top pick (BiS) of its slot on some list: dungeon
-- views keep showing it (dimmed, "have") so a boss's best drop isn't missing.
function Lists.OwnedBiS(itemID)
  if not Lists.haveFn(itemID) then return false end
  for li = 1, Lists.COUNT do
    if Lists.IsBiS(li, itemID) then return true end
  end
  return false
end

-- Shown in dungeon views: still needed for some list, or your owned BiS.
function Lists.ShownInDungeons(itemID)
  return Lists.NeededAny(itemID) or Lists.OwnedBiS(itemID)
end

-- Should the item show at all: you own it, or still need it for some list.
-- (False only for items you've outgrown on every list they're on.)
function Lists.Relevant(itemID)
  if not Lists.On(itemID) then return false end
  return Lists.haveFn(itemID) or Lists.NeededAny(itemID)
end

-- How much an item matters for planning: 3 if it's a BiS pick you still need
-- on some list, 2 if it's a #2 pick, 1 otherwise, 0 if not needed at all.
function Lists.Weight(itemID)
  local w, best = Lists.Where(itemID), 0
  if not w then return 0 end
  for li = 1, Lists.COUNT do
    if Lists.Needed(li, itemID) then
      local s = Lists.ShortRank(w[li])
      local v = (s == "BiS" and 3) or (s == "2" and 2) or 1
      if v > best then best = v end
    end
  end
  return best
end

-- Color for an item's highlight: gold on both lists, else that list's color.
-- Lists you've outgrown the item on don't count.
function Lists.HighlightColor(itemID)
  local on = Lists.On(itemID)
  if not on then return nil end
  local live = {}
  for li = 1, Lists.COUNT do
    if on[li] and not Lists.Outgrown(li, itemID) then live[#live + 1] = li end
  end
  if #live == 0 then return nil end
  local hex = #live > 1 and Lists.BOTH or Lists.COLORS[live[1]]
  return tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255
end

-- The item's ranking on one list, short: "BiS" for the top pick (and for
-- items the guide marks plain "BiS", e.g. two co-BiS bracers), otherwise its
-- position among that list's items for the slot: "2", "3", "4"...
-- nil when not on that list.
function Lists.ShortRank(r)
  if not (r and r.rank) then return nil end
  if r.rank == 1 or r.tier == "BiS" then return "BiS" end
  return tostring(r.rank)
end

-- Is this item a BiS pick on list li (top of its slot, or marked BiS)?
function Lists.IsBiS(li, itemID)
  local w = Lists.Where(itemID)
  return w and Lists.ShortRank(w[li]) == "BiS" or false
end

-- Tag with the item's ranking on each list, in list order and each list's
-- color, split by a pipe: "[BiS | 3]", "[2 | -]", "[- | 7]".
-- ("||" is a literal pipe in WoW text; a single | starts an escape code.)
function Lists.Tag(itemID)
  local w = Lists.Where(itemID)
  if not w then return "" end
  local parts = {}
  for li = 1, Lists.COUNT do
    local s = Lists.ShortRank(w[li])
    if s and Lists.Outgrown(li, itemID) then
      parts[#parts + 1] = "|cff666666" .. s .. "|r"   -- you have better for this list
    else
      parts[#parts + 1] = s and Lists.Colored(li, s) or "|cff666666-|r"
    end
  end
  return "|cff888888[|r" .. table.concat(parts, " |cff888888|||r ") .. "|cff888888]|r"
end

-- "[Prot | Arms]" in the list colors: explains the tags.
function Lists.Legend()
  local parts = {}
  for li = 1, Lists.COUNT do parts[#parts + 1] = Lists.Colored(li) end
  return "|cff888888[|r" .. table.concat(parts, " |cff888888|||r ") .. "|cff888888]|r"
end

return Lists
