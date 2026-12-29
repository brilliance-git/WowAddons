local _, LL = ...
local CreateFrame = LL.Log.CreateFrame   -- scripts on our frames log their errors

---------------------------------------------------------------------------
-- Widget helpers (shared with MailUI.lua)
---------------------------------------------------------------------------
local Glass = LL.Glass
local W = {}
LL.W = W

W.Button, W.EditBox = LL.Glass.Button, LL.Glass.EditBox

function W.Label(parent, text, template)
  local fs = parent:CreateFontString(nil, "OVERLAY", template or "GameFontHighlightSmall")
  fs:SetText(text or "")
  fs:SetJustifyH("LEFT")
  return fs
end

-- A scrolling list of fixed-height rows. makeRow(row) builds a row once; fill(row, i) updates it.
function W.List(parent, width, rowH, makeRow)
  local sf = Glass.Scroll(parent, rowH * 2)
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

local f = Glass.Window("LootLedgerFrame", "LootLedger", FW, FH)
f:SetPoint("CENTER")
f:SetFrameStrata("HIGH")

-- Ledger header
local prevBtn = W.Button(f, "<", 24)
prevBtn:SetPoint("TOPLEFT", 14, -30)
local nextBtn = W.Button(f, ">", 24)
nextBtn:SetPoint("LEFT", prevBtn, "RIGHT", 2, 0)
local ledgerName = W.Label(f, "", "GameFontNormalLarge")
ledgerName:SetPoint("LEFT", nextBtn, "RIGHT", 8, 0)
ledgerName:SetWidth(250)
ledgerName:SetWordWrap(false)
prevBtn:SetScript("OnClick", function() LL.CycleLedger(-1) end)
nextBtn:SetScript("OnClick", function() LL.CycleLedger(1) end)

local deleteBtn = W.Button(f, "Delete", 64)
deleteBtn:SetPoint("TOPRIGHT", -14, -30)
local archiveBtn = W.Button(f, "Archive", 80)
archiveBtn:SetPoint("RIGHT", deleteBtn, "LEFT", -4, 0)
local newBtn = W.Button(f, "New week", 90)
newBtn:SetPoint("RIGHT", archiveBtn, "LEFT", -4, 0)
local editBtn = W.Button(f, "Edit", 54)
editBtn:SetPoint("RIGHT", newBtn, "LEFT", -4, 0)

-- Group name + raid date, for a new ledger (edit.ledger is nil) or an existing one
local edit = Glass.Window("LootLedgerEditDialog", "", 320, 160)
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
  local ts = LL.ParseDate(dateBox:GetText())
  local g = strtrim(groupBox:GetText())
  if not ts then
    preview:SetText("|cffff5555Can't read that date.|r")
  elseif g == "" then
    preview:SetText("|cffff5555Enter a group name.|r")
  else
    preview:SetText("|cff888888Name:|r " .. g .. " - " .. date("%b %d", ts))
  end
  saveBtn:SetEnabled(ts ~= nil and g ~= "")
end
groupBox:SetScript("OnTextChanged", EditPreview)
dateBox:SetScript("OnTextChanged", EditPreview)

local function EditSave()
  local ts = LL.ParseDate(dateBox:GetText())
  if not ts then return LL.Error("Can't read that date. Try 12/18 or 2026-12-18.") end
  local done
  if edit.ledger then done = LL.EditLedger(edit.ledger, groupBox:GetText(), ts)
  else done = LL.NewLedger(groupBox:GetText(), ts) end
  if done then edit:Hide() end
end
saveBtn:SetScript("OnClick", EditSave)
groupBox:SetScript("OnEnterPressed", EditSave)
dateBox:SetScript("OnEnterPressed", EditSave)
groupBox:SetScript("OnTabPressed", function() dateBox:SetFocus() dateBox:HighlightText() end)
dateBox:SetScript("OnTabPressed", function() groupBox:SetFocus() groupBox:HighlightText() end)

