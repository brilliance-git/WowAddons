local _, LL = ...
local CreateFrame = LL.Log.CreateFrame   -- scripts on our frames log their errors

---------------------------------------------------------------------------
-- The glass look, same style as BiS Tracker, LFG Rivals and Character To-Do.
-- WoW can't blur what's behind a frame, so the glass is layered: a dark
-- see-through tint, a soft white sheen at the top, a thin bright edge with a
-- dark line inside it, and flat translucent controls. /ll opacity sets the tint.
---------------------------------------------------------------------------
local Glass = {}
LL.Glass = Glass

local TINT = { 0.05, 0.07, 0.11 }
Glass.ACCENT = { 0.45, 0.9, 0.6 } -- green, this addon's colour
local R, G, B = Glass.ACCENT[1], Glass.ACCENT[2], Glass.ACCENT[3]
local TITLE_H = 24

-- Windows can be built before the saved variables load, so every tint is kept
-- and coloured again by ApplyOpacity.
local tints = {}
function Glass.ApplyOpacity()
  local a = (LL.db and LL.db.opacity or 80) / 100
  for _, t in ipairs(tints) do t:SetColorTexture(TINT[1], TINT[2], TINT[3], a) end
end

-- Vertical fade from alpha a1 (bottom) to a2 (top)
local function Gradient(tex, r, g, b, a1, a2)
  tex:SetColorTexture(1, 1, 1, 1)
  if CreateColor and tex.SetGradient
    and pcall(tex.SetGradient, tex, "VERTICAL", CreateColor(r, g, b, a1), CreateColor(r, g, b, a2)) then
    return
  end
  tex:SetColorTexture(r, g, b, (a1 + a2) / 2)
end

-- 1px outline, `i` pixels inside the frame's edge
local function Outline(f, r, g, b, a, i)
  local function Line(p1, x1, y1, p2, x2, y2)
    local t = f:CreateTexture(nil, "BORDER")
    t:SetColorTexture(r, g, b, a)
    t:SetPoint(p1, x1, y1)
    t:SetPoint(p2, x2, y2)
    return t
  end
  Line("TOPLEFT", i, -i, "TOPRIGHT", -i, -i):SetHeight(1)
  Line("BOTTOMLEFT", i, i, "BOTTOMRIGHT", -i, i):SetHeight(1)
  Line("TOPLEFT", i, -i, "BOTTOMLEFT", i, i):SetWidth(1)
  Line("TOPRIGHT", -i, -i, "BOTTOMRIGHT", -i, i):SetWidth(1)
end
Glass.Outline = Outline

function Glass.Hover(f, a, r, g, b)
  local hl = f:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints()
  hl:SetColorTexture(r or R, g or G, b or B, a)
end

local function Fill(f, r, g, b, a)
  local t = f:CreateTexture(nil, "BACKGROUND")
  t:SetAllPoints()
  t:SetColorTexture(r, g, b, a)
  return t
end

-- A darker area inside a window (lists, text)
function Glass.Inset(f)
  Fill(f, 0, 0, 0, 0.3)
  Outline(f, 1, 1, 1, 0.12, 0)
end

local function Band(f, edge, height, sublevel)
  local t = f:CreateTexture(nil, "BACKGROUND", nil, sublevel)
  local y = edge == "TOP" and -1 or 1
  t:SetPoint(edge .. "LEFT", 1, y)
  t:SetPoint(edge .. "RIGHT", -1, y)
  t:SetHeight(height)
  return t
end

