-- Shared minimap button for the addons in this repo.
--
-- The master copy is shared/MinimapButton.lua. Each addon that uses it carries
-- an identical MinimapButton.lua, so it still works installed on its own. Edit
-- the master only: scripts/deploy.ps1 copies it into every addon that has one.
-- Needs Log.lua loaded first.
--
--   local btn = ns.MinimapButton.Create({
--     name = "MyAddonMinimapButton",   -- global name; minimap addons save settings under it
--     icon = "Interface\\Icons\\...",
--     crop = false,                    -- optional: for icons without Blizzard's border
--     db = MyAddonDB,                  -- table with the two settings below
--     angleKey = "minimapAngle",       -- db[angleKey]: degrees round the minimap
--     hideKey = "minimapHide",         -- db[hideKey]: true while hidden
--     angle = 200,                     -- where it starts
--     onClick = function(mouse) end,   -- "LeftButton" / "RightButton"
--     tooltip = function(tip) end,     -- add the lines
--   })
--   btn.icon                           the icon texture
--   btn.ToggleHidden()                 hide or show it; returns true if it's now shown
--   btn.RefreshTooltip()               redraw the tooltip if the mouse is on the button
--
-- Minimap addons such as EllesmereUI collect these buttons into their own row or
-- pop-up. While one does, the button isn't ours to place. They watch Show and
-- Hide to know which buttons are wanted, and SetShown gets past them, so don't
-- use SetShown on the button.

local _, ns = ...
local CreateFrame = ns.Log.CreateFrame   -- scripts on the button log their errors
local MinimapButton = {}
ns.MinimapButton = MinimapButton

local EDGE = 5   -- how far outside the minimap's edge the button sits

function MinimapButton.Create(o)
  local db = o.db
  local btn = CreateFrame("Button", o.name, Minimap)
  btn:SetSize(31, 31)
  btn:SetFrameStrata("MEDIUM")
  btn:SetFrameLevel(8)
  btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  btn:RegisterForDrag("LeftButton")
  btn:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

  local bg = btn:CreateTexture(nil, "BACKGROUND")
  bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
  bg:SetSize(20, 20)
  bg:SetPoint("TOPLEFT", 7, -5)
  local icon = btn:CreateTexture(nil, "ARTWORK")
  icon:SetTexture(o.icon)
  icon:SetSize(18, 18)
  icon:SetPoint("TOPLEFT", 7, -6)
  if o.crop ~= false then icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
  btn.icon = icon
  local border = btn:CreateTexture(nil, "OVERLAY")
  border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  border:SetSize(53, 53)
  border:SetPoint("TOPLEFT")

  local function ours() return btn:GetParent() == Minimap end

  local function place()
    if not ours() then return end
    local a = math.rad(tonumber(db[o.angleKey]) or o.angle)
    local x, y = math.cos(a), math.sin(a)
    if GetMinimapShape and GetMinimapShape() == "SQUARE" then
      local m = math.max(math.abs(x), math.abs(y))   -- out to the edge of the square
      x, y = x / m, y / m
    end
    btn:ClearAllPoints()
    btn:SetPoint("CENTER", Minimap, "CENTER",
      x * (Minimap:GetWidth() / 2 + EDGE), y * (Minimap:GetHeight() / 2 + EDGE))
  end

  local function follow()
    local mx, my = Minimap:GetCenter()
    local cx, cy = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale()
    db[o.angleKey] = math.deg(math.atan2(cy / scale - my, cx / scale - mx))
    place()
  end
  btn:SetScript("OnDragStart", function(self)
    if ours() then self:SetScript("OnUpdate", follow) end
  end)
  btn:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)

  local function showTooltip()
    GameTooltip:SetOwner(btn, "ANCHOR_LEFT")
    GameTooltip:ClearLines()
    o.tooltip(GameTooltip)
    GameTooltip:Show()
  end
  btn:SetScript("OnEnter", showTooltip)
  btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
  btn:SetScript("OnClick", function(_, mouse) o.onClick(mouse) end)

  function btn.RefreshTooltip()
    if GameTooltip:IsOwned(btn) then showTooltip() end
  end
  function btn.ToggleHidden()
    db[o.hideKey] = not db[o.hideKey]
    if db[o.hideKey] then btn:Hide() else btn:Show() end
    return not db[o.hideKey]
  end

  place()
  if db[o.hideKey] then btn:Hide() end
  return btn
end
