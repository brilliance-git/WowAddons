-- Warrior Rotation Helper
-- Shows one icon: the next ability to press, following this priority.
--
-- Single target:
--   Battle Shout > Recklessness (last 15s of Death Wish) > Sunder to 5 >
--   Whirlwind > Overpower (-> Rend if missing) > Bloodthirst > Reckless Swings >
--   Berserker Rage > Hamstring (with Windfury Totem) > Heroic Strike (60+ rage)
-- Execute (<20%):
--   Battle Shout > Recklessness > Sunder to 5 > Overpower (Execute first if
--   above 25 rage when swapping back) > Whirlwind > Reckless Swings > Execute >
--   Berserker Rage (when you can't Execute)
--
-- Death Wish and potions are left to you. The helper only reacts to an active
-- Death Wish buff (for Recklessness timing).
--
-- The combat log is blocked for addons on this client, so dodges are seen
-- through UNIT_COMBAT on your target. The same Overpower window also glows the
-- Overpower icon on the EllesmereUI Cooldown Manager (if EllesmereUI is loaded).
--
-- /wrh            show the options
-- /wrh glow       toggle the CDM Overpower glow (/wrh glow test to preview)
-- /wrh lock       lock / unlock the icon (drag it while unlocked)
-- /wrh sunder     toggle Sunder Armor suggestions
-- /wrh hs <n>     Heroic Strike rage threshold (default 60)
-- /wrh scale <n>  icon scale (e.g. 1.2)
-- /wrh ooc        toggle showing the icon out of combat
-- /wrh toggle     turn the addon on/off
-- /wrh spec       turn the Fury spec check off/on
-- /wrh prot <n>   Protection points that count as Prot Fury (default 5)
-- /wrh log        open the log window (log verbose / log clear)
-- /wrh debug      list which spells were found, print decisions to chat

local ADDON = "WarriorRotationHelper"

-- Tunables ---------------------------------------------------------------
local OP_WINDOW      = 5     -- seconds Overpower stays up after a dodge
local SWAP_RAGE      = 25    -- rage kept through a stance swap
local CAST_WINDOW    = 0.5   -- dodge within this long after your cast counts as yours
local EXECUTE_PCT    = 20
local SHOUT_REFRESH  = 3     -- refresh Battle Shout with this many seconds left
local SHOUT_PRE_EXEC = 30    -- ...or this many, when the target is nearly in execute
local RECK_DW_LEFT   = 15    -- Recklessness when Death Wish has <= this left
local READY_SLACK    = 0.4   -- treat a cooldown with this little left as ready

-- Stance indices from GetShapeshiftForm()
local BATTLE, DEFENSIVE, BERSERKER = 1, 2, 3

local S = {
    BattleShout    = "Battle Shout",
    DeathWish      = "Death Wish",
    Recklessness   = "Recklessness",
    Sunder         = "Sunder Armor",
    Whirlwind      = "Whirlwind",
    Overpower      = "Overpower",
    Rend           = "Rend",
    Bloodthirst    = "Bloodthirst",
    RecklessSwings = "Reckless Swings",
    BerserkerRage  = "Berserker Rage",
    Hamstring      = "Hamstring",
    HeroicStrike   = "Heroic Strike",
    Execute        = "Execute",
    BattleStance   = "Battle Stance",
    BerserkerStance= "Berserker Stance",
    WindfuryTotem  = "Windfury Totem",
}

local db
local debug = false

-- Logging ----------------------------------------------------------------
-- Entries are kept in WarriorRotationHelperDB.log (saved on logout/reload) at
--   WTF\Account\<account>\SavedVariables\WarriorRotationHelper.lua
-- ERROR/WARN/INFO are always kept. DEBUG (every decision change) only while
-- "/wrh log verbose" is on. Repeated identical errors are counted, not re-added.

local LOG_MAX = 500
local pendingLog = {}       -- entries made before the saved table is loaded
local errorCounts = {}      -- message -> times seen this session

local function LogTable()
    return db and db.log or pendingLog
end

local function Log(level, fmt, ...)
    if level == "DEBUG" and not (db and db.verboseLog) then return end
    local ok, msg = pcall(string.format, fmt, ...)
    if not ok then msg = tostring(fmt) end
    local first = true
    if level == "ERROR" or level == "WARN" then
        local n = (errorCounts[msg] or 0) + 1
        errorCounts[msg] = n
        if n > 1 then
            first = false
            if n == 10 or n == 100 or n == 1000 then
                msg = msg .. " (repeated " .. n .. "x)"
            else
                return
            end
        end
    end
    local t = LogTable()
    t[#t + 1] = string.format("%s [%s] %s", date("%Y-%m-%d %H:%M:%S"), level, msg)
    while #t > LOG_MAX do table.remove(t, 1) end
    -- Tell the player about a new error once; everything else stays in the log.
    if level == "ERROR" and first then
        print("|cffc79c6eWRH|r |cffff5555error|r (logged, see /wrh log):", msg)
    end
end

-- Helpers ----------------------------------------------------------------

local function IsSecret(v)
    return issecretvalue and issecretvalue(v) or false
end

-- Run fn safely; any error or secret value becomes nil. Errors are logged.
local function Safe(fn, ...)
    local ok, a, b = pcall(fn, ...)
    if not ok then
        Log("WARN", "API call failed: %s", tostring(a))
        return nil
    end
    if IsSecret(a) or IsSecret(b) then return nil end
    return a, b
end

-- Debug message: printed to chat while /wrh debug is on, logged while verbose logging is on.
local function Dbg(fmt, ...)
    local ok, msg = pcall(string.format, fmt, ...)
    if not ok then msg = tostring(fmt) end
    if debug then print("|cffc79c6eWRH:|r", msg) end
    Log("DEBUG", "%s", msg)
end

local infoCache = {}
local function SpellInfo(name)
    local info = infoCache[name]
    if info == nil then
        info = Safe(C_Spell.GetSpellInfo, name) or false
        if info then infoCache[name] = info end   -- don't cache misses (spell may be learned later)
    end
    return info or nil
end

local function Known(name)
    local info = SpellInfo(name)
    if not info then return false end
    if IsPlayerSpell and info.spellID then
        local known = Safe(IsPlayerSpell, info.spellID)
        if known ~= nil then return known end
    end
    return true
end

local function Texture(name)
    local info = SpellInfo(name)
    return info and info.iconID or 134400
end

local function Rage()
    return Safe(UnitPower, "player", Enum and Enum.PowerType and Enum.PowerType.Rage or 1) or 0
end

local function Stance()
    return GetShapeshiftForm() or 0
end

local function CooldownLeft(name)
    local cd = Safe(C_Spell.GetSpellCooldown, name)
    if not cd or not cd.startTime or cd.startTime == 0 then return 0 end
    if (cd.duration or 0) <= 1.5 then return 0 end   -- only the global cooldown
    return math.max(0, cd.startTime + cd.duration - GetTime())
end

local function RageCost(name)
    local costs = Safe(C_Spell.GetSpellPowerCost, name)
    if type(costs) == "table" then
        for _, c in ipairs(costs) do
            if c.cost and not IsSecret(c.cost) then return c.cost end
        end
    end
    return 0
end

-- Known, off cooldown and affordable (stance is checked by the caller).
local function Ready(name)
    if not Known(name) then return false end
    if CooldownLeft(name) > READY_SLACK then return false end
    return Rage() >= RageCost(name)
end

-- Aura lookup that works whether or not GetAuraDataBySpellName exists.
local function FindAura(unit, name, filter)
    if C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName then
        local a = Safe(C_UnitAuras.GetAuraDataBySpellName, unit, name, filter)
        if a then return a end
        return nil
    end
    if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
        for i = 1, 40 do
            local a = Safe(C_UnitAuras.GetAuraDataByIndex, unit, i, filter)
            if not a then break end
            if a.name == name then return a end
        end
    end
    return nil
end

local function AuraLeft(a)
    if not a then return 0 end
    local exp = a.expirationTime
    if not exp or IsSecret(exp) or exp == 0 then return math.huge end
    return math.max(0, exp - GetTime())
end

local function AuraStacks(a)
    if not a then return 0 end
    local n = a.applications
    if not n or IsSecret(n) then return 0 end
    return n
end

local function TargetHealthPct()
    local hp, max = Safe(UnitHealth, "target"), Safe(UnitHealthMax, "target")
    if not hp or not max or max == 0 then return 100 end
    return hp / max * 100
end

local function HasHostileTarget()
    return UnitExists("target") and UnitCanAttack("player", "target") and not UnitIsDead("target")
end

local function HeroicStrikeQueued()
    local info = SpellInfo(S.HeroicStrike)
    if not info then return false end
    return Safe(IsCurrentSpell, info.spellID) == true
end

-- Overpower window tracking ------------------------------------------------

local lastCast = 0
local dodgeAt = 0   -- GetTime() of the last dodge we believe was yours

local function OverpowerWindowLeft()
    -- In Battle Stance the game knows exactly.
    if Stance() == BATTLE then
        local usable = Safe(C_Spell.IsSpellUsable, S.Overpower)
        if usable == true then
            return math.max(0.1, OP_WINDOW - (GetTime() - dodgeAt))
        end
        return 0
    end
    return math.max(0, OP_WINDOW - (GetTime() - dodgeAt))
end

-- CDM Overpower glow ------------------------------------------------------------
-- Glows the Overpower icon on the EllesmereUI Cooldown Manager while the
-- Overpower window is open (same tracker as the rotation above). Independent
-- of the spec check and /wrh toggle; needs EllesmereUI. /wrh glow to toggle.

local GLOW_STYLE = 6   -- EllesmereUI glow style: 6 = Modern WoW Glow
local glowIcon, glowOverlay
local glowing = false
local glowTestUntil = 0   -- /wrh glow test keeps the glow on until then

local function IsOverpowerID(sid)
    if type(sid) ~= "number" or IsSecret(sid) or sid <= 0 then return false end
    return Safe(C_Spell.GetSpellName, sid) == S.Overpower
end

local function TextureIsOverpower(tex, opTex)
    if not (tex and tex.GetTexture) then return false end
    local ok, match = pcall(function()
        if tex:GetTexture() == opTex then return true end
        return tex.GetTextureFileID and tex:GetTextureFileID() == opTex
    end)
    return ok and match == true
end

-- Does this frame look like an Overpower cooldown icon?
local function IsOverpowerIcon(f, opTex)
    if f.GetSpellID then
        local ok, sid = pcall(f.GetSpellID, f)
        if ok and IsOverpowerID(sid) then return true end
    end
    local ci = f.cooldownInfo
    if type(ci) == "table" and (IsOverpowerID(ci.spellID) or IsOverpowerID(ci.overrideSpellID)) then
        return true
    end
    return TextureIsOverpower(f.Icon, opTex) or TextureIsOverpower(f.icon, opTex)
        or TextureIsOverpower(f._tex, opTex)
end

local function SearchIcon(frame, depth, opTex)
    if not frame or depth > 3 then return nil end
    for _, child in ipairs({ frame:GetChildren() }) do
        if child:IsShown() and IsOverpowerIcon(child, opTex) then return child end
        local hit = SearchIcon(child, depth + 1, opTex)
        if hit then return hit end
    end
end

-- CDM bars are named ECME_CDMBar_<key>; icons may also still sit in Blizzard's viewers.
local function FindGlowIcon()
    local info = SpellInfo(S.Overpower)
    if not info then return nil end
    if glowIcon and glowIcon:IsShown() and IsOverpowerIcon(glowIcon, info.iconID) then return glowIcon end
    glowIcon = nil
    local roots = { EssentialCooldownViewer, UtilityCooldownViewer }
    for name, obj in pairs(_G) do
        if type(name) == "string" and name:find("^ECME_CDMBar_") and type(obj) == "table" and obj.GetChildren then
            roots[#roots + 1] = obj
        end
    end
    for _, root in pairs(roots) do
        local hit = SearchIcon(root, 1, info.iconID)
        if hit then glowIcon = hit; return hit end
    end
end

local function GlowAvailable()
    return EllesmereUI and EllesmereUI.Glows and EllesmereUI.Glows.StartGlow
end

local function StopCDMGlow()
    glowing = false
    if glowOverlay and GlowAvailable() then EllesmereUI.Glows.StopGlow(glowOverlay) end
end

-- Returns true when the glow is showing.
local function StartCDMGlow()
    if not GlowAvailable() then return false end
    local icon = FindGlowIcon()
    if not icon then return false end
    glowOverlay = glowOverlay or CreateFrame("Frame")
    glowOverlay:SetParent(icon)
    glowOverlay:ClearAllPoints()
    glowOverlay:SetAllPoints(icon)
    glowOverlay:SetFrameLevel(icon:GetFrameLevel() + 20)
    glowOverlay:Show()
    glowOverlay:SetAlpha(1)
    EllesmereUI.Glows.StartGlow(glowOverlay, GLOW_STYLE, icon:GetWidth(), nil, nil, nil, nil, icon:GetHeight())
    glowing = true
    return true
end

local glowRetryAt = 0
local function GlowTick()
    if not db.glow and GetTime() >= glowTestUntil then
        if glowing then StopCDMGlow() end
        return
    end
    -- In Battle Stance the game knows about procs we didn't see (a grouped
    -- white-swing dodge): start the window from there, so it carries on if
    -- you swap back out.
    if Stance() == BATTLE and GetTime() - dodgeAt > OP_WINDOW
        and Safe(C_Spell.IsSpellUsable, S.Overpower) == true then
        dodgeAt = GetTime()
    end
    local want = OverpowerWindowLeft() > 0 or GetTime() < glowTestUntil
    if want and not glowing then
        if GetTime() < glowRetryAt then return end
        if StartCDMGlow() then
            Dbg("CDM glow on")
        else
            glowRetryAt = GetTime() + 2   -- icon not found; don't rescan every tick
            Dbg("CDM glow: Overpower icon not found on your CDM bars")
        end
    elseif not want and glowing then
        StopCDMGlow()
        Dbg("CDM glow off")
    end
end

-- The rotation ---------------------------------------------------------------
-- Returns spellName, reason

local function NextAction()
    local rage    = Rage()
    local stance  = Stance()
    local pct     = TargetHealthPct()
    local execute = pct < EXECUTE_PCT
    local inCombat = UnitAffectingCombat("player")

    -- 1. Battle Shout
    local shout = FindAura("player", S.BattleShout, "HELPFUL")
    local shoutLeft = AuraLeft(shout)
    local refreshAt = (not execute and pct < EXECUTE_PCT + 10) and SHOUT_PRE_EXEC or SHOUT_REFRESH
    if Known(S.BattleShout) and shoutLeft <= refreshAt and Ready(S.BattleShout) then
        return S.BattleShout, shout and "refresh" or "missing"
    end

    if not HasHostileTarget() then return nil end

    -- Overpower branch (handles Battle Stance, and the dodge window)
    local opLeft = OverpowerWindowLeft()

    if stance == BATTLE and inCombat then
        if opLeft > 0 and Ready(S.Overpower) then
            return S.Overpower, "dodge"
        end
        if execute then
            if rage > SWAP_RAGE and Ready(S.Execute) then
                return S.Execute, "spend rage before swapping"
            end
        elseif not FindAura("target", S.Rend, "HARMFUL|PLAYER") and Ready(S.Rend) then
            return S.Rend, "not up"
        end
        return S.BerserkerStance, "back to Berserker"
    end

    -- Anything else needs Berserker Stance for the core spells.
    if stance ~= BERSERKER and inCombat and Known(S.BerserkerStance) then
        return S.BerserkerStance, "wrong stance"
    end

    local function overpowerStep()
        if opLeft <= 0 or not Known(S.Overpower) then return nil end
        if CooldownLeft(S.Overpower) > opLeft then return nil end
        -- Dump rage down to 25 first, as long as the window allows.
        if rage > SWAP_RAGE and opLeft > 1.6 then
            if execute and Ready(S.Execute) then return S.Execute, "dump rage, then Battle Stance" end
            if Ready(S.Bloodthirst) then return S.Bloodthirst, "dump rage, then Battle Stance" end
            if Ready(S.Whirlwind) then return S.Whirlwind, "dump rage, then Battle Stance" end
            if not HeroicStrikeQueued() and Ready(S.HeroicStrike) and rage - RageCost(S.HeroicStrike) >= SWAP_RAGE - 5 then
                return S.HeroicStrike, "dump rage, then Battle Stance"
            end
        end
        return S.BattleStance, string.format("Overpower window %.1fs", opLeft)
    end

    -- 2. Recklessness in the last 15s of Death Wish
    local dw = FindAura("player", S.DeathWish, "HELPFUL")
    if dw and AuraLeft(dw) <= RECK_DW_LEFT and Ready(S.Recklessness) then
        return S.Recklessness, "Death Wish ending"
    end

    -- 3. Sunder Armor to 5 stacks
    if db.sunder and Known(S.Sunder) then
        local sunder = FindAura("target", S.Sunder, "HARMFUL")
        if AuraStacks(sunder) < 5 and Ready(S.Sunder) then
            return S.Sunder, (AuraStacks(sunder)) .. "/5"
        end
    end

    if execute then
        local spell, why = overpowerStep()
        if spell then return spell, why end
        if Ready(S.Whirlwind) then return S.Whirlwind end
        if Ready(S.RecklessSwings) then return S.RecklessSwings end
        if Ready(S.Execute) then return S.Execute end
        if Ready(S.BerserkerRage) then return S.BerserkerRage, "can't Execute" end
        return nil
    end

    if Ready(S.Whirlwind) then return S.Whirlwind end
    local spell, why = overpowerStep()
    if spell then return spell, why end
    if Ready(S.Bloodthirst) then return S.Bloodthirst end
    if Ready(S.RecklessSwings) then return S.RecklessSwings end
    if Ready(S.BerserkerRage) then return S.BerserkerRage end
    if FindAura("player", S.WindfuryTotem, "HELPFUL") and Ready(S.Hamstring) then
        return S.Hamstring, "Windfury procs"
    end
    if rage >= db.hsRage and not HeroicStrikeQueued() and Ready(S.HeroicStrike) then
        return S.HeroicStrike, "rage " .. rage
    end
    return nil
end

-- UI -------------------------------------------------------------------------

local frame = CreateFrame("Frame", "WarriorRotationHelperFrame", UIParent, "BackdropTemplate")
frame:SetSize(52, 52)
frame:SetMovable(true)
frame:SetClampedToScreen(true)
frame:RegisterForDrag("LeftButton")
frame:SetScript("OnDragStart", function(self) if not db.locked then self:StartMoving() end end)
frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local p, _, rp, x, y = self:GetPoint()
    db.point = { p, rp, x, y }
end)
frame:Hide()

local icon = frame:CreateTexture(nil, "ARTWORK")
icon:SetAllPoints()
icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)

