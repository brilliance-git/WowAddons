-- BiS Tracker: which boss drops what.
--   1. The ForeverDungeonJournal addon (optional): full boss loot lists, read
--      live from _G.ForeverDungeonJournal_NS.DB, nothing copied.
--   2. Drops you've seen: every green-or-better equippable item in a loot
--      window inside a dungeon is saved with the dungeon and the corpse it
--      came from, so dungeons the journal doesn't cover fill in as you run them.

local ADDON, ns = ...
local Sources = {}
ns.Sources = Sources

local GOOD_QUALITY = { "|cff1eff00", "|cff0070dd", "|cffa335ee", "|cffff8000" }  -- green and up

local function fdj()
  local f = _G.ForeverDungeonJournal_NS
  if type(f) == "table" and type(f.DB) == "table" then return f end
  return nil
end
function Sources.JournalAvailable() return fdj() ~= nil end

-- "The Deadmines" / "Scarlet Monastery - Armory" -> "deadminesscarletmonasteryarmory"-style key.
local function norm(s)
  if type(s) ~= "string" then return "" end
  return (s:lower():gsub("^the ", ""):gsub("[^%w]", ""))
end
Sources.Norm = norm

local function bossName(boss)
  return boss.name or boss[1] or "?"
end

---------------------------------------------------------------------------
-- Index: itemID -> { { dungeon, boss }, ... } from both sources
---------------------------------------------------------------------------

local index, labels, names, quals

local wingCache = {}
function Sources.Invalidate() index = nil; wipe(wingCache) end

local function addSource(id, dungeon, boss)
  index[id] = index[id] or {}
  for _, s in ipairs(index[id]) do
    if norm(s.dungeon) == norm(dungeon) and (s.boss == boss or boss == "" or s.boss == "") then
      if s.boss == "" then s.boss = boss end
      return
    end
  end
  index[id][#index[id] + 1] = { dungeon = dungeon, boss = boss }
end

local function build()
  index, labels, names, quals = {}, {}, {}, {}
  local f = fdj()
  if f then
    for dungeon, d in pairs(f.DB) do
      if type(d) == "table" then
        for _, boss in ipairs(d.bosses or {}) do
          for _, it in ipairs((type(boss) == "table" and boss.loot) or {}) do
            local id = type(it) == "table" and tonumber(it[1])
            if id then
              addSource(id, dungeon, bossName(boss))
              labels[id] = labels[id] or it[3]
              quals[id] = quals[id] or tonumber(it[4])
              if type(it[2]) == "string" and it[2] ~= "" then names[it[2]:lower()] = id end
            end
          end
        end
      end
    end
  end
  for dungeon, items in pairs((BisTrackerDB and BisTrackerDB.drops) or {}) do
    for id, boss in pairs(items) do addSource(id, dungeon, boss) end
  end
end

-- Every place an item drops: { { dungeon = "Deadmines", boss = "Edwin VanCleef" }, ... } or nil.
function Sources.For(itemID)
  if not index then build() end
  return index[itemID]
end

-- Drops from a boss in a 5-man dungeon (not a raid), per the journal.
function Sources.FromDungeon(itemID)
  for _, s in ipairs(Sources.For(itemID) or {}) do
    if s.dungeon and not Sources.IsRaid(s.dungeon) then return true end
  end
  return false
end

-- The journal's "Slot, Type" label for an item (used to tell its slot before
-- the client has the item cached).
function Sources.Label(itemID)
  if not index then build() end
  return labels[itemID]
end

-- [lowercased item name] = itemID for every item the journal knows.
function Sources.Names()
  if not index then build() end
  return names
end

-- Import helper: the item a line of pasted text names, or nil. Tries the
-- journal's item names, then each tab/comma-separated cell as an item name
-- the client has cached (GetItemInfo accepts names for cached items).
function Sources.ResolveName(line)
  local id = ns.Lists.MatchName(line, Sources.Names())
  if id then return id end
  local getInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
  if not getInfo then return nil end
  for cell in (line .. "\t"):gmatch("([^\t,]+)[\t,]") do
    cell = cell:match("^%s*(.-)%s*$")
    if #cell >= 4 then
      local _, link = getInfo(cell)
      local found = link and tonumber(link:match("|Hitem:(%d+)"))
      if found then return found end
    end
  end
  return nil
end

