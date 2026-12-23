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
  source = "Wowhead WoW: Forever Protection, Fury and Arms BiS guides, patch 1.60.1",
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
  -- Arms: the Wowhead Arms guide, Phase 1 (2H). Shown in place of Fury when
  -- you pick Arms (/bis spec arms). Faction pairs are both listed.
  [3] = {
    name = "Arms",
    source = "WoWSims sims (66440f2, prebis+bis gear, Tauren)",
    version = 2,
    text = [[
# Head
278488  Thaloruun, Crown of the Wild King ; sim best · guide BiS
12640  Lionheart Helm ; sim -3.9 DPS · guide Pre-BiS
280904  Helm of Glory ; sim -16.2 DPS · guide Great
20521  Fury Visor ; sim -19.5 DPS · guide Budget Pre-BiS
278258  Greathelm of the Colossus ; sim -20.2 DPS · guide Good
# Neck
279498  Locket of Forbidden Love ; sim best · guide BiS
278933  Riptide Pendant ; sim -4.1 DPS · guide Great
278271  Seed of Unreason ; sim -4.7 DPS · guide Great
15411  Mark of Fordring ; sim -7.7 DPS · guide Pre-BiS
278475  Gorget of Remorse ; sim -8.5 DPS · guide Great
18205  Eskhandar's Collar ; sim -8.9 DPS · guide Great (BiS 2-set Humanoid)
18404  Onyxia Tooth Pendant ; sim -11.0 DPS · guide Good
278298  Skywarden Pendant ; sim -12.8 DPS · guide Good
278980  Hunter's Trophy ; sim -18.4 DPS · guide Good (Great humanoid)
# Shoulders
278915  Pauldrons of Shattered Summits ; sim best · new pick
278297  Thundercrest Pauldrons ; sim -1.5 DPS · guide BiS
280903  Shoulders of Glory ; sim -4.9 DPS · guide BiS
271956  Theramore Epaulets ; sim -6.2 DPS · guide Great
272106  Darkspear Epaulets ; sim -6.2 DPS · guide Great
278660  Twin Fang Mantle ; sim -11.2 DPS · new pick
22241  Dark Warder's Pauldrons ; sim -15.2 DPS · guide Pre-BiS
278410  Spaulders of the King's Hunt ; sim -20.3 DPS · guide Fine (Great Beasts)
278421  Spaulders of Lost Paths ; sim -21.1 DPS · guide Fine (Great Elementals)
# Back
18204  Eskhandar's Pelt ; sim best · guide BiS
278412  Cloak of the Unerring ; sim -0.2 DPS · guide Great
278962  Omenfur Pelt ; sim -5.2 DPS · guide Good
272414  Howler's Furs ; sim -7.0 DPS · guide Pre-BIS
278215  Drape of the Black Thorn ; sim -10.3 DPS · guide Amazing
# Chest
278452  Warplate of Burden ; sim best · guide BiS
278509  Vest of the Lightless Sky ; sim -0.3 DPS · guide Amazing
252484  Timbermaw Tunic ; sim -6.2 DPS · guide Amazing (Pre-BiS)
279486  Dynastic Breastplate ; sim -9.9 DPS · guide Good
252483  Dawn Armor ; sim -10.9 DPS · new pick
12757  Breastplate of Bloodthirst ; sim -13.8 DPS · new pick
278935  Scarletfang Vest ; sim -14.0 DPS · guide Good
11726  Savage Gladiator Chain ; sim -14.8 DPS · guide Good (Budget Pre-BiS)
280902  Breastplate of Glory ; sim -18.3 DPS · guide Decent
# Wrists
278685  Armplates of Dominion ; sim best · new pick
278977  Nightwarden Bindings ; sim -0.3 DPS · guide BiS
278322  Bearclaw Bracers ; sim -3.0 DPS · guide Amazing
278499  Kindred Bands ; sim -3.2 DPS · new pick
12936  Battleborn Armbraces ; sim -3.3 DPS · new pick
278549  Bracers of Royal Authority ; sim -3.5 DPS · guide Great
278502  Stillwind's Bindings ; sim -5.4 DPS · new pick
13400  Vambraces of the Sadist ; sim -7.5 DPS · guide Pre-BiS
# Hands
278537  Great-Horn Gauntlets ; sim best · guide BiS
15063  Devilsaur Gauntlets ; sim -1.2 DPS · guide Pre-BiS
278239  Grips of Fading Life ; sim -1.3 DPS · guide Great
280209  Gloves of Stolen Divinity ; sim -2.1 DPS · guide Good
279503  Talons of the Iron Raven ; sim -4.7 DPS · new pick
280899  Gauntlets of Glory ; sim -6.5 DPS · guide Good
278464  Gloves of Bitter Service ; sim -8.8 DPS · new pick
278390  Godhunter Grips ; sim -9.2 DPS · new pick
271940  Theramore Gauntlets ; sim -9.6 DPS · guide Good
272095  Raider Gauntlets ; sim -9.6 DPS · guide Good
# Waist
278308  Moonsplitter Cord ; sim best · guide BiS
279517  Frost Giant Belt ; sim -4.4 DPS · guide Amazing
278965  Lover's Guile ; sim -4.5 DPS · guide Great
278303  Shattering Star Girdle ; sim -6.6 DPS · guide Great
278616  Winterhide Cinch ; sim -7.2 DPS · guide Good
279497  Warbelt of the Wildlord ; sim -8.2 DPS · new pick
272403  Valiant's Waistguard ; sim -8.4 DPS · guide Pre-BiS
# Legs
22385  Titanic Leggings ; sim best · new pick
278486  Mortal King Legguards ; sim -1.5 DPS · guide BiS
15062  Devilsaur Leggings ; sim -5.9 DPS · guide Pre-BiS
280901  Legplates of Glory ; sim -8.4 DPS · guide Good
278319  Leggings of the White Summit ; sim -9.8 DPS · new pick
278932  Undertow Legplates ; sim -10.7 DPS · guide Good
# Feet
278459  Direclaw Greaves ; sim best · guide Amazing
280900  Greaves of Glory ; sim -0.0 DPS · guide BiS
278930  Stillwater Striders ; sim -2.5 DPS · guide Great (BiS Water)
278211  Grovewalker Treads ; sim -2.6 DPS · new pick
278919  Pulsewalker Boots ; sim -3.4 DPS · guide Great (BiS Elemental)
226857  Battleboots of Heroism ; sim -6.0 DPS · guide Pre-BiS
278214  Rootbreaker Boots ; sim -6.3 DPS · guide Fine (Great Elemental)
278444  Boots of Emerald Lightning ; sim -8.0 DPS · new pick
278439  Monolith Sabatons ; sim -8.1 DPS · new pick
278409  Ashleaf Treads ; sim -8.8 DPS · new pick
13967  Windreaver Greaves ; sim -9.3 DPS · new pick
278961  Earthshaker Sabatons ; sim -9.3 DPS · guide Good
# Rings
280212  Band of Fallen Ambition ; sim best · guide BiS
278311  Ring of Last Light ; sim -10.5 DPS · guide BiS
278426  Gloomrunner's Ring ; sim -12.3 DPS · guide Hit option
275981  Warden's Signet of Ferocity ; sim -14.3 DPS · guide Great
275976  Watcher's Signet of Ferocity ; sim -15.7 DPS · new pick
272408  Cutthroat's Signet ; sim -17.3 DPS · guide Pre-BiS
275972  Tracker's Signet of Ferocity ; sim -17.5 DPS · new pick
278433  Loop of Lingering Echoes ; sim -19.8 DPS · guide Great (Amazing Haunted)
278945  The Uncertain Circle ; sim -23.9 DPS · guide Good
# Trinkets
22321  Heart of Wyrmthalak ; sim best · guide BiS
19289  Darkmoon Card: Maelstrom ; sim -1.6 DPS · guide Amazing (BiS Aquatic)
11815  Hand of Justice ; sim -2.4 DPS · guide BiS
13965  Blackhand's Breadth ; sim -5.5 DPS · guide Amazing (BiS Orcs & Ogres)
280065  Behemoth Bones ; sim -10.5 DPS · new pick
18537  Counterattack Lodestone ; sim -11.7 DPS · new pick
278939  The Hanging Thread ; sim -11.7 DPS · new pick
13382  Cannonball Runner ; sim -15.5 DPS · guide Situational AoE (Undead)
278990  Left Tusk of Umbrinoth ; sim -20.4 DPS · new pick
13213  Smolderweb's Eye ; sim -20.4 DPS · new pick
278487  Wild God's Favor ; sim -20.7 DPS · guide Situational (BiS Beast)
13209  Seal of the Dawn ; sim -20.7 DPS · guide Situational (BiS Undead)
# Two-handed
Two Hand: 278217  Wyr'raendor, the Rotcleaver ; sim best · guide Amazing (BiS Undead & Plant)
Two Hand: 278478  Temerabor, Greatsword of Reckoning ; sim -0.6 DPS · guide Amazing (BiS Humanoid)
Two Hand: 647  Destiny ; sim -5.0 DPS · guide Amazing (Pre-BiS)
Two Hand: 278678  Drazhuul, Harvester of Empires ; sim -7.9 DPS · guide Great (Amazing Demon)
Two Hand: 278661  Hexcalibur ; sim -19.4 DPS · guide Decent
Two Hand: 278614  Strataspike ; sim -23.9 DPS · new pick
Two Hand: 280206  Abysswalker Greathammer ; sim -30.8 DPS · guide Decent (Great Demon, Amazing Undead)
Two Hand: 278427  Worldspine Maul ; sim -48.7 DPS · new pick
Two Hand: 278669  Blackmaw Chopper ; sim -53.2 DPS · guide Fine
Two Hand: 13505  Runeblade of Baron Rivendare ; sim -54.2 DPS · added (not in the guide)
Two Hand: 12784  Arcanite Reaper ; sim -75.3 DPS · new pick
Two Hand: 18520  Barbarous Blade ; sim -93.3 DPS · guide Budget Pre-BiS
# Ranged
278666  Crystalstring Hornbow ; sim best · guide BiS
278260  Wraithfang Knives ; sim -1.2 DPS · guide Amazing (BiS Undead)
228165  Dragonslayer's Javelin ; sim -3.2 DPS · guide Great (Amazing Dragonkin)
18323  Satyr's Bow ; sim -3.3 DPS · guide Pre-BiS (Hit Option)
]],
  },
}
-- List 2 is a choice between these seed lists (by index): Fury or Arms.
ns.Seed.WARRIOR.choices = { [2] = { 2, 3 } }

