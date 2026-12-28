-- Character To-Do: a running per-character checklist.
-- /todo            toggle the window
-- /todo add <text> add a task without opening the window
-- /todo done       open the Done list
-- /todo clear      empty the Done list
-- /todo opacity N  how solid the glass is, 20-100
-- /todo log        the log and any errors (log clear / verbose / chat)

local ADDON, ns = ...
local Log = ns.Log
local ROW_H = 24
local db
local frame, input, addBtn, scroll, content, countText, title, viewBtn, clearBtn
local rows = {}
local editingIndex
local viewDone = false -- false = To-Do list, true = Done list

------------------------------------------------------------
-- Errors: every script handler is guarded by the shared Log.lua, so an error is
-- logged (/todo log) instead of popping up the Lua error window.
------------------------------------------------------------
local Safe, NewFrame = Log.Guard, Log.CreateFrame

------------------------------------------------------------
-- Glass look: GlassLook.lua, shared with the other addons.
------------------------------------------------------------
local Glass = ns.GlassLook.New({
    accent = { 0.4, 0.8, 1 },
    opacity = function() return db and db.opacity or 80 end,
    titleHeight = 26, titleX = 12, titleY = -8, close = 4,
    glow = 0.08, hover = 0.2,
    buttonFade = { 0.05, 0.16 },
})
local ACCENT_R, ACCENT_G, ACCENT_B = unpack(Glass.ACCENT)

