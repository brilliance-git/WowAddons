-- Group optimizer: pure logic, no WoW API calls.
-- Scores raid groups by the buffs that only reach your own party on WoW
-- Forever, then searches for the arrangement with the best total.
local _, ns = ...
ns = ns or {}
local Opt = {}
ns.Opt = Opt

Opt.GROUPS, Opt.SIZE = 8, 5

---------------------------------------------------------------------------
-- Rules: edit these when a patch or a tooltip says otherwise
---------------------------------------------------------------------------
-- Not listed because they reach the whole raid on Forever, so the group
-- does not matter: Battle Shout, Trueshot Aura, Leader of the Pack, Moonkin
-- Aura, Windfury, Flametongue, Strength of Earth, Grace of Air, resistance
-- auras and totems. Checked against tooltips of client 1.60.1 (Dec 2026).
Opt.RULES = {
    -- Value of having a shaman (Tremor Totem) in your group, by kind
    tremor = { T = 40, H = 30, M = 12, C = 12, R = 12 },
    tremorWarriorDps = 5,   -- Berserker Rage already breaks fear
    offline = 0.5,          -- offline players count for this share of Tremor
    -- Mana Spring / Mana Tide from that shaman
    mana = { T = 0, H = 6, M = 0, C = 4, R = 3 },
    manaHybrid = 2,         -- paladin and shaman tanks / melee
    -- Extra for a Restoration shaman: Mana Tide, and talents for Mana Spring
    -- (+25%) and Healing Stream (+50%)
    restoTotems = { H = 2, C = 1 },
    -- Stoneskin takes Tremor's place, so only counts when Tremor is not needed
    stoneskin = { tank = 3 },
    -- Melee grouped with only a ranged shaman (or the reverse) stand far from the totem
    farFromTotem = -3,
    bloodPact = { tank = 6, other = 1 },
    devotion = { tank = 6, other = 1 },
    concentration = { healer = 3 },
    -- Shadow priest: heals the party for 10% of their damage (halved Nov 16)
    vampiricEmbrace = { tank = 2, other = 1 },
    -- Shadow priest: Dark Inspiration, +15% Spirit for the party. Two in one
    -- group do not stack. Value per class and spec (as in Opt.SPECS), by how
    -- much mana return while casting and healing they get from Spirit.
    spirit = {
        PRIEST  = { 6, 8, 0 },      -- 50% while casting; Holy also gains healing
        DRUID   = { 0, 0, 7, 0 },   -- 50% while casting, more Spirit, Bloom
        SHAMAN  = { 0, 0, 4 },      -- 50% while casting
        PALADIN = { 2, 0, 0 },      -- 30% while casting, little Spirit
        MAGE    = { 2, 1, 1 },      -- Arcane: 50% while casting
    },
    stay = 0.3,             -- tie-breaker: fewer moves
}

-- Kinds: T tank, H healer, M melee, C caster, R hunter.
-- The first three of each class are its talent trees, in order.
Opt.SPECS = {
    WARRIOR = { { "Arms", "M" }, { "Fury", "M" }, { "Protection", "T" } },
    PALADIN = { { "Holy", "H" }, { "Protection", "T" }, { "Retribution", "M" } },
    HUNTER  = { { "Beast Mastery", "R" }, { "Marksmanship", "R" }, { "Survival", "R" } },
    ROGUE   = { { "Assassination", "M" }, { "Combat", "M" }, { "Subtlety", "M" } },
    PRIEST  = { { "Discipline", "H" }, { "Holy", "H" }, { "Shadow", "C" } },
    SHAMAN  = { { "Elemental", "C" }, { "Enhancement", "M" }, { "Restoration", "H" } },
    MAGE    = { { "Arcane", "C" }, { "Fire", "C" }, { "Frost", "C" } },
    WARLOCK = { { "Affliction", "C" }, { "Demonology", "C" }, { "Destruction", "C" } },
    DRUID   = { { "Balance", "C" }, { "Feral Cat", "M" }, { "Restoration", "H" }, { "Feral Bear", "T" } },
}