local border = frame:CreateTexture(nil, "BACKGROUND")
border:SetPoint("TOPLEFT", -2, 2)
border:SetPoint("BOTTOMRIGHT", 2, -2)
border:SetColorTexture(0, 0, 0, 1)

local label = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
label:SetPoint("TOP", frame, "BOTTOM", 0, -4)

local reason = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
reason:SetPoint("TOP", label, "BOTTOM", 0, -1)

local function ApplyLayout()
    frame:ClearAllPoints()
    local pt = db.point
    if pt then frame:SetPoint(pt[1], UIParent, pt[2], pt[3], pt[4])
    else frame:SetPoint("CENTER", UIParent, "CENTER", 0, -160) end
    frame:SetScale(db.scale or 1)
    frame:EnableMouse(not db.locked)
end

-- Spec check ---------------------------------------------------------------------
-- Fury = you know Bloodthirst (the 31-point Fury talent), or the Fury tree has
-- the most points (still levelling). Re-checked whenever talents or spells change.

local FURY_TAB, PROT_TAB = 2, 3
local specOK, specText = false, "not checked yet"

-- Points in a talent tab; handles both the old (name, icon, points, ...) and
-- the newer (id, name, description, icon, points, ...) return formats.
local function TabPoints(i)
    local r = { pcall(GetTalentTabInfo, i) }
    if not r[1] then
        Log("WARN", "GetTalentTabInfo(%d) failed: %s", i, tostring(r[2]))
        return 0, "?"
    end
    if type(r[2]) == "string" then
        return tonumber(r[4]) or 0, r[2]
    end
    return tonumber(r[6]) or 0, tostring(r[3])
