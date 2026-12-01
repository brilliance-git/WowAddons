-- BiS Tracker: colored borders on list items in your bags, the loot window
-- and Need/Greed roll frames. Blue = list 1, orange = list 2, gold = both.
-- Works with Blizzard's default bags; other bag addons still get the tooltip.

local ADDON, ns = ...
local Lists = ns.Lists
local Highlight = {}
ns.Highlight = Highlight

local getContainerItemID = (C_Container and C_Container.GetContainerItemID) or GetContainerItemID

-- Our border texture per Blizzard button. Kept in our own table: writing
-- fields onto Blizzard's frames can taint them ("blocked from an action").
local glows = setmetatable({}, { __mode = "k" })

local function glow(button, id)
  if not button then return end
  local r, g, b
  if id then r, g, b = Lists.HighlightColor(id) end
  local t = glows[button]
  if not r then
    if t then t:Hide() end
    return
  end
  if not t then
    t = button:CreateTexture(nil, "OVERLAY")
    t:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
    t:SetBlendMode("ADD")
    local w = button:GetWidth()
    if not w or w < 10 then w = 37 end
    t:SetSize(w * 1.75, w * 1.75)
    t:SetPoint("CENTER", button, "CENTER", 0, 0)
    glows[button] = t
  end
  t:SetVertexColor(r, g, b)
  t:Show()
end

---------------------------------------------------------------------------
-- Bags
---------------------------------------------------------------------------

local function updateContainer(frame)
  if not (frame and frame:IsShown() and getContainerItemID) then return end
  local bag = frame:GetID()
  local name = frame:GetName()
  for i = 1, 36 do
    local btn = _G[name .. "Item" .. i]
    if not btn then break end
    local id
    if btn:IsShown() then
      local ok, v = pcall(getContainerItemID, bag, btn:GetID())
      if ok then id = v end
    end
    glow(btn, id)
  end
end

function Highlight.Bags()
  for i = 1, (NUM_CONTAINER_FRAMES or 13) do
    updateContainer(_G["ContainerFrame" .. i])
  end
end

---------------------------------------------------------------------------
-- Loot window and rolls
---------------------------------------------------------------------------

function Highlight.Loot()
  for i = 1, (LOOTFRAME_NUMBUTTONS or 4) do
    local btn = _G["LootButton" .. i]
    if btn then
      local id
      if btn:IsShown() and btn.slot and GetLootSlotLink then
        local ok, link = pcall(GetLootSlotLink, btn.slot)
        id = ok and link and tonumber(link:match("|Hitem:(%d+)"))
      end
      glow(btn, id)
    end
  end
end

function Highlight.Rolls()
  for i = 1, (NUM_GROUP_LOOT_FRAMES or 4) do
    local f = _G["GroupLootFrame" .. i]
    if f then
      local id
      if f:IsShown() and f.rollID and GetLootRollItemLink then
        local link = GetLootRollItemLink(f.rollID)
        id = link and tonumber(link:match("|Hitem:(%d+)"))
      end
      glow(f.IconFrame or _G["GroupLootFrame" .. i .. "IconFrame"], id)
    end
  end
end

function Highlight.Refresh()
  Highlight.Bags()
  if LootFrame and LootFrame:IsShown() then Highlight.Loot() end
end

function Highlight.Install()
  if ContainerFrame_Update then
    hooksecurefunc("ContainerFrame_Update", updateContainer)
  end
  for i = 1, (NUM_CONTAINER_FRAMES or 13) do
    local f = _G["ContainerFrame" .. i]
    if f then f:HookScript("OnShow", function(self) C_Timer.After(0, function() updateContainer(self) end) end) end
  end
  if LootFrame_Update then hooksecurefunc("LootFrame_Update", Highlight.Loot) end
  if LootFrame then LootFrame:HookScript("OnShow", function() C_Timer.After(0, Highlight.Loot) end) end
  if GroupLootFrame_OpenNewFrame then
    hooksecurefunc("GroupLootFrame_OpenNewFrame", function() C_Timer.After(0, Highlight.Rolls) end)
  end
end
