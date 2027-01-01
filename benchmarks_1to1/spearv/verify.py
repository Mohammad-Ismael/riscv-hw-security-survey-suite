"""Compare a complete Linux run with the directed test and archived reports."""
import re
import sys
from pathlib import Path

here = Path(__file__).resolve().parent
if len(sys.argv) != 2:
    sys.exit("Usage: python3 verify.py ~/spearv.XXXXXXXX")
out = Path(sys.argv[1]).expanduser() / "benchmarks_1to1/spearv"

def check(label, actual, expected):
    if actual != expected:
        sys.exit(f"{label}: got {actual!r}, expected {expected!r}")
    print(f"Matched {label}")

def number(pattern, text):
    return float(re.search(pattern, text, re.M)[1])

rows = []
for name, expected in [
        ("baseline", (36221, 74521.537495, 239.77, 23602, 1.75, 2.6087)),
        ("spearv", (38481, 75930.971090, 244.31, 24006, 2.37, 2.6524))]:
    ys = (out / "yosys" / f"yosys_{name}.log").read_text()
    counts = re.findall(r"^\s*(\d+) cells\s*$", ys, re.M)
    if not counts or "End of script." not in ys:
        sys.exit(f"Missing completed Yosys statistics for {name}")
    check(name + " SRAMs", number(r"^\s*(\d+)\s+SyncSpRamBeNx64\s*$", ys), 36)
    area, timing, power = [(here / "design_compiler" / f"{stem}_{name}.rpt").read_text()
                           for stem in ("area_hier", "timing", "power")]
    um = number(r"Total cell area:\s*([\d.]+)", area)
    seq = number(r"Number of sequential cells:\s*(\d+)", area)
    slack = min(map(float, re.findall(r"slack \(\w+\)\s+([-\d.]+)", timing)))
    mw = number(r"^Total\s+.*\s([\d.]+) mW\s*$", power)
    rows.append((int(counts[-1]), um, round(um/310.8,2), seq, slack, mw))
    check(name, rows[-1], expected)
check("cell, area, sequential and estimated power changes (%)",
      [round(100*(rows[1][i]/rows[0][i]-1),2) for i in (0,1,3,5)],
      [6.24,1.89,1.71,1.68])
sim = (out / "verilator/run.log").read_text()
report = (here / "result.md").read_text()
def summary(text):
    return [s for s in text.splitlines() if s.startswith(("ASID1 ", "ASID0 ", "cases="))]
check("ASID summaries", summary(sim), summary(report))
check("strict failure", "SPEAR-V checks failed" in sim, True)
trials = [line for line in sim.splitlines() if line.startswith("mode=")]
check("trial count", len(trials), 63)
check("failed cases", sim.count("FAIL mode/size/"), 6)
for i, line in enumerate(trials):
    fields = dict(pair.split("=") for pair in line.split())
    mode, op, enclave, immutable, mutable = [int(fields[k]) for k in ("mode","store","enclave","imm","mutable")]
    deny = mode and not (int(fields["ctrl"],16) & 1) and (enclave or (immutable and op))
    if 51 <= i < 57:
        if (mode, op, enclave) != (1 + (i-51)//2, (i-51)%2, 1):
            sys.exit(f"Unexpected timeout vector: {line}")
        continue
    cause = (28 if mutable else 26) if deny else 0
    actual = (int(fields["cause"],16), int(fields["x7"],16), int(fields["writes"]))
    expected = (cause, 0x5a if op or deny else 0x1234, int(op and not deny))
    if actual != expected:
        sys.exit(f"Unexpected result at trial {i+1}: {line}")
print("57 completed checks matched. Six ASID 0 enclave accesses timed out. Strict test FAILED.")
