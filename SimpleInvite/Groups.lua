-- Raid side of the group optimizer: who is in the raid, which spec they
-- play, and moving them. Talents are read by inspecting, out of combat,
-- one player at a time.
local _, ns = ...
local CreateFrame = ns.Log.CreateFrame   -- scripts on our frames log their errors
local C_Timer = ns.Log.Timer
local Opt = ns.Opt
local Groups = { status = "", locked = {} }
ns.Groups = Groups

local INSPECT_SPACING, INSPECT_TIMEOUT, INSPECT_RETRY = 1.5, 5, 45
local SPEC_KEEP = 12 * 3600
local db

local function Secret(v) return issecretvalue ~= nil and issecretvalue(v) == true end
local function Number(v) return not Secret(v) and type(v) == "number" and v or nil end
local function Changed() if ns.RefreshGroups then ns.RefreshGroups() end end

function Groups.SetStatus(text)
    Groups.status = text or ""
    Changed()
end

---------------------------------------------------------------------------
-- Specs
---------------------------------------------------------------------------
-- The talent tree with the most points. Forever shows a class's three trees
-- side by side in one trait tree, so a talent's x position tells its tree.
local function MainTree(configID)
    if not configID or not C_Traits then return nil end
    local ok, info = pcall(C_Traits.GetConfigInfo, configID)
    if not ok or type(info) ~= "table" or type(info.treeIDs) ~= "table" then return nil end
    local points = { 0, 0, 0 }
    for _, treeID in ipairs(info.treeIDs) do
        local okNodes, nodes = pcall(C_Traits.GetTreeNodes, treeID)
        for _, nodeID in ipairs(okNodes and type(nodes) == "table" and nodes or {}) do
            local okNode, node = pcall(C_Traits.GetNodeInfo, configID, nodeID)
            if okNode and type(node) == "table" then
                local x, ranks = Number(node.posX), Number(node.ranksPurchased)
                if x and ranks and ranks > 0 then
                    local tree = x < 4000 and 1 or x < 8000 and 2 or 3
                    points[tree] = points[tree] + ranks
                end
            end
        end
    end
    local best = 1
    for i = 2, 3 do if points[i] > points[best] then best = i end end
    -- All zero is what an inspect gives before the data has arrived.
    return points[best] > 0 and best or nil
end

local function ResolveSpec(p)
    local saved = db.specs[p.key]
    local tree = saved and saved.tree
    if p.isPlayer and C_ClassTalents and C_ClassTalents.GetActiveConfigID then
        local ok, id = pcall(C_ClassTalents.GetActiveConfigID)
        tree = (ok and MainTree(id)) or tree
    end
    p.known = tree ~= nil
    p.spec = tree or Opt.GuessSpec(p.class, p.role)
    -- Bears and cats share a tree: the tank role tells them apart.
    if p.class == "DRUID" and p.spec == 2 and p.role == "TANK" then p.spec = 4 end
    p.autoSpec = p.spec
    local chosen = db.overrides[p.key]
    if chosen and Opt.SPECS[p.class] and Opt.SPECS[p.class][chosen] then
        p.spec, p.known, p.manual = chosen, true, true
    end
end

