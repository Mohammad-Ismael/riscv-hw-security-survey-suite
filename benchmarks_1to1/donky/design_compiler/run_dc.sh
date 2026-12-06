#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Synthesizes `donky_top` (Ariane/CVA6 RV64IMAC + Donky `CSR_MPK`
#               + N-extension call gate) in Synopsys Design Compiler targeting
#               SAED 14 nm RVT (`saed14rvt_base_tt0p8v25c.db`, 0.8 V, 25 C).
# The Test    : Runs `compile_ultra -no_autoungroup` at 50 MHz (20.0 ns period,
#               matching Donky's KC705 FPGA evaluation) with L1 cache SRAMs
#               black-boxed (`sram_blackbox.sv`, matching FPGA BRAM exclusion).
# What Results Indicate:
#               `area_hier.rpt` reports pure core logic + FF area (kGE) and
#               Donky's `csr_regfile`/`mmu`/`ex_stage` overhead; `timing.rpt`
#               gives WNS at 50 MHz; `power.rpt` gives dynamic + leakage power.
# Usage       : bash run_dc.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export DONKY_REPO_DIR="$(cd "$SCRIPT_DIR/../../../repositories/Donky/cva6" && pwd)"
export DONKY_BASE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
export DONKY_OUT_DIR="$SCRIPT_DIR"

mkdir -p "$SCRIPT_DIR/work"
dc_shell -f "$SCRIPT_DIR/synth_donky.tcl" | tee "$SCRIPT_DIR/dc.log"

echo "=== SAED 14nm Area Summary ==="
head -n 45 "$SCRIPT_DIR/area_hier.rpt"
