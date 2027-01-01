#!/usr/bin/env python3
"""Compare a Donky run with the published survey evidence. No EDA invocation."""
from pathlib import Path
import re
import sys

here = Path(__file__).resolve().parent
if len(sys.argv) != 2:
    sys.exit("Use python3 verify.py archive or python3 verify.py /tmp/donky.XXXXXXXX")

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
    match("core kGE", round(area / 310.8, 2), 215.54)
    slack = re.findall(r"slack \(\w+\)\s+([-\d.]+)", (dc / "timing.rpt").read_text())
    match("minimum reported slack (ns)", min(map(float, slack)), 1.31)
    power = field(r"^Total\s+.*?\s([\d.]+) mW\s*$", (dc / "power.rpt").read_text())
    match("grouped power (mW)", float(power), 2.4464)
else:
    root = Path(sys.argv[1])
    out = root / "benchmarks_1to1/donky"
    if not out.is_dir():
        sys.exit("Supply the Run directory printed at startup, not the Outputs path")
    sim = out / "verilator/verilator_sim.log"
    synth = out / "yosys/yosys_donky.log"
    def observations(text):
        return [s for s in text.splitlines() if s.startswith(("[OBSERVED]", "[VERDICT]"))]
    expected = observations((here / "result.md").read_text())
    match("reference line count", len(expected), 7)
    match("all five directed cases", observations(sim.read_text()), expected)
    log = synth.read_text()
    stats = log.split("=== donky_top ===")[-1]
    for label, count in [("wires", 27832), ("wire bits", 1166928), ("ports", 10),
                         ("port bits", 495), ("cells", 29844), ("sram", 18)]:
        match(f"{count} {label}", int(field(r"^\s*(\d+)\s+" + label + r"\s*$", stats)), count)
    print("Inspect warnings:", field(r"^Warnings: (.*)", log))
