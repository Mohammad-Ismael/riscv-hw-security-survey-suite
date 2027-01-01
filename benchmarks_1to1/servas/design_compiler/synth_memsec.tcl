set search_path ". $search_path"
set target_library "/usr/synopsys/SAED14_EDK/SAED14nm_EDK_STD_RVT/liberty/nldm/base/saed14rvt_base_tt0p8v25c.db"
set link_library "* $target_library"

set memsec_dir "$::env(SERVAS_REPO_DIR)/fpga/src/memsec"
set out_dir    $::env(SERVAS_OUT_DIR)

define_design_lib WORK -path $out_dir/work_memsec

set pkg_files [list \
  "$memsec_dir/hdl/memsec_config.vhd" \
  "$memsec_dir/hdl/memsec_pkg.vhd" \
  "$memsec_dir/hdl/memsec_functions.vhd" \
  "$memsec_dir/hdl/crypto/keccak/keccak_package.vhd" \
]

set vhd_files [list \
  "$memsec_dir/hdl/crypto/keccak/keccak_round_iota.vhd" \
  "$memsec_dir/hdl/crypto/keccak/keccak_round_counter.vhd" \
  "$memsec_dir/hdl/crypto/keccak/keccak_register.vhd" \
  "$memsec_dir/hdl/crypto/keccak/keccak_state.vhd" \
  "$memsec_dir/hdl/crypto/keccak/keccak_round_parallel_theta.vhd" \
  "$memsec_dir/hdl/crypto/keccak/keccak_round_parallel_rho.vhd" \
  "$memsec_dir/hdl/crypto/keccak/keccak_round_parallel_pi.vhd" \
  "$memsec_dir/hdl/crypto/keccak/keccak_round_parallel_chi.vhd" \
  "$memsec_dir/hdl/crypto/keccak/keccak_round_parallel.vhd" \
  "$memsec_dir/hdl/crypto/keccak/keccak_parallel_datapath.vhd" \
  "$memsec_dir/hdl/crypto/keccak/keccak_parallel_control.vhd" \
  "$memsec_dir/hdl/crypto/keccak/keccak_parallel.vhd" \
  "$memsec_dir/hdl/crypto/ascon/ascon_fast_core.vhdl" \
  "$memsec_dir/hdl/crypto/ascon/ascon_mac.vhdl" \
  "$memsec_dir/hdl/framework/util/data_dispatcher.vhd" \
  "$memsec_dir/hdl/framework/util/deserialization.vhd" \
  "$memsec_dir/hdl/framework/util/fifo.vhd" \
  "$memsec_dir/hdl/framework/util/pipeline_guard.vhd" \
  "$memsec_dir/hdl/framework/util/prng.vhd" \
  "$memsec_dir/hdl/framework/util/rate_converter.vhd" \
  "$memsec_dir/hdl/framework/util/ready_synchronizer.vhd" \
  "$memsec_dir/hdl/framework/util/register_stage.vhd" \
  "$memsec_dir/hdl/framework/util/register_stage_fifo.vhd" \
  "$memsec_dir/hdl/framework/util/serialization.vhd" \
  "$memsec_dir/hdl/framework/util/valid_dispatcher.vhd" \
  "$out_dir/xilinx_TDP_RAM_blackbox.vhd" \
  "$memsec_dir/hdl/framework/util/xilinx_TDP_RAM_synchronized.vhd" \
  "$memsec_dir/hdl/framework/axi/simple_RAM.vhd" \
  "$memsec_dir/hdl/framework/axi/axi_deserialization.vhd" \
  "$memsec_dir/hdl/framework/axi/cpu_read_responder.vhd" \
  "$memsec_dir/hdl/framework/axi/cpu_request_modifier.vhd" \
  "$memsec_dir/hdl/framework/axi/cpu_write_data.vhd" \
  "$memsec_dir/hdl/framework/axi/memory_read_fetcher.vhd" \
  "$memsec_dir/hdl/framework/axi/memory_read_issuer.vhd" \
  "$memsec_dir/hdl/framework/axi/memory_to_cpu_write_responder.vhd" \
  "$memsec_dir/hdl/framework/axi/memory_write_data.vhd" \
  "$memsec_dir/hdl/framework/axi/memory_write_issuer.vhd" \
  "$memsec_dir/hdl/framework/metadata/key_updater.vhd" \
  "$memsec_dir/hdl/framework/metadata/node_cache.vhd" \
  "$memsec_dir/hdl/framework/metadata/node_cache_read_fetcher.vhd" \
  "$memsec_dir/hdl/framework/metadata/node_cache_read_issuer.vhd" \
  "$memsec_dir/hdl/framework/metadata/node_cache_writer.vhd" \
  "$memsec_dir/hdl/framework/metadata/nonce_increment.vhd" \
  "$memsec_dir/hdl/framework/metadata/secure_root.vhd" \
  "$memsec_dir/hdl/framework/metadata/stream_metadata_injector.vhd" \
  "$memsec_dir/hdl/framework/metadata/stream_metadata_modifier.vhd" \
  "$memsec_dir/hdl/framework/metadata/stream_nonce_incrementer.vhd" \
  "$memsec_dir/hdl/framework/metadata/stream_treedata_modifier.vhd" \
  "$memsec_dir/hdl/framework/stream/crypto/stream_ascon.vhd" \
  "$memsec_dir/hdl/framework/stream/request_modification/stream_crypto_request_modifier.vhd" \
  "$memsec_dir/hdl/framework/stream/request_modification/stream_request_extractor.vhd" \
  "$memsec_dir/hdl/framework/stream/request_modification/stream_request_splitter.vhd" \
  "$memsec_dir/hdl/framework/stream/request_modification/stream_tree_request_generator.vhd" \
  "$memsec_dir/hdl/framework/stream/stream_axi_wrap_burst_cache.vhd" \
  "$memsec_dir/hdl/framework/stream/stream_beat_remover.vhd" \
  "$memsec_dir/hdl/framework/stream/stream_data_block_filter.vhd" \
  "$memsec_dir/hdl/framework/stream/stream_data_filter_to_stdlogic.vhd" \
  "$memsec_dir/hdl/framework/stream/stream_data_modifier.vhd" \
  "$memsec_dir/hdl/framework/stream/stream_fifo.vhd" \
  "$memsec_dir/hdl/framework/stream/stream_multi_register_stage.vhd" \
  "$memsec_dir/hdl/framework/stream/stream_ready_synchronizer.vhd" \
  "$memsec_dir/hdl/framework/stream/stream_register_stage.vhd" \
  "$memsec_dir/hdl/framework/stream/stream_register_stage_fifo.vhd" \
  "$memsec_dir/hdl/framework/stream/stream_request_zero_initializer.vhd" \
  "$memsec_dir/hdl/framework/stream/stream_scheduler.vhd" \
  "$memsec_dir/hdl/top/memsec_tectree_ascon.vhd" \
]

