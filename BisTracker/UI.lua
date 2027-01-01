-- BiS Tracker: the main window.
--   BiS:      just the BiS pick(s) per slot, both lists side by side.
--   Compare:  every item on both lists, slot by slot, with what you have and who drops it.
--   Dungeons: every dungeon that drops something on your lists, most needed first.
--   Import (/bis import): paste a list (item IDs, links, Wowhead URLs or item names).

local ADDON, ns = ...
local CreateFrame = ns.Log.CreateFrame   -- scripts on our frames log their errors
local Lists, Sources = ns.Lists, ns.Sources
local UI = {}
ns.UI = UI

local W, H = 660, 500
local CELL_H, TEXT_H = 30, 16
local SLOT_W = 84
local frame, scroll, content, tabs, colHead, emptyText
local cells, textRows = {}, {}
local importFrame

local Glass = ns.Glass
local function smallButton(parent, text, w, h) return Glass.SmallButton(parent, text, w, h) end

local function itemTooltip(self)
  if not self.itemID then return end
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:SetHyperlink("item:" .. self.itemID)
  if self.li then
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("Shift-click: link   Ctrl-click: move up   Right-click: remove", 0.6, 0.6, 0.6)
  end
  GameTooltip:Show()
end

local function itemClick(self, button)
  local id = self.itemID
  if not id then return end
  if button == "RightButton" and self.li then
    ns.Core.RemoveItem(self.li, id)
    ns.Core.print("removed " .. ns.Core.ColoredName(id) .. " from " .. Lists.Colored(self.li)
      .. " (|cffffd100/bis add " .. self.li .. " " .. id .. "|r puts it back)")
  elseif IsModifiedClick and IsModifiedClick("CHATLINK") then
    local _, link = ns.Core.Item(id)
    if link and ChatEdit_InsertLink then ChatEdit_InsertLink(link) end
  elseif IsControlKeyDown() and self.li then
    ns.Core.MoveItem(self.li, id, -1)
  end
end

---------------------------------------------------------------------------
-- Compare tab: one row per item rank per slot, list 1 left, list 2 right
---------------------------------------------------------------------------

local function makeCell(i)
  local c = { }
  local row = CreateFrame("Frame", nil, content)
  row:SetHeight(CELL_H)
  c.row = row
  c.slot = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  c.slot:SetPoint("TOPLEFT", 2, -3)
  c.slot:SetWidth(SLOT_W - 4)
  c.slot:SetJustifyH("LEFT")
  c.line = row:CreateTexture(nil, "BACKGROUND")
  c.line:SetColorTexture(1, 1, 1, 0.08)
  c.line:SetPoint("TOPLEFT")
  c.line:SetPoint("TOPRIGHT")
  c.line:SetHeight(1)
  c.band = row:CreateTexture(nil, "BACKGROUND", nil, -1)   -- zebra stripe per slot
  c.band:SetAllPoints()
  c.band:SetColorTexture(1, 1, 1, 0.025)
  -- Click the slot name to fold the slot away (remembered, shared by the
  -- BiS and Compare tabs).
  c.fold = CreateFrame("Button", nil, row)
  c.fold:SetPoint("TOPLEFT", 0, 0)
  c.fold:SetSize(SLOT_W, CELL_H)
  c.fold:SetScript("OnClick", function(self)
    if not self.key then return end
    local col = BisTrackerDB.collapsed
    col[self.key] = not col[self.key] or nil
    UI.Refresh()
  end)
  c.side = {}
  for li = 1, Lists.COUNT do
    local b = CreateFrame("Button", nil, row)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:SetHeight(CELL_H)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetSize(24, 24)
    b.icon:SetPoint("LEFT", 0, 0)
    b.name = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.name:SetPoint("TOPLEFT", b.icon, "TOPRIGHT", 4, 0)
    b.name:SetPoint("RIGHT", b, "RIGHT", -2, 0)
    b.name:SetJustifyH("LEFT")
    b.name:SetWordWrap(false)
    b.sub = b:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    b.sub:SetPoint("BOTTOMLEFT", b.icon, "BOTTOMRIGHT", 4, 0)
    b.sub:SetPoint("RIGHT", b, "RIGHT", -2, 0)
    b.sub:SetJustifyH("LEFT")
    b.sub:SetWordWrap(false)
    if Glass.On() then Glass.RowHighlight(b) else b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD") end
    b:SetScript("OnEnter", itemTooltip)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    b:SetScript("OnClick", itemClick)
    c.side[li] = b
  end
  cells[i] = c
  return c
end

