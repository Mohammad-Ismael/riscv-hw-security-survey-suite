#!/usr/bin/env bash
# SoC reset-window observations only. See ../pmp for access decisions.
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BASE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

cd "$SCRIPT_DIR"
if [ ! -f "$BASE_DIR/yosys/cheshire_base_yosys.v" ] || [ ! -f "$BASE_DIR/yosys/cheshire_pmp_yosys.v" ]; then
    bash "$BASE_DIR/yosys/run_yosys.sh"
fi

# Strip duplicate blackbox tc_sram_bb header from Yosys Verilog so behavioral model binds cleanly
awk '/^module cheshire_top_base/{f=1} f{print}' "$BASE_DIR/yosys/cheshire_base_yosys.v" > cheshire_base_vcs.v
awk '/^module cheshire_top_pmp/{f=1} f{print}' "$BASE_DIR/yosys/cheshire_pmp_yosys.v"  > cheshire_pmp_vcs.v

vcs -full64 -sverilog -timescale=1ns/1ps -top tb_cheshire_vcs \
    "$SCRIPT_DIR/tc_sram_bb_behav.sv" \
    cheshire_base_vcs.v \
    cheshire_pmp_vcs.v \
    "$SCRIPT_DIR/tb_cheshire_vcs.sv" \
    -o simv_cheshire

./simv_cheshire | tee vcs_sim.log
