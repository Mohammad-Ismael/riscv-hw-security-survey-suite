#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Compiles and simulates Caliptra's SHA-256 RoT subsystem
#               (`sha256_ctrl`) and baseline `sha256_core` in Synopsys VCS.
# The Test    : Runs NIST FIPS 180-4 `"abc"` SHA-256 hash and hardware ZEROIZE
#               scrub on both `sha256_core` (direct) and `sha256_ctrl` (AHB-Lite).
# What Results Indicate:
#               - `[VERDICT] PASS`: Digest matches `ba7816bf...f20015ad` and
#                 `ZEROIZE` clears all digest registers to zero.
# Usage       : bash run_vcs.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/../../../repositories/caliptra/repo" && pwd)"

cd "$SCRIPT_DIR"
export CALIPTRA_ROOT="$REPO_DIR"
sed "s|\${CALIPTRA_ROOT}|$REPO_DIR|g; s|\${CALIPTRA_PRIM_ROOT}|$REPO_DIR/src/caliptra_prim_generic|g; s|\${CALIPTRA_PRIM_MODULE_PREFIX}|caliptra_prim_generic|g" "$REPO_DIR/src/sha256/config/sha256_ctrl.vf" > flist_vcs.f

vcs -full64 -sverilog +define+SYNTHESIS -timescale=1ns/1ps -top tb_caliptra_sha256 \
    -f flist_vcs.f \
    "$SCRIPT_DIR/../tb_caliptra_sha256.sv" \
    -o simv_caliptra

./simv_caliptra | tee vcs_sim.log
