# 1-to-1 Benchmark & Verification Report: Protego (`pulp-platform/axi-io-pmp`)

- **Paper:** *Protego: A Low-Overhead Open-Source IO Physical Memory Protection Unit for RISC-V* (`Protego_Paper.pdf`)
- **Repository:** `repositories/protego-axi-iopmp` (`src/axi_io_pmp.sv`, `src/pmp/pmp.sv`)
- **Baseline Compared Against in Paper:** Unprotected AXI4 master-to-interconnect path (0 kGE overhead)

---

## 1. Authors' Experimental Setup & Published Claims

| Parameter / Metric | Paper Specification / Claim |
| :--- | :--- |
| **Default Evaluation Parameters (Table I)** | AXI4 `ADDR_WIDTH=64`, `DATA_WIDTH=64`, `ID_WIDTH=4`, `USER_WIDTH=1`, `MaxTxns=4`, `NR_ENTRIES=16`, `PMPGranularity=10` (4 KiB minimum region) |
| **Target Technology & Tool** | GlobalFoundries 22FDX (22 nm FDSOI), 0.8 V, 25 °C; Synopsys Design Compiler |
| **Published Total Area (Fig. 4)** | ~36 kGE @ 500 MHz (2,000 ps) up to ~42 kGE @ 2 GHz (500 ps); ~38 kGE @ 1.4 GHz (700 ps) |
| **Published Area Breakdown @ 1.4 GHz / 700 ps (Fig. 5)** | Control Register: 31.9%, Write PMP: 28.9%, Read PMP: 27.1%, AXI Demux: 7.6%, AXI Error Slave: 2.2%, Other: 2.3% |
| **Published Latency & Functional Behavior** | 0-cycle common-case latency (combinational PMP + 4 KiB boundary check + feed-through `axi_demux`); unauthorized transactions blocked from downstream `mst_req` and terminated at `i_axi_err_slv` (paper text describes `DECERR`) |

---

## 2. 1-to-1 Measured Results Summary

| Tool / Flow | Target / Scope | Status | Key Measured Results |
| :--- | :--- | :--- | :--- |
| **Verilator (`5.032`)** | `pmp` (`PLEN=56, PMP_LEN=54, NR_ENTRIES=16`) | **PASS** | `6/6 verification tests PASSED!` (`repositories/tb_pmp.cpp`) |
| **Synopsys VCS (`T-2022.06-SP2`)** | Full `axi_io_pmp` (Table I params: `ID=4, USER=1, MaxTxns=4, NR_ENTRIES=16`) | **PASS** | Authorized AW: `mst_req.aw_valid=1` (0-cycle feed-through), `BRESP=00` (`OKAY`). Unauthorized AR: `mst_req.ar_valid=0` (blocked), `RRESP=10` (`SLVERR`, 0.320 s CPU) |
| **Yosys (`0.71+211` + `slang`)** | Full `axi_io_pmp` (`protego_top`, Table I params, `read_slang`) | **PASS** | `33,826` wires (`100,263` bits), **`36,006` cells** (`1,198` FFs + `34,808` combinational gates), `0` check problems (`113.79 s`, `241.79 MB` peak) |
| **Synopsys Design Compiler (`O-2018.06-SP5-3`)** | Pure `axi_io_pmp` (`protego_top`, Table I params, SAED 14 nm RVT `saed14rvt_base_tt0p8v25c.db`, 0.8 V, 25 °C, 700 ps / 1.4 GHz, 30% I/O delay) | **PASS** | Total Cell Area: **19,283.45 $\mu\text{m}^2$** (**62.04 kGE**, `SAEDRVT14_ND2_1 = 0.3108 um^2`); WNS: **-0.11 ns**; Total Power: **13.8661 mW** (Dynamic `13.8539 mW`, Leakage `12.3532 uW`) |

---

## 3. Detailed Synthesis Breakdown (Design Compiler SAED 14 nm vs. Paper Fig. 5)

| Submodule (`protego_top/i_axi_io_pmp`) | SAED 14 nm Area ($\mu\text{m}^2$) | SAED 14 nm kGE | Our Share (%) | Paper GF 22FDX Share (%) |
| :--- | ---: | ---: | ---: | ---: |
| `i_write_pmp` | 8,888.39 | 28.60 | 46.1% | 28.9% |
| `i_read_pmp` | 6,430.90 | 20.69 | 33.3% | 27.1% |
| `i_io_pmp_reg_top` (Control Register) | 2,695.08 | 8.67 | 14.0% | 31.9% |
| `i_axi_demux` | 677.68 | 2.18 | 3.5% | 7.6% |
| `i_axi_err_slv` | 125.12 | 0.40 | 0.6% | 2.2% |
| Top-level glue (`i_axi_io_pmp` local + `protego_top`) | 466.29 | 1.50 | 2.4% | 2.3% |
| **Total Cell Area** | **19,283.45** | **62.04** | **100.0%** | **100.0% (~38 kGE)** |

