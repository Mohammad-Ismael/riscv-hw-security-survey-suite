#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Elaborates and synthesizes full `protego_top` (`axi_io_pmp` with
#               Table I parameters: 64-bit AXI4, ID=4, USER=1, MaxTxns=4,
#               NR_ENTRIES=16) in Yosys (`0.71+211`) via `read_slang`.
# The Test    : Synthesizes the complete AXI4 IO-PMP (register file, read/write
#               PMP engines, AXI demux, error slave) into generic cells (`$_*`).
# What Results Indicate:
#               Prints `=== protego_top ===` wire/cell statistics (~36,006 cells,
#               ~1,198 FFs) in `yosys_protego.log`, confirming open-source SV
#               synthesizability and cross-checking DC sequential counts.
# Usage       : bash run_yosys.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/../../../repositories/protego-axi-iopmp" && pwd)"
TOP_SV="$(cd "$SCRIPT_DIR/../design_compiler" && pwd)/protego_top.sv"

export PATH="$HOME/local/oss-cad-suite/bin:$HOME/local/bin:$HOME/.local/bin:$PATH"
if ! command -v yosys >/dev/null 2>&1; then
  echo "[ERROR] yosys not found in PATH." >&2
  exit 1
fi

cd "$REPO_DIR"
set +e
yosys -m slang -p "
read_slang -DSYNTHESIS \
  -Isrc/common_cells/include \
  -Isrc/axi/include \
  -Isrc/register_interface/include \
  --top protego_top \
  src/pmp/include/riscv.sv \
  src/common_cells/src/cf_math_pkg.sv \
  src/axi/src/axi_pkg.sv \
  src/register/io_pmp_reg_pkg.sv \
  src/common_cells/src/lzc.sv \
  src/common_cells/src/spill_register_flushable.sv \
  src/common_cells/src/spill_register.sv \
  src/common_cells/src/deprecated/fifo_v2.sv \
  src/common_cells/src/fifo_v3.sv \
  src/common_cells/src/stream_register.sv \
  src/common_cells/src/stream_arbiter_flushable.sv \
  src/common_cells/src/stream_arbiter.sv \
  src/common_cells/src/delta_counter.sv \
  src/common_cells/src/counter.sv \
  src/common_cells/src/id_queue.sv \
  src/common_cells/src/rr_arb_tree.sv \
  src/common_cells/src/onehot_to_bin.sv \
  src/register_interface/vendor/lowrisc_opentitan/src/prim_subreg.sv \
  src/register_interface/vendor/lowrisc_opentitan/src/prim_subreg_arb.sv \
  src/register_interface/vendor/lowrisc_opentitan/src/prim_subreg_ext.sv \
  src/register_interface/vendor/lowrisc_opentitan/src/prim_subreg_shadow.sv \
  src/pmp/pmp_entry.sv \
  src/pmp/pmp.sv \
  src/axi/src/axi_err_slv.sv \
  src/axi/src/axi_demux.sv \
  src/axi/src/axi_atop_filter.sv \
  src/axi/src/axi_burst_splitter.sv \
  src/register/io_pmp_reg_top.sv \
  src/axi_io_pmp.sv \
  $TOP_SV;
synth -top protego_top;
stat
" > "$SCRIPT_DIR/yosys_protego.log" 2>&1
RC=$?
set -e

if [ $RC -ne 0 ]; then
  echo "[Yosys FAILED (exit $RC)] Last lines of $SCRIPT_DIR/yosys_protego.log:"
  tail -n 25 "$SCRIPT_DIR/yosys_protego.log"
  exit $RC
fi

grep -A 25 "=== protego_top ===" "$SCRIPT_DIR/yosys_protego.log" | tail -n 26
