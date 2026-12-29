local _, RP = ...
local CreateFrame = RP.Log.CreateFrame   -- scripts on our frames log their errors

---------------------------------------------------------------------------
-- Minimap button. Click: open/close RaidPot. /rpot minimap shows or hides it.
---------------------------------------------------------------------------
local btn

local function Tooltip(tip)
  tip:AddLine("RaidPot")
  local L = RP.Current()
  if L then
    local t = RP.Totals(L)
    tip:AddLine(L.name, 1, 1, 1)
    tip:AddDoubleLine("Pot", RP.Money(t.pot), 0.8, 0.8, 0.8, 1, 1, 1)
    if L.bank then tip:AddDoubleLine("Raid bank", RP.Money(t.bank), 0.8, 0.8, 0.8, 1, 1, 1) end
    tip:AddDoubleLine("Each (" .. t.members .. ")", RP.Money(t.each), 0.8, 0.8, 0.8, 1, 1, 1)
    tip:AddDoubleLine("Still owed", RP.Money(t.owed), 0.8, 0.8, 0.8, 1, 0.82, 0)
  else
    tip:AddLine("No ledger yet", 0.6, 0.6, 0.6)
  end
  tip:AddLine(" ")
  tip:AddLine("|cffffff00Click|r to open, |cffffff00drag|r to move", 0.7, 0.7, 0.7)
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
