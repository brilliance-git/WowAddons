local _, RP = ...
local CreateFrame = RP.Log.CreateFrame   -- scripts on our frames log their errors

---------------------------------------------------------------------------
-- Widget helpers (shared with MailUI.lua)
---------------------------------------------------------------------------
local W = {}
RP.W = W

function W.Button(parent, text, w, h)
  local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
  b:SetSize(w, h or 22)
  b:SetText(text)
  return b
end

function W.EditBox(parent, w)
  local e = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
  e:SetSize(w, 20)
  e:SetAutoFocus(false)
  e:SetScript("OnEscapePressed", e.ClearFocus)
  return e
end

function W.Label(parent, text, template)
  local fs = parent:CreateFontString(nil, "OVERLAY", template or "GameFontHighlightSmall")
  fs:SetText(text or "")
  fs:SetJustifyH("LEFT")
  return fs
end

-- A scrolling list of fixed-height rows. makeRow(row) builds a row once; fill(row, i) updates it.
function W.List(parent, width, rowH, makeRow)
  local sf = CreateFrame("ScrollFrame", nil, parent, "UIPanelScrollFrameTemplate")
  local child = CreateFrame("Frame", nil, sf)
  child:SetSize(width, 1)
  sf:SetScrollChild(child)
  local list = { sf = sf, child = child, rows = {} }
  list.empty = W.Label(sf, "", "GameFontDisableSmall")
  list.empty:SetPoint("TOP", 0, -12)
  function list:Fill(n, fill, emptyText)
    for i = 1, n do
      local r = self.rows[i]
      if not r then
        r = CreateFrame("Frame", nil, child)
        r:SetSize(width, rowH)
        r:SetPoint("TOPLEFT", 0, -(i - 1) * rowH)
        local bg = r:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(1, 1, 1, (i % 2 == 0) and 0.05 or 0)
        makeRow(r)
        self.rows[i] = r
      end
      r:Show()
      fill(r, i)
    end
    for i = n + 1, #self.rows do self.rows[i]:Hide() end
    child:SetHeight(math.max(1, n * rowH))
    self.empty:SetText(n == 0 and (emptyText or "") or "")
  end
  return list
end

local function Col(row, x, w, justify)
  local fs = W.Label(row, "")
  fs:SetPoint("LEFT", x, 0)
  fs:SetWidth(w)
  fs:SetJustifyH(justify or "LEFT")
  fs:SetWordWrap(false)
  return fs
end

local function Header(parent, cols)
  for _, c in ipairs(cols) do
    local fs = W.Label(parent, c[1], "GameFontNormalSmall")
    fs:SetPoint("TOPLEFT", c[2] + 4, 0)
    fs:SetWidth(c[3])
    fs:SetJustifyH(c[4] or "LEFT")
  end
end

local function ShortDate(ts) return ts and date("%m/%d %H:%M", ts) or "" end

---------------------------------------------------------------------------
-- Main window
---------------------------------------------------------------------------
local FW, FH = 660, 480
local LW = FW - 58 -- list width

local f = CreateFrame("Frame", "RaidPotFrame", UIParent, "BasicFrameTemplateWithInset")
f:SetSize(FW, FH)
f:SetPoint("CENTER")
f:SetFrameStrata("HIGH")
f:SetMovable(true)
f:SetClampedToScreen(true)
f:EnableMouse(true)
f:RegisterForDrag("LeftButton")
f:SetScript("OnDragStart", f.StartMoving)
f:SetScript("OnDragStop", f.StopMovingOrSizing)
f:Hide()
tinsert(UISpecialFrames, "RaidPotFrame")

local title = f.TitleText or W.Label(f, "", "GameFontNormal")
if not f.TitleText then title:SetPoint("TOP", 0, -5) end
title:SetText("RaidPot")

-- Ledger header
local prevBtn = W.Button(f, "<", 24)
prevBtn:SetPoint("TOPLEFT", 14, -30)
local nextBtn = W.Button(f, ">", 24)
nextBtn:SetPoint("LEFT", prevBtn, "RIGHT", 2, 0)
local ledgerName = W.Label(f, "", "GameFontNormalLarge")
ledgerName:SetPoint("LEFT", nextBtn, "RIGHT", 8, 0)
ledgerName:SetWidth(250)
ledgerName:SetWordWrap(false)
prevBtn:SetScript("OnClick", function() RP.CycleLedger(-1) end)
nextBtn:SetScript("OnClick", function() RP.CycleLedger(1) end)

local deleteBtn = W.Button(f, "Delete", 64)
deleteBtn:SetPoint("TOPRIGHT", -14, -30)
local archiveBtn = W.Button(f, "Archive", 80)
archiveBtn:SetPoint("RIGHT", deleteBtn, "LEFT", -4, 0)
local newBtn = W.Button(f, "New week", 90)
newBtn:SetPoint("RIGHT", archiveBtn, "LEFT", -4, 0)
local editBtn = W.Button(f, "Edit", 54)
editBtn:SetPoint("RIGHT", newBtn, "LEFT", -4, 0)

