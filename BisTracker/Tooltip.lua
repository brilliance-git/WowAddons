-- BiS Tracker: tooltip lines.
--   Items: where the item sits on each list (slot and rank), what the other
--          list wants in that slot instead, whether you have it, and who drops it.
--   Units: in a dungeon, mousing over a boss lists the BiS items it drops.

local ADDON, ns = ...
local Lists, Sources = ns.Lists, ns.Sources
local Tooltip = {}
ns.Tooltip = Tooltip

local GREY = "|cff888888"

local function itemLines(tt, id)
  local w = Lists.Where(id)
  if not w then return end
  local core = ns.Core
  local slotName = Lists.SLOT_NAME[w.slot] or w.slot
  tt:AddLine(" ")
  local head = "|cffffd100BiS|r" .. (core.Have(id) and "  |cff40ff40(you have it)|r" or "")
  tt:AddLine(head)
  for li = 1, Lists.COUNT do
    local r = w[li]
    if r and r.rank then
      local rank
      if r.of <= 1 then rank = "BiS"
      elseif w.slot == "FINGER" or w.slot == "TRINKET" then rank = "pick " .. r.rank .. " of " .. r.of
      else rank = r.rank == 1 and ("BiS, " .. (r.of - 1) .. " alt" .. (r.of > 2 and "s" or ""))
                  or ("alt #" .. (r.rank - 1)) end
      tt:AddLine("  " .. Lists.Colored(li) .. ": |cffffffff" .. slotName .. "|r - " .. rank)
    else
      local others = r and r.others or {}
      if #others == 0 then
        tt:AddLine("  " .. Lists.Colored(li) .. ": " .. GREY .. "not listed (nothing for " .. slotName .. ")|r")
      else
        local first = core.ColoredName(others[1])
        local more = #others > 1 and (GREY .. " +" .. (#others - 1) .. "|r") or ""
        tt:AddLine("  " .. Lists.Colored(li) .. ": " .. GREY .. "wants|r " .. first .. more)
      end
    end
  end
  local s = Sources.For(id)
  if s and #s > 0 then
    for i = 1, math.min(3, #s) do
      local src = s[i]
      tt:AddLine("  " .. GREY .. "Drops:|r " .. (src.boss ~= "" and (src.boss .. " - ") or "") .. src.dungeon,
        0.8, 0.8, 0.8)
    end
    if #s > 3 then tt:AddLine("  " .. GREY .. "(+" .. (#s - 3) .. " more)|r") end
  end
end

local function onItem(tt, id)
  if not id or tt.bisDone == id then return end
  tt.bisDone = id
  itemLines(tt, id)
  tt:Show()
end

local function onUnit(tt, unit)
  if tt.bisUnitDone then return end
  unit = unit or "mouseover"
  if not (UnitExists(unit) and not UnitIsPlayer(unit)) then return end
  local items = ns.Dungeon.BossItems(UnitName(unit))
  if not items or #items == 0 then return end
  tt.bisUnitDone = true
  tt:AddLine(" ")
  tt:AddLine("|cffffd100Drops your BiS:|r")
  for _, id in ipairs(items) do
    local have = ns.Core.Have(id) and " |cff40ff40(have)|r" or ""
    tt:AddLine("  " .. Lists.Tag(id) .. " " .. ns.Core.ColoredName(id) .. have)
  end
  tt:Show()
end

local function idFromTooltip(tt)
  if not tt.GetItem then return nil end
  local _, link = tt:GetItem()
  return link and tonumber(link:match("|Hitem:(%d+)"))
end

function Tooltip.Install()
  -- Newer clients route everything through TooltipDataProcessor.
  if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tt, data)
      if tt.bisDone then return end
      local id = (data and data.id) or idFromTooltip(tt)
      if id then tt.bisDone = id; itemLines(tt, id) end
    end)
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, function(tt)
      if tt ~= GameTooltip then return end
      local _, unit = tt:GetUnit()
      onUnit(tt, unit)
    end)
  else
    for _, name in ipairs({ "GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2" }) do
      local tt = _G[name]
      if tt and tt.HookScript then
        tt:HookScript("OnTooltipSetItem", function(self) onItem(self, idFromTooltip(self)) end)
      end
    end
    GameTooltip:HookScript("OnTooltipSetUnit", function(self)
      local _, unit = self:GetUnit()
      onUnit(self, unit)
    end)
  end
  for _, name in ipairs({ "GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2" }) do
    local tt = _G[name]
    if tt and tt.HookScript then
      tt:HookScript("OnTooltipCleared", function(self) self.bisDone = nil; self.bisUnitDone = nil end)
    end
  end
end
