"""Compare a fresh all run with the archived standalone checker evidence."""
import hashlib
from pathlib import Path
import re
import sys

archive = Path(__file__).resolve().parent
out = Path(sys.argv[1]) / "benchmarks_1to1/rvdfi"

def check(label, actual, expected):
    if actual != expected:
        raise SystemExit(f"{label}: got {actual}, expected {expected}")
    print(label, actual)

check("RTL SHA256", hashlib.sha256((out/"build/dut.v").read_bytes()).hexdigest(),
      "cab05c2268d2d236012715e3657c4bfb69ef9670347350eab61462f4b1a59b9d")
for folder in (archive, out):
    sim = (folder/"verilator/sim.log").read_text()
    check("Original", sim.splitlines()[0], "PASS 262 buffer comparisons")
    ext = (folder/"verilator/extended.log").read_text()
    check("Extended failure trace", [line for line in ext.splitlines()
          if line.startswith(("MISMATCH","checks=","replacement","after invalidation"))],
          ["replacement checks=18528 deviations=0",
           "MISMATCH check=22624 id=0040 addr=0000000000000200 expected=0 observed=1",
           "after invalidation checks=22624 deviations=1",
           "MISMATCH check=22750 id=003f addr=0000000000000010 expected=0 observed=1",
           "checks=22815 deviations=2"])
    check("Assertion failure", "Assertion failed in tb: buffer contract" in ext, True)
    log = (folder/"yosys/yosys.log").read_text()
    check("Yosys complete", "End of script." in log, True)
    check("Generic cells", int(re.findall(r"^ +(\d+) cells$", log, re.M)[-1]), 21283)
    gates = re.findall(r"^ +(\d+) +(\$_\w+_)$", log.split("21283 cells\n")[-1], re.M)
    check("Primitive sum", sum(int(n) for n, _ in gates), 21283)
    if folder == archive:
        original = sorted(gates)
    else:
        check("Cell mix", sorted(gates), original)

def values(file, pattern):
    return [float(x) for x in re.findall(pattern, (archive/"design_compiler"/file).read_text(), re.M)]

area = values("area_hier.rpt", r"Total cell area:\s+([\d.]+)")[0]
check("Archived mapped cells", values("area_hier.rpt", r"Number of cells:\s+(\d+)"), [25323])
check("Archived area um2 and kGE", (area, round(area/310.8, 3)), (10785.425862, 34.702))
check("Archived worst slack ns", min(values("timing.rpt", r"slack \(\w+\)\s+([-\d.]+)")), 6.19)
check("Archived grouped power mW", values("power.rpt", r"^Total +.* +([\d.]+) mW\s*$"), [1.9743])
check("Extended exit status", int((out/"extended.status").read_text()), 1)
print("Archive reproduced, including two failed comparisons. Pruning only. VCS evidence is an archived summary.")
