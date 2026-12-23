-- BiS Tracker: the dungeon panel. Inside a dungeon it lists the bosses that
-- drop something on your lists, with those items, and greys bosses out as
-- they die. In a raid it shows only the boss you're fighting, and only when
-- it drops something for you (BisTrackerDB.raidFocus, on by default); it
-- stays up after the kill for the loot. Mousing over a boss also lists its
-- BiS drops (Tooltip.lua).

local ADDON, ns = ...
local CreateFrame = ns.Log.CreateFrame   -- scripts on our frames log their errors
local Lists, Sources = ns.Lists, ns.Sources
local Dungeon = {}
ns.Dungeon = Dungeon

local ROW_H, WIDTH = 16, 260
local frame, title, footer
local rows = {}
local current          -- instance name we're in, or nil
local bosses = {}      -- Sources.Dungeon() result for it
local displayName      -- the journal's name for it
local killed = {}      -- [norm boss name] = true, this run
local shownFor         -- instance/wing we already printed the summary for
local wings = {}       -- journal dungeons this instance covers (Sources.Wings)
local wing             -- the one you're in, when there are several and we know
local wingWhy          -- how we know: "sub-zone X", "boss Y", "you chose"
local zonesLogged = {} -- sub-zones already logged as matching no wing
local raid             -- the instance is a raid
local engaged          -- raid boss you're fighting (journal name), or nil

local norm = function(s) return Sources.Norm(s) end

-- Are we inside a dungeon?
function Dungeon.Active() return current ~= nil end

-- In a raid with the panel following the boss you fight?
function Dungeon.RaidFocus()
  return current ~= nil and raid and BisTrackerDB.raidFocus ~= false
end
function Dungeon.Engaged() return engaged end

