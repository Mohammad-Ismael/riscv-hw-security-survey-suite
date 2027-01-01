#!/usr/bin/env bash
# SoC reset-window observations only. See ../pmp for access decisions.
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/../../../repositories/cheshire/repo" && pwd)"
VERILATOR="${VERILATOR:-$HOME/local/oss-cad-suite/bin/verilator}"

cd "$SCRIPT_DIR"
sed -E "s|/home/[^[:space:]]*repositories/cheshire/repo|$REPO_DIR|g" "$REPO_DIR/flist_rtl.f" > flist_verilator.f

"$VERILATOR" --binary --timing -j 4 -CFLAGS "-O0" --top-module tb_cheshire \
    -Wno-fatal -Wno-TIMESCALEMOD -Wno-WIDTHEXPAND -Wno-WIDTHTRUNC \
    -Wno-CASEINCOMPLETE -Wno-UNOPTFLAT -Wno-BLKANDNBLK -Wno-LATCH \
    -Wno-UNSIGNED -Wno-CMPCONST -Wno-ASCRANGE -Wno-SELRANGE \
    -Wno-PINMISSING -Wno-IMPLICITSTATIC -Wno-INITIALDLY \
    -f flist_verilator.f \
    "$SCRIPT_DIR/../tb_cheshire.sv" \
    --Mdir obj_cheshire -o sim_cheshire

./obj_cheshire/sim_cheshire | tee verilator_sim.log
