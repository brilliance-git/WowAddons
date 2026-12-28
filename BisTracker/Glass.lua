-- BiS Tracker: window style. The glass itself is GlassLook.lua, shared with the
-- other addons; this adds BiS Tracker's gold and the choice of Blizzard's own
-- frames. /bis classic switches to those (after /reload); /bis opacity sets how
-- solid the glass is.

local ADDON, ns = ...
local CreateFrame = ns.Log.CreateFrame   -- scripts on our frames log their errors

local Glass = ns.GlassLook.New({
  accent = { 1, 0.82, 0.25 },   -- gold, the addon's colour
  opacity = function() return (BisTrackerDB and BisTrackerDB.glassAlpha) or 80 end,
  cross = { 1, 1, 1 },
  lockable = true,
})
ns.Glass = Glass

function Glass.On() return not (BisTrackerDB and BisTrackerDB.classicLook) end

-- A button in the current look (glass, or Blizzard's red button).
function Glass.SmallButton(parent, text, w, h)
  if Glass.On() then return Glass.Button(parent, text, w or 80, h or 20) end
  local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
  b:SetSize(w or 80, h or 22)
  b:SetText(text)
  return b
end

-- Selected state for a tab button, in either look.
local selectGlass = Glass.Select
function Glass.Select(b, on)
  if b.glassBg then selectGlass(b, on)
  elseif on then b:LockHighlight() else b:UnlockHighlight() end
end

-- A window in the current look, in place of GlassLook's own: the caller sets its
-- size and dragging, and it starts shown. Returns the frame and its title.
function Glass.Window(name, parent, title)
  if Glass.On() then
    local f = CreateFrame("Frame", name, parent or UIParent)
    Glass.Panel(f)
    Glass.CloseButton(f)
    return f, Glass.Title(f, title)
  end
  local f = CreateFrame("Frame", name, parent or UIParent, "BasicFrameTemplateWithInset")
  f.title = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  f.title:SetPoint("TOP", 0, -5)
  f.title:SetText(title or "")
  return f, f.title
end

-- Soft row background for hover inside lists.
function Glass.RowHighlight(b)
  b:SetHighlightTexture(Glass.Hover(b, 0.10))
end
