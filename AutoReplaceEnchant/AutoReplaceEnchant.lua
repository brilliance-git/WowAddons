-- Auto Replace Enchant
-- /are toggles it on or off (off by default). While on, the
-- "replace existing enchant?" pop-up is accepted for you by pressing its
-- own Yes button, so Blizzard's accept code runs exactly as if you clicked.

local ADDON, ns = ...
local CreateFrame = ns.Log.CreateFrame   -- scripts on our frames log their errors
local C_Timer = ns.Log.Timer

local PREFIX = "|cff66ccffAutoReplaceEnchant:|r "

local POPUPS = {
    REPLACE_ENCHANT = true,
    TRADE_REPLACE_ENCHANT = true,
    REPLACE_TRADESKILL_ENCHANT = true, -- the one WoW Forever uses
}

local function IsOn()
    return AutoReplaceEnchantDB and AutoReplaceEnchantDB.always
end

local function DialogText(d)
    local fs = d.text or d.Text or (d.GetTextFontString and d:GetTextFontString())
    return fs and fs.GetText and fs:GetText() or ""
end

local function IsReplacePopup(d)
    if not (d and d.IsShown and d:IsShown()) then return false end
    if d.which and POPUPS[d.which] then return true end
    -- Fallback: match on the text in case the pop-up has another name here.
    local t = DialogText(d)
    return type(t) == "string" and t:find("^Do you want to replace") ~= nil
end

local function FindReplacePopup()
    for which in pairs(POPUPS) do
        local d = StaticPopup_FindVisible and StaticPopup_FindVisible(which)
        if IsReplacePopup(d) then return d end
    end
    for i = 1, (STATICPOPUP_NUMDIALOGS or 4) do
        local d = _G["StaticPopup" .. i]
        if IsReplacePopup(d) then return d end
    end
end

local function YesButton(d)
    return d.button1
        or (d.GetButton1 and d:GetButton1())
        or (d.ButtonContainer and d.ButtonContainer.Buttons and d.ButtonContainer.Buttons[1])
end

local function TryAccept(triesLeft)
    if not IsOn() then return end
    local d = FindReplacePopup()
    if not d then
        if triesLeft > 0 then
            C_Timer.After(0.05, function() TryAccept(triesLeft - 1) end)
        end
        return
    end
    local ok, err = pcall(function()
        local b = YesButton(d)
        if b then
            b:Click()
        elseif StaticPopup_OnClick then
            StaticPopup_OnClick(d, 1)
        else
            error("couldn't find the Yes button")
        end
    end)
    if ok then
        ns.Log.Add("enchant", "replaced without asking")
    else
        ns.Log.Error("enchant", err)
        print(PREFIX .. "|cffff4040failed:|r " .. tostring(err))
    end
end

local function Trigger()
    if IsOn() then TryAccept(10) end
end

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("REPLACE_ENCHANT")
f:RegisterEvent("TRADE_REPLACE_ENCHANT")
pcall(f.RegisterEvent, f, "REPLACE_TRADESKILL_ENCHANT")
f:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" then
        if arg1 == ADDON then
            AutoReplaceEnchantDB = AutoReplaceEnchantDB or { always = false }
            ns.Log.Attach(AutoReplaceEnchantDB, "/are")
        end
        return
    end
    Trigger()
end)

if StaticPopup_Show then
    hooksecurefunc("StaticPopup_Show", function(which)
        if POPUPS[which] then Trigger() end
    end)
end

---------------------------------------------------------------------------
-- Diagnostics: /are debug (log events + pop-ups), /are scan (find the pop-up)
---------------------------------------------------------------------------
local debugOn = false
local dbg = CreateFrame("Frame")
dbg:SetScript("OnEvent", function(_, event, ...)
    if event:find("ENCHANT") or event:find("REPLACE") or event:find("CONFIRM")
        or event:find("BIND") or event:find("SPELL_CONFIRM") then
        local args = {}
        for i = 1, select("#", ...) do args[#args + 1] = tostring((select(i, ...))) end
        print(PREFIX .. "|cffffff00event|r " .. event .. " " .. table.concat(args, ", "))
    end
end)

if StaticPopup_Show then
    hooksecurefunc("StaticPopup_Show", function(which, a1, a2)
        if debugOn then
            print(PREFIX .. "|cffffff00StaticPopup_Show|r " .. tostring(which)
                .. " " .. tostring(a1) .. " " .. tostring(a2))
        end
    end)
end

local function FrameText(fr)
    local out = {}
    local function grab(r)
        if r and r.GetObjectType and r:GetObjectType() == "FontString" and r:IsShown() then
            local t = r:GetText()
            if t and t ~= "" then out[#out + 1] = t end
        end
    end
    if fr.GetRegions then for _, r in ipairs({ fr:GetRegions() }) do grab(r) end end
    if fr.GetChildren then
        for _, c in ipairs({ fr:GetChildren() }) do
            if c.GetRegions then for _, r in ipairs({ c:GetRegions() }) do grab(r) end end
        end
    end
    return table.concat(out, " | ")
end

local function Scan()
    local found = 0
    local fr = EnumerateFrames()
    while fr do
        local ok, shown = pcall(fr.IsVisible, fr)
        if ok and shown then
            local ok2, txt = pcall(FrameText, fr)
            if ok2 and txt:lower():find("replace") then
                found = found + 1
                local name = (fr.GetDebugName and fr:GetDebugName()) or fr:GetName() or "?"
                print(PREFIX .. "|cffffff00found|r " .. name .. " which=" .. tostring(fr.which)
                    .. " text=" .. txt)
            end
        end
        fr = EnumerateFrames(fr)
    end
    print(PREFIX .. "scan done, " .. found .. " match(es).")
end

SLASH_AUTOREPLACEENCHANT1 = "/are"
SlashCmdList.AUTOREPLACEENCHANT = function(msg)
    msg = (msg or ""):lower():match("^%s*(.-)%s*$")
    if msg == "log" or msg:match("^log%s") then
        ns.Log.Command(msg:sub(4))
        return
    elseif msg == "debug" then
        debugOn = not debugOn
        if debugOn then dbg:RegisterAllEvents() else dbg:UnregisterAllEvents() end
        print(PREFIX .. "debug " .. (debugOn and "ON" or "OFF"))
        return
    elseif msg == "scan" then
        Scan()
        return
    end
    AutoReplaceEnchantDB = AutoReplaceEnchantDB or {}
    AutoReplaceEnchantDB.always = not AutoReplaceEnchantDB.always
    print(PREFIX .. (AutoReplaceEnchantDB.always
        and "|cff00ff00ON|r - enchants are replaced without asking. Type /are to turn off."
        or  "|cffff4040OFF|r - you'll be asked before replacing an enchant."))
end
