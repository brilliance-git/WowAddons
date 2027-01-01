# Warrior Rotation Helper changelog

## 1.14.0
- Arms follows the wowsims order: Overpower > Slam > Mortal Strike > Rend > Spearing Strike. Before, Rend and Spearing Strike came ahead of Overpower and Slam. The whole update does about 3% more damage in a simplified simulation matched to 13 raid pulls with Windfury Totem, and about 2% without the totem.
- Arms under 20% health: Overpower > Slam (30+ rage) > Mortal Strike > Execute > Spearing Strike. Slam is new there, Rend is gone.
- Arms: Reckless Swings only under 30 rage, where you need it. With more, it no longer takes the place of Hamstring or delays Mortal Strike; it stays the filler while Hamstring is off or Sweeping Strikes has charges.
- Arms: while you cast Slam, the icon already shows what comes next. Without Improved Slam, Mortal Strike goes before Slam.
- Arms: Hamstring weave from 30 rage instead of 45. A threshold you set yourself is kept (45 itself is moved once).
- Arms: Bloodrage is suggested when you have under 30 rage and nothing else can be pressed.

## 1.13.0
- Arms: Mortal Strike now comes before Rend and Spearing Strike, in execute phase too. In raid logs those two were the most common reason it was pressed late. Under 30 rage, when you can't afford it, Rend and Spearing Strike still come first.
- Fixed: a dodged Rend counted as up for 21s, so it wasn't suggested again. It now is, when Overpower lights up at the same moment in Battle Stance, which shows the dodge was yours. A parried Rend still counts as up, because the game doesn't say whose attack was parried.

## 1.12.0
- Arms now weaves Hamstring too: at 45+ rage, when nothing else on the list can be pressed. Not while Sweeping Strikes has charges, and not under 20% health.
- Both specs: Hamstring waits when a main spell (Arms: Mortal Strike, Slam; Fury: Bloodthirst, Whirlwind) comes off cooldown before Hamstring's global cooldown would end, so it no longer delays them. The game hides cooldown times in combat, so they are counted from your own casts.
- Hamstring thresholds the addon can't check in combat now work: the game fades Hamstring in over the greyed icon from that rage on. Before, a Fury setting above 30 never showed in combat.
- `/wrh hamstring <rage>` sets the threshold for the spec you are in (Fury 30, Arms 45). `always`, `wf` and `off` apply to both.

## 1.11.4
- The minimap button comes from `MinimapButton.lua`, shared with the other addons. Its position and hidden state carry over.
- Fix: hiding the button didn't stick when EllesmereUI collects the minimap buttons.
- Fix: dragging the button while a minimap addon has collected it no longer pulls it out of that addon's group.
- On a square minimap the button follows the edge.
- New file: restart the game after updating.

## 1.11.3
- Internal: checks for values the game hides now come from `Util.lua`, shared with the other addons. New file: restart the game after updating.

## 1.11.2
- The Overpower glow no longer searches every global in the game every 2 seconds when Overpower isn't on your cooldown bars. The bars are remembered and looked up again at most once a minute, after a spec change, or with `/wrh glow test`.
- "Unreadable value" warnings are built and logged once per value per session, not many times a second in combat.

## 1.11.1
- Shared log updated: setting the log up twice with saved errors no longer freezes the game.

## 1.11
- Heroic Strike has its own small icon, left of the main one: it lights up at 80+ rage (Arms) or 60+ (Fury), shows its key, and hides while one is queued and under 20% health. The old suggestion could never show in combat, because the game hides your rage. The icon's opacity is now set by the game from your hidden rage. `/wrh hs on|off` turns it on or off, `/wrh hs <n>` sets the rage.
- Arms cleave mode switches on when you cast Sweeping Strikes and off when it's used up; the small icon shows Cleave (75+ rage) meanwhile. `/wrh cleave` keeps it always on.
- Sweeping Strikes charges now count your auto-attacks too, not only your casts.

## 1.10.1
- Fixed: Slam was never suggested for Arms. In the Arms build the game replaces Slam with a variant under another spell ID, which the addon took for a spell you don't know. It now follows the link between the variant and Slam, for the suggestion, its cooldown and rage check, and its keybind.
- `/wrh probe` logs the readiness values of your spec's main spells (Arms: Mortal Strike, Slam, Spearing Strike) instead of Bloodthirst only.

