local _, LL = ...
local CreateFrame = LL.Log.CreateFrame   -- scripts on our frames log their errors
local C_Timer = LL.Log.Timer

---------------------------------------------------------------------------
-- Payouts. One click = one mail. A member is only marked paid once the game says
-- the mail was sent, or your gold drops by exactly that amount plus postage.
--
-- The mail in flight is saved in LL.db.pendingPay, so a reload or disconnect
-- can't lose track of it. If there's no clear answer, nobody is paid until you
-- say whether that mail went out: guessing could pay someone twice.
---------------------------------------------------------------------------
local Payout = {}
LL.Payout = Payout

local TIMEOUT = 15
local REFUSED_AFTER = 3 -- seconds to wait for the gold after a "mail failed"
Payout.sending = nil    -- { gold = your gold at the last look } while waiting for the server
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

-- LL.db.pendingPay = { ledger = id, name, amount, before = your gold, ts }
local function Finish(success, why)
  local p = LL.db.pendingPay
  Payout.sending = nil
  LL.db.pendingPay = nil
  if not p then return end
  if success then
    local L = LL.db.ledgers[p.ledger]
    local m = L and LL.FindMember(L, p.name)
    if m then m.paid = (m.paid or 0) + p.amount end
    if L then
      L.payouts[#L.payouts + 1] = { to = p.name, amount = p.amount, ts = p.ts, char = LL.UnitFullName("player") }
    end
    if not m then LL.Log.Warn("payout", "paid", p.name, p.amount, "but they're no longer on ledger", p.ledger) end
    LL.Print(("Mailed %s to %s."):format(LL.Money(p.amount), p.name))
  else
    LL.Error(("Mail to %s not sent: %s"):format(p.name, why or "unknown error"))
  end
  LL.Refresh()
end

-- A mail with no clear answer: only you can tell, from your gold or by asking
function Payout.AskPending()
  local p = LL.db.pendingPay
  if not p or Payout.sending then return end
  LL.Glass.Confirm(("The game never confirmed the mail of %s to |cffffff00%s|r (%s).\n\nYou had %s before it, and have %s now. Did it go out? If you're not sure, ask them before you answer."):format(
    LL.Money(p.amount), p.name, date("%b %d %H:%M", p.ts), LL.Money(p.before), LL.Money(GetMoney())),
    "It was sent", function() if LL.db.pendingPay == p then Finish(true) end end,
    "Not sent", function() if LL.db.pendingPay == p then Finish(false, "you said it didn't go out. It's back in the list.") end end)
end

local function IsThisMail(drop)
  local p = LL.db.pendingPay
  return p ~= nil and drop >= p.amount and drop <= p.amount + LL.MAIL_COST
end

local function Unclear()
  Payout.sending = nil
  LL.Log.Warn("payout", "no confirmation for", LL.db.pendingPay.name, LL.db.pendingPay.amount, "| gold before",
    LL.db.pendingPay.before, "now", GetMoney())
  LL.Refresh()
  Payout.AskPending()
end

function Payout.SendNext(L)
  if Payout.sending then return LL.Error("Still waiting for the last mail to go through.") end
  -- Both addons hold a copy of the same ledgers; only one of them may pay out.
  if LL.RaidPotLoaded() then
    return LL.Error("RaidPot is enabled too. Pay from RaidPot, or disable it and /reload to pay from LootLedger.")
  end
  if LL.db.pendingPay then return Payout.AskPending() end
  if not LL.mailOpen then return LL.Error("Open a mailbox first.") end
  local q = Payout.Queue(L)[1]
  if not q then return LL.Print("Everyone in " .. (L and L.name or "this ledger") .. " is paid up.") end

  if L.importedFrom and not L.payHere then
    return LL.Glass.Confirm(("|cffffff00%s|r was copied from RaidPot. Its payouts are included up to %s.\n\nHas anyone been paid from RaidPot since then? If so, cancel, enable RaidPot and log in once so LootLedger can read them."):format(
      L.name, L.paidSynced and date("%b %d %H:%M", L.paidSynced) or "the day it was copied"),
      "Nobody, pay", function()
        L.payHere = true
        LL.Log.Add("payout", "paying", L.name, "from here now")
        LL.Refresh()
        LL.Print("Payouts for " .. L.name .. " are on. Click Send again.")
      end)
  end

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

  ClearSendMail()
  if SetSendMailMoney(amount) == false then
    ClearSendMail()
    return LL.Error("The game wouldn't attach " .. LL.Money(amount) .. " to the mail, so nothing was sent.")
  end
  gen = gen + 1
  local myGen = gen
  LL.db.pendingPay = { ledger = L.id, name = m.name, amount = amount, before = money, ts = time() }
  Payout.sending = { gold = money }
  LL.Log.Add("payout", "mailing", LL.MailName(m.name), "copper", amount, "| gold before", money)
  SendMail(LL.MailName(m.name), subject, body)
  LL.Refresh()

  C_Timer.After(TIMEOUT, function()
    if not Payout.sending or myGen ~= gen then return end
    if IsThisMail(money - GetMoney()) then Finish(true) else Unclear() end
  end)
end

local ev = CreateFrame("Frame")
for _, e in ipairs({ "MAIL_SEND_SUCCESS", "MAIL_SUCCESS", "MAIL_FAILED", "PLAYER_MONEY" }) do pcall(ev.RegisterEvent, ev, e) end
ev:SetScript("OnEvent", function(_, event, itemID)
  local s = Payout.sending
  if not s then return end
  local gold = GetMoney()
  local drop = s.gold - gold
  s.gold = gold
  if IsThisMail(drop) then
    LL.Log.Add("payout", event, "| gold dropped by", drop)
    return Finish(true)
  end
  if event == "PLAYER_MONEY" then return end
  LL.Log.Add("payout", event, itemID)
  if event == "MAIL_SEND_SUCCESS" then return Finish(true) end
  -- The other two also fire for mail you take from the inbox, with the item's ID
  -- when there is one. So a success waits for the gold to drop, and a failure
  -- only counts if it hasn't dropped a moment later.
  if event == "MAIL_FAILED" and itemID == nil then
    local myGen = gen
    C_Timer.After(REFUSED_AFTER, function()
      if Payout.sending and myGen == gen then
        Finish(false, "the game refused the mail (wrong name, mailbox full, or too far from the mailbox?)")
      end
    end)
  end
end)
