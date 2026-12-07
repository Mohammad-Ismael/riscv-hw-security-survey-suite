#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Synthesizes Caliptra baseline `sha256_core` vs. AHB-Lite RoT
#               subsystem `sha256_ctrl` in Synopsys Design Compiler on SAED
#               14nm RVT (`saed14rvt_base_tt0p8v25c.db`) at 200 MHz (5.0 ns).
# The Test    : Uses `slang`-elaborated Verilog from `../yosys/` (avoiding
#               Presto O-2018.06 `$clog2` limitations in `caliptra_prim_util_pkg`),
#               runs `dc_shell -f synth_core.tcl` and `synth_ctrl.tcl` with
#               `-no_autoungroup`, and writes area, timing, power, and reference
#               reports.
# What Results Indicate:
#               - Quantifies SAED 14nm kGE, flip-flop, WNS, and power overhead
#                 of Caliptra's RoT wrapper (`sha256_ctrl`) over `sha256_core`.
# Usage       : bash run_dc.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BASE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

cd "$SCRIPT_DIR"
export CALIPTRA_BASE_DIR="$BASE_DIR"
export CALIPTRA_OUT_DIR="$SCRIPT_DIR"

if [ ! -f "$BASE_DIR/yosys/sha256_core_yosys.v" ] || [ ! -f "$BASE_DIR/yosys/sha256_ctrl_yosys.v" ]; then
    bash "$BASE_DIR/yosys/run_yosys.sh"
fi

dc_shell -64 -f synth_core.tcl | tee dc_core.log
dc_shell -64 -f synth_ctrl.tcl | tee dc_ctrl.log
