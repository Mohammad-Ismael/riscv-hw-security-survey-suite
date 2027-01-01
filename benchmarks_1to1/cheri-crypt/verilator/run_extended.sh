#!/usr/bin/env bash
set -euo pipefail
ulimit -c 0
cd "$(dirname "$0")"
out=$PWD
cd ../build/protected
verilator --version
sha256sum full.v
verilator --binary --timing -j 3 -Wno-fatal --top-module tb --Mdir "$out/obj_extended" full.v ../../tb_extended.sv > "$out/extended_compile.log" 2>&1
for v in 0 1 2; do
  for s in 0 1; do
    for m in 0 1; do
      "$out/obj_extended/Vtb" +MODE=$m +VARIANT=$v +STALL=$s
    done
  done
done | tee "$out/extended.log"
