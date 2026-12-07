#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Compiles and simulates CellIFT-instrumented Ibex (`ibex_cellift.v`)
#               in Verilator (`--binary --timing`) using `tb_cellift.sv`.
# The Test    : (1) Executes an untainted store (`0x5A` -> `0x00010000`) and
#               verifies `data_wdata_o_t0 == 0` (zero overtainting).
#               (2) Loads a tainted word (`0x1234`, `data_rdata_i_t0 = 0xFF`),
#               adds 1 via ALU, and stores to `0x00010008`, verifying
#               `data_wdata_o == 0x1235` and `data_wdata_o_t0 != 0`.
# What Results Indicate:
#               - Clean Store `t0 == 0` & Tainted Store `t0 != 0`: Confirms
#                 CellIFT macrocell shadow logic accurately tracks bit-level
#                 information flow across LSU, Register File, and ALU.
# Usage       : bash run_verilator.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CELLIFT_V="$SCRIPT_DIR/../yosys/build/ibex_cellift.v"

export PATH="$HOME/local/oss-cad-suite/bin:$PATH"
mkdir -p "$SCRIPT_DIR/build"

verilator --binary -j 4 --no-assert --timing \
  -Wno-fatal -Wno-TIMESCALEMOD -Wno-WIDTHEXPAND -Wno-WIDTHTRUNC -Wno-UNOPTFLAT \
  -Wno-UNSIGNED -Wno-CMPCONST -Wno-CASEINCOMPLETE -Wno-PINMISSING -Wno-VARHIDDEN \
  -Wno-DECLFILENAME -Wno-ENUMVALUE -Wno-GENUNNAMED -Wno-ASCRANGE \
  --Mdir "$SCRIPT_DIR/build" -o Vtb_cellift \
  "$CELLIFT_V" \
  "$SCRIPT_DIR/../vcs/tb_cellift.sv" \
  --top-module tb_cellift

"$SCRIPT_DIR/build/Vtb_cellift"
