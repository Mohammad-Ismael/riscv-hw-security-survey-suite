#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Compiles and simulates the D-RI5CY core (`riscv_core` with
#               `DIFT=1`, flip-flop regfile + tag regfile) in Verilator using
#               `tb_dri5cy.cpp`.
# The Test    : (1) Writes DIFT Tag Propagation Register `TPR` (CSR `0x700`) =
#               `0x149`, reads it back, and stores it to `0x00010000`.
#               (2) Loads a tainted word (`0x41`, `data_rdata_i_tag=4'b1111`),
#               executes `addi x6, x5, 1` (`0x42`), and stores it to `0x00010008`.
# What Results Indicate:
#               - `stored_tpr == 0x149`: D-RI5CY `TPR` CSR is writable/readable.
#               - `stored_prop_val == 0x42` & `data_wdata_o_tag == 1`: Hardware
#                 DIFT tag propagation works in parallel across load -> ALU ->
#                 store without pipeline stalls.
# Usage       : bash run_verilator.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/../../../repositories/d-ri5cy/pulpino/ips/ri5cy" && pwd)"

export PATH="$HOME/local/oss-cad-suite/bin:$PATH"
cd "$REPO_DIR"
mkdir -p "$SCRIPT_DIR/build"
sed '430,446{/CS[[:space:]]*<=/d}' load_store_unit.sv > /tmp/load_store_unit_dri5cy.sv

verilator --binary -j 4 --no-assert --timing \
  -DPULP_FPGA_EMUL -DSYNTHESIS \
  -Wno-fatal -Wno-TIMESCALEMOD -Wno-WIDTHEXPAND -Wno-WIDTHTRUNC -Wno-LATCH \
  -Wno-UNOPTFLAT -Wno-UNSIGNED -Wno-CMPCONST -Wno-CASEINCOMPLETE -Wno-PINMISSING \
  -Wno-DECLFILENAME -Wno-BLKANDNBLK -Wno-VARHIDDEN -Wno-LITENDIAN -Wno-ENUMVALUE \
  -Iinclude \
  --Mdir "$SCRIPT_DIR/build" -o Vtb_dri5cy \
  include/riscv_defines.sv \
  include/riscv_tracer_defines.sv \
  ../../rtl/components/cluster_clock_gating.sv \
  alu.sv \
  alu_div.sv \
  check_tag.sv \
  compressed_decoder.sv \
  controller.sv \
  cs_registers.sv \
  debug_unit.sv \
  decoder.sv \
  enable_tag.sv \
  exc_controller.sv \
  ex_stage.sv \
  hwloop_controller.sv \
  hwloop_regs.sv \
  id_stage.sv \
  if_stage.sv \
  load_propagation.sv \
  load_check.sv \
  /tmp/load_store_unit_dri5cy.sv \
  mode_tag.sv \
  mult.sv \
  prefetch_buffer.sv \
  prefetch_L0_buffer.sv \
  register_file_ff.sv \
  register_file_ff_tag.sv \
  tag_propagation_logic.sv \
  tag_check_logic.sv \
  riscv_core.sv \
  "$SCRIPT_DIR/../vcs/tb_dri5cy.sv" \
  --top-module tb_dri5cy

"$SCRIPT_DIR/build/Vtb_dri5cy"
