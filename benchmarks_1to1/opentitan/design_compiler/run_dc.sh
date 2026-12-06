#!/usr/bin/env bash
# ==============================================================================
# Author      : mismael
# What It Does: Synthesizes both OpenTitan's Dual-Core Lockstep Ibex
#               (`SecureIbex=1, MemECC=1, PMPEnable=1, PMPNumRegions=16`) and
#               the unprotected Baseline Single-Core Ibex (`SecureIbex=0,
#               MemECC=0, PMPEnable=0`) in Synopsys Design Compiler using the
#               SAED 14nm RVT standard cell library (`saed14rvt_base_tt0p8v25c.db`).
# The Test    : Uses Yosys+slang (`read_slang` -> `hierarchy -top ibex_top;
#               proc; opt_clean; write_verilog -noattr`) to lower SV-2012
#               constructs cleanly for DC O-2018.06, constrains `clk_i` at
#               500 MHz (2.0 ns period, matching the OpenTitan silicon paper's
#               GF 22nm target clock), and runs `compile_ultra` on both designs.
# What Results Indicate:
#               - Generates `opentitan_area.rpt`, `opentitan_timing.rpt`,
#                 `opentitan_power.rpt` (Lockstep) and `baseline_area.rpt`,
#                 `baseline_timing.rpt`, `baseline_power.rpt` (Single-Ibex).
#               - Quantifies exact kGE overhead of Dual-Lockstep + SECDED + PMP.
# Usage       : bash run_dc.sh
# ==============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OT_DIR="$(cd "$SCRIPT_DIR/../../../repositories/opentitan" && pwd)"
IBEX_DIR="$OT_DIR/hw/vendor/lowrisc_ibex/rtl"
PRIM_DIR="$OT_DIR/hw/ip/prim/rtl"
PRIM_GEN="$OT_DIR/hw/ip/prim_generic/rtl"
DV_UTILS="$OT_DIR/hw/dv/sv/dv_utils"

export PATH="$HOME/local/oss-cad-suite/bin:$PATH"
cd "$SCRIPT_DIR"
rm -rf "$SCRIPT_DIR/work_ot" "$SCRIPT_DIR/work_base"
mkdir -p "$SCRIPT_DIR/work_ot" "$SCRIPT_DIR/work_base"

sed 's/logic unused_scramble_inputs = /logic unused_scramble_inputs; assign unused_scramble_inputs = /' \
  "$IBEX_DIR/ibex_top.sv" > /tmp/ibex_top_dc_prep.sv

RTL_ARGS="-I$PRIM_DIR -I$IBEX_DIR -I$DV_UTILS $PRIM_DIR/prim_assert.sv $PRIM_DIR/prim_mubi_pkg.sv $PRIM_DIR/prim_cipher_pkg.sv $PRIM_DIR/prim_count_pkg.sv $PRIM_DIR/prim_secded_pkg.sv $PRIM_DIR/prim_util_pkg.sv $PRIM_GEN/prim_pkg.sv $PRIM_GEN/prim_ram_1p_pkg.sv $PRIM_GEN/prim_and2.sv $PRIM_GEN/prim_buf.sv $PRIM_GEN/prim_inv.sv $PRIM_GEN/prim_flop.sv $PRIM_GEN/prim_clock_gating.sv $PRIM_GEN/prim_clock_mux2.sv $PRIM_DIR/prim_count.sv $PRIM_DIR/prim_lfsr.sv $PRIM_DIR/prim_secded_inv_39_32_enc.sv $PRIM_DIR/prim_secded_inv_39_32_dec.sv $IBEX_DIR/ibex_pkg.sv $IBEX_DIR/ibex_cheriot_pkg.sv $IBEX_DIR/ibex_alu.sv $IBEX_DIR/ibex_branch_predict.sv $IBEX_DIR/ibex_compressed_decoder.sv $IBEX_DIR/ibex_controller.sv $IBEX_DIR/ibex_counter.sv $IBEX_DIR/ibex_cs_registers.sv $IBEX_DIR/ibex_csr.sv $IBEX_DIR/ibex_decoder.sv $IBEX_DIR/ibex_dummy_instr.sv $IBEX_DIR/ibex_ex_block.sv $IBEX_DIR/ibex_fetch_fifo.sv $IBEX_DIR/ibex_if_stage.sv $IBEX_DIR/ibex_id_stage.sv $IBEX_DIR/ibex_load_store_unit.sv $IBEX_DIR/ibex_multdiv_fast.sv $IBEX_DIR/ibex_multdiv_slow.sv $IBEX_DIR/ibex_pmp.sv $IBEX_DIR/ibex_prefetch_buffer.sv $IBEX_DIR/ibex_register_file_ff.sv $IBEX_DIR/ibex_wb_stage.sv $IBEX_DIR/ibex_cheriot_ex.sv $IBEX_DIR/ibex_trvk.sv $IBEX_DIR/ibex_core.sv $IBEX_DIR/ibex_lockstep.sv /tmp/ibex_top_dc_prep.sv"

