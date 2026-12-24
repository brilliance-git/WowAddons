-- QuickRoll: a lightweight roll-off tool.
-- Load an item (drag it onto the window, Alt+Click it, or /qr [item]),
-- press Start, collect /roll results, press Award, and optionally let the
-- addon drop the item into the trade window when the winner trades you.

local ADDON, ns = ...
local Log = ns.Log
local CreateFrame = Log.CreateFrame   -- scripts on our frames log their errors
local C_Timer = Log.Timer
local PREFIX = "|cff33ff99QuickRoll|r: "

local DEFAULTS = {
    duration = 15,     -- seconds; 0 = no timer, stop manually
    autoTrade = true,  -- put awarded items into the trade window automatically
    minimapAngle = 220, -- degrees around the minimap
    hideMinimap = false,
}

------------------------------------------------------------------------
-- API shims (C_Container on newer clients, globals on older ones)
------------------------------------------------------------------------
local CC = C_Container
local GetNumSlots = (CC and CC.GetContainerNumSlots) or GetContainerNumSlots
local GetSlotLink = (CC and CC.GetContainerItemLink) or GetContainerItemLink
local UseSlot = (CC and CC.UseContainerItem) or UseContainerItem
-- Forever 1.60 has no global GetItemInfo; GetItemInfoInstant gives the icon even for uncached items.
local GetInstant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
local GetInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo

local function ItemIcon(item)
    local icon = GetInstant and select(5, GetInstant(item))
    if not icon and GetInfo then icon = select(10, GetInfo(item)) end
    return icon
end

-- Forever hides some values from addons, e.g. system chat text in combat.
local IsSecret = ns.Util.IsSecret

local function IsSlotLocked(bag, slot)
    if CC and CC.GetContainerItemInfo then
        local info = CC.GetContainerItemInfo(bag, slot)
        return info and info.isLocked
    end
    local _, _, locked = GetContainerItemInfo(bag, slot)
    return locked
end

local function ItemIDFromLink(link)
    return link and tonumber(link:match("|Hitem:(%d+)"))
end

-- Full item link found in the text, colour included. Forever colours links by name
-- ("|cnIQ4:|Hitem:..."), older clients by hex ("|cffa335ee|Hitem:..."). Chat
-- rejects a link without its colour, so look a bare one up to get the full link.
local function FindItemLink(text)
    if not text then return end
    local link = text:match("|c[^|]+|Hitem:[^|]*|h[^|]*|h|r")
    if link then return link end
    local bare = text:match("|Hitem:[^|]*|h[^|]*|h")
    return bare and (GetInfo and select(2, GetInfo(bare)) or bare)
end

