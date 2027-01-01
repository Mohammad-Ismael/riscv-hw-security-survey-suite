"""Compare CHERI-Crypt functional traces, synthesis counts and archived reports."""
from pathlib import Path
import gzip
import hashlib
import re
import sys

if len(sys.argv) != 2:
    sys.exit("Use python3 verify.py ~/chericrypt.XXXXXXXX")
here = Path(__file__).resolve().parent
out = Path(sys.argv[1]).expanduser() / "benchmarks_1to1/cheri-crypt"

def check(label, actual, expected):
    if actual != expected:
        sys.exit(f"{label}: got {actual!r}, expected {expected!r}")
    print("Matched", label)

for line in (here/"yosys/hashes.txt").read_text().splitlines():
    digest, filename = line.split()
    if filename == "vcs/sim.log":
        print("Historical VCS transcript unavailable. See vcs/SUMMARY.md.")
        continue
    if filename.startswith("yosys/"):
        data = gzip.decompress((here/(filename+".gz")).read_bytes())
    else:
        data = (here/filename).read_bytes()
    check(filename, hashlib.sha256(data).hexdigest(), digest)

def trace(path):
    return [s for s in path.read_text().splitlines() if s.startswith(("mode=", "PASS"))]

for name in ("sim.log","extended.log"):
    lines = trace(out/"verilator"/name)
    check(name+" trace",lines,trace(here/"verilator"/name))
    expected = []
    variants = (0,) if name=="sim.log" else range(3)
    for v in variants:
        for s in ((0,) if name=="sim.log" else range(2)):
            for m in range(2):
                cycles = ((91,557),(130,712))[s][m]
                marker = (0x5a,0x155,0x3ff)[v]
                expected.append(f"mode={m} cycles={cycles} marker={marker:08x} "
                                f"code_writes={16*m} data_writes={32*m}")
                expected.append("PASS" if name=="sim.log" else f"PASS mode={m} variant={v} stall={s}")
    check(name+" completion, timing and coverage",
          [s.split(" code0=")[0] for s in lines],expected)

def number(pattern,text):
    return float(re.search(pattern,text,re.M)[1])

# Compare deterministic builds separately from pre-stabilization evidence.
for variant, digest in [
    ("base", "8bc27f98e673939a15e4ba2f83557a01cb64ae2472db541258e0216bb93e860c"),
    ("protected", "1c6e86b9cb05abc2951e1588378ae47d6c894a572099b33c73e58b835026c172"),
]:
    rtl = out / "build" / variant / "full.v"
    check(variant+" generated RTL", hashlib.sha256(rtl.read_bytes()).hexdigest(), digest)
images = sorted((out/"build").glob("*/*.bin"))
manifest = "".join(f"{hashlib.sha256(p.read_bytes()).hexdigest()}  {p.parent.name}/{p.name}\n" for p in images)
check("memory image manifest", hashlib.sha256(manifest.encode()).hexdigest(),
      "3531520fdddb8109699c348727050dc88587e1d8dba0fd650e875ceea8211266")

rows=[]
for variant, expected in [("base",(87493,44154.912522,142.07,0.0,3.7051)),
                          ("protected",(240304,122446.143448,393.97,0.0,9.2329))]:
    ys=(out/"yosys"/(variant+".log")).read_text()
    check(variant+" synthesis finished","End of script." in ys,True)
    cells=int(re.findall(r"^\s*(\d+) cells\s*$",ys,re.M)[-1])
    print(variant, cells, "generic cells")
    a,t,p=[(here/"design_compiler"/variant/(stem+".rpt")).read_text()
           for stem in ("area_hier","timing","power")]
    area=number(r"Total cell area:\s*([\d.]+)",a)
    slack=min(map(float,re.findall(r"slack \(\w+\)\s+([-\d.]+)",t)))
    power=number(r"^Total\s+.*\s([\d.]+) mW\s*$",p)
    rows.append((cells,area,round(area/310.8,2),slack,power))
    check(variant+" cells and archive",rows[-1],expected)
check("generic cells, archived area and grouped power changes (%)",
      [round(100*(rows[1][i]/rows[0][i]-1),2) for i in (0,1,4)],
      [174.66,177.31,149.19])
print("Partial reproduction. Archived default VCS timeout remains unresolved.")
