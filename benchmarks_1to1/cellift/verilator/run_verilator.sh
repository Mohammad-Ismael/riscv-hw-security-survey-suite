#!/usr/bin/env bash
# Generate ibex_cellift.v with ../yosys/run_yosys.sh first.
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CELLIFT_V="$SCRIPT_DIR/../yosys/build/ibex_cellift.v"

export PATH="$HOME/local/oss-cad-suite/bin:$PATH"
mkdir -p "$SCRIPT_DIR/build"

verilator --version
sha256sum "$CELLIFT_V"
verilator --binary -j 4 --no-assert --timing \
  -Wno-fatal -Wno-TIMESCALEMOD -Wno-WIDTHEXPAND -Wno-WIDTHTRUNC -Wno-UNOPTFLAT \
  -Wno-UNSIGNED -Wno-CMPCONST -Wno-CASEINCOMPLETE -Wno-PINMISSING -Wno-VARHIDDEN \
  -Wno-DECLFILENAME -Wno-ENUMVALUE -Wno-GENUNNAMED -Wno-ASCRANGE \
  --Mdir "$SCRIPT_DIR/build" -o Vtb_cellift \
  "$CELLIFT_V" \
  "$SCRIPT_DIR/../tb_cellift.sv" \
  --top-module tb_cellift

"$SCRIPT_DIR/build/Vtb_cellift"
