#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# Five directed groups. T3 uses paired controls. T5 checks fetch activity only.
# A pass applies only to this simulator and testbench revision.
# Usage       : bash run_verilator.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/../../../repositories/cheriot-ibex" && pwd)"
bash "$SCRIPT_DIR/../check_revision.sh" "$REPO_DIR"
PRIM_WRAP="$(cd "$SCRIPT_DIR/.." && pwd)/prim_wrappers.sv"
export PATH="$HOME/local/oss-cad-suite/bin:$PATH"

cd "$SCRIPT_DIR"
mkdir -p "$SCRIPT_DIR/build"

verilator --binary --timing -j 4 -DSYNTHESIS \
  -Wno-fatal -Wno-TIMESCALEMOD -Wno-WIDTHEXPAND -Wno-WIDTHTRUNC -Wno-LATCH \
  -Wno-UNOPTFLAT -Wno-UNSIGNED -Wno-CMPCONST -Wno-CASEINCOMPLETE -Wno-PINMISSING \
  -Wno-ALWCOMBORDER -Wno-INITIALDLY \
  -I"$REPO_DIR/rtl" \
  -I"$REPO_DIR/vendor/lowrisc_ip/ip/prim/rtl" \
  -I"$REPO_DIR/vendor/lowrisc_ip/dv/sv/dv_utils" \
  --Mdir "$SCRIPT_DIR/build" -o Vcheriot \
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
  "$SCRIPT_DIR/../tb_cheriot.sv" \
  --top-module tb_cheriot

"$SCRIPT_DIR/build/Vcheriot" | tee "$SCRIPT_DIR/verilator_sim.log"
