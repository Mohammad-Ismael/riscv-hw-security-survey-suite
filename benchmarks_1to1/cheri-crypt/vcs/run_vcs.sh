#!/usr/bin/env bash
set -euo pipefail
export PATH="$HOME/local/oss-cad-suite/bin:/usr/synopsys/syn/O-2018.06-SP5-3/bin:/usr/synopsys/vcs/T-2022.06-SP2/bin:$PATH"
cd "$(dirname "$0")"
out=$PWD
cd ../build/protected
vcs -full64 -sverilog -top tb -Mdir="$out/csrc" -o "$out/simv" full.v ../../tb.sv > "$out/compile.log" 2>&1
for m in 0 1; do
  "$out/simv" +MODE=$m
done | tee "$out/sim.log"
test "$(grep -c '^PASS$' "$out/sim.log")" = 2 && ! grep -q '^Fatal:' "$out/sim.log"
