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
local JUST_CLOSED = 2 -- seconds after the timer ends in which Start is ignored

local function Announce(msg, warn)
  if LL.db.shadow then return LL.Log.Add("announce", "(shadow, not sent)", msg) end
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
    ok, err = pcall(SendChatMessage, LL.Plain(msg), channel)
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
  state.tied, state.tieSpec, state.before, state.original = nil, nil, nil, nil
  state.hidden = false
end

-- Valid rolls that no award has used yet
local function HasRolls()
  Roll.Sort()
  local best = state.rolls[1]
  return not state.awardedTo and best ~= nil and best.spec ~= nil
end

-- ledger and drop come from the Loot tab; without them tonight's ledger is used.
-- start = true starts the roll too. It may ask first; `sure` holds what was answered.
function Roll.SetItem(link, ledger, drop, start, sure)
  if LL.Shadow.Blocks("Roll it in QuickRoll.") then return false end
  sure = sure or {}
  local function Ask(what, text, yes)
    LL.Glass.Confirm(text, yes, function()
      sure[what] = true
      Roll.SetItem(link, ledger, drop, start, sure)
    end)
    return false
  end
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
  if drop and drop == state.drop and HasRolls() then
    -- The same item again, e.g. after Undo: its rolls still stand
    LL.Refresh()
    if Roll.ShowWindow then Roll.ShowWindow() end
    return true
  end
  if HasRolls() and not sure.rolls then
    return Ask("rolls", ("The rolls for %s haven't been awarded. Throw them away and load %s?"):format(state.link, link), "Throw away")
  end
  drop = drop or LL.Drops.FindOpen(ledger, link)
  local other = not drop and LL.Drops.Listed(ledger, link)
  if other then
    if not sure.copy then
      return Ask("copy", ("%s is already on the Loot tab: %s.\n\nIs this another copy?"):format(link,
        other.status == "awarded" and ("awarded to " .. other.winner) or other.status == "pot" and "in the pot" or "kept"), "Another copy")
    end
    drop = LL.Drops.Add(ledger, link, true)
  end
  state.link, state.ledger = link, ledger
  state.drop = drop
  state.givePlus = true
  state.timedOutAt = nil
  ResetRolls()
  LL.Log.Add("roll", "loaded", link, "on", ledger.name)
  if Roll.ShowWindow then Roll.ShowWindow() end
  LL.Refresh()
  if start then Roll.Start() end
  return true
end

