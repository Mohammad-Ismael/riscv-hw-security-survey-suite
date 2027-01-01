"""Compare a fresh all run with the archived standalone checker evidence."""
import hashlib
from pathlib import Path
import re
import sys

archive = Path(__file__).resolve().parent
out = Path(sys.argv[1]) / "benchmarks_1to1/raft"

def check(label, actual, expected):
    if actual != expected:
        raise SystemExit(f"{label}: got {actual}, expected {expected}")
    print(label, actual)

check("RTL SHA256", hashlib.sha256((out/"build/dut.v").read_bytes()).hexdigest(),
      "8880dc5b5005e1008274e0fcdbffda8fb396be5b1fd2d5e7cb68dcf752dae553")
for folder in (archive, out):
    sim = (folder/"verilator/sim.log").read_text()
    check("Original", sim.splitlines()[0], "PASS 256 tag updates")
    n = 32*2*(32*31*4 + 32*2)
    ext = (folder/"verilator/extended.log").read_text()
    check("Extended", [line for line in ext.splitlines() if line.startswith("PASS")],
          [f"PASS {n} operand and tag combinations",
           "PASS 61 dependent propagation and clearing updates",
           f"PASS {n+30+31} updates, idle and reset"])
    log = (folder/"yosys/yosys.log").read_text()
    check("Yosys complete", "End of script." in log, True)
    check("Generic cells", int(re.findall(r"^ +(\d+) cells$", log, re.M)[-1]), 303)
    gates = re.findall(r"^ +(\d+) +(\$_\w+_)$", log.split("303 cells\n")[-1], re.M)
    check("Primitive sum", sum(int(n) for n, _ in gates), 303)
    if folder == archive:
        original = sorted(gates)
    else:
        check("Cell mix", sorted(gates), original)

def values(file, pattern):
    return [float(x) for x in re.findall(pattern, (archive/"design_compiler"/file).read_text(), re.M)]

area = values("area_hier.rpt", r"Total cell area:\s+([\d.]+)")[0]
check("Archived mapped cells", values("area_hier.rpt", r"Number of cells:\s+(\d+)"), [323])
check("Archived area um2 and kGE", (area, round(area/310.8, 3)), (106.826399, 0.344))
check("Archived worst slack ns", min(values("timing.rpt", r"slack \(\w+\)\s+([-\d.]+)")), 7.09)
check("Archived grouped power mW", values("power.rpt", r"^Total +.* +([\d.e+-]+) mW\s*$"), [0.015343])
check("Table 6 percentage increases", [round(100*(b-a)/a,2) for a,b in
      [(58442,78355),(29445,56879),(3.46,3.54)]], [34.07,93.17,2.31])
print("Wrapped tag updates only. VCS evidence is an archived summary.")
