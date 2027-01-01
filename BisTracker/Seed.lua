-- BiS Tracker: built-in lists, loaded on first login (both lists empty) or
-- with /bis reset confirm. Same format as the Import box:
--   [Slot: ]itemID  Name ; Tier
-- Order within a slot is the sims' order (tools/bislists). Items that sit in more than one
-- of a guide's tables (Persuader in main and off hand) are listed once, in
-- the first table they appear in. Fury is dual-wield only: the guide's
-- two-hander table is left out.

local ADDON, ns = ...
ns.Seed = ns.Seed or {}

ns.Seed.WARRIOR = {
  source = "WoWSims sims, with tiers from the Wowhead WoW: Forever guides, patch 1.60.1",
  {
    name = "Prot",
    spec = "Prot", stage = "raid",
    source = "WoWSims sims (ecea465, raid gear, Tauren)",
    version = 5,
    text = [[
# Head
280904  Helm of Glory ; sim best · wear 5 of the set · guide Great
280910  Greathelm of Glory ; sim -86.6 EP · +11 def · guide BiS
278315  Helm of the Unbreakable ; sim -93.7 EP · +8 def · guide Great
278258  Greathelm of the Colossus ; sim -97.6 EP · new pick
278432  Helm of the Empty Vessel ; sim -102.8 EP · new pick
226869  Faceguard of Heroism ; sim -105.1 EP · +9 def · guide Good
226860  Crown of Heroism ; sim -105.1 EP · guide Good
16731  Helm of Valor ; sim -113.3 EP · dungeon pick · new pick
22411  Helm of the Executioner ; sim -118.3 EP · guide Good
12620  Enchanted Thorium Helm ; sim -121.1 EP · +9 def · guide Option
278488  Thaloruun, Crown of the Wild King ; sim -122.9 EP · guide BiS Offensive
287019  Defias Enforcer's Mask ; sim -153.6 EP · guide Option
# Shoulders
280903  Shoulders of Glory ; sim best · wear 5 of the set · new pick
273946  Shoulders of Glory ; sim -13.5 EP · wear 5 of the set · new pick
278613  Pit Lord Pauldrons ; sim -93.4 EP · +8 def · new pick
278297  Thundercrest Pauldrons ; sim -93.6 EP · +8 def · guide BiS Non-Set
280909  Pauldrons of Glory ; sim -95.1 EP · +8 def · guide BiS
273950  Pauldrons of Glory ; sim -107.6 EP · +7 def · guide BiS
278915  Pauldrons of Shattered Summits ; sim -120.7 EP · guide Offensive BiS Non-Set
226867  Pauldrons of Heroism ; sim -125.7 EP · +5 def · guide Good
16729  Lightforge Spaulders ; sim -131.4 EP · dungeon pick · new pick
12557  Ebonsteel Spaulders ; sim -133.3 EP · guide Option
20517  Razorsteel Shoulders ; sim -142.8 EP · guide Option
287022  Spaulders of Containment ; sim -143.3 EP · guide Good
250577  Sentinel's Pauldrons ; sim -151.2 EP · +10 def · guide Option
# Back
278550  Regent's Veil ; sim best · +4 def · guide Great Defensive
278412  Cloak of the Unerring ; sim -2.0 EP · guide BiS
278962  Omenfur Pelt ; sim -2.1 EP · guide Great
278446  Cloak of the Verdant Conclave ; sim -3.3 EP · +7 def · guide BiS Alternative
18204  Eskhandar's Pelt ; sim -7.6 EP · guide Great
272415  Stalwart Cloak ; sim -9.1 EP · guide Good
278215  Drape of the Black Thorn ; sim -9.6 EP · new pick
13397  Stoneskin Gargoyle Cape ; sim -10.4 EP · dungeon pick · guide Option
272414  Howler's Furs ; sim -13.5 EP · guide Good
276737  Cloak of the Tidemistress ; sim -15.3 EP · guide Option
18511  Shifting Cloak ; sim -17.9 EP · guide Option
# Chest
280902  Breastplate of Glory ; sim best · wear 5 of the set · guide BiS
278979  Warden's Resolve ; sim -106.3 EP · +10 def · guide Great
280908  Chestguard of Glory ; sim -114.9 EP · +10 def · new pick
278500  Convergence Plate ; sim -118.0 EP · new pick
279486  Dynastic Breastplate ; sim -128.1 EP · guide Great
226862  Breastplate of Heroism ; sim -135.4 EP · guide Great
12895  Breastplate of the Chromatic Flight ; sim -137.9 EP · +6 def · guide Great
226872  Chestguard of Heroism ; sim -138.7 EP · +9 def · guide Good
15413  Ornate Adamantium Breastplate ; sim -146.8 EP · +10 def · guide Option
18503  Kromcrush's Chestplate ; sim -151.8 EP · +10 def · dungeon pick · new pick
280073  Burnished Pridescales ; sim -163.8 EP · guide Option
11726  Savage Gladiator Chain ; sim -173.6 EP · guide Good
# Wrists
278685  Armplates of Dominion ; sim best · new pick
278322  Bearclaw Bracers ; sim -14.2 EP · guide BiS
280211  Bracers of Borrowed Power ; sim -16.7 EP · new pick
278445  Vambraces of Bound Spirit ; sim -17.1 EP · +4 def · new pick
278549  Bracers of Royal Authority ; sim -17.8 EP · guide BiS
278507  Dream Prison Shackles ; sim -18.0 EP · +5 def · guide Great
226865  Wristguards of Heroism ; sim -24.4 EP · +3 def · guide Great
13951  Vigorsteel Vambraces ; sim -25.9 EP · dungeon pick · new pick
280010  Gargantuan Wristguards ; sim -28.0 EP · guide Option
280061  Spike Crested Bracers ; sim -30.5 EP · guide Option
13400  Vambraces of the Sadist ; sim -31.7 EP · guide Option
12936  Battleborn Armbraces ; sim -37.2 EP · guide Good
# Hands
280899  Gauntlets of Glory ; sim best · wear 5 of the set · guide BiS
273945  Gauntlets of Glory ; sim -12.5 EP · wear 5 of the set · guide BiS
278277  Huntmaster's Gauntlets ; sim -102.6 EP · new pick
279493  Chillhowl's Dominion ; sim -104.9 EP · +6 def · guide Great
280905  Handguards of Glory ; sim -106.6 EP · +10 def · guide Great
278537  Great-Horn Gauntlets ; sim -108.4 EP · guide Great
273949  Handguards of Glory ; sim -118.0 EP · +8 def · guide Great
279503  Talons of the Iron Raven ; sim -118.3 EP · +7 def · guide BiS Non-Set
226861  Gauntlets of Heroism ; sim -127.9 EP · guide Good
226870  Handguards of Heroism ; sim -128.6 EP · +5 def · guide Good
12639  Stronghold Gauntlets ; sim -130.0 EP · guide Option
13162  Reiver Claws ; sim -131.0 EP · dungeon pick · guide Good
280086  Octofinger Gauntlets ; sim -134.6 EP · guide Option
14551  Edgemaster's Handguards ; sim -156.7 EP · guide Option
# Waist
278926  Fallen World Girdle ; sim best · +9 def · new pick
278303  Shattering Star Girdle ; sim -9.8 EP · guide BiS
278513  Belt of Fallen Kingdoms ; sim -16.4 EP · +7 def · guide Option
272403  Valiant's Waistguard ; sim -18.1 EP · guide Great
278944  Waistguard of the Inexorable ; sim -20.3 EP · new pick
279517  Frost Giant Belt ; sim -21.4 EP · guide Great
13502  Handcrafted Mastersmith Girdle ; sim -22.5 EP · dungeon pick · guide Option
226866  Waistguard of Heroism ; sim -22.9 EP · +7 def · guide Option
13142  Brigam Girdle ; sim -26.2 EP · guide Good
278240  Rootbound Girdle ; sim -26.6 EP · +6 def · new pick
276742  Girdle of Extracted Answers ; sim -38.7 EP · guide Good
278616  Winterhide Cinch ; sim -42.1 EP · guide Great
# Legs
280901  Legplates of Glory ; sim best · wear 5 of the set · guide Great
273944  Legplates of Glory ; sim -20.1 EP · wear 5 of the set · guide Great
278920  Talusguard Legplates ; sim -98.3 EP · +9 def · guide Great
278486  Mortal King Legguards ; sim -100.3 EP · guide BiS
280907  Legguards of Glory ; sim -108.0 EP · +12 def · guide Great
226868  Legguards of Heroism ; sim -112.3 EP · +7 def · guide Option
279265  Azerothium Legplates ; sim -113.7 EP · guide Good
16732  Legplates of Valor ; sim -123.2 EP · dungeon pick · new pick
273948  Legguards of Glory ; sim -126.9 EP · +10 def · guide Great
22328  Legplates of Vigilance ; sim -133.4 EP · +15 def · guide Option
280024  Legplates of Reinforced Crystal ; sim -134.5 EP · guide Option
13498  Handcrafted Mastersmith Leggings ; sim -141.8 EP · guide Great
# Feet
280906  Sabatons of Glory ; sim best · +10 def · guide Great
278961  Earthshaker Sabatons ; sim -5.4 EP · guide BiS
280900  Greaves of Glory ; sim -10.3 EP · wear 5 of the set · guide Great
273951  Sabatons of Glory ; sim -13.9 EP · +8 def · guide Great
278439  Monolith Sabatons ; sim -14.3 EP · +10 def · guide Good
226871  Sabatons of Heroism ; sim -16.7 EP · +3 def · guide Good
278214  Rootbreaker Boots ; sim -19.8 EP · guide Great
273947  Greaves of Glory ; sim -22.5 EP · wear 5 of the set · guide Great
13259  Ribsteel Footguards ; sim -28.0 EP · dungeon pick · guide Good
18521  Grimy Metal Boots ; sim -28.9 EP · guide Option
13070  Sapphiron's Scale Boots ; sim -33.1 EP · guide Good
287033  Furbolg Berserker's Boots ; sim -34.9 EP · guide Good
# Neck
278475  Gorget of Remorse ; sim best · guide BiS
279498  Locket of Forbidden Love ; sim -6.0 EP · guide BiS
278323  Great Bear's Mark ; sim -8.2 EP · +5 def · guide Great
278980  Hunter's Trophy ; sim -18.2 EP · new pick
19491  Amulet of the Darkmoon ; sim -19.0 EP · guide Great
278933  Riptide Pendant ; sim -19.0 EP · new pick
18404  Onyxia Tooth Pendant ; sim -19.8 EP · guide Great
275736  Horn of Ve'han ; sim -26.1 EP · +5 def · guide Option
22150  Beads of Ogre Might ; sim -26.6 EP · guide Good
17044  Will of the Martyr ; sim -29.6 EP · guide Option
12103  Star of Mystaria ; sim -30.9 EP · dungeon pick · new pick
15411  Mark of Fordring ; sim -34.6 EP · guide Good
13091  Medallion of Grand Marshal Morris ; sim -35.1 EP · +10 def · guide Option
# Rings
278269  Basaltus' Seal ; sim best · +6 def · guide Great
278311  Ring of Last Light ; sim best · new pick
278426  Gloomrunner's Ring ; sim best · guide BiS
275981  Warden's Signet of Ferocity ; sim best · guide Great
280212  Band of Fallen Ambition ; sim -0.7 EP · guide BiS
279518  Nordrassil's Ward ; sim -0.8 EP · +8 def · new pick
278506  Ring of Root and Star ; sim -2.2 EP · +4 def · guide Great
275984  Warden's Signet of Vigilance ; sim -3.0 EP · +8 def · guide BiS
2246  Myrmidon's Signet ; sim -6.1 EP · guide Option
272408  Cutthroat's Signet ; sim -7.0 EP · guide Good
275000  Zarmok's Plated Signet ; sim -9.8 EP · dungeon pick · new pick
17713  Blackstone Ring ; sim -11.0 EP · dungeon pick · guide Good
280015  Venomvessel Ring ; sim -11.0 EP · guide Option
13373  Band of Flesh ; sim -11.4 EP · guide Option
278921  Ring of Violet Diamonds ; sim -15.7 EP · guide BiS
12548  Magni's Will ; sim -16.3 EP · guide Good
13098  Painweaver Band ; sim -16.5 EP · guide Option
# Trinkets
18466  Royal Seal of Eldre'Thalas ; sim best · guide BiS
278939  The Hanging Thread ; sim best · new pick
278208  Seed of Eternity ; sim -4.0 EP · +10 def · guide Great
14557  The Lion Horn of Stormwind ; sim -5.5 EP · +8 def · guide Good
13965  Blackhand's Breadth ; sim -6.9 EP · guide Good
280573  Right Tusk of Umbrinoth ; sim -8.2 EP · guide BiS
18537  Counterattack Lodestone ; sim -9.4 EP · dungeon pick · new pick
280074  Scalding Flamehoof ; sim -10.2 EP · dungeon pick · new pick
272440  Defender's Grip Stabilizer ; sim -10.5 EP · +13 def · guide Good
22321  Heart of Wyrmthalak ; sim -12.1 EP · guide Great
11810  Force of Will ; sim -13.2 EP · +4 def · guide Option
11815  Hand of Justice ; sim -13.7 EP · guide Good
19287  Darkmoon Card: Heroism ; sim -14.1 EP · guide Great (Solo play)
272437  Adaptive Combat Assistant ; sim -14.2 EP · guide BiS
280065  Behemoth Bones ; sim -16.5 EP · guide Good
19289  Darkmoon Card: Maelstrom ; sim -18.5 EP · guide Great
# One-handed
Main Hand: 279259  Ironwood Blade ; sim best · guide Good
Main Hand: 278224  Yjn'raathma, Sword of the Still Wind ; sim best · guide Great
Main Hand: 12590  Felstriker ; ranked 3rd by hand · sim -23.4 EP · guide Good
Main Hand: 18348  Quel'Serrar ; sim best · guide Option
Main Hand: 278220  Stormwraith's Talon ; sim -1.1 EP · guide Great
Main Hand: 11684  Ironfoe ; sim -2.6 EP · guide BiS
Main Hand: 280207  Amalgamation Splitter ; sim -4.0 EP · guide BiS
Main Hand: 278227  Dreadmire Hatchet ; sim -5.3 EP · guide Good
Main Hand: 17068  Deathbringer ; sim -7.8 EP · guide BiS
Main Hand: 22384  Persuader ; sim -8.4 EP · guide Good
Main Hand: 278218  Rumination ; sim -12.6 EP · guide Good
Main Hand: 276786  Quel'Shalla, the Perfect Darkness ; sim -13.6 EP · guide Great
Main Hand: 17075  Vis'kag the Bloodletter ; sim -17.1 EP · guide Great
Main Hand: 280022  Scaleguard Scimitar ; sim -17.8 EP · dungeon pick · guide Option
Main Hand: 17705  Thrash Blade ; sim -20.9 EP · guide Option
Main Hand: 13952  Iceblade Hacker ; sim -27.1 EP · guide Good
Main Hand: 12940  Dal'Rend's Sacred Charge ; sim -28.0 EP · guide Option
Main Hand: 15806  Mirah's Song ; sim -33.9 EP · guide Option
# Shields
278216  Bulwark of Lost Seasons ; sim best · +8 def · guide BiS
278658  Crystalline Rampart ; sim -14.1 EP · guide Great
279262  Evergreen Shield ; sim -28.2 EP · guide Great
278992  Barrow Bastion ; sim -28.9 EP · +6 def · guide Great
18696  Intricately Runed Shield ; sim -54.4 EP · dungeon pick · guide Good
18499  Barrier Shield ; sim -61.6 EP · guide Option
18673  Avalanchion's Stony Hide ; sim -63.4 EP · guide Good
18352  Petrified Bark Shield ; sim -65.2 EP · new pick
280063  Bloodfur Bulwark ; sim -65.6 EP · guide Option
18756  Dreadguard's Protector ; sim -69.7 EP · new pick
12602  Draconian Deflector ; sim -69.8 EP · +10 def · guide Option
1169  Blackskull Shield ; sim -102.7 EP · guide Offensive Great
# Ranged
278666  Crystalstring Hornbow ; sim best · guide BiS
278260  Wraithfang Knives ; sim -0.2 EP · guide BiS
278540  Starlight Throwing Knives ; sim -5.2 EP · +4 def · guide Good
280020  Deep Jungle Rifle ; sim -8.9 EP · dungeon pick · guide Good
12651  Blackcrow ; sim -9.6 EP · guide Good
284587  Ankle Slicers ; sim -10.0 EP · new pick
228165  Dragonslayer's Javelin ; sim -10.4 EP · guide Great
13380  Willey's Portable Howitzer ; sim -10.5 EP · new pick
18323  Satyr's Bow ; sim -10.5 EP · guide Great
16996  Gorewood Bow ; sim -11.3 EP · guide Option
280083  Truesight Rifle ; sim -11.5 EP · guide Option
2100  Precisely Calibrated Boomstick ; sim -15.4 EP · guide Option
]],
  },
  {
    name = "Fury",
    spec = "Fury", stage = "raid",
    source = "WoWSims sims (ecea465, raid gear, Tauren)",
    version = 4,
    text = [[
# Head
278488  Thaloruun, Crown of the Wild King ; sim best · guide BiS
12640  Lionheart Helm ; sim -8.4 DPS · guide BiS
280904  Helm of Glory ; sim -17.2 DPS · guide Great
278237  Mask of Festering Madness ; sim -25.8 DPS · new pick
12587  Eye of Rend ; sim -26.0 DPS · dungeon pick · guide Good
20521  Fury Visor ; sim -27.3 DPS · guide Good
278258  Greathelm of the Colossus ; sim -29.4 DPS · guide Great
11735  Ragefury Eyepatch ; sim -30.2 DPS · guide Good
# Shoulders
278915  Pauldrons of Shattered Summits ; sim best · guide BiS
278297  Thundercrest Pauldrons ; sim -10.9 DPS · new pick
278660  Twin Fang Mantle ; sim -13.0 DPS · new pick
280903  Shoulders of Glory ; sim -13.6 DPS · guide BiS
278968  Mantle of Desire ; sim -16.1 DPS · new pick
278613  Pit Lord Pauldrons ; sim -17.8 DPS · new pick
273946  Shoulders of Glory ; sim -18.5 DPS · guide BiS
278394  Drake Root Pauldrons ; sim -19.3 DPS · new pick
14503  Death's Clutch ; sim -22.1 DPS · dungeon pick · guide Good
22241  Dark Warder's Pauldrons ; sim -25.4 DPS · guide Great
12927  Truestrike Shoulders ; sim -26.9 DPS · guide Great
20517  Razorsteel Shoulders ; sim -28.1 DPS · guide Option
# Back
18204  Eskhandar's Pelt ; sim best · guide BiS
278412  Cloak of the Unerring ; sim -0.3 DPS · guide BiS
278962  Omenfur Pelt ; sim -3.5 DPS · new pick
278215  Drape of the Black Thorn ; sim -4.3 DPS · guide Great
278446  Cloak of the Verdant Conclave ; sim -7.0 DPS · new pick
272414  Howler's Furs ; sim -7.4 DPS · guide Great
278259  Phantom Commander Cloak ; sim -8.2 DPS · new pick
13340  Cape of the Black Baron ; sim -8.7 DPS · dungeon pick · guide Great
11626  Blackveil Cape ; sim -10.9 DPS · guide Good
22337  Shroud of Domination ; sim -13.2 DPS · guide Option
# Chest
278452  Warplate of Burden ; sim best · guide BiS
278509  Vest of the Lightless Sky ; sim best · guide Great
252484  Timbermaw Tunic ; sim -7.0 DPS · guide Great
278935  Scarletfang Vest ; sim -8.3 DPS · new pick
252483  Dawn Armor ; sim -9.7 DPS · guide Great
279486  Dynastic Breastplate ; sim -10.8 DPS · new pick
12757  Breastplate of Bloodthirst ; sim -16.0 DPS · new pick
11726  Savage Gladiator Chain ; sim -16.2 DPS · guide Good
280902  Breastplate of Glory ; sim -18.1 DPS · new pick
13944  Tombstone Breastplate ; sim -23.5 DPS · dungeon pick · guide Option
# Wrists
278948  Destructive Bindings ; sim best · new pick
278977  Nightwarden Bindings ; sim -6.4 DPS · guide BiS
278685  Armplates of Dominion ; sim -8.5 DPS · new pick
278549  Bracers of Royal Authority ; sim -10.7 DPS · guide BiS
278499  Kindred Bands ; sim -11.4 DPS · new pick
12936  Battleborn Armbraces ; sim -11.7 DPS · dungeon pick · guide Great
278322  Bearclaw Bracers ; sim -12.4 DPS · guide BiS
280061  Spike Crested Bracers ; sim -16.8 DPS · new pick
280010  Gargantuan Wristguards ; sim -17.4 DPS · new pick
280211  Bracers of Borrowed Power ; sim -19.0 DPS · new pick
13400  Vambraces of the Sadist ; sim -19.0 DPS · guide Good
18375  Bracers of the Eclipse ; sim -22.0 DPS · guide Option
# Hands
278537  Great-Horn Gauntlets ; sim best · guide BiS
278239  Grips of Fading Life ; sim -0.6 DPS · guide Great
279503  Talons of the Iron Raven ; sim -1.5 DPS · new pick
280209  Gloves of Stolen Divinity ; sim -3.8 DPS · new pick
278390  Godhunter Grips ; sim -4.7 DPS · new pick
280899  Gauntlets of Glory ; sim -6.9 DPS · guide Great
278464  Gloves of Bitter Service ; sim -7.4 DPS · new pick
273945  Gauntlets of Glory ; sim -10.6 DPS · guide Great
19049  Timbermaw Brawlers ; sim -12.5 DPS · guide Option
226861  Gauntlets of Heroism ; sim -12.8 DPS · guide Good
18722  Death Grips ; sim -14.8 DPS · dungeon pick · new pick
15063  Devilsaur Gauntlets ; sim -16.9 DPS · guide Good
# Waist
278308  Moonsplitter Cord ; sim best · guide BiS
278965  Lover's Guile ; sim -3.9 DPS · guide Great
279517  Frost Giant Belt ; sim -4.9 DPS · guide Great
278303  Shattering Star Girdle ; sim -5.6 DPS · new pick
278616  Winterhide Cinch ; sim -7.4 DPS · new pick
278416  Belt of Faded Steps ; sim -8.9 DPS · new pick
272403  Valiant's Waistguard ; sim -9.0 DPS · guide Great
278989  Worldbreaker Belt ; sim -10.1 DPS · new pick
279497  Warbelt of the Wildlord ; sim -10.3 DPS · new pick
13959  Omokk's Girth Restrainer ; sim -15.1 DPS · guide Good
18393  Warpwood Binding ; sim -15.2 DPS · dungeon pick · new pick
# Legs
278486  Mortal King Legguards ; sim best · guide BiS
22385  Titanic Leggings ; sim -5.9 DPS · new pick
278932  Undertow Legplates ; sim -11.9 DPS · new pick
278294  Dusksong Dungarees ; sim -13.3 DPS · new pick
280901  Legplates of Glory ; sim -13.7 DPS · guide Good
278319  Leggings of the White Summit ; sim -14.1 DPS · new pick
273944  Legplates of Glory ; sim -18.5 DPS · guide Good
226859  Legplates of Heroism ; sim -22.8 DPS · guide Option
12963  Blademaster Leggings ; sim -24.0 DPS · dungeon pick · new pick
15062  Devilsaur Leggings ; sim -25.1 DPS · guide Great
280024  Legplates of Reinforced Crystal ; sim -27.1 DPS · new pick
13498  Handcrafted Mastersmith Leggings ; sim -27.9 DPS · guide Good
# Feet
278459  Direclaw Greaves ; sim best · guide BiS
280900  Greaves of Glory ; sim -0.7 DPS · guide BiS
278211  Grovewalker Treads ; sim -1.6 DPS · new pick
278930  Stillwater Striders ; sim -1.8 DPS · guide Great
273947  Greaves of Glory ; sim -2.7 DPS · guide BiS
278961  Earthshaker Sabatons ; sim -7.8 DPS · new pick
226857  Battleboots of Heroism ; sim -8.4 DPS · guide Great
13967  Windreaver Greaves ; sim -9.2 DPS · dungeon pick · guide Good
14616  Bloodmail Boots ; sim -10.9 DPS · new pick
280078  Apprentice's Protective Treads ; sim -12.5 DPS · new pick
287033  Furbolg Berserker's Boots ; sim -13.1 DPS · guide Great
12555  Battlechaser's Greaves ; sim -13.1 DPS · guide Good
# Neck
279498  Locket of Forbidden Love ; sim best · guide BiS
278933  Riptide Pendant ; sim -6.6 DPS · new pick
278271  Seed of Unreason ; sim -7.2 DPS · new pick
18404  Onyxia Tooth Pendant ; sim -8.0 DPS · guide Great
278475  Gorget of Remorse ; sim -8.8 DPS · new pick
15411  Mark of Fordring ; sim -10.6 DPS · guide Great
278298  Skywarden Pendant ; sim -10.8 DPS · new pick
19491  Amulet of the Darkmoon ; sim -11.7 DPS · guide Great
18205  Eskhandar's Collar ; sim -11.9 DPS · guide BiS
22150  Beads of Ogre Might ; sim -19.9 DPS · guide Good
22340  Pendant of Celerity ; sim -21.2 DPS · dungeon pick · new pick
12929  Emberfury Talisman ; sim -21.6 DPS · guide Option
# Rings
280212  Band of Fallen Ambition ; sim best · guide BiS
278311  Ring of Last Light ; sim best · guide BiS
278433  Loop of Lingering Echoes ; sim -0.2 DPS · guide Great
278945  The Uncertain Circle ; sim -4.7 DPS · new pick
278426  Gloomrunner's Ring ; sim -6.4 DPS · new pick
275981  Warden's Signet of Ferocity ; sim -7.4 DPS · new pick
12548  Magni's Will ; sim -8.4 DPS · guide Good
13098  Painweaver Band ; sim -9.1 DPS · dungeon pick · guide Good
272408  Cutthroat's Signet ; sim -10.2 DPS · guide Good
18500  Tarnished Elven Ring ; sim -14.1 DPS · dungeon pick · new pick
# Trinkets
22321  Heart of Wyrmthalak ; sim best · dungeon pick · guide BiS
19289  Darkmoon Card: Maelstrom ; sim best · guide BiS
260205  Highborne Research Tablet ; sim -0.4 DPS · guide Option
13965  Blackhand's Breadth ; sim -2.9 DPS · guide BiS
11815  Hand of Justice ; sim -3.0 DPS · dungeon pick · guide Option
278975  Inverted Stopwatch ; sim -9.4 DPS · new pick
280065  Behemoth Bones ; sim -10.3 DPS · new pick
18537  Counterattack Lodestone ; sim -11.6 DPS · new pick
278939  The Hanging Thread ; sim -11.6 DPS · new pick
278304  Prism of Duality ; sim -15.2 DPS · new pick
272437  Adaptive Combat Assistant ; sim -15.3 DPS · guide Option
13209  Seal of the Dawn ; sim -23.4 DPS · guide Good
# One-handed (main hand)
Main Hand: 17068  Deathbringer ; sim best · guide BiS
Main Hand: 278555  Deepscar Knucklebreaker ; sim -7.2 DPS · new pick
Main Hand: 278218  Rumination ; sim -11.0 DPS · new pick
Main Hand: 278224  Yjn'raathma, Sword of the Still Wind ; sim -13.8 DPS · guide BiS
Main Hand: 22384  Persuader ; sim -14.1 DPS · guide BiS
Main Hand: 11684  Ironfoe ; sim -15.4 DPS · guide BiS
Main Hand: 278227  Dreadmire Hatchet ; sim -20.8 DPS · new pick
Main Hand: 278220  Stormwraith's Talon ; sim -37.0 DPS · new pick
Main Hand: 6622  Sword of Zeal ; sim -39.8 DPS · guide Good
Main Hand: 278447  Sacred Glade Talwar ; sim -41.8 DPS · new pick
Main Hand: 12940  Dal'Rend's Sacred Charge ; sim -46.7 DPS · dungeon pick · guide Great
Main Hand: 13361  Skullforge Reaver ; sim -62.4 DPS · guide Good
# Off hand (one-handers that sim best in main hand are listed there)
Off Hand: 276786  Quel'Shalla, the Perfect Darkness ; sim best · guide BiS
Off Hand: 871  Flurry Axe ; sim -12.4 DPS · guide Great
Off Hand: 18202  Eskhandar's Left Claw ; sim -14.0 DPS · guide BiS
Off Hand: 15806  Mirah's Song ; sim -28.0 DPS · guide Good
Off Hand: 12939  Dal'Rend's Tribal Guardian ; sim -40.2 DPS · dungeon pick · guide Good
Off Hand: 18758  Specter's Blade ; sim -42.2 DPS · new pick
# Ranged
278666  Crystalstring Hornbow ; sim best · guide BiS
278260  Wraithfang Knives ; sim -1.4 DPS · new pick
280020  Deep Jungle Rifle ; sim -2.2 DPS · dungeon pick · guide Great
18323  Satyr's Bow ; sim -3.3 DPS · guide Great
12651  Blackcrow ; sim -3.3 DPS · guide Great
228165  Dragonslayer's Javelin ; sim -4.0 DPS · new pick
2100  Precisely Calibrated Boomstick ; sim -4.5 DPS · new pick
280083  Truesight Rifle ; sim -5.4 DPS · new pick
]],
  },
  -- Arms: the Wowhead Arms guide, Phase 1 (2H). Shown in place of Fury when
  -- you pick Arms (/bis spec arms). Faction pairs are both listed.
  [3] = {
    name = "Arms",
    spec = "Arms", stage = "raid",
    source = "WoWSims sims (ecea465, raid gear, Tauren)",
    version = 6,
    text = [[
# Head
278488  Thaloruun, Crown of the Wild King ; sim best · guide BiS
12640  Lionheart Helm ; sim -14.1 DPS · guide Pre-BiS
280904  Helm of Glory ; sim -15.9 DPS · guide Great
12587  Eye of Rend ; sim -21.5 DPS · dungeon pick · new pick
278258  Greathelm of the Colossus ; sim -24.4 DPS · guide Good
20521  Fury Visor ; sim -24.5 DPS · guide Budget Pre-BiS
278237  Mask of Festering Madness ; sim -24.7 DPS · new pick
11735  Ragefury Eyepatch ; sim -27.1 DPS · new pick
# Shoulders
278915  Pauldrons of Shattered Summits ; sim best · guide BiS
278946  Deepburn Mantle ; sim -15.7 DPS · new pick
278660  Twin Fang Mantle ; sim -18.8 DPS · new pick
12927  Truestrike Shoulders ; sim -19.2 DPS · dungeon pick · new pick
278297  Thundercrest Pauldrons ; sim -19.2 DPS · guide Great
278410  Spaulders of the King's Hunt ; sim -20.5 DPS · guide Fine (Great Beasts)
275737  Hermit's Pauldron ; sim -20.6 DPS · new pick
278421  Spaulders of Lost Paths ; sim -21.3 DPS · guide Fine (Great Elementals)
280903  Shoulders of Glory ; sim -21.8 DPS · guide Great (2-set)
14503  Death's Clutch ; sim -23.3 DPS · new pick
273946  Shoulders of Glory ; sim -25.9 DPS · guide Great (2-set)
22241  Dark Warder's Pauldrons ; sim -30.3 DPS · guide Pre-BiS
# Back
18204  Eskhandar's Pelt ; sim best · guide BiS
278962  Omenfur Pelt ; sim best · guide Good
278412  Cloak of the Unerring ; sim -0.7 DPS · guide Great
272414  Howler's Furs ; sim -7.5 DPS · guide Pre-BiS
278550  Regent's Veil ; sim -11.2 DPS · new pick
278215  Drape of the Black Thorn ; sim -11.7 DPS · guide Amazing
278539  Astral Veil ; sim -14.4 DPS · new pick
13340  Cape of the Black Baron ; sim -15.9 DPS · dungeon pick · new pick
# Chest
278452  Warplate of Burden ; sim best · guide BiS
278509  Vest of the Lightless Sky ; sim -2.1 DPS · guide Amazing
252484  Timbermaw Tunic ; sim -5.8 DPS · guide Amazing (Pre-BiS)
252483  Dawn Armor ; sim -12.0 DPS · new pick
279486  Dynastic Breastplate ; sim -12.5 DPS · guide Good
11726  Savage Gladiator Chain ; sim -15.3 DPS · guide Good (Budget Pre-BiS)
278935  Scarletfang Vest ; sim -16.1 DPS · guide Good
12757  Breastplate of Bloodthirst ; sim -16.4 DPS · new pick
13944  Tombstone Breastplate ; sim -19.9 DPS · dungeon pick · new pick
18530  Ogre Forged Hauberk ; sim -21.3 DPS · new pick
280902  Breastplate of Glory ; sim -24.0 DPS · guide Decent
# Wrists
278948  Destructive Bindings ; sim best · guide BiS
278977  Nightwarden Bindings ; sim -4.2 DPS · guide Amazing
278499  Kindred Bands ; sim -10.3 DPS · new pick
12936  Battleborn Armbraces ; sim -10.8 DPS · dungeon pick · new pick
278502  Stillwind's Bindings ; sim -13.1 DPS · new pick
278549  Bracers of Royal Authority ; sim -13.2 DPS · guide Great
278685  Armplates of Dominion ; sim -15.1 DPS · new pick
280061  Spike Crested Bracers ; sim -17.4 DPS · new pick
278322  Bearclaw Bracers ; sim -17.4 DPS · guide Amazing
13211  Slashclaw Bracers ; sim -17.9 DPS · new pick
12966  Blackmist Armguards ; sim -18.4 DPS · new pick
13400  Vambraces of the Sadist ; sim -20.7 DPS · guide Pre-BiS
# Hands
278239  Grips of Fading Life ; sim best · guide BiS
280209  Gloves of Stolen Divinity ; sim -1.1 DPS · guide Good
278537  Great-Horn Gauntlets ; sim -2.6 DPS · guide BiS
279503  Talons of the Iron Raven ; sim -3.3 DPS · new pick
278390  Godhunter Grips ; sim -4.8 DPS · new pick
280899  Gauntlets of Glory ; sim -6.9 DPS · guide Amazing
273945  Gauntlets of Glory ; sim -10.4 DPS · guide Amazing
278464  Gloves of Bitter Service ; sim -11.5 DPS · new pick
18722  Death Grips ; sim -13.7 DPS · dungeon pick · new pick
15063  Devilsaur Gauntlets ; sim -14.3 DPS · guide Pre-BiS
# Waist
278308  Moonsplitter Cord ; sim best · guide BiS
278965  Lover's Guile ; sim -1.2 DPS · guide Great
279497  Warbelt of the Wildlord ; sim -8.4 DPS · new pick
278303  Shattering Star Girdle ; sim -9.4 DPS · guide Great
279517  Frost Giant Belt ; sim -12.8 DPS · guide Amazing
22232  Marksman's Girdle ; sim -13.0 DPS · dungeon pick · new pick
278424  Girdle of the Drowned ; sim -13.8 DPS · new pick
13142  Brigam Girdle ; sim -15.0 DPS · new pick
278616  Winterhide Cinch ; sim -16.3 DPS · guide Good
272403  Valiant's Waistguard ; sim -16.6 DPS · guide Pre-BiS
# Legs
278486  Mortal King Legguards ; sim best · guide BiS
278932  Undertow Legplates ; sim -9.0 DPS · guide Good
22385  Titanic Leggings ; sim -9.4 DPS · new pick
280901  Legplates of Glory ; sim -12.7 DPS · guide Good
278319  Leggings of the White Summit ; sim -14.6 DPS · new pick
273944  Legplates of Glory ; sim -16.1 DPS · guide Good
15062  Devilsaur Leggings ; sim -19.7 DPS · guide Pre-BiS
13498  Handcrafted Mastersmith Leggings ; sim -21.5 DPS · dungeon pick · new pick
# Feet
278459  Direclaw Greaves ; sim best · guide BiS
280900  Greaves of Glory ; sim -0.6 DPS · guide BiS
278930  Stillwater Striders ; sim -0.8 DPS · guide Great (BiS Water)
278919  Pulsewalker Boots ; sim -2.5 DPS · guide Great (BiS Elemental)
273947  Greaves of Glory ; sim -2.5 DPS · guide BiS
278211  Grovewalker Treads ; sim -3.4 DPS · new pick
278214  Rootbreaker Boots ; sim -7.1 DPS · guide Fine (Great Elemental)
16711  Shadowcraft Boots ; sim -8.7 DPS · dungeon pick · new pick
278444  Boots of Emerald Lightning ; sim -9.0 DPS · new pick
226857  Battleboots of Heroism ; sim -9.2 DPS · guide Pre-BiS
280078  Apprentice's Protective Treads ; sim -10.0 DPS · new pick
278961  Earthshaker Sabatons ; sim -10.0 DPS · guide Good
# Neck
279498  Locket of Forbidden Love ; sim best · guide BiS
278475  Gorget of Remorse ; sim -4.8 DPS · guide Great
278933  Riptide Pendant ; sim -5.2 DPS · guide Great
278271  Seed of Unreason ; sim -5.8 DPS · guide Great
18404  Onyxia Tooth Pendant ; sim -7.9 DPS · guide Good
15411  Mark of Fordring ; sim -8.9 DPS · guide Pre-BiS
278298  Skywarden Pendant ; sim -10.1 DPS · guide Good
18205  Eskhandar's Collar ; sim -10.2 DPS · guide Great (BiS 2-set Humanoid)
18317  Tempest Talisman ; sim -15.8 DPS · dungeon pick · new pick
278980  Hunter's Trophy ; sim -15.9 DPS · guide Good (Great Humanoid)
# Rings
280212  Band of Fallen Ambition ; sim best · guide BiS
278311  Ring of Last Light ; sim best · guide BiS
275981  Warden's Signet of Ferocity ; sim -5.2 DPS · guide Great
278426  Gloomrunner's Ring ; sim -6.1 DPS · guide Hit option
275976  Watcher's Signet of Ferocity ; sim -6.8 DPS · new pick
272408  Cutthroat's Signet ; sim -7.6 DPS · guide Pre-BiS
278433  Loop of Lingering Echoes ; sim -7.8 DPS · guide Great (Amazing Haunted)
275972  Tracker's Signet of Ferocity ; sim -8.6 DPS · new pick
17713  Blackstone Ring ; sim -9.2 DPS · dungeon pick · new pick
18500  Tarnished Elven Ring ; sim -9.7 DPS · dungeon pick · new pick
278945  The Uncertain Circle ; sim -13.4 DPS · guide Good
# Trinkets
22321  Heart of Wyrmthalak ; sim best · dungeon pick · guide BiS
11815  Hand of Justice ; sim best · dungeon pick · guide BiS
19289  Darkmoon Card: Maelstrom ; sim best · guide Amazing (BiS Aquatic)
13965  Blackhand's Breadth ; sim -0.6 DPS · guide Amazing (BiS Orcs & Ogres)
280065  Behemoth Bones ; sim -7.5 DPS · new pick
18537  Counterattack Lodestone ; sim -8.7 DPS · new pick
278939  The Hanging Thread ; sim -8.7 DPS · new pick
280060  Lucky Shovelnose Tuft ; sim -10.0 DPS · new pick
18370  Vigilance Charm ; sim -11.2 DPS · new pick
13382  Cannonball Runner ; sim -11.5 DPS · guide Situational AoE (Undead)
278487  Wild God's Favor ; sim -17.4 DPS · guide Situational (BiS Beast)
13209  Seal of the Dawn ; sim -17.4 DPS · guide Situational (BiS Undead)
# Two-handed
Two Hand: 278478  Temerabor, Greatsword of Reckoning ; sim best · guide Amazing (BiS Humanoid)
Two Hand: 278217  Wyr'raendor, the Rotcleaver ; sim best · guide Amazing (BiS Undead & Plant)
Two Hand: 647  Destiny ; sim -1.5 DPS · guide Amazing (Pre-BiS)
Two Hand: 278678  Drazhuul, Harvester of Empires ; sim -6.4 DPS · guide Great (Amazing Demon)
Two Hand: 278661  Hexcalibur ; sim -16.3 DPS · guide Decent
Two Hand: 278614  Strataspike ; sim -23.1 DPS · new pick
Two Hand: 280206  Abysswalker Greathammer ; sim -30.9 DPS · guide Decent (Great Demon, Amazing Undead)
Two Hand: 278427  Worldspine Maul ; sim -49.8 DPS · new pick
Two Hand: 278669  Blackmaw Chopper ; sim -51.6 DPS · guide Fine
Two Hand: 13505  Runeblade of Baron Rivendare ; sim -56.9 DPS · added (not in the guide)
Two Hand: 13163  Relentless Scythe ; sim -93.2 DPS · dungeon pick · new pick
Two Hand: 18520  Barbarous Blade ; sim -95.3 DPS · guide Budget Pre-BiS
# Ranged
278666  Crystalstring Hornbow ; sim best · guide BiS
278260  Wraithfang Knives ; sim -1.2 DPS · guide Amazing (BiS Undead)
18323  Satyr's Bow ; sim -3.7 DPS · dungeon pick · guide Pre-BiS (Hit Option)
12651  Blackcrow ; sim -4.4 DPS · new pick
280020  Deep Jungle Rifle ; sim -8.1 DPS · new pick
2100  Precisely Calibrated Boomstick ; sim -11.0 DPS · new pick
228165  Dragonslayer's Javelin ; sim -12.6 DPS · guide Great (Amazing Dragonkin)
18680  Ancient Bone Bow ; sim -13.5 DPS · new pick
]],
  },
  [4] = {
    name = "Fury pre-raid",
    spec = "Fury", stage = "prebis",
    source = "WoWSims sims (ecea465, pre-raid gear, Tauren)",
    version = 2,
    text = [[
# Head
12640  Lionheart Helm ; sim best · guide BiS
13404  Mask of the Unforgiven ; sim -24.8 DPS · dungeon pick · new pick
20521  Fury Visor ; sim -25.3 DPS · guide Good
284086  Scarlet Executioner's Guise ; sim -27.6 DPS · new pick
12587  Eye of Rend ; sim -28.8 DPS · guide Good
279253  Outlaw's Collar ; sim -31.8 DPS · new pick
11735  Ragefury Eyepatch ; sim -35.8 DPS · guide Good
226860  Crown of Heroism ; sim -40.3 DPS · new pick
# Shoulders
22241  Dark Warder's Pauldrons ; sim best · dungeon pick · guide Great
14503  Death's Clutch ; sim -2.2 DPS · guide Good
226858  Spaulders of Heroism ; sim -2.3 DPS · new pick
19058  Golden Mantle of the Dawn ; sim -2.3 DPS · new pick
12927  Truestrike Shoulders ; sim -2.8 DPS · guide Great
18374  Flamescarred Shoulders ; sim -3.0 DPS · new pick
18320  Demondash Spaulders ; sim -3.0 DPS · new pick
275737  Hermit's Pauldron ; sim -3.3 DPS · new pick
276741  Defias Enforcer's Shoulderpads ; sim -3.4 DPS · new pick
287022  Spaulders of Containment ; sim -4.9 DPS · new pick
20517  Razorsteel Shoulders ; sim -8.0 DPS · guide Option
# Back
272414  Howler's Furs ; sim best · guide Great
13340  Cape of the Black Baron ; sim -5.4 DPS · dungeon pick · guide Great
11626  Blackveil Cape ; sim -8.0 DPS · guide Good
22337  Shroud of Domination ; sim -9.7 DPS · guide Option
18496  Heliotrope Cloak ; sim -9.9 DPS · new pick
18509  Chromatic Cloak ; sim -9.9 DPS · new pick
279269  Fel Cape ; sim -9.9 DPS · new pick
13397  Stoneskin Gargoyle Cape ; sim -12.2 DPS · new pick
# Chest
252484  Timbermaw Tunic ; sim best · guide Great
252483  Dawn Armor ; sim -5.0 DPS · guide Great
11726  Savage Gladiator Chain ; sim -7.9 DPS · guide Good
12757  Breastplate of Bloodthirst ; sim -9.7 DPS · new pick
13944  Tombstone Breastplate ; sim -14.1 DPS · dungeon pick · guide Option
18530  Ogre Forged Hauberk ; sim -15.9 DPS · new pick
226862  Breastplate of Heroism ; sim -18.7 DPS · new pick
11926  Deathdealer Breastplate ; sim -22.5 DPS · new pick
# Wrists
12936  Battleborn Armbraces ; sim best · dungeon pick · guide Great
280061  Spike Crested Bracers ; sim -7.7 DPS · new pick
13400  Vambraces of the Sadist ; sim -7.8 DPS · guide Good
18375  Bracers of the Eclipse ; sim -11.6 DPS · guide Option
270124  Warpwood Bracers ; sim -12.3 DPS · new pick
22204  Wristguards of Renown ; sim -12.9 DPS · new pick
18533  Gordok Bracers of Power ; sim -13.3 DPS · new pick
279256  Tranquil Wristguards ; sim -13.9 DPS · new pick
# Hands
226861  Gauntlets of Heroism ; sim best · guide Good
19049  Timbermaw Brawlers ; sim -0.2 DPS · guide Option
15063  Devilsaur Gauntlets ; sim -3.9 DPS · guide Good
13162  Reiver Claws ; sim -4.5 DPS · dungeon pick · new pick
14615  Bloodmail Gauntlets ; sim -4.5 DPS · new pick
13957  Gargoyle Slashers ; sim -5.8 DPS · new pick
18366  Gordok's Handguards ; sim -5.8 DPS · new pick
18722  Death Grips ; sim -6.9 DPS · new pick
# Waist
272403  Valiant's Waistguard ; sim best · guide Great
19044  Might of the Timbermaw ; sim -1.8 DPS · new pick
13959  Omokk's Girth Restrainer ; sim -3.4 DPS · guide Good
18393  Warpwood Binding ; sim -4.7 DPS · dungeon pick · new pick
22232  Marksman's Girdle ; sim -5.9 DPS · new pick
260184  Cliff Walker's Cinch ; sim -7.6 DPS · new pick
13252  Cloudrunner Girdle ; sim -7.6 DPS · new pick
252473  Prowler's Leather Waistguard ; sim -8.2 DPS · new pick
# Legs
22385  Titanic Leggings ; sim best · new pick
12963  Blademaster Leggings ; sim -26.3 DPS · dungeon pick · new pick
14554  Cloudkeeper Legplates ; sim -27.6 DPS · new pick
15065  Warbear Woolies ; sim -29.1 DPS · new pick
279265  Azerothium Legplates ; sim -31.6 DPS · new pick
226859  Legplates of Heroism ; sim -33.3 DPS · guide Option
15062  Devilsaur Leggings ; sim -33.9 DPS · guide Great
13498  Handcrafted Mastersmith Leggings ; sim -35.5 DPS · guide Good
# Feet
287033  Furbolg Berserker's Boots ; sim best · guide Great
226857  Battleboots of Heroism ; sim -0.9 DPS · guide Great
280078  Apprentice's Protective Treads ; sim -1.4 DPS · dungeon pick · new pick
13967  Windreaver Greaves ; sim -1.7 DPS · guide Good
12555  Battlechaser's Greaves ; sim -2.1 DPS · guide Good
12553  Swiftwalker Boots ; sim -2.3 DPS · new pick
14616  Bloodmail Boots ; sim -2.8 DPS · new pick
275618  Scalegut Treaders ; sim -3.2 DPS · new pick
# Neck
15411  Mark of Fordring ; sim best · guide Great
19491  Amulet of the Darkmoon ; sim -1.1 DPS · guide Great
22150  Beads of Ogre Might ; sim -7.8 DPS · guide Good
13089  Skibi's Pendant ; sim -7.8 DPS · new pick
22340  Pendant of Celerity ; sim -8.0 DPS · dungeon pick · new pick
12929  Emberfury Talisman ; sim -8.4 DPS · guide Option
18317  Tempest Talisman ; sim -8.4 DPS · new pick
277202  Artifact Seeker's Pendant ; sim -9.2 DPS · new pick
# Rings
272408  Cutthroat's Signet ; sim best · guide Good
260219  Engraved Band ; sim best · new pick
12548  Magni's Will ; sim best · guide Good
13098  Painweaver Band ; sim -0.1 DPS · dungeon pick · guide Good
22255  Magma Forged Band ; sim -2.0 DPS · dungeon pick · new pick
18500  Tarnished Elven Ring ; sim -2.4 DPS · new pick
284282  Queen Guard's Royal Seal ; sim -2.8 DPS · new pick
2246  Myrmidon's Signet ; sim -3.3 DPS · new pick
# Trinkets
22321  Heart of Wyrmthalak ; sim best · dungeon pick · guide BiS
19289  Darkmoon Card: Maelstrom ; sim best · guide BiS
13965  Blackhand's Breadth ; sim -0.7 DPS · guide BiS
11815  Hand of Justice ; sim -2.5 DPS · dungeon pick · guide Option
260205  Highborne Research Tablet ; sim -2.7 DPS · guide Option
280065  Behemoth Bones ; sim -9.8 DPS · new pick
18537  Counterattack Lodestone ; sim -11.1 DPS · new pick
280060  Lucky Shovelnose Tuft ; sim -13.0 DPS · new pick
280074  Scalding Flamehoof ; sim -14.6 DPS · new pick
272437  Adaptive Combat Assistant ; sim -16.0 DPS · guide Option
18370  Vigilance Charm ; sim -16.2 DPS · new pick
13209  Seal of the Dawn ; sim -23.3 DPS · guide Good
# One-handed (main hand)
Main Hand: 22384  Persuader ; sim best · guide BiS
Main Hand: 1728  Teebu's Blazing Longsword ; sim -8.9 DPS · new pick
Main Hand: 11684  Ironfoe ; sim -17.5 DPS · guide BiS
Main Hand: 6622  Sword of Zeal ; sim -30.2 DPS · guide Good
Main Hand: 279261  Greenhammer ; sim -32.0 DPS · new pick
Main Hand: 12940  Dal'Rend's Sacred Charge ; sim -34.0 DPS · dungeon pick · guide Great
Main Hand: 279259  Ironwood Blade ; sim -36.6 DPS · new pick
Main Hand: 13361  Skullforge Reaver ; sim -55.5 DPS · guide Good
# Off hand (one-handers that sim best in main hand are listed there)
Off Hand: 871  Flurry Axe ; sim best · guide Great
Off Hand: 15806  Mirah's Song ; sim -11.0 DPS · guide Good
Off Hand: 280012  Talon of Tor'Rel ; sim -11.7 DPS · dungeon pick · new pick
Off Hand: 12783  Heartseeker ; sim -15.0 DPS · new pick
Off Hand: 12939  Dal'Rend's Tribal Guardian ; sim -21.4 DPS · guide Good
# Ranged
2100  Precisely Calibrated Boomstick ; sim best · new pick
280083  Truesight Rifle ; sim -1.5 DPS · dungeon pick · new pick
287070  Skypierce Javelin ; sim -1.5 DPS · new pick
12651  Blackcrow ; sim -3.1 DPS · guide Great
12653  Riphook ; sim -3.3 DPS · new pick
10624  Stinging Bow ; sim -3.3 DPS · new pick
13039  Skull Splitting Crossbow ; sim -3.3 DPS · new pick
280020  Deep Jungle Rifle ; sim -3.7 DPS · guide Great
13173  Flightblade Throwing Axe ; sim -3.9 DPS · new pick
18323  Satyr's Bow ; sim -6.1 DPS · guide Great
]],
  },
  [5] = {
    name = "Arms pre-raid",
    spec = "Arms", stage = "prebis",
    source = "WoWSims sims (ecea465, pre-raid gear, Tauren)",
    version = 2,
    text = [[
# Head
12640  Lionheart Helm ; sim best · guide Pre-BiS
13404  Mask of the Unforgiven ; sim -21.4 DPS · dungeon pick · new pick
250599  Stalwart Helm ; sim -24.2 DPS · new pick
284086  Scarlet Executioner's Guise ; sim -24.2 DPS · new pick
20521  Fury Visor ; sim -25.8 DPS · guide Budget Pre-BiS
12587  Eye of Rend ; sim -29.4 DPS · new pick
22411  Helm of the Executioner ; sim -29.9 DPS · new pick
279253  Outlaw's Collar ; sim -34.8 DPS · new pick
# Shoulders
22241  Dark Warder's Pauldrons ; sim best · dungeon pick · guide Pre-BiS
14503  Death's Clutch ; sim -3.0 DPS · new pick
16729  Lightforge Spaulders ; sim -6.4 DPS · new pick
275737  Hermit's Pauldron ; sim -7.2 DPS · new pick
277117  Savage Gladiator Shoulders ; sim -7.4 DPS · new pick
20517  Razorsteel Shoulders ; sim -8.0 DPS · new pick
12927  Truestrike Shoulders ; sim -8.0 DPS · new pick
13374  Soulstealer Mantle ; sim -14.3 DPS · new pick
# Back
272414  Howler's Furs ; sim best · guide Pre-BiS
3475  Cloak of Flames ; sim -8.2 DPS · new pick
272411  Arcanoweave Cloak ; sim -8.2 DPS · new pick
272415  Stalwart Cloak ; sim -8.2 DPS · new pick
13340  Cape of the Black Baron ; sim -9.2 DPS · dungeon pick · new pick
11626  Blackveil Cape ; sim -12.1 DPS · new pick
22337  Shroud of Domination ; sim -12.9 DPS · new pick
18734  Pale Moon Cloak ; sim -13.1 DPS · new pick
# Chest
252484  Timbermaw Tunic ; sim best · guide Amazing (Pre-BiS)
11726  Savage Gladiator Chain ; sim -8.1 DPS · guide Good (Budget Pre-BiS)
252483  Dawn Armor ; sim -10.9 DPS · new pick
12757  Breastplate of Bloodthirst ; sim -12.7 DPS · new pick
13944  Tombstone Breastplate ; sim -12.8 DPS · dungeon pick · new pick
18530  Ogre Forged Hauberk ; sim -14.8 DPS · new pick
226862  Breastplate of Heroism ; sim -18.7 DPS · new pick
16721  Shadowcraft Tunic ; sim -25.6 DPS · new pick
# Wrists
13400  Vambraces of the Sadist ; sim best · dungeon pick · guide Pre-BiS
12936  Battleborn Armbraces ; sim -4.0 DPS · new pick
16735  Bracers of Valor ; sim -7.6 DPS · new pick
280010  Gargantuan Wristguards ; sim -7.7 DPS · new pick
280061  Spike Crested Bracers ; sim -7.8 DPS · new pick
13211  Slashclaw Bracers ; sim -9.2 DPS · new pick
12966  Blackmist Armguards ; sim -9.9 DPS · new pick
274599  Oathbound Bracers ; sim -10.0 DPS · new pick
# Hands
226861  Gauntlets of Heroism ; sim best · new pick
19049  Timbermaw Brawlers ; sim best · new pick
15063  Devilsaur Gauntlets ; sim -3.5 DPS · guide Pre-BiS
13162  Reiver Claws ; sim -4.7 DPS · dungeon pick · new pick
14615  Bloodmail Gauntlets ; sim -4.7 DPS · new pick
13957  Gargoyle Slashers ; sim -5.2 DPS · new pick
18722  Death Grips ; sim -7.1 DPS · new pick
21278  Stormshroud Gloves ; sim -11.0 DPS · new pick
# Waist
272403  Valiant's Waistguard ; sim best · guide Pre-BiS
19044  Might of the Timbermaw ; sim -0.8 DPS · new pick
13959  Omokk's Girth Restrainer ; sim -2.6 DPS · new pick
18393  Warpwood Binding ; sim -5.0 DPS · dungeon pick · new pick
13252  Cloudrunner Girdle ; sim -5.4 DPS · new pick
252473  Prowler's Leather Waistguard ; sim -6.2 DPS · new pick
22232  Marksman's Girdle ; sim -9.8 DPS · new pick
13077  Girdle of Uther ; sim -11.0 DPS · new pick
# Legs
22385  Titanic Leggings ; sim best · new pick
12963  Blademaster Leggings ; sim -27.3 DPS · dungeon pick · new pick
18736  Plaguehound Leggings ; sim -28.0 DPS · new pick
14554  Cloudkeeper Legplates ; sim -30.6 DPS · new pick
15065  Warbear Woolies ; sim -31.2 DPS · new pick
276746  Defias Enforcer's Legguards ; sim -33.5 DPS · new pick
279265  Azerothium Legplates ; sim -34.1 DPS · new pick
226859  Legplates of Heroism ; sim -35.5 DPS · new pick
15062  Devilsaur Leggings ; sim -35.6 DPS · guide Pre-BiS
# Feet
226857  Battleboots of Heroism ; sim best · guide Pre-BiS
13967  Windreaver Greaves ; sim -1.9 DPS · dungeon pick · new pick
14616  Bloodmail Boots ; sim -2.4 DPS · new pick
226871  Sabatons of Heroism ; sim -9.2 DPS · new pick
287033  Furbolg Berserker's Boots ; sim -9.7 DPS · new pick
16711  Shadowcraft Boots ; sim -11.1 DPS · new pick
280078  Apprentice's Protective Treads ; sim -11.9 DPS · new pick
13527  Lavawalker Greaves ; sim -12.4 DPS · new pick
# Neck
15411  Mark of Fordring ; sim best · guide Pre-BiS
19491  Amulet of the Darkmoon ; sim -0.7 DPS · new pick
12929  Emberfury Talisman ; sim -7.6 DPS · dungeon pick · new pick
18317  Tempest Talisman ; sim -7.6 DPS · new pick
22150  Beads of Ogre Might ; sim -9.4 DPS · new pick
22340  Pendant of Celerity ; sim -10.7 DPS · new pick
276740  Sentimental Locket ; sim -12.2 DPS · new pick
22403  Nacreous Shell Necklace ; sim -16.3 DPS · new pick
# Rings
272408  Cutthroat's Signet ; sim best · guide Pre-BiS
17713  Blackstone Ring ; sim best · dungeon pick · new pick
18500  Tarnished Elven Ring ; sim -0.3 DPS · dungeon pick · new pick
284102  Signet of the Soulless Rider ; sim -4.3 DPS · new pick
280015  Venomvessel Ring ; sim -5.8 DPS · new pick
18314  Ring of Demonic Guile ; sim -5.8 DPS · new pick
22339  Rune Band of Wizardry ; sim -5.8 DPS · new pick
272406  Channeler's Ring ; sim -5.8 DPS · new pick
# Trinkets
22321  Heart of Wyrmthalak ; sim best · dungeon pick · guide BiS
13965  Blackhand's Breadth ; sim best · guide Amazing (BiS Orcs & Ogres)
19289  Darkmoon Card: Maelstrom ; sim best · guide Amazing (BiS Aquatic)
11815  Hand of Justice ; sim best · dungeon pick · guide BiS
280065  Behemoth Bones ; sim -6.4 DPS · new pick
18537  Counterattack Lodestone ; sim -7.6 DPS · new pick
280060  Lucky Shovelnose Tuft ; sim -9.3 DPS · new pick
272437  Adaptive Combat Assistant ; sim -9.7 DPS · new pick
18370  Vigilance Charm ; sim -9.9 DPS · new pick
13213  Smolderweb's Eye ; sim -15.9 DPS · new pick
13382  Cannonball Runner ; sim -16.0 DPS · guide Situational AoE (Undead)
13209  Seal of the Dawn ; sim -17.7 DPS · guide Situational (BiS Undead)
# Two-handed
Two Hand: 647  Destiny ; sim best · guide Amazing (Pre-BiS)
Two Hand: 12592  Blackblade of Shahram ; sim -28.5 DPS · new pick
Two Hand: 13505  Runeblade of Baron Rivendare ; sim -47.3 DPS · added (not in the guide)
Two Hand: 12784  Arcanite Reaper ; sim -63.2 DPS · new pick
Two Hand: 279260  Forest Defender's Axe ; sim -72.7 DPS · new pick
Two Hand: 13163  Relentless Scythe ; sim -80.8 DPS · dungeon pick · new pick
Two Hand: 18520  Barbarous Blade ; sim -83.5 DPS · guide Budget Pre-BiS
Two Hand: 22314  Huntsman's Harpoon ; sim -91.0 DPS · new pick
# Ranged
2100  Precisely Calibrated Boomstick ; sim best · new pick
280083  Truesight Rifle ; sim -0.6 DPS · dungeon pick · new pick
287070  Skypierce Javelin ; sim -1.2 DPS · new pick
12653  Riphook ; sim -1.7 DPS · new pick
13139  Guttbuster ; sim -1.8 DPS · new pick
13173  Flightblade Throwing Axe ; sim -2.2 DPS · new pick
280020  Deep Jungle Rifle ; sim -3.5 DPS · new pick
16996  Gorewood Bow ; sim -5.6 DPS · new pick
12651  Blackcrow ; sim -5.7 DPS · new pick
18323  Satyr's Bow ; sim -6.5 DPS · guide Pre-BiS (Hit Option)
]],
  },
  [6] = {
    name = "Prot pre-raid",
    spec = "Prot", stage = "prebis",
    source = "WoWSims sims (ecea465, pre-raid gear, Tauren)",
    version = 2,
    text = [[
# Head
226860  Crown of Heroism ; sim best · wear 6 of the set · guide Good
226869  Faceguard of Heroism ; sim -3.8 EP · wear 6 of the set · +9 def · guide Good
16731  Helm of Valor ; sim -19.8 EP · dungeon pick · new pick
276071  The Black Helm ; sim -26.5 EP · +8 def · new pick
12620  Enchanted Thorium Helm ; sim -26.7 EP · +9 def · guide Option
22411  Helm of the Executioner ; sim -27.0 EP · guide Good
2245  Helm of Narv ; sim -28.2 EP · new pick
16727  Lightforge Helm ; sim -28.8 EP · new pick
11746  Golem Skull Helm ; sim -30.8 EP · +8 def · new pick
12640  Lionheart Helm ; sim -31.3 EP · new pick
13359  Crown of Tyranny ; sim -32.3 EP · new pick
287019  Defias Enforcer's Mask ; sim -37.5 EP · guide Option
# Shoulders
226858  Spaulders of Heroism ; sim best · wear 6 of the set · new pick
226867  Pauldrons of Heroism ; sim -1.1 EP · wear 6 of the set · +5 def · guide Good
12557  Ebonsteel Spaulders ; sim -15.5 EP · dungeon pick · guide Option
16733  Spaulders of Valor ; sim -17.6 EP · +4 def · new pick
287022  Spaulders of Containment ; sim -18.7 EP · guide Good
13166  Slamshot Shoulders ; sim -19.7 EP · new pick
18384  Bile-etched Spaulders ; sim -21.6 EP · +7 def · new pick
18493  Bulky Iron Spaulders ; sim -21.9 EP · +7 def · new pick
16729  Lightforge Spaulders ; sim -22.7 EP · new pick
14552  Stockade Pauldrons ; sim -23.5 EP · +10 def · new pick
250577  Sentinel's Pauldrons ; sim -28.1 EP · +10 def · guide Option
20517  Razorsteel Shoulders ; sim -30.4 EP · guide Option
# Back
272415  Stalwart Cloak ; sim best · guide Good
272414  Howler's Furs ; sim -2.8 EP · guide Good
13397  Stoneskin Gargoyle Cape ; sim -5.6 EP · dungeon pick · guide Option
18689  Phantasmal Cloak ; sim -7.5 EP · new pick
287044  Predator's Shroud ; sim -8.6 EP · new pick
279269  Fel Cape ; sim -8.8 EP · new pick
276737  Cloak of the Tidemistress ; sim -8.9 EP · guide Option
284100  Horseman's Unyielding Shroud ; sim -10.4 EP · new pick
11930  The Emperor's New Cape ; sim -12.0 EP · new pick
18511  Shifting Cloak ; sim -12.4 EP · guide Option
# Chest
226862  Breastplate of Heroism ; sim best · wear 6 of the set · guide Great
226872  Chestguard of Heroism ; sim -9.6 EP · wear 6 of the set · +9 def · guide Good
12895  Breastplate of the Chromatic Flight ; sim -19.4 EP · +6 def · guide Great
16730  Breastplate of Valor ; sim -30.2 EP · dungeon pick · new pick
15413  Ornate Adamantium Breastplate ; sim -31.5 EP · +10 def · guide Option
280073  Burnished Pridescales ; sim -32.2 EP · guide Option
18503  Kromcrush's Chestplate ; sim -34.2 EP · +10 def · new pick
12618  Enchanted Thorium Breastplate ; sim -35.1 EP · +9 def · new pick
286590  Silithid Queen's Husk ; sim -36.4 EP · new pick
13394  Skul's Cold Embrace ; sim -39.3 EP · +6 def · new pick
16726  Lightforge Breastplate ; sim -39.6 EP · new pick
11726  Savage Gladiator Chain ; sim -43.1 EP · guide Good
# Wrists
226863  Bracers of Heroism ; sim best · wear 6 of the set · new pick
226865  Wristguards of Heroism ; sim -1.8 EP · wear 6 of the set · +3 def · guide Great
18754  Fel Hardened Bracers ; sim -15.4 EP · +3 def · dungeon pick · new pick
13951  Vigorsteel Vambraces ; sim -15.4 EP · new pick
22205  Black Steel Bindings ; sim -16.1 EP · new pick
16735  Bracers of Valor ; sim -16.2 EP · +2 def · new pick
13400  Vambraces of the Sadist ; sim -16.9 EP · guide Option
18533  Gordok Bracers of Power ; sim -17.4 EP · new pick
284091  Scarlet Forgemaster's Bindings ; sim -18.9 EP · new pick
280010  Gargantuan Wristguards ; sim -19.2 EP · guide Option
280061  Spike Crested Bracers ; sim -20.9 EP · guide Option
12936  Battleborn Armbraces ; sim -26.3 EP · guide Good
# Hands
226861  Gauntlets of Heroism ; sim best · wear 6 of the set · guide Good
226870  Handguards of Heroism ; sim -4.7 EP · wear 6 of the set · +5 def · guide Good
279264  Heavy Thorium Gauntlets ; sim -10.5 EP · +12 def · new pick
13162  Reiver Claws ; sim -14.4 EP · dungeon pick · guide Good
12639  Stronghold Gauntlets ; sim -16.0 EP · guide Option
14525  Boneclenched Gauntlets ; sim -16.0 EP · +7 def · new pick
275622  Goregasher Grips ; sim -19.2 EP · new pick
16737  Gauntlets of Valor ; sim -20.3 EP · +4 def · new pick
275625  Clutchlord's Grips ; sim -20.5 EP · new pick
18383  Force Imbued Gauntlets ; sim -20.7 EP · +7 def · new pick
280086  Octofinger Gauntlets ; sim -24.8 EP · guide Option
14551  Edgemaster's Handguards ; sim -28.4 EP · guide Option
# Waist
13142  Brigam Girdle ; sim best · dungeon pick · guide Good
13502  Handcrafted Mastersmith Girdle ; sim -6.5 EP · guide Option
272403  Valiant's Waistguard ; sim -6.6 EP · guide Great
226864  Belt of Heroism ; sim -7.2 EP · wear 6 of the set · new pick
226866  Waistguard of Heroism ; sim -8.2 EP · wear 6 of the set · +7 def · guide Option
276742  Girdle of Extracted Answers ; sim -9.9 EP · guide Good
11703  Stonewall Girdle ; sim -14.1 EP · +4 def · new pick
16736  Belt of Valor ; sim -14.3 EP · +6 def · new pick
# Legs
279265  Azerothium Legplates ; sim best · guide Good
226868  Legguards of Heroism ; sim -2.5 EP · wear 6 of the set · +7 def · guide Option
14554  Cloudkeeper Legplates ; sim -4.2 EP · new pick
16732  Legplates of Valor ; sim -6.7 EP · dungeon pick · new pick
13498  Handcrafted Mastersmith Leggings ; sim -6.7 EP · guide Great
226859  Legplates of Heroism ; sim -12.8 EP · wear 6 of the set · new pick
280024  Legplates of Reinforced Crystal ; sim -15.5 EP · guide Option
12619  Enchanted Thorium Leggings ; sim -18.8 EP · +8 def · new pick
18380  Eldritch Reinforced Legplates ; sim -19.6 EP · new pick
18690  Wraithplate Leggings ; sim -20.8 EP · new pick
16728  Lightforge Legplates ; sim -24.0 EP · new pick
22328  Legplates of Vigilance ; sim -29.2 EP · +15 def · guide Option
# Feet
226871  Sabatons of Heroism ; sim best · wear 6 of the set · +3 def · guide Good
226857  Battleboots of Heroism ; sim -1.0 EP · wear 6 of the set · new pick
279263  Depleted Thorium Sabatons ; sim -21.4 EP · new pick
287033  Furbolg Berserker's Boots ; sim -23.2 EP · guide Good
13259  Ribsteel Footguards ; sim -24.2 EP · dungeon pick · guide Good
13070  Sapphiron's Scale Boots ; sim -26.9 EP · guide Good
16734  Boots of Valor ; sim -27.6 EP · +2 def · new pick
18521  Grimy Metal Boots ; sim -28.2 EP · guide Option
# Neck
275736  Horn of Ve'han ; sim best · +5 def · guide Option
19491  Amulet of the Darkmoon ; sim -1.4 EP · guide Great
22150  Beads of Ogre Might ; sim -1.5 EP · guide Good
277202  Artifact Seeker's Pendant ; sim -3.6 EP · new pick
19159  Woven Ivy Necklace ; sim -7.5 EP · new pick
12059  Conqueror's Medallion ; sim -7.5 EP · new pick
17044  Will of the Martyr ; sim -8.4 EP · guide Option
10711  Dragon's Blood Necklace ; sim -8.9 EP · new pick
11933  Imperial Jewel ; sim -9.4 EP · dungeon pick · new pick
18728  Anastari Heirloom ; sim -11.2 EP · new pick
15411  Mark of Fordring ; sim -12.1 EP · guide Good
13091  Medallion of Grand Marshal Morris ; sim -18.2 EP · +10 def · guide Option
# Rings
272408  Cutthroat's Signet ; sim best · guide Good
2246  Myrmidon's Signet ; sim best · guide Option
260216  Ouroboros Ring ; sim -2.8 EP · new pick
17713  Blackstone Ring ; sim -3.5 EP · dungeon pick · guide Good
18522  Band of the Ogre King ; sim -3.9 EP · dungeon pick · new pick
13373  Band of Flesh ; sim -3.9 EP · guide Option
280015  Venomvessel Ring ; sim -4.8 EP · guide Option
12544  Thrall's Resolve ; sim -5.7 EP · new pick
12548  Magni's Will ; sim -7.2 EP · guide Good
22331  Band of the Steadfast Hero ; sim -7.2 EP · +7 def · new pick
13098  Painweaver Band ; sim -7.7 EP · guide Option
# Trinkets
272437  Adaptive Combat Assistant ; sim best · guide BiS
18466  Royal Seal of Eldre'Thalas ; sim best · guide BiS
14557  The Lion Horn of Stormwind ; sim -10.1 EP · +8 def · guide Good
13965  Blackhand's Breadth ; sim -11.9 EP · guide Good
11815  Hand of Justice ; sim -12.5 EP · dungeon pick · guide Good
280074  Scalding Flamehoof ; sim -12.7 EP · dungeon pick · new pick
272440  Defender's Grip Stabilizer ; sim -13.0 EP · +13 def · guide Good
280065  Behemoth Bones ; sim -13.4 EP · guide Good
22321  Heart of Wyrmthalak ; sim -13.5 EP · guide Great
19287  Darkmoon Card: Heroism ; sim -14.9 EP · guide Great (Solo play)
19289  Darkmoon Card: Maelstrom ; sim -15.0 EP · guide Great
11810  Force of Will ; sim -18.4 EP · +4 def · guide Option
# One-handed
Main Hand: 279259  Ironwood Blade ; sim best · guide Good
Main Hand: 279261  Greenhammer ; sim best · new pick
Main Hand: 12590  Felstriker ; ranked 3rd by hand · sim -18.3 EP · guide Good
Main Hand: 11684  Ironfoe ; sim -4.5 EP · guide BiS
Main Hand: 22384  Persuader ; sim -6.1 EP · guide Good
Main Hand: 13006  Mass of McGowan ; sim -13.0 EP · new pick
Main Hand: 22404  Willey's Back Scratcher ; sim -14.2 EP · dungeon pick · new pick
Main Hand: 17705  Thrash Blade ; sim -19.0 EP · guide Option
Main Hand: 280022  Scaleguard Scimitar ; sim -19.2 EP · guide Option
Main Hand: 12940  Dal'Rend's Sacred Charge ; sim -22.5 EP · guide Option
Main Hand: 13952  Iceblade Hacker ; sim -23.4 EP · guide Good
Main Hand: 15806  Mirah's Song ; sim -32.9 EP · guide Option
# Shields
279262  Evergreen Shield ; sim best · guide Great
18696  Intricately Runed Shield ; sim -21.3 EP · dungeon pick · guide Good
18673  Avalanchion's Stony Hide ; sim -26.4 EP · guide Good
18499  Barrier Shield ; sim -29.1 EP · guide Option
18756  Dreadguard's Protector ; sim -29.3 EP · new pick
280063  Bloodfur Bulwark ; sim -30.4 EP · guide Option
18352  Petrified Bark Shield ; sim -30.7 EP · new pick
16998  Sacred Protector ; sim -30.8 EP · new pick
12602  Draconian Deflector ; sim -35.0 EP · +10 def · guide Option
1169  Blackskull Shield ; sim -40.9 EP · guide Offensive Great
# Ranged
18323  Satyr's Bow ; sim best · dungeon pick · guide Great
12651  Blackcrow ; sim best · guide Good
280020  Deep Jungle Rifle ; sim -0.4 EP · guide Good
284587  Ankle Slicers ; sim -2.5 EP · new pick
16996  Gorewood Bow ; sim -2.5 EP · guide Option
13380  Willey's Portable Howitzer ; sim -3.0 EP · new pick
18738  Carapace Spine Crossbow ; sim -3.1 EP · new pick
13023  Eaglehorn Long Bow ; sim -4.3 EP · new pick
274643  Gutcutter Hatchet ; sim -4.6 EP · new pick
280083  Truesight Rifle ; sim -6.2 EP · guide Option
22318  Malgen's Long Bow ; sim -6.4 EP · new pick
2100  Precisely Calibrated Boomstick ; sim -8.2 EP · guide Option
]],
  },
}
-- Each list is a choice between these seed lists (by index): list 1 is Prot,
-- list 2 Fury or Arms, each with a raid and a pre-raid order (`spec` and
-- `stage`; Core.SetSpec, SetStage).
ns.Seed.WARRIOR.choices = { { 1, 6 }, { 2, 3, 4, 5 } }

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
ns.Seed.EXCLUDE_VERSION = 3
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
  -- 2: Darkspear Islands battleground reputation (Theramore Expeditionary Force / Darkspear Raiders)
  [271956] = true, [272106] = true,   -- Theramore / Darkspear Epaulets
  [271940] = true, [272095] = true,   -- Theramore / Raider Gauntlets
  -- 3: sold by the Warsong Gulch quartermasters
  [19587] = true, [19589] = true, [19590] = true,   -- Forest Stalker's Bracers
}

