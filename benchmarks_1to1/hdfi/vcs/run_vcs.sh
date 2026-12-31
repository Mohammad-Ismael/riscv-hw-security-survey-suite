#!/usr/bin/env bash
set -euo pipefail
export PATH="$HOME/local/oss-cad-suite/bin:/usr/synopsys/syn/O-2018.06-SP5-3/bin:/usr/synopsys/vcs/T-2022.06-SP2/bin:$PATH"
cd "$(dirname "$0")"
vcs -full64 -sverilog -timescale=1ns/1ps -top tb -l compile.log ../build/dut.v ../tb.sv
./simv | tee sim.log
grep -q '^DETECTION PASS 4/4' sim.log
! grep -Eq '^Fatal:|ENFORCEMENT FAIL' sim.log