end

local function CheckSpec()
    local wasOK = specOK
    local _, class = UnitClass("player")
    if class ~= "WARRIOR" then
        specOK, specText = false, "not a warrior"
    elseif db.ignoreSpec then
        specOK, specText = true, "spec check off"
    else
        local points, best, bestPts = {}, nil, -1
        local n = (GetNumTalentTabs and GetNumTalentTabs()) or 3
        for i = 1, n do
            points[i] = TabPoints(i)
            if points[i] > bestPts then best, bestPts = i, points[i] end
        end
        local summary = table.concat(points, "/")
        if (points[PROT_TAB] or 0) >= db.protLimit then
            -- Prot Fury (or any tank build): stay out of the way, quietly.
            specOK, specText = false, "Prot Fury (" .. summary .. ")"
        elseif Known(S.Bloodthirst) then
            specOK, specText = true, "Fury (" .. summary .. ")"
        elseif bestPts > 0 and best == FURY_TAB then
            specOK, specText = true, "Fury, no Bloodthirst yet (" .. summary .. ")"
        else
            specOK, specText = false, "not Fury (" .. summary .. ")"
        end
    end
    Log("INFO", "spec check: %s", specText)
    local isProt = specText:find("^Prot Fury") ~= nil
    if wasOK ~= specOK and db.enabled and not isProt then
        if specOK then
            print("|cffc79c6eWarrior Rotation Helper:|r active -", specText)
        else
            print("|cffc79c6eWarrior Rotation Helper:|r |cffff5555paused|r -", specText,
                "(/wrh spec to override)")
        end
    end
