#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Compiles and simulates CHERIoT-Ibex (`ibex_top` from
#               `rtl/ibexc_top.sv` with RV32E=1, CHERIoTEn=1, CheriPPLBC=1,
#               CheriTBRE=1, DataWidth=33) in Synopsys VCS using `tb_cheriot.sv`.
# The Test    : Runs the 2-part spatial-safety test at 0x00100080:
#               (1) `auipc + lw` using a valid PCC-derived capability, and
#               (2) `lui + sw` using an untagged integer pointer (tag=0).
# What Results Indicate:
#               - `data_reads >= 1` confirms normal capability load execution.
#               - `data_writes == 0` confirms the hardware tag check trapped the
#                 untagged-pointer store, preventing any memory write.
#               Output is saved to `vcs_sim.log`.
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
