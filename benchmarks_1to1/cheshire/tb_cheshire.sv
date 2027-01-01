`include "cheshire/typedef.svh"

package cheshire_pmp_pkg;
  import cheshire_pkg::*;

  function automatic cheshire_cfg_t make_pmp_cfg();
    cheshire_cfg_t cfg = DefaultCfg;
    cfg.Cva6NrPMPEntries = 32'd8;
    return cfg;
  endfunction

  localparam cheshire_cfg_t BaseCfg = DefaultCfg;
  localparam cheshire_cfg_t PmpCfg  = make_pmp_cfg();
endpackage

module tb_cheshire;
  timeunit 1ns;
  timeprecision 1ps;
  import cheshire_pkg::*;
  import cheshire_pmp_pkg::*;

  `CHESHIRE_TYPEDEF_ALL(, BaseCfg)

  logic       clk_i;
  logic       rst_ni;
  logic       rtc_i;
  logic [1:0] boot_mode_i;

  axi_llc_req_t base_llc_req, pmp_llc_req;
  axi_llc_rsp_t base_llc_rsp, pmp_llc_rsp;

  logic base_uart_tx, pmp_uart_tx;
  logic base_dbg_active, pmp_dbg_active;
  logic base_jtag_tdo, pmp_jtag_tdo;

  initial clk_i = 1'b0;
  always #2.5 clk_i = ~clk_i; // 200 MHz (5.0 ns)

  initial begin
    realtime start_ns;
    @(posedge clk_i);
    start_ns = $realtime;
    @(posedge clk_i);
    if ($realtime - start_ns != 5.0)
      $fatal(1, "Expected a 5 ns clock period");
    $display("[CLOCK] period=5 ns");
  end

  initial rtc_i = 1'b0;
  always #25.0 rtc_i = ~rtc_i;

  assign base_llc_rsp = '0;
  assign pmp_llc_rsp  = '0;

  cheshire_soc #(
    .Cfg               ( BaseCfg ),
    .ExtHartinfo       ( '0 ),
    .axi_ext_llc_req_t ( axi_llc_req_t ),
    .axi_ext_llc_rsp_t ( axi_llc_rsp_t ),
    .axi_ext_mst_req_t ( axi_mst_req_t ),
    .axi_ext_mst_rsp_t ( axi_mst_rsp_t ),
    .axi_ext_slv_req_t ( axi_slv_req_t ),
    .axi_ext_slv_rsp_t ( axi_slv_rsp_t ),
    .reg_ext_req_t     ( reg_req_t ),
    .reg_ext_rsp_t     ( reg_rsp_t )
  ) dut_base (
    .clk_i              ( clk_i ),
    .rst_ni             ( rst_ni ),
    .test_mode_i        ( 1'b0 ),
    .boot_mode_i        ( boot_mode_i ),
    .rtc_i              ( rtc_i ),
    .axi_llc_mst_req_o  ( base_llc_req ),
    .axi_llc_mst_rsp_i  ( base_llc_rsp ),
    .axi_ext_mst_req_i  ( '0 ),
    .axi_ext_mst_rsp_o  ( ),
    .axi_ext_slv_req_o  ( ),
    .axi_ext_slv_rsp_i  ( '0 ),
    .reg_ext_slv_req_o  ( ),
    .reg_ext_slv_rsp_i  ( '0 ),
    .intr_ext_i         ( '0 ),
    .intr_ext_o         ( ),
    .xeip_ext_o         ( ),
    .mtip_ext_o         ( ),
    .msip_ext_o         ( ),
    .dbg_active_o       ( base_dbg_active ),
    .dbg_ext_req_o      ( ),
    .dbg_ext_unavail_i  ( '0 ),
    .jtag_tck_i         ( 1'b0 ),
    .jtag_trst_ni       ( 1'b0 ),
    .jtag_tms_i         ( 1'b0 ),
    .jtag_tdi_i         ( 1'b0 ),
    .jtag_tdo_o         ( base_jtag_tdo ),
    .jtag_tdo_oe_o      ( ),
    .uart_tx_o          ( base_uart_tx ),
    .uart_rx_i          ( 1'b1 ),
    .uart_rts_no        ( ),
    .uart_dtr_no        ( ),
    .uart_cts_ni        ( 1'b0 ),
    .uart_dsr_ni        ( 1'b0 ),
    .uart_dcd_ni        ( 1'b0 ),
    .uart_rin_ni        ( 1'b0 ),
    .i2c_sda_o          ( ),
    .i2c_sda_i          ( 1'b1 ),
    .i2c_sda_en_o       ( ),
    .i2c_scl_o          ( ),
    .i2c_scl_i          ( 1'b1 ),
    .i2c_scl_en_o       ( ),
    .spih_sck_o         ( ),
    .spih_sck_en_o      ( ),
    .spih_csb_o         ( ),
    .spih_csb_en_o      ( ),
    .spih_sd_o          ( ),
    .spih_sd_en_o       ( ),
    .spih_sd_i          ( 4'h0 ),
    .gpio_i             ( 32'h0 ),
    .gpio_o             ( ),
    .gpio_en_o          ( ),
    .slink_rcv_clk_i    ( '0 ),
    .slink_rcv_clk_o    ( ),
    .slink_i            ( '0 ),
    .slink_o            ( ),
    .vga_hsync_o        ( ),
    .vga_vsync_o        ( ),
    .vga_red_o          ( ),
    .vga_green_o        ( ),
    .vga_blue_o         ( ),
    .usb_clk_i          ( 1'b0 ),
    .usb_rst_ni         ( 1'b1 ),
    .usb_dm_i           ( '0 ),
    .usb_dm_o           ( ),
    .usb_dm_oe_o        ( ),
    .usb_dp_i           ( '0 ),
    .usb_dp_o           ( ),
    .usb_dp_oe_o        ( )
  );

  cheshire_soc #(
    .Cfg               ( PmpCfg ),
    .ExtHartinfo       ( '0 ),
    .axi_ext_llc_req_t ( axi_llc_req_t ),
    .axi_ext_llc_rsp_t ( axi_llc_rsp_t ),
    .axi_ext_mst_req_t ( axi_mst_req_t ),
    .axi_ext_mst_rsp_t ( axi_mst_rsp_t ),
    .axi_ext_slv_req_t ( axi_slv_req_t ),
    .axi_ext_slv_rsp_t ( axi_slv_rsp_t ),
    .reg_ext_req_t     ( reg_req_t ),
    .reg_ext_rsp_t     ( reg_rsp_t )
  ) dut_pmp (
    .clk_i              ( clk_i ),
    .rst_ni             ( rst_ni ),
    .test_mode_i        ( 1'b0 ),
    .boot_mode_i        ( boot_mode_i ),
    .rtc_i              ( rtc_i ),
    .axi_llc_mst_req_o  ( pmp_llc_req ),
    .axi_llc_mst_rsp_i  ( pmp_llc_rsp ),
    .axi_ext_mst_req_i  ( '0 ),
    .axi_ext_mst_rsp_o  ( ),
    .axi_ext_slv_req_o  ( ),
    .axi_ext_slv_rsp_i  ( '0 ),
    .reg_ext_slv_req_o  ( ),
    .reg_ext_slv_rsp_i  ( '0 ),
    .intr_ext_i         ( '0 ),
    .intr_ext_o         ( ),
    .xeip_ext_o         ( ),
    .mtip_ext_o         ( ),
    .msip_ext_o         ( ),
    .dbg_active_o       ( pmp_dbg_active ),
    .dbg_ext_req_o      ( ),
    .dbg_ext_unavail_i  ( '0 ),
    .jtag_tck_i         ( 1'b0 ),
    .jtag_trst_ni       ( 1'b0 ),
    .jtag_tms_i         ( 1'b0 ),
    .jtag_tdi_i         ( 1'b0 ),
    .jtag_tdo_o         ( pmp_jtag_tdo ),
    .jtag_tdo_oe_o      ( ),
    .uart_tx_o          ( pmp_uart_tx ),
    .uart_rx_i          ( 1'b1 ),
    .uart_rts_no        ( ),
    .uart_dtr_no        ( ),
    .uart_cts_ni        ( 1'b0 ),
    .uart_dsr_ni        ( 1'b0 ),
    .uart_dcd_ni        ( 1'b0 ),
    .uart_rin_ni        ( 1'b0 ),
    .i2c_sda_o          ( ),
    .i2c_sda_i          ( 1'b1 ),
    .i2c_sda_en_o       ( ),
    .i2c_scl_o          ( ),
    .i2c_scl_i          ( 1'b1 ),
    .i2c_scl_en_o       ( ),
    .spih_sck_o         ( ),
    .spih_sck_en_o      ( ),
    .spih_csb_o         ( ),
    .spih_csb_en_o      ( ),
    .spih_sd_o          ( ),
    .spih_sd_en_o       ( ),
    .spih_sd_i          ( 4'h0 ),
    .gpio_i             ( 32'h0 ),
    .gpio_o             ( ),
    .gpio_en_o          ( ),
    .slink_rcv_clk_i    ( '0 ),
    .slink_rcv_clk_o    ( ),
    .slink_i            ( '0 ),
    .slink_o            ( ),
    .vga_hsync_o        ( ),
    .vga_vsync_o        ( ),
    .vga_red_o          ( ),
    .vga_green_o        ( ),
    .vga_blue_o         ( ),
    .usb_clk_i          ( 1'b0 ),
    .usb_rst_ni         ( 1'b1 ),
    .usb_dm_i           ( '0 ),
    .usb_dm_o           ( ),
    .usb_dm_oe_o        ( ),
    .usb_dp_i           ( '0 ),
    .usb_dp_o           ( ),
    .usb_dp_oe_o        ( )
  );

  int cyc;
  int errors;

  initial begin
    errors = 0;
    rst_ni = 1'b0;
    boot_mode_i = 2'b00;

    $display("[TEST] Cheshire reset window (BaseCfg PMP=0 vs PmpCfg PMP=8)");
    repeat (10) @(posedge clk_i);
    rst_ni = 1'b1;

    for (cyc = 0; cyc < 200; cyc++) begin
      @(posedge clk_i);
      if (base_dbg_active !== 1'b0 || pmp_dbg_active !== 1'b0) begin
        $display("[OBSERVED] Cycle %0d: unexpected debug active (base=%b pmp=%b)",
                 cyc, base_dbg_active, pmp_dbg_active);
        errors++;
      end
      if (base_llc_req.aw_valid === 1'bx || base_llc_req.ar_valid === 1'bx ||
          pmp_llc_req.aw_valid  === 1'bx || pmp_llc_req.ar_valid  === 1'bx) begin
        $display("[OBSERVED] Cycle %0d: X detected on AXI LLC request", cyc);
        errors++;
      end
      if (base_uart_tx === 1'bx || pmp_uart_tx === 1'bx) begin
        $display("[OBSERVED] Cycle %0d: X detected on UART TX", cyc);
        errors++;
      end
    end

    $display("[OBSERVED] Completed 200 post-reset cycles: base_dbg=%b pmp_dbg=%b base_uart=%b pmp_uart=%b errors=%0d",
             base_dbg_active, pmp_dbg_active, base_uart_tx, pmp_uart_tx, errors);

    if (errors == 0) begin
      $display("[VERDICT] PASS: Both SoC configurations met the sampled reset-window checks.");
    end else begin
      $display("[VERDICT] FAIL: %0d errors observed.", errors);
      $fatal(1, "Cheshire verification failed");
    end
    $finish;
  end
endmodule