## 1.10
- Shared log: `/wrh log` opens one window with the logs of all these addons (also `/alog`). This session, last session and an error list that is kept across sessions with counts.
- `/wrh log verbose` still records every decision change. The log now starts fresh each session, with the last one kept.
- `/wrh log clear | verbose | chat`.

## 1.9
- Arms order changed: Rend now comes first whenever it's missing, including in execute phase, because Bloodthrill only gives Overpower procs while your Rend is on the target.
- Arms: Spearing Strike is used on cooldown under 85 rage, ahead of Mortal Strike, since it generates 15 rage. It still doesn't spend a Sweeping Strikes charge, except on Giants / Dragonkin.

## 1.8.1
- Fixed: Rend kept being suggested while it was still up. In some fights (instances) the game hides the target's GUID, and since 1.8 casts were only recorded by GUID, so none were. Casts are now also recorded by the mob's nameplate and by "same target since you last switched". The same fix covers Sunder Armor, Thunder Clap, Demoralizing Shout and the remembered creature type.
- Rend is suggested once it has run out (21s), not 2s early, which wasted its last tick.
- `/wrh probe` logs `targetGUID` (readable or SECRET) and `targetPlate`.

## 1.8
- Arms priority reworked: Battle Shout > Sweeping Strikes (cleave mode) > Spearing Strike (Giants / Dragonkin, double damage) > Mortal Strike > Overpower > Rend > Slam > Spearing Strike (filler, not while Sweeping Strikes has charges) > Sunder to 5 (if on) > Cleave (cleave mode, 75+) / Heroic Strike (80+) > Reckless Swings > Thunder Clap / Demo Shout (if on).
- Arms execute phase (<20%) has its own list: Battle Shout > Sweeping Strikes > Spearing Strike (Giants / Dragonkin) > Mortal Strike > Overpower > Execute > Reckless Swings. No Rend, Slam or filler Spearing Strike.
- Cleave mode: `/wrh cleave` (off by default, macro-friendly). Shows a "CLEAVE" badge and a teal border, and is listed in the `/wrh` help and minimap tooltip. Sweeping Strikes charges are counted from your casts (5 for 30s, one per melee attack cast).
- Rend, Sunder Armor, Thunder Clap and Demoralizing Shout are tracked per target, so swapping to an add and back keeps each mob's timers. Cleared when combat ends.
- Creature type is cached per target from target changes and updates, so Giants / Dragonkin keep Spearing Strike high even if the type goes secret in combat. Unknown type = normal mob. On those targets Spearing Strike is suggested even while Sweeping Strikes has charges. `/wrh probe` logs `targetType`.
- Arms Heroic Strike threshold is now 80 (a saved value is moved to 80 once; `/wrh hs <n>` while Arms changes it).
- While waiting, Arms shows Mortal Strike or Slam (whichever is ready first) instead of Spearing Strike.

## 1.7
- The icon shows the key that presses the suggested spell (top right, like an action button), read from your action bars and key bindings. Works with Blizzard bars and EllesmereUI Action Bars, including spells in macros. The small "then" icon shows its key too. A spell only on another stance's bar page shows the key it will have in that stance.
- Arms: no name or reason under the icon, just the icon and its key.

## 1.6.1
- Arms: Thunder Clap and Demoralizing Shout are skipped by default (a saved "on" is switched off once). `/wrh debuffs` turns them back on.

## 1.6
- Arms support: with Mortal Strike known (and not Bloodthirst) the icon follows the Arms list in Battle Stance: Battle Shout > Reckless Swings (pre-pull) > Rend > Spearing Strike (<85 rage) > Mortal Strike > Overpower > Execute (<20%) > Slam > Sunder to 5 (if on) > Heroic Strike (50+) > Reckless Swings > Thunder Clap / Demoralizing Shout.
- Thunder Clap and Demoralizing Shout are tracked from your own casts (28s per target). `/wrh debuffs` toggles them.
- `/wrh hs` sets the threshold for the spec you are in (Fury 60, Arms 50).