local function OpenEdit(L)
  local list = LL.Ledgers(true)
  local from = L or list[#list] -- a new ledger starts with the last one's group name
  edit.ledger = L
  edit.title:SetText(L and "Edit ledger" or "New ledger")
  saveBtn:SetText(L and "Save" or "Create")
  groupBox:SetText(from and (from.group or from.name) or "")
  dateBox:SetText(date("%Y-%m-%d", L and LL.RaidDate(L) or time()))
  edit:Show()
  groupBox:SetFocus()
  groupBox:HighlightText()
  EditPreview()
end
newBtn:SetScript("OnClick", function() OpenEdit(nil) end)
editBtn:SetScript("OnClick", function()
  local L = LL.Current()
  if L then OpenEdit(L) end
end)
deleteBtn:SetScript("OnClick", function()
  local L = LL.Current()
  if not L then return end
  Glass.Confirm(("Delete the ledger |cffffff00%s|r?\n\nIts loot, +1s, items, sales and payout history are lost."):format(L.name),
    DELETE, function() LL.DeleteLedger(L) end)
end)
archiveBtn:SetScript("OnClick", function()
  local L = LL.Current()
  if L then LL.SetArchived(L, not L.archived) end
end)

-- Summary line
local summary = W.Label(f, "", "GameFontHighlight")
summary:SetPoint("TOPLEFT", 18, -88)
summary:SetWidth(FW - 36)

-- Tabs
local tabs, tabButtons, activeTab = {}, {}, "loot"
local function ShowTab(key)
  activeTab = key
  for k, frame in pairs(tabs) do frame:SetShown(k == key) end
  for k, b in pairs(tabButtons) do
    Glass.Select(b, k == key)
  end
  LL.Refresh()
end

local tabOrder = { { "loot", "Loot" }, { "items", "Pot items" }, { "roster", "Roster" }, { "money", "Money" }, { "export", "Export" }, { "shadow", "Shadow" } }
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
-- Item box at the bottom of a tab: shift-click or drag an item, quantity, Add
---------------------------------------------------------------------------
local function ItemEntry(c, list, hintText, onAdd)
  local hint = W.Label(c, hintText, "GameFontDisableSmall")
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
    local link = pendingLink or LL.FindItemLink(linkBox:GetText())
    if not link then return LL.Error("Shift-click or drag an item into the box first.") end
    onAdd(link, tonumber(qtyBox:GetText()) or 1)
    pendingLink = nil
    linkBox:SetText("")
    qtyBox:SetText("1")
    qtyBox:ClearFocus()
  end
  addBtn:SetScript("OnClick", DoAdd)
  qtyBox:SetScript("OnEnterPressed", DoAdd)
  linkBox:SetScript("OnEnterPressed", DoAdd)
  linkBox:SetScript("OnTextChanged", function(_, user) if user then pendingLink = nil end end)

  -- Shift-click: while this tab is open, item links go into its box
  -- (unless you're typing in chat)
  local function TakeLink(text)
    if not (c:IsVisible() and type(text) == "string" and text:find("|Hitem:", 1, true)) then return end
    local chat = ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow()
    if chat and chat:HasFocus() and not linkBox:HasFocus() then return end
    local link = LL.FindItemLink(text)
    if link then SetLink(link) end
  end
  if ChatEdit_InsertLink then hooksecurefunc("ChatEdit_InsertLink", LL.Log.Guard("insertLink", TakeLink)) end
  if HandleModifiedItemClick then
    hooksecurefunc("HandleModifiedItemClick", LL.Log.Guard("itemClick", function(link)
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
end

local function ItemLinkButton(r, w)
  local b = CreateFrame("Button", nil, r)
  b:SetPoint("LEFT", 4, 0)
  b:SetSize(w, 20)
  b.text = W.Label(b, "")
  b.text:SetAllPoints()
  b.text:SetWordWrap(false)
  Glass.Hover(b, 0.10)
  b:SetScript("OnEnter", function(self)
    if self.itemLink then
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:SetHyperlink(self.itemLink)
      GameTooltip:Show()
    end
  end)
  b:SetScript("OnLeave", GameTooltip_Hide)
  return b
end

function LL.ClassColored(name, class)
  local col = class and RAID_CLASS_COLORS[class]
  if not col then return name end
  return ("|cff%02x%02x%02x%s|r"):format(col.r * 255, col.g * 255, col.b * 255, name)
end

---------------------------------------------------------------------------
-- Loot tab: every drop and what became of it
---------------------------------------------------------------------------
do
  local c = tabs.loot
  Header(c, { { "Item", 0, 200 }, { "Result", 210, 210 } })

  local list = W.List(c, LW, 22, function(r)
    r.linkBtn = ItemLinkButton(r, 200)
    r.result = Col(r, 210, 210)
    -- Right to left; what each button does depends on the item's status
    r.b = {}
    local prev
    for i, w in ipairs({ 44, 52, 52 }) do
      local b = W.Button(r, "", w, 20)
      if prev then b:SetPoint("RIGHT", prev, "LEFT", -2, 0) else b:SetPoint("RIGHT", -2, 0) end
      b:SetScript("OnEnter", function(self)
        if not self.tip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(self.tip, nil, nil, nil, nil, true)
        GameTooltip:Show()
      end)
      b:SetScript("OnLeave", GameTooltip_Hide)
      r.b[i], prev = b, b
    end
    r.x = Glass.Cross(r, 18)
    r.x:SetPoint("RIGHT", prev, "LEFT", -2, 0)
  end)
  list.sf:SetPoint("TOPLEFT", 0, -16)
  list.sf:SetPoint("BOTTOMRIGHT", -26, 58)

  ItemEntry(c, list, "Loot you pick up in a raid is added by itself. To add more, shift-click or drag an item here.",
    function(link, qty)
      local L = LL.Current()
      if not L then return LL.Error("Create a ledger first.") end
      for _ = 1, math.max(1, qty) do LL.Drops.Add(L, link, true) end
    end)

  local function Set(b, text, tip, fn)
    b:SetShown(text ~= nil)
    if text then
      b:SetText(text)
      b.tip = tip
      b:SetScript("OnClick", fn)
    end
  end

  c.Update = function(L)
    local drops = L and L.drops or {}
    list:Fill(#drops, function(r, i)
      local d = drops[#drops + 1 - i] -- newest first
      local D = LL.Drops
      r.linkBtn.itemLink = d.link
      r.linkBtn.text:SetText(d.link)
      r.x:SetShown(d.status == "open")
      r.x:SetScript("OnClick", function() D.Remove(L, d) end)
      if d.status == "open" then
        r.result:SetText("|cffffd100Undecided|r" .. LL.TradeTime.Label(d))
        Set(r.b[1], "Keep", "Neither rolled nor sold", function() D.Keep(L, d) end)
        Set(r.b[2], "To pot", "Sell it for the raid: its sale is credited to the pot", function() D.SendToPot(L, d) end)
        Set(r.b[3], "Roll", "Open the roll window with this item", function() LL.Roll.SetItem(d.link, L, d) end)
      elseif d.status == "awarded" then
        r.result:SetText(("%s |cff888888%s %s|r%s"):format(LL.ClassColored(d.winner, d.class), d.spec or "", d.roll or "",
          d.delivered and "" or "  |cffffd100owed|r" .. LL.TradeTime.Label(d)))
        Set(r.b[1], "Undo", "Take the award back: the item is undecided again and the +1 is gone", function() D.Undo(L, d) end)
        Set(r.b[2], d.delivered and "Given" or "Owed", "Whether the winner has the item. Set by itself when you trade it; click to change.",
          function() D.ToggleDelivered(L, d) end)
        Set(r.b[3], d.plus and "+1" or "no +1", "Whether this counts as a +1; click to change.",
          function() D.TogglePlus(L, d) end)
      else
        r.result:SetText(d.status == "pot" and "|cff33ff33In the pot|r" or "|cff888888Kept|r")
        Set(r.b[1], "Undo", "Undecided again", function() D.Undo(L, d) end)
        Set(r.b[2]) Set(r.b[3])
      end
    end, L and "No loot yet." or "Click 'New week' to start a ledger.")
  end
end

---------------------------------------------------------------------------
-- Items tab
---------------------------------------------------------------------------
do
  local c = tabs.items
  Header(c, { { "Item", 0, 280 }, { "Qty", 290, 40 }, { "Sold", 340, 60 }, { "Earned", 405, 90 } })

  local list = W.List(c, LW, 22, function(r)
    r.linkBtn = ItemLinkButton(r, 280)
    r.qty = Col(r, 290, 40)
    r.sold = Col(r, 340, 60)
    r.net = Col(r, 405, 100)
    r.del = Glass.Cross(r, 18)
    r.del:SetPoint("RIGHT", -2, 0)
    r.keep = W.Button(r, "Keep", 60, 20)
    r.keep:SetPoint("RIGHT", r.del, "LEFT", -2, 0)
  end)
  list.sf:SetPoint("TOPLEFT", 0, -16)
  list.sf:SetPoint("BOTTOMRIGHT", -26, 58)

  ItemEntry(c, list, "Shift-click an item (or drag one here), set the quantity, then Add. Items here are sold for the pot.",
    function(link, qty) LL.AddItem(LL.Current(), link, qty) end)

  c.Update = function(L)
    local items = L and L.items or {}
    list:Fill(#items, function(r, i)
      local it = items[i]
      r.linkBtn.itemLink = it.link
      r.linkBtn.text:SetText(it.link or it.name)
      r.qty:SetText(it.qty)
      if it.kept then
        r.sold:SetText("|cff888888kept|r")
      elseif it.sold >= it.qty then
        r.sold:SetText("|cff33ff33" .. it.sold .. "/" .. it.qty .. "|r")
      else
        r.sold:SetText(it.sold .. "/" .. it.qty)
      end
      r.net:SetText((it.net or 0) > 0 and LL.Money(it.net) or "")
      r.keep:SetText(it.kept and "Sell" or "Keep")
      r.keep:SetScript("OnClick", function() LL.ToggleItemKept(L, it) end)
      r.del:SetScript("OnClick", function() LL.RemoveItem(L, i) end)
    end, L and "No items yet. Shift-click or drag items in below." or "Click 'New week' to start a ledger.")
  end
end

---------------------------------------------------------------------------
-- Roster tab
---------------------------------------------------------------------------
do
  local c = tabs.roster
  Header(c, { { "Name", 0, 170 }, { "+1s", 194, 40 }, { "Share", 260, 85 }, { "Paid", 350, 80 }, { "Owed", 435, 80 } })

  local list = W.List(c, LW, 22, function(r)
    r.name = Col(r, 4, 170)
    r.minus = W.Button(r, "-", 20, 18)
    r.minus:SetPoint("LEFT", 176, 0)
    r.plus = Col(r, 198, 24, "CENTER")
    r.more = W.Button(r, "+", 20, 18)
    r.more:SetPoint("LEFT", 224, 0)
    r.share = Col(r, 260, 85)
    r.paid = Col(r, 350, 80)
    r.owed = Col(r, 435, 80)
    r.del = Glass.Cross(r, 18)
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
  snap:SetScript("OnClick", function() LL.Snapshot(LL.Current()) end)

  local nameBox = W.EditBox(c, 180)
  nameBox:SetPoint("LEFT", snap, "RIGHT", 20, 0)
  local addBtn = W.Button(c, "Add person", 90)
  addBtn:SetPoint("LEFT", nameBox, "RIGHT", 6, 0)
  local function DoAdd()
    local L = LL.Current()
    if not L then return LL.Error("Create a ledger first.") end
    local name = strtrim(nameBox:GetText())
    if name == "" then return end
    if LL.AddMember(L, name, LL.IsMe(name)) then LL.Refresh() else LL.Error(name .. " is already on the roster.") end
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
      local owed = LL.Owed(L, m, t.each)
      r.name:SetText(m.name .. (m.keep and " |cff888888(keeps)|r" or ""))
      local n = LL.Drops.Plus(L, m.name)
      r.plus:SetText(n > 0 and ("|cffffd100+" .. n .. "|r") or "|cff888888+0|r")
      r.minus:SetEnabled(n > 0)
      r.minus:SetScript("OnClick", function() LL.Drops.AdjustPlus(L, m.name, -1) end)
      r.more:SetScript("OnClick", function() LL.Drops.AdjustPlus(L, m.name, 1) end)
      r.share:SetText(LL.Money(t.each))
      r.paid:SetText((m.paid or 0) > 0 and LL.Money(m.paid) or "|cff8888880|r")
      r.owed:SetText(owed > 0 and ("|cffffd100" .. LL.Money(owed) .. "|r") or "|cff33ff33-|r")
      r.keep:SetText(m.keep and "Pay" or "Keep")
      r.keep:SetScript("OnClick", function() LL.ToggleMemberKeep(L, m) end)
      r.del:SetScript("OnClick", function() LL.RemoveMember(L, i) end)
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
    r.del = Glass.Cross(r, 18)
    r.del:SetPoint("RIGHT", -2, 0)
  end)
  list.sf:SetPoint("TOPLEFT", 0, -16)
  list.sf:SetPoint("BOTTOMRIGHT", -26, 36)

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
    local amount = LL.ParseMoney(amtBox:GetText())
    if not amount then return LL.Error("Amount like 12g50s, or just 12 for 12 gold.") end
    LL.AddAdjust(LL.Current(), sign * amount, strtrim(noteBox:GetText()))
    amtBox:SetText("")
    noteBox:SetText("")
    amtBox:ClearFocus()
    noteBox:ClearFocus()
  end
  incBtn:SetScript("OnClick", function() DoAdjust(1) end)
  expBtn:SetScript("OnClick", function() DoAdjust(-1) end)

  c.Update = function(L)
    local rows = {}
    if L then
      for i, s in ipairs(L.sales) do
        rows[#rows + 1] = { ts = s.ts, kind = "sale", i = i,
          what = (s.source == "vendor" and "Vendored " or "Sold on AH ") .. (s.link or s.item) .. (s.count and (" x" .. s.count) or "") .. (s.char and ("  |cff888888(" .. s.char .. ")|r") or ""),
          amount = "|cff33ff33+" .. LL.Money(s.net) .. "|r" }
      end
      for i, a in ipairs(L.adjust) do
        rows[#rows + 1] = { ts = a.ts, kind = "adjust", i = i,
          what = (a.amount >= 0 and "Income" or "Expense") .. (a.note and (": " .. a.note) or ""),
          amount = a.amount >= 0 and ("|cff33ff33+" .. LL.Money(a.amount) .. "|r") or ("|cffff5555" .. LL.Money(a.amount) .. "|r") }
      end
      for _, p in ipairs(L.payouts) do
        rows[#rows + 1] = { ts = p.ts, kind = "payout",
          what = "|cff88ccffMailed to " .. p.to .. "|r", amount = "|cff888888" .. LL.Money(p.amount) .. "|r" }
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
        if e.kind == "sale" then LL.Sales.RemoveSale(L, e.i)
        elseif e.kind == "adjust" then LL.RemoveAdjust(L, e.i) end
      end)
    end, L and "Sales appear here when you take gold from 'Auction successful' mails or sell a ledger item to a vendor." or "")
  end
end

---------------------------------------------------------------------------
-- Export tab: plain text to paste into Discord
---------------------------------------------------------------------------
function LL.ExportText(L)
  if not L then return "" end
  local t = LL.Totals(L)
  local out = { "LootLedger - " .. L.name, "" }
  local won = {}
  for _, d in ipairs(L.drops) do
    if d.status == "awarded" then
      won[#won + 1] = ("  [%s] - %s%s%s%s"):format(d.name, d.winner,
        d.spec and (" (%s %d)"):format(d.spec, d.roll) or "", d.plus and " +1" or "",
        d.delivered and "" or " (not traded yet)")
    end
  end
  if #won > 0 then
    out[#out + 1] = "Loot won:"
    for _, line in ipairs(won) do out[#out + 1] = line end
    local plus = {}
    for _, p in ipairs(LL.Drops.PlusList(L)) do plus[#plus + 1] = p.name .. " +" .. p.plus end
    if #plus > 0 then out[#out + 1] = "+1s: " .. table.concat(plus, ", ") end
    out[#out + 1] = ""
  end
  out[#out + 1] = "Sold for the pot:"
  for _, it in ipairs(L.items) do
    local state = it.kept and "kept" or (it.sold .. "/" .. it.qty .. " sold")
    out[#out + 1] = ("  [%s] x%d - %s%s"):format(it.name, it.qty, state,
      (it.net or 0) > 0 and (" - " .. LL.MoneyPlain(it.net)) or "")
  end
  out[#out + 1] = ""
  local vendor = 0
  for _, s in ipairs(L.sales) do if s.source == "vendor" then vendor = vendor + (s.net or 0) end end
  out[#out + 1] = ("AH sales: %s   Vendor: %s   Income: %s   Expenses: %s"):format(
    LL.MoneyPlain(t.sales - vendor), LL.MoneyPlain(vendor), LL.MoneyPlain(t.income), LL.MoneyPlain(t.expenses))
  if L.bank then
    out[#out + 1] = ("Pot: %s"):format(LL.MoneyPlain(t.pot))
    out[#out + 1] = ("Raid bank: %s"):format(LL.MoneyPlain(t.bank))
    out[#out + 1] = ("Split: %s over %d = %s each"):format(LL.MoneyPlain(t.pot - t.bank), t.members, LL.MoneyPlain(t.each))
  else
    out[#out + 1] = ("Pot: %s split %d ways = %s each"):format(LL.MoneyPlain(t.pot), t.members, LL.MoneyPlain(t.each))
  end
  out[#out + 1] = ""
  out[#out + 1] = "Payouts:"
  for _, m in ipairs(L.roster) do
    local owed = LL.Owed(L, m, t.each)
    out[#out + 1] = ("  %s - %s%s"):format(m.name,
      m.keep and "keeps share" or ("paid " .. LL.MoneyPlain(m.paid or 0)),
      owed > 0 and (", owed " .. LL.MoneyPlain(owed)) or "")
  end
  if L.shadow then
    out[#out + 1] = ""
    out[#out + 1] = "Shadow mode: " .. LL.Shadow.Summary(L)
    for _, e in ipairs(LL.Shadow.Lines(L)) do
      out[#out + 1] = "  " .. LL.Plain(LL.Shadow.LABEL[e.verdict] .. ": " .. e.text)
      if e.detail and e.verdict ~= "ok" then out[#out + 1] = "    " .. LL.Plain(e.detail) end
    end
  end
  return table.concat(out, "\n")
end

do
  local c = tabs.export
  local sf = Glass.Scroll(c)
  sf:SetPoint("TOPLEFT", 4, -4)
  sf:SetPoint("BOTTOMRIGHT", -26, 36)
  local box = CreateFrame("Frame", nil, c)
  box:SetPoint("TOPLEFT", sf, -4, 4)
  box:SetPoint("BOTTOMRIGHT", sf, 4, -4)
  box:SetFrameLevel(math.max(0, sf:GetFrameLevel() - 1))
  Glass.Inset(box)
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
    text = LL.ExportText(L)
    eb:SetText(text)
  end
end

---------------------------------------------------------------------------
-- Shadow tab: how LootLedger compares with QuickRoll and RaidPot. Only there
-- while shadow mode is on or the ledger has notes from it.
---------------------------------------------------------------------------
do
  local c = tabs.shadow
  local head = W.Label(c, "")
  head:SetPoint("TOPLEFT", 4, 0)
  local list = W.List(c, LW, 20, function(r)
    r.verdict = Col(r, 4, 62)
    r.text = Col(r, 70, LW - 74)
    r:EnableMouse(true)
    r:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_CURSOR")
      GameTooltip:SetText(self.tip, 1, 1, 1, 1, true)
      if self.detail then GameTooltip:AddLine(self.detail, 0.7, 0.7, 0.7, true) end
      GameTooltip:Show()
    end)
    r:SetScript("OnLeave", GameTooltip_Hide)
  end)
  list.sf:SetPoint("TOPLEFT", 0, -18)
  list.sf:SetPoint("BOTTOMRIGHT", -26, 6)
  c.Update = function(L)
    local lines = LL.Shadow.Lines(L)
    head:SetText(LL.Shadow.Summary(L))
    list:Fill(#lines, function(r, i)
      local e = lines[#lines + 1 - i] -- newest first
      r.verdict:SetText(LL.Shadow.LABEL[e.verdict])
      r.text:SetText(e.text)
      r.tip, r.detail = e.text, e.detail
    end, "Nothing to compare yet. Hover a line for the details once there is.")
  end
end

function LL.ShowShadowTab()
  activeTab = "shadow"
  if f:IsShown() then ShowTab("shadow") else f:Show() end
end

---------------------------------------------------------------------------
-- Refresh
---------------------------------------------------------------------------
local function Update()
  if not f:IsShown() or not LL.db then return end
  local L = LL.Current()
  local shadow = LL.db.shadow or (L and L.shadow ~= nil) or false
  tabButtons.shadow:SetShown(shadow)
  if activeTab == "shadow" and not shadow then return ShowTab("loot") end
  f.title:SetText(LL.db.shadow and "LootLedger |cff33ccff- shadow mode, only watching|r" or "LootLedger")
  local t = LL.Totals(L)
  if L then
    ledgerName:SetText(L.name .. (L.archived and " |cff888888(archived)|r" or ""))
    -- One line: the raid bank takes the place of the member count
    local second = L.bank and ("Raid bank |cffffd100" .. LL.Money(t.bank) .. "|r") or (t.members .. " members")
    summary:SetText(("Pot |cffffffff%s|r   •   %s   •   Each |cffffffff%s|r   •   Mailed %s   •   Still owed |cffffd100%s|r"):format(
      LL.Money(t.pot), second, LL.Money(t.each), LL.Money(t.paid), LL.Money(t.owed)))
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
table.insert(LL.refreshers, Update)

f:SetScript("OnShow", function() ShowTab(activeTab) end)

function LL.ToggleWindow()
  if f:IsShown() then f:Hide() else f:Show() end
end
