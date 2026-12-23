local _, ns = ...
local CreateFrame = ns.Log.CreateFrame   -- scripts on our frames log their errors
local C_Timer = ns.Log.Timer
local PREFIX = "|cff33ff99SimpleInvite:|r "
local db, button

local Log = ns.Log

local function Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage(PREFIX .. msg)
    Log.Add("chat", msg)
end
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

local function SendInvite(name)
    Log.Add("invite", "sent to", name)
    if C_PartyInfo and C_PartyInfo.InviteUnit then
        C_PartyInfo.InviteUnit(name)
    else
        InviteUnit(name)
    end
end

---------------------------------------------------------------------------
-- Growing past five: convert to a raid, then invite the rest
---------------------------------------------------------------------------
-- A party holds 5 counting unanswered invites. Whoever whispers after that
-- waits here until the group is a raid. You can't convert while alone, so
-- when nobody has accepted yet the wait lasts until the first one does.
local PARTY_SIZE, INVITE_LASTS, CONVERT_EVERY = 5, 60, 5
local waiting, sent = {}, {}   -- names; { name, at } of unanswered invites
local members, lastConvert, ticker = 1, nil, nil

local function Find(list, name)
    for i, entry in ipairs(list) do
        if entry == name or (type(entry) == "table" and entry.name == name) then return i end
    end
end

local function SpotsTaken()
    local now = GetTime()
    for i = #sent, 1, -1 do
        if now - sent[i].at > INVITE_LASTS then table.remove(sent, i) end
    end
    return math.max(1, GetNumGroupMembers()) + #sent
end

local function StopWaiting()
    wipe(waiting)
    if ticker then ticker:Cancel() ticker = nil end
end

local function InviteWaiting()
    if IsInRaid() then
        for _, name in ipairs(waiting) do SendInvite(name) end
        StopWaiting()
        return
    end
    while waiting[1] and SpotsTaken() < PARTY_SIZE do
        local name = table.remove(waiting, 1)
        sent[#sent + 1] = { name = name, at = GetTime() }
        SendInvite(name)
    end
    if not waiting[1] then
        StopWaiting()
    elseif IsInGroup() and UnitIsGroupLeader("player") and not InCombatLockdown()
        and (not lastConvert or GetTime() - lastConvert >= CONVERT_EVERY) then
        lastConvert = GetTime()
        Print("Party is full: converting to a raid.")
        C_PartyInfo.ConvertToRaid()
    end
end

local function Invite(name)
    local canConvert = not IsInGroup() or UnitIsGroupLeader("player")
    if IsInRaid() or not db.autoRaid or not canConvert or Find(sent, name) then
        SendInvite(name)
        return
    end
    if not Find(waiting, name) then waiting[#waiting + 1] = name end
    InviteWaiting()
    if Find(waiting, name) then Log.Add("invite", name, "waits for the raid; waiting", #waiting, "unanswered", #sent) end
    if waiting[1] and not ticker then ticker = C_Timer.NewTicker(2, InviteWaiting) end
end

local function RosterChanged()
    local count = math.max(1, GetNumGroupMembers())
    -- Each new member answers one of our invites.
    for _ = 1, count - members do table.remove(sent, 1) end
    members = count
    if waiting[1] then InviteWaiting() end
end

local function SetEnabled(on)
    db.enabled = on
    if not on then StopWaiting() end
    UpdateButton()
    Status()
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
f:RegisterEvent("GROUP_ROSTER_UPDATE")
f:SetScript("OnEvent", function(_, event, arg1, arg2)
    if event == "ADDON_LOADED" then
        if arg1 ~= "SimpleInvite" then return end
        SimpleInviteDB = SimpleInviteDB or {}
        db = SimpleInviteDB
        ns.db = db
        if db.enabled == nil then db.enabled = false end
        db.keyword = db.keyword or "inv"
        if db.autoRaid == nil then db.autoRaid = true end
        Log.snapshot = function()
            Log.Add("snapshot", "enabled", db.enabled, "keyword", db.keyword, "autoRaid", db.autoRaid, "| members",
                GetNumGroupMembers(), "raid", IsInRaid(), "leader", UnitIsGroupLeader("player"), "| waiting", waiting,
                "unanswered", #sent)
        end
        Log.Attach(db, "/si")
        CreateMinimapButton()
        ns.Groups.Init()
        return
    end
    if event == "GROUP_ROSTER_UPDATE" then
        if db then RosterChanged() end
        return
    end
    -- CHAT_MSG_WHISPER: arg1 = text, arg2 = sender
    if not db or not db.enabled then return end
    -- The game can hide chat text from addons (boss fights): leave those alone.
    if issecretvalue and (issecretvalue(arg1) or issecretvalue(arg2)) then
        Log.Add("invite", "a whisper was hidden by the game")
        return
    end
    local text = (arg1 or ""):match("^%s*(.-)%s*$"):lower()
    if text == db.keyword:lower() then
        Log.Add("invite", "keyword from", arg2)
        Invite(arg2)
    end
end)

---------------------------------------------------------------------------
-- Slash commands
---------------------------------------------------------------------------
SLASH_SIMPLEINVITE1 = "/si"
SLASH_SIMPLEINVITE2 = "/simpleinvite"
SlashCmdList.SIMPLEINVITE = Log.Guard("/si", function(input)
    input = (input or ""):match("^%s*(.-)%s*$")
    local cmd = input:lower()
    if cmd == "" or cmd == "toggle" then
        SetEnabled(not db.enabled)
    elseif cmd == "on" then
        SetEnabled(true)
    elseif cmd == "off" then
        SetEnabled(false)
    elseif cmd == "log" or cmd:match("^log%s") then
        Log.Command(cmd:sub(4))
    elseif cmd == "status" then
        Status()
    elseif cmd == "raid" then
        db.autoRaid = not db.autoRaid
        if not db.autoRaid then StopWaiting() end
        Print("Convert to a raid when the party is full: " .. (db.autoRaid and "|cff00ff00ON|r" or "|cffff4040OFF|r"))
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
        Print("/si raid - turn converting to a raid past 5 players on/off")
        Print("/si groups - raid groups: sort the raid by spec and party buffs")
        Print("/si test - the same window with an example raid")
        Print("/si button - show/hide minimap button")
        Print("/si log - troubleshooting log (log clear | verbose | chat)")
    else
        db.keyword = input
        SetEnabled(true)
    end
end)
