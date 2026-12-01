-- BiS Tracker: built-in lists, loaded on first login (both lists empty) or
-- with /bis reset confirm. Same format as the Import box:
--   [Slot: ]itemID  Name ; Tier
-- Order within a slot is the guide's order. Items that sit in more than one
-- of a guide's tables (Persuader in main and off hand) are listed once, in
-- the first table they appear in.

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
# Two-handed
647  Destiny ; BiS
12592  Blackblade of Shahram ; BiS
19323  The Unstoppable Force ; Great
13505  Runeblade of Baron Rivendare ; Great
18520  Barbarous Blade ; Good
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