-- Edit dialog: group name + raid date
local edit = CreateFrame("Frame", "RaidPotEditDialog", UIParent, "BasicFrameTemplateWithInset")
edit:SetSize(320, 160)
edit:SetPoint("CENTER", 0, 80)
edit:SetFrameStrata("DIALOG")
edit:EnableMouse(true)
edit:Hide()
tinsert(UISpecialFrames, "RaidPotEditDialog")
do
  local t = edit.TitleText or W.Label(edit, "", "GameFontNormal")
  if not edit.TitleText then t:SetPoint("TOP", 0, -5) end
  t:SetText("Edit ledger")
end
local gLabel = W.Label(edit, "Group name", "GameFontNormalSmall")
gLabel:SetPoint("TOPLEFT", 18, -36)
local groupBox = W.EditBox(edit, 280)
groupBox:SetPoint("TOPLEFT", 22, -50)
local dLabel = W.Label(edit, "Raid date", "GameFontNormalSmall")
dLabel:SetPoint("TOPLEFT", 18, -78)
local dateBox = W.EditBox(edit, 110)
dateBox:SetPoint("TOPLEFT", 22, -92)
local dHint = W.Label(edit, "e.g. 12/18, 2026-12-18, Dec 18", "GameFontDisableSmall")
dHint:SetPoint("LEFT", dateBox, "RIGHT", 10, 0)
local preview = W.Label(edit, "", "GameFontHighlightSmall")
preview:SetPoint("TOPLEFT", 18, -118)
preview:SetWidth(200)
local saveBtn = W.Button(edit, "Save", 80)
saveBtn:SetPoint("BOTTOMRIGHT", -14, 12)

local function EditPreview()
  local ts = RP.ParseDate(dateBox:GetText())
  local g = strtrim(groupBox:GetText())
  if not ts then
    preview:SetText("|cffff5555Can't read that date.|r")
  elseif g == "" then
    preview:SetText("|cffff5555Enter a group name.|r")
  else
    preview:SetText("|cff888888Becomes:|r " .. g .. " - " .. date("%b %d", ts))
  end
  saveBtn:SetEnabled(ts ~= nil and g ~= "")
end
groupBox:SetScript("OnTextChanged", EditPreview)
dateBox:SetScript("OnTextChanged", EditPreview)

local function EditSave()
  local ts = RP.ParseDate(dateBox:GetText())
  if not ts then return RP.Error("Can't read that date. Try 12/18 or 2026-12-18.") end
  if RP.EditLedger(edit.ledger, groupBox:GetText(), ts) then edit:Hide() end
end
saveBtn:SetScript("OnClick", EditSave)
groupBox:SetScript("OnEnterPressed", EditSave)
dateBox:SetScript("OnEnterPressed", EditSave)
groupBox:SetScript("OnTabPressed", function() dateBox:SetFocus() dateBox:HighlightText() end)
dateBox:SetScript("OnTabPressed", function() groupBox:SetFocus() groupBox:HighlightText() end)

editBtn:SetScript("OnClick", function()
  local L = RP.Current()
  if not L then return end
  edit.ledger = L
  groupBox:SetText(RP.GroupOf(L))
  dateBox:SetText(date("%Y-%m-%d", RP.RaidDate(L)))
  edit:Show()
  groupBox:SetFocus()
  groupBox:HighlightText()
  EditPreview()
end)

