-- The history window: raids on the left, the chosen raid's items (click one for its
-- rolls) or its text version on the right.

local _, ns = ...
local History, Util = ns.History, ns.Util
local CreateFrame = ns.Log.CreateFrame   -- scripts on our frames log their errors
local HistoryUI = {}
ns.HistoryUI = HistoryUI

local Glass = ns.GlassLook.New({
    accent = { 0.2, 1, 0.6 },
    opacity = function() return 90 end,
})

local W, H, LEFT_W, ROW_H = 680, 440, 190, 18
local ITEMS_W = W - LEFT_W - 42
local f, raidList, itemList, itemView, textView, textArea, plusText, undoneHint
local selected, asText = nil, false
local open = {}      -- items showing their rolls
local deleteArmed    -- the raid Delete raid was clicked for once; it needs a second click
local armCount = 0

local function ClassColored(name, class)
    local c = class and RAID_CLASS_COLORS[class]
    return c and ("|cff%02x%02x%02x%s|r"):format(c.r * 255, c.g * 255, c.b * 255, name) or name
end

local function Label(parent, font)
    local fs = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    return fs
end

-- A scrolling column of rows made by `make(row)` and reused
local function List(parent, w, make)
    local sf = Glass.Scroll(parent, ROW_H * 3)
    local content = CreateFrame("Frame", nil, sf)
    content:SetSize(w, 1)
    sf:SetScrollChild(content)
    local rows, used = {}, 0
    return {
        frame = sf,
        Begin = function() used = 0 end,
        Next = function()
            used = used + 1
            local row = rows[used]
            if not row then
                row = CreateFrame("Button", nil, content)
                row:SetSize(w, ROW_H)
                row:SetPoint("TOPLEFT", 0, -(used - 1) * ROW_H)
                make(row)
                rows[used] = row
            end
            row:Show()
            return row
        end,
        Finish = function()
            for i = used + 1, #rows do rows[i]:Hide() end
            content:SetHeight(math.max(1, used * ROW_H))
        end,
    }
end

------------------------------------------------------------------------
-- Rows
------------------------------------------------------------------------
local function MakeRaidRow(row)
    row.sel = Glass.Fill(row, 1, 1, 1, 0.12)
    Glass.Hover(row, 0.15)
    row.text = Label(row)
    row.text:SetPoint("LEFT", 4, 0)
    row.text:SetPoint("RIGHT", -4, 0)
    row:SetScript("OnClick", function(self)
        selected, open, deleteArmed = self.raid, {}, nil
        HistoryUI.Refresh()
    end)
end

