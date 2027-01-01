#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Synthesizes `cheriot_top` (RV32E=1, CHERIoTEn=1, CheriPPLBC=1,
#               CheriTBRE=1, DataWidth=33) in Synopsys Design Compiler targeting
#               SAED 14 nm RVT (`saed14rvt_base_tt0p8v25c.db`, 0.8 V, 25 C).
# The Test    : Runs `compile_ultra -no_autoungroup` at 300 MHz (3.33 ns period,
#               matching Paper Table 2) and extracts hierarchical PPA reports.
# What Results Indicate:
#               `area_hier.rpt` gives total cell area (~14,145.48 um^2 = 45.51 kGE
#               using SAEDRVT14_ND2_1 = 0.3108 um^2) and per-module breakdown;
#               `timing.rpt` gives WNS (-2.43 ns in `cheri_tbre`); `power.rpt`
#               gives estimated dynamic + leakage power (4.98 mW).
# Usage       : bash run_dc.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export CHERIOT_REPO_DIR="$(cd "$SCRIPT_DIR/../../../repositories/cheriot-ibex" && pwd)"
bash "$SCRIPT_DIR/../check_revision.sh" "$CHERIOT_REPO_DIR"
export CHERIOT_BASE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
export CHERIOT_OUT_DIR="$SCRIPT_DIR"

mkdir -p "$SCRIPT_DIR/work"
dc_shell -f "$SCRIPT_DIR/synth_cheriot.tcl" | tee "$SCRIPT_DIR/dc.log"

echo "=== SAED 14nm Area Summary ==="
head -n 45 "$SCRIPT_DIR/area_hier.rpt"
