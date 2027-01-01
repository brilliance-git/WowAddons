#!/usr/bin/env python3
"""Build a BiS Tracker spec list from WoWSims Forever sims.

For each slot section of a spec's list in BisTracker/Seed.lua it gathers
candidates (the guide's items, the items in WoWSims' own gear sets for the
spec, and the best items in the WoWSims item database by EP), sims them, and
writes a raid and a pre-raid list. This file has the specs, the WoWSims and
Seed.lua helpers and the command line; stages.py does the ranking. With --apply
it rewrites the spec's lists in Seed.lua; it always writes a report.

Usage (from the repository root):
  python3 tools/bislists/build.py --spec arms            # sim and write the report only
  python3 tools/bislists/build.py --spec prot --apply    # ...and rewrite Seed.lua

Needs git, Go (any recent version; the WoWSims module asks for a newer
toolchain and Go downloads it), protoc and protoc-gen-go
(go install google.golang.org/protobuf/cmd/protoc-gen-go@latest).
"""
import argparse
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile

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
        "gear_sets": {"prebis": "prebis_balanced", "bis": "bis_balanced"},
        "ep": {"prebis": "Pre-BiS - Balanced", "bis": "BiS - Balanced"},
        "presets": "ui/specs/warrior/protection/presets.ts",
        "harness": "bisswap_prot_test.go.txt", "harness_dir": "sim/warrior/protection",
        "input": {"talents": "04-05050005-050530120301021351"},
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


# ---------------------------------------------------------------- main

def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--spec", default="arms", choices=sorted(SPECS))
    ap.add_argument("--race", default="Tauren", help="Tauren, Orc, Human, Dwarf, Troll, Undead, Gnome, NightElf")
    ap.add_argument("--iterations", type=int, default=3000)
    ap.add_argument("--seed", type=int, default=101)
    ap.add_argument("--pool", type=int, default=8, help="best items by EP added per slot from the item database")
    ap.add_argument("--dungeon-pool", type=int, default=6,
                    help="best 5-man boss drops (not epic) by EP added per slot as dungeon fallbacks")
    ap.add_argument("--max", type=int, default=12, help="most items kept per slot")
    ap.add_argument("--wowsims", default=os.path.join(HERE, ".wowsims"), help="wowsims/forever checkout")
    ap.add_argument("--no-update", action="store_true", help="don't git pull the WoWSims checkout")
    ap.add_argument("--apply", action="store_true", help="rewrite the list in BisTracker/Seed.lua")
    ap.add_argument("--report", default=None, help="report path (default tools/bislists/reports/<spec>.md)")
    args = ap.parse_args()

    import stages    # imports this file
    stages.main(args)


if __name__ == "__main__":
    main()
