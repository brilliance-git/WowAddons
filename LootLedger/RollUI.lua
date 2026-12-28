local _, LL = ...
local CreateFrame = LL.Log.CreateFrame   -- scripts on our frames log their errors
local Glass = LL.Glass
local Roll, state = LL.Roll, LL.Roll.state

---------------------------------------------------------------------------
-- Roll window
---------------------------------------------------------------------------
local ROW_H = 16
local UI

local function BuildUI()
  local f = Glass.Window("LootLedgerRollFrame", "LootLedger roll", 300, 400)
  f:SetPoint("CENTER", 0, 0)
  f:SetFrameStrata("DIALOG")

  -- Item slot: drop an item here, or Alt+Click one anywhere.
  local slot = CreateFrame("Button", nil, f)
  slot:SetSize(36, 36)
  slot:SetPoint("TOPLEFT", 14, -32)
  slot.icon = slot:CreateTexture(nil, "ARTWORK")
  slot.icon:SetAllPoints()
  Glass.Inset(slot)
  Glass.Hover(slot, 0.2)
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
    if button == "RightButton" then Roll.AskClear() end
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
  local start = Glass.Button(f, "Start", 80)
  start:SetPoint("TOPLEFT", 14, -78)
  start:SetScript("OnClick", function()
    f.dur:ClearFocus() -- takes a timer value that was typed without Enter
    if state.active then Roll.Stop() else Roll.Start() end
  end)
  f.start = start

  local award = Glass.Button(f, "Award", 80)
  award:SetPoint("LEFT", start, "RIGHT", 6, 0)
  award:SetScript("OnClick", function()
    if Roll.Tie() then Roll.RerollTie() else Roll.Award() end
  end)
  f.award = award

  local clear = Glass.Button(f, "Clear", 80)
  clear:SetPoint("LEFT", award, "RIGHT", 6, 0)
  clear:SetScript("OnClick", Roll.AskClear)

  -- Options row
  local durLabel = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  durLabel:SetPoint("TOPLEFT", 16, -110)
  durLabel:SetText("Timer (s):")

  local dur = Glass.EditBox(f, 34, 18)
  dur:SetPoint("LEFT", durLabel, "RIGHT", 6, 0)
  dur:SetNumeric(true)
  dur:SetMaxLetters(3)
  dur:HookScript("OnEditFocusLost", function(self)
    LL.SetOption("duration", tonumber(self:GetText()) or 0)
    self:SetText(tostring(LL.db.duration))
  end)
  dur:SetScript("OnEnterPressed", dur.ClearFocus)
  f.dur = dur

  f.auto = Glass.Check(f, "Auto-trade", function(on) LL.SetOption("autoTrade", on) end)
  f.auto:SetPoint("LEFT", dur, "RIGHT", 14, 0)

  f.plus = Glass.Check(f, "Give +1", function(on)
    state.givePlus = on
    LL.Log.Add("roll", "give +1", on)
  end)
  f.plus:SetPoint("LEFT", f.auto.label, "RIGHT", 12, 0)
  f.plus:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText("An MS win counts as +1. Untick to give this item without one.", nil, nil, nil, nil, true)
    GameTooltip:Show()
  end)
  f.plus:SetScript("OnLeave", GameTooltip_Hide)

  f.whisper = Glass.Check(f, "Whisper winners I can't trade", function(on) LL.SetOption("whisper", on) end)
  f.whisper:SetPoint("TOPLEFT", 14, -128)

  -- Roll list
  local listBg = CreateFrame("Frame", nil, f)
  listBg:SetPoint("TOPLEFT", 12, -152)
  listBg:SetPoint("BOTTOMRIGHT", -12, 30)
  Glass.Inset(listBg)

  local scroll = Glass.Scroll(listBg, ROW_H * 2)
  scroll:SetPoint("TOPLEFT", 6, -6)
  scroll:SetPoint("BOTTOMRIGHT", -16, 6)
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
  Glass.Hover(row, 0.10)
  row.sel = row:CreateTexture(nil, "BACKGROUND")
  row.sel:SetAllPoints()
  row.sel:SetColorTexture(Glass.ACCENT[1], Glass.ACCENT[2], Glass.ACCENT[3], 0.25)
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
    LL.Log.Add("roll", "picked by hand:", state.selected or "nobody")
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
  UI.whisper:SetChecked(LL.db.whisper)
  UI.slot.icon:SetTexture(state.link and Icon(state.link) or nil)
  UI.itemText:SetText(state.link or "|cff888888No item loaded|r")
  UI.start:SetText(state.active and "Stop" or "Start")
  UI.start:SetEnabled(state.link ~= nil and not LL.db.shadow)
  UI.title:SetText(LL.db.shadow and "LootLedger roll |cff33ccff- shadow, only watching|r" or "LootLedger roll")
  UI.award:SetEnabled(state.link ~= nil and #state.rolls > 0 and not state.awardedTo and not LL.db.shadow)

  if state.active then
    if not state.endsAt then UI.status:SetText(LL.db.shadow and "Watching the roll" or "Rolling... (press Stop to close)") end
  elseif state.awardedTo then
    UI.status:SetText("|cff00ff00Awarded to " .. state.awardedTo .. "|r")
  elseif state.link then
    UI.status:SetText((#state.rolls > 0 and "Rolling closed" or "|cff888888" .. state.ledger.name .. "|r"))
  else
    UI.status:SetText("")
  end

  Roll.Sort()
  local names = Roll.Top()
  UI.award:SetText(Roll.Tie() and "Re-roll tie" or "Award")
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
  local soonest = LL.TradeTime.Soonest()
  UI.pending:SetText(owed > 0 and ("Still to trade: " .. owed .. (soonest and " (" .. LL.TradeTime.Short(soonest) .. ")" or "")) or "")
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
-- QuickRoll or Gargul while one is enabled, or both windows would open.
---------------------------------------------------------------------------
if HandleModifiedItemClick then
  hooksecurefunc("HandleModifiedItemClick", LL.Log.Guard("altClick", function(link)
    LL.Log.Debug("click", link, "alt", IsAltKeyDown(), "shift", IsShiftKeyDown(), "ctrl", IsControlKeyDown())
    if not (link and IsAltKeyDown() and not IsShiftKeyDown() and not IsControlKeyDown()) then return end
    if LL.QuickRollLoaded() or LL.GargulLoaded() then return end
    link = LL.FindItemLink(link)
    if link then Roll.SetItem(link) end
  end))
end