StaticPopupDialogs["RAIDPOT_NEW"] = {
  text = "Group name for this week's ledger\n(the date is added for you):",
  button1 = "Create", button2 = CANCEL,
  hasEditBox = true, timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
  OnShow = function(self)
    local eb = self.editBox or self.EditBox
    local list = RP.Ledgers(true)
    local last = list[#list]
    if eb then eb:SetText(last and RP.GroupOf(last) or "") eb:HighlightText() eb:SetFocus() end
  end,
  OnAccept = function(self)
    local eb = self.editBox or self.EditBox
    if eb then RP.NewLedger(eb:GetText()) end
  end,
  EditBoxOnEnterPressed = function(self)
    RP.NewLedger(self:GetText())
    self:GetParent():Hide()
  end,
  EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
}

StaticPopupDialogs["RAIDPOT_DELETE"] = {
  text = "Delete the ledger '%s'?\nIts items, sales and payout history are lost, and it no longer counts in the account totals. Archive it to keep it.",
  button1 = DELETE, button2 = CANCEL,
  timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
  OnAccept = function(_, data) RP.DeleteLedger(data) end,
}

newBtn:SetScript("OnClick", function() StaticPopup_Show("RAIDPOT_NEW") end)
deleteBtn:SetScript("OnClick", function()
  local L = RP.Current()
  if L then StaticPopup_Show("RAIDPOT_DELETE", L.name, nil, L) end
end)
archiveBtn:SetScript("OnClick", function()
  local L = RP.Current()
  if L then RP.SetArchived(L, not L.archived) end
end)

-- Summary line
local summary = W.Label(f, "", "GameFontHighlight")
summary:SetPoint("TOPLEFT", 18, -88)
summary:SetWidth(FW - 36)

-- Tabs
local tabs, tabButtons, activeTab = {}, {}, "items"
local function ShowTab(key)
  activeTab = key
  for k, frame in pairs(tabs) do frame:SetShown(k == key) end
  for k, b in pairs(tabButtons) do
    if k == key then b:LockHighlight() else b:UnlockHighlight() end
  end
  RP.Refresh()
end

local tabOrder = { { "items", "Items" }, { "roster", "Roster" }, { "money", "Money" }, { "account", "Account" }, { "export", "Export" } }
for i, t in ipairs(tabOrder) do
  local b = W.Button(f, t[2], 90)
  b:SetPoint("TOPLEFT", 14 + (i - 1) * 94, -60)
  b:SetScript("OnClick", function() ShowTab(t[1]) end)
  tabButtons[t[1]] = b
  local c = CreateFrame("Frame", nil, f)
  c:SetPoint("TOPLEFT", 14, -108)
  c:SetPoint("BOTTOMRIGHT", -14, 10)
  c:Hide()
  tabs[t[1]] = c
end

---------------------------------------------------------------------------
-- Items tab
---------------------------------------------------------------------------
do
  local c = tabs.items
  Header(c, { { "Item", 0, 280 }, { "Qty", 290, 40 }, { "Sold", 340, 60 }, { "Earned", 405, 90 } })

  local list = W.List(c, LW, 22, function(r)
    r.linkBtn = CreateFrame("Button", nil, r)
    r.linkBtn:SetPoint("LEFT", 4, 0)
    r.linkBtn:SetSize(280, 20)
    r.link = W.Label(r.linkBtn, "")
    r.link:SetAllPoints()
    r.link:SetWordWrap(false)
    r.linkBtn:SetScript("OnEnter", function(self)
      if self.itemLink then
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetHyperlink(self.itemLink)
        GameTooltip:Show()
      end
    end)
    r.linkBtn:SetScript("OnLeave", GameTooltip_Hide)
    r.qty = Col(r, 290, 40)
    r.sold = Col(r, 340, 60)
    r.net = Col(r, 405, 100)
    r.del = W.Button(r, "X", 24, 20)
    r.del:SetPoint("RIGHT", -2, 0)
    r.keep = W.Button(r, "Keep", 60, 20)
    r.keep:SetPoint("RIGHT", r.del, "LEFT", -2, 0)
  end)
  list.sf:SetPoint("TOPLEFT", 0, -16)
  list.sf:SetPoint("BOTTOMRIGHT", -26, 58)

  local hint = W.Label(c, "Shift-click an item (or drag one here), set the quantity, then Add.", "GameFontDisableSmall")
  hint:SetPoint("BOTTOMLEFT", 6, 34)

  local linkBox = W.EditBox(c, 320)
  linkBox:SetPoint("BOTTOMLEFT", 8, 6)
  local qtyLabel = W.Label(c, "Qty")
  qtyLabel:SetPoint("LEFT", linkBox, "RIGHT", 10, 0)
  local qtyBox = W.EditBox(c, 40)
  qtyBox:SetNumeric(true)
  qtyBox:SetText("1")
  qtyBox:SetPoint("LEFT", qtyLabel, "RIGHT", 8, 0)
  local addBtn = W.Button(c, "Add", 70)
  addBtn:SetPoint("LEFT", qtyBox, "RIGHT", 8, 0)

  local pendingLink
  local function SetLink(link)
    pendingLink = link
    linkBox:SetText(link)
    linkBox:ClearFocus()
    qtyBox:SetFocus()
    qtyBox:HighlightText()
  end
  local function DoAdd()
    local link = pendingLink or RP.FindItemLink(linkBox:GetText())
    if not link then return RP.Error("Shift-click or drag an item into the box first.") end
    RP.AddItem(RP.Current(), link, tonumber(qtyBox:GetText()) or 1)
    pendingLink = nil
    linkBox:SetText("")
    qtyBox:SetText("1")
    qtyBox:ClearFocus()
  end
  addBtn:SetScript("OnClick", DoAdd)
  qtyBox:SetScript("OnEnterPressed", DoAdd)
  linkBox:SetScript("OnEnterPressed", DoAdd)
  linkBox:SetScript("OnTextChanged", function(self, user) if user then pendingLink = nil end end)

  -- Shift-click: while the Items tab is open, item links go into our box
  -- (unless you're typing in chat)
  local function TakeLink(text)
    if not (c:IsVisible() and type(text) == "string" and text:find("|Hitem:", 1, true)) then return end
    local chat = ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow()
    if chat and chat:HasFocus() and not linkBox:HasFocus() then return end
    local link = RP.FindItemLink(text)
    if link then SetLink(link) end
  end
  if ChatEdit_InsertLink then hooksecurefunc("ChatEdit_InsertLink", RP.Log.Guard("insertLink", TakeLink)) end
  if HandleModifiedItemClick then
    hooksecurefunc("HandleModifiedItemClick", RP.Log.Guard("itemClick", function(link)
      if IsModifiedClick and IsModifiedClick("CHATLINK") then TakeLink(link) end
    end))
  end

  -- Drag and drop from bags
  local function TakeCursor()
    local kind, _, link = GetCursorInfo()
    if kind == "item" and link then
      ClearCursor()
      SetLink(link)
    end
  end
  for _, frame in ipairs({ c, list.sf, linkBox }) do
    frame:EnableMouse(true)
    frame:SetScript("OnReceiveDrag", TakeCursor)
    if frame ~= linkBox then frame:SetScript("OnMouseUp", TakeCursor) end
  end
  linkBox:HookScript("OnMouseDown", TakeCursor)

  c.Update = function(L)
    local items = L and L.items or {}
    list:Fill(#items, function(r, i)
      local it = items[i]
      r.linkBtn.itemLink = it.link
      r.link:SetText(it.link or it.name)
      r.qty:SetText(it.qty)
      if it.kept then
        r.sold:SetText("|cff888888kept|r")
      elseif it.sold >= it.qty then
        r.sold:SetText("|cff33ff33" .. it.sold .. "/" .. it.qty .. "|r")
      else
        r.sold:SetText(it.sold .. "/" .. it.qty)
      end
      r.net:SetText((it.net or 0) > 0 and RP.Money(it.net) or "")
      r.keep:SetText(it.kept and "Sell" or "Keep")
      r.keep:SetScript("OnClick", function() it.kept = not it.kept RP.Refresh() end)
      r.del:SetScript("OnClick", function() RP.RemoveItem(L, i) end)
    end, L and "No items yet. Shift-click or drag items in below." or "Click 'New week' to start a ledger.")
  end
end

---------------------------------------------------------------------------
-- Roster tab
---------------------------------------------------------------------------
do
  local c = tabs.roster
  Header(c, { { "Name", 0, 230 }, { "Share", 240, 100 }, { "Paid", 345, 100 }, { "Owed", 450, 100 } })

  local list = W.List(c, LW, 22, function(r)
    r.name = Col(r, 4, 230)
    r.share = Col(r, 240, 100)
    r.paid = Col(r, 345, 100)
    r.owed = Col(r, 450, 70)
    r.del = W.Button(r, "X", 24, 20)
    r.del:SetPoint("RIGHT", -2, 0)
    r.keep = W.Button(r, "Keep", 52, 20)
    r.keep:SetPoint("RIGHT", r.del, "LEFT", -2, 0)
    r.keep:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:SetText("Keep: this person still counts for a share, but it isn't mailed (yours, or paid another way).", nil, nil, nil, nil, true)
      GameTooltip:Show()
    end)
    r.keep:SetScript("OnLeave", GameTooltip_Hide)
  end)
  list.sf:SetPoint("TOPLEFT", 0, -16)
  list.sf:SetPoint("BOTTOMRIGHT", -26, 36)

  local snap = W.Button(c, "Snapshot raid", 120)
  snap:SetPoint("BOTTOMLEFT", 4, 6)
  snap:SetScript("OnClick", function() RP.Snapshot(RP.Current()) end)

  local nameBox = W.EditBox(c, 180)
  nameBox:SetPoint("LEFT", snap, "RIGHT", 20, 0)
  local addBtn = W.Button(c, "Add person", 90)
  addBtn:SetPoint("LEFT", nameBox, "RIGHT", 6, 0)
  local function DoAdd()
    local L = RP.Current()
    if not L then return RP.Error("Create a ledger first.") end
    local name = strtrim(nameBox:GetText())
    if name == "" then return end
    if RP.AddMember(L, name, RP.IsMe(name)) then RP.Refresh() else RP.Error(name .. " is already on the roster.") end
    nameBox:SetText("")
  end
  addBtn:SetScript("OnClick", DoAdd)
  nameBox:SetScript("OnEnterPressed", DoAdd)
  local tip = W.Label(c, "Full name: First Last", "GameFontDisableSmall")
  tip:SetPoint("LEFT", addBtn, "RIGHT", 8, 0)

  c.Update = function(L, t)
    local roster = L and L.roster or {}
    list:Fill(#roster, function(r, i)
      local m = roster[i]
      local owed = RP.Owed(L, m, t.each)
      r.name:SetText(m.name .. (m.keep and " |cff888888(keeps share)|r" or ""))
      r.share:SetText(RP.Money(t.each))
      r.paid:SetText((m.paid or 0) > 0 and RP.Money(m.paid) or "|cff8888880|r")
      r.owed:SetText(owed > 0 and ("|cffffd100" .. RP.Money(owed) .. "|r") or "|cff33ff33-|r")
      r.keep:SetText(m.keep and "Pay" or "Keep")
      r.keep:SetScript("OnClick", function() m.keep = not m.keep RP.Refresh() end)
      r.del:SetScript("OnClick", function() RP.RemoveMember(L, i) end)
    end, L and "Nobody yet. Click 'Snapshot raid' while in your raid." or "Click 'New week' to start a ledger.")
  end
end

---------------------------------------------------------------------------
-- Money tab: sales, income, expenses, payouts
---------------------------------------------------------------------------
do
  local c = tabs.money
  Header(c, { { "When", 0, 80 }, { "What", 90, 340 }, { "Amount", 440, 110 } })

  local list = W.List(c, LW, 20, function(r)
    r.when = Col(r, 4, 80)
    r.what = Col(r, 90, 340)
    r.amount = Col(r, 440, 110)
    r.del = W.Button(r, "X", 24, 18)
    r.del:SetPoint("RIGHT", -2, 0)
  end)
  list.sf:SetPoint("TOPLEFT", 0, -16)
  list.sf:SetPoint("BOTTOMRIGHT", -26, 62)

  -- Raid bank: held back from the pot before the split
  local bankLabel = W.Label(c, "Keep for raid bank")
  bankLabel:SetPoint("BOTTOMLEFT", 6, 38)
  local bankBox = W.EditBox(c, 80)
  bankBox:SetPoint("LEFT", bankLabel, "RIGHT", 10, 0)
  local bankSet = W.Button(c, "Set", 46)
  bankSet:SetPoint("LEFT", bankBox, "RIGHT", 6, 0)
  local bankAll = W.Button(c, "Whole pot", 80)
  bankAll:SetPoint("LEFT", bankSet, "RIGHT", 4, 0)
  local bankOff = W.Button(c, "Off", 46)
  bankOff:SetPoint("LEFT", bankAll, "RIGHT", 4, 0)
  local bankState = W.Label(c, "")
  bankState:SetPoint("LEFT", bankOff, "RIGHT", 10, 0)
  bankState:SetWidth(220)
  bankState:SetWordWrap(false)
  local function DoBank(str)
    if not RP.SetBank(RP.Current(), str) then return end
    bankBox:SetText("")
    bankBox:ClearFocus()
  end
  bankSet:SetScript("OnClick", function() DoBank(bankBox:GetText()) end)
  bankBox:SetScript("OnEnterPressed", function() DoBank(bankBox:GetText()) end)
  bankAll:SetScript("OnClick", function() DoBank("all") end)
  bankOff:SetScript("OnClick", function() DoBank("off") end)
  bankBox:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText("A share like 25%, or an amount like 50g. It comes off the pot first; the rest is split over the roster.", nil, nil, nil, nil, true)
    GameTooltip:Show()
  end)
  bankBox:SetScript("OnLeave", GameTooltip_Hide)

  local amtLabel = W.Label(c, "Amount")
  amtLabel:SetPoint("BOTTOMLEFT", 6, 10)
  local amtBox = W.EditBox(c, 80)
  amtBox:SetPoint("LEFT", amtLabel, "RIGHT", 8, 0)
  local noteLabel = W.Label(c, "Note")
  noteLabel:SetPoint("LEFT", amtBox, "RIGHT", 10, 0)
  local noteBox = W.EditBox(c, 180)
  noteBox:SetPoint("LEFT", noteLabel, "RIGHT", 8, 0)
  local incBtn = W.Button(c, "+ Income", 80)
  incBtn:SetPoint("LEFT", noteBox, "RIGHT", 8, 0)
  local expBtn = W.Button(c, "- Expense", 80)
  expBtn:SetPoint("LEFT", incBtn, "RIGHT", 4, 0)
  local function DoAdjust(sign)
    local amount = RP.ParseMoney(amtBox:GetText())
    if not amount then return RP.Error("Amount like 12g50s, or just 12 for 12 gold.") end
    RP.AddAdjust(RP.Current(), sign * amount, strtrim(noteBox:GetText()))
    amtBox:SetText("")
    noteBox:SetText("")
    amtBox:ClearFocus()
    noteBox:ClearFocus()
  end
  incBtn:SetScript("OnClick", function() DoAdjust(1) end)
  expBtn:SetScript("OnClick", function() DoAdjust(-1) end)

  c.Update = function(L, t)
    bankState:SetText(L and L.bank and ("Keeping |cffffd100" .. RP.BankText(L) .. "|r" .. (L.bank.amount == t.bank and "" or " = " .. RP.Money(t.bank)))
      or "|cff888888Off: the whole pot is split|r")
    bankOff:SetEnabled(L ~= nil and L.bank ~= nil)
    local rows = {}
    if L then
      for i, s in ipairs(L.sales) do
        rows[#rows + 1] = { ts = s.ts, kind = "sale", i = i,
          what = (s.source == "vendor" and "Vendored " or "Sold on AH ") .. (s.link or s.item) .. (s.count and (" x" .. s.count) or "") .. (s.char and ("  |cff888888(" .. s.char .. ")|r") or ""),
          amount = "|cff33ff33+" .. RP.Money(s.net) .. "|r" }
      end
      for i, a in ipairs(L.adjust) do
        rows[#rows + 1] = { ts = a.ts, kind = "adjust", i = i,
          what = (a.amount >= 0 and "Income" or "Expense") .. (a.note and (": " .. a.note) or ""),
          amount = a.amount >= 0 and ("|cff33ff33+" .. RP.Money(a.amount) .. "|r") or ("|cffff5555" .. RP.Money(a.amount) .. "|r") }
      end
      for _, p in ipairs(L.payouts) do
        rows[#rows + 1] = { ts = p.ts, kind = "payout",
          what = "|cff88ccffMailed to " .. p.to .. "|r", amount = "|cff888888" .. RP.Money(p.amount) .. "|r" }
      end
    end
    table.sort(rows, function(a, b) return (a.ts or 0) > (b.ts or 0) end)
    list:Fill(#rows, function(r, i)
      local e = rows[i]
      r.when:SetText(ShortDate(e.ts))
      r.what:SetText(e.what)
      r.amount:SetText(e.amount)
      r.del:SetShown(e.kind ~= "payout")
      r.del:SetScript("OnClick", function()
        if e.kind == "sale" then RP.Sales.RemoveSale(L, e.i)
        elseif e.kind == "adjust" then table.remove(L.adjust, e.i) RP.Refresh() end
      end)
    end, L and "Sales appear here when you take gold from 'Auction successful' mails or sell a ledger item to a vendor." or "")
  end
