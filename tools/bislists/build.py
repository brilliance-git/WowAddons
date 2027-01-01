#!/usr/bin/env python3
"""Build a BiS Tracker spec list from WoWSims Forever sims.

For each slot section of a spec's list in BisTracker/Seed.lua it gathers
candidates (the guide items already on the list, the items in WoWSims' own
gear sets for the spec, and the best items in the WoWSims item database by EP),
sims every candidate swapped into WoWSims base gear sets, and orders the
section by the sim result:

  dps specs   DPS, with separate raid and pre-raid lists (see stages.py)
  tank specs  WoWSims' own Protection measure: 0.6 x the threat gain in
              Strength-for-threat terms plus 1.15 x the TMI gain in
              Stamina-for-TMI terms ("EP", the units of its EP weights)

A spec with a defense target (Prot: 440 with 300 base and 20 from
Anticipation 5/5 in WoW Forever) also gets the best-scoring full set whose gear reaches that
defense; its items go first in their slots ("440 set"). Items the sim can't
run keep their guide order at the end of the slot. Then it rewrites that
spec's block in Seed.lua (with --apply) and writes a report.

Usage (from the repository root):
  python3 tools/bislists/build.py --spec arms            # sim and write the report only
  python3 tools/bislists/build.py --spec prot --apply    # ...and rewrite Seed.lua

Needs git, Go (any recent version; the WoWSims module asks for a newer
toolchain and Go downloads it), protoc and protoc-gen-go
(go install google.golang.org/protobuf/cmd/protoc-gen-go@latest).
"""
import argparse
import hashlib
import itertools
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from collections import OrderedDict

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
SEED = os.path.join(REPO, "BisTracker", "Seed.lua")
WOWSIMS_URL = "https://github.com/wowsims/forever.git"

TWO_HAND_TYPES = {1, 4, 6, 8, 9}      # axe, mace, polearm, staff, sword
ONE_HAND_TYPES = {1, 2, 3, 4, 9}      # axe, dagger, fist, mace, sword
RANGED_TYPES = {1, 2, 3, 4}           # bow, crossbow, gun, thrown
DEFENSE = 22                          # WoWSims stat index: defense skill on items

# Seed.lua section -> (WoWSims item type, gear slot, extra filter, line prefix)
SECTION_DEFS = {
    "Head": (1, 0, None, ""), "Neck": (2, 1, None, ""), "Shoulders": (3, 2, None, ""),
    "Back": (4, 3, None, ""), "Chest": (5, 4, None, ""), "Wrists": (6, 5, None, ""),
    "Hands": (7, 6, None, ""), "Waist": (8, 7, None, ""), "Legs": (9, 8, None, ""),
    "Feet": (10, 9, None, ""), "Rings": (11, 10, None, ""), "Trinkets": (12, 12, None, ""),
    "One-handed": (13, 14, lambda it: it.get("handType") in (1, 2) and it.get("weaponType") in ONE_HAND_TYPES,
                   "Main Hand: "),
    "Shields": (13, 15, lambda it: it.get("weaponType") == 7, ""),
    "Off hand": (13, 15, lambda it: it.get("handType") in (2, 3) and it.get("weaponType") in ONE_HAND_TYPES,
                 "Off Hand: "),
    "Two-handed": (13, 14, lambda it: it.get("handType") == 4 and it.get("weaponType") in TWO_HAND_TYPES,
                   "Two Hand: "),
    "Ranged": (14, 16, lambda it: it.get("rangedWeaponType") in RANGED_TYPES, ""),
}
PAIRED = ("Rings", "Trinkets")        # two worn at once
SECTION_ALIASES = {"shoulder": "Shoulders", "wrist": "Wrists", "ring": "Rings", "finger": "Rings",
                   "trinket": "Trinkets", "two hand": "Two-handed", "two-hand": "Two-handed", "2h": "Two-handed",
                   "main hand": "One-handed", "one hand": "One-handed", "one-hand": "One-handed", "1h": "One-handed",
                   "shield": "Shields", "off hand": "Shields"}
ARMOR_SECTIONS = ["Head", "Shoulders", "Back", "Chest", "Wrists", "Hands", "Waist", "Legs", "Feet", "Neck",
                  "Rings", "Trinkets"]

