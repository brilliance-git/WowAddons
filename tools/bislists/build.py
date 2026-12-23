#!/usr/bin/env python3
"""Build a BiS Tracker spec list from WoWSims Forever sims.

For each slot section of a spec's list in BisTracker/Seed.lua it gathers
candidates (the guide items already on the list, the items in WoWSims' own
gear sets for the spec, and the best items in the WoWSims item database by EP),
sims every candidate swapped into a WoWSims base gear set, and orders the
section by simmed DPS. Items the sim can't run keep their guide order at the
end of the section. Then it rewrites that spec's block in Seed.lua (with
--apply) and writes a report.

Usage (from the repository root):
  python3 tools/bislists/build.py --spec arms            # sim and write the report only
  python3 tools/bislists/build.py --spec arms --apply    # ...and rewrite Seed.lua

Needs git, Go (any recent version; the WoWSims module asks for a newer
toolchain and Go downloads it), protoc and protoc-gen-go
(go install google.golang.org/protobuf/cmd/protoc-gen-go@latest).
"""
import argparse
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

# Per spec: the Seed.lua list name, WoWSims gear sets (first is the default
# base), EP weight preset names, talents and APL.
SPECS = {
    "arms": {
        "list": "Arms",
        "gear_dir": "ui/specs/warrior/dps/gear_sets",
        "gear_sets": {"prebis": "prebis_arms", "p1": "p1_arms", "bis": "bis_arms"},
        "ep": {"prebis": "Pre-BiS - Arms", "p1": "Pre-BiS - Arms", "bis": "BiS - Arms"},
        "presets": "ui/specs/warrior/dps/presets.ts",
        "talents": "30303213132215201-05050005012-1",
        "apl": "arms",
        "harness_dir": "sim/warrior/dps",
    },
}

# Seed.lua section header -> (WoWSims item type, gear slot index, extra filter)
SECTIONS = OrderedDict([
    ("Head", (1, 0)), ("Neck", (2, 1)), ("Shoulders", (3, 2)), ("Back", (4, 3)),
    ("Chest", (5, 4)), ("Wrists", (6, 5)), ("Hands", (7, 6)), ("Waist", (8, 7)),
    ("Legs", (9, 8)), ("Feet", (10, 9)), ("Rings", (11, 10)), ("Trinkets", (12, 12)),
    ("Two-handed", (13, 14)), ("Ranged", (14, 16)),
])
SECTION_ALIASES = {"shoulder": "Shoulders", "wrist": "Wrists", "ring": "Rings", "finger": "Rings",
                   "trinket": "Trinkets", "two hand": "Two-handed", "two-hand": "Two-handed",
                   "2h": "Two-handed"}
TWO_HAND_TYPES = {1, 4, 6, 8, 9}      # axe, mace, polearm, staff, sword
RANGED_TYPES = {1, 2, 3, 4}           # bow, crossbow, gun, thrown
# Battleground reputations: Arathi Basin, Alterac Valley, Warsong Gulch, and
# Darkspear Islands (Darkspear Raiders 2798, Theramore Expeditionary Force 2799).
BG_FACTIONS = {509, 510, 729, 730, 889, 890, 2798, 2799}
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


def item_ep(item, weights):
    stats, mh = weights
    s = item.get("scalingOptions", {}).get("0", {})
    ep = sum(stats.get(int(k), 0) * v for k, v in s.get("stats", {}).items())
    if item.get("type") == 13:
        ep += s.get("unroundedDps", 0) * mh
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
    return True


def fits(item, section):
    t, _ = SECTIONS[section]
    if item.get("type") != t:
        return False
    if section == "Two-handed" and (item.get("handType") != 4 or item.get("weaponType") not in TWO_HAND_TYPES):
        return False
    if section == "Ranged" and item.get("rangedWeaponType") not in RANGED_TYPES:
        return False
    return True