-- "Edwin VanCleef (Deadmines)"; the first source plus "+N more".
function Sources.Describe(itemID)
  local s = Sources.For(itemID)
  if not s or #s == 0 then
    local cat, text = Sources.Guide(itemID)
    return cat and (text or cat) or nil
  end
  local first = s[1]
  local txt = (first.boss ~= "" and first.boss .. " - " or "") .. first.dungeon
  if #s > 1 then txt = txt .. " (+" .. (#s - 1) .. " more)" end
  return txt
end

-- Item quality (4 epic, 3 rare/blue, 2 uncommon/green): from the client, or
-- the journal's loot table while the client hasn't cached the item yet.
function Sources.Quality(itemID)
  local getInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
  local q = getInfo and select(3, getInfo(itemID))
  if q then return q end
  if not index then build() end
  return quals[itemID] or 0
end

-- Best quality first (epic > blue > green); ties keep their list order.
function Sources.SortByQuality(ids)
  local pos = {}
  for i, id in ipairs(ids) do pos[id] = i end
  table.sort(ids, function(a, b)
    local qa, qb = Sources.Quality(a), Sources.Quality(b)
    if qa ~= qb then return qa > qb end
    return pos[a] < pos[b]
  end)
  return ids
end

-- Where the guide says an item comes from: category ("Crafted", "Quest",
-- "Reputation", ...) and the source text, from Seed.lua. nil if unknown.
function Sources.Guide(itemID)
  local s = ns.Seed and ns.Seed.SOURCES and ns.Seed.SOURCES[itemID]
  if s then return s[1], s[2] end
  return nil
end

---------------------------------------------------------------------------
-- Dungeons
---------------------------------------------------------------------------

-- Any dungeon name (from GetInstanceInfo, a zone, the journal) -> the
-- journal's dungeon name, or nil.
local found = {}
function Sources.FindDungeon(name)
  local f = fdj()
  if not f or not name or name == "" then return nil end
  if found[name] ~= nil then return found[name] or nil end
  local wanted, hit = norm(name), nil
  for n in pairs(f.DB) do
    if norm(n) == wanted then hit = n; break end
  end
  if not hit and f.DUNGEON_SEARCH_ALIASES then
    for n, aliases in pairs(f.DUNGEON_SEARCH_ALIASES) do
      for _, a in ipairs(aliases) do
        if norm(a) == wanted then hit = n; break end
      end
      if hit then break end
    end
  end
  if not hit then
    -- "Stormwind Stockade" vs "The Stockade", "Scarlet Monastery" wings etc.
    local stem = wanted:gsub("s$", "")
    if #stem >= 5 then
      for n in pairs(f.DB) do
        local s = norm(n):gsub("s$", "")
        if s ~= "" and (s:find(stem, 1, true) or stem:find(s, 1, true)) then hit = n; break end
      end
    end
  end
  found[name] = hit or false
  return hit
end

---------------------------------------------------------------------------
-- Wings: the game reports one instance name for dungeons the journal splits
-- in two or more ("Stratholme" = Living + Undead, "Blackrock Spire" =
-- Lower + Upper, Scarlet Monastery, Dire Maul), and you can walk from one
-- wing into the other in the same instance. Which wing you're in comes from
-- the sub-zone you're standing in and the bosses you meet (Dungeon.lua).
---------------------------------------------------------------------------

-- Wing groups: words that identify the wing in a journal name, and sub-zones
-- known to be in it. Sub-zones are only a hint; a boss you meet wins.
Sources.WINGS = {
  { key = "lower",     words = { "lower", "lbrs" },
    zones = { "Hordemar City", "Mok'Doom", "Tazz'Alaor", "Skitterweb Tunnels", "Halycon's Lair", "Chamber of Battle" } },
  { key = "upper",     words = { "upper", "ubrs" },
    zones = { "Hall of Binding", "The Rookery", "Hall of Blackhand", "Blackrock Stadium", "Dragonspire Hall" } },
  { key = "living",    words = { "living", "live", "maingate", "scarlet" },
    zones = { "King's Square", "Market Row", "Crusaders' Square", "The Scarlet Bastion", "The Hall of Lights",
              "The Hoard", "Festival Lane" } },
  { key = "undead",    words = { "undead", "dead", "servicegate", "serviceentrance", "baron" },
    zones = { "Elders' Square", "The Gauntlet", "Slaughter Square", "The Slaughter House" } },
  { key = "graveyard", words = { "graveyard" },
    zones = { "Chamber of Atonement", "Forlorn Cloister", "Honor's Tomb" } },
  { key = "library",   words = { "library" },
    zones = { "Huntsman's Cloister", "Gallery of Treasures", "Athenaeum" } },
  { key = "armory",    words = { "armory", "armoury" },
    zones = { "Training Grounds", "Footman's Armory", "Crusader's Armory", "Hall of Champions" } },
  { key = "cathedral", words = { "cathedral" },
    zones = { "Chapel Gardens", "Crusader's Chapel" } },
  { key = "east",      words = { "east" },
    zones = { "Warpwood Quarter", "The Shrine of Eldretharr", "The Conservatory" } },
  { key = "west",      words = { "west" },
    zones = { "Capital Gardens", "Court of the Highborne", "Prison of Immol'thar" } },
  { key = "north",     words = { "north", "tribute" },
    zones = { "Gordok Commons", "Halls of Destruction" } },
}

