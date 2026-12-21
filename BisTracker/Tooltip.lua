-- BiS Tracker: tooltip lines.
--   Items: where the item sits on each list (slot and rank), what the other
--          list wants in that slot instead, whether you have it, and who drops it.
--   Units: in a dungeon, mousing over a boss lists the BiS items it drops.

local ADDON, ns = ...
local Lists, Sources = ns.Lists, ns.Sources
local Tooltip = {}
ns.Tooltip = Tooltip

local GREY = "|cff888888"

-- What we already added to each tooltip since it was last cleared. Kept in
-- our own table: writing fields onto Blizzard's tooltips can taint them.
local doneItem = setmetatable({}, { __mode = "k" })
local doneUnit = setmetatable({}, { __mode = "k" })
local loggedBoss = {}   -- boss tooltips already logged (once each per session)

local function itemLines(tt, id)
  local w = Lists.Where(id)
  if not w then return end
  local core = ns.Core
  tt:AddLine(" ")
  local valor = Lists.ValorFor(id)
  local head = "|cffffd100BiS|r" .. (core.Have(id) and "  |cff40ff40(you have it)|r"
    or valor and ("  |cff40c0ff(upgrade your " .. core.ColoredName(valor) .. " |cff40c0ffthrough the T0.5 quests)|r") or "")
  tt:AddLine(head)
  for li = 1, Lists.COUNT do
    local r = w[li]
    local slotName = Lists.SLOT_NAME[r.slot] or r.slot
    if r.rank then
      local better = Lists.Outgrown(li, id)
      tt:AddLine("  " .. Lists.Colored(li) .. ": |cffffffff" .. slotName .. "|r - " .. Lists.RankText(r)
        .. (better and (GREY .. (core.Have(better) and " - you have better:|r " or " - your Valor upgrades to better:|r ")
          .. core.ColoredName(better)) or ""))
    else
      local others = r.others or {}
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
  else
    local cat, text = Sources.Guide(id)
    if cat then tt:AddLine("  " .. GREY .. "Source:|r " .. (text or cat) .. GREY .. " (" .. cat .. ")|r", 0.8, 0.8, 0.8) end
  end
end

-- resize: the old OnTooltipSet* hooks need a Show() to fit the new lines;
-- TooltipDataProcessor sizes the tooltip itself, so it must not be called there.
-- In TooltipDataProcessor mode the post-call runs once per fresh tooltip
-- (for every tooltip, not just the four we clear), so no repeat check there.
local function onItem(tt, id, resize)
  if not id or (resize and doneItem[tt] == id) then return end
  doneItem[tt] = id
  itemLines(tt, id)
  if resize then tt:Show() end
end

-- Bosses are moused over in the world, so we always ask about "mouseover":
-- the unit token the tooltip itself reports is a secret value on this client
-- and erroring on it is what 1.3.1 did.
local function onUnit(tt, resize)
  if doneUnit[tt] then return end
  -- Boss lines only matter in a dungeon; skip everything else (nameplates,
  -- unit frames, combat) without touching the tooltip.
  if not ns.Dungeon.Active() then return end
  local name, _, player = ns.Core.UnitInfo("mouseover")
  if not name or player then return end
  ns.Dungeon.Seen(name)
  local items = ns.Dungeon.BossItems(name)
  if not items or #items == 0 then return end
  doneUnit[tt] = true
  if not loggedBoss[name] then
    loggedBoss[name] = true
    ns.Log.Add("tooltip", "boss", name, "drops", #items, "list item(s)")
  end
  tt:AddLine(" ")
  tt:AddLine("|cffffd100Drops your BiS:|r")
  for _, id in ipairs(items) do
    local have = ns.Core.HaveSuffix(id)
    tt:AddLine("  " .. Lists.Tag(id) .. " " .. ns.Core.ColoredName(id) .. have)
  end
  if resize then tt:Show() end
end

local function idFromTooltip(tt)
  if not tt.GetItem then return nil end
  local _, link = tt:GetItem()
  return link and tonumber(link:match("|Hitem:(%d+)"))
end

function Tooltip.Install()
  local G = ns.Log.Guard
  -- Newer clients route everything through TooltipDataProcessor.
  if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
    Tooltip.mode = "TooltipDataProcessor"
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, G("tooltipItem", function(tt, data)
      onItem(tt, (data and data.id) or idFromTooltip(tt), false)
    end))
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, G("tooltipUnit", function(tt)
      if tt ~= GameTooltip or not ns.Dungeon.Active() then return end
      onUnit(tt, false)
    end))
  else
    Tooltip.mode = "OnTooltipSet* hooks"
    for _, name in ipairs({ "GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2" }) do
      local tt = _G[name]
      if tt and tt.HookScript then
        tt:HookScript("OnTooltipSetItem", G("tooltipItem", function(self) onItem(self, idFromTooltip(self), true) end))
      end
    end
    GameTooltip:HookScript("OnTooltipSetUnit", G("tooltipUnit", function(self)
      if not ns.Dungeon.Active() then return end
      onUnit(self, true)
    end))
  end
  for _, name in ipairs({ "GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2" }) do
    local tt = _G[name]
    if tt and tt.HookScript then
      tt:HookScript("OnTooltipCleared", function(self) doneItem[self] = nil; doneUnit[self] = nil end)
    end
  end
  ns.Log.Add("init", "tooltips via", Tooltip.mode)
end
