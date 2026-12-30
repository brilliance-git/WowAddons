local _, RP = ...
local CreateFrame = RP.Log.CreateFrame   -- scripts on our frames log their errors
local W = RP.W
local Glass = W.Glass

---------------------------------------------------------------------------
-- Mailbox panel. Hidden until you click the "RaidPot payout" button next to
-- the mailbox, so nothing goes out until you decide to disburse.
---------------------------------------------------------------------------
RP.mailOpen = false

local panel, toggle

local function Build()
  if panel or not MailFrame then return end

  toggle = W.Button(MailFrame, "RaidPot payout", 120)
  toggle:SetPoint("TOPLEFT", MailFrame, "TOPRIGHT", 0, -30)
  local dark = toggle:CreateTexture(nil, "BACKGROUND", nil, -8) -- it sits on the game world, not on a window
  dark:SetAllPoints()
  dark:SetColorTexture(0.05, 0.07, 0.11, 0.9)
  toggle:SetScript("OnClick", function() panel:SetShown(not panel:IsShown()) end)

  panel = Glass.Window("RaidPotMailPanel", "RaidPot payout", 290, 400, MailFrame)
  panel:SetPoint("TOPLEFT", MailFrame, "TOPRIGHT", 0, -56)

  local prev = W.Button(panel, "<", 24)
  prev:SetPoint("TOPLEFT", 12, -30)
  local nxt = W.Button(panel, ">", 24)
  nxt:SetPoint("TOPRIGHT", -12, -30)
  prev:SetScript("OnClick", function() RP.CycleLedger(-1) end)
  nxt:SetScript("OnClick", function() RP.CycleLedger(1) end)
  panel.name = W.Label(panel, "", "GameFontNormal")
  panel.name:SetPoint("LEFT", prev, "RIGHT", 4, 0)
  panel.name:SetPoint("RIGHT", nxt, "LEFT", -4, 0)
  panel.name:SetJustifyH("CENTER")
  panel.name:SetWordWrap(false)

  panel.info = W.Label(panel, "")
  panel.info:SetPoint("TOPLEFT", 16, -60)
  panel.info:SetWidth(258)
  panel.info:SetSpacing(2)

  local list = W.List(panel, 254, 18, function(r)
    r.name = W.Label(r, "")
    r.name:SetPoint("LEFT", 4, 0)
    r.name:SetWidth(140)
    r.name:SetWordWrap(false)
    r.amount = W.Label(r, "")
    r.amount:SetPoint("RIGHT", -4, 0)
    r.amount:SetJustifyH("RIGHT")
  end)
  list.sf:SetPoint("TOPLEFT", 12, -136)
  list.sf:SetPoint("BOTTOMRIGHT", -24, 80)
  panel.list = list

  panel.status = W.Label(panel, "", "GameFontDisableSmall")
  panel.status:SetPoint("BOTTOMLEFT", 16, 58)
  panel.status:SetWidth(258)

  panel.send = W.Button(panel, "Send", 262, 26)
  panel.send:SetPoint("BOTTOM", 0, 28)
  panel.send:SetScript("OnClick", function() RP.Payout.SendNext(RP.Current()) end)

  local open = W.Button(panel, "Open ledger", 100, 20)
  open:SetPoint("BOTTOM", 0, 8)
  open:SetScript("OnClick", function()
    RaidPotFrame:Show()
    RP.OpenRaid(RP.Current())
  end)

  MailFrame:HookScript("OnShow", function() RP.mailOpen = true RP.Refresh() end)
  MailFrame:HookScript("OnHide", function() RP.mailOpen = false panel:Hide() end)
  RP.mailOpen = MailFrame:IsShown()
end

local function Update()
  if not panel or not RP.db then return end
  local L = RP.Current()
  local t = RP.Totals(L)
  local queue = RP.Payout.Queue(L)

  toggle:SetText(#queue > 0 and ("RaidPot: " .. #queue .. " owed") or "RaidPot payout")
  if not panel:IsShown() then return end

  panel.name:SetText(L and L.name or "|cff888888No ledger|r")
  if RP.KeepsAll(L) then
    local mailed = t.paid > 0 and ("Mailed: " .. RP.Money(t.paid) .. "\n") or ""
    panel.info:SetText(("Pot: %s\nRaid bank keeps: |cffffd100%s|r\n%sYour gold: %s"):format(
      RP.Money(t.pot), RP.Money(RP.BankKept(L, t)), mailed, RP.Money(GetMoney())))
  elseif L then
    local bank = L.bank and ("Raid bank keeps: " .. RP.Money(RP.BankKept(L, t)) .. "\n") or ""
    panel.info:SetText(("Pot: %s  (%d members)\n%sShare each: %s\nStill owed: |cffffd100%s|r to %d people\nYour gold: %s"):format(
      RP.Money(t.pot), t.members, bank, RP.Money(t.each), RP.Money(t.owed), #queue, RP.Money(GetMoney())))
  else
    panel.info:SetText("Create a ledger with /rpot new <group>.")
  end

  panel.list:Fill(#queue, function(r, i)
    r.name:SetText((i == 1 and "|cffffff00> |r" or "  ") .. queue[i].member.name)
    r.amount:SetText(RP.Money(queue[i].owed))
  end, L and RP.NobodyOwedText(L, t) or "")

  local sending = RP.Payout.sending
  local first = queue[1]
  if sending then
    panel.send:SetText("Sending to " .. sending.member.name .. "...")
    panel.send:Disable()
    panel.status:SetText("Waiting for the server to confirm.")
  elseif first then
    panel.send:SetText(("Send %s to %s"):format(RP.MoneyPlain(first.owed), first.member.name))
    local enough = GetMoney() >= first.owed + RP.MAIL_COST
    panel.send:SetEnabled(enough)
    panel.status:SetText(enough and "One click = one mail (30c postage each)." or "|cffff5555Not enough gold for the next payout.|r")
  else
    panel.send:SetText("Nothing to send")
    panel.send:Disable()
    panel.status:SetText("")
  end
end
table.insert(RP.refreshers, Update)

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("PLAYER_MONEY")
ev:SetScript("OnEvent", function(_, event)
  if event == "PLAYER_LOGIN" then
    Build()
    if panel then panel:HookScript("OnShow", Update) end
  end
  Update()
end)
