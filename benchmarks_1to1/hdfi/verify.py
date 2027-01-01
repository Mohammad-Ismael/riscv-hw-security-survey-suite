"""Validate the observations, including the expected failed enforcement tests."""
import hashlib
import re
import sys
from pathlib import Path

if len(sys.argv) != 2:
    sys.exit("Use python3 verify.py ~/hdfi.XXXXXXXX")
out = Path(sys.argv[1]).expanduser() / "benchmarks_1to1/hdfi"
here = Path(__file__).resolve().parent

def check(label, value, expected):
    if value != expected:
        sys.exit(f"Unexpected {label}")
    print("Matched " + label)

for component, expected in [
        ("compiler","83ee7242533556cd7ef815e312757a9938ec418e8dbcf3845c309de353411b4f"),
        ("library","b6fcb0f77a27587879fa30f6e4b9bf8bd872174416b9db893aa71a57e4713852"),
        ("reflect","6c37c744051a6e998fe494ac568746364b66b0f57b11298d1560b541e057d0c4")]:
    jar = out/"build/jars"/f"scala-{component}-2.11.6.jar"
    check("Scala "+component, hashlib.sha256(jar.read_bytes()).hexdigest(), expected)
check("generated Rocket source", hashlib.sha256((out/"build/dut.v").read_bytes()).hexdigest(),
      "194f07dff0c2f85555e3a77c4c7f4224af855c1ce7d14060fd9eb975eb7c80b3")
original = (out/"verilator/sim.log").read_text()
extended = (out/"verilator/extended.log").read_text()
for text, name, prefix in [(original,"sim","LDCHK"),(extended,"extended","x")]:
    reference = (here/"verilator"/(name+".log")).read_text()
    def rows(data):
        return [s for s in data.splitlines() if s.startswith(prefix)]
    check(name+" archived trace",rows(text),rows(reference))
    if name == "sim":
        check("original cases",rows(text),[
            f"LDCHK{tag} tag={tag^different} alarms={different} traps=0 writes=1"
            for different in (0,1) for tag in (0,1)])
    else:
        expected = []
        mask = (1<<64)-1
        for rd in range(1,32):
            for tag in (0,1):
                for payload in (0, mask, 0x8123456789abcdef ^ (rd<<32) ^ tag):
                    for different in (0,1):
                        data = payload if different else mask ^ payload
                        expected.append(f"x{rd} LDCHK{tag} tag={tag^different} value={data:016x} "
                                        f"alarms={different} traps=0 writes=1")
        check("all 372 register writes and tag decisions",rows(text),expected)
check("strict original failure","Mismatch enforcement failed 2/2" in original,True)
check("strict extended failure","mismatch enforcement" in extended,True)
ys = (out/"yosys/yosys.log").read_text()
check("completed synthesis","End of script." in ys,True)
check("final structural check",re.findall(r"Found and reported (\d+) problems",ys)[-1:],["0"])
check("Rocket generic cells",int(re.findall(r"^\s*(\d+) cells\s*$",ys,re.M)[-1]),32381)
a,t,p = [(here/"design_compiler"/f"{stem}.rpt").read_text()
         for stem in ("area_hier","timing","power")]
def number(pattern,text):
    return float(re.search(pattern,text,re.M)[1])
area = number(r"Total cell area:\s*([\d.]+)",a)
check("archived area and kGE",(area,round(area/310.8,3)),(14253.909522,45.862))
check("archived cells",number(r"Number of cells:\s*(\d+)",a),33281)
check("minimum slack",min(map(float,re.findall(r"slack \(\w+\)\s+([-\d.]+)",t))),9.14)
check("archived power", (number(r"Total Dynamic Power\s*=\s*([\d.]+) uW",p),
      number(r"Cell Leakage Power\s*=\s*([\d.]+) uW",p),
      number(r"^Total\s+.*\s([\d.]+) mW\s*$",p)),(954.7609,5.6579,0.9604))
print("Enforcement FAILED: all 186 mismatches raised alarms and wrote the supplied values.")
