set search_path ". $search_path"
set target_library "/usr/synopsys/SAED14_EDK/SAED14nm_EDK_STD_RVT/liberty/nldm/base/saed14rvt_base_tt0p8v25c.db"
set link_library "* $target_library"

set repo_dir $::env(SERVAS_REPO_DIR)
set base_dir $::env(SERVAS_BASE_DIR)
set out_dir  $::env(SERVAS_OUT_DIR)

define_design_lib WORK -path $out_dir/work

set inc_dirs [list \
  "$repo_dir/src/common_cells/include" \
  "$repo_dir/src/util" \
  "$repo_dir/include" \
]
set_app_var search_path [concat $inc_dirs $search_path]

exec sed {48s/\[DCACHE_ET_WIDTH-1:0\]/[NumPorts-1:0][DCACHE_ET_WIDTH-1:0]/} "$repo_dir/src/cache_subsystem/wt_dcache_mem.sv" > $out_dir/wt_dcache_mem_dc.sv

set sv_files [list \
  "$repo_dir/src/common_cells/src/deprecated/rrarbiter.sv" \
  "$repo_dir/src/common_cells/src/deprecated/fifo_v1.sv" \
  "$repo_dir/src/common_cells/src/deprecated/fifo_v2.sv" \
  "$repo_dir/src/common_cells/src/fifo_v3.sv" \
  "$repo_dir/src/common_cells/src/lfsr_8bit.sv" \
  "$repo_dir/src/common_cells/src/lzc.sv" \
  "$repo_dir/src/common_cells/src/rr_arb_tree.sv" \
  "$repo_dir/src/common_cells/src/rstgen_bypass.sv" \
  "$repo_dir/src/common_cells/src/cdc_2phase.sv" \
  "$repo_dir/src/common_cells/src/shift_reg.sv" \
  "$repo_dir/src/common_cells/src/unread.sv" \
  "$repo_dir/src/common_cells/src/popcount.sv" \
  "$repo_dir/src/common_cells/src/exp_backoff.sv" \
  "$repo_dir/src/fpu/src/fpnew_pkg.sv" \
  "$repo_dir/src/fpu/src/fpu_div_sqrt_mvp/hdl/defs_div_sqrt_mvp.sv" \
  "$repo_dir/src/fpu/src/fpu_div_sqrt_mvp/hdl/control_mvp.sv" \
  "$repo_dir/src/fpu/src/fpu_div_sqrt_mvp/hdl/div_sqrt_mvp_wrapper.sv" \
  "$repo_dir/src/fpu/src/fpu_div_sqrt_mvp/hdl/div_sqrt_top_mvp.sv" \
  "$repo_dir/src/fpu/src/fpu_div_sqrt_mvp/hdl/iteration_div_sqrt_mvp.sv" \
  "$repo_dir/src/fpu/src/fpu_div_sqrt_mvp/hdl/norm_div_sqrt_mvp.sv" \
  "$repo_dir/src/fpu/src/fpu_div_sqrt_mvp/hdl/nrbd_nrsc_mvp.sv" \
  "$repo_dir/src/fpu/src/fpu_div_sqrt_mvp/hdl/preprocess_mvp.sv" \
  "$repo_dir/src/fpu/src/fpnew_cast_multi.sv" \
  "$repo_dir/src/fpu/src/fpnew_classifier.sv" \
  "$repo_dir/src/fpu/src/fpnew_divsqrt_multi.sv" \
  "$repo_dir/src/fpu/src/fpnew_fma_multi.sv" \
  "$repo_dir/src/fpu/src/fpnew_fma.sv" \
  "$repo_dir/src/fpu/src/fpnew_noncomp.sv" \
  "$repo_dir/src/fpu/src/fpnew_opgroup_block.sv" \
  "$repo_dir/src/fpu/src/fpnew_opgroup_fmt_slice.sv" \
  "$repo_dir/src/fpu/src/fpnew_opgroup_multifmt_slice.sv" \
  "$repo_dir/src/fpu/src/fpnew_rounding.sv" \
  "$repo_dir/src/fpu/src/fpnew_top.sv" \
  "$repo_dir/src/axi/src/axi_pkg.sv" \
  "$repo_dir/src/riscv-dbg/src/dm_pkg.sv" \
  "$repo_dir/include/riscv_pkg.sv" \
  "$repo_dir/include/ariane_pkg.sv" \
  "$repo_dir/tb/ariane_soc_pkg.sv" \
  "$repo_dir/include/ariane_axi_pkg.sv" \
  "$repo_dir/include/wt_cache_pkg.sv" \
  "$repo_dir/include/std_cache_pkg.sv" \
  "$base_dir/sram_blackbox.sv" \
  "$repo_dir/src/tech_cells_generic/src/pulp_clock_gating.sv" \
  "$repo_dir/src/tech_cells_generic/src/cluster_clock_inverter.sv" \
  "$repo_dir/src/tech_cells_generic/src/pulp_clock_mux2.sv" \
  "$repo_dir/src/axi_adapter.sv" \
  "$repo_dir/src/axi_shim.sv" \
  "$repo_dir/src/enclave_effective_tweak.sv" \
  "$repo_dir/src/alu.sv" \
  "$repo_dir/src/fpu_wrap.sv" \
  "$repo_dir/src/branch_unit.sv" \
  "$repo_dir/src/compressed_decoder.sv" \
  "$repo_dir/src/controller.sv" \
  "$repo_dir/src/csr_buffer.sv" \
  "$repo_dir/src/csr_regfile.sv" \
  "$repo_dir/src/decoder.sv" \
  "$repo_dir/src/ex_stage.sv" \
  "$repo_dir/src/instr_realign.sv" \
  "$repo_dir/src/frontend/btb.sv" \
  "$repo_dir/src/frontend/bht.sv" \
  "$repo_dir/src/frontend/ras.sv" \
  "$repo_dir/src/frontend/instr_scan.sv" \
  "$repo_dir/src/frontend/instr_queue.sv" \
  "$repo_dir/src/frontend/frontend.sv" \
  "$repo_dir/src/id_stage.sv" \
  "$repo_dir/src/issue_read_operands.sv" \
  "$repo_dir/src/issue_stage.sv" \
  "$repo_dir/src/load_unit.sv" \
  "$repo_dir/src/load_store_unit.sv" \
  "$repo_dir/src/mmu.sv" \
  "$repo_dir/src/mult.sv" \
  "$repo_dir/src/multiplier.sv" \
  "$repo_dir/src/serdiv.sv" \
  "$repo_dir/src/perf_counters.sv" \
  "$repo_dir/src/pmp/src/pmp_entry.sv" \
  "$repo_dir/src/pmp/src/pmp.sv" \
  "$repo_dir/src/ptw.sv" \
  "$repo_dir/src/ariane_regfile_ff.sv" \
  "$repo_dir/src/re_name.sv" \
  "$repo_dir/src/scoreboard.sv" \
  "$repo_dir/src/store_buffer.sv" \
  "$repo_dir/src/amo_buffer.sv" \
  "$repo_dir/src/store_unit.sv" \
  "$repo_dir/src/tlb.sv" \
  "$repo_dir/src/commit_stage.sv" \
  "$repo_dir/src/cache_subsystem/wt_dcache_ctrl.sv" \
  "$out_dir/wt_dcache_mem_dc.sv" \
  "$repo_dir/src/cache_subsystem/wt_dcache_missunit.sv" \
  "$repo_dir/src/cache_subsystem/wt_dcache_wbuffer.sv" \
  "$repo_dir/src/cache_subsystem/wt_dcache.sv" \
  "$repo_dir/src/cache_subsystem/cva6_icache.sv" \
  "$repo_dir/src/cache_subsystem/cva6_icache_axi_wrapper.sv" \
  "$repo_dir/src/cache_subsystem/wt_axi_adapter.sv" \
  "$repo_dir/src/cache_subsystem/wt_l15_adapter.sv" \
  "$repo_dir/src/cache_subsystem/wt_cache_subsystem.sv" \
  "$repo_dir/src/ariane.sv" \
  "$out_dir/servas_top.sv" \
]

analyze -format sverilog -define {RVAS WT_DCACHE SYNTHESIS} $sv_files
elaborate servas_top
current_design servas_top

set_dont_touch [get_designs *sram*]
link

# 50 MHz (20.0 ns) constraint matching Servas! KC705 FPGA evaluation (Section 7.1)
create_clock -name clk -period 20.0 [get_ports clk_i]
set_input_delay  6.0 -clock clk [remove_from_collection [all_inputs] [get_ports clk_i]]
set_output_delay 6.0 -clock clk [all_outputs]

compile_ultra -no_autoungroup

report_area -hierarchy > "$out_dir/area_hier.rpt"
report_timing -max_paths 5 > "$out_dir/timing.rpt"
report_power > "$out_dir/power.rpt"
report_reference > "$out_dir/reference.rpt"

quit
