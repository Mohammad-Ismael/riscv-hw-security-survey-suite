#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# Separate logic mappings. Historical engine reports are provisional due to link errors.
# Usage       : bash run_dc.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export SERVAS_REPO_DIR="$(cd "$SCRIPT_DIR/../../../repositories/servas/hardware/cva6" && pwd)"
if ! (cd "$SERVAS_REPO_DIR" && test "$(git rev-parse HEAD^{tree})" = bef80dc75739a75c611b392d7348a59f82db5f62 && git diff --quiet HEAD -- src include fpga/src/memsec); then
  echo "Expected clean patched CVA6 sources at 02ee98d. See result.md." >&2
  exit 1
fi
export SERVAS_BASE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
# Keep all reruns separate from the evidence checked into the repository.
export SERVAS_OUT_DIR
SERVAS_OUT_DIR="$(mktemp -d "$SCRIPT_DIR/run.XXXXXXXX")"
echo "New reports: $SERVAS_OUT_DIR"
cd "$SERVAS_OUT_DIR"
mkdir work work_memsec
cp "$SCRIPT_DIR/servas_top.sv" "$SCRIPT_DIR/xilinx_TDP_RAM_blackbox.vhd" .
for block in servas memsec; do
  log="dc_$block.log"
  dc_shell -f "$SCRIPT_DIR/synth_$block.tcl" | tee "$log"
  if grep -Eq '^[[:space:]]*Error:' "$log"; then
    echo "Invalid $block run: review $SERVAS_OUT_DIR/$log before using any report." >&2
    exit 1
  fi
done
for report in {,memsec_}{area_hier,timing,power}.rpt; do
  test -s "$report" || { echo "Missing $report" >&2; exit 1; }
done
