-- BiS Tracker: the glass look (same style as LFG Rivals).
-- WoW can't blur what's behind a frame, so "glass" is layered: a dark
-- see-through tint, a soft white sheen at the top, a thin bright edge with a
-- dark line inside it, and translucent flat buttons. /bis classic switches
-- to Blizzard's frame art (after /reload); /bis opacity sets the tint.

local ADDON, ns = ...
local CreateFrame = ns.Log.CreateFrame   -- scripts on our frames log their errors
local Glass = {}
ns.Glass = Glass

local TINT = { 0.05, 0.07, 0.11 }
Glass.ACCENT = { 1, 0.82, 0.25 }   -- gold, the addon's colour (LFG Rivals uses blue)
local ACCENT = Glass.ACCENT

function Glass.On() return not (BisTrackerDB and BisTrackerDB.classicLook) end
local function alpha() return ((BisTrackerDB and BisTrackerDB.glassAlpha) or 80) / 100 end

-- Two-colour gradient on any client: newer APIs take colour objects, older
-- ones numbers. VERTICAL goes from the first colour (bottom) to the second.
local function gradient(tex, orient, r1, g1, b1, a1, r2, g2, b2, a2)
  tex:SetColorTexture(1, 1, 1, 1)
  if CreateColor and tex.SetGradient then
    local ok = pcall(tex.SetGradient, tex, orient, CreateColor(r1, g1, b1, a1), CreateColor(r2, g2, b2, a2))
    if ok then return end
  end
  if tex.SetGradientAlpha then
    tex:SetGradientAlpha(orient, r1, g1, b1, a1, r2, g2, b2, a2)
  else
    tex:SetColorTexture((r1 + r2) / 2, (g1 + g2) / 2, (b1 + b2) / 2, (a1 + a2) / 2)
  end
end
Glass.Gradient = gradient

-- 1px outline of four textures, `inset` pixels inside the frame's edge.
local function outline(f, r, g, b, a, inset, layer)
  inset = inset or 0
  local function line()
    local t = f:CreateTexture(nil, layer or "BORDER")
    t:SetColorTexture(r, g, b, a)
    return t
  end
  local top, bot, left, right = line(), line(), line(), line()
  top:SetPoint("TOPLEFT", inset, -inset);     top:SetPoint("TOPRIGHT", -inset, -inset);     top:SetHeight(1)
  bot:SetPoint("BOTTOMLEFT", inset, inset);   bot:SetPoint("BOTTOMRIGHT", -inset, inset);   bot:SetHeight(1)
  left:SetPoint("TOPLEFT", inset, -inset);    left:SetPoint("BOTTOMLEFT", inset, inset);    left:SetWidth(1)
  right:SetPoint("TOPRIGHT", -inset, -inset); right:SetPoint("BOTTOMRIGHT", -inset, inset); right:SetWidth(1)
end
Glass.Outline = outline

-- Glass behind a whole frame; titleH > 0 adds a title bar band. Returns the
-- tint texture (Glass.ApplyAlpha follows the opacity setting).
function Glass.Panel(f, titleH)
  local bg = f:CreateTexture(nil, "BACKGROUND", nil, -8)
  bg:SetAllPoints()
  bg:SetColorTexture(TINT[1], TINT[2], TINT[3], alpha())
  local sheen = f:CreateTexture(nil, "BACKGROUND", nil, -7)
  sheen:SetPoint("TOPLEFT", 1, -1)
  sheen:SetPoint("TOPRIGHT", -1, -1)
  sheen:SetHeight(110)
  gradient(sheen, "VERTICAL", 1, 1, 1, 0, 1, 1, 1, 0.08)
  local glow = f:CreateTexture(nil, "BACKGROUND", nil, -7)
  glow:SetPoint("BOTTOMLEFT", 1, 1)
  glow:SetPoint("BOTTOMRIGHT", -1, 1)
  glow:SetHeight(60)
  gradient(glow, "VERTICAL", ACCENT[1], ACCENT[2], ACCENT[3], 0.06, ACCENT[1], ACCENT[2], ACCENT[3], 0)
  if titleH and titleH > 0 then
    local bar = f:CreateTexture(nil, "BACKGROUND", nil, -6)
    bar:SetPoint("TOPLEFT", 1, -1)
    bar:SetPoint("TOPRIGHT", -1, -1)
    bar:SetHeight(titleH)
    gradient(bar, "VERTICAL", 1, 1, 1, 0.03, 1, 1, 1, 0.10)
    local sep = f:CreateTexture(nil, "BORDER")
    sep:SetPoint("TOPLEFT", 1, -titleH - 1)
    sep:SetPoint("TOPRIGHT", -1, -titleH - 1)
    sep:SetHeight(1)
    sep:SetColorTexture(1, 1, 1, 0.12)
  end
  outline(f, 1, 1, 1, 0.24, 0)
  outline(f, 0, 0, 0, 0.55, 1)
  f.glassBg = bg
  return bg