end

-- Update loop ----------------------------------------------------------------------

local elapsedSince = 0
local lastShown
local function Update()
    if not db.enabled then frame:Hide(); return end

    if not specOK then
        if db.locked or specText:find("^Prot Fury") then frame:Hide(); return end
        icon:SetTexture(Texture(S.Bloodthirst))
        icon:SetDesaturated(true)
        label:SetText("Wrong spec")
        reason:SetText(specText)
        frame:Show()
        return
    end

    local inCombat = UnitAffectingCombat("player")
    if not inCombat and not db.showOOC and db.locked then frame:Hide(); return end

    local ok, spell, why = pcall(NextAction)
    if not ok then
        Log("ERROR", "rotation: %s", tostring(spell))
        spell, why = nil, nil
    end

    if spell then
        icon:SetTexture(Texture(spell))
        icon:SetDesaturated(false)
        label:SetText(spell)
        reason:SetText(why or "")
        frame:Show()
    elseif not db.locked then
        icon:SetTexture(Texture(S.Bloodthirst))
        icon:SetDesaturated(true)
        label:SetText("Drag me")
        reason:SetText("/wrh lock")
        frame:Show()
    else
        frame:Hide()
    end
    if spell ~= lastShown then
        Dbg("-> %s %s (rage %d, target %.0f%%, stance %d)", tostring(spell), why or "",
            Rage(), TargetHealthPct(), Stance())
    end
    lastShown = spell
