#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export PROTEGO_REPO_DIR="$(cd "$SCRIPT_DIR/../../../repositories/protego-axi-iopmp" && pwd)"
export PROTEGO_OUT_DIR="$SCRIPT_DIR"

mkdir -p "$SCRIPT_DIR/work"
dc_shell -f "$SCRIPT_DIR/synth_protego.tcl" | tee "$SCRIPT_DIR/dc.log"

echo "=== SAED 14nm Area Summary ==="
head -n 45 "$SCRIPT_DIR/area_hier.rpt"
