#!/usr/bin/env bash
# See ../result.md for modeling limitations and historical results.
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
