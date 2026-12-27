local _, LL = ...
local CreateFrame = LL.Log.CreateFrame   -- scripts on our frames log their errors
local Roll, state = LL.Roll, LL.Roll.state

---------------------------------------------------------------------------
-- Roll window
---------------------------------------------------------------------------
local ROW_H = 16
local UI

local function BuildUI()
  local f = CreateFrame("Frame", "LootLedgerRollFrame", UIParent, "BackdropTemplate")
  f:SetSize(300, 380)
  f:SetPoint("CENTER", 0, 0)
  f:SetFrameStrata("DIALOG")
  f:SetBackdrop({
    bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true, tileSize = 16, edgeSize = 16,
    insets = { left = 4, right = 4, top = 4, bottom = 4 },
  })
  f:SetMovable(true)
  f:EnableMouse(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving)
  f:SetScript("OnDragStop", f.StopMovingOrSizing)
  f:SetClampedToScreen(true)
  f:Hide()
  tinsert(UISpecialFrames, "LootLedgerRollFrame") -- Esc closes it

  local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  title:SetPoint("TOP", 0, -10)
  title:SetText("LootLedger roll")

  local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
  close:SetPoint("TOPRIGHT", 2, 2)

  -- Item slot: drop an item here, or Alt+Click one anywhere.
  local slot = CreateFrame("Button", nil, f)
  slot:SetSize(36, 36)
  slot:SetPoint("TOPLEFT", 14, -32)
  slot.icon = slot:CreateTexture(nil, "ARTWORK")
  slot.icon:SetAllPoints()
  local border = slot:CreateTexture(nil, "BACKGROUND")
  border:SetTexture("Interface\\Buttons\\UI-EmptySlot")
  border:SetSize(58, 58)
  border:SetPoint("CENTER")
  slot:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  local function TakeCursorItem()
    local kind, _, link = GetCursorInfo()
    if kind == "item" and link then
      ClearCursor()
      Roll.SetItem(link)
      return true
    end
  end
  slot:SetScript("OnReceiveDrag", TakeCursorItem)
  slot:SetScript("OnClick", function(_, button)
    if TakeCursorItem() then return end
    if button == "RightButton" then Roll.Clear() end
  end)
  slot:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    if state.link then
      GameTooltip:SetHyperlink(state.link)
    else
      GameTooltip:SetText("Drop an item here")
      GameTooltip:AddLine("or Alt+Click an item in your bags / a chat link", 1, 1, 1)
    end
    GameTooltip:Show()
  end)
  slot:SetScript("OnLeave", GameTooltip_Hide)
  f.slot = slot

  local itemText = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  itemText:SetPoint("TOPLEFT", slot, "TOPRIGHT", 10, -2)
  itemText:SetWidth(222)
  itemText:SetJustifyH("LEFT")
  itemText:SetWordWrap(false)
  f.itemText = itemText

  local status = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  status:SetPoint("TOPLEFT", itemText, "BOTTOMLEFT", 0, -6)
  status:SetWidth(222)
  status:SetJustifyH("LEFT")
  status:SetWordWrap(false)
  f.status = status

  -- Buttons row 1
  local start = LL.W.Button(f, "Start", 80)
  start:SetPoint("TOPLEFT", 14, -78)
  start:SetScript("OnClick", function() if state.active then Roll.Stop() else Roll.Start() end end)
  f.start = start

  local award = LL.W.Button(f, "Award", 80)
  award:SetPoint("LEFT", start, "RIGHT", 6, 0)
  award:SetScript("OnClick", Roll.Award)
  f.award = award

  local clear = LL.W.Button(f, "Clear", 80)
  clear:SetPoint("LEFT", award, "RIGHT", 6, 0)
  clear:SetScript("OnClick", Roll.Clear)

  -- Options row
  local durLabel = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  durLabel:SetPoint("TOPLEFT", 16, -110)
  durLabel:SetText("Timer (s):")

  local dur = CreateFrame("EditBox", nil, f, "InputBoxTemplate")
  dur:SetSize(30, 18)
  dur:SetPoint("LEFT", durLabel, "RIGHT", 8, 0)
  dur:SetAutoFocus(false)
  dur:SetNumeric(true)
  dur:SetMaxLetters(3)
  dur:SetScript("OnEditFocusLost", function(self)
    LL.db.duration = tonumber(self:GetText()) or 0
    self:SetText(tostring(LL.db.duration))
  end)
  dur:SetScript("OnEnterPressed", dur.ClearFocus)
  dur:SetScript("OnEscapePressed", dur.ClearFocus)
  f.dur = dur

  local auto = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
  auto:SetSize(22, 22)
  auto:SetPoint("LEFT", dur, "RIGHT", 14, 0)
  auto:SetScript("OnClick", function(self) LL.db.autoTrade = self:GetChecked() and true or false end)
  local autoLabel = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  autoLabel:SetPoint("LEFT", auto, "RIGHT", 2, 0)
  autoLabel:SetText("Auto-trade")
  f.auto = auto

  local plus = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
  plus:SetSize(22, 22)
  plus:SetPoint("LEFT", autoLabel, "RIGHT", 10, 0)
  plus:SetScript("OnClick", function(self) state.givePlus = self:GetChecked() and true or false end)
  plus:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText("An MS win counts as +1. Untick to give this item without one.", nil, nil, nil, nil, true)
    GameTooltip:Show()
  end)
  plus:SetScript("OnLeave", GameTooltip_Hide)
  local plusLabel = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  plusLabel:SetPoint("LEFT", plus, "RIGHT", 2, 0)
  plusLabel:SetText("Give +1")
  f.plus = plus

  -- Roll list
  local listBg = CreateFrame("Frame", nil, f, "BackdropTemplate")
  listBg:SetPoint("TOPLEFT", 12, -132)
  listBg:SetPoint("BOTTOMRIGHT", -12, 30)
  listBg:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true, tileSize = 16, edgeSize = 12,
    insets = { left = 3, right = 3, top = 3, bottom = 3 },
  })
  listBg:SetBackdropColor(0, 0, 0, 0.5)

  local scroll = CreateFrame("ScrollFrame", "LootLedgerRollScroll", listBg, "UIPanelScrollFrameTemplate")
  scroll:SetPoint("TOPLEFT", 6, -6)
  scroll:SetPoint("BOTTOMRIGHT", -26, 6)
  local content = CreateFrame("Frame", nil, scroll)
  content:SetSize(200, 1)
  scroll:SetScrollChild(content)
  scroll:SetScript("OnSizeChanged", function(self, w) content:SetWidth(w) end)
  f.content = content
  f.rows = {}

  local pending = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  pending:SetPoint("BOTTOMLEFT", 16, 12)
  f.pending = pending

  local hint = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  hint:SetPoint("BOTTOMRIGHT", -16, 12)
  hint:SetText("Click a name to pick by hand")

  return f
