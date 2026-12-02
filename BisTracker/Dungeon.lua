-- BiS Tracker: the dungeon panel. Inside a dungeon it lists the bosses that
-- drop something on your lists, with those items, and greys bosses out as
-- they die. Mousing over a boss also lists its BiS drops (Tooltip.lua).

local ADDON, ns = ...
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
local shownFor         -- instance we already printed the summary for

local norm = function(s) return Sources.Norm(s) end

-- Are we inside a dungeon?
function Dungeon.Active() return current ~= nil end

-- Leave out items you've outgrown on every list (see Lists.Outgrown).
local function relevant(list)
  local out = {}
  for _, b in ipairs(list or {}) do
    local items = {}
    for _, id in ipairs(b.items) do if Lists.Relevant(id) then items[#items + 1] = id end end
    out[#out + 1] = { name = b.name, items = items }
  end
  return out
end

local function load(inst)
  local raw, dn, known = Sources.Dungeon(inst)
  return relevant(raw), dn, known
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
  for _, b in ipairs(bosses) do
    if #b.items > 0 then
      local dead = killed[norm(b.name)]
      lines[#lines + 1] = { text = dead and ("|cff777777" .. b.name .. " (dead)|r") or ("|cffffd100" .. b.name .. "|r") }
      for _, id in ipairs(b.items) do
        local have = ns.Core.Have(id)
        if Lists.NeededAny(id) then need = need + 1 end
        lines[#lines + 1] = {
          itemID = id,
          text = "   " .. Lists.Tag(id) .. " " .. ns.Core.ColoredName(id)
            .. (have and " |cff40ff40(have)|r" or ""),
          dim = have or dead,
        }
      end
    else
      skipped = skipped + 1
    end
  end
  title:SetText("BiS in " .. (displayName or current or "?"))
  if #lines == 1 then
    lines[1] = { text = Sources.JournalAvailable() and "|cff888888Nothing from your lists drops here.|r"
      or "|cff888888No loot data for this dungeon yet. Install ForeverDungeonJournal, or drops you see are learned.|r" }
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
  frame = CreateFrame("Frame", "BisTrackerDungeonFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
  frame:SetSize(WIDTH, 80)
  frame:SetFrameStrata("MEDIUM")
  if frame.SetBackdrop then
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
  title:SetPoint("TOPLEFT", 10, -8)
  title:SetPoint("RIGHT", -24, 0)
  title:SetJustifyH("LEFT")
  local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
  close:SetSize(22, 22)
  close:SetPoint("TOPRIGHT", 0, 0)
  close:SetScript("OnClick", function() frame:Hide() end)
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

function Dungeon.OnZone()
  local inst = Sources.CurrentInstance()
  if inst == current then return end
  current = inst
  wipe(killed)
  if not frame then return end
  if not inst then
    ns.Log.Add("zone", "left dungeon")
    frame:Hide()
    return
  end
  local known
  bosses, displayName, known = load(inst)
  local n, parts = summary()
  local withItems = 0
  for _, b in ipairs(bosses) do if #b.items > 0 then withItems = withItems + 1 end end
  ns.Log.Add("zone", "entered", inst, "| journal match:", known and displayName or "none",
    "| bosses", #bosses, "with list items", withItems, "| still needed", n)
  if n > 0 then
    if shownFor ~= inst then
      shownFor = inst
      ns.Core.print(n .. " BiS item" .. (n > 1 and "s" or "") .. " in " .. inst .. ":")
      for _, p in ipairs(parts) do DEFAULT_CHAT_FRAME:AddMessage("   " .. p) end
    end
    if BisTrackerDB.panel then frame:Show() end
  else
    frame:Hide()
  end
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