end

---------------------------------------------------------------------------
-- Account tab: every raid of one group name plus money in and out, entry by
-- entry with a total. The first page lists all groups.
---------------------------------------------------------------------------
do
  local c = tabs.account
  local ALL = "*"
  local picked, pickedFor -- account key or ALL; nil = the current ledger's group
  local pages, shown = {}, nil

  local prev = W.Button(c, "<", 24)
  prev:SetPoint("TOPLEFT", 0, 0)
  local nxt = W.Button(c, ">", 24)
  nxt:SetPoint("LEFT", prev, "RIGHT", 2, 0)
  local name = W.Label(c, "", "GameFontNormal")
  name:SetPoint("LEFT", nxt, "RIGHT", 8, 0)
  name:SetWidth(280)
  name:SetWordWrap(false)
  local balance = W.Label(c, "", "GameFontNormal")
  balance:SetPoint("TOPRIGHT", -6, -5)
  balance:SetJustifyH("RIGHT")
  local totals = W.Label(c, "", "GameFontHighlightSmall")
  totals:SetPoint("TOPLEFT", 4, -28)
  totals:SetWidth(LW)
  totals:SetWordWrap(false)

  local head = CreateFrame("Frame", nil, c)
  head:SetPoint("TOPLEFT", 0, -46)
  head:SetPoint("TOPRIGHT", 0, -46)
  head:SetHeight(14)
  Header(head, { { "Date", 0, 70 }, { "What", 80, 240 }, { "Pot", 330, 100 }, { "Raid bank", 435, 105 } })

  local list = W.List(c, LW, 20, function(r)
    r.when = Col(r, 4, 70)
    r.what = Col(r, 80, 240)
    r.pot = Col(r, 330, 100)
    r.bank = Col(r, 435, 105)
    r.open = W.Button(r, "Open", 50, 18)
    r.open:SetPoint("RIGHT", -2, 0)
    r.del = W.Button(r, "X", 24, 18)
    r.del:SetPoint("RIGHT", -2, 0)
  end)
  list.sf:SetPoint("TOPLEFT", 0, -62)
  list.sf:SetPoint("BOTTOMRIGHT", -26, 36)

  local amtLabel = W.Label(c, "Amount")
  amtLabel:SetPoint("BOTTOMLEFT", 6, 10)
  local amtBox = W.EditBox(c, 80)
  amtBox:SetPoint("LEFT", amtLabel, "RIGHT", 8, 0)
  local noteLabel = W.Label(c, "Note")
  noteLabel:SetPoint("LEFT", amtBox, "RIGHT", 10, 0)
  local noteBox = W.EditBox(c, 180)
  noteBox:SetPoint("LEFT", noteLabel, "RIGHT", 8, 0)
  local inBtn = W.Button(c, "+ Deposit", 80)
  inBtn:SetPoint("LEFT", noteBox, "RIGHT", 8, 0)
  local outBtn = W.Button(c, "- Spent", 80)
  outBtn:SetPoint("LEFT", inBtn, "RIGHT", 4, 0)
  local function DoEntry(sign)
    if not shown then return RP.Error("Open a group first.") end
    local amount = RP.ParseMoney(amtBox:GetText())
    if not amount then return RP.Error("Amount like 12g50s, or just 12 for 12 gold.") end
    if not RP.AddAccountEntry(shown.name, sign * amount, strtrim(noteBox:GetText())) then return end
    amtBox:SetText("")
    noteBox:SetText("")
    amtBox:ClearFocus()
    noteBox:ClearFocus()
  end
  inBtn:SetScript("OnClick", function() DoEntry(1) end)
  outBtn:SetScript("OnClick", function() DoEntry(-1) end)

  local function Pick(key) picked = key RP.Refresh() end
  local function Step(dir)
    local at = 1
    for i, key in ipairs(pages) do if key == (shown and shown.key or ALL) then at = i end end
    Pick(pages[(at - 1 + dir) % #pages + 1])
  end
  prev:SetScript("OnClick", function() Step(-1) end)
  nxt:SetScript("OnClick", function() Step(1) end)

  local function Signed(amount, plus)
    if amount < 0 then return "|cffff5555" .. RP.Money(amount) .. "|r" end
    return "|cff33ff33" .. (plus and "+" or "") .. RP.Money(amount) .. "|r"
  end

  local function ShowGroups(accounts)
    list:Fill(#accounts, function(r, i)
      local A = accounts[i]
      r.when:SetText("")
      r.what:SetText(("%s |cff888888(%d raids)|r"):format(A.name, A.raids))
      r.pot:SetText(RP.Money(A.pot))
      r.bank:SetText(Signed(A.balance))
      r.del:Hide()
      r.open:Show()
      r.open:SetScript("OnClick", function() Pick(A.key) end)
    end, "Click 'New week' to start a ledger.")
  end

  local function ShowAccount(A)
    list:Fill(#A.rows, function(r, i)
      local e = A.rows[i]
      r.when:SetText(date("%m/%d/%y", e.ts))
      r.open:SetShown(e.ledger ~= nil)
      r.del:SetShown(e.entry ~= nil)
      if e.ledger then
        r.what:SetText(e.ledger.name)
        r.pot:SetText(RP.Money(e.pot))
        r.bank:SetText(e.amount > 0 and Signed(e.amount, true) or "|cff888888-|r")
        r.open:SetScript("OnClick", function()
          RP.db.current = e.ledger.id
          ShowTab("money")
        end)
      else
        r.what:SetText((e.amount >= 0 and "Deposit" or "Spent") .. (e.entry.note and (": " .. e.entry.note) or ""))
        r.pot:SetText("")
        r.bank:SetText(Signed(e.amount, true))
        r.del:SetScript("OnClick", function() RP.RemoveAccountEntry(A.key, e.entry) end)
      end
    end)
  end

  c.Update = function(L)
    if pickedFor ~= (L and L.id) then picked, pickedFor = nil, L and L.id end
    local accounts = RP.Accounts()
    local want = picked or (L and strlower(strtrim(RP.GroupOf(L)))) or ALL
    pages, shown = { ALL }, nil
    local sum = { raids = 0, pot = 0, paid = 0, owed = 0, balance = 0 }
    for _, A in ipairs(accounts) do
      pages[#pages + 1] = A.key
      if A.key == want then shown = A end
      for k, v in pairs(sum) do sum[k] = v + A[k] end
    end
    local T = shown or sum
    name:SetText(shown and shown.name or "All groups")
    balance:SetText("Raid bank: " .. Signed(T.balance))
    totals:SetText(("%d raids   •   All pots |cffffffff%s|r   •   Mailed %s   •   Still owed |cffffd100%s|r"):format(
      T.raids, RP.Money(T.pot), RP.Money(T.paid), RP.Money(T.owed)))
    inBtn:SetEnabled(shown ~= nil)
    outBtn:SetEnabled(shown ~= nil)
    if shown then ShowAccount(shown) else ShowGroups(accounts) end
  end
end

---------------------------------------------------------------------------
-- Export tab: plain text to paste into Discord
---------------------------------------------------------------------------
function RP.ExportText(L)
  if not L then return "" end
  local t = RP.Totals(L)
  local out = { "RaidPot - " .. L.name, "" , "Items:" }
  for _, it in ipairs(L.items) do
    local state = it.kept and "kept" or (it.sold .. "/" .. it.qty .. " sold")
    out[#out + 1] = ("  [%s] x%d - %s%s"):format(it.name, it.qty, state,
      (it.net or 0) > 0 and (" - " .. RP.MoneyPlain(it.net)) or "")
  end
  out[#out + 1] = ""
  local vendor = 0
  for _, s in ipairs(L.sales) do if s.source == "vendor" then vendor = vendor + (s.net or 0) end end
  out[#out + 1] = ("AH sales: %s   Vendor: %s   Income: %s   Expenses: %s"):format(
    RP.MoneyPlain(t.sales - vendor), RP.MoneyPlain(vendor), RP.MoneyPlain(t.income), RP.MoneyPlain(t.expenses))
  if L.bank then
    out[#out + 1] = ("Pot: %s"):format(RP.MoneyPlain(t.pot))
    out[#out + 1] = ("Raid bank: %s"):format(RP.MoneyPlain(t.bank))
    out[#out + 1] = ("Split: %s over %d = %s each"):format(RP.MoneyPlain(t.pot - t.bank), t.members, RP.MoneyPlain(t.each))
  else
    out[#out + 1] = ("Pot: %s split %d ways = %s each"):format(RP.MoneyPlain(t.pot), t.members, RP.MoneyPlain(t.each))
  end
  out[#out + 1] = ""
  out[#out + 1] = "Payouts:"
  for _, m in ipairs(L.roster) do
    local owed = RP.Owed(L, m, t.each)
    out[#out + 1] = ("  %s - %s%s"):format(m.name,
      m.keep and "keeps share" or ("paid " .. RP.MoneyPlain(m.paid or 0)),
      owed > 0 and (", owed " .. RP.MoneyPlain(owed)) or "")
  end
  return table.concat(out, "\n")
end

do
  local c = tabs.export
  local sf = CreateFrame("ScrollFrame", nil, c, "UIPanelScrollFrameTemplate")
  sf:SetPoint("TOPLEFT", 4, -4)
  sf:SetPoint("BOTTOMRIGHT", -26, 36)
  local bg = c:CreateTexture(nil, "BACKGROUND")
  bg:SetPoint("TOPLEFT", sf, -2, 2)
  bg:SetPoint("BOTTOMRIGHT", sf, 2, -2)
  bg:SetColorTexture(0, 0, 0, 0.4)
  local eb = CreateFrame("EditBox", nil, sf)
  eb:SetMultiLine(true)
  eb:SetAutoFocus(false)
  eb:SetFontObject(ChatFontNormal)
  eb:SetWidth(LW - 10)
  eb:SetScript("OnEscapePressed", eb.ClearFocus)
  sf:SetScrollChild(eb)
  local text = ""
  eb:SetScript("OnTextChanged", function(self, user) if user then self:SetText(text) end end) -- read-only
  local sel = W.Button(c, "Select all (then Ctrl+C)", 180)
  sel:SetPoint("BOTTOMLEFT", 4, 6)
  sel:SetScript("OnClick", function() eb:SetFocus() eb:HighlightText() end)
  c.Update = function(L)
    text = RP.ExportText(L)
    eb:SetText(text)
  end
end

---------------------------------------------------------------------------
-- Refresh
---------------------------------------------------------------------------
local function Update()
  if not f:IsShown() or not RP.db then return end
  local L = RP.Current()
  local t = RP.Totals(L)
  if L then
    ledgerName:SetText(L.name .. (L.archived and " |cff888888(archived)|r" or ""))
    -- One line: the raid bank takes the place of the member count
    local second = L.bank and ("Raid bank |cffffd100" .. RP.Money(t.bank) .. "|r") or (t.members .. " members")
    summary:SetText(("Pot |cffffffff%s|r   •   %s   •   Each |cffffffff%s|r   •   Mailed %s   •   Still owed |cffffd100%s|r"):format(
      RP.Money(t.pot), second, RP.Money(t.each), RP.Money(t.paid), RP.Money(t.owed)))
  else
    ledgerName:SetText("|cff888888No ledger yet|r")
    summary:SetText("Click |cffffff00New week|r to start a ledger for your group.")
  end
  archiveBtn:SetText(L and L.archived and "Unarchive" or "Archive")
  archiveBtn:SetEnabled(L ~= nil)
  deleteBtn:SetEnabled(L ~= nil)
  editBtn:SetEnabled(L ~= nil)
  local c = tabs[activeTab]
  if c and c.Update then c.Update(L, t) end
end
table.insert(RP.refreshers, Update)

f:SetScript("OnShow", function() ShowTab(activeTab) end)

function RP.OpenAccount()
  f:Show()
  ShowTab("account")
end

function RP.ToggleWindow()
  if f:IsShown() then f:Hide() else f:Show() end
end