------------------------------------------------------------
-- Data
------------------------------------------------------------
local function InitDB()
    CharacterToDoDB = CharacterToDoDB or {}
    db = CharacterToDoDB
    db.tasks = db.tasks or {} -- open tasks, in priority order
    db.done = db.done or {}   -- finished tasks, newest first
    -- Before 1.3.0 finished tasks stayed in db.tasks with a done flag: move them over.
    for i = #db.tasks, 1, -1 do
        if db.tasks[i].done then
            local t = table.remove(db.tasks, i)
            t.done = nil
            table.insert(db.done, t)
        end
    end
    db.hideDone = nil
    if db.shown == nil then db.shown = true end
    db.opacity = db.opacity or 80
    Log.snapshot = function()
        Log.Add("snapshot", "open", #db.tasks, "done", #db.done, "| shown", db.shown, "opacity", db.opacity)
    end
    Log.Attach(db, "/todo")
    Log.Add("tasks", "loaded", #db.tasks, "open,", #db.done, "done")
end

local Refresh -- forward declaration

local function AddTask(text)
    text = text and strtrim(text) or ""
    if text == "" then return end
    table.insert(db.tasks, { text = text })
    if Refresh then Refresh() end
end

local function ClearDone()
    db.done = {}
    Refresh()
end

------------------------------------------------------------
-- Editing
------------------------------------------------------------
local function StopEdit()
    editingIndex = nil
    addBtn:SetText("Add")
    input:SetText("")
end

local function StartEdit(index)
    local t = db.tasks[index]
    if not t then return end
    editingIndex = index
    addBtn:SetText("Save")
    input:SetText(t.text)
    input:SetFocus()
    input:HighlightText()
end

local function Submit()
    local text = strtrim(input:GetText() or "")
    if editingIndex then
        if text ~= "" and db.tasks[editingIndex] then
            db.tasks[editingIndex].text = text
        end
        StopEdit()
        Refresh()
    else
        AddTask(text)
        input:SetText("")
    end
end

------------------------------------------------------------
-- Finishing and restoring
------------------------------------------------------------
local function CompleteTask(index)
    local t = table.remove(db.tasks, index)
    if not t then return end
    if editingIndex then StopEdit() end
    t.pos = index -- so un-ticking puts it back where it was
    t.finished = date("%Y-%m-%d %H:%M")
    table.insert(db.done, 1, t)
    GameTooltip:Hide()
    Refresh()
end

local function RestoreTask(index)
    local t = table.remove(db.done, index)
    if not t then return end
    if editingIndex then StopEdit() end
    local pos = math.min(t.pos or math.huge, #db.tasks + 1)
    t.pos, t.finished = nil, nil
    table.insert(db.tasks, pos, t)
    GameTooltip:Hide()
    Refresh()
end

------------------------------------------------------------
-- Rows
------------------------------------------------------------
local function ArrowButton(parent, texture, onClick)
    local b = NewFrame("Button", nil, parent)
    b:SetSize(16, 16)
    b:SetNormalTexture(texture)
    local t = b:GetNormalTexture()
    t:SetDesaturated(true)
    t:SetVertexColor(0.75, 0.9, 1)
    Glass.Hover(b, 0.25)
    b:SetScript("OnClick", onClick)
    return b
end

-- Move the task at `from` so it ends up at position `to` (1..#tasks).
local function MoveTask(from, to)
    local t = db.tasks
    if not t[from] then return end
    to = math.max(1, math.min(to, #t))
    if from == to then return end
    local task = table.remove(t, from)
    table.insert(t, to, task)
    if editingIndex then StopEdit() end
    Refresh()
end

------------------------------------------------------------
-- Drag and drop
------------------------------------------------------------
local dragIndex, dropSlot, dropIndicator, lastDragStop = nil, nil, nil, 0
local shownCount = 0

-- Which gap between visible rows (0 = above the first, shownCount = below the last) is under the cursor.
local function SlotUnderCursor()
    local _, cy = GetCursorPosition()
    cy = cy / content:GetEffectiveScale()
    local offset = content:GetTop() - cy
    local slot = math.floor(offset / ROW_H + 0.5)
    return math.max(0, math.min(slot, shownCount))
end

local function DragUpdate()
    -- Auto-scroll when dragging near the top or bottom edge.
    local _, cy = GetCursorPosition()
    cy = cy / scroll:GetEffectiveScale()
    local cur, max = scroll:GetVerticalScroll(), scroll:GetVerticalScrollRange()
    if cy > scroll:GetTop() - 10 and cur > 0 then
        scroll:SetVerticalScroll(math.max(0, cur - 6))
    elseif cy < scroll:GetBottom() + 10 and cur < max then
        scroll:SetVerticalScroll(math.min(max, cur + 6))
    end
    dropSlot = SlotUnderCursor()
    dropIndicator:ClearAllPoints()
    dropIndicator:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -dropSlot * ROW_H + 1)
    dropIndicator:SetPoint("RIGHT", content, "RIGHT", 0, 0)
    dropIndicator:Show()
end

local function StartDrag(row)
    if viewDone or not row.index then return end
    dragIndex = row.index
    row:SetAlpha(0.4)
    content:SetScript("OnUpdate", DragUpdate)
end

local function StopDrag(row)
    content:SetScript("OnUpdate", nil)
    dropIndicator:Hide()
    row:SetAlpha(1)
    lastDragStop = GetTime()
    if not dragIndex or not dropSlot then return end
    -- Convert the visible gap into a task-list position.
    local insertBefore
    if dropSlot < shownCount then
        insertBefore = rows[dropSlot + 1].index
    else
        insertBefore = rows[shownCount].index + 1
    end
    local to = insertBefore
    if dragIndex < insertBefore then to = to - 1 end
    local from = dragIndex
    dragIndex, dropSlot = nil, nil
    MoveTask(from, to)
end

local function GetRow(i)
    if rows[i] then return rows[i] end

    local r = NewFrame("Button", nil, content)
    r:SetHeight(ROW_H)
    r:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -(i - 1) * ROW_H)
    r:SetPoint("RIGHT", content, "RIGHT", 0, 0)
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")

    -- Each row is its own faint pane, with a 2px gap below it.
    local pane = r:CreateTexture(nil, "BACKGROUND")
    pane:SetPoint("TOPLEFT", 0, 0)
    pane:SetPoint("BOTTOMRIGHT", 0, 2)
    pane:SetColorTexture(1, 1, 1, 0.05)
    local hl = r:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints(pane)
    hl:SetColorTexture(ACCENT_R, ACCENT_G, ACCENT_B, 0.12)

    r.check = NewFrame("CheckButton", nil, r)
    r.check:SetSize(14, 14)
    r.check:SetPoint("LEFT", 6, 1)
    Glass.Fill(r.check, 0, 0, 0, 0.35)
    Glass.Outline(r.check, 1, 1, 1, 0.35)
    Glass.Hover(r.check, 0.35)
    local mark = r.check:CreateTexture(nil, "ARTWORK")
    mark:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    mark:SetPoint("CENTER", 0, 0)
    mark:SetSize(20, 20)
    mark:SetDesaturated(true)
    mark:SetVertexColor(ACCENT_R, ACCENT_G, ACCENT_B)
    r.check:SetCheckedTexture(mark)
    r.check:SetScript("OnClick", function()
        if viewDone then RestoreTask(r.index) else CompleteTask(r.index) end
    end)

    r.del = Glass.Cross(r, 16, function()
        table.remove(viewDone and db.done or db.tasks, r.index)
        if editingIndex then StopEdit() end
        Refresh()
    end)
    r.del:SetPoint("RIGHT", -4, 1)

    r.down = ArrowButton(r, "Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up", function()
        if IsShiftKeyDown() then
            MoveTask(r.index, #db.tasks)
        else
            MoveTask(r.index, r.index + 1)
        end
    end)
    r.down:SetPoint("RIGHT", r.del, "LEFT", -2, 0)

    r.up = ArrowButton(r, "Interface\\ChatFrame\\UI-ChatIcon-ScrollUp-Up", function()
        if IsShiftKeyDown() then
            MoveTask(r.index, 1)
        else
            MoveTask(r.index, r.index - 1)
        end
    end)
    r.up:SetPoint("RIGHT", r.down, "LEFT", -2, 0)

    r.num = r:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    r.num:SetPoint("LEFT", r.check, "RIGHT", 0, 0)
    r.num:SetWidth(24)
    r.num:SetJustifyH("RIGHT")
    r.num:SetTextColor(ACCENT_R, ACCENT_G, ACCENT_B)

    r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    r.text:SetPoint("LEFT", r.num, "RIGHT", 4, 0)
    r.text:SetPoint("RIGHT", r.up, "LEFT", -4, 0)
    r.text:SetJustifyH("LEFT")
    r.text:SetWordWrap(false)

    r:RegisterForDrag("LeftButton")
    r:SetScript("OnDragStart", function(self)
        GameTooltip:Hide()
        StartDrag(self)
    end)
    r:SetScript("OnDragStop", StopDrag)

    r:SetScript("OnClick", function(self, button)
        if GetTime() - lastDragStop < 0.2 then return end -- ignore the click that ends a drag
        if button == "RightButton" then
            if not viewDone then StartEdit(self.index) end
        else
            r.check:Click()
        end
    end)
    r:SetScript("OnEnter", function(self)
        local t = (viewDone and db.done or db.tasks)[self.index]
        if not t then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(t.text, 1, 1, 1, true)
        if viewDone then
            if t.finished then GameTooltip:AddLine("Finished " .. t.finished, 0.5, 1, 0.5) end
            GameTooltip:AddLine("Left-click: put back on the to-do list", 0.6, 0.6, 0.6)
        else
            GameTooltip:AddLine("Left-click: mark done   Right-click: edit", 0.6, 0.6, 0.6)
            GameTooltip:AddLine("Drag to reorder. Shift-click an arrow: move to top/bottom", 0.6, 0.6, 0.6)
        end
        GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)

    rows[i] = r
    return r
end

Refresh = function()
    if not frame then return end
    local list = viewDone and db.done or db.tasks
    for i, t in ipairs(list) do
        local r = GetRow(i)
        r.index = i
        r.num:SetText(viewDone and "" or (i .. "."))
        r.check:SetChecked(viewDone)
        r.text:SetText(t.text)
        if viewDone then
            r.text:SetTextColor(0.5, 0.5, 0.5)
        else
            r.text:SetTextColor(1, 1, 1)
        end
        r.up:SetShown(not viewDone)
        r.up:SetEnabled(i > 1)
        r.up:SetAlpha(i > 1 and 1 or 0.3)
        r.down:SetShown(not viewDone)
        r.down:SetEnabled(i < #list)
        r.down:SetAlpha(i < #list and 1 or 0.3)
        r:Show()
    end
    for i = #list + 1, #rows do rows[i]:Hide() end
    shownCount = #list
    content:SetHeight(math.max(#list * ROW_H, 1))

    title:SetText((viewDone and "Done: " or "To-Do: ") .. (UnitName("player") or "?"))
    if viewDone then
        viewBtn:SetText("Show to-do (" .. #db.tasks .. ")")
        countText:SetText(#db.done .. " done")
    else
        viewBtn:SetText("Show done (" .. #db.done .. ")")
        countText:SetText(#db.tasks .. " to do")
    end
end

-- Switch between the To-Do list (false) and the Done list (true).
local function SetView(done)
    if editingIndex then StopEdit() end
    viewDone = done
    input:ClearFocus()
    input:SetShown(not done)
    addBtn:SetShown(not done)
    clearBtn:SetShown(done)
    scroll:SetPoint("TOPLEFT", 12, done and -36 or -68) -- no input box above the Done list
    scroll:SetVerticalScroll(0)
    Refresh()
end

------------------------------------------------------------
-- Main window
------------------------------------------------------------
local function BuildUI()
    frame = Glass.Window("CharacterToDoFrame", "", 340, 420)
    title = frame.title
    frame:Show()
    frame:SetFrameStrata("MEDIUM")
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local p, _, rp, x, y = self:GetPoint()
        db.point = { p, rp, x, y }
    end)
    if db.point then
        frame:SetPoint(db.point[1], UIParent, db.point[2], db.point[3], db.point[4])
    else
        frame:SetPoint("CENTER")
    end
    frame:SetScript("OnShow", function() db.shown = true end)
    frame:SetScript("OnHide", function() db.shown = false end)

    input = Glass.EditBox(frame, 254, 22)
    input:SetPoint("TOPLEFT", 12, -37)
    input:SetTextInsets(8, 8, 0, 0)
    local hint = input:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    hint:SetPoint("LEFT", 8, 0)
    hint:SetText("Add a task...")
    local function UpdateHint(self) hint:SetShown(self:GetText() == "" and not self:HasFocus()) end
    input:SetScript("OnTextChanged", UpdateHint)
    input:HookScript("OnEditFocusGained", function() hint:Hide() end)
    input:HookScript("OnEditFocusLost", function(self)
        self:HighlightText(0, 0)
        hint:SetShown(self:GetText() == "")
    end)
    input:SetMaxLetters(255)
    input:SetScript("OnEnterPressed", Submit)
    input:SetScript("OnEscapePressed", function(self)
        if editingIndex then StopEdit() end
        self:ClearFocus()
    end)

    addBtn = Glass.Button(frame, "Add", 56, 22)
    addBtn:SetPoint("LEFT", input, "RIGHT", 6, 0)
    addBtn:SetScript("OnClick", Submit)

    scroll = Glass.Scroll(frame, ROW_H * 2, "CharacterToDoScroll")
    scroll:SetPoint("TOPLEFT", 12, -68)
    scroll:SetPoint("BOTTOMRIGHT", -20, 44)

    content = NewFrame("Frame", nil, scroll)
    content:SetSize(308, 1)
    scroll:SetScrollChild(content)

    dropIndicator = content:CreateTexture(nil, "OVERLAY")
    dropIndicator:SetHeight(2)
    dropIndicator:SetColorTexture(ACCENT_R, ACCENT_G, ACCENT_B, 1)
    dropIndicator:Hide()

    viewBtn = Glass.Button(frame, "", 130, 22)
    viewBtn:SetPoint("BOTTOMLEFT", 12, 12)
    viewBtn:SetScript("OnClick", function() SetView(not viewDone) end)

    clearBtn = Glass.Button(frame, "Clear done", 90, 22)
    clearBtn:SetPoint("LEFT", viewBtn, "RIGHT", 6, 0)
    clearBtn:SetScript("OnClick", ClearDone)

    countText = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    countText:SetPoint("BOTTOMRIGHT", -14, 18)

    -- Shift-click an item/quest/spell link while typing to insert it.
    local OnLink = Safe("InsertLink hook", function(link)
        if link and input:HasFocus() then input:Insert(link) end
    end)
    -- Blizzard's own code calls ChatFrameUtil.InsertLink on this client;
    -- ChatEdit_InsertLink is only a leftover alias, so hooking that catches nothing.
    if ChatFrameUtil and ChatFrameUtil.InsertLink then
        hooksecurefunc(ChatFrameUtil, "InsertLink", OnLink)
    elseif ChatEdit_InsertLink then
        hooksecurefunc("ChatEdit_InsertLink", OnLink)
    end

    SetView(false)
    if not db.shown then frame:Hide() end
end

local function Toggle()
    if frame:IsShown() then frame:Hide() else frame:Show() end
end

------------------------------------------------------------
-- Minimap button (drag to move around the minimap)
------------------------------------------------------------
local minimapButton
local function BuildMinimapButton()
    minimapButton = ns.MinimapButton.Create({
        name = "CharacterToDoMinimapButton",
        icon = "Interface\\Icons\\INV_Misc_Note_01",
        db = db, angleKey = "minimapAngle", hideKey = "minimapHide", angle = 200,
        onClick = Toggle,
        tooltip = function(tip)
            tip:AddLine("Character To-Do")
            for i = 1, math.min(10, #db.tasks) do tip:AddLine("- " .. db.tasks[i].text, 1, 1, 1) end
            if #db.tasks == 0 then tip:AddLine("Nothing left to do!", 0.5, 1, 0.5) end
            if #db.tasks > 10 then tip:AddLine("...and " .. (#db.tasks - 10) .. " more", 0.7, 0.7, 0.7) end
            tip:AddLine("Click to open. Drag to move. /todo minimap to hide.", 0.6, 0.6, 0.6)
        end,
    })
end

------------------------------------------------------------
-- Slash command & events
------------------------------------------------------------
SLASH_CHARACTERTODO1 = "/todo"
SlashCmdList.CHARACTERTODO = Safe("/todo", function(msg)
    msg = strtrim(msg or "")
    local cmd, rest = msg:match("^(%S+)%s*(.*)$")
    cmd = cmd and cmd:lower()
    if cmd == "add" then
        AddTask(rest)
        print("|cff66ccffTo-Do:|r added \"" .. rest .. "\"")
    elseif cmd == "done" then
        SetView(true)
        frame:Show()
    elseif cmd == "clear" then
        ClearDone()
    elseif cmd == "opacity" then
        local n = tonumber(rest)
        if n then
            db.opacity = math.max(20, math.min(100, n))
            Glass.ApplyOpacity()
        end
        print("|cff66ccffTo-Do:|r glass opacity is " .. db.opacity .. "%. Change it with /todo opacity 20-100.")
    elseif cmd == "minimap" then
        print("|cff66ccffTo-Do:|r minimap button " .. (minimapButton.ToggleHidden() and "shown." or "hidden. /todo minimap brings it back."))
    elseif cmd == "log" then
        Log.Command(rest)
    elseif cmd == "errors" then
        Log.Show("errors")
    else
        Toggle()
    end
end)

local ev = NewFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function(self, event, arg1)
    if event == "ADDON_LOADED" and arg1 == ADDON then
        InitDB()
    elseif event == "PLAYER_LOGIN" then
        BuildUI()
        BuildMinimapButton()
    end
end)
