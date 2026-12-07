#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Compiles and simulates the Servas!-modified CVA6 RV64IMAC core
#               (`ariane` with `RVAS`, `WT_DCACHE`, and `CSR_E_MSID_0 = 12'h7C2`)
#               in Synopsys VCS using `tb_servas.sv` with a 64-bit AXI4 memory.
# The Test    : Executes a bare-metal sequence at 0x80000000 that writes RTID 5
#               into Servas!'s `CSR_E_MSID_0` (0x7c2), reads it back, and
#               stores it to `0x00010000` over AXI4.
# What Results Indicate:
#               - `ar_count > 0`: CVA6 I-cache/frontend fetched instructions.
#               - `aw_count > 0` & `written_rtid == 0x5`: Servas!'s `CSR_E_MSID_0`
#                 RVAS register and extended tweak pipeline are functional and
#                 commit without trapping.
#               Output is saved to `vcs_sim.log`.
# Usage       : bash run_vcs.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/../../../repositories/servas/hardware/cva6" && pwd)"

cd "$SCRIPT_DIR"
vcs -full64 -sverilog +define+RVAS +define+WT_DCACHE +define+SYNTHESIS +define+VERILATOR -timescale=1ns/1ps -top tb_servas \
  +incdir+"$REPO_DIR/src/common_cells/include" \
  +incdir+"$REPO_DIR/src/util" \
  +incdir+"$REPO_DIR/include" \
  "$REPO_DIR/src/common_cells/src/deprecated/rrarbiter.sv" \
  "$REPO_DIR/src/common_cells/src/deprecated/fifo_v1.sv" \
  "$REPO_DIR/src/common_cells/src/deprecated/fifo_v2.sv" \
  "$REPO_DIR/src/common_cells/src/fifo_v3.sv" \
  "$REPO_DIR/src/common_cells/src/lfsr_8bit.sv" \
  "$REPO_DIR/src/common_cells/src/lzc.sv" \
  "$REPO_DIR/src/common_cells/src/rr_arb_tree.sv" \
  "$REPO_DIR/src/common_cells/src/rstgen_bypass.sv" \
  "$REPO_DIR/src/common_cells/src/cdc_2phase.sv" \
  "$REPO_DIR/src/common_cells/src/shift_reg.sv" \
  "$REPO_DIR/src/common_cells/src/unread.sv" \
  "$REPO_DIR/src/common_cells/src/popcount.sv" \
  "$REPO_DIR/src/common_cells/src/exp_backoff.sv" \
  "$REPO_DIR/src/fpu/src/fpnew_pkg.sv" \
  "$REPO_DIR/src/fpu/src/fpu_div_sqrt_mvp/hdl/defs_div_sqrt_mvp.sv" \
  "$REPO_DIR/src/fpu/src/fpu_div_sqrt_mvp/hdl/control_mvp.sv" \
  "$REPO_DIR/src/fpu/src/fpu_div_sqrt_mvp/hdl/div_sqrt_mvp_wrapper.sv" \
  "$REPO_DIR/src/fpu/src/fpu_div_sqrt_mvp/hdl/div_sqrt_top_mvp.sv" \
  "$REPO_DIR/src/fpu/src/fpu_div_sqrt_mvp/hdl/iteration_div_sqrt_mvp.sv" \
  "$REPO_DIR/src/fpu/src/fpu_div_sqrt_mvp/hdl/norm_div_sqrt_mvp.sv" \
  "$REPO_DIR/src/fpu/src/fpu_div_sqrt_mvp/hdl/nrbd_nrsc_mvp.sv" \
  "$REPO_DIR/src/fpu/src/fpu_div_sqrt_mvp/hdl/preprocess_mvp.sv" \
  "$REPO_DIR/src/fpu/src/fpnew_cast_multi.sv" \
  "$REPO_DIR/src/fpu/src/fpnew_classifier.sv" \
  "$REPO_DIR/src/fpu/src/fpnew_divsqrt_multi.sv" \
  "$REPO_DIR/src/fpu/src/fpnew_fma_multi.sv" \
  "$REPO_DIR/src/fpu/src/fpnew_fma.sv" \
  "$REPO_DIR/src/fpu/src/fpnew_noncomp.sv" \
  "$REPO_DIR/src/fpu/src/fpnew_opgroup_block.sv" \
  "$REPO_DIR/src/fpu/src/fpnew_opgroup_fmt_slice.sv" \
  "$REPO_DIR/src/fpu/src/fpnew_opgroup_multifmt_slice.sv" \
  "$REPO_DIR/src/fpu/src/fpnew_rounding.sv" \
  "$REPO_DIR/src/fpu/src/fpnew_top.sv" \
  "$REPO_DIR/src/axi/src/axi_pkg.sv" \
  "$REPO_DIR/src/riscv-dbg/src/dm_pkg.sv" \
  "$REPO_DIR/include/riscv_pkg.sv" \
  "$REPO_DIR/include/ariane_pkg.sv" \
  "$REPO_DIR/tb/ariane_soc_pkg.sv" \
  "$REPO_DIR/include/ariane_axi_pkg.sv" \
  "$REPO_DIR/include/wt_cache_pkg.sv" \
  "$REPO_DIR/include/std_cache_pkg.sv" \
  "$REPO_DIR/src/util/sram.sv" \
  "$REPO_DIR/src/fpga-support/rtl/SyncSpRamBeNx64.sv" \
  "$REPO_DIR/src/tech_cells_generic/src/pulp_clock_gating.sv" \
  "$REPO_DIR/src/tech_cells_generic/src/cluster_clock_inverter.sv" \
  "$REPO_DIR/src/tech_cells_generic/src/pulp_clock_mux2.sv" \
  "$REPO_DIR/src/axi_adapter.sv" \
  "$REPO_DIR/src/axi_shim.sv" \
  "$REPO_DIR/src/enclave_effective_tweak.sv" \
  "$REPO_DIR/src/alu.sv" \
  "$REPO_DIR/src/fpu_wrap.sv" \
  "$REPO_DIR/src/branch_unit.sv" \
  "$REPO_DIR/src/compressed_decoder.sv" \
  "$REPO_DIR/src/controller.sv" \
  "$REPO_DIR/src/csr_buffer.sv" \
  "$REPO_DIR/src/csr_regfile.sv" \
  "$REPO_DIR/src/decoder.sv" \
  "$REPO_DIR/src/ex_stage.sv" \
  "$REPO_DIR/src/instr_realign.sv" \
  "$REPO_DIR/src/frontend/btb.sv" \
  "$REPO_DIR/src/frontend/bht.sv" \
  "$REPO_DIR/src/frontend/ras.sv" \
  "$REPO_DIR/src/frontend/instr_scan.sv" \
  "$REPO_DIR/src/frontend/instr_queue.sv" \
  "$REPO_DIR/src/frontend/frontend.sv" \
  "$REPO_DIR/src/id_stage.sv" \
  "$REPO_DIR/src/issue_read_operands.sv" \
  "$REPO_DIR/src/issue_stage.sv" \
  "$REPO_DIR/src/load_unit.sv" \
  "$REPO_DIR/src/load_store_unit.sv" \
  "$REPO_DIR/src/mmu.sv" \
  "$REPO_DIR/src/mult.sv" \
  "$REPO_DIR/src/multiplier.sv" \
  "$REPO_DIR/src/serdiv.sv" \
  "$REPO_DIR/src/perf_counters.sv" \
  "$REPO_DIR/src/pmp/src/pmp_entry.sv" \
  "$REPO_DIR/src/pmp/src/pmp.sv" \
  "$REPO_DIR/src/ptw.sv" \
  "$REPO_DIR/src/ariane_regfile_ff.sv" \
  "$REPO_DIR/src/re_name.sv" \
  "$REPO_DIR/src/scoreboard.sv" \
  "$REPO_DIR/src/store_buffer.sv" \
  "$REPO_DIR/src/amo_buffer.sv" \
  "$REPO_DIR/src/store_unit.sv" \
  "$REPO_DIR/src/tlb.sv" \
  "$REPO_DIR/src/commit_stage.sv" \
  "$REPO_DIR/src/cache_subsystem/wt_dcache_ctrl.sv" \
  "$REPO_DIR/src/cache_subsystem/wt_dcache_mem.sv" \
  "$REPO_DIR/src/cache_subsystem/wt_dcache_missunit.sv" \
  "$REPO_DIR/src/cache_subsystem/wt_dcache_wbuffer.sv" \
  "$REPO_DIR/src/cache_subsystem/wt_dcache.sv" \
  "$REPO_DIR/src/cache_subsystem/cva6_icache.sv" \
  "$REPO_DIR/src/cache_subsystem/cva6_icache_axi_wrapper.sv" \
  "$REPO_DIR/src/cache_subsystem/wt_axi_adapter.sv" \
  "$REPO_DIR/src/cache_subsystem/wt_l15_adapter.sv" \
  "$REPO_DIR/src/cache_subsystem/wt_cache_subsystem.sv" \
  "$REPO_DIR/src/ariane.sv" \
  "$SCRIPT_DIR/../tb_servas.sv" \
  -o "$SCRIPT_DIR/simv" -l "$SCRIPT_DIR/vcs_compile.log"

"$SCRIPT_DIR/simv" | tee "$SCRIPT_DIR/vcs_sim.log"
