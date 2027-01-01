"""Raid and pre-raid lists for every spec, used by build.py.

One order can't fit both stages of gearing: an item that wins in pre-raid
gear can lose in raid gear (hit past the cap, a broken set). So each stage
gets its own list, simmed only in that stage's gear:

  1. Start from WoWSims' own gear set for the stage. Items the lists leave out
     (PvP, battleground reputation, raid drops before raids) are replaced.
  2. Sim every candidate in place of the set's item. When swaps (single items,
     or several pieces of one item set together) beat the set, put them in and
     go again, until nothing does. That finished set is the stage's best set.
  3. Order each slot by the loss against that set.

Rings and trinkets are simmed in pairs: an item's number is the best pair it
makes with one of the set's two. Set bonuses need no credit of their own:
pieces are simmed next to whatever the finished set wears, and step 2 tries
several pieces of a set at once.

Arms and Fury are measured in DPS. Prot is measured in "EP", WoWSims' own
Protection measure: 0.6 x threat in Strength-for-threat terms plus 1.15 x TMI
(damage spikes) in Stamina-for-TMI terms. What a point of Strength and Stamina
is worth is simmed once per stage, on WoWSims' set. Defense has no target of
its own: the sim already counts what each point does.
"""
import json
import os
import re
from collections import OrderedDict

import build as B

STAGES = OrderedDict([
    ("raid", {"base": "bis", "suffix": "", "title": "raid"}),
    ("prebis", {"base": "prebis", "suffix": " pre-raid", "title": "pre-raid"}),
])
RAID = 2                # WoWSims drop difficulty
MIN_GAIN = {"dps": 1.5, "tank": 3.0}    # what a swap must win by to enter the best set (sim noise is about half)
WORN_TOGETHER = 3       # from this many pieces of one item set in the best set, the list says so
ROUNDS = 6
TOP_ROWS = 6            # best items per slot that always stay
MIN_ROWS = 8            # items per slot before a new pick has to beat a guide item
# Not raid drops in the item data, but out of reach before raids: the quest
# rewards for Onyxia's head, Quel'Serrar (18348, heated in her breath) and a
# cloak made from her scales (15141). Crafted copies of raid tier (materials
# from disenchanting raid loot) are found by name, see pre_raid.
NEEDS_RAID = {18403, 18404, 18406, 15141, 18348}
RAID_FACTIONS = {2819}  # The Watchers: all its reputation comes from The Barrow Deeps


def load_guide(spec_key, items, exclude, known):
    """{section: [(id, tier)]} from guides.json. Two items can share a name
    (crafted and dropped tier): each gets the guide's tier."""
    names = {}
    for it in items.values():
        names.setdefault(it["name"], []).append(it)
    out = {}
    for sec, rows in json.load(open(os.path.join(B.HERE, "guides.json")))[spec_key].items():
        got = out.setdefault(sec, [])
        for name, tier in rows:
            ids = sorted((i for i in names.get(name, []) if i["id"] not in exclude and B.fits(i, sec)
                          and B.WARRIOR in i.get("classAllowlist", [B.WARRIOR])),
                         key=lambda i: (i["id"] not in known, i["id"]))
            if not ids:
                raise SystemExit("guides.json: no %s item named %s" % (sec, name))
            got.extend((i["id"], tier) for i in ids)
    return out


def from_raid(item):
    return any(s.get("drop", {}).get("difficulty") == RAID for s in item.get("sources") or [])


def pre_raid(item, tier, in_base, raid_names):
    """Can you get it before raids? Items with no listed source only count
    when WoWSims' pre-raid set or the guide says so."""
    src = item.get("sources") or []
    if item["id"] in NEEDS_RAID or (item["name"] in raid_names and any("crafted" in s for s in src)):
        return False
    if not src:
        return in_base or "Pre-BiS" in (tier or "")
    return any(s.get("drop", {}).get("difficulty") != RAID
               and s.get("rep", {}).get("repFactionId") not in RAID_FACTIONS for s in src)


