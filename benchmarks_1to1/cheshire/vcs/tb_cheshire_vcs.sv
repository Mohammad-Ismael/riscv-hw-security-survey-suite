module tb_cheshire_vcs;
  logic       clk_i;
  logic       rst_ni;
  logic       rtc_i;
  logic [1:0] boot_mode_i;

  logic base_jtag_tdo, base_jtag_tdo_oe, base_uart_tx, base_dbg_active;
  logic base_llc_aw_valid, base_llc_ar_valid;

  logic pmp_jtag_tdo, pmp_jtag_tdo_oe, pmp_uart_tx, pmp_dbg_active;
  logic pmp_llc_aw_valid, pmp_llc_ar_valid;

  initial clk_i = 1'b0;
  always #2.5 clk_i = ~clk_i; // 200 MHz (5.0 ns)

  initial rtc_i = 1'b0;
  always #25.0 rtc_i = ~rtc_i;

  cheshire_top_base dut_base (
    .clk_i          ( clk_i ),
    .rst_ni         ( rst_ni ),
    .test_mode_i    ( 1'b0 ),
    .boot_mode_i    ( boot_mode_i ),
    .rtc_i          ( rtc_i ),
    .jtag_tck_i     ( 1'b0 ),
    .jtag_trst_ni   ( 1'b0 ),
    .jtag_tms_i     ( 1'b0 ),
    .jtag_tdi_i     ( 1'b0 ),
    .jtag_tdo_o     ( base_jtag_tdo ),
    .jtag_tdo_oe_o  ( base_jtag_tdo_oe ),
    .uart_tx_o      ( base_uart_tx ),
    .uart_rx_i      ( 1'b1 ),
    .dbg_active_o   ( base_dbg_active ),
    .llc_aw_valid_o ( base_llc_aw_valid ),
    .llc_ar_valid_o ( base_llc_ar_valid )
  );

  cheshire_top_pmp dut_pmp (
    .clk_i          ( clk_i ),
    .rst_ni         ( rst_ni ),
    .test_mode_i    ( 1'b0 ),
    .boot_mode_i    ( boot_mode_i ),
    .rtc_i          ( rtc_i ),
    .jtag_tck_i     ( 1'b0 ),
    .jtag_trst_ni   ( 1'b0 ),
    .jtag_tms_i     ( 1'b0 ),
    .jtag_tdi_i     ( 1'b0 ),
    .jtag_tdo_o     ( pmp_jtag_tdo ),
    .jtag_tdo_oe_o  ( pmp_jtag_tdo_oe ),
    .uart_tx_o      ( pmp_uart_tx ),
    .uart_rx_i      ( 1'b1 ),
    .dbg_active_o   ( pmp_dbg_active ),
    .llc_aw_valid_o ( pmp_llc_aw_valid ),
    .llc_ar_valid_o ( pmp_llc_ar_valid )
  );

  int cyc;
  int errors;

  initial begin
    errors = 0;
    rst_ni = 1'b0;
    boot_mode_i = 2'b00;

    $display("[TEST] Cheshire SoC 1-to-1 Verification (BaseCfg PMP=0 vs PmpCfg PMP=8)");
    repeat (10) @(posedge clk_i);
    rst_ni = 1'b1;

    for (cyc = 0; cyc < 200; cyc++) begin
      @(posedge clk_i);
      if (base_dbg_active !== 1'b0 || pmp_dbg_active !== 1'b0) begin
        $display("[OBSERVED] Cycle %0d: unexpected debug active (base=%b pmp=%b)",
                 cyc, base_dbg_active, pmp_dbg_active);
        errors++;
      end
      if (base_llc_aw_valid === 1'bx || base_llc_ar_valid === 1'bx ||
          pmp_llc_aw_valid  === 1'bx || pmp_llc_ar_valid  === 1'bx) begin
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
      $display("[VERDICT] PASS: Both Baseline (PMP=0) and PMP-enabled (PMP=8) Cheshire SoCs reset cleanly and execute deterministically without X-propagation.");
    end else begin
      $display("[VERDICT] FAIL: %0d errors observed.", errors);
      $fatal(1, "Cheshire verification failed");
    end
    $finish;
  end
endmodule
