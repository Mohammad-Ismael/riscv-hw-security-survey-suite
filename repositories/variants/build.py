"""Build proposed corrections in a fresh sibling of an audited baseline."""
from pathlib import Path
import os, re, shutil, subprocess, sys, tempfile

def edit(path, old, new, count=1):
    p = Path(path)
    t = p.read_text()
    if not count or t.count(old) != count:
        raise ValueError(f"Source drift: {p}: {old}")
    p.write_text(t.replace(old, new))

def run(*cmd):
    subprocess.run(cmd, check=True)

def check_stats(path, expected):
    report = Path(path).read_text()
    found = re.findall(r"^\s*(\d+) cells\s*$", report, re.M)
    if not found or int(found[-1]) != expected or "End of script." not in report:
        raise ValueError(f"Review {path}: expected {expected} cells, got {found[-1:]}")
    print("Variant Yosys cells:", expected)

name, root = sys.argv[1:]
root = Path(root).resolve()
src = root / "benchmarks_1to1" / name
repo = root / "repositories"
out = Path(tempfile.mkdtemp(prefix=name+"-adjusted-", dir=str(src.parent)))
print("Adjusted directory:", out, flush=True)
for mask in ["*.sv", "*.py", "*.sh", "verilator/*.sh", "yosys/*.sh", "design_compiler/*.sv"]:
    for f in src.glob(mask):
        dest = out / f.relative_to(src)
        dest.parent.mkdir(exist_ok=True)
        shutil.copy2(f, dest)
os.chdir(out)
v = "verilator/run_verilator.sh"
y = "yosys/run_yosys.sh"
ext = "verilator/run_extended.sh"

if name == "d_ri5cy":
    shutil.copy(repo/"d-ri5cy/pulpino/ips/ri5cy/riscv_core.sv", "core.sv")
    edit("core.sv", ".data_req_ex_i         ( data_req_ex        ),",
         """.data_req_ex_i         ( data_req_ex
`ifdef DIFT
                               && !(data_we_ex && exception_tag)
`endif
                             ),""")
    for f in (v,y):
        edit(f, "  riscv_core.sv", "  $SCRIPT_DIR/../core.sv")
elif name == "spearv":
    shutil.copy(repo/"spearv/repo/cva6_https/src/tlb.sv","tlb.sv")
    edit("tlb.sv", "logic [ASID_WIDTH-1:0] asid;", "logic [ASID_WIDTH-1:0] asid, eid;")
    edit("tlb.sv", "asid:  (update_i.tlb_update_tagbits.e == 1'b1) ? update_i.tlb_update_tagbits.eid : update_i.asid,",
         "asid: update_i.asid,\n                    eid: update_i.tlb_update_tagbits.eid,")
    edit("tlb.sv", " || (tags_q[i].e && (tags_q[i].asid == meid_i))", "")
    for spaces in (7,9):
        edit("tlb.sv","id_o"+" "*spaces+"= tags_q[i].asid;",
             "id_o = tags_q[i].e ? tags_q[i].eid : tags_q[i].asid;")
    edit(v,"verilator --version", """sed -i "s|^$REPO_DIR/src/tlb.sv$|$SCRIPT_DIR/../tlb.sv|" work_placeholder
grep -Fqx "$SCRIPT_DIR/../tlb.sv" work_placeholder
verilator --version""".replace("work_placeholder",'"$SCRIPT_DIR/work/flist_verilator.f"'))
    edit(y,'  yosys -m', '''  if [[ $NAME == spearv ]]; then
    FILES=$(echo "$FILES" | sed "s|$REPO/src/tlb.sv|$SCRIPT_DIR/../tlb.sv|g")
    [[ $FILES == *"$SCRIPT_DIR/../tlb.sv"* ]]
  fi
  yosys -m''')
elif name == "rvdfi":
    edit("generate.sh","bash mill.jar",'''sed -i 's/io.id, buf_id(0)/io.id, Mux(sametaraddr(0), Bits(0), buf_id(0))/;s/io.taraddr, buf_taraddr(0)/io.taraddr, Mux(sametaraddr(0), Bits(0), buf_taraddr(0))/' src/Dut.scala
test "$(grep -c 'Mux(sametaraddr(0)' src/Dut.scala)" = 2
bash mill.jar''')
    run("bash","generate.sh")
