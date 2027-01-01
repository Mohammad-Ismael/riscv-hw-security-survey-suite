#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Elaborates and synthesizes both SPEAR-V CVA6 (ariane) and
#               pinned baseline CVA6 with Yosys 0.71+211 + slang.
# The Test    : Reads SystemVerilog RTL with SyncSpRamBeNx64 black-boxed (fair
#               SRAM macro boundary) and collects cell/FF statistics.
# What Results Indicate:
#               Reports exact open-source Yosys logic cell and flip-flop counts
#               for SPEAR-V vs. Baseline CVA6.
# Usage       : bash run_yosys.sh
# ==============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SPEARV_REPO="$(cd "$SCRIPT_DIR/../../../repositories/spearv/repo/cva6_https" && pwd)"
BASE_REPO="$(cd "$SCRIPT_DIR/../../../repositories/spearv/repo/cva6_baseline" && pwd)"

mkdir -p "$SCRIPT_DIR/work"
cd "$SCRIPT_DIR/work"

export PATH="${HOME}/local/oss-cad-suite/bin:${PATH}"

cat > "$SCRIPT_DIR/work/bb_sram.v" <<'EOF'
(* blackbox *)
module SyncSpRamBeNx64 #(
  parameter ADDR_WIDTH = 10,
  parameter DATA_DEPTH = 1024,
  parameter OUT_REGS   = 0,
  parameter SIM_INIT   = 1
) (
  input  wire                  Clk_CI,
  input  wire                  Rst_RBI,
  input  wire                  CSel_SI,
  input  wire                  WrEn_SI,
  input  wire [7:0]            BEn_SI,
  input  wire [63:0]           WrData_DI,
  input  wire [ADDR_WIDTH-1:0] Addr_DI,
  output reg  [63:0]           RdData_DO
);
endmodule
EOF

run_one() {
  local NAME="$1"
  local REPO="$2"
  local LOG="$SCRIPT_DIR/yosys_${NAME}.log"

  local FILES
  FILES=$(grep -v -E 'openpiton/|fpga/src/|dromajo|SyncSpRamBeNx64|instr_tracer\.sv' "${REPO}/Flist.ariane" \
    | sed -e 's|//.*||' -e '/^[[:space:]]*$/d' \
    | grep -v '^+incdir+' \
    | sed "s|^|${REPO}/|" | tr '\n' ' ')

  yosys -m slang -l "${LOG}" -p "
    read_slang --top ariane --relax-enum-conversions --ignore-assertions -DWT_DCACHE -I${REPO}/src/common_cells/include -I${REPO}/src/util $SCRIPT_DIR/work/bb_sram.v ${FILES} ${REPO}/src/pmp/src/pmp_entry.sv ${REPO}/src/pmp/src/pmp.sv ${REPO}/src/axi_shim.sv ${REPO}/src/cache_subsystem/wt_axi_adapter.sv;
    hierarchy -check -top ariane;
    proc;
    opt_expr;
    opt_clean;
    memory;
    opt_clean;
    stat -top ariane;
  "
  echo "=== YOSYS STAT (${NAME}) ==="
  grep -A 30 "=== ariane ===" "${LOG}" | tail -n 30
}

run_one "spearv" "${SPEARV_REPO}"
run_one "baseline" "${BASE_REPO}"