-- Spec guess while talents are not read yet, from the assigned role.
local GUESS = {
    TANK    = { WARRIOR = 3, PALADIN = 2, DRUID = 4 },
    HEALER  = { PALADIN = 1, PRIEST = 2, SHAMAN = 3, DRUID = 3 },
    DAMAGER = { WARRIOR = 2, PALADIN = 3, PRIEST = 3, SHAMAN = 1, DRUID = 2 },
    NONE    = { WARRIOR = 2, PALADIN = 1, PRIEST = 2, SHAMAN = 3, DRUID = 3 },
}
function Opt.GuessSpec(class, role)
    return (GUESS[role] or GUESS.NONE)[class] or GUESS.NONE[class] or 1
end

function Opt.SpecName(class, spec)
    local s = Opt.SPECS[class] and Opt.SPECS[class][spec]
    return s and s[1] or "?"
end

---------------------------------------------------------------------------
-- Scoring
---------------------------------------------------------------------------
-- Player fields used: class, spec, group, online, locked.
local function Prepare(players, opts)
    local R = Opt.RULES
    for _, p in ipairs(players) do
        local s = Opt.SPECS[p.class] and Opt.SPECS[p.class][p.spec]
        p.kind = s and s[2] or "M"
        p.close = p.kind == "T" or p.kind == "M"
        local tremor = R.tremor[p.kind]
        if p.class == "WARRIOR" and p.kind == "M" then tremor = R.tremorWarriorDps end
        if p.online == false then tremor = tremor * R.offline end
        p.tremor = opts.tremor == false and 0 or tremor
        p.mana = R.mana[p.kind]
        p.resto = p.class == "SHAMAN" and p.kind == "H"
        p.spirit = R.spirit[p.class] and R.spirit[p.class][p.spec] or 0
        p.totemExtra = R.restoTotems[p.kind] or 0
        p.stoneskin = opts.tremor == false and p.kind == "T" and R.stoneskin.tank or 0
        if p.close and (p.class == "PALADIN" or p.class == "SHAMAN") then p.mana = R.manaHybrid end
    end
end

-- g: SIZE slots, each a player or false; index: its group number.
local function Score(g, index)
    local R = Opt.RULES
    local n, tanks, healers, pals, total = 0, 0, 0, 0, 0
    local closeSham, farSham, resto, lock, shadow = false, false, false, false, false
    local spirit = 0
    for i = 1, 5 do
        local p = g[i]
        if p then
            n = n + 1
            local kind, class = p.kind, p.class
            spirit = spirit + p.spirit
            if p.resto then resto = true end
            if kind == "T" then tanks = tanks + 1 elseif kind == "H" then healers = healers + 1 end
            if class == "SHAMAN" then
                if p.close then closeSham = true else farSham = true end
            elseif class == "WARLOCK" then lock = true
            elseif class == "PALADIN" then pals = pals + 1
            elseif class == "PRIEST" and kind == "C" then shadow = true end
            if p.group == index then total = total + R.stay end
        end
    end
    if closeSham or farSham then
        for i = 1, 5 do
            local p = g[i]
            if p then
                total = total + p.tremor + p.mana + p.stoneskin
                if resto then total = total + p.totemExtra end
                if not ((p.close and closeSham) or (not p.close and farSham)) then
                    total = total + R.farFromTotem
                end
            end
        end
    end
    local others = n - tanks
    if lock then total = total + tanks * R.bloodPact.tank + others * R.bloodPact.other end
    if shadow then total = total + tanks * R.vampiricEmbrace.tank + others * R.vampiricEmbrace.other + spirit end
    if pals > 0 then
        -- One aura per paladin: the more useful one first.
        local dev = tanks * R.devotion.tank + others * R.devotion.other
        local conc = healers * R.concentration.healer
        if pals > 1 then total = total + dev + conc
        else total = total + (dev > conc and dev or conc) end
    end
    return total
end

function Opt.Total(groups)
    local sum = 0
    for i = 1, Opt.GROUPS do sum = sum + Score(groups[i], i) end
    return sum
