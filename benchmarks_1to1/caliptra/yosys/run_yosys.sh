#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Elaborates Caliptra baseline `sha256_core` vs. AHB-Lite RoT
#               subsystem `sha256_ctrl` in Yosys + slang and reports cell stats.
# The Test    : Parses `sha256_ctrl.vf` via `read_slang` for both `sha256_core`
#               and `sha256_ctrl`, runs `hierarchy; proc; opt_expr; opt_clean;
#               memory; opt_clean`, and prints `stat -top`.
# What Results Indicate:
#               - Quantifies RTL cell/register overhead of Caliptra's AHB-Lite
#                 register bank, zeroization wrapper, and interrupt logic over
#                 the bare `sha256_core`.
# Usage       : bash run_yosys.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/../../../repositories/caliptra/repo" && pwd)"
YOSYS="${YOSYS:-$HOME/local/oss-cad-suite/bin/yosys}"

cd "$SCRIPT_DIR"
sed "s|\${CALIPTRA_ROOT}|$REPO_DIR|g; s|\${CALIPTRA_PRIM_ROOT}|$REPO_DIR/src/caliptra_prim_generic|g; s|\${CALIPTRA_PRIM_MODULE_PREFIX}|caliptra_prim_generic|g" "$REPO_DIR/src/sha256/config/sha256_ctrl.vf" > flist_yosys.f

SLANG_ARGS="-DSYNTHESIS"
while IFS= read -r line; do
    [[ -z "$line" ]] && continue
    if [[ "$line" == +incdir+* ]]; then
        SLANG_ARGS+=" -I${line#+incdir+}"
    elif [[ "$line" == +define+* ]]; then
        SLANG_ARGS+=" -D${line#+define+}"
    else
        SLANG_ARGS+=" $line"
    fi
done < flist_yosys.f

"$YOSYS" -m slang -p "
read_slang --ignore-assertions --top sha256_core $SLANG_ARGS
hierarchy -check -top sha256_core
proc; opt_expr; opt_clean; memory; opt_clean
stat -top sha256_core
write_verilog -noattr $SCRIPT_DIR/sha256_core_yosys.v
" | tee yosys_core.log

"$YOSYS" -m slang -p "
read_slang --ignore-assertions --top sha256_ctrl $SLANG_ARGS
hierarchy -check -top sha256_ctrl
proc; opt_expr; opt_clean; memory; opt_clean
stat -top sha256_ctrl
write_verilog -noattr $SCRIPT_DIR/sha256_ctrl_yosys.v
" | tee yosys_ctrl.log
