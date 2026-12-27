local _, LL = ...
local CreateFrame = LL.Log.CreateFrame   -- scripts on our frames log their errors

---------------------------------------------------------------------------
-- Minimap button. Left-click: open/close LootLedger. Drag: move it around the
-- minimap. /ll minimap shows or hides it.
-- Named "LootLedgerMinimapButton" and parented to Minimap so minimap addons
-- (EllesmereUI's button bar) pick it up like any other addon button.
---------------------------------------------------------------------------
local btn

local function Settings()
  LL.db.minimap = type(LL.db.minimap) == "table" and LL.db.minimap or {}
  local s = LL.db.minimap
  s.angle = tonumber(s.angle) or 195
  return s
end

local function UpdatePosition()
  if not btn or btn:GetParent() ~= Minimap then return end -- another addon owns its placement
  local a = math.rad(Settings().angle)
  local x, y = math.cos(a), math.sin(a)
  local shape = GetMinimapShape and GetMinimapShape() or "ROUND"
  if shape == "SQUARE" then
    x = math.max(-1, math.min(1, x * 1.4142))
    y = math.max(-1, math.min(1, y * 1.4142))
  end
  local rw, rh = Minimap:GetWidth() / 2 + 6, Minimap:GetHeight() / 2 + 6
  btn:ClearAllPoints()
  btn:SetPoint("CENTER", Minimap, "CENTER", x * rw, y * rh)
end

local function OnDragUpdate()
  local mx, my = Minimap:GetCenter()
  local scale = Minimap:GetEffectiveScale()
  local px, py = GetCursorPosition()
  px, py = px / scale, py / scale
  Settings().angle = math.deg(math.atan2(py - my, px - mx)) % 360
  UpdatePosition()
end

local function ShowTooltip(self)
  GameTooltip:SetOwner(self, "ANCHOR_LEFT")
  GameTooltip:AddLine("LootLedger")
  local L = LL.Current()
  if L then
    local t = LL.Totals(L)
    GameTooltip:AddLine(L.name, 1, 1, 1)
    GameTooltip:AddDoubleLine("Pot", LL.Money(t.pot), 0.8, 0.8, 0.8, 1, 1, 1)
    GameTooltip:AddDoubleLine("Each (" .. t.members .. ")", LL.Money(t.each), 0.8, 0.8, 0.8, 1, 1, 1)
    GameTooltip:AddDoubleLine("Still owed", LL.Money(t.owed), 0.8, 0.8, 0.8, 1, 0.82, 0)
  else
    GameTooltip:AddLine("No ledger yet", 0.6, 0.6, 0.6)
  end
  GameTooltip:AddLine(" ")
  GameTooltip:AddLine("|cffffff00Click|r ledger, |cffffff00right-click|r rolls, |cffffff00drag|r to move", 0.7, 0.7, 0.7)
  GameTooltip:Show()
end

local function Create()
  if btn or not Minimap then return end
  btn = CreateFrame("Button", "LootLedgerMinimapButton", Minimap)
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
  icon:SetTexture("Interface\\Icons\\INV_Misc_Book_09")
  icon:SetSize(17, 17)
  icon:SetPoint("TOPLEFT", 7, -6)
  icon:SetTexCoord(0.05, 0.95, 0.05, 0.95)
  btn.icon = icon
  local border = btn:CreateTexture(nil, "OVERLAY")
  border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  border:SetSize(53, 53)
  border:SetPoint("TOPLEFT")

  btn:SetScript("OnClick", function(_, button)
    if button == "RightButton" then LL.Roll.ToggleWindow() else LL.ToggleWindow() end
  end)
  btn:SetScript("OnDragStart", function(self)
    if self:GetParent() ~= Minimap then return end
    self:SetScript("OnUpdate", OnDragUpdate)
  end)
  btn:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
  btn:SetScript("OnEnter", ShowTooltip)
  btn:SetScript("OnLeave", GameTooltip_Hide)

  UpdatePosition()
  btn:SetShown(not Settings().hide)
end

function LL.ToggleMinimapButton()
  local s = Settings()
  s.hide = not s.hide
  if btn then btn:SetShown(not s.hide) end
  LL.Print(s.hide and "Minimap button hidden (/ll minimap to show it)." or "Minimap button shown.")
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function() if LL.db then Create() end end)
