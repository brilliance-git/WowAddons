# Warrior Rotation Helper changelog

## 1.1.1
- Listed under a **Custom** category in the in-game AddOns list.
- Icon in the in-game AddOns list (gold sword in a rotation arrow, on red).

## 1.1
- Glows the Overpower icon on the EllesmereUI Cooldown Manager while the Overpower window is open, in any stance (merged in from the separate OverpowerDodgeGlow addon). `/wrh glow` toggles it, `/wrh glow test` previews it.
- The glow works without the Fury spec check and with the rotation icon turned off; it stays off if EllesmereUI isn't loaded.
- In Battle Stance, a proc the game shows but the addon didn't see (your white swing dodged while grouped) now starts the Overpower window, so it carries on after swapping back to Berserker.

## 1.0
- One icon with the next Fury ability to press: single-target and execute priority, Battle Stance swaps for Overpower, Sunder to 5, Heroic Strike over a rage threshold.
- Dodges are read from `UNIT_COMBAT` on your target (the combat log is blocked for addons on this client): one counts as yours when solo, or within 0.5s of one of your casts.
- Pauses itself for non-Fury and Prot Fury builds. Copyable log window (`/wrh log`).
