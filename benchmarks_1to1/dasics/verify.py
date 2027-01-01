"""Compare a fresh all run with the archived standalone checker evidence."""
import hashlib
from pathlib import Path
import re
import sys

archive = Path(__file__).resolve().parent
out = Path(sys.argv[1]) / "benchmarks_1to1/dasics"

def check(label, actual, expected):
    if actual != expected:
        raise SystemExit(f"{label}: got {actual}, expected {expected}")
    print(label, actual)

check("RTL SHA256", hashlib.sha256((out/"build/dut.v").read_bytes()).hexdigest(),
      "34179baab60e1d29cf1aba7081e46db7d26e1c5333a9e0ef97b878ba0212a1f8")
for folder in (archive, out):
    def lines(name):
        return [s for s in (folder/"verilator"/name).read_text().splitlines()
                if s.startswith(("mode=", "PASS"))]
    check("Original", lines("sim.log"), ["mode=0 cumulative checks=550",
          "mode=1 cumulative checks=1100", "PASS 1100 checker vectors"])
    check("Extension", lines("extended.log"), ["PASS 2048 overlap and boundary checks",
          "PASS 128 privilege and independent enable checks",
          "PASS 320 grant, change, invalidate and restore checks",
          "PASS 2496 extended checker vectors"])
    log = (folder/"yosys/yosys.log").read_text()
    check("Yosys complete", "End of script." in log, True)
    check("Generic cells", int(re.findall(r"^ +(\d+) cells$", log, re.M)[-1]), 19130)
    gates = re.findall(r"^ +(\d+) +(\$_\w+_)$", log.split("19130 cells\n")[-1], re.M)
    check("Primitive sum", sum(int(n) for n, _ in gates), 19130)
    if folder == archive:
        original = sorted(gates)
    else:
        check("Cell mix", sorted(gates), original)

def values(file, pattern):
    return [float(x) for x in re.findall(pattern, (archive/"design_compiler"/file).read_text(), re.M)]

area = values("area_hier.rpt", r"Total cell area:\s+([\d.]+)")[0]
check("Archived mapped cells", values("area_hier.rpt", r"Number of cells:\s+(\d+)"), [8415])
check("Archived area um2 and kGE", (area, round(area/310.8, 3)), (2763.900036, 8.893))
check("Archived delay and minimum slack ns",
      (max(values("timing.rpt", r"data arrival time\s+([\d.]+)")),
       min(values("timing.rpt", r"slack \(\w+\)\s+([-\d.]+)"))), (3.43, 16.57))
check("Archived grouped power mW", values("power.rpt", r"^Total +.* +([\d.]+) mW\s*$"), [3.7228])
print("Standalone checker only. VCS evidence is an archived summary.")