# Per spec: the Seed.lua list name, its sections, WoWSims gear sets and EP
# weight presets per base, the harness and what it needs.
SPECS = {
    "arms": {
        "list": "Arms", "kind": "dps",
        "sections": ARMOR_SECTIONS + ["Two-handed", "Ranged"],
        "gear_dir": "ui/specs/warrior/dps/gear_sets",
        "gear_sets": {"prebis": "prebis_arms", "p1": "p1_arms", "bis": "bis_arms"},
        "ep": {"prebis": "Pre-BiS - Arms", "p1": "Pre-BiS - Arms", "bis": "BiS - Arms"},
        "presets": "ui/specs/warrior/dps/presets.ts",
        "harness": "bisswap_test.go.txt", "harness_dir": "sim/warrior/dps",
        "input": {"talents": "30303213132215201-05050005012-1", "apl": "arms"},
    },
    "fury": {
        "list": "Fury", "kind": "dps",
        "sections": ARMOR_SECTIONS + ["One-handed", "Off hand", "Ranged"],
        # A one-hander can be on the list once: in main hand, and off hand
        # takes the rest.
        "aliases": {"off hand": "Off hand", "off-hand": "Off hand", "offhand": "Off hand"},
        "headers": {"One-handed": "One-handed (main hand)",
                    "Off hand": "Off hand (one-handers that sim best in main hand are listed there)"},
        "gear_dir": "ui/specs/warrior/dps/gear_sets",
        "gear_sets": {"prebis": "prebis_fury", "p1": "p1_fury", "bis": "bis_fury"},
        "ep": {"prebis": "Pre-BiS - Fury", "p1": "Pre-BiS - Fury", "bis": "BiS - Fury"},
        "presets": "ui/specs/warrior/dps/presets.ts",
        "harness": "bisswap_test.go.txt", "harness_dir": "sim/warrior/dps",
        "input": {"talents": "30303213102-050530035122100231", "apl": "fury", "oh_imbue": True},
    },
    "prot": {
        "list": "Prot", "kind": "tank",
        # Hand-set ranks that override the sim order: section -> {item id: rank}.
        "pins": {"One-handed": {12590: 3}},   # Felstriker, at the user's request
        "sections": ARMOR_SECTIONS + ["One-handed", "Shields", "Ranged"],
        "gear_dir": "ui/specs/warrior/protection/gear_sets",
        "gear_sets": {"prebis": "prebis_balanced", "bis": "bis_balanced",
                      "prebis_off": "prebis_offensive", "bis_off": "bis_offensive"},
        "ep": {"prebis": "Pre-BiS - Balanced", "bis": "BiS - Balanced",
               "prebis_off": "Pre-BiS - Offensive", "bis_off": "BiS - Offensive"},
        "consumables": {"prebis": "prebis", "bis": "bis", "prebis_off": "prebis", "bis_off": "bis"},
        "presets": "ui/specs/warrior/protection/presets.ts",
        "harness": "bisswap_prot_test.go.txt", "harness_dir": "sim/warrior/protection",
        "input": {"talents": "04-05050005-050530120301021351"},
        # 440 makes a level 63 boss unable to crit: 300 base at 60, 20 from
        # Anticipation 5/5 (WoW Forever's rank 5 is +20), the rest from gear.
        "defense": {"target": 440, "base": 300, "talents": 20},
    },
}
# Battleground reputations: Arathi Basin, Alterac Valley, Warsong Gulch, and
# Darkspear Islands (Darkspear Raiders 2798, Theramore Expeditionary Force 2799).
BG_FACTIONS = {509, 510, 729, 730, 889, 890, 2798, 2799}
# Their quartermasters, whose goods WoWSims lists only as "sold by": Warsong
# Gulch, Arathi Basin, Alterac Valley, Darkspear Islands.
BG_VENDORS = {14753, 14754, 15126, 15127, 13216, 13217, 13218, 13219, 263570}
WARRIOR = 1


def log(*a):
    print(*a, file=sys.stderr, flush=True)


# ---------------------------------------------------------------- WoWSims

def ensure_wowsims(path, update):
    if not os.path.isdir(os.path.join(path, ".git")):
        log("cloning", WOWSIMS_URL, "->", path)
        subprocess.run(["git", "clone", "-q", "--depth", "1", WOWSIMS_URL, path], check=True)
    elif update:
        log("updating", path)
        subprocess.run(["git", "-C", path, "pull", "-q", "--ff-only"], check=True)
    rev = subprocess.run(["git", "-C", path, "rev-parse", "--short", "HEAD"], capture_output=True,
                         text=True, check=True).stdout.strip()
    pb = os.path.join(path, "sim", "core", "proto", "api.pb.go")
    newest_proto = max(os.path.getmtime(os.path.join(path, "proto", f))
                       for f in os.listdir(os.path.join(path, "proto")) if f.endswith(".proto"))
    if not os.path.exists(pb) or os.path.getmtime(pb) < newest_proto:
        gobin = subprocess.run(["go", "env", "GOPATH"], capture_output=True, text=True).stdout.strip()
        env = dict(os.environ, PATH=os.environ["PATH"] + os.pathsep + os.path.join(gobin, "bin"))
        if not shutil.which("protoc", path=env["PATH"]) or not shutil.which("protoc-gen-go", path=env["PATH"]):
            sys.exit("needs protoc and protoc-gen-go to generate the WoWSims protobuf code "
                     "(go install google.golang.org/protobuf/cmd/protoc-gen-go@latest)")
        log("generating protobuf code")
        protos = sorted(os.path.join("proto", f) for f in os.listdir(os.path.join(path, "proto")) if f.endswith(".proto"))
        subprocess.run(["protoc", "-I=./proto",
                        "--go_opt=Mgoogle/protobuf/descriptor.proto=google.golang.org/protobuf/types/descriptorpb",
                        "--go_out=./sim/core"] + protos, cwd=path, env=env, check=True)
    return rev


def stat_indexes(path):
    text = open(os.path.join(path, "proto", "common.proto")).read()
    block = re.search(r"enum Stat \{(.*?)\n\}", text, re.S).group(1)
    return {m.group(1): int(m.group(2)) for m in re.finditer(r"\b(Stat\w+)\s*=\s*(\d+);", block)}


def current_phase(path):
    m = re.search(r"CURRENT_PHASE\s*=\s*Phase\.Phase(\d+)", open(os.path.join(path, "ui/sim/constants/other.ts")).read())
    return int(m.group(1)) if m else 1


def ep_weights(path, presets, stat_idx):
    text = open(os.path.join(path, presets)).read()
    out = {}
    for m in re.finditer(r"makePresetEpWeights\(\s*'([^']+)'(.*?)\n\);", text, re.S):
        body = m.group(2)
        stats = {stat_idx[s]: float(v) for s, v in re.findall(r"\[Stat\.(Stat\w+)\]:\s*([\d.]+)", body)}
        mh = re.search(r"PseudoStatMainHandDps\]:\s*([\d.]+)", body)
        out[m.group(1)] = (stats, float(mh.group(1)) if mh else 0.0)
    return out