end

local ticker = CreateFrame("Frame")
ticker:SetScript("OnUpdate", function(_, elapsed)
    if not db then return end
    elapsedSince = elapsedSince + elapsed
    if elapsedSince >= 0.1 then
        elapsedSince = 0
        local ok, err = pcall(Update)
        if not ok then Log("ERROR", "update: %s", tostring(err)) end
        ok, err = pcall(GlowTick)
        if not ok then Log("ERROR", "glow: %s", tostring(err)) end
    end
end)

-- Events -----------------------------------------------------------------------

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("PLAYER_TARGET_CHANGED")
ev:RegisterEvent("LEARNED_SPELL_IN_TAB")
ev:RegisterUnitEvent("UNIT_COMBAT", "target")
ev:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
-- Talent/spec events differ between client versions; register whichever exist.
local SPEC_EVENTS = { CHARACTER_POINTS_CHANGED = true, PLAYER_TALENT_UPDATE = true,
                      ACTIVE_TALENT_GROUP_CHANGED = true, SPELLS_CHANGED = true }
for e in pairs(SPEC_EVENTS) do pcall(ev.RegisterEvent, ev, e) end

local specTimer
local function QueueSpecCheck()
    -- Talent events come in bursts; check once they settle.
    if specTimer then specTimer:Cancel() end
    specTimer = C_Timer.NewTimer(0.5, function()
        specTimer = nil
        wipe(infoCache)
        local ok, err = pcall(CheckSpec)
        if not ok then Log("ERROR", "spec check: %s", tostring(err)) end
    end)
