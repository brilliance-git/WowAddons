-- Character To-Do: a running per-character checklist.
-- /todo            toggle the window
-- /todo add <text> add a task without opening the window
-- /todo done       open the Done list
-- /todo clear      empty the Done list

local ADDON = ...
local ROW_H = 22
local db
local frame, input, addBtn, scroll, content, countText, title, viewBtn, clearBtn
local rows = {}
local editingIndex
local viewDone = false -- false = To-Do list, true = Done list

------------------------------------------------------------
-- Error logging
-- Every script handler runs through Safe(). Errors are caught, de-duplicated
-- and saved to CharacterToDoErrors (WTF\Account\<acct>\SavedVariables\CharacterToDo.lua)
-- instead of spamming the Lua error popup. /todo errors to view.
------------------------------------------------------------
local MAX_LOG = 50
local sessionErrors, warned = 0, false

local function LogError(where, err, stack)
    CharacterToDoErrors = CharacterToDoErrors or {}
    local log = CharacterToDoErrors
    local msg = tostring(err)
    local now = date("%Y-%m-%d %H:%M:%S")
    sessionErrors = sessionErrors + 1

    for _, e in ipairs(log) do
        if e.where == where and e.msg == msg then
            e.count = e.count + 1
            e.last = now
            return
        end
    end

    local _, build = GetBuildInfo()
    table.insert(log, {
        where = where,
        msg = msg,
        stack = stack,
        count = 1,
        first = now,
        last = now,
        char = (UnitName("player") or "?"),
        build = build,
    })
    while #log > MAX_LOG do table.remove(log, 1) end

    if not warned then
        warned = true
        print("|cffff5555Character To-Do hit an error.|r Type |cffffff00/todo errors|r to see details.")
    end
end

local function Safe(where, fn)
    return function(...)
        local n, args = select("#", ...), { ... }
        local ok, res = xpcall(function() return fn(unpack(args, 1, n)) end, function(err)
            LogError(where, err, debugstack and debugstack(2, 12, 0) or "")
            return err
        end)
        return ok, res
    end
end

-- CreateFrame replacement: any SetScript on our frames is automatically wrapped.
local function NewFrame(frameType, name, parent, template)
    local f = CreateFrame(frameType, name, parent, template)
    local origSetScript = f.SetScript
    f.SetScript = function(self, script, fn)
        if type(fn) == "function" then
            local label = (name or frameType) .. ":" .. script
            local wrapped = Safe(label, fn)
            if script == "OnUpdate" then
                -- An OnUpdate that errors would fire every frame: shut it off after the first failure.
                local inner = wrapped
                wrapped = function(s, ...)
                    if not inner(s, ...) then origSetScript(s, "OnUpdate", nil) end
                end
            end
            return origSetScript(self, script, wrapped)
        end
        return origSetScript(self, script, fn)
    end
    return f
