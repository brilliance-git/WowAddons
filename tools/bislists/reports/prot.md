# Prot list from WoWSims sims

WoWSims forever @ 66440f2 · phase 1 · Tauren · 4000 iterations · seed 101

Base sets: `prebis_balanced` (1826 TPS, TMI 2.47), `bis_balanced` (2140 TPS, TMI 1.48)

Each item is simmed in place of the base set's item in that slot (rings and trinkets alone, with the other slot empty). Δ is WoWSims' Protection measure of the change: 0.6 × threat in Strength-for-threat terms + 1.15 × TMI in Stamina-for-TMI terms, measured on each base set with +50 Strength and +50 Stamina (prebis: 1.31 threat/Str, -0.0086 TMI/Sta, bis: 1.40 threat/Str, -0.0046 TMI/Sta). The list is ordered by the average Δ over the base sets. EP uses the `Pre-BiS - Balanced` weights.


## Set bonuses

Each set's best candidate per slot simmed together; bonus = that gain minus the pieces' own gains, averaged over the base sets and split evenly over the pieces. Each candidate piece of the set gets the share added to its Δ (labelled `set +X.X`). Credit assumes you wear all the pieces listed. A negative bonus is not credited: it means the pieces are worth less together than apart (for example defense, hit or avoidance past a cap), not that the set bonus hurts.

| Set | Pieces | Bonus EP | Per piece | Bonus prebis | Bonus bis |
|---|---|---|---|---|---|
| Battlegear of Glory | Helm of Glory, Shoulders of Glory, Breastplate of Glory, Gauntlets of Glory, Legplates of Glory, Greaves of Glory | +58.5 | +9.7 | +52.5 | +64.4 |
| Deathbone Guardian | Deathbone Chestplate, Deathbone Gauntlets, Deathbone Girdle, Deathbone Legguards, Deathbone Sabatons | +22.1 | +4.4 | +38.6 | +5.6 |
| Spirit of Eskhandar | Eskhandar's Pelt, Eskhandar's Collar | -0.6 | -0.3 | +1.8 | -3.0 |
| Battleplate of Glory | Greathelm of Glory, Pauldrons of Glory, Chestguard of Glory, Handguards of Glory, Legguards of Glory, Sabatons of Glory | -10.7 | -1.8 | -14.4 | -7.0 |
| Battlegear of Heroism | Faceguard of Heroism, Pauldrons of Heroism, Breastplate of Heroism, Wristguards of Heroism, Handguards of Heroism, Waistguard of Heroism, Legguards of Heroism, Sabatons of Heroism | -13.7 | -1.7 | +1.4 | -28.7 |
| Lightforge Armor | Lightforge Helm, Lightforge Spaulders, Lightforge Breastplate, Lightforge Bracers, Lightforge Legplates, Lightforge Boots | -21.3 | -3.5 | +4.5 | -47.0 |
| Battlegear of Valor | Helm of Valor, Spaulders of Valor, Breastplate of Valor, Bracers of Valor, Gauntlets of Valor, Belt of Valor, Legplates of Valor, Boots of Valor | -22.9 | -2.9 | -2.8 | -43.0 |


## 440 defense set

The best-scoring set whose gear has 120 defense (440 = 300 base + 20 talents + 120 gear). Its items go first in their slots, marked `440 set`.

Reached: **440 defense** (120 from gear) · score 201.5 EP, 76.6 below the best set with no defense target.

| Slot | Item | Defense | Δ EP |
|---|---|---|---|
| Head | Greathelm of Glory (280910) | 11 | +29.7 |
| Shoulders | Thundercrest Pauldrons (278297) | 8 | +18.9 |
| Back | Cloak of the Verdant Conclave (278446) | 7 | +9.9 |
| Chest | Warden's Resolve (278979) | 10 | +13.9 |
| Wrists | Armplates of Dominion (278685) | 0 | +18.5 |
| Hands | Handguards of Glory (280905) | 10 | +10.0 |
| Waist | Fallen World Girdle (278926) | 9 | +12.5 |
| Legs | Talusguard Legplates (278920) | 9 | +10.3 |
| Feet | Sabatons of Glory (280906) | 10 | +17.8 |
| Neck | Great Bear's Mark (278323) | 5 | +12.2 |
| Rings | Basaltus' Seal (278269) | 6 | +15.9 |
| Rings | Warden's Signet of Vigilance (275984) | 8 | +11.6 |
| Trinkets | Seed of Eternity (278208) | 10 | -5.9 |
| Trinkets | The Lion Horn of Stormwind (14557) | 8 | -6.8 |
| One-handed | Stormwraith's Talon (278220) | 0 | +15.0 |
| Shields | Bulwark of Lost Seasons (278216) | 8 | +17.8 |
| Ranged | Starlight Throwing Knives (278540) | 4 | +0.2 |


## Dungeon picks

The best-simming 5-man boss drop per slot (two for rings and trinkets), not epic: what the addon shows when you have nothing from the list for a slot. Labelled `dungeon pick`.

| Slot | Item | Δ EP | Dropped by |
|---|---|---|---|
| Head | Helm of the Executioner (22411) | -2.0 | Baron Rivendare - Stratholme |
| Shoulders | Ebonsteel Spaulders (12557) | -18.1 | Princess Moira Bronzebeard  - Blackrock Depths |
| Back | Stoneskin Gargoyle Cape (13397) | -5.6 | Stonespine - Stratholme |
| Chest | Breastplate of Valor (16730) | -30.9 | General Drakkisath - Blackrock Spire |
| Wrists | Vigorsteel Vambraces (13951) | -4.4 | Darkmaster Gandling - Scholomance |
| Hands | Boneclenched Gauntlets (14525) | -15.1 | Ras Frostwhisper - Scholomance |
| Waist | Handcrafted Mastersmith Girdle (13502) | -8.3 | Goraluk Anvilcrack  - Blackrock Spire |
| Legs | Legplates of Valor (16732) | -12.4 | Baron Rivendare - Stratholme |
| Feet | Ribsteel Footguards (13259) | -7.8 | Urok Doomhowl - Blackrock Spire |
| Neck | Anastari Heirloom (18728) | -13.6 | Baroness Anastari - Stratholme |
| Rings | Band of Flesh (13373) | -1.8 | Ramstein the Gorger - Stratholme |
| Rings | Zarmok's Plated Signet (275000) | -6.4 | Twilight Commander Zarmok - Krol'dok Stronghold |
| Trinkets | Scalding Flamehoof (280074) | -12.6 | Varrox Bleakhoof - Blackmaw Hold |
| Trinkets | Hand of Justice (11815) | -13.4 | Emperor Dagran Thaurissan - Blackrock Depths |
| One-handed | Hammer of the Vesper (18683) | -10.8 | Instructor Malicia - Scholomance |
| Shields | Intricately Runed Shield (18696) | -36.1 | Ras Frostwhisper - Scholomance |
| Ranged | Deep Jungle Rifle (280020) | +1.5 | Thunderhoof - The Shaper's Terrace |


## Head

