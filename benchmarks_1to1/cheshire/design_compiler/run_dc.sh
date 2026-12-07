#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Synthesizes Cheshire SoC (`cheshire_top_base` with PMP=0 vs.
#               `cheshire_top_pmp` with PMP=8) in Synopsys Design Compiler on
#               SAED 14nm RVT (`saed14rvt_base_tt0p8v25c.db`) at 200 MHz (5.0 ns)
#               with `tc_sram` black-boxed (`tc_sram_bb_*`).
# The Test    : Uses `slang`-elaborated Verilog from `../yosys/`, lowers `\$bwmux`
#               to synthesizable `cheshire_bwmux`, uniquifies parameterized
#               `tc_sram_bb` stubs via `prep_dc_verilog.py` (0 `LINK-3`/`LINK-25`/
#               `LINK-5` errors), and runs `dc_shell -64 -f synth_base.tcl` and
#               `synth_pmp.tcl` (`compile -map_effort medium`).
# What Results Indicate:
#               - Quantifies SAED 14nm kGE, flip-flop, WNS, and dynamic/leakage
#                 power overhead of enabling 8-entry PMP inside Cheshire SoC.
# Usage       : bash run_dc.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BASE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

cd "$SCRIPT_DIR"
export CHESHIRE_BASE_DIR="$BASE_DIR"
export CHESHIRE_OUT_DIR="$SCRIPT_DIR"

if [ ! -f "$BASE_DIR/yosys/cheshire_base_yosys.v" ] || [ ! -f "$BASE_DIR/yosys/cheshire_pmp_yosys.v" ]; then
    bash "$BASE_DIR/yosys/run_yosys.sh"
fi

python3 "$SCRIPT_DIR/prep_dc_verilog.py" "$BASE_DIR/yosys/cheshire_base_yosys.v" "$SCRIPT_DIR/cheshire_base_dc.v"
python3 "$SCRIPT_DIR/prep_dc_verilog.py" "$BASE_DIR/yosys/cheshire_pmp_yosys.v"  "$SCRIPT_DIR/cheshire_pmp_dc.v"

dc_shell -64 -f synth_base.tcl | tee dc_base.log
dc_shell -64 -f synth_pmp.tcl  | tee dc_pmp.log
