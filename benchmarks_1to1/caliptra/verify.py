"""Check fresh functional observations and archived Caliptra report values."""
import hashlib
from pathlib import Path
import re
import sys

if len(sys.argv) != 2:
    sys.exit("Use python3 verify.py ~/caliptra.XXXXXXXX")
out = Path(sys.argv[1]).expanduser() / "benchmarks_1to1/caliptra"
here = Path(__file__).resolve().parent

def check(name, value, expected):
    if value != expected:
        sys.exit(f"{name}: got {value!r}, expected {expected!r}")
    print(f"Matched {name}: {value}")

def number(pattern, text):
    return float(re.search(pattern, text, re.M)[1])

sha = (out / "verilator/verilator_sim.log").read_text()
digest = hashlib.sha256(b"abc").hexdigest()
for expected in ["[CLOCK] period=5 ns",
                 f"sha256_core digest_valid=1 after 66 cycles, digest=0x{digest}",
                 f"sha256_ctrl AHB digest=0x{digest} (polls=23)",
                 "SHA256_NAME0=0x61327368",
                 "Post-zeroize digest=0x" + "0"*64 + " ready=1",
                 "[VERDICT] PASS:"]:
    if expected not in sha:
        sys.exit(f"Missing {expected}")
check("zeroed words", re.findall(r"post-ZEROIZE DIGEST(\d+)=0x00000000$", sha, re.M),
      list("01234567"))
vault = (out / "keyvault/run.log").read_text()
check("vault checks", re.findall("^PASS.*", vault, re.M), [
    "PASS slot 3: 9 one-hot masks x 9 read indices x 16 words",
    "PASS sweep: allowed=144 denied=1152 reserved_index=7",
    "PASS unlocked clear: storage, destination mask and denied reads",
    "PASS refill, firmware window, use lock, blocked write and blocked clear"])
rows = []
for name, expected in [
        ("core", (1224,36,1102,20,11,3051.256805,9.82,6967,1039,0.0,1.1907)),
        ("ctrl", (2317,128,1548,31,11,5863.197655,18.86,12815,2541,0.0,1.4220))]:
    ys = (out / "yosys" / f"yosys_{name}.log").read_text()
    if "End of script." not in ys:
        sys.exit("Incomplete Yosys log")
    stat = ys.split(f"=== sha256_{name} ===")[-1]
    counts = [int(number(r"^\s*(\d+)\s+" + re.escape(key) + r"\s*$", stat))
              for key in ("cells","$aldff","$mux","$add","$xor")]
    a,t,p = [(here / "design_compiler" / f"{stem}.rpt").read_text()
             for stem in (f"area_{name}_hier",f"timing_{name}",f"power_{name}")]
    area = number(r"Total cell area:\s*([\d.]+)", a)
    mapped = number(r"Number of cells:\s*(\d+)", a)
    seq = number(r"Number of sequential cells:\s*(\d+)", a)
    slack = min(map(float,re.findall(r"slack \(\w+\)\s+([-\d.]+)", t)))
    mw = number(r"^Total\s+.*\s([\d.]+) mW\s*$", p)
    rows.append((*counts,area,round(area/310.8,2),mapped,seq,slack,mw))
    check(name, rows[-1], expected)
check("RTL cells, mapped area, mapped cells, sequential cells and power changes (%)",
      [round(100*(rows[1][i]/rows[0][i]-1),2) for i in (0,5,7,8,10)],
      [89.30,92.16,83.94,144.56,19.43])
