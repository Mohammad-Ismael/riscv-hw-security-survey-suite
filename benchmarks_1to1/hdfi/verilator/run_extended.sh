#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
ulimit -c 0
echo '194f07dff0c2f85555e3a77c4c7f4224af855c1ce7d14060fd9eb975eb7c80b3  ../build/dut.v' | sha256sum -c -
sed "s/64'h5a/payload/g" ../build/ports.svh > extended_ports.svh
test "$(grep -c '(payload)' extended_ports.svh)" = 2
verilator --version
verilator --binary -j 3 --timing -Wno-fatal --top-module tb --Mdir obj_extended ../build/dut.v ../tb_extended.sv > extended_compile.log 2>&1
./obj_extended/Vtb | tee extended.log
