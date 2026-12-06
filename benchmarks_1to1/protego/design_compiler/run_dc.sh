#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Synthesizes `protego_top` (pure `axi_io_pmp` wrapper with Table I
#               parameters) in Synopsys Design Compiler targeting SAED 14 nm RVT
#               (`saed14rvt_base_tt0p8v25c.db`, 0.8 V, 25 C) at 700 ps (1.4 GHz).
# The Test    : Runs `compile_ultra -no_autoungroup` with 30% I/O delay budget
#               (0.21 ns in/out) matching Protego Fig. 5's operating point.
# What Results Indicate:
#               `area_hier.rpt` gives total area (~19,283.45 um^2 = 62.04 kGE
#               using SAEDRVT14_ND2_1 = 0.3108 um^2) and per-block share;
#               `timing.rpt` gives WNS (-0.11 ns on combinational feed-through);
#               `power.rpt` gives total power (13.87 mW).
# Usage       : bash run_dc.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export PROTEGO_REPO_DIR="$(cd "$SCRIPT_DIR/../../../repositories/protego-axi-iopmp" && pwd)"
export PROTEGO_OUT_DIR="$SCRIPT_DIR"

mkdir -p "$SCRIPT_DIR/work"
dc_shell -f "$SCRIPT_DIR/synth_protego.tcl" | tee "$SCRIPT_DIR/dc.log"

echo "=== SAED 14nm Area Summary ==="
head -n 45 "$SCRIPT_DIR/area_hier.rpt"