local function fillSide(b, li, id, rank, of, slot, noRank, note)
  local tier = id and Lists.data[li].tiers and Lists.data[li].tiers[id]
  b.li, b.itemID = li, id
  if not id then
    b.icon:Hide(); b.name:SetText(""); b.sub:SetText(""); b:EnableMouse(false)
    return
  end
  b:EnableMouse(true)
  local _, _, _, icon = ns.Core.Item(id)
  b.icon:SetTexture(icon or "Interface\\Icons\\INV_Misc_QuestionMark")
  b.icon:Show()
  local have = ns.Core.Have(id)
  local outgrown = Lists.Outgrown(li, id)
  local short = Lists.ShortRank({ rank = rank, of = of, tier = tier })
  local prefix = (short and not noRank) and ("|cff888888" .. short .. "|r ") or ""
  b.name:SetText(prefix .. ns.Core.ColoredName(id) .. ns.Core.HaveSuffix(id) .. (note or "")
    .. (outgrown and (ns.Core.Have(outgrown) and " |cff888888(have better)|r"
      or " |cff888888(your Valor upgrade is better)|r") or ""))
  b:SetAlpha(outgrown and 0.45 or 1)
  b.sub:SetText(Sources.Describe(id) or "source unknown")
  b.icon:SetDesaturated(have and true or false)
end

-- How many of these items you have: "3/16".
local function haveCount(ids)
  local n = 0
  for _, id in ipairs(ids) do if ns.Core.Have(id) then n = n + 1 end end
  return n .. "/" .. #ids
end

