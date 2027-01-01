#!/usr/bin/env python3
"""Compare a OpenTitan run with the published survey evidence. No EDA invocation."""
from pathlib import Path
import re
import sys

here = Path(__file__).resolve().parent
if len(sys.argv) != 2:
    sys.exit("Use python3 verify.py archive or python3 verify.py /tmp/opentitan.XXXXXXXX")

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
            ("baseline", (6242.284851, 20.08, 14939, 1966, 0.0, 310.2911)),
            ("opentitan", (26214.825680, 84.35, 63995, 5760, 0.0, 322.6686))]:
        a, t, p = [(here / "design_compiler" / f"{prefix}_{f}.rpt").read_text()
                   for f in ("area", "timing", "power")]
        area = float(field(r"Total cell area:\s*([\d.]+)", a))
        cells = int(field(r"Number of cells:\s*(\d+)", a))
        seq = int(field(r"Number of sequential cells:\s*(\d+)", a))
        slack = min(map(float, re.findall(r"slack \(\w+\)\s+([-\d.]+)", t)))
        mw = float(field(r"^Total\s+.*?\s([\d.]+) mW\s*$", p))
        match(prefix, (area, round(area/310.8, 2), cells, seq, slack, mw), expected)
        values.append((area, mw))
    match("4.20x area", round(values[1][0]/values[0][0], 2), 4.20)
    match("+3.99% power", round(100*(values[1][1]/values[0][1]-1), 2), 3.99)
    sys.exit(0)

out = Path(sys.argv[1]) / "benchmarks_1to1/opentitan"
def observations(text):
    return [s for s in text.splitlines() if s.startswith(("PASS ", "case="))]
expected = observations((here / "result.md").read_text())
match("reference records", len(expected), 13)
for directory, rows in [("verilator", expected[:3]), ("dpe", expected[3:])]:
    match(directory, observations((out / directory / "run.log").read_text()), rows)

log = (out / "yosys/yosys.log").read_text()
stats = log.rsplit("=== ibex_top ===", 1)[-1]
for label, count in [("wires", 75776), ("wire bits", 149024), ("cells", 91199)]:
    match(f"{count} {label}", int(field(r"^\s*(\d+)\s+" + label + r"\s*$", stats)), count)
ff = sum(map(int, re.findall(r"^\s*(\d+)\s+\$_\w*DFF", stats, re.M)))
match("5744 flip-flops", ff, 5744)
match("one latch", int(field(r"^\s*(\d+)\s+\$_DLATCH_N_", stats)), 1)
match("final structural check", re.findall(r"Found and reported (\d+) problems", log)[-1:], ["0"])
