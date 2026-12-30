-- The lasting record of every roll-off, grouped by raid: one instance on one day,
-- per character. Saved in QuickRollDB.raids, oldest first:
--   { instance, date = "2026-12-30", char, started, last, closed, items = {
--       { link, name, itemID, ts,
--         rolls = { { name, class, roll, low, high, spec, plus, order } },
--         rounds = { earlier rolls },      -- when it was rolled again before being awarded
--         hidden = true,                   -- the game hid some chat, so rolls may be missing
--         winner, class, roll, spec, awardedAt, byHand, plus, traded } } }
--
-- +1s are never stored as a total. A player's count is the items they won in that
-- raid with plus = true, so undoing an award always puts it right.

local _, ns = ...
local CreateFrame = ns.Log.CreateFrame   -- scripts on our frames log their errors
local Log, Util = ns.Log, ns.Util
local History = {}
ns.History = History

-- Raids run past midnight and loot is sometimes rolled in town afterwards: the same
-- raid carries on until nothing has happened for this long.
local SAME_RAID = 4 * 3600
local OUTSIDE = "Outside an instance"

local function Changed()
    if History.OnChange then History.OnChange() end
end

local function Me() return Util.UnitFullName("player") or "?" end

function History.Raids() return QuickRollDB.raids end

------------------------------------------------------------------------
-- Which raid is this?
------------------------------------------------------------------------
local function InsideNow()
    if not (IsInInstance and GetInstanceInfo) then return nil end
    local inside, kind = IsInInstance()
    inside, kind = Util.Plain(inside), Util.Plain(kind)
    if not inside or (kind ~= "raid" and kind ~= "party") then return nil end
    local name = Util.Plain((GetInstanceInfo()))
    if type(name) == "string" and name ~= "" then return name, kind end
end

-- Remembers the last raid and the last dungeon, for loot rolled off after leaving
local wasInside
function History.NoteInstance()
    local name, kind = InsideNow()
    local last = QuickRollDB.lastInstance
    if name then
        last[kind] = { name = name, char = Me(), ts = time() }
    elseif wasInside and last[wasInside] then
        last[wasInside].ts = time() -- the moment you left
    end
    wasInside = kind
end

local function InstanceName()
    History.NoteInstance()
    local name = InsideNow()
    if name then return name end
    local last = QuickRollDB.lastInstance[IsInRaid() and "raid" or "party"]
    if IsInGroup() and last and last.char == Me() and time() - last.ts < SAME_RAID then return last.name end
    return OUTSIDE
end

