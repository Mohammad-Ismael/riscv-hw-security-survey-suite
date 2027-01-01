#!/usr/bin/env bash
# Directed DIFT controls and tag-mask sweep. See ../result.md.
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/../../../repositories/d-ri5cy/pulpino/ips/ri5cy" && pwd)"

export PATH="$HOME/local/oss-cad-suite/bin:$PATH"
cd "$REPO_DIR"
mkdir -p "$SCRIPT_DIR/build"
test "$(cd "$REPO_DIR" && git rev-parse HEAD)" = "9c5e037716713c77beb9b4bbc3cac693bfa55c71"
(cd "$REPO_DIR" && git diff --quiet HEAD -- . ../../rtl/components/cluster_clock_gating.sv)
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
  load_store_unit.sv \
  mode_tag.sv \
  mult.sv \
  prefetch_buffer.sv \
  prefetch_L0_buffer.sv \
  register_file_ff.sv \
  register_file_ff_tag.sv \
  tag_propagation_logic.sv \
  tag_check_logic.sv \
  riscv_core.sv \
  "$SCRIPT_DIR/../tb_dri5cy.sv" \
  --top-module tb_dri5cy

"$SCRIPT_DIR/build/Vtb_dri5cy"
