#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Synthesizes OpenTitan's Dual-Core Lockstep Ibex (`ibex_top` with
#               `SecureIbex=1`, `MemECC=1`, `PMPEnable=1`, `PMPNumRegions=16`)
#               using Yosys (`0.71+211` + `slang`) to obtain technology-independent
#               standard-cell counts.
# The Test    : Reads all OpenTitan primitive packages/modules and `ibex_*` RTL
#               via `read_slang --ignore-assertions`, elaborates `ibex_top` with
#               OpenTitan's lockstep + MemECC + PMP parameters, runs `synth -top ibex_top`,
#               and prints `stat`.
# What Results Indicate:
#               - Reports exact Yosys cell counts (FFs, MUXes, logic gates) for
#                 OpenTitan's security-hardened `ibex_top` core.
#               Output is saved to `yosys.log`.
# Usage       : bash run_yosys.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OT_DIR="$(cd "$SCRIPT_DIR/../../../repositories/opentitan" && pwd)"
IBEX_DIR="$OT_DIR/hw/vendor/lowrisc_ibex/rtl"
PRIM_DIR="$OT_DIR/hw/ip/prim/rtl"
PRIM_GEN="$OT_DIR/hw/ip/prim_generic/rtl"
DV_UTILS="$OT_DIR/hw/dv/sv/dv_utils"

export PATH="$HOME/local/oss-cad-suite/bin:$PATH"
cd "$SCRIPT_DIR"

sed 's/logic unused_scramble_inputs = /logic unused_scramble_inputs; assign unused_scramble_inputs = /' \
  "$IBEX_DIR/ibex_top.sv" > /tmp/ibex_top_yosys.sv

yosys -m slang -p "
read_slang --ignore-assertions -D SYNTHESIS -D VERILATOR \
  -I$PRIM_DIR -I$IBEX_DIR -I$DV_UTILS \
  -G SecureIbex=1 -G MemECC=1 -G PMPEnable=1 -G PMPNumRegions=16 \
  $PRIM_DIR/prim_assert.sv \
  $PRIM_DIR/prim_mubi_pkg.sv \
  $PRIM_DIR/prim_cipher_pkg.sv \
  $PRIM_DIR/prim_count_pkg.sv \
  $PRIM_DIR/prim_secded_pkg.sv \
  $PRIM_DIR/prim_util_pkg.sv \
  $PRIM_GEN/prim_pkg.sv \
  $PRIM_GEN/prim_ram_1p_pkg.sv \
  $PRIM_GEN/prim_and2.sv \
  $PRIM_GEN/prim_buf.sv \
  $PRIM_GEN/prim_inv.sv \
  $PRIM_GEN/prim_flop.sv \
  $PRIM_GEN/prim_clock_gating.sv \
  $PRIM_GEN/prim_clock_mux2.sv \
  $PRIM_DIR/prim_count.sv \
  $PRIM_DIR/prim_lfsr.sv \
  $PRIM_DIR/prim_secded_inv_39_32_enc.sv \
  $PRIM_DIR/prim_secded_inv_39_32_dec.sv \
  $IBEX_DIR/ibex_pkg.sv \
  $IBEX_DIR/ibex_cheriot_pkg.sv \
  $IBEX_DIR/ibex_alu.sv \
  $IBEX_DIR/ibex_branch_predict.sv \
  $IBEX_DIR/ibex_compressed_decoder.sv \
  $IBEX_DIR/ibex_controller.sv \
  $IBEX_DIR/ibex_counter.sv \
  $IBEX_DIR/ibex_cs_registers.sv \
  $IBEX_DIR/ibex_csr.sv \
  $IBEX_DIR/ibex_decoder.sv \
  $IBEX_DIR/ibex_dummy_instr.sv \
  $IBEX_DIR/ibex_ex_block.sv \
  $IBEX_DIR/ibex_fetch_fifo.sv \
  $IBEX_DIR/ibex_if_stage.sv \
  $IBEX_DIR/ibex_id_stage.sv \
  $IBEX_DIR/ibex_load_store_unit.sv \
  $IBEX_DIR/ibex_multdiv_fast.sv \
  $IBEX_DIR/ibex_multdiv_slow.sv \
  $IBEX_DIR/ibex_pmp.sv \
  $IBEX_DIR/ibex_prefetch_buffer.sv \
  $IBEX_DIR/ibex_register_file_ff.sv \
  $IBEX_DIR/ibex_wb_stage.sv \
  $IBEX_DIR/ibex_cheriot_ex.sv \
  $IBEX_DIR/ibex_trvk.sv \
  $IBEX_DIR/ibex_core.sv \
  $IBEX_DIR/ibex_lockstep.sv \
  /tmp/ibex_top_yosys.sv
synth -top ibex_top
stat
" | tee "$SCRIPT_DIR/yosys.log"
