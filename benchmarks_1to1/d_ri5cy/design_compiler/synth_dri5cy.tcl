set search_path ". $search_path"
set target_library "/usr/synopsys/SAED14_EDK/SAED14nm_EDK_STD_RVT/liberty/nldm/base/saed14rvt_base_tt0p8v25c.db"
set link_library "* $target_library"

set repo_dir $::env(DRI5CY_REPO_DIR)
set out_dir  $::env(DRI5CY_OUT_DIR)

define_design_lib WORK -path $out_dir/work_dri5cy

set inc_dirs [list "$repo_dir/include"]
set_app_var search_path [concat $inc_dirs $search_path]

exec sed {430,446{/CS[[:space:]]*<=/d}} "$repo_dir/load_store_unit.sv" > /tmp/load_store_unit_dri5cy_dc.sv

set sv_files [list \
  "$repo_dir/include/riscv_defines.sv" \
  "$repo_dir/include/riscv_tracer_defines.sv" \
  "$repo_dir/../../rtl/components/cluster_clock_gating.sv" \
  "$repo_dir/alu.sv" \
  "$repo_dir/alu_div.sv" \
  "$repo_dir/check_tag.sv" \
  "$repo_dir/compressed_decoder.sv" \
  "$repo_dir/controller.sv" \
  "$repo_dir/cs_registers.sv" \
  "$repo_dir/debug_unit.sv" \
  "$repo_dir/decoder.sv" \
  "$repo_dir/enable_tag.sv" \
  "$repo_dir/exc_controller.sv" \
  "$repo_dir/ex_stage.sv" \
  "$repo_dir/hwloop_controller.sv" \
  "$repo_dir/hwloop_regs.sv" \
  "$repo_dir/id_stage.sv" \
  "$repo_dir/if_stage.sv" \
  "$repo_dir/load_propagation.sv" \
  "$repo_dir/load_check.sv" \
  "/tmp/load_store_unit_dri5cy_dc.sv" \
  "$repo_dir/mode_tag.sv" \
  "$repo_dir/mult.sv" \
  "$repo_dir/prefetch_buffer.sv" \
  "$repo_dir/prefetch_L0_buffer.sv" \
  "$repo_dir/register_file_ff.sv" \
  "$repo_dir/register_file_ff_tag.sv" \
  "$repo_dir/tag_propagation_logic.sv" \
  "$repo_dir/tag_check_logic.sv" \
  "$repo_dir/riscv_core.sv" \
]

analyze -format sverilog -define {SYNTHESIS PULP_FPGA_EMUL} $sv_files
elaborate riscv_core
current_design riscv_core
link

# 50 MHz (20.0 ns) constraint matching PULPino ZedBoard FPGA evaluation
create_clock -name clk -period 20.0 [get_ports clk_i]
set_input_delay  6.0 -clock clk [remove_from_collection [all_inputs] [get_ports clk_i]]
set_output_delay 6.0 -clock clk [all_outputs]

compile_ultra -no_autoungroup

report_area -hierarchy > "$out_dir/area_hier.rpt"
report_timing -max_paths 5 > "$out_dir/timing.rpt"
report_power > "$out_dir/power.rpt"
report_reference > "$out_dir/reference.rpt"

quit
