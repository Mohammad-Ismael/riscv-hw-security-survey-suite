"""Compare the full Cheshire Linux run and archived report arithmetic."""
from pathlib import Path
from itertools import product
import sys
import re
import hashlib
import subprocess

if len(sys.argv) not in (2,3):
    sys.exit("Use python3 verify.py RUN_DIRECTORY [SEPARATE_YOSYS_RUN_DIRECTORY]")
here = Path(__file__).resolve().parent
root = Path(sys.argv[1]).expanduser()
out = root / "benchmarks_1to1/cheshire"

def check(label, actual, expected):
    if actual != expected:
        sys.exit(f"{label}: got {actual!r}, expected {expected!r}")
    print(f"Matched {label}: {actual}")

def number(pattern, text):
    return float(re.search(pattern, text, re.M)[1])

ys_root = Path(sys.argv[-1]).expanduser()
for directory in dict.fromkeys([root, ys_root]):
    repo = directory / "repositories/cheshire/repo"
    flist = (repo / "flist_rtl.f").read_text()
    sources = [Path(x) for x in flist.splitlines() if x.startswith("/")]
    check("source paths", len(sources), 576)
    digest = hashlib.sha256()
    for source in sources:
        source.resolve().relative_to(repo.resolve())
        digest.update(hashlib.sha256(source.read_bytes()).hexdigest().encode())
    check("ordered RTL contents", digest.hexdigest(),
          "283cad42b11d0d7f3011b64f4d00627d45c3b60eea36669949fedcd6a5cddb61")
pmp = (out / "pmp/run.log").read_text()
check("permission tests", re.findall("^PASS.*", pmp, re.M),
      re.findall("^PASS.*", (here / "pmp/observed.txt").read_text(), re.M))
# Three of five points are inside each interval. Unlocked machine-mode
# requests bypass the rule. Half the overlapping rule trials allow access.
hits = [False, True, True, True, False]
decisions = []
for _, mask, lock, priv, hit, op in product(range(4), (0,1,3,4,5,7), (0,1),
                                             (0,1,3), hits, (1,2,4)):
    if priv == 3 and (not lock or not hit):
        decisions.append(True)
    else:
        decisions.append(hit and bool(mask & op))
overlap = 28 * 2 * 3 * 3 * 3
check("interval and priority cases", (len(decisions), overlap), (2160,1512))
check("allow and deny", (sum(decisions)+overlap//2, decisions.count(False)+overlap//2),
      (1800,1872))
rows = []
for name, expected in [
        ("base", (176335,656051.342159,2110.85,0.0,48.5943,48.3150,285.0482)),
        ("pmp", (180822,698156.481741,2246.32,-0.04,48.8067,48.4989,313.4436))]:
    ys = (ys_root / "benchmarks_1to1/cheshire/yosys" / f"yosys_{name}.log").read_text()
    if "End of script." not in ys:
        sys.exit(f"Incomplete Yosys run for {name}")
    cells = int(number(r"^\s*(\d+) cells\s*$", ys.split(f"=== cheshire_top_{name} ===")[-1]))
    check(name + " SRAM placeholders", number(r"^\s*(\d+)\s+tc_sram_bb\s*$", ys), 41)
    check(name + " port resize warnings", ys.count("Warning: Resizing cell port"), 0)
    area, timing, power = [(here / "design_compiler" / f"{stem}.rpt").read_text()
                           for stem in (f"area_{name}_hier", f"timing_{name}", f"power_{name}")]
    um = number(r"Total cell area:\s*([\d.]+)", area)
    slack = min(map(float, re.findall(r"slack \(\w+\)\s+([-\d.]+)", timing)))
    mw = number(r"^Total\s+.*\s([\d.]+) mW\s*$", power)
    dyn = number(r"Total Dynamic Power\s*=\s*([\d.]+) mW", power)
    leak = number(r"Cell Leakage Power\s*=\s*([\d.]+) uW", power)
    rows.append((cells, um, round(um/310.8,2), slack, mw, dyn, leak))
    check(name, rows[-1], expected)
check("RTL cells, archived area and grouped power changes (%)",
      [round(100*(rows[1][i]/rows[0][i]-1),2) for i in (0,1,4)], [2.54,6.42,0.44])
subprocess.run([sys.executable, "-B", str(here / "check_widths.py"), str(ys_root)], check=True)
soc = (out / "verilator/verilator_sim.log").read_text()
check("clock", "[CLOCK] period=5 ns" in soc, True)
check("reset observations", "Completed 200 post-reset cycles: base_dbg=0 pmp_dbg=0 base_uart=1 pmp_uart=1 errors=0" in soc, True)
check("reset verdict", "[VERDICT] PASS:" in soc, True)
