local _, LL = ...
local CreateFrame = LL.Log.CreateFrame   -- scripts on our frames log their errors
local C_Timer = LL.Log.Timer

---------------------------------------------------------------------------
-- Shadow mode (/ll shadow on). You run the raid with QuickRoll and RaidPot;
-- LootLedger only watches, runs its own rules on what it sees, and notes where
-- it agrees and where it doesn't. It sends no chat, whispers, trades or mail:
-- Roll, Trade and Payout check LL.db.shadow before anything leaves the addon.
--
-- What really happened is what gets recorded. If you gave an item to someone
-- LootLedger wouldn't have picked, they still get the award and the +1, so one
-- difference doesn't throw off the rest of the night.
--
-- L.shadow = { since, entries = { { ts, kind, verdict, text, detail } },
--              sold = { [item] = { count, net } } }   (RaidPot's sales since then)
-- verdict: "ok", "rule" (differs because of a rule QuickRoll doesn't have),
-- "hand" (you picked someone yourself), "check", "unknown".
---------------------------------------------------------------------------
local Shadow = {}
LL.Shadow = Shadow

local MIRROR_EVERY = 2 -- seconds between looks at RaidPot's ledgers
local LABEL = {
  ok = "|cff33ff33Match|r", rule = "|cff33ccffExpected|r", hand = "|cffffd100Your call|r",
  check = "|cffff5555Check|r", unknown = "|cff888888Not seen|r",
}
Shadow.LABEL = LABEL

local function On() return LL.db and LL.db.shadow or false end

local function Book(L)
  if not L.shadow then L.shadow = { since = time(), entries = {}, sold = {} } end
  return L.shadow
end

local function Note(L, kind, verdict, text, detail)
  LL.Log.Add("shadow", kind, verdict, text)
  if not L then return end
  local e = { ts = time(), kind = kind, verdict = verdict, text = text, detail = detail }
  table.insert(Book(L).entries, e)
  LL.Refresh()
  return e
end

---------------------------------------------------------------------------
-- Rolls. QuickRoll's own announcements say when a roll opens and closes and who
-- won. They're read as it sends them, so the game hiding chat doesn't matter.
---------------------------------------------------------------------------
local taken = {}  -- winners already given a copy from the roll being watched
local last        -- { L, drop, entry } of the last award seen

local function Describe(r)
  if r.spec == "MS" then return ("%s (MS %d, +%d)"):format(r.name, r.roll, r.plus or 0) end
  return ("%s (%s %d)"):format(r.name, r.spec or "wrong range", r.roll)
end

local function Names(list)
  local out = {}
  for _, r in ipairs(list) do out[#out + 1] = r.name end
  return table.concat(out, ", ")
end

-- Valid rolls still in the running, in LootLedger's order; everyone tied for first
-- by its rule, and everyone tied for first if +1s didn't count (QuickRoll's rule)
local function Standing()
  local open, first, raw = {}, {}, {}
  LL.Roll.Sort()
  for _, r in ipairs(LL.Roll.state.rolls) do
    if r.spec and not taken[r.name] then open[#open + 1] = r end
  end
  local best, high = open[1], nil
  for _, r in ipairs(open) do
    if r.spec == best.spec then
      if r.roll == best.roll and (r.spec ~= "MS" or r.plus == best.plus) then first[#first + 1] = r end
      if not high or r.roll > high then raw, high = { r }, r.roll
      elseif r.roll == high then raw[#raw + 1] = r end
    end
  end
  return first, raw
end

local function AllRolls()
  local out = {}
  for _, r in ipairs(LL.Roll.state.rolls) do out[#out + 1] = Describe(r) end
  return #out > 0 and "Rolls read: " .. table.concat(out, ", ") or "No rolls read."
end

local function Find(name)
  for _, r in ipairs(LL.Roll.state.rolls) do
    if LL.Util.SameName(r.name, name) then return r end
  end
end

-- roll and spec are what QuickRoll announced; nil if it named no roll
local function Judge(item, winner, roll, spec)
  if LL.Roll.state.hidden then
    return "unknown", ("%s to %s: the game hid some rolls, so this couldn't be checked."):format(item, winner)
  end
  local r = Find(winner)
  if roll and not r then
    return "check", ("%s to %s: QuickRoll read a roll of %d, LootLedger read none from them."):format(item, winner, roll)
  end
  if roll and (r.roll ~= roll or r.spec ~= spec) then
    return "check", ("%s to %s: QuickRoll read %s %d, LootLedger read %s."):format(item, winner, spec or "wrong range", roll, Describe(r))
  end
  local first, raw = Standing()
  if not r or not first[1] then
    return "hand", ("%s to %s: picked by you, without a valid roll."):format(item, winner)
  end
  local function Has(list) for _, x in ipairs(list) do if x == r then return true end end end
  if Has(first) then
    if #first == 1 then return "ok", ("%s to %s: LootLedger picks the same."):format(item, Describe(r)) end
    return "rule", ("%s to %s: a tie (%s). LootLedger has the tied players roll again."):format(item, Describe(r), Names(first))
  end
  if Has(raw) then
    return "rule", ("%s to %s: LootLedger picks %s, who has fewer +1s."):format(item, Describe(r),
      #first == 1 and Describe(first[1]) or "between " .. Names(first))
  end
  return "hand", ("%s to %s: you picked them. LootLedger's first is %s."):format(item, Describe(r), Describe(first[1]))
end

-- The chat fallback has no link, so find the item by its name
local function LinkFor(L, text)
  local link = LL.FindItemLink(text)
  if link then return link end
  local name = LL.ItemNameFromLink(text)
  for _, d in ipairs(L and name and L.drops or {}) do if d.name == name then return d.link end end
end

local function OnStart(text)
  local L = LL.RaidLedger()
  taken = {}
  if not L then
    LL.Roll.Unwatch()
    return LL.Print("|cffff9933Shadow: no ledger is dated today, so this roll isn't checked.|r Start one in RaidPot, or with /ll new <group name>.")
  end
  local link = LinkFor(L, text)
  if not link then
    LL.Roll.Unwatch()
    return Note(L, "roll", "unknown", text .. ": couldn't tell which item was rolled.")
  end
  LL.Roll.Watch(link, L)
end

-- QuickRoll says who was highest; that checks how both read the rolls, +1s aside
local function OnClose(rest)
  local state = LL.Roll.state
  if not state.active then return end
  LL.Roll.Stop(true)
  if state.hidden then return end
  local _, raw = Standing()
  local theirs = {}
  local one, tied = rest:match(" %- highest: (.+) %(%u%u %d+%)$"), rest:match(" %- TIE at %u%u %d+: (.+)%. Pick one")
  for n in (one or tied or ""):gmatch("[^,]+") do theirs[LL.NameKey(n)] = true end
  local same, n = true, 0
  for _, r in ipairs(raw) do same = same and theirs[LL.NameKey(r.name)] end
  for _ in pairs(theirs) do n = n + 1 end
  if not same or n ~= #raw then
    Note(state.ledger, "roll", "check", ("%s: the highest roll was %s for QuickRoll, %s for LootLedger."):format(
      state.link, one or tied or "nobody", #raw > 0 and Names(raw) or "nobody"), AllRolls())
  end
end

local function OnWin(winner, text, roll, spec)
  local state = LL.Roll.state
  local L = state.ledger or LL.RaidLedger()
  local link = LinkFor(L, text)
  if not L or not link then return Note(L, "roll", "unknown", ("%s to %s: couldn't be matched to a ledger item."):format(text, winner)) end
  if state.active then LL.Roll.Stop(true) end
  local id = link:match("item:(%d+)")
  local watched = state.link and state.link:match("item:(%d+)") == id

  -- Awarded again without a new roll: another copy if there is one, otherwise you changed your mind
  local copy = LL.Drops.FindOpen(L, link) or LL.Drops.FindMirrored(L, link)
  if watched and state.awardedTo and not copy and last and last.L == L and last.drop.itemID == tonumber(id) then
    taken[last.drop.winner or ""] = nil
    for i, e in ipairs(Book(L).entries) do if e == last.entry then table.remove(Book(L).entries, i) break end end
    LL.Log.Add("shadow", "award changed from", last.drop.winner, "to", winner)
    LL.Drops.Undo(L, last.drop)
    copy = last.drop
  end

  local verdict, why
  if watched then verdict, why = Judge(link, winner, roll, spec)
  else verdict, why = "unknown", ("%s to %s: LootLedger didn't see this roll start."):format(link, winner) end
  local entry = Note(L, "roll", verdict, why, watched and AllRolls() or nil)

  if not copy then
    local listed = LL.Drops.Listed(L, link)
    copy = LL.Drops.Add(L, link, true)
    if listed or LL.Trade.InBags(copy.itemID) then
      Note(L, "loot", "check", link .. (listed and " was awarded more often than LootLedger saw it looted." or " is in your bags, but LootLedger never saw it looted."))
    else
      copy.notLooted = true -- rolled off the corpse: checked in the report
    end
  end
  local r = watched and Find(winner)
  LL.Drops.Award(L, copy, r and r.name or LL.Util.FullName(winner) or winner, r and r.class, roll, spec, spec == "MS")
  if watched then
    taken[copy.winner] = true
    state.drop, state.awardedTo = copy, copy.winner
  end
  last = { L = L, drop = copy, entry = entry }
  LL.Refresh()
end

-- QuickRoll's wording; see Announce in QuickRoll.lua
local function OnSaid(msg)
  if type(msg) ~= "string" then return end
  local item = msg:match("^Roll for (.+) %- MS /roll 100, OS /roll 99")
  if item then return OnStart(item) end
  local rest = msg:match("^Rolling closed for (.+)$")
  if rest then return OnClose(rest) end
  local who, what, roll, spec = msg:match("^(.-) wins (.+) with a (%d+)(.*)!$")
  if who and what:find("[", 1, true) then return OnWin(who, what, tonumber(roll), spec:match("%((%u%u)%)")) end
  who, what = msg:match("^(.-) is awarded (.+)$")
  if who and what:find("[", 1, true) then return OnWin(who, what) end
end

local CHANNELS = { RAID = true, RAID_WARNING = true, PARTY = true }
if SendChatMessage then
  hooksecurefunc("SendChatMessage", LL.Log.Guard("Shadow.OnSaid", function(msg, channel)
    if On() and LL.QuickRollLoaded() and CHANNELS[channel] then OnSaid(msg) end
  end))
end

---------------------------------------------------------------------------
-- Trades you complete. given = { [itemID] = count }, or nil if it wasn't seen;
-- owed = what the partner was still owed before this trade.
---------------------------------------------------------------------------
local function LedgerItem(itemID)
  local list = LL.Ledgers(true)
  for i = #list, 1, -1 do
    for _, d in ipairs(list[i].drops) do if d.itemID == itemID then return list[i], d end end
  end
end

function Shadow.OnTrade(partner, given, owed)
  if not On() then return end
  if not partner or not given then
    if #LL.Trade.Owed(partner) > 0 then
      Note(LL.RaidLedger(), "trade", "unknown", ("A trade%s: the game hid what changed hands."):format(partner and " with " .. partner or ""))
    end
    return
  end
  local due = {}
  for _, d in ipairs(owed) do due[d.itemID] = (due[d.itemID] or 0) + 1 end
  for id, n in pairs(given) do
    local L, d = LedgerItem(id)
    if L then
      local want = due[id] or 0
      if n <= want then
        Note(L, "trade", "ok", ("%s x%d given to %s, who won it."):format(d.link, n, partner))
      elseif want > 0 then
        Note(L, "trade", "check", ("%s x%d given to %s, who won only %d."):format(d.link, n, partner, want))
      else
        local others = {}
        for _, o in ipairs(LL.Trade.Owed()) do if o.itemID == id then others[#others + 1] = o.winner end end
        Note(L, "trade", "check", ("%s x%d given to %s, who isn't owed one%s."):format(d.link, n, partner,
          #others > 0 and " (owed to " .. table.concat(others, ", ") .. ")" or ""))
      end
    end
  end
end

---------------------------------------------------------------------------
-- RaidPot. Its items, roster and income are copied over as you change them, so
-- both work from the same facts. Sales are NOT copied: LootLedger credits those
-- itself, and the two are compared. RaidPot's data is only read.
---------------------------------------------------------------------------
local function CopyItems(L, old)
  local rows, changed = {}, false
  for _, it in ipairs(L.items) do
    local key = tostring(it.itemID) .. "|" .. tostring(it.name)
    rows[key] = rows[key] or {}
    table.insert(rows[key], it)
  end
  for _, src in ipairs(old.items or {}) do
    local key = tostring(src.itemID) .. "|" .. tostring(src.name)
    local it = rows[key] and table.remove(rows[key], 1)
    if not it then
      it = LL.Util.PlainCopy(src)
      it.qty, it.sold, it.net = 0, 0, 0
      L.items[#L.items + 1] = it
    end
    it.fromRaidPot = true
    local more = (src.qty or 0) - (it.qty or 0)
    if more ~= 0 or (it.kept or false) ~= (src.kept or false) then
      it.qty, it.kept, changed = src.qty or 0, src.kept or false, true
      -- Added to RaidPot's pot: that decides the same loot here
      for _, d in ipairs(L.drops) do
        if more > 0 and d.status == "open" and d.itemID == it.itemID and d.name == it.name then
          d.status, d.mirrored = "pot", true
          more = more - 1
        end
      end
    end
  end
  for _, left in pairs(rows) do
    for _, it in ipairs(left) do
      if it.fromRaidPot and (it.sold or 0) == 0 then
        for i, x in ipairs(L.items) do if x == it then table.remove(L.items, i) break end end
        LL.Drops.LeftPot(L, it)
        changed = true
      end
    end
  end
  return changed
end

local function CopyRoster(L, old)
  local changed = false
  for _, m in ipairs(old.roster or {}) do
    local mine = LL.FindMember(L, m.name)
    if not mine then
      mine = LL.Util.PlainCopy(m)
      mine.paid = 0 -- what they were paid is checked below
      L.roster[#L.roster + 1] = mine
      changed = true
    end
    if (mine.keep or false) ~= (m.keep or false) then mine.keep, changed = m.keep or false, true end
  end
  for i = #L.roster, 1, -1 do
    local m, there = L.roster[i], false
    for _, x in ipairs(old.roster or {}) do there = there or LL.Util.SameName(x.name, m.name) end
    if not there and (m.paid or 0) == 0 then table.remove(L.roster, i) changed = true end
  end
  return changed
end

-- Each payout RaidPot made, against what LootLedger says that player was owed
local function CheckPayouts(L, old)
  local new = LL.Import.NewPayouts(L, old)
  for _, p in ipairs(new) do
    local m = LL.FindMember(L, p.to)
    local owed = m and LL.Owed(L, m) or 0
    local verdict = owed == p.amount and "ok" or "check"
    local entries = Book(L).entries
    local e = entries[#entries]
    if e and e.kind == "pay" and e.verdict == verdict and e.paid == p.amount and e.owed == owed then
      e.n, e.detail = e.n + 1, e.detail .. ", " .. p.to
    else
      e = Note(L, "pay", verdict, "", "Paid: " .. p.to)
      e.n, e.paid, e.owed = 1, p.amount, owed
    end
    e.text = verdict == "ok" and ("%d paid %s: the same as LootLedger."):format(e.n, LL.Money(p.amount))
      or ("%d paid %s by RaidPot, but LootLedger says %s."):format(e.n, LL.Money(p.amount), LL.Money(owed))
    LL.Import.TakePayout(L, p)
  end
  return #new > 0
end

function Shadow.Mirror()
  if not On() then return end
  if LL.Import.HasNew() then LL.Import.New() end
  for _, p in ipairs(LL.Import.Pairs()) do
    local L, old = p.L, p.old
    if L.shadow then
      local a, b = CopyItems(L, old), CopyRoster(L, old)
      local adjust = 0
      for _, x in ipairs(L.adjust) do adjust = adjust + x.amount end
      for _, x in ipairs(old.adjust or {}) do adjust = adjust - x.amount end
      local c = adjust ~= 0 or #L.adjust ~= #(old.adjust or {})
      if c then L.adjust = LL.Util.PlainCopy(old.adjust or {}) end
      local sold = {}
      for _, s in ipairs(old.sales or {}) do
        if (s.ts or 0) >= L.shadow.since then
          local t = sold[s.item] or { count = 0, net = 0 }
          t.count, t.net = t.count + (s.count or 1), t.net + (s.net or 0)
          sold[s.item] = t
        end
      end
      L.shadow.sold = sold
      local bank = LL.Import.TakeBank(L, old) -- before the payouts are checked
      local d = CheckPayouts(L, old)
      if a or b or c or d or bank then LL.Refresh() end
    else
      Book(L) -- copied from RaidPot since the last look
    end
  end
end

C_Timer.NewTicker(MIRROR_EVERY, function() Shadow.Mirror() end)

---------------------------------------------------------------------------
-- The report
---------------------------------------------------------------------------
-- Everything noted, then what can only be told by comparing the ledgers now
function Shadow.Lines(L)
  local out = {}
  if not (L and L.shadow) then return out end
  for _, e in ipairs(L.shadow.entries) do out[#out + 1] = e end
  local function Add(kind, verdict, text, detail) out[#out + 1] = { kind = kind, verdict = verdict, text = text, detail = detail } end

  if L.importedFrom then
    local mine, names = {}, {}
    for _, s in ipairs(L.sales) do
      if (s.ts or 0) >= L.shadow.since then
        local t = mine[s.item] or { count = 0, net = 0 }
        t.count, t.net = t.count + (s.count or 1), t.net + (s.net or 0)
        mine[s.item] = t
      end
    end
    for n in pairs(mine) do names[#names + 1] = n end
    for n in pairs(L.shadow.sold) do if not mine[n] then names[#names + 1] = n end end
    table.sort(names)
    for _, n in ipairs(names) do
      local a, b = mine[n] or { count = 0, net = 0 }, L.shadow.sold[n] or { count = 0, net = 0 }
      if a.net == b.net then
        Add("sale", "ok", ("[%s] x%d sold: +%s in both."):format(n, a.count, LL.Money(a.net)))
      else
        local more = b.count > a.count and a.count > 0
        Add("sale", more and "rule" or "check", ("[%s] sold: RaidPot credits %s (x%d), LootLedger %s (x%d)."):format(
          n, LL.Money(b.net), b.count, LL.Money(a.net), a.count),
          more and "LootLedger only credits as many as the ledger still had; the rest of the stack was yours." or nil)
      end
    end
  end

  for _, d in ipairs(L.drops) do
    if (d.ts or 0) >= L.shadow.since then
      if d.notLooted then Add("loot", "check", d.link .. " was awarded, but LootLedger never saw it looted.") end
      if d.status == "awarded" and not d.delivered then Add("trade", "unknown", ("%s: no trade to %s seen yet."):format(d.link, d.winner)) end
    end
  end
  return out
end

function Shadow.Counts(L)
  local n = { ok = 0, rule = 0, hand = 0, check = 0, unknown = 0 }
  for _, e in ipairs(Shadow.Lines(L)) do n[e.verdict] = n[e.verdict] + 1 end
  return n
end

function Shadow.Summary(L)
  local n = Shadow.Counts(L)
  return ("%d match, %d expected, %d your call, %d to check, %d not seen"):format(n.ok, n.rule, n.hand, n.check, n.unknown)
end

---------------------------------------------------------------------------
-- Switching
---------------------------------------------------------------------------
local function TurnOn()
  LL.SetOption("shadow", true)
  LL.Roll.Unwatch()
  if LL.RaidPotLoaded() then
    -- Start from the same pot, so only what happens from here on is compared
    LL.Import.New()
    LL.Import.Update()
  end
  for _, L in ipairs(LL.Ledgers(true)) do
    if not L.shadow and (L.importedFrom or LL.IsTonight(L)) then Book(L) end
    if L.shadow then L.shadow.since, L.shadow.sold = time(), {} end
  end
  LL.Print("|cff33ccffShadow mode is on.|r Run the raid with QuickRoll and RaidPot; LootLedger only watches. See /ll shadow report.")
  if not LL.QuickRollLoaded() then LL.Print("|cffff9933QuickRoll isn't enabled, so there are no rolls to check.|r") end
  if not LL.RaidPotLoaded() then LL.Print("|cffff9933RaidPot isn't enabled, so sales and payouts can't be compared.|r") end
  LL.Refresh()
end

local function TurnOff()
  Shadow.Mirror()
  LL.Roll.Unwatch()
  LL.SetOption("shadow", false)
  LL.Print("Shadow mode is off. Its notes stay on the Shadow tab.")
end

function Shadow.Command(what)
  what = strlower(strtrim(what or ""))
  local L = LL.Current()
  if what == "on" then
    if On() then return LL.Print("Shadow mode is already on.") end
    if LL.Roll.state.active then return LL.Error("Finish the roll in LootLedger first.") end
    if LL.db.pendingPay then return LL.Error("Answer whether the last payout mail went out first (open a mailbox).") end
    if not LL.RaidPotLoaded() then return TurnOn() end
    LL.Glass.Confirm("Turn on shadow mode?\n\nLootLedger only watches: no chat, trades or mail. Items, sales and roster of ledgers copied from RaidPot are replaced with RaidPot's current ones. Loot, +1s and payouts are kept.",
      "Turn on", TurnOn)
  elseif what == "off" then
    if not On() then return LL.Print("Shadow mode is already off.") end
    TurnOff()
  elseif what == "report" then
    Shadow.Mirror()
    if not (L and L.shadow) then return LL.Print("Nothing has been noted on this ledger.") end
    LL.Print(("Shadow report for %s: %s."):format(L.name, Shadow.Summary(L)))
    LL.ShowShadowTab()
  elseif what == "clear" then
    if L and L.shadow then L.shadow = On() and { since = time(), entries = {}, sold = {} } or nil end
    LL.Print("Shadow notes cleared for this ledger.")
    LL.Refresh()
  elseif what == "" then
    LL.Print("Shadow mode is " .. (On() and "on." or "off.") .. " /ll shadow on | off | report | clear")
  else
    LL.Error("Usage: /ll shadow on | off | report | clear")
  end
end

-- For anything that would act on its own
function Shadow.Blocks(what)
  if not On() then return false end
  LL.Error("Shadow mode is on, so LootLedger only watches. " .. (what or "") .. " Turn it off with /ll shadow off.")
  return true
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function()
  if On() then LL.Print("|cff33ccffShadow mode is on:|r LootLedger only watches. /ll shadow report shows how it compares.") end
end)
