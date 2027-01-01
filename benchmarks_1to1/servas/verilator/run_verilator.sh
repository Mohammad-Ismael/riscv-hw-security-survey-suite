#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# Directed SystemVerilog AXI tests only. No memory encryption engine.
# Usage       : bash run_verilator.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/../../../repositories/servas/hardware/cva6" && pwd)"
if ! (cd "$REPO_DIR" && test "$(git rev-parse HEAD^{tree})" = bef80dc75739a75c611b392d7348a59f82db5f62 && git diff --quiet HEAD -- src include fpga/src/memsec); then
  echo "Expected clean patched CVA6 sources at 02ee98d. See result.md." >&2
  exit 1
fi
export PATH="$HOME/local/oss-cad-suite/bin:$PATH"

cd "$REPO_DIR"
variant=upstream
if (( $# )); then variant="$1"; fi
build="$SCRIPT_DIR/build/$variant"
tweak=src/enclave_effective_tweak.sv
case "$variant" in
  upstream) mkdir -p "$build" ;;
  adjusted)
    # Only this build sees the adjusted source.
    mkdir -p "$build"
    sed -E \
      -e 's/\$clog2\(ariane_pkg::([DI]CACHE_LINE_WIDTH)\)/$clog2(ariane_pkg::\1 \/ 8)/g' \
      -e 's/data_vaddr & ~\((enclave_config_i\.[msu]range\.vsize)\) ==/(data_vaddr \& ~(\1)) ==/g' \
      "$tweak" > "$build/enclave_effective_tweak.sv"
    tweak="$build/enclave_effective_tweak.sv"
    test "$(grep -Fc '(data_vaddr & ~(' "$tweak")" -eq 3
    test "$(grep -Fc 'LINE_WIDTH / 8' "$tweak")" -eq 2
    ;;
  *) echo 'Usage: run_verilator.sh [upstream|adjusted]' >&2; exit 2 ;;
esac
echo "Servas! variant=$variant"
ulimit -c 0

verilator --binary --timing -j 4 \
  -DRVAS -DWT_DCACHE -DSYNTHESIS \
  -Wno-fatal -Wno-TIMESCALEMOD -Wno-WIDTHEXPAND -Wno-WIDTHTRUNC -Wno-LATCH \
  -Wno-UNOPTFLAT -Wno-UNSIGNED -Wno-CMPCONST -Wno-CASEINCOMPLETE -Wno-PINMISSING \
  -Wno-DECLFILENAME -Wno-BLKANDNBLK -Wno-VARHIDDEN -Wno-LITENDIAN -Wno-ENUMVALUE -Wno-WIDTHCONCAT \
  -Isrc/common_cells/include -Isrc/util -Iinclude \
  --Mdir "$build" -o Vservas \
  "$SCRIPT_DIR/../tb_servas.sv" \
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
  src/util/sram.sv \
  src/fpga-support/rtl/SyncSpRamBeNx64.sv \
  src/tech_cells_generic/src/pulp_clock_gating.sv \
  src/tech_cells_generic/src/cluster_clock_inverter.sv \
  src/tech_cells_generic/src/pulp_clock_mux2.sv \
  src/axi_adapter.sv \
  src/axi_shim.sv \
  "$tweak" \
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
  src/issue_read_operands.sv \
  src/issue_stage.sv \
  src/load_unit.sv \
  src/load_store_unit.sv \
  src/mmu.sv \
  src/mult.sv \
  src/multiplier.sv \
  src/serdiv.sv \
  src/perf_counters.sv \
  src/pmp/src/pmp_entry.sv \
  src/pmp/src/pmp.sv \
  src/ptw.sv \
  src/ariane_regfile_ff.sv \
  src/re_name.sv \
  src/scoreboard.sv \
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
  src/cache_subsystem/cva6_icache.sv \
  src/cache_subsystem/cva6_icache_axi_wrapper.sv \
  src/cache_subsystem/wt_axi_adapter.sv \
  src/cache_subsystem/wt_l15_adapter.sv \
  src/cache_subsystem/wt_cache_subsystem.sv \
  src/ariane.sv \
  --top-module tb_servas

"$build/Vservas"
