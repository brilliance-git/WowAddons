-- Shared glass look for the addons in this repo.
--
-- The master copy is shared/GlassLook.lua. Each addon that uses it carries an
-- identical GlassLook.lua, so it still works installed on its own. Edit the
-- master only: scripts/deploy.ps1 copies it into every addon that has one.
-- Needs Log.lua loaded first.
--
-- WoW can't blur what's behind a frame, so the glass is layered: a dark
-- see-through tint, a soft white sheen at the top, a glow in the addon's colour
-- at the bottom, a thin bright edge with a dark line inside it, and flat
-- translucent controls.
--
--   local Glass = ns.GlassLook.New({
--     accent = { 0.45, 0.9, 0.6 },              -- the addon's colour
--     opacity = function() return 80 end,       -- percent; may run before the settings load
--     ...                                       -- anything in DEFAULTS below, to differ from it
--   })
--
-- Windows
--   Glass.Window(name, title, w, h, parent)     hidden window with title and "x"; without a
--                                               parent it's movable and Escape closes it
--   Glass.Panel(f, titleHeight)                 the glass behind a frame of your own
--   Glass.Title(f, text), Glass.CloseButton(f)  its title (also f.title) and "x"
--   Glass.ApplyOpacity()                        repaint every window after opacity changes
-- Controls
--   Glass.Button(parent, text, w, h)            Glass.Select(button, on) marks the open tab
--   Glass.Cross(parent, size, onClick)          small "x" that glows red
--   Glass.EditBox(parent, w, h)                 add focus scripts with HookScript
--   Glass.Check(parent, text, onClick(on))
--   Glass.Scroll(parent, step, name)            slim bar that only shows when needed
-- Pieces
--   Glass.Fill(f, r, g, b, a)                   Glass.Outline(f, r, g, b, a, inset)
--   Glass.Inset(f)                              Glass.Hover(f, a, r, g, b)
--   Glass.Gradient(tex, r, g, b, a1, a2, orient)

local _, ns = ...
local CreateFrame = ns.Log.CreateFrame   -- scripts on our frames log their errors
local GlassLook = {}
ns.GlassLook = GlassLook

local TINT = { 0.05, 0.07, 0.11 }

local DEFAULTS = {
  titleHeight = 24, titleX = 10, titleY = -6,
  close = 3,                     -- the window's "x": pixels in from the corner
  cross = { 0.8, 0.85, 0.9 },    -- colour of an "x"
  sheen = 0.08,                  -- strength of the white at the top
  glow = 0.06, glowHeight = 60,  -- the accent glow at the bottom
  edge = 0.22, hover = 0.18,     -- buttons: outline and mouse-over strength
  buttonFade = nil,              -- { bottom, top }: one fade over the whole button instead of a sheen
  lockable = false,              -- buttons: LockHighlight works
  restoreFont = false,           -- buttons: normal font comes back after being disabled
}

---------------------------------------------------------------------------
-- Pieces that don't depend on the addon
---------------------------------------------------------------------------
-- Fade from alpha a1 (bottom or left) to a2 (top or right). Newer clients take
-- colour objects, older ones numbers.
local function Gradient(tex, r, g, b, a1, a2, orient)
  orient = orient or "VERTICAL"
  tex:SetColorTexture(1, 1, 1, 1)
  if CreateColor and tex.SetGradient
    and pcall(tex.SetGradient, tex, orient, CreateColor(r, g, b, a1), CreateColor(r, g, b, a2)) then
    return
  end
  if tex.SetGradientAlpha then
    tex:SetGradientAlpha(orient, r, g, b, a1, r, g, b, a2)
  else
    tex:SetColorTexture(r, g, b, (a1 + a2) / 2)
  end
end

-- 1px outline, `i` pixels inside the frame's edge
local function Outline(f, r, g, b, a, i)
  i = i or 0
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

local function Fill(f, r, g, b, a)
  local t = f:CreateTexture(nil, "BACKGROUND")
  t:SetAllPoints()
  t:SetColorTexture(r, g, b, a)
  return t
end

-- A strip across the top or bottom, inside the edge
local function Band(f, edge, height, layer, sublevel)
  local t = f:CreateTexture(nil, layer, nil, sublevel)
  local y = edge == "TOP" and -1 or 1
  t:SetPoint(edge .. "LEFT", 1, y)
  t:SetPoint(edge .. "RIGHT", -1, y)
  t:SetHeight(height)
  return t
end

