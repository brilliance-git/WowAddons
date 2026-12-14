# Simple Invite

Invites anyone who whispers you exactly your keyword (default `inv`). Turn it on when you're forming a group, off when you're done.

## Install

Run `.\scripts\deploy.ps1 SimpleInvite` from the repo root (see the [repo README](../README.md)), or copy the `SimpleInvite` folder into `World of Warcraft/_forever_/Interface/AddOns/`.

## How it works

- Starts **off**. The on/off state and keyword are saved account-wide.
- A whisper must be just the keyword. Case and surrounding spaces are ignored, so `INV` works but `inv pls` doesn't.

## Minimap button

- **Left-click:** toggle on/off (the envelope is greyed out when off)
- **Right-click:** print status in chat
- **Drag:** move it around the minimap
- **Hover:** tooltip with state and keyword

## Commands

- `/si`: toggle on/off
- `/si on` / `/si off`
- `/si <word>`: set the keyword and turn on
- `/si status`: show state and keyword
- `/si button`: show/hide the minimap button
- `/si help`

`/simpleinvite` works too. The words `on`, `off`, `toggle`, `status`, `help` and `button` can't be keywords.