## 1.5.3
- Sunder Armor is skipped by default (a saved "on" is switched off once). `/wrh sunder` turns it back on.

## 1.5.2
- Fixed: Sunder Armor kept being suggested at 5 stacks. Target debuffs are hidden from addons in combat, so stacks read 0. Your own Sunder casts are now counted per target (max 5, 30s, refreshed by each cast); a readable aura still wins when it shows more.

## 1.5.1
- Fixed: Battle Shout was suggested in combat while it was already up (yours or another warrior's). Buffs are hidden from addons in combat, so it looked missing. The shout's expiry is now remembered whenever it's readable (out of combat) and when you cast it (2 minutes).

## 1.5
- Far fewer stance swaps. Your rage and the target's health are hidden from addons in combat, so rage read as 0: the rage dump never happened and every dodge went straight to "Battle Stance", and the Rend weave's low-rage check always passed. Rage is now judged from which spells the game says you can afford (Bloodthirst affordable = 30+ rage), and execute phase from whether Execute is usable.
- Overpower swap only in a gap: Bloodthirst and Whirlwind both 1.5s+ away and 2.5s+ of the window left. The rage dump before it is Heroic Strike (or Execute), not Bloodthirst/Whirlwind.
- Rend weave only under 30 rage with Bloodthirst and Whirlwind both 4s+ away.
- A grouped dodge only counts as yours right after one of your attacks (not a shout or stance swap).
- Heroic Strike at 60+ rage needs real rage numbers, so it isn't suggested while rage is hidden.
- The first fight of each session logs a probe of what the game hides (in `/wrh log`).

## 1.4.1
- While waiting, the icon is just greyed out with no text under it; the name and reason appear once it turns full colour (ready to press).

## 1.4
- In Battle Stance, Overpower is held for 3s once it becomes usable (`/wrh opdelay <n>`, 0 = off). Meanwhile the icon suggests Rend (if missing) or Execute (execute phase), or shows Overpower greyed with the countdown. The hold never runs into the last second of the window.
- Fixed: Rend weave kept being suggested after Rend was applied. The game hides target debuffs in combat, so Rend looked missing; your own Rend casts now count as up for 19s on that target.
- Fixed: your casts were never recognised (spell ID read from the wrong event argument), so casting Overpower didn't end its window early.

## 1.3
- Overpower is unmissable: a pulsing orange border and an "OVERPOWER 3.2" countdown above the icon while the window is open.
- A small "then" icon shows the next step: Battle Stance > Overpower > Rend > Berserker Stance, or Battle Stance after a rage dump.
- Rend weave: with Rend missing, Bloodthirst and Whirlwind 2.5s+ away and 35 or less rage, swap to Battle Stance for Rend and back. `/wrh rend` toggles it.
- Hamstring spam fills free global cooldowns at 30+ rage (was: only with Windfury Totem). `/wrh hamstring always|wf|off|<rage>`.
- Heroic Strike (60+ rage) now comes before Hamstring, since it doesn't use the global cooldown.
- The icon always shows something in combat with a target. When nothing can be pressed it shows the spell you are waiting on (Bloodthirst or Whirlwind, or Execute in execute phase), greyed out, with the time left or the rage you still need.

## 1.2
- Fixed: the addon failed to load (no `/wrh`) because it registered `LEARNED_SPELL_IN_TAB`, which this client doesn't have. Every event is now registered safely; a missing one is only logged.
- Spec check by known spells: Bloodthirst = Fury (on), Shield Slam = Prot (quiet). `GetTalentTabInfo` doesn't exist on this client, so talent points always read 0/0/0. `/wrh spec` now cycles the current spec group between automatic, always on and always off; `/wrh prot` is gone.
- Secret combat values (cooldowns, icon states, sometimes auras and health) are checked before use and skipped, instead of erroring hundreds of times. `/wrh probe` logs which values are readable.
- Minimap button: on/off, move/lock, open the log, draggable. `/wrh minimap` hides it.
- Move mode (`/wrh move`, `/wrh reset`): drag, scroll to resize, right-click to lock. Every session starts locked and combat locks it.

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
