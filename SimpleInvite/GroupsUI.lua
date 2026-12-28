-- The raid groups window (/si groups, or right-click the minimap button).
local _, ns = ...
local CreateFrame = ns.Log.CreateFrame   -- scripts on our frames log their errors
local Opt, Groups = ns.Opt, ns.Groups

local BOX_W, BOX_H, GAP, PAD, TOP = 196, 124, 8, 12, 58
local win, boxes

local function ClassColor(class)
    local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if c then return c.r, c.g, c.b end
    return 1, 1, 1
end

local function Text(parent, font, ...)
    local t = parent:CreateFontString(nil, "OVERLAY", font)
    if ... then t:SetPoint(...) end
    t:SetJustifyH("LEFT")
    t:SetWordWrap(false)
    return t
end

local function Fill(frame, r, g, b, a)
    local t = frame:CreateTexture(nil, "BACKGROUND")
    t:SetAllPoints()
    t:SetColorTexture(r, g, b, a)
    return t
end

local function Button(text, width, onClick)
    local b = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
    b:SetSize(width, 24)
    b:SetText(text)
    b:SetScript("OnClick", function() onClick() end)
    return b
end

local function RowTooltip(row)
    local p = row.player
    if not p then return end
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    GameTooltip:ClearLines()
    GameTooltip:AddLine(p.name, ClassColor(p.class))
    local source = p.manual and "set by you" or p.known and "from their talents" or "guessed: talents not read yet"
    GameTooltip:AddLine(Opt.SpecName(p.class, p.spec) .. " (" .. source .. ")", 1, 1, 1)
    if p.online == false then GameTooltip:AddLine("Offline", 1, 0.3, 0.3) end
    if row.group ~= p.group then
        GameTooltip:AddLine("Moves from group " .. p.group .. " to group " .. row.group, 1, 0.82, 0)
    end
    if p.locked then GameTooltip:AddLine("Locked to this group", 1, 0.82, 0) end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("Left-click: change spec", 0.7, 0.7, 0.7)
    GameTooltip:AddLine("Right-click: lock to their current group", 0.7, 0.7, 0.7)
    GameTooltip:Show()
end

local function CreateBox(index)
    local box = CreateFrame("Frame", nil, win)
    box:SetSize(BOX_W, BOX_H)
    local col, line = (index - 1) % 4, math.floor((index - 1) / 4)
    box:SetPoint("TOPLEFT", PAD + col * (BOX_W + GAP), -TOP - line * (BOX_H + GAP))
    Fill(box, 1, 1, 1, 0.05)
    box.title = Text(box, "GameFontNormal", "TOPLEFT", 6, -5)
    box.title:SetText("Group " .. index)
    box.buffs = Text(box, "GameFontHighlightSmall", "BOTTOMLEFT", 6, 5)
    box.buffs:SetWidth(BOX_W - 12)
    box.rows = {}
    for i = 1, Opt.SIZE do
        local row = CreateFrame("Button", nil, box)
        row:SetSize(BOX_W - 8, 16)
        row:SetPoint("TOPLEFT", 4, -6 - i * 16)
        row:RegisterForClicks("AnyUp")
        row.group = index
        row.name = Text(row, "GameFontHighlightSmall", "LEFT", 2, 0)
        row.name:SetWidth(104)
        row.spec = Text(row, "GameFontDisableSmall", "LEFT", 108, 0)
        row.spec:SetWidth(BOX_W - 118)
        local hl = row:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetColorTexture(1, 1, 1, 0.1)
        row:SetScript("OnClick", function(self, mouse)
            if not self.player or Groups.applying or Groups.working then return end
            GameTooltip:Hide()
            if mouse == "RightButton" then Groups.ToggleLock(self.player) else Groups.CycleSpec(self.player) end
        end)
        row:SetScript("OnEnter", RowTooltip)
        row:SetScript("OnLeave", function() GameTooltip:Hide() end)
        box.rows[i] = row
    end
    return box
end

