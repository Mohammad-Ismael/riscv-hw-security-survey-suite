#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Synthesizes FTR-SE `PUF_Top` vs. AXI4-Lite `PUF_wrapper` in
#               Synopsys Design Compiler on SAED 14nm RVT
#               (`saed14rvt_base_tt0p8v25c.db`) at 100 MHz (10.0 ns).
# The Test    : Runs `dc_shell -f synth_puf_top.tcl` and `synth_puf_wrapper.tcl`
#               with `-no_autoungroup` and writes area, timing, power, and
#               reference reports.
# What Results Indicate:
#               - Quantifies SAED 14nm kGE, flip-flop, WNS, and power of
#                 FTR-SE's `PUF_Top` and AXI4-Lite `PUF_wrapper`.
# Usage       : bash run_dc.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/../../../repositories/ftr_se/repo" && pwd)"

cd "$SCRIPT_DIR"
export FTRSE_PUF_DIR="$REPO_DIR/PUF_final"
export FTRSE_OUT_DIR="$SCRIPT_DIR"

dc_shell -64 -f synth_puf_top.tcl     | tee dc_puf_top.log
dc_shell -64 -f synth_puf_wrapper.tcl | tee dc_puf_wrapper.log
