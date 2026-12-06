#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/../../../repositories/protego-axi-iopmp" && pwd)"

cd "$REPO_DIR"
yosys -p "
read_verilog -sv -Isrc/common_cells/include -Isrc/axi/include -Isrc/register_interface/include \
  src/pmp/include/riscv.sv \
  src/common_cells/src/cf_math_pkg.sv \
  src/common_cells/src/lzc.sv \
  src/pmp/pmp_entry.sv \
  src/pmp/pmp.sv;
chparam -set PLEN 56 -set PMP_LEN 54 -set NR_ENTRIES 16 pmp;
synth -top pmp;
stat
" > "$SCRIPT_DIR/yosys_protego.log" 2>&1

grep -E "=== pmp ===|Number of wires:|Number of cells:" "$SCRIPT_DIR/yosys_protego.log" | tail -n 10