def pool_ok(item, section, exclude, max_phase):
    return (fits(item, section) and obtainable(item, exclude) and item.get("quality", 0) >= 3
            and item.get("reqLvl", 60) <= 60 and item.get("phase", 1) <= max_phase
            and not item.get("randomSuffixOptions")
            and WARRIOR in item.get("classAllowlist", [WARRIOR]))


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


def parse_list(block):
    sections, cur = OrderedDict(), None
    for line in block.splitlines():
        line = line.strip()
        if not line:
            continue
        if line.startswith("#"):
            h = line.lstrip("#").strip()
            cur = SECTION_ALIASES.get(h.lower(), h)
            sections.setdefault(cur, [])
            continue
        m = re.match(r"^(?:([A-Za-z][A-Za-z -]*):\s*)?(\d+)\s+(.*?)(?:\s*;\s*(.*))?$", line)
        if not m:
            continue
        sec = cur
        if m.group(1):
            sec = SECTION_ALIASES.get(m.group(1).strip().lower(), cur)
        tier, guide = (m.group(4) or "").strip(), True
        # A list this script wrote: "sim best · guide BiS", "sim -3.1 DPS · new pick".
        lm = re.match(r"^sim [^·]*·\s*(.*)$", tier)
        if lm:
            rest = lm.group(1).strip()
            if rest == "new pick":
                tier, guide = "", False
            elif rest.startswith("guide"):
                tier = rest[len("guide"):].strip()
            else:
                tier = rest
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
    harness = os.path.join(path, spec["harness_dir"], "zz_bisswap_test.go")
    shutil.copy(os.path.join(HERE, "bisswap_test.go.txt"), harness)
    tmp = tempfile.mkdtemp(prefix="bisswap")
    inp, out = os.path.join(tmp, "in.json"), os.path.join(tmp, "out.json")
    json.dump({"race": race, "talents": spec["talents"], "apl": spec["apl"], "iterations": iterations,
               "seed": seed, "runs": runs}, open(inp, "w"))
    env = dict(os.environ, BISSWAP_IN=inp, BISSWAP_OUT=out, GOTOOLCHAIN=os.environ.get("GOTOOLCHAIN", "auto"))
    log("simming %d gear sets x %d iterations" % (len(runs), iterations))
    try:
        r = subprocess.run(["go", "test", "-tags=with_db", "-run", "TestBisSwap", "-count=1", "-timeout", "60m",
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
    if section in ("Rings", "Trinkets"):
        gear[slot + 1] = {}
        keep = {}
    if section == "Ranged":
        keep = {}
    if item_id is not None:
        gear[slot] = dict(keep, id=item_id)
    return gear


# ---------------------------------------------------------------- main

def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--spec", default="arms", choices=sorted(SPECS))
    ap.add_argument("--base", default="prebis,bis",
                    help="WoWSims gear sets each item is swapped into, comma-separated (prebis, p1, bis); "
                         "items are ranked by their average DPS gain over these")
    ap.add_argument("--race", default="Orc", help="Orc, Human, Dwarf, Troll, Tauren, Undead, Gnome, NightElf")
    ap.add_argument("--iterations", type=int, default=3000)
    ap.add_argument("--seed", type=int, default=101)
    ap.add_argument("--pool", type=int, default=8, help="best items by EP added per slot from the item database")
    ap.add_argument("--max", type=int, default=12, help="most items kept per slot")
    ap.add_argument("--wowsims", default=os.path.join(HERE, ".wowsims"), help="wowsims/forever checkout")
    ap.add_argument("--no-update", action="store_true", help="don't git pull the WoWSims checkout")
    ap.add_argument("--apply", action="store_true", help="rewrite the list in BisTracker/Seed.lua")
    ap.add_argument("--report", default=None, help="report path (default tools/bislists/reports/<spec>.md)")
    args = ap.parse_args()

    spec = SPECS[args.spec]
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
    guide = parse_list(block.group(1))
    exclude = parse_exclude(seed_text)
    # Source entries this script wrote last time don't count as hand-written.
    have_sources = parse_sources(re.sub(r"\n  -- bislists %s begin\n.*?\n  -- bislists %s end"
                                        % (spec["list"], spec["list"]), "", seed_text, flags=re.S))

    # Candidates per section.
    cands = OrderedDict()
    for sec in SECTIONS:
        ids, notes = [], {}
        for g in guide.get(sec, []):
            if g["id"] not in exclude and g["id"] not in ids:
                ids.append(g["id"])
                if g["guide"]:
                    notes[g["id"]] = g
        for gs in gear_sets.values():
            for g in gs:
                it = items.get(g.get("id"))
                if it and fits(it, sec) and obtainable(it, exclude) and it.get("phase", 1) <= max_phase \
                        and it["id"] not in ids:
                    ids.append(it["id"])
        pool = sorted((it for it in items.values() if pool_ok(it, sec, exclude, max_phase)),
                      key=lambda it: -item_ep(it, weights))[:args.pool]
        for it in pool:
            if it["id"] not in ids:
                ids.append(it["id"])
        cands[sec] = (ids, notes)

    # Per base set: one reference run per section (the base set as it is, or
    # for rings and trinkets the base item alone), then every candidate.
    runs = []
    for b in bases:
        base = gear_sets[b]
        for sec, (ids, _) in cands.items():
            slot = SECTIONS[sec][1]
            runs.append({"key": "%s|ref|%s" % (b, sec), "items": swapped(base, slot, None, sec)})
            for i in ids:
                if i in items:
                    runs.append({"key": "%s|%s|%d" % (b, sec, i), "items": swapped(base, slot, i, sec)})
    res = run_sims(args.wowsims, spec, runs, "Race" + args.race, args.iterations, args.seed)
    for k, v in res.items():
        if "|ref|" in k and v.get("error"):
            sys.exit("base set %s failed: %s" % (k, v["error"]))
    base_dps = {b: res["%s|ref|Head" % b]["dps"] for b in bases}

    def gain(sec, i):
        """(average DPS gain over the base sets, {base: gain}) or None."""
        per = {}
        for b in bases:
            r = res.get("%s|%s|%d" % (b, sec, i))
            if not r or r.get("error"):
                return None
            per[b] = r["dps"] - res["%s|ref|%s" % (b, sec)]["dps"]
        return sum(per.values()) / len(per), per

    # Order each section: simmed items by DPS, then the rest in guide order.
    out_lines, report, new_sources = [], [], {}
    report.append("# %s list from WoWSims sims\n" % spec["list"])
    report.append("WoWSims forever @ %s · phase %d · %s · %d iterations · seed %d\n"
                  % (rev, max_phase, args.race, args.iterations, args.seed))
    report.append("Base sets: " + ", ".join("`%s` (%.1f DPS)" % (spec["gear_sets"][b], base_dps[b]) for b in bases) + "\n")
    report.append("Each item is simmed in place of the base set's item in that slot (rings and trinkets alone, with "
                  "the other slot empty). Δ is the DPS gain over the base set's item; the list is ordered by the "
                  "average Δ over the base sets. EP uses the `%s` weights.\n" % spec["ep"][bases[0]])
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
        guide_ids = set(notes)
        worst_guide = min((d for d, i, _ in simmed if i in guide_ids), default=None)
        # Every guide item stays (situational picks, e.g. against Undead, can't
        # show their worth against the sim's target); new picks fill the slot
        # up to --max, best first, and only if they beat a guide item.
        n_guide = len([x for x in simmed if x[1] in guide_ids])
        room = max(0, args.max - n_guide)
        new = [x for x in simmed if x[1] not in guide_ids and (worst_guide is None or x[0] > worst_guide)][:room]
        keep = [x for x in simmed if x[1] in guide_ids or x in new]
        dropped = [x for x in simmed if x not in keep]
        cols = " | ".join("Δ %s" % b for b in bases)
        report.append("\n## %s\n\n| # | Item | Avg Δ DPS | %s | EP | Guide |\n|---|---|---|%s---|---|"
                      % (sec, cols, "---|" * len(bases)))
        out_lines.append("# " + sec)
        prefix = "Two Hand: " if sec == "Two-handed" else ""
        for n, (d, i, r) in enumerate(keep, 1):
            it = items[i]
            g = notes.get(i)
            gap = keep[0][0] - d
            if g and g["tier"].lower().startswith("added"):
                note = " · " + g["tier"]
            elif g:
                note = " · guide %s" % g["tier"] if g["tier"] else " · guide"
            else:
                note = " · new pick"
            tier = ("sim best" if n == 1 else "sim -%.1f DPS" % gap) + note
            out_lines.append("%s%d  %s ; %s" % (prefix, i, it["name"], tier))
            report.append("| %d | %s (%d) | %+.1f | %s | %.0f | %s |" % (
                n, it["name"], i, d, " | ".join("%+.1f" % r[b] for b in bases), item_ep(it, weights),
                g["tier"] if g else "—"))
            if i not in have_sources:
                s = source_entry(it, db)
                if s:
                    new_sources[i] = s
        for i, why in unsimmed:
            if i in notes:
                g = notes[i]
                out_lines.append("%s%d  %s ; %s (not simmed)" % (prefix, i, g["name"], g["tier"] or "guide"))
                report.append("| — | %s (%d) | not simmed: %s |%s | %s |" % (g["name"], i, why, " |" * len(bases), g["tier"]))
        for d, i, r in dropped:
            report.append("| cut | %s (%d) | %+.1f | %s | %.0f | %s |" % (
                items[i]["name"], i, d, " | ".join("%+.1f" % r[b] for b in bases), item_ep(items[i], weights),
                notes[i]["tier"] if i in notes else "—"))

    report_path = args.report or os.path.join(HERE, "reports", args.spec + ".md")
    os.makedirs(os.path.dirname(report_path), exist_ok=True)
    open(report_path, "w").write("\n".join(report) + "\n")
    log("report:", report_path)

    if args.apply:
        body = "\n".join(out_lines) + "\n"
        changed = body != block.group(1)
        text = seed_text[:block.start(1)] + body + seed_text[block.end(1):]
        # Generated source entries, between markers inside Seed.SOURCES.
        begin, end = "  -- bislists %s begin" % spec["list"], "  -- bislists %s end" % spec["list"]
        text = re.sub(r"\n%s\n.*?\n%s" % (re.escape(begin), re.escape(end)), "", text, flags=re.S)
        if new_sources:
            body = "\n".join("  [%d] = { %s, %s }," % (i, c, json.dumps(t)) for i, (c, t) in sorted(new_sources.items()))
            m = re.search(r"ns\.Seed\.SOURCES = \{.*?\n\}", text, re.S)
            text = text[:m.end() - 2] + "\n%s\n%s\n%s\n}" % (begin, body, end) + text[m.end():]
        # Stamp source and version (bumped only when the list changed, so saved
        # copies are replaced once per real change).
        hm = re.search(r'(name = "%s",\n)((?:[ \t]*(?:source|version) = [^\n]*\n)*)([ \t]*text = \[\[)'
                       % re.escape(spec["list"]), text)
        old_ver = re.search(r"version = (\d+)", hm.group(2))
        ver = int(old_ver.group(1)) if old_ver else 0
        if changed or not old_ver:
            ver += 1
        head = '    source = "WoWSims sims (%s, %s gear, %s)",\n    version = %d,\n' % (rev, "+".join(bases), args.race, ver)
        text = text[:hm.start()] + hm.group(1) + head + hm.group(3) + text[hm.end():]
        open(SEED, "w").write(text)
        log("%s the %s list in %s (version %d)" % ("rewrote" if changed else "kept", spec["list"], SEED, ver))


if __name__ == "__main__":
    main()
