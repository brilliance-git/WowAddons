# Auto Replace Enchant

Skips the "Do you want to replace this enchant?" pop-up by pressing its Yes button for you. Handy when you level enchanting on one item.

While it's on, **every** enchant is replaced without asking, including in the trade window. It starts **off**, and the setting is saved account-wide.

## Install

Run `.\scripts\deploy.ps1 AutoReplaceEnchant` from the repo root (see the [repo README](../README.md)), or copy the `AutoReplaceEnchant` folder into `World of Warcraft/_forever_/Interface/AddOns/`. After an update that adds files, restart the game (a `/reload` doesn't load new files).

## Commands

- `/are`: turn it on or off
- `/are log`: the log window shared by all these addons (`/are log errors | clear | verbose | chat`)
- `/are debug`: print enchant events and pop-ups in chat, to find the pop-up's name if the game changes it
- `/are scan`: list visible frames that mention "replace"