---------------------------------------------------------------------------
-- Controls
---------------------------------------------------------------------------
function Glass.Button(parent, text, w, h)
  h = h or 22
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(w, h)
  b.glassBg = Fill(b, 1, 1, 1, 0.07)
  local sheen = b:CreateTexture(nil, "BORDER")
  sheen:SetPoint("TOPLEFT", 1, -1)
  sheen:SetPoint("TOPRIGHT", -1, -1)
  sheen:SetHeight(math.floor(h / 2))
  Gradient(sheen, 1, 1, 1, 0, 0.12)
  Outline(b, 1, 1, 1, 0.22, 0)
  Glass.Hover(b, 0.18)
  b.under = b:CreateTexture(nil, "ARTWORK") -- selected-tab underline
  b.under:SetPoint("BOTTOMLEFT", 1, 1)
  b.under:SetPoint("BOTTOMRIGHT", -1, 1)
  b.under:SetHeight(2)
  b.under:SetColorTexture(R, G, B, 0.9)
  b.under:Hide()
  local fs = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  fs:SetPoint("CENTER", 0, 0)
  b:SetFontString(fs)
  b:SetNormalFontObject(GameFontHighlightSmall)
  b:SetDisabledFontObject(GameFontDisableSmall)
  b:SetPushedTextOffset(1, -1)
  b:SetText(text)
  return b
end

-- Marks a tab button as the open one
function Glass.Select(b, on)
  b.under:SetShown(on)
  b.glassBg:SetColorTexture(1, 1, 1, on and 0.16 or 0.07)
  local fs = b:GetFontString()
  if on then fs:SetTextColor(R, G, B) else fs:SetTextColor(1, 1, 1) end
end

-- Borderless "x" that glows red: closes a window, removes a row
function Glass.Cross(parent, size, onClick)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(size, size)
  Glass.Hover(b, 0.35, 1, 0.3, 0.3)
  local x = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  x:SetPoint("CENTER", 0, 1)
  x:SetTextColor(0.8, 0.85, 0.9)
  x:SetText("x")
  if onClick then b:SetScript("OnClick", onClick) end
  return b
end

-- Add focus scripts with HookScript, or the underline stops following the focus
function Glass.EditBox(parent, w, h)
  local e = CreateFrame("EditBox", nil, parent)
  e:SetSize(w, h or 20)
  e:SetAutoFocus(false)
  e:SetFontObject(ChatFontNormal)
  e:SetTextInsets(6, 6, 0, 0)
  Fill(e, 0, 0, 0, 0.35)
  Outline(e, 1, 1, 1, 0.2, 0)
  local line = e:CreateTexture(nil, "ARTWORK")
  line:SetPoint("BOTTOMLEFT", 1, 1)
  line:SetPoint("BOTTOMRIGHT", -1, 1)
  line:SetHeight(1)
  line:SetColorTexture(R, G, B, 0.9)
  line:Hide()
  e:SetScript("OnEditFocusGained", function() line:Show() end)
  e:SetScript("OnEditFocusLost", function() line:Hide() end)
  e:SetScript("OnEscapePressed", e.ClearFocus)
  return e
end

function Glass.Check(parent, text, onClick)
  local c = CreateFrame("CheckButton", nil, parent)
  c:SetSize(16, 16)
  Fill(c, 0, 0, 0, 0.35)
  Outline(c, 1, 1, 1, 0.3, 0)
  Glass.Hover(c, 0.2)
  local mark = c:CreateTexture(nil, "ARTWORK")
  mark:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
  mark:SetPoint("CENTER", 0, 0)
  mark:SetSize(20, 20)
  mark:SetDesaturated(true)
  mark:SetVertexColor(R, G, B)
  c:SetCheckedTexture(mark)
  c.label = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  c.label:SetPoint("LEFT", c, "RIGHT", 5, 0)
  c.label:SetText(text)
  c:SetScript("OnClick", function(self) onClick(self:GetChecked() and true or false) end)
  return c
end