end

function Glass.ApplyAlpha(f)
  if f and f.glassBg then f.glassBg:SetColorTexture(TINT[1], TINT[2], TINT[3], alpha()) end
end

-- Flat translucent button. Glass.Select(b, true) marks a selected tab.
function Glass.Button(parent, text, w, h)
  local b = CreateFrame("Button", nil, parent)
  w, h = w or 80, h or 20
  b:SetSize(w, h)
  b.glassBg = b:CreateTexture(nil, "BACKGROUND")
  b.glassBg:SetAllPoints()
  b.glassBg:SetColorTexture(1, 1, 1, 0.07)
  local sheen = b:CreateTexture(nil, "BORDER")
  sheen:SetPoint("TOPLEFT", 1, -1)
  sheen:SetPoint("TOPRIGHT", -1, -1)
  sheen:SetHeight(math.floor(h / 2))
  gradient(sheen, "VERTICAL", 1, 1, 1, 0, 1, 1, 1, 0.12)
  outline(b, 1, 1, 1, 0.22, 0)
  b.under = b:CreateTexture(nil, "ARTWORK")      -- selected-tab underline
  b.under:SetPoint("BOTTOMLEFT", 1, 1)
  b.under:SetPoint("BOTTOMRIGHT", -1, 1)
  b.under:SetHeight(2)
  b.under:SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 0.9)
  b.under:Hide()
  local hl = b:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints()
  hl:SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 0.18)
  b:SetHighlightTexture(hl)
  local fs = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  fs:SetPoint("CENTER", 0, 0)
  b:SetFontString(fs)
  b:SetPushedTextOffset(1, -1)
  if GameFontDisableSmall then b:SetDisabledFontObject(GameFontDisableSmall) end
  b:SetText(text)
  return b
end

-- A button in the current look (glass, or Blizzard's red button).
function Glass.SmallButton(parent, text, w, h)
  if Glass.On() then return Glass.Button(parent, text, w, h) end
  local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
  b:SetSize(w or 80, h or 22)
  b:SetText(text)
  return b
end

-- Selected state for a tab button, in either look.
function Glass.Select(b, on)
  if b.under then
    b.under:SetShown(on)
    b.glassBg:SetColorTexture(1, 1, 1, on and 0.16 or 0.07)
    local fs = b:GetFontString()
    if fs then fs:SetTextColor(on and ACCENT[1] or 1, on and ACCENT[2] or 1, on and ACCENT[3] or 1) end
  elseif on then b:LockHighlight() else b:UnlockHighlight() end
end

-- Flat close button: an "x" that glows red on hover.
function Glass.CloseButton(f)
  local close = CreateFrame("Button", nil, f)
  close:SetSize(20, 20)
  close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -3, -3)
  local x = close:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  x:SetPoint("CENTER", 0, 1)
  x:SetText("x")
  local hl = close:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints()
  hl:SetColorTexture(1, 0.3, 0.3, 0.35)
  close:SetScript("OnClick", function() f:Hide() end)
  return close
end

-- A window: glass (plain frame + glass panel + flat close button) or the
-- classic Blizzard frame. Returns the frame and its title font string.
function Glass.Window(name, parent, title)
  local f, t
  if Glass.On() then
    f = CreateFrame("Frame", name, parent or UIParent)
    Glass.Panel(f, 24)
    Glass.CloseButton(f)
    t = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    t:SetPoint("TOPLEFT", 10, -6)
    t:SetTextColor(ACCENT[1], ACCENT[2], ACCENT[3])
  else
    f = CreateFrame("Frame", name, parent or UIParent, "BasicFrameTemplateWithInset")
    t = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    t:SetPoint("TOP", 0, -5)
  end
  t:SetText(title or "")
  f.title = t
  return f, t
end

-- Soft row background for hover / zebra stripes inside lists.
function Glass.RowHighlight(b)
  local hl = b:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints()
  hl:SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 0.10)
  b:SetHighlightTexture(hl)
  return hl
end
