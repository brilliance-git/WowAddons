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

Battle Shout > Sweeping Strikes (cleave mode) > Spearing Strike (Giants / Dragonkin) > Mortal Strike > Overpower (whenever available) > Rend > Slam > Spearing Strike (filler) > Sunder to 5 (off by default) > Cleave (cleave mode, 75+ rage) or Heroic Strike (80+ rage) > Reckless Swings > Thunder Clap / Demoralizing Shout (off by default)

Execute (under 20%): Battle Shout > Sweeping Strikes (cleave mode) > Spearing Strike (Giants / Dragonkin) > Mortal Strike > Overpower > Execute > Reckless Swings. No Rend, Slam or filler Spearing Strike.

- **Spearing Strike** deals double damage to Giants and Dragonkin, so against them it comes right after Battle Shout / Sweeping Strikes, even while Sweeping Strikes has charges. The creature type is remembered per mob from when you target it (or whenever it is readable), in case the game hides it in combat; a type that was never readable counts as a normal mob. Against anything else it's a filler after Slam, and it's skipped while Sweeping Strikes still has charges. It's only suggested under 85 rage (with rage hidden in combat, assumed under).
- **Cleave mode** (`/wrh cleave`, off by default, works from a macro mid-fight): adds Sweeping Strikes and swaps the Heroic Strike rage dump for Cleave at 75+ rage. While it's on the icon shows a small "CLEAVE" badge and a teal border (orange still wins while Overpower is up). Sweeping Strikes charges are counted from your casts: 5 charges for 30s, one per melee attack you cast. White swings also use charges but can't be seen, so the count can run high.
- **Per-target tracking:** Rend, Sunder Armor, Thunder Clap and Demoralizing Shout are remembered per mob (debuffs are hidden in combat), so swapping to an add and back keeps the boss's timers. If the game also hides the mob's ID (instances), it is recognised by its nameplate; without a readable nameplate, timers only last until you switch target. Everything is cleared when combat ends. Another warrior's casts during combat aren't seen.
- Thunder Clap and Demoralizing Shout are off by default (watch them on your CDM); `/wrh debuffs` turns them on.
- The pre-pull Battle Shout and Reckless Swings only show out of combat with `/wrh ooc` on.
- With rage hidden in combat, Heroic Strike at 80 and Cleave at 75 aren't suggested (no spell costs that much to test rage with).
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
- `/wrh hamstring always|wf|off|<rage>`: Hamstring spam mode, or its minimum rage (default always, 30)
- `/wrh hs <n>`: Heroic Strike rage threshold for the current spec (Fury 60, Arms 80)
- `/wrh cleave`: Arms cleave mode on/off (Sweeping Strikes, Cleave at 75+ rage; off by default)
- `/wrh debuffs`: Arms: Thunder Clap / Demoralizing Shout upkeep on/off (off by default)
- `/wrh scale <n>`: icon scale
- `/wrh ooc`: show the icon out of combat
- `/wrh minimap`: show / hide the minimap button
- `/wrh probe`: log which game values the addon can read right now (use in combat)
- `/wrh log`: copyable log window (`/wrh log verbose`, `/wrh log clear`)
- `/wrh debug`: list which spells were found, print decisions and glow changes to chat

## Minimap button

Left-click: rotation icon on/off. Shift+left-click: move / lock the icon. Right-click: open the log. Drag it around the minimap.