def item_stats(item):
    return {int(k): v for k, v in item.get("scalingOptions", {}).get("0", {}).get("stats", {}).items()}


def item_def(item):
    return int(item_stats(item).get(DEFENSE, 0)) if item else 0


def item_ep(item, weights):
    stats, mh = weights
    ep = sum(stats.get(k, 0) * v for k, v in item_stats(item).items())
    if item.get("type") == 13:
        ep += item.get("scalingOptions", {}).get("0", {}).get("unroundedDps", 0) * mh
    return ep


def obtainable(item, exclude):
    if item["id"] in exclude:
        return False
    src = item.get("sources") or []
    if not src:
        return False
    for s in src:
        if "pvp" in s:
            return False
        if "rep" in s and s["rep"].get("repFactionId") in BG_FACTIONS:
            return False
        if "soldBy" in s and s["soldBy"].get("npcId") in BG_VENDORS:
            return False
    return True


def fits(item, section):
    t, _, extra, _ = SECTION_DEFS[section]
    return item.get("type") == t and (extra is None or extra(item))


def pool_ok(item, section, exclude, max_phase):
    return (fits(item, section) and obtainable(item, exclude) and item.get("quality", 0) >= 3
            and item.get("reqLvl", 60) <= 60 and item.get("phase", 1) <= max_phase
            and not item.get("randomSuffixOptions")
            and WARRIOR in item.get("classAllowlist", [WARRIOR]))


def dungeon_find(item, exclude, max_phase, section):
    """A fallback a warrior can farm: dropped by a boss in a 5-man dungeon
    (WoWSims difficulty 1), not epic (dungeon-boss epics are the rare ~1%
    drops), level 60 or lower, current phase, no random suffix, not PvP."""
    if not fits(item, section) or not obtainable(item, exclude):
        return False
    if item.get("quality", 0) not in (2, 3) or item.get("reqLvl", 60) > 60 or item.get("phase", 1) > max_phase:
        return False
    if item.get("randomSuffixOptions") or WARRIOR not in item.get("classAllowlist", [WARRIOR]):
        return False
    return any(s.get("drop", {}).get("difficulty") == 1 and s["drop"].get("npcId") for s in item.get("sources") or [])


def source_entry(item, db):
    """A Seed.SOURCES entry ({ category, text }) from the WoWSims item sources."""
    npcs = {n["id"]: n["name"] for n in db["npcs"]}
    zones = {z["id"]: z["name"] for z in db["zones"]}
    factions = {f["id"]: f["name"] for f in db["factions"]}
    prof = {1: "Alchemy", 2: "Blacksmithing", 3: "Enchanting", 4: "Engineering", 8: "Leatherworking",
            11: "Tailoring"}
    for s in item.get("sources") or []:
        if "drop" in s:
            d = s["drop"]
            if d.get("npcId") in npcs:
                return ("B", npcs[d["npcId"]])
            other, zone = d.get("otherName"), zones.get(d.get("zoneId"))
            if zone and other:
                return ("T", "%s (%s)" % (zone, other))
            return ("W", other or zone or "World drop")
    for s in item.get("sources") or []:
        if "quest" in s:
            return ("Q", s["quest"].get("name") or "Quest")
        if "crafted" in s:
            return ("C", prof.get(s["crafted"].get("profession"), "Crafted"))
        if "soldBy" in s:
            return ("V", s["soldBy"].get("npcName") or "Vendor")
        if "rep" in s:
            return ("R", factions.get(s["rep"].get("repFactionId"), "Reputation"))
    return None


# ---------------------------------------------------------------- Seed.lua

def seed_block(text, name):
    m = re.search(r'name = "%s",\n(?:[ \t]*\w+ = [^\n]*\n)*?[ \t]*text = \[\[\n(.*?)\]\],' % re.escape(name), text, re.S)
    if not m:
        sys.exit("no %s list in Seed.lua" % name)
    return m


def parse_tier(tier):
    """(guide tier, is it from the guide) from a tier label, including the
    labels this script writes: "440 set · sim -3.1 EP · set +2.0 · +10 def · guide BiS",
    "sim best · new pick"."""
    t = re.sub(r"^\d+ set\s*·\s*", "", tier.strip())
    t = re.sub(r"^ranked \d+\w* by hand\s*·\s*", "", t)
    lm = re.match(r"^sim [^·]*·\s*(.*)$", t)
    if not lm:
        return tier.strip(), True
    rest = re.sub(r"^set [+-][\d.]+\s*(·\s*)?", "", lm.group(1).strip()).strip()
    rest = re.sub(r"^\+\d+ def\s*(·\s*)?", "", rest).strip()
    rest = re.sub(r"^dungeon pick\s*(·\s*)?", "", rest).strip()
    if rest == "new pick":
        return "", False
    if rest.startswith("guide"):
        return rest[len("guide"):].strip(), True
    return rest, True


def parse_list(block, aliases=None):
    al = dict(SECTION_ALIASES, **(aliases or {}))
    sections, cur = OrderedDict(), None
    for line in block.splitlines():
        line = line.strip()
        if not line:
            continue
        if line.startswith("#"):
            h = line.lstrip("#").strip()
            h = re.sub(r"\s*\(.*\)$", "", h)
            cur = al.get(h.lower(), h)
            sections.setdefault(cur, [])
            continue
        m = re.match(r"^(?:([A-Za-z][A-Za-z -]*):\s*)?(\d+)\s+(.*?)(?:\s*;\s*(.*))?$", line)
        if not m:
            continue
        sec = cur
        if m.group(1):
            sec = al.get(m.group(1).strip().lower(), cur)
        tier, guide = parse_tier(m.group(4) or "")
        sections.setdefault(sec, []).append({"id": int(m.group(2)), "name": m.group(3).strip(),
                                             "tier": tier, "guide": guide})
    return sections


