-- BiS Tracker: settings panel, docked to the right of the main window.
-- Opened with the Options button in the window's title bar, /bis options,
-- or Game Menu > Options > AddOns > BiS Tracker. Everything here also has a
-- slash command (/bis lists them).

local ADDON, ns = ...
local CreateFrame = ns.Log.CreateFrame   -- scripts on our frames log their errors
local Options = {}
ns.Options = Options

local Glass = ns.Glass
local panel
local controls = {}
local W = 300

local function db() return BisTrackerDB end

local function label(parent, text, y, font)
  local fs = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
  fs:SetPoint("TOPLEFT", parent, "TOPLEFT", 14, y)
  fs:SetWidth(W - 28)
  fs:SetJustifyH("LEFT")
  fs:SetText(text)
  return fs
end

local function heading(parent, text, y)
  local fs = label(parent, text, y, "GameFontNormal")
  local line = parent:CreateTexture(nil, "BORDER")
  line:SetColorTexture(1, 1, 1, 0.10)
  line:SetPoint("TOPLEFT", parent, "TOPLEFT", 14, y - 15)
  line:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -14, y - 15)
  line:SetHeight(1)
  return fs
end

-- Checkbox bound to a value: get() -> bool, set(bool) applies it.
local function check(parent, text, y, get, set, tip)
  local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
  cb:SetSize(22, 22)
  cb:SetPoint("TOPLEFT", parent, "TOPLEFT", 10, y)
  local fs = cb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  fs:SetPoint("LEFT", cb, "RIGHT", 2, 0)
  fs:SetWidth(W - 50)
  fs:SetJustifyH("LEFT")
  fs:SetText(text)
  cb:SetScript("OnClick", function(self) set(self:GetChecked() and true or false); Options.Refresh() end)
  if tip then
    cb:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:AddLine(text, 1, 1, 1)
      GameTooltip:AddLine(tip, nil, nil, nil, true)
      GameTooltip:Show()
    end)
    cb:SetScript("OnLeave", function() GameTooltip:Hide() end)
  end
  controls[#controls + 1] = function() cb:SetChecked(get() and true or false) end
  return cb
end

-- A row of buttons that act like radio buttons: choices = { { value, label } }.
local function choice(parent, y, choices, get, set, w)
  local btns = {}
  local prev
  for _, c in ipairs(choices) do
    local b = Glass.SmallButton(parent, c[2], w or 80, 20)
    if prev then b:SetPoint("LEFT", prev, "RIGHT", 4, 0) else b:SetPoint("TOPLEFT", parent, "TOPLEFT", 14, y) end
    b:SetScript("OnClick", function() set(c[1]); Options.Refresh() end)
    btns[#btns + 1] = { b = b, v = c[1] }
    prev = b
  end
  controls[#controls + 1] = function()
    local cur = get()
    for _, x in ipairs(btns) do Glass.Select(x.b, x.v == cur) end
  end
  return btns
end

local function button(parent, text, x, y, w, onClick)
  local b = Glass.SmallButton(parent, text, w or 120, 20)
  b:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
  b:SetScript("OnClick", onClick)
  return b
end

local function build()
  local main = ns.UI.Frame()
  panel = Glass.Window("BisTrackerOptionsFrame", main, "Options")
  panel:SetSize(W, 500)
  panel:SetPoint("TOPLEFT", main, "TOPRIGHT", 2, 0)
  panel:EnableMouse(true)
  panel:SetFrameStrata(main:GetFrameStrata())

  local y = -32
  heading(panel, "Lists", y); y = y - 22
  label(panel, "Second list:", y - 3);
  local specs = ns.Core.Specs()
  if #specs > 1 then
    local cs = {}
    for _, n in ipairs(specs) do cs[#cs + 1] = { n, n } end
    local row = choice(panel, y, cs, function() return (ns.Core.Spec()) end, function(v) ns.Core.SetSpec(v) end, 60)
    row[1].b:ClearAllPoints()
    row[1].b:SetPoint("TOPLEFT", panel, "TOPLEFT", 100, y)
    y = y - 26
    label(panel, "Ordered for:", y - 3)
    local st = choice(panel, y, { { "raid", "Raid" }, { "prebis", "Pre-raid" } },
      function() return db().stage end, function(v) ns.Core.SetStage(v) end, 60)
    st[1].b:ClearAllPoints()
    st[1].b:SetPoint("TOPLEFT", panel, "TOPLEFT", 100, y)
    y = y - 26
  else
    y = y - 18
  end
  check(panel, "Hide items ranked below gear I have", y,
    function() return db().filter ~= false end,
    function(v) db().filter = v; ns.Lists.filterEnabled = v; ns.Core.Refresh() end,
    "Everywhere: tabs, dungeon panel, boss tooltips, alerts and highlights. Gear you own that isn't on a list counts by item level and quality.")
  y = y - 24
  check(panel, "...but show them, dimmed, on the BiS and Compare tabs", y,
    function() return db().showHidden end,
    function(v) db().showHidden = v; ns.Core.Refresh() end)
  y = y - 28
  local reset = button(panel, "Reload guide lists", 14, y, 130, nil)
  reset:SetScript("OnClick", function(self)
    if self.armed then
      self.armed = nil; self:SetText("Reload guide lists")
      ns.Core.LoadSeed()
    else
      self.armed = true; self:SetText("Click again to confirm")
    end
  end)
  reset:SetScript("OnHide", function(self) self.armed = nil; self:SetText("Reload guide lists") end)
  button(panel, "Import list 1", 148, y, 66, function() ns.UI.Import(1) end):SetText("Import 1")
  button(panel, "Import list 2", 218, y, 66, function() ns.UI.Import(2) end):SetText("Import 2")
  y = y - 34

  heading(panel, "Dungeons", y); y = y - 22
  label(panel, "Dungeons tab shows:", y - 3)
  local row = choice(panel, y, { { "dungeons", "Dungeons" }, { "raids", "Raids" }, { "all", "Both" } },
    function() return db().dungeonMode or "all" end,
    function(v) ns.UI.SetDungeonMode(v, true) end, 52)
  row[1].b:ClearAllPoints()
  row[1].b:SetPoint("TOPLEFT", panel, "TOPLEFT", 120, y)
  y = y - 26
  check(panel, "Show the dungeon panel when I enter a dungeon", y,
    function() return db().panel end,
    function(v) db().panel = v
      local f = _G.BisTrackerDungeonFrame
      if f then if v and ns.Dungeon.Active() then f:Show() elseif not v then f:Hide() end end
    end)
  y = y - 24
  check(panel, "In raids, show only the boss I'm fighting", y,
    function() return db().raidFocus ~= false end,
    function(v) db().raidFocus = v; if ns.Dungeon.Active() then ns.Dungeon.Reset() end end)
  y = y - 24
  check(panel, "Alert me when a list item drops or someone gets one", y,
    function() return db().alerts end,
    function(v) db().alerts = v end)
  y = y - 24
  controls.wing = label(panel, "", y - 3); y = y - 30

  heading(panel, "Look", y); y = y - 22
  check(panel, "Glass look (off = Blizzard frames; after /reload)", y,
    function() return not db().classicLook end,
    function(v) db().classicLook = not v end)
  y = y - 26
  label(panel, "Glass opacity:", y - 3)
  local opac = choice(panel, y, { { 40, "40%" }, { 60, "60%" }, { 80, "80%" }, { 95, "95%" } },
    function() return db().glassAlpha end,
    function(v)
      db().glassAlpha = v
      Glass.ApplyOpacity()
    end, 40)
  opac[1].b:ClearAllPoints()
  opac[1].b:SetPoint("TOPLEFT", panel, "TOPLEFT", 100, y)
  y = y - 26
  check(panel, "Minimap button", y,
    function() return not db().minimapHide end,
    function(v) if (not db().minimapHide) ~= v then ns.Minimap.Toggle() end end)
  y = y - 30

  heading(panel, "Data", y); y = y - 22
  controls.journal = label(panel, "", y); y = y - 28
  controls.owned = label(panel, "", y); y = y - 22
  button(panel, "What I own", 14, y, 90, function() ns.Core.ShowOwned() end)
  button(panel, "Top dungeons", 108, y, 90, function() SlashCmdList.BISTRACKER("where") end)
  button(panel, "Log", 202, y, 84, function() ns.Log.Show() end)
  y = y - 30
  label(panel, "|cff888888Keybinds: Game Menu > Key Bindings > BiS Tracker. /bis lists every command.|r", y)
  y = y - 30

  panel:SetHeight(-y + 10)
  panel:SetScript("OnShow", Options.Refresh)
  panel:Hide()
end

function Options.Refresh()
  if not (panel and panel:IsShown()) then return end
  for _, f in ipairs(controls) do if type(f) == "function" then f() end end
  local S = ns.Sources
  controls.journal:SetText(S.JournalAvailable()
    and "|cff40ff40ForeverDungeonJournal found|r |cff888888- boss loot tables come from it.|r"
    or "|cffff8040ForeverDungeonJournal not loaded|r |cff888888- only drops you've seen are known.|r")
  local n, bank = 0, 0
  for _, where in pairs(db().owned or {}) do n = n + 1; if where == "bank" then bank = bank + 1 end end
  controls.owned:SetText("|cffffffff" .. n .. "|r |cff888888pieces of gear counted (" .. bank
    .. " in the bank, as last seen - open the bank to update).|r")
  local wing = ns.Dungeon.Wing and ns.Dungeon.Wing()
  controls.wing:SetText(ns.Dungeon.Active()
    and ("|cff888888In a dungeon" .. (wing and (": " .. wing) or "") .. ". /bis wing picks the wing by hand.|r")
    or "|cff888888Wings (Strat Living/Undead, Lower/Upper Spire) are detected automatically; /bis wing overrides.|r")
end

function Options.Toggle()
  local main = ns.UI.Frame()
  if not main then return end
  if not main:IsShown() then ns.UI.Show() end
  if not panel then build() end
  panel:SetShown(not panel:IsShown())
end

function Options.Show()
  local main = ns.UI.Frame()
  if not main then return end
  if not main:IsShown() then ns.UI.Show() end
  if not panel then build() end
  panel:Show()
end

-- Game Menu > Options > AddOns > BiS Tracker: a page with a button that
-- opens this panel (the panel itself lives next to the main window).
function Options.RegisterBlizzard()
  local page = CreateFrame("Frame")
  page.name = "BiS Tracker"
  local t = page:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  t:SetPoint("TOPLEFT", 16, -16)
  t:SetText("BiS Tracker")
  local d = page:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  d:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -8)
  d:SetText("Settings sit next to the BiS Tracker window.")
  local b = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
  b:SetSize(180, 24)
  b:SetPoint("TOPLEFT", d, "BOTTOMLEFT", 0, -12)
  b:SetText("Open BiS Tracker options")
  b:SetScript("OnClick", function()
    if HideUIPanel and SettingsPanel and SettingsPanel:IsShown() then HideUIPanel(SettingsPanel) end
    if HideUIPanel and InterfaceOptionsFrame and InterfaceOptionsFrame:IsShown() then HideUIPanel(InterfaceOptionsFrame) end
    if HideUIPanel and GameMenuFrame and GameMenuFrame:IsShown() then HideUIPanel(GameMenuFrame) end
    Options.Show()
  end)
  if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
    local ok, cat = pcall(Settings.RegisterCanvasLayoutCategory, page, "BiS Tracker")
    if ok and cat then pcall(Settings.RegisterAddOnCategory, cat) end
  elseif InterfaceOptions_AddCategory then
    pcall(InterfaceOptions_AddCategory, page)
  end
end
