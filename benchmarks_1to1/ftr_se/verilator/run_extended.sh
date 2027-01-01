#!/usr/bin/env bash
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
    "$SCRIPT_DIR/../tb_extended.sv" \
    --Mdir obj_extended -o sim_ftr_se

./obj_extended/sim_ftr_se | tee extended.log
