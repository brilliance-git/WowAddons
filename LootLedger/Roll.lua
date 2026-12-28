local _, LL = ...
local C_Timer = LL.Log.Timer
local CreateFrame = LL.Log.CreateFrame   -- scripts on our frames log their errors

---------------------------------------------------------------------------
-- Roll-off for one item. /roll 100 is main spec, /roll 99 is off spec.
-- Order: MS before OS. Among MS rolls the fewest +1s comes first and the roll
-- decides between equal counts. OS rolls ignore +1s.
-- The roll stays tied to the ledger it started on, whatever you view meanwhile.
---------------------------------------------------------------------------
local Roll = {}
LL.Roll = Roll

local SPEC_BY_HIGH = { [100] = "MS", [99] = "OS" }
local SPEC_RANK = { MS = 1, OS = 2 }
local HOW_TO_ROLL = "MS /roll 100 (fewest +1s first), OS /roll 99"

local state = {
  link = nil, ledger = nil,
  drop = nil,        -- the loot record being rolled; nil = made when awarded
  active = false,
  rolls = {},        -- { name, class, roll, low, high, spec, plus, order }; spec nil = wrong range
  byName = {},
  selected = nil,    -- name picked by hand
  awardedTo = nil,
  givePlus = true,   -- an MS win counts as +1
}
Roll.state = state
local counter = 0

