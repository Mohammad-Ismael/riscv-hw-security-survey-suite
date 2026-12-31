set target_library "/usr/synopsys/SAED14_EDK/SAED14nm_EDK_STD_RVT/liberty/nldm/base/saed14rvt_base_tt0p8v25c.db"
set link_library "* $target_library"
define_design_lib WORK -path ./work
analyze -format sverilog -define {SYNTHESIS} ../build/dut.v
elaborate DasicsChecker
current_design DasicsChecker
link
set_max_delay 20.0 -from [all_inputs] -to [all_outputs]
compile -map_effort medium
report_area -hierarchy > area_hier.rpt
report_timing -max_paths 5 > timing.rpt
report_power > power.rpt
report_reference > reference.rpt
exit
