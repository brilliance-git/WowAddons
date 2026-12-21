-- Character To-Do: a running per-character checklist.
-- /todo            toggle the window
-- /todo add <text> add a task without opening the window
-- /todo done       open the Done list
-- /todo clear      empty the Done list
-- /todo opacity N  how solid the glass is, 20-100

local ADDON = ...
local ROW_H = 24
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
-- Glass look (same style as BiS Tracker and LFG Rivals)
-- WoW can't blur what's behind a frame, so the glass is layered: a dark
-- see-through tint, a soft white sheen, and a thin bright edge.
------------------------------------------------------------
local ACCENT_R, ACCENT_G, ACCENT_B = 0.4, 0.8, 1
local tints = {} -- background tint of every glass window, for /todo opacity

local function ApplyOpacity()
    for _, t in ipairs(tints) do t:SetColorTexture(0.05, 0.07, 0.11, db.opacity / 100) end
end

-- Vertical fade from alpha a1 (bottom) to a2 (top).
local function Gradient(tex, r, g, b, a1, a2)
    tex:SetColorTexture(1, 1, 1, 1)
    if CreateColor and tex.SetGradient
        and pcall(tex.SetGradient, tex, "VERTICAL", CreateColor(r, g, b, a1), CreateColor(r, g, b, a2)) then
        return
    end
    tex:SetColorTexture(r, g, b, (a1 + a2) / 2)
end

-- 1px outline, `inset` pixels inside the frame's edge.
local function Outline(f, r, g, b, a, inset)
    local function Line(p1, x1, y1, p2, x2, y2)
        local t = f:CreateTexture(nil, "BORDER")
        t:SetColorTexture(r, g, b, a)
        t:SetPoint(p1, x1, y1)
        t:SetPoint(p2, x2, y2)
        return t
    end
    local i = inset
    Line("TOPLEFT", i, -i, "TOPRIGHT", -i, -i):SetHeight(1)
    Line("BOTTOMLEFT", i, i, "BOTTOMRIGHT", -i, i):SetHeight(1)
    Line("TOPLEFT", i, -i, "BOTTOMLEFT", i, i):SetWidth(1)
    Line("TOPRIGHT", -i, -i, "BOTTOMRIGHT", -i, i):SetWidth(1)
end

local function Hover(f, r, g, b, a)
    local hl = f:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(r, g, b, a)
end

-- A strip across the top or bottom of a window.
local function Band(f, edge, height, sublevel)
    local t = f:CreateTexture(nil, "BACKGROUND", nil, sublevel)
    local y = edge == "TOP" and -1 or 1
    t:SetPoint(edge .. "LEFT", 1, y)
    t:SetPoint(edge .. "RIGHT", -1, y)
    t:SetHeight(height)
    return t
end

local function GlassButton(parent, text, w, h)
    local b = NewFrame("Button", nil, parent)
    b:SetSize(w, h)
    local bg = b:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    Gradient(bg, 1, 1, 1, 0.05, 0.16)
    Outline(b, 1, 1, 1, 0.22, 0)
    Hover(b, ACCENT_R, ACCENT_G, ACCENT_B, 0.2)
    local fs = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("CENTER", 0, 0)
    b:SetFontString(fs)
    b:SetPushedTextOffset(1, -1)
    b:SetText(text)
    return b
end

-- A small borderless "x" that glows red.
local function CrossButton(parent, size, onClick)
    local b = NewFrame("Button", nil, parent)
    b:SetSize(size, size)
    Hover(b, 1, 0.3, 0.3, 0.35)
    local x = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    x:SetPoint("CENTER", 0, 1)
    x:SetTextColor(0.8, 0.85, 0.9)
    x:SetText("x")
    b:SetScript("OnClick", onClick)
    return b
end

