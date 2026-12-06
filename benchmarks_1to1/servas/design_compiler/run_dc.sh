#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Synthesizes both (1) `servas_top` (CVA6 RV64IMAC + RVAS ISA
#               CSRs + extended 134-bit tweak cache) and (2) `memsec_tectree_ascon`
#               (VHDL ASCON-128 TEC-Tree Memory Encryption Engine) in Synopsys
#               Design Compiler targeting SAED 14 nm RVT (0.8 V, 25 C).
# The Test    : Runs `compile_ultra -no_autoungroup` at 50 MHz (20.0 ns period,
#               matching Servas!'s KC705 FPGA evaluation) with L1 cache SRAMs
#               black-boxed (`sram_blackbox.sv`, matching FPGA BRAM exclusion).
# What Results Indicate:
#               `area_hier.rpt` and `memsec_area_hier.rpt` report the separate
#               ASIC area (um^2, kGE) of the CVA6+RVAS core vs. the ASCON-128
#               MEE (`61.84%` vs `38.16%` of overhead in the paper); `timing.rpt`
#               and `power.rpt` report WNS and power at 50 MHz.
# Usage       : bash run_dc.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export SERVAS_REPO_DIR="$(cd "$SCRIPT_DIR/../../../repositories/servas/hardware/cva6" && pwd)"
export SERVAS_BASE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
export SERVAS_OUT_DIR="$SCRIPT_DIR"

rm -rf "$SCRIPT_DIR/work" "$SCRIPT_DIR/work_memsec"
mkdir -p "$SCRIPT_DIR/work" "$SCRIPT_DIR/work_memsec"
dc_shell -f "$SCRIPT_DIR/synth_servas.tcl" | tee "$SCRIPT_DIR/dc_servas.log"
dc_shell -f "$SCRIPT_DIR/synth_memsec.tcl" | tee "$SCRIPT_DIR/dc_memsec.log"

echo "=== SAED 14nm Area Summary (servas_top: CVA6 + RVAS) ==="
head -n 45 "$SCRIPT_DIR/area_hier.rpt"
echo "=== SAED 14nm Area Summary (memsec_tectree_ascon: ASCON-128 MEE) ==="
head -n 45 "$SCRIPT_DIR/memsec_area_hier.rpt"
