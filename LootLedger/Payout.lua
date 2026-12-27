local _, LL = ...
local CreateFrame = LL.Log.CreateFrame   -- scripts on our frames log their errors
local C_Timer = LL.Log.Timer

---------------------------------------------------------------------------
-- Payouts. One click = one mail. A member is only marked paid after the game
-- confirms the mail went out (or, if no confirmation arrives, after your gold
-- dropped by exactly that amount).
---------------------------------------------------------------------------
local Payout = {}
LL.Payout = Payout

local TIMEOUT = 15
Payout.sending = nil -- { ledger, member, amount, moneyBefore, gen }
local gen = 0

-- Members still owed money, in roster order
function Payout.Queue(L)
  local out = {}
  if not L then return out end
  local each = LL.Totals(L).each
  for _, m in ipairs(L.roster) do
    local owed = LL.Owed(L, m, each)
    if owed > 0 then out[#out + 1] = { member = m, owed = owed } end
  end
  return out
end

local function Finish(success, why)
  local s = Payout.sending
  if not s then return end
  Payout.sending = nil
  if success then
    s.member.paid = (s.member.paid or 0) + s.amount
    s.ledger.payouts[#s.ledger.payouts + 1] = {
      to = s.member.name, amount = s.amount, ts = time(), char = LL.UnitFullName("player"),
    }
    LL.Print(("Mailed %s to %s."):format(LL.Money(s.amount), s.member.name))
  else
    LL.Error(("Mail to %s not sent: %s"):format(s.member.name, why or "unknown error"))
  end
  LL.Refresh()
end

function Payout.SendNext(L)
  if Payout.sending then return LL.Error("Still waiting for the last mail to go through.") end
  -- Both addons hold a copy of the same ledgers; only one of them may pay out.
  if LL.RaidPotLoaded() then
    return LL.Error("RaidPot is enabled too. Pay from RaidPot, or disable it and /reload to pay from LootLedger.")
  end
  if not LL.mailOpen then return LL.Error("Open a mailbox first.") end
  local q = Payout.Queue(L)[1]
  if not q then return LL.Print("Everyone in " .. (L and L.name or "this ledger") .. " is paid up.") end

  local m, amount = q.member, q.owed
  if LL.IsMe(m.name) then
    return LL.Error("You can't mail yourself. Mark " .. m.name .. " as 'keep' on the Roster tab.")
  end
  local money = GetMoney()
  if money < amount + LL.MAIL_COST then
    return LL.Error(("Not enough gold to pay %s %s (you have %s)."):format(m.name, LL.Money(amount), LL.Money(money)))
  end

  local subject = ("LootLedger: %s"):format(L.name):sub(1, 60)
  local body = ("Hi %s, here is your share of %s: %s.\n\nPot %s split %d ways. Thanks for raiding!"):format(
    m.name:match("^%S+") or m.name, L.name, LL.MoneyPlain(amount),
    LL.MoneyPlain(LL.Totals(L).pot), #L.roster)

  gen = gen + 1
  local myGen = gen
  Payout.sending = { ledger = L, member = m, amount = amount, moneyBefore = money }

  LL.Log.Add("payout", "mailing", LL.MailName(m.name), "copper", amount, "| gold before", money)
  ClearSendMail()
  SetSendMailMoney(amount)
  SendMail(LL.MailName(m.name), subject, body)
  LL.Refresh()

  C_Timer.After(TIMEOUT, function()
    local s = Payout.sending
    if not s or myGen ~= gen then return end
    -- No confirmation: trust the gold
    if GetMoney() <= s.moneyBefore - s.amount then
      Finish(true)
    else
      Finish(false, "no confirmation from the server after " .. TIMEOUT .. "s, and your gold didn't change. Check your gold before retrying.")
    end
  end)
end

local ev = CreateFrame("Frame")
-- Gargul on this client listens to MAIL_SUCCESS; Blizzard's UI uses MAIL_SEND_SUCCESS. Take either.
for _, e in ipairs({ "MAIL_SEND_SUCCESS", "MAIL_SUCCESS", "MAIL_FAILED" }) do pcall(ev.RegisterEvent, ev, e) end
ev:SetScript("OnEvent", function(_, event)
  if not Payout.sending then return end
  LL.Log.Add("payout", event)
  if event ~= "MAIL_FAILED" then
    Finish(true)
  else
    Finish(false, "the game refused the mail (wrong name, mailbox full, or too far from the mailbox?)")
  end
end)
