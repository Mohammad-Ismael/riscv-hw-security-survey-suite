#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Compiles and simulates FTR-SE `PUF_Top` and AXI4-Lite
#               `PUF_wrapper` in Verilator (`--binary --timing`).
# The Test    : Exercises `PUF_Top` in both Enroll/Scrambler mode (`Op_Type=00`)
#               and ECC-Decoded Reconstruction mode (`Op_Type=01`), plus idle
#               AXI4-Lite bus check on `PUF_wrapper`.
# What Results Indicate:
#               - `[VERDICT] PASS`: Both modes assert `PUF_Done=1` with X-free
#                 256-bit `data_out`.
# Usage       : bash run_verilator.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/../../../repositories/ftr_se/repo" && pwd)"
PUF_DIR="$REPO_DIR/PUF_final"
VERILATOR="${VERILATOR:-$HOME/local/oss-cad-suite/bin/verilator}"

cd "$SCRIPT_DIR"
"$VERILATOR" --binary --timing -j 4 --top-module tb_ftr_se_puf \
    -Wno-fatal -Wno-TIMESCALEMOD -Wno-WIDTHEXPAND -Wno-WIDTHTRUNC \
    -Wno-CASEINCOMPLETE -Wno-UNOPTFLAT -Wno-BLKSEQ -Wno-LATCH \
    -Wno-UNSIGNED -Wno-CMPCONST -Wno-ASCRANGE -Wno-SELRANGE \
    -Wno-PINMISSING -Wno-IMPLICIT -Wno-DECLFILENAME \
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
    --Mdir obj_ftr_se -o sim_ftr_se

./obj_ftr_se/sim_ftr_se | tee verilator_sim.log
