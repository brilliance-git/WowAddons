-- BiS Tracker: minimap button. Left-click: open / close the window.
-- Right-click: dungeon panel. Drag to move it around the minimap edge.
-- /bis minimap hides or shows it. A keybind is in Key Bindings > BiS Tracker.

local ADDON, ns = ...
local CreateFrame = ns.Log.CreateFrame   -- scripts on our frames log their errors
local MM = {}
ns.Minimap = MM

local btn
local RADIUS = 80

local function place()
  local a = math.rad(BisTrackerDB.minimapAngle or 225)
  btn:ClearAllPoints()
  btn:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * RADIUS, math.sin(a) * RADIUS)
end

local function onDragUpdate()
  local mx, my = Minimap:GetCenter()
  local cx, cy = GetCursorPosition()
  local scale = Minimap:GetEffectiveScale()
  cx, cy = cx / scale, cy / scale
  BisTrackerDB.minimapAngle = math.deg(math.atan2(cy - my, cx - mx))
  place()
end

function MM.Create()
  if btn or not Minimap then return end
  btn = CreateFrame("Button", "BisTrackerMinimapButton", Minimap)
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
  icon:SetTexture("Interface\\Icons\\INV_Helmet_03")
  icon:SetSize(20, 20)
  icon:SetPoint("TOPLEFT", 7, -5)
  icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  local border = btn:CreateTexture(nil, "OVERLAY")
  border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  border:SetSize(53, 53)
  border:SetPoint("TOPLEFT")
  btn:SetScript("OnClick", function(_, mouse)
    if mouse == "RightButton" then ns.Dungeon.Toggle() else ns.UI.Toggle() end
  end)
  btn:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", onDragUpdate) end)
  btn:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
  btn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddLine("BiS Tracker")
    GameTooltip:AddLine("Left-click: open / close", 1, 1, 1)
    GameTooltip:AddLine("Right-click: dungeon panel", 1, 1, 1)
    GameTooltip:AddLine("Drag: move   /bis minimap: hide", 0.7, 0.7, 0.7)
    GameTooltip:Show()
  end)
  btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
  place()
  btn:SetShown(not BisTrackerDB.minimapHide)
end

function MM.Toggle()
  BisTrackerDB.minimapHide = not BisTrackerDB.minimapHide
  if btn then btn:SetShown(not BisTrackerDB.minimapHide) end
  return not BisTrackerDB.minimapHide
end

-- Key Bindings (Bindings.xml).
BINDING_HEADER_BISTRACKER = "BiS Tracker"
BINDING_NAME_BISTRACKER_TOGGLE = "Open / close BiS Tracker"
BINDING_NAME_BISTRACKER_PANEL = "Show / hide the dungeon panel"
function BisTracker_Toggle() ns.UI.Toggle() end
function BisTracker_Panel() ns.Dungeon.Toggle() end