-- The raid a roll made now belongs to; nil if it has none yet and `create` is not set
function History.CurrentRaid(create)
    local raids, instance, char = QuickRollDB.raids, InstanceName(), Me()
    local now, today = time(), date("%Y-%m-%d")
    for i = #raids, 1, -1 do
        local r = raids[i]
        if r.instance == instance and r.char == char and not r.closed
            and (r.date == today or now - r.last < SAME_RAID) then
            return r
        end
    end
    if not create then return nil end
    local r = { instance = instance, date = today, char = char, started = now, last = now, items = {} }
    raids[#raids + 1] = r
    Log.Add("history", "new raid", instance, today)
    return r
end

-- The next roll starts a new raid, with everyone at +0
function History.CloseRaid()
    local r = History.CurrentRaid()
    if not r then return nil end
    r.closed = true
    Log.Add("history", "closed", r.instance, r.date)
    if History.OnLeft then History.OnLeft(r) end
    Changed()
    return r
end

function History.DeleteRaid(raid)
    for i, r in ipairs(QuickRollDB.raids) do
        if r == raid then
            table.remove(QuickRollDB.raids, i)
            Log.Add("history", "deleted", r.instance, r.date, "items", #r.items)
            if History.OnLeft then History.OnLeft(raid) end
            Changed()
            return
        end
    end
end

------------------------------------------------------------------------
-- Items
------------------------------------------------------------------------
local function ItemName(link)
    return link:match("|h%[(.-)%]|h") or link
end

-- A roll-off starts. `rolls` is the live list, so a /reload halfway keeps what was rolled.
function History.AddItem(raid, link, rolls)
    local it = {
        link = link, name = ItemName(link), itemID = tonumber(link:match("|Hitem:(%d+)")),
        ts = time(), rolls = rolls,
    }
    raid.items[#raid.items + 1] = it
    raid.last = time()
    Changed()
    return it
end

-- The same item is rolled again before it was awarded, e.g. after a tie
function History.Reroll(raid, it, rolls)
    if #it.rolls > 0 then
        it.rounds = it.rounds or {}
        it.rounds[#it.rounds + 1] = it.rolls
    end
    it.rolls = rolls
    raid.last = time()
    Changed()
end

-- A second copy of an item, given out on the same rolls
function History.AddCopy(raid, it)
    local copy = History.AddItem(raid, it.link, Util.PlainCopy(it.rolls))
    copy.rounds, copy.hidden = Util.PlainCopy(it.rounds), it.hidden
    return copy
end

function History.Remove(raid, it)
    for i, x in ipairs(raid.items) do
        if x == it then table.remove(raid.items, i); break end
    end
    if #raid.items == 0 then History.DeleteRaid(raid) end
    Changed()
end

function History.Award(raid, it, winner, entry, byHand)
    it.winner, it.awardedAt, it.byHand = winner, time(), byHand and true or nil
    it.class, it.roll, it.spec = entry.class, entry.roll, entry.spec
    it.plus = entry.spec == "MS"
    it.traded = Util.IsMe(winner) or nil
    raid.last = time()
    Changed()
end

function History.Undo(it)
    if not it.winner then return end
    Log.Add("history", "award undone", it.link, it.winner)
    it.winner, it.awardedAt, it.byHand, it.class, it.roll, it.spec, it.plus, it.traded = nil
    if History.OnUndone then History.OnUndone(it) end
    Changed()
end

function History.TogglePlus(it)
    if not it.winner then return end
    it.plus = not it.plus
    Log.Add("history", it.link, "for", it.winner, it.plus and "gives +1" or "gives no +1")
    Changed()
end

-- Items traded to `name`: offered is { [itemID] = count }. The awards in `owed` are
-- ticked off first, then others in the history, newest raid first.
function History.MarkTraded(name, offered, owed)
    local left = {}
    for id, count in pairs(offered) do left[id] = count end
    local function Mark(items)
        for _, it in ipairs(items) do
            if it.winner and not it.traded and (left[it.itemID] or 0) > 0 and Util.SameName(it.winner, name) then
                left[it.itemID] = left[it.itemID] - 1
                it.traded = true
            end
        end
    end
    Mark(owed)
    for i = #QuickRollDB.raids, 1, -1 do Mark(QuickRollDB.raids[i].items) end
    Changed()
end

------------------------------------------------------------------------
-- +1s
------------------------------------------------------------------------
function History.Plus(raid, name)
    local key, n = Util.NameKey(name), 0
    if not (raid and key) then return 0 end
    for _, it in ipairs(raid.items) do
        if it.plus and Util.NameKey(it.winner) == key then n = n + 1 end
    end
    return n
end

-- Everyone with a +1 in this raid: { name, class, plus }, most first
function History.PlusList(raid)
    local byKey, out = {}, {}
    for _, it in ipairs(raid.items) do
        local key = it.plus and Util.NameKey(it.winner)
        if key then
            if not byKey[key] then
                byKey[key] = { name = it.winner, class = it.class, plus = 0 }
                out[#out + 1] = byKey[key]
            end
            byKey[key].plus = byKey[key].plus + 1
        end
    end
    table.sort(out, function(a, b)
        if a.plus ~= b.plus then return a.plus > b.plus end
        return a.name < b.name
    end)
    return out
end

------------------------------------------------------------------------
-- Text, for the window and for Discord
------------------------------------------------------------------------
function History.RollText(r)
    local what = r.spec and (r.spec .. " " .. r.roll) or ("%d (%d-%d)"):format(r.roll, r.low, r.high)
    return what .. (r.spec == "MS" and (r.plus or 0) > 0 and " at +" .. r.plus or "")
end

function History.ResultText(it)
    if not it.winner then return #it.rolls == 0 and "nobody rolled" or "not awarded" end
    local how = it.spec and (it.spec .. " " .. it.roll) or it.roll and "rolled " .. it.roll or nil
    return it.winner .. (how and " (" .. how .. ")" or "")
end

local function RollLine(rolls)
    local out = {}
    for _, r in ipairs(rolls) do out[#out + 1] = r.name .. " " .. History.RollText(r) end
    return #out > 0 and table.concat(out, ", ") or "none"
end

function History.Export(raid)
    local out = { raid.instance .. " - " .. raid.date, "" }
    for _, it in ipairs(raid.items) do
        local notes = {}
        if it.plus then notes[#notes + 1] = "+1" end
        if it.byHand then notes[#notes + 1] = "picked by hand" end
        if it.winner and not it.traded then notes[#notes + 1] = "trade not seen" end
        if it.hidden then notes[#notes + 1] = "some rolls may be missing" end
        out[#out + 1] = ("%s: %s%s"):format(it.name, History.ResultText(it),
            #notes > 0 and " - " .. table.concat(notes, ", ") or "")
        for i, rolls in ipairs(it.rounds or {}) do
            out[#out + 1] = ("   Round %d: %s"):format(i, RollLine(rolls))
        end
        out[#out + 1] = "   Rolls: " .. RollLine(it.rolls)
    end
    local plus = {}
    for _, p in ipairs(History.PlusList(raid)) do plus[#plus + 1] = p.name .. " +" .. p.plus end
    out[#out + 1] = ""
    out[#out + 1] = "+1s: " .. (#plus > 0 and table.concat(plus, ", ") or "none")
    return table.concat(out, "\n")
end

------------------------------------------------------------------------
-- Setup
------------------------------------------------------------------------
function History.Init()
    local db = QuickRollDB
    db.raids = type(db.raids) == "table" and db.raids or {}
    db.lastInstance = type(db.lastInstance) == "table" and db.lastInstance or {}
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_ENTERING_WORLD")
    ev:RegisterEvent("PLAYER_LOGOUT")
    ev:SetScript("OnEvent", History.NoteInstance)
end
