# bislists: BiS lists from WoWSims sims

`build.py` rebuilds a BiS Tracker spec list in `BisTracker/Seed.lua` from
[WoWSims Forever](https://github.com/wowsims/forever) sims, so each slot is
ordered by what sims best instead of by one guide's opinion.

## What it does

For every slot section of the spec's list (Head, Neck, ... Two-handed, Ranged):

1. **Candidates**: the items already on the list (the Wowhead guide items, and
   anything you added), the items in WoWSims' own gear sets for the spec, and
   the best `--pool` items by EP from the WoWSims item database. Database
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
3. **Order**: each slot is sorted by the average DPS gain over the base sets.
   Every item that was already on the list stays (situational items, such as
   Undead trinkets, can't show their worth against the sim's target). New
   items are added only if they beat an item on the list, up to `--max` per
   slot. Items the sim can't run keep their place at the end of the slot.
4. **Output**: with `--apply`, the spec's block in `Seed.lua` is rewritten.
   Tier labels read `sim best` or `sim -X.X DPS` (behind the slot's best),
   then the guide's tier (`guide BiS`), `new pick`, or your own note. Drop
   sources for new items go into `Seed.SOURCES` between
   `-- bislists <List> begin/end` markers. The list's `version` goes up when
   the list changed; the addon then replaces saved copies of it once
   (`/bis restore` puts the old one back). Re-running on unchanged data
   changes nothing.
5. **Report**: `reports/<spec>.md` lists every candidate with its DPS gain
   per base set, its EP and its guide tier, including the ones that were cut.

## Running it

From the repository root:

```bash
python3 tools/bislists/build.py --spec arms
```

```bash
python3 tools/bislists/build.py --spec arms --apply
```

Options: `--race Human` (default Orc; racial weapon skills move weapon
rankings), `--base prebis,bis` (any of `prebis`, `p1`, `bis`), `--iterations
3000`, `--pool 8`, `--max 12`, `--wowsims PATH` (an existing checkout),
`--no-update` (don't `git pull` it).

It needs git, Go, `protoc` and `protoc-gen-go`
(`go install google.golang.org/protobuf/cmd/protoc-gen-go@latest`). The first
run clones WoWSims into `tools/bislists/.wowsims` (ignored by git), generates
its protobuf code, and Go downloads the toolchain WoWSims asks for. The sims
run in a Go test file (`bisswap_test.go.txt`) copied into the WoWSims checkout
for the run and removed after. About 350 sims at 2000 iterations take 4
minutes on 4 cores.

## Specs

Only `arms` is set up. Another spec needs an entry in `SPECS` in `build.py`
(its WoWSims gear sets, EP preset names, talents and APL) and a test harness
for its sim package.
