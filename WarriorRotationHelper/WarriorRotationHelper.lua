-- Warrior Rotation Helper
-- Shows one icon: the next ability to press, following this priority.
--
-- Single target:
--   Battle Shout > Recklessness (last 15s of Death Wish) > Sunder to 5 >
--   Whirlwind > Overpower (-> Rend if missing) > Bloodthirst > Reckless Swings >
--   Berserker Rage > Rend weave (Rend missing, BT/WW 2.5s+ away, little rage) >
--   Heroic Strike (60+ rage) > Hamstring weave (30+ rage; or Windfury only)
-- While the Overpower window is open the icon gets a pulsing orange border and
-- an "OVERPOWER 3.2" countdown, and a small icon shows what comes next.
-- Execute (<20%):
--   Battle Shout > Recklessness > Sunder to 5 > Overpower (Execute first if
--   above 25 rage when swapping back) > Whirlwind > Reckless Swings > Execute >
--   Berserker Rage (when you can't Execute)
--
-- Arms (picked when you know Mortal Strike and not Bloodthirst; Battle Stance):
--   Battle Shout > Sweeping Strikes (cleave mode) > Overpower > Slam >
--   Mortal Strike > Rend > Spearing Strike (<85 rage) > Sunder to 5 (if on) >
--   Cleave (cleave mode, 75+) / Heroic Strike (80+) > Reckless Swings (<30) >
--   Thunder Clap / Demoralizing Shout (off by default) > Hamstring weave (30+)
--   Execute (<20%): Overpower > Slam (30+) > Mortal Strike > Execute >
--   Spearing Strike > Reckless Swings (<30)
--   Bloodrage when nothing can be pressed and you have under 30 rage.
--   Out of combat with a target: Reckless Swings (pre-pull, with /wrh ooc).
--
-- Death Wish and potions are left to you. The helper only reacts to an active
-- Death Wish buff (for Recklessness timing).
--
-- This client (WoW Forever 1.60) blocks the combat log for addons and makes
-- some values "secret" in combat (cooldowns, sometimes auras/health). Secret
-- values can't be compared or tested, so every read goes through Clean()/Safe()
-- and an unreadable value is treated as unknown instead of erroring.
-- Dodges are seen through UNIT_COMBAT on your target. The same Overpower
-- window also glows the Overpower icon on the EllesmereUI Cooldown Manager.
--
-- /wrh            show the options
-- /wrh move       move mode: drag the icon, mouse wheel to resize, right-click to lock
-- /wrh lock       lock / unlock the icon
-- /wrh reset      reset the icon's position and size
-- /wrh toggle     rotation icon on/off
-- /wrh spec       this spec group: auto -> always on -> always off
-- /wrh glow       toggle the CDM Overpower glow (/wrh glow test to preview)
-- /wrh sunder     toggle Sunder Armor suggestions (off by default)
-- /wrh rend       toggle the Rend weave
-- /wrh opdelay <n> hold Overpower n seconds once usable in Battle Stance (default 3)
-- /wrh hamstring  always | wf | off | <min rage for this spec>  (Hamstring weave)
-- /wrh hs <n>     Heroic Strike rage threshold for this spec (Fury 60, Arms 80)
-- /wrh cleave     Arms cleave mode: Sweeping Strikes, Cleave at 75+ (macro-friendly)
-- /wrh debuffs    Arms: toggle Thunder Clap / Demoralizing Shout upkeep (off by default)
-- /wrh ooc        toggle showing the icon out of combat
-- /wrh minimap    show/hide the minimap button
-- /wrh probe      log which game values are readable right now (use in combat)
-- /wrh log        open the log window (log verbose / log chat / log clear)
-- /wrh debug      list which spells were found, print decisions to chat

-- Tunables ---------------------------------------------------------------
local OP_WINDOW      = 5     -- seconds Overpower stays up after a dodge
local SWAP_RAGE      = 25    -- rage kept through a stance swap
local CAST_WINDOW    = 0.5   -- dodge within this long after your cast counts as yours
local EXECUTE_PCT    = 20
local SHOUT_REFRESH  = 3     -- refresh Battle Shout with this many seconds left
local SHOUT_PRE_EXEC = 30    -- ...or this many, when the target is nearly in execute
local RECK_DW_LEFT   = 15    -- Recklessness when Death Wish has <= this left
local READY_SLACK    = 0.4   -- treat a cooldown with this little left as ready
local OP_MIN_WINDOW  = 2.5   -- only swap for Overpower with this much of the window left
local OP_GAP         = 1.5   -- ...and when Bloodthirst/Whirlwind are at least this far off
local GCD            = 1.5   -- global cooldown: Hamstring only when no main spell is due within it
local REND_GAP       = 4     -- Rend weave only when Bloodthirst/Whirlwind are this far off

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
    ShieldSlam     = "Shield Slam",
    MortalStrike   = "Mortal Strike",
    SpearingStrike = "Spearing Strike",
    Slam           = "Slam",
    ThunderClap    = "Thunder Clap",
    DemoShout      = "Demoralizing Shout",
    SweepingStrikes= "Sweeping Strikes",
    Cleave         = "Cleave",
    Bloodrage      = "Bloodrage",
}

local db
local debug = false
local specMode = "fury"   -- "fury" or "arms", set by the spec check
local hs = { works = false, curves = {} }   -- the small Heroic Strike / Cleave icon (see UI)

-- Logging ----------------------------------------------------------------
-- Shared Log.lua: saved in WarriorRotationHelperDB (log, logPrev, logErrors).
-- DEBUG (every decision change) is only kept while "/wrh log verbose" is on.

local _, ns = ...
local CreateFrame = ns.Log.CreateFrame   -- scripts on our frames log their errors
local C_Timer = ns.Log.Timer
local LOG_LEVELS = { ERROR = ns.Log.Error, WARN = ns.Log.Warn, INFO = ns.Log.Add, DEBUG = ns.Log.Debug }

local function Log(level, fmt, ...)
    if level == "DEBUG" and not ns.Log.IsVerbose() then return end
    local ok, msg = pcall(string.format, fmt, ...)
    LOG_LEVELS[level]("rotation", ok and msg or fmt)
end

-- Helpers ----------------------------------------------------------------

local IsSecret = ns.Util.IsSecret
-- A value we may compare/test, or nil when it is secret.
local Clean = ns.Util.Plain

