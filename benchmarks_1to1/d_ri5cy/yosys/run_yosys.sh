#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Elaborates and synthesizes the D-RI5CY core (`riscv_core` with
#               `DIFT=1`, flip-flop regfile + tag regfile) in Yosys (`0.71+211`)
#               via `read_slang` into generic RTL/gate cells.
# The Test    : Synthesizes `riscv_core` (with the `load_store_unit.sv`
#               duplicate-driver fix in the run directory) and reports total wires,
#               ports, and generic cell counts.
# What Results Indicate:
#               Prints `=== riscv_core ===` statistics in `yosys_dri5cy.log`,
#               with one unresolved jump-target tag loop in the final check.
#               The generic count is provisional.
# Usage       : bash run_yosys.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/../../../repositories/d-ri5cy/pulpino/ips/ri5cy" && pwd)"

export PATH="$HOME/local/oss-cad-suite/bin:$HOME/local/bin:$HOME/.local/bin:$PATH"
if ! command -v yosys >/dev/null 2>&1; then
  echo "[ERROR] yosys not found in PATH." >&2
  exit 1
fi

cd "$REPO_DIR"
sed '430,446{/CS[[:space:]]*<=/d}' load_store_unit.sv > "$SCRIPT_DIR/load_store_unit_dri5cy.sv"

yosys -m slang -p "
read_slang -DSYNTHESIS -DPULP_FPGA_EMUL --ignore-assertions \
  -Iinclude \
  --top riscv_core \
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
  $SCRIPT_DIR/load_store_unit_dri5cy.sv \
  mode_tag.sv \
  mult.sv \
  prefetch_buffer.sv \
  prefetch_L0_buffer.sv \
  register_file_ff.sv \
  register_file_ff_tag.sv \
  tag_propagation_logic.sv \
  tag_check_logic.sv \
  riscv_core.sv;
hierarchy -check -top riscv_core;
synth -top riscv_core;
stat -top riscv_core
" > "$SCRIPT_DIR/yosys_dri5cy.log" 2>&1

grep -A 60 "=== riscv_core ===" "$SCRIPT_DIR/yosys_dri5cy.log" | tail -n 65