- **Combinational vs. Sequential:** `17,907.23 um^2` combinational (`30,543` cells, including `3,429.99 um^2` across `7,736` buffers/inverters) + `1,376.22 um^2` noncombinational (`1,183` sequential cells). Net interconnect area estimate: `16,924.06 um^2`.
- **Critical Timing Path (`timing.rpt`):** `slv_aw_burst_i[1]` $\rightarrow$ `i_write_pmp` $\rightarrow$ `i_axi_demux` $\rightarrow$ `i_axi_err_slv` $\rightarrow$ `slv_w_ready_o`, slack = **`-0.11 ns`** against `0.70 ns` period with `0.21 ns` input + `0.21 ns` output delay (internal combinational path ~`0.39 ns`).

---

## 4. Discrepancy & Correlation Comments

1. **Area & Hierarchy Shift (62.04 kGE on SAED 14 nm vs. ~38 kGE on GF 22FDX):**
   - With `0.21 ns` input and `0.21 ns` output external delays (`60%` of the `0.70 ns` clock period), only `0.28 ns` remained for the purely combinational feed-through path (`slv_aw_*` $\rightarrow$ PMP $\rightarrow$ `axi_demux` $\rightarrow$ `axi_err_slv` $\rightarrow$ `slv_w_ready_o`). `compile_ultra` heavily upsized `i_write_pmp` (`46.1%`) and `i_read_pmp` (`33.3%`) with high-drive buffers/inverters (`17.8%` of total cell area), inflating total kGE above the GF 22FDX nominal ~38 kGE curve.
   - By contrast, the register file (`i_io_pmp_reg_top`, `8.67 kGE`) and demux/error slave (`2.58 kGE`) stayed compact.
2. **Error Response Type (`SLVERR` vs. `DECERR`):**
   - The paper text states unauthorized accesses receive `DECERR` (`2'b11`), whereas `src/axi_io_pmp.sv:340` instantiates `i_axi_err_slv` with `.Resp(axi_pkg::RESP_SLVERR)` (`2'b10`), which VCS directly observed (`RRESP=10`).
3. **Tool Compatibility & Correlation Findings:**
   - **Yosys `0.71+211` (`read_slang`) vs. Design Compiler:** Upgrading to `oss-cad-suite` (`Yosys 0.71+211` with the `slang` SystemVerilog frontend) enabled full elaboration and synthesis of `protego_top` (`36,006` generic cells, `1,198` FFs), closely tracking Design Compiler's `31,913` SAED14 cells (`1,183` sequential cells).
   - **Design Compiler `O-2018.06-SP5-3`:** Rejects `$clog2(num_idx)` inside `cf_math_pkg::idx_width` (`VER-720`). A synthesis-only shim (`design_compiler/cf_math_pkg_dc.sv`) with an equivalent bit-shift loop resolved elaboration without modifying `repositories/protego-axi-iopmp/`.

---

## 5. Exact Scripts Used

### 5.1 Verilator (`verilator/run_verilator.sh`)
```bash
#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# Description : Compiles and runs the Protego PMP module (`pmp`) using Verilator
#               with the C++ testbench (`repositories/tb_pmp.cpp`) to verify
#               NAPOT/TOR/OFF matching, privilege checks, and 4 KiB granularity.
# Expected Out: Builds `build/Vpmp` and prints `6/6 verification tests PASSED!`.
# Usage       : bash run_verilator.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/../../../repositories/protego-axi-iopmp" && pwd)"
TB_CPP="$(cd "$SCRIPT_DIR/../../../repositories" && pwd)/tb_pmp.cpp"

cd "$REPO_DIR"
mkdir -p "$SCRIPT_DIR/build"

verilator --cc --exe --build -j 4 \
    -Wno-fatal -Wno-TIMESCALEMOD -Wno-WIDTHEXPAND -Wno-LATCH -Wno-UNOPTFLAT -Wno-WIDTH \
    --Mdir "$SCRIPT_DIR/build" -o Vpmp \
    "$TB_CPP" \
    src/pmp/include/riscv.sv \
    src/common_cells/src/cf_math_pkg.sv \
    src/common_cells/src/lzc.sv \
    src/pmp/pmp_entry.sv \
    src/pmp/pmp.sv \
    --top-module pmp

"$SCRIPT_DIR/build/Vpmp"
```

