`include "cheshire/typedef.svh"

module cheshire_top_pmp
  import cheshire_pkg::*;
#(
  parameter cheshire_cfg_t Cfg = make_pmp_cfg()
) (
  input  logic        clk_i,
  input  logic        rst_ni,
  input  logic        test_mode_i,
  input  logic [1:0]  boot_mode_i,
  input  logic        rtc_i,
  input  logic        jtag_tck_i,
  input  logic        jtag_trst_ni,
  input  logic        jtag_tms_i,
  input  logic        jtag_tdi_i,
  output logic        jtag_tdo_o,
  output logic        jtag_tdo_oe_o,
  output logic        uart_tx_o,
  input  logic        uart_rx_i,
  output logic        dbg_active_o,
  output logic        llc_aw_valid_o,
  output logic        llc_ar_valid_o
);
  function automatic cheshire_cfg_t make_pmp_cfg();
    cheshire_cfg_t cfg = DefaultCfg;
    cfg.Cva6NrPMPEntries = 32'd8;
    return cfg;
  endfunction

  `CHESHIRE_TYPEDEF_ALL(, Cfg)

  axi_llc_req_t llc_req;
  axi_llc_rsp_t llc_rsp;

  assign llc_rsp        = '0;
  assign llc_aw_valid_o = llc_req.aw_valid;
  assign llc_ar_valid_o = llc_req.ar_valid;

  cheshire_soc #(
    .Cfg               ( Cfg ),
    .ExtHartinfo       ( '0 ),
    .axi_ext_llc_req_t ( axi_llc_req_t ),
    .axi_ext_llc_rsp_t ( axi_llc_rsp_t ),
    .axi_ext_mst_req_t ( axi_mst_req_t ),
    .axi_ext_mst_rsp_t ( axi_mst_rsp_t ),
    .axi_ext_slv_req_t ( axi_slv_req_t ),
    .axi_ext_slv_rsp_t ( axi_slv_rsp_t ),
    .reg_ext_req_t     ( reg_req_t ),
    .reg_ext_rsp_t     ( reg_rsp_t )
  ) i_cheshire_soc (
    .clk_i              ( clk_i ),
    .rst_ni             ( rst_ni ),
    .test_mode_i        ( test_mode_i ),
    .boot_mode_i        ( boot_mode_i ),
    .rtc_i              ( rtc_i ),
    .axi_llc_mst_req_o  ( llc_req ),
    .axi_llc_mst_rsp_i  ( llc_rsp ),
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
    .dbg_active_o       ( dbg_active_o ),
    .dbg_ext_req_o      ( ),
    .dbg_ext_unavail_i  ( '0 ),
    .jtag_tck_i         ( jtag_tck_i ),
    .jtag_trst_ni       ( jtag_trst_ni ),
    .jtag_tms_i         ( jtag_tms_i ),
    .jtag_tdi_i         ( jtag_tdi_i ),
    .jtag_tdo_o         ( jtag_tdo_o ),
    .jtag_tdo_oe_o      ( jtag_tdo_oe_o ),
    .uart_tx_o          ( uart_tx_o ),
    .uart_rx_i          ( uart_rx_i ),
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
endmodule
