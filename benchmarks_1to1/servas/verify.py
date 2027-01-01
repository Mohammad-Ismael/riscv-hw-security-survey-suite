#!/usr/bin/env python3
"""Read fresh simulation and synthesis logs, or inspect archived reports."""
from pathlib import Path
import re
import sys

here = Path(__file__).resolve().parent
if len(sys.argv) != 2:
    sys.exit("Use python3 verify.py archive or python3 verify.py /tmp/servas.XXXXXXXX")

def check(label, actual, expected):
    if actual != expected:
        sys.exit(f"{label}: got {actual!r}, expected {expected!r}")
    print(f"Matched {label}")

def field(pattern, text):
    found = re.search(pattern, text, re.M)
    if not found:
        sys.exit("Missing evidence: " + pattern)
    return found[1]

if sys.argv[1] == "archive":
    folder = here / "design_compiler"
    for prefix, label, expected in [
        ("", "core", (203432, 277.06, 1.88, 3.1573)),
        ("memsec_", "provisional engine arithmetic only", (61368, 89.07, 6.94, 0.8078))
    ]:
        area, timing, power = [(folder / (prefix + f + ".rpt")).read_text()
                               for f in ("area_hier", "timing", "power")]
        cells = int(field(r"Number of cells:\s*(\d+)", area))
        kge = float(field(r"Total cell area:\s*([\d.]+)", area)) / 310.8
        slack = min(map(float, re.findall(r"slack \(\w+\)\s+([-\d.]+)", timing)))
        mw = float(field(r"^Total\s+.*?\s([\d.]+) mW\s*$", power))
        check(label, (cells, round(kge, 2), slack, mw), expected)
else:
    out = Path(sys.argv[1]) / "benchmarks_1to1/servas"
    report = (here / "result.md").read_text()
    for variant, verdict, count in [("upstream", "FAIL", 0), ("adjusted", "PASS", 6)]:
        log = (out / "verilator" / (variant + ".log")).read_text()
        reference = report.split("### " + variant + "\n")[1].split("~~~text")[1].split("~~~")[0]
        def rows(text):
            return [line for line in text.splitlines() if line.startswith("case=")]
        check(variant + " case count", len(rows(log)), 6)
        check(variant + " observations", rows(log), rows(reference))
        check(variant + " case results", re.findall(r"^case result=(\w+)", log, re.M), [verdict]*6)
        check(variant + " summary", field(r"^\[SUMMARY\] (\d+)/6 cases passed", log), str(count))
        if "[VERDICT] " + verdict not in log:
            sys.exit("Missing final verdict for " + variant)
    log = (out / "yosys/yosys_servas.log").read_text()
    stats = log.split("=== servas_top ===")[-1]
    for label, count in [("wires", 32977), ("wire bits", 1540004), ("ports", 6), ("cells", 38466)]:
        check(f"{count} {label}", int(field(r"^\s*(\d+)\s+" + label + r"\s*$", stats)), count)
    print("Inspect warnings:", field(r"^Warnings: (.*)", log))
