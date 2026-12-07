#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Synthesizes SPEAR-V CVA6 (`ariane`) and Baseline CVA6 (`master`)
#               natively from SystemVerilog in Synopsys Design Compiler
#               O-2018.06-SP5-3 targeting SAED 14 nm RVT (0.8 V, 25 C).
# The Test    : Runs `compile_ultra -no_autoungroup` at 50 MHz (20.0 ns period,
#               matching SPEAR-V's Genesys 2 FPGA evaluation) with L1 cache
#               SRAMs black-boxed (`sram_blackbox.sv`).
# What Results Indicate:
#               `area_hier_*.rpt` reports pure core logic + FF area (kGE) and
#               SPEAR-V's `csr_regfile`/`mmu`/`ptw` overhead; `timing_*.rpt`
#               gives WNS at 50 MHz; `power_*.rpt` gives dynamic + leakage power.
# Usage       : bash run_dc.sh
# ==============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export SPEARV_REPO_DIR="$(cd "$SCRIPT_DIR/../../../repositories/spearv/repo/cva6_https" && pwd)"
export BASE_REPO_DIR="$(cd "$SCRIPT_DIR/../../../repositories/spearv/repo/cva6_baseline" && pwd)"
export SPEARV_BASE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
export SPEARV_OUT_DIR="$SCRIPT_DIR"

export DC_HOME=/usr/synopsys/syn/O-2018.06-SP5-3
export PATH="${DC_HOME}/bin:${PATH}"
export LM_LICENSE_FILE="${LM_LICENSE_FILE:-27020@localhost}"

mkdir -p "$SCRIPT_DIR/work_spearv" "$SCRIPT_DIR/work_baseline"
dc_shell -f "$SCRIPT_DIR/synth_spearv.tcl"   | tee "$SCRIPT_DIR/dc_spearv.log"
dc_shell -f "$SCRIPT_DIR/synth_baseline.tcl" | tee "$SCRIPT_DIR/dc_baseline.log"

echo "=== SAED 14nm Area Summary (SPEAR-V) ==="
head -n 45 "$SCRIPT_DIR/area_hier_spearv.rpt"
echo "=== SAED 14nm Area Summary (Baseline) ==="
head -n 45 "$SCRIPT_DIR/area_hier_baseline.rpt"