-- The wing group a journal name belongs to (by the words left once the
-- instance name is taken out: "Stratholme: Living" -> "living").
local function wingOf(jname, inst)
  local rest = norm(jname):gsub(norm(inst), "", 1)
  for _, w in ipairs(Sources.WINGS) do
    for _, word in ipairs(w.words) do
      if rest:find(word, 1, true) then return w end
    end
  end
  return nil
end

-- The journal dungeons an instance name covers: { "Stratholme: Living",
-- "Stratholme: Undead" } for "Stratholme". One entry for ordinary dungeons,
-- none when the journal doesn't know it.
function Sources.Wings(inst)
  local f = fdj()
  if not f or not inst or inst == "" then return {} end
  if wingCache[inst] then return wingCache[inst] end
  local want, out = norm(inst), {}
  if f.DB[inst] then
    out = { inst }
  else
    for n in pairs(f.DB) do
      local k = norm(n)
      if k == want then out = { n }; break end
      if #want >= 5 and k ~= want and k:find(want, 1, true) then out[#out + 1] = n end
    end
    if #out == 0 then
      local one = Sources.FindDungeon(inst)
      if one then out = { one } end
    end
  end
  table.sort(out)
  wingCache[inst] = out
  return out
end

-- Which of the wings a sub-zone is in, or nil.
function Sources.WingForZone(inst, wings, subzone)
  if not subzone or subzone == "" or #wings < 2 then return nil end
  local z = norm(subzone)
  for _, jname in ipairs(wings) do
    local w = wingOf(jname, inst)
    if w then
      for _, zone in ipairs(w.zones) do
        if norm(zone) == z then return jname end
      end
    end
  end
  return nil
end

-- Which of the wings has a boss by this name, or nil (also nil when it's in
-- more than one).
function Sources.WingForBoss(wings, name)
  local f = fdj()
  if not f or not name or #wings < 2 then return nil end
  local n, hit = norm(name), nil
  for _, jname in ipairs(wings) do
    for _, b in ipairs(f.DB[jname].bosses or {}) do
      if type(b) == "table" and norm(bossName(b)) == n then
        if hit and hit ~= jname then return nil end
        hit = jname
      end
    end
  end
  return hit
end

