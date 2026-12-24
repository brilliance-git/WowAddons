-- Shared log for all the addons in this repo.
--
-- The master copy is shared/Log.lua. Each addon carries an identical Log.lua, so
-- it still works installed on its own. Edit the master only: scripts/deploy.ps1
-- copies it into every addon that has a Log.lua.
--
--   /alog            one window with every addon's log
--   /<addon> log     the same window, opened on that addon
--   ... log errors | clear | verbose | chat
--
-- In an addon (ns is the addon's private table; Log.lua loads first in the .toc):
--   ns.Log.Attach(db, "/cmd")         once the saved variables have loaded
--   ns.Log.Add("tag", ...)            something happened
--   ns.Log.Warn / ns.Log.Error        same, with a level
--   ns.Log.Debug("tag", ...)          only kept while "log verbose" is on
--   ns.Log.Guard("name", fn)          fn, with errors logged instead of thrown
--   local CreateFrame = ns.Log.CreateFrame   guards every script on those frames
--   local C_Timer = ns.Log.Timer             guards every timer callback
--
-- Saved in the addon's own saved variables: db.log (this session), db.logPrev
-- (the one before) and db.logErrors (errors, kept across sessions with counts).

local ADDON, ns = ...
local Log = {}
ns.Log = Log

local VERSION = 1            -- raise when the window below changes
local MAX_LINES, MAX_ERRORS = 500, 30
local MAX_ALERTS = 3         -- errors announced in chat per session

Log.name = ADDON
Log.lines = {}
Log.errors = {}
Log.errorCount = 0           -- errors this session
Log.marks = {}               -- [hook name] = { t = GetTime(), n = times run, combat = bool }

local db, slash

local function now() return (GetTime and GetTime()) or 0 end

local function stamp()
  return (date and date("%m-%d %H:%M:%S") or "") .. string.format(" t=%.2f", now())
end

-- Forever hides some values from addons in combat ("secret"): they can't be
-- compared, joined or saved.
local function IsSecret(v)
  if not issecretvalue then return false end
  local ok, s = pcall(issecretvalue, v)
  return ok and s == true
end

---------------------------------------------------------------------------
-- Writing
---------------------------------------------------------------------------

local function plain(v)
  if IsSecret(v) then return "<secret>" end
  if type(v) == "string" then
    return (v:gsub("|H.-|h(.-)|h", "%1"):gsub("|cn[^:|]*:", "")
      :gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
  end
  return tostring(v)
end

-- Any values -> one readable string (tables shallowly).
function Log.Fmt(...)
  local parts = {}
  for i = 1, select("#", ...) do
    local v = select(i, ...)
    if not IsSecret(v) and type(v) == "table" then
      local inner, n = {}, 0
      for k, x in pairs(v) do
        n = n + 1
        if n > 12 then inner[#inner + 1] = "..."; break end
        inner[#inner + 1] = plain(k) .. "=" .. ((not IsSecret(x) and type(x) == "table") and "{...}" or plain(x))
      end
      parts[#parts + 1] = "{" .. table.concat(inner, ",") .. "}"
    else
      parts[#parts + 1] = plain(v)
    end
  end
  return table.concat(parts, " ")
end

local lastText, lastLine, lastCount

local function append(level, tag, text)
  local lines = Log.lines
  local body = (level ~= "INFO" and level .. " " or "") .. "[" .. tag .. "] " .. text
  if body == lastText and lines[#lines] == lastLine then
    -- The same line again: count it instead of filling the log.
    lastCount = lastCount + 1
    lastLine = lastLine:gsub(" %(x%d+, last [%d:]+%)$", "")
      .. string.format(" (x%d, last %s)", lastCount, date and date("%H:%M:%S") or "0")
    lines[#lines] = lastLine
  else
    lastText, lastCount, lastLine = body, 1, stamp() .. " " .. body
    lines[#lines + 1] = lastLine
    while #lines > MAX_LINES do table.remove(lines, 1) end
    if db and db.logChat and DEFAULT_CHAT_FRAME then
      DEFAULT_CHAT_FRAME:AddMessage("|cff888888" .. ADDON .. " " .. lastLine:gsub("|", "||") .. "|r")
    end
  end
  local hub = CustomAddonLogs
  if hub and hub.Changed then hub.Changed(Log) end
end

local seen = {}   -- warnings and errors already logged this session -> count

-- Logging must never break the addon doing it.
local function write(level, tag, ...)
  local ok, text = pcall(Log.Fmt, ...)
  if not ok then text = "(couldn't format this entry)" end
  tag = tostring(tag)
  if level == "WARN" or level == "ERROR" then
    local key = level .. tag .. text
    local n = (seen[key] or 0) + 1
    seen[key] = n
    if n > 1 then
      if n ~= 10 and n ~= 100 and n ~= 1000 then return text, n end
      text = text .. " (repeated " .. n .. "x)"
    end
    pcall(append, level, tag, text)
    return text, n
  end
  pcall(append, level, tag, text)
  return text, 1
end

function Log.Add(tag, ...) write("INFO", tag, ...) end
function Log.Warn(tag, ...) write("WARN", tag, ...) end
function Log.Debug(tag, ...) if db and db.logVerbose then write("DEBUG", tag, ...) end end
function Log.IsVerbose() return db ~= nil and db.logVerbose == true end

local alerts = 0

-- An error: logged, kept across sessions, and announced in chat the first time.
local function fail(tag, err, stack)
  Log.errorCount = Log.errorCount + 1
  local _, n = write("ERROR", tag, err)
  local msg = plain(err)
  local entry
  for _, e in ipairs(Log.errors) do
    if e.where == tag and e.msg == msg then entry = e; break end
  end
  local when = date and date("%Y-%m-%d %H:%M:%S") or "?"
  if entry then
    entry.count, entry.last = (entry.count or 1) + 1, when
  else
    Log.errors[#Log.errors + 1] = {
      where = tag, msg = msg, stack = stack and plain(stack) or nil, count = 1,
      first = when, last = when, version = Log.version,
    }
    while #Log.errors > MAX_ERRORS do table.remove(Log.errors, 1) end
  end
  if n == 1 and alerts < MAX_ALERTS and DEFAULT_CHAT_FRAME then
    alerts = alerts + 1
    DEFAULT_CHAT_FRAME:AddMessage("|cffffd100" .. ADDON .. "|r: |cffff4040error in " .. tag
      .. "|r (logged; " .. (slash and slash .. " log" or "/alog") .. " to copy it): " .. msg:gsub("|", "||"))
  end
end

function Log.Error(tag, ...)
  local ok, text = pcall(Log.Fmt, ...)
  pcall(fail, tostring(tag), ok and text or "(couldn't format this error)", debugstack and debugstack(2, 8, 0))
end

---------------------------------------------------------------------------
-- Catching errors
---------------------------------------------------------------------------

-- What the addon is doing right now during startup (nil once it's done);
-- blocked-action lines include it.
Log.step = nil
function Log.Step(name) Log.step = name end

-- A script or hook ran. Cheap: no string building.
function Log.Mark(name)
  local m = Log.marks[name]
  if not m then m = { n = 0 }; Log.marks[name] = m end
  m.t, m.n = now(), m.n + 1
  m.combat = InCombatLockdown and InCombatLockdown() or false
end

-- "tooltipUnit 0.02s ago (in combat), highlightBags 1.30s ago" for what ran in
-- the last `within` seconds, most recent first.
function Log.RecentMarks(within)
  local t, list = now(), {}
  for name, m in pairs(Log.marks) do
    if m.t and t - m.t <= within then list[#list + 1] = { name = name, ago = t - m.t, combat = m.combat } end
  end
  table.sort(list, function(a, b) return a.ago < b.ago end)
  local out = {}
  for i, e in ipairs(list) do
    if i > 8 then break end
    out[#out + 1] = string.format("%s %.2fs ago%s", e.name, e.ago, e.combat and " (in combat)" or "")
  end
  return #out > 0 and table.concat(out, ", ") or "none"
end

local function onError(err)
  return { err = err, stack = debugstack and debugstack(3, 10, 0) or nil }
end

local function finish(name, ok, ...)
  if ok then return ... end
  local e = ...
  if type(e) == "table" then pcall(fail, name, e.err, e.stack) else pcall(fail, name, e) end
end

-- fn with its errors logged under `name`. Returns what fn returns, or nothing
-- after an error.
function Log.Guard(name, fn)
  return function(...)
    Log.Mark(name)
    return finish(name, xpcall(fn, onError, ...))
  end
end

-- An OnUpdate that keeps failing would do so every frame, so it's switched off
-- after this many failures in a row.
local MAX_UPDATE_FAILS = 20

local function guardUpdate(name, fn, stop)
  local fails = 0
  return function(self, ...)
    Log.Mark(name)
    local before = Log.errorCount
    finish(name, xpcall(fn, onError, self, ...))
    if Log.errorCount == before then fails = 0; return end
    fails = fails + 1
    if fails >= MAX_UPDATE_FAILS then
      stop(self)
      Log.Warn(name, "stopped after", fails, "errors in a row")
    end
  end
end

-- CreateFrame, with every script later set on the frame guarded. Secure frames
-- are left alone: writing to them would taint them.
function Log.CreateFrame(kind, name, parent, template, ...)
  local f = CreateFrame(kind, name, parent, template, ...)
  if type(template) == "string" and template:find("Secure") then return f end
  local label = name or kind
  local set, hook = f.SetScript, f.HookScript
  local function wrap(script, fn)
    if type(fn) ~= "function" then return fn end
    local where = label .. ":" .. tostring(script)
    if script == "OnUpdate" then
      return guardUpdate(where, fn, function(self) set(self, "OnUpdate", nil) end)
    end
    return Log.Guard(where, fn)
  end
  f.SetScript = function(self, script, fn) return set(self, script, wrap(script, fn)) end
  f.HookScript = function(self, script, fn, ...) return hook(self, script, wrap(script, fn), ...) end
  return f
end

Log.Timer = {
  After = function(delay, fn) return C_Timer.After(delay, Log.Guard("timer", fn)) end,
  NewTimer = function(delay, fn) return C_Timer.NewTimer(delay, Log.Guard("timer", fn)) end,
  NewTicker = function(delay, fn, times) return C_Timer.NewTicker(delay, Log.Guard("ticker", fn), times) end,
}

-- The game names the addon it blames when it blocks an action. An addon that
-- handles these events itself sets Log.ownsBlocked.
do
  local f = CreateFrame("Frame")
  pcall(f.RegisterEvent, f, "ADDON_ACTION_BLOCKED")
  pcall(f.RegisterEvent, f, "ADDON_ACTION_FORBIDDEN")
  f:SetScript("OnEvent", function(_, event, addon, func)
    if Log.ownsBlocked or IsSecret(addon) or addon ~= ADDON then return end
    Log.Error("blocked", event, func, Log.step and ("during " .. Log.step) or "",
      "| ran in the last 2s:", Log.RecentMarks(2))
  end)
end

---------------------------------------------------------------------------
-- Saving and commands
---------------------------------------------------------------------------

-- Call when the saved variables have loaded: keeps last session's log and starts
-- a fresh one that includes anything logged before.
function Log.Attach(savedDB, slashCommand)
  db, slash = savedDB, slashCommand
  if type(db.log) == "table" and db.log ~= Log.lines then db.logPrev = db.log end
  db.log = Log.lines
  -- Settings from the older, per-addon loggers.
  if db.verbose ~= nil then db.logChat = db.verbose or nil; db.verbose = nil end
  if db.verboseLog ~= nil then db.logVerbose = db.verboseLog or nil; db.verboseLog = nil end
  local early = Log.errors
  Log.errors = type(db.logErrors) == "table" and db.logErrors or {}
  -- Attached twice (the same saved table): don't copy the list into itself.
  if early ~= Log.errors then
    for _, e in ipairs(early) do Log.errors[#Log.errors + 1] = e end
  end
  db.logErrors = Log.errors
  Log.prev = type(db.logPrev) == "table" and db.logPrev or nil

  local meta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
  Log.version = meta and meta(ADDON, "Version") or "?"
  local client, build, _, interface = GetBuildInfo()
  Log.Add("init", ADDON, Log.version, "| client", client, "build", build, "interface", interface,
    "|", UnitName and UnitName("player") or "?")
end

function Log.Clear()
  wipe(Log.lines); wipe(Log.errors); wipe(seen)
  Log.errorCount, alerts = 0, 0
end

function Log.ToggleVerbose()
  if db then db.logVerbose = not db.logVerbose or nil end
  return Log.IsVerbose()
end

function Log.ToggleChat()
  if db then db.logChat = not db.logChat or nil end
  return db ~= nil and db.logChat == true
end

function Log.Show(mode) CustomAddonLogs.Show(ADDON, mode) end   -- mode: nil or "errors"

-- "/<addon> log <rest>"
function Log.Command(rest)
  rest = (rest or ""):lower():match("^%s*(.-)%s*$")
  local say
  if rest == "clear" then
    Log.Clear(); say = "log cleared."
  elseif rest == "verbose" then
    say = "detailed logging " .. (Log.ToggleVerbose() and "on." or "off.")
  elseif rest == "chat" then
    say = "log lines in chat " .. (Log.ToggleChat() and "on." or "off.")
  else
    return Log.Show(rest == "errors" and rest or nil)
  end
  DEFAULT_CHAT_FRAME:AddMessage("|cffffd100" .. ADDON .. "|r: " .. say)
end

---------------------------------------------------------------------------
-- The window: one for all the addons, built by the newest copy of this file
---------------------------------------------------------------------------

CustomAddonLogs = CustomAddonLogs or { version = 0, logs = {}, order = {} }
local hub = CustomAddonLogs
hub.logs[ADDON] = Log
hub.order[#hub.order + 1] = ADDON
table.sort(hub.order)
if hub.version >= VERSION then return end
hub.version = VERSION

local ALL = "All"
local MAX_ALL = 1000
local win
local current, mode = ALL, "log"   -- mode: "log", "prev" or "errors"

local function errorText(log)
  local out = {}
  for i = #log.errors, 1, -1 do
    local e = log.errors[i]
    out[#out + 1] = string.format("%s %s | %s | x%d, first %s, last %s\n%s\n%s", log.name,
      tostring(e.version or "?"), tostring(e.where), e.count or 1, tostring(e.first), tostring(e.last),
      tostring(e.msg), e.stack or "")
  end
  return out
end

local function linesOf(log) return mode == "prev" and (log.prev or {}) or log.lines end

function hub.Text()
  if mode == "errors" then
    local out = {}
    for _, name in ipairs(hub.order) do
      if current == ALL or current == name then
        for _, e in ipairs(errorText(hub.logs[name])) do out[#out + 1] = e end
      end
    end
    return #out > 0 and table.concat(out, "\n") or "No errors logged."
  end
  if current ~= ALL then
    local lines = linesOf(hub.logs[current])
    return #lines > 0 and table.concat(lines, "\n") or "(nothing logged)"
  end
  -- Every addon in one timeline, by the game clock in each line. Lines without
  -- one (logs from before this version) stay with the line before them.
  local rows = {}
  for _, name in ipairs(hub.order) do
    local t = 0
    for _, line in ipairs(linesOf(hub.logs[name])) do
      t = tonumber(tostring(line):match("t=(%d+%.?%d*)")) or t
      rows[#rows + 1] = { t = t, i = #rows, text = name .. " | " .. tostring(line) }
    end
  end
  table.sort(rows, function(a, b) if a.t ~= b.t then return a.t < b.t end return a.i < b.i end)
  local out = {}
  for i = math.max(1, #rows - MAX_ALL + 1), #rows do out[#out + 1] = rows[i].text end
  return #out > 0 and table.concat(out, "\n") or "(nothing logged)"
end

local function selected()
  local out = {}
  for _, name in ipairs(hub.order) do
    if current == ALL or current == name then out[#out + 1] = hub.logs[name] end
  end
  return out
end

function hub.Fill()
  if not win then return end
  win.edit:SetText(hub.Text())
  win.edit:SetCursorPosition(mode == "errors" and 0 or #win.edit:GetText())
  local names = { ALL }
  for _, name in ipairs(hub.order) do names[#names + 1] = name end
  for i, name in ipairs(names) do
    local b = win.tabs[i]
    if not b then
      b = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
      b:SetSize(150, 22)
      b:SetPoint("TOPLEFT", 12, -32 - (i - 1) * 25)
      b:SetScript("OnClick", function(self) current = self.addon; hub.Fill() end)
      win.tabs[i] = b
    end
    b.addon = name
    local n = name ~= ALL and hub.logs[name].errorCount or 0
    b:SetText(name .. (n > 0 and " |cffff4040(" .. n .. ")|r" or ""))
    b:SetEnabled(name ~= current)
  end
  win.now:SetEnabled(mode ~= "log")
  win.prev:SetEnabled(mode ~= "prev")
  win.errors:SetEnabled(mode ~= "errors")
  local snap = false
  for _, log in ipairs(selected()) do snap = snap or log.snapshot ~= nil end
  win.snap:SetEnabled(snap)
end

local function build()
  local f = CreateFrame("Frame", "CustomAddonLogsFrame", UIParent, "BasicFrameTemplateWithInset")
  f:SetSize(860, 480)
  f:SetPoint("CENTER", 0, 40)
  f:SetFrameStrata("DIALOG")
  f:SetClampedToScreen(true)
  f:SetMovable(true)
  f:EnableMouse(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving)
  f:SetScript("OnDragStop", f.StopMovingOrSizing)
  tinsert(UISpecialFrames, "CustomAddonLogsFrame")   -- Escape closes it
  f.tabs = {}

  local title = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  title:SetPoint("TOP", 0, -5)
  title:SetText("Addon logs - click the text, then Ctrl+A and Ctrl+C to copy")

  local sf = CreateFrame("ScrollFrame", "CustomAddonLogsScroll", f, "UIPanelScrollFrameTemplate")
  sf:SetPoint("TOPLEFT", 172, -32)
  sf:SetPoint("BOTTOMRIGHT", -32, 38)
  local eb = CreateFrame("EditBox", nil, sf)
  eb:SetMultiLine(true)
  eb:SetAutoFocus(false)
  eb:SetFontObject(ChatFontNormal)
  eb:SetWidth(640)
  eb:SetScript("OnEscapePressed", function() f:Hide() end)
  sf:SetScrollChild(eb)
  f.edit = eb

  local last
  local function button(text, width, onClick)
    local b = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    b:SetSize(width, 22)
    if last then b:SetPoint("LEFT", last, "RIGHT", 6, 0) else b:SetPoint("BOTTOMLEFT", 172, 9) end
    b:SetText(text)
    b:SetScript("OnClick", onClick)
    last = b
    return b
  end
  f.now = button("This session", 110, function() mode = "log"; hub.Fill() end)
  f.prev = button("Last session", 110, function() mode = "prev"; hub.Fill() end)
  f.errors = button("Errors", 80, function() mode = "errors"; hub.Fill() end)
  f.snap = button("Add snapshot", 110, function()
    for _, log in ipairs(selected()) do
      if log.snapshot then log.Guard("snapshot", log.snapshot)() end
    end
    mode = "log"
    hub.Fill()
  end)
  f.clear = button("Clear", 80, function()
    for _, log in ipairs(selected()) do log.Clear() end
    hub.Fill()
  end)
  f:Hide()
  return f
end

-- Refresh an open window, but not while text is being selected for copying.
local queued
function hub.Changed(log)
  if queued or not win or not win:IsShown() then return end
  if current ~= ALL and hub.logs[current] ~= log then return end
  queued = true
  C_Timer.After(0.3, function()
    queued = nil
    if win:IsShown() and mode == "log" and not win.edit:HasFocus() then hub.Fill() end
  end)
end

function hub.Show(name, startMode)
  win = win or build()
  current, mode = name and hub.logs[name] and name or ALL, startMode or "log"
  win:Show()
  hub.Fill()
end

SLASH_CUSTOMADDONLOGS1 = "/alog"
SlashCmdList.CUSTOMADDONLOGS = function(msg)
  msg = (msg or ""):lower():match("^%s*(.-)%s*$")
  local pick
  for _, name in ipairs(hub.order) do
    if msg ~= "" and name:lower():find(msg, 1, true) then pick = pick or name end
  end
  hub.Show(pick, msg == "errors" and msg or nil)
end
