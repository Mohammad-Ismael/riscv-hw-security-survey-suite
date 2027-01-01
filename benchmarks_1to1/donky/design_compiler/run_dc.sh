#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Synthesizes `donky_top` (Ariane/CVA6 RV64IMAC + Donky `CSR_MPK`
#               + N-extension call gate) in Synopsys Design Compiler targeting
#               SAED 14 nm RVT (`saed14rvt_base_tt0p8v25c.db`, 0.8 V, 25 C).
# SRAM instances use stubs. Counts describe the modified core only.
# No matched baseline or FPGA resource delta is inferred here.
# Usage       : bash run_dc.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export DONKY_REPO_DIR="$(cd "$SCRIPT_DIR/../../../repositories/Donky/cva6" && pwd)"
if ! (cd "$DONKY_REPO_DIR" && test "$(git rev-parse HEAD)" = fa398218e7bb6cf95cbc7fc4d38680822a4550da && git diff --quiet HEAD -- src include); then
  echo "Expected clean Donky CVA6 sources at fa398218. See result.md." >&2
  exit 1
fi
export DONKY_BASE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
export DONKY_OUT_DIR="$SCRIPT_DIR"

mkdir -p "$SCRIPT_DIR/work"
dc_shell -f "$SCRIPT_DIR/synth_donky.tcl" | tee "$SCRIPT_DIR/dc.log"

echo "=== SAED 14nm Area Summary ==="
head -n 45 "$SCRIPT_DIR/area_hier.rpt"