end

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
    db.minimapAngle = db.minimapAngle or 200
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
local function SmallButton(parent, texture, onClick)
    local b = NewFrame("Button", nil, parent)
    b:SetSize(16, 16)
    b:SetNormalTexture(texture)
    b:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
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

    local hl = r:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(1, 1, 1, 0.08)

    r.check = NewFrame("CheckButton", nil, r, "UICheckButtonTemplate")
    r.check:SetSize(22, 22)
    r.check:SetPoint("LEFT", 0, 0)
    r.check:SetScript("OnClick", function()
        if viewDone then RestoreTask(r.index) else CompleteTask(r.index) end
    end)

    r.del = SmallButton(r, "Interface\\Buttons\\UI-StopButton", function()
        table.remove(viewDone and db.done or db.tasks, r.index)
        if editingIndex then StopEdit() end
        Refresh()
    end)
    r.del:SetPoint("RIGHT", -2, 0)

    r.down = SmallButton(r, "Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up", function()
        if IsShiftKeyDown() then
            MoveTask(r.index, #db.tasks)
        else
            MoveTask(r.index, r.index + 1)
        end
    end)
    r.down:SetPoint("RIGHT", r.del, "LEFT", -2, 0)

    r.up = SmallButton(r, "Interface\\ChatFrame\\UI-ChatIcon-ScrollUp-Up", function()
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
    scroll:SetPoint("TOPLEFT", 14, done and -40 or -70) -- no input box above the Done list
    scroll:SetVerticalScroll(0)
    Refresh()
end

------------------------------------------------------------
-- Main window
------------------------------------------------------------
local function BuildUI()
    frame = NewFrame("Frame", "CharacterToDoFrame", UIParent,
        BackdropTemplateMixin and "BackdropTemplate" or nil)
    frame:SetSize(340, 420)
    frame:SetFrameStrata("MEDIUM")
    if frame.SetBackdrop then
        frame:SetBackdrop({
            bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
            edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
            tile = true, tileSize = 32, edgeSize = 24,
            insets = { left = 6, right = 6, top = 6, bottom = 6 },
        })
    end
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:SetClampedToScreen(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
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
    tinsert(UISpecialFrames, "CharacterToDoFrame") -- Escape closes it

    title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOP", 0, -14)

    local close = NewFrame("Button", nil, frame, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -4, -4)

    input = NewFrame("EditBox", nil, frame, "InputBoxTemplate")
    input:SetSize(240, 22)
    input:SetPoint("TOPLEFT", 22, -40)
    input:SetAutoFocus(false)
    input:SetMaxLetters(255)
    input:SetScript("OnEnterPressed", Submit)
    input:SetScript("OnEscapePressed", function(self)
        if editingIndex then StopEdit() end
        self:ClearFocus()
    end)

    addBtn = NewFrame("Button", nil, frame, "UIPanelButtonTemplate")
    addBtn:SetSize(56, 22)
    addBtn:SetPoint("LEFT", input, "RIGHT", 6, 0)
    addBtn:SetText("Add")
    addBtn:SetScript("OnClick", Submit)

    scroll = NewFrame("ScrollFrame", "CharacterToDoScroll", frame, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 14, -70)
    scroll:SetPoint("BOTTOMRIGHT", -34, 44)

    content = NewFrame("Frame", nil, scroll)
    content:SetSize(290, 1)
    scroll:SetScrollChild(content)

    dropIndicator = content:CreateTexture(nil, "OVERLAY")
    dropIndicator:SetHeight(2)
    dropIndicator:SetColorTexture(1, 0.82, 0, 1)
    dropIndicator:Hide()

    viewBtn = NewFrame("Button", nil, frame, "UIPanelButtonTemplate")
    viewBtn:SetSize(130, 22)
    viewBtn:SetPoint("BOTTOMLEFT", 14, 14)
    viewBtn:SetScript("OnClick", function() SetView(not viewDone) end)

    clearBtn = NewFrame("Button", nil, frame, "UIPanelButtonTemplate")
    clearBtn:SetSize(90, 22)
    clearBtn:SetPoint("LEFT", viewBtn, "RIGHT", 6, 0)
    clearBtn:SetText("Clear done")
    clearBtn:SetScript("OnClick", ClearDone)

    countText = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    countText:SetPoint("BOTTOMRIGHT", -18, 20)

    -- Shift-click an item/quest/spell link while typing to insert it.
    if ChatEdit_InsertLink then
        hooksecurefunc("ChatEdit_InsertLink", Safe("ChatEdit_InsertLink hook", function(link)
            if link and input:HasFocus() then input:Insert(link) end
        end))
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
local function BuildMinimapButton()
    local b = NewFrame("Button", "CharacterToDoMinimapButton", Minimap)
    b:SetSize(31, 31)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel(8)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:RegisterForDrag("LeftButton")
    b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    local bg = b:CreateTexture(nil, "BACKGROUND")
    bg:SetSize(20, 20)
    bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    bg:SetPoint("TOPLEFT", 7, -5)
    local icon = b:CreateTexture(nil, "ARTWORK")
    icon:SetSize(17, 17)
    icon:SetTexture("Interface\\Icons\\INV_Misc_Note_01")
    icon:SetPoint("TOPLEFT", 7, -6)
    local border = b:CreateTexture(nil, "OVERLAY")
    border:SetSize(53, 53)
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetPoint("TOPLEFT")

    local function Place()
        local a = math.rad(db.minimapAngle)
        b:ClearAllPoints()
        b:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * 80, math.sin(a) * 80)
    end
    Place()

    b:SetScript("OnDragStart", function(self)
        self:SetScript("OnUpdate", function()
            local mx, my = Minimap:GetCenter()
            local cx, cy = GetCursorPosition()
            local s = Minimap:GetEffectiveScale()
            db.minimapAngle = math.deg(math.atan2(cy / s - my, cx / s - mx))
            Place()
        end)
    end)
    b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    b:SetScript("OnClick", Toggle)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("Character To-Do")
        local open = 0
        for _, t in ipairs(db.tasks) do
            if not t.done then
                open = open + 1
                if open <= 10 then GameTooltip:AddLine("- " .. t.text, 1, 1, 1) end
            end
        end
        if open == 0 then GameTooltip:AddLine("Nothing left to do!", 0.5, 1, 0.5) end
        if open > 10 then GameTooltip:AddLine("...and " .. (open - 10) .. " more", 0.7, 0.7, 0.7) end
        GameTooltip:AddLine("Click to open. Drag to move.", 0.6, 0.6, 0.6)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

------------------------------------------------------------
-- Slash command & events
------------------------------------------------------------
------------------------------------------------------------
-- Error viewer: a copyable text window
------------------------------------------------------------
local errFrame, errBox

local function ErrorReport()
    local log = CharacterToDoErrors or {}
    if #log == 0 then return "No errors logged. Nice." end
    local out = { string.format("%d unique error(s), %d this session.\n", #log, sessionErrors) }
    for i = #log, 1, -1 do -- newest first
        local e = log[i]
        table.insert(out, string.format("#%d  [%s]  x%d   first %s, last %s  (%s, build %s)\n%s\n%s",
            i, e.where, e.count, e.first, e.last, e.char or "?", e.build or "?", e.msg, e.stack or ""))
    end
    return table.concat(out, "\n")
end

local function ShowErrors()
    if not errFrame then
        errFrame = NewFrame("Frame", "CharacterToDoErrorFrame", UIParent,
            BackdropTemplateMixin and "BackdropTemplate" or nil)
        errFrame:SetSize(560, 400)
        errFrame:SetPoint("CENTER")
        errFrame:SetFrameStrata("DIALOG")
        if errFrame.SetBackdrop then
            errFrame:SetBackdrop({
                bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
                edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
                tile = true, tileSize = 32, edgeSize = 24,
                insets = { left = 6, right = 6, top = 6, bottom = 6 },
            })
        end
        errFrame:SetMovable(true)
        errFrame:EnableMouse(true)
        errFrame:RegisterForDrag("LeftButton")
        errFrame:SetScript("OnDragStart", errFrame.StartMoving)
        errFrame:SetScript("OnDragStop", errFrame.StopMovingOrSizing)
        tinsert(UISpecialFrames, "CharacterToDoErrorFrame")

        local title = errFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        title:SetPoint("TOP", 0, -14)
        title:SetText("Character To-Do: Error Log (Ctrl+A, Ctrl+C to copy)")

        local close = NewFrame("Button", nil, errFrame, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT", -4, -4)

        local sf = NewFrame("ScrollFrame", "CharacterToDoErrorScroll", errFrame, "UIPanelScrollFrameTemplate")
        sf:SetPoint("TOPLEFT", 16, -40)
        sf:SetPoint("BOTTOMRIGHT", -34, 16)

        errBox = NewFrame("EditBox", nil, sf)
        errBox:SetMultiLine(true)
        errBox:SetAutoFocus(false)
        errBox:SetFontObject(ChatFontNormal)
        errBox:SetWidth(500)
        errBox:SetScript("OnEscapePressed", function() errFrame:Hide() end)
        sf:SetScrollChild(errBox)
    end
    errBox:SetText(ErrorReport())
    errBox:SetCursorPosition(0)
    errFrame:Show()
end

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
    elseif cmd == "errors" then
        if rest == "clear" then
            CharacterToDoErrors = {}
            sessionErrors, warned = 0, false
            print("|cff66ccffTo-Do:|r error log cleared.")
        else
            ShowErrors()
        end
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