| # | Item | Avg Δ EP | Δ prebis | Δ bis | Def | EP | Guide |
|---|---|---|---|---|---|---|---|
| 440 set | Greathelm of Glory (280910) | +29.7 | +44.9 | +14.5 | 11 | 124 | — |
| 2 | Helm of the Unbreakable (278315) | +26.0 | +44.0 | +8.0 | 8 | 123 | — |
| 3 | Helm of Glory (280904) | +18.8 | +18.1 | +0.0 |  | 97 | — |
| 4 | Helm of the Empty Vessel (278432) | +12.7 | +30.3 | -5.0 |  | 107 | — |
| 5 | Greathelm of the Colossus (278258) | +12.3 | +23.2 | +1.4 |  | 91 | — |
| 6 | Faceguard of Heroism (226869) | +3.3 | +10.7 | -4.2 | 9 | 91 | Great |
| 7 | Crown of Heroism (226860) | +2.8 | +11.8 | -6.2 |  | 91 | Great |
| 8 | Crown of the Blackmaw (278960) | -1.4 | +7.7 | -10.5 |  | 88 | — |
| 9 | Helm of the Executioner (22411) | -2.0 | +12.3 | -16.4 |  | 74 | Great |
| 10 | Enchanted Thorium Helm (12620) | -12.3 | -4.4 | -20.3 | 9 | 76 | Good |
| 11 | Lionheart Helm (12640) | -15.0 | +0.0 | -29.9 |  | 64 | BiS |
| 12 | Defias Enforcer's Mask (287019) | -36.3 | -17.7 | -54.9 |  | 61 | Option |
| cut | Vanguard Greathelm (279490) | -2.7 | +5.5 | -10.9 | 7 | 85 | — |
| cut | Helm of Valor (16731) | -4.8 | +4.2 | -13.8 |  | 83 | — |
| cut | Roostkeeper's Visage (278273) | -8.9 | +6.7 | -24.5 | 11 | 85 | — |
| cut | Thaloruun, Crown of the Wild King (278488) | -9.0 | +8.6 | -26.6 |  | 89 | — |
| cut | The Black Helm (276071) | -14.0 | -5.7 | -22.2 | 8 | 74 | — |
| cut | Helm of Narv (2245) | -14.0 | -5.6 | -22.4 |  | 74 | — |
| cut | Crown of Vigilance (278451) | -14.5 | -4.9 | -24.1 |  | 74 | — |
| cut | Lightforge Helm (16727) | -15.0 | -4.7 | -25.4 |  | 72 | — |
| cut | Outlaw's Collar (279253) | -20.9 | -10.3 | -31.5 |  | 68 | — |
| cut | Golem Skull Helm (11746) | -21.0 | -12.1 | -29.9 | 8 | 68 | — |
| cut | Mask of the Dreadmother (278936) | -22.0 | -11.3 | -32.7 | 10 | 67 | — |
| cut | Grand Crusader's Helm (18718) | -24.2 | -12.8 | -35.7 |  | 66 | — |
| cut | Enriched Thorium Helm (250597) | -24.4 | -15.7 | -33.1 | 8 | 64 | — |
| cut | Crown of Tyranny (13359) | -25.3 | -14.8 | -35.8 |  | 67 | — |

## Shoulders

| # | Item | Avg Δ EP | Δ prebis | Δ bis | Def | EP | Guide |
|---|---|---|---|---|---|---|---|
| 440 set | Thundercrest Pauldrons (278297) | +18.9 | +37.8 | +0.0 | 8 | 109 | — |
| 2 | Shoulders of Glory (280903) | +26.7 | +34.6 | -0.8 |  | 104 | — |
| 3 | Pit Lord Pauldrons (278613) | +18.1 | +41.2 | -5.0 | 8 | 112 | — |
| 4 | Pauldrons of Glory (280909) | +16.1 | +33.8 | -1.5 | 8 | 107 | — |
| 5 | Shoulders of Glory (273946) | +14.1 | +20.7 | -11.9 |  | 92 | — |
| 6 | Pauldrons of Glory (273950) | +0.6 | +18.3 | -17.1 | 7 | 90 | — |
| 7 | Drake Root Pauldrons (278394) | -1.8 | +12.7 | -16.2 |  | 82 | — |
| 8 | Pauldrons of Heroism (226867) | -13.1 | +0.0 | -26.2 | 5 | 71 | BiS |
| 9 | Ebonsteel Spaulders (12557) | -18.1 | -2.5 | -33.7 |  | 67 | Great |
| 10 | Razorsteel Shoulders (20517) | -34.8 | -23.9 | -45.8 |  | 47 | Great |
| 11 | Spaulders of Containment (287022) | -35.0 | -15.6 | -54.3 |  | 61 | Offensive BiS |
| 12 | Sentinel's Pauldrons (250577) | -37.6 | -24.3 | -50.8 | 10 | 49 | Option |
| cut | Pauldrons of Zin-Azshari (278526) | -3.7 | +15.0 | -22.4 |  | 88 | — |
| cut | Spaulders of Heroism (226858) | -14.3 | +0.9 | -29.5 |  | 72 | — |
| cut | Patient Terror Pauldrons (278425) | -18.0 | -3.2 | -32.7 |  | 67 | — |
| cut | Pauldrons of Shattered Summits (278915) | -18.0 | -7.2 | -28.8 |  | 67 | — |
| cut | Spaulders of Valor (16733) | -19.4 | -4.9 | -34.0 | 4 | 66 | — |
| cut | Slamshot Shoulders (13166) | -21.1 | -8.8 | -33.5 |  | 63 | — |
| cut | Lightforge Spaulders (16729) | -24.1 | -13.4 | -34.9 |  | 59 | — |
| cut | Mantle of Desire (278968) | -24.8 | -14.3 | -35.3 |  | 62 | — |
| cut | Stockade Pauldrons (14552) | -25.4 | -11.8 | -39.0 | 10 | 59 | — |
| cut | Bile-etched Spaulders (18384) | -28.0 | -13.5 | -42.5 | 7 | 58 | — |
| cut | Bleak Eye Shoulderplates (280075) | -28.5 | -14.3 | -42.7 |  | 58 | — |
| cut | Bulky Iron Spaulders (18493) | -28.8 | -14.3 | -43.4 | 7 | 58 | — |
| cut | Mantle of the Greatstag (278212) | -32.3 | -20.9 | -43.7 | 11 | 54 | — |
| cut | Warder's Pauldrons (250578) | -42.7 | -29.4 | -55.9 | 10 | 44 | — |

## Back