def parse_exclude(text):
    m = re.search(r"ns\.Seed\.EXCLUDE = \{(.*?)\n\}", text, re.S)
    return {int(x) for x in re.findall(r"\[(\d+)\]\s*=\s*true", m.group(1))} if m else set()


def parse_sources(text):
    m = re.search(r"ns\.Seed\.SOURCES = \{(.*?)\n\}", text, re.S)
    return {int(x) for x in re.findall(r"\[(\d+)\]\s*=", m.group(1))} if m else set()


# ---------------------------------------------------------------- sims

def run_sims(path, spec, runs, race, iterations, seed):
    """run_sims_now, with results kept in .cache/ per WoWSims commit, so a
    second run on unchanged data (say with --apply) doesn't sim again."""
    rev = subprocess.run(["git", "-C", path, "rev-parse", "HEAD"], capture_output=True, text=True, check=True).stdout
    dirty = subprocess.run(["git", "-C", path, "diff", "HEAD"], capture_output=True, text=True, check=True).stdout
    key = hashlib.sha256(json.dumps([rev, dirty, open(os.path.join(HERE, spec["harness"])).read(), spec["input"],
                                     runs, race, iterations, seed]).encode()).hexdigest()
    cached = os.path.join(HERE, ".cache", key + ".json")
    if os.path.exists(cached):
        return json.load(open(cached))
    res = run_sims_now(path, spec, runs, race, iterations, seed)
    os.makedirs(os.path.dirname(cached), exist_ok=True)
    json.dump(res, open(cached, "w"))
    return res


def run_sims_now(path, spec, runs, race, iterations, seed):
    harness = os.path.join(path, spec["harness_dir"], "zz_bisswap_test.go")
    shutil.copy(os.path.join(HERE, spec["harness"]), harness)
    tmp = tempfile.mkdtemp(prefix="bisswap")
    inp, out = os.path.join(tmp, "in.json"), os.path.join(tmp, "out.json")
    json.dump(dict(spec["input"], race=race, iterations=iterations, seed=seed, runs=runs), open(inp, "w"))
    env = dict(os.environ, BISSWAP_IN=inp, BISSWAP_OUT=out, GOTOOLCHAIN=os.environ.get("GOTOOLCHAIN", "auto"))
    log("simming %d gear sets x %d iterations" % (len(runs), iterations))
    try:
        r = subprocess.run(["go", "test", "-tags=with_db", "-run", "TestBisSwap", "-count=1", "-timeout", "120m",
                            "./" + spec["harness_dir"]], cwd=path, env=env, capture_output=True, text=True)
        if r.returncode != 0:
            sys.exit("sim harness failed:\n" + r.stdout[-3000:] + r.stderr[-3000:])
        return json.load(open(out))
    finally:
        os.remove(harness)
        shutil.rmtree(tmp, ignore_errors=True)


def swapped(base, slot, item_id, section):
    """The base set with item_id in slot, keeping that slot's enchant. Rings and
    trinkets are simmed one at a time: the other ring or trinket slot is left
    empty, so two items that are both in the base set still get compared."""
    gear = [dict(x) for x in base]
    keep = {k: v for k, v in gear[slot].items() if k != "id"}
    if section in PAIRED:
        gear[slot + 1] = {}
        keep = {}
    if section == "Ranged":
        keep = {}
    if item_id is not None:
        gear[slot] = dict(keep, id=item_id)
    return gear


# ---------------------------------------------------------------- defense

def defense_set(sections, need):
    """The best-scoring set whose items add up to `need` defense (or the most
    defense there is). sections: {name: [(score, id, def)]}; rings and
    trinkets take two different items. Returns ({section: [ids]}, defense, score)."""
    states = {0: (0.0, {})}            # defense reached (capped at need) -> (score, picks)
    for sec, opts in sections.items():
        if sec in PAIRED:
            choices = [((a[0] + b[0]), [a[1], b[1]], a[2] + b[2]) for a, b in itertools.combinations(opts, 2)]
            if len(opts) == 1:
                choices = [(opts[0][0], [opts[0][1]], opts[0][2])]
        else:
            choices = [(s, [i], d) for s, i, d in opts]
        if not choices:
            continue
        nxt = {}
        for have, (score, picks) in states.items():
            for s, ids, d in choices:
                k = min(need, have + d)
                v = (score + s, dict(picks, **{sec: ids}))
                if k not in nxt or v[0] > nxt[k][0]:
                    nxt[k] = v
        states = nxt
    best = max(states)
    score, picks = states[best]
    return picks, best, score


# ---------------------------------------------------------------- main