end

local function GetRow(i)
  local row = UI.rows[i]
  if row then return row end
  row = CreateFrame("Button", nil, UI.content)
  row:SetHeight(ROW_H)
  row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
  row:SetPoint("RIGHT", UI.content, "RIGHT")
  row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
  row.sel = row:CreateTexture(nil, "BACKGROUND")
  row.sel:SetAllPoints()
  row.sel:SetColorTexture(1, 0.82, 0, 0.25)
  row.value = LL.W.Label(row, "")
  row.value:SetPoint("RIGHT", -4, 0)
  row.plus = LL.W.Label(row, "")
  row.plus:SetPoint("RIGHT", -80, 0)
  row.name = LL.W.Label(row, "")
  row.name:SetPoint("LEFT", 4, 0)
  row.name:SetPoint("RIGHT", -110, 0)
  row.name:SetWordWrap(false)
  row:SetScript("OnClick", function(self)
    if state.awardedTo then return end
    state.selected = (state.selected ~= self.who) and self.who or nil
    LL.Refresh()
  end)
  UI.rows[i] = row
  return row
end

local function Icon(link)
  local instant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
  return instant and (select(5, instant(link))) or "Interface\\Icons\\INV_Misc_QuestionMark"
end

local function Update()
  if not UI or not UI:IsShown() then return end
  if not UI.dur:HasFocus() then UI.dur:SetText(tostring(LL.db.duration)) end
  UI.auto:SetChecked(LL.db.autoTrade)
  UI.plus:SetChecked(state.givePlus)
  UI.slot.icon:SetTexture(state.link and Icon(state.link) or nil)
  UI.itemText:SetText(state.link or "|cff888888No item loaded|r")
  UI.start:SetText(state.active and "Stop" or "Start")
  UI.start:SetEnabled(state.link ~= nil)
  UI.award:SetEnabled(state.link ~= nil and #state.rolls > 0 and not state.awardedTo)

  if state.active then
    if not state.endsAt then UI.status:SetText("Rolling... (press Stop to close)") end
  elseif state.awardedTo then
    UI.status:SetText("|cff00ff00Awarded to " .. state.awardedTo .. "|r")
  elseif state.link then
    UI.status:SetText((#state.rolls > 0 and "Rolling closed" or "|cff888888" .. state.ledger.name .. "|r"))
  else
    UI.status:SetText("")
  end

  Roll.Sort()
  local names = Roll.Top()
  for i, r in ipairs(state.rolls) do
    local row = GetRow(i)
    row.who = r.name
    row.name:SetText(LL.ClassColored(r.name, r.class))
    row.plus:SetText(r.plus > 0 and ("|cffffd100+" .. r.plus .. "|r") or "|cff888888+0|r")
    if r.spec then
      local txt = r.spec .. "  " .. r.roll
      row.value:SetText(i <= #names and ("|cff00ff00" .. txt .. "|r") or txt) -- first place, ties included
    else
      row.value:SetText(("|cff888888%d (%d-%d)|r"):format(r.roll, r.low, r.high))
    end
    row.name:SetAlpha(r.spec and 1 or 0.5)
    row.sel:SetShown(state.selected == r.name)
    row:Show()
  end
  for i = #state.rolls + 1, #UI.rows do UI.rows[i]:Hide() end
  UI.content:SetHeight(math.max(1, #state.rolls * ROW_H))

  local owed = #LL.Trade.Owed()
  UI.pending:SetText(owed > 0 and ("Still to trade: " .. owed) or "")
end
table.insert(LL.refreshers, Update)

function Roll.ShowTimeLeft(s)
  if UI then UI.status:SetText(("Rolling... %ds left"):format(s)) end
end

function Roll.ShowWindow()
  UI = UI or BuildUI()
  UI:Show()
  Update()
end

function Roll.ToggleWindow()
  if UI and UI:IsShown() then UI:Hide() else Roll.ShowWindow() end
end

---------------------------------------------------------------------------
-- Alt+Click any item (bags, loot window, chat link) to load it. Left to
-- QuickRoll while that addon is enabled, or both windows would open.
---------------------------------------------------------------------------
if HandleModifiedItemClick then
  hooksecurefunc("HandleModifiedItemClick", LL.Log.Guard("altClick", function(link)
    if not (link and IsAltKeyDown() and not IsShiftKeyDown() and not IsControlKeyDown()) then return end
    if LL.QuickRollLoaded() then return end
    link = LL.FindItemLink(link)
    if link then Roll.SetItem(link) end
  end))
end