| # | Item | Avg Δ EP | Δ prebis | Δ bis | Def | EP | Guide |
|---|---|---|---|---|---|---|---|
| 440 set | Cloak of the Verdant Conclave (278446) | +9.9 | +26.2 | -6.3 | 7 | 58 | — |
| 2 | Regent's Veil (278550) | +5.7 | +11.4 | +0.0 | 4 | 34 | — |
| 3 | Cloak of the Unerring (278412) | +2.6 | +9.2 | -4.0 |  | 32 | — |
| 4 | Omenfur Pelt (278962) | -1.5 | +1.6 | -4.7 |  | 26 | — |
| 5 | Stalwart Cloak (272415) | -5.3 | +0.0 | -10.7 |  | 25 | BiS |
| 6 | Stoneskin Gargoyle Cape (13397) | -5.6 | +1.3 | -12.5 |  | 32 | Good |
| 7 | Drape of the Black Thorn (278215) | -5.6 | +1.4 | -12.7 |  | 33 | — |
| 8 | Eskhandar's Pelt (18204) | -5.8 | -2.0 | -9.7 |  | 26 | — |
| 9 | Shroud of Bygone Thrones (278514) | -7.1 | -1.1 | -13.2 |  | 30 | — |
| 10 | Cloak of the Tidemistress (276737) | -9.3 | -1.0 | -17.7 |  | 22 | Option |
| 11 | Howler's Furs (272414) | -12.4 | -7.6 | -17.3 |  | 20 | Offensive BiS |
| 12 | Shifting Cloak (18511) | -13.3 | -10.1 | -16.5 |  | 23 | Great |
| cut | Predator's Shroud (287044) | -10.3 | -3.7 | -16.9 |  | 27 | — |
| cut | Fel Cape (279269) | -10.6 | -3.6 | -17.6 |  | 28 | — |
| cut | Phantasmal Cloak (18689) | -11.3 | -4.6 | -18.0 |  | 28 | — |
| cut | The Emperor's New Cape (11930) | -11.5 | -5.1 | -17.9 |  | 26 | — |
| cut | Bloodmoon Cloak (12967) | -14.0 | -7.9 | -20.1 | 3 | 24 | — |
| cut | Horseman's Unyielding Shroud (284100) | -14.1 | -6.8 | -21.4 |  | 25 | — |
| cut | Armswake Cloak (13203) | -14.6 | -7.3 | -21.9 |  | 25 | — |
| cut | Redoubt Cloak (18495) | -15.1 | -9.0 | -21.1 | 7 | 23 | — |
| cut | Graverot Cape (11677) | -15.9 | -8.7 | -23.1 |  | 23 | — |
| cut | Shroud of Domination (22337) | -17.7 | -10.4 | -24.9 |  | 23 | — |
| cut | Cloak of Warding (18413) | -23.6 | -17.4 | -29.8 | 5 | 17 | — |

## Chest

| # | Item | Avg Δ EP | Δ prebis | Δ bis | Def | EP | Guide |
|---|---|---|---|---|---|---|---|
| 440 set | Warden's Resolve (278979) | +13.9 | +23.3 | +4.5 | 10 | 128 | — |
| 2 | Breastplate of Glory (280902) | +27.5 | +35.4 | +0.0 |  | 135 | — |
| 3 | Chestguard of Glory (280908) | +6.9 | +15.3 | -1.5 | 10 | 113 | — |
| 4 | Convergence Plate (278500) | +0.7 | +19.8 | -18.5 |  | 128 | — |
| 5 | Dynastic Breastplate (279486) | -8.5 | +0.7 | -17.6 |  | 100 | — |
| 6 | Breastplate of Heroism (226862) | -11.3 | +0.0 | -22.6 |  | 98 | Offensive BiS |
| 7 | Breastplate of the Chromatic Flight (12895) | -14.2 | -2.4 | -26.1 | 6 | 103 | BiS |
| 8 | Chestguard of Heroism (226872) | -14.5 | -1.9 | -27.1 | 9 | 102 | Great |
| 9 | Ornate Adamantium Breastplate (15413) | -27.8 | -16.9 | -38.7 | 10 | 91 | Option |
| 10 | Breastplate of Valor (16730) | -30.9 | -18.6 | -43.1 |  | 88 | — |
| 11 | Burnished Pridescales (280073) | -39.4 | -28.9 | -49.8 |  | 73 | Good |
| 12 | Savage Gladiator Chain (11726) | -51.3 | -40.8 | -61.8 |  | 74 | Great |
| cut | Ironoak Breastplate (278207) | -13.9 | -1.6 | -26.3 | 11 | 104 | — |
| cut | Warplate of Burden (278452) | -21.7 | -13.2 | -30.1 |  | 100 | — |
| cut | Enchanted Thorium Breastplate (12618) | -33.3 | -20.5 | -46.1 | 9 | 86 | — |
| cut | Kromcrush's Chestplate (18503) | -33.6 | -22.4 | -44.8 | 10 | 86 | — |
| cut | Silithid Queen's Husk (286590) | -37.5 | -25.6 | -49.4 |  | 84 | — |
| cut | Lightforge Breastplate (16726) | -39.8 | -27.3 | -52.3 |  | 81 | — |
| cut | Skul's Cold Embrace (13394) | -40.8 | -29.1 | -52.5 | 6 | 81 | — |
| cut | Cuirass of the Broken Oath (278275) | -41.2 | -31.9 | -50.4 |  | 80 | — |
| cut | Carapace of Anub'shiah (11678) | -42.4 | -29.9 | -54.8 |  | 79 | — |
| cut | Deathbone Chestplate (14624) | -47.5 | -39.5 | -64.5 | 17 | 68 | — |
| cut | Energized Chestplate (18312) | -47.7 | -34.8 | -60.6 |  | 74 | — |
| cut | Dreambound Husk (278429) | -54.5 | -44.7 | -64.3 | 12 | 71 | — |
| cut | Krol'dok Warplate Chest (275005) | -69.5 | -56.6 | -82.4 | 13 | 56 | — |

## Wrists

| # | Item | Avg Δ EP | Δ prebis | Δ bis | Def | EP | Guide |
|---|---|---|---|---|---|---|---|
| 440 set | Armplates of Dominion (278685) | +18.5 | +28.2 | +8.7 |  | 75 | — |
| 2 | Bearclaw Bracers (278322) | +6.3 | +10.0 | +2.7 |  | 56 | — |
| 3 | Vambraces of Bound Spirit (278445) | +5.7 | +7.4 | +4.0 | 4 | 54 | — |
| 4 | Bracers of Borrowed Power (280211) | +4.6 | +6.9 | +2.2 |  | 54 | — |
| 5 | Dream Prison Shackles (278507) | +3.0 | +1.1 | +4.9 | 5 | 47 | — |
| 6 | Bracers of Royal Authority (278549) | +1.3 | +2.6 | +0.0 |  | 50 | — |
| 7 | Wristguards of Heroism (226865) | -2.4 | +0.0 | -4.8 | 3 | 47 | BiS |
| 8 | Vigorsteel Vambraces (13951) | -4.4 | -3.0 | -5.9 |  | 43 | — |
| 9 | Gargantuan Wristguards (280010) | -9.0 | -9.8 | -8.2 |  | 38 | Great |
| 10 | Spike Crested Bracers (280061) | -10.3 | -12.3 | -8.3 |  | 36 | Option |
| 11 | Vambraces of the Sadist (13400) | -12.2 | -9.7 | -14.8 |  | 39 | Good |
| 12 | Battleborn Armbraces (12936) | -22.5 | -25.4 | -19.6 |  | 27 | Offensive BiS |
| cut | Astral Bindings (278300) | -3.2 | +3.5 | -9.9 | 6 | 54 | — |
| cut | Bracers of Heroism (226863) | -3.4 | -0.7 | -6.1 |  | 47 | — |
| cut | Berserker Bracers (19580) | -5.9 | -3.2 | -8.6 |  | 44 | — |
| cut | Kindred Bands (278499) | -7.0 | -9.8 | -4.2 |  | 39 | — |
| cut | Fel Hardened Bracers (18754) | -8.3 | -6.3 | -10.3 | 3 | 42 | — |
| cut | Bracers of Valor (16735) | -8.3 | -4.7 | -11.9 | 2 | 41 | — |
| cut | Deepwell Armguards (278657) | -10.4 | -9.1 | -11.8 |  | 40 | — |
| cut | Black Steel Bindings (22205) | -10.6 | -7.8 | -13.4 |  | 40 | — |
| cut | Lightforge Bracers (16722) | -12.9 | -10.3 | -15.6 |  | 38 | — |
| cut | Gordok Bracers of Power (18533) | -12.9 | -9.4 | -16.5 |  | 39 | — |
| cut | Sentinel's Wristguards (250582) | -15.4 | -13.8 | -17.1 | 8 | 35 | — |
| cut | Demon Howl Wristguards (18394) | -18.1 | -14.3 | -22.0 |  | 33 | — |
| cut | Warder's Wristguards (250583) | -19.5 | -17.9 | -21.1 | 8 | 31 | — |
| cut | Iron-Wrought Cuffs (287023) | -22.1 | -20.6 | -23.6 | 8 | 29 | — |
| cut | Magistrate's Cuffs (18726) | -27.0 | -24.3 | -29.6 | 7 | 25 | — |
| cut | Berserker Shackles (274600) | -40.9 | -39.4 | -42.3 | 6 | 14 | — |

