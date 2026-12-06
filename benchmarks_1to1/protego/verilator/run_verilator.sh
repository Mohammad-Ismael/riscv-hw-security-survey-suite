#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# Description : Compiles and runs the Protego PMP module (`pmp`) using Verilator
#               with the C++ testbench (`repositories/tb_pmp.cpp`) to verify
#               NAPOT/TOR/OFF matching, privilege checks, and 4 KiB granularity.
# Expected Out: Builds `build/Vpmp` and prints `6/6 verification tests PASSED!`.
# Usage       : bash run_verilator.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/../../../repositories/protego-axi-iopmp" && pwd)"
TB_CPP="$(cd "$SCRIPT_DIR/../../../repositories" && pwd)/tb_pmp.cpp"

cd "$REPO_DIR"
mkdir -p "$SCRIPT_DIR/build"

verilator --cc --exe --build -j 4 \
    -Wno-fatal -Wno-TIMESCALEMOD -Wno-WIDTHEXPAND -Wno-LATCH -Wno-UNOPTFLAT -Wno-WIDTH \
    --Mdir "$SCRIPT_DIR/build" -o Vpmp \
    "$TB_CPP" \
    src/pmp/include/riscv.sv \
    src/common_cells/src/cf_math_pkg.sv \
    src/common_cells/src/lzc.sv \
    src/pmp/pmp_entry.sv \
    src/pmp/pmp.sv \
    --top-module pmp

"$SCRIPT_DIR/build/Vpmp"