### 5.2 Synopsys VCS (`vcs/run_vcs.sh`)
```bash
#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# Description : Compiles and simulates the full `axi_io_pmp` design in Synopsys
#               VCS using `tb_protego.sv` under Table I parameters (64-bit AXI4,
#               ID=4, USER=1, MaxTxns=4, NR_ENTRIES=16).
# Expected Out: Prints `[VCS Test 1] Authorized AW: mst_req.aw_valid=1` (0-cycle
#               feed-through, `BRESP=00`) and `[VCS Test 2] Unauthorized AR:
#               mst_req.ar_valid=0` (blocked, `RRESP=10 SLVERR`), saved to
#               `vcs_sim.log`.
# Usage       : bash run_vcs.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/../../../repositories/protego-axi-iopmp" && pwd)"

cd "$SCRIPT_DIR"
vcs -full64 -sverilog +define+SYNTHESIS -timescale=1ns/1ps -top tb_protego \
    +incdir+"$REPO_DIR/src/common_cells/include" \
    +incdir+"$REPO_DIR/src/axi/include" \
    +incdir+"$REPO_DIR/src/register_interface/include" \
    "$REPO_DIR/src/pmp/include/riscv.sv" \
    "$REPO_DIR/src/common_cells/src/cf_math_pkg.sv" \
    "$REPO_DIR/src/axi/src/axi_pkg.sv" \
    "$REPO_DIR/src/register/io_pmp_reg_pkg.sv" \
    "$REPO_DIR/src/axi/src/axi_intf.sv" \
    "$REPO_DIR/src/register_interface/src/reg_intf.sv" \
    "$REPO_DIR/src/common_cells/src/lzc.sv" \
    "$REPO_DIR/src/common_cells/src/spill_register_flushable.sv" \
    "$REPO_DIR/src/common_cells/src/spill_register.sv" \
    "$REPO_DIR/src/common_cells/src/deprecated/fifo_v2.sv" \
    "$REPO_DIR/src/common_cells/src/fifo_v3.sv" \
    "$REPO_DIR/src/common_cells/src/stream_register.sv" \
    "$REPO_DIR/src/common_cells/src/stream_arbiter_flushable.sv" \
    "$REPO_DIR/src/common_cells/src/stream_arbiter.sv" \
    "$REPO_DIR/src/common_cells/src/delta_counter.sv" \
    "$REPO_DIR/src/common_cells/src/counter.sv" \
    "$REPO_DIR/src/common_cells/src/id_queue.sv" \
    "$REPO_DIR/src/common_cells/src/rr_arb_tree.sv" \
    "$REPO_DIR/src/common_cells/src/onehot_to_bin.sv" \
    "$REPO_DIR/src/register_interface/vendor/lowrisc_opentitan/src/prim_subreg.sv" \
    "$REPO_DIR/src/register_interface/vendor/lowrisc_opentitan/src/prim_subreg_arb.sv" \
    "$REPO_DIR/src/register_interface/vendor/lowrisc_opentitan/src/prim_subreg_ext.sv" \
    "$REPO_DIR/src/register_interface/vendor/lowrisc_opentitan/src/prim_subreg_shadow.sv" \
    "$REPO_DIR/src/pmp/pmp_entry.sv" \
    "$REPO_DIR/src/pmp/pmp.sv" \
    "$REPO_DIR/src/axi/src/axi_err_slv.sv" \
    "$REPO_DIR/src/axi/src/axi_demux.sv" \
    "$REPO_DIR/src/axi/src/axi_atop_filter.sv" \
    "$REPO_DIR/src/axi/src/axi_burst_splitter.sv" \
    "$REPO_DIR/src/axi/src/axi_cut.sv" \
    "$REPO_DIR/src/register/io_pmp_reg_top.sv" \
    "$REPO_DIR/src/connector/reg_cut.sv" \
    "$REPO_DIR/src/connector/axi_master_connector.sv" \
    "$REPO_DIR/src/connector/axi_slave_connector.sv" \
    "$REPO_DIR/src/axi_io_pmp.sv" \
    "$REPO_DIR/tb/dut.sv" \
    "$SCRIPT_DIR/tb_protego.sv" \
    -o "$SCRIPT_DIR/simv" -l "$SCRIPT_DIR/vcs_compile.log"

