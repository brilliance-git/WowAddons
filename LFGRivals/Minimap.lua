-- LFG Rivals: minimap button. Left-click: toggle window. Right-click: search now.
-- /rivals minimap hides/shows it.

local ADDON, ns = ...
local CreateFrame = ns.Log.CreateFrame   -- scripts on our frames log their errors
local MM = {}
ns.Minimap = MM

local btn

function MM.Create()
  if btn then return end
  btn = ns.MinimapButton.Create({
    name = "LFGRivalsMinimapButton",
    icon = "Interface\\Icons\\INV_Misc_Spyglass_03",
    db = LFGRivalsDB.minimap, angleKey = "angle", hideKey = "hide", angle = 200,
    onClick = function(mouse)
      if mouse == "RightButton" then ns.Core.ManualRefresh("minimap right-click") else ns.UI.Toggle() end
    end,
    tooltip = function(tip)
      tip:AddLine("LFG Rivals")
      tip:AddLine("Left-click: open / close", 1, 1, 1)
      tip:AddLine("Right-click: search now", 1, 1, 1)
      tip:AddLine("Drag: move   /rivals minimap: hide", 0.7, 0.7, 0.7)
    end,
  })
end

-- Pulse the button after an alert, until you open the window. Runs on its own
-- frame, because dragging uses the button's OnUpdate.
local glow, pulse
function MM.SetFlash(on)
  if not btn then return end
  if not glow then
    glow = btn:CreateTexture(nil, "OVERLAY")
    glow:SetTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    glow:SetBlendMode("ADD")
    glow:SetAllPoints(btn)
    glow:Hide()
    pulse = CreateFrame("Frame")
    pulse:Hide()
    local t = 0
    pulse:SetScript("OnUpdate", function(_, elapsed)
      t = t + elapsed
      glow:SetAlpha(0.35 + 0.65 * math.abs(math.sin(t * 3)))
    end)
  end
  glow:SetShown(on)
  pulse:SetShown(on)
end

function MM.Toggle() return btn.ToggleHidden() end