---------------------------------------------------------------------------
-- One addon's glass
---------------------------------------------------------------------------
function GlassLook.New(style)
  local S = setmetatable(style, { __index = DEFAULTS })
  local R, G, B = S.accent[1], S.accent[2], S.accent[3]
  local Glass = { ACCENT = S.accent, Gradient = Gradient, Outline = Outline, Fill = Fill }

  -- Windows can be built before the saved variables load, so every tint is kept
  -- and painted again by ApplyOpacity.
  local tints = {}
  function Glass.ApplyOpacity()
    local a = S.opacity() / 100
    for _, t in ipairs(tints) do t:SetColorTexture(TINT[1], TINT[2], TINT[3], a) end
  end

  function Glass.Hover(f, a, r, g, b)
    local hl = f:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(r or R, g or G, b or B, a)
    return hl
  end

  -- A darker area inside a window (lists, text)
  function Glass.Inset(f)
    Fill(f, 0, 0, 0, 0.3)
    Outline(f, 1, 1, 1, 0.12)
  end

  -------------------------------------------------------------------------
  -- Controls
  -------------------------------------------------------------------------
  function Glass.Button(parent, text, w, h)
    h = h or 22
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w, h)
    b.glassBg = Fill(b, 1, 1, 1, 0.07)
    if S.buttonFade then
      Gradient(b.glassBg, 1, 1, 1, S.buttonFade[1], S.buttonFade[2])
    else
      Gradient(Band(b, "TOP", math.floor(h / 2), "BORDER"), 1, 1, 1, 0, 0.12)
    end
    Outline(b, 1, 1, 1, S.edge)
    local hl = Glass.Hover(b, S.hover)
    if S.lockable then b:SetHighlightTexture(hl) end
    local fs = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("CENTER", 0, 0)
    b:SetFontString(fs)
    if S.restoreFont then b:SetNormalFontObject(GameFontHighlightSmall) end
    b:SetDisabledFontObject(GameFontDisableSmall)
    b:SetPushedTextOffset(1, -1)
    b:SetText(text)
    return b
  end

  -- Marks a tab button as the open one
  function Glass.Select(b, on)
    if on and not b.under then
      b.under = Band(b, "BOTTOM", 2, "ARTWORK")
      b.under:SetColorTexture(R, G, B, 0.9)
    end
    if b.under then b.under:SetShown(on) end
    b.glassBg:SetColorTexture(1, 1, 1, on and 0.16 or 0.07)
    local fs = b:GetFontString()
    if not fs then return end
    if on then fs:SetTextColor(R, G, B) else fs:SetTextColor(1, 1, 1) end
  end

  -- Borderless "x" that glows red: closes a window, removes a row
  function Glass.Cross(parent, size, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(size, size)
    Glass.Hover(b, 0.35, 1, 0.3, 0.3)
    local x = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    x:SetPoint("CENTER", 0, 1)
    x:SetTextColor(S.cross[1], S.cross[2], S.cross[3])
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
    Outline(e, 1, 1, 1, 0.2)
    local line = Band(e, "BOTTOM", 1, "ARTWORK")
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
    Outline(c, 1, 1, 1, 0.3)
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
  function Glass.Scroll(parent, step, name)
    local sf = CreateFrame("ScrollFrame", name, parent)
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

  -------------------------------------------------------------------------
  -- Windows
  -------------------------------------------------------------------------
  function Glass.Panel(f, titleHeight)
    titleHeight = titleHeight or S.titleHeight
    local tint = f:CreateTexture(nil, "BACKGROUND", nil, -8)
    tint:SetAllPoints()
    tint:SetColorTexture(TINT[1], TINT[2], TINT[3], S.opacity() / 100)
    tints[#tints + 1] = tint
    Gradient(Band(f, "TOP", 110, "BACKGROUND", -7), 1, 1, 1, 0, S.sheen)
    Gradient(Band(f, "BOTTOM", S.glowHeight, "BACKGROUND", -7), R, G, B, S.glow, 0)
    Gradient(Band(f, "TOP", titleHeight, "BACKGROUND", -6), 1, 1, 1, 0.03, 0.10)
    local sep = f:CreateTexture(nil, "BORDER")
    sep:SetPoint("TOPLEFT", 1, -titleHeight - 1)
    sep:SetPoint("TOPRIGHT", -1, -titleHeight - 1)
    sep:SetHeight(1)
    sep:SetColorTexture(1, 1, 1, 0.12)
    Outline(f, 1, 1, 1, 0.24)
    Outline(f, 0, 0, 0, 0.55, 1)
  end

  -- The window's own "x"
  function Glass.CloseButton(f)
    local b = Glass.Cross(f, 20, function() f:Hide() end)
    b:SetPoint("TOPRIGHT", -S.close, -S.close)
    return b
  end

  function Glass.Title(f, text)
    f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    f.title:SetPoint("TOPLEFT", S.titleX, S.titleY)
    f.title:SetTextColor(R, G, B)
    f.title:SetText(text or "")
    return f.title
  end

  -- A hidden glass window with a title and close button. Without a parent it's a
  -- window of its own: movable, and Escape closes it.
  function Glass.Window(name, title, w, h, parent)
    local f = CreateFrame("Frame", name, parent or UIParent)
    f:SetSize(w, h)
    Glass.Panel(f)
    Glass.Title(f, title)
    Glass.CloseButton(f)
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

  return Glass
end