end

local function OnEvent(event, unit, arg1, arg2, arg3)
    if event == "PLAYER_LOGIN" then
        local _, class = UnitClass("player")
        WarriorRotationHelperDB = WarriorRotationHelperDB or {}
        db = WarriorRotationHelperDB
        if db.enabled == nil then db.enabled = (class == "WARRIOR") end
        if db.locked == nil then db.locked = false end
        if db.sunder == nil then db.sunder = true end
        if db.showOOC == nil then db.showOOC = false end
        if db.verboseLog == nil then db.verboseLog = false end
        if db.glow == nil then db.glow = (class == "WARRIOR") end
        db.hsRage = db.hsRage or 60
        db.protLimit = db.protLimit or 5   -- this many Protection points = Prot Fury
        db.scale = db.scale or 1
        db.log = db.log or {}
        for _, line in ipairs(pendingLog) do db.log[#db.log + 1] = line end
        wipe(pendingLog)
        local version, build = GetBuildInfo()
        Log("INFO", "login: %s %s, client %s (%s)", UnitName("player") or "?", class or "?",
            tostring(version), tostring(build))
        ApplyLayout()
        QueueSpecCheck()
    elseif SPEC_EVENTS[event] or event == "LEARNED_SPELL_IN_TAB" then
        QueueSpecCheck()
    elseif event == "PLAYER_TARGET_CHANGED" then
        dodgeAt = 0
    elseif event == "UNIT_COMBAT" then
        -- arg1 = action ("DODGE", "WOUND", ...). The attacker isn't given, so a
        -- dodge counts as yours when solo or right after one of your casts.
        local ok, dodged = pcall(function() return arg1 == "DODGE" end)
        if not (ok and dodged) then return end
        local grouped = IsInGroup() or IsInRaid()
        if grouped and GetTime() - lastCast > CAST_WINDOW then
            Dbg("dodge ignored (grouped, no recent cast)")
            return
        end
        dodgeAt = GetTime()
        Dbg("dodge -> Overpower window")
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        lastCast = GetTime()
        local name = arg3 and Safe(C_Spell.GetSpellName, arg3)
        if name == S.Overpower then dodgeAt = 0 end
    end
end

ev:SetScript("OnEvent", function(_, event, ...)
    local ok, err = pcall(OnEvent, event, ...)
    if not ok then Log("ERROR", "event %s: %s", event, tostring(err)) end
end)

-- Log window ----------------------------------------------------------------------
-- A scrollable box with the whole log, already selected, so you can Ctrl+C it.

local logWin
local function ShowLogWindow()
    if not logWin then
        logWin = CreateFrame("Frame", "WarriorRotationHelperLog", UIParent, "BasicFrameTemplateWithInset")
        logWin:SetSize(640, 420)
        logWin:SetPoint("CENTER")
        logWin:SetFrameStrata("DIALOG")
        logWin:SetMovable(true)
        logWin:EnableMouse(true)
        logWin:RegisterForDrag("LeftButton")
        logWin:SetScript("OnDragStart", logWin.StartMoving)
        logWin:SetScript("OnDragStop", logWin.StopMovingOrSizing)
        tinsert(UISpecialFrames, "WarriorRotationHelperLog")   -- Escape closes it

        local title = logWin:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        title:SetPoint("TOP", 0, -5)
        title:SetText("Warrior Rotation Helper log - Ctrl+C to copy")

        local scroll = CreateFrame("ScrollFrame", nil, logWin, "UIPanelScrollFrameTemplate")
        scroll:SetPoint("TOPLEFT", 12, -32)
        scroll:SetPoint("BOTTOMRIGHT", -32, 12)

        local box = CreateFrame("EditBox", nil, scroll)
        box:SetMultiLine(true)
        box:SetAutoFocus(false)
        box:SetFontObject(ChatFontNormal)
        box:SetWidth(580)
        box:SetScript("OnEscapePressed", function() logWin:Hide() end)
        scroll:SetScrollChild(box)
        logWin.box = box
    end
    local lines = db.log
    logWin.box:SetText(#lines > 0 and table.concat(lines, "\n") or "(log is empty)")
    logWin:Show()
    logWin.box:SetFocus()
    logWin.box:HighlightText()
end

-- Slash command -------------------------------------------------------------------

local function Print(...) print("|cffc79c6eWarrior Rotation Helper:|r", ...) end

SLASH_WARRIORROTATIONHELPER1 = "/wrh"
SlashCmdList.WARRIORROTATIONHELPER = function(msg)
    local cmd, arg = (msg or ""):lower():match("^(%S*)%s*(.-)$")
    if cmd == "lock" then
        db.locked = not db.locked
        ApplyLayout()
        Print(db.locked and "locked" or "unlocked - drag the icon to move it")
    elseif cmd == "sunder" then
        db.sunder = not db.sunder
        Print("Sunder Armor suggestions", db.sunder and "on" or "off")
    elseif cmd == "hs" and tonumber(arg) then
        db.hsRage = tonumber(arg)
        Print("Heroic Strike at", db.hsRage, "rage")
    elseif cmd == "scale" and tonumber(arg) then
        db.scale = tonumber(arg)
        ApplyLayout()
        Print("scale", db.scale)
    elseif cmd == "ooc" then
        db.showOOC = not db.showOOC
        Print("show out of combat", db.showOOC and "on" or "off")
    elseif cmd == "glow" then
        if arg == "test" then
            if not GlowAvailable() then
                Print("CDM glow needs EllesmereUI loaded")
            elseif StartCDMGlow() then
                glowTestUntil = GetTime() + OP_WINDOW
                Print("test glow shown for", OP_WINDOW, "seconds")
            else
                Print("couldn't find an Overpower icon on your CDM bars")
            end
        else
            db.glow = not db.glow
            Print("CDM Overpower glow", db.glow and "on" or "off")
        end
    elseif cmd == "toggle" then
        db.enabled = not db.enabled
        Print(db.enabled and "on" or "off")
    elseif cmd == "spec" then
        db.ignoreSpec = not db.ignoreSpec
        Print("spec check", db.ignoreSpec and "off (always active)" or "on")
        QueueSpecCheck()
    elseif cmd == "prot" and tonumber(arg) then
        db.protLimit = tonumber(arg)
        Print("paused (Prot Fury) when you have", db.protLimit, "or more Protection points")
        QueueSpecCheck()
    elseif cmd == "log" then
        if arg == "clear" then
            wipe(db.log); wipe(errorCounts)
            Print("log cleared")
        elseif arg == "verbose" then
            db.verboseLog = not db.verboseLog
            Print("verbose logging (every suggestion change)", db.verboseLog and "on" or "off")
        else
            ShowLogWindow()
        end
    elseif cmd == "debug" then
        debug = not debug
        Print("debug", debug and "on" or "off", "| spec:", specText)
        if debug then
            for _, name in pairs(S) do
                local found = Known(name)
                print("  ", name, found and "|cff00ff00known|r" or "|cffff5555not found|r")
                Log("INFO", "spell %s: %s", name, found and "known" or "not found")
            end
        end
    else
        Print("commands:")
        print("  /wrh lock       lock/unlock (drag to move while unlocked)")
        print("  /wrh sunder     Sunder suggestions:", db.sunder and "on" or "off")
        print("  /wrh hs <n>     Heroic Strike rage threshold:", db.hsRage)
        print("  /wrh scale <n>  icon scale:", db.scale)
        print("  /wrh ooc        show out of combat:", db.showOOC and "on" or "off")
        print("  /wrh glow       CDM Overpower glow:", db.glow and "on" or "off", "(/wrh glow test)")
        print("  /wrh toggle     rotation icon on/off:", db.enabled and "on" or "off")
        print("  /wrh spec       spec check:", db.ignoreSpec and "off" or "on", "-", specText)
        print("  /wrh prot <n>   Prot Fury = this many Protection points or more:", db.protLimit)
        print("  /wrh log        open the log (copyable)")
        print("  /wrh log verbose  also log every suggestion change:", db.verboseLog and "on" or "off")
        print("  /wrh log clear  empty the log")
        print("  /wrh debug      list which spells were found, print decisions to chat")
    end
end