class Stage:
    def __init__(self, args, spec_key, stage, items, gear_sets, weights, exclude, max_phase, guide):
        self.args, self.spec, self.stage, self.items = args, B.SPECS[spec_key], stage, items
        self.tank = self.spec["kind"] == "tank"
        self.unit, self.min_gain = "EP" if self.tank else "DPS", MIN_GAIN[self.spec["kind"]]
        self.conf = STAGES[stage]
        self.raid_names = {it["name"] for it in items.values() if from_raid(it)}
        self.exclude, self.max_phase, self.weights = exclude, max_phase, weights
        self.guide = {i: (sec, t) for sec, rows in guide.items() for i, t in rows}
        self.origin = gear_sets[self.conf["base"]]
        self.base = [dict(x) for x in self.origin]
        self.unlisted = []      # strong items skipped because no source is listed
        self.history = []       # what changed against WoWSims' set
        self.cands = self.candidates(gear_sets)

    def in_reach(self, item):
        in_base = any(g.get("id") == item["id"] for g in self.origin)
        if self.stage == "prebis" and not pre_raid(item, self.guide.get(item["id"], (None, ""))[1], in_base,
                                                     self.raid_names):
            return False
        return True

    def allowed(self, item):
        """Curated items (guide, WoWSims sets): fine without a listed source,
        but never PvP or battleground gear."""
        if item["id"] in self.exclude or item.get("phase", 1) > self.max_phase:
            return False
        return (not item.get("sources") or B.obtainable(item, self.exclude)) and self.in_reach(item)

    def candidates(self, gear_sets):
        spec, items, a = self.spec, self.items, self.args
        weapon_slots = {B.SECTION_DEFS[x][1] for x in spec["sections"] if B.SECTION_DEFS[x][0] == 13}
        # Weapons in this stage's set belong to the hand they're in there.
        home = {i: sec for i, (sec, _) in self.guide.items()}
        for sec in spec["sections"]:
            g = self.origin[B.SECTION_DEFS[sec][1]].get("id")
            if B.SECTION_DEFS[sec][1] in weapon_slots and g:
                home[g] = sec
        out, taken = OrderedDict(), set()
        for sec in spec["sections"]:
            slot, ids = B.SECTION_DEFS[sec][1], []

            def add(it):
                if it["id"] not in taken and home.get(it["id"], sec) == sec and B.fits(it, sec):
                    taken.add(it["id"])
                    ids.append(it["id"])
            for i, (s, _) in self.guide.items():
                if s == sec and self.allowed(items[i]):
                    add(items[i])
            for gs in gear_sets.values():
                for n, g in enumerate(gs):
                    it = items.get(g.get("id"))
                    if it and self.allowed(it) and (slot not in weapon_slots or n == slot):
                        add(it)
            by_ep = lambda it: -B.item_ep(it, self.weights)
            ok = [it for it in items.values()
                  if B.pool_ok(it, sec, self.exclude, self.max_phase) and self.in_reach(it)]
            for it in sorted(ok, key=by_ep)[:a.pool]:
                add(it)
            dung = [it for it in items.values() if B.dungeon_find(it, self.exclude, self.max_phase, sec)]
            for it in sorted(dung, key=by_ep)[:a.dungeon_pool]:
                add(it)
            # Would have made the pool, but nobody has listed where it drops.
            cut = sorted((B.item_ep(it, self.weights) for it in ok), reverse=True)[:a.pool]
            for it in items.values():
                if not it.get("sources") and it["id"] not in taken and self.stage == "raid" and cut \
                        and it["id"] not in self.exclude and B.item_ep(it, self.weights) >= cut[-1] \
                        and B.pool_ok(dict(it, sources=[{"unlisted": 1}]), sec, self.exclude, self.max_phase):
                    self.unlisted.append((sec, it["id"]))
            out[sec] = ids
        self.unlisted = [x for x in self.unlisted if x[1] not in taken]   # on the list in another hand
        return out

    # -- sims

    def put(self, gear, swaps):
        """gear with {slot: item id} put in, keeping each slot's enchant."""
        gear = [dict(x) for x in gear]
        for slot, i in swaps.items():
            keep = {k: v for k, v in gear[slot].items() if k != "id"}
            gear[slot] = dict(keep, id=i) if i else {}
        return gear

    def variants(self, sec, i):
        """The ways to wear item i: [{slot: id}] to put into the best set."""
        slot = B.SECTION_DEFS[sec][1]
        if sec not in B.PAIRED:
            return [{slot: i}]
        pair = (self.base[slot].get("id"), self.base[slot + 1].get("id"))
        if i in pair:
            return [{}]
        return [{slot + 1: i}, {slot: i}]

    def raw(self, gears, iterations, seed=0, bonus=None):
        """[gear set] -> [the sim's result]. bonus: extra stats per gear set."""
        extra = {"consumables": self.conf["base"]} if self.tank else {}
        runs = [dict(extra, key=str(n), items=g) for n, g in enumerate(gears)]
        for run, b in zip(runs, bonus or []):
            run["bonus"] = b
        res = B.run_sims(self.args.wowsims, self.spec, runs, "Race" + self.args.race, iterations, self.args.seed + seed)
        return [res[str(n)] for n in range(len(gears))]

    def weigh(self):
        """Tanks: threat per Strength and TMI per Stamina, on WoWSims' set."""
        full, st, sta = self.raw([self.origin] * 3, 10000, 0, [{}, {"StatStrength": 50}, {"StatStamina": 50}])
        for x in (full, st, sta):
            if x.get("error"):
                raise SystemExit("WoWSims' %s set failed: %s" % (self.conf["base"], x["error"]))
        self.per = (st["threat"] - full["threat"]) / 50, (sta["tmi"] - full["tmi"]) / 50

    def value(self, x):
        if x.get("error"):
            return None
        if self.tank:
            return 0.6 * x["threat"] / self.per[0] + 1.15 * x["tmi"] / self.per[1]
        return x["dps"]

    def sim(self, gears, iterations, seed=0):
        """[gear set] -> [DPS or EP, None when the sim can't run it]."""
        return [self.value(x) for x in self.raw(gears, iterations, seed)]

    def score(self, pairs, iterations, seed=0):
        """{(sec, id): (gain over the best set, swaps)}; the base set's own number."""
        gears, keys = [self.base] * 4, [None] * 4      # the base four times: it's in every comparison
        for sec, i in pairs:
            for v in self.variants(sec, i):
                if all(self.base[s].get("id") == x for s, x in v.items()):
                    v = {}
                gears.append(self.put(self.base, v))
                keys.append((sec, i, v))
        dps = self.sim(gears, iterations, seed)
        base = sum(dps[:4]) / 4
        out = {}
        for k, d in zip(keys[4:], dps[4:]):
            if d is None:
                continue
            sec, i, v = k
            g = d - base if v else 0.0
            if (sec, i) not in out or g > out[(sec, i)][0]:
                out[(sec, i)] = (g, v)
        return out, base

    def set_moves(self, scores):
        """Several pieces of one item set at once: for each set, its best piece
        per slot, strongest first, the top 2, top 3, ... together."""
        by_set = {}
        for (sec, i), (g, _) in scores.items():
            sid = self.items[i].get("setId")
            if sid and sec not in B.PAIRED:
                cur = by_set.setdefault(sid, {}).get(sec)
                if cur is None or g > cur[0]:
                    by_set[sid][sec] = (g, i)
        out = []
        for sid, secs in sorted(by_set.items()):
            rows = sorted(secs.items(), key=lambda kv: -kv[1][0])
            for n in range(2, len(rows) + 1):
                v = {B.SECTION_DEFS[sec][1]: i for sec, (_, i) in rows[:n]}
                out.append((self.items[rows[0][1][1]].get("setName", "set %d" % sid), v))
        return out

    def adopt(self, v, why):
        for slot, i in v.items():
            old = self.base[slot].get("id")
            if old != i:
                self.history.append((self.items[old]["name"] if old else "nothing", self.items[i]["name"], why))
        self.base = self.put(self.base, v)

    def clear_disallowed(self):
        """Replace what the lists leave out with the best-simming candidate."""
        for sec in self.cands:
            slots = [B.SECTION_DEFS[sec][1]]
            if sec in B.PAIRED:
                slots.append(slots[0] + 1)
            for slot in slots:
                g = self.base[slot].get("id")
                if not g or self.allowed(self.items[g]):
                    continue
                worn = {x.get("id") for x in self.base}
                ids = [i for i in self.cands[sec] if i not in worn]
                dps = self.sim([self.put(self.base, {slot: i}) for i in ids], 1500)
                best = max((d, i) for d, i in zip(dps, ids) if d is not None)[1]
                self.adopt({slot: best}, "left off the lists")

    def improve(self, scores):
        """Swap in whatever beats the set, until nothing does. scores (from
        self.score) pick each slot's five most promising items to retry."""
        for r in range(1, ROUNDS + 1):
            top = []
            for sec in self.cands:
                rows = sorted((k for k in scores if k[0] == sec), key=lambda k: -scores[k][0])
                top += rows[:5]
            fresh, base = self.score(top, 3000, r)
            scores.update(fresh)
            best = {}
            for (sec, i), (g, v) in fresh.items():
                if v and g > self.min_gain and g > best.get(sec, (0,))[0]:
                    best[sec] = (g, v)
            # Swaps don't add up (hit past the cap), so try the best one, the
            # best two, ... and the item sets, and keep whatever wins.
            moves, acc = [], {}
            for g, v in sorted(best.values(), key=lambda x: -x[0]):
                acc = {**acc, **v}
                moves.append(("better in this gear", dict(acc)))
            sets = self.set_moves(scores)
            tries = moves + sets
            if not tries:
                return
            dps = self.sim([self.base] * 4 + [self.put(self.base, v) for _, v in tries], 6000, 50 + r)
            base = sum(dps[:4]) / 4
            self.set_report = sorted(((d - base, name, v) for (name, v), d in zip(tries[len(moves):], dps[4 + len(moves):])
                                      if d is not None), key=lambda x: -x[0])
            d, (why, v) = max(((d, t) for d, t in zip(dps[4:], tries) if d is not None), key=lambda x: x[0])
            if d - base <= self.min_gain:
                return
            self.adopt(v, why)
            B.log("  round %d: %+.1f %s, %s" % (r, d - base, self.unit, ", ".join(self.items[i]["name"] for i in v.values())))
        B.log("  still improving after %d rounds" % ROUNDS)

    def run(self):
        B.log("%s %s" % (self.spec["list"], self.conf["title"]))
        self.set_report = []
        if self.tank:
            self.weigh()
        self.clear_disallowed()
        every = [(sec, i) for sec, ids in self.cands.items() for i in ids]
        self.improve(self.score(every, 800)[0])
        for attempt in range(3):
            scores, _ = self.score(every, 1500, 100)
            top = []
            for sec in self.cands:
                rows = sorted((k for k in scores if k[0] == sec), key=lambda k: -scores[k][0])
                top += rows[:9]
            fresh, self.dps = self.score(top, self.args.iterations * 2, 101)
            scores.update(fresh)
            # An item that looked weak in an earlier set can win in the final one.
            if attempt == 2 or max(g for g, _ in scores.values()) <= 2 * self.min_gain:
                break
            self.improve(dict(scores))
        self.final, = self.raw([self.base], self.args.iterations * 2, 101)
        # The best set's own two rings (trinkets) tie at 0: split them by how
        # each does alone.
        alone = {}
        for sec in B.PAIRED:
            slot = B.SECTION_DEFS[sec][1]
            a, b = self.base[slot]["id"], self.base[slot + 1]["id"]
            da, db = self.sim([self.put(self.base, {slot + 1: None}), self.put(self.base, {slot: None})], 6000, 102)
            alone[a], alone[b] = da, db
        self.worn = {g.get("id") for g in self.base}
        self.rows, self.missed = OrderedDict(), []
        for sec, ids in self.cands.items():
            rows = [(scores[(sec, i)][0], i) for i in ids if (sec, i) in scores]
            rows.sort(key=lambda x: (x[1] not in self.worn, -x[0], -alone.get(x[1], 0)))
            # A little ahead of the best set is sim noise: level with it.
            self.missed += [(sec, i, g) for g, i in rows if g > 2 * self.min_gain]
            self.rows[sec] = [(min(g, 0.0), i) for g, i in rows]
            self.rows[sec].sort(key=lambda x: (x[1] not in self.worn, -x[0], -alone.get(x[1], 0)))
        return self

    # -- output

    def write(self, db, sources):
        """(list text, report lines, {id: source entry})."""
        text, rep, new = [], [], {}
        title = "%s%s" % (self.spec["list"], self.conf["suffix"])
        rep.append("\n# %s\n" % title)
        if self.tank:
            best = "%.0f threat per second, TMI %.2f, %d defense on gear" % (
                self.final["threat"], self.final["tmi"], sum(B.item_def(self.items.get(i)) for i in self.worn))
        else:
            best = "%.1f DPS" % self.final["dps"]
        rep.append("Best set: %s, from WoWSims' `%s`.\n" % (best, self.spec["gear_sets"][self.conf["base"]]))
        if self.tank:
            rep.append("EP = 0.6 × threat / %.2f (threat per Strength) + 1.15 × TMI / %.4f (TMI per Stamina); a lower TMI "
                       "means smaller damage spikes.\n" % self.per)
        together = {}
        for i in self.worn:
            name = self.items[i].get("setName") if i else None
            if name:
                together[name] = together.get(name, 0) + 1
        if self.history:
            rep.append("Changed against WoWSims' set:\n")
            rep += ["- %s instead of %s (%s)" % (n, o, why) for o, n, why in self.history]
            rep.append("")
        if self.missed:
            rep.append("**Check these:** they beat the best set but weren't swapped in.\n")
            rep += ["- %s: %s %+.1f %s" % (sec, self.items[i]["name"], g, self.unit) for sec, i, g in self.missed]
            rep.append("")
            B.log("  WARNING: %d items beat the best set, see the report" % len(self.missed))
        if self.set_report:
            rep.append("\n## %s: item sets\n\nSeveral pieces together, against the best set.\n" % title)
            rep.append("| Set | Pieces | Δ %s |\n|---|---|---|" % self.unit)
            seen = set()
            for d, name, v in self.set_report:
                if name not in seen:
                    seen.add(name)
                    rep.append("| %s | %s | %+.1f |" % (name, ", ".join(self.items[i]["name"] for i in v.values()), d))
            rep.append("")
        for sec, rows in self.rows.items():
            farm = [i for _, i in rows if B.dungeon_find(self.items[i], self.exclude, self.max_phase, sec)]
            farm = set(farm[:2 if sec in B.PAIRED else 1])
            # Always there: guide items, dungeon picks and the best few by sim,
            # even past --max.
            keep = [x for n, x in enumerate(rows) if x[1] in self.guide or x[1] in farm or n < TOP_ROWS]
            worst = min((g for g, i in rows if i in self.guide), default=-1e9)
            room = max(0, self.args.max - len(keep))
            more = [x for x in rows if x not in keep]
            # New picks must beat a guide item, unless the slot would be short.
            keep += [x for n, x in enumerate(more) if x[0] > worst or n + len(keep) < MIN_ROWS][:room]
            keep.sort(key=rows.index)
            pins = self.spec.get("pins", {}).get(sec, {})
            for i, rank in sorted(pins.items(), key=lambda kv: kv[1]):
                hit = next((x for x in rows if x[1] == i), None)
                if hit:
                    keep = [x for x in keep if x[1] != i]
                    keep.insert(rank - 1, hit)
            text.append("# " + self.spec.get("headers", {}).get(sec, sec))
            rep.append("\n## %s: %s\n\n| # | Item | Δ %s | Stat weight EP | Def | Guide |\n|---|---|---|---|---|---|" % (title, sec, self.unit))
            for n, (g, i) in enumerate(keep, 1):
                it = self.items[i]
                tier = self.guide.get(i, (None, None))[1]
                note = "new pick" if tier is None else tier if tier.startswith("added") else "guide " + tier
                n_set = together.get(it.get("setName"), 0)
                df = B.item_def(it)
                text.append("%s%d  %s ; %s%s%s%s%s · %s" % (
                    B.SECTION_DEFS[sec][3], i, it["name"],
                    "ranked %s by hand · " % {1: "1st", 2: "2nd", 3: "3rd"}.get(pins[i], "%dth" % pins[i]) if i in pins else "",
                    "sim best" if g > -0.05 else "sim -%.1f %s" % (-g, self.unit),
                    " · wear %d of the set" % n_set if n_set >= WORN_TOGETHER else "",
                    " · +%d def" % df if self.tank and df else "",
                    " · dungeon pick" if i in farm else "", note))
                rep.append("| %d | %s (%d) | %+.1f | %.0f | %s | %s |" % (n, it["name"], i, g, B.item_ep(it, self.weights),
                                                                            df or "", tier or "—"))
                if i not in sources:
                    s = B.source_entry(it, db)
                    if s:
                        new[i] = s
            for g, i in rows:
                if (g, i) not in keep:
                    rep.append("| cut | %s (%d) | %+.1f | %.0f | %s | — |" % (self.items[i]["name"], i, g,
                                                                           B.item_ep(self.items[i], self.weights),
                                                                                B.item_def(self.items[i]) or ""))
        if self.unlisted:
            rep.append("\n## %s: skipped, no source listed\n\nStrong on paper, but WoWSims lists no way to get them.\n" % title)
            rep += ["- %s: %s (%d)" % (sec, self.items[i]["name"], i) for sec, i in self.unlisted]
        return "\n".join(text) + "\n", rep, new


