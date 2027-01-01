#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
verilator --version
sha256sum ../build/dut.v
verilator --binary -j 3 --timing -Wno-fatal --top-module tb --Mdir obj_extended ../build/dut.v ../tb_extended.sv > extended_compile.log 2>&1
./obj_extended/Vtb | tee extended.log
grep -q '^PASS 2496 extended checker vectors' extended.log