-- Items you still need (not owned, not outgrown), plus ones you own that are
-- a list's BiS (Lists.ShownInDungeons), shown dimmed.
local function relevant(list)
  local out = {}
  for _, b in ipairs(list or {}) do
    local items = {}
    for _, id in ipairs(b.items) do if Lists.ShownInDungeons(id) then items[#items + 1] = id end end
    out[#out + 1] = { name = b.name, items = items }
  end
  return out
end

-- What we're showing: the wing you're in, or every wing while unknown.
local function load(inst)
  local jnames
  if wing then jnames = { wing } elseif #wings > 0 then jnames = wings end
  local raw, dn, known = Sources.Dungeon(inst, jnames)
  if #wings > 1 then dn = wing or (inst .. " (which wing?)") end
  return relevant(raw), dn, known
end

-- The journal wing you're in, when the instance has several and it's known
-- (Sources.Record files drops under it); nil otherwise.
function Dungeon.Wing()
  return (current and #wings > 1 and wing) or nil
end

local announce   -- defined below
local function setWing(jname, why)
  if not jname or jname == wing then return end
  wing, wingWhy = jname, why
  ns.Log.Add("zone", "wing:", jname, "| from", why)
  bosses, displayName = load(current)
  announce()
  Dungeon.Refresh()
end

-- Sub-zone changed (or we just arrived): does it tell us the wing?
function Dungeon.OnSubzone()
  if not current or #wings < 2 then return end
  local sub = (GetSubZoneText and GetSubZoneText()) or ""
  if sub == "" and GetMinimapZoneText then sub = GetMinimapZoneText() or "" end
  local j = Sources.WingForZone(current, wings, sub)
  if j then
    setWing(j, "sub-zone " .. sub)
  elseif sub ~= "" and not zonesLogged[sub] then
    zonesLogged[sub] = true
    ns.Log.Add("zone", "sub-zone", sub, "| no wing match (current:", wing or "unknown", ")")
  end
end

-- You met (targeted, moused over, fought, killed) a unit by this name: if
-- it's a boss of one wing only, you're in that wing.
function Dungeon.Seen(name)
  if not current or #wings < 2 or not name then return end
  local j = Sources.WingForBoss(wings, name)
  if j then setWing(j, "boss " .. name) end
end

-- /bis wing <part of a name> | auto
function Dungeon.ChooseWing(arg)
  if not current or #wings < 2 then
    ns.Core.print("only for dungeons the journal splits into wings (Stratholme, Blackrock Spire, ...), and you're not in one.")
    return
  end
  arg = Sources.Norm(arg or "")
  if arg == "" or arg == "auto" then
    wing, wingWhy = nil, nil
    bosses, displayName = load(current)
    Dungeon.OnSubzone()
    Dungeon.Refresh()
    ns.Core.print("wing: detecting automatically" .. (wing and (" - now " .. wing) or ""))
    return
  end
  for _, j in ipairs(wings) do
    if Sources.Norm(j):find(arg, 1, true) then setWing(j, "you chose"); ns.Core.print("wing: " .. j); return end
  end
  ns.Core.print("no wing matching that. Wings here: " .. table.concat(wings, ", "))
end

-- The boss entry a unit or encounter name means: the same name, or one
-- containing the other ("Lord Kazzak" / "Kazzak").
local function bossNamed(name)
  if not name then return nil end
  local n = norm(name)
  if n == "" then return nil end
  for _, b in ipairs(bosses) do if norm(b.name) == n then return b end end
  if #n < 4 then return nil end
  for _, b in ipairs(bosses) do
    local bn = norm(b.name)
    if #bn >= 4 and (bn:find(n, 1, true) or n:find(bn, 1, true)) then return b end
  end
  return nil
end

-- Raid: you're fighting this (encounter, boss unit or your target in combat).
-- The panel shows that boss when it drops something you need, else hides.
function Dungeon.Engage(name, why)
  if not Dungeon.RaidFocus() then return end
  local b = bossNamed(name)
  if not b or engaged == b.name then return end
  engaged = b.name
  ns.Log.Add("dungeon", "engaged", b.name, "| from", why or "?", "| list items", #b.items)
  if frame then
    if #b.items > 0 and BisTrackerDB.panel then frame:Show() else frame:Hide() end
  end
  Dungeon.Refresh()
end

-- Raid: a fight ended without a kill (wipe, reset): hide until the next pull.
-- A dead boss stays up for its loot.
function Dungeon.Disengage(why)
  if not engaged or killed[norm(engaged)] then return end
  ns.Log.Add("dungeon", "disengaged", engaged, "| from", why or "?")
  engaged = nil
  if frame and Dungeon.RaidFocus() then frame:Hide() end
  Dungeon.Refresh()
end

-- Raid: look at the boss frames and, in combat, your target for a boss.
function Dungeon.CheckEngage(why)
  if not Dungeon.RaidFocus() then return end
  for _, unit in ipairs({ "boss1", "boss2", "boss3", "boss4", "boss5", "target" }) do
    local name, dead, player = ns.Core.UnitInfo(unit)
    if name and not dead and not player and bossNamed(name) then
      local fighting = unit ~= "target" or ns.Core.Plain(UnitAffectingCombat and UnitAffectingCombat("target"))
      if fighting then Dungeon.Engage(name, (why or "combat") .. " " .. unit); return end
    end
  end
end

-- Items on your lists a boss drops (only inside the current dungeon).
function Dungeon.BossItems(name)
  if not current or not name then return nil end
  local n = norm(name)
  for _, b in ipairs(bosses) do
    if norm(b.name) == n then return b.items end
  end
  return nil
end

function Dungeon.Killed(name)
  if not current then return end
  Dungeon.Seen(name)
  local n = norm(name)
  for _, b in ipairs(bosses) do
    if norm(b.name) == n and not killed[n] then
      killed[n] = true
      ns.Log.Add("dungeon", "boss died:", b.name)
      Dungeon.Refresh()
      return
    end
  end
end

local function makeRow(i)
  local r = CreateFrame("Button", nil, frame)
  r:SetHeight(ROW_H)
  r:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -26 - (i - 1) * ROW_H)
  r:SetPoint("RIGHT", frame, "RIGHT", -10, 0)
  r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  r.text:SetPoint("LEFT")
  r.text:SetPoint("RIGHT")
  r.text:SetJustifyH("LEFT")
  r.text:SetWordWrap(false)
  if ns.Glass.On() then ns.Glass.RowHighlight(r) end
  r:SetScript("OnEnter", function(self)
    if not self.itemID then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetHyperlink("item:" .. self.itemID)
    GameTooltip:Show()
  end)
  r:SetScript("OnLeave", function() GameTooltip:Hide() end)
  r:SetScript("OnClick", function(self)
    if self.itemID and IsModifiedClick and IsModifiedClick("CHATLINK") then
      local _, link = ns.Core.Item(self.itemID)
      if link and ChatEdit_InsertLink then ChatEdit_InsertLink(link) end
    end
  end)
  rows[i] = r
  return r
end

function Dungeon.Refresh()
  if not frame then return end
  if current then bosses, displayName = load(current) end
  if not frame:IsShown() then return end
  local lines = { { text = "|cff888888rank on|r " .. Lists.Legend() } }
  local skipped, need = 0, 0
  local focus = Dungeon.RaidFocus()
  for _, b in ipairs(bosses) do
    if focus and b.name ~= engaged then
      -- raid: only the boss you're fighting
    elseif #b.items > 0 then
      local dead = killed[norm(b.name)]
      lines[#lines + 1] = { text = dead and ("|cff777777" .. b.name .. " (dead)|r") or ("|cffffd100" .. b.name .. "|r") }
      for _, id in ipairs(b.items) do
        local have = ns.Core.Have(id)
        if Lists.NeededAny(id) then need = need + 1 end
        lines[#lines + 1] = {
          itemID = id,
          text = "   " .. Lists.Tag(id) .. " " .. ns.Core.ColoredName(id)
            .. ns.Core.HaveSuffix(id),
          dim = have or dead,
        }
      end
    else
      skipped = skipped + 1
    end
  end
  title:SetText(focus and engaged and ("BiS from " .. engaged) or ("BiS in " .. (displayName or current or "?")))
  if focus then
    skipped = 0
    if not engaged then
      lines[2] = { text = "|cff888888Raid: pull a boss to see what it drops for you. Turn off in /bis options.|r" }
    elseif #lines == 1 then
      lines[2] = { text = "|cff888888" .. engaged .. " drops nothing you still need.|r" }
    end
  elseif #wings > 1 and not wing then
    lines[#lines + 1] = { text = "|cff888888Showing every wing until you reach a known area or meet a boss. /bis wing to pick.|r" }
  end
  if not focus and (#lines == 1 or (#lines == 2 and #wings > 1 and not wing)) then
    lines[1] = { text = Sources.JournalAvailable() and "|cff888888Nothing from your lists drops here.|r"
      or "|cff888888No loot data for this dungeon yet. Install ForeverDungeonJournal, or drops you see are learned.|r" }
  end
  -- Keep the panel on screen: past MAX_ROWS, summarise the rest.
  local MAX_ROWS = 28
  if #lines > MAX_ROWS then
    local extra = #lines - (MAX_ROWS - 1)
    for i = #lines, MAX_ROWS, -1 do lines[i] = nil end
    lines[MAX_ROWS] = { text = "|cff888888+" .. extra .. " more lines - the Dungeons tab (/bis) has them all|r" }
  end
  for i, l in ipairs(lines) do
    local r = rows[i] or makeRow(i)
    r.text:SetText(l.text)
    r.text:SetAlpha(l.dim and 0.5 or 1)
    r.itemID = l.itemID
    r:Show()
  end
  for i = #lines + 1, #rows do rows[i]:Hide() end
  footer:SetText(skipped > 0 and ("|cff888888" .. skipped .. " other boss" .. (skipped > 1 and "es" or "") .. ": nothing for you|r") or "")
  frame:SetHeight(26 + #lines * ROW_H + (skipped > 0 and 22 or 10))
end

function Dungeon.Build()
  if frame then return end
  local glass = ns.Glass.On()
  frame = CreateFrame("Frame", "BisTrackerDungeonFrame", UIParent, (not glass and BackdropTemplateMixin) and "BackdropTemplate" or nil)
  frame:SetSize(WIDTH, 80)
  frame:SetFrameStrata("MEDIUM")
  if glass then
    ns.Glass.Panel(frame, 22)
  elseif frame.SetBackdrop then
    frame:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
      edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", tile = true, tileSize = 16, edgeSize = 14,
      insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    frame:SetBackdropColor(0, 0, 0, 0.8)
    frame:SetBackdropBorderColor(1, 0.82, 0, 0.8)
  end
  local pos = BisTrackerDB.panelPos
  if pos then frame:SetPoint(pos[1], UIParent, pos[1], pos[2], pos[3])
  else frame:SetPoint("RIGHT", UIParent, "RIGHT", -60, 120) end
  frame:SetMovable(true)
  frame:EnableMouse(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetClampedToScreen(true)
  frame:SetScript("OnDragStart", frame.StartMoving)
  frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local point, _, _, x, y = self:GetPoint()
    BisTrackerDB.panelPos = { point, x, y }
  end)
  title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  title:SetPoint("TOPLEFT", 10, glass and -5 or -8)
  title:SetPoint("RIGHT", -24, 0)
  title:SetJustifyH("LEFT")
  if glass then
    ns.Glass.CloseButton(frame):SetSize(18, 18)
  else
    local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    close:SetSize(22, 22)
    close:SetPoint("TOPRIGHT", 0, 0)
    close:SetScript("OnClick", function() frame:Hide() end)
  end
  footer = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  footer:SetPoint("BOTTOMLEFT", 10, 8)
  frame:SetScript("OnShow", Dungeon.Refresh)
  frame:Hide()
end

local function summary()
  local parts, n = {}, 0
  for _, b in ipairs(bosses) do
    if #b.items > 0 then
      local names = {}
      for _, id in ipairs(b.items) do
        if Lists.NeededAny(id) then names[#names + 1] = select(2, ns.Core.Item(id)) or ns.Core.ColoredName(id); n = n + 1 end
      end
      if #names > 0 then parts[#parts + 1] = "|cffffd100" .. b.name .. "|r: " .. table.concat(names, " ") end
    end
  end
  return n, parts
end

-- Chat summary of what's here for you, once per dungeon (per wing).
announce = function()
  local key = wing or current
  if not key or shownFor == key then return end
  if #wings > 1 and not wing then return end   -- wait until we know the wing
  local n, parts = summary()
  if n == 0 then return end
  shownFor = key
  if Dungeon.RaidFocus() then
    ns.Core.print(n .. " BiS item" .. (n > 1 and "s" or "") .. " in " .. key .. " from " .. #parts .. " boss"
      .. (#parts > 1 and "es" or "") .. ". The panel shows a boss's drops when you pull it.")
    return
  end
  ns.Core.print(n .. " BiS item" .. (n > 1 and "s" or "") .. " in " .. key .. ":")
  for _, p in ipairs(parts) do DEFAULT_CHAT_FRAME:AddMessage("   " .. p) end
end

function Dungeon.OnZone()
  local inst = Sources.CurrentInstance()
  if inst == current then Dungeon.OnSubzone(); return end
  current = inst
  wipe(killed)
  wing, wingWhy, shownFor, engaged = nil, nil, nil, nil
  raid = false
  if inst then
    local _, kind = IsInInstance()
    raid = ns.Core.Plain(kind) == "raid" or Sources.IsRaid(inst)
  end
  wings = inst and Sources.Wings(inst) or {}
  if #wings == 1 then wing = wings[1] end
  if not frame then return end
  if not inst then
    ns.Log.Add("zone", "left dungeon")
    frame:Hide()
    return
  end
  local known
  bosses, displayName, known = load(inst)
  if #wings > 1 then
    wing = Sources.WingForZone(inst, wings, (GetSubZoneText and GetSubZoneText()) or "")
    if wing then wingWhy = "sub-zone" end
    bosses, displayName = load(inst)
  end
  local n = summary()
  local withItems = 0
  for _, b in ipairs(bosses) do if #b.items > 0 then withItems = withItems + 1 end end
  ns.Log.Add("zone", "entered", inst, "| journal:", #wings > 1 and table.concat(wings, " / ") or (known and displayName or "none"),
    "| wing:", #wings > 1 and (wing or "unknown") or "-", "| bosses", #bosses, "with list items", withItems, "| still needed", n)
  if #wings > 1 and not wing then
    ns.Core.print(inst .. " has " .. #wings .. " wings in the journal (" .. table.concat(wings, ", ")
      .. "). Showing all until you reach a known area or meet a boss; |cffffd100/bis wing|r to pick.")
  end
  announce()
  if Dungeon.RaidFocus() then
    frame:Hide()   -- until you pull a boss with something for you
    Dungeon.CheckEngage("zone")
  elseif n > 0 then
    if BisTrackerDB.panel then frame:Show() end
  else
    frame:Hide()
  end
  Dungeon.Refresh()
end

-- Settings changed: enter the instance again (keeps kills).
function Dungeon.Reset()
  local k = {}
  for n in pairs(killed) do k[n] = true end
  current = nil
  Dungeon.OnZone()
  for n in pairs(k) do killed[n] = true end
  Dungeon.Refresh()
end

function Dungeon.Toggle()
  if not frame then return end
  if not current then
    ns.Core.print("you're not in a dungeon; showing the Dungeons tab instead.")
    ns.UI.Show("dungeons")
    return
  end
  if frame:IsShown() then
    frame:Hide()
    BisTrackerDB.panel = false
  else
    BisTrackerDB.panel = true
    frame:Show()
  end
end
