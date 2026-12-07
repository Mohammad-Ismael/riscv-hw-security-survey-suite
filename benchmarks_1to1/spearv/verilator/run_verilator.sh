#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Compiles and simulates the SPEAR-V CVA6 (ariane) core with
#               Verilator 5.055 (--binary --timing).
# The Test    : Boots SPEAR-V CVA6 at 0x8000_0000 via an AXI4 slave memory,
#               configures MTAG128 CSRs (0x067, 0x068, 0x075), reads back
#               CSR_U_TAG_SIZE (0x066), and verifies AXI store results.
# What Results Indicate:
#               PASS confirms open-source SystemVerilog compilation and identical
#               SPEAR-V CSR functional behavior.
# Usage       : bash run_verilator.sh
# ==============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/../../../repositories/spearv/repo/cva6_https" && pwd)"
TB_FILE="$SCRIPT_DIR/../tb_spearv.sv"

mkdir -p "$SCRIPT_DIR/work"
cd "$SCRIPT_DIR/work"

export PATH="${HOME}/local/oss-cad-suite/bin:${PATH}"

grep -v -E 'openpiton/|fpga/src/' "${REPO_DIR}/Flist.ariane" \
  | sed -e 's|//.*||' -e '/^[[:space:]]*$/d' \
  | sed "s|+incdir+|+incdir+${REPO_DIR}/|g" \
  | sed "s|^\([^+]\)|${REPO_DIR}/\1|" > "$SCRIPT_DIR/work/flist_verilator.f"

verilator --binary --timing -j 4 \
  -Wno-fatal -Wno-DECLFILENAME -Wno-PINMISSING -Wno-WIDTH -Wno-UNOPTFLAT \
  -Wno-CASEINCOMPLETE -Wno-UNSIGNED -Wno-CMPCONST -Wno-SELRANGE \
  -DWT_DCACHE \
  --top-module tb_spearv \
  -f "$SCRIPT_DIR/work/flist_verilator.f" \
  "${REPO_DIR}/src/pmp/src/pmp_entry.sv" \
  "${REPO_DIR}/src/pmp/src/pmp.sv" \
  "${REPO_DIR}/src/axi_shim.sv" \
  "${REPO_DIR}/src/cache_subsystem/wt_axi_adapter.sv" \
  "${TB_FILE}" \
  --Mdir "$SCRIPT_DIR/work/obj_dir" \
  -o sim_verilator

"$SCRIPT_DIR/work/obj_dir/sim_verilator" | tee "$SCRIPT_DIR/verilator_sim.log"
