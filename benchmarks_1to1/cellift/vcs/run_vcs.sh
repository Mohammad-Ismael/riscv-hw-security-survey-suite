#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Compiles and simulates CellIFT-instrumented Ibex (`ibex_cellift.v`)
#               in Synopsys VCS using `tb_cellift.sv`.
# The Test    : (1) Executes an untainted store (`0x5A` -> `0x00010000`) and
#               verifies `data_wdata_o_t0 == 0` (zero overtainting).
#               (2) Loads a tainted word (`0x1234`, `data_rdata_i_t0 = 0xFF`),
#               adds 1 via ALU, and stores to `0x00010008`, verifying
#               `data_wdata_o == 0x1235` and `data_wdata_o_t0 != 0`.
# What Results Indicate:
#               - Clean Store `t0 == 0` & Tainted Store `t0 != 0`: Confirms
#                 CellIFT macrocell shadow logic accurately tracks bit-level
#                 information flow across LSU, Register File, and ALU.
#               Output is saved to `vcs_sim.log`.
# Usage       : bash run_vcs.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CELLIFT_V="$SCRIPT_DIR/../yosys/build/ibex_cellift.v"

cd "$SCRIPT_DIR"
vcs -full64 -sverilog -timescale=1ns/1ps -top tb_cellift \
  "$CELLIFT_V" \
  "$SCRIPT_DIR/../tb_cellift.sv" \
  -o "$SCRIPT_DIR/simv" -l "$SCRIPT_DIR/vcs_compile.log"

"$SCRIPT_DIR/simv" | tee "$SCRIPT_DIR/vcs_sim.log"
