-- BiS Tracker: settings, events, slash commands, loot alerts.

local ADDON, ns = ...
local CreateFrame = ns.Log.CreateFrame   -- scripts on our frames log their errors
local C_Timer = ns.Log.Timer
local Lists, Sources = ns.Lists, ns.Sources
local Core = {}
ns.Core = Core

local DEFAULTS = {
  lists = nil,          -- { { name, items = { itemID, ... } }, { ... } }, see Lists.lua
  drops = {},           -- [dungeon] = { [itemID] = boss name or "" }, see Sources.lua
  alerts = true,        -- chat line + on-screen text when a list item drops
  filter = true,        -- hide items you've outgrown (own something ranked higher)
  showHidden = false,   -- BiS / Compare tabs: show outgrown items anyway (dimmed)
  classicLook = false,  -- Blizzard frame art instead of the glass look (needs /reload)
  glassAlpha = 80,      -- glass opacity, percent
  dungeonMode = "all",  -- Dungeons tab and /bis where: "dungeons", "raids" or "all"
  raids = {},           -- [normalised name] = true for instances the game called a raid
  raidOverride = {},    -- [normalised name] = true/false, from /bis raid
  panel = true,         -- show the dungeon panel inside dungeons
  raidFocus = true,     -- in raids the panel shows only the boss you're fighting
  panelPos = nil,       -- { point, x, y }
  windowPos = nil,
  tab = "compare",      -- main window tab: "compare" or "dungeons"
  view = 1,             -- Compare sub-tab: 1 = list 1 (Prot), 2 = list 2 (Arms or Fury)
  collapsed = {},       -- Dungeons tab: [dungeon name] = true when folded
  specLists = {},       -- the built-in lists by name ("Fury", "Arms pre-raid"), with your edits, see Core.SetSpec
  owned = {},           -- [itemID] = "worn" | "bags" | "bank": gear you have, see Core.ScanOwned
  ilvl = {},            -- [itemID] = item level, remembered once the game knows it
  spec = nil,           -- which of them is list 2 now
  spec1 = nil,          -- and list 1 ("Prot" or "Prot pre-raid"); nil when it's a list of your own
  stage = "raid",       -- "raid" or "prebis" (gear from before raids), see Core.SetStage
}

-- List 2 colour per spec: Fury orange, Arms red.
local SPEC_COLOR = { Fury = "ff9933", Arms = "ff5a5a" }

local function print(msg)
  DEFAULT_CHAT_FRAME:AddMessage("|cffffd100BiS Tracker|r: " .. msg)
end
Core.print = print

-- This client hands addons "secret" values for some unit data (always for
-- the unit token a tooltip reports, often for names and health in combat).
-- Passing, testing or comparing one is an error, so treat them as unknown.
Core.Plain = ns.Util.Plain

-- name, isDead, isPlayer for a unit token we spell ourselves ("target",
-- "mouseover"); nil when the unit isn't there or its data is secret.
function Core.UnitInfo(unit)
  local ok, name, dead, player = pcall(function()
    if not Core.Plain(UnitExists(unit)) then return nil end
    return Core.Plain(UnitName(unit)), Core.Plain(UnitIsDead(unit)), Core.Plain(UnitIsPlayer(unit))
  end)
  if not ok then return nil end
  return name, dead, player
end

local getInstant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
local getInfo    = (C_Item and C_Item.GetItemInfo) or GetItemInfo

-- Name, link, quality, icon for an item; asks the server for it when it
-- isn't cached yet (GET_ITEM_INFO_RECEIVED refreshes the UI when it arrives).
function Core.Item(id)
  local name, link, quality, _, _, _, _, _, _, icon = getInfo(id)
  if not name then
    if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
    local label = Sources.Label(id)
    local instIcon
    if getInstant then
      local ok, _, _, _, _, ic = pcall(getInstant, id)
      if ok then instIcon = ic end
    end
    return "item " .. id .. (label and (" (" .. label .. ")") or ""), nil, 1, instIcon
  end
  return name, link, quality, icon
end

-- " (have)" after an item you own, or a note when your Valor piece upgrades
-- into it through the Tier 0.5 quest chain; "" otherwise.
function Core.HaveSuffix(id)
  if Core.Have(id) then return " |cff40ff40(have)|r" end
  if Lists.ValorFor(id) then return " |cff40c0ff(upgrade your Valor: T0.5 quests)|r" end
  return ""
end

-- Item name in its quality color.
function Core.ColoredName(id)
  local name, link, quality = Core.Item(id)
  local color = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality or 1]
  if color and color.hex then return color.hex .. name .. "|r" end
  return name
end

-- Do I have it (equipped, bags or bank)?
-- Our own record (Core.ScanOwned) first: this client moved GetItemCount /
-- IsEquippedItem under C_Item, and the old globals silently said "no".
function Core.Have(id)
  if not id then return false end
  local isEquipped = (C_Item and C_Item.IsEquippedItem) or IsEquippedItem
  local itemCount = (C_Item and C_Item.GetItemCount) or GetItemCount
  local o = BisTrackerDB and BisTrackerDB.owned
  if o and o[id] then return true end
  if isEquipped then
    local ok, v = pcall(isEquipped, id)
    if ok and Core.Plain(v) then return true end
  end
  if itemCount then
    local ok, n = pcall(itemCount, id, true)
    n = ok and Core.Plain(n)
    if type(n) == "number" and n > 0 then return true end
  end
  return false
end

-- Lists.lua needs to know item slots; feed it from the client.
Lists.equipLocOf = function(id)
  if not getInstant then return nil end
  local ok, _, _, _, equipLoc = pcall(getInstant, id)
  if ok and equipLoc and equipLoc ~= "" then return equipLoc end
  return nil
end
Lists.labelOf = function(id) return Sources.Label(id) end
Lists.haveFn = Core.Have

---------------------------------------------------------------------------
-- What you own. Scanned from your gear and bags (and the bank while it's
-- open) and saved in BisTrackerDB.owned, so bank items still count after
-- you close it and every filter works from one record. /bis owned shows it.
---------------------------------------------------------------------------

local getBagSlots = (C_Container and C_Container.GetContainerNumSlots) or GetContainerNumSlots
local getBagItem = (C_Container and C_Container.GetContainerItemID) or GetContainerItemID
local detailedLevel = (C_Item and C_Item.GetDetailedItemLevelInfo) or GetDetailedItemLevelInfo
local BAGS = { 0, 1, 2, 3, 4 }
local BANK = { -1, 5, 6, 7, 8, 9, 10, 11 }

-- Item level, remembered in BisTrackerDB.ilvl once the game has it. Asks
-- the server for items it doesn't have yet (GET_ITEM_INFO_RECEIVED then
-- refreshes, and the filter picks them up).
Lists.levelOf = function(id)
  local cache = BisTrackerDB and BisTrackerDB.ilvl
  if cache and cache[id] then return cache[id] end
  local lvl
  if detailedLevel then
    local ok, l = pcall(detailedLevel, id)
    if ok and type(l) == "number" and l > 0 then lvl = l end
  end
  if not lvl then
    local ok, name, _, _, l = pcall(getInfo, id)
    if ok and name and type(l) == "number" and l > 0 then lvl = l end
  end
  if lvl then
    if cache then cache[id] = lvl end
    return lvl
  end
  if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
  return nil
