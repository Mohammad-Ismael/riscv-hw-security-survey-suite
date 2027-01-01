"""Compare declarations in the supplied netlist with the final Yosys stat."""
from collections import Counter
from pathlib import Path
import re

here = Path(__file__).resolve().parent
netlist = here.parents[1] / "repositories/JARVIS/hardware_flow/hdl_src/netlist/jarvisTop_synth.v"
counts = Counter()
with netlist.open() as source:
    for line in source:
        match = re.match(r"^\s*(LUT[1-6]|FDCE|FDPE|FDRE|FDSE|MMCME2_ADV|DSP48E1|RAMB36E1|RAMB18E1)\s", line)
        if match:
            counts[match[1]] += 1

log = (here / "yosys/yosys.log").read_text()
marker = "Count including submodules."
if marker not in log:
    raise SystemExit("Missing hierarchical statistics. Run yosys/run_yosys.sh first.")
stats = log.rsplit(marker, 1)[1]
final = {name: int(n) for n, name in re.findall(r"^\s*(\d+)\s+(\w+)\s*$", stats, re.M)}
groups = {
    "LUT": ["LUT" + str(n) for n in range(1, 7)],
    "FF": ["FDCE", "FDPE", "FDRE", "FDSE"],
    "RAMB": ["RAMB36E1", "RAMB18E1"],
    "DSP": ["DSP48E1"],
    "MMCM": ["MMCME2_ADV"],
}
print("Type   Netlist declarations   Yosys hierarchy")
for group, names in groups.items():
    if not all(n in counts and n in final for n in names):
        raise SystemExit("Incomplete primitive statistics for " + group)
    print(f"{group:5} {sum(counts[n] for n in names):21} {sum(final[n] for n in names):17}")