-- Where each guide item comes from (the guides' Source column), grouped into a
-- category. Used for items no dungeon boss in ForeverDungeonJournal drops:
-- the Dungeons tab groups those by category, and tooltips show the source.
--   Crafted, World drop, Quest, Reputation, PvP, Vendor, Dungeon trash, Boss
local C, W, Q, R, P, V, T, B = "Crafted", "World drop", "Quest", "Reputation", "PvP", "Vendor", "Dungeon trash", "Boss"
ns.Seed.SOURCES = {
  -- Fury and shared
  [276786] = { Q, "Secret quest in Barrow Deeps (Sonya's Darkened Glaive, then Umbrinoth)" },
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
  [3475] = { W, "World Drop" },
  [12592] = { B, "General Drakkisath" },
  [12653] = { B, "Shadow Hunter Vosh'gajin" },
  [12757] = { Q, "Breastplate of Bloodthirst" },
  [12784] = { C, "Blacksmithing" },
  [12963] = { B, "The Beast" },
  [12966] = { B, "The Beast" },
  [13077] = { W, "World Drop" },
  [13139] = { W, "World Drop" },
  [13163] = { B, "Overlord Wyrmthalak" },
  [13173] = { B, "War Master Voone" },
  [13211] = { B, "Halycon" },
  [13213] = { B, "Mother Smolderweb" },
  [13252] = { B, "Quartermaster Zigris" },
  [13374] = { B, "Ramstein the Gorger" },
  [13404] = { B, "The Unforgiven" },
  [13527] = { B, "Maleki the Pallid" },
  [13957] = { B, "Kirtonos the Herald" },
  [14615] = { B, "Instructor Malicia" },
  [14616] = { B, "Instructor Malicia" },
  [15065] = { C, "Leatherworking" },
  [16711] = { B, "Rattlegore" },
  [16721] = { B, "General Drakkisath" },
  [16729] = { B, "The Beast" },
  [16735] = { T, "Blackrock Spire (Trash)" },
  [18314] = { B, "Alzzin the Wildshaper" },
  [18317] = { B, "Hydrospawn" },
  [18370] = { B, "Immol'thar" },
  [18393] = { B, "Tendris Warpwood" },
  [18500] = { B, "Tribute" },
  [18530] = { B, "Tribute" },
  [18537] = { B, "Tribute" },
  [18680] = { B, "Instructor Malicia" },
  [18722] = { B, "Magistrate Barthilas" },
  [18734] = { B, "Maleki the Pallid" },
  [18736] = { T, "Stratholme (Trash)" },
  [21278] = { C, "Leatherworking" },
  [22232] = { B, "Urok Doomhowl" },
  [22314] = { B, "Isalien" },
  [22339] = { B, "Lord Valthalak" },
  [22385] = { C, "Blacksmithing" },
  [22403] = { B, "Cannon Master Willey" },
  [250599] = { C, "Blacksmithing" },
  [252473] = { C, "Leatherworking" },
  [272406] = { V, "Pix Xizzix" },
  [272411] = { V, "Pix Xizzix" },
  [274599] = { B, "Zul'Alai" },
  [275737] = { Q, "Work Well Done" },
  [275972] = { R, "The Watchers" },
  [275976] = { R, "The Watchers" },
  [276740] = { B, "Katerina the Cleaner" },
  [276746] = { B, "Blazeroar" },
  [277117] = { B, "Grizzle" },
  [278211] = { B, "Bandalar, Summit Guardian" },
  [278319] = { B, "Elder Minderel" },
  [278424] = { B, "Old Gloomlurker" },
  [278427] = { B, "Valdrus Blackthorne" },
  [278444] = { B, "Nythus the Dreambound" },
  [278452] = { B, "Nythus the Dreambound" },
  [278499] = { B, "Sylvestris Dusksong" },
  [278502] = { B, "Tracker Stillwind" },
  [278539] = { B, "Vaelorian" },
  [278614] = { B, "Amethrax" },
  [278660] = { B, "Khalith the Dreadspinner" },
  [278678] = { B, "Umbrinoth" },
  [278685] = { B, "Umbrinoth" },
  [278915] = { B, "Umbrinoth" },
  [278935] = { B, "Khalith the Dreadspinner" },
  [278939] = { B, "Khalith the Dreadspinner" },
  [278945] = { T, "The Barrow Deeps (Del'lynar's Effects)" },
  [278946] = { B, "Umbrinoth" },
  [278948] = { B, "Umbrinoth" },
  [278965] = { B, "Darlissa" },
  [278977] = { T, "The Barrow Deeps (Cache of the Warden)" },
  [278980] = { T, "The Barrow Deeps (Cache of the Warden)" },
  [279260] = { C, "Blacksmithing" },
  [279497] = { B, "Elder Tangleclaw" },
  [279498] = { B, "Darlissa" },
  [280078] = { B, "Gortek the Apprentice" },
  [280209] = { B, "Valdrus Blackthorne" },
  [280212] = { B, "Valdrus Blackthorne" },
  [280899] = { B, "Ravus" },
  [280901] = { T, "The Barrow Deeps (Cache of the Warden)" },
  [284102] = { B, "Death Knight Soulbearer" },
  [287070] = { W, "World Drop" },
  -- bislists Arms end
  -- bislists Fury begin
  [1728] = { W, "World Drop" },
  [10624] = { T, "The Temple of Atal'Hakkar (Trash)" },
  [11926] = { B, "Chest of The Seven" },
  [12553] = { B, "Princess Moira Bronzebeard " },
  [12783] = { C, "Blacksmithing" },
  [13039] = { W, "World Drop" },
  [13089] = { W, "World Drop" },
  [17068] = { B, "Onyxia" },
  [18202] = { B, "Bandalar, Summit Guardian" },
  [18320] = { B, "Pusillin" },
  [18366] = { Q, "Unfinished Gordok Business" },
  [18374] = { B, "Magister Kalendris" },
  [18496] = { B, "Guard Mol'dar" },
  [18509] = { C, "Leatherworking" },
  [18533] = { B, "Tribute" },
  [18758] = { B, "Death Knight Darkreaver" },
  [19044] = { C, "Leatherworking" },
  [19058] = { C, "Leatherworking" },
  [22204] = { B, "Emperor Dagran Thaurissan" },
  [22255] = { B, "Dark Coffer" },
  [22340] = { B, "Lord Valthalak" },
  [226858] = { V, "Mokvar" },
  [260184] = { Q, "Blackmaw Counter-Offensive" },
  [260219] = { Q, "Blackmaw Reclamation" },
  [270124] = { Q, "Lethtendris's Web" },
  [273947] = { C, "Blacksmithing" },
  [275618] = { C, "Leatherworking" },
  [276741] = { B, "The Questioner" },
  [277202] = { Q, "Greater Friend of the Library" },
  [278218] = { B, "Vaelorian" },
  [278224] = { B, "Tracker Stillwind" },
  [278227] = { B, "Old Gloomlurker" },
  [278237] = { B, "Ancient of Decay" },
  [278259] = { B, "Vaelorian" },
  [278294] = { B, "Sylvestris Dusksong" },
  [278304] = { B, "Anara Chillwind" },
  [278390] = { B, "Tracker Stillwind" },
  [278394] = { B, "Nythus the Dreambound" },
  [278416] = { B, "Old Gloomlurker" },
  [278447] = { T, "Hyjal Summit (Council of Thorns)" },
  [278464] = { B, "Nythus the Dreambound" },
  [278555] = { B, "Chillhowl" },
  [278968] = { B, "Darlissa" },
  [278975] = { T, "The Barrow Deeps (Del'lynar's Effects)" },
  [278989] = { B, "Umbrinoth" },
  [279253] = { C, "Leatherworking" },
  [279256] = { C, "Leatherworking" },
  [279259] = { C, "Blacksmithing" },
  [279261] = { C, "Blacksmithing" },
  [279269] = { C, "Tailoring" },
  [279503] = { T, "The Barrow Deeps (Cache of the Warden)" },
  [280060] = { B, "Bonesnout the Unbroken" },
  [284086] = { B, "Scarlet Executioner" },
  [284282] = { B, "Varo'then's Ghost" },
  -- bislists Fury end
  -- bislists Prot begin
  [2245] = { W, "World Drop" },
  [10711] = { Q, "Into The Scarlet Monastery" },
  [11703] = { B, "Grizzle" },
  [11746] = { B, "Magmus" },
  [11930] = { B, "Emperor Dagran Thaurissan" },
  [11933] = { B, "Emperor Dagran Thaurissan" },
  [12059] = { Q, "Operation: Death to Angerforge" },
  [12103] = { B, "Balnazzar" },
  [12544] = { Q, "The Princess Saved?" },
  [12618] = { C, "Blacksmithing" },
  [12619] = { C, "Blacksmithing" },
  [13006] = { W, "World Drop" },
  [13023] = { W, "World Drop" },
  [13166] = { B, "Highlord Omokk" },
  [13359] = { B, "Balnazzar" },
  [13380] = { B, "Cannon Master Willey" },
  [13394] = { B, "Skul" },
  [13951] = { B, "Darkmaster Gandling" },
  [14525] = { B, "Ras Frostwhisper" },
  [14552] = { W, "World Drop" },
  [14554] = { W, "World Drop" },
  [16726] = { B, "General Drakkisath" },
  [16727] = { B, "Darkmaster Gandling" },
  [16728] = { B, "Baron Rivendare" },
  [16730] = { B, "General Drakkisath" },
  [16731] = { B, "Darkmaster Gandling" },
  [16732] = { B, "Baron Rivendare" },
  [16733] = { B, "Warchief Rend Blackhand" },
  [16734] = { B, "Kirtonos the Herald" },
  [16736] = { T, "Blackrock Spire (Trash)" },
  [16737] = { B, "Ramstein the Gorger" },
  [16998] = { Q, "The Scarlet Oracle, Demetria" },
  [17075] = { B, "Onyxia" },
  [18348] = { Q, "The Forging of Quel'Serrar" },
  [18352] = { B, "Tendris Warpwood" },
  [18380] = { B, "Prince Tortheldrin" },
  [18383] = { B, "Illyanna Ravenoak" },
  [18384] = { B, "Immol'thar" },
  [18493] = { B, "Guard Mol'dar" },
  [18503] = { B, "Captain Kromcrush" },
  [18522] = { B, "King Gordok" },
  [18689] = { B, "Jandice Barov" },
  [18690] = { B, "Jandice Barov" },
  [18728] = { B, "Baroness Anastari" },
  [18738] = { B, "Nerub'enkan" },
  [18754] = { B, "Lord Hel'nurath" },
  [18756] = { B, "Lord Hel'nurath" },
  [19159] = { Q, "WANTED: Vile Priestess Hexx and Her Minions" },
  [19287] = { Q, "Darkmoon Warlords Deck" },
  [22205] = { B, "Dark Coffer" },
  [22318] = { B, "Theldren" },
  [22331] = { B, "Kormok" },
  [22404] = { B, "Cannon Master Willey" },
  [226863] = { V, "Mokvar" },
  [226864] = { V, "Mokvar" },
  [260216] = { Q, "Blackmaw Reclamation" },
  [273944] = { C, "Blacksmithing" },
  [273945] = { C, "Blacksmithing" },
  [273946] = { C, "Blacksmithing" },
  [273948] = { C, "Blacksmithing" },
  [273949] = { C, "Blacksmithing" },
  [273950] = { C, "Blacksmithing" },
  [273951] = { C, "Blacksmithing" },
  [274643] = { B, "Nekrum Gutchewer" },
  [275000] = { B, "Twilight Commander Zarmok" },
  [275622] = { C, "Blacksmithing" },
  [275625] = { C, "Blacksmithing" },
  [275984] = { R, "The Watchers" },
  [276071] = { B, "Marduk Blackpool" },
  [278208] = { B, "Bandalar, Summit Guardian" },
  [278216] = { B, "Ancient of Decay" },
  [278220] = { B, "Sylvestris Dusksong" },
  [278240] = { B, "Ancient of Decay" },
  [278269] = { B, "Vaelorian" },
  [278277] = { B, "Sylvestris Dusksong" },
  [278315] = { B, "Elder Minderel" },
  [278323] = { B, "Elder Minderel" },
  [278432] = { B, "Gharalis the Abyssal" },
  [278439] = { B, "Gharalis the Abyssal" },
  [278445] = { B, "Kathris" },
  [278446] = { T, "Hyjal Summit (Council of Thorns)" },
  [278500] = { B, "Anara Chillwind" },
  [278506] = { T, "Hyjal Summit (Council of Thorns)" },
  [278507] = { B, "Nythus the Dreambound" },
  [278513] = { B, "Bandalar, Summit Guardian" },
  [278540] = { B, "Anara Chillwind" },
  [278550] = { B, "Onyxia" },
  [278613] = { B, "Umbrinoth" },
  [278658] = { B, "Amethrax" },
  [278920] = { B, "Amethrax" },
  [278921] = { B, "Amethrax" },
  [278926] = { B, "Umbrinoth" },
  [278944] = { T, "The Barrow Deeps (Cache of the Warden)" },
  [278979] = { T, "The Barrow Deeps (Cache of the Warden)" },
  [278992] = { T, "The Barrow Deeps (Trash)" },
  [279262] = { C, "Blacksmithing" },
  [279263] = { C, "Blacksmithing" },
  [279264] = { C, "Blacksmithing" },
  [279265] = { C, "Blacksmithing" },
  [279493] = { B, "Chillhowl" },
  [279518] = { T, "Hyjal Summit (Trash)" },
  [280074] = { B, "Varrox Bleakhoof" },
  [280207] = { B, "Valdrus Blackthorne" },
  [280211] = { B, "Valdrus Blackthorne" },
  [280573] = { B, "Umbrinoth" },
  [280905] = { B, "Ravus" },
  [280906] = { B, "Tracker Stillwind" },
  [280907] = { T, "The Barrow Deeps (Cache of the Warden)" },
  [280908] = { B, "Valdrus Blackthorne" },
  [280909] = { B, "Kathris" },
  [280910] = { B, "Onyxia" },
  [284091] = { B, "Foreman Jerris" },
  [284100] = { B, "Baron Bloodbane" },
  [284587] = { W, "World Drop" },
  [286590] = { B, "Zora" },
  [287044] = { T, "The Shaper's Terrace (Multiple NPCs)" },
  -- bislists Prot end
}
