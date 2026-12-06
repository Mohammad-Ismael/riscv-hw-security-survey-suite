set target_library "/usr/synopsys/SAED14_EDK/SAED14nm_EDK_STD_RVT/liberty/nldm/base/saed14rvt_base_tt0p8v25c.db"
set link_library "* $target_library"
set REPO_DIR $env(PROTEGO_REPO_DIR)
set OUT_DIR  $env(PROTEGO_OUT_DIR)

set_app_var search_path [list . \
  "$REPO_DIR/src/common_cells/include" \
  "$REPO_DIR/src/axi/include" \
  "$REPO_DIR/src/register_interface/include"]

define_design_lib WORK -path "$OUT_DIR/work"

set sv_files [list \
  "$REPO_DIR/src/pmp/include/riscv.sv" \
  "$OUT_DIR/cf_math_pkg_dc.sv" \
  "$REPO_DIR/src/axi/src/axi_pkg.sv" \
  "$REPO_DIR/src/register/io_pmp_reg_pkg.sv" \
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
  "$REPO_DIR/src/register/io_pmp_reg_top.sv" \
  "$REPO_DIR/src/axi_io_pmp.sv" \
  "$OUT_DIR/protego_top.sv" \
]

analyze -format sverilog $sv_files
elaborate protego_top
current_design protego_top
link

# 1.4 GHz (700 ps) constraint matching Protego Fig. 5
create_clock -name clk -period 0.7 [get_ports clk_i]
set_input_delay  0.21 -clock clk [remove_from_collection [all_inputs] [get_ports clk_i]]
set_output_delay 0.21 -clock clk [all_outputs]

compile_ultra -no_autoungroup

report_area -hierarchy > "$OUT_DIR/area_hier.rpt"
report_timing -max_paths 5 > "$OUT_DIR/timing.rpt"
report_power > "$OUT_DIR/power.rpt"
report_reference > "$OUT_DIR/reference.rpt"
foreach_in_collection c [get_lib_cells */*ND2*] {
  puts "LIBCELL: [get_object_name $c] area=[get_attribute $c area]"
}
exit