-- Scroll area with a slim bar, 5px to its right, that only shows when needed
function Glass.Scroll(parent, step)
  local sf = CreateFrame("ScrollFrame", nil, parent)
  local bar = CreateFrame("Slider", nil, parent)
  bar:SetOrientation("VERTICAL")
  bar:SetWidth(6)
  bar:SetPoint("TOPLEFT", sf, "TOPRIGHT", 5, 0)
  bar:SetPoint("BOTTOMLEFT", sf, "BOTTOMRIGHT", 5, 0)
  Fill(bar, 1, 1, 1, 0.06)
  local thumb = bar:CreateTexture(nil, "ARTWORK")
  thumb:SetColorTexture(R, G, B, 0.55)
  thumb:SetSize(6, 40)
  bar:SetThumbTexture(thumb)
  bar:SetMinMaxValues(0, 0)
  bar:SetValue(0)
  bar:Hide()
  bar:SetScript("OnValueChanged", function(_, value) sf:SetVerticalScroll(value) end)
  sf:SetScript("OnVerticalScroll", function(_, offset) bar:SetValue(offset) end)
  sf:SetScript("OnScrollRangeChanged", function(self, _, range)
    range = range or 0
    bar:SetMinMaxValues(0, range)
    bar:SetShown(range > 0.5)
    if self:GetVerticalScroll() > range then self:SetVerticalScroll(range) end
  end)
  sf:EnableMouseWheel(true)
  sf:SetScript("OnMouseWheel", function(self, delta)
    local pos = self:GetVerticalScroll() - delta * (step or 44)
    self:SetVerticalScroll(math.max(0, math.min(pos, self:GetVerticalScrollRange())))
  end)
  return sf
end

---------------------------------------------------------------------------
-- Windows
---------------------------------------------------------------------------
-- A hidden glass window with a title and close button. Without a parent it's a
-- window of its own: movable, and Escape closes it.
function Glass.Window(name, title, w, h, parent)
  local f = CreateFrame("Frame", name, parent or UIParent)
  f:SetSize(w, h)
  local tint = f:CreateTexture(nil, "BACKGROUND", nil, -8)
  tint:SetAllPoints()
  tints[#tints + 1] = tint
  Glass.ApplyOpacity()
  Gradient(Band(f, "TOP", 110, -7), 1, 1, 1, 0, 0.08)
  Gradient(Band(f, "BOTTOM", 60, -7), R, G, B, 0.06, 0)
  Gradient(Band(f, "TOP", TITLE_H, -6), 1, 1, 1, 0.03, 0.10)
  local sep = f:CreateTexture(nil, "BORDER")
  sep:SetPoint("TOPLEFT", 1, -TITLE_H - 1)
  sep:SetPoint("TOPRIGHT", -1, -TITLE_H - 1)
  sep:SetHeight(1)
  sep:SetColorTexture(1, 1, 1, 0.12)
  Outline(f, 1, 1, 1, 0.24, 0)
  Outline(f, 0, 0, 0, 0.55, 1)

  f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  f.title:SetPoint("TOPLEFT", 10, -6)
  f.title:SetTextColor(R, G, B)
  f.title:SetText(title)
  Glass.Cross(f, 20, function() f:Hide() end):SetPoint("TOPRIGHT", -3, -3)

  f:EnableMouse(true)
  if not parent then
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    tinsert(UISpecialFrames, name)
  end
  f:Hide()
  return f
end

-- "Are you sure?" in our own window. Blizzard's StaticPopup is shared with
-- protected actions, so addon code there can get those blocked, and its
-- callbacks would run outside our log.
local ask
-- The second button only closes it unless no / onNo are given.
function Glass.Confirm(text, yes, onYes, no, onNo)
  if not ask then
    ask = Glass.Window("LootLedgerConfirm", "LootLedger", 340, 170)
    ask:SetPoint("CENTER", 0, 120)
    ask:SetFrameStrata("FULLSCREEN_DIALOG")
    ask.text = ask:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    ask.text:SetPoint("TOPLEFT", 16, -38)
    ask.text:SetWidth(308)
    ask.text:SetJustifyH("LEFT")
    ask.text:SetSpacing(2)
    ask.yes = Glass.Button(ask, "", 100)
    ask.yes:SetPoint("BOTTOMRIGHT", ask, "BOTTOM", -4, 12)
    ask.no = Glass.Button(ask, CANCEL, 100)
    ask.no:SetPoint("BOTTOMLEFT", ask, "BOTTOM", 4, 12)
  end
  ask.text:SetText(text)
  ask.yes:SetText(yes)
  ask.yes:SetScript("OnClick", function()
    ask:Hide()
    LL.Log.Add("confirm", yes)
    onYes()
  end)
  ask.no:SetText(no or CANCEL)
  ask.no:SetScript("OnClick", function()
    ask:Hide()
    LL.Log.Add("confirm", no or "cancelled")
    if onNo then onNo() end
  end)
  ask:Show()
end
