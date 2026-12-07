#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Compiles and simulates the SPEAR-V CVA6 (ariane) core with
#               Synopsys VCS T-2022.06-SP2.
# The Test    : Boots SPEAR-V CVA6 at 0x8000_0000 via an AXI4 slave memory,
#               configures MTAG128 CSRs (0x067, 0x068, 0x075), reads back
#               CSR_U_TAG_SIZE (0x066), and verifies AXI store results.
# What Results Indicate:
#               PASS confirms functional RV64 execution and SPEAR-V memory-tagging
#               CSR hardware behavior.
# Usage       : bash run_vcs.sh
# ==============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/../../../repositories/spearv/repo/cva6_https" && pwd)"
TB_FILE="$SCRIPT_DIR/../tb_spearv.sv"

mkdir -p "$SCRIPT_DIR/work"
cd "$SCRIPT_DIR/work"

export VCS_HOME=/usr/synopsys/vcs/T-2022.06-SP2
export PATH="${VCS_HOME}/bin:${PATH}"
export LM_LICENSE_FILE="${LM_LICENSE_FILE:-27020@localhost}"

grep -v -E 'openpiton/|fpga/src/' "${REPO_DIR}/Flist.ariane" \
  | sed -e 's|//.*||' -e '/^[[:space:]]*$/d' \
  | sed "s|+incdir+|+incdir+${REPO_DIR}/|g" \
  | sed "s|^\([^+]\)|${REPO_DIR}/\1|" > "$SCRIPT_DIR/work/flist_vcs.f"

vcs -full64 -sverilog -timescale=1ns/1ps \
  +define+WT_DCACHE \
  -f "$SCRIPT_DIR/work/flist_vcs.f" \
  "${REPO_DIR}/src/pmp/src/pmp_entry.sv" \
  "${REPO_DIR}/src/pmp/src/pmp.sv" \
  "${REPO_DIR}/src/axi_shim.sv" \
  "${REPO_DIR}/src/cache_subsystem/wt_axi_adapter.sv" \
  "${TB_FILE}" \
  -top tb_spearv \
  -o "$SCRIPT_DIR/work/simv" \
  -l "$SCRIPT_DIR/vcs_compile.log"

"$SCRIPT_DIR/work/simv" -l "$SCRIPT_DIR/vcs_sim.log"