-- Movable glass window that Escape closes. Returns the frame and its title.
local function GlassWindow(name, w, h)
    local f = NewFrame("Frame", name, UIParent)
    f:SetSize(w, h)
    local tint = f:CreateTexture(nil, "BACKGROUND", nil, -8)
    tint:SetAllPoints()
    table.insert(tints, tint)
    ApplyOpacity()
    Gradient(Band(f, "TOP", 110, -7), 1, 1, 1, 0, 0.08)
    Gradient(Band(f, "BOTTOM", 60, -7), ACCENT_R, ACCENT_G, ACCENT_B, 0.08, 0)
    Gradient(Band(f, "TOP", 26, -6), 1, 1, 1, 0.03, 0.10)
    local sep = f:CreateTexture(nil, "BORDER")
    sep:SetPoint("TOPLEFT", 1, -27)
    sep:SetPoint("TOPRIGHT", -1, -27)
    sep:SetHeight(1)
    sep:SetColorTexture(1, 1, 1, 0.12)
    Outline(f, 1, 1, 1, 0.24, 0)
    Outline(f, 0, 0, 0, 0.55, 1)

    local t = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    t:SetPoint("TOPLEFT", 12, -8)
    t:SetTextColor(ACCENT_R, ACCENT_G, ACCENT_B)
    CrossButton(f, 20, function() f:Hide() end):SetPoint("TOPRIGHT", -4, -4)

    f:SetMovable(true)
    f:EnableMouse(true)
    f:SetClampedToScreen(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    tinsert(UISpecialFrames, name)
    return f, t
end

-- Scroll area with a slim bar that only shows when there is something to scroll.
local function GlassScroll(name, parent)
    local sf = NewFrame("ScrollFrame", name, parent)
    local bar = NewFrame("Slider", nil, parent)
    bar:SetOrientation("VERTICAL")
    bar:SetWidth(6)
    bar:SetPoint("TOPLEFT", sf, "TOPRIGHT", 5, 0)
    bar:SetPoint("BOTTOMLEFT", sf, "BOTTOMRIGHT", 5, 0)
    local track = bar:CreateTexture(nil, "BACKGROUND")
    track:SetAllPoints()
    track:SetColorTexture(1, 1, 1, 0.06)
    local thumb = bar:CreateTexture(nil, "ARTWORK")
    thumb:SetColorTexture(ACCENT_R, ACCENT_G, ACCENT_B, 0.55)
    thumb:SetSize(6, 40)
    bar:SetThumbTexture(thumb)
    bar:SetMinMaxValues(0, 0)
    bar:SetValue(0)
    bar:Hide()
    bar:SetScript("OnValueChanged", function(_, value) sf:SetVerticalScroll(value) end)

    sf:SetScript("OnVerticalScroll", function(_, offset) bar:SetValue(offset) end)
    sf:SetScript("OnScrollRangeChanged", function(self, _, range)
        range = range or 0
        bar:SetMinMaxValues(0, range)
        bar:SetShown(range > 0.5)
        if self:GetVerticalScroll() > range then self:SetVerticalScroll(range) end
    end)
    sf:EnableMouseWheel(true)
    sf:SetScript("OnMouseWheel", function(self, delta)
        local pos = self:GetVerticalScroll() - delta * ROW_H * 2
        self:SetVerticalScroll(math.max(0, math.min(pos, self:GetVerticalScrollRange())))
    end)
    return sf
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
    db.opacity = db.opacity or 80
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
    Hover(b, ACCENT_R, ACCENT_G, ACCENT_B, 0.25)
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
    local box = r.check:CreateTexture(nil, "BACKGROUND")
    box:SetAllPoints()
    box:SetColorTexture(0, 0, 0, 0.35)
    Outline(r.check, 1, 1, 1, 0.35, 0)
    Hover(r.check, ACCENT_R, ACCENT_G, ACCENT_B, 0.35)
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

    r.del = CrossButton(r, 16, function()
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
    frame, title = GlassWindow("CharacterToDoFrame", 340, 420)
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

    input = NewFrame("EditBox", nil, frame)
    input:SetSize(254, 22)
    input:SetPoint("TOPLEFT", 12, -37)
    input:SetFontObject(ChatFontNormal)
    input:SetTextInsets(8, 8, 0, 0)
    local inputBg = input:CreateTexture(nil, "BACKGROUND")
    inputBg:SetAllPoints()
    inputBg:SetColorTexture(0, 0, 0, 0.35)
    Outline(input, 1, 1, 1, 0.2, 0)
    local focusLine = input:CreateTexture(nil, "ARTWORK")
    focusLine:SetPoint("BOTTOMLEFT", 1, 1)
    focusLine:SetPoint("BOTTOMRIGHT", -1, 1)
    focusLine:SetHeight(1)
    focusLine:SetColorTexture(ACCENT_R, ACCENT_G, ACCENT_B, 0.9)
    focusLine:Hide()
    local hint = input:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    hint:SetPoint("LEFT", 8, 0)
    hint:SetText("Add a task...")
    local function UpdateHint(self) hint:SetShown(self:GetText() == "" and not self:HasFocus()) end
    input:SetScript("OnTextChanged", UpdateHint)
    input:SetScript("OnEditFocusGained", function()
        focusLine:Show()
        hint:Hide()
    end)
    input:SetScript("OnEditFocusLost", function(self)
        focusLine:Hide()
        self:HighlightText(0, 0)
        hint:SetShown(self:GetText() == "")
    end)
    input:SetAutoFocus(false)
    input:SetMaxLetters(255)
    input:SetScript("OnEnterPressed", Submit)
    input:SetScript("OnEscapePressed", function(self)
        if editingIndex then StopEdit() end
        self:ClearFocus()
    end)

    addBtn = GlassButton(frame, "Add", 56, 22)
    addBtn:SetPoint("LEFT", input, "RIGHT", 6, 0)
    addBtn:SetScript("OnClick", Submit)

    scroll = GlassScroll("CharacterToDoScroll", frame)
    scroll:SetPoint("TOPLEFT", 12, -68)
    scroll:SetPoint("BOTTOMRIGHT", -20, 44)

    content = NewFrame("Frame", nil, scroll)
    content:SetSize(308, 1)
    scroll:SetScrollChild(content)

    dropIndicator = content:CreateTexture(nil, "OVERLAY")
    dropIndicator:SetHeight(2)
    dropIndicator:SetColorTexture(ACCENT_R, ACCENT_G, ACCENT_B, 1)
    dropIndicator:Hide()

    viewBtn = GlassButton(frame, "", 130, 22)
    viewBtn:SetPoint("BOTTOMLEFT", 12, 12)
    viewBtn:SetScript("OnClick", function() SetView(not viewDone) end)

    clearBtn = GlassButton(frame, "Clear done", 90, 22)
    clearBtn:SetPoint("LEFT", viewBtn, "RIGHT", 6, 0)
    clearBtn:SetScript("OnClick", ClearDone)

    countText = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    countText:SetPoint("BOTTOMRIGHT", -14, 18)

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
        local errTitle
        errFrame, errTitle = GlassWindow("CharacterToDoErrorFrame", 560, 400)
        errFrame:SetPoint("CENTER")
        errFrame:SetFrameStrata("DIALOG")
        errTitle:SetText("Character To-Do: Error Log (Ctrl+A, Ctrl+C to copy)")

        local sf = GlassScroll("CharacterToDoErrorScroll", errFrame)
        sf:SetPoint("TOPLEFT", 14, -36)
        sf:SetPoint("BOTTOMRIGHT", -20, 14)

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
    elseif cmd == "opacity" then
        local n = tonumber(rest)
        if n then
            db.opacity = math.max(20, math.min(100, n))
            ApplyOpacity()
        end
        print("|cff66ccffTo-Do:|r glass opacity is " .. db.opacity .. "%. Change it with /todo opacity 20-100.")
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
