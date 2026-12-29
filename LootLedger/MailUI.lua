local _, LL = ...
local CreateFrame = LL.Log.CreateFrame   -- scripts on our frames log their errors
local W = LL.W

---------------------------------------------------------------------------
-- Mailbox panel. Hidden until you click the "LootLedger payout" button next to
-- the mailbox, so nothing goes out until you decide to disburse.
---------------------------------------------------------------------------
LL.mailOpen = false

local panel, toggle

local function Build()
  if panel or not MailFrame or LL.RaidPotLoaded() then return end -- RaidPot's own panel sits there

  toggle = W.Button(MailFrame, "LootLedger payout", 120)
  toggle:SetPoint("TOPLEFT", MailFrame, "TOPRIGHT", 0, -30)
  toggle:SetScript("OnClick", function() panel:SetShown(not panel:IsShown()) end)

  panel = LL.Glass.Window("LootLedgerMailPanel", "LootLedger payout", 290, 400, MailFrame)
  panel:SetPoint("TOPLEFT", MailFrame, "TOPRIGHT", 0, -56)

  local prev = W.Button(panel, "<", 24)
  prev:SetPoint("TOPLEFT", 12, -30)
  local nxt = W.Button(panel, ">", 24)
  nxt:SetPoint("TOPRIGHT", -12, -30)
  prev:SetScript("OnClick", function() LL.CycleLedger(-1) end)
  nxt:SetScript("OnClick", function() LL.CycleLedger(1) end)
  panel.name = W.Label(panel, "", "GameFontNormal")
  panel.name:SetPoint("LEFT", prev, "RIGHT", 4, 0)
  panel.name:SetPoint("RIGHT", nxt, "LEFT", -4, 0)
  panel.name:SetJustifyH("CENTER")
  panel.name:SetWordWrap(false)

  panel.info = W.Label(panel, "")
  panel.info:SetPoint("TOPLEFT", 16, -60)
  panel.info:SetWidth(258)
  panel.info:SetSpacing(2)

  local list = W.List(panel, 230, 18, function(r)
    r.name = W.Label(r, "")
    r.name:SetPoint("LEFT", 4, 0)
    r.name:SetWidth(140)
    r.name:SetWordWrap(false)
    r.amount = W.Label(r, "")
    r.amount:SetPoint("RIGHT", -4, 0)
    r.amount:SetJustifyH("RIGHT")
  end)
  list.sf:SetPoint("TOPLEFT", 12, -136)
  list.sf:SetPoint("BOTTOMRIGHT", -34, 80)
  panel.list = list

  panel.status = W.Label(panel, "", "GameFontDisableSmall")
  panel.status:SetPoint("BOTTOMLEFT", 16, 58)
  panel.status:SetWidth(258)

  panel.send = W.Button(panel, "Send", 262, 26)
  panel.send:SetPoint("BOTTOM", 0, 28)
  panel.send:SetScript("OnClick", function() LL.Payout.SendNext(LL.Current()) end)

  local open = W.Button(panel, "Open ledger", 100, 20)
  open:SetPoint("BOTTOM", 0, 8)
  open:SetScript("OnClick", function() if not LootLedgerFrame:IsShown() then LL.ToggleWindow() end end)

  MailFrame:HookScript("OnShow", LL.Log.Guard("MailFrame:OnShow", function() LL.mailOpen = true LL.Refresh() end))
  MailFrame:HookScript("OnHide", LL.Log.Guard("MailFrame:OnHide", function() LL.mailOpen = false panel:Hide() end))
  LL.mailOpen = MailFrame:IsShown()
end

local function Update()
  if not panel or not LL.db then return end
  local L = LL.Current()
  local t = LL.Totals(L)
  local queue = LL.Payout.Queue(L)

  toggle:SetText(#queue > 0 and ("LootLedger: " .. #queue .. " owed") or "LootLedger payout")
  if not panel:IsShown() then return end

  panel.name:SetText(L and L.name or "|cff888888No ledger|r")
  if L then
    local bank = L.bank and ("Raid bank keeps: " .. LL.Money(t.bank) .. "\n") or ""
    panel.info:SetText(("Pot: %s  (%d members)\n%sShare each: %s\nStill owed: |cffffd100%s|r to %d people\nYour gold: %s"):format(
      LL.Money(t.pot), t.members, bank, LL.Money(t.each), LL.Money(t.owed), #queue, LL.Money(GetMoney())))
  else
    panel.info:SetText("Create a ledger with /ll new <group>.")
  end

  panel.list:Fill(#queue, function(r, i)
    r.name:SetText((i == 1 and "|cffffff00> |r" or "  ") .. queue[i].member.name)
    r.amount:SetText(LL.Money(queue[i].owed))
  end, L and LL.NobodyOwedText(t) or "")

  local pending = LL.db.pendingPay
  local sending = LL.Payout.sending and pending
  local first = queue[1]
  if sending then
    panel.send:SetText("Sending to " .. sending.name .. "...")
    panel.send:Disable()
    panel.status:SetText(LL.Payout.sending.popup and "|cffff9933The game is asking you to confirm this mail. Accept or cancel its pop-up.|r"
      or "Waiting for the server to confirm.")
  elseif pending then
    panel.send:SetText("Did " .. pending.name .. "'s mail go out?")
    panel.send:Enable()
    panel.status:SetText("|cffff9933The last mail was never confirmed. Answer that before paying anyone else.|r")
  elseif first then
    panel.send:SetText(("Send %s to %s"):format(LL.MoneyPlain(first.owed), first.member.name))
    local enough = GetMoney() >= first.owed + LL.MAIL_COST
    panel.send:SetEnabled(enough)
    panel.status:SetText(enough and "One click = one mail (30c postage each)." or "|cffff5555Not enough gold for the next payout.|r")
  else
    panel.send:SetText("Nothing to send")
    panel.send:Disable()
    panel.status:SetText("")
  end
end
table.insert(LL.refreshers, Update)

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
