set target_library "/usr/synopsys/SAED14_EDK/SAED14nm_EDK_STD_RVT/liberty/nldm/base/saed14rvt_base_tt0p8v25c.db"
set link_library "* $target_library"
set BASE_DIR $env(CALIPTRA_BASE_DIR)
set OUT_DIR  $env(CALIPTRA_OUT_DIR)

define_design_lib WORK -path "$OUT_DIR/work_core"

analyze -format verilog "$BASE_DIR/yosys/sha256_core_yosys.v"
elaborate sha256_core
current_design sha256_core
link

create_clock -name clk -period 5.0 [get_ports clk]
set_input_delay  1.5 -clock clk [remove_from_collection [all_inputs] [get_ports clk]]
set_output_delay 1.5 -clock clk [all_outputs]

compile_ultra -no_autoungroup

report_area -hierarchy > "$OUT_DIR/area_core_hier.rpt"
report_timing -max_paths 5 > "$OUT_DIR/timing_core.rpt"
report_power > "$OUT_DIR/power_core.rpt"
report_reference > "$OUT_DIR/reference_core.rpt"
exit
