#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Elaborates and performs technology-independent gate synthesis of
#               `cheriot_top` (`ibex_top` with RV32E=1, CHERIoTEn=1, CheriPPLBC=1,
#               CheriTBRE=1, DataWidth=33) in Yosys (`0.71+211`) via `read_slang`.
# The Test    : Synthesizes the full CHERIoT-Ibex core + capability ALU + load
#               filter + background revoker into generic Yosys gates (`$_*`).
# What Results Indicate:
#               Prints `=== cheriot_top ===` wire/port/cell counts (~40,140
#               cells, ~3,225 FFs) in `yosys_cheriot.log`, verifying full SV
#               synthesizability and cross-checking DC sequential/cell counts.
# Usage       : bash run_yosys.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/../../../repositories/cheriot-ibex" && pwd)"
bash "$SCRIPT_DIR/../check_revision.sh" "$REPO_DIR"
PRIM_WRAP="$(cd "$SCRIPT_DIR/.." && pwd)/prim_wrappers.sv"
TOP_SV="$(cd "$SCRIPT_DIR/../design_compiler" && pwd)/cheriot_top.sv"

export PATH="$HOME/local/oss-cad-suite/bin:$HOME/local/bin:$HOME/.local/bin:$PATH"
if ! command -v yosys >/dev/null 2>&1; then
  echo "[ERROR] yosys not found in PATH." >&2
  exit 1
fi

cd "$REPO_DIR"
sed -e "171a\\      else reg_rdy_vec[0] <= 1'b1;" -e "189a\\        else reg_rdy_vec[i] <= 1'b1;" rtl/cheri_regfile.sv > "$SCRIPT_DIR/cheri_regfile_yosys.sv"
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
  $SCRIPT_DIR/cheri_regfile_yosys.sv \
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
