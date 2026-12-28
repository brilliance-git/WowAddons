#!/usr/bin/env python3
"""Checks that every pull request must pass before it is merged.

  python3 scripts/check.py                     # check the files as they are
  python3 scripts/check.py --base origin/main  # also: changed addons need a new version

Needs git and Lua 5.1's luac (apt-get install lua5.1), the version WoW uses.
"""
import argparse
import re
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
errors = []


def git(*args):
    return subprocess.run(["git", "-C", str(ROOT), *args], check=True,
                          capture_output=True, text=True, errors="replace").stdout


def text(path):
    return path.read_text(encoding="utf-8-sig", errors="replace")


def toc_version(toc):
    m = re.search(r"^## Version:\s*(\S+)", toc, re.M)
    return m.group(1) if m else None


def check_files(files):
    luac = shutil.which("luac5.1")
    if not luac:
        sys.exit("luac5.1 not found: install lua5.1")
    for f in files:
        path = ROOT / f
        if path.suffix == ".lua":
            r = subprocess.run([luac, "-p", str(path)], capture_output=True, text=True)
            if r.returncode:
                errors.append(f"{f}: {r.stderr.strip()}")
        if path.suffix in (".lua", ".toc", ".xml", ".md", ".py", ".ps1", ".yml"):
            if re.search(r"^(<{7} |>{7} )", text(path), re.M):
                errors.append(f"{f}: merge conflict marker")


def check_addon(name, files, readme):
    folder = ROOT / name
    toc = text(folder / f"{name}.toc")
    for line in toc.splitlines():
        line = line.strip()
        # Compare with git's list, so a wrong upper/lower case fails too.
        if line and not line.startswith("#") and f"{name}/{line}".replace("\\", "/") not in files:
            errors.append(f"{name}.toc lists {line}, which is not in the repo")

    for shared in (ROOT / "shared").glob("*.lua"):
        copy = folder / shared.name
        if copy.exists() and copy.read_bytes() != shared.read_bytes():
            errors.append(f"{name}/{shared.name} differs from shared/{shared.name}: edit the shared one and copy it")

    version = toc_version(toc)
    if not version:
        errors.append(f"{name}.toc has no ## Version")
        return
    log = folder / "CHANGELOG.md"
    newest = re.search(r"^## (\S+)", text(log), re.M) if log.exists() else None
    if not newest or newest.group(1) != version:
        errors.append(f"{name}: newest CHANGELOG.md entry is {newest and newest.group(1)}, the .toc says {version}")
    row = re.search(rf"\]\({re.escape(name)}/README\.md\)\s*\|\s*(\S+)", readme)
    if not row or row.group(1) != version:
        errors.append(f"{name}: README.md table says {row and row.group(1)}, the .toc says {version}")


def check_bumped(addons, base):
    base = git("merge-base", base, "HEAD").strip()
    changed = git("diff", "--name-only", base, "HEAD").splitlines()
    for name in addons:
        if not any(f.startswith(name + "/") and not f.endswith(".md") for f in changed):
            continue
        old = subprocess.run(["git", "-C", str(ROOT), "show", f"{base}:{name}/{name}.toc"],
                             capture_output=True, text=True, errors="replace")
        if old.returncode == 0 and toc_version(old.stdout) == toc_version(text(ROOT / name / f"{name}.toc")):
            errors.append(f"{name} changed but its version did not")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--base", help="branch or commit to compare versions with")
    args = ap.parse_args()

    files = {f for f in git("ls-files").splitlines() if (ROOT / f).is_file()}
    addons = sorted(f.split("/")[0] for f in files if re.fullmatch(r"([^/]+)/\1\.toc", f))
    check_files(sorted(files))
    readme = text(ROOT / "README.md")
    for name in addons:
        check_addon(name, files, readme)
    if args.base:
        check_bumped(addons, args.base)

    for e in errors:
        print(f"FAIL  {e}")
    print(f"{len(addons)} addons, {len(files)} files, {len(errors)} problems")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
