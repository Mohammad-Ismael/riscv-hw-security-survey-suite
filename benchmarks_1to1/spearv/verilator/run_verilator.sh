#!/usr/bin/env bash
# Directed CSR and Sv39 checks on SPEAR-V CVA6.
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

test "$(cd "$REPO_DIR" && git rev-parse HEAD)" = 19eaf312051db59453a0b30df04504cfab820ba3
(cd "$REPO_DIR" && git diff --quiet HEAD -- src include Flist.ariane)
verilator --version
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
