local _, LL = ...
local CreateFrame = LL.Log.CreateFrame   -- scripts on our frames log their errors

---------------------------------------------------------------------------
-- Minimap button. Click: the ledger. Right-click: the roll window. /ll minimap shows or hides it.
---------------------------------------------------------------------------
local btn

local function Tooltip(tip)
  tip:AddLine("LootLedger")
  local L = LL.Current()
  if L then
    local t = LL.Totals(L)
    tip:AddLine(L.name, 1, 1, 1)
    tip:AddDoubleLine("Pot", LL.Money(t.pot), 0.8, 0.8, 0.8, 1, 1, 1)
    if L.bank then tip:AddDoubleLine("Raid bank", LL.Money(t.bank), 0.8, 0.8, 0.8, 1, 1, 1) end
    tip:AddDoubleLine("Each (" .. t.members .. ")", LL.Money(t.each), 0.8, 0.8, 0.8, 1, 1, 1)
    tip:AddDoubleLine("Still owed", LL.Money(t.owed), 0.8, 0.8, 0.8, 1, 0.82, 0)
  else
    tip:AddLine("No ledger yet", 0.6, 0.6, 0.6)
  end
  tip:AddLine(" ")
  tip:AddLine("|cffffff00Click|r ledger, |cffffff00right-click|r rolls, |cffffff00drag|r to move", 0.7, 0.7, 0.7)
end

function LL.ToggleMinimapButton()
  LL.Print(btn.ToggleHidden() and "Minimap button shown." or "Minimap button hidden (/ll minimap to show it).")
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function()
  if btn or not LL.db then return end
  if type(LL.db.minimap) ~= "table" then LL.db.minimap = {} end
  btn = LL.MinimapButton.Create({
    name = "LootLedgerMinimapButton",
    icon = "Interface\\Icons\\INV_Misc_Book_09",
    db = LL.db.minimap, angleKey = "angle", hideKey = "hide", angle = 195,
    onClick = function(mouse)
      if mouse == "RightButton" then LL.Roll.ToggleWindow() else LL.ToggleWindow() end
    end,
    tooltip = Tooltip,
  })
end)