local function PlainText(msg)
  return (msg:gsub("|H.-|h(.-)|h", "%1"):gsub("|cn[^:|]*:", "")
    :gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
end

local function Announce(msg, warn)
  local channel
  if IsInRaid() then
    channel = warn and (UnitIsGroupLeader("player") or UnitIsGroupAssistant("player")) and "RAID_WARNING" or "RAID"
  elseif IsInGroup() then
    channel = "PARTY"
  end
  if not channel then return LL.Print(msg) end -- alone: only you see it, for testing
  -- A rejected message must not break the roll: retry without the link
  local ok, err = pcall(SendChatMessage, msg, channel)
  if not ok then
    LL.Log.Warn("announce", channel, "rejected the item link:", err)
    ok, err = pcall(SendChatMessage, PlainText(msg), channel)
    if not ok then
      LL.Log.Warn("announce", channel, "rejected plain text too:", err)
      LL.Print("|cffff9933Couldn't send to chat:|r " .. msg)
    end
  end
  if ok then LL.Log.Add("announce", channel, msg) end
end

---------------------------------------------------------------------------
-- Order
---------------------------------------------------------------------------
function Roll.Before(a, b)
  local ra, rb = SPEC_RANK[a.spec] or 3, SPEC_RANK[b.spec] or 3
  if ra ~= rb then return ra < rb end
  if a.spec == "MS" and a.plus ~= b.plus then return a.plus < b.plus end
  if a.roll ~= b.roll then return a.roll > b.roll end
  return a.order < b.order
end

-- Counts follow the ledger until the item is awarded; after that the list keeps
-- showing what decided the roll.
function Roll.Sort()
  if not state.awardedTo then
    for _, r in ipairs(state.rolls) do r.plus = LL.Drops.Plus(state.ledger, r.name) end
  end
  table.sort(state.rolls, Roll.Before)
end

-- Names tied for first place, and the best entry. Needs a sorted list.
function Roll.Top()
  local best, names = state.rolls[1], {}
  if not (best and best.spec) then return names end
  for _, r in ipairs(state.rolls) do
    if r.spec ~= best.spec or r.roll ~= best.roll or (r.spec == "MS" and r.plus ~= best.plus) then break end
    names[#names + 1] = r.name
  end
  return names, best
end

local function Describe(r)
  return r.spec == "MS" and ("MS %d, +%d"):format(r.roll, r.plus) or ("%s %d"):format(r.spec or "roll", r.roll)
end

---------------------------------------------------------------------------
-- Flow
---------------------------------------------------------------------------
local function StopTicker()
  if state.ticker then state.ticker:Cancel() end
  state.ticker, state.endsAt = nil, nil
end

local function ResetRolls()
  state.rolls, state.byName = {}, {}
  state.selected, state.awardedTo = nil, nil
end

-- ledger and drop come from the Loot tab; without them tonight's ledger is used
function Roll.SetItem(link, ledger, drop)
  if state.active then
    LL.Print("Stop the current roll before loading a new item.")
    return false
  end
  ledger = ledger or LL.RaidLedger()
  if not ledger then
    LL.Error("No ledger is dated today. Start one with /ll new <group name>.")
    return false
  end
  if not LL.IsTonight(ledger) then
    LL.Print(("|cffff9933This roll goes on %s, which isn't dated today.|r"):format(ledger.name))
  end
  state.link, state.ledger = link, ledger
  state.drop = drop or LL.Drops.FindOpen(ledger, link)
  state.givePlus = true
  ResetRolls()
  LL.Log.Add("roll", "loaded", link, "on", ledger.name)
  if Roll.ShowWindow then Roll.ShowWindow() end
  LL.Refresh()
  return true
end

function Roll.Stop(silent)
  if not state.active then return end
  state.active = false
  StopTicker()
  Roll.Sort()
  LL.Log.Add("roll", "closed for", state.link, "| rolls", #state.rolls, "| first", table.concat((Roll.Top()), ", "))
  if not silent then
    local names, best = Roll.Top()
    if #names == 0 then
      Announce("Rolling closed for " .. state.link .. " - nobody rolled.")
    elseif #names == 1 then
      Announce(("Rolling closed for %s - first: %s (%s)"):format(state.link, names[1], Describe(best)))
    else
      Announce(("Rolling closed for %s - TIE (%s): %s"):format(state.link, Describe(best), table.concat(names, ", ")))
    end
  end
  LL.Refresh()
end

function Roll.Start()
  if not state.link then return LL.Print("Load an item first: drag it onto the window, or press Roll on the Loot tab.") end
  if state.active then return end
  if LL.db.ledgers[state.ledger.id] ~= state.ledger then return LL.Error("That ledger was deleted. Load the item again.") end
  if state.awardedTo then state.drop = LL.Drops.FindOpen(state.ledger, state.link) end -- the next copy
  ResetRolls()
  state.active = true
  state.warnedSecret, state.warnedNames = false, false
  local duration = tonumber(LL.db.duration) or 0
  LL.Log.Add("roll", "started for", state.link, "timer", duration)
  if duration > 0 then
    Announce(("Roll for %s - %s (%d sec)"):format(state.link, HOW_TO_ROLL, duration), true)
    state.endsAt = GetTime() + duration
    local warned = false
    state.ticker = C_Timer.NewTicker(0.25, function()
      if not state.endsAt then return end
      local left = state.endsAt - GetTime()
      if not warned and left <= 5 and duration > 5 then
        warned = true
        Announce("5 seconds left to roll for " .. state.link)
      end
      if left <= 0 then Roll.Stop() elseif Roll.ShowTimeLeft then Roll.ShowTimeLeft(math.ceil(left)) end
    end)
  else
    Announce(("Roll for %s - %s"):format(state.link, HOW_TO_ROLL), true)
  end
  LL.Refresh()
end

function Roll.OnRoll(name, roll, low, high)
  if not state.active then return end
  -- Players are kept by full name, so two people sharing a first name stay apart.
  local unit, full, several = LL.Util.FindInGroup(name)
  name = full or LL.Util.FullName(name)
  if not name then return end
  if several and not state.warnedNames then
    state.warnedNames = true
    LL.Print("|cffff9933More than one person in the group is called " .. name
      .. ", and the game didn't say which one rolled. Only the first roll counts, and their +1s can't be looked up.|r")
  end
  if IsInGroup() and not unit and not several and not (UnitInRaid(name) or UnitInParty(name)) then
    LL.Log.Add("roll", "ignored", name, roll, "- not in the group")
    return
  end
  local spec = low == 1 and SPEC_BY_HIGH[high] or nil
  local existing = state.byName[name]
  if existing then
    -- The first valid roll counts; a wrong-range roll can be corrected once.
    if existing.spec or not spec then
      LL.Log.Add("roll", "ignored extra roll by", name, roll, low, high)
      return
    end
    existing.roll, existing.low, existing.high, existing.spec = roll, low, high, spec
  else
    counter = counter + 1
    local class = LL.Util.Plain((select(2, UnitClass(unit or name))))
    local r = { name = name, class = class, roll = roll, low = low, high = high, spec = spec, plus = 0, order = counter }
    state.rolls[#state.rolls + 1] = r
    state.byName[name] = r
  end
  LL.Log.Add("roll", name, roll, "range", low, high, spec or "(wrong range)", "+", LL.Drops.Plus(state.ledger, name))
  LL.Refresh()
end

function Roll.Award()
  if not state.link then return end
  if state.awardedTo then
    return LL.Print("Already awarded to " .. state.awardedTo .. ". Undo it on the Loot tab, or press Start to roll another copy.")
  end
  if state.active then Roll.Stop() end
  local L = state.ledger
  if LL.db.ledgers[L.id] ~= L then return LL.Error("That ledger was deleted. Load the item again.") end

  Roll.Sort()
  local winner = state.selected
  if not winner then
    local names = Roll.Top()
    if #names == 0 then return LL.Print("No valid rolls. Click a name in the list to award anyway, or send the item to the pot.") end
    if #names > 1 then
      return LL.Print("Tie between " .. table.concat(names, ", ") .. ". Click a name in the list, then Award.")
    end
    winner = names[1]
  end
  local r = state.byName[winner]
  local plus = state.givePlus and r.spec == "MS"

  local d = state.drop
  if not (LL.Drops.Valid(L, d) and d.status == "open") then
    d = LL.Drops.FindOpen(L, state.link) or LL.Drops.Add(L, state.link, true)
  end
  state.drop, state.awardedTo = d, winner
  if not LL.Drops.Award(L, d, winner, r.class, r.roll, r.spec, plus) then
    state.awardedTo = nil
    return LL.Error("Couldn't record the award. Load the item again.")
  end
  Announce(("%s wins %s (%s)%s"):format(winner, state.link, Describe(r),
    plus and (" - now at +" .. LL.Drops.Plus(L, winner)) or ""), true)
  LL.Trade.Open(winner)
end

function Roll.Clear()
  Roll.Stop(true)
  LL.Log.Add("roll", "cleared", state.link)
  state.link, state.ledger, state.drop = nil, nil, nil
  ResetRolls()
  LL.Refresh()
end

---------------------------------------------------------------------------
-- Reading /roll results ("%s rolls %d (%d-%d)" in enUS)
---------------------------------------------------------------------------
local ROLL_PATTERN = "^" .. RANDOM_ROLL_RESULT:gsub("[%(%)%.%-%+%[%]%*%?%^%$]", "%%%0")
  :gsub("%%s", "(.+)"):gsub("%%d", "(%%d+)") .. "$"

local ev = CreateFrame("Frame")
ev:RegisterEvent("CHAT_MSG_SYSTEM")
ev:SetScript("OnEvent", function(_, _, msg)
  if not state.active then return end
  if LL.Util.IsSecret(msg) then
    LL.Log.Add("roll", "a system message was hidden by the game")
    if not state.warnedSecret then
      state.warnedSecret = true
      LL.Print("|cffff9933The game is hiding system chat from addons right now (combat?), so /roll results can't be read. Roll out of combat.|r")
    end
    return
  end
  local name, roll, low, high = msg:match(ROLL_PATTERN)
  if name then Roll.OnRoll(name, tonumber(roll), tonumber(low), tonumber(high)) end
end)
