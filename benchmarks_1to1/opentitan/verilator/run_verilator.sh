#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Compiles and simulates OpenTitan's Dual-Core Lockstep Ibex
#               (`ibex_top` with `SecureIbex=1`, `MemECC=1`, `PMPEnable=1`,
#               `PMPNumRegions=16`) in Verilator (`--binary --timing`).
# The Test    : (1) Executes a SECDED-protected RV32IM sequence storing `0x5A`
#               to `0x00010000` while verifying `alert_major_internal_o == 0`.
#               (2) Injects a 1-bit SECDED ECC fault on `lw 0x00010004` and
#               verifies `alert_major_bus_o == 1`.
# What Results Indicate:
#               - `stored_val == 0x5a` & `saw_lockstep_clean == 1`: Dual-core
#                 lockstep Ibex executes in sync with zero spurious alerts.
#               - `saw_bus_alert == 1`: Hardware SECDED integrity logic detects
#                 bus/memory fault injection immediately.
# Usage       : bash run_verilator.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OT_DIR="$(cd "$SCRIPT_DIR/../../../repositories/opentitan" && pwd)"
IBEX_DIR="$OT_DIR/hw/vendor/lowrisc_ibex/rtl"
PRIM_DIR="$OT_DIR/hw/ip/prim/rtl"
PRIM_GEN="$OT_DIR/hw/ip/prim_generic/rtl"
DV_UTILS="$OT_DIR/hw/dv/sv/dv_utils"

export PATH="$HOME/local/oss-cad-suite/bin:$PATH"
mkdir -p "$SCRIPT_DIR/build"

verilator --binary -j 4 --no-assert --timing \
  -DSYNTHESIS -DVERILATOR \
  -Wno-fatal -Wno-TIMESCALEMOD -Wno-WIDTHEXPAND -Wno-WIDTHTRUNC -Wno-UNOPTFLAT \
  -Wno-UNSIGNED -Wno-CMPCONST -Wno-CASEINCOMPLETE -Wno-PINMISSING -Wno-VARHIDDEN \
  -Wno-DECLFILENAME -Wno-ENUMVALUE -Wno-GENUNNAMED -Wno-ASCRANGE \
  -I"$PRIM_DIR" -I"$IBEX_DIR" -I"$DV_UTILS" \
  --Mdir "$SCRIPT_DIR/build" -o Vtb_opentitan \
  "$PRIM_DIR/prim_assert.sv" \
  "$PRIM_DIR/prim_mubi_pkg.sv" \
  "$PRIM_DIR/prim_cipher_pkg.sv" \
  "$PRIM_DIR/prim_count_pkg.sv" \
  "$PRIM_DIR/prim_secded_pkg.sv" \
  "$PRIM_DIR/prim_util_pkg.sv" \
  "$PRIM_GEN/prim_pkg.sv" \
  "$PRIM_GEN/prim_ram_1p_pkg.sv" \
  "$PRIM_GEN/prim_and2.sv" \
  "$PRIM_GEN/prim_buf.sv" \
  "$PRIM_GEN/prim_inv.sv" \
  "$PRIM_GEN/prim_flop.sv" \
  "$PRIM_GEN/prim_clock_gating.sv" \
  "$PRIM_GEN/prim_clock_mux2.sv" \
  "$PRIM_DIR/prim_count.sv" \
  "$PRIM_DIR/prim_lfsr.sv" \
  "$PRIM_DIR/prim_secded_inv_39_32_enc.sv" \
  "$PRIM_DIR/prim_secded_inv_39_32_dec.sv" \
  "$IBEX_DIR/ibex_pkg.sv" \
  "$IBEX_DIR/ibex_cheriot_pkg.sv" \
  "$IBEX_DIR/ibex_alu.sv" \
  "$IBEX_DIR/ibex_branch_predict.sv" \
  "$IBEX_DIR/ibex_compressed_decoder.sv" \
  "$IBEX_DIR/ibex_controller.sv" \
  "$IBEX_DIR/ibex_counter.sv" \
  "$IBEX_DIR/ibex_cs_registers.sv" \
  "$IBEX_DIR/ibex_csr.sv" \
  "$IBEX_DIR/ibex_decoder.sv" \
  "$IBEX_DIR/ibex_dummy_instr.sv" \
  "$IBEX_DIR/ibex_ex_block.sv" \
  "$IBEX_DIR/ibex_fetch_fifo.sv" \
  "$IBEX_DIR/ibex_if_stage.sv" \
  "$IBEX_DIR/ibex_id_stage.sv" \
  "$IBEX_DIR/ibex_load_store_unit.sv" \
  "$IBEX_DIR/ibex_multdiv_fast.sv" \
  "$IBEX_DIR/ibex_multdiv_slow.sv" \
  "$IBEX_DIR/ibex_pmp.sv" \
  "$IBEX_DIR/ibex_prefetch_buffer.sv" \
  "$IBEX_DIR/ibex_register_file_ff.sv" \
  "$IBEX_DIR/ibex_wb_stage.sv" \
  "$IBEX_DIR/ibex_cheriot_ex.sv" \
  "$IBEX_DIR/ibex_trvk.sv" \
  "$IBEX_DIR/ibex_core.sv" \
  "$IBEX_DIR/ibex_lockstep.sv" \
  "$IBEX_DIR/ibex_top.sv" \
  "$SCRIPT_DIR/../vcs/tb_opentitan.sv" \
  --top-module tb_opentitan

"$SCRIPT_DIR/build/Vtb_opentitan"