"$SCRIPT_DIR/simv" | tee "$SCRIPT_DIR/vcs_sim.log"
```

### 5.3 Yosys (`yosys/run_yosys.sh`)
```bash
#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# Description : Elaborates and synthesizes the full `protego_top` (`axi_io_pmp`
#               with Table I parameters: 64-bit AXI4, ID=4, USER=1, MaxTxns=4,
#               NR_ENTRIES=16) using Yosys (`0.71+211`) with the `slang`
#               SystemVerilog frontend (`read_slang`).
# Expected Out: Generates `yosys_protego.log` and prints `=== protego_top ===`
#               wire and cell statistics.
# Usage       : bash run_yosys.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/../../../repositories/protego-axi-iopmp" && pwd)"
TOP_SV="$(cd "$SCRIPT_DIR/../design_compiler" && pwd)/protego_top.sv"

export PATH="$HOME/local/oss-cad-suite/bin:$HOME/local/bin:$HOME/.local/bin:$PATH"
if ! command -v yosys >/dev/null 2>&1; then
  echo "[ERROR] yosys not found in PATH." >&2
  exit 1
fi

cd "$REPO_DIR"
set +e
yosys -m slang -p "
read_slang -DSYNTHESIS \
  -Isrc/common_cells/include \
  -Isrc/axi/include \
  -Isrc/register_interface/include \
  --top protego_top \
  src/pmp/include/riscv.sv \
  src/common_cells/src/cf_math_pkg.sv \
  src/axi/src/axi_pkg.sv \
  src/register/io_pmp_reg_pkg.sv \
  src/common_cells/src/lzc.sv \
  src/common_cells/src/spill_register_flushable.sv \
  src/common_cells/src/spill_register.sv \
  src/common_cells/src/deprecated/fifo_v2.sv \
  src/common_cells/src/fifo_v3.sv \
  src/common_cells/src/stream_register.sv \
  src/common_cells/src/stream_arbiter_flushable.sv \
  src/common_cells/src/stream_arbiter.sv \
  src/common_cells/src/delta_counter.sv \
  src/common_cells/src/counter.sv \
  src/common_cells/src/id_queue.sv \
  src/common_cells/src/rr_arb_tree.sv \
  src/common_cells/src/onehot_to_bin.sv \
  src/register_interface/vendor/lowrisc_opentitan/src/prim_subreg.sv \
  src/register_interface/vendor/lowrisc_opentitan/src/prim_subreg_arb.sv \
  src/register_interface/vendor/lowrisc_opentitan/src/prim_subreg_ext.sv \
  src/register_interface/vendor/lowrisc_opentitan/src/prim_subreg_shadow.sv \
  src/pmp/pmp_entry.sv \
  src/pmp/pmp.sv \
  src/axi/src/axi_err_slv.sv \
  src/axi/src/axi_demux.sv \
  src/axi/src/axi_atop_filter.sv \
  src/axi/src/axi_burst_splitter.sv \
  src/register/io_pmp_reg_top.sv \
  src/axi_io_pmp.sv \
  $TOP_SV;
synth -top protego_top;
stat
" > "$SCRIPT_DIR/yosys_protego.log" 2>&1
RC=$?
set -e

if [ $RC -ne 0 ]; then
  echo "[Yosys FAILED (exit $RC)] Last lines of $SCRIPT_DIR/yosys_protego.log:"
  tail -n 25 "$SCRIPT_DIR/yosys_protego.log"
  exit $RC
fi

grep -A 25 "=== protego_top ===" "$SCRIPT_DIR/yosys_protego.log" | tail -n 26
```

### 5.4 Synopsys Design Compiler (`design_compiler/run_dc.sh` & `design_compiler/synth_protego.tcl`)
```bash
#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# Description : Synthesizes `protego_top` (pure `axi_io_pmp` wrapper with Table I
#               parameters) in Synopsys Design Compiler targeting SAED 14 nm RVT
#               (`saed14rvt_base_tt0p8v25c.db`, 0.8 V, 25 C) at 700 ps (1.4 GHz).
# Expected Out: Generates `area_hier.rpt`, `timing.rpt`, `power.rpt`,
#               `reference.rpt`, and `dc.log`; prints SAED 14 nm area summary
#               (~19,283.45 um^2 / 62.04 kGE, WNS -0.11 ns, 13.87 mW).
# Usage       : bash run_dc.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export PROTEGO_REPO_DIR="$(cd "$SCRIPT_DIR/../../../repositories/protego-axi-iopmp" && pwd)"
export PROTEGO_OUT_DIR="$SCRIPT_DIR"

