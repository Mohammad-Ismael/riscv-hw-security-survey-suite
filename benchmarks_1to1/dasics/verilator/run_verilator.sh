#!/usr/bin/env bash
set -euo pipefail
export PATH="$HOME/local/oss-cad-suite/bin:/usr/synopsys/syn/O-2018.06-SP5-3/bin:/usr/synopsys/vcs/T-2022.06-SP2/bin:$PATH"
cd "$(dirname "$0")"
verilator --binary -j 3 --timing -Wno-fatal --top-module tb ../build/dut.v ../tb.sv >compile.log 2>&1
./obj_dir/Vtb | tee sim.log
grep -q "^PASS 1100" sim.log