## Hands

| # | Item | Avg Δ EP | Δ prebis | Δ bis | Def | EP | Guide |
|---|---|---|---|---|---|---|---|
| 440 set | Handguards of Glory (280905) | +10.0 | +19.8 | +0.2 | 10 | 78 | — |
| 2 | Gauntlets of Glory (280899) | +27.9 | +36.4 | +0.0 |  | 97 | — |
| 3 | Gauntlets of Glory (273945) | +16.0 | +23.8 | -11.4 |  | 86 | — |
| 4 | Chillhowl's Dominion (279493) | +12.4 | +23.7 | +1.1 | 6 | 68 | — |
| 5 | Stronghold Gauntlets (12639) | -11.4 | +0.3 | -23.1 |  | 59 | Option |
| 6 | Handguards of Heroism (226870) | -11.7 | +0.0 | -23.5 | 5 | 60 | BiS |
| 7 | Gauntlets of Heroism (226861) | -14.0 | -1.9 | -26.0 |  | 61 | Offensive BiS |
| 8 | Boneclenched Gauntlets (14525) | -15.1 | -3.4 | -26.9 | 7 | 58 | — |
| 9 | Reiver Claws (13162) | -16.1 | -3.3 | -28.9 |  | 58 | Great |
| 10 | Octofinger Gauntlets (280086) | -23.6 | -15.5 | -31.8 |  | 46 | Good |
| 11 | Edgemaster's Handguards (14551) | -48.8 | -33.7 | -64.0 |  | 36 | Offensive BiS |
| 12 | Gloves of Holy Might (867) | -63.0 | -54.2 | -71.8 |  | 15 | BiS vs Undead |
| cut | Huntmaster's Gauntlets (278277) | +11.1 | +28.5 | -6.3 |  | 91 | — |
| cut | Great-Horn Gauntlets (278537) | +3.5 | +10.7 | -3.7 |  | 72 | — |
| cut | Suffocating Gauntlets (278418) | +1.0 | +13.9 | -12.0 | 7 | 72 | — |
| cut | Talons of the Iron Raven (279503) | -0.2 | +23.3 | -23.7 | 7 | 87 | — |
| cut | Handguards of Glory (273949) | -1.7 | +9.1 | -12.6 | 8 | 67 | — |
| cut | Mooncrusher Handguards (278924) | -5.6 | +13.6 | -24.7 | 8 | 76 | — |
| cut | Heavy Thorium Gauntlets (279264) | -6.0 | +6.1 | -18.0 | 12 | 65 | — |
| cut | Venomclasp Gauntlets (278938) | -10.7 | +2.6 | -24.0 |  | 62 | — |
| cut | Gloves of Bitter Service (278464) | -16.6 | -6.3 | -26.9 | 10 | 59 | — |
| cut | Force Imbued Gauntlets (18383) | -18.7 | -9.8 | -27.6 | 7 | 52 | — |
| cut | Sentinel's Gloves (250552) | -18.7 | -6.5 | -30.9 | 11 | 53 | — |
| cut | Stonegrip Gauntlets (13072) | -19.2 | -7.1 | -31.3 | 10 | 52 | — |
| cut | Deathbone Gauntlets (14622) | -20.0 | -12.3 | -36.5 | 10 | 47 | — |
| cut | Backusarian Gauntlets (12637) | -20.3 | -9.1 | -31.5 | 7 | 53 | — |
| cut | Gauntlets of Valor (16737) | -22.1 | -9.3 | -34.8 | 4 | 52 | — |
| cut | Warder's Gloves (250553) | -24.4 | -12.2 | -36.7 | 11 | 47 | — |
| cut | Fists of Phalanx (11745) | -26.6 | -12.7 | -40.6 |  | 50 | — |

## Waist

| # | Item | Avg Δ EP | Δ prebis | Δ bis | Def | EP | Guide |
|---|---|---|---|---|---|---|---|
| 440 set | Fallen World Girdle (278926) | +12.5 | +19.0 | +6.0 | 9 | 77 | — |
| 2 | Shattering Star Girdle (278303) | +6.4 | +12.7 | +0.0 |  | 73 | — |
| 3 | Belt of Fallen Kingdoms (278513) | -1.1 | +7.0 | -9.3 | 7 | 66 | — |
| 4 | Rootbound Girdle (278240) | -6.6 | -3.3 | -9.9 | 6 | 56 | — |
| 5 | Waistguard of the Inexorable (278944) | -7.3 | +1.5 | -16.1 |  | 63 | — |
| 6 | Valiant's Waistguard (272403) | -8.1 | +0.0 | -16.2 |  | 62 | BiS |
| 7 | Frost Giant Belt (279517) | -8.2 | +1.2 | -17.7 |  | 63 | — |
| 8 | Handcrafted Mastersmith Girdle (13502) | -8.3 | +0.8 | -17.5 |  | 60 | Option |
| 9 | Waistguard of Heroism (226866) | -8.7 | -0.5 | -16.9 | 7 | 60 | Good |
| 10 | Brigam Girdle (13142) | -9.8 | -6.8 | -12.8 |  | 56 | Great |
| 11 | Girdle of the Drowned (278424) | -9.9 | -6.9 | -12.9 |  | 55 | — |
| 12 | Girdle of Extracted Answers (276742) | -18.1 | -9.0 | -27.2 |  | 47 | Offensive BiS |
| cut | Belt of Heroism (226864) | -11.4 | -2.0 | -20.7 |  | 59 | — |
| cut | Warbelt of the Wildlord (279497) | -12.3 | -8.0 | -16.5 |  | 56 | — |
| cut | Primeval Beast Girdle (278393) | -14.0 | -6.2 | -21.8 | 8 | 54 | — |
| cut | Stonewall Girdle (11703) | -16.7 | -7.4 | -26.0 | 4 | 53 | — |
| cut | Belt of Valor (16736) | -17.0 | -8.6 | -25.3 | 6 | 52 | — |
| cut | Darklash Girdle (278951) | -17.1 | -10.1 | -24.1 |  | 54 | — |
| cut | Clutchlord's Support (275626) | -18.6 | -9.9 | -27.2 |  | 52 | — |
| cut | Sentinel's Waistguard (250572) | -19.7 | -11.5 | -27.9 | 10 | 50 | — |
| cut | Deathbone Girdle (14620) | -19.8 | -16.0 | -32.5 | 9 | 45 | — |
| cut | Cord of Ancient Burden (278497) | -20.9 | -13.7 | -28.0 | 12 | 49 | — |
| cut | Winterhide Cinch (278616) | -21.1 | -4.7 | -37.6 |  | 58 | — |
| cut | Rainbow Girdle (13384) | -24.1 | -14.9 | -33.3 |  | 46 | — |
| cut | Warder's Waistguard (250573) | -27.7 | -19.7 | -35.8 | 10 | 42 | — |
| cut | Bloodmail Belt (14614) | -31.3 | -22.1 | -40.5 |  | 41 | — |
| cut | Blackmaw Chain Belt (280067) | -31.4 | -21.9 | -40.8 |  | 39 | — |
| cut | Atal'alarion's Tusk Ring (10798) | -32.9 | -24.1 | -41.6 |  | 42 | — |
| cut | Nagmara's Whipping Belt (11866) | -43.0 | -34.7 | -51.3 | 9 | 30 | — |

