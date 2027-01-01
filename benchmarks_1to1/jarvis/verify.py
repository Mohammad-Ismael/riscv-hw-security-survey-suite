"""Check fresh JARVIS measurements and archived report arithmetic."""
from pathlib import Path
import sys
import re
import subprocess

here = Path(__file__).resolve().parent
if len(sys.argv) != 2:
    sys.exit("Use python3 verify.py ~/jarvis.XXXXXXXX")
out = Path(sys.argv[1]).expanduser() / "benchmarks_1to1/jarvis"

def check(label, actual, expected):
    if actual != expected:
        sys.exit(f"{label}: got {actual!r}, expected {expected!r}")
    print(f"Matched {label}: {actual}")

counts = subprocess.check_output([sys.executable, str(out / "count_resources.py")]).decode()
check("saved counts", counts == (out / "counts.txt").read_text(), True)
for line, pair in zip(counts.splitlines()[1:], [(11544,11532), (7484,6920), (66,66), (4,4), (3,3)]):
    key, a, b = line.split()
    check(key, (int(a), int(b)), pair)
check("resource rows", len(counts.splitlines()), 6)
ys = (out / "yosys/yosys.log").read_text()
check("initial and final problems", re.findall(r"Found and reported (\d+) problems", ys), ["343","0"])
check("undriven wires", ys.count("is used but has no driver."), 343)
sim = (out / "verilator/run.log").read_text()
expected = [f"PASS reset={r} idle={n} RX_low={p} clock_edges={n}"
            for r,n,p in [(10,200,0),(100,512,1),(4,1024,2),(16,2048,4)]]
check("idle windows", re.findall("^PASS.*", sim, re.M), expected + ["PASS JARVIS: 7568 idle samples"])
check("simulation errors", "%Error" in sim, False)
area, timing, power = [(here / "design_compiler" / f"jarvis_{name}.rpt").read_text()
                       for name in ("area","timing","power")]
def number(text, pattern):
    return float(re.search(pattern + r"\s*([\d.]+)", text)[1])

check("archived cells", number(area, "Number of cells:"), 34231)
check("macro area", number(area, "Macro/Black Box area:"), 0)
um = number(area, "Total cell area:")
check("square micrometers", um, 15203.714252)
check("kGE", round(um/310.8,2), 48.92)
check("minimum reported slack", min(map(float,re.findall(r"slack \(\w+\)\s+([-\d.]+)", timing))), 4.07)
dynamic = number(power, r"Total Dynamic Power\s*=")
leak = number(power, r"Cell Leakage Power\s*=")
check("dynamic mW and leakage uW", (dynamic,leak), (37.7888,4.2737))
group = float(re.search(r"^Total\s+.*\s([\d.]+) mW\s*$", power, re.M)[1])
check("conflicting totals in mW", (round(dynamic+leak/1000,4),group), (37.7931,36.3759))
print("Aggregate power remains unresolved.")
