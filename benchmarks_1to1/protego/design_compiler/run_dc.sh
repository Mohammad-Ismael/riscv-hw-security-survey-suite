#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# Description : Synthesizes `protego_top` (pure `axi_io_pmp` wrapper with Table I
#               parameters) in Synopsys Design Compiler targeting SAED 14 nm RVT
#               (`saed14rvt_base_tt0p8v25c.db`, 0.8 V, 25 C) at 700 ps (1.4 GHz).
# Expected Out: Generates `area_hier.rpt`, `timing.rpt`, `power.rpt`,
#               `reference.rpt`, and `dc.log`; prints SAED 14 nm area summary
#               (~19,283.45 um^2 / 62.04 kGE, WNS -0.11 ns, 13.87 mW).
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
