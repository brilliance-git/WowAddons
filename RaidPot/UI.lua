local _, RP = ...
local CreateFrame = RP.Log.CreateFrame   -- scripts on our frames log their errors

---------------------------------------------------------------------------
-- Widget helpers (shared with MailUI.lua)
---------------------------------------------------------------------------
local W = {}
RP.W = W

local Glass = RP.GlassLook.New({
  accent = { 1, 0.82, 0.25 },   -- gold
  opacity = function() return 90 end,
  restoreFont = true,
})
W.Glass = Glass
W.Button, W.EditBox = Glass.Button, Glass.EditBox

function W.Label(parent, text, template)
  local fs = parent:CreateFontString(nil, "OVERLAY", template or "GameFontHighlightSmall")
  fs:SetText(text or "")
  fs:SetJustifyH("LEFT")
  return fs
end

-- A scrolling list of fixed-height rows. makeRow(row) builds a row once; fill(row, i) updates it.
-- The bar sits 5-11px to the right of list.sf.
function W.List(parent, width, rowH, makeRow, plain)
  local sf = Glass.Scroll(parent, rowH * 3)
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
        bg:SetColorTexture(1, 1, 1, (not plain and i % 2 == 0) and 0.05 or 0)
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

-- Returns the labels, in the order given
local function Header(parent, cols)
  local out = {}
  for i, c in ipairs(cols) do
    local fs = W.Label(parent, c[1], "GameFontNormalSmall")
    fs:SetPoint("TOPLEFT", c[2] + 4, 0)
    fs:SetWidth(c[3])
    fs:SetJustifyH(c[4] or "LEFT")
    out[i] = fs
  end
  return out
end

local function Signed(amount, plus)
  if amount < 0 then return "|cffff5555" .. RP.Money(amount) .. "|r" end
  return "|cff33ff33" .. (plus and "+" or "") .. RP.Money(amount) .. "|r"
end

local function Tip(widget, text)
  widget:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(text, nil, nil, nil, nil, true)
    GameTooltip:Show()
  end)
  widget:SetScript("OnLeave", GameTooltip_Hide)
end

local function ShortDate(ts) return ts and date("%m/%d %H:%M", ts) or "" end

---------------------------------------------------------------------------
-- Main window
---------------------------------------------------------------------------
-- Left: the sidebar with the groups and their raids. Right: the raid picked
-- there (with tabs), or a group's account.
local FW, FH = 840, 480
local SIDE = 196
local PX = 8 + SIDE + 12     -- left edge of the right side
local LW = FW - PX - 22      -- list width; leaves room for the scroll bar

local f = Glass.Window("RaidPotFrame", "RaidPot", FW, FH)
f:SetPoint("CENTER")
f:SetFrameStrata("HIGH")

-- What the right side shows: nil = the current raid, ALL = every group, or one
-- group's account key
local ALL = "*"
local viewing
local viewedLedger -- the raid that was current then: when it changes, the raid shows

local function View(key)
  viewing = key
  viewedLedger = RP.db.current
  RP.Refresh()
end

-- Shows this raid even if a group's page is open
function RP.OpenRaid(L)
  RP.db.current = L and L.id or nil
  View(nil)
end

local raidPage = CreateFrame("Frame", nil, f)
raidPage:SetPoint("TOPLEFT", PX, -32)
raidPage:SetPoint("BOTTOMRIGHT", -10, 8)
local accountPage = CreateFrame("Frame", nil, f)
accountPage:SetPoint("TOPLEFT", PX, -32)
accountPage:SetPoint("BOTTOMRIGHT", -10, 8)
accountPage:Hide()

-- Raid header
local ledgerName = W.Label(raidPage, "", "GameFontNormalLarge")
ledgerName:SetPoint("TOPLEFT", 4, -3)
ledgerName:SetWidth(380)
ledgerName:SetWordWrap(false)

