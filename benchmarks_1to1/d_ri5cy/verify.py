#!/usr/bin/env python3
"""Compare a D-RI5CY run with the published survey evidence. No EDA invocation."""
from pathlib import Path
import re
import sys

here = Path(__file__).resolve().parent
if len(sys.argv) != 2:
    sys.exit("Use python3 verify.py archive or python3 verify.py /tmp/dri5cy.XXXXXXXX")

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
    area, power = [], []
    for prefix, expected in [("baseline_", (33.00, 1.17, 0.5394436)),
                             ("", (34.05, 0.75, 0.5662736))]:
        a, t, p = [(here / "design_compiler" / (prefix + f + ".rpt")).read_text()
                   for f in ("area_hier", "timing", "power")]
        area.append(float(field(r"Total cell area:\s*([\d.]+)", a)))
        slack = min(map(float, re.findall(r"slack \(\w+\)\s+([-\d.]+)", t)))
        power.append(sum(float(field(name + r"\s*=\s*([\d.]+) uW", p))
                         for name in ["Total Dynamic Power", "Cell Leakage Power"]) / 1000)
        match(prefix + "kGE, slack ns, power mW",
              (round(area[-1]/310.8, 2), slack, round(power[-1], 7)), expected)
    for label, values, expected in [("area", area, 3.18), ("power", power, 4.97)]:
        match(f"{label} +{expected}%", round(100*(values[1]/values[0]-1), 2), expected)
    sys.exit(0)

out = Path(sys.argv[1]) / "benchmarks_1to1/d_ri5cy"
sim = (out / "verilator/run.log").read_text()
rows = [line for line in sim.splitlines() if line.startswith("mask=")]
expected = []
for mask in range(16):
    for enabled in (0, 1):
        trap = int(enabled and mask != 0)
        expected.append(f"mask={mask:x} check={enabled} result=00000044 tag={int(mask != 0)} "
                        f"writes=1 exception={trap} handler={trap*238:08x} continuation={1-trap}")
match("32 observations including 15 accepted writes on traps", rows, expected)
match("failed denial assertion", "Denied target received writes" in sim, True)
log = (out / "yosys/yosys_dri5cy.log").read_text()
stats = log.rsplit("=== riscv_core ===", 1)[-1]
for label, count in [("wires", 35665), ("wire bits", 53268), ("cells", 41561)]:
    match(f"{count} {label}", int(field(r"^\s*(\d+)\s+" + label + r"\s*$", stats)), count)
ff = sum(map(int, re.findall(r"^\s*(\d+)\s+\$_\w*DFF", stats, re.M)))
match("2664 flip-flops", ff, 2664)
checks = re.findall(r"Found and reported (\d+) problems", log)
match("one unresolved structural problem", checks[-1:], ["1"])
match("jump-target tag loop", "ex_stage_i.jump_target_o_tag" in log.rsplit("Checking module riscv_core", 1)[-1], True)
print("Reproduction matched. Store suppression FAILED. Yosys reported a logic loop.")
