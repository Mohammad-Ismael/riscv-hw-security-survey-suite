`timescale 1ns/1ps

module tb_spearv;
  import ariane_pkg::*;
  import ariane_axi::*;

  logic clk_i = 1'b0;
  logic rst_ni = 1'b0;

  always #10.0 clk_i = ~clk_i; // 50 MHz (20.0 ns), matching SPEAR-V Genesys 2 evaluation

  ariane_axi::req_t  axi_req;
  ariane_axi::resp_t axi_resp;

  ariane #(
    .ArianeCfg(ariane_pkg::ArianeDefaultConfig)
  ) dut (
    .clk_i       (clk_i),
    .rst_ni      (rst_ni),
    .boot_addr_i (64'h0000_0000_8000_0000),
    .hart_id_i   (64'd0),
    .irq_i       (2'b00),
    .ipi_i       (1'b0),
    .time_irq_i  (1'b0),
    .debug_req_i (1'b0),
    .axi_req_o   (axi_req),
    .axi_resp_i  (axi_resp)
  );

  // Simple 64-bit AXI4 Slave Memory (32 KiB @ 0x8000_0000)
  localparam int MEM_WORDS = 4096;
  logic [63:0] mem [0:MEM_WORDS-1];

  // AXI Read State
  logic        rd_active;
  logic [63:0] rd_addr;
  logic [7:0]  rd_len;
  logic [3:0]  rd_id;

  // AXI Write State
  logic        aw_seen;
  logic [63:0] wr_addr;
  logic [3:0]  wr_id;
  logic        b_pending;

  assign axi_resp.ar_ready = !rd_active;
  assign axi_resp.r_valid  = rd_active;
  assign axi_resp.r.id     = rd_id;
  assign axi_resp.r.data   = (rd_addr[63:15] == 49'h10000) ? mem[rd_addr[14:3]] : 64'h0;
  assign axi_resp.r.resp   = 2'b00;
  assign axi_resp.r.last   = (rd_len == 8'd0);
  assign axi_resp.r.user   = '0;

  assign axi_resp.aw_ready = !aw_seen && !b_pending;
  assign axi_resp.w_ready  = aw_seen && !b_pending;
  assign axi_resp.b_valid  = b_pending;
  assign axi_resp.b.id     = wr_id;
  assign axi_resp.b.resp   = 2'b00;
  assign axi_resp.b.user   = '0;

  integer i;
  initial begin
    for (i = 0; i < MEM_WORDS; i = i + 1) mem[i] = 64'h00000013_00000013; // NOPs

    // RV64I + SPEAR-V Tagging CSR Test Program @ 0x8000_0000
    // 0x0000: auipc x10, 1         -> 0x00001517 (x10 = 0x8000_1000)
    // 0x0004: addi  x1, x0, 3      -> 0x00300093 (MTAG128)
    mem[0] = {32'h00300093, 32'h00001517};
    // 0x0008: csrrw x0, 0x067, x1  -> 0x06709073 (CSR_U_TAG_MODE = 3)
    // 0x000c: csrrs x2, 0x066, x0  -> 0x06602173 (x2 = CSR_U_TAG_SIZE = 128)
    mem[1] = {32'h06602173, 32'h06709073};
    // 0x0010: csrrs x3, 0x067, x0  -> 0x067021f3 (x3 = CSR_U_TAG_MODE = 3)
    // 0x0014: lui   x4, 0x10010    -> 0x10010237 (x4 = 0x1001_0000)
    mem[2] = {32'h10010237, 32'h067021f3};
    // 0x0018: csrrw x0, 0x068, x4  -> 0x06821073 (CSR_U_TAG_STORAGE_BASE)
    // 0x001c: csrrs x5, 0x068, x0  -> 0x068022f3 (x5 = 0x1001_0000)
    mem[3] = {32'h068022f3, 32'h06821073};
    // 0x0020: addi  x6, x0, 1      -> 0x00100313
    // 0x0024: csrrw x0, 0x075, x6  -> 0x07531073 (CSR_U_TAG_CONTROL = 1)
    mem[4] = {32'h07531073, 32'h00100313};
    // 0x0028: sd    x2, 0(x10)     -> 0x00253023 (mem[0x80001000] = 128)
    // 0x002c: sd    x3, 8(x10)     -> 0x00353423 (mem[0x80001008] = 3)
    mem[5] = {32'h00353423, 32'h00253023};
    // 0x0030: sd    x5, 16(x10)    -> 0x00553823 (mem[0x80001010] = 0x10010000)
    // 0x0034: addi  x7, x0, 0x5A   -> 0x05a00393
    mem[6] = {32'h05a00393, 32'h00553823};
    // 0x0038: sd    x7, 24(x10)    -> 0x00753c23 (mem[0x80001018] = 0x5a)
    // 0x003c: fence                -> 0x0ff0000f
    mem[7] = {32'h0ff0000f, 32'h00753c23};
    // 0x0040: jal   x0, 0          -> 0x0000006f
    mem[8] = {32'h00000013, 32'h0000006f};
  end

  always @(posedge clk_i or negedge rst_ni) begin
    if (!rst_ni) begin
      rd_active <= 1'b0;
      rd_addr   <= 64'd0;
      rd_len    <= 8'd0;
      rd_id     <= 4'd0;
      aw_seen   <= 1'b0;
      wr_addr   <= 64'd0;
      wr_id     <= 4'd0;
      b_pending <= 1'b0;
    end else begin
      if (!rd_active && axi_req.ar_valid) begin
        rd_active <= 1'b1;
        rd_addr   <= axi_req.ar.addr;
        rd_len    <= axi_req.ar.len;
        rd_id     <= axi_req.ar.id;
      end else if (rd_active && axi_req.r_ready) begin
        if (rd_len == 8'd0) begin
          rd_active <= 1'b0;
        end else begin
          rd_len  <= rd_len - 8'd1;
          rd_addr <= rd_addr + 64'd8;
        end
      end

      if (!aw_seen && !b_pending && axi_req.aw_valid) begin
        aw_seen <= 1'b1;
        wr_addr <= axi_req.aw.addr;
        wr_id   <= axi_req.aw.id;
      end
      if (aw_seen && !b_pending && axi_req.w_valid) begin
        if (wr_addr[63:15] == 49'h10000) begin
          for (int b = 0; b < 8; b++) begin
            if (axi_req.w.strb[b])
              mem[wr_addr[14:3]][b*8 +: 8] <= axi_req.w.data[b*8 +: 8];
          end
        end
        wr_addr <= wr_addr + 64'd8;
        if (axi_req.w.last) begin
          aw_seen   <= 1'b0;
          b_pending <= 1'b1;
        end
      end
      if (b_pending && axi_req.b_ready) begin
        b_pending <= 1'b0;
      end
    end
  end

  integer cycles;
  logic passed = 1'b0;
  initial begin
    $display("[TEST] SPEAR-V CVA6 (ariane) Memory-Tagging CSR & AXI Execution Test");
    rst_ni = 1'b0;
    repeat (10) @(posedge clk_i);
    rst_ni = 1'b1;

    for (cycles = 0; cycles < 3000; cycles = cycles + 1) begin
      @(posedge clk_i);
      // 0x8000_1018 is word index 515 (0x1018 / 8 = 515)
      if (mem[515] == 64'h0000_0000_0000_005a) begin
        $display("[OBSERVED] Completed in %0d cycles", cycles);
        $display("[OBSERVED] CSR_U_TAG_SIZE (0x066)         = %0d bits", mem[512]);
        $display("[OBSERVED] CSR_U_TAG_MODE (0x067)         = %0d (MTAG128)", mem[513]);
        $display("[OBSERVED] CSR_U_TAG_STORAGE_BASE (0x068) = 0x%016h", mem[514]);
        $display("[OBSERVED] Sentinel (0x8000_1018)         = 0x%016h", mem[515]);
        if (mem[512] == 64'd128 && mem[513] == 64'd3 && mem[514] == 64'h0000_0000_1001_0000) begin
          $display("[VERDICT] PASS: SPEAR-V CVA6 booted, configured MTAG128 CSRs, and wrote results via AXI.");
          passed = 1'b1;
        end else begin
          $display("[VERDICT] FAIL: CSR readback mismatch!");
          $fatal(1);
        end
        $finish;
        break;
      end
    end

    if (!passed) begin
      $display("[OBSERVED] Timeout after %0d cycles; mem[512]=0x%016h mem[515]=0x%016h",
               cycles, mem[512], mem[515]);
      $display("[VERDICT] FAIL: SPEAR-V CVA6 did not write completion sentinel in time.");
      $fatal(1);
    end
  end
endmodule