## Legs

| # | Item | Avg Δ EP | Δ prebis | Δ bis | Def | EP | Guide |
|---|---|---|---|---|---|---|---|
| 440 set | Talusguard Legplates (278920) | +10.3 | +26.2 | -5.6 | 9 | 109 | — |
| 2 | Legplates of Glory (280901) | +23.8 | +22.1 | +6.0 |  | 107 | — |
| 3 | Mortal King Legguards (278486) | +22.0 | +44.0 | +0.0 |  | 131 | — |
| 4 | Legplates of Glory (273944) | +6.6 | +6.7 | -13.0 |  | 91 | — |
| 5 | Azerothium Legplates (279265) | +1.5 | +16.1 | -13.1 |  | 101 | — |
| 6 | Legguards of Glory (280907) | -0.5 | +12.8 | -13.7 | 12 | 97 | — |
| 7 | Legguards of Heroism (226868) | -2.9 | +12.9 | -18.7 | 7 | 97 | Good |
| 8 | Cloudkeeper Legplates (14554) | -6.5 | +8.8 | -21.8 |  | 90 | — |
| 9 | Legplates of Valor (16732) | -12.4 | +4.3 | -29.0 |  | 89 | — |
| 10 | Legplates of Reinforced Crystal (280024) | -20.6 | -4.0 | -37.1 |  | 83 | Good |
| 11 | Handcrafted Mastersmith Leggings (13498) | -23.2 | +0.0 | -46.4 |  | 89 | BiS |
| 12 | Legplates of Vigilance (22328) | -24.4 | -13.7 | -35.0 | 15 | 71 | Option |
| cut | Legplates of Predatory Instinct (278411) | -9.6 | +3.2 | -22.4 |  | 89 | — |
| cut | Legguards of the Last Stand (278267) | -13.1 | +3.6 | -29.8 | 10 | 87 | — |
| cut | Legguards of Glory (273948) | -16.5 | -3.2 | -29.8 | 10 | 81 | — |
| cut | Legplates of Heroism (226859) | -19.8 | -3.0 | -36.6 |  | 83 | — |
| cut | Greatbear Legguards (278958) | -22.0 | -1.5 | -42.4 | 10 | 88 | — |
| cut | Enchanted Thorium Leggings (12619) | -22.6 | -5.9 | -39.3 | 8 | 79 | — |
| cut | Wraithplate Leggings (18690) | -22.8 | -5.7 | -39.8 |  | 77 | — |
| cut | Expeditionary Legplates (279901) | -23.5 | -7.0 | -39.9 | 8 | 79 | — |
| cut | Eldritch Reinforced Legplates (18380) | -25.8 | -8.6 | -43.0 |  | 78 | — |
| cut | Deathbone Legguards (14623) | -29.9 | -18.5 | -50.1 | 13 | 66 | — |
| cut | Dusksong Dungarees (278294) | -29.9 | -7.4 | -52.5 |  | 82 | — |
| cut | Warmaster Legguards (12935) | -31.0 | -16.2 | -45.9 |  | 70 | — |
| cut | Lightforge Legplates (16728) | -32.2 | -14.5 | -50.0 |  | 73 | — |
| cut | Lavacrest Leggings (11802) | -38.6 | -21.0 | -56.1 |  | 68 | — |
| cut | Leggings of Forgotten Duty (278248) | -39.3 | -20.3 | -58.3 | 14 | 70 | — |
| cut | Legplates of the Eternal Guardian (11927) | -50.2 | -33.3 | -67.1 | 15 | 53 | — |

## Feet

| # | Item | Avg Δ EP | Δ prebis | Δ bis | Def | EP | Guide |
|---|---|---|---|---|---|---|---|
| 440 set | Sabatons of Glory (280906) | +17.8 | +35.6 | +0.0 | 10 | 94 | — |
| 2 | Greaves of Glory (280900) | +17.8 | +19.7 | -3.5 |  | 79 | — |
| 3 | Earthshaker Sabatons (278961) | +14.8 | +37.3 | -7.7 |  | 97 | — |
| 4 | Greaves of Glory (273947) | +5.2 | +7.3 | -16.5 |  | 67 | — |
| 5 | Sabatons of Glory (273951) | +4.7 | +23.1 | -13.7 | 8 | 82 | — |
| 6 | Sabatons of Heroism (226871) | +3.1 | +13.6 | -7.3 | 3 | 71 | Great |
| 7 | Monolith Sabatons (278439) | +0.6 | +10.2 | -9.0 | 10 | 68 | — |
| 8 | Battleboots of Heroism (226857) | -0.2 | +9.9 | -10.2 |  | 69 | — |
| 9 | Ribsteel Footguards (13259) | -7.8 | +6.5 | -22.1 |  | 64 | Good |
| 10 | Grimy Metal Boots (18521) | -15.1 | +0.4 | -30.5 |  | 58 | Option |
| 11 | Sapphiron's Scale Boots (13070) | -15.2 | +0.5 | -30.8 |  | 59 | Good |
| 12 | Furbolg Berserker's Boots (287033) | -22.9 | +0.0 | -45.8 |  | 62 | BiS |
| cut | Rootbreaker Boots (278214) | -2.3 | +13.0 | -17.7 |  | 71 | — |
| cut | Depleted Thorium Sabatons (279263) | -4.4 | +9.9 | -18.7 |  | 68 | — |
| cut | Crystal Encrusted Greaves (20710) | -10.6 | +3.6 | -24.7 | 5 | 62 | — |
| cut | Boots of Valor (16734) | -11.0 | +4.3 | -26.2 | 2 | 62 | — |
| cut | Master Cannoneer Boots (13381) | -11.6 | +2.7 | -25.9 |  | 61 | — |
| cut | Broodweaver's Sabatons (279496) | -15.5 | -1.3 | -29.7 |  | 58 | — |
| cut | Corpselight Greaves (14537) | -15.5 | -1.1 | -29.9 |  | 58 | — |
| cut | Direclaw Greaves (278459) | -16.3 | +0.1 | -32.8 |  | 60 | — |
| cut | Lightforge Boots (16725) | -17.0 | -1.8 | -32.2 |  | 57 | — |
| cut | Deathbone Sabatons (14621) | -22.3 | -11.5 | -41.9 | 10 | 47 | — |
| cut | Sentinel's Sabatons (250562) | -22.5 | -7.5 | -37.6 | 9 | 52 | — |
| cut | Shalehusk Boots (11787) | -23.0 | -8.5 | -37.5 |  | 49 | — |
| cut | Death Knight Sabatons (18692) | -25.9 | -10.6 | -41.2 |  | 49 | — |
| cut | Sentinel's Boots (250547) | -28.9 | -13.6 | -44.2 | 9 | 45 | — |
| cut | Warder's Sabatons (250563) | -29.9 | -14.7 | -45.0 | 9 | 44 | — |
| cut | Warder's Boots (250548) | -33.6 | -18.2 | -49.0 | 9 | 41 | — |