local function MakeItemRow(row)
    row.hover = Glass.Hover(row, 0.12)
    row.text = Label(row)
    row.result = Label(row)
    row.undo = Glass.Button(row, "Undo", 40, ROW_H - 2)
    row.undo:SetPoint("RIGHT", 0, 0)
    row.undo:SetScript("OnClick", function()
        local it = row.item
        if it.traded and not Util.IsMe(it.winner) then
            undoneHint = it.winner .. " was already given " .. it.name .. "."
        end
        History.Undo(it)
    end)
    row.plus = Glass.Button(row, "+1", 28, ROW_H - 2)
    row.plus:SetPoint("RIGHT", row.undo, "LEFT", -4, 0)
    row.plus:SetScript("OnClick", function() History.TogglePlus(row.item) end)
    row:SetScript("OnClick", function(self)
        if not self.item then return end
        open[self.item] = not open[self.item] or nil
        HistoryUI.Refresh()
    end)
    row:SetScript("OnEnter", function(self)
        if not self.item then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetHyperlink(self.item.link)
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", GameTooltip_Hide)
end

local function ItemRow(it)
    local row = itemList.Next()
    row.item = it
    row.hover:SetAlpha(1)
    row.text:ClearAllPoints()
    row.text:SetPoint("LEFT", 4, 0)
    row.text:SetWidth(170)
    row.text:SetText((open[it] and "- " or "+ ") .. it.link)
    local result = History.ResultText(it)
    if it.winner then
        result = ClassColored(it.winner, it.class) .. result:sub(#it.winner + 1)
        if not it.traded then result = result .. "  |cff888888trade not seen|r" end
    else
        result = "|cff888888" .. result .. "|r"
    end
    row.result:ClearAllPoints()
    row.result:SetPoint("LEFT", 180, 0)
    row.result:SetPoint("RIGHT", row.plus, "LEFT", -4, 0)
    row.result:SetText(result)
    row.plus:SetShown(it.winner ~= nil)
    row.undo:SetShown(it.winner ~= nil)
    Glass.Select(row.plus, it.plus and true or false)
end

local function DetailRow(left, right)
    local row = itemList.Next()
    row.item = nil
    row.hover:SetAlpha(0)
    row.text:ClearAllPoints()
    row.text:SetPoint("LEFT", 24, 0)
    row.text:SetWidth(right and 150 or ITEMS_W - 30)
    row.text:SetText(left)
    row.result:ClearAllPoints()
    row.result:SetPoint("LEFT", 180, 0)
    row.result:SetText(right or "")
    row.plus:Hide()
    row.undo:Hide()
end

local function RollRows(rolls)
    if #rolls == 0 then DetailRow("|cff888888nobody rolled|r") end
    for _, r in ipairs(rolls) do
        DetailRow(ClassColored(r.name, r.class), r.spec and History.RollText(r) or "|cff888888" .. History.RollText(r) .. "|r")
    end
end

------------------------------------------------------------------------
-- Window
------------------------------------------------------------------------
local function Build()
    f = Glass.Window("QuickRollHistory", "QuickRoll history", W, H)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")

    raidList = List(f, LEFT_W, MakeRaidRow)
    raidList.frame:SetPoint("TOPLEFT", 10, -34)
    raidList.frame:SetPoint("BOTTOMLEFT", 10, 40)
    raidList.frame:SetWidth(LEFT_W)

    -- A view of its own for each, so its scroll bar hides with it
    itemView, textView = CreateFrame("Frame", nil, f), CreateFrame("Frame", nil, f)
    itemView:SetAllPoints()
    textView:SetAllPoints()

    itemList = List(itemView, ITEMS_W, MakeItemRow)
    itemList.frame:SetPoint("TOPLEFT", LEFT_W + 24, -56)
    itemList.frame:SetPoint("BOTTOMRIGHT", -18, 40)

    plusText = Label(f)
    plusText:SetPoint("TOPLEFT", LEFT_W + 28, -36)
    plusText:SetPoint("RIGHT", -18, 0)

    textArea = Glass.Scroll(textView, ROW_H * 3)
    textArea:SetPoint("TOPLEFT", LEFT_W + 24, -56)
    textArea:SetPoint("BOTTOMRIGHT", -18, 40)
    local eb = CreateFrame("EditBox", nil, textArea)
    eb:SetMultiLine(true)
    eb:SetAutoFocus(false)
    eb:SetFontObject(ChatFontNormal)
    eb:SetWidth(ITEMS_W)
    eb:SetScript("OnEscapePressed", eb.ClearFocus)
    eb:SetScript("OnTextChanged", function(self, user) if user then self:SetText(textArea.text) end end) -- read-only
    textArea:SetScrollChild(eb)
    textArea.box = eb

    f.view = Glass.Button(f, "Text", 80)
    f.view:SetPoint("BOTTOMRIGHT", -10, 10)
    f.view:SetScript("OnClick", function() asText = not asText; HistoryUI.Refresh() end)

    f.copy = Glass.Button(f, "Select all (then Ctrl+C)", 150)
    f.copy:SetPoint("RIGHT", f.view, "LEFT", -6, 0)
    f.copy:SetScript("OnClick", function() eb:SetFocus(); eb:HighlightText() end)

    f.delete = Glass.Button(f, "Delete raid", 100)
    f.delete:SetPoint("BOTTOMLEFT", 10, 10)
    f.delete:SetScript("OnClick", function()
        if deleteArmed and deleteArmed == selected then
            deleteArmed = nil
            History.DeleteRaid(selected)
        else
            deleteArmed, armCount = selected, armCount + 1
            local mine = armCount
            f.delete:SetText("Click again")
            ns.Log.Timer.After(5, function()
                if mine == armCount then deleteArmed = nil; f.delete:SetText("Delete raid") end
            end)
        end
    end)

    f.hint = Label(f, "GameFontDisableSmall")
    f.hint:SetPoint("BOTTOMLEFT", LEFT_W + 28, 15)
    f.hint:SetPoint("RIGHT", f.copy, "LEFT", -6, 0)
    f:SetScript("OnShow", HistoryUI.Refresh)
end

function HistoryUI.Refresh()
    if not f or not f:IsShown() then return end
    local raids, found = History.Raids(), false
    for _, r in ipairs(raids) do found = found or r == selected end
    if not found then selected, deleteArmed = raids[#raids], nil end

    raidList.Begin()
    for i = #raids, 1, -1 do
        local r, row = raids[i], raidList.Next()
        row.raid = r
        row.text:SetText(("%s  %s |cff888888(%d)|r"):format(r.date, r.instance, #r.items))
        row.sel:SetShown(r == selected)
    end
    raidList.Finish()

    f.delete:SetEnabled(selected ~= nil)
    f.delete:SetText(deleteArmed and "Click again" or "Delete raid")
    f.view:SetText(asText and "Items" or "Text")
    f.copy:SetShown(asText)
    f.hint:SetText(undoneHint or "Click an item for its rolls")
    f.hint:SetShown(not asText)
    undoneHint = nil
    itemView:SetShown(not asText)
    textView:SetShown(asText)

    local plus = {}
    for _, p in ipairs(selected and History.PlusList(selected) or {}) do
        plus[#plus + 1] = ClassColored(p.name, p.class) .. " +" .. p.plus
    end
    plusText:SetText(not selected and "Nothing rolled off yet." or #plus > 0 and table.concat(plus, ", ") or "Nobody has a +1.")

    itemList.Begin()
    for _, it in ipairs(selected and selected.items or {}) do
        ItemRow(it)
        if open[it] then
            for i, rolls in ipairs(it.rounds or {}) do
                DetailRow("Round " .. i)
                RollRows(rolls)
            end
            if it.rounds then DetailRow("Last round") end
            RollRows(it.rolls)
            if it.hidden then DetailRow("|cffff9933The game hid some chat, so rolls may be missing|r") end
        end
    end
    itemList.Finish()

    if asText then
        textArea.text = selected and History.Export(selected) or ""
        textArea.box:SetText(textArea.text)
    end
end

function HistoryUI.Toggle()
    if not f then Build() end
    f:SetShown(not f:IsShown())
end
