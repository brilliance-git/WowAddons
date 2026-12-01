-- BiS Tracker: troubleshooting log.
--   /bis log      open a copyable log window (Ctrl+A, Ctrl+C)
--   /bis verbose  also echo each log line to chat
-- Saved in SavedVariables (BisTrackerDB.log; the previous session in
-- BisTrackerDB.logPrev), so it survives /reload and logging out.
--
-- Besides the log lines, every hook into Blizzard code calls Log.Mark(name)
-- when it runs. If the game blocks an action, the blocked line lists which of
-- our hooks ran just before, which points at the one to blame.

local ADDON, ns = ...
local Log = {}
ns.Log = Log

local MAX = 500
Log.lines = {}
Log.marks = {}     -- [hook name] = { t = GetTime(), n = times run, combat = bool }

local function now() return (GetTime and GetTime()) or 0 end

local function stamp()
  return (date and date("%H:%M:%S") or "") .. string.format(" t=%.2f", now())
end

-- Any values -> one readable string (tables shallowly).
function Log.Fmt(...)
  local parts = {}
  for i = 1, select("#", ...) do
    local v = select(i, ...)
    if type(v) == "table" then
      local inner, n = {}, 0
      for k, x in pairs(v) do
        n = n + 1
        if n > 12 then inner[#inner + 1] = "..."; break end
        inner[#inner + 1] = tostring(k) .. "=" .. (type(x) == "table" and "{...}" or tostring(x))
      end
      parts[#parts + 1] = "{" .. table.concat(inner, ",") .. "}"
    elseif type(v) == "string" then
      parts[#parts + 1] = (v:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h(.-)|h", "%1"))
    else
      parts[#parts + 1] = tostring(v)
    end
  end
  return table.concat(parts, " ")
end

function Log.Add(tag, ...)
  local line = stamp() .. " [" .. tag .. "] " .. Log.Fmt(...)
  local lines = Log.lines
  lines[#lines + 1] = line
  while #lines > MAX do table.remove(lines, 1) end
  if BisTrackerDB and BisTrackerDB.verbose and DEFAULT_CHAT_FRAME then
    DEFAULT_CHAT_FRAME:AddMessage("|cff888888BiS " .. line .. "|r")
  end
  if Log.viewer and Log.viewer:IsShown() then Log.FillViewer() end
end

-- What the addon is doing right now during startup (nil once it's done);
-- blocked-action lines include it.
Log.step = nil
function Log.Step(name) Log.step = name end

-- A hook into Blizzard code ran. Cheap: no string building.
function Log.Mark(name)
  local m = Log.marks[name]
  if not m then m = { n = 0 }; Log.marks[name] = m end
  m.t, m.n = now(), m.n + 1
  m.combat = InCombatLockdown and InCombatLockdown() or false
end

-- "tooltipUnit 0.02s ago (in combat), highlightBags 1.30s ago" for hooks run
-- in the last `within` seconds, most recent first.
function Log.RecentMarks(within)
  local t, list = now(), {}
  for name, m in pairs(Log.marks) do
    if m.t and t - m.t <= within then list[#list + 1] = { name = name, ago = t - m.t, combat = m.combat } end
  end
  table.sort(list, function(a, b) return a.ago < b.ago end)
  local out = {}
  for _, e in ipairs(list) do
    out[#out + 1] = string.format("%s %.2fs ago%s", e.name, e.ago, e.combat and " (in combat)" or "")
  end
  return #out > 0 and table.concat(out, ", ") or "none"
end

-- Wrap a hook so an error in it is logged (once per hook per session, with
-- the message also printed) instead of breaking the Blizzard code it hooks.
local reported = {}
function Log.Guard(name, fn)
  return function(...)
    Log.Mark(name)
    local ok, err = pcall(fn, ...)
    if not ok then
      Log.Add("error", name, err)
      if not reported[name] then
        reported[name] = true
        if DEFAULT_CHAT_FRAME then
          DEFAULT_CHAT_FRAME:AddMessage("|cffffd100BiS Tracker|r: |cffff4040error in " .. name
            .. "|r (logged; /bis log to copy it): " .. tostring(err))
        end
      end
    end
  end
end

-- Called when SavedVariables load: keep last session's log, start a fresh
-- one that includes anything logged before the DB existed.
function Log.Attach(db)
  if type(db.log) == "table" then db.logPrev = db.log end
  db.log = Log.lines
end

---------------------------------------------------------------------------
-- Viewer
---------------------------------------------------------------------------

function Log.FillViewer()
  local text = table.concat(Log.lines, "\n")
  Log.edit:SetText(text)
  Log.edit:SetCursorPosition(#text)
end

function Log.Show()
  if not Log.viewer then
    local f = CreateFrame("Frame", "BisTrackerLogFrame", UIParent, "BasicFrameTemplateWithInset")
    f:SetSize(660, 440)
    f:SetPoint("CENTER", 0, 40)
    f:SetFrameStrata("DIALOG")
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    tinsert(UISpecialFrames, "BisTrackerLogFrame")

    local title = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    title:SetPoint("TOP", 0, -5)
    title:SetText("BiS Tracker log - Ctrl+A then Ctrl+C to copy")

    local sf = CreateFrame("ScrollFrame", "BisTrackerLogScroll", f, "UIPanelScrollFrameTemplate")
    sf:SetPoint("TOPLEFT", 12, -30)
    sf:SetPoint("BOTTOMRIGHT", -32, 36)

    local eb = CreateFrame("EditBox", nil, sf)
    eb:SetMultiLine(true)
    eb:SetAutoFocus(false)
    eb:SetFontObject(ChatFontNormal)
    eb:SetWidth(610)
    eb:SetScript("OnEscapePressed", function() f:Hide() end)
    sf:SetScrollChild(eb)
    Log.edit = eb

    local clear = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    clear:SetSize(80, 22)
    clear:SetPoint("BOTTOMLEFT", 12, 8)
    clear:SetText("Clear")
    clear:SetScript("OnClick", function() wipe(Log.lines); Log.FillViewer() end)

    local snap = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    snap:SetSize(120, 22)
    snap:SetPoint("LEFT", clear, "RIGHT", 6, 0)
    snap:SetText("Add snapshot")
    snap:SetScript("OnClick", function() ns.Core.Snapshot() end)

    local prev = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    prev:SetSize(150, 22)
    prev:SetPoint("LEFT", snap, "RIGHT", 6, 0)
    prev:SetText("Show last session")
    prev:SetScript("OnClick", function()
      local p = BisTrackerDB and BisTrackerDB.logPrev
      Log.edit:SetText(p and table.concat(p, "\n") or "(no previous session log)")
    end)

    Log.viewer = f
  end
  Log.viewer:Show()
  Log.FillViewer()
end
