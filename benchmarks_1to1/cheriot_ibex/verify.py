#!/usr/bin/env python3
"""Compare fresh runs with the survey and read existing mapped reports."""
from pathlib import Path
import re
import sys

def check(name, actual, expected):
    if actual != expected:
        sys.exit(f"Mismatch: {name}: observed {actual}, expected {expected}")
    print(f"Matched {name}: {actual}")

def field(pattern, text):
    match = re.search(pattern, text, re.M)
    if not match:
        sys.exit(f"Missing output matching {pattern}")
    return match[1]

mode = sys.argv[1]
if mode in ("verilator", "all"):
    log = Path("verilator/verilator_sim.log").read_text()
    expected = [
        "T1: fetches=58 data_reads=1 data_writes=0",
        "CHERI faults=1 mepc=00100094",
        "T2: data_reads=1 oob_reads(0x00100088)=0",
        "CHERI faults=1 mepc=0010008c",
        "T3 revoked=0 lookups=1 clears=0 c6_valid=1 target_reads=1 faults=0 mepc=00000000",
        "T3 revoked=1 lookups=1 clears=1 c6_valid=0 target_reads=0 faults=1 mepc=00100088",
        "T4: tbre_seen_active=1 range_reads=8 tsmap_lookups=0",
        "T5: stream_fetches=72 fatal_seen=0",
    ]
    rows = [line.replace("[OBSERVED] ", "") for line in log.splitlines()
            if line.startswith(("[OBSERVED]", "CHERI faults="))]
    check("T1-T5 observations", rows, expected)
if mode in ("yosys", "all"):
    log = Path("yosys/yosys_cheriot.log").read_text()
    stats = log.rsplit("=== cheriot_top ===", 1)[-1]
    for key, count in [("wires", 34352), ("wire bits", 69059), ("cells", 40140)]:
        check(key, int(field(r"^\s*(\d+) " + key + r"\s*$", stats)), count)
    check("flip-flops", sum(map(int, re.findall(r"^\s*(\d+)\s+\$_DFF", stats, re.M))), 3225)
    problems = re.findall(r"Found and reported (\d+) problems", log)
    check("final problems", problems[-1:] , ["0"])
    print("Review warnings:", field(r"^Warnings: (.*)", log))
if mode == "archive":
    dc = Path("design_compiler")
    area = float(field(r"Total cell area:\s*([\d.]+)", (dc / "area_hier.rpt").read_text()))
    check("archived kGE", round(area / 310.8, 2), 45.51)
    slack = re.findall(r"slack \(\w+\)\s+([-\d.]+)", (dc / "timing.rpt").read_text())
    check("archived worst slack (ns)", min(map(float, slack)), -2.43)
    power = field(r"^Total\s+.*?\s([\d.]+) mW\s*$", (dc / "power.rpt").read_text())
    check("archived grouped power (mW)", float(power), 4.9808)
    for baseline, score in [(2.086, 1.811), (2.086, 1.624), (2.017, 1.892)]:
        print(f"Published scores {baseline} to {score}: {100*(baseline-score)/baseline:.2f}% lower")