-- A list's BiS picks in one slot (keeps rank info for fillSide).
local function bisInSlot(li, slot)
  local out = {}
  for _, id in ipairs(Lists.InSlot(li, slot)) do
    if Lists.IsBiS(li, id) then out[#out + 1] = id end
  end
  return out
end

-- Dungeon targets tab: what to farm in 5-mans for each slot of list li. The
-- built-in lists mark them from the sims ("dungeon pick" in the tier: the
-- best-simming 5-man boss drop that isn't a rare epic; two for rings and
-- trinkets). Lists without those marks use their highest-ranked items the
-- journal says drop from a 5-man boss. Only upgrades are kept: not ones you
-- have, and not ones below gear you own (Lists.Outgrown, with two worn for
-- rings and trinkets), whatever the "hide lower" option says.
local function upgrade(li, id)
  if ns.Core.Have(id) or Lists.ValorFor(id) then return false end
  local was = Lists.filterEnabled
  Lists.filterEnabled = true
  local better = Lists.Outgrown(li, id)
  Lists.filterEnabled = was
  return not better
end

local function dungeonTargets(li, slot)
  local ids = Lists.InSlot(li, slot)
  local tiers = Lists.data[li].tiers or {}
  local want = (slot == "FINGER" or slot == "TRINKET") and 2 or 1
  local out, tagged = {}, false
  for _, id in ipairs(Lists.data[li].items) do
    if (tiers[id] or ""):find("dungeon pick", 1, true) then tagged = true; break end
  end
  for _, id in ipairs(ids) do
    local hit
    if tagged then hit = (tiers[id] or ""):find("dungeon pick", 1, true) else hit = Sources.FromDungeon(id) end
    if hit and #out < want and upgrade(li, id) then out[#out + 1] = id end
  end
  return out
end

-- Every BiS pick on a list.
local function allBiS(li)
  local out = {}
  for _, slot in ipairs(Lists.SLOT_ORDER) do
    for _, id in ipairs(bisInSlot(li, slot)) do out[#out + 1] = id end
  end
  return out
end

-- Compare (every item) and BiS (only the BiS picks) share this layout.
-- Leave out items ranked below something you have (Lists.Outgrown), unless
-- "Show hidden" is on. Returns the kept items and how many were left out.
local function visible(li, ids)
  if BisTrackerDB.showHidden then return ids, 0 end
  local out, hidden = {}, 0
  for _, id in ipairs(ids) do
    if Lists.Outgrown(li, id) then hidden = hidden + 1 else out[#out + 1] = id end
  end
  return out, hidden
end

-- One spec's full list (the sub-tab picked above it), one item per row. With
-- targets, only its dungeon targets per slot (Dungeon targets tab).
local function showSlots(li, targets)
  wipe(UI.sections)
  local width = content:GetWidth()
  local colW = width - SLOT_W - 6
  local _, hidden = visible(li, Lists.data[li].items)
  if targets then
    local all = {}
    for _, slot in ipairs(Lists.SLOT_ORDER) do
      for _, id in ipairs(dungeonTargets(li, slot)) do all[#all + 1] = id end
    end
    hidden = 0
    colHead[1]:SetText("|cff888888" .. #all .. " dungeon upgrade" .. (#all == 1 and "" or "s") .. "|r")
  else
    colHead[1]:SetText("|cff888888" .. haveCount(Lists.data[li].items) .. " have"
      .. (hidden > 0 and (", " .. hidden .. " hidden") or "") .. "|r")
  end
  colHead[2]:SetText("")
  local anyOutgrown = hidden > 0
  if BisTrackerDB.showHidden then
    for _, id in ipairs(Lists.data[li].items) do if Lists.Outgrown(li, id) then anyOutgrown = true; break end end
  end
  frame.showHidden:SetText(BisTrackerDB.showHidden and "Hide lower" or ("Show hidden" .. (hidden > 0 and (" (" .. hidden .. ")") or "")))
  frame.showHidden:SetEnabled(anyOutgrown or BisTrackerDB.showHidden)
  local n, y = 0, 0
  local function row(i, slotText, foldKey, line)
    n = n + 1
    local c = cells[n] or makeCell(n)
    c.row:ClearAllPoints()
    c.row:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -y)
    c.row:SetWidth(width)
    c.row:SetHeight(CELL_H)
    c.fold:SetHeight(CELL_H)
    c.fold.key = foldKey
    c.slot:SetText(slotText)
    c.line:SetShown(line)
    for k = 2, Lists.COUNT do c.side[k]:Hide() end
    local side = c.side[1]
    side:ClearAllPoints()
    side:SetPoint("TOPLEFT", c.row, "TOPLEFT", SLOT_W, 0)
    side:SetWidth(colW)
    side:Show()
    c.row:Show()
    y = y + CELL_H
    return side
  end
  for _, slot in ipairs(Lists.SLOT_ORDER) do
    local ids = targets and dungeonTargets(li, slot) or visible(li, Lists.InSlot(li, slot))
    local full = Lists.InSlot(li, slot)
    local function rankOf(id) for r, x in ipairs(full) do if x == id then return r end end end
    local key = (targets and "target:" or "slot:") .. slot
    if #ids > 0 then
      UI.sections[#UI.sections + 1] = key
      if BisTrackerDB.collapsed[key] then
        -- Folded: one row with the top item and how many more there are.
        local side = row(1, "|cffaaaaaa[+]|r " .. Lists.SLOT_NAME[slot], key, true)
        local more = #ids > 1 and (" |cff888888(+" .. (#ids - 1) .. " more)|r") or nil
        fillSide(side, li, ids[1], rankOf(ids[1]) or 1, #full, slot, false, more)
      else
        for i, id in ipairs(ids) do
          local side = row(i, i == 1 and ("|cffaaaaaa[-]|r " .. Lists.SLOT_NAME[slot]) or "", i == 1 and key or nil, i == 1)
          fillSide(side, li, id, rankOf(id) or i, #full, slot, false)
        end
      end
    end
  end
  for i = n + 1, #cells do cells[i].row:Hide() end
  emptyText:SetShown(n == 0)
  local hasSeed = #ns.Core.Specs() > 0
  if targets then
    emptyText:SetText("No dungeon upgrades left: what you have beats every dungeon target on this list.")
  else emptyText:SetText("No items yet. Type |cffffd100/bis import " .. li .. "|r and paste a list:\n"
    .. "item IDs, item links, Wowhead item URLs, or a gear table copied from a guide."
    .. (hasSeed and "\n|cffffd100/bis reset confirm|r loads the built-in guide lists (Prot, Arms and Fury)." or "")) end
  local allClosed = #UI.sections > 0
  for _, k in ipairs(UI.sections) do if not BisTrackerDB.collapsed[k] then allClosed = false end end
  frame.collapseAll:SetText(allClosed and "Expand all" or "Collapse all")
  content:SetHeight(math.max(1, y))
end

---------------------------------------------------------------------------
-- Dungeons tab: text rows
---------------------------------------------------------------------------

-- Dungeons tab: click a dungeon's name to fold it away. Remembered per character.
local function toggleSection(self)
  if not self.section then return itemClick(self, "LeftButton") end
  local c = BisTrackerDB.collapsed
  c[self.section] = not c[self.section] or nil
  UI.Refresh()
end

local function makeTextRow(i)
  local r = CreateFrame("Button", nil, content)
  r:SetHeight(TEXT_H)
  r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  r.text:SetPoint("LEFT", 4, 0)
  r.text:SetPoint("RIGHT")
  r.text:SetJustifyH("LEFT")
  r.text:SetWordWrap(false)
  if Glass.On() then Glass.RowHighlight(r) end
  r:SetScript("OnEnter", itemTooltip)
  r:SetScript("OnLeave", function() GameTooltip:Hide() end)
  r:SetScript("OnClick", function(self, button)
    if self.section then toggleSection(self) else itemClick(self, button) end
  end)
  r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  textRows[i] = r
  return r
end

local function sectionHeader(key, text)
  local closed = BisTrackerDB.collapsed[key]
  return { section = key, text = (closed and "|cffaaaaaa[+]|r " or "|cffaaaaaa[-]|r ") .. text }
end

UI.sections = {}   -- section keys shown on the current tab, for Collapse all

local function showDungeons()
  local lines = {}
  local all = Sources.AllDungeons()
  wipe(UI.sections)
  lines[#lines + 1] = { text = "|cff888888Rank on|r " .. Lists.Legend()
    .. "  |cff888888(BiS, then 2, 3...)  -  click a name to collapse|r" }
  lines[#lines + 1] = { text = "" }

  -- Top dungeons: where your remaining upgrades are, BiS weighted highest.
  local function counts(d)
    local per = {}
    for li = 1, Lists.COUNT do per[#per + 1] = Lists.Colored(li, tostring(d.perList[li])) end
    return "|cffffd100" .. d.bis .. " BiS|r, |cffffffff" .. d.second .. " #2|r, |cffaaaaaa"
      .. d.need .. " total|r  |cff888888[|r" .. table.concat(per, " |cff888888|||r ") .. "|cff888888]|r"
  end
  if #all > 0 then
    UI.sections[#UI.sections + 1] = "__top"
    local mode = BisTrackerDB.dungeonMode
    local what = mode == "raids" and "raids" or mode == "dungeons" and "dungeons" or "dungeons and raids"
    lines[#lines + 1] = sectionHeader("__top", "|cffffd100Top " .. what .. " for you|r  |cff888888(most BiS drops you need, then #2 picks, then total)|r")
    if not BisTrackerDB.collapsed.__top then
      for i = 1, math.min(5, #all) do
        local d = all[i]
        lines[#lines + 1] = { text = "    |cffffffff" .. i .. ".|r " .. d.name .. (d.raid and " |cffff8040[raid]|r" or "")
          .. (d.level and ("  |cff888888(" .. d.level .. ")|r") or "") .. "  -  " .. counts(d) }
      end
    end
    lines[#lines + 1] = { text = "" }
  end

  for _, d in ipairs(all) do
    UI.sections[#UI.sections + 1] = d.name
    lines[#lines + 1] = sectionHeader(d.name, "|cffffd100" .. d.name .. "|r" .. (d.raid and " |cffff8040[raid]|r" or "") .. (d.level and ("  |cff888888(" .. d.level .. ")|r") or "")
      .. "  -  " .. counts(d))
    for _, b in ipairs(BisTrackerDB.collapsed[d.name] and {} or d.bosses) do
      lines[#lines + 1] = { text = "    |cffffffff" .. b.name .. "|r" }
      for _, id in ipairs(b.items) do
        local have = ns.Core.Have(id)
        lines[#lines + 1] = { itemID = id, dim = have,
          text = "        " .. Lists.Tag(id) .. " " .. ns.Core.ColoredName(id) .. ns.Core.HaveSuffix(id) }
      end
    end
    lines[#lines + 1] = { text = "" }
  end
  -- Items no journal boss drops, grouped by where the guide says they come
  -- from, each group collapsible, best quality first.
  local seen, groups = {}, {}
  for li = 1, Lists.COUNT do
    for _, id in ipairs(Lists.data[li].items) do
      if not Sources.For(id) and not seen[id] and Lists.ShownInDungeons(id) then
        seen[id] = true
        local cat = Sources.Guide(id) or "Unknown"
        groups[cat] = groups[cat] or {}
        table.insert(groups[cat], id)
      end
    end
  end
  local CAT_ORDER = { "Boss", "Dungeon trash", "Crafted", "Quest", "Reputation", "Vendor", "PvP", "World drop", "Unknown" }
  local CAT_NAME = { Boss = "Boss drops (not in the journal)", ["Dungeon trash"] = "Dungeon trash drops",
    Crafted = "Crafted", Quest = "Quest rewards", Reputation = "Reputation", Vendor = "Vendor / currency",
    PvP = "PvP", ["World drop"] = "World drops", Unknown = "Source unknown" }
  for _, cat in ipairs(CAT_ORDER) do
    local ids = groups[cat]
    if ids then
      Sources.SortByQuality(ids)
      local key = "__cat_" .. cat
      UI.sections[#UI.sections + 1] = key
      local need = 0
      for _, id in ipairs(ids) do if Lists.NeededAny(id) then need = need + 1 end end
      lines[#lines + 1] = sectionHeader(key, "|cffffd100" .. CAT_NAME[cat] .. "|r  -  "
        .. (need > 0 and ("|cffffffff" .. need .. " needed|r") or "|cff40ff40all collected|r"))
      for _, id in ipairs(BisTrackerDB.collapsed[key] and {} or ids) do
        local have = ns.Core.Have(id)
        local _, text = Sources.Guide(id)
        lines[#lines + 1] = { itemID = id, dim = have,
          text = "    " .. Lists.Tag(id) .. " " .. ns.Core.ColoredName(id) .. ns.Core.HaveSuffix(id)
            .. (text and ("  |cff888888" .. text .. "|r") or "") }
      end
      lines[#lines + 1] = { text = "" }
    end
  end
  for i, l in ipairs(lines) do
    local r = textRows[i] or makeTextRow(i)
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -(i - 1) * TEXT_H)
    r:SetWidth(content:GetWidth())
    r.text:SetText(l.text)
    r.text:SetAlpha(l.dim and 0.5 or 1)
    r.itemID, r.li, r.section = l.itemID, nil, l.section
    r:Show()
  end
  for i = #lines + 1, #textRows do textRows[i]:Hide() end
  emptyText:SetShown(#lines == 0)
  emptyText:SetText("Your lists are empty. Type |cffffd100/bis import 1|r to add one.")
  local allClosed = #UI.sections > 0
  for _, k in ipairs(UI.sections) do if not BisTrackerDB.collapsed[k] then allClosed = false end end
  frame.collapseAll:SetText(allClosed and "Expand all" or "Collapse all")
  content:SetHeight(math.max(1, #lines * TEXT_H))
end

function UI.Refresh()
  if not (frame and frame:IsShown()) then return end
  local tab = BisTrackerDB.tab
  for k, t in pairs(tabs) do
    Glass.Select(t, k == tab)
  end
  if not tabs[tab] then tab = "compare"; BisTrackerDB.tab = tab end
  for li = 1, Lists.COUNT do colHead[li]:SetShown(tab ~= "dungeons") end
  -- Spec sub-tabs: list 1 (Prot), then every spec list 2 can be (Arms, Fury).
  -- Picking Arms or Fury makes it list 2, the one tooltips and glows use.
  local names = { (ns.Core.Spec(1)) }
  local specs = ns.Core.Specs()
  if #specs > 0 then for _, n in ipairs(specs) do names[#names + 1] = n end else names[2] = Lists.Name(2) end
  local view = BisTrackerDB.view == 2 and 2 or 1
  for k, b in ipairs(frame.specTabs) do
    local name = names[k]
    b:SetShown(tab ~= "dungeons" and name ~= nil and name ~= "")
    if name then
      b.specName, b.li = name, (k == 1) and 1 or 2
      b:SetText(name)
      Glass.Select(b, (k == 1 and view == 1) or (k > 1 and view == 2 and name == (ns.Core.Spec())))
    end
  end
  -- The built-in lists have a raid and a pre-raid order.
  local _, stage = ns.Core.Spec(view)
  local staged = tab ~= "dungeons" and stage ~= nil
  frame.stage:SetShown(staged)
  frame.stage:SetText(stage == "prebis" and "Order: Pre-raid" or "Order: Raid")
  for li = 1, Lists.COUNT do
    colHead[li]:ClearAllPoints()
    colHead[li]:SetPoint("LEFT", staged and frame.stage or frame.specTabs[3], "RIGHT", 10, 0)
  end
  -- Dungeons: next to the panel button. BiS / Compare: above the slot names
  -- (the top row is full there; the Dungeons tab's mode button sits here).
  frame.collapseAll:ClearAllPoints()
  if tab == "dungeons" then
    frame.collapseAll:SetSize(96, 22)
    frame.collapseAll:SetPoint("RIGHT", frame.panelBtn, "LEFT", -4, 0)
  else
    frame.collapseAll:SetSize(SLOT_W - 4, 20)
    frame.collapseAll:SetPoint("TOPLEFT", 14, -56)
  end
  frame.collapseAll:Show()
  frame.showHidden:SetShown(tab == "compare")
  frame.mode:SetShown(tab == "dungeons")
  local MODE_TEXT = { dungeons = "Showing: Dungeons", raids = "Showing: Raids", all = "Showing: Both" }
  frame.mode:SetText(MODE_TEXT[BisTrackerDB.dungeonMode] or MODE_TEXT.all)
  if tab == "dungeons" then
    for _, c in ipairs(cells) do c.row:Hide() end
    showDungeons()
  else
    for _, r in ipairs(textRows) do r:Hide() end
    showSlots(view, tab == "targets")
  end
  -- Footer: BiS progress per list; a warning only when something's missing.
  local parts = {}
  for li = 1, Lists.COUNT do parts[#parts + 1] = Lists.Colored(li) .. " BiS " .. haveCount(allBiS(li)) end
  local status = table.concat(parts, "   ")
  if not Sources.JournalAvailable() then
    status = status .. "   |cffff8040ForeverDungeonJournal not installed: boss drops only from what you've seen|r"
  end
  frame.status:SetText(status)
end

---------------------------------------------------------------------------
-- Import dialog
---------------------------------------------------------------------------

local function buildImport()
  local f = Glass.Window("BisTrackerImportFrame", UIParent, "")
  f:SetSize(460, 440)
  f:SetPoint("CENTER")
  f:SetFrameStrata("DIALOG")
  f:SetMovable(true)
  f:EnableMouse(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving)
  f:SetScript("OnDragStop", f.StopMovingOrSizing)

  local nameLabel = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  nameLabel:SetPoint("TOPLEFT", 14, -34)
  nameLabel:SetText("List name:")
  f.name = CreateFrame("EditBox", nil, f, "InputBoxTemplate")
  f.name:SetSize(200, 20)
  f.name:SetPoint("LEFT", nameLabel, "RIGHT", 10, 0)
  f.name:SetAutoFocus(false)
  f.name:SetMaxLetters(30)

  local help = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  help:SetPoint("TOPLEFT", 14, -58)
  help:SetPoint("RIGHT", -14, 0)
  help:SetJustifyH("LEFT")
  help:SetText("One item per line, best first within each slot. Item IDs, Wowhead item URLs, item links "
    .. "(shift-click items while this box has focus) or a gear table copied from a guide page all work. "
    .. "\"Off Hand: 871\" puts an item in a slot; \"; Great\" at the end labels its tier. "
    .. "Lines starting with # are ignored. Saving replaces the whole list.")

  local sf = CreateFrame("ScrollFrame", "BisTrackerImportScroll", f, "UIPanelScrollFrameTemplate")
  sf:SetPoint("TOPLEFT", 14, -124)
  sf:SetPoint("BOTTOMRIGHT", -34, 46)
  local bg = f:CreateTexture(nil, "BACKGROUND")
  bg:SetColorTexture(0, 0, 0, 0.5)
  bg:SetPoint("TOPLEFT", sf, -4, 4)
  bg:SetPoint("BOTTOMRIGHT", sf, 4, -4)
  f.box = CreateFrame("EditBox", nil, sf)
  f.box:SetMultiLine(true)
  f.box:SetAutoFocus(false)
  f.box:SetFontObject(ChatFontNormal)
  f.box:SetWidth(400)
  f.box:SetMaxLetters(0)
  f.box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  sf:SetScrollChild(f.box)
  sf:SetScript("OnMouseDown", function() f.box:SetFocus() end)

  local save = smallButton(f, "Save", 100, 22)
  save:SetPoint("BOTTOMRIGHT", -14, 14)
  save:SetScript("OnClick", function()
    local ids, missed, slots, tiers = Lists.Parse(f.box:GetText(), Sources.ResolveName)
    -- An empty box would wipe the list: ask for a second click first.
    if #ids == 0 and #f.list.items > 0 and not f.confirmEmpty then
      f.confirmEmpty = true
      ns.Core.print("|cffff8040that would empty " .. Lists.Colored(f.li, f.list.name) .. "|cffff8040.|r Click Save again to do it, or Cancel.")
      return
    end
    f.confirmEmpty = nil
    if not ns.Core.SetList(f.li, f.name:GetText(), ids, slots, tiers, f.list) then return end
    ns.Log.Add("import", "list", f.li, "saved", #ids, "items, unmatched", #missed, missed)
    ns.Core.print(Lists.Colored(f.li, f.list.name) .. ": saved " .. #ids .. " items.")
    if #missed > 0 then
      ns.Core.print("|cffff8040couldn't match " .. #missed .. " line(s)|r (use the item ID or a link for these):")
      for i = 1, math.min(8, #missed) do DEFAULT_CHAT_FRAME:AddMessage("   " .. missed[i]) end
      if #missed > 8 then DEFAULT_CHAT_FRAME:AddMessage("   ...and " .. (#missed - 8) .. " more") end
    end
    f:Hide()
  end)
  local cancel = smallButton(f, "Cancel", 100, 22)
  cancel:SetPoint("RIGHT", save, "LEFT", -6, 0)
  cancel:SetScript("OnClick", function() f:Hide() end)
  local clear = smallButton(f, "Clear", 70, 22)
  clear:SetPoint("BOTTOMLEFT", 14, 14)
  clear:SetScript("OnClick", function() f.box:SetText(""); f.box:SetFocus() end)

  -- Shift-clicking an item while the box has focus pastes its link.
  local function onLink(link)
    if f:IsShown() and f.box:HasFocus() and type(link) == "string" then f.box:Insert(link .. "\n") end
  end
  -- Blizzard's own code calls ChatFrameUtil.InsertLink on this client;
  -- ChatEdit_InsertLink is only a leftover alias, so hooking that catches nothing.
  if ChatFrameUtil and ChatFrameUtil.InsertLink then
    hooksecurefunc(ChatFrameUtil, "InsertLink", ns.Log.Guard("chatInsertLink", onLink))
  elseif ChatEdit_InsertLink then
    hooksecurefunc("ChatEdit_InsertLink", ns.Log.Guard("chatInsertLink", onLink))
  end
  tinsert(UISpecialFrames, "BisTrackerImportFrame")   -- Escape closes it
  f:SetScript("OnHide", function() f.confirmEmpty = nil end)
  f:Hide()
  return f
end

function UI.Import(li)
  importFrame = importFrame or buildImport()
  importFrame.li = li
  importFrame.list = Lists.data[li]   -- Save goes here even if you switch spec or order meanwhile
  importFrame.title:SetText("Import " .. Lists.Name(li))
  importFrame.name:SetText(Lists.Name(li))
  importFrame.box:SetText(Lists.Format(Lists.data[li], function(id)
    local name = (C_Item and C_Item.GetItemInfo or GetItemInfo)(id)
    return name
  end))
  importFrame:Show()
  importFrame.box:SetFocus()
end

---------------------------------------------------------------------------
-- Window
---------------------------------------------------------------------------

function UI.Build()
  if frame then return end
  frame = Glass.Window("BisTrackerFrame", UIParent, "BiS Tracker")
  frame:SetSize(W, H)
  local pos = BisTrackerDB.windowPos
  if pos then frame:SetPoint(pos[1], UIParent, pos[1], pos[2], pos[3]) else frame:SetPoint("CENTER") end
  frame:SetMovable(true)
  frame:EnableMouse(true)
  frame:SetClampedToScreen(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", frame.StartMoving)
  frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local point, _, _, x, y = self:GetPoint()
    BisTrackerDB.windowPos = { point, x, y }
  end)
  tinsert(UISpecialFrames, "BisTrackerFrame")   -- Escape closes it
  -- Options button in the title bar, left of the close button.
  local opt = smallButton(frame, "Options", 60, 18)
  opt:SetPoint("TOPRIGHT", frame, "TOPRIGHT", Glass.On() and -27 or -30, -3)
  opt:SetScript("OnClick", function() ns.Options.Toggle() end)
  frame.version = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  frame.version:SetPoint("LEFT", frame.title, "RIGHT", 6, 0)
  local meta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
  frame.version:SetText(meta and ("v" .. (meta(ADDON, "Version") or "")) or "")

  -- Tabs on the left, window actions on the right.
  tabs = {}
  local prev
  for _, t in ipairs({ { "compare", "Compare", 90 }, { "targets", "Dungeon targets", 118 }, { "dungeons", "Dungeons", 90 } }) do
    local b = smallButton(frame, t[2], t[3], 22)
    if prev then b:SetPoint("LEFT", prev, "RIGHT", 4, 0) else b:SetPoint("TOPLEFT", 14, -30) end
    b:SetScript("OnClick", function() BisTrackerDB.tab = t[1]; UI.Refresh() end)
    tabs[t[1]] = b
    prev = b
  end

  -- Compare tab: one sub-tab per spec (Prot, Arms, Fury), all always shown.
  frame.specTabs = {}
  for k = 1, 3 do
    local b = smallButton(frame, "", 80, 20)
    b:SetPoint("TOPLEFT", 14 + SLOT_W + (k - 1) * 84, -56)
    b:SetScript("OnClick", function(self)
      if self.li == 2 and self.specName ~= (ns.Core.Spec()) then ns.Core.SetSpec(self.specName, true) end
      BisTrackerDB.view = self.li
      UI.Refresh()
    end)
    frame.specTabs[k] = b
  end

  frame.stage = smallButton(frame, "", 110, 20)
  frame.stage:SetPoint("LEFT", frame.specTabs[3], "RIGHT", 10, 0)
  frame.stage:SetScript("OnClick", function()
    local _, stage = ns.Core.Spec(BisTrackerDB.view == 2 and 2 or 1)
    ns.Core.SetStage(stage == "prebis" and "raid" or "prebis", true)
    UI.Refresh()
  end)
  frame.stage:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine("Raid or pre-raid order", 1, 1, 1)
    GameTooltip:AddLine("Raid: every item, ordered in raid gear. Pre-raid: only gear you can get before raids, "
      .. "ordered in pre-raid gear. Tooltips, glows and the dungeon panel follow it.", nil, nil, nil, true)
    GameTooltip:Show()
  end)
  frame.stage:SetScript("OnLeave", function() GameTooltip:Hide() end)

  local panel = smallButton(frame, "Dungeon panel", 110, 22)
  frame.panelBtn = panel
  panel:SetPoint("TOPRIGHT", -14, -30)
  panel:SetScript("OnClick", function() ns.Dungeon.Toggle() end)

  -- Fold every section (dungeons, or slots on BiS / Compare), or open them all.
  frame.collapseAll = smallButton(frame, "Collapse all", 96, 22)
  frame.collapseAll:SetPoint("RIGHT", panel, "LEFT", -4, 0)
  frame.collapseAll:SetScript("OnClick", function()
    local c, allClosed = BisTrackerDB.collapsed, true
    for _, k in ipairs(UI.sections) do if not c[k] then allClosed = false end end
    for _, k in ipairs(UI.sections) do c[k] = (not allClosed) or nil end
    UI.Refresh()
  end)

  -- BiS and Compare tabs: items ranked below gear you have are hidden; this
  -- brings them back (dimmed, "(have better)"). Same as /bis hidden.
  frame.showHidden = smallButton(frame, "Show hidden", 112, 22)
  frame.showHidden:SetPoint("RIGHT", panel, "LEFT", -4, 0)
  frame.showHidden:SetScript("OnClick", function() UI.ToggleHidden() end)

  -- Dungeons tab: dungeons, raids, or both (/bis dungeons | raids | both).
  frame.mode = smallButton(frame, "Showing: Both", 140, 20)
  frame.mode:SetPoint("TOPLEFT", 14, -56)
  frame.mode:SetScript("OnClick", function()
    local NEXT = { all = "dungeons", dungeons = "raids", raids = "all" }
    UI.SetDungeonMode(NEXT[BisTrackerDB.dungeonMode] or "dungeons", true)
  end)

  scroll = CreateFrame("ScrollFrame", "BisTrackerScroll", frame, "UIPanelScrollFrameTemplate")
  scroll:SetPoint("TOPLEFT", 14, -80)
  scroll:SetPoint("BOTTOMRIGHT", -34, 30)
  content = CreateFrame("Frame", nil, scroll)
  content:SetSize(W - 50, 1)
  scroll:SetScrollChild(content)

  colHead = {}
  for li = 1, Lists.COUNT do
    colHead[li] = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    colHead[li]:SetPoint("LEFT", frame.specTabs[3], "RIGHT", 10, 0)
    colHead[li]:SetJustifyH("LEFT")
  end
  emptyText = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  emptyText:SetPoint("CENTER", scroll, "CENTER")
  emptyText:SetWidth(W - 100)

  frame.status = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  frame.status:SetPoint("BOTTOMLEFT", 16, 10)

  frame:SetScript("OnShow", UI.Refresh)
  frame:Hide()
end

function UI.Frame() return frame end

function UI.Show(tab)
  if tab then BisTrackerDB.tab = tab end
  if frame:IsShown() then UI.Refresh() else frame:Show() end   -- OnShow refreshes
end

function UI.SetDungeonMode(mode, quiet)
  BisTrackerDB.dungeonMode = mode
  if not quiet then
    ns.Core.print("Dungeons tab and /bis where now show " .. (mode == "raids" and "raids only"
      or mode == "dungeons" and "dungeons only (no raids)" or "dungeons and raids") .. ".")
  end
  if frame and frame:IsShown() then UI.Refresh() else ns.UI.Show("dungeons") end
end

function UI.ToggleHidden()
  BisTrackerDB.showHidden = not BisTrackerDB.showHidden
  UI.Refresh()
  return BisTrackerDB.showHidden
end

function UI.Toggle()
  if frame:IsShown() then frame:Hide() else UI.Show() end
end