end

local function scanBags(bags, add)
  if not (getBagSlots and getBagItem) then return end
  for _, bag in ipairs(bags) do
    local ok, n = pcall(getBagSlots, bag)
    for i = 1, (ok and type(n) == "number" and n or 0) do
      local ok2, id = pcall(getBagItem, bag, i)
      if ok2 and type(id) == "number" and Lists.equipLocOf(id) then add(id) end
    end
  end
end

-- Rescan gear and bags (and the bank when withBank). Logs what changed.
function Core.ScanOwned(withBank)
  local db = BisTrackerDB
  if not db then return end
  db.owned = db.owned or {}
  local now = {}
  local function add(where) return function(id) now[id] = now[id] or where end end
  if GetInventoryItemID then
    for slot = 1, 19 do
      local ok, id = pcall(GetInventoryItemID, "player", slot)
      if ok and type(id) == "number" then add("worn")(id) end
    end
  end
  scanBags(BAGS, add("bags"))
  if withBank then scanBags(BANK, add("bank")) end
  local added, removed = {}, {}
  for id, where in pairs(now) do
    if not db.owned[id] then added[#added + 1] = id end
    db.owned[id] = where
  end
  for id, where in pairs(db.owned) do
    -- Bank items you can't see right now stay remembered.
    if not now[id] and (withBank or where ~= "bank") then db.owned[id] = nil; removed[#removed + 1] = id end
  end
  if #added + #removed > 0 then
    local function names(t)
      local out = {}
      for _, id in ipairs(t) do out[#out + 1] = (Core.Item(id)) .. " (" .. (Lists.levelOf(id) or "?") .. ")" end
      return table.concat(out, ", ")
    end
    if #added > 0 then ns.Log.Add("owned", "+", names(added)) end
    if #removed > 0 then ns.Log.Add("owned", "-", names(removed)) end
    Lists.InvalidateOwned()
  end
end

Lists.ownedFn = function()
  local out = {}
  for id in pairs((BisTrackerDB and BisTrackerDB.owned) or {}) do out[#out + 1] = id end
  return out
end
Lists.nameOf = function(id) return (getInfo(id)) end
Lists.qualityOf = ns.JournalData.Quality

-- /bis owned: what the addon thinks you have, per slot, and what it hides.
function Core.ShowOwned()
  Core.ScanOwned(false)
  local bySlot = {}
  for id, where in pairs(BisTrackerDB.owned or {}) do
    local slot = Lists.SlotOf(id)
    bySlot[slot] = bySlot[slot] or {}
    table.insert(bySlot[slot], { id = id, where = where })
  end
  print("what I count as yours (worn, bags, bank as last seen):")
  for _, slot in ipairs(Lists.SLOT_ORDER) do
    local have = bySlot[slot]
    if have and slot ~= "OTHER" then
      local parts = {}
      for _, h in ipairs(have) do
        parts[#parts + 1] = Core.ColoredName(h.id) .. " |cff888888" .. (Lists.levelOf(h.id) or "?")
          .. (h.where ~= "worn" and (" " .. h.where) or "") .. "|r"
      end
      local hidden = {}
      for li = 1, Lists.COUNT do
        local n = 0
        for _, id in ipairs(Lists.InSlot(li, slot)) do if Lists.Outgrown(li, id) then n = n + 1 end end
        hidden[li] = Lists.Colored(li, tostring(n))
      end
      DEFAULT_CHAT_FRAME:AddMessage("  |cffffd100" .. (Lists.SLOT_NAME[slot] or slot) .. "|r: " .. table.concat(parts, ", ")
        .. "  |cff888888hides|r " .. table.concat(hidden, " | "))
    end
  end
  local unknown = 0
  for li = 1, Lists.COUNT do
    for _, id in ipairs(Lists.data[li].items) do if not Lists.levelOf(id) then unknown = unknown + 1 end end
  end
  if unknown > 0 then
    print("|cff888888" .. unknown .. " list items have no item level from the game yet (asked for them; they'll count once it answers).|r")
  end
end

local dirty = false
local bankOpen = false
function Core.Refresh()
  Lists.InvalidateOwned()   -- bags/gear may have changed what you've outgrown
  if dirty then return end
  dirty = true
  C_Timer.After(0.2, function()
    dirty = false
    if ns.UI then ns.UI.Refresh() end
    if ns.Dungeon then ns.Dungeon.Refresh() end
    if ns.Highlight then ns.Highlight.Refresh() end
    if ns.Options then ns.Options.Refresh() end
  end)
end

-- Replace a list's items (and name, slot overrides, tier labels). target: the
-- list itself, when list li may have been switched since. Returns false, with
-- nothing changed, when the name is another built-in list's.
function Core.SetList(li, name, ids, slots, tiers, target)
  local db = BisTrackerDB
  local l = db.lists[li]
  if target and target ~= l then
    -- Switched away: still saved under its name. Replaced meanwhile (restore,
    -- reset): the list that took its name.
    local live
    for _, x in pairs(db.specLists or {}) do if x == target then live = x end end
    l = live or (db.specLists and db.specLists[target.name]) or l
  end
  if name and name ~= "" and name ~= l.name then
    if Core.NameTaken(l, li, name) then
      print("|cffff8040not saved:|r " .. name .. " is the name of another built-in list. Pick another name and save again.")
      return false
    end
    Core.KeepCopy(l, li, name)
    l.name = name
  end
  Core.OwnList(l)
  l.items = ids
  l.slots = slots or {}
  l.tiers = tiers or {}
  Lists.Invalidate()
  Sources.Invalidate()
  Core.Refresh()
  return true
end

function Core.AddItem(li, id)
  local l = BisTrackerDB.lists[li]
  for _, x in ipairs(l.items) do if x == id then return false end end
  l.items[#l.items + 1] = id
  Lists.Invalidate()
  Core.Refresh()
  return true
end

function Core.RemoveItem(li, id)
  local l = BisTrackerDB.lists[li]
  for i, x in ipairs(l.items) do
    if x == id then
      table.remove(l.items, i)
      if l.slots then l.slots[id] = nil end
      if l.tiers then l.tiers[id] = nil end
      Lists.Invalidate()
      Core.Refresh()
      return true
    end
  end
  return false
end

-- Move an item up (-1) or down (+1) among the items of the same slot.
function Core.MoveItem(li, id, dir)
  local items = BisTrackerDB.lists[li].items
  local slot = Lists.SlotOf(id, li)
  local pos
  for i, x in ipairs(items) do if x == id then pos = i end end
  if not pos then return end
  local j = pos + dir
  while items[j] and Lists.SlotOf(items[j], li) ~= slot do j = j + dir end
  if not items[j] then return end
  items[pos], items[j] = items[j], items[pos]
  Lists.Invalidate()
  Core.Refresh()
end

---------------------------------------------------------------------------
-- Loot alerts
---------------------------------------------------------------------------

local alerted = {}   -- [link .. who] = time, so one drop isn't announced 3 times

local function alert(key, msg)
  if not BisTrackerDB.alerts then ns.Log.Add("alert", "(alerts off)", msg); return end
  local now = GetTime()
  if alerted[key] and now - alerted[key] < 60 then return end
  alerted[key] = now
  print(msg)
  ns.Log.Add("alert", msg)
  if UIErrorsFrame then UIErrorsFrame:AddMessage(msg, 1, 0.82, 0) end
end

local function where(id)
  local w = Lists.Where(id)
  if not w then return "" end
  local parts = {}
  for li = 1, Lists.COUNT do
    local r = w[li]
    if r and r.rank then
      parts[#parts + 1] = Lists.Colored(li) .. " " .. Lists.SLOT_NAME[r.slot] .. " " .. Lists.RankText(r)
    end
  end
  return table.concat(parts, ", ")
end
Core.WhereText = where

local function onLootOpened()
  if not (GetNumLootItems and GetLootSlotLink) then return end
  -- The corpse you're looting is normally your (dead) target.
  local name, dead = Core.UnitInfo("target")
  local source = (dead and name) or ""
  ns.Log.Add("loot", "window opened, items", GetNumLootItems(), "source", source ~= "" and source or "(unknown)",
    "in", Sources.CurrentInstance() or "(not in a dungeon)")
  if source ~= "" then ns.Dungeon.Killed(source) end   -- looting a boss means it's dead
  for i = 1, GetNumLootItems() do
    local ok, link = pcall(GetLootSlotLink, i)
    if ok and link then
      Sources.Record(link, source)
      local id = tonumber(link:match("|Hitem:(%d+)"))
      if id and Lists.NeededAny(id) then
        alert(link .. "loot", "BiS drop! " .. link .. " - " .. where(id))
      end
    end
  end
  if ns.Highlight then ns.Highlight.Loot() end
  Core.Refresh()   -- newly learned drops show up in the dungeon panel and boss tooltips
end

local function onLootChat(text)
  text = Core.Plain(text)   -- the game can hide chat from addons in combat
  if type(text) ~= "string" then return end
  -- Any item link, whatever colour prefix the client gives it.
  for link in text:gmatch("|Hitem:.-|h.-|h") do
    local id = tonumber(link:match("|Hitem:(%d+)"))
    if id and Lists.On(id) and (Lists.NeededAny(id) or text:find("^You ")) then
      local mine = text:find("^You ") ~= nil
      if mine then
        alert(link .. "me", "|cff40ff40Got it!|r " .. link .. " - " .. where(id))
        Core.Refresh()
      else
        local who = text:match("^(%S+) receives?") or "Someone"
        alert(link .. who, who .. " got " .. link .. " (" .. where(id) .. ")")
      end
    end
  end
end

local function onRoll(rollID)
  if not GetLootRollItemLink then return end
  local link = GetLootRollItemLink(rollID)
  ns.Log.Add("roll", "roll started", rollID, link)
  local id = link and tonumber(link:match("|Hitem:(%d+)"))
  if id and Lists.NeededAny(id) then
    alert(link .. "roll", "|cffff4040Roll on this!|r " .. link .. " is BiS - " .. where(id))
  end
  if ns.Highlight then C_Timer.After(0.1, ns.Highlight.Rolls) end
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------

-- Built-in choices for a list slot: { { name, text }, ... } or nil.
local function seedChoices(seed, li)
  local idx = seed and seed.choices and seed.choices[li]
  if not idx then return nil end
  local out = {}
  for _, i in ipairs(idx) do if seed[i] then out[#out + 1] = seed[i] end end
  return out
end

-- Drop Seed.EXCLUDE items (PvP and battleground rep gear) from a list.
local function withoutExcluded(l)
  local ex = ns.Seed and ns.Seed.EXCLUDE or {}
  local keep, removed = {}, 0
  for _, id in ipairs(l.items or {}) do
    if ex[id] then removed = removed + 1 else keep[#keep + 1] = id end
  end
  l.items = keep
  return removed
end

local function parsed(s)
  local ids, _, slots, tiers = Lists.Parse(s.text)
  local l = { name = s.name, items = ids, slots = slots, tiers = tiers, seedVersion = s.version }
  withoutExcluded(l)
  return l
end

-- The built-in list with this name among list li's choices, or nil.
local function seedByName(name, li)
  local _, class = UnitClass("player")
  for _, s in ipairs(seedChoices(ns.Seed and ns.Seed[class], li) or {}) do
    if s.name == name then return s end
  end
  return nil
end

-- List l was saved from the import window. If it's a list 1 with a name of
-- its own, it's now your own list, which the order switch leaves alone.
function Core.OwnList(l)
  local db = BisTrackerDB
  if seedByName(l.name, 1) then return end
  local key = l == db.lists[1] and db.spec1 or nil
  for k, x in pairs(db.specLists) do
    if x == l and seedByName(k, 1) then key = k end   -- also when you switched the order meanwhile
  end
  if not key then return end
  if l ~= db.lists[1] then
    if db.spec1 then db.specLists[db.spec1] = db.lists[1] end
    db.lists[1] = l
  end
  db.specLists[key] = nil   -- the built-in list loads fresh if you go back to it
  db.spec1 = nil
end

-- Where the saved variables keep which built-in list each list is now.
local SEED_KEY = { "spec1", "spec" }

-- Whether `name` belongs to a built-in list other than l (in place li): the two
-- would be taken for each other. Your own list 1 may take a name of list 1's.
function Core.NameTaken(l, li, name)
  local db = BisTrackerDB
  if seedByName(name, 3 - li) then return true end
  if not seedByName(name, li) then return false end
  local key = l == db.lists[li] and db[SEED_KEY[li]] or nil
  for k, x in pairs(db.specLists or {}) do
    if not key and x == l and seedByName(k, li) then key = k end
  end
  if key then return key ~= name end
  -- No free place to keep the copy saved under that name (see KeepCopy).
  local x = (db.specLists or {})[name]
  return x ~= nil and x ~= l and (db.backupLists or {})[name] ~= nil and (db.previousLists or {})[name] ~= nil
end

-- List l (in place li) is about to be named `name`. A different list saved
-- under that name is kept for /bis restore, in whichever place is free.
function Core.KeepCopy(l, li, name)
  local db = BisTrackerDB
  local x = (db.specLists or {})[name]
  if not x or x == l or not seedByName(name, li) then return end
  db.backupLists, db.previousLists = db.backupLists or {}, db.previousLists or {}
  local last = db.backupLists[name] ~= nil
  db[last and "previousLists" or "backupLists"][name] = x
  db.specLists[name] = nil
  print("your saved " .. name .. " list is kept: |cffffd100/bis restore " .. name .. (last and " last" or "") .. "|r brings it back.")
end

-- List li's spec ("Arms", also for "Arms pre-raid"; li defaults to 2) and
-- stage of gearing ("raid" or "prebis"); the stage is nil for a list with
-- only one order.
function Core.Spec(li)
  li = li or 2
  local name = BisTrackerDB.lists[li].name
  local s = seedByName(name, li) or seedByName(BisTrackerDB[SEED_KEY[li]], li)   -- you can rename a list
  return s and s.spec or name, s and s.stage
end

local function applySpecColor()
  Lists.COLORS[2] = SPEC_COLOR[(Core.Spec())] or "ff9933"
end

-- Which specs list 2 can switch between ({ "Fury", "Arms" }), or {}.
function Core.Specs()
  local _, class = UnitClass("player")
  local out = {}
  local seen = {}
  for _, s in ipairs(seedChoices(ns.Seed and ns.Seed[class], 2) or {}) do
    local spec = s.spec or s.name
    if not seen[spec] then seen[spec] = true; out[#out + 1] = spec end
  end
  return out
end

-- The name of a spec's built-in list for the picked stage of gearing (db.stage).
local function stagedName(li, spec)
  local _, class = UnitClass("player")
  local want = spec
  for _, s in ipairs(seedChoices(ns.Seed and ns.Seed[class], li) or {}) do
    if (s.spec or s.name) == spec and s.stage == BisTrackerDB.stage then want = s.name end
  end
  return want
end

-- The name list li is kept under in db.specLists. A renamed list goes under
-- its built-in name, so it can't land on one of the other list's. One that
-- never was built-in goes under its own.
local function keptAs(li)
  local l, was = BisTrackerDB.lists[li], BisTrackerDB[SEED_KEY[li]]
  if not l then return nil end
  if seedByName(l.name, li) then return l.name end
  if was then return was end
  if l.name and l.name ~= "" and not seedByName(l.name, 3 - li) then return l.name end
  return nil
end

-- Put the built-in list `want` in place li. Edits you made to the current
-- one are kept for when you switch back.
local function useList(li, want)
  local db = BisTrackerDB
  local key = keptAs(li)
  if key then db.specLists[key] = db.lists[li] end
  if not db.specLists[want] then db.specLists[want] = parsed(seedByName(want, li)) end
  db.lists[li] = db.specLists[want]
  db[SEED_KEY[li]] = want
  Lists.data = db.lists
  applySpecColor()
  Lists.Invalidate()
  Sources.Invalidate()
  ns.Log.Add("lists", "list", li, "is now", want, #db.lists[li].items, "items")
end

-- Make list 2 the named spec's list (Fury or Arms) for the picked stage.
function Core.SetSpec(name, quiet)
  local spec
  for _, n in ipairs(Core.Specs()) do if n:lower() == (name or ""):lower() then spec = n end end
  if not spec then
    print("pick one of: " .. table.concat(Core.Specs(), ", "))
    return false
  end
  useList(2, stagedName(2, spec))
  if not quiet then
    Core.Refresh()
    print("second list is now " .. Lists.Colored(2) .. ". |cffffd100/bis spec " .. (spec == "Arms" and "fury" or "arms")
      .. "|r switches back.")
  end
  return true
end

-- Put every list that has a raid and a pre-raid order on the picked one.
local function applyStage()
  local changed = false
  for li = 1, Lists.COUNT do
    local spec, has = Core.Spec(li)
    if has and has ~= BisTrackerDB.stage then useList(li, stagedName(li, spec)); changed = true end
  end
  return changed
end

-- Which order the built-in lists use: "raid", or "prebis" (only gear you can
-- get before raids, ordered in pre-raid gear).
function Core.SetStage(stage, quiet)
  BisTrackerDB.stage = stage == "prebis" and "prebis" or "raid"
  if applyStage() then Core.Refresh() end
  if not quiet then
    print("the lists now use the " .. (BisTrackerDB.stage == "prebis" and "pre-raid" or "raid")
      .. " order. |cffffd100/bis stage " .. (BisTrackerDB.stage == "prebis" and "raid" or "preraid") .. "|r switches back.")
  end
end

-- A seed list with a `version` (rebuilt by tools/bislists) replaces a saved
-- copy of an older version once. The old one is kept for /bis restore.
local function refreshSeeded()
  local db = BisTrackerDB
  local _, class = UnitClass("player")
  local seed = ns.Seed and ns.Seed[class]
  if not seed then return end
  db.backupLists = db.backupLists or {}
  local function stale(l, s)
    return s.version and l and l.name == s.name and #(l.items or {}) > 0 and (l.seedVersion or 0) < s.version
  end
  -- The first replaced list is the one worth keeping (your own, from before
  -- any rebuild); a later rebuild replacing a rebuilt list keeps that backup
  -- and puts the replaced one, with any edits you made to it, in previousLists
  -- (/bis restore <list> last).
  db.previousLists = db.previousLists or {}
  local function backup(name, l)
    if l.seedVersion and db.backupLists[name] then
      db.previousLists[name] = l
      return " last"
    end
    db.backupLists[name] = l
    return ""
  end
  local updated, restore = {}, {}   -- restore[name] = what /bis restore needs after the name
  for li = 1, Lists.COUNT do
    for _, s in ipairs(seedChoices(seed, li) or {}) do
      local saved = db.specLists[s.name]
      if db.lists[li] and db.lists[li].name == s.name then saved = db.lists[li] end
      if stale(saved, s) then
        restore[s.name] = backup(s.name, saved)
        local l = parsed(s)
        db.specLists[s.name] = l
        if db.lists[li] == saved then db.lists[li] = l end
        updated[#updated + 1] = s
      end
    end
  end
  for _, s in ipairs(updated) do
    ns.Log.Add("lists", "updated built-in", s.name, "to version", s.version, "-", s.source or "")
    print("BiS Tracker: the |cffffd100" .. s.name .. "|r list was rebuilt (" .. (s.source or "new version")
      .. "). |cffffd100/bis restore " .. s.name .. restore[s.name] .. "|r brings back your old one.")
  end
  if #updated > 0 then Lists.data = db.lists; Lists.Invalidate(); Sources.Invalidate() end
end

-- Put back a list that refreshSeeded replaced (the current list 2 spec, or
-- the named list).
function Core.RestoreList(name)
  local db = BisTrackerDB
  local backups = db.backupLists or {}
  local base = (" " .. (name or "")):match("^(.-)%s+[Ll][Aa][Ss][Tt]$")
  if base then name, backups = base:match("^%s*(.-)$"), db.previousLists or {} end
  name = (name and name ~= "") and name or (db.lists[2] and db.lists[2].name)
  local key
  for k in pairs(backups) do if k:lower() == (name or ""):lower() then key = k end end
  if not key then print("no replaced list to restore for " .. tostring(name) .. "."); return false end
  -- Don't put it over a list you named yourself.
  for li = 1, Lists.COUNT do
    local was = db[SEED_KEY[li]]
    if seedByName(key, li) and not seedByName(db.lists[li].name, li) and (not was or was == key) then
      print("list " .. li .. " is your own now (" .. Lists.Colored(li) .. "). To replace it with the old " .. key
        .. " list, type |cffffd100/bis name " .. li .. " " .. key .. "|r, then restore again.")
      return false
    end
  end
  local old = backups[key]
  backups[key] = nil
  -- Keep the version so it isn't replaced again on the next login.
  local _, class = UnitClass("player")
  for li = 1, Lists.COUNT do
    for _, s in ipairs(seedChoices(ns.Seed[class], li) or {}) do if s.name == key then old.seedVersion = s.version end end
  end
  for li = 1, Lists.COUNT do
    if seedByName(key, li) then
      db.specLists[key] = old
      if db[SEED_KEY[li]] == key or db.lists[li].name == key then db.lists[li], db[SEED_KEY[li]] = old, key end
    end
  end
  Lists.data = db.lists
  applyStage()   -- the restored list can be for the other order
  Lists.Invalidate(); Sources.Invalidate()
  Core.Refresh()
  local shown = db.lists[1] == old or db.lists[2] == old
  print("restored your old " .. key .. " list." .. (shown and "" or " You'll see it when you pick that spec and order."))
  return true
end

-- Keep the spec choices in step: the saved list 2 is the truth for the spec
-- it's named after (saved variables don't keep shared tables), and specs
-- added in a new version get their built-in list.
local function syncSpecs()
  local db = BisTrackerDB
  local _, class = UnitClass("player")
  local choices = seedChoices(ns.Seed and ns.Seed[class], 2)
  if not choices then return end
  -- List 1, unless it's a list of your own.
  if seedByName(db.lists[1].name, 1) then db.spec1 = db.lists[1].name end
  if db.spec1 then db.specLists[db.spec1] = db.lists[1] end
  local cur = db.lists[2]
  local key = keptAs(2)
  if key and #cur.items > 0 then db.specLists[key] = cur end
  local firstTime = db.spec == nil
  for _, s in ipairs(choices) do
    if not db.specLists[s.name] then db.specLists[s.name] = parsed(s) end
  end
  if firstTime then
    -- 1.6: Arms added; it's the one you're chasing now.
    if db.specLists.Arms then
      Core.SetSpec("Arms", true)
      print("added the " .. Lists.Colored(2) .. " list (Wowhead Arms guide) and switched to it from Fury. "
        .. "|cffffd100/bis spec fury|r switches back.")
    else
      db.spec = cur and cur.name
    end
  else
    db.specLists[db.spec] = db.specLists[db.spec] or cur
    db.lists[2] = db.specLists[db.spec]
    Lists.data = db.lists
  end
  applySpecColor()
  applyStage()   -- 1.26: Prot got a pre-raid order too
end

-- Seed.PATCHES: items added to a guide list later, put into saved lists
-- once each (after the item they follow, or at the end of that slot).
local function applyPatches()
  local db = BisTrackerDB
  db.patches = db.patches or {}
  local changed = false
  for _, p in ipairs((ns.Seed and ns.Seed.PATCHES) or {}) do
    if not db.patches[p.key] then
      local targets = {}
      for _, l in ipairs(db.lists) do if l.name == p.list then targets[l] = true end end
      for _, l in pairs(db.specLists or {}) do if l.name == p.list then targets[l] = true end end
      for l in pairs(targets) do
        -- A list built at a seed version already has every patch in it.
        if l.seedVersion then targets[l] = nil end
      end
      for l in pairs(targets) do
        local has = false
        for i = #l.items, 1, -1 do
          if l.items[i] == p.item then
            has = true
            if p.move then table.remove(l.items, i) end
          end
        end
        if not has or p.move then
          local pos = #l.items + 1
          local anchors = type(p.after) == "table" and p.after or { p.after }
          for _, a in ipairs(anchors) do
            for i, id in ipairs(l.items) do if id == a then pos = i + 1 end end
            if pos <= #l.items then break end
          end
          table.insert(l.items, pos, p.item)
          l.slots = l.slots or {}; l.tiers = l.tiers or {}
          if p.slot then l.slots[p.item] = p.slot end
          if p.tier then l.tiers[p.item] = p.tier end
          changed = true
        end
      end
      db.patches[p.key] = true
      ns.Log.Add("lists", "patch", p.key, "applied")
    end
  end
  if changed then Lists.Invalidate(); Sources.Invalidate() end
end

-- Replace both lists with the guide lists in Seed.lua for your class.
function Core.LoadSeed(quiet)
  local _, class = UnitClass("player")
  local seed = ns.Seed and ns.Seed[class]
  if not seed then
    if not quiet then print("no built-in lists for your class; use Import.") end
    return false
  end
  local db = BisTrackerDB
  for li = 1, Lists.COUNT do
    local s = seed[li]
    if s then db.lists[li] = parsed(s) end
  end
  -- Every built-in choice goes back to the guide list too.
  if seed.choices then db.specLists = {} end
  for li = 1, Lists.COUNT do
    local choices = seedChoices(seed, li)
    if choices then
      for _, s in ipairs(choices) do db.specLists[s.name] = parsed(s) end
      local was = seedByName(db[SEED_KEY[li]], li)
      local want = stagedName(li, was and was.spec or li == 2 and "Arms" or choices[1].spec)
      if not db.specLists[want] then want = choices[1].name end
      db.lists[li], db[SEED_KEY[li]] = db.specLists[want], want
    end
  end
  Lists.data = db.lists
  if db.lists[2] then applySpecColor() end
  Lists.Invalidate()
  Sources.Invalidate()
  if not quiet then Core.Refresh() end
  ns.Log.Add("lists", "loaded built-in", class, "lists:", #BisTrackerDB.lists[1].items, "+", #BisTrackerDB.lists[2].items)
  print("loaded the built-in lists: " .. Lists.Colored(1) .. " and " .. Lists.Colored(2)
    .. " (" .. (seed.source or "guide") .. ").")
  return true
end

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("PLAYER_LOGIN")

local function initDB()
  BisTrackerDB = BisTrackerDB or {}
  local db = BisTrackerDB
  for k, v in pairs(DEFAULTS) do
    if db[k] == nil then db[k] = type(v) == "table" and {} or v end
  end
  if type(db.lists) ~= "table" then db.lists = {} end
  for li = 1, Lists.COUNT do
    db.lists[li] = db.lists[li] or { name = "List " .. li, items = {} }
    local l = db.lists[li]
    l.items, l.slots, l.tiers = l.items or {}, l.slots or {}, l.tiers or {}
  end
  db.seeded = db.seeded or false
  -- 1.2: Prot is list 1 (blue) and Fury list 2 (orange). Swap lists saved
  -- the old way round, once.
  if (db.listOrder or 1) < 2 then
    if db.lists[1].name == "Fury" and db.lists[2].name == "Prot" then
      db.lists[1], db.lists[2] = db.lists[2], db.lists[1]
      db.swappedLists = true
    end
    db.listOrder = 2
  end
  Lists.data = db.lists
  Lists.filterEnabled = db.filter ~= false
  Lists.Invalidate()
  ns.Log.ownsBlocked = true          -- onEvent below records blocked actions itself
  ns.Log.snapshot = Core.Snapshot
  ns.Log.Attach(db, "/bis")
  if db.swappedLists then ns.Log.Add("init", "swapped lists: Prot is now list 1, Fury list 2"); db.swappedLists = nil end
end

-- One block of "what state is everything in" lines in the log.
function Core.Snapshot()
  local L = ns.Log.Add
  local db = BisTrackerDB
  L("snapshot", "lists:", Lists.Name(1), #db.lists[1].items, "|", Lists.Name(2), #db.lists[2].items)
  L("snapshot", "ForeverDungeonJournal:", Sources.JournalAvailable(), "| tooltips via", ns.Tooltip.mode)
  local nd, ni = 0, 0
  for _, items in pairs(db.drops or {}) do nd = nd + 1; for _ in pairs(items) do ni = ni + 1 end end
  L("snapshot", "learned drops:", ni, "items in", nd, "dungeons")
  local inst = Sources.CurrentInstance()
  L("snapshot", "instance:", inst or "(none)", "| journal match:", inst and Sources.FindDungeon(inst) or "-",
    "| in combat:", InCombatLockdown and InCombatLockdown() or false)
  L("snapshot", "alerts", db.alerts, "panel", db.panel, "log chat", db.logChat, "verbose", db.logVerbose)
  local marks = {}
  for name, m in pairs(ns.Log.marks) do marks[#marks + 1] = name .. " x" .. m.n end
  table.sort(marks)
  L("snapshot", "hooks run this session:", #marks > 0 and table.concat(marks, ", ") or "none")
  for _, b in ipairs(db.blocked or {}) do L("snapshot", "blocked:", b) end
end

local function onEvent(_, event, ...)
  if event == "ADDON_LOADED" then
    if ... == ADDON then initDB() end
    -- The journal addon can load after us; rebuild the drop index when it does.
    if ... == "ForeverDungeonJournal" then
      ns.Log.Add("init", "ForeverDungeonJournal loaded after us; rebuilding drop index")
      Sources.Invalidate(); Core.Refresh()
    end
  elseif event == "PLAYER_LOGIN" then
    -- First run with both lists empty: start from the guide lists for this class.
    local db = BisTrackerDB
    if not db.seeded and #db.lists[1].items == 0 and #db.lists[2].items == 0 then Core.LoadSeed(true) end
    db.seeded = true
    syncSpecs()
    refreshSeeded()
    applyPatches()
    Sources.DescribeJournal()
    -- What you own, and item levels for every list item (the filter compares
    -- them; the game only knows an item's level once it has loaded it).
    Core.ScanOwned(false)
    local counts, nolvl = { worn = 0, bags = 0, bank = 0 }, 0
    for _, where in pairs(db.owned) do counts[where] = (counts[where] or 0) + 1 end
    for li = 1, Lists.COUNT do
      for _, id in ipairs(db.lists[li].items) do if not Lists.levelOf(id) then nolvl = nolvl + 1 end end
    end
    ns.Log.Add("owned", "gear counted:", counts.worn, "worn,", counts.bags, "in bags,", counts.bank,
      "in bank (as last seen) | list items still loading their item level:", nolvl)
    -- 1.7: PvP and battleground rep gear leave the saved lists, once.
    if (db.excludeVersion or (db.pvpRemoved and 1) or 0) < (ns.Seed.EXCLUDE_VERSION or 1) then
      local n = 0
      for _, l in ipairs(db.lists) do n = n + withoutExcluded(l) end
      for name, l in pairs(db.specLists or {}) do
        if l ~= db.lists[1] and l ~= db.lists[2] then n = n + withoutExcluded(l) end
      end
      db.pvpRemoved = true
      db.excludeVersion = ns.Seed.EXCLUDE_VERSION or 1
      Lists.Invalidate(); Sources.Invalidate()
      if n > 0 then
        ns.Log.Add("lists", "removed", n, "PvP / battleground rep items")
        print("removed PvP and battleground reputation gear from your lists (" .. n .. " entries).")
      end
    end
    -- No COMBAT_LOG_EVENT_UNFILTERED: newer clients forbid it for addons
    -- (registering it raised ADDON_ACTION_FORBIDDEN on every login). Boss
    -- deaths come from encounter events, your dead target and looted corpses.
    -- Each startup step is logged as the current step, so a block during
    -- login names the step that caused it.
    local Step = ns.Log.Step
    for _, ev in ipairs({ "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN",
                          "LOOT_OPENED", "LOOT_CLOSED", "CHAT_MSG_LOOT", "START_LOOT_ROLL",
                          "GET_ITEM_INFO_RECEIVED", "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED",
                          "BANKFRAME_OPENED", "BANKFRAME_CLOSED", "PLAYERBANKSLOTS_CHANGED",
                          "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS",
                          "ENCOUNTER_START",
                          "ENCOUNTER_END", "BOSS_KILL", "PLAYER_TARGET_CHANGED",
                          "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "INSTANCE_ENCOUNTER_ENGAGE_UNIT" }) do
      Step("RegisterEvent " .. ev)
      local ok = pcall(f.RegisterEvent, f, ev)
      if not ok then ns.Log.Add("init", "event not available:", ev) end
    end
    -- Only your target's health (a dead boss counts as killed).
    if f.RegisterUnitEvent then pcall(f.RegisterUnitEvent, f, "UNIT_HEALTH", "target")
    else pcall(f.RegisterEvent, f, "UNIT_HEALTH") end
    Step("Tooltip.Install"); ns.Tooltip.Install()
    Step("Highlight.Install"); ns.Highlight.Install()
    Step("UI.Build"); ns.UI.Build()
    Step("Dungeon.Build"); ns.Dungeon.Build()
    Step("Minimap.Create"); ns.Minimap.Create()
    Step("Options.RegisterBlizzard"); pcall(ns.Options.RegisterBlizzard)
    Step(nil)
    ns.Log.Add("init", "lists:", Lists.Name(1), #BisTrackerDB.lists[1].items, "|", Lists.Name(2),
      #BisTrackerDB.lists[2].items, "| ForeverDungeonJournal:", Sources.JournalAvailable())
    local n = #BisTrackerDB.lists[1].items + #BisTrackerDB.lists[2].items
    if n == 0 then
      print("no BiS lists yet. Type |cffffd100/bis import 1|r and paste a list in.")
    end
  elseif event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN" then
    -- The game blamed us for a protected call. Save what and when, so it can
    -- be tracked down: /bis blocked prints it.
    local addon, func = ...
    if addon == ADDON then
      local db = BisTrackerDB
      db.blocked = db.blocked or {}
      local entry = date("%Y-%m-%d %H:%M:%S") .. " " .. event .. " " .. tostring(func)
        .. (ns.Log.step and (" during startup step: " .. ns.Log.step) or "")
        .. (InCombatLockdown and InCombatLockdown() and " (in combat)" or "")
        .. (Sources.CurrentInstance() and (" in " .. Sources.CurrentInstance()) or "")
        .. " | our hooks in the last 2s: " .. ns.Log.RecentMarks(2)
      table.insert(db.blocked, 1, entry)
      for i = #db.blocked, 11, -1 do db.blocked[i] = nil end
      ns.Log.Error("blocked", entry)
      print("|cffff4040the game blocked an action:|r " .. tostring(func)
        .. ". Type |cffffd100/bis log|r and copy the log to report it.")
    else
      -- Someone else's block: logged too, since taint can be blamed on the wrong addon.
      ns.Log.Add("blocked", event, "addon", addon, "func", func, "| our hooks in the last 2s:", ns.Log.RecentMarks(2))
    end
  elseif event == "LOOT_OPENED" then
    onLootOpened()
  elseif event == "LOOT_CLOSED" then
    if ns.Highlight then ns.Highlight.Loot() end
  elseif event == "CHAT_MSG_LOOT" then
    onLootChat((...))
  elseif event == "START_LOOT_ROLL" then
    onRoll((...))
  elseif event == "BANKFRAME_CLOSED" then
    bankOpen = false
  elseif event == "GET_ITEM_INFO_RECEIVED" then
    -- Slots come from item info, so the list index may change. Only items on
    -- a list or yours matter; the client loads plenty of others.
    local id = ...
    if not id or Lists.On(id) or (BisTrackerDB.owned and BisTrackerDB.owned[id]) then
      Lists.Invalidate()
      Core.Refresh()
    end
  elseif event == "BAG_UPDATE_DELAYED" or event == "PLAYER_EQUIPMENT_CHANGED" then
    Core.ScanOwned(bankOpen)
    Core.Refresh()
  elseif event == "BANKFRAME_OPENED" or event == "PLAYERBANKSLOTS_CHANGED" then
    bankOpen = true
    Core.ScanOwned(true)
    Core.Refresh()
  elseif event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED_NEW_AREA" then
    ns.Dungeon.OnZone()
  elseif event == "ZONE_CHANGED" or event == "ZONE_CHANGED_INDOORS" then
    ns.Dungeon.OnSubzone()
  elseif event == "ENCOUNTER_START" then
    local name = Core.Plain(select(2, ...))
    ns.Dungeon.Seen(name)
    ns.Dungeon.Engage(name, "encounter")
  elseif event == "PLAYER_REGEN_DISABLED" or event == "INSTANCE_ENCOUNTER_ENGAGE_UNIT" then
    ns.Dungeon.CheckEngage(event == "PLAYER_REGEN_DISABLED" and "combat" or "boss frames")
  elseif event == "PLAYER_REGEN_ENABLED" then
    -- Out of combat and alive with the boss still up: a wipe or a reset.
    -- (Dead, you drop combat while the raid fights on.)
    if ns.Dungeon.Engaged() and not Core.Plain(UnitIsDeadOrGhost and UnitIsDeadOrGhost("player")) then
      ns.Dungeon.Disengage("left combat")
    end
  elseif event == "PLAYER_TARGET_CHANGED" or (event == "UNIT_HEALTH" and Core.Plain((...)) == "target") then
    -- Your target is a dead boss: count it as killed.
    if ns.Dungeon.Active() then
      local name, dead, player = Core.UnitInfo("target")
      if name and not player then ns.Dungeon.Seen(name) end
      if name and dead then ns.Dungeon.Killed(name) end
      if name and not dead and not player and event == "PLAYER_TARGET_CHANGED" then ns.Dungeon.CheckEngage("target") end
    end
  elseif event == "ENCOUNTER_END" then
    local _, name, _, _, success = ...
    name, success = Core.Plain(name), Core.Plain(success)
    if success == 1 and name then ns.Dungeon.Killed(name)
    elseif success == 0 then ns.Dungeon.Disengage("encounter end") end
  elseif event == "BOSS_KILL" then
    local name = Core.Plain(select(2, ...))
    if name then ns.Dungeon.Killed(name) end
  end
end
-- Guarded: an error in one event is logged once instead of every time.
f:SetScript("OnEvent", ns.Log.Guard("OnEvent", onEvent))

---------------------------------------------------------------------------
-- Slash commands
---------------------------------------------------------------------------

local HELP = {
  "/bis - open the window (BiS / Compare / Dungeons)",
  "/bis import 1 (or /bis import prot) - edit or paste a list",
  "/bis add 1 [item] - add an item to list 1 (shift-click it into chat); /bis add 2 [item] for list 2",
  "/bis remove [item] - remove an item from both lists",
  "/bis name 1 Pre-raid - rename a list",
  "/bis dungeon - show/hide the dungeon panel (also opens it outside dungeons)",
  "/bis spec arms|fury - which list is your second list (Prot is always the first)",
  "/bis stage raid|preraid - the order for raid gear, or for gear you can get before raids",
  "/bis dungeons | raids | both - which the Dungeons tab and /bis where show",
  "/bis raid <name> - flip whether a dungeon counts as a raid, if it's guessed wrong",
  "/bis raidfocus - in raids, show only the boss you're fighting (on) or every boss (off)",
  "/bis options - the settings panel (also the Options button on the window)",
  "/bis minimap - show/hide the minimap button (keybinds: Key Bindings > BiS Tracker)",
  "/bis opacity 20-100 - how see-through the glass windows are;  /bis classic or /bis glass - window style (after /reload)",
  "/bis hidden - show or hide items ranked below gear you have (BiS and Compare tabs)",
  "/bis owned - what the addon counts as yours, per slot, and how many list items that hides",
  "/bis restore [list] - put back your own list after a rebuilt built-in list replaced it (e.g. /bis restore Prot); add last for the copy the newest rebuild replaced",
  "/bis wing [name|auto] - which wing you're in (Stratholme Living/Undead, Lower/Upper Blackrock Spire, ...); auto-detected",
  "/bis where - dungeons with the most items you still need",
  "/bis alerts - turn drop alerts on/off",
  "/bis filter - hide/show items you've outgrown (you own something ranked higher for that slot)",
  "/bis log - troubleshooting log (copyable; also log clear / verbose / chat); /bis snapshot adds a state dump",
  "/bis blocked - the last blocked actions the game blamed on this addon",
  "/bis reset confirm - replace both lists with the built-in guide lists for your class",
}

local function itemFrom(text)
  return tonumber(text:match("|Hitem:(%d+)") or text:match("item=(%d+)") or text:match("(%d+)"))
end

SLASH_BISTRACKER1 = "/bis"
SLASH_BISTRACKER2 = "/bistracker"
SlashCmdList.BISTRACKER = function(msg)
  msg = msg or ""
  local cmd, rest = msg:match("^%s*(%S*)%s*(.-)%s*$")
  cmd = (cmd or ""):lower()
  if cmd == "" then
    ns.UI.Toggle()
  elseif cmd == "add" then
    local li, what = rest:match("^([12])%s+(.+)$")
    local id = what and itemFrom(what)
    if not id then print("usage: /bis add 1 [item link or item ID]"); return end
    if Core.AddItem(tonumber(li), id) then
      print("added " .. Core.ColoredName(id) .. " to " .. Lists.Colored(tonumber(li)))
    else
      print("already on " .. Lists.Colored(tonumber(li)))
    end
  elseif cmd == "remove" or cmd == "rm" then
    local id = itemFrom(rest)
    if not id then print("usage: /bis remove [item link or item ID]"); return end
    local any = false
    for li = 1, Lists.COUNT do any = Core.RemoveItem(li, id) or any end
    print(any and ("removed " .. Core.ColoredName(id)) or "that item isn't on either list")
  elseif cmd == "name" then
    local li, name = rest:match("^([12])%s+(.+)$")
    if not li then print("usage: /bis name 1 Pre-raid"); return end
    li = tonumber(li)
    if Core.NameTaken(BisTrackerDB.lists[li], li, name) then
      print(name .. " is already taken by another built-in list. Pick another name, or switch lists with |cffffd100/bis spec|r and |cffffd100/bis stage|r.")
      return
    end
    Core.KeepCopy(BisTrackerDB.lists[li], li, name)
    BisTrackerDB.lists[li].name = name
    Core.Refresh()
    print("list " .. li .. " is now " .. Lists.Colored(li))
  elseif cmd == "restore" then
    Core.RestoreList(rest)
  elseif cmd == "spec" or cmd == "arms" or cmd == "fury" then
    Core.SetSpec(cmd == "spec" and rest or cmd)
  elseif cmd == "stage" or cmd == "preraid" then
    local want = (cmd == "preraid" and cmd or rest):lower():gsub("[%s%-]", "")
    if want ~= "raid" and want ~= "preraid" then print("usage: /bis stage raid  or  /bis stage preraid"); return end
    Core.SetStage(want == "preraid" and "prebis" or "raid")
  elseif cmd == "raids" or cmd == "dungeons" or cmd == "both" then
    ns.UI.SetDungeonMode(cmd == "both" and "all" or cmd)
  elseif cmd == "raidfocus" then
    BisTrackerDB.raidFocus = BisTrackerDB.raidFocus == false
    print("raids: the panel shows " .. (BisTrackerDB.raidFocus and "only the boss you're fighting." or "every boss, like dungeons."))
    if ns.Dungeon.Active() then ns.Dungeon.Reset() end
  elseif cmd == "raid" then
    local name = Sources.FindDungeon(rest) or rest
    if name == "" then print("usage: /bis raid <dungeon name> - flips whether it counts as a raid"); return end
    local n = Sources.Norm(name)
    BisTrackerDB.raidOverride[n] = not Sources.IsRaid(name)
    print(name .. " now counts as " .. (BisTrackerDB.raidOverride[n] and "a raid" or "a dungeon") .. ".")
    Core.Refresh()
  elseif cmd == "options" or cmd == "config" or cmd == "settings" then
    ns.Options.Show()
  elseif cmd == "minimap" then
    print(ns.Minimap.Toggle() and "minimap button shown." or "minimap button hidden (|cffffd100/bis minimap|r brings it back).")
  elseif cmd == "classic" or cmd == "glass" then
    BisTrackerDB.classicLook = (cmd == "classic")
    print((BisTrackerDB.classicLook and "Blizzard frame look" or "glass look") .. " after |cffffd100/reload|r.")
  elseif cmd == "opacity" then
    local n = tonumber(rest)
    if not n then print("usage: /bis opacity 20-100 (now " .. BisTrackerDB.glassAlpha .. ")"); return end
    BisTrackerDB.glassAlpha = math.max(20, math.min(100, math.floor(n)))
    ns.Glass.ApplyOpacity()
    print("glass opacity " .. BisTrackerDB.glassAlpha .. "%.")
  elseif cmd == "hidden" or cmd == "showall" then
    local on = ns.UI.ToggleHidden()
    print(on and "showing items ranked below gear you have (dimmed). |cffffd100/bis hidden|r hides them again."
      or "hiding items ranked below gear you have. |cffffd100/bis hidden|r shows them.")
  elseif cmd == "owned" or cmd == "have" then
    Core.ShowOwned()
  elseif cmd == "wing" then
    ns.Dungeon.ChooseWing(rest)
  elseif cmd == "dungeon" or cmd == "panel" then
    ns.Dungeon.Toggle()
  elseif cmd == "where" then
    local all = Sources.AllDungeons()
    if #all == 0 then
      print(Sources.JournalAvailable() and "nothing on your lists drops in a known dungeon."
        or "no loot data yet: install ForeverDungeonJournal, or run dungeons so drops get learned.")
      return
    end
    local mode = BisTrackerDB.dungeonMode
    print("top " .. (mode == "raids" and "raids" or mode == "dungeons" and "dungeons" or "dungeons and raids")
      .. " for what you still need (|cffffd100/bis dungeons|r, |cffffd100raids|r or |cffffd100both|r to change):")
    for i = 1, math.min(8, #all) do
      local d = all[i]
      local bosses = {}
      for _, b in ipairs(d.bosses) do bosses[#bosses + 1] = b.name end
      print(string.format("%d. %s%s%s: %d BiS, %d #2, %d total (%s)", i, d.name, d.raid and " |cffff8040[raid]|r" or "", d.level and (" (" .. d.level .. ")") or "",
        d.bis, d.second, d.need, table.concat(bosses, ", ")))
    end
  elseif cmd == "filter" then
    BisTrackerDB.filter = not (BisTrackerDB.filter ~= false)
    Lists.filterEnabled = BisTrackerDB.filter
    Core.Refresh()
    print(BisTrackerDB.filter and "hiding items you've outgrown (you own something ranked higher)."
      or "showing every list item, even ones you've outgrown.")
  elseif cmd == "reset" then
    if rest:lower() ~= "confirm" then
      print("this replaces BOTH lists with the built-in guide lists. Type |cffffd100/bis reset confirm|r to do it.")
      return
    end
    Core.LoadSeed()
  elseif cmd == "import" then
    -- /bis import 1, /bis import prot
    local li = tonumber(rest)
    if not li then
      for i = 1, Lists.COUNT do if Lists.Name(i):lower() == rest:lower() then li = i end end
      for i = 1, Lists.COUNT do
        if not li and rest ~= "" and ((Core.Spec(i)) or ""):lower() == rest:lower() then li = i end
      end
    end
    if not (li and BisTrackerDB.lists[li]) then
      print("usage: /bis import " .. Lists.Name(1):lower() .. "  or  /bis import " .. Lists.Name(2):lower())
      return
    end
    ns.UI.Import(li)
  elseif cmd == "log" then
    ns.Log.Command(rest)
  elseif cmd == "verbose" then
    print("log lines in chat " .. (ns.Log.ToggleChat() and "on" or "off"))
  elseif cmd == "snapshot" then
    Core.Snapshot()
    print("snapshot added to the log (/bis log).")
  elseif cmd == "blocked" then
    local b = BisTrackerDB.blocked
    if not b or #b == 0 then print("no blocked actions recorded."); return end
    for _, l in ipairs(b) do print(l) end
  elseif cmd == "alerts" then
    BisTrackerDB.alerts = not BisTrackerDB.alerts
    print("drop alerts " .. (BisTrackerDB.alerts and "on" or "off"))
  else
    for _, l in ipairs(HELP) do print(l) end
  end
end
