#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Compiles and simulates Caliptra's SHA-256 RoT subsystem
#               (`sha256_ctrl`) and baseline `sha256_core` in Verilator.
# The Test    : Runs NIST FIPS 180-4 `"abc"` SHA-256 hash and hardware ZEROIZE
#               scrub on both `sha256_core` (direct) and `sha256_ctrl` (AHB-Lite).
# What Results Indicate:
#               - `[VERDICT] PASS`: Digest matches `ba7816bf...f20015ad` and
#                 `ZEROIZE` clears all digest registers to zero.
# Usage       : bash run_verilator.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/../../../repositories/caliptra/repo" && pwd)"
VERILATOR="${VERILATOR:-$HOME/local/oss-cad-suite/bin/verilator}"

cd "$SCRIPT_DIR"
sed "s|\${CALIPTRA_ROOT}|$REPO_DIR|g; s|\${CALIPTRA_PRIM_ROOT}|$REPO_DIR/src/caliptra_prim_generic|g; s|\${CALIPTRA_PRIM_MODULE_PREFIX}|caliptra_prim_generic|g" "$REPO_DIR/src/sha256/config/sha256_ctrl.vf" > flist_verilator.f

"$VERILATOR" --binary --timing -j 4 --top-module tb_caliptra_sha256 \
    +define+SYNTHESIS \
    -Wno-fatal -Wno-TIMESCALEMOD -Wno-WIDTHEXPAND -Wno-WIDTHTRUNC \
    -Wno-CASEINCOMPLETE -Wno-UNOPTFLAT -Wno-UNSIGNED -Wno-CMPCONST \
    -Wno-PINMISSING -Wno-IMPLICIT -Wno-DECLFILENAME \
    -f flist_verilator.f \
    "$SCRIPT_DIR/../tb_caliptra_sha256.sv" \
    --Mdir obj_caliptra -o sim_caliptra

./obj_caliptra/sim_caliptra | tee verilator_sim.log
