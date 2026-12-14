# Warrior Rotation Helper

Shows one icon with the next **Fury warrior** ability to press, and glows the **Overpower** icon on your EllesmereUI Cooldown Manager when Overpower is up, in any stance.

## Install

Run `.\scripts\deploy.ps1 WarriorRotationHelper` from the repo root (see the [repo README](../README.md)), or copy the `WarriorRotationHelper` folder into `World of Warcraft/_forever_/Interface/AddOns/`.

## The rotation icon

Single target:
Battle Shout > Recklessness (last 15s of Death Wish) > Sunder to 5 > Whirlwind > Overpower (then Rend if it's missing) > Bloodthirst > Reckless Swings > Berserker Rage > Hamstring (with Windfury Totem) > Heroic Strike (60+ rage)

Execute (under 20%):
Battle Shout > Recklessness > Sunder to 5 > Overpower (Execute first if over 25 rage when swapping back) > Whirlwind > Reckless Swings > Execute > Berserker Rage (when you can't Execute)

Before an Overpower swap it suggests spending rage down to 25, since that's what a stance swap keeps. Death Wish and potions are left to you.

It only shows for Fury builds (Bloodthirst known, or most points in Fury) and stays quiet for Prot Fury (5+ Protection points by default).

## Overpower glow

While the Overpower window is open, the Overpower icon on your EllesmereUI CDM bars gets the Modern WoW Glow. Needs EllesmereUI; without it the rest of the addon works as normal.

How it decides a dodge was yours: the combat log is blocked for addons on this client, and the dodge event doesn't say who attacked.

- **Battle Stance:** follows the game itself, which only makes Overpower usable on your own dodge. Exact.
- **Other stances, solo:** any dodge by your target is yours.
- **Other stances, grouped:** only a dodge within 0.5s of one of your casts (a dodged Mortal Strike, Bloodthirst or Heroic Strike). A plain white swing dodged while grouped can't be told apart from someone else's, so it's missed; swapping to Battle Stance picks it up.

The window is 5 seconds, and ends early when you cast Overpower or change target.

## Commands

- `/wrh`: show the options
- `/wrh lock`: lock / unlock the icon (drag it while unlocked)
- `/wrh glow`: CDM Overpower glow on/off; `/wrh glow test` shows it once
- `/wrh sunder`: Sunder Armor suggestions on/off
- `/wrh hs <n>`: Heroic Strike rage threshold (default 60)
- `/wrh scale <n>`: icon scale
- `/wrh ooc`: show the icon out of combat
- `/wrh toggle`: rotation icon on/off (the glow has its own toggle)
- `/wrh spec`: turn the Fury spec check off/on
- `/wrh prot <n>`: Protection points that count as Prot Fury (default 5)
- `/wrh log`: copyable log window (`/wrh log verbose`, `/wrh log clear`)
- `/wrh debug`: list which spells were found, print decisions and glow changes to chat
