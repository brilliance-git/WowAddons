-- BiS Tracker: built-in lists, loaded on first login (both lists empty) or
-- with /bis reset confirm. Same format as the Import box:
--   [Slot: ]itemID  Name ; Tier
-- Order within a slot is the guide's order. Items that sit in more than one
-- of a guide's tables (Persuader in main and off hand) are listed once, in
-- the first table they appear in. Fury is dual-wield only: the guide's
-- two-hander table is left out.

local ADDON, ns = ...
ns.Seed = ns.Seed or {}

ns.Seed.WARRIOR = {
  source = "Wowhead WoW: Forever Fury and Protection BiS guides, patch 1.60.1, Nov 2026",
  {
    name = "Fury",
    text = [[
# Head
12640  Lionheart Helm ; BiS
12587  Eye of Rend ; Great
20521  Fury Visor ; Good
11735  Ragefury Eyepatch ; Good
# Shoulder
22241  Dark Warder's Pauldrons ; BiS
12927  Truestrike Shoulders ; Great
14503  Death's Clutch ; Good
20517  Razorsteel Shoulders ; Option
# Back
272414  Howler's Furs ; BiS
13340  Cape of the Black Baron ; Great
11626  Blackveil Cape ; Good
22337  Shroud of Domination ; Option
# Chest
252484  Timbermaw Tunic ; BiS
252483  Dawn Armor ; Great
11726  Savage Gladiator Chain ; Good
13944  Tombstone Breastplate ; Option
# Wrist
12936  Battleborn Armbraces ; BiS
19578  Berserker Bracers ; BiS
13400  Vambraces of the Sadist ; Good
18375  Bracers of the Eclipse ; Option
# Hands
272095  Raider Gauntlets ; BiS
15063  Devilsaur Gauntlets ; BiS
226861  Gauntlets of Heroism ; Good
19049  Timbermaw Brawlers ; Option
# Waist
272403  Valiant's Waistguard ; BiS
16482  Marshal's Plate Girdle ; BiS
16547  General's Plate Girdle ; BiS
13959  Omokk's Girth Restrainer ; Good
# Legs
15062  Devilsaur Leggings ; BiS
22651  Outrider's Plate Legguards ; BiS
22672  Sentinel's Plate Legguards ; BiS
13498  Handcrafted Mastersmith Leggings ; Good
226859  Legplates of Heroism ; Option
# Feet
287033  Furbolg Berserker's Boots ; BiS
226857  Battleboots of Heroism ; BiS
12555  Battlechaser's Greaves ; Good
13967  Windreaver Greaves ; Good
# Neck
15411  Mark of Fordring ; BiS
19491  Amulet of the Darkmoon ; BiS
22150  Beads of Ogre Might ; Good
12929  Emberfury Talisman ; Option
# Rings
272408  Cutthroat's Signet ; BiS
19325  Don Julio's Band ; BiS
12548  Magni's Will ; Good
13098  Painweaver Band ; Good
17713  Blackstone Ring ; Good
# Trinkets
13965  Blackhand's Breadth ; BiS
22321  Heart of Wyrmthalak ; BiS
13209  Seal of the Dawn ; Good
272437  Adaptive Combat Assistant ; Option
11815  Hand of Justice ; Option
260205  Highborne Research Tablet ; Option
# One-handed (main hand)
Main Hand: 22384  Persuader ; BiS
Main Hand: 11684  Ironfoe ; BiS
Main Hand: 12940  Dal'Rend's Sacred Charge ; Great
Main Hand: 19104  Stormstrike Hammer ; Good
Main Hand: 19103  Frostbite ; Good
Main Hand: 6622  Sword of Zeal ; Good
Main Hand: 13361  Skullforge Reaver ; Good
# Off hand (Persuader, Stormstrike Hammer and Frostbite are listed under main hand)
Off Hand: 871  Flurry Axe ; BiS
Off Hand: 12939  Dal'Rend's Tribal Guardian ; Good
Off Hand: 15806  Mirah's Song ; Good
# Ranged
19107  Bloodseeker ; BiS
12651  Blackcrow ; BiS
18323  Satyr's Bow ; Great
280020  Deep Jungle Rifle ; Great
]],
  },
  {
    name = "Prot",
    text = [[
# Head
12640  Lionheart Helm ; BiS
22411  Helm of the Executioner ; Great
226869  Faceguard of Heroism ; Great
226860  Crown of Heroism ; Great
12620  Enchanted Thorium Helm ; Good
287019  Defias Enforcer's Mask ; Option
# Shoulder
226867  Pauldrons of Heroism ; BiS
287022  Spaulders of Containment ; Offensive BiS
12557  Ebonsteel Spaulders ; Great
20517  Razorsteel Shoulders ; Great
272637  Premier Mortarplate Shoulders ; Good
250577  Sentinel's Pauldrons ; Option
# Back
272415  Stalwart Cloak ; BiS
272414  Howler's Furs ; Offensive BiS
18511  Shifting Cloak ; Great
13397  Stoneskin Gargoyle Cape ; Good
276737  Cloak of the Tidemistress ; Option
# Chest
12895  Breastplate of the Chromatic Flight ; BiS
226862  Breastplate of Heroism ; Offensive BiS
11726  Savage Gladiator Chain ; Great
226872  Chestguard of Heroism ; Great
280073  Burnished Pridescales ; Good
15413  Ornate Adamantium Breastplate ; Option
# Wrist
226865  Wristguards of Heroism ; BiS
12936  Battleborn Armbraces ; Offensive BiS
280010  Gargantuan Wristguards ; Great
13400  Vambraces of the Sadist ; Good
280061  Spike Crested Bracers ; Option
# Hands
226870  Handguards of Heroism ; BiS
226861  Gauntlets of Heroism ; Offensive BiS
14551  Edgemaster's Handguards ; Offensive BiS
13162  Reiver Claws ; Great
280086  Octofinger Gauntlets ; Good
12639  Stronghold Gauntlets ; Option
867  Gloves of Holy Might ; BiS vs Undead
# Waist
272403  Valiant's Waistguard ; BiS
276742  Girdle of Extracted Answers ; Offensive BiS
13142  Brigam Girdle ; Great
226866  Waistguard of Heroism ; Good
13502  Handcrafted Mastersmith Girdle ; Option
# Legs
13498  Handcrafted Mastersmith Leggings ; BiS
22672  Sentinel's Plate Legguards ; Great
226868  Legguards of Heroism ; Good
280024  Legplates of Reinforced Crystal ; Good
22328  Legplates of Vigilance ; Option
# Feet
287033  Furbolg Berserker's Boots ; BiS
226871  Sabatons of Heroism ; Great
13259  Ribsteel Footguards ; Good
13070  Sapphiron's Scale Boots ; Good
18521  Grimy Metal Boots ; Option
# Neck
19491  Amulet of the Darkmoon ; BiS
22150  Beads of Ogre Might ; Great
15411  Mark of Fordring ; Great
275736  Horn of Ve'han ; Great
17044  Will of the Martyr ; Good
13091  Medallion of Grand Marshal Morris ; Option
# Rings
19325  Don Julio's Band ; BiS
272408  Cutthroat's Signet ; Great
17713  Blackstone Ring ; Great
12548  Magni's Will ; Great
13098  Painweaver Band ; Great
2246  Myrmidon's Signet ; Good
13373  Band of Flesh ; Option
280015  Venomvessel Ring ; Option
# Trinkets
272437  Adaptive Combat Assistant ; BiS
18466  Royal Seal of Eldre'Thalas ; Great
22321  Heart of Wyrmthalak ; Great
19289  Darkmoon Card: Maelstrom ; Great
272440  Defender's Grip Stabilizer ; Good
280065  Behemoth Bones ; Good
11815  Hand of Justice ; Good
13965  Blackhand's Breadth ; Good
14557  The Lion Horn of Stormwind ; Good
11810  Force of Will ; Option
20071  Talisman of Arathor ; Option
# One-handed
Main Hand: 11684  Ironfoe ; BiS
Main Hand: 13952  Iceblade Hacker ; Great
Main Hand: 22384  Persuader ; Great
Main Hand: 12590  Felstriker ; Great
Main Hand: 15806  Mirah's Song ; Great
Main Hand: 280022  Scaleguard Scimitar ; Great
Main Hand: 12940  Dal'Rend's Sacred Charge ; Great
Main Hand: 280012  Talon of Tor'Rel ; Good
Main Hand: 2244  Krol Blade ; Good
Main Hand: 17705  Thrash Blade ; Good
Main Hand: 280029  Cinderedge Crescent ; Option
# Shields
19321  The Immovable Object ; BiS
1169  Blackskull Shield ; Offensive BiS
18696  Intricately Runed Shield ; Great
18673  Avalanchion's Stony Hide ; Great
280063  Bloodfur Bulwark ; Great
18499  Barrier Shield ; Good
12602  Draconian Deflector ; Option
# Ranged
18323  Satyr's Bow ; BiS
280020  Deep Jungle Rifle ; Great
19107  Bloodseeker ; Good
12651  Blackcrow ; Good
280083  Truesight Rifle ; Good
16996  Gorewood Bow ; Good
2100  Precisely Calibrated Boomstick ; Option
]],
  },
}

