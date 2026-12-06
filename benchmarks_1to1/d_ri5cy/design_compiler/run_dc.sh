#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Synthesizes BOTH (1) D-RI5CY (`riscv_core` with `DIFT=1`) and
#               (2) Baseline RI5CY (`riscv_core` with `DIFT` disabled) 1-to-1
#               in Synopsys Design Compiler targeting SAED 14 nm RVT (0.8 V, 25 C).
# The Test    : Runs `compile_ultra -no_autoungroup` at 50 MHz (20.0 ns period,
#               matching PULPino's ZedBoard FPGA evaluation) on both cores.
# What Results Indicate:
#               `area_hier.rpt` vs `baseline_area_hier.rpt` gives the exact
#               1-to-1 ASIC area/FF overhead of D-RI5CY's tag register file,
#               TPR/TCR CSRs, and parallel tag propagation/check logic (`< 1%`
#               overhead claim in the paper).
# Usage       : bash run_dc.sh
# ==============================================================================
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
