local _, RP = ...
local CreateFrame = RP.Log.CreateFrame   -- scripts on our frames log their errors

---------------------------------------------------------------------------
-- Minimap button. Click: open/close RaidPot. /rpot minimap shows or hides it.
---------------------------------------------------------------------------
local btn

-- The raid bank balance of each group, as in the sidebar of the window. Groups that never
-- put anything in the bank are left out.
local function Tooltip(tip)
  tip:AddLine("Raid bank")
  local any
  for _, A in ipairs(RP.Accounts()) do
    if A.kept ~= 0 or #A.rows > A.raids then
      any = true
      local neg = A.balance < 0
      tip:AddDoubleLine(A.name, RP.Money(A.balance), 1, 1, 1, 1, neg and 0.33 or 1, neg and 0.33 or 1)
    end
  end
  if not any then tip:AddLine("Nothing in it yet", 0.6, 0.6, 0.6) end
end

function RP.ToggleMinimapButton()
  RP.Print(btn.ToggleHidden() and "Minimap button shown." or "Minimap button hidden (/rpot minimap to show it).")
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function()
  if btn or not RP.db then return end
  if type(RP.db.minimap) ~= "table" then RP.db.minimap = {} end
  btn = RP.MinimapButton.Create({
    name = "RaidPotMinimapButton",
    icon = "Interface\\Icons\\INV_Misc_Coin_02",
    db = RP.db.minimap, angleKey = "angle", hideKey = "hide", angle = 215,
    onClick = function() RP.ToggleWindow() end,
    tooltip = Tooltip,
  })
end)