mkdir -p "$SCRIPT_DIR/work"
dc_shell -f "$SCRIPT_DIR/synth_protego.tcl" | tee "$SCRIPT_DIR/dc.log"

echo "=== SAED 14nm Area Summary ==="
head -n 45 "$SCRIPT_DIR/area_hier.rpt"
```

```tcl
set target_library "/usr/synopsys/SAED14_EDK/SAED14nm_EDK_STD_RVT/liberty/nldm/base/saed14rvt_base_tt0p8v25c.db"
set link_library "* $target_library"
set REPO_DIR $env(PROTEGO_REPO_DIR)
set OUT_DIR  $env(PROTEGO_OUT_DIR)

set_app_var search_path [list . \
  "$REPO_DIR/src/common_cells/include" \
  "$REPO_DIR/src/axi/include" \
  "$REPO_DIR/src/register_interface/include"]

define_design_lib WORK -path "$OUT_DIR/work"

set sv_files [list \
  "$REPO_DIR/src/pmp/include/riscv.sv" \
  "$OUT_DIR/cf_math_pkg_dc.sv" \
  "$REPO_DIR/src/axi/src/axi_pkg.sv" \
  "$REPO_DIR/src/register/io_pmp_reg_pkg.sv" \
  "$REPO_DIR/src/common_cells/src/lzc.sv" \
  "$REPO_DIR/src/common_cells/src/spill_register_flushable.sv" \
  "$REPO_DIR/src/common_cells/src/spill_register.sv" \
  "$REPO_DIR/src/common_cells/src/deprecated/fifo_v2.sv" \
  "$REPO_DIR/src/common_cells/src/fifo_v3.sv" \
  "$REPO_DIR/src/common_cells/src/stream_register.sv" \
  "$REPO_DIR/src/common_cells/src/stream_arbiter_flushable.sv" \
  "$REPO_DIR/src/common_cells/src/stream_arbiter.sv" \
  "$REPO_DIR/src/common_cells/src/delta_counter.sv" \
  "$REPO_DIR/src/common_cells/src/counter.sv" \
  "$REPO_DIR/src/common_cells/src/id_queue.sv" \
  "$REPO_DIR/src/common_cells/src/rr_arb_tree.sv" \
  "$REPO_DIR/src/common_cells/src/onehot_to_bin.sv" \
  "$REPO_DIR/src/register_interface/vendor/lowrisc_opentitan/src/prim_subreg.sv" \
  "$REPO_DIR/src/register_interface/vendor/lowrisc_opentitan/src/prim_subreg_arb.sv" \
  "$REPO_DIR/src/register_interface/vendor/lowrisc_opentitan/src/prim_subreg_ext.sv" \
  "$REPO_DIR/src/register_interface/vendor/lowrisc_opentitan/src/prim_subreg_shadow.sv" \
  "$REPO_DIR/src/pmp/pmp_entry.sv" \
  "$REPO_DIR/src/pmp/pmp.sv" \
  "$REPO_DIR/src/axi/src/axi_err_slv.sv" \
  "$REPO_DIR/src/axi/src/axi_demux.sv" \
  "$REPO_DIR/src/axi/src/axi_atop_filter.sv" \
  "$REPO_DIR/src/axi/src/axi_burst_splitter.sv" \
  "$REPO_DIR/src/register/io_pmp_reg_top.sv" \
  "$REPO_DIR/src/axi_io_pmp.sv" \
  "$OUT_DIR/protego_top.sv" \
]

analyze -format sverilog $sv_files
elaborate protego_top
current_design protego_top
link

# 1.4 GHz (700 ps) constraint matching Protego Fig. 5
create_clock -name clk -period 0.7 [get_ports clk_i]
set_input_delay  0.21 -clock clk [remove_from_collection [all_inputs] [get_ports clk_i]]
set_output_delay 0.21 -clock clk [all_outputs]

compile_ultra -no_autoungroup

report_area -hierarchy > "$OUT_DIR/area_hier.rpt"
report_timing -max_paths 5 > "$OUT_DIR/timing.rpt"
report_power > "$OUT_DIR/power.rpt"
report_reference > "$OUT_DIR/reference.rpt"
foreach_in_collection c [get_lib_cells */*ND2*] {
  puts "LIBCELL: [get_object_name $c] area=[get_attribute $c area]"
}
exit
```