local function PlainText(msg)
    return (msg:gsub("|H.-|h(.-)|h", "%1"):gsub("|cn[^:|]*:", "")
        :gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
end

-- Who you're trading with, as "First Last"; nil if the game hides it.
local function TradePartner()
    local name = ns.Util.UnitFullName("NPC")
    local _, full = ns.Util.FindInGroup(name)
    return full or name
end

------------------------------------------------------------------------
-- Roll message parsing ("%s rolls %d (%d-%d)" in enUS)
------------------------------------------------------------------------
local function MakePattern(fmt)
    local p = fmt:gsub("[%(%)%.%-%+%[%]%*%?%^%$]", "%%%0")
    p = p:gsub("%%s", "(.+)"):gsub("%%d", "(%%d+)")
    return "^" .. p .. "$"
end
local ROLL_PATTERN = MakePattern(RANDOM_ROLL_RESULT)

------------------------------------------------------------------------
-- State
------------------------------------------------------------------------
local state = {
    item = nil,        -- item link being rolled for
    active = false,    -- accepting rolls?
    rolls = {},        -- array of { name, roll, low, high, spec, order }; spec is "MS", "OS" or nil (wrong range)
    byName = {},       -- name -> entry
    endsAt = nil,
    ticker = nil,
    selected = nil,    -- name picked manually in the list
    awardedTo = nil,
}
local pendingTrades = {} -- array of { name = "Bob", itemID = 123, link = "..." }
local counter = 0

local UI -- forward declare
local Refresh

local function Print(msg)
    print(PREFIX .. msg)
    Log.Add("chat", msg)
end

local function Announce(msg, warn)
    local channel
    if IsInRaid() then
        if warn and (UnitIsGroupLeader("player") or UnitIsGroupAssistant("player")) then
            channel = "RAID_WARNING"
        else
            channel = "RAID"
        end
    elseif IsInGroup() then
        channel = "PARTY"
    end
    if channel then
        -- A rejected message must not break the roll: retry without the link
        local ok, err = pcall(SendChatMessage, msg, channel)
        if not ok then
            Log.Warn("announce", channel, "rejected the item link:", err)
            ok, err = pcall(SendChatMessage, PlainText(msg), channel)
            if not ok then
                Log.Warn("announce", channel, "rejected plain text too:", err)
                Print("|cffff9933Couldn't send to chat:|r " .. msg)
            end
        end
        if ok then Log.Add("announce", channel, msg) end
    else
        Print(msg) -- solo: just echo locally so you can test
    end
end

-- /roll 100 is main spec, /roll 99 is off spec. Any MS roll beats any OS roll.
local SPEC_BY_HIGH = { [100] = "MS", [99] = "OS" }
local SPEC_RANK = { MS = 1, OS = 2 }
local WRONG_RANGE = 3
local HOW_TO_ROLL = "MS /roll 100, OS /roll 99"

local function Rank(entry) return SPEC_RANK[entry.spec] or WRONG_RANGE end

local function SortRolls()
    table.sort(state.rolls, function(a, b)
        if Rank(a) ~= Rank(b) then return Rank(a) < Rank(b) end
        if a.roll ~= b.roll then return a.roll > b.roll end
        return a.order < b.order
    end)
end

-- Names tied for the best roll, that roll and its spec: the highest MS roll, or
-- the highest OS roll if nobody rolled MS. Relies on state.rolls being sorted.
local function TopRollers()
    local best, names = state.rolls[1], {}
    if not (best and best.spec) then return names end
    for _, r in ipairs(state.rolls) do
        if r.spec ~= best.spec or r.roll ~= best.roll then break end
        names[#names + 1] = r.name
    end
    return names, best.roll, best.spec
end

local function StopTicker()
    if state.ticker then state.ticker:Cancel() end
    state.ticker, state.endsAt = nil, nil
end

------------------------------------------------------------------------
-- Roll flow
------------------------------------------------------------------------
local function SetItem(link)
    if state.active then
        Print("Stop the current roll before loading a new item.")
        return false
    end
    state.item = link
    Log.Add("item", "loaded", link, "id", ItemIDFromLink(link))
    state.rolls, state.byName = {}, {}
    state.selected, state.awardedTo = nil, nil
    if UI then UI:Show() end
    Refresh()
    return true
end

local function StopRoll(silent)
    if not state.active then return end
    state.active = false
    StopTicker()
    if not silent then
        local names, top, spec = TopRollers()
        if #names == 0 then
            Announce("Rolling closed for " .. state.item .. " - nobody rolled.")
        elseif #names == 1 then
            Announce(("Rolling closed for %s - highest: %s (%s %d)"):format(state.item, names[1], spec, top))
        else
            Announce(("Rolling closed for %s - TIE at %s %d: %s. Pick one in the list or reroll."):format(
                state.item, spec, top, table.concat(names, ", ")))
        end
    end
    Refresh()
end

local function StartRoll()
    if not state.item then
        Print("Load an item first: drag it onto the QuickRoll window, Alt+Click it, or /qr [item].")
        return
    end
    if state.active then return end
    state.rolls, state.byName = {}, {}
    state.selected, state.awardedTo = nil, nil
    state.active = true
    state.warnedSecret, state.warnedNames = false, false
    Log.Add("roll", "started for", state.item, "timer", QuickRollDB.duration, "| raid", IsInRaid(), "group", IsInGroup())

    local duration = tonumber(QuickRollDB.duration) or 0
    if duration > 0 then
        Announce(("Roll for %s - %s (%d sec)"):format(state.item, HOW_TO_ROLL, duration), true)
        state.endsAt = GetTime() + duration
        local warned = false
        state.ticker = C_Timer.NewTicker(0.25, function()
            local left = state.endsAt - GetTime()
            if not warned and left <= 5 and duration > 5 then
                warned = true
                Announce("5 seconds left to roll for " .. state.item)
            end
            if left <= 0 then
                StopRoll()
            elseif UI then
                UI.status:SetText(("Rolling... %ds left"):format(math.ceil(left)))
            end
        end)
    else
        Announce(("Roll for %s - %s"):format(state.item, HOW_TO_ROLL), true)
    end
    Refresh()
end

local function OnRoll(name, roll, low, high)
    if not state.active then return end
    -- Players are kept by full name, so two people sharing a first name stay apart.
    local unit, full, several = ns.Util.FindInGroup(name)
    name = full or ns.Util.FullName(name)
    if not name then return end
    if several and not state.warnedNames then
        state.warnedNames = true
        Print("|cffff9933More than one person in the group is called " .. name
            .. ", and the game didn't say which one rolled. Only the first roll counts.|r")
    end
    if IsInGroup() and not unit and not several and not (UnitInRaid(name) or UnitInParty(name)) then
        Log.Add("roll", "ignored", name, roll, "- not in the group")
        return
    end
    local spec = low == 1 and SPEC_BY_HIGH[high] or nil
    local existing = state.byName[name]
    if existing then
        -- First valid roll counts; a wrong-range roll can be corrected once.
        if existing.spec or not spec then
            Log.Add("roll", "ignored extra roll by", name, roll, low, high)
            return
        end
        existing.roll, existing.low, existing.high, existing.spec = roll, low, high, spec
    else
        counter = counter + 1
        local class = select(2, UnitClass(unit or name))
        local entry = { name = name, class = ns.Util.Plain(class), roll = roll, low = low, high = high, spec = spec, order = counter }
        state.rolls[#state.rolls + 1] = entry
        state.byName[name] = entry
    end
    Log.Add("roll", name, roll, "range", low, high, spec or "(wrong range)")
    SortRolls()
    Refresh()
end

local function TryOpenTrade(name)
    if not name then return end
    if TradeFrame and TradeFrame:IsShown() then return end
    if ns.Util.IsMe(name) then return end
    local unit = ns.Util.FindInGroup(name) or name
    if CheckInteractDistance(unit, 2) then
        InitiateTrade(unit)
    else
        Print(name .. " is out of trade range. The item will be added when you trade them.")
    end
end

local function Award()
    if not state.item then return end
    if state.active then StopRoll() end

    local winner = state.selected
    local roll, spec
    if winner then
        local entry = state.byName[winner]
        if entry then roll, spec = entry.roll, entry.spec end
    else
        local names, top, topSpec = TopRollers()
        if #names == 0 then
            Print("No valid rolls. Click a name in the list to award anyway.")
            return
        elseif #names > 1 then
            Print("Tie between " .. table.concat(names, ", ") .. ". Click a name in the list, then Award.")
            return
        end
        winner, roll, spec = names[1], top, topSpec
    end

    if roll then
        Announce(("%s wins %s with a %d%s!"):format(winner, state.item, roll, spec and " (" .. spec .. ")" or ""), true)
    else
        Announce(("%s is awarded %s"):format(winner, state.item), true)
    end
    state.awardedTo = winner
    Log.Add("award", state.item, "to", winner, "roll", roll, spec or "", state.selected and "(picked by hand)" or "")

    if QuickRollDB.autoTrade and not ns.Util.IsMe(winner) then
        pendingTrades[#pendingTrades + 1] = {
            name = winner, itemID = ItemIDFromLink(state.item), link = state.item,
        }
        TryOpenTrade(winner)
    end
    Refresh()
end

local function Clear()
    StopRoll(true)
    state.item = nil
    state.rolls, state.byName = {}, {}
    state.selected, state.awardedTo = nil, nil
    Refresh()
end

------------------------------------------------------------------------
-- Auto-trade
------------------------------------------------------------------------
local function FindInBags(itemID, used)
    for bag = 0, NUM_BAG_SLOTS do
        for slot = 1, (GetNumSlots(bag) or 0) do
            local key = bag .. ":" .. slot
            if not used[key] and ItemIDFromLink(GetSlotLink(bag, slot)) == itemID
                and not IsSlotLocked(bag, slot) then
                return bag, slot, key
            end
        end
    end
end

local tradePartner
local function FillTrade()
    if not (TradeFrame and TradeFrame:IsShown()) then return end
    tradePartner = TradePartner()
    Log.Add("trade", "filling trade with", tradePartner, "| pending", #pendingTrades)
    if not tradePartner then return end
    local used, added = {}, 0
    for _, p in ipairs(pendingTrades) do
        if p.name == tradePartner and added < 6 then
            local bag, slot, key = FindInBags(p.itemID, used)
            if bag then
                used[key] = true
                UseSlot(bag, slot)
                added = added + 1
            else
                Print("Couldn't find " .. p.link .. " in your bags.")
            end
        end
    end
    if added > 0 then
        Print(("Added %d item(s) for %s - check and accept."):format(added, tradePartner))
    end
end

local function OnTradeComplete()
    if not tradePartner then return end
    Log.Add("trade", "complete with", tradePartner)
    for i = #pendingTrades, 1, -1 do
        if pendingTrades[i].name == tradePartner then table.remove(pendingTrades, i) end
    end
    tradePartner = nil
    Refresh()
end

------------------------------------------------------------------------
-- UI
------------------------------------------------------------------------
local ROW_H = 16

local function ClassColored(name, class)
    local c = class and RAID_CLASS_COLORS[class]
    if c then
        return ("|cff%02x%02x%02x%s|r"):format(c.r * 255, c.g * 255, c.b * 255, name)
    end
    return name
end

local function MakeButton(parent, text, w)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(w or 70, 22)
    b:SetText(text)
    return b
end

local function BuildUI()
    local f = CreateFrame("Frame", "QuickRollFrame", UIParent, "BackdropTemplate")
    f:SetSize(280, 360)
    f:SetPoint("CENTER", 300, 0)
    f:SetFrameStrata("DIALOG")
    f:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 16,
        insets = { left = 4, right = 4, top = 4, bottom = 4 },
    })
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:SetClampedToScreen(true)
    f:Hide()
    tinsert(UISpecialFrames, "QuickRollFrame") -- Esc closes it

    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOP", 0, -10)
    title:SetText("QuickRoll")

    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", 2, 2)

    -- Item slot: drop an item here, or Alt+Click one anywhere.
    local slot = CreateFrame("Button", nil, f)
    slot:SetSize(36, 36)
    slot:SetPoint("TOPLEFT", 14, -32)
    slot.icon = slot:CreateTexture(nil, "ARTWORK")
    slot.icon:SetAllPoints()
    local border = slot:CreateTexture(nil, "BACKGROUND")
    border:SetTexture("Interface\\Buttons\\UI-EmptySlot")
    border:SetSize(58, 58)
    border:SetPoint("CENTER")
    slot:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    local function TakeCursorItem()
        local kind, _, link = GetCursorInfo()
        if kind == "item" and link then
            ClearCursor()
            SetItem(link)
            return true
        end
    end
    slot:SetScript("OnReceiveDrag", TakeCursorItem)
    slot:SetScript("OnClick", function(_, button)
        if TakeCursorItem() then return end
        if button == "RightButton" then Clear() end
    end)
    slot:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if state.item then
            GameTooltip:SetHyperlink(state.item)
        else
            GameTooltip:SetText("Drop an item here")
            GameTooltip:AddLine("or Alt+Click an item in your bags / a chat link", 1, 1, 1)
        end
        GameTooltip:Show()
    end)
    slot:SetScript("OnLeave", GameTooltip_Hide)
    f.slot = slot

    local itemText = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    itemText:SetPoint("TOPLEFT", slot, "TOPRIGHT", 10, -2)
    itemText:SetPoint("RIGHT", f, "RIGHT", -14, 0)
    itemText:SetJustifyH("LEFT")
    itemText:SetWordWrap(false)
    f.itemText = itemText

    local status = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    status:SetPoint("TOPLEFT", itemText, "BOTTOMLEFT", 0, -6)
    status:SetJustifyH("LEFT")
    f.status = status

    -- Buttons row 1
    local start = MakeButton(f, "Start", 80)
    start:SetPoint("TOPLEFT", 14, -78)
    start:SetScript("OnClick", function() if state.active then StopRoll() else StartRoll() end end)
    f.start = start

    local award = MakeButton(f, "Award", 80)
    award:SetPoint("LEFT", start, "RIGHT", 6, 0)
    award:SetScript("OnClick", Award)
    f.award = award

    local clear = MakeButton(f, "Clear", 80)
    clear:SetPoint("LEFT", award, "RIGHT", 6, 0)
    clear:SetScript("OnClick", Clear)

    -- Options row
    local durLabel = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    durLabel:SetPoint("TOPLEFT", 16, -110)
    durLabel:SetText("Timer (s):")

    local dur = CreateFrame("EditBox", nil, f, "InputBoxTemplate")
    dur:SetSize(30, 18)
    dur:SetPoint("LEFT", durLabel, "RIGHT", 8, 0)
    dur:SetAutoFocus(false)
    dur:SetNumeric(true)
    dur:SetMaxLetters(3)
    dur:SetScript("OnEditFocusLost", function(self)
        QuickRollDB.duration = tonumber(self:GetText()) or 0
        self:SetText(tostring(QuickRollDB.duration))
    end)
    dur:SetScript("OnEnterPressed", dur.ClearFocus)
    dur:SetScript("OnEscapePressed", dur.ClearFocus)
    f.dur = dur

    local auto = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
    auto:SetSize(22, 22)
    auto:SetPoint("LEFT", dur, "RIGHT", 14, 0)
    auto:SetScript("OnClick", function(self) QuickRollDB.autoTrade = self:GetChecked() and true or false end)
    local autoLabel = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    autoLabel:SetPoint("LEFT", auto, "RIGHT", 2, 0)
    autoLabel:SetText("Auto-trade")
    f.auto = auto

    -- Roll list
    local listBg = CreateFrame("Frame", nil, f, "BackdropTemplate")
    listBg:SetPoint("TOPLEFT", 12, -132)
    listBg:SetPoint("BOTTOMRIGHT", -12, 30)
    listBg:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    listBg:SetBackdropColor(0, 0, 0, 0.5)

    local scroll = CreateFrame("ScrollFrame", "QuickRollScroll", listBg, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 6, -6)
    scroll:SetPoint("BOTTOMRIGHT", -26, 6)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(200, 1)
    scroll:SetScrollChild(content)
    scroll:SetScript("OnSizeChanged", function(self, w) content:SetWidth(w) end)
    f.content = content
    f.rows = {}

    local pending = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    pending:SetPoint("BOTTOMLEFT", 16, 12)
    f.pending = pending

    local hint = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("BOTTOMRIGHT", -16, 12)
    hint:SetText("Click a name to pick manually")

    return f
end

local function GetRow(i)
    local row = UI.rows[i]
    if row then return row end
    row = CreateFrame("Button", nil, UI.content)
    row:SetHeight(ROW_H)
    row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
    row:SetPoint("RIGHT", UI.content, "RIGHT")
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    row.sel = row:CreateTexture(nil, "BACKGROUND")
    row.sel:SetAllPoints()
    row.sel:SetColorTexture(1, 0.82, 0, 0.25)
    row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.name:SetPoint("LEFT", 4, 0)
    row.value = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.value:SetPoint("RIGHT", -4, 0)
    row:SetScript("OnClick", function(self)
        state.selected = (state.selected ~= self.who) and self.who or nil
        Refresh()
    end)
    UI.rows[i] = row
    return row
end

Refresh = function()
    if not UI then return end
    if not UI.dur:HasFocus() then UI.dur:SetText(tostring(QuickRollDB.duration)) end
    UI.auto:SetChecked(QuickRollDB.autoTrade)

    if state.item then
        UI.slot.icon:SetTexture(ItemIcon(state.item) or "Interface\\Icons\\INV_Misc_QuestionMark")
        UI.itemText:SetText(state.item)
    else
        UI.slot.icon:SetTexture(nil)
        UI.itemText:SetText("|cff888888No item loaded|r")
    end

    UI.start:SetText(state.active and "Stop" or "Start")
    UI.start:SetEnabled(state.item ~= nil)
    UI.award:SetEnabled(state.item ~= nil and (#state.rolls > 0 or state.selected ~= nil))

    if state.active then
        if not state.endsAt then UI.status:SetText("Rolling... (press Stop to close)") end
    elseif state.awardedTo then
        UI.status:SetText("|cff00ff00Awarded to " .. state.awardedTo .. "|r")
    elseif state.item and #state.rolls > 0 then
        UI.status:SetText("Rolling closed")
    else
        UI.status:SetText("")
    end

    local _, top, topSpec = TopRollers()
    for i, r in ipairs(state.rolls) do
        local row = GetRow(i)
        row.who = r.name
        row.name:SetText(ClassColored(r.name, r.class))
        if r.spec then
            local txt = r.spec .. "  " .. r.roll
            if r.spec == topSpec and r.roll == top then txt = "|cff00ff00" .. txt .. "|r" end
            row.value:SetText(txt)
            row.name:SetAlpha(1)
        else
            row.value:SetText(("|cff888888%d (%d-%d)|r"):format(r.roll, r.low, r.high))
            row.name:SetAlpha(0.5)
        end
        row.sel:SetShown(state.selected == r.name)
        row:Show()
    end
    for i = #state.rolls + 1, #UI.rows do UI.rows[i]:Hide() end
    UI.content:SetHeight(math.max(1, #state.rolls * ROW_H))

    UI.pending:SetText(#pendingTrades > 0 and ("Pending trades: " .. #pendingTrades) or "")
end

------------------------------------------------------------------------
-- Alt+Click any item (bags, loot window, chat link) to load it
------------------------------------------------------------------------
hooksecurefunc("HandleModifiedItemClick", Log.Guard("itemClick", function(link)
    Log.Debug("click", link, "alt", IsAltKeyDown(), "shift", IsShiftKeyDown(), "ctrl", IsControlKeyDown())
    if not (link and IsAltKeyDown() and not IsShiftKeyDown() and not IsControlKeyDown()) then return end
    local itemLink = FindItemLink(link)
    if itemLink then SetItem(itemLink) end
end))

------------------------------------------------------------------------
-- Minimap button (left-click toggles the window, drag to move it)
------------------------------------------------------------------------
local function ToggleWindow()
    UI:SetShown(not UI:IsShown())
    Refresh()
end

local minimapButton

local function PositionMinimapButton()
    local angle = math.rad(QuickRollDB.minimapAngle or 220)
    local x, y = math.cos(angle), math.sin(angle)
    local shape = GetMinimapShape and GetMinimapShape() or "ROUND"
    if shape == "SQUARE" then
        -- Push the button out to the edge of a square minimap
        local m = math.max(math.abs(x), math.abs(y))
        x, y = x / m, y / m
    end
    local w = Minimap:GetWidth() / 2 + 5
    local h = Minimap:GetHeight() / 2 + 5
    minimapButton:ClearAllPoints()
    minimapButton:SetPoint("CENTER", Minimap, "CENTER", x * w, y * h)
end

local function BuildMinimapButton()
    local b = CreateFrame("Button", "QuickRollMinimapButton", Minimap)
    b:SetSize(31, 31)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel(8)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:RegisterForDrag("LeftButton")
    b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    local overlay = b:CreateTexture(nil, "OVERLAY")
    overlay:SetSize(53, 53)
    overlay:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    overlay:SetPoint("TOPLEFT")

    local bg = b:CreateTexture(nil, "BACKGROUND")
    bg:SetSize(20, 20)
    bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    bg:SetPoint("TOPLEFT", 7, -5)

    local icon = b:CreateTexture(nil, "ARTWORK")
    icon:SetSize(18, 18)
    icon:SetTexture("Interface\\Buttons\\UI-GroupLoot-Dice-Up")
    icon:SetPoint("TOPLEFT", 7, -6)

    b:SetScript("OnClick", ToggleWindow)
    b:SetScript("OnDragStart", function(self)
        self:SetScript("OnUpdate", function()
            local mx, my = Minimap:GetCenter()
            local px, py = GetCursorPosition()
            local scale = Minimap:GetEffectiveScale()
            px, py = px / scale, py / scale
            QuickRollDB.minimapAngle = math.deg(math.atan2(py - my, px - mx))
            PositionMinimapButton()
        end)
    end)
    b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText("QuickRoll")
        GameTooltip:AddLine("Click to open/close the window", 1, 1, 1)
        GameTooltip:AddLine("Drag to move this button", 1, 1, 1)
        GameTooltip:AddLine("/qr minimap to hide it", 0.6, 0.6, 0.6)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", GameTooltip_Hide)

    minimapButton = b
    PositionMinimapButton()
    b:SetShown(not QuickRollDB.hideMinimap)
end

------------------------------------------------------------------------
-- Slash commands
------------------------------------------------------------------------
SLASH_QUICKROLL1 = "/qr"
SLASH_QUICKROLL2 = "/quickroll"
SlashCmdList.QUICKROLL = Log.Guard("/qr", function(msg)
    msg = strtrim(msg or "")
    local link = FindItemLink(msg)
    local cmd = msg:lower()
    if link then
        if SetItem(link) then StartRoll() end
    elseif cmd == "log" or cmd:match("^log%s") then
        Log.Command(cmd:sub(4))
    elseif cmd == "stop" then
        StopRoll()
    elseif cmd == "award" then
        Award()
    elseif cmd == "clear" then
        Clear()
    elseif cmd == "trades" then
        if #pendingTrades == 0 then Print("No pending trades.") end
        for _, p in ipairs(pendingTrades) do Print(p.name .. ": " .. p.link) end
    elseif cmd == "cleartrades" then
        wipe(pendingTrades); Print("Pending trades cleared."); Refresh()
    elseif cmd == "minimap" then
        QuickRollDB.hideMinimap = not QuickRollDB.hideMinimap
        minimapButton:SetShown(not QuickRollDB.hideMinimap)
        Print("Minimap button " .. (QuickRollDB.hideMinimap and "hidden" or "shown") .. ".")
    elseif cmd == "help" then
        Print("/qr - toggle window")
        Print("/qr [item] - load item and start rolling")
        Print("/qr stop | award | clear")
        Print("/qr trades | cleartrades - list / forget pending auto-trades")
        Print("/qr minimap - show / hide the minimap button")
        Print("/qr log - troubleshooting log (log clear | verbose | chat)")
        Print("Rolls: MS is /roll 100, OS is /roll 99. Any MS roll beats any OS roll.")
        Print("Alt+Click an item or drag it onto the window to load it.")
    else
        ToggleWindow()
    end
end)

------------------------------------------------------------------------
-- Events
------------------------------------------------------------------------
local function Snapshot()
    Log.Add("snapshot", "item", state.item, "active", state.active, "rolls", #state.rolls, "selected", state.selected,
        "awarded", state.awardedTo, "| pending trades", #pendingTrades, "| raid", IsInRaid(), "group", IsInGroup(),
        "leader", UnitIsGroupLeader("player"), "assist", UnitIsGroupAssistant("player"))
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("CHAT_MSG_SYSTEM")
events:RegisterEvent("TRADE_SHOW")
events:RegisterEvent("UI_INFO_MESSAGE")
events:RegisterEvent("GET_ITEM_INFO_RECEIVED")
events:SetScript("OnEvent", function(_, event, a1, a2)
    if event == "ADDON_LOADED" and a1 == ADDON then
        QuickRollDB = QuickRollDB or {}
        for k, v in pairs(DEFAULTS) do
            if QuickRollDB[k] == nil then QuickRollDB[k] = v end
        end
        Log.snapshot = Snapshot
        Log.Attach(QuickRollDB, "/qr")
        UI = BuildUI()
        BuildMinimapButton()
        Refresh()
    elseif event == "CHAT_MSG_SYSTEM" then
        if IsSecret(a1) then
            if state.active then Log.Add("roll", "a system message was hidden by the game") end
            if state.active and not state.warnedSecret then
                state.warnedSecret = true
                Print("|cffff9933The game is hiding system chat from addons right now (combat?), so /roll results can't be read. Roll out of combat.|r")
            end
            return
        end
        local name, roll, low, high = a1:match(ROLL_PATTERN)
        if name then OnRoll(name, tonumber(roll), tonumber(low), tonumber(high)) end
    elseif event == "TRADE_SHOW" then
        tradePartner = TradePartner()
        if QuickRollDB.autoTrade and #pendingTrades > 0 then
            C_Timer.After(0.3, FillTrade)
        end
    elseif event == "UI_INFO_MESSAGE" then
        if (not IsSecret(a1) and a1 == ERR_TRADE_COMPLETE)
            or (not IsSecret(a2) and a2 == ERR_TRADE_COMPLETE) then
            OnTradeComplete()
        end
    elseif event == "GET_ITEM_INFO_RECEIVED" then
        if state.item then Refresh() end
    end
end)