def replace_list(text, name, body, source):
    """Put body into the named list in Seed.lua; the version goes up only when it changed."""
    block = B.seed_block(text, name)
    changed = body != block.group(1)
    text = text[:block.start(1)] + body + text[block.end(1):]
    hm = re.search(r'(name = "%s",\n(?:[ \t]*(?:spec|stage) = [^\n]*\n)*)((?:[ \t]*(?:source|version) = [^\n]*\n)*)([ \t]*text = \[\[)'
                   % re.escape(name), text)
    old = re.search(r"version = (\d+)", hm.group(2))
    ver = (int(old.group(1)) if old else 0) + (1 if changed or not old else 0)
    head = '    source = "%s",\n    version = %d,\n' % (source, ver)
    B.log("%s %s (version %d)" % ("rewrote" if changed else "kept", name, ver))
    return text[:hm.start()] + hm.group(1) + head + hm.group(3) + text[hm.end():]


def main(args):
    spec = B.SPECS[args.spec]
    rev = B.ensure_wowsims(args.wowsims, not args.no_update)
    db = json.load(open(os.path.join(args.wowsims, "assets", "database", "db.json")))
    items = {i["id"]: i for i in db["items"]}
    weights = B.ep_weights(args.wowsims, spec["presets"], B.stat_indexes(args.wowsims))
    gear_sets = {k: json.load(open(os.path.join(args.wowsims, spec["gear_dir"], v + ".gear.json")))["items"]
                 for k, v in spec["gear_sets"].items()}
    for gs in gear_sets.values():
        gs.extend({} for _ in range(17 - len(gs)))
    max_phase = B.current_phase(args.wowsims)
    seed_text = open(B.SEED).read()
    exclude = B.parse_exclude(seed_text)
    begin, end = "  -- bislists %s begin" % spec["list"], "  -- bislists %s end" % spec["list"]
    bare = re.sub(r"\n%s\n.*?\n%s" % (re.escape(begin), re.escape(end)), "", seed_text, flags=re.S)
    sources = B.parse_sources(bare)
    known = {int(x) for x in re.findall(r"(?m)^(?:[A-Za-z ]+: )?(\d+)  ", seed_text)}
    guide = load_guide(args.spec, items, exclude, known)

    report = ["# %s lists from WoWSims sims\n" % spec["list"],
              "WoWSims forever @ %s · phase %d · %s · %d iterations · seed %d\n"
              % (rev, max_phase, args.race, args.iterations * 2, args.seed),
              "Each list is ordered by the %s lost against its stage's best set (see `stages.py`). Rings and trinkets "
              "count with the better partner from that set. Numbers within about %s are level.\n"
              % (("EP", "3 EP") if spec["kind"] == "tank" else ("DPS", "2 DPS"))]
    new, bodies = {}, {}
    for stage in STAGES:
        st = Stage(args, args.spec, stage, items, gear_sets, weights[spec["ep"][STAGES[stage]["base"]]],
                   exclude, max_phase, guide).run()
        bodies[stage], rep, src = st.write(db, sources)
        report += rep
        new.update(src)
    path = args.report or os.path.join(B.HERE, "reports", args.spec + ".md")
    open(path, "w").write("\n".join(report) + "\n")
    B.log("report:", path)
    if not args.apply:
        return
    text = bare
    for stage, conf in STAGES.items():
        text = replace_list(text, spec["list"] + conf["suffix"], bodies[stage],
                            "WoWSims sims (%s, %s gear, %s)" % (rev, conf["title"], args.race))
    if new:
        src = "\n".join("  [%d] = { %s, %s }," % (i, c, json.dumps(t)) for i, (c, t) in sorted(new.items()))
        m = re.search(r"ns\.Seed\.SOURCES = \{.*?\n\}", text, re.S)
        text = text[:m.end() - 2] + "\n%s\n%s\n%s\n}" % (begin, src, end) + text[m.end():]
    open(B.SEED, "w").write(text)
