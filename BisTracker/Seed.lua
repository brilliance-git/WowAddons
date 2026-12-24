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
    source = "WoWSims sims (66440f2, prebis+bis gear, Tauren, 440 defense set)",
    version = 4,
    text = [[
# Head
280910  Greathelm of Glory ; 440 set · sim best · +11 def · new pick
278315  Helm of the Unbreakable ; sim -3.8 EP · +8 def · new pick
280904  Helm of Glory ; sim -10.9 EP · set +9.7 · new pick
278432  Helm of the Empty Vessel ; sim -17.1 EP · new pick
278258  Greathelm of the Colossus ; sim -17.4 EP · new pick
226869  Faceguard of Heroism ; sim -26.5 EP · +9 def · guide Great
226860  Crown of Heroism ; sim -26.9 EP · guide Great
278960  Crown of the Blackmaw ; sim -31.1 EP · new pick
22411  Helm of the Executioner ; sim -31.8 EP · dungeon pick · guide Great
12620  Enchanted Thorium Helm ; sim -42.1 EP · +9 def · guide Good
12640  Lionheart Helm ; sim -44.7 EP · guide BiS
287019  Defias Enforcer's Mask ; sim -66.0 EP · guide Option
# Shoulders
278297  Thundercrest Pauldrons ; 440 set · sim -7.8 EP · +8 def · new pick
280903  Shoulders of Glory ; sim best · set +9.7 · new pick
278613  Pit Lord Pauldrons ; sim -8.6 EP · +8 def · new pick
280909  Pauldrons of Glory ; sim -10.5 EP · +8 def · new pick
273946  Shoulders of Glory ; sim -12.5 EP · set +9.7 · new pick
273950  Pauldrons of Glory ; sim -26.1 EP · +7 def · new pick
278394  Drake Root Pauldrons ; sim -28.4 EP · new pick
226867  Pauldrons of Heroism ; sim -39.7 EP · +5 def · guide BiS
12557  Ebonsteel Spaulders ; sim -44.8 EP · dungeon pick · guide Great
20517  Razorsteel Shoulders ; sim -61.5 EP · guide Great
287022  Spaulders of Containment ; sim -61.6 EP · guide Offensive BiS
250577  Sentinel's Pauldrons ; sim -64.2 EP · +10 def · guide Option
# Back
278446  Cloak of the Verdant Conclave ; 440 set · sim best · +7 def · new pick
278550  Regent's Veil ; sim -4.2 EP · +4 def · new pick
278412  Cloak of the Unerring ; sim -7.3 EP · new pick
278962  Omenfur Pelt ; sim -11.4 EP · new pick
272415  Stalwart Cloak ; sim -15.2 EP · guide BiS
13397  Stoneskin Gargoyle Cape ; sim -15.5 EP · dungeon pick · guide Good
278215  Drape of the Black Thorn ; sim -15.5 EP · new pick
18204  Eskhandar's Pelt ; sim -15.8 EP · new pick
278514  Shroud of Bygone Thrones ; sim -17.1 EP · new pick
276737  Cloak of the Tidemistress ; sim -19.2 EP · guide Option
272414  Howler's Furs ; sim -22.4 EP · guide Offensive BiS
18511  Shifting Cloak ; sim -23.2 EP · guide Great
# Chest
278979  Warden's Resolve ; 440 set · sim -13.6 EP · +10 def · new pick
280902  Breastplate of Glory ; sim best · set +9.7 · new pick
280908  Chestguard of Glory ; sim -20.6 EP · +10 def · new pick
278500  Convergence Plate ; sim -26.8 EP · new pick
279486  Dynastic Breastplate ; sim -35.9 EP · new pick
226862  Breastplate of Heroism ; sim -38.7 EP · guide Offensive BiS
12895  Breastplate of the Chromatic Flight ; sim -41.7 EP · +6 def · guide BiS
226872  Chestguard of Heroism ; sim -42.0 EP · +9 def · guide Great
15413  Ornate Adamantium Breastplate ; sim -55.3 EP · +10 def · guide Option
16730  Breastplate of Valor ; sim -58.3 EP · dungeon pick · new pick
280073  Burnished Pridescales ; sim -66.9 EP · guide Good
11726  Savage Gladiator Chain ; sim -78.7 EP · guide Great
# Wrists
278685  Armplates of Dominion ; 440 set · sim best · new pick
278322  Bearclaw Bracers ; sim -12.1 EP · new pick
278445  Vambraces of Bound Spirit ; sim -12.8 EP · +4 def · new pick
280211  Bracers of Borrowed Power ; sim -13.9 EP · new pick
278507  Dream Prison Shackles ; sim -15.4 EP · +5 def · new pick
278549  Bracers of Royal Authority ; sim -17.2 EP · new pick
226865  Wristguards of Heroism ; sim -20.9 EP · +3 def · guide BiS
13951  Vigorsteel Vambraces ; sim -22.9 EP · dungeon pick · new pick
280010  Gargantuan Wristguards ; sim -27.5 EP · guide Great
280061  Spike Crested Bracers ; sim -28.7 EP · guide Option
13400  Vambraces of the Sadist ; sim -30.7 EP · guide Good
12936  Battleborn Armbraces ; sim -41.0 EP · guide Offensive BiS
# Hands
280905  Handguards of Glory ; 440 set · sim -17.9 EP · +10 def · new pick
280899  Gauntlets of Glory ; sim best · set +9.7 · new pick
273945  Gauntlets of Glory ; sim -12.0 EP · set +9.7 · new pick
279493  Chillhowl's Dominion ; sim -15.5 EP · +6 def · new pick
12639  Stronghold Gauntlets ; sim -39.3 EP · guide Option
226870  Handguards of Heroism ; sim -39.7 EP · +5 def · guide BiS
226861  Gauntlets of Heroism ; sim -41.9 EP · guide Offensive BiS
14525  Boneclenched Gauntlets ; sim -43.1 EP · +7 def · dungeon pick · new pick
13162  Reiver Claws ; sim -44.1 EP · guide Great
280086  Octofinger Gauntlets ; sim -51.6 EP · guide Good
14551  Edgemaster's Handguards ; sim -76.8 EP · guide Offensive BiS
867  Gloves of Holy Might ; sim -90.9 EP · guide BiS vs Undead
# Waist
278926  Fallen World Girdle ; 440 set · sim best · +9 def · new pick
278303  Shattering Star Girdle ; sim -6.1 EP · new pick
278513  Belt of Fallen Kingdoms ; sim -13.6 EP · +7 def · new pick
278240  Rootbound Girdle ; sim -19.1 EP · +6 def · new pick
278944  Waistguard of the Inexorable ; sim -19.8 EP · new pick
272403  Valiant's Waistguard ; sim -20.6 EP · guide BiS
279517  Frost Giant Belt ; sim -20.7 EP · new pick
13502  Handcrafted Mastersmith Girdle ; sim -20.8 EP · dungeon pick · guide Option
226866  Waistguard of Heroism ; sim -21.2 EP · +7 def · guide Good
13142  Brigam Girdle ; sim -22.3 EP · guide Great
278424  Girdle of the Drowned ; sim -22.4 EP · new pick
276742  Girdle of Extracted Answers ; sim -30.6 EP · guide Offensive BiS
# Legs
278920  Talusguard Legplates ; 440 set · sim -13.5 EP · +9 def · new pick
280901  Legplates of Glory ; sim best · set +9.7 · new pick
278486  Mortal King Legguards ; sim -1.8 EP · new pick
273944  Legplates of Glory ; sim -17.2 EP · set +9.7 · new pick
279265  Azerothium Legplates ; sim -22.3 EP · new pick
280907  Legguards of Glory ; sim -24.3 EP · +12 def · new pick
226868  Legguards of Heroism ; sim -26.7 EP · +7 def · guide Good
14554  Cloudkeeper Legplates ; sim -30.3 EP · new pick
16732  Legplates of Valor ; sim -36.2 EP · dungeon pick · new pick
280024  Legplates of Reinforced Crystal ; sim -44.4 EP · guide Good
13498  Handcrafted Mastersmith Leggings ; sim -47.0 EP · guide BiS
22328  Legplates of Vigilance ; sim -48.2 EP · +15 def · guide Option
# Feet
280906  Sabatons of Glory ; 440 set · sim best · +10 def · new pick
280900  Greaves of Glory ; sim -0.0 EP · set +9.7 · new pick
278961  Earthshaker Sabatons ; sim -3.0 EP · new pick
273947  Greaves of Glory ; sim -12.6 EP · set +9.7 · new pick
273951  Sabatons of Glory ; sim -13.1 EP · +8 def · new pick
226871  Sabatons of Heroism ; sim -14.7 EP · +3 def · guide Great
278439  Monolith Sabatons ; sim -17.2 EP · +10 def · new pick
226857  Battleboots of Heroism ; sim -18.0 EP · new pick
13259  Ribsteel Footguards ; sim -25.6 EP · dungeon pick · guide Good
18521  Grimy Metal Boots ; sim -32.9 EP · guide Option
13070  Sapphiron's Scale Boots ; sim -33.0 EP · guide Good
287033  Furbolg Berserker's Boots ; sim -40.7 EP · guide BiS
# Neck
278323  Great Bear's Mark ; 440 set · sim -3.6 EP · +5 def · new pick
278475  Gorget of Remorse ; sim best · new pick
279498  Locket of Forbidden Love ; sim -4.6 EP · new pick
278980  Hunter's Trophy ; sim -16.0 EP · new pick
278538  Oath of Elune ; sim -17.1 EP · +5 def · new pick
19491  Amulet of the Darkmoon ; sim -18.9 EP · guide BiS
275736  Horn of Ve'han ; sim -23.2 EP · +5 def · guide Great
22150  Beads of Ogre Might ; sim -23.8 EP · guide Great
17044  Will of the Martyr ; sim -27.6 EP · guide Good
18728  Anastari Heirloom ; sim -29.4 EP · dungeon pick · new pick
15411  Mark of Fordring ; sim -35.2 EP · guide Great
13091  Medallion of Grand Marshal Morris ; sim -36.8 EP · +10 def · guide Option
# Rings
278269  Basaltus' Seal ; 440 set · sim best · +6 def · new pick
275984  Warden's Signet of Vigilance ; 440 set · sim -4.4 EP · +8 def · new pick
278506  Ring of Root and Star ; sim -4.7 EP · +4 def · new pick
278945  The Uncertain Circle ; sim -5.7 EP · new pick
2246  Myrmidon's Signet ; sim -15.9 EP · guide Good
13373  Band of Flesh ; sim -17.8 EP · dungeon pick · guide Option
272408  Cutthroat's Signet ; sim -20.6 EP · guide Great
275000  Zarmok's Plated Signet ; sim -22.3 EP · dungeon pick · new pick
280015  Venomvessel Ring ; sim -23.4 EP · guide Option
17713  Blackstone Ring ; sim -26.8 EP · guide Great
12548  Magni's Will ; sim -27.8 EP · guide Great
13098  Painweaver Band ; sim -28.1 EP · guide Great
# Trinkets
278208  Seed of Eternity ; 440 set · sim -9.9 EP · +10 def · new pick
14557  The Lion Horn of Stormwind ; 440 set · sim -10.8 EP · +8 def · guide Good
18466  Royal Seal of Eldre'Thalas ; sim best · guide Great
272437  Adaptive Combat Assistant ; sim -16.0 EP · guide BiS
13965  Blackhand's Breadth ; sim -16.1 EP · guide Good
280074  Scalding Flamehoof ; sim -16.7 EP · dungeon pick · new pick
11815  Hand of Justice ; sim -17.5 EP · dungeon pick · guide Good
22321  Heart of Wyrmthalak ; sim -19.4 EP · guide Great
19289  Darkmoon Card: Maelstrom ; sim -19.4 EP · guide Great
280065  Behemoth Bones ; sim -21.4 EP · guide Good
272440  Defender's Grip Stabilizer ; sim -21.9 EP · +13 def · guide Good
11810  Force of Will ; sim -23.5 EP · +4 def · guide Option
# One-handed
Main Hand: 278220  Stormwraith's Talon ; 440 set · sim best · new pick
Main Hand: 11684  Ironfoe ; sim -14.4 EP · guide BiS
Main Hand: 12590  Felstriker ; ranked 3rd by hand · sim -35.5 EP · guide Great
Main Hand: 18683  Hammer of the Vesper ; sim -25.7 EP · dungeon pick · new pick
Main Hand: 22384  Persuader ; sim -25.9 EP · guide Great
Main Hand: 2244  Krol Blade ; sim -29.6 EP · guide Good
Main Hand: 280029  Cinderedge Crescent ; sim -30.6 EP · guide Option
Main Hand: 280022  Scaleguard Scimitar ; sim -31.1 EP · guide Great
Main Hand: 17705  Thrash Blade ; sim -34.3 EP · guide Good
Main Hand: 12940  Dal'Rend's Sacred Charge ; sim -37.5 EP · guide Great
Main Hand: 13952  Iceblade Hacker ; sim -41.4 EP · guide Great
Main Hand: 280012  Talon of Tor'Rel ; sim -45.3 EP · guide Good
Main Hand: 15806  Mirah's Song ; sim -49.6 EP · guide Great
# Shields
278216  Bulwark of Lost Seasons ; 440 set · sim best · +8 def · new pick
278658  Crystalline Rampart ; sim -13.9 EP · new pick
279262  Evergreen Shield ; sim -22.7 EP · new pick
278992  Barrow Bastion ; sim -25.1 EP · +6 def · new pick
18696  Intricately Runed Shield ; sim -53.8 EP · dungeon pick · guide Great
18673  Avalanchion's Stony Hide ; sim -58.6 EP · guide Great
280063  Bloodfur Bulwark ; sim -64.0 EP · guide Great
16998  Sacred Protector ; sim -64.3 EP · new pick
1168  Skullflame Shield ; sim -64.8 EP · new pick
18499  Barrier Shield ; sim -64.8 EP · guide Good
12602  Draconian Deflector ; sim -66.1 EP · +10 def · guide Option
1169  Blackskull Shield ; sim -88.7 EP · guide Offensive BiS
# Ranged
278540  Starlight Throwing Knives ; 440 set · sim -5.0 EP · +4 def · new pick
278260  Wraithfang Knives ; sim best · new pick
278666  Crystalstring Hornbow ; sim -0.1 EP · new pick
280020  Deep Jungle Rifle ; sim -3.6 EP · dungeon pick · guide Great
19562  Outrunner's Bow ; sim -5.7 EP · new pick
18738  Carapace Spine Crossbow ; sim -6.4 EP · new pick
16996  Gorewood Bow ; sim -6.4 EP · guide Good
284587  Ankle Slicers ; sim -6.4 EP · new pick
12651  Blackcrow ; sim -10.0 EP · guide Good
280083  Truesight Rifle ; sim -10.4 EP · guide Good
18323  Satyr's Bow ; sim -11.1 EP · guide BiS
2100  Precisely Calibrated Boomstick ; sim -13.3 EP · guide Option
]],
  },
  {
    name = "Fury",
    source = "WoWSims sims (66440f2, prebis+bis gear, Tauren)",
    version = 3,
    text = [[
# Head
278488  Thaloruun, Crown of the Wild King ; sim best · new pick
12640  Lionheart Helm ; sim -6.4 DPS · guide BiS
280904  Helm of Glory ; sim -12.5 DPS · set +5.7 · new pick
278237  Mask of Festering Madness ; sim -23.0 DPS · new pick
20521  Fury Visor ; sim -23.5 DPS · guide Good
278258  Greathelm of the Colossus ; sim -24.7 DPS · new pick
12587  Eye of Rend ; sim -25.1 DPS · dungeon pick · guide Great
226860  Crown of Heroism ; sim -25.7 DPS · set +7.2 · new pick
279253  Outlaw's Collar ; sim -25.7 DPS · new pick
278302  Crown of the Crescent Hunt ; sim -27.1 DPS · new pick
284086  Scarlet Executioner's Guise ; sim -29.7 DPS · new pick
11735  Ragefury Eyepatch ; sim -30.4 DPS · guide Good
# Shoulders
278915  Pauldrons of Shattered Summits ; sim best · new pick
280903  Shoulders of Glory ; sim -3.7 DPS · set +5.7 · new pick
273946  Shoulders of Glory ; sim -6.9 DPS · set +5.7 · new pick
278297  Thundercrest Pauldrons ; sim -11.0 DPS · new pick
278968  Mantle of Desire ; sim -15.7 DPS · new pick
278660  Twin Fang Mantle ; sim -17.0 DPS · new pick
278613  Pit Lord Pauldrons ; sim -17.5 DPS · new pick
226858  Spaulders of Heroism ; sim -19.9 DPS · set +7.2 · new pick
22241  Dark Warder's Pauldrons ; sim -24.8 DPS · dungeon pick · guide BiS
14503  Death's Clutch ; sim -25.0 DPS · guide Good
12927  Truestrike Shoulders ; sim -27.8 DPS · guide Great
20517  Razorsteel Shoulders ; sim -30.7 DPS · guide Option
# Back
18204  Eskhandar's Pelt ; sim best · set +5.2 · new pick
278412  Cloak of the Unerring ; sim -6.0 DPS · new pick
278962  Omenfur Pelt ; sim -8.7 DPS · new pick
278215  Drape of the Black Thorn ; sim -9.6 DPS · new pick
272414  Howler's Furs ; sim -12.5 DPS · guide BiS
278259  Phantom Commander Cloak ; sim -13.1 DPS · new pick
278917  Drape of the Black March ; sim -14.1 DPS · new pick
278446  Cloak of the Verdant Conclave ; sim -14.5 DPS · new pick
13340  Cape of the Black Baron ; sim -14.6 DPS · dungeon pick · guide Great
278514  Shroud of Bygone Thrones ; sim -16.6 DPS · new pick
11626  Blackveil Cape ; sim -17.8 DPS · guide Good
22337  Shroud of Domination ; sim -18.9 DPS · guide Option
# Chest
278452  Warplate of Burden ; sim best · new pick
278509  Vest of the Lightless Sky ; sim -2.5 DPS · new pick
252484  Timbermaw Tunic ; sim -6.6 DPS · guide BiS
279486  Dynastic Breastplate ; sim -12.0 DPS · new pick
11726  Savage Gladiator Chain ; sim -12.0 DPS · set +4.3 · guide Good
280902  Breastplate of Glory ; sim -13.1 DPS · set +5.7 · new pick
278935  Scarletfang Vest ; sim -13.6 DPS · new pick
252483  Dawn Armor ; sim -14.0 DPS · guide Great
12757  Breastplate of Bloodthirst ; sim -18.0 DPS · new pick
226862  Breastplate of Heroism ; sim -18.9 DPS · set +7.2 · new pick
278275  Cuirass of the Broken Oath ; sim -20.2 DPS · new pick
13944  Tombstone Breastplate ; sim -21.5 DPS · dungeon pick · guide Option
# Wrists
278977  Nightwarden Bindings ; sim best · new pick
278685  Armplates of Dominion ; sim -2.9 DPS · new pick
278322  Bearclaw Bracers ; sim -4.6 DPS · new pick
278549  Bracers of Royal Authority ; sim -5.4 DPS · new pick
278499  Kindred Bands ; sim -5.7 DPS · new pick
12936  Battleborn Armbraces ; sim -6.2 DPS · dungeon pick · guide BiS
19587  Forest Stalker's Bracers ; sim -6.8 DPS · new pick
278502  Stillwind's Bindings ; sim -7.1 DPS · new pick
19589  Forest Stalker's Bracers ; sim -9.2 DPS · new pick
280211  Bracers of Borrowed Power ; sim -9.9 DPS · new pick
13400  Vambraces of the Sadist ; sim -10.0 DPS · guide Good
18375  Bracers of the Eclipse ; sim -13.0 DPS · guide Option
# Hands
278537  Great-Horn Gauntlets ; sim best · new pick
278239  Grips of Fading Life ; sim -4.1 DPS · new pick
15063  Devilsaur Gauntlets ; sim -5.2 DPS · set +5.4 · guide BiS
280209  Gloves of Stolen Divinity ; sim -6.3 DPS · new pick
280899  Gauntlets of Glory ; sim -7.1 DPS · set +5.7 · new pick
279503  Talons of the Iron Raven ; sim -8.6 DPS · new pick
278464  Gloves of Bitter Service ; sim -9.1 DPS · new pick
226861  Gauntlets of Heroism ; sim -9.5 DPS · set +7.2 · guide Good
278390  Godhunter Grips ; sim -9.6 DPS · new pick
273945  Gauntlets of Glory ; sim -10.5 DPS · set +5.7 · new pick
14615  Bloodmail Gauntlets ; sim -16.3 DPS · set +5.7 · dungeon pick · new pick
19049  Timbermaw Brawlers ; sim -17.0 DPS · guide Option
# Waist
278308  Moonsplitter Cord ; sim best · new pick
278965  Lover's Guile ; sim -3.8 DPS · new pick
279517  Frost Giant Belt ; sim -7.4 DPS · new pick
278616  Winterhide Cinch ; sim -8.5 DPS · new pick
278303  Shattering Star Girdle ; sim -9.0 DPS · new pick
279497  Warbelt of the Wildlord ; sim -10.3 DPS · new pick
278951  Darklash Girdle ; sim -10.5 DPS · new pick
272403  Valiant's Waistguard ; sim -11.5 DPS · guide BiS
278416  Belt of Faded Steps ; sim -11.7 DPS · new pick
19044  Might of the Timbermaw ; sim -13.1 DPS · new pick
22232  Marksman's Girdle ; sim -14.2 DPS · dungeon pick · new pick
13959  Omokk's Girth Restrainer ; sim -14.7 DPS · guide Good
# Legs
278486  Mortal King Legguards ; sim best · new pick
22385  Titanic Leggings ; sim -2.4 DPS · new pick
280901  Legplates of Glory ; sim -5.1 DPS · set +5.7 · new pick
15062  Devilsaur Leggings ; sim -9.4 DPS · set +5.4 · guide BiS
273944  Legplates of Glory ; sim -10.1 DPS · set +5.7 · new pick
278319  Leggings of the White Summit ; sim -12.1 DPS · new pick
278932  Undertow Legplates ; sim -13.1 DPS · new pick
278294  Dusksong Dungarees ; sim -14.0 DPS · new pick
226859  Legplates of Heroism ; sim -16.6 DPS · set +7.2 · guide Option
14554  Cloudkeeper Legplates ; sim -18.4 DPS · new pick
12963  Blademaster Leggings ; sim -20.7 DPS · dungeon pick · new pick
13498  Handcrafted Mastersmith Leggings ; sim -25.8 DPS · guide Good
# Feet
280900  Greaves of Glory ; sim best · set +5.7 · new pick
273947  Greaves of Glory ; sim -2.0 DPS · set +5.7 · new pick
278459  Direclaw Greaves ; sim -10.9 DPS · new pick
278930  Stillwater Striders ; sim -11.3 DPS · new pick
226857  Battleboots of Heroism ; sim -11.8 DPS · set +7.2 · guide BiS
278919  Pulsewalker Boots ; sim -12.7 DPS · new pick
278211  Grovewalker Treads ; sim -13.9 DPS · new pick
278480  Foreststalker Treads ; sim -15.1 DPS · new pick
14616  Bloodmail Boots ; sim -15.9 DPS · set +5.7 · dungeon pick · new pick
287033  Furbolg Berserker's Boots ; sim -18.7 DPS · guide BiS
13967  Windreaver Greaves ; sim -21.4 DPS · guide Good
12555  Battlechaser's Greaves ; sim -22.4 DPS · guide Good
# Neck
279498  Locket of Forbidden Love ; sim best · new pick
278933  Riptide Pendant ; sim -7.8 DPS · new pick
18205  Eskhandar's Collar ; sim -8.0 DPS · set +5.2 · new pick
18404  Onyxia Tooth Pendant ; sim -8.5 DPS · new pick
278271  Seed of Unreason ; sim -8.5 DPS · new pick
278475  Gorget of Remorse ; sim -9.6 DPS · new pick
278298  Skywarden Pendant ; sim -10.9 DPS · new pick
15411  Mark of Fordring ; sim -11.9 DPS · guide BiS
19491  Amulet of the Darkmoon ; sim -12.8 DPS · guide BiS
22150  Beads of Ogre Might ; sim -18.1 DPS · guide Good
22340  Pendant of Celerity ; sim -19.1 DPS · dungeon pick · new pick
12929  Emberfury Talisman ; sim -20.6 DPS · guide Option
# Rings
280212  Band of Fallen Ambition ; sim best · new pick
278311  Ring of Last Light ; sim -7.4 DPS · new pick
278426  Gloomrunner's Ring ; sim -13.3 DPS · new pick
278433  Loop of Lingering Echoes ; sim -14.8 DPS · new pick
275981  Warden's Signet of Ferocity ; sim -15.3 DPS · new pick
275976  Watcher's Signet of Ferocity ; sim -17.0 DPS · new pick
272408  Cutthroat's Signet ; sim -17.5 DPS · guide BiS
275972  Tracker's Signet of Ferocity ; sim -18.9 DPS · new pick
18500  Tarnished Elven Ring ; sim -20.1 DPS · dungeon pick · new pick
17713  Blackstone Ring ; sim -20.3 DPS · dungeon pick · guide Good
12548  Magni's Will ; sim -22.4 DPS · guide Good
13098  Painweaver Band ; sim -23.4 DPS · guide Good
# Trinkets
22321  Heart of Wyrmthalak ; sim best · dungeon pick · guide BiS
260205  Highborne Research Tablet ; sim -4.4 DPS · guide Option
13965  Blackhand's Breadth ; sim -4.5 DPS · guide BiS
11815  Hand of Justice ; sim -5.4 DPS · dungeon pick · guide Option
280065  Behemoth Bones ; sim -11.5 DPS · new pick
278975  Inverted Stopwatch ; sim -12.0 DPS · new pick
18537  Counterattack Lodestone ; sim -12.8 DPS · new pick
278939  The Hanging Thread ; sim -12.8 DPS · new pick
280060  Lucky Shovelnose Tuft ; sim -14.8 DPS · new pick
272437  Adaptive Combat Assistant ; sim -15.1 DPS · guide Option
280573  Right Tusk of Umbrinoth ; sim -15.1 DPS · new pick
13209  Seal of the Dawn ; sim -22.8 DPS · guide Good
# One-handed (main hand)
Main Hand: 17068  Deathbringer ; sim best · new pick
Main Hand: 278555  Deepscar Knucklebreaker ; sim -7.8 DPS · new pick
Main Hand: 278218  Rumination ; sim -13.2 DPS · new pick
Main Hand: 278224  Yjn'raathma, Sword of the Still Wind ; sim -15.7 DPS · new pick
Main Hand: 22384  Persuader ; sim -16.8 DPS · guide BiS
Main Hand: 1728  Teebu's Blazing Longsword ; sim -16.8 DPS · new pick
Main Hand: 278227  Dreadmire Hatchet ; sim -21.4 DPS · new pick
Main Hand: 11684  Ironfoe ; sim -22.1 DPS · guide BiS
Main Hand: 12940  Dal'Rend's Sacred Charge ; sim -36.5 DPS · set +7.6 · dungeon pick · guide Great
Main Hand: 278220  Stormwraith's Talon ; sim -40.4 DPS · new pick
Main Hand: 6622  Sword of Zeal ; sim -40.9 DPS · guide Good
Main Hand: 13361  Skullforge Reaver ; sim -62.8 DPS · guide Good
# Off hand (one-handers that sim best in main hand are listed there)
Off Hand: 18202  Eskhandar's Left Claw ; sim best · set +5.2 · new pick
Off Hand: 871  Flurry Axe ; sim -5.7 DPS · guide BiS
Off Hand: 278665  Riftbite ; sim -6.7 DPS · new pick
Off Hand: 279259  Ironwood Blade ; sim -9.0 DPS · new pick
Off Hand: 17075  Vis'kag the Bloodletter ; sim -9.3 DPS · new pick
Off Hand: 278222  Beastbreaker ; sim -10.4 DPS · new pick
Off Hand: 278461  Secare'alas, Edge of Shattering Skies ; sim -12.3 DPS · new pick
Off Hand: 279261  Greenhammer ; sim -14.5 DPS · new pick
Off Hand: 269027  Sonya's Darkened Glaive ; sim -14.6 DPS · new pick
Off Hand: 15806  Mirah's Song ; sim -15.5 DPS · guide Good
Off Hand: 280012  Talon of Tor'Rel ; sim -15.8 DPS · dungeon pick · new pick
Off Hand: 12939  Dal'Rend's Tribal Guardian ; sim -18.3 DPS · set +7.6 · guide Good
# Ranged
278666  Crystalstring Hornbow ; sim best · new pick
278260  Wraithfang Knives ; sim -1.4 DPS · new pick
18323  Satyr's Bow ; sim -4.6 DPS · dungeon pick · guide Great
12651  Blackcrow ; sim -4.8 DPS · guide BiS
2100  Precisely Calibrated Boomstick ; sim -5.2 DPS · new pick
228165  Dragonslayer's Javelin ; sim -5.9 DPS · new pick
280020  Deep Jungle Rifle ; sim -6.7 DPS · guide Great
]],
  },
  -- Arms: the Wowhead Arms guide, Phase 1 (2H). Shown in place of Fury when
  -- you pick Arms (/bis spec arms). Faction pairs are both listed.
  [3] = {
    name = "Arms",
    source = "WoWSims sims (66440f2, prebis+bis gear, Tauren)",
    version = 5,
    text = [[
# Head
278488  Thaloruun, Crown of the Wild King ; sim best · guide BiS
12640  Lionheart Helm ; sim -3.9 DPS · guide Pre-BiS
280904  Helm of Glory ; sim -9.7 DPS · set +6.5 · guide Great
20521  Fury Visor ; sim -19.5 DPS · guide Budget Pre-BiS
278258  Greathelm of the Colossus ; sim -20.2 DPS · guide Good
12587  Eye of Rend ; sim -22.4 DPS · dungeon pick · new pick
# Shoulders
280903  Shoulders of Glory ; sim best · set +6.5 · guide BiS
278915  Pauldrons of Shattered Summits ; sim -1.6 DPS · new pick
278297  Thundercrest Pauldrons ; sim -3.0 DPS · guide BiS
273946  Shoulders of Glory ; sim -3.2 DPS · set +6.5 · new pick
278613  Pit Lord Pauldrons ; sim -9.6 DPS · new pick
278968  Mantle of Desire ; sim -10.5 DPS · new pick
278660  Twin Fang Mantle ; sim -12.8 DPS · new pick
16708  Shadowcraft Spaulders ; sim -16.3 DPS · set +4.9 · dungeon pick · new pick
22241  Dark Warder's Pauldrons ; sim -16.7 DPS · guide Pre-BiS
18374  Flamescarred Shoulders ; sim -19.9 DPS · new pick
278410  Spaulders of the King's Hunt ; sim -21.8 DPS · guide Fine (Great Beasts)
278421  Spaulders of Lost Paths ; sim -22.6 DPS · guide Fine (Great Elementals)
# Back
18204  Eskhandar's Pelt ; sim best · guide BiS
278412  Cloak of the Unerring ; sim -0.3 DPS · guide Great
278962  Omenfur Pelt ; sim -5.2 DPS · guide Good
272414  Howler's Furs ; sim -7.1 DPS · guide Pre-BIS
278215  Drape of the Black Thorn ; sim -10.4 DPS · guide Amazing
13340  Cape of the Black Baron ; sim -14.4 DPS · dungeon pick · new pick
# Chest
278452  Warplate of Burden ; sim best · guide BiS
278509  Vest of the Lightless Sky ; sim -0.3 DPS · guide Amazing
252484  Timbermaw Tunic ; sim -6.2 DPS · guide Amazing (Pre-BiS)
279486  Dynastic Breastplate ; sim -9.9 DPS · guide Good
11726  Savage Gladiator Chain ; sim -10.8 DPS · set +4.0 · guide Good (Budget Pre-BiS)
252483  Dawn Armor ; sim -10.9 DPS · new pick
280902  Breastplate of Glory ; sim -11.8 DPS · set +6.5 · guide Decent
12757  Breastplate of Bloodthirst ; sim -13.8 DPS · new pick
278935  Scarletfang Vest ; sim -14.0 DPS · guide Good
13944  Tombstone Breastplate ; sim -19.7 DPS · dungeon pick · new pick
# Wrists
278685  Armplates of Dominion ; sim best · new pick
278977  Nightwarden Bindings ; sim -0.3 DPS · guide BiS
278322  Bearclaw Bracers ; sim -3.0 DPS · guide Amazing
278499  Kindred Bands ; sim -3.2 DPS · new pick
12936  Battleborn Armbraces ; sim -3.3 DPS · dungeon pick · new pick
278549  Bracers of Royal Authority ; sim -3.5 DPS · guide Great
19587  Forest Stalker's Bracers ; sim -4.8 DPS · new pick
278502  Stillwind's Bindings ; sim -5.4 DPS · new pick
280211  Bracers of Borrowed Power ; sim -7.1 DPS · new pick
13400  Vambraces of the Sadist ; sim -7.5 DPS · guide Pre-BiS
# Hands
278537  Great-Horn Gauntlets ; sim best · guide BiS
280899  Gauntlets of Glory ; sim -0.1 DPS · set +6.5 · guide Good
15063  Devilsaur Gauntlets ; sim -0.9 DPS · set +0.3 · guide Pre-BiS
278239  Grips of Fading Life ; sim -1.3 DPS · guide Great
280209  Gloves of Stolen Divinity ; sim -2.1 DPS · guide Good
14615  Bloodmail Gauntlets ; sim -14.9 DPS · set +1.1 · dungeon pick · new pick
# Waist
278308  Moonsplitter Cord ; sim best · guide BiS
279517  Frost Giant Belt ; sim -4.4 DPS · guide Amazing
278965  Lover's Guile ; sim -4.5 DPS · guide Great
278303  Shattering Star Girdle ; sim -6.6 DPS · guide Great
278616  Winterhide Cinch ; sim -7.2 DPS · guide Good
278416  Belt of Faded Steps ; sim -8.0 DPS · new pick
279497  Warbelt of the Wildlord ; sim -8.2 DPS · new pick
272403  Valiant's Waistguard ; sim -8.4 DPS · guide Pre-BiS
22232  Marksman's Girdle ; sim -12.4 DPS · dungeon pick · new pick
# Legs
22385  Titanic Leggings ; sim best · new pick
278486  Mortal King Legguards ; sim -1.5 DPS · guide BiS
280901  Legplates of Glory ; sim -1.9 DPS · set +6.5 · guide Good
15062  Devilsaur Leggings ; sim -5.5 DPS · set +0.3 · guide Pre-BiS
273944  Legplates of Glory ; sim -8.3 DPS · set +6.5 · new pick
278319  Leggings of the White Summit ; sim -9.8 DPS · new pick
278932  Undertow Legplates ; sim -10.7 DPS · guide Good
12963  Blademaster Leggings ; sim -18.4 DPS · dungeon pick · new pick
# Feet
280900  Greaves of Glory ; sim best · set +6.5 · guide BiS
273947  Greaves of Glory ; sim -2.1 DPS · set +6.5 · new pick
278459  Direclaw Greaves ; sim -6.4 DPS · guide Amazing
278930  Stillwater Striders ; sim -9.0 DPS · guide Great (BiS Water)
278211  Grovewalker Treads ; sim -9.0 DPS · new pick
278919  Pulsewalker Boots ; sim -9.8 DPS · guide Great (BiS Elemental)
278480  Foreststalker Treads ; sim -11.1 DPS · new pick
226857  Battleboots of Heroism ; sim -12.5 DPS · guide Pre-BiS
278214  Rootbreaker Boots ; sim -12.7 DPS · guide Fine (Great Elemental)
14616  Bloodmail Boots ; sim -14.0 DPS · set +1.1 · dungeon pick · new pick
278444  Boots of Emerald Lightning ; sim -14.5 DPS · new pick
278961  Earthshaker Sabatons ; sim -15.8 DPS · guide Good
# Neck
279498  Locket of Forbidden Love ; sim best · guide BiS
278933  Riptide Pendant ; sim -4.1 DPS · guide Great
278271  Seed of Unreason ; sim -4.7 DPS · guide Great
15411  Mark of Fordring ; sim -7.7 DPS · guide Pre-BiS
278475  Gorget of Remorse ; sim -8.5 DPS · guide Great
18205  Eskhandar's Collar ; sim -8.9 DPS · guide Great (BiS 2-set Humanoid)
19491  Amulet of the Darkmoon ; sim -8.9 DPS · new pick
18404  Onyxia Tooth Pendant ; sim -11.0 DPS · guide Good
278298  Skywarden Pendant ; sim -12.8 DPS · guide Good
12929  Emberfury Talisman ; sim -15.6 DPS · dungeon pick · new pick
18317  Tempest Talisman ; sim -15.6 DPS · new pick
278980  Hunter's Trophy ; sim -18.4 DPS · guide Good (Great humanoid)
# Rings
280212  Band of Fallen Ambition ; sim best · guide BiS
278311  Ring of Last Light ; sim -10.5 DPS · guide BiS
278426  Gloomrunner's Ring ; sim -12.3 DPS · guide Hit option
275981  Warden's Signet of Ferocity ; sim -14.3 DPS · guide Great
275976  Watcher's Signet of Ferocity ; sim -15.7 DPS · new pick
272408  Cutthroat's Signet ; sim -17.3 DPS · guide Pre-BiS
275972  Tracker's Signet of Ferocity ; sim -17.5 DPS · new pick
17713  Blackstone Ring ; sim -18.7 DPS · dungeon pick · new pick
275968  Initiate's Signet of Ferocity ; sim -18.7 DPS · new pick
18500  Tarnished Elven Ring ; sim -19.3 DPS · dungeon pick · new pick
278433  Loop of Lingering Echoes ; sim -19.8 DPS · guide Great (Amazing Haunted)
278945  The Uncertain Circle ; sim -23.9 DPS · guide Good
# Trinkets
22321  Heart of Wyrmthalak ; sim best · dungeon pick · guide BiS
19289  Darkmoon Card: Maelstrom ; sim -1.6 DPS · guide Amazing (BiS Aquatic)
11815  Hand of Justice ; sim -2.4 DPS · dungeon pick · guide BiS
13965  Blackhand's Breadth ; sim -5.5 DPS · guide Amazing (BiS Orcs & Ogres)
280065  Behemoth Bones ; sim -10.5 DPS · new pick
18537  Counterattack Lodestone ; sim -11.7 DPS · new pick
278939  The Hanging Thread ; sim -11.7 DPS · new pick
280060  Lucky Shovelnose Tuft ; sim -13.5 DPS · new pick
18370  Vigilance Charm ; sim -14.1 DPS · new pick
13382  Cannonball Runner ; sim -15.5 DPS · guide Situational AoE (Undead)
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
Two Hand: 13163  Relentless Scythe ; sim -89.7 DPS · dungeon pick · new pick
Two Hand: 18520  Barbarous Blade ; sim -93.3 DPS · guide Budget Pre-BiS
# Ranged
278666  Crystalstring Hornbow ; sim best · guide BiS
278260  Wraithfang Knives ; sim -1.2 DPS · guide Amazing (BiS Undead)
228165  Dragonslayer's Javelin ; sim -3.2 DPS · guide Great (Amazing Dragonkin)
18323  Satyr's Bow ; sim -3.3 DPS · dungeon pick · guide Pre-BiS (Hit Option)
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
ns.Seed.EXCLUDE_VERSION = 2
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
  [12963] = { B, "The Beast" },
  [13163] = { B, "Overlord Wyrmthalak" },
  [14615] = { B, "Instructor Malicia" },
  [14616] = { B, "Instructor Malicia" },
  [16708] = { B, "Cannon Master Willey" },
  [18317] = { B, "Hydrospawn" },
  [18370] = { B, "Immol'thar" },
  [18374] = { B, "Magister Kalendris" },
  [18500] = { B, "Tribute" },
  [18537] = { B, "Tribute" },
  [22232] = { B, "Urok Doomhowl" },
  [22385] = { C, "Blacksmithing" },
  [275968] = { R, "The Watchers" },
  [275972] = { R, "The Watchers" },
  [275976] = { R, "The Watchers" },
  [278211] = { B, "Bandalar, Summit Guardian" },
  [278319] = { B, "Elder Minderel" },
  [278427] = { B, "Valdrus Blackthorne" },
  [278444] = { B, "Nythus the Dreambound" },
  [278452] = { B, "Nythus the Dreambound" },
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
  [279497] = { B, "Elder Tangleclaw" },
  [279498] = { B, "Darlissa" },
  [280209] = { B, "Valdrus Blackthorne" },
  [280212] = { B, "Valdrus Blackthorne" },
  [280899] = { B, "Ravus" },
  [280901] = { T, "The Barrow Deeps (Cache of the Warden)" },
  -- bislists Arms end
  -- bislists Fury begin
  [1728] = { W, "World Drop" },
  [17068] = { B, "Onyxia" },
  [17075] = { B, "Onyxia" },
  [18202] = { B, "Bandalar, Summit Guardian" },
  [19044] = { C, "Leatherworking" },
  [19587] = { V, "Illiyana Moonblaze" },
  [19589] = { V, "Illiyana Moonblaze" },
  [22340] = { B, "Lord Valthalak" },
  [226858] = { V, "Mokvar" },
  [269027] = { T, "The Barrow Deeps (Cache of the Warden)" },
  [273947] = { C, "Blacksmithing" },
  [278218] = { B, "Vaelorian" },
  [278222] = { B, "Elder Minderel" },
  [278224] = { B, "Tracker Stillwind" },
  [278227] = { B, "Old Gloomlurker" },
  [278237] = { B, "Ancient of Decay" },
  [278259] = { B, "Vaelorian" },
  [278275] = { B, "Sylvestris Dusksong" },
  [278294] = { B, "Sylvestris Dusksong" },
  [278302] = { B, "Anara Chillwind" },
  [278390] = { B, "Tracker Stillwind" },
  [278416] = { B, "Old Gloomlurker" },
  [278461] = { B, "Nythus the Dreambound" },
  [278464] = { B, "Nythus the Dreambound" },
  [278480] = { B, "Elder Minderel" },
  [278555] = { B, "Chillhowl" },
  [278665] = { T, "The Barrow Deeps (Del'lynar's Effects)" },
  [278917] = { B, "Umbrinoth" },
  [278951] = { B, "Umbrinoth" },
  [278968] = { B, "Darlissa" },
  [278975] = { T, "The Barrow Deeps (Del'lynar's Effects)" },
  [279253] = { C, "Leatherworking" },
  [279259] = { C, "Blacksmithing" },
  [279261] = { C, "Blacksmithing" },
  [279503] = { T, "The Barrow Deeps (Cache of the Warden)" },
  [280060] = { B, "Bonesnout the Unbroken" },
  [280573] = { B, "Umbrinoth" },
  [284086] = { B, "Scarlet Executioner" },
  -- bislists Fury end
  -- bislists Prot begin
  [1168] = { W, "World Drop" },
  [13951] = { B, "Darkmaster Gandling" },
  [14525] = { B, "Ras Frostwhisper" },
  [14554] = { W, "World Drop" },
  [16730] = { B, "General Drakkisath" },
  [16732] = { B, "Baron Rivendare" },
  [16998] = { Q, "The Scarlet Oracle, Demetria" },
  [18683] = { B, "Instructor Malicia" },
  [18728] = { B, "Baroness Anastari" },
  [18738] = { B, "Nerub'enkan" },
  [19562] = { V, "Illiyana Moonblaze" },
  [273944] = { C, "Blacksmithing" },
  [273945] = { C, "Blacksmithing" },
  [273946] = { C, "Blacksmithing" },
  [273950] = { C, "Blacksmithing" },
  [273951] = { C, "Blacksmithing" },
  [275000] = { B, "Twilight Commander Zarmok" },
  [275984] = { R, "The Watchers" },
  [278208] = { B, "Bandalar, Summit Guardian" },
  [278216] = { B, "Ancient of Decay" },
  [278220] = { B, "Sylvestris Dusksong" },
  [278240] = { B, "Ancient of Decay" },
  [278269] = { B, "Vaelorian" },
  [278315] = { B, "Elder Minderel" },
  [278323] = { B, "Elder Minderel" },
  [278394] = { B, "Nythus the Dreambound" },
  [278424] = { B, "Old Gloomlurker" },
  [278432] = { B, "Gharalis the Abyssal" },
  [278439] = { B, "Gharalis the Abyssal" },
  [278445] = { B, "Kathris" },
  [278446] = { T, "Hyjal Summit (Council of Thorns)" },
  [278500] = { B, "Anara Chillwind" },
  [278506] = { T, "Hyjal Summit (Council of Thorns)" },
  [278507] = { B, "Nythus the Dreambound" },
  [278513] = { B, "Bandalar, Summit Guardian" },
  [278514] = { B, "Old Gloomlurker" },
  [278538] = { B, "Anara Chillwind" },
  [278540] = { B, "Anara Chillwind" },
  [278550] = { B, "Onyxia" },
  [278613] = { B, "Umbrinoth" },
  [278658] = { B, "Amethrax" },
  [278920] = { B, "Amethrax" },
  [278926] = { B, "Umbrinoth" },
  [278944] = { T, "The Barrow Deeps (Cache of the Warden)" },
  [278960] = { B, "Elder Tangleclaw" },
  [278979] = { T, "The Barrow Deeps (Cache of the Warden)" },
  [278992] = { T, "The Barrow Deeps (Trash)" },
  [279262] = { C, "Blacksmithing" },
  [279265] = { C, "Blacksmithing" },
  [279493] = { B, "Chillhowl" },
  [280074] = { B, "Varrox Bleakhoof" },
  [280211] = { B, "Valdrus Blackthorne" },
  [280905] = { B, "Ravus" },
  [280906] = { B, "Tracker Stillwind" },
  [280907] = { T, "The Barrow Deeps (Cache of the Warden)" },
  [280908] = { B, "Valdrus Blackthorne" },
  [280909] = { B, "Kathris" },
  [280910] = { B, "Onyxia" },
  [284587] = { W, "World Drop" },
  -- bislists Prot end
}
