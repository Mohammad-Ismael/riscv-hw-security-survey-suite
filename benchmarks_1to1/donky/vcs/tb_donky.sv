`timescale 1ns/1ps

module tb_donky;
  import ariane_pkg::*;
  import ariane_axi::*;

  logic clk = 1'b0;
  logic rst_n = 1'b0;
  always #5 clk = ~clk;

  ariane_axi::req_t  axi_req;
  ariane_axi::resp_t axi_resp;

  ariane u_dut (
    .clk_i       (clk),
    .rst_ni      (rst_n),
    .boot_addr_i (64'h0000_0000_8000_0000),
    .hart_id_i   (64'h0),
    .irq_i       (2'b00),
    .ipi_i       (1'b0),
    .time_irq_i  (1'b0),
    .debug_req_i (1'b0),
    .axi_req_o   (axi_req),
    .axi_resp_i  (axi_resp)
  );

  logic [63:0] mem [0:15];
  logic        ar_active;
  logic [63:0] ar_addr;
  logic [7:0]  ar_len;
  logic [3:0]  ar_id;
  logic [7:0]  ar_beat;

  logic        aw_active;
  logic [63:0] aw_addr;
  logic [3:0]  aw_id;
  logic        w_done;
  logic        b_pending;

  int          ar_count;
  int          aw_count;
  logic [63:0] written_dkru;

  initial begin
    for (int i = 0; i < 16; i++) mem[i] = 64'h00000013_00000013;
    // 0x80000000: addi x2, x0, 5 ; csrrw x0, 0x046, x2
    mem[0] = {32'h04611073, 32'h00500113};
    // 0x80000008: csrrs x3, 0x046, x0 ; lui x4, 0x10
    mem[1] = {32'h00010237, 32'h046021f3};
    // 0x80000010: sd x3, 0(x4) ; jal x0, 0
    mem[2] = {32'h0000006f, 32'h00323023};
  end

  logic [63:0] raddr;
  always_comb begin
    axi_resp = '0;
    axi_resp.aw_ready = (!aw_active && !b_pending);
    axi_resp.w_ready  = (aw_active && !w_done);
    axi_resp.b_valid  = b_pending;
    axi_resp.b.id     = aw_id;
    axi_resp.b.resp   = 2'b00;

    axi_resp.ar_ready = !ar_active;
    axi_resp.r_valid  = ar_active;
    axi_resp.r.id     = ar_id;
    axi_resp.r.resp   = 2'b00;
    axi_resp.r.last   = (ar_active && ar_beat == ar_len);
    raddr = (ar_addr + {56'h0, ar_beat} * 64'd8) & 64'hFFFF_FFFF_FFFF_FFF8;
    if (raddr >= 64'h8000_0000 && raddr < 64'h8000_0080)
      axi_resp.r.data = mem[(raddr - 64'h8000_0000) >> 3];
    else
      axi_resp.r.data = 64'h00000013_00000013;
  end

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      ar_active    <= 1'b0;
      ar_addr      <= 64'h0;
      ar_len       <= 8'h0;
      ar_id        <= 4'h0;
      ar_beat      <= 8'h0;
      aw_active    <= 1'b0;
      aw_addr      <= 64'h0;
      aw_id        <= 4'h0;
      w_done       <= 1'b0;
      b_pending    <= 1'b0;
      ar_count     <= 0;
      aw_count     <= 0;
      written_dkru <= 64'h0;
    end else begin
      if (axi_req.ar_valid && axi_resp.ar_ready) begin
        ar_active <= 1'b1;
        ar_addr   <= axi_req.ar.addr;
        ar_len    <= axi_req.ar.len;
        ar_id     <= axi_req.ar.id;
        ar_beat   <= 8'h0;
        ar_count  <= ar_count + 1;
      end else if (ar_active && axi_req.r_ready) begin
        if (ar_beat == ar_len) ar_active <= 1'b0;
        else ar_beat <= ar_beat + 8'd1;
      end

      if (b_pending && axi_req.b_ready) b_pending <= 1'b0;
      if (axi_req.aw_valid && axi_resp.aw_ready) begin
        aw_active <= 1'b1;
        aw_addr   <= axi_req.aw.addr;
        aw_id     <= axi_req.aw.id;
        w_done    <= 1'b0;
        aw_count  <= aw_count + 1;
      end
      if (aw_active && axi_req.w_valid && axi_resp.w_ready) begin
        if (aw_addr == 64'h0000_0000_0001_0000) written_dkru <= axi_req.w.data;
        if (axi_req.w.last) begin
          aw_active <= 1'b0;
          w_done    <= 1'b1;
          b_pending <= 1'b1;
        end
      end
    end
  end

  initial begin
    rst_n = 1'b0;
    repeat (10) @(posedge clk);
    rst_n = 1'b1;
    repeat (1000) @(posedge clk);
    $display("=== Donky (Ariane/CVA6) VCS CSR_MPK (DKRU) Verification ===");
    $display("  Test Sequence at 0x80000000 (RV64IMAC + Donky CSR_MPK 0x046):");
    $display("    [1] csrrw x0, 0x046, x2 (x2=5) -> Write Donky key 5 to DKRU slot 0");
    $display("    [2] csrrs x3, 0x046, x0        -> Read back DKRU CSR into x3");
    $display("    [3] sd    x3, 0(0x00010000)    -> Store DKRU value over AXI4 master");
    $display("  Observed Results:");
    $display("    - AXI4 instruction/cache reads (AR)  : %0d", ar_count);
    $display("    - AXI4 data writes (AW)              : %0d", aw_count);
    $display("    - Stored DKRU (CSR_MPK) value        : 0x%0h (expected 0x5)", written_dkru);
    if (ar_count > 0 && aw_count > 0 && written_dkru == 64'h5)
      $display("  [VERDICT] PASS: Donky Ariane booted, wrote/read CSR_MPK (0x046), and committed DKRU=0x5 via AXI4.");
    else
      $display("  [VERDICT] FAIL: CSR_MPK value did not reach AXI4 memory.");
    $finish;
  end
endmodule
