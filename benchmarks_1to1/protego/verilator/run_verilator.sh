#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Compiles and simulates the full `axi_io_pmp` design in Verilator
#               (`--binary --timing`) using the identical `../tb_protego.sv`
#               testbench used in VCS under Table I parameters.
# The Test    : Executes 1-to-1 parity tests matching `tests/test_axi_io_pmp.py`
#               (granularity, NAPOT bounds/crossing, 16-slot priority, RW sizes
#               & bursts) plus Paper Listing 1 DMA Allow/Block scenarios.
# What Results Indicate:
#               - `[VERDICT] PASS` confirms bit-exact simulator parity between
#                 Verilator and Synopsys VCS on full `axi_io_pmp`.
# Usage       : bash run_verilator.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/../../../repositories/protego-axi-iopmp" && pwd)"
export PATH="$HOME/local/oss-cad-suite/bin:$PATH"

cd "$SCRIPT_DIR"
mkdir -p "$SCRIPT_DIR/build"

verilator --binary --timing -j 4 -DSYNTHESIS \
    -Wno-fatal -Wno-TIMESCALEMOD -Wno-WIDTHEXPAND -Wno-WIDTHTRUNC -Wno-LATCH \
    -Wno-UNOPTFLAT -Wno-WIDTH -Wno-CASEINCOMPLETE -Wno-UNSIGNED -Wno-CMPCONST \
    -Wno-SELRANGE -Wno-INITIALDLY \
    -I"$REPO_DIR/src/common_cells/include" \
    -I"$REPO_DIR/src/axi/include" \
    -I"$REPO_DIR/src/register_interface/include" \
    --Mdir "$SCRIPT_DIR/build" -o Vprotego \
    "$REPO_DIR/src/pmp/include/riscv.sv" \
    "$REPO_DIR/src/common_cells/src/cf_math_pkg.sv" \
    "$REPO_DIR/src/axi/src/axi_pkg.sv" \
    "$REPO_DIR/src/register/io_pmp_reg_pkg.sv" \
    "$REPO_DIR/src/axi/src/axi_intf.sv" \
    "$REPO_DIR/src/register_interface/src/reg_intf.sv" \
    "$REPO_DIR/src/common_cells/src/lzc.sv" \
    "$REPO_DIR/src/common_cells/src/spill_register_flushable.sv" \
    "$REPO_DIR/src/common_cells/src/spill_register.sv" \
    "$REPO_DIR/src/common_cells/src/deprecated/fifo_v2.sv" \
    "$REPO_DIR/src/common_cells/src/fifo_v3.sv" \
    "$REPO_DIR/src/common_cells/src/stream_register.sv" \
    "$REPO_DIR/src/common_cells/src/stream_arbiter_flushable.sv" \
    "$REPO_DIR/src/common_cells/src/stream_arbiter.sv" \
    "$REPO_DIR/src/common_cells/src/delta_counter.sv" \
    "$REPO_DIR/src/common_cells/src/counter.sv" \
    "$REPO_DIR/src/common_cells/src/id_queue.sv" \
    "$REPO_DIR/src/common_cells/src/rr_arb_tree.sv" \
    "$REPO_DIR/src/common_cells/src/onehot_to_bin.sv" \
    "$REPO_DIR/src/register_interface/vendor/lowrisc_opentitan/src/prim_subreg.sv" \
    "$REPO_DIR/src/register_interface/vendor/lowrisc_opentitan/src/prim_subreg_arb.sv" \
    "$REPO_DIR/src/register_interface/vendor/lowrisc_opentitan/src/prim_subreg_ext.sv" \
    "$REPO_DIR/src/register_interface/vendor/lowrisc_opentitan/src/prim_subreg_shadow.sv" \
    "$REPO_DIR/src/pmp/pmp_entry.sv" \
    "$REPO_DIR/src/pmp/pmp.sv" \
    "$REPO_DIR/src/axi/src/axi_err_slv.sv" \
    "$REPO_DIR/src/axi/src/axi_demux.sv" \
    "$REPO_DIR/src/axi/src/axi_atop_filter.sv" \
    "$REPO_DIR/src/axi/src/axi_burst_splitter.sv" \
    "$REPO_DIR/src/axi/src/axi_cut.sv" \
    "$REPO_DIR/src/register/io_pmp_reg_top.sv" \
    "$REPO_DIR/src/connector/reg_cut.sv" \
    "$REPO_DIR/src/connector/axi_master_connector.sv" \
    "$REPO_DIR/src/connector/axi_slave_connector.sv" \
    "$REPO_DIR/src/axi_io_pmp.sv" \
    "$SCRIPT_DIR/../tb_protego.sv" \
    --top-module tb_protego

"$SCRIPT_DIR/build/Vprotego" | tee "$SCRIPT_DIR/verilator_sim.log"
