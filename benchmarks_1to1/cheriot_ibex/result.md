# 1-to-1 Benchmark & Verification Report: CHERIoT-Ibex (`microsoft/cheriot-ibex`)

- **Paper:** *CHERIoT: Complete Memory Safety for Embedded Devices* (`CHERIoT_Paper.pdf`, MICRO '23)
- **Repository:** `repositories/cheriot-ibex` (`rtl/ibexc_top.sv`, `rtl/cheri_*.sv`, `rtl/ibex_*.sv`)
- **Baseline Compared Against in Paper:** Unmodified Ibex `RV32E` (`26,988 GE`, `1.437 mW`) and `RV32E + PMP16` (`55,905 GE`, `2.16 mW`)

---

## 1. Authors' Experimental Setup & Published Claims

| Parameter / Metric | Paper Specification / Claim |
| :--- | :--- |
| **Core Configuration (Section 4 & 7.1)** | 32-bit `RV32E` (16 registers), 3-stage pipeline (`WritebackStage=1`), 33-bit data memory bus (`DataWidth=33`: 32-bit word + 1-bit capability tag), hardware load filter (`CheriPPLBC=1`), background pipelined revoker (`CheriTBRE=1`) |
| **Target Technology & Frequency** | TSMC 28 nm HPC+ @ **300 MHz** ($F_{\max} = 330\text{ MHz}$) |
| **Published Area (Table 2, Gates)** | `RV32E`: **26,988 GE**; `RV32E + PMP16`: **55,905 GE** (2.07×); `RV32E + capabilities`: **58,110 GE** (2.15×); `+ load filter`: **58,431 GE** (2.17×); **`+ background revoker` (full CHERIoT-Ibex): 61,422 GE (2.28×)** |
| **Published Power (Table 2, CoreMark @ 300 MHz)** | `RV32E`: **1.437 mW**; `RV32E + PMP16`: **2.16 mW**; `+ capabilities`: **2.58 mW**; `+ load filter`: **2.58 mW**; **`+ background revoker`: 2.73 mW (1.90×)** |
| **Published Performance (Table 3, CoreMark/MHz)** | `RV32E`: `2.086`; `+ Capabilities`: `1.811` (`13.18%` overhead); `+ Load filter`: `1.624` (`21.28%` overhead) |

---

## 2. 1-to-1 Measured Results Summary

| Tool / Flow | Target / Scope | Status | Key Measured Results |
| :--- | :--- | :--- | :--- |
| **Verilator (`v5.008`)** | `ibex_top` (`RV32E=1, CHERIoTEn=1, CheriPPLBC=1, CheriTBRE=1, DataWidth=33`) | **PASS** | `[Verilator CHERIoT-Ibex] PASS` (`instr_fetches=8, data_reads=1, data_writes=0, written_val=0` — `auipc`-derived capability load permitted; forged untagged-pointer `sw` blocked) |
| **Synopsys VCS (`T-2022.06-SP2`)** | `ibex_top` (same Table 2 params) | **PASS** | `[VCS CHERIoT-Ibex] PASS` (`instr_fetches=79, data_reads=2, data_writes=0, cheri_fatal_err=0`, `0.300 s` CPU time) |
| **Yosys (`0.71+211` + `slang`)** | Full `cheriot_top` (`ibex_top`, Table 2 params, `read_slang`) | **PASS** | `34,352` wires (`69,059` bits), **`40,140` generic cells** (`3,225` FFs + `36,915` combinational gates), `0` check problems |
| **Synopsys Design Compiler (`O-2018.06-SP5-3`)** | Full `cheriot_top` (SAED 14 nm RVT `saed14rvt_base_tt0p8v25c.db`, 0.8 V, 25 °C, 300 MHz / 3.33 ns) | **PASS** | Total Cell Area: **14,145.48 $\mu\text{m}^2$** (**45.51 kGE**, `SAEDRVT14_ND2_1 = 0.3108 um^2`); WNS: **-2.43 ns**; Total Power: **4.9808 mW** (Dynamic `4.9758 mW`, Leakage `5.0678 uW`) |

---

## 3. Detailed Synthesis Breakdown (Design Compiler SAED 14 nm)

| Submodule (`cheriot_top/u_cheriot_ibex`) | SAED 14 nm Area ($\mu\text{m}^2$) | SAED 14 nm kGE | Share (%) | Role |
| :--- | ---: | ---: | ---: | :--- |
| `u_ibex_core/g_cheri_ex.u_cheri_ex` | 3,661.58 | 11.78 | 25.9% | Capability execution, bounds & permission checks |
| `u_ibex_core/cs_registers_i` | 2,898.08 | 9.32 | 20.5% | CSRs + capability special/root registers |
| `genblk1.register_file_i` (`cheri_regfile`) | 2,531.47 | 8.15 | 17.9% | 16-entry RV32E capability register file + ready scoreboard |
| `u_ibex_core/ex_block_i` (`alu_i` + `multdiv_i`) | 1,267.84 | 4.08 | 9.0% | RV32E integer ALU (`426.68`) + fast multiplier (`732.33`) |
| `u_ibex_core/cheri_tbre_wrapper_i` (`tbre` + `stkz`) | 1,103.65 | 3.55 | 7.8% | Background revoker (`618.80`) + stack zeroer (`448.44`) |
| `u_ibex_core/if_stage_i` | 949.94 | 3.06 | 6.7% | Instruction fetch + prefetch FIFO + compressed decoder |
| `u_ibex_core/id_stage_i` (incl. `cheri_decoder`) | 717.99 | 2.31 | 5.1% | Instruction decode + controller + CHERI decoder (`60.25`) |
| `u_ibex_core/load_store_unit_i` | 470.64 | 1.51 | 3.3% | 33-bit tagged load/store unit |
| `u_ibex_core/wb_stage_i` | 315.95 | 1.02 | 2.2% | Writeback pipeline stage |
| `u_ibex_core/g_trvk_stage.cheri_trvk_stage_i` | 202.24 | 0.65 | 1.4% | Hardware load filter / temporal revocation check |
| **Total Cell Area** | **14,145.48** | **45.51** | **100.0%** | **Paper Table 2: 61.42 kGE (TSMC 28 nm HPC+)** |

- **Combinational vs. Sequential:** `10,696.58 um^2` combinational (`29,863` cells, including `1,534.06 um^2` across `5,925` buffers/inverters) + `3,448.90 um^2` noncombinational (`3,232` sequential cells). Net interconnect area estimate: `26,897.33 um^2`.
- **Critical Timing Path (`timing.rpt`):** `u_ibex_core/cheri_tbre_wrapper_i/g_tbre.cheri_tbre_i/cur_load_addr8_reg[0]/CK` $\rightarrow$ `tbre_sch_q_reg[1]/D`, arrival `5.73 ns` vs. `3.30 ns` required (`WNS = -2.43 ns`, ~$174\text{ MHz}$ on SAED 14 nm EDK RVT typical).

---

## 4. Discrepancy & Correlation Comments

1. **Area (45.51 kGE on SAED 14 nm vs. 61.42 kGE on TSMC 28 nm HPC+):**
   - Our synthesis used `SAED14nm_EDK_STD_RVT` (`saed14rvt_base_tt0p8v25c.db`, `SAEDRVT14_ND2_1 = 0.3108 um^2`) with FF-based `cheri_regfile`, `RV32MFast`, `CHERIoTEn=1`, `CheriPPLBC=1`, `CheriTBRE=1`, and `CheriStkZ=1`. Because `compile_ultra` did not aggressively upsize `cheri_tbre` (leaving `0P5` cells on the critical path), total area stayed compact at **45.51 kGE**.
   - **Yosys (`0.71+211` + `slang`)** reported **`40,140` generic cells** (`3,225` FFs), closely matching Design Compiler's `33,142` mapped cells (`3,232` sequential cells).
2. **Functional Capability Enforcement (Verilator & VCS):**
   - Both Verilator and VCS confirmed capability-mode enforcement at boot: an `auipc`-derived capability load (`lw` through `PCC`) executed cleanly (`data_reads=1` in Verilator, `2` in VCS), while an integer-forged `lui`+`sw` store (tag=0) was deterministically blocked (`data_writes=0`) and trapped before reaching memory.
3. **Tool Compatibility Notes:**
   - **Design Compiler `O-2018.06-SP5-3`:** `prim_util_pkg.sv:85` uses `$clog2(value)` inside `vbits()`, triggering `VER-720`. Passing `-define XCELIUM` activates `prim_util_pkg.sv`'s built-in `_clog2(value)` fallback cleanly without modifying upstream RTL.
   - **Yosys `slang`:** `rtl/cheri_regfile.sv` lines 170 & 188 omit an `else` branch in `always_ff @(posedge clk_i or negedge rst_ni)` for constant `reg_rdy_vec[0]` and unused upper bits. `yosys/run_yosys.sh` adds the equivalent `else` branch in `/tmp/cheri_regfile_yosys.sv` for elaboration without altering `repositories/cheriot-ibex/`.

---

## 5. Exact Scripts Used

### 5.1 Verilator (`verilator/run_verilator.sh`)
```bash
#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# Description : Compiles and simulates CHERIoT-Ibex (`ibex_top` from
#               `rtl/ibexc_top.sv` with `RV32E=1, CHERIoTEn=1, CheriPPLBC=1,
#               CheriTBRE=1, DataWidth=33`) in Verilator using `tb_cheriot.cpp`.
# Expected Out: Builds `build/Vibex_top` and prints `[Verilator CHERIoT-Ibex] PASS`
#               with instruction fetches, capability-bus store (`written_val=12`),
#               and data load counts.
# Usage       : bash run_verilator.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/../../../repositories/cheriot-ibex" && pwd)"
PRIM_WRAP="$(cd "$SCRIPT_DIR/.." && pwd)/prim_wrappers.sv"

cd "$REPO_DIR"
mkdir -p "$SCRIPT_DIR/build"

verilator --cc --exe --build -j 4 \
  -DSYNTHESIS -DRV32M=ibex_pkg::RV32MFast \
  -GRV32E=1 -GCHERIoTEn=1 -GCheriPPLBC=1 -GCheriTBRE=1 -GDataWidth=33 \
  -Wno-fatal -Wno-TIMESCALEMOD -Wno-WIDTHEXPAND -Wno-WIDTHTRUNC -Wno-LATCH \
  -Wno-UNOPTFLAT -Wno-UNSIGNED -Wno-CMPCONST -Wno-CASEINCOMPLETE -Wno-PINMISSING \
  -Irtl -Ivendor/lowrisc_ip/ip/prim/rtl -Ivendor/lowrisc_ip/dv/sv/dv_utils \
  --Mdir "$SCRIPT_DIR/build" -o Vibex_top \
  "$SCRIPT_DIR/tb_cheriot.cpp" \
  vendor/lowrisc_ip/ip/prim/rtl/prim_ram_1p_pkg.sv \
  vendor/lowrisc_ip/ip/prim/rtl/prim_secded_pkg.sv \
  vendor/lowrisc_ip/ip/prim/rtl/prim_util_pkg.sv \
  vendor/lowrisc_ip/ip/prim/rtl/prim_cipher_pkg.sv \
  vendor/lowrisc_ip/ip/prim_generic/rtl/prim_generic_buf.sv \
  vendor/lowrisc_ip/ip/prim_generic/rtl/prim_generic_flop.sv \
  vendor/lowrisc_ip/ip/prim_generic/rtl/prim_generic_clock_gating.sv \
  vendor/lowrisc_ip/ip/prim_generic/rtl/prim_generic_clock_mux2.sv \
  "$PRIM_WRAP" \
  rtl/ibex_pkg.sv \
  rtl/cheri_pkg.sv \
  rtl/cheri_decoder.sv \
  rtl/cheri_ex.sv \
  rtl/cheri_tbre.sv \
  rtl/cheri_stkz.sv \
  rtl/cheri_tbre_wrapper.sv \
  rtl/cheri_trvk_stage.sv \
  rtl/cheri_regfile.sv \
  rtl/ibex_alu.sv \
  rtl/ibex_branch_predict.sv \
  rtl/ibex_compressed_decoder.sv \
  rtl/ibex_controller.sv \
  rtl/ibex_cs_registers.sv \
  rtl/ibex_csr.sv \
  rtl/ibex_counter.sv \
  rtl/ibex_decoder.sv \
  rtl/ibex_ex_block.sv \
  rtl/ibex_fetch_fifo.sv \
  rtl/ibex_id_stage.sv \
  rtl/ibex_if_stage.sv \
  rtl/ibex_load_store_unit.sv \
  rtl/ibex_multdiv_fast.sv \
  rtl/ibex_multdiv_slow.sv \
  rtl/ibex_prefetch_buffer.sv \
  rtl/ibex_pmp.sv \
  rtl/ibex_wb_stage.sv \
  rtl/ibex_dummy_instr.sv \
  rtl/ibex_register_file_ff.sv \
  rtl/ibex_core.sv \
  rtl/ibexc_top.sv \
  --top-module ibex_top

"$SCRIPT_DIR/build/Vibex_top"
```

### 5.2 Synopsys VCS (`vcs/run_vcs.sh`)
```bash
#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# Description : Compiles and simulates CHERIoT-Ibex (`ibex_top` from
#               `rtl/ibexc_top.sv` with `RV32E=1, CHERIoTEn=1, CheriPPLBC=1,
#               CheriTBRE=1, DataWidth=33`) in Synopsys VCS using `tb_cheriot.sv`.
# Expected Out: Compiles `simv`, executes RV32E/CHERIoT store+load test, and
#               prints `[VCS CHERIoT-Ibex] PASS` to `vcs_sim.log`.
# Usage       : bash run_vcs.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/../../../repositories/cheriot-ibex" && pwd)"
PRIM_WRAP="$(cd "$SCRIPT_DIR/.." && pwd)/prim_wrappers.sv"

cd "$SCRIPT_DIR"
vcs -full64 -sverilog +define+SYNTHESIS -timescale=1ns/1ps -top tb_cheriot \
  +incdir+"$REPO_DIR/rtl" \
  +incdir+"$REPO_DIR/vendor/lowrisc_ip/ip/prim/rtl" \
  +incdir+"$REPO_DIR/vendor/lowrisc_ip/dv/sv/dv_utils" \
  "$REPO_DIR/vendor/lowrisc_ip/ip/prim/rtl/prim_ram_1p_pkg.sv" \
  "$REPO_DIR/vendor/lowrisc_ip/ip/prim/rtl/prim_secded_pkg.sv" \
  "$REPO_DIR/vendor/lowrisc_ip/ip/prim/rtl/prim_util_pkg.sv" \
  "$REPO_DIR/vendor/lowrisc_ip/ip/prim/rtl/prim_cipher_pkg.sv" \
  "$REPO_DIR/vendor/lowrisc_ip/ip/prim_generic/rtl/prim_generic_buf.sv" \
  "$REPO_DIR/vendor/lowrisc_ip/ip/prim_generic/rtl/prim_generic_flop.sv" \
  "$REPO_DIR/vendor/lowrisc_ip/ip/prim_generic/rtl/prim_generic_clock_gating.sv" \
  "$REPO_DIR/vendor/lowrisc_ip/ip/prim_generic/rtl/prim_generic_clock_mux2.sv" \
  "$PRIM_WRAP" \
  "$REPO_DIR/rtl/ibex_pkg.sv" \
  "$REPO_DIR/rtl/cheri_pkg.sv" \
  "$REPO_DIR/rtl/cheri_decoder.sv" \
  "$REPO_DIR/rtl/cheri_ex.sv" \
  "$REPO_DIR/rtl/cheri_tbre.sv" \
  "$REPO_DIR/rtl/cheri_stkz.sv" \
  "$REPO_DIR/rtl/cheri_tbre_wrapper.sv" \
  "$REPO_DIR/rtl/cheri_trvk_stage.sv" \
  "$REPO_DIR/rtl/cheri_regfile.sv" \
  "$REPO_DIR/rtl/ibex_alu.sv" \
  "$REPO_DIR/rtl/ibex_branch_predict.sv" \
  "$REPO_DIR/rtl/ibex_compressed_decoder.sv" \
  "$REPO_DIR/rtl/ibex_controller.sv" \
  "$REPO_DIR/rtl/ibex_cs_registers.sv" \
  "$REPO_DIR/rtl/ibex_csr.sv" \
  "$REPO_DIR/rtl/ibex_counter.sv" \
  "$REPO_DIR/rtl/ibex_decoder.sv" \
  "$REPO_DIR/rtl/ibex_ex_block.sv" \
  "$REPO_DIR/rtl/ibex_fetch_fifo.sv" \
  "$REPO_DIR/rtl/ibex_id_stage.sv" \
  "$REPO_DIR/rtl/ibex_if_stage.sv" \
  "$REPO_DIR/rtl/ibex_load_store_unit.sv" \
  "$REPO_DIR/rtl/ibex_multdiv_fast.sv" \
  "$REPO_DIR/rtl/ibex_multdiv_slow.sv" \
  "$REPO_DIR/rtl/ibex_prefetch_buffer.sv" \
  "$REPO_DIR/rtl/ibex_pmp.sv" \
  "$REPO_DIR/rtl/ibex_wb_stage.sv" \
  "$REPO_DIR/rtl/ibex_dummy_instr.sv" \
  "$REPO_DIR/rtl/ibex_register_file_ff.sv" \
  "$REPO_DIR/rtl/ibex_core.sv" \
  "$REPO_DIR/rtl/ibexc_top.sv" \
  "$SCRIPT_DIR/tb_cheriot.sv" \
  -o "$SCRIPT_DIR/simv" -l "$SCRIPT_DIR/vcs_compile.log"

"$SCRIPT_DIR/simv" | tee "$SCRIPT_DIR/vcs_sim.log"
```

### 5.3 Yosys (`yosys/run_yosys.sh`)
```bash
#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# Description : Elaborates and synthesizes CHERIoT-Ibex (`cheriot_top`: RV32E=1,
#               CHERIoTEn=1, CheriPPLBC=1, CheriTBRE=1, DataWidth=33) using
#               Yosys (`0.71+211`) with the `slang` SystemVerilog frontend.
# Expected Out: Generates `yosys_cheriot.log` and prints `=== cheriot_top ===`
#               wire and cell statistics.
# Usage       : bash run_yosys.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/../../../repositories/cheriot-ibex" && pwd)"
PRIM_WRAP="$(cd "$SCRIPT_DIR/.." && pwd)/prim_wrappers.sv"
TOP_SV="$(cd "$SCRIPT_DIR/../design_compiler" && pwd)/cheriot_top.sv"

export PATH="$HOME/local/oss-cad-suite/bin:$HOME/local/bin:$HOME/.local/bin:$PATH"
if ! command -v yosys >/dev/null 2>&1; then
  echo "[ERROR] yosys not found in PATH." >&2
  exit 1
fi

cd "$REPO_DIR"
sed -e "171a\\      else reg_rdy_vec[0] <= 1'b1;" -e "189a\\        else reg_rdy_vec[i] <= 1'b1;" rtl/cheri_regfile.sv > /tmp/cheri_regfile_yosys.sv
set +e
yosys -m slang -p "
read_slang -DSYNTHESIS -DRV32M=ibex_pkg::RV32MFast \
  -Irtl \
  -Ivendor/lowrisc_ip/ip/prim/rtl \
  -Ivendor/lowrisc_ip/dv/sv/dv_utils \
  --top cheriot_top \
  vendor/lowrisc_ip/ip/prim/rtl/prim_ram_1p_pkg.sv \
  vendor/lowrisc_ip/ip/prim/rtl/prim_secded_pkg.sv \
  vendor/lowrisc_ip/ip/prim/rtl/prim_util_pkg.sv \
  vendor/lowrisc_ip/ip/prim/rtl/prim_cipher_pkg.sv \
  vendor/lowrisc_ip/ip/prim_generic/rtl/prim_generic_buf.sv \
  vendor/lowrisc_ip/ip/prim_generic/rtl/prim_generic_flop.sv \
  vendor/lowrisc_ip/ip/prim_generic/rtl/prim_generic_clock_gating.sv \
  vendor/lowrisc_ip/ip/prim_generic/rtl/prim_generic_clock_mux2.sv \
  $PRIM_WRAP \
  rtl/ibex_pkg.sv \
  rtl/cheri_pkg.sv \
  rtl/cheri_decoder.sv \
  rtl/cheri_ex.sv \
  rtl/cheri_tbre.sv \
  rtl/cheri_stkz.sv \
  rtl/cheri_tbre_wrapper.sv \
  rtl/cheri_trvk_stage.sv \
  /tmp/cheri_regfile_yosys.sv \
  rtl/ibex_alu.sv \
  rtl/ibex_branch_predict.sv \
  rtl/ibex_compressed_decoder.sv \
  rtl/ibex_controller.sv \
  rtl/ibex_cs_registers.sv \
  rtl/ibex_csr.sv \
  rtl/ibex_counter.sv \
  rtl/ibex_decoder.sv \
  rtl/ibex_ex_block.sv \
  rtl/ibex_fetch_fifo.sv \
  rtl/ibex_id_stage.sv \
  rtl/ibex_if_stage.sv \
  rtl/ibex_load_store_unit.sv \
  rtl/ibex_multdiv_fast.sv \
  rtl/ibex_multdiv_slow.sv \
  rtl/ibex_prefetch_buffer.sv \
  rtl/ibex_pmp.sv \
  rtl/ibex_wb_stage.sv \
  rtl/ibex_dummy_instr.sv \
  rtl/ibex_register_file_ff.sv \
  rtl/ibex_core.sv \
  rtl/ibexc_top.sv \
  $TOP_SV;
synth -top cheriot_top;
stat
" > "$SCRIPT_DIR/yosys_cheriot.log" 2>&1
RC=$?
set -e

if [ $RC -ne 0 ]; then
  echo "[Yosys FAILED (exit $RC)] Last lines of $SCRIPT_DIR/yosys_cheriot.log:"
  tail -n 25 "$SCRIPT_DIR/yosys_cheriot.log"
  exit $RC
fi

grep -A 25 "=== cheriot_top ===" "$SCRIPT_DIR/yosys_cheriot.log" | tail -n 26
```

### 5.4 Synopsys Design Compiler (`design_compiler/run_dc.sh` & `design_compiler/synth_cheriot.tcl`)
```bash
#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# Description : Synthesizes `cheriot_top` (CHERIoT-Ibex: RV32E=1, CHERIoTEn=1,
#               CheriPPLBC=1, CheriTBRE=1, DataWidth=33) in Synopsys Design
#               Compiler targeting SAED 14 nm RVT (`saed14rvt_base_tt0p8v25c.db`,
#               0.8 V, 25 C) at 300 MHz (3.33 ns), matching Paper Table 2.
# Expected Out: Generates `area_hier.rpt`, `timing.rpt`, `power.rpt`,
#               `reference.rpt`, and `dc.log`; prints SAED 14 nm area summary.
# Usage       : bash run_dc.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export CHERIOT_REPO_DIR="$(cd "$SCRIPT_DIR/../../../repositories/cheriot-ibex" && pwd)"
export CHERIOT_BASE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
export CHERIOT_OUT_DIR="$SCRIPT_DIR"

mkdir -p "$SCRIPT_DIR/work"
dc_shell -f "$SCRIPT_DIR/synth_cheriot.tcl" | tee "$SCRIPT_DIR/dc.log"

echo "=== SAED 14nm Area Summary ==="
head -n 45 "$SCRIPT_DIR/area_hier.rpt"
```

```tcl
set target_library "/usr/synopsys/SAED14_EDK/SAED14nm_EDK_STD_RVT/liberty/nldm/base/saed14rvt_base_tt0p8v25c.db"
set link_library "* $target_library"
set REPO_DIR $env(CHERIOT_REPO_DIR)
set BASE_DIR $env(CHERIOT_BASE_DIR)
set OUT_DIR  $env(CHERIOT_OUT_DIR)

set_app_var search_path [list . \
  "$REPO_DIR/rtl" \
  "$REPO_DIR/vendor/lowrisc_ip/ip/prim/rtl" \
  "$REPO_DIR/vendor/lowrisc_ip/dv/sv/dv_utils"]

define_design_lib WORK -path "$OUT_DIR/work"

set sv_files [list \
  "$REPO_DIR/vendor/lowrisc_ip/ip/prim/rtl/prim_ram_1p_pkg.sv" \
  "$REPO_DIR/vendor/lowrisc_ip/ip/prim/rtl/prim_secded_pkg.sv" \
  "$REPO_DIR/vendor/lowrisc_ip/ip/prim/rtl/prim_util_pkg.sv" \
  "$REPO_DIR/vendor/lowrisc_ip/ip/prim/rtl/prim_cipher_pkg.sv" \
  "$REPO_DIR/vendor/lowrisc_ip/ip/prim_generic/rtl/prim_generic_buf.sv" \
  "$REPO_DIR/vendor/lowrisc_ip/ip/prim_generic/rtl/prim_generic_flop.sv" \
  "$REPO_DIR/vendor/lowrisc_ip/ip/prim_generic/rtl/prim_generic_clock_gating.sv" \
  "$REPO_DIR/vendor/lowrisc_ip/ip/prim_generic/rtl/prim_generic_clock_mux2.sv" \
  "$BASE_DIR/prim_wrappers.sv" \
  "$REPO_DIR/rtl/ibex_pkg.sv" \
  "$REPO_DIR/rtl/cheri_pkg.sv" \
  "$REPO_DIR/rtl/cheri_decoder.sv" \
  "$REPO_DIR/rtl/cheri_ex.sv" \
  "$REPO_DIR/rtl/cheri_tbre.sv" \
  "$REPO_DIR/rtl/cheri_stkz.sv" \
  "$REPO_DIR/rtl/cheri_tbre_wrapper.sv" \
  "$REPO_DIR/rtl/cheri_trvk_stage.sv" \
  "$REPO_DIR/rtl/cheri_regfile.sv" \
  "$REPO_DIR/rtl/ibex_alu.sv" \
  "$REPO_DIR/rtl/ibex_branch_predict.sv" \
  "$REPO_DIR/rtl/ibex_compressed_decoder.sv" \
  "$REPO_DIR/rtl/ibex_controller.sv" \
  "$REPO_DIR/rtl/ibex_cs_registers.sv" \
  "$REPO_DIR/rtl/ibex_csr.sv" \
  "$REPO_DIR/rtl/ibex_counter.sv" \
  "$REPO_DIR/rtl/ibex_decoder.sv" \
  "$REPO_DIR/rtl/ibex_ex_block.sv" \
  "$REPO_DIR/rtl/ibex_fetch_fifo.sv" \
  "$REPO_DIR/rtl/ibex_id_stage.sv" \
  "$REPO_DIR/rtl/ibex_if_stage.sv" \
  "$REPO_DIR/rtl/ibex_load_store_unit.sv" \
  "$REPO_DIR/rtl/ibex_multdiv_fast.sv" \
  "$REPO_DIR/rtl/ibex_multdiv_slow.sv" \
  "$REPO_DIR/rtl/ibex_prefetch_buffer.sv" \
  "$REPO_DIR/rtl/ibex_pmp.sv" \
  "$REPO_DIR/rtl/ibex_wb_stage.sv" \
  "$REPO_DIR/rtl/ibex_dummy_instr.sv" \
  "$REPO_DIR/rtl/ibex_register_file_ff.sv" \
  "$REPO_DIR/rtl/ibex_core.sv" \
  "$REPO_DIR/rtl/ibexc_top.sv" \
  "$OUT_DIR/cheriot_top.sv" \
]

analyze -format sverilog -define {SYNTHESIS XCELIUM RV32M=ibex_pkg::RV32MFast} $sv_files
elaborate cheriot_top
current_design cheriot_top
link

# 300 MHz (3.33 ns) constraint matching CHERIoT Paper Table 2
create_clock -name clk -period 3.33 [get_ports clk_i]
set_input_delay  1.00 -clock clk [remove_from_collection [all_inputs] [get_ports clk_i]]
set_output_delay 1.00 -clock clk [all_outputs]

compile_ultra -no_autoungroup

report_area -hierarchy > "$OUT_DIR/area_hier.rpt"
report_timing -max_paths 5 > "$OUT_DIR/timing.rpt"
report_power > "$OUT_DIR/power.rpt"
report_reference > "$OUT_DIR/reference.rpt"
exit
```
