#!/usr/bin/env bash
set -euo pipefail
export PATH="$HOME/local/oss-cad-suite/bin:/usr/synopsys/syn/O-2018.06-SP5-3/bin:/usr/synopsys/vcs/T-2022.06-SP2/bin:$PATH"
cd "$(dirname "$0")"
out=$PWD
cd ../build/protected
for source in full dc; do
  vcs -full64 -sverilog -top tb +vcs+initreg+random -Mdir="$out/csrc_$source" -o "$out/sim_$source" "$source.v" ../../tb.sv > "$out/compile_$source.log" 2>&1
  for seed in 0 1 42 123; do
    for m in 0 1; do
      log="$out/${source}_${seed}_$m.log"
      if "$out/sim_$source" +vcs+initreg+$seed +MODE=$m > "$log" 2>&1; then rc=0; else rc=$?; fi
      echo "$source init=$seed mode=$m status=$rc"
      grep -E 'timeout|marker=|^PASS|Fatal:' "$log" || exit 1
    done
  done
done | tee "$out/initialization.log"
