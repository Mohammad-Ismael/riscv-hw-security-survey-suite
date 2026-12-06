#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Compiles and simulates the full `axi_io_pmp` design in Synopsys
#               VCS using `tb_protego.sv` under Table I parameters (64-bit AXI4,
#               ID=4, USER=1, MaxTxns=4, NR_ENTRIES=16).
# The Test    : Programs PMP entry 0 via register bus (`0x00`/`0x80`), then:
#               (1) Issues an authorized AXI4 write to `0x80FFD000` (match-all).
#               (2) Locks `0x80FFE000` (4 KiB, RWX=000) and issues an
#                   unauthorized AXI4 read.
# What Results Indicate:
#               - `mst_req.aw_valid=1` & `BRESP=00 (OKAY)`: authorized writes
#                 pass through in 0 extra cycles.
#               - `mst_req.ar_valid=0` & `RRESP=10 (SLVERR)`: unauthorized reads
#                 are blocked from memory and terminated at `i_axi_err_slv`.
# Usage       : bash run_vcs.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/../../../repositories/protego-axi-iopmp" && pwd)"

cd "$SCRIPT_DIR"
vcs -full64 -sverilog +define+SYNTHESIS -timescale=1ns/1ps -top tb_protego \
    +incdir+"$REPO_DIR/src/common_cells/include" \
    +incdir+"$REPO_DIR/src/axi/include" \
    +incdir+"$REPO_DIR/src/register_interface/include" \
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
    "$REPO_DIR/tb/dut.sv" \
    "$SCRIPT_DIR/tb_protego.sv" \
    -o "$SCRIPT_DIR/simv" -l "$SCRIPT_DIR/vcs_compile.log"

"$SCRIPT_DIR/simv" | tee "$SCRIPT_DIR/vcs_sim.log"
