#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Compiles and simulates FTR-SE `PUF_Top` and AXI4-Lite
#               `PUF_wrapper` in Synopsys VCS.
# The Test    : Exercises `PUF_Top` in both Enroll/Scrambler mode (`Op_Type=00`)
#               and ECC-Decoded Reconstruction mode (`Op_Type=01`), plus idle
#               AXI4-Lite bus check on `PUF_wrapper`.
# What Results Indicate:
#               - `[VERDICT] PASS`: Both modes assert `PUF_Done=1` with X-free
#                 256-bit `data_out`.
# Usage       : bash run_vcs.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/../../../repositories/ftr_se/repo" && pwd)"
PUF_DIR="$REPO_DIR/PUF_final"

cd "$SCRIPT_DIR"
vcs -full64 -sverilog -timescale=1ns/1ps -top tb_ftr_se_puf \
    "$PUF_DIR/Demux.v" \
    "$PUF_DIR/Mux_N.v" \
    "$PUF_DIR/LFSR.v" \
    "$PUF_DIR/DECODER_256.v" \
    "$PUF_DIR/Decoder_ECC.v" \
    "$PUF_DIR/PUF_Controller.v" \
    "$PUF_DIR/PUF_Datapath.v" \
    "$PUF_DIR/Top.v" \
    "$PUF_DIR/PUF_wrapper.v" \
    "$SCRIPT_DIR/../tb_ftr_se_puf.sv" \
    -o simv_ftr_se

./simv_ftr_se | tee vcs_sim.log
