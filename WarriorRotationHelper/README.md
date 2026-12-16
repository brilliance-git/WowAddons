# Warrior Rotation Helper

Shows one icon with the next **Fury or Arms warrior** ability to press, and glows the **Overpower** icon on your EllesmereUI Cooldown Manager when Overpower is up, in any stance.

## Install

Run `.\scripts\deploy.ps1 WarriorRotationHelper` from the repo root (see the [repo README](../README.md)), or copy the `WarriorRotationHelper` folder into `World of Warcraft/_forever_/Interface/AddOns/`.

## The rotation icon

Single target:
Battle Shout > Recklessness (last 15s of Death Wish) > Sunder to 5 (off by default) > Whirlwind > Overpower (then Rend if it's missing) > Bloodthirst > Reckless Swings > Berserker Rage > Rend weave > Heroic Strike (60+ rage) > Hamstring spam (30+ rage)

Execute (under 20%):
Battle Shout > Recklessness > Sunder to 5 > Overpower (Execute first if over 25 rage when swapping back) > Whirlwind > Reckless Swings > Execute > Berserker Rage (when you can't Execute)

**Overpower:** it only swaps in a gap (Bloodthirst and Whirlwind both 1.5s+ away, 2.5s+ of the window left). while the window is open the icon gets a pulsing orange border and an "OVERPOWER 3.2" countdown above it. A small icon to the right shows what comes next: Battle Stance > Overpower > Rend (if it's missing) > Berserker Stance. Before an Overpower swap it suggests spending rage down to 25, since that's what a stance swap keeps. Death Wish and potions are left to you.

**Rend weave:** when Rend is missing, Bloodthirst and Whirlwind are both 4s+ away and you have under 30 rage, it sends you to Battle Stance for Rend and back. `/wrh rend` turns it off.

**Hamstring spam:** fills free global cooldowns with Hamstring while you have 30+ rage, after Heroic Strike. `/wrh hamstring wf` limits it to when Windfury Totem is up; `/wrh hamstring off` turns it off; `/wrh hamstring 40` changes the rage floor.

It only shows for Fury (you know Bloodthirst) or Arms (you know Mortal Strike), not when you know Shield Slam. In your Prot spec it stays quiet. This client has no talent-points API, so it goes by known spells; `/wrh spec` forces the current spec group on or off if that guesses wrong.

**Keybind:** the key that presses the suggested spell shows in the icon's top-right corner, read from your action bars (Blizzard or EllesmereUI) and key bindings, macros included. `/wrh debug` lists the key it found for each spell.

The icon shows in combat with a hostile target: bright when you can press the spell, greyed out, with no text, when it is the next one you are waiting on. To move it, use `/wrh move` (or Shift+click the minimap button): drag it, scroll to resize, right-click when done. Every session starts locked, and combat locks it.

This client makes some values "secret" during combat (cooldowns, sometimes auras and health). The addon skips anything it can't read instead of erroring, and logs it once. `/wrh probe` in combat records which values are readable.


## Arms

When you know Mortal Strike (and not Bloodthirst) the icon follows the Arms list instead, staying in Battle Stance (no swapping):

Battle Shout > Reckless Swings (pre-pull) > Rend > Spearing Strike (under 85 rage) > Mortal Strike > Overpower (whenever available) > Execute (under 20%) > Slam > Sunder to 5 (off by default) > Heroic Strike (50+ rage) > Reckless Swings > Thunder Clap / Demoralizing Shout (off by default)

- Thunder Clap and Demoralizing Shout count as up for 28s after you cast them on that target (debuffs are hidden in combat). Another warrior's casts during combat aren't seen. They are off by default (watch them on your CDM); `/wrh debuffs` turns them on.
- The pre-pull Battle Shout and Reckless Swings only show out of combat with `/wrh ooc` on.
- With rage hidden in combat, Spearing Strike is assumed to be under 85 rage, and Heroic Strike at 50 isn't suggested.
- `/wrh rend` turns Rend off; `/wrh hs <n>` sets the Arms threshold while you're Arms.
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
- `/wrh hamstring always|wf|off|<rage>`: Hamstring spam mode, or its minimum rage (default always, 30)
- `/wrh hs <n>`: Heroic Strike rage threshold for the current spec (Fury 60, Arms 50)
- `/wrh debuffs`: Arms: Thunder Clap / Demoralizing Shout upkeep on/off (off by default)
- `/wrh scale <n>`: icon scale
- `/wrh ooc`: show the icon out of combat
- `/wrh minimap`: show / hide the minimap button
- `/wrh probe`: log which game values the addon can read right now (use in combat)
- `/wrh log`: copyable log window (`/wrh log verbose`, `/wrh log clear`)
- `/wrh debug`: list which spells were found, print decisions and glow changes to chat

## Minimap button

Left-click: rotation icon on/off. Shift+left-click: move / lock the icon. Right-click: open the log. Drag it around the minimap.
