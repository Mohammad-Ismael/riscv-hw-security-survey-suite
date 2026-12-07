set target_library "/usr/synopsys/SAED14_EDK/SAED14nm_EDK_STD_RVT/liberty/nldm/base/saed14rvt_base_tt0p8v25c.db"
set link_library "* $target_library"
set PUF_DIR $env(FTRSE_PUF_DIR)
set OUT_DIR $env(FTRSE_OUT_DIR)

define_design_lib WORK -path "$OUT_DIR/work_puf_wrapper"

set v_files [list \
  "$PUF_DIR/Demux.v" \
  "$PUF_DIR/Mux_N.v" \
  "$PUF_DIR/LFSR.v" \
  "$PUF_DIR/DECODER_256.v" \
  "$PUF_DIR/Decoder_ECC.v" \
  "$PUF_DIR/PUF_Controller.v" \
  "$PUF_DIR/PUF_Datapath.v" \
  "$PUF_DIR/Top.v" \
  "$PUF_DIR/PUF_wrapper.v" \
]

analyze -format verilog $v_files
elaborate PUF_wrapper
current_design PUF_wrapper
link

create_clock -name clk -period 10.0 [get_ports S_AXI_ACLK]
set_input_delay  3.0 -clock clk [remove_from_collection [all_inputs] [get_ports S_AXI_ACLK]]
set_output_delay 3.0 -clock clk [all_outputs]

compile_ultra -no_autoungroup

report_area -hierarchy > "$OUT_DIR/area_puf_wrapper_hier.rpt"
report_timing -max_paths 5 > "$OUT_DIR/timing_puf_wrapper.rpt"
report_power > "$OUT_DIR/power_puf_wrapper.rpt"
report_reference > "$OUT_DIR/reference_puf_wrapper.rpt"
exit
