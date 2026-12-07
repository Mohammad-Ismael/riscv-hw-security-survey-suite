#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Instruments OpenTitan/lowRISC Ibex (`ibex_top`, Small config:
#               `SecureIbex=0, MemECC=0, PMPEnable=0`) using CellIFT's Yosys pass
#               (`repositories/cellift/yosys`) and compares technology-independent
#               cell counts against the uninstrumented `ibex_top` baseline.
# The Test    : (1) Elaborates `ibex_top` via `yosys -m slang` into `ibex_plain.v`.
#               (2) Runs `cellift-yosys` (`proc; flatten; pmuxtree; opt;
#                   cellift -imprecise-shl-sshl -exclude-signals clk_i,rst_ni,test_en_i,scan_rst_ni;
#                   opt_clean`) to emit `ibex_cellift.v` with `*_t0` taint shadow
#                   ports and macrocell taint logic, then runs `synth -top ibex_top`
#                   + `stat` on both `ibex_plain.v` and `ibex_cellift.v`.
# What Results Indicate:
#               - Quantifies exact macrocell & flip-flop expansion of CellIFT
#                 pre-silicon IFT instrumentation over uninstrumented Ibex.
#               - Produces `build/ibex_plain.v` and `build/ibex_cellift.v` for
#                 VCS, Verilator, and Design Compiler 1-to-1 evaluation.
# Usage       : bash run_yosys.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../../.." && pwd)"
OT_DIR="$REPO_ROOT/repositories/opentitan"
IBEX_DIR="$OT_DIR/hw/vendor/lowrisc_ibex/rtl"
PRIM_DIR="$OT_DIR/hw/ip/prim/rtl"
PRIM_GEN="$OT_DIR/hw/ip/prim_generic/rtl"
DV_UTILS="$OT_DIR/hw/dv/sv/dv_utils"
CELLIFT_YOSYS="$REPO_ROOT/repositories/cellift/yosys"

export PATH="$HOME/local/oss-cad-suite/bin:$PATH"
mkdir -p "$SCRIPT_DIR/build"
cd "$SCRIPT_DIR"

sed 's/logic unused_scramble_inputs = /logic unused_scramble_inputs; assign unused_scramble_inputs = /' \
  "$IBEX_DIR/ibex_top.sv" > "$SCRIPT_DIR/build/ibex_top_prep.sv"

# 1. Elaborate baseline Ibex to Verilog-2001
yosys -m slang -q -p "
read_slang --ignore-assertions -D SYNTHESIS -D VERILATOR \
  -G SecureIbex=0 -G MemECC=0 -G PMPEnable=0 \
  -I$PRIM_DIR -I$IBEX_DIR -I$DV_UTILS \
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
  $SCRIPT_DIR/build/ibex_top_prep.sv
hierarchy -top ibex_top
proc
opt_clean
write_verilog -noattr $SCRIPT_DIR/build/ibex_plain.v
"

# 2. Instrument with CellIFT-Yosys (use -s script.ys to avoid -p comma parsing)
cat > "$SCRIPT_DIR/build/cellift.ys" <<EOF
read_verilog $SCRIPT_DIR/build/ibex_plain.v
hierarchy -top ibex_top
proc
opt
flatten
opt
memory
opt
pmuxtree
opt
cellift -imprecise-shl-sshl -exclude-signals clk_i,rst_ni,test_en_i,scan_rst_ni
opt_clean
write_verilog -noattr $SCRIPT_DIR/build/ibex_cellift.v
EOF

LD_LIBRARY_PATH="/home/mismail/toolchains/gcc-13/lib64:${LD_LIBRARY_PATH:-}" \
"$CELLIFT_YOSYS" -s "$SCRIPT_DIR/build/cellift.ys" | tee "$SCRIPT_DIR/cellift_instr.log"

# 3. Synthesize & compare cell counts in Yosys
echo "=== Baseline Ibex Yosys Stats ===" | tee "$SCRIPT_DIR/yosys.log"
yosys -p "read_verilog $SCRIPT_DIR/build/ibex_plain.v; synth -top ibex_top; stat" | tee -a "$SCRIPT_DIR/yosys.log"
echo "=== CellIFT-Instrumented Ibex Yosys Stats ===" | tee -a "$SCRIPT_DIR/yosys.log"
yosys -p "read_verilog $SCRIPT_DIR/build/ibex_cellift.v; synth -top ibex_top; stat" | tee -a "$SCRIPT_DIR/yosys.log"
