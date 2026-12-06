#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Compiles and runs a cycle-accurate Verilator simulation of the
#               CHERIoT-Ibex core (`ibex_top` from `rtl/ibexc_top.sv` with
#               RV32E=1, CHERIoTEn=1, CheriPPLBC=1, CheriTBRE=1, DataWidth=33).
# The Test    : Executes a bare-metal RV32E/CHERIoT sequence in `tb_cheriot.cpp`
#               that (1) derives a valid capability via `auipc` and performs a
#               load (`lw`), then (2) attempts a store (`sw`) through an
#               untagged integer pointer (`lui x5, 0x20010`, tag=0).
# What Results Indicate:
#               - `data_reads >= 1`: capability-authorized load through PCC works.
#               - `data_writes == 0` & `written_val == 0`: hardware capability
#                 tag check blocked the forged-pointer store and trapped before
#                 memory was modified.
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
