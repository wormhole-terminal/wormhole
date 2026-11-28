#!/usr/bin/env python3
"""Two readings of the Swift app's spacing, for checking a screen's alignment with numbers instead of by eye.

    python3 -I macos/scripts/design.py lines [reply.txt] [--within 8] [--scale 2]
    python3 -I macos/scripts/design.py census [--files]

lines   reads a `marked` reply of the control folder (inspect mode on: every element of the design with its frame, from
        the content's top left; a file, or stdin) and prints
          near misses   two edges that are closer than `--within` points and not the same line: a reader's eye takes them
                        for one line drawn twice. Only edges that can be read as one line are held against each other:
                        the two elements lie along that line (one above the other for a left or right edge, side by side
                        for a top or bottom one) and no further apart than `--reach`. Left out are an element inside
                        another or inside a frame that ends on the other's line (that distance is padding), two that
                        share their middle (a small thing centred beside a large one) and what is never drawn (`--skip`,
                        the resize handles);
          between       a frame that does not start or end on a device pixel (`--scale` pixels a point): its edge is drawn
                        over two pixels and looks soft.
        A rounded corner is no place to measure a card in a picture: its straight edge starts a radius in. The frames here
        are the layout's own. Exit status 1 when it found any, so a script can hold a screen to "no near misses".
census  counts the lengths the views are built from: `CGFloat` constants and the numbers written into padding, spacing,
        frame and offset, in the ui targets and the app (the Studio's samples and the driving tools aside). It prints each
        value from 1 to 64 (what spaces things; larger ones are widths of windows and columns, smaller ones shares) with how
        often it is written and whether it is on the 4-pt grid (`grid`), half a step (`half`) or neither (`off`); `--files`
        adds where. The total is a number to bring down, not a rule: the chrome keeps the GPUI app's own numbers on purpose
        (`WindowUI/Chrome.swift`).
"""

from __future__ import annotations

import argparse
import re
import sys
from collections import defaultdict
from pathlib import Path

SOURCES = Path(__file__).resolve().parent.parent / "swift" / "Sources"
GRID = 4
# Two positions the app printed to a hundredth are one line when they differ by no more than the rounding can.
SAME = 0.02
# The census counts what spaces things: a width of a window or a column is no spacing, a value under one is a share.
SPACING = (1, 64)
# What draws no screen of the app: samples, previews, the driving tools, generated bindings, the scales themselves.
SKIPPED = re.compile(r"(^|/)(StudioUI|Driving|Previews|Samples|WormholeBindings|UniFFISource|Scale)(/|$)")
CONSTANT = re.compile(r"\b(?:static\s+)?(?:let|var)\s+\w+\s*:\s*CGFloat\s*=\s*(-?\d+(?:\.\d+)?)\s*$")
# A call that takes lengths, and each number among its arguments (`.padding(8)`, `.frame(width: 4, height: 8)`).
CALL = re.compile(r"\.(?:padding|frame|offset)\(([^()\n]*)\)|\bspacing:\s*(-?\d+(?:\.\d+)?)\s*[,)]")
ARGUMENT = re.compile(r"(?:^|[:,])\s*(-?\d+(?:\.\d+)?)\s*(?=,|$)")


class Frame:
    def __init__(self, name: str, x: float, y: float, w: float, h: float) -> None:
        self.name, self.x, self.y, self.w, self.h = name, x, y, w, h

    def holds(self, other: "Frame") -> bool:
        return self.x <= other.x and self.y <= other.y and self.x + self.w >= other.x + other.w and self.y + self.h >= other.y + other.h

    def span(self, axis: str) -> tuple[float, float]:
        return (self.x, self.x + self.w) if axis == "x" else (self.y, self.y + self.h)

    def edges(self, axis: str) -> list[tuple[float, str]]:
        low, high = self.span(axis)
        return [(low, "left" if axis == "x" else "top"), (high, "right" if axis == "x" else "bottom")]


def apart(a: tuple[float, float], b: tuple[float, float]) -> float:
    """The room between two spans; negative while they overlap."""
    return max(a[0], b[0]) - min(a[1], b[1])


def padded(inner: Frame, line: float, axis: str, frames: list[Frame]) -> bool:
    """Whether `inner` lies in a frame that has an edge on `line`."""
    return any(outer is not inner and outer.holds(inner) and min(abs(line - edge) for edge in outer.span(axis)) <= SAME for outer in frames)


def number(value: float) -> str:
    return str(int(value)) if value == int(value) else f"{value:.2f}"


