#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Synthesizes both (1) CellIFT-instrumented Ibex (`ibex_cellift.v`)
#               and (2) Baseline uninstrumented Ibex (`ibex_plain.v`) 1-to-1 in
#               Synopsys Design Compiler targeting SAED 14 nm RVT (0.8 V, 25 C).
# The Test    : Constrains `clk_i` at 100 MHz (10.0 ns period, matching the
#               CellIFT paper's 100 MHz FPGA/emulation target) and runs
#               `compile_ultra` on both netlists.
# What Results Indicate:
#               - Generates `cellift_area.rpt`, `cellift_timing.rpt`,
#                 `cellift_power.rpt` vs `baseline_area.rpt`,
#                 `baseline_timing.rpt`, `baseline_power.rpt`.
#               - Quantifies exact ASIC area, FF, and power overhead of CellIFT
#                 macrocell taint instrumentation over baseline Ibex.
# Usage       : bash run_dc.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
YOSYS_BUILD="$SCRIPT_DIR/../yosys/build"

cd "$SCRIPT_DIR"
rm -rf "$SCRIPT_DIR/work_cellift" "$SCRIPT_DIR/work_base"
mkdir -p "$SCRIPT_DIR/work_cellift" "$SCRIPT_DIR/work_base"

cat > "$SCRIPT_DIR/synth_cellift.tcl" <<EOF
set target_library "/usr/synopsys/SAED14_EDK/SAED14nm_EDK_STD_RVT/liberty/nldm/base/saed14rvt_base_tt0p8v25c.db"
set link_library [list "*" \$target_library]

# 1. CellIFT-Instrumented Ibex (100 MHz = 10.0 ns)
define_design_lib work_cellift -path ./work_cellift
analyze -library work_cellift -format verilog "$YOSYS_BUILD/ibex_cellift.v"
elaborate ibex_top -library work_cellift
current_design ibex_top
link
create_clock -name clk_i -period 10.0 [get_ports clk_i]
set_input_delay 0.5 -clock clk_i [remove_from_collection [all_inputs] [get_ports clk_i]]
set_output_delay 0.5 -clock clk_i [all_outputs]
compile_ultra
report_area -hierarchy > "$SCRIPT_DIR/cellift_area.rpt"
report_timing -max_paths 5 > "$SCRIPT_DIR/cellift_timing.rpt"
report_power > "$SCRIPT_DIR/cellift_power.rpt"
remove_design -all

# 2. Baseline Uninstrumented Ibex (100 MHz = 10.0 ns)
define_design_lib work_base -path ./work_base
analyze -library work_base -format verilog "$YOSYS_BUILD/ibex_plain.v"
elaborate ibex_top -library work_base
current_design ibex_top
link
create_clock -name clk_i -period 10.0 [get_ports clk_i]
set_input_delay 0.5 -clock clk_i [remove_from_collection [all_inputs] [get_ports clk_i]]
set_output_delay 0.5 -clock clk_i [all_outputs]
compile_ultra
report_area -hierarchy > "$SCRIPT_DIR/baseline_area.rpt"
report_timing -max_paths 5 > "$SCRIPT_DIR/baseline_timing.rpt"
report_power > "$SCRIPT_DIR/baseline_power.rpt"
quit
EOF

dc_shell -f "$SCRIPT_DIR/synth_cellift.tcl" | tee "$SCRIPT_DIR/dc_shell.log"
