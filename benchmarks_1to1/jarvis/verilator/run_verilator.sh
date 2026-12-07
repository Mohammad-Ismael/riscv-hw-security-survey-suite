#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Compiles and simulates JARVIS (`jarvisTop_synth.v` with Xilinx
#               `cells_sim.v` + `xil_extra_prims.sv`) in Verilator (`--binary
#               --timing`) using `tb_jarvis.sv` at 50 MHz.
# The Test    : Drives `CLK_PIN` at 50 MHz, releases active-low `NRST_PIN`,
#               holds `sysUartRx=1`, and checks post-reset `sysUartTx` and
#               `TRIGGER_PIN_0` states.
# What Results Indicate:
#               - `sysUartTx === 1'b1` & `TRIGGER_PIN_0 === 1'b0`: Confirms the
#                 synthesized JARVIS SoC + Dual-MMCM DFS + TRNG fabric initializes
#                 cleanly in Verilator.
# Usage       : bash run_verilator.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
JARVIS_NETLIST="$SCRIPT_DIR/../../../repositories/JARVIS/hardware_flow/hdl_src/netlist/jarvisTop_synth.v"
XIL_CELLS="$HOME/local/oss-cad-suite/share/yosys/xilinx/cells_sim.v"

export PATH="$HOME/local/oss-cad-suite/bin:$PATH"
mkdir -p "$SCRIPT_DIR/build"
sed '/`ifndef GLBL/,$d' "$JARVIS_NETLIST" | sed 's/BUFGCTRL /BUFGCTRL_JARVIS /g' > /tmp/jarvisTop_sim_noglbl.v

verilator --binary -j 4 --no-assert --timing \
  -Wno-fatal -Wno-TIMESCALEMOD -Wno-WIDTHEXPAND -Wno-WIDTHTRUNC -Wno-UNOPTFLAT \
  -Wno-UNSIGNED -Wno-CMPCONST -Wno-CASEINCOMPLETE -Wno-PINMISSING -Wno-VARHIDDEN \
  -Wno-DECLFILENAME -Wno-ENUMVALUE -Wno-GENUNNAMED -Wno-ASCRANGE -Wno-INITIALDLY \
  -Wno-SPECIFYIGN -Wno-MULTIDRIVEN \
  --Mdir "$SCRIPT_DIR/build" -o Vtb_jarvis \
  "$XIL_CELLS" \
  "$SCRIPT_DIR/../vcs/xil_extra_prims.sv" \
  /tmp/jarvisTop_sim_noglbl.v \
  "$SCRIPT_DIR/../vcs/tb_jarvis.sv" \
  --top-module tb_jarvis

"$SCRIPT_DIR/build/Vtb_jarvis"
