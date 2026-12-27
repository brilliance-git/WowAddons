-- BiS Tracker: minimap button and keybinds. Left-click: open / close the window.
-- Right-click: dungeon panel. /bis minimap hides or shows it.
-- A keybind is in Key Bindings > BiS Tracker.

local ADDON, ns = ...
local MM = {}
ns.Minimap = MM

local btn

function MM.Create()
  if btn then return end
  btn = ns.MinimapButton.Create({
    name = "BisTrackerMinimapButton",
    icon = "Interface\\Icons\\INV_Helmet_03",
    db = BisTrackerDB, angleKey = "minimapAngle", hideKey = "minimapHide", angle = 225,
    onClick = function(mouse)
      if mouse == "RightButton" then ns.Dungeon.Toggle() else ns.UI.Toggle() end
    end,
    tooltip = function(tip)
      tip:AddLine("BiS Tracker")
      tip:AddLine("Left-click: open / close", 1, 1, 1)
      tip:AddLine("Right-click: dungeon panel", 1, 1, 1)
      tip:AddLine("Drag: move   /bis minimap: hide", 0.7, 0.7, 0.7)
    end,
  })
end

function MM.Toggle() return btn.ToggleHidden() end

-- Key Bindings (Bindings.xml).
BINDING_HEADER_BISTRACKER = "BiS Tracker"
BINDING_NAME_BISTRACKER_TOGGLE = "Open / close BiS Tracker"
BINDING_NAME_BISTRACKER_PANEL = "Show / hide the dungeon panel"
function BisTracker_Toggle() ns.UI.Toggle() end
function BisTracker_Panel() ns.Dungeon.Toggle() end
