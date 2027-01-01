#!/usr/bin/env bash
# Run after generating Ibex RTL. Scope and archived results are in ../result.md.
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CELLIFT_V="$SCRIPT_DIR/../yosys/build/ibex_cellift.v"

cd "$SCRIPT_DIR"
vcs -full64 -sverilog -timescale=1ns/1ps -top tb_cellift \
  "$CELLIFT_V" \
  "$SCRIPT_DIR/../tb_cellift.sv" \
  -o "$SCRIPT_DIR/simv" -l "$SCRIPT_DIR/vcs_compile.log"

"$SCRIPT_DIR/simv" | tee "$SCRIPT_DIR/vcs_sim.log"
