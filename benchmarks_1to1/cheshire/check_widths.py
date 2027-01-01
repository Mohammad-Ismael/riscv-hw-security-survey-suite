"""Compare declared SRAM geometry to the existing lowering helper's port widths."""
from pathlib import Path
import sys
from collections import Counter
from design_compiler import prep_dc_verilog as parser

if len(sys.argv) != 2:
    sys.exit("Use python3 check_widths.py ~/cheshire.XXXXXXXX")
folder = Path(sys.argv[1]).expanduser() / "benchmarks_1to1/cheshire/yosys"
failed = False
for name in ("base", "pmp"):
    text = (folder / f"cheshire_{name}_yosys.v").read_text()
    widths = {}
    for decl in parser.DECL_RE.finditer(text):
        hi, lo, key = decl.groups()
        widths[key.strip()] = abs(int(hi)-int(lo))+1 if hi is not None else 1
    counts = Counter()
    mismatches = 0
    instances = list(parser.SRAM_INST_RE.finditer(text))
    if len(instances) != 41:
        sys.exit(f"{name}: expected 41 SRAMs, found {len(instances)}")
    for inst in instances:
        aw, be, _, dw, ports, _, path, body = inst.groups()
        expected = dict(req_i=1, we_i=1, addr_i=int(aw), wdata_i=int(dw),
                        be_i=int(be), rdata_o=int(dw))
        conns = dict(parser.PORT_CONN_RE.findall(body))
        mismatched = False
        for key, bits in expected.items():
            actual = parser.expr_width(conns[key].strip(), widths)
            if actual != bits*int(ports):
                counts[(key,bits*int(ports),actual)] += 1
                mismatched = True
        mismatches += int(mismatched)
    print(f"{name}: {mismatches}/{len(instances)} SRAMs with differing widths")
    failed |= bool(mismatches)
    for (key, declared, connected), n in sorted(counts.items()):
        print(f"{key} declared={declared} inferred={connected} occurrences={n}")
if failed:
    sys.exit("SRAM port widths differ. Do not use these netlists for mapping.")
