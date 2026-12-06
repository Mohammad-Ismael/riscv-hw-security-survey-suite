set target_library "/usr/synopsys/SAED14_EDK/SAED14nm_EDK_STD_RVT/liberty/nldm/base/saed14rvt_base_tt0p8v25c.db"
set link_library "* $target_library"
set REPO_DIR $env(CHERIOT_REPO_DIR)
set BASE_DIR $env(CHERIOT_BASE_DIR)
set OUT_DIR  $env(CHERIOT_OUT_DIR)

set_app_var search_path [list . \
  "$REPO_DIR/rtl" \
  "$REPO_DIR/vendor/lowrisc_ip/ip/prim/rtl" \
  "$REPO_DIR/vendor/lowrisc_ip/dv/sv/dv_utils"]

define_design_lib WORK -path "$OUT_DIR/work"

set sv_files [list \
  "$REPO_DIR/vendor/lowrisc_ip/ip/prim/rtl/prim_ram_1p_pkg.sv" \
  "$REPO_DIR/vendor/lowrisc_ip/ip/prim/rtl/prim_secded_pkg.sv" \
  "$REPO_DIR/vendor/lowrisc_ip/ip/prim/rtl/prim_util_pkg.sv" \
  "$REPO_DIR/vendor/lowrisc_ip/ip/prim/rtl/prim_cipher_pkg.sv" \
  "$REPO_DIR/vendor/lowrisc_ip/ip/prim_generic/rtl/prim_generic_buf.sv" \
  "$REPO_DIR/vendor/lowrisc_ip/ip/prim_generic/rtl/prim_generic_flop.sv" \
  "$REPO_DIR/vendor/lowrisc_ip/ip/prim_generic/rtl/prim_generic_clock_gating.sv" \
  "$REPO_DIR/vendor/lowrisc_ip/ip/prim_generic/rtl/prim_generic_clock_mux2.sv" \
  "$BASE_DIR/prim_wrappers.sv" \
  "$REPO_DIR/rtl/ibex_pkg.sv" \
  "$REPO_DIR/rtl/cheri_pkg.sv" \
  "$REPO_DIR/rtl/cheri_decoder.sv" \
  "$REPO_DIR/rtl/cheri_ex.sv" \
  "$REPO_DIR/rtl/cheri_tbre.sv" \
  "$REPO_DIR/rtl/cheri_stkz.sv" \
  "$REPO_DIR/rtl/cheri_tbre_wrapper.sv" \
  "$REPO_DIR/rtl/cheri_trvk_stage.sv" \
  "$REPO_DIR/rtl/cheri_regfile.sv" \
  "$REPO_DIR/rtl/ibex_alu.sv" \
  "$REPO_DIR/rtl/ibex_branch_predict.sv" \
  "$REPO_DIR/rtl/ibex_compressed_decoder.sv" \
  "$REPO_DIR/rtl/ibex_controller.sv" \
  "$REPO_DIR/rtl/ibex_cs_registers.sv" \
  "$REPO_DIR/rtl/ibex_csr.sv" \
  "$REPO_DIR/rtl/ibex_counter.sv" \
  "$REPO_DIR/rtl/ibex_decoder.sv" \
  "$REPO_DIR/rtl/ibex_ex_block.sv" \
  "$REPO_DIR/rtl/ibex_fetch_fifo.sv" \
  "$REPO_DIR/rtl/ibex_id_stage.sv" \
  "$REPO_DIR/rtl/ibex_if_stage.sv" \
  "$REPO_DIR/rtl/ibex_load_store_unit.sv" \
  "$REPO_DIR/rtl/ibex_multdiv_fast.sv" \
  "$REPO_DIR/rtl/ibex_multdiv_slow.sv" \
  "$REPO_DIR/rtl/ibex_prefetch_buffer.sv" \
  "$REPO_DIR/rtl/ibex_pmp.sv" \
  "$REPO_DIR/rtl/ibex_wb_stage.sv" \
  "$REPO_DIR/rtl/ibex_dummy_instr.sv" \
  "$REPO_DIR/rtl/ibex_register_file_ff.sv" \
  "$REPO_DIR/rtl/ibex_core.sv" \
  "$REPO_DIR/rtl/ibexc_top.sv" \
  "$OUT_DIR/cheriot_top.sv" \
]

analyze -format sverilog -define {SYNTHESIS XCELIUM RV32M=ibex_pkg::RV32MFast} $sv_files
elaborate cheriot_top
current_design cheriot_top
link

# 300 MHz (3.33 ns) constraint matching CHERIoT Paper Table 2
create_clock -name clk -period 3.33 [get_ports clk_i]
set_input_delay  1.00 -clock clk [remove_from_collection [all_inputs] [get_ports clk_i]]
set_output_delay 1.00 -clock clk [all_outputs]

compile_ultra -no_autoungroup

report_area -hierarchy > "$OUT_DIR/area_hier.rpt"
report_timing -max_paths 5 > "$OUT_DIR/timing.rpt"
report_power > "$OUT_DIR/power.rpt"
report_reference > "$OUT_DIR/reference.rpt"
exit