end

---------------------------------------------------------------------------
-- Describing groups
---------------------------------------------------------------------------
-- The party-only buffs a group has, and whether it has Tremor.
function Opt.GroupBuffs(g)
    local R = Opt.RULES
    local out, n, tanks, healers, pals = {}, 0, 0, 0, 0
    local sham, lock, shadow
    for i = 1, Opt.SIZE do
        local p = g[i]
        if p then
            n = n + 1
            if p.kind == "T" then tanks = tanks + 1 elseif p.kind == "H" then healers = healers + 1 end
            if p.class == "SHAMAN" then sham = true
            elseif p.class == "WARLOCK" then lock = true
            elseif p.class == "PALADIN" then pals = pals + 1
            elseif p.class == "PRIEST" and p.kind == "C" then shadow = true end
        end
    end
    if sham then out[#out + 1] = "Tremor, Mana" end
    if lock then out[#out + 1] = "Blood Pact" end
    if pals > 1 then out[#out + 1] = "Devotion, Conc."
    elseif pals == 1 then
        -- Same choice as the score makes.
        local dev = tanks * R.devotion.tank + (n - tanks) * R.devotion.other
        out[#out + 1] = healers * R.concentration.healer > dev and "Conc." or "Devotion"
    end
    if shadow then out[#out + 1] = "Spirit, VE" end
    return out, sham or false
end

function Opt.Summary(groups)
    local s = { covered = 0, total = 0, tanks = 0, tanksCovered = 0, healers = 0, healersCovered = 0,
        shadows = 0, healersSpirit = 0 }
    for gi = 1, Opt.GROUPS do
        local _, sham = Opt.GroupBuffs(groups[gi])
        local healers, shadow = 0, false
        for i = 1, Opt.SIZE do
            local p = groups[gi][i]
            if p then
                s.total = s.total + 1
                if p.kind == "T" then s.tanks = s.tanks + 1 elseif p.kind == "H" then s.healers = s.healers + 1 end
                if p.kind == "H" then healers = healers + 1 end
                if p.class == "PRIEST" and p.kind == "C" then shadow = true s.shadows = s.shadows + 1 end
                if sham then
                    s.covered = s.covered + 1
                    if p.kind == "T" then s.tanksCovered = s.tanksCovered + 1
                    elseif p.kind == "H" then s.healersCovered = s.healersCovered + 1 end
                end
            end
        end
        if shadow then s.healersSpirit = s.healersSpirit + healers end
    end
    return s
end

-- The groups as they are now.
function Opt.Current(players, opts)
    Prepare(players, opts or {})
    local groups = {}
    for i = 1, Opt.GROUPS do groups[i] = { false, false, false, false, false } end
    for _, p in ipairs(players) do
        for slot = 1, Opt.SIZE do
            if not groups[p.group][slot] then groups[p.group][slot] = p break end
        end
    end
    return groups
end

---------------------------------------------------------------------------
-- Search
---------------------------------------------------------------------------
-- Simulated annealing from the current groups, then a full pair-swap climb.
-- pause(progress) is called regularly so the caller can spread the work
-- over frames. Returns the groups and their score.
function Opt.Solve(players, opts, pause)
    opts = opts or {}
    pause = pause or function() end
    local SIZE, GROUPS = Opt.SIZE, Opt.GROUPS
    local start = Opt.Current(players, opts)
    if #players == 0 then return start, 0 end

    -- Groups in use: as few as fit everyone, plus any with a locked player.
    local active, used = {}, {}
    for i = 1, GROUPS do
        local use = i <= math.ceil(#players / SIZE)
        for s = 1, SIZE do if start[i][s] and start[i][s].locked then use = true end end
        if use then active[#active + 1] = i used[i] = true end
    end
    for i = 1, GROUPS do
        if not used[i] then
            for s = 1, SIZE do
                local p = start[i][s]
                start[i][s] = false
                for _, a in ipairs(active) do
                    for t = 1, SIZE do
                        if p and not start[a][t] then start[a][t] = p p = nil end
                    end
                end
            end
        end
    end

    local seed = opts.seed or 1
    local function rnd()   -- own generator: the same raid gives the same answer
        seed = (seed * 16807) % 2147483647
        return seed / 2147483647
    end
    local function copy(g)
        local c = {}
        for i = 1, GROUPS do c[i] = { g[i][1], g[i][2], g[i][3], g[i][4], g[i][5] } end
        return c
    end

    -- Swap two slots when the gain beats `limit`; returns whether it did.
    local function try(g, sc, a, x, b, y, limit)
        local ga, gb = g[a], g[b]
        local p, q = ga[x], gb[y]
        if p == q or (p and p.locked) or (q and q.locked) then return false end
        ga[x], gb[y] = q, p
        local na, nb = Score(ga, a), Score(gb, b)
        if na + nb - sc[a] - sc[b] > limit then
            sc[a], sc[b] = na, nb
            return true
        end
        ga[x], gb[y] = p, q
        return false
    end

    local function hasLock(g)
        for s = 1, SIZE do if g[s] and g[s].locked then return true end end
        return false
    end

    local function climb(g, sc)
        local better = true
        while better do
            better = false
            for i = 1, #active do
                for j = i + 1, #active do
                    local a, b = active[i], active[j]
                    for x = 1, SIZE do
                        for y = 1, SIZE do
                            if try(g, sc, a, x, b, y, 1e-6) then better = true end
                        end
                    end
                    -- Trading the numbers of two whole groups can save moves.
                    if not hasLock(g[a]) and not hasLock(g[b]) then
                        local na, nb = Score(g[b], a), Score(g[a], b)
                        if na + nb > sc[a] + sc[b] + 1e-6 then
                            g[a], g[b] = g[b], g[a]
                            sc[a], sc[b] = na, nb
                            better = true
                        end
                    end
                end
                pause(1)
            end
        end
    end

    local best, bestTotal
    local runs, steps = opts.runs or 4, opts.steps or 40000
    for run = 1, runs do
        local g, sc = copy(start), {}
        for i = 1, GROUPS do sc[i] = Score(g[i], i) end
        if #active > 1 then
            local cool, heat = 0.01 ^ (1 / steps), 25
            for step = 1, steps do
                heat = heat * cool
                local a = active[math.floor(rnd() * #active) + 1]
                local b = active[math.floor(rnd() * #active) + 1]
                if a ~= b then
                    -- Accepts a loss with the Metropolis chance exp(gain / heat).
                    try(g, sc, a, math.floor(rnd() * SIZE) + 1, b, math.floor(rnd() * SIZE) + 1,
                        heat * math.log(rnd() + 1e-12))
                end
                if step % 200 == 0 then pause((run - 1 + step / steps) / runs) end
            end
            climb(g, sc)
        end
        local total = Opt.Total(g)
        if not bestTotal or total > bestTotal + 1e-6 then best, bestTotal = g, total end
    end
    return best, bestTotal
end

-- The next move towards `target` (key -> group): { a = player, group = n }
-- into a group with room, or { a = player, swap = other }. nil when nothing
-- is left. Second result: how many players are still out of place.
function Opt.NextMove(players, target)
    local size, wrong = {}, {}
    for _, p in ipairs(players) do
        size[p.group] = (size[p.group] or 0) + 1
        if target[p.key] and target[p.key] ~= p.group then wrong[#wrong + 1] = p end
    end
    local fallback
    for _, p in ipairs(wrong) do
        local to = target[p.key]
        for _, q in ipairs(wrong) do
            -- Both end up right: the best use of a move.
            if q.group == to and target[q.key] == p.group then return { a = p, swap = q }, #wrong end
        end
        if not fallback then
            if (size[to] or 0) < Opt.SIZE then
                fallback = { a = p, group = to }
            else
                for _, q in ipairs(players) do
                    if q.group == to and target[q.key] ~= to then fallback = { a = p, swap = q } break end
                end
            end
        end
    end
    return fallback, #wrong
end

return Opt
