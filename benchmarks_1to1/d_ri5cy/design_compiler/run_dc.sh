#!/usr/bin/env bash
# Compare cores at our 50 MHz target. Excludes SoC memory and tag RAM.
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export DRI5CY_REPO_DIR="$(cd "$SCRIPT_DIR/../../../repositories/d-ri5cy/pulpino/ips/ri5cy" && pwd)"
export DRI5CY_OUT_DIR="$SCRIPT_DIR"

rm -rf "$SCRIPT_DIR/work_dri5cy" "$SCRIPT_DIR/work_baseline"
mkdir -p "$SCRIPT_DIR/work_dri5cy" "$SCRIPT_DIR/work_baseline"

dc_shell -f "$SCRIPT_DIR/synth_dri5cy.tcl"   | tee "$SCRIPT_DIR/dc_dri5cy.log"
dc_shell -f "$SCRIPT_DIR/synth_baseline.tcl" | tee "$SCRIPT_DIR/dc_baseline.log"

echo "=== SAED 14nm Area Summary (D-RI5CY) ==="
head -n 45 "$SCRIPT_DIR/area_hier.rpt"
echo "=== SAED 14nm Area Summary (Baseline RI5CY) ==="
head -n 45 "$SCRIPT_DIR/baseline_area_hier.rpt"
