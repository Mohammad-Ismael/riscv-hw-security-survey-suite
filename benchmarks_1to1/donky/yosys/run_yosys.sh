#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Elaborates and synthesizes the Donky-modified Ariane/CVA6 core
#               (`donky_top`, RV64IMAC + WT_DCACHE + CSR_MPK + N-extension) in
#               Yosys (`0.71+211`) via `read_slang` with `sram_blackbox.sv`.
# SRAM instances use stubs. Counts describe the modified core only.
# No matched baseline or FPGA resource delta is inferred here.
# Usage       : bash run_yosys.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/../../../repositories/Donky/cva6" && pwd)"
if ! (cd "$REPO_DIR" && test "$(git rev-parse HEAD)" = fa398218e7bb6cf95cbc7fc4d38680822a4550da && git diff --quiet HEAD -- src include); then
  echo "Expected clean Donky CVA6 sources at fa398218. See result.md." >&2
  exit 1
fi
SRAM_BB="$(cd "$SCRIPT_DIR/.." && pwd)/sram_blackbox.sv"
TOP_SV="$(cd "$SCRIPT_DIR/../design_compiler" && pwd)/donky_top.sv"

export PATH="$HOME/local/oss-cad-suite/bin:$HOME/local/bin:$HOME/.local/bin:$PATH"
if ! command -v yosys >/dev/null 2>&1; then
  echo "[ERROR] yosys not found in PATH." >&2
  exit 1
fi

cd "$REPO_DIR"
sed "421s/'{default: 0}/'0/" src/issue_read_operands.sv > "$SCRIPT_DIR/issue_read_operands_yosys.sv"
sed "341s/mem_q.*<= '{default: 0};/for (int i = 0; i < NR_ENTRIES; i++) mem_q[i] <= '0;/" src/scoreboard.sv > "$SCRIPT_DIR/scoreboard_yosys.sv"
set +e
yosys -m slang -p "
read_slang -DWT_DCACHE -DSYNTHESIS \
  -Isrc/common_cells/include \
  -Isrc/util \
  -Iinclude \
  --top donky_top \
  src/common_cells/src/deprecated/rrarbiter.sv \
  src/common_cells/src/deprecated/fifo_v1.sv \
  src/common_cells/src/deprecated/fifo_v2.sv \
  src/common_cells/src/fifo_v3.sv \
  src/common_cells/src/lfsr_8bit.sv \
  src/common_cells/src/lzc.sv \
  src/common_cells/src/rr_arb_tree.sv \
  src/common_cells/src/rstgen_bypass.sv \
  src/common_cells/src/cdc_2phase.sv \
  src/common_cells/src/shift_reg.sv \
  src/common_cells/src/unread.sv \
  src/common_cells/src/popcount.sv \
  src/common_cells/src/exp_backoff.sv \
  src/fpu/src/fpnew_pkg.sv \
  src/fpu/src/fpu_div_sqrt_mvp/hdl/defs_div_sqrt_mvp.sv \
  src/fpu/src/fpu_div_sqrt_mvp/hdl/control_mvp.sv \
  src/fpu/src/fpu_div_sqrt_mvp/hdl/div_sqrt_mvp_wrapper.sv \
  src/fpu/src/fpu_div_sqrt_mvp/hdl/div_sqrt_top_mvp.sv \
  src/fpu/src/fpu_div_sqrt_mvp/hdl/iteration_div_sqrt_mvp.sv \
  src/fpu/src/fpu_div_sqrt_mvp/hdl/norm_div_sqrt_mvp.sv \
  src/fpu/src/fpu_div_sqrt_mvp/hdl/nrbd_nrsc_mvp.sv \
  src/fpu/src/fpu_div_sqrt_mvp/hdl/preprocess_mvp.sv \
  src/fpu/src/fpnew_cast_multi.sv \
  src/fpu/src/fpnew_classifier.sv \
  src/fpu/src/fpnew_divsqrt_multi.sv \
  src/fpu/src/fpnew_fma_multi.sv \
  src/fpu/src/fpnew_fma.sv \
  src/fpu/src/fpnew_noncomp.sv \
  src/fpu/src/fpnew_opgroup_block.sv \
  src/fpu/src/fpnew_opgroup_fmt_slice.sv \
  src/fpu/src/fpnew_opgroup_multifmt_slice.sv \
  src/fpu/src/fpnew_rounding.sv \
  src/fpu/src/fpnew_top.sv \
  src/axi/src/axi_pkg.sv \
  src/riscv-dbg/src/dm_pkg.sv \
  include/riscv_pkg.sv \
  include/ariane_pkg.sv \
  tb/ariane_soc_pkg.sv \
  include/ariane_axi_pkg.sv \
  include/wt_cache_pkg.sv \
  include/std_cache_pkg.sv \
  $SRAM_BB \
  src/tech_cells_generic/src/pulp_clock_gating.sv \
  src/tech_cells_generic/src/cluster_clock_inverter.sv \
  src/tech_cells_generic/src/pulp_clock_mux2.sv \
  src/axi_adapter.sv \
  src/axi_shim.sv \
  src/alu.sv \
  src/fpu_wrap.sv \
  src/branch_unit.sv \
  src/compressed_decoder.sv \
  src/controller.sv \
  src/csr_buffer.sv \
  src/csr_regfile.sv \
  src/decoder.sv \
  src/ex_stage.sv \
  src/instr_realign.sv \
  src/frontend/btb.sv \
  src/frontend/bht.sv \
  src/frontend/ras.sv \
  src/frontend/instr_scan.sv \
  src/frontend/instr_queue.sv \
  src/frontend/frontend.sv \
  src/id_stage.sv \
  $SCRIPT_DIR/issue_read_operands_yosys.sv \
  src/issue_stage.sv \
  src/load_unit.sv \
  src/load_store_unit.sv \
  src/mmu.sv \
  src/mult.sv \
  src/multiplier.sv \
  src/serdiv.sv \
  src/perf_counters.sv \
  src/ptw.sv \
  src/ariane_regfile_ff.sv \
  src/re_name.sv \
  $SCRIPT_DIR/scoreboard_yosys.sv \
  src/store_buffer.sv \
  src/amo_buffer.sv \
  src/store_unit.sv \
  src/tlb.sv \
  src/commit_stage.sv \
  src/cache_subsystem/wt_dcache_ctrl.sv \
  src/cache_subsystem/wt_dcache_mem.sv \
  src/cache_subsystem/wt_dcache_missunit.sv \
  src/cache_subsystem/wt_dcache_wbuffer.sv \
  src/cache_subsystem/wt_dcache.sv \
  src/cache_subsystem/wt_icache.sv \
  src/cache_subsystem/wt_axi_adapter.sv \
  src/cache_subsystem/wt_l15_adapter.sv \
  src/cache_subsystem/wt_cache_subsystem.sv \
  src/ariane.sv \
  $TOP_SV;
hierarchy -check -top donky_top;
proc;
opt_expr;
opt_clean;
memory;
opt_clean;
stat -top donky_top
" > "$SCRIPT_DIR/yosys_donky.log" 2>&1
RC=$?
set -e

if [ $RC -ne 0 ]; then
  echo "[Yosys FAILED (exit $RC)] Last lines of $SCRIPT_DIR/yosys_donky.log:"
  tail -n 25 "$SCRIPT_DIR/yosys_donky.log"
  exit $RC
fi

grep -A 25 "=== donky_top ===" "$SCRIPT_DIR/yosys_donky.log" | tail -n 26