elif name == "hdfi":
    chip = repo/"hdfi/repo/chip"
    path = "rocket/src/main/scala/rocket.scala"
    shutil.copy(chip/path,"rocket.scala")
    edit("generate.sh",'src+=("$file")','if [[ "$file" == "$chip/'+path+'" ]]; then file=../rocket.scala; fi; src+=("$file")')
    edit("rocket.scala","  val wb_xcpt = wb_reg_xcpt || csr.io.csr_xcpt",
         """  val checkedMismatch = Wire(Bool())
  val wb_xcpt = wb_reg_xcpt || csr.io.csr_xcpt || checkedMismatch""")
    edit("rocket.scala","  mem_dfi_xcpt_interrupt := dmem_resp_dfi_valid && wb_ctrl.mem_cmd != M_XCP_T && io.dmem.resp.bits.dfi != wb_reg_inst(12)",
         """  checkedMismatch := dmem_resp_dfi_valid && dmem_resp_xpu && wb_reg_valid &&
    wb_ctrl.mem_cmd === M_XRD_T && !wb_reg_xcpt && io.dmem.resp.bits.dfi != wb_reg_inst(12)
  mem_dfi_xcpt_interrupt := checkedMismatch""")
    edit("rocket.scala","val wb_valid = wb_reg_valid &&","val wb_valid = wb_reg_valid && !checkedMismatch &&")
    edit("rocket.scala","csr.io.exception := wb_reg_xcpt","csr.io.exception := wb_reg_xcpt || checkedMismatch")
    edit("rocket.scala","csr.io.cause := wb_reg_cause","csr.io.cause := Mux(checkedMismatch, UInt(Causes.dfi_mismatch), wb_reg_cause)")
    run("bash","generate.sh")
    rtl = Path("build/dut.v").read_text().split("module Rocket(")[1].split("endmodule")[0]
    rf, = re.findall(r"reg\s+\[63:0\]\s+(\w+)\s*\[30:0\]",rtl)
    for f in ("tb.sv","tb_extended.sv"):
        edit(f,"dut.T837[","dut."+rf+"[",Path(f).read_text().count("dut.T837["))
    edit(ext, "194f07dff0c2f85555e3a77c4c7f4224af855c1ce7d14060fd9eb975eb7c80b3",
         "2143d4b872c8e64a05d811f8aab32ca8213a3aa3e232e3a2243f5a8838b74b8f")
elif name == "cellift":
    # Keep the original oracle, comparisons, machine code and test vectors.
    bench = Path("tb_cellift.sv")
    text = bench.read_text()
    lo = text.index("  int writes, reads;")
    hi = text.index("  int trials")
    trace = re.sub(r"\b(addresses|payloads|address_tags|payload_tags)\b", r"bus_\1", text[lo:hi])
    begin = text.index("    @(negedge clk_i);",text.index("  task automatic trial("))
    end = text.index("    trials++;",begin)
    here = Path(__file__).resolve().parent
    bench.write_text(text[:lo]+trace+(here/"measure.svh").read_text()+text[hi:begin]+
                     "    measure(v,tag,mask,idx);\n"+text[end:])
    edit(bench,'    if (errors) $fatal', '''    $display("Refined masks=%0d replays=%0d",refined,replays);
    if (refined!=10 || trials!=97) $fatal(1,"Coverage changed");
    if (errors) $fatal''')
    shutil.copy(here/"TraceDependency.sv",out)
    edit(v,'"$CELLIFT_V" \\','"$CELLIFT_V" "$SCRIPT_DIR/../TraceDependency.sv" \\')
    (out/"yosys/build").mkdir()
    shutil.copy(src/"yosys/build/ibex_cellift.v",out/"yosys/build")
    run("bash",v)
    run("yosys","-l","yosys/refinement.log","-p","read_verilog -sv TraceDependency.sv; synth -top TraceDependency; check -assert; stat")
    check_stats("yosys/refinement.log",257)
    print("Adjusted checks completed:",name)
    sys.exit(0)
elif name == "servas":
    # The fixed 33-bit Sv39 offset encodes a 64-byte protected block.
    # Index both paths by that block, even for a 16-byte instruction fetch.
    edit(v, '    tweak="$build/enclave_effective_tweak.sv"', '''    tweak="$build/enclave_effective_tweak.sv"
    sed -i 's/ICACHELINE_WIDTH_BIT = .*/ICACHELINE_WIDTH_BIT = riscv::SV - riscv::ENCLAVE_VOFFSET;/' "$tweak"''')
    edit(v,'LINE_WIDTH / 8\' "$tweak")" -eq 2','LINE_WIDTH / 8\' "$tweak")" -eq 1')
    run("bash",v,"adjusted")
    edit(y,"  src/enclave_effective_tweak.sv", "  $SCRIPT_DIR/../verilator/build/adjusted/enclave_effective_tweak.sv")
else:
    raise ValueError(name)
if name != "servas":
    run("bash",v)
if name in ("hdfi","rvdfi"):
    run("bash",ext)
run("bash",y)
log, cells = {
    "servas": ("yosys_servas.log", 38466),
    "spearv": ("yosys_spearv.log", 38449),
    "d_ri5cy": ("yosys_dri5cy.log", 41519),
    "hdfi": ("yosys.log", 32484),
    "rvdfi": ("yosys.log", 21366),
}[name]
check_stats("yosys/"+log,cells)
print("Adjusted checks completed:",name)
