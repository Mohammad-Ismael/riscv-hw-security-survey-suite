#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Compiles and simulates Cheshire SoC (`cheshire_top_base` with
#               PMP=0 vs. `cheshire_top_pmp` with PMP=8) in Synopsys VCS using
#               slang-elaborated Verilog + behavioral `tc_sram_bb` (since VCS
#               T-2022.06-SP2 hits XMRENRM on unpacked struct port parameters
#               in `cheshire_soc.sv:46`).
# The Test    : Instantiates both `dut_base` (PMP=0) and `dut_pmp` (PMP=8) in
#               `tb_cheshire_vcs.sv`, releases reset (`rst_ni=1`), and runs 200
#               post-reset clock cycles at 200 MHz (`5.0 ns`) in BootROM mode.
# What Results Indicate:
#               - `[VERDICT] PASS`: Both Baseline and PMP-enabled Cheshire SoCs
#                 reset cleanly, keep `dbg_active_o=0`, and drive X-free AXI LLC
#                 and UART signals across 200 cycles.
# Usage       : bash run_vcs.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BASE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

cd "$SCRIPT_DIR"
if [ ! -f "$BASE_DIR/yosys/cheshire_base_yosys.v" ] || [ ! -f "$BASE_DIR/yosys/cheshire_pmp_yosys.v" ]; then
    bash "$BASE_DIR/yosys/run_yosys.sh"
fi

# Strip duplicate blackbox tc_sram_bb header from Yosys Verilog so behavioral model binds cleanly
awk '/^module cheshire_top_base/{f=1} f{print}' "$BASE_DIR/yosys/cheshire_base_yosys.v" > cheshire_base_vcs.v
awk '/^module cheshire_top_pmp/{f=1} f{print}' "$BASE_DIR/yosys/cheshire_pmp_yosys.v"  > cheshire_pmp_vcs.v

vcs -full64 -sverilog -timescale=1ns/1ps -top tb_cheshire_vcs \
    "$SCRIPT_DIR/tc_sram_bb_behav.sv" \
    cheshire_base_vcs.v \
    cheshire_pmp_vcs.v \
    "$SCRIPT_DIR/tb_cheshire_vcs.sv" \
    -o simv_cheshire

./simv_cheshire | tee vcs_sim.log
