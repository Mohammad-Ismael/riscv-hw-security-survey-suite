#!/usr/bin/env bash
set -euo pipefail
export PATH="$HOME/local/oss-cad-suite/bin:/usr/synopsys/syn/O-2018.06-SP5-3/bin:/usr/synopsys/vcs/T-2022.06-SP2/bin:$PATH"
cd "$(dirname "$0")"
out=$PWD
cd ../build/protected
verilator --binary --timing -j 3 -Wno-fatal --top-module tb --Mdir "$out/obj_dir" full.v ../../tb.sv > "$out/compile.log" 2>&1
for m in 0 1; do
  "$out/obj_dir/Vtb" +MODE=$m
done | tee "$out/sim.log"
