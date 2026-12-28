local _, LL = ...

---------------------------------------------------------------------------
-- The glass look is GlassLook.lua, shared with the other addons. This adds
-- LootLedger's green and the "are you sure?" window. /ll opacity sets how solid
-- the glass is.
---------------------------------------------------------------------------
local Glass = LL.GlassLook.New({
  accent = { 0.45, 0.9, 0.6 }, -- green, this addon's colour
  opacity = function() return LL.db and LL.db.opacity or 80 end,
  restoreFont = true,
})
LL.Glass = Glass

-- "Are you sure?" in our own window. Blizzard's StaticPopup is shared with
-- protected actions, so addon code there can get those blocked, and its
-- callbacks would run outside our log.
local ask
-- The second button only closes it unless no / onNo are given.
function Glass.Confirm(text, yes, onYes, no, onNo)
  if not ask then
    ask = Glass.Window("LootLedgerConfirm", "LootLedger", 340, 170)
    ask:SetPoint("CENTER", 0, 120)
    ask:SetFrameStrata("FULLSCREEN_DIALOG")
    ask.text = ask:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    ask.text:SetPoint("TOPLEFT", 16, -38)
    ask.text:SetWidth(308)
    ask.text:SetJustifyH("LEFT")
    ask.text:SetSpacing(2)
    ask.yes = Glass.Button(ask, "", 100)
    ask.yes:SetPoint("BOTTOMRIGHT", ask, "BOTTOM", -4, 12)
    ask.no = Glass.Button(ask, CANCEL, 100)
    ask.no:SetPoint("BOTTOMLEFT", ask, "BOTTOM", 4, 12)
  end
  ask.text:SetText(text)
  ask.yes:SetText(yes)
  ask.yes:SetScript("OnClick", function()
    ask:Hide()
    LL.Log.Add("confirm", yes)
    onYes()
  end)
  ask.no:SetText(no or CANCEL)
  ask.no:SetScript("OnClick", function()
    ask:Hide()
    LL.Log.Add("confirm", no or "cancelled")
    if onNo then onNo() end
  end)
  ask:Show()
end
