#!/usr/bin/env bash
set -euo pipefail
export PATH="$HOME/local/oss-cad-suite/bin:/usr/synopsys/syn/O-2018.06-SP5-3/bin:/usr/synopsys/vcs/T-2022.06-SP2/bin:$PATH"
cd "$(dirname "$0")"
yosys -p "read_verilog -sv -DSYNTHESIS ../build/dut.v; hierarchy -check -top DFILdOptBuf; synth -top DFILdOptBuf; stat" > yosys.log
