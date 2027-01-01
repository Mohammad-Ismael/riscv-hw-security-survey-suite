"""Check the full Linux run and separately validate the archived report values."""
from pathlib import Path
import sys
import re

if len(sys.argv) != 2:
    sys.exit("Use python3 verify.py ~/ftr_se.XXXXXXXX")
root = Path(sys.argv[1]).expanduser()
here = Path(__file__).resolve().parent
rel = Path("benchmarks_1to1/ftr_se")

def check(name, actual, expected):
    if actual != expected:
        sys.exit(f"{name}: got {actual!r}, expected {expected!r}")
    print("Matched", name)

def selected(path, prefixes):
    return [s for s in path.read_text().splitlines() if s.startswith(prefixes)]

def number(pattern, text):
    return float(re.search(pattern, text, re.M)[1])

archive = here / "evidence"
check("original modes", selected(root/rel/"verilator/verilator_sim.log", "[OBSERVED]"),
      selected(archive/"verilator.txt", "[OBSERVED]"))
rtl = Path("repositories/ftr_se/repo/PUF_final/PUF_wrapper.v")
check("only the seed connection changes", (root/"slice"/rtl).read_bytes(),
      (root/rtl).read_bytes().replace(b".Challenge_Seed(Challenge_Seed)",
                                     b".Challenge_Seed(Challenge_Seed[24:31])",1))
for variant in (root, root/"slice"):
    bench = variant/rel
    lines = selected(bench/"verilator/extended.log", ("direct ", "PASS ", "helper "))
    check("one-hot seed sweep", lines.count("PASS 32 one-hot seed writes: low byte reaches core"),1)
    check("full responses and AXI checks", [s for s in lines if not s.startswith("PASS 32 ")],
          selected(archive/"extended.txt", ("direct ", "PASS ", "helper ")))
    for mode in (0,1):
        check(f"mode {mode} AXI sweeps", lines.count(
            f"PASS mode={mode} AXI readback: 8 ARPROT values x 8 words"), 2)
    for top, total in (("top",191),("wrapper",590)):
        log = (bench/"yosys"/f"yosys_puf_{top}.log").read_text()
        if "End of script." not in log or "=== design hierarchy ===" not in log:
            sys.exit("Incomplete Yosys log")
        check(top+" hierarchical cells", number(r"^\s*(\d+) cells\s*$",
              log.rsplit("=== design hierarchy ===",1)[1]), total)
        if top == "wrapper":
            check("wrapper local cells", number(r"^\s*(\d+) cells\s*$",
                  log.rsplit("=== PUF_wrapper ===",1)[1]),399)
            check("seed resize warning", "Resizing cell port PUF_wrapper.UUT.Challenge_Seed" in log,
                  variant == root)
for top, expected in [("top",(1187.167198,3.82,2460,589,1.87,0.1447)),
                      ("wrapper",(1081.095592,3.48,2408,468,3.27,0.6265))]:
    a,t,p = [(here/"design_compiler"/f"{stem}.rpt").read_text()
             for stem in (f"area_puf_{top}_hier",f"timing_puf_{top}",f"power_puf_{top}")]
    area = number(r"Total cell area:\s*([\d.]+)", a)
    cells = number(r"Number of cells:\s*(\d+)", a)
    seq = number(r"Number of sequential cells:\s*(\d+)", a)
    slack = min(map(float,re.findall(r"slack \(\w+\)\s+([-\d.]+)", t)))
    mw = number(r"^Total\s+.*\s([\d.]+) mW\s*$", p)
    check("archived "+top, (area,round(area/310.8,2),cells,seq,slack,mw),expected)
print("Historical VCS decode discrepancy unresolved. Archived wrapper mapping provisional.")
