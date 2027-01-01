# bislists: BiS lists from WoWSims sims

`build.py` rebuilds a BiS Tracker spec list in `BisTracker/Seed.lua` from
[WoWSims Forever](https://github.com/wowsims/forever) sims, so each slot is
ordered by what sims best instead of by one guide's opinion.

## Raid and pre-raid lists

`stages.py` builds two lists per spec, such as `Arms` and `Arms pre-raid`, because an item that wins in pre-raid gear can lose in raid gear:

1. **Candidates** per slot: the Wowhead guide's items (`guides.json`, with their tiers), the items in WoWSims' gear sets, the best `--pool` by EP and the best `--dungeon-pool` 5-man boss drops. PvP and battleground gear is left out. The pre-raid list also leaves out raid drops, crafted copies of raid tier (they need disenchanted raid loot) the Onyxia head rewards, Quel'Serrar, and The Watchers' rings (that reputation only comes from a raid).
2. **Best set**: start from WoWSims' own set for that stage and replace anything left out above. Then swap in whatever sims better, including several pieces of one item set together, until nothing does.
3. **Order**: every item is simmed in that best set; the label is what you lose against it. Rings and trinkets count with the better partner from the set. When the best set wears three or more pieces of an item set, its pieces say so (`wear 5 of the set`).
4. Items with no source in the WoWSims data stay if the guide or a WoWSims set has them. Other strong ones are listed at the end of the report.

Every guide item in reach stays on the list, and so do the six best by sim. `pins` in `build.py` holds ranks set by hand (Felstriker for Prot). Update `guides.json` by hand when the guides change. Sim results are kept in `.cache/`, so a second run on the same WoWSims commit (say with `--apply`) is quick.

**Output**: with `--apply`, the spec's lists in `Seed.lua` are rewritten, and drop sources for new items go into `Seed.SOURCES` between `-- bislists <List> begin/end` markers. A list's `version` goes up when it changed; the addon then replaces saved copies of it once (`/bis restore` puts the old one back). Re-running on unchanged data changes nothing. `reports/<spec>.md` has every candidate, including the ones that were cut.

## How Prot is measured

Arms and Fury are ranked by DPS. Prot is ranked in EP, WoWSims' own Protection measure: 0.6 × threat in Strength-for-threat terms + 1.15 × TMI (damage spikes) in Stamina-for-TMI terms, the blend its Protection EP weights use. Each stage's set is also simmed with +50 Strength and +50 Stamina to get those rates.

The sims mirror WoWSims' Protection EP setup (`presetEpRequest` in `sim/warrior/protection/ep_test.go`): its raid target, healing model, buffs, debuffs and tank assignment, with the Balanced preset talents and the stage's consumables.

There is no defense target. Reaching 440 defense costs about 15% of the threat, and the sims already count what each point of defense does. Items with defense are labelled `+N def`.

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
rankings), `--iterations 3000`, `--pool 8`, `--dungeon-pool 6`, `--max 12`,
`--wowsims PATH` (an existing checkout), `--no-update` (don't `git pull` it).

It needs git, Go, `protoc` and `protoc-gen-go`
(`go install google.golang.org/protobuf/cmd/protoc-gen-go@latest`). The first
run clones WoWSims into `tools/bislists/.wowsims` (ignored by git), generates
its protobuf code, and Go downloads the toolchain WoWSims asks for. The sims
run in a Go test file (`bisswap_test.go.txt` for Arms, `bisswap_prot_test.go.txt`
for Prot) copied into the WoWSims checkout
for the run and removed after. Arms and Fury take about 10 to 15 minutes each
on 4 cores, Prot about 40.

## Specs

`arms`, `fury` and `prot` are set up. Another spec needs an entry in `SPECS` in `build.py`
(its WoWSims gear sets, EP preset names, talents and APL) and a test harness
for its sim package.