def lines(text: str, within: float, scale: float, reach: float, skip: set[str]) -> int:
    frames = []
    for line in text.splitlines():
        parts = line.split()
        if len(parts) == 6 and parts[0] == "marked":
            try:
                if parts[1] not in skip:
                    frames.append(Frame(parts[1], *map(float, parts[2:])))
            except ValueError:
                continue
    if not frames:
        print("design lines: no `marked <id> x y w h` lines (send `inspect on`, then `marked`)")
        return 2
    found = 0
    for axis in "xy":
        # (lower position, upper position) -> the edges on each of the two lines
        misses: dict[tuple[float, float], tuple[set[str], set[str]]] = defaultdict(lambda: (set(), set()))
        for i, a in enumerate(frames):
            for b in frames[i + 1:]:
                span_a, span_b, other = a.span(axis), b.span(axis), "y" if axis == "x" else "x"
                along = apart(span_a, span_b) < 0 and apart(a.span(other), b.span(other)) < reach
                centred = abs(sum(span_a) - sum(span_b)) < 1
                if a.holds(b) or b.holds(a) or not along or centred:
                    continue
                for pa, side_a in a.edges(axis):
                    for pb, side_b in b.edges(axis):
                        # Padding again: one of them stands inside a frame whose edge is the other's line.
                        if padded(a, pb, axis, frames) or padded(b, pa, axis, frames):
                            continue
                        if SAME < abs(pa - pb) < within:
                            (low, low_name), (high, high_name) = sorted([(pa, f"{a.name} {side_a}"), (pb, f"{b.name} {side_b}")])
                            misses[(low, high)][0].add(low_name)
                            misses[(low, high)][1].add(high_name)
        for (low, high), (at_low, at_high) in sorted(misses.items()):
            found += 1
            print(f"near miss {axis}  {number(high - low):>5} apart   {number(low)}: {', '.join(sorted(at_low))}   |   {number(high)}: {', '.join(sorted(at_high))}")
    for frame in frames:
        soft = [f"{name} {number(value)}" for name, value in (("x", frame.x), ("y", frame.y), ("right", frame.x + frame.w), ("bottom", frame.y + frame.h))
                if abs(value * scale - round(value * scale)) > 0.01]
        if soft:
            found += 1
            print(f"between pixels  {frame.name}  {', '.join(soft)}")
    print(f"design lines: {len(frames)} elements, {found} to look at" if found else f"design lines: {len(frames)} elements, every line is one line")
    return 1 if found else 0


def census(show_files: bool) -> int:
    places: dict[float, list[str]] = defaultdict(list)
    for path in sorted(SOURCES.rglob("*.swift")):
        rel = path.relative_to(SOURCES).as_posix()
        target = rel.split("/")[0]
        if SKIPPED.search(rel) or not (target.endswith("UI") or target in {"AuxWindows", "DesignSystem", "Wormhole"}):
            continue
        for at, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
            code = line.split("//")[0]
            values = [m.group(1) for m in CONSTANT.finditer(code)]
            for arguments, spacing in CALL.findall(code):
                values += [spacing] if spacing else ARGUMENT.findall(arguments)
            for value in values:
                if SPACING[0] <= abs(float(value)) <= SPACING[1]:
                    places[abs(float(value))].append(f"{rel}:{at}")
    total = sum(map(len, places.values()))
    off = sum(len(where) for value, where in places.items() if value % GRID)
    for value, where in sorted(places.items()):
        grid = "grid" if value % GRID == 0 else "half" if value % (GRID / 2) == 0 else "off"
        print(f"{number(value):>7}  {len(where):>4}  {grid}" + ("  " + " ".join(where[:6]) + (" …" if len(where) > 6 else "") if show_files else ""))
    print(f"design census: {total} lengths from {SPACING[0]} to {SPACING[1]} written in the views, {len(places)} different values, {off} written off the {GRID}-pt grid")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    sub = parser.add_subparsers(dest="command", required=True)
    p = sub.add_parser("lines")
    p.add_argument("reply", nargs="?")
    p.add_argument("--within", type=float, default=8)
    p.add_argument("--scale", type=float, default=2)
    p.add_argument("--reach", type=float, default=64)
    p.add_argument("--skip", default="resize.handle", help="ids that are never drawn, comma separated")
    c = sub.add_parser("census")
    c.add_argument("--files", action="store_true")
    args = parser.parse_args()
    if args.command == "census":
        return census(args.files)
    text = Path(args.reply).read_text(encoding="utf-8") if args.reply else sys.stdin.read()
    return lines(text, args.within, args.scale, args.reach, set(args.skip.split(",")))


if __name__ == "__main__":
    sys.exit(main())