analyze -format vhdl $pkg_files
# Multi-pass VHDL dependency resolution for entity/architecture files
for {set pass 0} {$pass < 4} {incr pass} {
  foreach f $vhd_files {
    catch { analyze -format vhdl $f }
  }
}
analyze -format vhdl $vhd_files
elaborate memsec_tectree_ascon -parameters "C_S_AXI_ID_WIDTH=4, C_S_AXI_DATA_WIDTH=64, C_S_AXI_ADDR_WIDTH=64, C_S_AXI_AWUSER_WIDTH=134, C_S_AXI_ARUSER_WIDTH=134, C_S_AXI_WUSER_WIDTH=134, C_S_AXI_RUSER_WIDTH=134, C_S_AXI_BUSER_WIDTH=134, C_M_AXI_ID_WIDTH=4, C_M_AXI_ADDR_WIDTH=64, C_M_AXI_DATA_WIDTH=64, C_M_AXI_AWUSER_WIDTH=134, C_M_AXI_ARUSER_WIDTH=134, C_M_AXI_WUSER_WIDTH=134, C_M_AXI_RUSER_WIDTH=134, C_M_AXI_BUSER_WIDTH=134, TREE_ARITY=4, TREE_ROOTS=4, TREE_NODE_CACHE_SIZE=1024, DATA_BLOCK_SIZE=64"
# Parameterized elaboration may create a specialized design name.
# Keep the current design selected by elaborate and require a successful link.
if {![string match "memsec_tectree_ascon*" [get_object_name [current_design]]]} {
  puts "Error: Unexpected MEMSEC top after elaboration"
  exit 1
}
set_dont_touch [get_designs *xilinx_TDP_RAM*]
if {![link]} {
  puts "Error: MEMSEC link failed, skipping synthesis"
  exit 1
}

# 50 MHz (20.0 ns) constraint matching Servas! KC705 FPGA evaluation
create_clock -name clk -period 20.0 [get_ports s_axi_aclk]
set_input_delay  6.0 -clock clk [remove_from_collection [all_inputs] [get_ports s_axi_aclk]]
set_output_delay 6.0 -clock clk [all_outputs]

compile_ultra -no_autoungroup

report_area -hierarchy > "$out_dir/memsec_area_hier.rpt"
report_timing -max_paths 5 > "$out_dir/memsec_timing.rpt"
report_power > "$out_dir/memsec_power.rpt"

quit