## Neck

| # | Item | Avg Δ EP | Δ prebis | Δ bis | Def | EP | Guide |
|---|---|---|---|---|---|---|---|
| 440 set | Great Bear's Mark (278323) | +12.2 | +27.5 | -3.1 | 5 | 49 | — |
| 2 | Gorget of Remorse (278475) | +15.8 | +31.7 | +0.0 |  | 51 | — |
| 3 | Locket of Forbidden Love (279498) | +11.3 | +25.1 | -2.6 |  | 48 | — |
| 4 | Hunter's Trophy (278980) | -0.2 | +6.7 | -7.0 |  | 20 | — |
| 5 | Oath of Elune (278538) | -1.3 | +7.0 | -9.5 | 5 | 28 | — |
| 6 | Amulet of the Darkmoon (19491) | -3.0 | +4.2 | -10.3 |  | 28 | BiS |
| 7 | Horn of Ve'han (275736) | -7.4 | +0.0 | -14.8 | 5 | 14 | Great |
| 8 | Beads of Ogre Might (22150) | -8.0 | +0.6 | -16.6 |  | 15 | Great |
| 9 | Will of the Martyr (17044) | -11.7 | -3.3 | -20.2 |  | 20 | Good |
| 10 | Anastari Heirloom (18728) | -13.6 | -5.2 | -22.0 |  | 17 | — |
| 11 | Mark of Fordring (15411) | -19.4 | -11.0 | -27.8 |  | 13 | Great |
| 12 | Medallion of Grand Marshal Morris (13091) | -21.0 | -13.0 | -28.9 | 10 | 11 | Option |
| cut | Onyxia Tooth Pendant (18404) | -2.0 | +6.5 | -10.6 |  | 20 | — |
| cut | Riptide Pendant (278933) | -2.3 | +6.6 | -11.1 |  | 28 | — |
| cut | Eskhandar's Collar (18205) | -4.5 | +3.9 | -13.0 |  | 26 | — |
| cut | Artifact Seeker's Pendant (277202) | -6.1 | +2.1 | -14.3 |  | 26 | — |
| cut | Conqueror's Medallion (12059) | -9.1 | -0.5 | -17.7 |  | 22 | — |
| cut | Shockseed Amulet (278546) | -9.1 | -0.7 | -17.5 |  | 21 | — |
| cut | Whisperchain Amulet (278453) | -9.1 | -0.7 | -17.5 |  | 21 | — |
| cut | Dragon's Blood Necklace (10711) | -10.2 | -2.3 | -18.2 |  | 20 | — |
| cut | Woven Ivy Necklace (19159) | -12.4 | -3.7 | -21.0 |  | 20 | — |
| cut | Mark of Captivity (287024) | -13.5 | -4.9 | -22.0 | 5 | 18 | — |
| cut | Lifeblood Amulet (9641) | -14.2 | -5.8 | -22.6 |  | 17 | — |
| cut | Imperial Jewel (11933) | -14.2 | -5.2 | -23.3 |  | 18 | — |
| cut | Chain of the Corruptor (275004) | -14.6 | -5.8 | -23.3 |  | 16 | — |
| cut | Emberfury Talisman (12929) | -15.8 | -6.8 | -24.8 |  | 15 | — |
| cut | Abomination Chain (274385) | -17.1 | -8.9 | -25.4 | 3 | 14 | — |
| cut | Ghostshard Talisman (7731) | -17.7 | -8.7 | -26.7 |  | 14 | — |
| cut | Verek's Collar (11755) | -17.9 | -10.5 | -25.4 | 3 | 14 | — |
| cut | Evil Eye Pendant (18381) | -21.3 | -14.2 | -28.4 | 7 | 11 | — |
| cut | Talisman of Evasion (13177) | -24.7 | -18.2 | -31.2 | 6 | 7 | — |

## Rings

| # | Item | Avg Δ EP | Δ prebis | Δ bis | Def | EP | Guide |
|---|---|---|---|---|---|---|---|
| 440 set | Basaltus' Seal (278269) | +15.9 | +17.6 | +14.3 | 6 | 42 | — |
| 440 set | Warden's Signet of Vigilance (275984) | +11.6 | +24.0 | -0.8 | 8 | 46 | — |
| 3 | Ring of Root and Star (278506) | +11.2 | +21.1 | +1.3 | 4 | 47 | — |
| 4 | The Uncertain Circle (278945) | +10.3 | +20.5 | -0.0 |  | 44 | — |
| 5 | Myrmidon's Signet (2246) | +0.1 | +5.2 | -5.1 |  | 30 | Good |
| 6 | Band of Flesh (13373) | -1.8 | +3.6 | -7.3 |  | 27 | Option |
| 7 | Cutthroat's Signet (272408) | -4.6 | +0.0 | -9.3 |  | 17 | Great |
| 8 | Zarmok's Plated Signet (275000) | -6.4 | -2.0 | -10.8 |  | 19 | — |
| 9 | Venomvessel Ring (280015) | -7.5 | -2.1 | -12.9 |  | 13 | Option |
| 10 | Blackstone Ring (17713) | -10.8 | -5.0 | -16.6 |  | 13 | Great |
| 11 | Magni's Will (12548) | -11.9 | -7.1 | -16.6 |  | 20 | Great |
| 12 | Painweaver Band (13098) | -12.2 | -7.4 | -16.9 |  | 20 | Great |
| cut | Gloomrunner's Ring (278426) | +8.4 | +12.9 | +3.9 |  | 23 | — |
| cut | Watcher's Signet of Vigilance (275980) | +8.0 | +20.4 | -4.5 | 8 | 43 | — |
| cut | Nordrassil's Ward (279518) | +6.2 | +10.2 | +2.2 | 8 | 34 | — |
| cut | Warden's Signet of Ferocity (275981) | +5.1 | +10.3 | +0.0 |  | 27 | — |
| cut | Tracker's Signet of Vigilance (275975) | +4.5 | +15.7 | -6.7 | 7 | 40 | — |
| cut | Band of Fallen Ambition (280212) | +2.0 | +6.7 | -2.8 |  | 18 | — |
| cut | Watcher's Signet of Ferocity (275976) | +1.3 | +6.5 | -3.8 |  | 23 | — |
| cut | Ring of Last Light (278311) | +1.1 | +6.4 | -4.2 |  | 25 | — |
| cut | Initiate's Signet of Vigilance (275971) | -1.9 | +10.0 | -13.9 | 6 | 35 | — |
| cut | Ouroboros Ring (260216) | -3.1 | +2.7 | -8.8 |  | 26 | — |
| cut | Band of the Ogre King (18522) | -7.1 | -1.6 | -12.5 |  | 24 | — |
| cut | Band of the Steadfast Hero (22331) | -8.2 | -5.3 | -11.0 | 7 | 20 | — |
| cut | Ezra's Seal of Authenticity (276396) | -8.6 | -5.3 | -11.9 | 3 | 21 | — |
| cut | Ring of Awareness (272409) | -11.2 | -7.5 | -15.0 | 9 | 19 | — |
| cut | Gordok Nose Ring (18464) | -11.8 | -5.9 | -17.8 |  | 19 | — |
| cut | Ring of Violet Diamonds (278921) | -12.2 | +1.2 | -25.6 |  | 28 | — |
| cut | Magma Forged Band (22255) | -12.5 | -8.3 | -16.7 |  | 19 | — |

