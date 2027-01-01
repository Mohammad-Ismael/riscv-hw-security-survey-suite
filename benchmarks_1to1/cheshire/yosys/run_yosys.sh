#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Elaborates Cheshire SoC (`cheshire_top_base` with PMP=0 vs.
#               `cheshire_top_pmp` with PMP=8) in Yosys + slang with `tc_sram`
#               black-boxed and reports hierarchical cell counts.
# The Test    : Reads the full `flist_rtl.f` (substituting `tc_sram_blackbox.sv`
#               for `tc_sram.sv`), elaborates both `cheshire_top_base` and
#               `cheshire_top_pmp`, runs `proc; opt_expr; opt_clean; memory;
#               opt_clean`, and prints `stat -top`.
# What Results Indicate:
#               - Quantifies RTL cell/register overhead of adding 8 CVA6 PMP
#                 entries to the full Cheshire SoC prior to ASIC mapping.
# Usage       : bash run_yosys.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/../../../repositories/cheshire/repo" && pwd)"
YOSYS="${YOSYS:-$HOME/local/oss-cad-suite/bin/yosys}"

cd "$SCRIPT_DIR"
# Preserve each parameterized SRAM connection instead of resizing every
# instance to the first black-box declaration. Legacy mode is for audit only.
width_flag=-keep_portwidths
if [[ ${CHESHIRE_LEGACY_WIDTHS:-0} == 1 ]]; then width_flag=; fi
sed -E "s|/home/[^[:space:]]*repositories/cheshire/repo|$REPO_DIR|g" "$REPO_DIR/flist_rtl.f" | \
    grep -v "^+define+TARGET_VERILATOR$" | \
    grep -v "/tech_cells_generic.*/src/rtl/tc_sram\.sv$" > flist_yosys.f

SLANG_ARGS="-DSYNTHESIS"
while IFS= read -r line; do
    [[ -z "$line" ]] && continue
    if [[ "$line" == +define+* ]]; then
        SLANG_ARGS+=" -D${line#+define+}"
    elif [[ "$line" == +incdir+* ]]; then
        SLANG_ARGS+=" -I${line#+incdir+}"
    else
        SLANG_ARGS+=" $line"
    fi
done < flist_yosys.f

"$YOSYS" -m slang -p "
read_slang --allow-use-before-declare --ignore-assertions --top cheshire_top_base $SLANG_ARGS $SCRIPT_DIR/../tc_sram_blackbox.sv $SCRIPT_DIR/../cheshire_top_base.sv
hierarchy -check $width_flag -top cheshire_top_base
proc; opt_expr; opt_clean; memory; opt_clean
stat -top cheshire_top_base
write_verilog -noattr $SCRIPT_DIR/cheshire_base_yosys.v
" | tee yosys_base.log

"$YOSYS" -m slang -p "
read_slang --allow-use-before-declare --ignore-assertions --top cheshire_top_pmp $SLANG_ARGS $SCRIPT_DIR/../tc_sram_blackbox.sv $SCRIPT_DIR/../cheshire_top_pmp.sv
hierarchy -check $width_flag -top cheshire_top_pmp
proc; opt_expr; opt_clean; memory; opt_clean
stat -top cheshire_top_pmp
write_verilog -noattr $SCRIPT_DIR/cheshire_pmp_yosys.v
" | tee yosys_pmp.log