local deleteBtn = W.Button(raidPage, "Delete", 64)
deleteBtn:SetPoint("TOPRIGHT", 0, 0)
local archiveBtn = W.Button(raidPage, "Archive", 80)
archiveBtn:SetPoint("RIGHT", deleteBtn, "LEFT", -4, 0)
local editBtn = W.Button(raidPage, "Edit", 54)
editBtn:SetPoint("RIGHT", archiveBtn, "LEFT", -4, 0)
local newBtn = W.Button(f, "New week", SIDE, 24)
newBtn:SetPoint("BOTTOMLEFT", 8, 8)

-- Edit dialog: group name + raid date
local edit = Glass.Window("RaidPotEditDialog", "Edit raid", 320, 160)
edit:SetPoint("CENTER", 0, 80)
edit:SetFrameStrata("DIALOG")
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

-- Correction dialog, opened by the Edit buttons in the lists.
-- OpenFix(title, hint, fields, save): fields = { { label, text, parse, error } }.
-- save gets one value per field, nil where the text wasn't changed (a sale can
-- come in while the dialog is open), and returns true to close it.
local OpenFix, CloseStaleFix
do
  local MAX = 3
  local d = Glass.Window("RaidPotFixDialog", "Edit", 330, 200)
  d:SetPoint("CENTER", 0, 80)
  d:SetFrameStrata("DIALOG")
  local what = W.Label(d, "", "GameFontHighlight")
  what:SetPoint("TOPLEFT", 18, -34)
  what:SetWidth(294)
  what:SetWordWrap(false)
  local hint = W.Label(d, "", "GameFontDisableSmall")
  hint:SetWidth(294)
  local save = W.Button(d, "Save", 80)
  save:SetPoint("BOTTOMRIGHT", -14, 12)
  local labels, boxes = {}, {}
  local fields, onSave
  local raid, page -- what was on screen when it opened

  local function Save()
    local values = {}
    for i, field in ipairs(fields) do
      local text = strtrim(boxes[i]:GetText())
      if text ~= field[2] then
        local value = text
        if field[3] then value = field[3](text) end
        if value == nil then return RP.Error(field[4]) end
        values[i] = value
      end
    end
    if next(values) == nil or onSave(values[1], values[2], values[3]) then d:Hide() end
  end
  save:SetScript("OnClick", Save)

  for i = 1, MAX do
    labels[i] = W.Label(d, "", "GameFontNormalSmall")
    labels[i]:SetPoint("TOPLEFT", 18, -62 - (i - 1) * 26)
    boxes[i] = W.EditBox(d, 200)
    boxes[i]:SetPoint("TOPLEFT", 108, -58 - (i - 1) * 26)
    boxes[i]:SetScript("OnEnterPressed", Save)
    boxes[i]:SetScript("OnTabPressed", function()
      local nextBox = boxes[i % #fields + 1]
      nextBox:SetFocus()
      nextBox:HighlightText()
    end)
  end

  OpenFix = function(title, hintText, newFields, saveFn)
    fields, onSave = newFields, saveFn
    raid, page = RP.db.current, viewing
    what:SetText(title)
    for i = 1, MAX do
      local field = fields[i]
      labels[i]:SetShown(field ~= nil)
      boxes[i]:SetShown(field ~= nil)
      if field then
        labels[i]:SetText(field[1])
        field[2] = strtrim(tostring(field[2] or ""))
        boxes[i]:SetText(field[2])
        boxes[i]:SetCursorPosition(0)
      end
    end
    hint:ClearAllPoints()
    hint:SetPoint("TOPLEFT", 18, -66 - #fields * 26)
    hint:SetText(hintText)
    d:SetHeight(148 + #fields * 26)
    d:Show()
    boxes[1]:SetFocus()
    boxes[1]:HighlightText()
  end
  -- A dialog left open would otherwise save to a raid that's no longer on screen
  f:HookScript("OnHide", function() d:Hide() end)
  CloseStaleFix = function()
    if raid ~= RP.db.current or page ~= viewing then d:Hide() end
  end
end

local function Whole(text) return tonumber((text:match("^[%+%-]?%d+$") or ""):match("^%+?(.*)$")) end
-- An amount typed without a sign keeps the old one's: "6g" over "-5g" is -6g
local function KeepSign(parse, old)
  return function(text)
    local value = parse(text)
    return value and (old < 0 and not text:match("^[%+%-]") and -value or value)
  end
end
local function MoneyField(label, amount, parse)
  return { label, RP.MoneyPlain(amount), parse or RP.ParseMoney, "Amount like 12g50s, or just 12 for 12 gold." }
end
local function CountField(label, n, parse)
  return { label, n or 0, parse or Whole, label .. " must be a whole number." }
end

-- Income, expense, deposit or spent
local function FixEntry(list, entry, title)
  OpenFix(title, "To change between money in and money out, put a + or - in front.",
    { MoneyField("Amount", entry.amount, KeepSign(RP.ParseSigned, entry.amount)), { "Note", entry.note } },
    function(amount, note) return RP.EditEntry(list, entry, amount, note) end)
end

-- Summary line
local summary = W.Label(raidPage, "", "GameFontHighlightSmall") -- small: five amounts on one line
summary:SetPoint("TOPLEFT", 4, -58)
summary:SetWidth(LW)
summary:SetWordWrap(false)

-- Tabs
local tabs, tabButtons, activeTab = {}, {}, "items"
local function ShowTab(key)
  activeTab = key
  RaidPotFixDialog:Hide() -- its values may be corrected on the other tab
  for k, frame in pairs(tabs) do frame:SetShown(k == key) end
  for k, b in pairs(tabButtons) do
    Glass.Select(b, k == key)
  end
  RP.Refresh()
end

local tabOrder = { { "items", "Items" }, { "roster", "Roster" }, { "money", "Money" }, { "export", "Export" } }
for i, t in ipairs(tabOrder) do
  local b = W.Button(raidPage, t[2], 90)
  b:SetPoint("TOPLEFT", (i - 1) * 94, -28)
  b:SetScript("OnClick", function() ShowTab(t[1]) end)
  tabButtons[t[1]] = b
  local c = CreateFrame("Frame", nil, raidPage)
  c:SetPoint("TOPLEFT", 0, -80)
  c:SetPoint("BOTTOMRIGHT", 0, 0)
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
    r.net = Col(r, 405, 120)
    r.del = Glass.Cross(r, 20)
    r.del:SetPoint("RIGHT", -2, 0)
    r.edit = W.Button(r, "Edit", 44, 20)
    r.edit:SetPoint("RIGHT", r.del, "LEFT", -2, 0)
  end)
  list.sf:SetPoint("TOPLEFT", 0, -16)
  list.sf:SetPoint("BOTTOMRIGHT", -12, 58)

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
      r.net:SetText((it.net or 0) ~= 0 and RP.Money(it.net) or "")
      r.edit:SetScript("OnClick", function()
        local sold0, net0 = it.sold, it.net -- a sale that comes in meanwhile is added on top
        OpenFix(it.link or it.name, "Changing Sold or Earned adds a correction to the Money tab for the difference. Earned also changes the pot.",
          { CountField("Quantity", it.qty), CountField("Sold", it.sold), MoneyField("Earned", it.net) },
          function(qty, sold, net)
            return RP.Sales.EditItem(L, it, qty, sold and sold + it.sold - sold0, net and net + it.net - net0)
          end)
      end)
      r.del:SetScript("OnClick", function() RP.RemoveItem(L, i) end)
    end, L and "No items yet. Shift-click or drag items in below." or "Click 'New week' to start a ledger.")
  end
end

---------------------------------------------------------------------------
-- Roster tab
---------------------------------------------------------------------------
do
  local c = tabs.roster
  local head = Header(c, { { "Name", 0, 195 }, { "Share", 200, 90 }, { "Paid", 295, 90 }, { "Owed", 390, 86 } })

  local list = W.List(c, LW, 22, function(r)
    r.name = Col(r, 4, 191)
    r.share = Col(r, 200, 90)
    r.paid = Col(r, 295, 90)
    r.owed = Col(r, 390, 86)
    r.del = Glass.Cross(r, 20)
    r.del:SetPoint("RIGHT", -2, 0)
    r.keep = W.Button(r, "Keep", 52, 20)
    r.keep:SetPoint("RIGHT", r.del, "LEFT", -2, 0)
    Tip(r.keep, "Keep: this person still counts for a share, but it isn't mailed (yours, or paid another way).")
    r.edit = W.Button(r, "Edit", 44, 20)
    r.edit:SetPoint("RIGHT", r.keep, "LEFT", -2, 0)
  end)
  list.sf:SetPoint("TOPLEFT", 0, -16)
  list.sf:SetPoint("BOTTOMRIGHT", -12, 36)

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
    local shares = not RP.KeepsAll(L) or t.paid > 0 -- who was already paid stays visible
    for i = 2, 4 do head[i]:SetShown(shares) end
    list:Fill(#roster, function(r, i)
      local m = roster[i]
      local owed = RP.Owed(L, m, t.each)
      r.name:SetText(m.name .. (shares and m.keep and " |cff888888(keeps share)|r" or ""))
      r.share:SetText(RP.Money(t.each))
      r.paid:SetText((m.paid or 0) > 0 and RP.Money(m.paid) or "|cff8888880|r")
      r.owed:SetText(owed > 0 and ("|cffffd100" .. RP.Money(owed) .. "|r") or "|cff33ff33-|r")
      r.share:SetShown(shares)
      r.paid:SetShown(shares)
      r.owed:SetShown(shares)
      r.keep:SetShown(shares)
      r.keep:SetText(m.keep and "Pay" or "Keep")
      r.keep:SetScript("OnClick", function() m.keep = not m.keep RP.Refresh() end)
      r.edit:SetScript("OnClick", function()
        local paid0 = m.paid or 0 -- a mail confirmed meanwhile is added on top
        OpenFix(m.name, "Paid is what this person already got, by mail or by trade. Anything below their share is owed and can be mailed.",
          { { "Name", m.name }, MoneyField("Paid", m.paid) },
          function(name, paid) return RP.EditMember(L, m, name, paid and paid + (m.paid or 0) - paid0) end)
      end)
      r.del:SetScript("OnClick", function() RP.RemoveMember(L, i) end)
    end, L and "Nobody yet. Click 'Snapshot raid' while in your raid." or "Click 'New week' to start a ledger.")
  end
end

---------------------------------------------------------------------------
-- Money tab: sales, income, expenses, payouts
---------------------------------------------------------------------------
do
  local c = tabs.money
  Header(c, { { "When", 0, 80 }, { "What", 90, 320 }, { "Amount", 415, 115 } })

  local list = W.List(c, LW, 20, function(r)
    r.when = Col(r, 4, 80)
    r.what = Col(r, 90, 320)
    r.amount = Col(r, 415, 115)
    r.del = Glass.Cross(r, 18)
    r.del:SetPoint("RIGHT", -2, 0)
    r.edit = W.Button(r, "Edit", 44, 18)
    r.edit:SetPoint("RIGHT", r.del, "LEFT", -2, 0)
  end)
  list.sf:SetPoint("TOPLEFT", 0, -16)
  list.sf:SetPoint("BOTTOMRIGHT", -12, 62)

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
  Tip(bankBox, "A share like 25%, or an amount like 50g. It comes off the pot first; the rest is split over the roster.")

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
  local potBtn = W.Button(c, "Set pot", 60)
  potBtn:SetPoint("LEFT", expBtn, "RIGHT", 4, 0)
  Tip(potBtn, "Makes the pot exactly the amount you typed. The difference is added as one line, so you can see it and remove it again.")
  potBtn:SetScript("OnClick", function()
    local amount = RP.ParseMoney(amtBox:GetText())
    if not amount then return RP.Error("Type what the pot should be in Amount, like 97g21s, then click Set pot.") end
    if not RP.SetPot(RP.Current(), amount) then return end
    amtBox:SetText("")
    amtBox:ClearFocus()
  end)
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
    local kept = L and RP.BankKept(L, t)
    bankState:SetText(L and L.bank and ("Keeping |cffffd100" .. RP.BankText(L) .. "|r" .. (L.bank.amount == kept and "" or " = " .. RP.Money(kept)))
      or "|cff888888Off: the whole pot is split|r")
    bankOff:SetEnabled(L ~= nil and L.bank ~= nil)
    local rows = {}
    if L then
      for i, s in ipairs(L.sales) do
        local fix = s.source == "fix"
        local count = s.count and (" x" .. s.count) or ""
        if fix then count = s.count ~= 0 and (" (%+d sold)"):format(s.count) or "" end
        rows[#rows + 1] = { ts = s.ts, kind = "sale", i = i,
          what = (fix and "Correction: " or s.source == "vendor" and "Vendored " or "Sold on AH ") .. (s.link or s.item) .. count .. (s.char and ("  |cff888888(" .. s.char .. ")|r") or ""),
          amount = Signed(s.net, true),
          edit = function()
            OpenFix(s.link or s.item, fix and "What this correction adds (+) to the item or takes off (-)."
              or "Amount is what the pot gets for this sale, after the Auction House cut.",
              { CountField(fix and "Sold" or "Quantity", s.count or 1, KeepSign(Whole, s.count or 1)), MoneyField("Amount", s.net, KeepSign(RP.ParseSigned, s.net)) },
              function(n, net) return RP.Sales.EditSale(L, s, n, net) end)
          end }
      end
      for i, a in ipairs(L.adjust) do
        rows[#rows + 1] = { ts = a.ts, kind = "adjust", i = i,
          what = (a.amount >= 0 and "Income" or "Expense") .. (a.note and (": " .. a.note) or ""),
          amount = Signed(a.amount, true),
          edit = function() FixEntry(L.adjust, a, a.amount >= 0 and "Income" or "Expense") end }
      end
      for _, p in ipairs(L.payouts) do
        rows[#rows + 1] = { ts = p.ts, kind = "payout",
          what = "|cff88ccff" .. (p.source == "fix" and "Paid changed by hand: " or "Mailed to ") .. p.to .. "|r", amount = "|cff888888" .. RP.Money(p.amount) .. "|r" }
      end
    end
    table.sort(rows, function(a, b) return (a.ts or 0) > (b.ts or 0) end)
    list:Fill(#rows, function(r, i)
      local e = rows[i]
      r.when:SetText(ShortDate(e.ts))
      r.what:SetText(e.what)
      r.amount:SetText(e.amount)
      r.edit:SetShown(e.edit ~= nil)
      r.edit:SetScript("OnClick", e.edit)
      r.del:SetShown(e.kind ~= "payout")
      r.del:SetScript("OnClick", function()
        if e.kind == "sale" then RP.Sales.RemoveSale(L, e.i)
        elseif e.kind == "adjust" then table.remove(L.adjust, e.i) RP.Refresh() end
      end)
    end, L and "Sales appear here when you take gold from 'Auction successful' mails or sell a ledger item to a vendor." or "")
  end
end

---------------------------------------------------------------------------
-- Account page: every raid of one group name plus money in and out, entry by
-- entry with a total. "All groups" lists every group.
---------------------------------------------------------------------------
do
  local c = accountPage
  local shown -- the account on the page; nil on "All groups"

  local name = W.Label(c, "", "GameFontNormalLarge")
  name:SetPoint("TOPLEFT", 4, -3)
  name:SetWidth(280)
  name:SetWordWrap(false)
  local balance = W.Label(c, "", "GameFontNormal")
  balance:SetPoint("TOPRIGHT", -14, -5)
  balance:SetJustifyH("RIGHT")
  local totals = W.Label(c, "", "GameFontHighlightSmall")
  totals:SetPoint("TOPLEFT", 4, -28)
  totals:SetWidth(LW)
  totals:SetWordWrap(false)

  local head = CreateFrame("Frame", nil, c)
  head:SetPoint("TOPLEFT", 0, -46)
  head:SetPoint("TOPRIGHT", 0, -46)
  head:SetHeight(14)
  Header(head, { { "Date", 0, 70 }, { "What", 80, 240 }, { "Pot", 330, 100 }, { "Raid bank", 435, 98 } })

  local list = W.List(c, LW, 20, function(r)
    r.when = Col(r, 4, 70)
    r.what = Col(r, 80, 240)
    r.pot = Col(r, 330, 100)
    r.bank = Col(r, 435, 98)
    r.open = W.Button(r, "Open", 50, 18)
    r.open:SetPoint("RIGHT", -2, 0)
    r.del = Glass.Cross(r, 18)
    r.del:SetPoint("RIGHT", -2, 0)
    r.edit = W.Button(r, "Edit", 44, 18)
    r.edit:SetPoint("RIGHT", r.del, "LEFT", -2, 0)
  end)
  list.sf:SetPoint("TOPLEFT", 0, -62)
  list.sf:SetPoint("BOTTOMRIGHT", -12, 36)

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

  local function ShowGroups(accounts)
    list:Fill(#accounts, function(r, i)
      local A = accounts[i]
      r.when:SetText("")
      r.what:SetText(("%s |cff888888(%d %s)|r"):format(A.name, A.raids, A.raids == 1 and "raid" or "raids"))
      r.pot:SetText(RP.Money(A.pot))
      r.bank:SetText(Signed(A.balance))
      r.del:Hide()
      r.edit:Hide()
      r.open:Show()
      r.open:SetScript("OnClick", function() View(A.key) end)
    end, "Click 'New week' to start a ledger.")
  end

  local function ShowAccount(A)
    list:Fill(#A.rows, function(r, i)
      local e = A.rows[i]
      r.when:SetText(date("%m/%d/%y", e.ts))
      r.open:SetShown(e.ledger ~= nil)
      r.del:SetShown(e.entry ~= nil)
      r.edit:SetShown(e.entry ~= nil)
      if e.ledger then
        r.what:SetText(e.ledger.name)
        r.pot:SetText(RP.Money(e.pot))
        r.bank:SetText(e.amount > 0 and Signed(e.amount, true) or "|cff888888-|r")
        r.open:SetScript("OnClick", function()
          RP.OpenRaid(e.ledger)
          ShowTab("money")
        end)
      else
        r.what:SetText((e.amount >= 0 and "Deposit" or "Spent") .. (e.entry.note and (": " .. e.entry.note) or ""))
        r.pot:SetText("")
        r.bank:SetText(Signed(e.amount, true))
        r.edit:SetScript("OnClick", function()
          local acc = RP.db.accounts[A.key]
          FixEntry(acc and acc.entries, e.entry, e.amount >= 0 and "Deposit" or "Spent")
        end)
        r.del:SetScript("OnClick", function() RP.RemoveAccountEntry(A.key, e.entry) end)
      end
    end)
  end

  c.Update = function(accounts)
    shown = nil
    local sum = { raids = 0, split = 0, pot = 0, paid = 0, owed = 0, balance = 0 }
    for _, A in ipairs(accounts) do
      if A.key == viewing then shown = A end
      for k, v in pairs(sum) do sum[k] = v + A[k] end
    end
    local T = shown or sum
    name:SetText(shown and shown.name or "All groups")
    balance:SetText("Raid bank: " .. Signed(T.balance))
    totals:SetText(("%d %s   •   All pots |cffffffff%s|r"):format(T.raids, T.raids == 1 and "raid" or "raids", RP.Money(T.pot))
      .. ((T.split > 0 or T.paid > 0) and ("   •   Mailed %s   •   Still owed |cffffd100%s|r"):format(RP.Money(T.paid), RP.Money(T.owed)) or ""))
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
      (it.net or 0) ~= 0 and (" - " .. RP.MoneyPlain(it.net)) or "")
  end
  out[#out + 1] = ""
  local vendor, fixed = 0, 0
  for _, s in ipairs(L.sales) do
    if s.source == "vendor" then vendor = vendor + (s.net or 0)
    elseif s.source == "fix" then fixed = fixed + (s.net or 0) end
  end
  out[#out + 1] = ("AH sales: %s   Vendor: %s   Income: %s   Expenses: %s%s"):format(
    RP.MoneyPlain(t.sales - vendor - fixed), RP.MoneyPlain(vendor), RP.MoneyPlain(t.income), RP.MoneyPlain(t.expenses),
    fixed ~= 0 and ("   Corrections: " .. RP.MoneyPlain(fixed)) or "")
  if RP.KeepsAll(L) and t.paid == 0 then
    out[#out + 1] = ("Pot: %s, all kept for the raid bank"):format(RP.MoneyPlain(t.pot))
    return table.concat(out, "\n")
  elseif L.bank then
    out[#out + 1] = ("Pot: %s"):format(RP.MoneyPlain(t.pot))
    out[#out + 1] = ("Raid bank: %s"):format(RP.MoneyPlain(RP.BankKept(L, t)))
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
  local box = CreateFrame("Frame", nil, c)
  box:SetPoint("TOPLEFT", 0, 0)
  box:SetPoint("BOTTOMRIGHT", 0, 32)
  Glass.Inset(box)
  local sf = Glass.Scroll(box)
  sf:SetPoint("TOPLEFT", 6, -6)
  sf:SetPoint("BOTTOMRIGHT", -14, 6)
  local eb = CreateFrame("EditBox", nil, sf)
  eb:SetMultiLine(true)
  eb:SetAutoFocus(false)
  eb:SetFontObject(ChatFontNormal)
  eb:SetWidth(LW - 12)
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
-- Sidebar: the groups with their raid bank, then the raids by week, newest first
---------------------------------------------------------------------------
local UpdateSidebar
do
  local side = CreateFrame("Frame", nil, f)
  side:SetPoint("TOPLEFT", 8, -32)
  side:SetPoint("BOTTOMLEFT", 8, 38)
  side:SetWidth(SIDE)
  Glass.Inset(side)
  local ROW_W = SIDE - 18

  local list = W.List(side, ROW_W, 20, function(r)
    r.sel = Glass.Fill(r, Glass.ACCENT[1], Glass.ACCENT[2], Glass.ACCENT[3], 0.2)
    r.btn = CreateFrame("Button", nil, r)
    r.btn:SetAllPoints()
    Glass.Hover(r.btn, 0.12)
    r.btn:SetScript("OnEnter", function(self)
      local L = self.ledger
      if not L then return end
      local t = RP.Totals(L)
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:AddLine(L.name)
      GameTooltip:AddDoubleLine("Pot", RP.Money(t.pot), 1, 1, 1, 1, 1, 1)
      if L.bank then GameTooltip:AddDoubleLine("Raid bank", RP.Money(RP.BankKept(L, t)), 1, 1, 1, 1, 1, 1) end
      if t.owed > 0 then GameTooltip:AddDoubleLine("Still owed", RP.Money(t.owed), 1, 1, 1, 1, 0.82, 0) end
      GameTooltip:Show()
    end)
    r.btn:SetScript("OnLeave", GameTooltip_Hide)
    r.left = W.Label(r, "")
    r.left:SetWordWrap(false)
    r.right = W.Label(r, "")
    r.right:SetPoint("RIGHT", -4, 0)
    r.right:SetJustifyH("RIGHT")
    r.left:SetPoint("LEFT", 4, 0)
    r.left:SetPoint("RIGHT", r.right, "LEFT", -4, 0)
  end, true)
  list.sf:SetPoint("TOPLEFT", 3, -4)
  list.sf:SetPoint("BOTTOMRIGHT", -14, 4)

  local showArchived = false
  local rows

  local function Head(left, right)
    rows[#rows + 1] = { left = "|cffffd140" .. left .. "|r", right = "|cff888888" .. (right or "") .. "|r" }
  end

  local function Raid(L)
    local again = L.name:match("%- %a+ %d+ (%(%d+%))$") -- a second raid on the same day
    rows[#rows + 1] = {
      left = ("%s  %s%s"):format(date("%b %d", RP.RaidDate(L)), RP.GroupOf(L), again and (" " .. again) or ""),
      right = RP.MoneyShort(RP.Totals(L).pot), ledger = L,
      on = viewing == nil and RP.db.current == L.id, click = function() RP.OpenRaid(L) end,
    }
  end

  local function WeekName(week)
    local days = math.floor((RP.WeekStart(time()) - week) / 86400 + 0.5)
    return days == 0 and "This week" or days == 7 and "Last week" or "Week of " .. date("%b %d", week)
  end

  UpdateSidebar = function(accounts)
    rows = {}
    if #accounts > 0 then Head("Groups", "Raid bank") end
    if #accounts > 1 then
      rows[#rows + 1] = { left = "All groups", right = "", on = viewing == ALL, click = function() View(ALL) end }
    end
    for _, A in ipairs(accounts) do
      rows[#rows + 1] = {
        left = A.name, right = (A.balance < 0 and "|cffff5555" or "|cffffffff") .. RP.MoneyShort(A.balance) .. "|r",
        on = viewing == A.key, click = function() View(A.key) end,
      }
    end

    local all, archived, week = RP.Ledgers(true), {}, nil
    for i = #all, 1, -1 do
      local L = all[i]
      if L.archived then
        archived[#archived + 1] = L
      else
        local w = RP.WeekStart(RP.RaidDate(L))
        if w ~= week then Head(WeekName(w), not week and "Pot" or nil) end
        week = w
        Raid(L)
      end
    end
    if #archived > 0 then
      rows[#rows + 1] = {
        left = ("|cff888888%s Archived (%d)|r"):format(showArchived and "-" or "+", #archived), right = "",
        click = function() showArchived = not showArchived RP.Refresh() end,
      }
      -- The open raid is listed even while the others are folded away
      for _, L in ipairs(archived) do
        if showArchived or L.id == RP.db.current then Raid(L) end
      end
    end

    list:Fill(#rows, function(r, i)
      local e = rows[i]
      r.left:SetText(e.left)
      r.right:SetText(e.right)
      r.sel:SetShown(e.on == true)
      r.btn.ledger = e.ledger
      r.btn:SetShown(e.click ~= nil)
      r.btn:SetScript("OnClick", e.click)
    end, "No raids yet")
  end
end

---------------------------------------------------------------------------
-- Refresh
---------------------------------------------------------------------------
local function UpdateRaid(L)
  local t = RP.Totals(L)
  if L then
    ledgerName:SetText(L.name .. (L.archived and " |cff888888(archived)|r" or ""))
    local text = ("Pot |cffffffff%s|r"):format(RP.Money(t.pot))
    if RP.KeepsAll(L) then
      text = text .. ("   •   Raid bank |cffffd100%s|r"):format(RP.Money(RP.BankKept(L, t)))
        .. (t.paid > 0 and ("   •   Mailed " .. RP.Money(t.paid)) or "")
    else
      -- One line: the raid bank takes the place of the member count
      local second = L.bank and ("Raid bank |cffffd100" .. RP.Money(RP.BankKept(L, t)) .. "|r") or (t.members .. " members")
      text = text .. ("   •   %s   •   Each |cffffffff%s|r   •   Mailed %s   •   Still owed |cffffd100%s|r"):format(
        second, RP.Money(t.each), RP.Money(t.paid), RP.Money(t.owed))
    end
    summary:SetText(text)
  else
    ledgerName:SetText("|cff888888No raid yet|r")
    summary:SetText("Click |cffffff00New week|r to start a ledger for your group.")
  end
  archiveBtn:SetText(L and L.archived and "Unarchive" or "Archive")
  archiveBtn:SetEnabled(L ~= nil)
  deleteBtn:SetEnabled(L ~= nil)
  editBtn:SetEnabled(L ~= nil)
  local c = tabs[activeTab]
  if c and c.Update then c.Update(L, t) end
end

local function Update()
  if not f:IsShown() or not RP.db then return end
  local L = RP.Current()
  local accounts = RP.Accounts()
  -- Show the raid again when another one was picked (slash command, new week,
  -- payout panel) or the group on the page is gone
  if viewedLedger ~= RP.db.current then viewing = nil end
  viewedLedger = RP.db.current
  if viewing and viewing ~= ALL then
    local found
    for _, A in ipairs(accounts) do found = found or A.key == viewing end
    if not found then viewing = nil end
  end
  CloseStaleFix()
  raidPage:SetShown(viewing == nil)
  accountPage:SetShown(viewing ~= nil)
  UpdateSidebar(accounts)
  if viewing then accountPage.Update(accounts) else UpdateRaid(L) end
end
table.insert(RP.refreshers, Update)

f:SetScript("OnShow", function() ShowTab(activeTab) end)

function RP.OpenAccount()
  local L = RP.Current()
  f:Show()
  View(L and RP.GroupKey(RP.GroupOf(L)) or ALL)
end

function RP.ToggleWindow()
  if f:IsShown() then f:Hide() else f:Show() end
end
