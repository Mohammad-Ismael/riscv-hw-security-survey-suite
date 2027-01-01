#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Elaborates FTR-SE `PUF_Top` vs. AXI4-Lite `PUF_wrapper` in
#               Yosys read_verilog and reports hierarchical cell statistics.
# The Test    : Reads `PUF_final/*.v`, elaborates `PUF_Top` and `PUF_wrapper`,
#               runs `hierarchy; proc; opt_expr; opt_clean; memory; opt_clean`,
#               and prints `stat -top`.
# What Results Indicate:
#               - Quantifies RTL cell/register count of `PUF_Top` (Controller +
#                 LFSR Scrambler + ECC Decoder) and AXI4-Lite `PUF_wrapper`.
# Usage       : bash run_yosys.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/../../../repositories/ftr_se/repo" && pwd)"
PUF_DIR="$REPO_DIR/PUF_final"
YOSYS="${YOSYS:-$HOME/local/oss-cad-suite/bin/yosys}"

cd "$SCRIPT_DIR"
SRCS="$PUF_DIR/Demux.v $PUF_DIR/Mux_N.v $PUF_DIR/LFSR.v $PUF_DIR/DECODER_256.v $PUF_DIR/Decoder_ECC.v $PUF_DIR/PUF_Controller.v $PUF_DIR/PUF_Datapath.v $PUF_DIR/Top.v $PUF_DIR/PUF_wrapper.v"

"$YOSYS" -p "
read_verilog $SRCS
hierarchy -check -top PUF_Top
proc; opt_expr; opt_clean; memory; opt_clean
stat -top PUF_Top
" | tee yosys_puf_top.log

"$YOSYS" -p "
read_verilog $SRCS
hierarchy -check -top PUF_wrapper
proc; opt_expr; opt_clean; memory; opt_clean
stat -top PUF_wrapper
" | tee yosys_puf_wrapper.log
