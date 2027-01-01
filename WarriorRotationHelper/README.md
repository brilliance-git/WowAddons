# Warrior Rotation Helper

Shows one icon with the next **Fury or Arms warrior** ability to press, and glows the **Overpower** icon on your EllesmereUI Cooldown Manager when Overpower is up, in any stance.

## Install

Run `.\scripts\deploy.ps1 WarriorRotationHelper` from the repo root (see the [repo README](../README.md)), or copy the `WarriorRotationHelper` folder into `World of Warcraft/_forever_/Interface/AddOns/`.

## The rotation icon

Single target:
Battle Shout > Recklessness (last 15s of Death Wish) > Sunder to 5 (off by default) > Whirlwind > Overpower (then Rend if it's missing) > Bloodthirst > Reckless Swings > Berserker Rage > Rend weave > Hamstring weave (30+ rage)

Execute (under 20%):
Battle Shout > Recklessness > Sunder to 5 > Overpower (Execute first if over 25 rage when swapping back) > Whirlwind > Reckless Swings > Execute > Berserker Rage (when you can't Execute)

**Overpower:** it only swaps in a gap (Bloodthirst and Whirlwind both 1.5s+ away, 2.5s+ of the window left). while the window is open the icon gets a pulsing orange border and an "OVERPOWER 3.2" countdown above it. A small icon to the right shows what comes next: Battle Stance > Overpower > Rend (if it's missing) > Berserker Stance. Before an Overpower swap it suggests spending rage down to 25, since that's what a stance swap keeps. Death Wish and potions are left to you.

**Rend weave:** when Rend is missing, Bloodthirst and Whirlwind are both 4s+ away and you have under 30 rage, it sends you to Battle Stance for Rend and back. `/wrh rend` turns it off.

**Heroic Strike:** has its own small icon to the left of the main one, because it goes on your next swing without a global cooldown: press it alongside the main suggestion. It lights up at 60+ rage (Arms 80+, `/wrh hs <n>`) and hides while one is queued and under 20% health. The game hides your rage in combat, so the addon never knows whether it is lit: it gives the game a threshold and the game sets the icon's opacity. `/wrh hs off` turns it off.

**Hamstring weave:** when nothing better can be pressed, it fills the free global cooldown with Hamstring for more Windfury, Sword Specialization and Flurry chances.

- It needs 30+ rage. `/wrh hamstring 40` changes that for the spec you're in.
- It waits if a main spell (Fury: Bloodthirst, Whirlwind; Arms: Mortal Strike, Slam) comes off cooldown before Hamstring's global cooldown would end. Those times are counted from your own casts, because the game hides them in combat.
- Never under 20% health (Execute wants the rage) or while Sweeping Strikes has charges.
- `/wrh hamstring wf` limits it to when Windfury Totem is up; `/wrh hamstring off` turns it off.

It only shows for Fury (you know Bloodthirst) or Arms (you know Mortal Strike), not when you know Shield Slam. In your Prot spec it stays quiet. This client has no talent-points API, so it goes by known spells; `/wrh spec` forces the current spec group on or off if that guesses wrong.

**Keybind:** the key that presses the suggested spell shows in the icon's top-right corner, read from your action bars (Blizzard or EllesmereUI) and key bindings, macros included. `/wrh debug` lists the key it found for each spell.

The icon shows in combat with a hostile target: bright when you can press the spell, greyed out, with no text, when it is the next one you are waiting on. To move it, use `/wrh move` (or Shift+click the minimap button): drag it, scroll to resize, right-click when done. Every session starts locked, and combat locks it.

This client makes some values "secret" during combat (cooldowns, sometimes auras and health). The addon skips anything it can't read instead of erroring, and logs it once. `/wrh probe` in combat records which values are readable.


## Arms

When you know Mortal Strike (and not Bloodthirst) the icon follows the Arms list instead, staying in Battle Stance (no swapping):

Battle Shout > Sweeping Strikes (cleave mode) > Overpower (whenever available) > Slam > Mortal Strike > Rend > Spearing Strike (under 85 rage) > Sunder to 5 (off by default) > Reckless Swings (under 30 rage) > Thunder Clap / Demoralizing Shout (off by default) > Hamstring weave (30+ rage) > Bloodrage (under 30 rage)

Execute (under 20%): Battle Shout > Sweeping Strikes (cleave mode) > Overpower > Slam (30+ rage) > Mortal Strike > Execute > Spearing Strike > Reckless Swings > Bloodrage (both under 30 rage). No Rend.

This is the order of the [wowsims](https://github.com/wowsims/forever) Arms rotation, without its stance swaps.

- **Slam** and **Mortal Strike** are close: Slam goes first because its global cooldown is only 1 second with Improved Slam. Without the rage for either, the list goes on to Rend and Spearing Strike.
- **Reckless Swings** and **Bloodrage** only show when you can't afford Mortal Strike. Bloodrage has no global cooldown, and shows when nothing else can be pressed.
- **Rend** is kept up above 20% health: with Bloodthrill, your main-hand hits only give Overpower procs while your Rend is on the target. A Rend that was dodged is suggested again; a parried one counts as up, because the game doesn't say whose attack was parried.
- **Spearing Strike** is used on cooldown because it generates 15 rage, as long as you're under 85 (with rage hidden in combat, assumed under). It's skipped while Sweeping Strikes has charges, except on Giants and Dragonkin, where it deals double damage. The creature type is remembered per mob from when it was last readable; an unknown type counts as a normal mob.
- **Cleave mode** switches on when you cast Sweeping Strikes and off when it's used up. The small icon then shows Cleave at 75+ rage instead of Heroic Strike, with a "CLEAVE" badge and a teal border on the main icon (orange still wins while Overpower is up). `/wrh cleave` keeps it always on, which also suggests Sweeping Strikes itself. Your buffs are hidden in combat, so charges are counted: 5 for 30s, one per melee cast or auto-attack. Misses or swings with no second enemy nearby may not use a real charge, so it can switch off a little early.
- **Per-target tracking:** Rend, Sunder Armor, Thunder Clap and Demoralizing Shout are remembered per mob (debuffs are hidden in combat), so swapping to an add and back keeps the boss's timers. If the game also hides the mob's ID (instances), it is recognised by its nameplate; without a readable nameplate, timers only last until you switch target. Everything is cleared when combat ends. Another warrior's casts during combat aren't seen.
- Thunder Clap and Demoralizing Shout are off by default (watch them on your CDM); `/wrh debuffs` turns them on.
- The pre-pull Battle Shout and Reckless Swings only show out of combat with `/wrh ooc` on.
- `/wrh rend` turns Rend off; `/wrh hs <n>` sets the Arms threshold (default 80) while you're Arms.
- No name or reason text under the icon for Arms: just the icon and its keybind.

## Overpower glow

While the Overpower window is open, the Overpower icon on your EllesmereUI CDM bars gets the Modern WoW Glow. Needs EllesmereUI; without it the rest of the addon works as normal.

How it decides a dodge was yours: the combat log is blocked for addons on this client, and the dodge event doesn't say who attacked.

- **Battle Stance:** follows the game itself, which only makes Overpower usable on your own dodge. Exact.
- **Other stances, solo:** any dodge by your target is yours.
- **Other stances, grouped:** only a dodge within 0.5s of one of your casts (a dodged Mortal Strike, Bloodthirst or Heroic Strike). A plain white swing dodged while grouped can't be told apart from someone else's, so it's missed; swapping to Battle Stance picks it up.

The window is 5 seconds, and ends early when you cast Overpower or change target.

## Commands

- `/wrh`: show the options
- `/wrh toggle`: rotation icon on/off (the glow has its own toggle)
- `/wrh move`: move mode: drag the icon, mouse wheel to resize, right-click to lock
- `/wrh lock`: lock / unlock the icon
- `/wrh reset`: put the icon back in the default spot and size
- `/wrh spec`: this spec group: automatic, always on, or always off
- `/wrh glow`: CDM Overpower glow on/off; `/wrh glow test` shows it once
- `/wrh sunder`: Sunder Armor suggestions on/off (off by default)
- `/wrh rend`: Rend weave on/off
- `/wrh opdelay <n>`: in Battle Stance, hold Overpower n seconds once usable (default 3, 0 = off)
- `/wrh hamstring always|wf|off|<rage>`: Hamstring weave mode for both specs, or the minimum rage for the current spec (default always, 30)
- `/wrh hs <n>`: Heroic Strike rage threshold for the current spec (Fury 60, Arms 80); `/wrh hs on|off` shows or hides its icon
- `/wrh cleave`: Arms cleave mode always on, or only while Sweeping Strikes is up (default)
- `/wrh debuffs`: Arms: Thunder Clap / Demoralizing Shout upkeep on/off (off by default)
- `/wrh scale <n>`: icon scale
- `/wrh ooc`: show the icon out of combat
- `/wrh minimap`: show / hide the minimap button
- `/wrh probe`: log which game values the addon can read right now (use in combat)
- `/wrh log`: the log window shared by all these addons (`/wrh log errors | clear | verbose | chat`)
- `/wrh debug`: list which spells were found, print decisions and glow changes to chat

## Minimap button

Left-click: rotation icon on/off. Shift+left-click: move / lock the icon. Right-click: open the log. Drag it around the minimap.