-- Run fn safely; any error or secret value becomes nil. Errors are logged.
local function Safe(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b = pcall(fn, ...)
    if not ok then
        Log("WARN", "API call failed: %s", tostring(a))
        return nil
    end
    return Clean(a), Clean(b)
end

-- Note a value we couldn't read (once per kind per session, in the log).
-- Called many times a second in combat, so repeats must cost nothing.
local notedUnreadable = {}
local function Unreadable(kind, name)
    local key = name or kind
    if notedUnreadable[key] then return end
    notedUnreadable[key] = true
    Log("WARN", "unreadable (secret) value: %s", name and (kind .. " " .. name) or kind)
end

-- Debug message: printed to chat while /wrh debug is on, logged while verbose logging is on.
local function Dbg(fmt, ...)
    local ok, msg = pcall(string.format, fmt, ...)
    if not ok then msg = tostring(fmt) end
    if debug then print("|cffc79c6eWRH:|r", msg) end
    Log("DEBUG", "%s", msg)
end

-- Talents can replace a spell with a variant under another ID (Arms: Slam
-- 11605 becomes 1310200). Looking the name up may then return the variant,
-- which isn't in your spellbook itself, or nothing. So a spell counts as known
-- when its ID or the spell it replaces is known, with the ranks as a fallback.
local RANKS = { [S.Slam] = { 11605, 11604, 8820, 1464 } }   -- highest first

local function KnownID(id)
    if not id then return false end
    if not IsPlayerSpell then return true end
    local known = Safe(IsPlayerSpell, id)
    if known == nil or known then return true end
    local base = Safe(C_Spell.GetBaseSpell, id)
    return base ~= nil and base ~= id and Safe(IsPlayerSpell, base) == true
end

local infoCache = {}
local function SpellInfo(name)
    local info = infoCache[name]
    if not info then
        info = Safe(C_Spell.GetSpellInfo, name)
        if RANKS[name] and not (info and KnownID(Clean(info.spellID))) then
            for _, id in ipairs(RANKS[name]) do
                if Safe(IsPlayerSpell, id) == true then
                    info = Safe(C_Spell.GetSpellInfo, id) or info
                    break
                end
            end
        end
        if info then infoCache[name] = info end   -- don't cache misses (spell may be learned later)
    end
    return info
end

local function Known(name)
    local info = SpellInfo(name)
    if not info then return false end
    local id = Clean(info.spellID)
    return id == nil or KnownID(id)
end

-- What to ask the game about: the variant's ID while a spell is replaced
-- (cooldown, cost and usability are the variant's), else the name.
local function SpellRef(name)
    local info = SpellInfo(name)
    local id = info and Clean(info.spellID)
    local live = id and Safe(C_Spell.GetOverrideSpell, id)
    if live and live ~= 0 and live ~= id then return live end
    return RANKS[name] and id or name
end

local function Texture(name)
    local info = SpellInfo(name)
    return info and Clean(info.iconID) or 134400
end

-- Your rage, or nil when the game hides it (it does in combat on this client).
local function Rage()
    local r = Safe(UnitPower, "player", Enum and Enum.PowerType and Enum.PowerType.Rage or 1)
    if r == nil then Unreadable("rage") end
    return r
end

-- C_Spell.IsSpellUsable -> usable, notEnoughRage (nil when hidden). It ignores
-- cooldowns but knows stance, target and rage, so it stands in for the hidden
-- rage: e.g. Bloodthirst "not enough rage" means under 30.
local function Usable(name)
    return Safe(C_Spell.IsSpellUsable, SpellRef(name))
end

local function Stance()
    return Clean(GetShapeshiftForm()) or 0
end

-- Seconds left on a real cooldown (the GCD doesn't count). When the game
-- hides the numbers, falls back to the isActive flag if that is readable.
local function CooldownLeft(name)
    local cd = Safe(C_Spell.GetSpellCooldown, SpellRef(name))
    if type(cd) ~= "table" then return 0 end
    local start, dur = Clean(cd.startTime), Clean(cd.duration)
    if start and dur then
        if start == 0 or dur <= 1.5 then return 0 end
        return math.max(0, start + dur - GetTime())
    end
    local active, gcd = Clean(cd.isActive), Clean(cd.isOnGCD)
    if active ~= nil then
        if active and not gcd then return math.huge end   -- on cooldown, length unknown
        return 0
    end
    Unreadable("cooldown", name)
    return 0
end

local function RageCost(name)
    local costs = Safe(C_Spell.GetSpellPowerCost, SpellRef(name))
    if type(costs) == "table" then
        for _, c in ipairs(costs) do
            local cost = Clean(c.cost)
            if cost then return cost end
        end
    end
    return 0
end

-- Known, off cooldown and affordable. With rage hidden, asks the game whether
-- the spell is usable (which also covers stance and target, e.g. Execute only
-- under 20%); if that is hidden too, assumes yes.
local function Ready(name)
    if not Known(name) then return false end
    if CooldownLeft(name) > READY_SLACK then return false end
    local rage = Rage()
    if rage then return rage >= RageCost(name) end
    local usable = Usable(name)
    if usable == nil then return true end
    return usable
end

-- Do you have at least n rage? true / false, or nil when it can't be told.
-- With rage hidden, uses the cheapest known spell costing n or more: if the
-- game says it's affordable, you have at least its cost.
local RAGE_PROBES = { S.Hamstring, S.Sunder, S.HeroicStrike, S.Whirlwind, S.Bloodthirst,
                      S.MortalStrike, S.SpearingStrike, S.Slam, S.ThunderClap }
local function RageAtLeast(n)
    local rage = Rage()
    if rage then return rage >= n end
    local probe, probeCost
    for _, name in ipairs(RAGE_PROBES) do
        local cost = Known(name) and RageCost(name) or 0
        if cost >= n and (not probeCost or cost < probeCost) then probe, probeCost = name, cost end
    end
    if not probe then return nil end
    local usable, noRage = Usable(probe)
    if noRage == true then return false end
    if usable == true then return true end
    return nil
end

-- Aura lookup that works whether or not GetAuraDataBySpellName exists.
local function FindAura(unit, name, filter)
    if C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName then
        return Safe(C_UnitAuras.GetAuraDataBySpellName, unit, name, filter)
    end
    if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
        for i = 1, 40 do
            local a = Safe(C_UnitAuras.GetAuraDataByIndex, unit, i, filter)
            if not a then break end
            if Clean(a.name) == name then return a end
        end
    end
    return nil
end

local function AuraLeft(a)
    if not a then return 0 end
    local exp = Clean(a.expirationTime)
    if not exp or exp == 0 then return math.huge end
    return math.max(0, exp - GetTime())
end

local function AuraStacks(a)
    if not a then return 0 end
    return Clean(a.applications) or 0
end

-- Target health %, or nil when the game hides it (it does in combat).
local function TargetHealthPct()
    local hp, max = Safe(UnitHealth, "target"), Safe(UnitHealthMax, "target")
    if hp and max and max > 0 then return hp / max * 100 end
    if UnitHealthPercent then
        local pct = Safe(UnitHealthPercent, "target", true)
        if pct then return pct <= 1 and pct * 100 or pct end
    end
    if UnitExists("target") then Unreadable("target health") end
    return nil
end

-- Execute phase. With health hidden: the game only makes Execute usable (or
-- "not enough rage") when the target is under 20%.
local function IsExecutePhase()
    local pct = TargetHealthPct()
    if pct then return pct < EXECUTE_PCT end
    if not Known(S.Execute) then return false end
    local usable, noRage = Usable(S.Execute)
    return usable == true or noRage == true
end

local function HasHostileTarget()
    return UnitExists("target") and UnitCanAttack("player", "target") and not UnitIsDead("target")
end

local function HeroicStrikeQueued()
    local info = SpellInfo(S.HeroicStrike)
    local id = info and Clean(info.spellID)
    if not id then return false end
    return Safe(IsCurrentSpell, id) == true
end

-- Overpower window tracking ------------------------------------------------

local lastCast = 0  -- GetTime() of your last attack (see ATTACKS)
local dodgeAt = 0   -- GetTime() of the last dodge we believe was yours

-- Casts that can be dodged: only these make a dodge right after count as yours.
local ATTACKS = {}
for _, name in ipairs({ S.Bloodthirst, S.Whirlwind, S.HeroicStrike, S.Hamstring, S.Sunder,
                        S.Execute, S.Rend, S.Overpower, S.RecklessSwings, S.Cleave,
                        S.MortalStrike, S.Slam, S.SpearingStrike, S.ThunderClap, S.SweepingStrikes,
                        "Pummel" }) do
    ATTACKS[name] = true
end

local function OverpowerWindowLeft()
    -- In Battle Stance the game knows exactly.
    if Stance() == BATTLE then
        if Safe(C_Spell.IsSpellUsable, S.Overpower) == true then
            return math.max(0.1, OP_WINDOW - (GetTime() - dodgeAt))
        end
        return 0
    end
    return math.max(0, OP_WINDOW - (GetTime() - dodgeAt))
end

-- When Overpower became usable in Battle Stance (0 = not usable / not in
-- Battle Stance). The rotation holds the Overpower suggestion for db.opDelay
-- seconds after this. If the game hides usability, the open dodge window counts.
local opUsableSince = 0

local function TrackOverpowerUsable()
    if Stance() ~= BATTLE then opUsableSince = 0; return end
    local usable = Safe(C_Spell.IsSpellUsable, S.Overpower)
    -- The game shows a proc we didn't see (a grouped white-swing dodge):
    -- start the window from now.
    if usable == true and GetTime() - dodgeAt > OP_WINDOW then dodgeAt = GetTime() end
    if usable == false then
        opUsableSince = 0
    elseif opUsableSince == 0 and (usable == true or OverpowerWindowLeft() > 0) then
        opUsableSince = GetTime()
        Dbg("Overpower usable in Battle Stance - holding %.1fs", db.opDelay)
    end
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
    sid = Clean(sid)
    if type(sid) ~= "number" or sid <= 0 then return false end
    return Safe(C_Spell.GetSpellName, sid) == S.Overpower
end

local function TextureIsOverpower(tex, opTex)
    if not (opTex and tex and tex.GetTexture) then return false end
    local ok, match = pcall(function()
        local t = Clean(tex:GetTexture())
        if t ~= nil and t == opTex then return true end
        local id = tex.GetTextureFileID and Clean(tex:GetTextureFileID())
        return id ~= nil and id == opTex
    end)
    return ok and Clean(match) == true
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

local function FrameShown(f)
    local ok, shown = pcall(f.IsShown, f)
    return ok and Clean(shown) == true
end

local function SearchIcon(frame, depth, opTex)
    if not frame or depth > 3 then return nil end
    for _, child in ipairs({ frame:GetChildren() }) do
        if FrameShown(child) and IsOverpowerIcon(child, opTex) then return child end
        local hit = SearchIcon(child, depth + 1, opTex)
        if hit then return hit end
    end
end

-- CDM bars are named ECME_CDMBar_<key>. Finding them means walking every global
-- in the game, which can stutter, so the list is kept and only looked up again
-- after BAR_RESCAN seconds, a spec or talent change, or /wrh glow test.
local BAR_RESCAN = 60
local cdmBars, cdmBarsAt

local function ForgetCDMBars() cdmBars = nil end

local function CDMBars()
    if cdmBars and GetTime() - cdmBarsAt < BAR_RESCAN then return cdmBars end
    cdmBars, cdmBarsAt = {}, GetTime()
    for name, obj in pairs(_G) do
        if type(name) == "string" and name:find("^ECME_CDMBar_") and type(obj) == "table" and obj.GetChildren then
            cdmBars[#cdmBars + 1] = obj
        end
    end
    return cdmBars
end

-- The Overpower icon on a CDM bar; it may also still sit in Blizzard's viewers.
local function FindGlowIcon()
    local opTex = Texture(S.Overpower)
    if glowIcon and FrameShown(glowIcon) and IsOverpowerIcon(glowIcon, opTex) then return glowIcon end
    glowIcon = nil
    local hit = SearchIcon(EssentialCooldownViewer, 1, opTex) or SearchIcon(UtilityCooldownViewer, 1, opTex)
    if not hit then
        for _, bar in ipairs(CDMBars()) do
            hit = SearchIcon(bar, 1, opTex)
            if hit then break end
        end
    end
    glowIcon = hit
    return hit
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
    local target = FindGlowIcon()
    if not target then return false end
    glowOverlay = glowOverlay or CreateFrame("Frame")
    glowOverlay:SetParent(target)
    glowOverlay:ClearAllPoints()
    glowOverlay:SetAllPoints(target)
    glowOverlay:SetFrameLevel(target:GetFrameLevel() + 20)
    glowOverlay:Show()
    glowOverlay:SetAlpha(1)
    local w, h = Clean(target:GetWidth()) or 36, Clean(target:GetHeight()) or 36
    EllesmereUI.Glows.StartGlow(glowOverlay, GLOW_STYLE, w, nil, nil, nil, nil, h)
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
-- Returns spellName, reason, thenSpell (what comes right after, shown small).

-- Per-target tracking. The game often hides the target's debuffs in combat
-- (the lookup just returns nothing), so the addon remembers your own casts per
-- mob. In some fights (instances) the mob's GUID is hidden too, so each note is
-- filed under every way the mob can be recognised right now:
--   its GUID; its nameplate (until that nameplate goes away); and "the same
--   target since you last changed target", which always works.
-- Any of them finds it again. Everything is wiped when combat ends.
local targetSeq = 0        -- goes up on every target change
local plateGen = {}        -- nameplate token -> times it was taken away (tokens are reused)
local plateKey, plateChecked = nil, false   -- the target's nameplate key, cached

local function TargetGUID()
    return Clean(UnitGUID("target"))
end

local function TargetPlateKey()
    if plateChecked then return plateKey end
    plateKey, plateChecked = nil, true
    for i = 1, 40 do
        local token = "nameplate" .. i
        if Safe(UnitIsUnit, "target", token) == true then
            plateKey = token .. "#" .. (plateGen[token] or 0)
            break
        end
    end
    return plateKey
end

local function NoteTargetChanged()
    targetSeq = targetSeq + 1
    plateChecked = false
end

local function NotePlateChange(token, removed)
    token = Clean(token)
    if removed and token then plateGen[token] = (plateGen[token] or 0) + 1 end
    plateChecked = false
end

local function Remember(tbl, value)
    local guid, plate = TargetGUID(), TargetPlateKey()
    if guid then tbl[guid] = value end
    if plate then tbl[plate] = value end
    tbl["target#" .. targetSeq] = value
end

local function Recall(tbl)
    local guid = TargetGUID()
    local value = guid and tbl[guid]
    if value ~= nil and value ~= false then return value end
    value = tbl["target#" .. targetSeq]
    if value ~= nil then return value end
    local plate = TargetPlateKey()
    return plate and tbl[plate] or nil
end

local REND_DURATION = 21   -- top rank at 60; lower ranks are shorter
local rendCasts = {}       -- mob -> GetTime() of your last Rend on it

-- Rend has run out on the target. Not suggested early: re-casting it while it
-- is still ticking wastes the last tick.
local function RendMissing()
    if not Known(S.Rend) then return false end
    local at = Recall(rendCasts)
    if at and GetTime() - at < REND_DURATION then return false end
    local a = FindAura("target", S.Rend, "HARMFUL|PLAYER")
    return AuraLeft(a) <= 0
end

-- A dodged Rend isn't on the target, but the cast event looks the same. The
-- dodge event doesn't say whose attack it was, and a raid has plenty of them.
-- What gives yours away is Overpower becoming usable at that moment (Battle
-- Stance): the game does that for your own dodges and for Bloodthrill procs, and
-- a proc in the same instant as someone else's dodge is rare. Then the note is
-- put back to what it was before the cast. Parries have no such sign and still
-- count as up.
local REND_DODGE_WINDOW = 0.15   -- the dodge and the cast arrive together
local REND_DODGE_WAIT = 0.4      -- time for Overpower to light up
local rendWatch = { dodgeAt = 0 }   -- castAt, before: the Rend being checked

local function CheckRendDodge()
    local at = rendWatch.castAt
    if not at then return end
    if GetTime() - at > REND_DODGE_WAIT then
        rendWatch.castAt = nil
    elseif math.abs(rendWatch.dodgeAt - at) <= REND_DODGE_WINDOW
        and opUsableSince >= at - REND_DODGE_WINDOW then
        rendWatch.castAt = nil
        Remember(rendCasts, rendWatch.before or false)
        Dbg("Rend was dodged - not counted as up")
    end
end

local function NoteRendCast()
    rendWatch.before, rendWatch.castAt = Recall(rendCasts), GetTime()
    Remember(rendCasts, GetTime())
    Dbg("Rend cast - counted as up for %ds on this target (GUID %s, nameplate %s)", REND_DURATION,
        TargetGUID() and "readable" or "hidden", TargetPlateKey() and "found" or "not found")
end

-- Seconds left on Battle Shout (yours or another warrior's). In combat the
-- game hides your buffs, so the lookup comes back empty and the shout looked
-- missing. The expiry is remembered whenever it's readable (out of combat) and
-- whenever you cast it; in combat the remembered expiry wins.
local SHOUT_DURATION = 120
local shoutExpires = 0

local function NoteShoutAura()
    local a = FindAura("player", S.BattleShout, "HELPFUL")
    if a then
        local exp = Clean(a.expirationTime)
        if exp and exp > 0 then shoutExpires = exp end
    elseif not UnitAffectingCombat("player") then
        shoutExpires = 0   -- out of combat nothing is hidden: it's really gone
    end
end

local function ShoutLeft()
    NoteShoutAura()
    return math.max(0, shoutExpires - GetTime())
end

-- Sunder Armor stacks per target: each of your casts adds a stack (max 5) and
-- refreshes the 30s duration. A readable aura (e.g. other warriors' Sunders)
-- wins when it shows more.
local SUNDER_DURATION = 30
local sunderCasts = {}     -- mob -> { count = n, last = GetTime() }

local function NoteSunderCast()
    local s = Recall(sunderCasts)
    if s and GetTime() - s.last < SUNDER_DURATION then
        s.count = math.min(5, s.count + 1)
        s.last = GetTime()
    else
        s = { count = 1, last = GetTime() }
    end
    Remember(sunderCasts, s)
    Dbg("Sunder cast - %d/5 counted on this target", s.count)
end

local function SunderStacks()
    local counted = 0
    local s = Recall(sunderCasts)
    if s and GetTime() - s.last < SUNDER_DURATION then counted = s.count end
    return math.max(counted, AuraStacks(FindAura("target", S.Sunder, "HARMFUL")))
end

-- Thunder Clap / Demoralizing Shout, per target like Rend. A readable aura
-- (yours or anyone's) also counts.
local DEBUFF_DURATION = { [S.ThunderClap] = 30, [S.DemoShout] = 30 }   -- top ranks at 60
local debuffCasts = { [S.ThunderClap] = {}, [S.DemoShout] = {} }      -- name -> mob -> GetTime()

local function NoteDebuffCast(name)
    Remember(debuffCasts[name], GetTime())
    Dbg("%s cast - counted as up for %ds on this target", name, DEBUFF_DURATION[name] - 2)
end

local function DebuffMissing(name)
    if not Known(name) then return false end
    local at = Recall(debuffCasts[name])
    if at and GetTime() - at < DEBUFF_DURATION[name] - 2 then return false end
    local a = FindAura("target", name, "HARMFUL")
    if a then return AuraLeft(a) < 2 end
    return true
end

-- Sweeping Strikes charges. Your buffs are hidden in combat, so a cast sets 5
-- charges for 30s and each of your melee attack casts and auto-attacks
-- (PLAYER_SWING) uses one. When the buff is readable, its own count wins.
local SS_CHARGES, SS_DURATION = 5, 30
local ssCharges, ssExpires = 0, 0
local nextSwingAt, swingAt = 0, 0   -- last Heroic Strike / Cleave, last auto-attack

local function NoteSweepingCast()
    ssCharges, ssExpires = SS_CHARGES, GetTime() + SS_DURATION
    Dbg("Sweeping Strikes cast - %d charges counted", ssCharges)
end

local function NoteMeleeCastForSweeping()
    if ssCharges > 0 then
        ssCharges = ssCharges - 1
        Dbg("Sweeping Strikes charge used - %d left", ssCharges)
    end
end

-- Heroic Strike and Cleave replace an auto-attack: if the game reports both
-- the cast and the swing, in either order, that is one charge.
local function NoteNextSwingCast()
    nextSwingAt = GetTime()
    if nextSwingAt - swingAt > 0.3 then NoteMeleeCastForSweeping() end
end

local function NoteAutoAttack()
    swingAt = GetTime()
    if swingAt - nextSwingAt > 0.3 then NoteMeleeCastForSweeping() end
end

local function SweepingCharges()
    if ssCharges > 0 and GetTime() >= ssExpires then ssCharges = 0 end
    local a = FindAura("player", S.SweepingStrikes, "HELPFUL")
    if a then return math.max(1, Clean(a.applications) or ssCharges) end
    return ssCharges
end

-- Cleave mode: while Sweeping Strikes is up, or always with /wrh cleave.
local function CleaveMode()
    return specMode == "arms" and (db.cleave or SweepingCharges() > 0)
end

-- Creature type per mob ("Dragonkin", "Giant", ...). Read on target
-- change and every update while readable, so a type seen before the pull (or
-- before the game hides it in combat) is kept for that mob.
local creatureTypes = {}

local function NoteTargetType()
    local kind = Safe(UnitCreatureType, "target")
    if type(kind) == "string" and kind ~= "" then Remember(creatureTypes, kind) end
    return Recall(creatureTypes)
end

-- Leaving combat: forget per-target timers, creature types and charges.
local function ClearCombatTracking()
    wipe(creatureTypes)
    wipe(rendCasts)
    rendWatch.castAt = nil
    wipe(sunderCasts)
    for _, t in pairs(debuffCasts) do wipe(t) end
    ssCharges, ssExpires = 0, 0
end

-- Battle Shout step, shared by both specs. Returns spell, reason or nil.
local function ShoutStep(pct, execute)
    local shoutLeft = ShoutLeft()
    local nearExecute = pct and not execute and pct < EXECUTE_PCT + 10
    local refreshAt = nearExecute and SHOUT_PRE_EXEC or SHOUT_REFRESH
    if Known(S.BattleShout) and shoutLeft <= refreshAt and Ready(S.BattleShout) then
        return S.BattleShout, shoutLeft > 0 and "refresh" or "missing"
    end
end

-- Cleave is on your next swing, like Heroic Strike.
local function CleaveQueued()
    local info = SpellInfo(S.Cleave)
    local id = info and Clean(info.spellID)
    return id ~= nil and Safe(IsCurrentSpell, id) == true
end

-- Spearing Strike deals double damage to Giants and Dragonkin, so there it is
-- worth a Sweeping Strikes charge. Uses the cached type for this mob; an
-- unknown type (never readable) counts as a normal mob.
local SPEAR_BONUS = { Dragonkin = true, Giant = true }

local function SpearBonusTarget()
    local kind = NoteTargetType()
    return kind ~= nil and SPEAR_BONUS[kind] == true
end

-- Hamstring weave ------------------------------------------------------------
-- Hamstring fills a global cooldown nothing better wants: more hits, so more
-- Windfury / Sword Specialization procs and Flurry crits. It must not push back
-- a main spell, so it waits when one comes off cooldown before the global
-- cooldown Hamstring would start is over.
-- The game hides cooldown times in combat, so they are counted from your casts.

local castAt = {}      -- spell name -> GetTime() of your last cast
local gcdStart = 0     -- when your last cast started the global cooldown
local slamStart = 0    -- when you started casting Slam
local slamCast = false -- a Slam cast is running (its cooldown only starts when it ends)
local function CastingSlam() return slamCast and GetTime() - slamStart < 4 end   -- hits can push the cast back
-- Improved Slam replaces Slam with a faster one that leaves the swing timer
-- alone. Only then is it worth going before Mortal Strike.
local function ImprovedSlam()
    local id = SpellRef(S.Slam)
    if type(id) ~= "number" then return false end
    for _, rank in ipairs(RANKS[S.Slam]) do if id == rank then return false end end
    return true
end
local ON_GCD = { [S.BattleShout] = true, [S.DemoShout] = true, [S.BerserkerRage] = true,
                 [S.DeathWish] = true, [S.Recklessness] = true }
for name in pairs(ATTACKS) do ON_GCD[name] = true end
ON_GCD[S.HeroicStrike], ON_GCD[S.Cleave], ON_GCD["Pummel"] = nil, nil, nil

local function NoteCastTime(name)
    castAt[name] = GetTime()
    if name == S.Slam and GetTime() - slamStart < 4 then
        gcdStart = slamStart   -- with a cast time, it started along with the cast
    elseif ON_GCD[name] then
        gcdStart = GetTime()
    end
end

-- Seconds until a spell is off cooldown. A main spell on cooldown whose cast we
-- missed (a /reload mid-fight) counts as due now, so Hamstring can't delay it.
-- math.huge for Slam when that can't be told: its cooldown isn't known.
local BASE_CD = { [S.Bloodthirst] = 6, [S.MortalStrike] = 6, [S.Whirlwind] = 10 }   -- if the game doesn't say
local function ReadyIn(name)
    local left = CooldownLeft(name)
    if left ~= math.huge then return left end
    local at, id = castAt[name], SpellRef(name)
    if type(id) ~= "number" then id = Clean(SpellInfo(name).spellID) end
    local ms = at and id and Safe(GetSpellBaseCooldown, id)
    local cd = type(ms) == "number" and ms > 0 and ms / 1000 or BASE_CD[name]
    if not cd then return math.huge end
    return at and math.max(0, at + cd - GetTime()) or 0
end

local function HamstringRage()
    return specMode == "arms" and db.armsHamstringRage or db.hamstringRage
end

-- Would a 1.5s global cooldown started at the next chance end before a main spell is ready?
local function FillerFits()
    -- Hits dragged out a Slam cast: no telling when you can press something.
    if CastingSlam() and GetTime() - slamStart >= GCD then return false end
    local free = math.max(0, gcdStart + GCD - GetTime()) + GCD
    for _, name in ipairs(specMode == "arms" and { S.MortalStrike, S.Slam } or { S.Bloodthirst, S.Whirlwind }) do
        if Known(name) and not (name == S.Slam and CastingSlam()) and ReadyIn(name) < free then return false end
    end
    return true
end

-- Everything but the rage threshold: is this global cooldown free for Hamstring?
-- Returns true and the reason to show.
local function HamstringFits()
    if db.hamstring == "off" or not UnitAffectingCombat("player") or IsExecutePhase() then return false end
    if SweepingCharges() > 0 or not Ready(S.Hamstring) then return false end   -- it would waste a charge
    if not FillerFits() then return false end
    local wf = FindAura("player", S.WindfuryTotem, "HELPFUL")
    if db.hamstring ~= "always" and not wf then return false end
    return true, wf and "Windfury procs" or "filler"
end

-- Arms (Battle Stance, no swapping):
--   Battle Shout > Sweeping Strikes (cleave) > Overpower > Slam > Mortal Strike > Rend >
--   Spearing Strike (<85 rage) > Sunder to 5 (if on) > Reckless Swings (<30 rage) >
--   Thunder Clap / Demo Shout (if on) > Hamstring weave (30+) > Bloodrage (<30 rage)
-- Cleave (cleave, 75+) / Heroic Strike (80+) show on their own small icon.
-- Execute (<20%): Overpower > Slam (30+ rage) > Mortal Strike > Execute >
--   Spearing Strike > Reckless Swings (<30) > Bloodrage (<30)
-- This is the wowsims Arms order (late December 2026) without its stance swaps.
local function ArmsNextAction()
    local pct     = TargetHealthPct()
    local execute = IsExecutePhase()
    local inCombat = UnitAffectingCombat("player")

    -- Battle Shout (before and during combat)
    local spell, why = ShoutStep(pct, execute)
    if spell then return spell, why end

    if not HasHostileTarget() then return nil end

    -- Reckless Swings just before engaging (shown out of combat with /wrh ooc)
    if not inCombat then
        if Ready(S.RecklessSwings) then return S.RecklessSwings, "pre-pull" end
        return nil
    end

    -- Arms lives in Battle Stance (Overpower, Thunder Clap, Rend).
    if Stance() ~= BATTLE and Known(S.BattleStance) then
        return S.BattleStance, "Arms: Battle Stance"
    end

    -- Sweeping Strikes in cleave mode, when no charges are left
    if db.cleave and SweepingCharges() == 0 and Ready(S.SweepingStrikes) then
        return S.SweepingStrikes, "cleave"
    end

    local spearBonus = SpearBonusTarget()

    -- True only when the game says you can't afford Mortal Strike.
    local low = RageAtLeast(30) == false

    -- Overpower is cheap, crits most of the time and is gone after 5s.
    if OverpowerWindowLeft() > 0 and Ready(S.Overpower) then return S.Overpower, "proc" end

    -- Slam's global cooldown is only 1s with Improved Slam. Under 20% it is
    -- only worth it with 30+ rage: below that the rage goes to Execute.
    -- Without the talent it holds up your swing, so Mortal Strike goes first.
    local slam = not (execute and low) and not CastingSlam() and Ready(S.Slam)
    if slam and ImprovedSlam() then return S.Slam end

    -- Mortal Strike. Short of its 30 rage the list goes on, so Spearing Strike
    -- can build it.
    if Ready(S.MortalStrike) then return S.MortalStrike end
    if slam then return S.Slam end

    if execute then
        if Ready(S.Execute) then return S.Execute end
    -- Rend: Bloodthrill only gives Overpower procs while it is on the target.
    -- Not worth a global cooldown under 20%.
    elseif db.rendWeave and RendMissing() and Ready(S.Rend) then
        return S.Rend, "maintain"
    end

    -- Spearing Strike on cooldown while there is room for the 15 rage it
    -- generates (with rage hidden, assumed so). It doesn't spend a Sweeping
    -- Strikes charge, except on Giants / Dragonkin (double damage). Reading the
    -- type every update also keeps this mob's cached type fresh.
    if (spearBonus or SweepingCharges() == 0) and RageAtLeast(85) ~= true and Ready(S.SpearingStrike) then
        return S.SpearingStrike, spearBonus and "double damage" or "rage"
    end

    if execute then
        if low and Ready(S.RecklessSwings) then return S.RecklessSwings, "rage" end
        if low and Ready(S.Bloodrage) then return S.Bloodrage, "rage" end
        return nil
    end

    -- Sunder Armor to 5 (off by default, /wrh sunder)
    if db.sunder and Known(S.Sunder) then
        local stacks = SunderStacks()
        if stacks < 5 and Ready(S.Sunder) then return S.Sunder, stacks .. "/5" end
    end

    -- Rage dump on the next swing: Cleave in cleave mode, else Heroic Strike.
    -- Normally the small icon's job; only here if this client can't show that.
    if db.hsIcon and not hs.works and not HeroicStrikeQueued() and not CleaveQueued() then
        if CleaveMode() and Known(S.Cleave) then
            if RageAtLeast(75) and Ready(S.Cleave) then return S.Cleave, "rage 75+" end
        elseif RageAtLeast(db.armsHsRage) and Ready(S.HeroicStrike) then
            return S.HeroicStrike, "rage " .. db.armsHsRage .. "+"
        end
    end

    -- For rage. With enough of it Hamstring is the better filler, so then only
    -- when Hamstring is off or would waste a Sweeping Strikes charge, and never
    -- in front of Mortal Strike or Slam.
    local noHam = db.hamstring == "off" or SweepingCharges() > 0
        or (db.hamstring == "wf" and not FindAura("player", S.WindfuryTotem, "HELPFUL"))
    if (low or (noHam and FillerFits()))
        and Ready(S.RecklessSwings) then
        return S.RecklessSwings, low and "rage" or "filler"
    end

    -- Maintain Thunder Clap & Demoralizing Shout (/wrh debuffs)
    if db.armsDebuffs then
        if DebuffMissing(S.ThunderClap) and Ready(S.ThunderClap) then
            return S.ThunderClap, "maintain"
        end
        if DebuffMissing(S.DemoShout) and Ready(S.DemoShout) then
            return S.DemoShout, "maintain"
        end
    end

    -- Hamstring weave (usually the overlay on the icon: rage is hidden).
    if HamstringFits() and RageAtLeast(HamstringRage()) then
        return S.Hamstring, "filler"
    end

    -- Nothing to press for lack of rage: Bloodrage (no global cooldown).
    if low and Ready(S.Bloodrage) then return S.Bloodrage, "rage" end
    return nil
end

local function FuryNextAction()
    local stance  = Stance()
    local pct     = TargetHealthPct()          -- nil in combat (hidden)
    local execute = IsExecutePhase()
    local inCombat = UnitAffectingCombat("player")
    -- Rage checks: true / false, or nil when even the spell-usable trick can't tell.
    local over25  = RageAtLeast(SWAP_RAGE + 1)  -- with rage hidden: "can afford Bloodthirst"
    local over30  = RageAtLeast(30)

    -- 1. Battle Shout
    local shoutSpell, shoutWhy = ShoutStep(pct, execute)
    if shoutSpell then return shoutSpell, shoutWhy end

    if not HasHostileTarget() then return nil end

    -- Overpower branch (handles Battle Stance, and the dodge window)
    local opLeft = OverpowerWindowLeft()

    if stance == BATTLE and inCombat then
        local rendNext = not execute and db.rendWeave and RendMissing()
        if opLeft > 0 and Ready(S.Overpower) then
            -- Hold Overpower for db.opDelay seconds after it becomes usable.
            -- Use the time for Rend / Execute; otherwise show Overpower greyed
            -- with the countdown (stay in Battle Stance, don't swap back).
            local hold = opUsableSince > 0 and (db.opDelay - (GetTime() - opUsableSince)) or 0
            -- Never hold past the end of the window: leave 1s to press it.
            hold = math.min(hold, opLeft - 1)
            if hold > 0 then
                if execute and over25 and Ready(S.Execute) then
                    return S.Execute, "before Overpower", S.Overpower
                end
                if rendNext and Ready(S.Rend) then
                    return S.Rend, "before Overpower", S.Overpower
                end
                return S.Overpower, string.format("in %.1fs", hold), nil, true
            end
            return S.Overpower, "dodge", rendNext and S.Rend or S.BerserkerStance
        end
        if execute then
            if over25 and Ready(S.Execute) then
                return S.Execute, "spend rage before swapping", S.BerserkerStance
            end
        elseif rendNext and Ready(S.Rend) then
            return S.Rend, "Rend weave", S.BerserkerStance
        end
        return S.BerserkerStance, "back to Berserker"
    end

    -- Anything else needs Berserker Stance for the core spells.
    if stance ~= BERSERKER and inCombat and Known(S.BerserkerStance) then
        return S.BerserkerStance, "wrong stance"
    end

    -- Is a main spell (Bloodthirst / Whirlwind) coming up within `secs`?
    -- Swaps (Overpower, Rend weave) only go in gaps, never in front of these.
    local function mainSoon(secs)
        return (Known(S.Bloodthirst) and CooldownLeft(S.Bloodthirst) < secs)
            or (Known(S.Whirlwind) and CooldownLeft(S.Whirlwind) < secs)
    end

    local function overpowerStep()
        if opLeft <= 0 or not Known(S.Overpower) then return nil end
        if CooldownLeft(S.Overpower) > opLeft then return nil end
        -- Not enough of the window left to swap (1s) and press it.
        if opLeft < OP_MIN_WINDOW then return nil end
        -- Only in a gap: Bloodthirst / Whirlwind ready soon come first.
        if mainSoon(OP_GAP) then return nil end
        -- Rage above 25 is lost in the swap: spend it first if there's time.
        if over25 and opLeft > OP_MIN_WINDOW + 1.5 then
            local why = "dump rage to " .. SWAP_RAGE
            if execute and Ready(S.Execute) then return S.Execute, why, S.BattleStance end
            if not HeroicStrikeQueued() and Ready(S.HeroicStrike) then
                return S.HeroicStrike, why, S.BattleStance
            end
        end
        return S.BattleStance, "for Overpower", S.Overpower
    end

    -- 2. Recklessness in the last 15s of Death Wish
    local dw = FindAura("player", S.DeathWish, "HELPFUL")
    if dw and AuraLeft(dw) <= RECK_DW_LEFT and Ready(S.Recklessness) then
        return S.Recklessness, "Death Wish ending"
    end

    -- 3. Sunder Armor to 5 stacks
    if db.sunder and Known(S.Sunder) then
        local stacks = SunderStacks()
        if stacks < 5 and Ready(S.Sunder) then
            return S.Sunder, stacks .. "/5"
        end
    end

    if execute then
        local spell, why, thenSpell = overpowerStep()
        if spell then return spell, why, thenSpell end
        if Ready(S.Whirlwind) then return S.Whirlwind end
        if Ready(S.RecklessSwings) then return S.RecklessSwings end
        if Ready(S.Execute) then return S.Execute end
        if Ready(S.BerserkerRage) then return S.BerserkerRage, "can't Execute" end
        return nil
    end

    if Ready(S.Whirlwind) then return S.Whirlwind end
    local spell, why, thenSpell = overpowerStep()
    if spell then return spell, why, thenSpell end
    if Ready(S.Bloodthirst) then return S.Bloodthirst end
    if Ready(S.RecklessSwings) then return S.RecklessSwings end
    if Ready(S.BerserkerRage) then return S.BerserkerRage end

    -- Rend weave: Rend is missing, Bloodthirst and Whirlwind are a while off,
    -- and you're under 30 rage, so the swap loses little.
    if db.rendWeave and inCombat and RendMissing() and over30 == false
        and not mainSoon(REND_GAP) and Known(S.BattleStance) then
        return S.BattleStance, "Rend weave", S.Rend
    end

    -- Heroic Strike is on your next swing (no global cooldown), so it goes
    -- before the Hamstring filler rather than being starved by it. Normally the
    -- small icon's job; only here if this client can't show that.
    local hsRage = db.hsIcon and not hs.works and RageAtLeast(db.hsRage)
    if hsRage and not HeroicStrikeQueued() and Ready(S.HeroicStrike) then
        return S.HeroicStrike, "rage " .. db.hsRage .. "+"
    end

    -- Hamstring weave, when the game lets us see there is enough rage. When it
    -- doesn't, the overlay on the icon takes over (ham in the UI section).
    local fits, hamWhy = HamstringFits()
    if fits and RageAtLeast(HamstringRage()) then return S.Hamstring, hamWhy end
    return nil
end

-- When nothing can be pressed right now: the spell you're waiting on, so the
-- icon always shows something in combat. Picks the main spell (Bloodthirst /
-- Whirlwind, or Execute in execute phase) that is ready soonest.
-- Returns spellName, reason.
local function NextAction()
    if specMode == "arms" then return ArmsNextAction() end
    return FuryNextAction()
end

local function NextWaiting()
    local candidates
    if specMode == "arms" then
        candidates = IsExecutePhase() and { S.Execute, S.MortalStrike } or { S.Slam, S.MortalStrike }
    else
        candidates = IsExecutePhase() and { S.Execute, S.Whirlwind, S.Bloodthirst }
            or { S.Bloodthirst, S.Whirlwind }
    end
    local best, bestWait
    for _, name in ipairs(candidates) do
        if Known(name) and not (name == S.Slam and CastingSlam()) then
            local wait = CooldownLeft(name)
            if not best or wait < bestWait then best, bestWait = name, wait end
        end
    end
    if not best then return nil end
    if bestWait > READY_SLACK then return best, "cooldown" end
    return best, "need rage"
end

-- Keybinds -----------------------------------------------------------------------
-- Which key presses a spell, from your action bars and key bindings. Works with
-- Blizzard's bars and EllesmereUI Action Bars (same slots, same binding
-- commands). Spells in macros count too. Rebuilt when bars, bindings or
-- stance change; a spell on another stance's main-bar page shows the key it
-- will have once you're in that stance.

-- Action slot ranges -> binding command prefix (slot - first + 1 = button number).
local SLOT_BINDINGS = {
    { 25,  36,  "MULTIACTIONBAR3BUTTON" },   -- right bar
    { 37,  48,  "MULTIACTIONBAR4BUTTON" },   -- right bar 2
    { 49,  60,  "MULTIACTIONBAR2BUTTON" },   -- bottom right
    { 61,  72,  "MULTIACTIONBAR1BUTTON" },   -- bottom left
    { 145, 156, "MULTIACTIONBAR5BUTTON" },
    { 157, 168, "MULTIACTIONBAR6BUTTON" },
    { 169, 180, "MULTIACTIONBAR7BUTTON" },
    { 13,  24,  "EUI_BAR9_BUTTON" },          -- EllesmereUI Bar 9 (action page 2)
    { 109, 120, "EUI_BAR10_BUTTON" },         -- EllesmereUI Bar 10
}

local function ShortKey(key)
    if not key or key == "" then return nil end
    local t = key
    t = t:gsub("CTRL%-", "C"):gsub("ALT%-", "A"):gsub("SHIFT%-", "S"):gsub("META%-", "M")
    t = t:gsub("MOUSEWHEELUP", "MwU"):gsub("MOUSEWHEELDOWN", "MwD"):gsub("CAPSLOCK", "Caps")
    t = t:gsub("NUMPADDECIMAL", "N."):gsub("NUMPADPLUS", "N+"):gsub("NUMPADMINUS", "N-")
    t = t:gsub("NUMPADMULTIPLY", "N*"):gsub("NUMPADDIVIDE", "N/"):gsub("NUMPAD", "N")
    t = t:gsub("MIDDLEMOUSE", "M3"):gsub("BUTTON", "M")
    return t
end

-- First slot of the main bar's page right now (stance pages: Battle 73,
-- Defensive 85, Berserker 97).
local function MainPageStart()
    local offset = Safe(GetBonusBarOffset) or 0
    if offset > 0 then return (5 + offset) * 12 + 1 end
    local page = Safe(GetActionBarPage) or 1
    return (page - 1) * 12 + 1
end

-- Binding command for a slot, and whether it's usable right now (false =
-- another stance's page).
local function SlotCommand(slot, mainStart)
    if slot >= mainStart and slot < mainStart + 12 then
        return "ACTIONBUTTON" .. (slot - mainStart + 1), true
    end
    for _, r in ipairs(SLOT_BINDINGS) do
        if slot >= r[1] and slot <= r[2] then return r[3] .. (slot - r[1] + 1), true end
    end
    if slot >= 73 and slot <= 108 then   -- another stance's main-bar page
        return "ACTIONBUTTON" .. ((slot - 73) % 12 + 1), false
    end
    if slot >= 1 and slot <= 12 then return "ACTIONBUTTON" .. slot, false end
    return nil
end

local keyCache, keysDirty = {}, true

-- The name the rotation uses for a spell ID (a variant may be named differently).
local RANKED = {}
for name, ids in pairs(RANKS) do for _, id in ipairs(ids) do RANKED[id] = name end end
local function SpellNameOf(id)
    local base = Safe(C_Spell.GetBaseSpell, id)
    return RANKED[id] or (base and RANKED[base]) or Safe(C_Spell.GetSpellName, id)
end

local function SlotSpellName(slot)
    local kind, id = Safe(GetActionInfo, slot)
    if kind == "spell" and id then return SpellNameOf(id) end
    if kind == "macro" and id then
        local sid = Safe(GetMacroSpell, id)
        if sid then return SpellNameOf(sid) end
    end
    return nil
end

local function RebuildKeys()
    keysDirty = false
    wipe(keyCache)
    local mainStart = MainPageStart()
    local best = {}   -- spell name -> rank (1 = usable now, 2 = other stance)
    for slot = 1, 180 do
        if Safe(HasAction, slot) then
            local name = SlotSpellName(slot)
            local cmd, now = SlotCommand(slot, mainStart)
            if name and cmd then
                local key = ShortKey(Safe(GetBindingKey, cmd))
                local rank = now and 1 or 2
                if key and (not best[name] or rank < best[name]) then
                    keyCache[name], best[name] = key, rank
                end
            end
        end
    end
    Dbg("keybinds rebuilt (main page from slot %d)", mainStart)
end

local function KeyFor(spell)
    if not spell then return nil end
    if keysDirty then
        local ok, err = pcall(RebuildKeys)
        if not ok then Log("ERROR", "keybinds: %s", tostring(err)) end
    end
    return keyCache[spell]
end

-- UI -------------------------------------------------------------------------

local function Print(...) print("|cffc79c6eWarrior Rotation Helper:|r", ...) end

local frame = CreateFrame("Frame", "WarriorRotationHelperFrame", UIParent)
frame:SetSize(52, 52)
frame:SetMovable(true)
frame:SetClampedToScreen(true)
frame:SetFrameStrata("HIGH")
frame:RegisterForDrag("LeftButton")
frame:SetScript("OnDragStart", function(self)
    if db.locked then return end
    self:StartMoving()
    Log("INFO", "icon drag started")
end)
frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local p, _, rp, x, y = self:GetPoint()
    db.point = { p, rp, x, y }
    Log("INFO", "icon moved to %s %s %.0f %.0f", tostring(p), tostring(rp), x or 0, y or 0)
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

-- Keybind of the suggested spell, top-right of the icon like on an action button.
local hotkey = frame:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
hotkey:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -2, -3)
hotkey:SetFont(STANDARD_TEXT_FONT, 16, "OUTLINE")
hotkey:SetTextColor(1, 1, 1)

-- "Then" icon: the spell that comes right after (Battle Stance -> Overpower
-- -> Rend -> Berserker Stance), small, to the right of the main icon.
local thenFrame = CreateFrame("Frame", nil, frame)
thenFrame:SetSize(30, 30)
thenFrame:SetPoint("LEFT", frame, "RIGHT", 16, 0)
local thenIcon = thenFrame:CreateTexture(nil, "ARTWORK")
thenIcon:SetAllPoints()
thenIcon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
local thenBorder = thenFrame:CreateTexture(nil, "BACKGROUND")
thenBorder:SetPoint("TOPLEFT", -1, 1)
thenBorder:SetPoint("BOTTOMRIGHT", 1, -1)
thenBorder:SetColorTexture(0, 0, 0, 1)
local thenArrow = thenFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
thenArrow:SetPoint("RIGHT", thenFrame, "LEFT", -2, 0)
thenArrow:SetText(">")
local thenHotkey = thenFrame:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
thenHotkey:SetPoint("TOPRIGHT", thenFrame, "TOPRIGHT", -1, -2)
thenHotkey:SetFont(STANDARD_TEXT_FONT, 11, "OUTLINE")
thenHotkey:SetTextColor(1, 1, 1)
thenFrame:Hide()

-- Rage dump icon: Heroic Strike (Cleave in cleave mode), small, to the left of
-- the main icon. It goes on your next swing without a global cooldown, so it is
-- pressed alongside the main suggestion. Rage is hidden in combat, so the addon
-- never learns whether you have enough: it hands the game a curve (0 below the
-- threshold, 1 from it on) and uses the hidden result as the icon's opacity.
hs.frame = CreateFrame("Frame", "WarriorRotationHelperRageDump", frame)
hs.frame:SetSize(34, 34)
hs.frame:SetPoint("RIGHT", frame, "LEFT", -10, 0)
hs.icon = hs.frame:CreateTexture(nil, "ARTWORK")
hs.icon:SetAllPoints()
hs.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
hs.border = hs.frame:CreateTexture(nil, "BACKGROUND")
hs.border:SetPoint("TOPLEFT", -1, 1)
hs.border:SetPoint("BOTTOMRIGHT", 1, -1)
hs.border:SetColorTexture(0, 0, 0, 1)
hs.hotkey = hs.frame:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
hs.hotkey:SetPoint("TOPRIGHT", hs.frame, "TOPRIGHT", -1, -2)
hs.hotkey:SetFont(STANDARD_TEXT_FONT, 12, "OUTLINE")
hs.hotkey:SetTextColor(1, 1, 1)
hs.frame:Hide()

hs.works = UnitPowerPercent ~= nil and C_CurveUtil ~= nil and C_CurveUtil.CreateCurve ~= nil
    and Enum ~= nil and Enum.LuaCurveType ~= nil

-- 1 with at least n rage, else 0. The number may be secret: only pass it on.
function hs.Opacity(n)
    local max = Safe(UnitPowerMax, "player", Enum.PowerType.Rage)
    if not max or max <= 0 then max = 100 end
    local at = math.min(1, math.max(0.001, n / max))
    if not hs.curves[at] then
        local curve = C_CurveUtil.CreateCurve()
        curve:SetType(Enum.LuaCurveType.Step)
        curve:AddPoint(0, 0)
        curve:AddPoint(at, 1)
        hs.curves[at] = curve
    end
    return UnitPowerPercent("player", Enum.PowerType.Rage, false, hs.curves[at])
end

-- The spell to dump rage with and its threshold, or nil when there is none to
-- show: no target, under 20% (Execute wants the rage) or one already queued.
function hs.Pick()
    if not db.hsIcon or not UnitAffectingCombat("player") or not HasHostileTarget() then return nil end
    if IsExecutePhase() or HeroicStrikeQueued() or CleaveQueued() then return nil end
    if CleaveMode() and Known(S.Cleave) then return S.Cleave, 75 end
    if not Known(S.HeroicStrike) then return nil end
    return S.HeroicStrike, specMode == "arms" and db.armsHsRage or db.hsRage
end

function hs.Update()
    if not hs.works then hs.frame:Hide(); return end
    local spell, rage = hs.Pick()
    if not spell then hs.frame:Hide(); return end
    hs.icon:SetTexture(Texture(spell))
    hs.hotkey:SetText(KeyFor(spell) or "")
    hs.frame:SetAlpha(hs.Opacity(rage))
    hs.frame:Show()
end

-- Hamstring over the greyed "waiting" icon. The threshold can be any number, so the
-- game can't be asked whether you have that much; like the Heroic Strike icon,
-- the game sets the opacity: Hamstring from the threshold on, else see-through.
local ham = CreateFrame("Frame", "WarriorRotationHelperHamstring", frame)
ham:SetAllPoints(frame)
ham.icon = ham:CreateTexture(nil, "ARTWORK")
ham.icon:SetAllPoints()
ham.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
ham.hotkey = ham:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
ham.hotkey:SetPoint("TOPRIGHT", ham, "TOPRIGHT", -2, -3)
ham.hotkey:SetFont(STANDARD_TEXT_FONT, 16, "OUTLINE")
ham.hotkey:SetTextColor(1, 1, 1)
ham.label = ham:CreateFontString(nil, "OVERLAY", "GameFontNormal")
ham.label:SetPoint("TOP", ham, "BOTTOM", 0, -4)
ham:Hide()

-- `free`: the main icon has nothing to press.
function ham.Update(free)
    if not (free and hs.works and HamstringFits()) or RageAtLeast(HamstringRage()) == false then
        ham:Hide()
        return
    end
    ham.icon:SetTexture(Texture(S.Hamstring))
    ham.hotkey:SetText(KeyFor(S.Hamstring) or "")
    ham.label:SetText(specMode ~= "arms" and S.Hamstring or "")
    ham:SetAlpha(hs.Opacity(HamstringRage()))
    ham:Show()
end

-- Overpower alert: big countdown above the icon and a pulsing orange border
-- for as long as the Overpower window is open.
local opBanner = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
opBanner:SetPoint("BOTTOM", frame, "TOP", 0, 6)
opBanner:SetTextColor(1, 0.5, 0)
opBanner:Hide()

-- Cleave mode (/wrh cleave, Arms): a small "CLEAVE" badge along the bottom of
-- the icon and a teal border while Overpower isn't pulsing.
local CLEAVE_COLOR = { 0.2, 0.85, 0.85 }
local cleaveBadge = frame:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
cleaveBadge:SetPoint("BOTTOM", frame, "BOTTOM", 0, 2)
cleaveBadge:SetFont(STANDARD_TEXT_FONT, 10, "OUTLINE")
cleaveBadge:SetTextColor(CLEAVE_COLOR[1], CLEAVE_COLOR[2], CLEAVE_COLOR[3])
cleaveBadge:SetText("CLEAVE")
cleaveBadge:Hide()

-- Move mode (unlocked): green box, drag to move, mouse wheel to resize,
-- right-click to lock. Shown whatever the spec/combat state so it can be placed.
local moveBox = frame:CreateTexture(nil, "OVERLAY")
moveBox:SetPoint("TOPLEFT", -4, 4)
moveBox:SetPoint("BOTTOMRIGHT", 4, -4)
moveBox:SetColorTexture(0.1, 0.9, 0.1, 0.35)
moveBox:Hide()

local function ApplyLayout()
    frame:ClearAllPoints()
    local pt = db.point
    if pt then frame:SetPoint(pt[1], UIParent, pt[2], pt[3], pt[4])
    else frame:SetPoint("CENTER", UIParent, "CENTER", 0, -160) end
    frame:SetScale(db.scale or 1)
    frame:EnableMouse(not db.locked)
    frame:EnableMouseWheel(not db.locked)
    moveBox:SetShown(not db.locked)
end

local function LockIcon(lock)
    db.locked = lock
    ApplyLayout()
    Log("INFO", "icon %s", lock and "locked" or "move mode")
    if lock then
        Print("icon locked")
    else
        Print("move mode - drag the green icon, mouse wheel to resize, right-click it when done")
    end
end

local function ResetIconPosition()
    db.point, db.scale = nil, 1
    ApplyLayout()
    Print("icon position and size reset")
end

frame:SetScript("OnMouseUp", function(_, button)
    if button == "RightButton" and not db.locked then LockIcon(true) end
end)
frame:SetScript("OnMouseWheel", function(_, delta)
    if db.locked then return end
    db.scale = math.min(3, math.max(0.5, (db.scale or 1) + delta * 0.1))
    frame:SetScale(db.scale)
end)

local function ShowMoveMode()
    icon:SetTexture(Texture(specMode == "arms" and S.MortalStrike or S.Bloodthirst))
    icon:SetDesaturated(false)
    icon:SetVertexColor(1, 1, 1)
    border:SetColorTexture(0, 0, 0, 1)
    thenFrame:Hide()
    ham:Hide()
    if hs.works and db.hsIcon then
        hs.icon:SetTexture(Texture(S.HeroicStrike))
        hs.hotkey:SetText("")
        hs.frame:SetAlpha(1)
    end
    hs.frame:SetShown(hs.works and db.hsIcon)
    opBanner:Hide()
    cleaveBadge:Hide()
    label:SetText("")
    reason:SetText("")
    hotkey:SetText("")
    frame:Show()
end

-- Spec check ---------------------------------------------------------------------
-- This client has no talent-tab API, and a class has one "spec" with two
-- talent groups (dual spec). So: Fury = you know Bloodthirst; Prot = you know
-- Shield Slam. Each talent group can be forced on/off with /wrh spec.

local specOK, specText = false, "not checked yet"

local function SpecGroup()
    local SI = C_SpecializationInfo
    return Safe(SI and SI.GetActiveSpecGroup) or Safe(GetActiveSpecGroup)
        or Safe(GetActiveTalentGroup) or 1
end

local function CheckSpec()
    local wasOK, wasText = specOK, specText
    local _, class = UnitClass("player")
    local group = SpecGroup()
    local override = db.specGroups[group]
    if class ~= "WARRIOR" then
        specOK, specText = false, "not a warrior"
    elseif override == "on" then
        specOK, specText = true, "forced on (spec group " .. group .. ")"
    elseif override == "off" then
        specOK, specText = false, "forced off (spec group " .. group .. ")"
    elseif Known(S.ShieldSlam) then
        specOK, specText = false, "Prot (spec group " .. group .. ")"
    elseif Known(S.MortalStrike) then
        specOK, specText = true, "Arms (spec group " .. group .. ")"
    elseif Known(S.Bloodthirst) then
        specOK, specText = true, "Fury (spec group " .. group .. ")"
    else
        specOK, specText = false, "no Bloodthirst or Mortal Strike (spec group " .. group .. ")"
    end
    -- Which priority list to use (a forced-on group picks by spells too).
    specMode = (Known(S.MortalStrike) and not Known(S.Bloodthirst)) and "arms" or "fury"
    if specMode == "arms" and override == "on" then specText = specText .. ", Arms" end
    if specText ~= wasText then
        Log("INFO", "spec check: %s", specText)
        if wasOK ~= specOK and db.enabled and wasText ~= "not checked yet" then
            Print(specOK and "active -" or "paused -", specText)
        end
    end
end

-- Update loop ----------------------------------------------------------------------

local elapsedSince = 0
local lastShown
local function Update()
    if not db.locked then ShowMoveMode(); return end
    if not db.enabled or not specOK then frame:Hide(); return end

    local inCombat = UnitAffectingCombat("player")
    if not inCombat and not db.showOOC then frame:Hide(); return end

    TrackOverpowerUsable()
    CheckRendDodge()
    local ok, spell, why, thenSpell, held = pcall(NextAction)
    if not ok then
        Log("ERROR", "rotation: %s", tostring(spell))
        spell, why, thenSpell, held = nil, nil, nil, nil
    end

    -- Nothing to press right now: show what you're waiting on, greyed out.
    local waiting = held == true
    if not spell and HasHostileTarget() then
        local ok2, wSpell, wWhy = pcall(NextWaiting)
        if not ok2 then
            Log("ERROR", "waiting: %s", tostring(wSpell))
        elseif wSpell then
            spell, why, waiting = wSpell, wWhy, true
        end
    end

    if spell then
        icon:SetTexture(Texture(spell))
        icon:SetDesaturated(waiting)
        icon:SetVertexColor(waiting and 0.6 or 1, waiting and 0.6 or 1, waiting and 0.6 or 1)
        -- Waiting: just the grey icon, no text. Ready: full colour with the
        -- name (Fury only; Arms shows the icon and keybind alone).
        local words = not waiting and specMode ~= "arms"
        label:SetText(words and spell or "")
        label:SetTextColor(1, 0.82, 0)
        reason:SetText(words and (why or "") or "")
        hotkey:SetText(KeyFor(spell) or "")
        hotkey:SetAlpha(waiting and 0.6 or 1)
        frame:Show()

        local hsOK, hsErr = pcall(hs.Update)
        if not hsOK then
            hs.works = false   -- back to the main icon, which needs readable rage
            hs.frame:Hide()
            Log("ERROR", "Heroic Strike icon: %s", tostring(hsErr))
        end
        -- Not while Overpower is only being held back: that one comes next.
        hsOK, hsErr = pcall(ham.Update, waiting and not held)
        if not hsOK then
            ham:Hide()
            Log("ERROR", "Hamstring overlay: %s", tostring(hsErr))
        end

        if thenSpell and not waiting then
            thenIcon:SetTexture(Texture(thenSpell))
            thenHotkey:SetText(KeyFor(thenSpell) or "")
            thenFrame:Show()
        else
            thenFrame:Hide()
        end

        -- Overpower alert while the window is open (whatever the main icon says).
        local cleaveOn = CleaveMode()
        cleaveBadge:SetShown(cleaveOn)
        local opLeft = OverpowerWindowLeft()
        if opLeft > 0 and Known(S.Overpower) then
            opBanner:SetText(string.format("OVERPOWER %.1f", opLeft))
            opBanner:Show()
            local pulse = 0.55 + 0.45 * math.abs(math.sin(GetTime() * 5))
            border:SetColorTexture(1, 0.5, 0, pulse)
        else
            opBanner:Hide()
            if cleaveOn then
                border:SetColorTexture(CLEAVE_COLOR[1], CLEAVE_COLOR[2], CLEAVE_COLOR[3], 1)
            else
                border:SetColorTexture(0, 0, 0, 1)
            end
        end
    else
        frame:Hide()
    end
    local key = tostring(spell) .. (waiting and " (waiting)" or "")
        .. (thenSpell and (" then " .. thenSpell) or "")
    if key ~= lastShown then
        Dbg("-> %s %s (rage %s, target %s%%, stance %d)", key, why or "",
            tostring(Rage() or "hidden"), tostring(TargetHealthPct() or "hidden"), Stance())
    end
    lastShown = key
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

-- Minimap button ------------------------------------------------------------------
-- Left-click: rotation icon on/off. Shift+left-click: move mode / lock.
-- Right-click: open the log. Drag: move it around the minimap.

local mmButton
local function CreateMinimapButton()
    mmButton = ns.MinimapButton.Create({
        name = "WarriorRotationHelperMinimapButton",
        icon = "Interface\\AddOns\\WarriorRotationHelper\\WarriorRotationHelper", crop = false,
        db = db.minimap, angleKey = "angle", hideKey = "hide", angle = 200,
        onClick = function(mouse)
            if mouse == "RightButton" then
                ns.Log.Show()
            elseif IsShiftKeyDown() then
                LockIcon(not db.locked)
            else
                db.enabled = not db.enabled
                Print("rotation icon", db.enabled and "on" or "off")
            end
            mmButton.RefreshTooltip()
        end,
        tooltip = function(tip)
            tip:AddLine("Warrior Rotation Helper")
            tip:AddLine("Rotation icon: " .. (db.enabled and "|cff00ff00on|r" or "|cffff5555off|r"), 1, 1, 1)
            tip:AddLine("Spec: " .. specText, 1, 1, 1)
            tip:AddLine("Cleave mode (/wrh cleave): " .. (db.cleave and "|cff33d9d9always on|r" or "with Sweeping Strikes"), 1, 1, 1)
            tip:AddLine(" ")
            tip:AddLine("Left-click: turn on/off", 0.8, 0.8, 0.8)
            tip:AddLine("Shift+left-click: " .. (db.locked and "move the icon" or "lock the icon"), 0.8, 0.8, 0.8)
            tip:AddLine("Right-click: open log", 0.8, 0.8, 0.8)
            tip:AddLine("Drag: move this button", 0.8, 0.8, 0.8)
        end,
    })
end

-- Probe ---------------------------------------------------------------------------
-- Logs which values the game lets the addon read right now. Run it in combat
-- (type /wrh probe while fighting) to see what this client hides.

local function Describe(v)
    if IsSecret(v) then return "SECRET" end
    return tostring(v)
end

local probedThisSession = false

local function Probe(quiet)
    local lines = {}
    local function add(name, fn)
        local ok, v = pcall(fn)
        lines[#lines + 1] = name .. "=" .. (ok and Describe(v) or ("error: " .. tostring(v)))
    end
    add("combat", function() return UnitAffectingCombat("player") end)
    add("rage", function() return UnitPower("player", 1) end)
    add("stance", function() return GetShapeshiftForm() end)
    add("targetHP", function() return UnitHealth("target") end)
    add("targetHPmax", function() return UnitHealthMax("target") end)
    -- The spec's main spells: every value that decides whether one is suggested.
    for _, name in ipairs(specMode == "arms" and { S.MortalStrike, S.Slam, S.SpearingStrike }
        or { S.Bloodthirst, S.Whirlwind }) do
        add(name, function()
            local info = SpellInfo(name)
            local ref = SpellRef(name)
            local cd = C_Spell.GetSpellCooldown(ref) or {}
            local usable, noRage = C_Spell.IsSpellUsable(ref)
            return string.format("{id=%s ref=%s known=%s cost=%s start=%s active=%s gcd=%s usable=%s noRage=%s ready=%s}",
                Describe(info and info.spellID), Describe(ref), tostring(Known(name)), tostring(RageCost(name)),
                Describe(cd.startTime), Describe(cd.isActive), Describe(cd.isOnGCD),
                Describe(usable), Describe(noRage), tostring(Ready(name)))
        end)
    end
    add("hsIcon", function()
        if not hs.works then return "not supported" end
        local spell, rage = hs.Pick()
        return string.format("{%s at %s opacity=%s}", tostring(spell), tostring(rage), Describe(hs.Opacity(rage or 80)))
    end)
    add("hamstring", function()
        local a, b = S.Bloodthirst, S.Whirlwind
        if specMode == "arms" then a, b = S.MortalStrike, S.Slam end
        return string.format("{fits=%s %s=%.1fs %s=%.1fs}", tostring((HamstringFits())), a, ReadyIn(a), b, ReadyIn(b))
    end)
    add("OP.usable", function() return C_Spell.IsSpellUsable(S.Overpower) end)
    add("Exec.usable", function() return C_Spell.IsSpellUsable(S.Execute) end)
    add("Exec.noRage", function() return select(2, C_Spell.IsSpellUsable(S.Execute)) end)
    add("rendAura", function()
        local a = C_UnitAuras.GetAuraDataBySpellName("target", S.Rend, "HARMFUL|PLAYER")
        return a and a.expirationTime or "none"
    end)
    add("shout", function() return FindAura("player", S.BattleShout, "HELPFUL") ~= nil end)
    add("shout.exp", function()
        local a = C_UnitAuras.GetAuraDataBySpellName("player", S.BattleShout, "HELPFUL")
        return a and a.expirationTime
    end)
    add("targetGUID", function()
        local guid = UnitGUID("target")
        return IsSecret(guid) and guid or (guid and "readable" or "none")
    end)
    add("targetPlate", function() return TargetPlateKey() or "not found" end)
    add("targetType", function() return UnitCreatureType("target") end)
    add("sunder.stacks", function()
        local a = C_UnitAuras.GetAuraDataBySpellName("target", S.Sunder, "HARMFUL")
        return a and a.applications
    end)
    local text = table.concat(lines, ", ")
    Log("INFO", "probe: %s", text)
    if not quiet then Print("probe logged:", text) end
end

-- Events -----------------------------------------------------------------------

local ev = CreateFrame("Frame")
-- Events differ between client versions, and registering one the client
-- doesn't have is an error that would stop the whole file loading. So every
-- registration goes through here, and a missing event is only logged.
local function SafeRegister(event, unit)
    local ok
    if unit then ok = pcall(ev.RegisterUnitEvent, ev, event, unit)
    else ok = pcall(ev.RegisterEvent, ev, event) end
    if not ok then Log("INFO", "event %s not available on this client", event) end
    return ok
end
SafeRegister("PLAYER_LOGIN")
SafeRegister("PLAYER_TARGET_CHANGED")
SafeRegister("NAME_PLATE_UNIT_ADDED")
SafeRegister("NAME_PLATE_UNIT_REMOVED")
SafeRegister("PLAYER_REGEN_DISABLED")
SafeRegister("PLAYER_REGEN_ENABLED")
SafeRegister("UNIT_COMBAT", "target")
SafeRegister("UNIT_SPELLCAST_SUCCEEDED", "player")
SafeRegister("UNIT_SPELLCAST_START", "player")   -- Slam's global cooldown starts with its cast
SafeRegister("UNIT_SPELLCAST_STOP", "player")
-- Talent/spec/spellbook changes all trigger a spec re-check.
local SPEC_EVENTS = { PLAYER_TALENT_UPDATE = true, ACTIVE_TALENT_GROUP_CHANGED = true,
                      SPELLS_CHANGED = true, TRAIT_CONFIG_UPDATED = true,
                      PLAYER_SPECIALIZATION_CHANGED = true,
                      LEARNED_SPELL_IN_SKILL_LINE = true }
for e in pairs(SPEC_EVENTS) do SafeRegister(e) end
-- Bar, binding, macro and stance changes: rebuild the keybind lookup.
local KEY_EVENTS = { ACTIONBAR_SLOT_CHANGED = true, UPDATE_BINDINGS = true,
                     UPDATE_BONUS_ACTIONBAR = true, ACTIONBAR_PAGE_CHANGED = true,
                     UPDATE_SHAPESHIFT_FORM = true, UPDATE_MACROS = true }
for e in pairs(KEY_EVENTS) do SafeRegister(e) end
SafeRegister("PLAYER_SWING")   -- each auto-attack, for Sweeping Strikes charges

local specTimer
local function QueueSpecCheck()
    -- Talent events come in bursts; check once they settle.
    if specTimer then specTimer:Cancel() end
    specTimer = C_Timer.NewTimer(0.5, function()
        specTimer = nil
        wipe(infoCache)
        ForgetCDMBars()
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
        -- Sunder Armor suggestions are off by default (1.5.3); switch an
        -- older saved "on" off once. /wrh sunder turns them back on.
        if not db.sunderDefaultOff then db.sunder = false; db.sunderDefaultOff = true end
        if db.sunder == nil then db.sunder = false end
        if db.showOOC == nil then db.showOOC = false end
        if db.glow == nil then db.glow = (class == "WARRIOR") end
        db.hsRage = db.hsRage or 60
        if db.hsIcon == nil then db.hsIcon = true end   -- small Heroic Strike icon, /wrh hs on|off
        -- Arms Heroic Strike threshold is 80 (1.8); move an older saved value
        -- up once. /wrh hs <n> (while Arms) changes it.
        if not db.armsHsDefault80 then db.armsHsRage = 80; db.armsHsDefault80 = true end
        db.armsHsRage = db.armsHsRage or 80
        if db.cleave == nil then db.cleave = false end   -- Arms cleave mode, /wrh cleave
        -- Arms: Thunder Clap / Demo Shout are off by default (1.6.1, watched on the CDM);
        -- switch a saved "on" off once. /wrh debuffs turns them back on.
        if not db.armsDebuffsDefaultOff then db.armsDebuffs = false; db.armsDebuffsDefaultOff = true end
        if db.rendWeave == nil then db.rendWeave = true end
        db.opDelay = db.opDelay or 3                -- hold Overpower this long once usable in Battle Stance
        db.hamstring = db.hamstring or "always"     -- "always", "wf" (Windfury only) or "off"
        db.hamstringRage = db.hamstringRage or 30   -- keep this much for Bloodthirst/Whirlwind
        -- Arms Hamstring from 30 rage (1.14); moves the old default of 45 once.
        if not db.armsHamDefault30 then
            if db.armsHamstringRage == 45 then db.armsHamstringRage = nil end
            db.armsHamDefault30 = true
        end
        db.armsHamstringRage = db.armsHamstringRage or 30
        db.scale = db.scale or 1
        db.minimap = db.minimap or { angle = 200, hide = false }
        db.specGroups = db.specGroups or {}
        db.protLimit = nil   -- talent points aren't readable on this client
        -- Move mode never carries over: every session starts locked. A first
        -- install starts in move mode so the icon can be placed once.
        db.locked = db.placedOnce and true or false
        db.placedOnce = true
        ns.Log.snapshot = function() Probe(true) end
        ns.Log.Attach(db, "/wrh")
        Log("INFO", "login: %s, rotation icon %s", class or "?", db.enabled and "on" or "off")
        ApplyLayout()
        local ok, err = pcall(CreateMinimapButton)
        if not ok then Log("ERROR", "minimap button: %s", tostring(err)) end
        QueueSpecCheck()
    elseif event == "PLAYER_REGEN_DISABLED" then
        -- Entering combat: leave move mode so the rotation shows.
        if not db.locked then LockIcon(true) end
        -- Once per session, record what the game hides in combat (to the log only).
        if not probedThisSession then
            probedThisSession = true
            C_Timer.After(3, function()
                if UnitAffectingCombat("player") then
                    local ok, err = pcall(Probe, true)
                    if not ok then Log("ERROR", "probe: %s", tostring(err)) end
                else
                    probedThisSession = false   -- fight already over; try next one
                end
            end)
        end
    elseif event == "PLAYER_REGEN_ENABLED" then
        -- Leaving combat: drop per-target debuff timers and Sweeping Strikes charges.
        ClearCombatTracking()
    elseif KEY_EVENTS[event] then
        keysDirty = true
    elseif SPEC_EVENTS[event] then
        keysDirty = true
        QueueSpecCheck()
    elseif event == "PLAYER_TARGET_CHANGED" then
        dodgeAt = 0
        rendWatch.castAt = nil   -- a dodge seen from here on is another mob's
        NoteTargetChanged()
        NoteTargetType()   -- cache Dragonkin / Giant while it's readable
    elseif event == "NAME_PLATE_UNIT_ADDED" or event == "NAME_PLATE_UNIT_REMOVED" then
        NotePlateChange(unit, event == "NAME_PLATE_UNIT_REMOVED")
    elseif event == "UNIT_COMBAT" then
        -- arg1 = action ("DODGE", "WOUND", ...). The attacker isn't given, so a
        -- dodge counts as yours when solo or right after one of your casts.
        if Clean(arg1) ~= "DODGE" then return end
        rendWatch.dodgeAt = GetTime()
        local grouped = IsInGroup() or IsInRaid()
        if grouped and GetTime() - lastCast > CAST_WINDOW then
            Dbg("dodge ignored (grouped, no recent cast)")
            return
        end
        dodgeAt = GetTime()
        Dbg("dodge -> Overpower window")
    elseif event == "PLAYER_SWING" then
        NoteAutoAttack()
    elseif event == "UNIT_SPELLCAST_START" then
        local spellID = Clean(arg2)
        if spellID and SpellNameOf(spellID) == S.Slam then slamStart = GetTime(); gcdStart = slamStart; slamCast = true end
    elseif event == "UNIT_SPELLCAST_STOP" then
        slamCast = false   -- finished or interrupted
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        -- UNIT_SPELLCAST_SUCCEEDED: unit, castGUID, spellID -> spellID is arg2.
        local spellID = Clean(arg2)
        local name = spellID and SpellNameOf(spellID)
        if name then NoteCastTime(name) end
        if name == S.Slam then slamCast = false end
        -- Only attacks make a following dodge "yours" (not shouts, stances...).
        if name and ATTACKS[name] then
            lastCast = GetTime()
            -- A melee attack uses a Sweeping Strikes charge (Thunder Clap isn't a swing).
            if name == S.HeroicStrike or name == S.Cleave then NoteNextSwingCast()
            elseif name ~= S.ThunderClap then NoteMeleeCastForSweeping() end
        end
        if name == S.SweepingStrikes then NoteSweepingCast() end
        if name == S.Overpower then dodgeAt = 0; opUsableSince = 0 end
        if name == S.Sunder then NoteSunderCast() end
        if name == S.BattleShout then
            shoutExpires = GetTime() + SHOUT_DURATION
            C_Timer.After(0.2, NoteShoutAura)   -- use the real duration if readable
        end
        if name and DEBUFF_DURATION[name] then NoteDebuffCast(name) end
        if name == S.Rend then NoteRendCast() end
    end
end

ev:SetScript("OnEvent", function(_, event, ...)
    local ok, err = pcall(OnEvent, event, ...)
    if not ok then Log("ERROR", "event %s: %s", event, tostring(err)) end
end)

-- Slash command -------------------------------------------------------------------

SLASH_WARRIORROTATIONHELPER1 = "/wrh"
SlashCmdList.WARRIORROTATIONHELPER = function(msg)
    if not db then print("Warrior Rotation Helper hasn't finished loading.") return end
    local cmd, arg = (msg or ""):lower():match("^(%S*)%s*(.-)$")
    if cmd == "move" or cmd == "unlock" then
        LockIcon(false)
    elseif cmd == "lock" then
        LockIcon(not db.locked)
    elseif cmd == "reset" then
        ResetIconPosition()
    elseif cmd == "toggle" then
        db.enabled = not db.enabled
        Print("rotation icon", db.enabled and "on" or "off")
    elseif cmd == "spec" then
        local group = SpecGroup()
        local cur = db.specGroups[group]
        local nextMode = (cur == nil and "on") or (cur == "on" and "off") or nil
        db.specGroups[group] = nextMode
        Print("spec group " .. group .. ":", nextMode and ("always " .. nextMode)
            or "auto (Bloodthirst / Mortal Strike = on, Shield Slam = off)")
        QueueSpecCheck()
    elseif cmd == "sunder" then
        db.sunder = not db.sunder
        Print("Sunder Armor suggestions", db.sunder and "on" or "off")
    elseif cmd == "opdelay" and tonumber(arg) then
        db.opDelay = math.max(0, tonumber(arg))
        Print("Overpower held for", db.opDelay, "seconds once usable in Battle Stance")
    elseif cmd == "rend" then
        db.rendWeave = not db.rendWeave
        Print("Rend weave", db.rendWeave and "on" or "off")
    elseif cmd == "hamstring" then
        if arg == "always" or arg == "wf" or arg == "off" then
            db.hamstring = arg
        elseif tonumber(arg) then
            db[specMode == "arms" and "armsHamstringRage" or "hamstringRage"] = tonumber(arg)
        end
        Print("Hamstring weave:", db.hamstring == "always" and "always" or db.hamstring == "wf"
            and "only with Windfury Totem" or "off", "| min rage", HamstringRage(), specMode == "arms" and "(Arms)" or "(Fury)")
    elseif cmd == "hs" and (arg == "on" or arg == "off") then
        db.hsIcon = arg == "on"
        Print("Heroic Strike icon", arg)
    elseif cmd == "hs" and tonumber(arg) then
        if specMode == "arms" then
            db.armsHsRage = tonumber(arg)
            Print("Arms: Heroic Strike at", db.armsHsRage, "rage")
        else
            db.hsRage = tonumber(arg)
            Print("Fury: Heroic Strike at", db.hsRage, "rage")
        end
    elseif cmd == "cleave" then
        db.cleave = not db.cleave
        Print("cleave mode:", db.cleave and "|cff33d9d9always on|r (also suggests Sweeping Strikes)"
            or "only while Sweeping Strikes is up")
    elseif cmd == "debuffs" then
        db.armsDebuffs = not db.armsDebuffs
        Print("Arms: Thunder Clap / Demoralizing Shout", db.armsDebuffs and "on" or "off")
    elseif cmd == "scale" and tonumber(arg) then
        db.scale = tonumber(arg)
        ApplyLayout()
        Print("scale", db.scale)
    elseif cmd == "ooc" then
        db.showOOC = not db.showOOC
        Print("show out of combat", db.showOOC and "on" or "off")
    elseif cmd == "minimap" then
        Print("minimap button", mmButton.ToggleHidden() and "shown" or "hidden")
    elseif cmd == "glow" then
        if arg == "test" then
            ForgetCDMBars()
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
    elseif cmd == "probe" then
        Probe()
    elseif cmd == "log" then
        ns.Log.Command(arg)
    elseif cmd == "debug" then
        debug = not debug
        Print("debug", debug and "on" or "off", "| spec:", specText)
        if debug then
            for _, name in pairs(S) do
                local found = Known(name)
                local key = found and KeyFor(name)
                print("  ", name, found and "|cff00ff00known|r" or "|cffff5555not found|r",
                    found and ("key: " .. (key or "not on a bound bar slot")) or "")
                Log("INFO", "spell %s: %s, key %s", name, found and "known" or "not found", tostring(key))
            end
        end
    else
        Print("commands:")
        print("  /wrh toggle     rotation icon on/off:", db.enabled and "on" or "off")
        print("  /wrh move       move the icon (drag, wheel = size, right-click = done)")
        print("  /wrh reset      put the icon back in the default spot and size")
        print("  /wrh spec       this spec group: auto / always on / always off -", specText)
        print("  /wrh glow       CDM Overpower glow:", db.glow and "on" or "off", "(/wrh glow test)")
        print("  /wrh sunder     Sunder suggestions:", db.sunder and "on" or "off")
        print("  /wrh rend       Rend weave:", db.rendWeave and "on" or "off")
        print("  /wrh opdelay <n>  hold Overpower once usable in Battle Stance:", db.opDelay, "s (0 = off)")
        print("  /wrh hamstring always|wf|off|<rage>  Hamstring weave:", db.hamstring, "min rage", HamstringRage())
        print("  /wrh hs <n>     Heroic Strike rage threshold (this spec):",
            specMode == "arms" and db.armsHsRage or db.hsRage, "| icon:", db.hsIcon and "on" or "off", "(/wrh hs on|off)")
        print("  /wrh cleave     Arms cleave mode:", db.cleave and "always on" or "with Sweeping Strikes")
        print("  /wrh debuffs    Arms: Thunder Clap / Demoralizing Shout:", db.armsDebuffs and "on" or "off")
        print("  /wrh ooc        show out of combat:", db.showOOC and "on" or "off")
        print("  /wrh minimap    show/hide the minimap button")
        print("  /wrh probe      log which values the game lets the addon read (use in combat)")
        print("  /wrh log        open the log (log verbose / log chat / log clear)")
        print("  /wrh debug      list which spells were found, print decisions to chat")
    end
end
