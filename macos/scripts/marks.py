#!/usr/bin/env python3
"""The components inspect mode knows: ComponentTokens.swift is up to date with the sources, every component it lists is named by a
`.marked("id")` somewhere in them, and every mark names a listed component.

    python3 -I macos/scripts/marks.py
"""
import re
import subprocess
import sys
from pathlib import Path

SOURCES = Path(__file__).resolve().parents[1] / "swift/Sources"
TABLE = SOURCES / "Wormhole/Inspect/ComponentTokens.swift"
# The id is the first argument; inspect mode's `style:`, `file:` and `line:` may follow it.
MARK = re.compile(r'\.marked\("([^"]+)"[,)]')
LISTED = re.compile(r'^        "([^"]+)": \[$', re.M)


def main() -> int:
    stale = subprocess.run([sys.executable, "-I", str(Path(__file__).with_name("gen-component-tokens.py")), "--check"]).returncode
    listed = set(LISTED.findall(TABLE.read_text()))
    marked = {m for p in SOURCES.rglob("*.swift") for m in MARK.findall(p.read_text())}
    if listed - marked:
        print(f"marks: listed components that no view marks: {', '.join(sorted(listed - marked))}")
    if marked - listed:
        print(f"marks: marks that name no listed component: {', '.join(sorted(marked - listed))}")
    if stale or listed != marked:
        return 1
    print(f"marks: ok ({len(listed)} components)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
