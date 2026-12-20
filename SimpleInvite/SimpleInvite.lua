local _, ns = ...
local PREFIX = "|cff33ff99SimpleInvite:|r "
local db, button

local function Print(msg) DEFAULT_CHAT_FRAME:AddMessage(PREFIX .. msg) end
ns.Print = Print

local function Status()
    Print((db.enabled and "|cff00ff00ON|r" or "|cffff4040OFF|r") .. " - keyword: \"" .. db.keyword .. "\"")
end

local function UpdateButton()
    if not button then return end
    button.icon:SetDesaturated(not db.enabled)
    button.icon:SetVertexColor(db.enabled and 1 or 0.6, db.enabled and 1 or 0.6, db.enabled and 1 or 0.6)
    if db.minimapHidden then button:Hide() else button:Show() end
end

local function SetEnabled(on)
    db.enabled = on
    UpdateButton()
    Status()
end

local function Invite(name)
    if C_PartyInfo and C_PartyInfo.InviteUnit then
        C_PartyInfo.InviteUnit(name)
    else
        InviteUnit(name)
    end
end

---------------------------------------------------------------------------
-- Minimap button
---------------------------------------------------------------------------
local function PositionButton()
    local angle = math.rad(db.minimapAngle or 200)
    local r = (Minimap:GetWidth() / 2) + 5
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * r, math.sin(angle) * r)
end

local function DragUpdate()
    local mx, my = Minimap:GetCenter()
    local cx, cy = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale()
    cx, cy = cx / scale, cy / scale
    db.minimapAngle = math.deg(math.atan2(cy - my, cx - mx))
    PositionButton()
end

local function CreateMinimapButton()
    button = CreateFrame("Button", "SimpleInviteMinimapButton", Minimap)
    button:SetSize(31, 31)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(8)
    button:RegisterForClicks("AnyUp")
    button:RegisterForDrag("LeftButton")
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    local bg = button:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    bg:SetSize(20, 20)
    bg:SetPoint("TOPLEFT", 7, -5)

    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetTexture("Interface\\Icons\\INV_Letter_15")
    icon:SetSize(17, 17)
    icon:SetPoint("TOPLEFT", 7, -6)
    button.icon = icon

    local border = button:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT")

    button:SetScript("OnClick", function(_, mouse)
        if mouse == "RightButton" then
            ns.ToggleGroups()
        else
            SetEnabled(not db.enabled)
        end
        if GameTooltip:IsOwned(button) then button:GetScript("OnEnter")(button) end
    end)
    button:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", DragUpdate) end)
    button:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:ClearLines()
        GameTooltip:AddLine("Simple Invite")
        GameTooltip:AddLine(db.enabled and "|cff00ff00ON|r" or "|cffff4040OFF|r")
        GameTooltip:AddLine("Keyword: \"" .. db.keyword .. "\"", 1, 1, 1)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Left-click: toggle", 0.7, 0.7, 0.7)
        GameTooltip:AddLine("Right-click: raid groups", 0.7, 0.7, 0.7)
        GameTooltip:AddLine("Drag: move", 0.7, 0.7, 0.7)
        GameTooltip:AddLine("/si <word>: set keyword", 0.7, 0.7, 0.7)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)

    PositionButton()
    UpdateButton()
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("CHAT_MSG_WHISPER")
f:SetScript("OnEvent", function(_, event, arg1, arg2)
    if event == "ADDON_LOADED" then
        if arg1 ~= "SimpleInvite" then return end
        SimpleInviteDB = SimpleInviteDB or {}
        db = SimpleInviteDB
        ns.db = db
        if db.enabled == nil then db.enabled = false end
        db.keyword = db.keyword or "inv"
        CreateMinimapButton()
        ns.Groups.Init()
        return
    end
    -- CHAT_MSG_WHISPER: arg1 = text, arg2 = sender
    if not db or not db.enabled then return end
    -- The game can hide chat text from addons (boss fights): leave those alone.
    if issecretvalue and (issecretvalue(arg1) or issecretvalue(arg2)) then return end
    local text = (arg1 or ""):match("^%s*(.-)%s*$"):lower()
    if text == db.keyword:lower() then
        Invite(arg2)
    end
end)

---------------------------------------------------------------------------
-- Slash commands
---------------------------------------------------------------------------
SLASH_SIMPLEINVITE1 = "/si"
SLASH_SIMPLEINVITE2 = "/simpleinvite"
SlashCmdList.SIMPLEINVITE = function(input)
    input = (input or ""):match("^%s*(.-)%s*$")
    local cmd = input:lower()
    if cmd == "" or cmd == "toggle" then
        SetEnabled(not db.enabled)
    elseif cmd == "on" then
        SetEnabled(true)
    elseif cmd == "off" then
        SetEnabled(false)
    elseif cmd == "status" then
        Status()
    elseif cmd == "groups" then
        ns.ToggleGroups()
    elseif cmd == "test" then
        ns.Groups.ToggleTest(true)
        ns.ToggleGroups(true)
    elseif cmd == "button" then
        db.minimapHidden = not db.minimapHidden
        UpdateButton()
        Print("Minimap button " .. (db.minimapHidden and "hidden" or "shown") .. ".")
    elseif cmd == "help" then
        Print("/si - toggle on/off")
        Print("/si <word> - set keyword and turn on")
        Print("/si on | off | status")
        Print("/si groups - raid groups: sort the raid by spec and party buffs")
        Print("/si test - the same window with an example raid")
        Print("/si button - show/hide minimap button")
    else
        db.keyword = input
        SetEnabled(true)
    end
end
