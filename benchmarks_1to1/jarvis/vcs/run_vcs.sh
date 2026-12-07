#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Compiles and simulates JARVIS (`jarvisTop_synth.v` with Xilinx
#               `cells_sim.v` + `xil_extra_prims.sv`) in Synopsys VCS using
#               `tb_jarvis.sv` at 50 MHz (`WORKING_FREQ = 50`).
# The Test    : Drives `CLK_PIN` at 50 MHz, releases active-low `NRST_PIN`,
#               holds `sysUartRx=1`, and checks post-reset `sysUartTx` and
#               `TRIGGER_PIN_0` states.
# What Results Indicate:
#               - `sysUartTx === 1'b1` & `TRIGGER_PIN_0 === 1'b0`: Confirms the
#                 synthesized JARVIS SoC + Dual-MMCM DFS + TRNG fabric initializes
#                 without X-propagation.
#               Output is saved to `vcs_sim.log`.
# Usage       : bash run_vcs.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
JARVIS_NETLIST="$SCRIPT_DIR/../../../repositories/JARVIS/hardware_flow/hdl_src/netlist/jarvisTop_synth.v"
XIL_CELLS="$HOME/local/oss-cad-suite/share/yosys/xilinx/cells_sim.v"

cd "$SCRIPT_DIR"
sed '/`ifndef GLBL/,$d' "$JARVIS_NETLIST" | sed 's/BUFGCTRL /BUFGCTRL_JARVIS /g' | sed '/module nlfiroTRNG_impl/,/endmodule/s/\bLUT1\b/LUT1_RO/g; /module nlfiroTRNG_impl/,/endmodule/s/\bLUT2\b/LUT2_RO/g; /module nlfiroTRNG_impl/,/endmodule/s/\bLUT3\b/LUT3_RO/g' > /tmp/jarvisTop_sim_noglbl.v

vcs -full64 -sverilog +vcs+loopdetect -timescale=1ns/1ps -top tb_jarvis +define+NO_PLACEMENT \
  "$XIL_CELLS" \
  "$SCRIPT_DIR/xil_extra_prims.sv" \
  /tmp/jarvisTop_sim_noglbl.v \
  "$SCRIPT_DIR/../tb_jarvis.sv" \
  -o "$SCRIPT_DIR/simv" -l "$SCRIPT_DIR/vcs_compile.log"

"$SCRIPT_DIR/simv" | tee "$SCRIPT_DIR/vcs_sim.log"
