# Simple Invite

Invites anyone who whispers you something starting with your keyword (default `inv`). Turn it on when you're forming a group, off when you're done.

It also sorts your raid groups by spec and buffs: see [Raid groups](#raid-groups).

## Install

Run `.\scripts\deploy.ps1 SimpleInvite` from the repo root (see the [repo README](../README.md)), or copy the `SimpleInvite` folder into `World of Warcraft/_forever_/Interface/AddOns/`. After an update that adds files, restart the game (a `/reload` doesn't load new files).

## How it works

- Starts **off**. The on/off state and keyword are saved account-wide.
- A whisper must start with the keyword. Case and surrounding spaces are ignored, so `INV`, `invite` and `inv pls` all work, but `can I get an inv` doesn't.
- When the party is full (5, counting unanswered invites) and someone else whispers, it converts the party to a raid and then invites them. You must be the leader and out of combat. The game can't convert while you're alone, so if nobody has accepted yet, the extra players wait until the first one does. `/si raid` turns this off, for example for dungeons.

## Raid groups

`/si groups`, or right-click the minimap button, opens a window with your 8 raid groups.

1. **Optimize** shows the groups it suggests. Players who change group are marked `>`. Underneath it compares Tremor coverage now and after. Nothing moves yet.
2. **Apply** moves players into those groups one at a time. You need to be raid leader or assistant, and out of combat. If combat starts it stops; click Apply again afterwards.
3. **Show current** throws the suggestion away.

What it optimizes, on WoW Forever, where most buffs (Battle Shout, Trueshot, Leader of the Pack, Moonkin, Windfury, Strength of Earth, Grace of Air) already reach the whole raid:

- **Tremor Totem** first, when *Fear fight* is ticked (Onyxia). Order: tanks, then healers, then other DPS. Fury and Arms warriors come last, since Berserker Rage breaks fear. Offline players count for half.
- **Mana Spring** for healers and casters, with melee kept near a melee shaman and ranged near a ranged one.
- **Blood Pact** and **Devotion Aura** for the tanks, **Concentration Aura** for healers.
- **Shadow priests** with healers, one per group. Dark Inspiration gives their group 15% Spirit (two don't stack), worth most to Holy priests and Restoration druids and least to Holy paladins. The addon can't tell whether a shadow priest took that talent, so ask them. Vampiric Embrace also heals the group for 10% of their damage.
- **Restoration shamans** with healers, for Mana Tide and a stronger Mana Spring.
- **Stoneskin Totem** for tanks, only when *Fear fight* is off (it takes Tremor's place).
- As few moves as possible.

Each group shows the party-only buffs it gets (Mana = Mana Spring, Conc. = Concentration Aura, VE = Vampiric Embrace), and **No Tremor** in red when it has none.

### Specs

- Read from each player's talents by inspecting them, out of combat, about one player every 2 seconds. This runs while the window is open, or while auto-invite is on and you lead the raid. Players too far away are read once they come closer. Specs are kept for 12 hours.
- Until then a spec is guessed from class and raid role and shown with `?`.
- **Left-click** a player to change their spec (a druid can be a Feral Bear or a Feral Cat). Clicking round to the spec the addon found sets it back to automatic.
- **Right-click** a player to lock them in their current group (`*`).
- **Reread specs** reads everyone again (after respecs).

`/si test` opens the window with an example 40-player raid, so you can try it outside a raid.

The rules (who gets how much from which buff) are in the table at the top of `Optimizer.lua`. Change them there if a tooltip or patch says otherwise.

## Minimap button

- **Left-click:** toggle on/off (the envelope is greyed out when off)
- **Right-click:** raid groups window
- **Drag:** move it around the minimap
- **Hover:** tooltip with state and keyword

## Commands

- `/si`: toggle on/off
- `/si on` / `/si off`
- `/si <word>`: set the keyword and turn on
- `/si status`: show state and keyword
- `/si raid`: turn converting to a raid on/off
- `/si groups`: raid groups window
- `/si test`: raid groups window with an example raid
- `/si minimap` (or `/si button`): show/hide the minimap button
- `/si help`

`/simpleinvite` works too. The words `on`, `off`, `toggle`, `status`, `raid`, `groups`, `test`, `help` and `button` can't be keywords.

## Thanks

Forever Groups (MIT, julianklumpers/wow-forever-groups) documented the Forever client's behavior that this relies on: inspecting other players' talents through the trait config, and moving raid members from a timer.

## Log

`/si log` opens the log window shared by all these addons (`/si log errors | clear | verbose | chat`). Errors are logged there instead of popping up.
