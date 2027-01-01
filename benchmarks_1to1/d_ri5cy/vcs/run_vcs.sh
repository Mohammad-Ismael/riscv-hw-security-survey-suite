#!/usr/bin/env bash
# Directed DIFT controls and tag-mask sweep. See ../result.md.
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/../../../repositories/d-ri5cy/pulpino/ips/ri5cy" && pwd)"

cd "$SCRIPT_DIR"
test "$(cd "$REPO_DIR" && git rev-parse HEAD)" = "9c5e037716713c77beb9b4bbc3cac693bfa55c71"
(cd "$REPO_DIR" && git diff --quiet HEAD -- . ../../rtl/components/cluster_clock_gating.sv)
shim=$(mktemp -d)
trap 'rm -f "$shim/load_store_unit_dri5cy.sv"; rmdir "$shim"' EXIT
sed '430,446{/CS[[:space:]]*<=/d}' "$REPO_DIR/load_store_unit.sv" > "$shim/load_store_unit_dri5cy.sv"
vcs -full64 -sverilog +define+PULP_FPGA_EMUL +define+SYNTHESIS -timescale=1ns/1ps -top tb_dri5cy \
  +incdir+"$REPO_DIR/include" \
  "$REPO_DIR/include/riscv_defines.sv" \
  "$REPO_DIR/include/riscv_tracer_defines.sv" \
  "$REPO_DIR/../../rtl/components/cluster_clock_gating.sv" \
  "$REPO_DIR/alu.sv" \
  "$REPO_DIR/alu_div.sv" \
  "$REPO_DIR/check_tag.sv" \
  "$REPO_DIR/compressed_decoder.sv" \
  "$REPO_DIR/controller.sv" \
  "$REPO_DIR/cs_registers.sv" \
  "$REPO_DIR/debug_unit.sv" \
  "$REPO_DIR/decoder.sv" \
  "$REPO_DIR/enable_tag.sv" \
  "$REPO_DIR/exc_controller.sv" \
  "$REPO_DIR/ex_stage.sv" \
  "$REPO_DIR/hwloop_controller.sv" \
  "$REPO_DIR/hwloop_regs.sv" \
  "$REPO_DIR/id_stage.sv" \
  "$REPO_DIR/if_stage.sv" \
  "$REPO_DIR/load_propagation.sv" \
  "$REPO_DIR/load_check.sv" \
  "$shim/load_store_unit_dri5cy.sv" \
  "$REPO_DIR/mode_tag.sv" \
  "$REPO_DIR/mult.sv" \
  "$REPO_DIR/prefetch_buffer.sv" \
  "$REPO_DIR/prefetch_L0_buffer.sv" \
  "$REPO_DIR/register_file_ff.sv" \
  "$REPO_DIR/register_file_ff_tag.sv" \
  "$REPO_DIR/tag_propagation_logic.sv" \
  "$REPO_DIR/tag_check_logic.sv" \
  "$REPO_DIR/riscv_core.sv" \
  "$SCRIPT_DIR/../tb_dri5cy.sv" \
  -o "$SCRIPT_DIR/simv" -l "$SCRIPT_DIR/vcs_compile.log"

"$SCRIPT_DIR/simv" | tee "$SCRIPT_DIR/vcs_sim.log"
