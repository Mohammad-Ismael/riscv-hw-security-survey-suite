#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Compiles and simulates Protego's combinational PMP engine (`pmp`,
#               PLEN=56, PMP_LEN=54, NR_ENTRIES=16) in Verilator using `tb_pmp.cpp`.
# The Test    : Runs 6 unit tests covering OFF, TOR, and NAPOT address matching,
#               read/write permission checks, and 4 KiB minimum granularity.
# What Results Indicate:
#               `6/6 verification tests PASSED!` confirms Protego's PMP matcher
#               enforces RISC-V PMP rules in 0 combinational cycles.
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