def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--spec", default="arms", choices=sorted(SPECS))
    ap.add_argument("--base", default="prebis,bis",
                    help="WoWSims gear sets each item is swapped into, comma-separated (prot only: prebis, "
                         "bis, prebis_off, bis_off); items are ranked by their average gain")
    ap.add_argument("--race", default="Tauren", help="Tauren, Orc, Human, Dwarf, Troll, Undead, Gnome, NightElf")
    ap.add_argument("--iterations", type=int, default=3000)
    ap.add_argument("--seed", type=int, default=101)
    ap.add_argument("--pool", type=int, default=8, help="best items by EP added per slot from the item database")
    ap.add_argument("--def-pool", type=int, default=5,
                    help="specs with a defense target: items with the most defense added per slot")
    ap.add_argument("--dungeon-pool", type=int, default=6,
                    help="best 5-man boss drops (not epic) by EP added per slot as dungeon fallbacks")
    ap.add_argument("--max", type=int, default=12, help="most items kept per slot")
    ap.add_argument("--defense", type=int, default=None, help="defense target (prot default 440)")
    ap.add_argument("--talent-defense", type=int, default=None, help="defense from talents (prot default 20)")
    ap.add_argument("--no-sets", action="store_true", help="don't sim set bonuses")
    ap.add_argument("--wowsims", default=os.path.join(HERE, ".wowsims"), help="wowsims/forever checkout")
    ap.add_argument("--no-update", action="store_true", help="don't git pull the WoWSims checkout")
    ap.add_argument("--apply", action="store_true", help="rewrite the list in BisTracker/Seed.lua")
    ap.add_argument("--report", default=None, help="report path (default tools/bislists/reports/<spec>.md)")
    args = ap.parse_args()

    spec = SPECS[args.spec]
    if spec["kind"] == "dps":
        import stages    # raid and pre-raid lists
        return stages.main(args)
    tank = spec["kind"] == "tank"
    dcfg = dict(spec.get("defense") or {})
    if args.defense is not None:
        dcfg = dict(dcfg or {"base": 300, "talents": 0}, target=args.defense)
    if args.talent_defense is not None and dcfg:
        dcfg["talents"] = args.talent_defense
    need = dcfg["target"] - dcfg["base"] - dcfg["talents"] if dcfg else 0

    rev = ensure_wowsims(args.wowsims, not args.no_update)
    db = json.load(open(os.path.join(args.wowsims, "assets", "database", "db.json")))
    items = {i["id"]: i for i in db["items"]}
    bases = [b.strip() for b in args.base.split(",") if b.strip()]
    for b in bases:
        if b not in spec["gear_sets"]:
            sys.exit("unknown base %s (pick from %s)" % (b, ", ".join(spec["gear_sets"])))
    all_weights = ep_weights(args.wowsims, spec["presets"], stat_indexes(args.wowsims))
    weights = all_weights[spec["ep"][bases[0]]]
    gear_sets = {k: json.load(open(os.path.join(args.wowsims, spec["gear_dir"], v + ".gear.json")))["items"]
                 for k, v in spec["gear_sets"].items()}
    for gs in gear_sets.values():
        while len(gs) < 17:
            gs.append({})
    max_phase = current_phase(args.wowsims)

    seed_text = open(SEED).read()
    block = seed_block(seed_text, spec["list"])
    guide = parse_list(block.group(1), spec.get("aliases"))
    exclude = parse_exclude(seed_text)
    # Source entries this script wrote last time don't count as hand-written.
    have_sources = parse_sources(re.sub(r"\n  -- bislists %s begin\n.*?\n  -- bislists %s end"
                                        % (spec["list"], spec["list"]), "", seed_text, flags=re.S))

    # Candidates per section. An item goes in one section only (the list keeps
    # one slot per item), the first that takes it.
    cands = OrderedDict()
    guide_sec = {g["id"]: sec for sec, gs in guide.items() for g in gs}
    taken = set()
    weapon_slots = {SECTION_DEFS[x][1] for x in spec["sections"] if SECTION_DEFS[x][0] == 13}
    for sec in spec["sections"]:
        ids, notes = [], {}
        slot = SECTION_DEFS[sec][1]

        def free(i):
            return i not in ids and i not in taken and guide_sec.get(i, sec) == sec
        for g in guide.get(sec, []):
            if g["id"] not in exclude and g["id"] not in ids:
                ids.append(g["id"])
                if g["guide"]:
                    notes[g["id"]] = g
        for gs in gear_sets.values():
            for n, g in enumerate(gs):
                it = items.get(g.get("id"))
                # A gear set's weapons go to the section of the slot they're in.
                if it and fits(it, sec) and obtainable(it, exclude) and it.get("phase", 1) <= max_phase \
                        and free(it["id"]) and (len(weapon_slots) < 2 or n not in weapon_slots or n == slot):
                    ids.append(it["id"])
        ok = [it for it in items.values() if pool_ok(it, sec, exclude, max_phase) and free(it["id"])]
        pool = sorted(ok, key=lambda it: -item_ep(it, weights))[:args.pool]
        if dcfg:
            pool += sorted((it for it in ok if item_def(it) > 0),
                           key=lambda it: (-item_def(it), -item_ep(it, weights)))[:args.def_pool]
        # Dungeon fallbacks: the best 5-man boss drops (not epic) by EP.
        pool += sorted((it for it in items.values() if dungeon_find(it, exclude, max_phase, sec) and free(it["id"])),
                       key=lambda it: -item_ep(it, weights))[:args.dungeon_pool]
        for it in pool:
            if it["id"] not in ids:
                ids.append(it["id"])
        taken.update(ids)
        cands[sec] = (ids, notes)

    # Per base set: one reference run per section (the base set as it is, or
    # for rings and trinkets the base item alone), then every candidate. Tank
    # specs also sim the base set with +50 Strength and +50 Stamina, to turn
    # threat and TMI into EP the way WoWSims weighs them.
    runs = []
    for b in bases:
        base = gear_sets[b]
        extra = {"consumables": spec["consumables"][b]} if "consumables" in spec else {}
        if tank:
            runs.append(dict(extra, key="%s|str" % b, items=base, bonus={"StatStrength": 50}))
            runs.append(dict(extra, key="%s|sta" % b, items=base, bonus={"StatStamina": 50}))
            runs.append(dict(extra, key="%s|full" % b, items=base))
        for sec, (ids, _) in cands.items():
            slot = SECTION_DEFS[sec][1]
            runs.append(dict(extra, key="%s|ref|%s" % (b, sec), items=swapped(base, slot, None, sec)))
            for i in ids:
                if i in items:
                    runs.append(dict(extra, key="%s|%s|%d" % (b, sec, i), items=swapped(base, slot, i, sec)))
    res = run_sims(args.wowsims, spec, runs, "Race" + args.race, args.iterations, args.seed)
    for k, v in res.items():
        if ("|ref|" in k or k.endswith("|full")) and v.get("error"):
            sys.exit("base set %s failed: %s" % (k, v["error"]))

    unit = "EP" if tank else "DPS"
    refs = {}
    if tank:
        for b in bases:
            full = res["%s|full" % b]
            tps = (res["%s|str" % b]["threat"] - full["threat"]) / 50.0
            tmi = (res["%s|sta" % b]["tmi"] - full["tmi"]) / 50.0
            refs[b] = (tps, tmi)

    def value(b, r, ref):
        if tank:
            tps, tmi = refs[b]
            return 0.6 * (r["threat"] - ref["threat"]) / tps + 1.15 * (r["tmi"] - ref["tmi"]) / tmi
        return r["dps"] - ref["dps"]

    def gain(sec, i):
        """(average gain over the base sets, {base: gain}) or None."""
        per = {}
        for b in bases:
            r = res.get("%s|%s|%d" % (b, sec, i))
            if not r or r.get("error"):
                return None
            per[b] = value(b, r, res["%s|ref|%s" % (b, sec)])
        return sum(per.values()) / len(per), per

    scored = OrderedDict()
    for sec, (ids, notes) in cands.items():
        simmed, unsimmed = [], []
        for i in ids:
            g = gain(sec, i)
            if g:
                simmed.append((g[0], i, g[1]))
            else:
                errs = [res.get("%s|%s|%d" % (b, sec, i), {}).get("error") for b in bases]
                unsimmed.append((i, next((e for e in errs if e), "not in the WoWSims item database")))
        simmed.sort(key=lambda x: -x[0])
        scored[sec] = (simmed, unsimmed, notes)

    # Set bonuses. Items are simmed one at a time, which can't show a set
    # bonus, so for every item set with candidates in two or more slots, the
    # best candidate of the set in each slot is simmed together in each base
    # set. The bonus is that gain minus the pieces' own gains, worked out per
    # base set (a base set already wearing the set shows little bonus, since
    # its pieces were already credited by the others breaking it) and split
    # evenly over the pieces. Every candidate piece of the set gets that share
    # on top of its own gain. Rings and trinkets are left out.
    set_bonus, set_report = {}, []
    if not args.no_sets:
        by_set = {}
        for sec, (simmed, _, _) in scored.items():
            if sec in PAIRED:
                continue
            for d, i, _ in simmed:
                sid = items[i].get("setId")
                if sid:
                    by_set.setdefault(sid, OrderedDict()).setdefault(sec, []).append((d, i))
        combos = {sid: [(sec, max(v)[1]) for sec, v in secs.items()] for sid, secs in by_set.items() if len(secs) >= 2}
        if combos:
            set_runs = []
            for b in bases:
                extra = {"consumables": spec["consumables"][b]} if "consumables" in spec else {}
                for sid, pieces in combos.items():
                    gear = [dict(x) for x in gear_sets[b]]
                    for sec, i in pieces:
                        slot = SECTION_DEFS[sec][1]
                        gear[slot] = dict({k: v for k, v in gear[slot].items() if k != "id"}, id=i)
                    set_runs.append(dict(extra, key="%s|set|%d" % (b, sid), items=gear))
            sres = run_sims(args.wowsims, spec, set_runs, "Race" + args.race, args.iterations, args.seed)
            for sid, pieces in combos.items():
                per = {}
                for b in bases:
                    r = sres.get("%s|set|%d" % (b, sid))
                    if not r or r.get("error"):
                        break
                    together = value(b, r, res["%s|ref|Head" % b])
                    alone = sum(next(x[2][b] for x in scored[sec][0] if x[1] == i) for sec, i in pieces)
                    per[b] = together - alone
                if len(per) != len(bases):
                    continue
                bonus = sum(per.values()) / len(per)
                share = bonus / len(pieces)
                name = items[pieces[0][1]].get("setName", "set %d" % sid)
                set_report.append((name, pieces, bonus, share, per))
                if share > 0:
                    for sec in by_set[sid]:
                        for _, i in by_set[sid][sec]:
                            set_bonus[i] = share
            # Re-rank with the set share.
            for sec, (simmed, unsimmed, notes) in scored.items():
                simmed = [(d + set_bonus.get(i, 0), i, r) for d, i, r in simmed]
                simmed.sort(key=lambda x: -x[0])
                scored[sec] = (simmed, unsimmed, notes)

    # The best set that reaches the defense target, from every simmed candidate.
    dset, dset_def, dset_score, free_score = {}, 0, 0.0, 0.0
    if dcfg:
        opts = {sec: [(d, i, item_def(items[i])) for d, i, _ in simmed] for sec, (simmed, _, _) in scored.items()}
        dset, dset_def, dset_score = defense_set(opts, need)
        _, _, free_score = defense_set(opts, 0)
    in_set = {i for ids in dset.values() for i in ids}

    out_lines, report, new_sources = [], [], {}
    report.append("# %s list from WoWSims sims\n" % spec["list"])
    report.append("WoWSims forever @ %s · phase %d · %s · %d iterations · seed %d\n"
                  % (rev, max_phase, args.race, args.iterations, args.seed))
    if tank:
        report.append("Base sets: " + ", ".join("`%s` (%.0f TPS, TMI %.2f)" % (
            spec["gear_sets"][b], res["%s|full" % b]["threat"], res["%s|full" % b]["tmi"]) for b in bases) + "\n")
        report.append("Each item is simmed in place of the base set's item in that slot (rings and trinkets alone, with "
                      "the other slot empty). Δ is WoWSims' Protection measure of the change: 0.6 × threat in "
                      "Strength-for-threat terms + 1.15 × TMI in Stamina-for-TMI terms, measured on each base set "
                      "with +50 Strength and +50 Stamina (%s). The list is ordered by the average Δ over the base "
                      "sets. EP uses the `%s` weights.\n" % (", ".join(
                          "%s: %.2f threat/Str, %.4f TMI/Sta" % (b, refs[b][0], refs[b][1]) for b in bases),
                          spec["ep"][bases[0]]))
    else:
        report.append("Base sets: " + ", ".join("`%s` (%.1f DPS)" % (spec["gear_sets"][b], res["%s|ref|Head" % b]["dps"])
                                                for b in bases) + "\n")
        report.append("Each item is simmed in place of the base set's item in that slot (rings and trinkets alone, with "
                      "the other slot empty). Δ is the DPS gain over the base set's item; the list is ordered by the "
                      "average Δ over the base sets. EP uses the `%s` weights.\n" % spec["ep"][bases[0]])
    if set_report:
        report.append("\n## Set bonuses\n")
        report.append("Each set's best candidate per slot simmed together; bonus = that gain minus the pieces' own "
                      "gains, averaged over the base sets and split evenly over the pieces. Each candidate piece of "
                      "the set gets the share added to its Δ (labelled `set +X.X`). Credit assumes you wear all the "
                      "pieces listed. A negative bonus is not credited: it means the pieces are worth less together "
                      "than apart (for example defense, hit or avoidance past a cap), not that the set bonus hurts.\n")
        report.append("| Set | Pieces | Bonus %s | Per piece | %s |\n|---|---|---|---|%s" % (
            unit, " | ".join("Bonus %s" % b for b in bases), "---|" * len(bases)))
        for name, pieces, bonus, share, per in sorted(set_report, key=lambda x: -x[2]):
            report.append("| %s | %s | %+.1f | %+.1f | %s |" % (name, ", ".join(items[i]["name"] for _, i in pieces),
                                                                bonus, share, " | ".join("%+.1f" % per[b] for b in bases)))
        report.append("")
    if dcfg:
        total = dcfg["base"] + dcfg["talents"] + dset_def
        report.append("\n## %d defense set\n" % dcfg["target"])
        report.append("The best-scoring set whose gear has %d defense (%d = %d base + %d talents + %d gear). "
                      "Its items go first in their slots, marked `%d set`.\n"
                      % (need, dcfg["target"], dcfg["base"], dcfg["talents"], need, dcfg["target"]))
        report.append("Reached: **%d defense** (%d from gear) · score %.1f %s, %.1f below the best set with no "
                      "defense target.\n" % (total, dset_def, dset_score, unit, free_score - dset_score))
        report.append("| Slot | Item | Defense | Δ %s |\n|---|---|---|---|" % unit)
        for sec, ids in dset.items():
            for i in ids:
                d = next(x[0] for x in scored[sec][0] if x[1] == i)
                report.append("| %s | %s (%d) | %d | %+.1f |" % (sec, items[i]["name"], i, item_def(items[i]), d))
        report.append("")

    # The best-simming dungeon find per slot (two for rings and trinkets): what
    # the addon shows when you have nothing from the list for that slot.
    dpick = {}
    for sec, (simmed, _, _) in scored.items():
        for d, i, _ in simmed:
            if dungeon_find(items[i], exclude, max_phase, sec) and len(dpick.setdefault(sec, [])) < (2 if sec in PAIRED else 1):
                dpick[sec].append(i)
    in_dpick = {i for ids in dpick.values() for i in ids}
    report.append("\n## Dungeon picks\n")
    report.append("The best-simming 5-man boss drop per slot (two for rings and trinkets), not epic: what the addon "
                  "shows when you have nothing from the list for a slot. Labelled `dungeon pick`.\n")
    report.append("| Slot | Item | Δ %s | Dropped by |\n|---|---|---|---|" % unit)
    npc_names = {n["id"]: n["name"] for n in db["npcs"]}
    zone_names = {z["id"]: z["name"] for z in db["zones"]}
    for sec in scored:
        for i in dpick.get(sec, []):
            d = next(x[0] for x in scored[sec][0] if x[1] == i)
            src = next(x["drop"] for x in items[i]["sources"] if x.get("drop", {}).get("difficulty") == 1)
            report.append("| %s | %s (%d) | %+.1f | %s - %s |" % (sec, items[i]["name"], i, d,
                          npc_names.get(src.get("npcId"), "?"), zone_names.get(src.get("zoneId"), "?")))
        if not dpick.get(sec):
            report.append("| %s | none found | | |" % sec)
    report.append("")

    for sec, (simmed, unsimmed, notes) in scored.items():
        guide_ids = set(notes)
        worst_guide = min((d for d, i, _ in simmed if i in guide_ids), default=None)
        # Every guide item stays (situational picks, e.g. against Undead, can't
        # show their worth against the sim's target); new picks fill the slot
        # up to --max, best first, and only if they beat a guide item. The
        # defense set's items always stay, and go first.
        fixed = guide_ids | in_set | in_dpick
        n_guide = len([x for x in simmed if x[1] in fixed])
        room = max(0, args.max - n_guide)
        new = [x for x in simmed if x[1] not in fixed
               and (worst_guide is None or x[0] > worst_guide)][:room]
        keep = [x for x in simmed if x[1] in fixed or x in new]
        keep.sort(key=lambda x: (x[1] not in in_set, -x[0]))
        pins = spec.get("pins", {}).get(sec, {})
        for pid, prank in sorted(pins.items(), key=lambda kv: kv[1]):
            hit = [x for x in keep if x[1] == pid] or [x for x in simmed if x[1] == pid]
            if hit:
                keep = [x for x in keep if x[1] != pid]
                keep.insert(min(prank - 1, len(keep)), hit[0])
        dropped = [x for x in simmed if x not in keep]
        best = max(x[0] for x in keep) if keep else 0
        cols = " | ".join("Δ %s" % b for b in bases)
        report.append("\n## %s\n\n| # | Item | Avg Δ %s | %s | Def | EP | Guide |\n|---|---|---|%s---|---|---|"
                      % (sec, unit, cols, "---|" * len(bases)))
        out_lines.append("# " + spec.get("headers", {}).get(sec, sec))
        prefix = SECTION_DEFS[sec][3]
        for n, (d, i, r) in enumerate(keep, 1):
            it = items[i]
            g = notes.get(i)
            df = item_def(it)
            if g and g["tier"].lower().startswith("added"):
                note = " · " + g["tier"]
            elif g:
                note = " · guide %s" % g["tier"] if g["tier"] else " · guide"
            else:
                note = " · new pick"
            pinned = spec.get("pins", {}).get(sec, {}).get(i)
            tier = ("ranked %d%s by hand · " % (pinned, {1: "st", 2: "nd", 3: "rd"}.get(pinned, "th")) if pinned else "") \
                + ("%d set · " % dcfg["target"] if i in in_set else "") \
                + ("sim best" if d >= best else "sim -%.1f %s" % (best - d, unit)) \
                + (" · set +%.1f" % set_bonus[i] if set_bonus.get(i, 0) >= 0.05 else "") \
                + (" · +%d def" % df if dcfg and df else "") \
                + (" · dungeon pick" if i in in_dpick else "") + note
            out_lines.append("%s%d  %s ; %s" % (prefix, i, it["name"], tier))
            report.append("| %s | %s (%d) | %+.1f | %s | %s | %.0f | %s |" % (
                ("%d set" % dcfg["target"]) if i in in_set else n, it["name"], i, d,
                " | ".join("%+.1f" % r[b] for b in bases), df or "", item_ep(it, weights), g["tier"] if g else "—"))
            if i not in have_sources:
                s = source_entry(it, db)
                if s:
                    new_sources[i] = s
        for i, why in unsimmed:
            if i in notes:
                g = notes[i]
                out_lines.append("%s%d  %s ; %s (not simmed)" % (prefix, i, g["name"], g["tier"] or "guide"))
                report.append("| — | %s (%d) | not simmed: %s |%s | | | %s |" % (g["name"], i, why, " |" * len(bases),
                                                                             g["tier"]))
        for d, i, r in dropped:
            report.append("| cut | %s (%d) | %+.1f | %s | %s | %.0f | %s |" % (
                items[i]["name"], i, d, " | ".join("%+.1f" % r[b] for b in bases), item_def(items[i]) or "",
                item_ep(items[i], weights), notes[i]["tier"] if i in notes else "—"))

    report_path = args.report or os.path.join(HERE, "reports", args.spec + ".md")
    os.makedirs(os.path.dirname(report_path), exist_ok=True)
    open(report_path, "w").write("\n".join(report) + "\n")
    log("report:", report_path)
    if dcfg:
        log("%d defense set: %d defense (%d from gear)" % (dcfg["target"], dcfg["base"] + dcfg["talents"] + dset_def,
                                                           dset_def))

    if args.apply:
        body = "\n".join(out_lines) + "\n"
        changed = body != block.group(1)
        text = seed_text[:block.start(1)] + body + seed_text[block.end(1):]
        # Generated source entries, between markers inside Seed.SOURCES.
        begin, end = "  -- bislists %s begin" % spec["list"], "  -- bislists %s end" % spec["list"]
        text = re.sub(r"\n%s\n.*?\n%s" % (re.escape(begin), re.escape(end)), "", text, flags=re.S)
        if new_sources:
            src = "\n".join("  [%d] = { %s, %s }," % (i, c, json.dumps(t)) for i, (c, t) in sorted(new_sources.items()))
            m = re.search(r"ns\.Seed\.SOURCES = \{.*?\n\}", text, re.S)
            text = text[:m.end() - 2] + "\n%s\n%s\n%s\n}" % (begin, src, end) + text[m.end():]
        # Stamp source and version (bumped only when the list changed, so saved
        # copies are replaced once per real change).
        hm = re.search(r'(name = "%s",\n)((?:[ \t]*(?:source|version) = [^\n]*\n)*)([ \t]*text = \[\[)'
                       % re.escape(spec["list"]), text)
        old_ver = re.search(r"version = (\d+)", hm.group(2))
        ver = int(old_ver.group(1)) if old_ver else 0
        if changed or not old_ver:
            ver += 1
        what = "%s gear, %s" % ("+".join(bases), args.race)
        if dcfg:
            what += ", %d defense set" % dcfg["target"]
        head = '    source = "WoWSims sims (%s, %s)",\n    version = %d,\n' % (rev, what, ver)
        text = text[:hm.start()] + hm.group(1) + head + hm.group(3) + text[hm.end():]
        open(SEED, "w").write(text)
        log("%s the %s list in %s (version %d)" % ("rewrote" if changed else "kept", spec["list"], SEED, ver))


if __name__ == "__main__":
    main()