## Trinkets

| # | Item | Avg Δ EP | Δ prebis | Δ bis | Def | EP | Guide |
|---|---|---|---|---|---|---|---|
| 440 set | Seed of Eternity (278208) | -5.9 | -2.5 | -9.2 | 10 | 15 | — |
| 440 set | The Lion Horn of Stormwind (14557) | -6.8 | -3.2 | -10.4 | 8 | 3 | Good |
| 3 | Royal Seal of Eldre'Thalas (18466) | +4.1 | +8.1 | +0.0 |  | 22 | Great |
| 4 | Adaptive Combat Assistant (272437) | -12.0 | +0.0 | -24.0 |  | 24 | BiS |
| 5 | Blackhand's Breadth (13965) | -12.0 | -7.2 | -16.8 |  | 0 | Good |
| 6 | Scalding Flamehoof (280074) | -12.6 | -8.6 | -16.7 |  | 9 | — |
| 7 | Hand of Justice (11815) | -13.4 | -11.5 | -15.4 |  | 3 | Good |
| 8 | Heart of Wyrmthalak (22321) | -15.3 | -11.0 | -19.6 |  | 0 | Great |
| 9 | Darkmoon Card: Maelstrom (19289) | -15.4 | -11.5 | -19.2 |  | 0 | Great |
| 10 | Behemoth Bones (280065) | -17.3 | -11.8 | -22.8 |  | 9 | Good |
| 11 | Defender's Grip Stabilizer (272440) | -17.9 | -14.4 | -21.4 | 13 | 4 | Good |
| 12 | Force of Will (11810) | -19.5 | -16.2 | -22.8 | 4 | 1 | Option |
| cut | The Hanging Thread (278939) | -1.4 | +4.2 | -7.0 |  | 20 | — |
| cut | Right Tusk of Umbrinoth (280573) | -6.6 | +6.4 | -19.6 |  | 24 | — |
| cut | Shen'dralar Relic (277559) | -10.5 | -4.8 | -16.1 |  | 10 | — |
| cut | Rune of Perfection (21565) | -11.6 | -5.9 | -17.2 |  | 9 | — |
| cut | Rune of Duty (21567) | -11.6 | -6.0 | -17.3 |  | 9 | — |
| cut | Counterattack Lodestone (18537) | -14.7 | -9.2 | -20.2 |  | 8 | — |
| cut | Onyxia Blood Talisman (18406) | -16.0 | -12.5 | -19.5 | 8 | 5 | — |
| cut | Emblem of Slamming (275009) | -18.9 | -13.3 | -24.4 |  | 4 | — |
| cut | Gill's Gills (286646) | -19.4 | -13.8 | -24.9 |  | 3 | — |
| cut | Lucky Shovelnose Tuft (280060) | -19.4 | -16.0 | -22.8 |  | 7 | — |
| cut | Fingerbreaker Stamp (276743) | -20.6 | -16.8 | -24.3 | 6 | 2 | — |
| cut | Vigilance Charm (18370) | -25.2 | -20.6 | -29.9 |  | 6 | — |

## One-handed

| # | Item | Avg Δ EP | Δ prebis | Δ bis | Def | EP | Guide |
|---|---|---|---|---|---|---|---|
| 440 set | Stormwraith's Talon (278220) | +15.0 | +23.0 | +6.9 |  | 115 | — |
| 2 | Ironfoe (11684) | +0.6 | +0.0 | +1.2 |  | 61 | BiS |
| 3 | Hammer of the Vesper (18683) | -10.8 | -8.2 | -13.4 |  | 75 | — |
| 4 | Persuader (22384) | -10.9 | -11.8 | -10.1 |  | 70 | Great |
| 5 | Krol Blade (2244) | -14.6 | -11.5 | -17.7 |  | 73 | Good |
| 6 | Cinderedge Crescent (280029) | -15.6 | -12.7 | -18.5 |  | 76 | Option |
| 7 | Scaleguard Scimitar (280022) | -16.2 | -14.7 | -17.7 |  | 80 | Great |
| 8 | Thrash Blade (17705) | -19.4 | -19.0 | -19.8 |  | 49 | Good |
| 9 | Felstriker (12590) | -20.5 | -22.0 | -19.0 |  | 64 | Great |
| 10 | Dal'Rend's Sacred Charge (12940) | -22.6 | -19.2 | -25.9 |  | 66 | Great |
| 11 | Iceblade Hacker (13952) | -26.4 | -24.3 | -28.5 |  | 57 | Great |
| 12 | Talon of Tor'Rel (280012) | -30.4 | -30.0 | -30.8 |  | 68 | Good |
| 13 | Mirah's Song (15806) | -34.6 | -33.6 | -35.7 |  | 67 | Great |
| cut | Quel'Serrar (18348) | +3.6 | +4.2 | +3.1 |  | 87 | — |
| cut | Amalgamation Splitter (280207) | +2.0 | +4.1 | +0.0 |  | 90 | — |
| cut | Deepscar Knucklebreaker (278555) | +1.0 | +0.9 | +1.0 |  | 85 | — |
| cut | Dreadmire Hatchet (278227) | -1.3 | -1.0 | -1.6 |  | 87 | — |
| cut | Greenhammer (279261) | -2.2 | -3.9 | -0.5 |  | 84 | — |
| cut | Ironwood Blade (279259) | -2.5 | -3.4 | -1.6 |  | 85 | — |
| cut | Sacred Glade Talwar (278447) | -3.6 | -3.5 | -3.7 |  | 89 | — |
| cut | Beastbreaker (278222) | -7.6 | -5.9 | -9.2 |  | 85 | — |
| cut | Willey's Back Scratcher (22404) | -11.8 | -9.1 | -14.5 |  | 74 | — |
| cut | Timeworn Mace (18376) | -14.2 | -12.0 | -16.5 |  | 77 | — |
| cut | Edge of Obsession (278670) | -14.9 | -14.5 | -15.2 |  | 87 | — |
| cut | Scarlet Malice (276398) | -20.1 | -16.4 | -23.8 |  | 71 | — |
| cut | Greatflank Flayer (281587) | -23.2 | -19.5 | -27.0 | 3 | 72 | — |
| cut | Well Balanced Axe (18347) | -25.1 | -25.1 | -25.1 |  | 72 | — |
| cut | Hedgecutter (18498) | -25.5 | -23.6 | -27.5 |  | 71 | — |
| cut | Fist of the Damned (10804) | -35.9 | -34.0 | -37.9 | 2 | 51 | — |
| cut | Ardent Custodian (868) | -36.1 | -32.7 | -39.6 | 5 | 54 | — |

