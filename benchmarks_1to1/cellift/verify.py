#!/usr/bin/env python3
"""Compare a CellIFT run with the published survey evidence. No EDA invocation."""
from pathlib import Path
import re
import sys

here = Path(__file__).resolve().parent
if len(sys.argv) != 2:
    sys.exit("Use python3 verify.py archive or python3 verify.py ~/cellift.XXXXXXXX")

def match(name, value, expected):
    if value != expected:
        sys.exit(f"{name}: observed {value!r}, expected {expected!r}")
    print(f"Matched {name}")

def field(pattern, text):
    m = re.search(pattern, text, re.M)
    if not m:
        sys.exit(f"Missing evidence: {pattern}")
    return m[1]

if sys.argv[1] == "archive":
    values = []
    for prefix, expected in [
            ("baseline", (5302.292412, 17.06, 13204, 1966, 0.0, 61.8216)),
            ("cellift", (16902.724774, 54.38, 48059, 3898, 0.0, 64.3506))]:
        a, t, p = [(here / "design_compiler" / f"{prefix}_{f}.rpt").read_text()
                   for f in ("area", "timing", "power")]
        area = float(field(r"Total cell area:\s*([\d.]+)", a))
        cells = int(field(r"Number of cells:\s*(\d+)", a))
        seq = int(field(r"Number of sequential cells:\s*(\d+)", a))
        slack = min(map(float, re.findall(r"slack \(\w+\)\s+([-\d.]+)", t)))
        mw = float(field(r"^Total\s+.*?\s([\d.]+) mW\s*$", p))
        match(prefix, (area, round(area/310.8, 2), cells, seq, slack, mw), expected)
        values.append((area, mw))
    match("3.19x area", round(values[1][0]/values[0][0], 2), 3.19)
    match("+4.09% power", round(100*(values[1][1]/values[0][1]-1), 2), 4.09)
    sys.exit(0)

from itertools import product

out = Path(sys.argv[1]).expanduser() / "benchmarks_1to1/cellift"
log = (out / "yosys/yosys.log").read_text()
sections = log.split("=== CellIFT-Instrumented Ibex Yosys Stats ===")
match("two synthesis runs", len(sections), 2)
for section, count in zip(sections, (17470, 83710)):
    stats = section.rsplit("=== ibex_top ===", 1)[-1]
    match(f"{count} generic cells", int(field(r"^\s*(\d+) cells\s*$", stats)), count)
    match("final structural check", re.findall(r"Found and reported (\d+) problems", section)[-1:], ["0"])

sim = (out / "verilator/run.log").read_text()
trace = [line.split() for line in sim.splitlines() if line.startswith("TRACE ")]
match("store count", len(trace), 388)
vectors = [(0x1234, 0xff, 0, 12)]
for i in range(32):
    vectors.extend([(0, 1 << i, 0x555, 12), (0xffffffff, 1 << i, 0x2aa, 60)])
for i in range(16):
    vectors.extend([(i, 0, 0x7ff, 12), (i, 15, i, i << 2)])

def outputs(x, keep, idx):
    total = (x + 1) & 0xffffffff
    return [(0x10000, 90), (0x10008, total), (0x1000c, total & keep),
            (0x1000c + (total & idx), 90)]

def varying(values):
    # A bit varies exactly when both zero and one occur in its column.
    ones, common = 0, 0xffffffff
    for value in values:
        ones |= value
        common &= value
    return ones ^ common

extra = []
for trial, (value, labels, keep, idx) in enumerate(vectors, 1):
    bits = [1 << b for b in range(32) if labels & (1 << b)]
    possibilities = [outputs((value & ~labels) | sum(assignment), keep, idx)
                     for assignment in product(*[(0, bit) for bit in bits])]
    for store, nominal in enumerate(outputs(value, keep, idx)):
        row = trace[(trial - 1)*4 + store]
        if row[:3] != ["TRACE", str(trial), str(store)]:
            sys.exit(f"Unexpected order: {row}")
        addr, data, atag, dtag = (int(x, 16) for x in row[3:])
        expected_a, expected_d = [varying(p[store][i] for p in possibilities) for i in (0, 1)]
        if (addr, data) != nominal or dtag != expected_d or (atag & expected_a) != expected_a:
            sys.exit(f"Unexpected value, payload mask or missing address bit: {row}")
        if atag != expected_a:
            if store != 3:
                sys.exit(f"Unexpected dependency on a fixed address: {row}")
            extra.append((trial, expected_a, atag))
match("strict address supersets", extra, [
    (3, 0x44, 0x7c), (5, 0x44, 0x7c), (7, 0x44, 0x7c), (9, 0x48, 0x78),
    (77, 0x1c, 0x3c), (79, 0x18, 0x38), (81, 0x1c, 0x3c),
    (93, 0x1c, 0x3c), (95, 0x18, 0x38), (97, 0x1c, 0x3c)])
match("strict simulator failure", "Dependency mismatch" in sim, True)
print("Reproduced 87/97 exact pointer masks and 10 with extra bits. Strict precision FAILED.")
