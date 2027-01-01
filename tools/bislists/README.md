# bislists: BiS lists from WoWSims sims

`build.py` rebuilds a BiS Tracker spec list in `BisTracker/Seed.lua` from
[WoWSims Forever](https://github.com/wowsims/forever) sims, so each slot is
ordered by what sims best instead of by one guide's opinion.

## Arms and Fury: raid and pre-raid lists

`stages.py` builds two lists per spec, `Arms` and `Arms pre-raid` (Fury the same), because an item that wins in pre-raid gear can lose in raid gear:

1. **Candidates** per slot: the Wowhead guide's items (`guides.json`, with their tiers), the items in WoWSims' gear sets, the best `--pool` by EP and the best `--dungeon-pool` 5-man boss drops. PvP and battleground gear is left out. The pre-raid list also leaves out raid drops, crafted copies of raid tier (they need disenchanted raid loot) and the Onyxia head rewards.
2. **Best set**: start from WoWSims' own set for that stage and replace anything left out above. Then swap in whatever sims better, including several pieces of one item set together, until nothing does.
3. **Order**: every item is simmed in that best set; the label is the DPS lost against it. Rings and trinkets count with the better partner from the set.
4. Items with no source in the WoWSims data stay if the guide or a WoWSims set has them. Other strong ones are listed at the end of the report.

Every guide item in reach stays on the list. Update `guides.json` by hand when the guides change. Sim results are kept in `.cache/`, so a second run on the same WoWSims commit (say with `--apply`) is quick.

## Prot: what it does

For every slot section of the spec's list (Head, Neck, ... the weapon sections: Two-handed for Arms, One-handed and Off hand for Fury, One-handed and Shields for Prot, then Ranged). An item goes in one section only; a gear set's weapons go to the section of the slot they sit in:

1. **Candidates**: the items already on the list (the Wowhead guide items, and
   anything you added), the items in WoWSims' own gear sets for the spec, and
   the best `--pool` items by EP from the WoWSims item database (for Prot,
   also the `--def-pool` items with the most defense). Database
   items must be rare or better, level 60 or lower, from the current WoWSims
   phase (`CURRENT_PHASE` in `ui/sim/constants/other.ts`), usable by the class,
   without random suffixes, and not PvP or battleground-reputation gear
   (`Seed.EXCLUDE` items are always left out; battleground reputations include Darkspear Islands: Theramore Expeditionary Force and Darkspear Raiders).
2. **Sims**: each candidate is swapped into each base gear set (`--base`,
   default WoWSims' Pre-BiS and BiS sets for the spec) in place of that slot's
   item, keeping the slot's enchant, and simmed with the WoWSims preset
   talents, APL, consumables and full raid buffs against one default target.
   Rings and trinkets are simmed one at a time with the other ring or trinket
   slot empty, so two items that are both in the base set still get compared.
3. **Order**: each slot is sorted by the average gain over the base sets:
   for Prot that is WoWSims' own Protection measure, in EP:
   0.6 × the threat gain in Strength-for-threat terms + 1.15 × the TMI gain
   in Stamina-for-TMI terms (each base set is also simmed with +50 Strength
   and +50 Stamina to get those rates), the same blend WoWSims' Protection EP
   weights use.
   Every item that was already on the list stays (situational items, such as
   Undead trinkets, can't show their worth against the sim's target). New
   items are added only if they beat an item on the list, up to `--max` per
   slot. Items the sim can't run keep their place at the end of the slot.
   **Set bonuses**: items are simmed one at a time, which can't show a set
   bonus. So for every item set with candidates in two or more slots (rings
   and trinkets aside), the set's best candidate per slot is simmed together
   in each base set. Bonus = that gain minus the pieces' own gains, per base
   set (a base set already wearing the set shows little, since its pieces
   were already credited by the others breaking it), averaged and split
   evenly over the pieces. Every candidate piece of the set gets that share
   added, labelled `set +X.X`; the report has a Set bonuses table. Credit
   assumes you wear all the pieces simmed. `--no-sets` turns it off.
   **Dungeon picks**: each slot also gets the best `--dungeon-pool` (6) items
   by EP that a boss drops in a 5-man dungeon (WoWSims drop difficulty 1),
   rare or uncommon only (dungeon-boss epics are rare ~1% drops; there are no
   drop rates in the data). The best-simming one per slot (two for rings and
   trinkets) stays on the list, labelled `dungeon pick`; the addon shows it
   when you have nothing from the list for that slot. The report lists them.
4. **Defense target (Prot)**: 440 defense makes a level 63 boss unable to
   crit. With 300 base and +20 from Anticipation 5/5, gear needs 120. The
   script picks the best-scoring full set (sum of the slot gains) whose gear
   reaches that, or the most defense possible, and puts its items first in
   their slots, labelled `440 set`. Every item with defense is labelled
   `+N def`, so you can mix in what you own. `--defense` and
   `--talent-defense` change the target.
5. **Output**: with `--apply`, the spec's block in `Seed.lua` is rewritten.
   Tier labels read `sim best` or `sim -X.X DPS` / `sim -X.X EP` (behind the
   slot's best),
   then the guide's tier (`guide BiS`), `new pick`, or your own note. Drop
   sources for new items go into `Seed.SOURCES` between
   `-- bislists <List> begin/end` markers. The list's `version` goes up when
   the list changed; the addon then replaces saved copies of it once
   (`/bis restore` puts the old one back). Re-running on unchanged data
   changes nothing.
6. **Report**: `reports/<spec>.md` lists the defense set (Prot) and every
   candidate with its gain per base set, its defense, its EP and its guide tier, including the ones that were cut.

## Running it

From the repository root:

```bash
python3 tools/bislists/build.py --spec arms
```

```bash
python3 tools/bislists/build.py --spec arms --apply
```

```bash
python3 tools/bislists/build.py --spec fury --apply
```

```bash
python3 tools/bislists/build.py --spec prot --apply
```

Options: `--race Human` (default Tauren; racial weapon skills move weapon
rankings), `--base prebis,bis` (Prot only:
`prebis`, `bis` (Balanced sets), `prebis_off`, `bis_off` (Offensive sets)), `--iterations
3000`, `--pool 8`, `--max 12`, `--def-pool 5`, `--defense 440`, `--talent-defense 20`, `--wowsims PATH` (an existing checkout),
`--no-update` (don't `git pull` it).

It needs git, Go, `protoc` and `protoc-gen-go`
(`go install google.golang.org/protobuf/cmd/protoc-gen-go@latest`). The first
run clones WoWSims into `tools/bislists/.wowsims` (ignored by git), generates
its protobuf code, and Go downloads the toolchain WoWSims asks for. The sims
run in a Go test file (`bisswap_test.go.txt` for Arms, `bisswap_prot_test.go.txt`
for Prot) copied into the WoWSims checkout
for the run and removed after. Arms and Fury take about 10 to 15 minutes each
on 4 cores; Prot's ~520 sims at 4000 iterations take about 11.

Prot sims mirror WoWSims' Protection EP setup (`presetEpRequest` in
`sim/warrior/protection/ep_test.go`): its raid target, healing model, buffs,
debuffs and tank assignment, with the Balanced preset talents. Set bonuses
are not counted (items are swapped one at a time).

## Specs

`arms`, `fury` and `prot` are set up. Another spec needs an entry in `SPECS` in `build.py`
(its WoWSims gear sets, EP preset names, talents and APL) and a test harness
for its sim package.