local function Create()
    win = CreateFrame("Frame", "SimpleInviteGroupsFrame", UIParent)
    win:SetSize(PAD * 2 + BOX_W * 4 + GAP * 3, TOP + BOX_H * 2 + GAP + 96)
    win:SetPoint("CENTER")
    win:SetFrameStrata("HIGH")
    win:SetClampedToScreen(true)
    win:EnableMouse(true)
    win:SetMovable(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", win.StartMoving)
    win:SetScript("OnDragStop", win.StopMovingOrSizing)
    Fill(win, 0.06, 0.06, 0.08, 0.95)
    tinsert(UISpecialFrames, "SimpleInviteGroupsFrame")   -- Esc closes it

    Text(win, "GameFontNormalLarge", "TOPLEFT", PAD, -12):SetText("Raid Groups")
    win.view = Text(win, "GameFontHighlight", "TOPLEFT", PAD, -36)
    local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", 0, 0)

    boxes = {}
    for i = 1, Opt.GROUPS do boxes[i] = CreateBox(i) end

    win.summary = Text(win, "GameFontHighlight", "BOTTOMLEFT", PAD, 62)
    win.summary:SetWordWrap(true)
    win.summary:SetSpacing(3)
    win.summary:SetWidth(BOX_W * 4)
    win.status = Text(win, "GameFontNormalSmall", "BOTTOMLEFT", PAD, 44)
    win.status:SetWidth(BOX_W * 4)

    win.optimize = Button("Optimize", 104, Groups.Optimize)
    win.optimize:SetPoint("BOTTOMLEFT", PAD, 12)
    win.apply = Button("Apply", 104, Groups.Apply)
    win.apply:SetPoint("LEFT", win.optimize, "RIGHT", 6, 0)
    win.discard = Button("Show current", 104, function() Groups.ClearPlan() end)
    win.discard:SetPoint("LEFT", win.apply, "RIGHT", 6, 0)
    win.rescan = Button("Reread specs", 104, Groups.Rescan)
    win.rescan:SetPoint("LEFT", win.discard, "RIGHT", 6, 0)

    local check = CreateFrame("CheckButton", nil, win, "UICheckButtonTemplate")
    check:SetSize(24, 24)
    check:SetPoint("LEFT", win.rescan, "RIGHT", 12, 0)
    check:SetChecked(ns.db.tremor)
    check:SetScript("OnClick", function(self)
        ns.db.tremor = self:GetChecked() and true or false
        Groups.ClearPlan(ns.db.tremor and "Tremor first. Click Optimize." or "Tremor ignored. Click Optimize.")
    end)
    Text(win, "GameFontHighlightSmall", "LEFT", check, "RIGHT", 2, 0):SetText("Fear fight: Tremor Totem first")

    win:SetScript("OnShow", function() ns.RefreshGroups() end)
    win:SetScript("OnHide", function() if Groups.test then Groups.ToggleTest(false) end end)
    win:Hide()
end

local function SummaryText(s)
    local short = s.tanksCovered < s.tanks or s.healersCovered < s.healers
    local text = string.format("Tremor reaches %s%d/%d|r players: %d/%d tanks, %d/%d healers",
        short and "|cffff6060" or "|cff60ff60", s.covered, s.total, s.tanksCovered, s.tanks,
        s.healersCovered, s.healers)
    if s.shadows > 0 then
        text = text .. string.format(". With a shadow priest: %d/%d healers", s.healersSpirit, s.healers)
    end
    return text
end

function ns.RefreshGroups()
    if not win or not win:IsShown() then return end
    local players, why = Groups.Roster()
    local plan = Groups.plan
    local current = Opt.Current(players or {}, { tremor = ns.db.tremor })
    local groups = plan and plan.groups or current
    local guessed = 0
    for _, p in ipairs(players or {}) do if not p.known then guessed = guessed + 1 end end

    for gi, box in ipairs(boxes) do
        local buffs, tremor = Opt.GroupBuffs(groups[gi])
        local row = 0
        for s = 1, Opt.SIZE do
            local p = groups[gi][s]
            if p then
                row = row + 1
                local line = box.rows[row]
                line.player = p
                line.name:SetText((p.group ~= gi and "|cffffd100>|r " or "") .. (p.locked and "|cffffd100*|r " or "") .. p.name)
                line.name:SetTextColor(ClassColor(p.class))
                line:SetAlpha(p.online == false and 0.5 or 1)
                line.spec:SetText(Opt.SpecName(p.class, p.spec) .. (p.known and "" or " ?"))
                line:Show()
            end
        end
        for i = row + 1, Opt.SIZE do
            box.rows[i].player = nil
            box.rows[i]:Hide()
        end
        local text = table.concat(buffs, ", ")
        if row > 0 and ns.db.tremor and not tremor then
            text = "|cffff6060No Tremor|r" .. (text ~= "" and ", " .. text or "")
        end
        box.buffs:SetText(text)
    end

    win.view:SetText((Groups.test and "|cff80c0ffExample raid|r - " or "")
        .. (plan and "Proposed groups (> moves, * locked)" or "Current groups")
        .. (guessed > 0 and ("   |cffffd100" .. guessed .. " specs guessed (?), reading talents...|r") or ""))
    if not players then
        win.summary:SetText("")
    elseif plan then
        win.summary:SetText("Now: " .. SummaryText(Opt.Summary(current))
            .. "\nProposed: " .. SummaryText(Opt.Summary(groups)))
    else
        win.summary:SetText("Now: " .. SummaryText(Opt.Summary(current)))
    end
    win.status:SetText(players and Groups.status or why)
    win.optimize:SetEnabled(players ~= nil and not Groups.working and not Groups.applying)
    win.apply:SetEnabled(plan ~= nil and not Groups.test and not Groups.applying)
    win.discard:SetEnabled(plan ~= nil and not Groups.applying)
    win.rescan:SetEnabled(players ~= nil and not Groups.test and not Groups.applying)
end

function ns.GroupsShown() return win ~= nil and win:IsShown() end

function ns.ToggleGroups(show)
    if not win then Create() end
    if show or not win:IsShown() then
        win:Show()
        ns.RefreshGroups()
    else
        win:Hide()
    end
end