yosys -m slang -q -p "
read_slang --ignore-assertions -D SYNTHESIS -D VERILATOR \
  -G SecureIbex=1 -G MemECC=1 -G PMPEnable=1 -G PMPNumRegions=16 $RTL_ARGS
hierarchy -top ibex_top
proc
opt_clean
write_verilog -noattr /tmp/opentitan_lockstep_dc.v
"

yosys -m slang -q -p "
read_slang --ignore-assertions -D SYNTHESIS -D VERILATOR \
  -G SecureIbex=0 -G MemECC=0 -G PMPEnable=0 $RTL_ARGS
hierarchy -top ibex_top
proc
opt_clean
write_verilog -noattr /tmp/opentitan_baseline_dc.v
"

cat > "$SCRIPT_DIR/synth_opentitan.tcl" <<EOF
set target_library "/usr/synopsys/SAED14_EDK/SAED14nm_EDK_STD_RVT/liberty/nldm/base/saed14rvt_base_tt0p8v25c.db"
set link_library [list "*" \$target_library]

# ------------------------------------------------------------------------------
# 1. OpenTitan Dual-Core Lockstep + MemECC + PMP (500 MHz = 2.0 ns)
# ------------------------------------------------------------------------------
define_design_lib work_ot -path ./work_ot
analyze -library work_ot -format verilog /tmp/opentitan_lockstep_dc.v
elaborate ibex_top -library work_ot
current_design ibex_top
link
create_clock -name clk_i -period 2.0 [get_ports clk_i]
set_input_delay 0.2 -clock clk_i [remove_from_collection [all_inputs] [get_ports clk_i]]
set_output_delay 0.2 -clock clk_i [all_outputs]
compile_ultra
report_area -hierarchy > "$SCRIPT_DIR/opentitan_area.rpt"
report_timing -max_paths 5 > "$SCRIPT_DIR/opentitan_timing.rpt"
report_power > "$SCRIPT_DIR/opentitan_power.rpt"
remove_design -all

# ------------------------------------------------------------------------------
# 2. Baseline Single-Core Ibex (SecureIbex=0, MemECC=0, PMPEnable=0, 500 MHz)
# ------------------------------------------------------------------------------
define_design_lib work_base -path ./work_base
analyze -library work_base -format verilog /tmp/opentitan_baseline_dc.v
elaborate ibex_top -library work_base
current_design ibex_top
link
create_clock -name clk_i -period 2.0 [get_ports clk_i]
set_input_delay 0.2 -clock clk_i [remove_from_collection [all_inputs] [get_ports clk_i]]
set_output_delay 0.2 -clock clk_i [all_outputs]
compile_ultra
report_area -hierarchy > "$SCRIPT_DIR/baseline_area.rpt"
report_timing -max_paths 5 > "$SCRIPT_DIR/baseline_timing.rpt"
report_power > "$SCRIPT_DIR/baseline_power.rpt"
quit
EOF

dc_shell -f "$SCRIPT_DIR/synth_opentitan.tcl" | tee "$SCRIPT_DIR/dc_shell.log"