-- Bosses in a dungeon, in journal order, with the items on your lists they drop:
-- { { name = "Boss", items = { id, ... } }, ... }. Drops you've seen there are
-- added under their boss (or "Other drops" when the boss isn't known).
-- Also returns the dungeon's display name and whether the journal knows it.
-- jnames: the journal dungeons to show (a wing, or all of an instance's
-- wings while it's unknown which one you're in); default: the best match.
function Sources.Dungeon(instanceName, jnames)
  local f = fdj()
  if not jnames then
    local one = Sources.FindDungeon(instanceName)
    jnames = one and { one } or {}
  end
  local jname = jnames[1]
  local bosses, byName = {}, {}
  local function boss(name)
    local key = norm(name)
    if not byName[key] then
      byName[key] = { name = name, items = {}, has = {} }
      bosses[#bosses + 1] = byName[key]
    end
    return byName[key]
  end
  local function add(b, id)
    if ns.Lists.On(id) and not b.has[id] then
      b.has[id] = true
      b.items[#b.items + 1] = id
    end
  end
  if f then
    for _, jn in ipairs(jnames) do
      for _, b in ipairs((f.DB[jn] and f.DB[jn].bosses) or {}) do
        if type(b) == "table" then
          local entry = boss(bossName(b))
          for _, it in ipairs(b.loot or {}) do
            local id = type(it) == "table" and tonumber(it[1])
            if id then add(entry, id) end
          end
        end
      end
    end
  end
  -- Showing one wing of an instance: drops learned under the instance name
  -- (before the wing was known) only count when their boss is in this wing.
  local narrowed = #jnames < #Sources.Wings(instanceName)
  local mine = { [norm(instanceName)] = true }
  for _, jn in ipairs(jnames) do mine[norm(jn)] = true end
  local drops = BisTrackerDB and BisTrackerDB.drops or {}
  for dungeon, items in pairs(drops) do
    local exact = norm(dungeon) ~= norm(instanceName)   -- learned under a wing's own name
    if mine[norm(dungeon)] then
      for id, b in pairs(items) do
        local placed = false
        if b ~= "" then
          -- Only file it under a real boss if it's already one we know, or
          -- if the journal doesn't know this dungeon at all.
          if byName[norm(b)] or not jname then add(boss(b), id); placed = true end
        end
        if not placed and narrowed and not exact then placed = true end   -- may be the other wing's
        if not placed then
          -- Already listed under a journal boss? Then leave it there.
          local listed = false
          for _, e in ipairs(bosses) do if e.has[id] then listed = true end end
          if not listed then add(boss("Other drops"), id) end
        end
      end
    end
  end
  for _, b in ipairs(bosses) do Sources.SortByQuality(b.items) end
  return bosses, jname or instanceName, jname ~= nil
end

---------------------------------------------------------------------------
-- Raid or dungeon? The journal's own flag when it has one, else raids we
-- know by name, else instances you've been in that the game called a raid.
-- /bis raid <name> flips one by hand (saved in BisTrackerDB.raidOverride).
---------------------------------------------------------------------------

Sources.KNOWN_RAIDS = { "Molten Core", "Onyxia's Lair", "Blackwing Lair", "Zul'Gurub", "Ruins of Ahn'Qiraj",
  "Temple of Ahn'Qiraj", "Naxxramas", "Hyjal Summit" }

local function entryFlag(e)
  if type(e) ~= "table" then return nil end
  if e.raid ~= nil then return e.raid and true or false end
  for _, k in ipairs({ "type", "kind", "category", "instanceType" }) do
    local v = e[k]
    if type(v) == "string" then
      local l = v:lower()
      if l:find("raid") then return true end
      if l:find("dungeon") or l:find("party") then return false end
    end
  end
  for _, k in ipairs({ "size", "players", "maxPlayers", "groupSize" }) do
    if type(e[k]) == "number" then return e[k] > 5 end
  end
  return nil
end

function Sources.IsRaid(name)
  if not name then return false end
  local n = norm(name)
  local db = BisTrackerDB
  if db and db.raidOverride and db.raidOverride[n] ~= nil then return db.raidOverride[n] end
  local f = fdj()
  local flag = f and entryFlag(f.DB[name])
  if flag ~= nil then return flag end
  for _, r in ipairs(Sources.KNOWN_RAIDS) do
    local k = norm(r)
    if n == k or n:find(k, 1, true) then return true end
  end
  return (db and db.raids and db.raids[n]) and true or false
end

-- What the Dungeons tab and /bis where show: "dungeons", "raids" or "all".
function Sources.ShowsKind(name)
  local mode = (BisTrackerDB and BisTrackerDB.dungeonMode) or "all"
  if mode == "all" then return true end
  return (mode == "raids") == Sources.IsRaid(name)
end

-- Every dungeon that still has something for you, best first:
-- { { name, level, need, bis, second, perList = { n1, n2 }, bosses = { { name, items } } }, ... }
--   need:   items you still need (not owned, not outgrown)
--   bis:    how many of those are a BiS pick on some list
--   second: how many are a #2 pick (and not BiS) on some list
-- Sorted by BiS drops, then #2 drops, then total: a dungeon with one BiS
-- you need beats one with five lesser upgrades.
-- Item lists leave out what you've outgrown or own (Lists.ShownInDungeons:
-- owned items stay only when they're a list's BiS, and never count as needed); with includeDone, dungeons with nothing left to get are kept too. Only raids, dungeons or both,
-- per BisTrackerDB.dungeonMode (Sources.ShowsKind).
function Sources.AllDungeons(includeDone)
  local names, out = {}, {}
  local f = fdj()
  if f then for n in pairs(f.DB) do names[n] = true end end
  for n in pairs((BisTrackerDB and BisTrackerDB.drops) or {}) do
    if not (f and Sources.FindDungeon(n)) then names[n] = true end
  end
  local Lists = ns.Lists
  for n in pairs(names) do
    local bosses = Sources.Dungeon(n)
    local d = { name = n, need = 0, bis = 0, second = 0, perList = {}, bosses = {} }
    for li = 1, Lists.COUNT do d.perList[li] = 0 end
    for _, b in ipairs(bosses) do
      local items = {}
      for _, id in ipairs(b.items) do
        if Lists.ShownInDungeons(id) then
          items[#items + 1] = id
          local wgt = Lists.Weight(id)
          if wgt > 0 then
            d.need = d.need + 1
            if wgt == 3 then d.bis = d.bis + 1 elseif wgt == 2 then d.second = d.second + 1 end
            for li = 1, Lists.COUNT do
              if Lists.Needed(li, id) then d.perList[li] = d.perList[li] + 1 end
            end
          end
        end
      end
      if #items > 0 then d.bosses[#d.bosses + 1] = { name = b.name, items = items } end
    end
    d.raid = Sources.IsRaid(n)
    if #d.bosses > 0 and (d.need > 0 or includeDone) and Sources.ShowsKind(n) then
      d.level = f and f.DB[n] and f.DB[n].level
      out[#out + 1] = d
    end
  end
  table.sort(out, function(a, b)
    if a.bis ~= b.bis then return a.bis > b.bis end
    if a.second ~= b.second then return a.second > b.second end
    if a.need ~= b.need then return a.need > b.need end
    return a.name < b.name
  end)
  return out
end

---------------------------------------------------------------------------
-- Source 2: drops you've seen
---------------------------------------------------------------------------

function Sources.CurrentInstance()
  if not (IsInInstance and GetInstanceInfo) then return nil end
  local inInst, kind = IsInInstance()
  if not inInst or (kind ~= "party" and kind ~= "raid") then return nil end
  local name = GetInstanceInfo()
  -- Remember raids you've been in (and their journal wings), for IsRaid.
  if kind == "raid" and name and BisTrackerDB then
    BisTrackerDB.raids = BisTrackerDB.raids or {}
    if not BisTrackerDB.raids[norm(name)] then
      BisTrackerDB.raids[norm(name)] = true
      for _, w in ipairs(Sources.Wings(name)) do BisTrackerDB.raids[norm(w)] = true end
    end
  end
  return name
end

-- Log what fields the journal keeps per dungeon (once), so raid detection
-- can use them.
function Sources.DescribeJournal()
  local f = fdj()
  if not f then return end
  for n, e in pairs(f.DB) do
    if type(e) ~= "table" then return end
    local keys = {}
    for k, v in pairs(e) do keys[#keys + 1] = tostring(k) .. "=" .. (type(v) == "table" and "{}" or tostring(v)) end
    table.sort(keys)
    ns.Log.Add("init", "journal entry", n, ":", table.concat(keys, " "))
    return
  end
end

-- Green or better. Newer clients can write quality as |cnIQ4: instead of a
-- colour code, so ask the game by item ID first, then fall back to either.
local function goodQuality(link)
  local id = tonumber(link:match("|Hitem:(%d+)"))
  local q = id and ns.Lists.qualityOf and ns.Lists.qualityOf(id)
  if q then return q >= 2 end
  local iq = tonumber(link:match("|cnIQ(%d)"))
  if iq then return iq >= 2 end
  for _, c in ipairs(GOOD_QUALITY) do
    if link:find(c, 1, true) then return true end
  end
  return false
end

-- Called for each item in an open loot window. `source` is the boss/corpse
-- name when known, else "".
function Sources.Record(link, source)
  local inst = Sources.CurrentInstance()
  if not inst or type(link) ~= "string" or not goodQuality(link) then return end
  local id = tonumber(link:match("|Hitem:(%d+)"))
  if not id then return end
  local getInstant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
  if getInstant then
    local ok, _, _, _, equipLoc = pcall(getInstant, id)
    if not ok or not equipLoc or equipLoc == "" then return end
  end
  inst = (ns.Dungeon and ns.Dungeon.Wing and ns.Dungeon.Wing()) or inst
  local db = BisTrackerDB
  db.drops = db.drops or {}
  db.drops[inst] = db.drops[inst] or {}
  local old = db.drops[inst][id]
  if old == nil or (old == "" and source ~= "") then
    db.drops[inst][id] = source or ""
    Sources.Invalidate()
    ns.Log.Add("loot", "learned", link, "from", source ~= "" and source or "(unknown)", "in", inst)
  end
end