-- Everyone in the raid, or nil and the reason.
function Groups.Roster()
    if Groups.test then
        for _, p in ipairs(Groups.test) do
            p.spec = p.testSpec or p.realSpec
            p.manual = p.testSpec ~= nil
        end
        return Groups.test
    end
    if not IsInRaid() then return nil, "Join or form a raid first. /si test shows an example raid." end
    local list = {}
    for i = 1, GetNumGroupMembers() do
        local unit = "raid" .. i
        local name, _, group, _, _, class, _, online, _, rosterRole = GetRaidRosterInfo(i)
        local guid, shown = UnitGUID(unit), UnitName(unit)
        if Secret(guid) or Secret(group) or Secret(class) or Secret(name) or Secret(shown) then
            return nil, "The game hides raid details right now. Try again out of combat."
        end
        if guid and group and class and Opt.SPECS[class] then
            local role = UnitGroupRolesAssigned(unit)
            if Secret(role) then role = "NONE" end
            if rosterRole == "MAINTANK" then role = "TANK" end
            local p = {
                index = i, key = guid, name = shown or name or "?", group = group, class = class, role = role,
                online = online and true or false, isPlayer = UnitIsUnit(unit, "player"),
                locked = Groups.locked[guid],
            }
            ResolveSpec(p)
            list[#list + 1] = p
        end
    end
    return list
end

---------------------------------------------------------------------------
-- Inspecting
---------------------------------------------------------------------------
local pending, lastInspect, lastAsked = nil, 0, nil
local tried = {}

local function CanLead() return UnitIsGroupLeader("player") or UnitIsGroupAssistant("player") end

-- Only while the window is open, or while auto-invite is filling your raid.
local function WantSpecs()
    if Groups.test or not IsInRaid() or InCombatLockdown() then return false end
    if InspectFrame and InspectFrame:IsShown() then return false end
    return (ns.GroupsShown and ns.GroupsShown()) or (ns.db.enabled and CanLead())
end

local function InspectTick()
    local now = GetTime()
    if pending and now - pending.at > INSPECT_TIMEOUT then pending = nil end
    if pending or now - lastInspect < INSPECT_SPACING or not WantSpecs() then return end
    for i = 1, GetNumGroupMembers() do
        local unit = "raid" .. i
        local guid = UnitGUID(unit)
        if guid and not Secret(guid) and not UnitIsUnit(unit, "player") and not db.specs[guid]
            and now - (tried[guid] or -INSPECT_RETRY) >= INSPECT_RETRY and CanInspect(unit) then
            tried[guid], lastInspect = now, now
            pending = { unit = unit, guid = guid, at = now }
            if not pcall(NotifyInspect, unit) then pending = nil end
            return
        end
    end
end

local function OnInspectReady(guid)
    if not pending or Secret(guid) or guid ~= pending.guid then return end
    local asked = pending
    pending = nil
    -- The client keeps one inspect: if someone else asked since, it is theirs.
    if lastAsked ~= asked.guid or (InspectFrame and InspectFrame:IsShown()) then return end
    if UnitGUID(asked.unit) == asked.guid then
        local consts = Constants and Constants.TraitConsts
        local tree = MainTree(consts and consts.INSPECT_TRAIT_CONFIG_ID)
        if tree then
            db.specs[asked.guid] = { tree = tree, at = GetServerTime() }
            Changed()
        end
    end
    if ClearInspectPlayer then pcall(ClearInspectPlayer) end
end

function Groups.Rescan()
    local players = Groups.Roster()
    for _, p in ipairs(players or {}) do db.specs[p.key] = nil end
    wipe(tried)
    Groups.ClearPlan("Reading talents again, about 2 s per player. Players far away are read once they come closer.")
end

---------------------------------------------------------------------------
-- Optimizing (spread over frames so the game does not freeze)
---------------------------------------------------------------------------
local worker = CreateFrame("Frame")
worker:Hide()

function Groups.ClearPlan(status)
    Groups.plan = nil
    worker:Hide()
    Groups.working = nil
    if Groups.applying then Groups.StopApply() end
    Groups.SetStatus(status)
end

local function Finish(groups, count)
    worker:Hide()
    Groups.working = nil
    local target, moves = {}, 0
    for gi = 1, Opt.GROUPS do
        for s = 1, Opt.SIZE do
            local p = groups[gi][s]
            if p then
                target[p.key] = gi
                if p.group ~= gi then moves = moves + 1 end
            end
        end
    end
    Groups.plan = { groups = groups, target = target, count = count }
    Groups.SetStatus(moves == 0 and "Your groups are already the best I can find."
        or moves .. " players change group (marked >). Nothing moves until you click Apply.")
end

function Groups.Optimize()
    local players, why = Groups.Roster()
    if not players then Groups.ClearPlan(why) return end
    Groups.ClearPlan("Working...")
    Groups.working = true
    local co = coroutine.create(function()
        return Opt.Solve(players, { tremor = db.tremor }, function() coroutine.yield() end)
    end)
    worker:SetScript("OnUpdate", function()
        local stop = debugprofilestop() + 8
        repeat
            local ok, groups = coroutine.resume(co)
            if not ok then
                Groups.ClearPlan("Error: " .. tostring(groups))
                return
            elseif coroutine.status(co) == "dead" then
                Finish(groups, #players)
                return
            end
        until debugprofilestop() > stop
    end)
    worker:Show()
    Changed()
end

---------------------------------------------------------------------------
-- Applying
---------------------------------------------------------------------------
local ticker, lastWrong, lastMoveAt, fails

function Groups.StopApply(status)
    if ticker then ticker:Cancel() ticker = nil end
    Groups.applying = nil
    if status then Groups.SetStatus(status) else Changed() end
end

local function ApplyStep()
    if InCombatLockdown() then
        return Groups.StopApply("Stopped: combat started. Click Apply again afterwards to finish.")
    end
    if not IsInRaid() or not CanLead() then
        return Groups.StopApply("You need to be raid leader or assistant to move players.")
    end
    local players, why = Groups.Roster()
    if not players then return Groups.StopApply(why) end
    local move, wrong = Opt.NextMove(players, Groups.plan.target)
    if wrong == 0 then return Groups.ClearPlan("Done: everyone is in their new group.") end
    if not move then return Groups.StopApply("Could not find a move. Click Optimize again.") end
    if lastWrong and wrong >= lastWrong then
        if GetTime() - lastMoveAt < 2 then return end   -- the last move has not shown up yet
        fails = fails + 1
        if fails >= 3 then
            return Groups.StopApply("The game is not moving players (" .. wrong .. " left). Click Apply to try again.")
        end
    else
        fails = 0
    end
    lastWrong, lastMoveAt = wrong, GetTime()
    if move.group then
        SetRaidSubgroup(move.a.index, move.group)
    else
        SwapRaidSubgroup(move.a.index, move.swap.index)
    end
    Groups.SetStatus("Moving players: " .. wrong .. " left...")
end

function Groups.Apply()
    if Groups.test then Groups.SetStatus("This is the example raid: there is nobody to move.") return end
    if not Groups.plan or Groups.applying then return end
    Groups.applying = true
    lastWrong, lastMoveAt, fails = nil, 0, 0
    ticker = C_Timer.NewTicker(0.3, ApplyStep)
    ApplyStep()   -- the first move runs from the click itself
end

---------------------------------------------------------------------------
-- Choices made in the window
---------------------------------------------------------------------------
-- The class's next spec after the one shown; coming round to the spec the
-- addon found itself goes back to automatic.
function Groups.CycleSpec(p)
    local auto = Groups.test and p.realSpec or p.autoSpec
    local nextSpec = p.spec % #Opt.SPECS[p.class] + 1
    if nextSpec == auto then nextSpec = nil end
    if Groups.test then p.testSpec = nextSpec else db.overrides[p.key] = nextSpec end
    Groups.ClearPlan(p.name .. ": " .. (nextSpec and Opt.SpecName(p.class, nextSpec) or "automatic")
        .. ". Click Optimize.")
end

function Groups.ToggleLock(p)
    local on = not p.locked or nil
    if Groups.test then p.locked = on else Groups.locked[p.key] = on end
    Groups.ClearPlan(on and p.name .. " stays in group " .. p.group .. "." or p.name .. " can be moved again.")
end

-- An example 40-player raid, laid out like a real Onyxia sign-up.
-- "x" marks a player who is offline (they count less for Tremor).
local EXAMPLE = {
    "Tank A,WARRIOR,3|Tank B,WARRIOR,3,x|Tank C,PALADIN,2|Arms A,WARRIOR,1|Fury A,WARRIOR,2",
    "Fury B,WARRIOR,2|Cat A,DRUID,2|Enhance A,SHAMAN,2|Enhance B,SHAMAN,2|Ret A,PALADIN,3",
    "Ret B,PALADIN,3|Combat A,ROGUE,2,x|Combat B,ROGUE,2,x|Subtlety A,ROGUE,3|Subtlety B,ROGUE,3",
    "Assassin A,ROGUE,1|Assassin B,ROGUE,1|Fire A,MAGE,2,x|Arcane A,MAGE,1|Moonkin A,DRUID,1",
    "Demo A,WARLOCK,2|Demo B,WARLOCK,2|Afflic A,WARLOCK,1|Afflic B,WARLOCK,1|Shadow A,PRIEST,3,x",
    "Beast A,HUNTER,1|Afflic C,WARLOCK,1,x|Destro A,WARLOCK,3|Shadow B,PRIEST,3,x|Elemental A,SHAMAN,1",
    "Elemental B,SHAMAN,1|Arms B,WARRIOR,1|Holy A,PRIEST,2,x|Disc A,PRIEST,1|Resto A,SHAMAN,3",
    "Holy Pally A,PALADIN,1|Tree A,DRUID,3|Resto B,SHAMAN,3|Holy B,PRIEST,2|Holy C,PRIEST,2",
}

function Groups.ToggleTest(on)
    if on == nil then on = not Groups.test end
    if not on then
        Groups.test = nil
        Groups.ClearPlan("Back to your raid.")
        return
    end
    local list = {}
    for gi, row in ipairs(EXAMPLE) do
        for entry in row:gmatch("[^|]+") do
            local name, class, spec, off = entry:match("^([^,]+),([^,]+),(%d),?(.*)$")
            list[#list + 1] = { key = name, name = name, class = class, realSpec = tonumber(spec), group = gi,
                online = off ~= "x", known = true, index = #list + 1 }
        end
    end
    Groups.test = list
    Groups.ClearPlan("Example raid (faded = offline). Click Optimize to see it work.")
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
function Groups.Init()
    db = ns.db
    db.specs = type(db.specs) == "table" and db.specs or {}
    db.overrides = type(db.overrides) == "table" and db.overrides or {}
    if db.tremor == nil then db.tremor = true end
    local now = GetServerTime()
    for guid, s in pairs(db.specs) do
        if type(s) ~= "table" or now - (s.at or 0) > SPEC_KEEP then db.specs[guid] = nil end
    end

    if NotifyInspect then
        hooksecurefunc("NotifyInspect", ns.Log.Guard("NotifyInspect", function(unit)
            local guid = UnitGUID(unit)
            lastAsked = not Secret(guid) and guid or nil
        end))
    end
    C_Timer.NewTicker(0.5, InspectTick)

    local f = CreateFrame("Frame")
    for _, event in ipairs({ "INSPECT_READY", "GROUP_ROSTER_UPDATE", "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN" }) do
        pcall(f.RegisterEvent, f, event)
    end
    f:SetScript("OnEvent", function(_, event, arg1)
        if event == "INSPECT_READY" then
            OnInspectReady(arg1)
        elseif event == "GROUP_ROSTER_UPDATE" then
            if Groups.test then return end
            -- A plan is only good for the players it was made for.
            local plan = Groups.plan
            if plan and not Groups.working then
                local players = Groups.Roster()
                local same = players ~= nil and #players == plan.count
                for _, p in ipairs(players or {}) do same = same and plan.target[p.key] ~= nil end
                if players and not same then
                    Groups.ClearPlan("Someone joined or left. Click Optimize again.")
                    return
                end
            end
            Changed()
        elseif arg1 == "SimpleInvite" and Groups.applying then
            Groups.StopApply("The game blocked an automatic move. Each click on Apply still makes one move.")
        end
    end)
end
