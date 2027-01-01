#!/usr/bin/env python3
"""Compare a Protego run with the published survey evidence. No EDA invocation."""
from pathlib import Path
import re
import sys

here = Path(__file__).resolve().parent
if len(sys.argv) != 2:
    sys.exit("Use python3 verify.py archive or python3 verify.py /tmp/protego.XXXXXXXX")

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
    dc = here / "design_compiler"
    area = float(field(r"Total cell area:\s*([\d.]+)", (dc / "area_hier.rpt").read_text()))
    match("filter kGE", round(area / 310.8, 2), 62.04)
    slack = re.findall(r"slack \(\w+\)\s+([-\d.]+)", (dc / "timing.rpt").read_text())
    match("minimum reported slack (ns)", min(map(float, slack)), -0.11)
    power = field(r"^Total\s+.*?\s([\d.]+) mW\s*$", (dc / "power.rpt").read_text())
    match("grouped power (mW)", float(power), 13.8661)
else:
    root = Path(sys.argv[1])
    out = root / "benchmarks_1to1/protego"
    if not out.is_dir():
        sys.exit("Supply the Run directory printed at startup, not the Outputs path")
    sim = out / "verilator/verilator_sim.log"
    synth = out / "yosys/yosys_protego.log"
    def observations(text):
        return [s for s in text.splitlines() if s.startswith(("[OBSERVED]", "[VERDICT]"))]
    expected = observations((here / "result.md").read_text())
    match("reference line count", len(expected), 15)
    match("all six directed cases", observations(sim.read_text()), expected)
    log = synth.read_text()
    stats = log.split("=== protego_top ===")[-1]
    for label, count in [("wires", 33826), ("wire bits", 100263), ("cells", 36006)]:
        match(f"{count} {label}", int(field(r"^\s*(\d+)\s+" + label + r"\s*$", stats)), count)
    ff = sum(map(int, re.findall(r"^\s*(\d+)\s+\$_\w*DFF", stats, re.M)))
    match("1198 flip-flops", ff, 1198)
    problems = re.findall(r"Found and reported (\d+) problems", log)
    print("Structural checks in order:", problems)
    match("final check", problems[-1:], ["0"])
    print("Inspect warnings:", field(r"^Warnings: (.*)", log))
