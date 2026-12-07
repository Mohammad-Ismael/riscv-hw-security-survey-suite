#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Compiles and simulates Cheshire SoC (`cheshire_soc`) in
#               Verilator (`--binary --timing`) comparing Baseline (`DefaultCfg`,
#               PMP=0) vs. PMP-enabled (`Cva6NrPMPEntries=8`) configurations.
# The Test    : Instantiates both `dut_base` (PMP=0) and `dut_pmp` (PMP=8) in
#               `tb_cheshire.sv`, releases reset (`rst_ni=1`), and runs 200
#               post-reset clock cycles at 200 MHz (`5.0 ns`) in BootROM mode.
# What Results Indicate:
#               - `[VERDICT] PASS`: Both Baseline and PMP-enabled Cheshire SoCs
#                 reset cleanly, keep `dbg_active_o=0`, and drive X-free AXI LLC
#                 and UART signals across 200 cycles.
# Usage       : bash run_verilator.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/../../../repositories/cheshire/repo" && pwd)"
VERILATOR="${VERILATOR:-$HOME/local/oss-cad-suite/bin/verilator}"

cd "$SCRIPT_DIR"
sed -E "s|/home/[^[:space:]]*repositories/cheshire/repo|$REPO_DIR|g" "$REPO_DIR/flist_rtl.f" > flist_verilator.f

"$VERILATOR" --binary --timing -j 4 --top-module tb_cheshire \
    -Wno-fatal -Wno-TIMESCALEMOD -Wno-WIDTHEXPAND -Wno-WIDTHTRUNC \
    -Wno-CASEINCOMPLETE -Wno-UNOPTFLAT -Wno-BLKANDNBLK -Wno-LATCH \
    -Wno-UNSIGNED -Wno-CMPCONST -Wno-ASCRANGE -Wno-SELRANGE \
    -Wno-PINMISSING -Wno-IMPLICITSTATIC -Wno-INITIALDLY \
    -f flist_verilator.f \
    "$SCRIPT_DIR/../tb_cheshire.sv" \
    --Mdir obj_cheshire -o sim_cheshire

./obj_cheshire/sim_cheshire | tee verilator_sim.log
