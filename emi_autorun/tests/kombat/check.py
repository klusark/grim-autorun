"""tests/kombat: the monkey's moves of a log against the chances act3_lib's a3k_monkey_dist gave for them.

Reads the "KT monkey m vs g: beats .. loses .. draw .. foul .." lines and the "KT was <kind>" line after each, and prints for every
kind the number of moves expected (the sum of the chances) and seen, a chi-square over the kinds, and every move whose kind had no
chance at all (a rule of the game the model has wrong). Exit status 1 when there is such a move or the chi-square is past 16.3 (3
degrees of freedom, p = 0.001).
"""
import re
import sys

KINDS = ("beats", "loses", "draw", "foul")
pat_m = re.compile(r"KT monkey (\d) vs (\d): beats ([\d.]+) loses ([\d.]+) draw ([\d.]+) foul ([\d.]+)")
pat_w = re.compile(r"KT was (\w+)")
expected = dict.fromkeys(KINDS, 0.0)
seen = dict.fromkeys(KINDS, 0)
impossible = []
pending = None
moves = 0
for line in open(sys.argv[1], encoding="latin-1"):
    m = pat_m.search(line)
    if m:
        pending = (int(m.group(1)), int(m.group(2)), dict(zip(KINDS, map(float, m.group(3, 4, 5, 6)))))
        continue
    w = pat_w.search(line)
    if w and pending:
        kind = w.group(1)
        if kind in KINDS:
            moves += 1
            for k in KINDS:
                expected[k] += pending[2][k]
            seen[kind] += 1
            if pending[2][kind] < 1e-6:
                impossible.append((pending, kind))
        pending = None
chi = 0.0
for k in KINDS:
    print(f"{k:6s} expected {expected[k]:7.2f}  seen {seen[k]:4d}")
    if expected[k] > 0.5:
        chi += (seen[k] - expected[k]) ** 2 / expected[k]
print(f"{moves} moves, chi-square {chi:.2f}")
for p, kind in impossible:
    print(f"IMPOSSIBLE: monkey {p[0]} vs {p[1]} was {kind}, chances {p[2]}")
sys.exit(1 if impossible or chi > 16.3 else 0)
