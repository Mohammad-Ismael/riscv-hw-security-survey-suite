module tb_caliptra_sha256;
  timeunit 1ns;
  timeprecision 1ps;
  import sha256_params_pkg::*;
  import sha256_reg_pkg::*;

  localparam logic [255:0] EXP_ABC_DIGEST =
      256'hba7816bf_8f01cfea_414140de_5dae2223_b00361a3_96177a9c_b410ff61_f20015ad;

  logic         clk;
  logic         reset_n;

  // Baseline sha256_core signals
  logic         core_zeroize;
  logic         core_init_cmd;
  logic         core_next_cmd;
  logic         core_mode;
  logic [511:0] core_block;
  logic         core_ready;
  logic [255:0] core_digest;
  logic         core_digest_valid;

  sha256_core dut_core (
    .clk          ( clk ),
    .reset_n      ( reset_n ),
    .zeroize      ( core_zeroize ),
    .init_cmd     ( core_init_cmd ),
    .next_cmd     ( core_next_cmd ),
    .mode         ( core_mode ),
    .block_msg    ( core_block ),
    .ready        ( core_ready ),
    .digest       ( core_digest ),
    .digest_valid ( core_digest_valid )
  );

  // Caliptra sha256_ctrl AHB-Lite RoT Subsystem signals
  logic [31:0] haddr_i;
  logic [31:0] hwdata_i;
  logic        hsel_i;
  logic        hwrite_i;
  logic        hready_i;
  logic [1:0]  htrans_i;
  logic [2:0]  hsize_i;
  logic        hresp_o;
  logic        hreadyout_o;
  logic [31:0] hrdata_o;
  logic        error_intr;
  logic        notif_intr;

  sha256_ctrl #(
    .AHB_DATA_WIDTH ( 32 ),
    .AHB_ADDR_WIDTH ( 32 )
  ) dut_ctrl (
    .clk                            ( clk ),
    .reset_n                        ( reset_n ),
    .cptra_pwrgood                  ( 1'b1 ),
    .haddr_i                        ( haddr_i ),
    .hwdata_i                       ( hwdata_i ),
    .hsel_i                         ( hsel_i ),
    .hwrite_i                       ( hwrite_i ),
    .hready_i                       ( hready_i ),
    .htrans_i                       ( htrans_i ),
    .hsize_i                        ( hsize_i ),
    .hresp_o                        ( hresp_o ),
    .hreadyout_o                    ( hreadyout_o ),
    .hrdata_o                       ( hrdata_o ),
    .error_intr                     ( error_intr ),
    .notif_intr                     ( notif_intr ),
    .debugUnlock_or_scan_mode_switch ( 1'b0 )
  );

  initial clk = 1'b0;
  always #2.5 clk = ~clk; // 200 MHz (5.0 ns)
  initial begin
    realtime start_ns;
    @(posedge clk);
    start_ns = $realtime;
    @(posedge clk);
    if ($realtime - start_ns != 5.0) $fatal(1,"Expected 5 ns clock");
    $display("[CLOCK] period=5 ns");
  end

  task automatic ahb_write(input logic [31:0] addr, input logic [31:0] data);
    @(posedge clk);
    hsel_i   <= 1'b1;
    hwrite_i <= 1'b1;
    htrans_i <= 2'b10; // NONSEQ
    hsize_i  <= 3'b010; // 32-bit
    haddr_i  <= addr;
    hready_i <= 1'b1;
    @(posedge clk);
    hsel_i   <= 1'b0;
    htrans_i <= 2'b00;
    hwdata_i <= data;
    @(posedge clk);
    while (!hreadyout_o) @(posedge clk);
    if (hresp_o !== 0) $fatal(1,"AHB error %h",addr);
  endtask

  task automatic ahb_read(input logic [31:0] addr, output logic [31:0] data);
    @(posedge clk);
    hsel_i   <= 1'b1;
    hwrite_i <= 1'b0;
    htrans_i <= 2'b10;
    hsize_i  <= 3'b010;
    haddr_i  <= addr;
    hready_i <= 1'b1;
    @(posedge clk);
    hsel_i   <= 1'b0;
    htrans_i <= 2'b00;
    @(posedge clk);
    while (!hreadyout_o) @(posedge clk);
    if (hresp_o !== 0) $fatal(1,"AHB error %h",addr);
    data = hrdata_o;
  endtask

  logic [31:0] rdata;
  logic [255:0] ahb_digest;
  int errors;
  initial #100000 $fatal(1,"timeout");
  int timeout;

  initial begin
    errors        = 0;
    reset_n       = 1'b0;
    core_zeroize  = 1'b0;
    core_init_cmd = 1'b0;
    core_next_cmd = 1'b0;
    core_mode     = 1'b1; // SHA-256
    core_block    = 512'd0;
    haddr_i       = 32'd0;
    hwdata_i      = 32'd0;
    hsel_i        = 1'b0;
    hwrite_i      = 1'b0;
    hready_i      = 1'b1;
    htrans_i      = 2'b00;
    hsize_i       = 3'b010;

    repeat (5) @(posedge clk);
    reset_n = 1'b1;
    repeat (2) @(posedge clk);

    // ------------------------------------------------------------------
    // TEST 1: Baseline sha256_core NIST FIPS 180-4 "abc" vector
    // ------------------------------------------------------------------
    $display("[TEST] 1. Baseline sha256_core NIST FIPS 180-4 'abc' vector");
    core_block = {32'h61626380, {14{32'h00000000}}, 32'h00000018};
    core_mode  = 1'b1;
    @(posedge clk);
    core_init_cmd <= 1'b1;
    @(posedge clk);
    core_init_cmd <= 1'b0;

    timeout = 0;
    while (!core_digest_valid && timeout < 120) begin
      @(posedge clk);
      timeout++;
    end
    $display("[OBSERVED] sha256_core digest_valid=%b after %0d cycles, digest=0x%064x",
             core_digest_valid, timeout, core_digest);
    if (timeout != 66 || !core_digest_valid || core_digest !== EXP_ABC_DIGEST) begin
      $display("[OBSERVED] MISMATCH: expected 0x%064x", EXP_ABC_DIGEST);
      errors++;
    end

    // ------------------------------------------------------------------
    // TEST 2: Hardware zeroize scrub on sha256_core
    // ------------------------------------------------------------------
    $display("[TEST] 2. Hardware zeroize scrub on sha256_core");
    @(posedge clk);
    core_zeroize <= 1'b1;
    @(posedge clk);
    core_zeroize <= 1'b0;
    @(posedge clk);
    $display("[OBSERVED] Post-zeroize digest=0x%064x ready=%b", core_digest, core_ready);
    if (core_ready !== 1 || core_digest_valid !== 0 || core_digest !== 256'd0) begin
      $display("[OBSERVED] Zeroize failed to clear digest!");
      errors++;
    end

    // ------------------------------------------------------------------
    // TEST 3: Full Caliptra sha256_ctrl AHB-Lite RoT Subsystem
    // ------------------------------------------------------------------
    $display("[TEST] 3. Caliptra sha256_ctrl AHB-Lite NAME0 + NIST 'abc' + ZEROIZE");
    ahb_read(32'h0000_0000, rdata);
    $display("[OBSERVED] SHA256_NAME0=0x%08x (expected 0x%08x)", rdata, SHA256_CORE_NAME0);
    if (rdata !== SHA256_CORE_NAME0) errors++;

    // Write padded "abc" block to SHA256_BLOCK[0..15] @ 0x80..0xBC
    ahb_write(32'h0000_0080, 32'h61626380);
    for (int w = 1; w < 15; w++) begin
      ahb_write(32'h0000_0080 + (w * 4), 32'h00000000);
    end
    ahb_write(32'h0000_00BC, 32'h00000018);

    // Trigger SHA256_CTRL @ 0x10: INIT=1 (bit 0), MODE=1 (bit 2) -> 0x5
    ahb_write(32'h0000_0010, 32'h0000_0005);

    timeout = 0;
    rdata   = 32'd0;
    while (((rdata & 32'h2) == 32'd0) && timeout < 120) begin
      ahb_read(32'h0000_0018, rdata);
      timeout++;
    end

    for (int d = 0; d < 8; d++) begin
      ahb_read(32'h0000_0100 + (d * 4), rdata);
      ahb_digest[255 - d*32 -: 32] = rdata;
    end
    $display("[OBSERVED] sha256_ctrl AHB digest=0x%064x (polls=%0d)", ahb_digest, timeout);
    if (timeout != 23 || ahb_digest !== EXP_ABC_DIGEST) begin
      $display("[OBSERVED] AHB digest MISMATCH: expected 0x%064x", EXP_ABC_DIGEST);
      errors++;
    end

    // Trigger hardware ZEROIZE bit (bit 3 -> 0x8) in SHA256_CTRL @ 0x10
    ahb_write(32'h0000_0010, 32'h0000_0008);
    for (int d=0; d<8; d++) begin
      ahb_read(32'h0000_0100 + d*4, rdata);
      $display("[OBSERVED] post-ZEROIZE DIGEST%0d=0x%08x", d, rdata);
      if (rdata !== 32'd0) errors++;
    end

    if (errors == 0) begin
      $display("[VERDICT] PASS: Caliptra sha256_core & AHB-Lite sha256_ctrl pass NIST FIPS 180-4 'abc' and hardware ZEROIZE scrub with 0 errors.");
    end else begin
      $display("[VERDICT] FAIL: %0d errors observed.", errors);
      $fatal(1, "Caliptra SHA256 verification failed");
    end
    $finish;
  end
endmodule
