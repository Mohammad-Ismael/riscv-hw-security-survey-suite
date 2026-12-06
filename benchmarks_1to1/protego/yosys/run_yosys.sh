#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# Description : Attempts open-source SystemVerilog elaboration and synthesis of
#               Protego's `pmp` module (`PLEN=56, PMP_LEN=54, NR_ENTRIES=16`)
#               using Yosys `read_verilog -sv`.
# Expected Out: On Yosys 0.52 without `sv2v`/`yosys-slang`, exits at
#               `cf_math_pkg.sv:24: ERROR: syntax error, unexpected TOK_AUTOMATIC`
#               (documented in `yosys_protego.log`). With a full-SV frontend,
#               prints `=== pmp ===` cell statistics.
# Usage       : bash run_yosys.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/../../../repositories/protego-axi-iopmp" && pwd)"

cd "$REPO_DIR"
if ! command -v yosys >/dev/null 2>&1; then
  echo "[ERROR] yosys not found in PATH. Run this script in WSL where Yosys is installed." >&2
  exit 1
fi

set +e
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
RC=$?
set -e

if [ $RC -ne 0 ]; then
  echo "[Yosys FAILED (exit $RC)] Last lines of $SCRIPT_DIR/yosys_protego.log:"
  tail -n 20 "$SCRIPT_DIR/yosys_protego.log"
  exit $RC
fi

grep -E "=== pmp ===|Number of wires:|Number of cells:" "$SCRIPT_DIR/yosys_protego.log" | tail -n 10
