#!/usr/bin/env bash
# Model-level reset and idle checks only.
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
JARVIS_NETLIST="$SCRIPT_DIR/../../../repositories/JARVIS/hardware_flow/hdl_src/netlist/jarvisTop_synth.v"
XIL_CELLS="$HOME/local/oss-cad-suite/share/yosys/xilinx/cells_sim.v"

export PATH="$HOME/local/oss-cad-suite/bin:$PATH"
mkdir -p "$SCRIPT_DIR/build"
echo "f2d15fabc63892aa869ef1ddd6f9b6173b37bb7ef509acf4220ba04fa2f69969  $JARVIS_NETLIST" | sha256sum -c -
verilator --version
sed '/`ifndef GLBL/,$d' "$JARVIS_NETLIST" | sed 's/BUFGCTRL /BUFGCTRL_JARVIS /g' > "$SCRIPT_DIR/build/jarvisTop_sim_noglbl.v"

verilator --binary -j 4 --no-assert --timing \
  -Wno-fatal -Wno-TIMESCALEMOD -Wno-WIDTHEXPAND -Wno-WIDTHTRUNC -Wno-UNOPTFLAT \
  -Wno-UNSIGNED -Wno-CMPCONST -Wno-CASEINCOMPLETE -Wno-PINMISSING -Wno-VARHIDDEN \
  -Wno-DECLFILENAME -Wno-ENUMVALUE -Wno-GENUNNAMED -Wno-ASCRANGE -Wno-INITIALDLY \
  -Wno-SPECIFYIGN -Wno-MULTIDRIVEN \
  --Mdir "$SCRIPT_DIR/build" -o Vtb_jarvis \
  "$XIL_CELLS" \
  "$SCRIPT_DIR/../vcs/xil_extra_prims.sv" \
  "$SCRIPT_DIR/build/jarvisTop_sim_noglbl.v" \
  "$SCRIPT_DIR/../tb_jarvis.sv" \
  --top-module tb_jarvis

"$SCRIPT_DIR/build/Vtb_jarvis"