-- Where each guide item comes from (the guides' Source column), grouped into a
-- category. Used for items no dungeon boss in ForeverDungeonJournal drops:
-- the Dungeons tab groups those by category, and tooltips show the source.
--   Crafted, World drop, Quest, Reputation, PvP, Vendor, Dungeon trash, Boss
local C, W, Q, R, P, V, T, B = "Crafted", "World drop", "Quest", "Reputation", "PvP", "Vendor", "Dungeon trash", "Boss"
ns.Seed.SOURCES = {
  -- Fury and shared
  [12640] = { C, "Blacksmithing" }, [12587] = { B, "Warchief Rend Blackhand" }, [20521] = { B, "Voodoo Feathers" },
  [11735] = { B, "Hurley Blackbreath" }, [22241] = { B, "Warder Stilgiss" }, [12927] = { B, "Pyroguard Emberseer" },
  [14503] = { B, "Ras Frostwhisper" }, [20517] = { B, "Voodoo Feathers" }, [272414] = { V, "75x Tarnished Undermine Real (Pix Xizzix)" },
  [13340] = { B, "Baron Rivendare" }, [11626] = { B, "High Interrogator Gerstahn" }, [22337] = { B, "Lord Valthalak" },
  [252484] = { C, "Timbermaw Tunic pattern" }, [252483] = { C, "Dawn Armor pattern" }, [11726] = { B, "Gorosh the Dervish" },
  [13944] = { B, "Darkmaster Gandling" }, [12936] = { B, "Warchief Rend Blackhand" },
  [19578] = { R, "Warsong Gulch (Illiyana Moonblaze / Kelm Hargunth)" }, [13400] = { B, "Timmy the Cruel" },
  [18375] = { B, "Prince Tortheldrin" }, [272095] = { R, "Creeg Bothunk" }, [15063] = { C, "Leatherworking (Devilsaur)" },
  [226861] = { Q, "Tier 0.5 questline" }, [19049] = { C, "Leatherworking (Timbermaw)" },
  [272403] = { V, "100x Tarnished Undermine Real (Pix Xizzix)" }, [16482] = { P, "Rank 9 PvP (Alliance)" },
  [16547] = { P, "Rank 9 PvP (Horde)" }, [13959] = { Q, "Warlord's Command / Maxwell's Mission" },
  [15062] = { C, "Leatherworking (Devilsaur)" }, [22651] = { R, "Warsong Gulch Exalted (Horde)" },
  [22672] = { R, "Warsong Gulch / Silverwing Sentinels Exalted" }, [13498] = { B, "Goraluk Anvilcrack" },
  [226859] = { Q, "Tier 0.5 questline" }, [287033] = { T, "Blackmaw Hold trash (BoE)" }, [226857] = { Q, "Tier 0.5 questline" },
  [12555] = { T, "Blackrock Depths" }, [13967] = { B, "Kirtonos the Herald" }, [15411] = { Q, "In Dreams" },
  [19491] = { V, "1200 Darkmoon Faire tickets" }, [22150] = { Q, "Falrin's Vendetta" }, [12929] = { B, "Pyroguard Emberseer" },
  [272408] = { V, "75x Tarnished Undermine Real (Pix Xizzix)" }, [19325] = { R, "Alterac Valley Exalted (Stormpike / Frostwolf)" },
  [12548] = { Q, "The Princess's Surprise (Alliance)" }, [13098] = { B, "General Drakkisath" }, [17713] = { B, "Princess Theradras" },
  [13965] = { Q, "For The Horde! / General Drakkisath's Demise" }, [22321] = { B, "Overlord Wyrmthalak" },
  [13209] = { Q, "The Active Agent" }, [272437] = { V, "125x Tarnished Undermine Real (Pix Xizzix)" },
  [11815] = { B, "Emperor Dagran Thaurissan" }, [260205] = { Q, "Your Final Reward" }, [22384] = { C, "Blacksmithing" },
  [11684] = { B, "Emperor Dagran Thaurissan" }, [12940] = { B, "Warchief Rend Blackhand" }, [19104] = { R, "Alterac Valley Revered" },
  [19103] = { R, "Alterac Valley Revered" }, [6622] = { W, "World drop" }, [13361] = { B, "Baron Rivendare" },
  [871] = { W, "World drop" }, [12939] = { B, "Warchief Rend Blackhand" }, [15806] = { B, "Kirtonos the Herald" },
  [19107] = { Q, "Hero of the Stormpike / Frostwolf" }, [12651] = { B, "Shadow Hunter Vosh'gajin" },
  [18323] = { B, "Zevrim Thornhoof" }, [280020] = { B, "Thunderhoof" },
  -- Prot only
  [22411] = { B, "Baron Rivendare" }, [226869] = { Q, "Tier 0.5 questline" }, [226860] = { Q, "Tier 0.5 questline" },
  [12620] = { C, "Blacksmithing" }, [287019] = { B, "Alcaz Prison" }, [226867] = { Q, "Tier 0.5 questline" },
  [287022] = { B, "Alcaz Prison" }, [12557] = { B, "Princess Moira Bronzebeard" },
  [272637] = { P, "10x Arathi Basin Mark of Honor + 6350 honor" }, [250577] = { C, "Blacksmithing" },
  [272415] = { V, "75x Tarnished Undermine Real (Pix Xizzix)" }, [18511] = { C, "Leatherworking" },
  [13397] = { B, "Stonespine" }, [276737] = { B, "Ca'zass Tidemistress" },
  [12895] = { C, "Blacksmithing (Chromatic Carapace from Gyth)" }, [226862] = { Q, "Tier 0.5 questline" },
  [226872] = { Q, "Tier 0.5 questline" }, [280073] = { B, "Unbound Spirit" }, [15413] = { Q, "In Dreams" },
  [226865] = { Q, "Tier 0.5 questline" }, [280010] = { B, "Titanosaur" }, [280061] = { B, "Bonesnout the Unbroken" },
  [226870] = { Q, "Tier 0.5 questline" }, [14551] = { W, "World drop (BoE)" }, [13162] = { B, "Overlord Wyrmthalak" },
  [280086] = { B, "Tunnelweb Matriarch" }, [12639] = { C, "Blacksmithing" }, [867] = { W, "World drop (BoE)" },
  [276742] = { B, "The Questioner (Alcaz Prison)" }, [13142] = { B, "General Drakkisath" }, [226866] = { Q, "Tier 0.5 questline" },
  [13502] = { B, "Goraluk Anvilcrack" }, [226868] = { Q, "Tier 0.5 questline" }, [280024] = { B, "Nanaya" },
  [22328] = { Q, "Sothos and Jarien's Heirlooms" }, [226871] = { Q, "Tier 0.5 questline" }, [13259] = { B, "Urok Doomhowl" },
  [13070] = { W, "World drop" }, [18521] = { B, "King Gordok" }, [275736] = { Q, "Work Well Done" },
  [17044] = { Q, "Aurius' Reckoning" }, [13091] = { W, "World drop (BoE)" }, [2246] = { W, "World drop (BoE)" },
  [13373] = { B, "Ramstein the Gorger" }, [280015] = { B, "Venomridge" }, [18466] = { Q, "Codex of Defense" },
  [19289] = { Q, "Darkmoon Elementals Deck" }, [272440] = { V, "125x Tarnished Undermine Real (Pix Xizzix)" },
  [280065] = { B, "Blackmaw Behemoth" }, [14557] = { W, "World drop (BoE)" }, [11810] = { B, "General Angerforge" },
  [20071] = { R, "League of Arathor Friendly" }, [13952] = { B, "Ras Frostwhisper" }, [12590] = { B, "Warchief Rend Blackhand" },
  [280022] = { B, "Direhorn Matriarch" }, [280012] = { B, "Tor'Rel" }, [2244] = { W, "World drop (BoE)" },
  [17705] = { Q, "Corruption of Earth and Seed" }, [280029] = { B, "Cinder" }, [19321] = { R, "Alterac Valley Exalted (Stormpike)" },
  [1169] = { W, "World drop (BoE)" }, [18696] = { B, "Ras Frostwhisper" }, [18673] = { B, "Avalanchion" },
  [280063] = { B, "Withermaw" }, [18499] = { B, "Mizzle the Crafty" }, [12602] = { B, "General Drakkisath" },
  [280083] = { B, "Sabella No-Eyes" }, [16996] = { B, "The Scarlet Oracle, Demetria" }, [2100] = { W, "World drop (BoE)" },
}