## Shields

| # | Item | Avg Δ EP | Δ prebis | Δ bis | Def | EP | Guide |
|---|---|---|---|---|---|---|---|
| 440 set | Bulwark of Lost Seasons (278216) | +17.8 | +27.8 | +7.7 | 8 | 238 | — |
| 2 | Crystalline Rampart (278658) | +3.9 | +8.1 | -0.3 |  | 234 | — |
| 3 | Evergreen Shield (279262) | -4.9 | +3.9 | -13.7 |  | 230 | — |
| 4 | Barrow Bastion (278992) | -7.3 | +0.6 | -15.3 | 6 | 226 | — |
| 5 | Intricately Runed Shield (18696) | -36.1 | -25.9 | -46.2 |  | 204 | Great |
| 6 | Avalanchion's Stony Hide (18673) | -40.8 | -29.9 | -51.7 |  | 199 | Great |
| 7 | Bloodfur Bulwark (280063) | -46.2 | -35.3 | -57.2 |  | 195 | Great |
| 8 | Sacred Protector (16998) | -46.5 | -35.1 | -57.8 |  | 195 | — |
| 9 | Skullflame Shield (1168) | -47.0 | -35.1 | -58.9 |  | 188 | — |
| 10 | Barrier Shield (18499) | -47.1 | -36.6 | -57.5 |  | 194 | Good |
| 11 | Draconian Deflector (12602) | -48.3 | -36.5 | -60.1 | 10 | 192 | Option |
| 12 | Blackskull Shield (1169) | -71.0 | -51.3 | -90.6 |  | 183 | Offensive BiS |
| cut | Darrowshire Strongguard (14002) | -48.9 | -36.8 | -61.0 | 5 | 191 | — |
| cut | Dreadguard's Protector (18756) | -49.7 | -38.2 | -61.2 |  | 194 | — |
| cut | Petrified Bark Shield (18352) | -51.1 | -40.7 | -61.5 |  | 192 | — |
| cut | Argent Defender (13243) | -52.9 | -40.9 | -65.0 |  | 190 | — |
| cut | Burrow Barricade (274418) | -53.2 | -41.5 | -64.9 |  | 189 | — |
| cut | Draconian Aegis of the Legion (22336) | -54.7 | -43.3 | -66.0 |  | 188 | — |
| cut | Husk of Nerub'enkan (13529) | -55.1 | -43.3 | -67.0 | 2 | 186 | — |
| cut | Raptorscale Bulwark (280014) | -55.5 | -45.5 | -65.4 |  | 189 | — |
| cut | Rattlecage Buckler (14528) | -58.5 | -47.0 | -70.0 |  | 185 | — |
| cut | Antique Bulwark (281637) | -58.6 | -45.6 | -71.6 | 8 | 184 | — |
| cut | Crest of Supremacy (10835) | -67.1 | -53.7 | -80.5 | 5 | 178 | — |
| cut | Putridus Wall (275864) | -95.3 | -81.3 | -109.2 | 5 | 156 | — |
| cut | Kresh's Back (13245) | -289.3 | -275.6 | -303.1 | 5 | 46 | — |

## Ranged

| # | Item | Avg Δ EP | Δ prebis | Δ bis | Def | EP | Guide |
|---|---|---|---|---|---|---|---|
| 440 set | Starlight Throwing Knives (278540) | +0.2 | +8.6 | -8.3 | 4 | 7 | — |
| 2 | Wraithfang Knives (278260) | +5.2 | +10.2 | +0.1 |  | 11 | — |
| 3 | Crystalstring Hornbow (278666) | +5.1 | +10.1 | +0.0 |  | 11 | — |
| 4 | Deep Jungle Rifle (280020) | +1.5 | +10.9 | -7.9 |  | 10 | Great |
| 5 | Outrunner's Bow (19562) | -0.6 | +8.5 | -9.7 |  | 14 | — |
| 6 | Carapace Spine Crossbow (18738) | -1.2 | +7.7 | -10.0 |  | 13 | — |
| 7 | Gorewood Bow (16996) | -1.2 | +7.4 | -9.9 |  | 13 | Good |
| 8 | Ankle Slicers (284587) | -1.3 | +7.6 | -10.1 |  | 14 | — |
| 9 | Blackcrow (12651) | -4.8 | +2.8 | -12.5 |  | 2 | Good |
| 10 | Truesight Rifle (280083) | -5.3 | +3.2 | -13.8 |  | 10 | Good |
| 11 | Satyr's Bow (18323) | -6.0 | +0.0 | -11.9 |  | 1 | BiS |
| 12 | Precisely Calibrated Boomstick (2100) | -8.1 | +0.2 | -16.5 |  | 7 | Option |
| cut | Willey's Portable Howitzer (13380) | -1.8 | +7.1 | -10.6 |  | 13 | — |
| cut | Eaglehorn Long Bow (13023) | -3.4 | +4.0 | -10.8 |  | 10 | — |
| cut | Outrunner's Bow (19563) | -3.9 | +5.2 | -13.0 |  | 11 | — |
| cut | Dragonslayer's Javelin (228165) | -4.2 | +4.3 | -12.7 |  | 11 | — |
| cut | Flawless Arcanite Rifle (16007) | -4.4 | +4.4 | -13.3 |  | 10 | — |
| cut | Heartseeking Crossbow (13040) | -4.5 | +3.5 | -12.5 |  | 10 | — |
| cut | Gutcutter Hatchet (274643) | -5.3 | +3.0 | -13.6 |  | 10 | — |
| cut | Ogre Toothpick Shooter (18482) | -5.7 | +2.7 | -14.2 |  | 9 | — |
| cut | Baelog's Shortbow (9400) | -6.1 | +2.3 | -14.5 |  | 9 | — |
| cut | Malgen's Long Bow (22318) | -6.1 | +2.2 | -14.4 |  | 9 | — |
| cut | Frosty Blunderbuss (274604) | -8.2 | +0.1 | -16.5 |  | 7 | — |
| cut | Ironweaver (13137) | -9.4 | -1.5 | -17.2 | 3 | 6 | — |
| cut | Hi-Tech Supergun (9487) | -14.7 | -6.2 | -23.2 | 3 | 1 | — |
