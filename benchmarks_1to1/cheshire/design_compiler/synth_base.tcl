set_host_options -max_cores 16
set target_library "/usr/synopsys/SAED14_EDK/SAED14nm_EDK_STD_RVT/liberty/nldm/base/saed14rvt_base_tt0p8v25c.db"
set link_library "* $target_library"
set OUT_DIR $env(CHESHIRE_OUT_DIR)

define_design_lib WORK -path "$OUT_DIR/work_base"

analyze -format verilog "$OUT_DIR/cheshire_base_dc.v"
elaborate cheshire_top_base
current_design cheshire_top_base
set_dont_touch [get_designs *tc_sram*]
link

create_clock -name clk -period 5.0 [get_ports clk_i]
set_input_delay  1.5 -clock clk [remove_from_collection [all_inputs] [get_ports clk_i]]
set_output_delay 1.5 -clock clk [all_outputs]

compile -map_effort low

report_area -hierarchy > "$OUT_DIR/area_base_hier.rpt"
report_timing -max_paths 5 > "$OUT_DIR/timing_base.rpt"
report_power > "$OUT_DIR/power_base.rpt"
report_reference > "$OUT_DIR/reference_base.rpt"
exit
