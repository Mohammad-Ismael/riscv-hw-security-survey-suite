set target_library "/usr/synopsys/SAED14_EDK/SAED14nm_EDK_STD_RVT/liberty/nldm/base/saed14rvt_base_tt0p8v25c.db"
set link_library "* $target_library"
define_design_lib WORK -path ./work
analyze -format sverilog -define {SYNTHESIS} ../../build/$env(variant)/dc.v
elaborate Core
current_design Core
link
create_clock -period 10.0 [get_ports clk]
set_input_delay 0 -clock clk [remove_from_collection [all_inputs] [get_ports clk]]
set_output_delay 0 -clock clk [all_outputs]
compile -map_effort medium
report_area -hierarchy > area_hier.rpt
report_timing -max_paths 5 > timing.rpt
report_power > power.rpt
report_reference > reference.rpt
exit