-- Items added to a guide list after release, applied once to saved lists
-- too (Core: applyPatches). Each goes right after `after` on that list
-- (or the first of several `after` ids that the list has);
-- `move` also relocates it if an earlier patch already put it elsewhere.
-- Runeblade (59.4 DPS, 171-257, no stats) is placed by DPS and top end:
-- below every ilvl 70 two-hander (67+ DPS, 266-306 top, stats), above
-- Barbarous Blade (53.9 DPS, 207 top) and Destiny (53.9 DPS, 233 top).
ns.Seed.PATCHES = {
  { key = "arms-runeblade", list = "Arms", item = 13505, after = 278678, slot = "TWOHAND",
    tier = "Great (added: not in the guide)" },
  { key = "arms-runeblade-dps", list = "Arms", item = 13505, after = { 278669, 280206, 278661, 278678 }, slot = "TWOHAND",
    tier = "Good (59.4 DPS, 257 top, no stats; not in the guide)", move = true },
}

-- Left off every list: PvP gear (honor ranks, battleground marks) and
-- battleground reputation rewards (Warsong Gulch, Alterac Valley, Arathi
-- Basin), which you don't get from PvE. Removed from saved lists once too.

-- Bump EXCLUDE_VERSION when adding entries so saved lists are cleaned again.
ns.Seed.EXCLUDE_VERSION = 1
ns.Seed.EXCLUDE = {
  [16482] = true, [16547] = true,     -- Marshal's / General's Plate Girdle (PvP rank)
  [272851] = true, [272604] = true,   -- Premier Grand Marshal's Claymore / High Warlord's Greatsword
  [272637] = true,                    -- Premier Mortarplate Shoulders (AB marks + honor)
  [19578] = true,                     -- Berserker Bracers (Warsong Gulch)
  [22672] = true, [22651] = true,     -- Sentinel's / Outrider's Plate Legguards (Warsong Gulch)
  [19325] = true,                     -- Don Julio's Band (Alterac Valley)
  [19321] = true,                     -- The Immovable Object (Alterac Valley)
  [19323] = true,                     -- The Unstoppable Force (Alterac Valley)
  [19104] = true, [19103] = true,     -- Stormstrike Hammer, Frostbite (Alterac Valley)
  [19107] = true,                     -- Bloodseeker (Hero of the Stormpike / Frostwolf, AV exalted)
  [20071] = true,                     -- Talisman of Arathor (Arathi Basin)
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
  -- Arms
  [13505] = { B, "Baron Rivendare" },
  [278488] = { B, "The Wild King" },
  [280904] = { B, "Onyxia" },
  [278258] = { B, "Vaelorian" },
  [280903] = { B, "Kathris" },
  [278297] = { B, "Sylvestris Dusksong" },
  [271956] = { R, "Exalted with Theramore Expeditionary Force - Darkspear Raiders" },
  [272106] = { R, "Exalted with Theramore Expeditionary Force - Darkspear Raiders" },
  [278421] = { B, "Old Gloomlurker" },
  [278410] = { B, "Tracker Stillwind" },
  [18204] = { B, "Chillhowl" },
  [278215] = { B, "Bandalar, Summit Guardian" },
  [278412] = { B, "Tracker Stillwind" },
  [278962] = { B, "Elder Tangleclaw" },
  [278509] = { B, "Bandalar, Summit Guardian" },
  [279486] = { B, "Ancient of Decay" },
  [280902] = { B, "The Wild King" },
  [278322] = { B, "Elder Minderel" },
  [278549] = { B, "Onyxia" },
  [278537] = { B, "Sylvestris Dusksong" },
  [278239] = { B, "Ancient of Decay" },
  [271940] = { R, "Exalted with Theramore Expeditionary Force - Darkspear Raiders" },
  [278308] = { B, "Anara Chillwind" },
  [279517] = { T, "Hyjal Trash" },
  [278303] = { B, "Anara Chillwind" },
  [278616] = { B, "Chillhowl" },
  [278486] = { B, "The Wild King" },
  [278932] = { B, "Well of Sorrow" },
  [280900] = { B, "Tracker Stillwind" },
  [278459] = { B, "Lady Starsong" },
  [278919] = { B, "Amethrax" },
  [278930] = { B, "Well of Sorrow" },
  [278961] = { B, "Elder Tangleclaw" },
  [278214] = { B, "Bandalar, Summit Guardian" },
  [18205] = { B, "Onyxia" },
  [278933] = { B, "Well of Sorrow" },
  [278271] = { B, "Ancient of Decay" },
  [278475] = { B, "Nythus the Dreambound" },
  [18404] = { B, "Onyxia" },
  [278298] = { B, "Sylvestris Dusksong" },
  [278311] = { B, "Anara Chillwind" },
  [278433] = { B, "Gharalis the Abyssal" },
  [275981] = { R, "Exalted with The Watchers" },
  [278426] = { B, "Old Gloomlurker" },
  [278487] = { B, "Valdrus Blackthorne" },
  [13382] = { B, "Cannon Master Willey" },
  [272851] = { P, "PVP Rank 14" },
  [272604] = { P, "PVP Rank 14" },
  [278478] = { B, "Valdrus Blackthorne" },
  [278217] = { B, "Ancient of Decay" },
  [647] = { W, "World Drop" },
  [278661] = { B, "Well of Sorrow" },
  [280206] = { B, "Gharalis the Abyssal" },
  [278669] = { B, "Elder Tangleclaw" },
  [19323] = { R, "Exalted with Stormpike Guard - Frostwolf Clan" },
  [18520] = { B, "King Gordok" },
  [278666] = { B, "Chillhowl" },
  [278260] = { B, "Vaelorian" },
  [228165] = { B, "Onyxia" },
  -- bislists Arms begin
  [12757] = { Q, "Breastplate of Bloodthirst" },
  [12784] = { C, "Blacksmithing" },
  [13213] = { B, "Mother Smolderweb" },
  [18537] = { B, "Tribute" },
  [22385] = { C, "Blacksmithing" },
  [275972] = { R, "The Watchers" },
  [275976] = { R, "The Watchers" },
  [278211] = { B, "Bandalar, Summit Guardian" },
  [278319] = { B, "Elder Minderel" },
  [278390] = { B, "Tracker Stillwind" },
  [278409] = { T, "Hyjal Summit (Council of Thorns)" },
  [278427] = { B, "Valdrus Blackthorne" },
  [278439] = { B, "Gharalis the Abyssal" },
  [278444] = { B, "Nythus the Dreambound" },
  [278452] = { B, "Nythus the Dreambound" },
  [278464] = { B, "Nythus the Dreambound" },
  [278499] = { B, "Sylvestris Dusksong" },
  [278502] = { B, "Tracker Stillwind" },
  [278614] = { B, "Amethrax" },
  [278660] = { B, "Khalith the Dreadspinner" },
  [278685] = { B, "Umbrinoth" },
  [278915] = { B, "Umbrinoth" },
  [278935] = { B, "Khalith the Dreadspinner" },
  [278939] = { B, "Khalith the Dreadspinner" },
  [278945] = { T, "The Barrow Deeps (Del'lynar's Effects)" },
  [278965] = { B, "Darlissa" },
  [278977] = { T, "The Barrow Deeps (Cache of the Warden)" },
  [278980] = { T, "The Barrow Deeps (Cache of the Warden)" },
  [278990] = { B, "Umbrinoth" },
  [279497] = { B, "Elder Tangleclaw" },
  [279498] = { B, "Darlissa" },
  [279503] = { T, "The Barrow Deeps (Cache of the Warden)" },
  [280209] = { B, "Valdrus Blackthorne" },
  [280212] = { B, "Valdrus Blackthorne" },
  [280899] = { B, "Ravus" },
  [280901] = { T, "The Barrow Deeps (Cache of the Warden)" },
  -- bislists Arms end
}