function Roll.Stop(silent)
  if not state.active then return end
  state.active = false
  LL.db.rolling = nil
  StopTicker()
  Roll.Sort()
  if state.before and #(Roll.Top()) == 0 then
    -- Nobody re-rolled the tie: back to the rolls that made it
    state.rolls, state.byName = state.before.rolls, state.before.byName
    state.tied, state.tieSpec, state.before = nil, nil, nil
    if state.original and state.original.rolls == state.rolls then state.original = nil end
    Roll.Sort()
  end
  LL.Log.Add("roll", "closed for", state.link, "| rolls", #state.rolls, "| first", table.concat((Roll.Top()), ", "))
  if not silent then
    local names, best = Roll.Top()
    if state.hidden then
      -- Some system messages couldn't be read, so don't tell the raid who won
      Announce("Rolling closed for " .. state.link .. " - some rolls may not have been read. Wait for the result.")
      LL.Print(("|cffff9933Some chat was hidden from addons during this roll, so the list may be incomplete.|r First on the list: %s. Check chat, then Award, or roll again out of combat."):format(
        #names > 0 and table.concat(names, ", ") or "nobody"))
    elseif #names == 0 then
      Announce("Rolling closed for " .. state.link .. " - nobody rolled.")
    elseif #names == 1 then
      Announce(("Rolling closed for %s - first: %s (%s)"):format(state.link, names[1], Describe(best)))
    else
      Announce(("Rolling closed for %s - TIE (%s): %s"):format(state.link, Describe(best), table.concat(names, ", ")))
    end
  end
  LL.Refresh()
end

-- Announces, opens the list and starts the timer
local function Open(what)
  state.active = true
  state.warnedSecret, state.warnedNames = false, false
  LL.db.rolling = state.link -- so a /reload can say what was lost
  local duration = tonumber(LL.db.duration) or 0
  LL.Log.Add("roll", "started:", what, "| timer", duration)
  Announce(what .. (duration > 0 and (" (%d sec)"):format(duration) or ""), true)
  if duration > 0 then
    state.endsAt = GetTime() + duration
    local warned = false
    state.ticker = C_Timer.NewTicker(0.25, function()
      if not state.endsAt then return end
      local left = state.endsAt - GetTime()
      if not warned and left <= 5 and duration > 5 then
        warned = true
        Announce("5 seconds left to roll for " .. state.link)
      end
      if left <= 0 then
        state.timedOutAt = GetTime()
        Roll.Stop()
      elseif Roll.ShowTimeLeft then
        Roll.ShowTimeLeft(math.ceil(left))
      end
    end)
  end
  LL.Refresh()
end

-- The names in a tie that still needs deciding, or nil
function Roll.Tie()
  if state.active or state.awardedTo or state.selected then return nil end
  local names, best = Roll.Top()
  if #names > 1 then return names, best end
end

-- Only the tied players roll again, on the same range
function Roll.RerollTie()
  local names, best = Roll.Tie()
  if not names then return end
  local before = { rolls = state.rolls, byName = state.byName }
  local spec, original = best.spec, state.original or before
  ResetRolls()
  state.original = original
  state.before, state.tieSpec, state.tied = before, spec, {}
  for _, n in ipairs(names) do state.tied[n] = true end
  Open(("Tie for %s: %s roll again - /roll %d"):format(state.link, table.concat(names, " and "), spec == "MS" and 100 or 99))
end

-- sure = true skips the question about throwing away rolls
function Roll.Start(sure)
  if LL.Shadow.Blocks("Roll in QuickRoll.") then return end
  if not state.link then return LL.Print("Load an item first: drag it onto the window, or press Roll on the Loot tab.") end
  if state.active then return end
  if LL.db.ledgers[state.ledger.id] ~= state.ledger then return LL.Error("That ledger was deleted. Load the item again.") end
  if not sure and not state.awardedTo and state.timedOutAt and GetTime() - state.timedOutAt < JUST_CLOSED then
    return LL.Log.Add("roll", "Start ignored: the timer had only just ended") -- meant to be Stop
  end
  if sure ~= true and HasRolls() then
    local link, drop = state.link, state.drop
    return LL.Glass.Confirm(("Roll %s again?\n\nThe rolls in the list haven't been awarded and will be thrown away."):format(state.link),
      "Roll again", function()
        if state.link == link and state.drop == drop and HasRolls() and not state.active then Roll.Start(true) end
      end)
  end
  if state.awardedTo then -- the next copy
    local copy = LL.Drops.FindOpen(state.ledger, state.link)
    if not copy then
      return LL.Print(("No more %s to roll. If you have another, add it on the Loot tab first."):format(state.link))
    end
    state.drop, state.givePlus = copy, true
  end
  ResetRolls()
  Open(("Roll for %s - %s"):format(state.link, HOW_TO_ROLL))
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
  if state.tied and not state.tied[name] then
    LL.Log.Add("roll", "ignored", name, roll, "- not in the tie")
    return
  end
  local spec = low == 1 and SPEC_BY_HIGH[high] or nil
  if state.tieSpec and spec ~= state.tieSpec then spec = nil end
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
  if LL.Shadow.Blocks("Award in QuickRoll.") then return end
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
      return LL.Print("Tie between " .. table.concat(names, ", ") .. ". Press Re-roll tie, or click a name in the list and Award.")
    end
    winner = names[1]
  end
  local r = state.byName[winner]
  local plus = state.givePlus and r.spec == "MS"

  local d = state.drop
  if not (LL.Drops.Valid(L, d) and d.status == "open") then
    local listed = d ~= nil
    d = LL.Drops.FindOpen(L, state.link)
    if not d and listed then
      return LL.Error("That item isn't undecided any more. Undo it on the Loot tab first.")
    end
    if not d then -- rolled without being on the Loot tab, maybe straight off the corpse
      d = LL.Drops.Add(L, state.link, true)
      d.notLooted = not LL.Trade.InBags(d.itemID) or nil
    end
  end
  state.drop, state.awardedTo = d, winner
  if not LL.Drops.Award(L, d, winner, r.class, r.roll, r.spec, plus) then
    state.awardedTo = nil
    return LL.Error("Couldn't record the award. Load the item again.")
  end
  Announce(("%s wins %s (%s)%s"):format(winner, state.link, Describe(r),
    plus and (" - now at +" .. LL.Drops.Plus(L, winner)) or ""), true)
  LL.Trade.Open(winner, state.link)
end

-- The Loot tab took this award back: the rolls stand, so someone else can have it
function Roll.Undone(d)
  if state.drop ~= d or not state.awardedTo or state.active then return end
  state.awardedTo, state.selected = nil, nil
  if state.original then -- decided by a tie re-roll: show everyone who rolled again
    state.rolls, state.byName = state.original.rolls, state.original.byName
    state.tied, state.tieSpec, state.before, state.original = nil, nil, nil, nil
  end
end

-- Shadow mode: collect the rolls of a roll-off that another addon runs
function Roll.Watch(link, ledger)
  Roll.Unwatch()
  state.link, state.ledger = link, ledger
  state.drop = LL.Drops.FindOpen(ledger, link)
  state.active, state.warnedSecret, state.warnedNames = true, false, false
  LL.Log.Add("roll", "watching", link, "on", ledger.name)
  LL.Refresh()
end

function Roll.Unwatch()
  state.active = false
  StopTicker()
  state.link, state.ledger, state.drop = nil, nil, nil
  ResetRolls()
end

function Roll.AskClear()
  if LL.Shadow.Blocks() then return end
  if not state.active and not HasRolls() then return Roll.Clear() end
  local link = state.link
  LL.Glass.Confirm(("The rolls for %s haven't been awarded. Throw them away?"):format(link), "Throw away",
    function() if state.link == link then Roll.Clear() end end)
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
    state.hidden = true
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
