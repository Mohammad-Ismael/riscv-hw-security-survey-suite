`timescale 1ns/1ps

module tb_servas;
  logic        clk_i = 0;
  logic        rst_ni = 0;
  logic [63:0] boot_addr_i = 64'h0000_0000_8000_0000;
  logic [63:0] hart_id_i   = 64'h0;

  ariane_axi::req_t  axi_req;
  ariane_axi::resp_t axi_resp;

  always #5 clk_i = ~clk_i;

  ariane u_ariane (
    .clk_i       (clk_i),
    .rst_ni      (rst_ni),
    .boot_addr_i (boot_addr_i),
    .hart_id_i   (hart_id_i),
    .irq_i       (2'b00),
    .ipi_i       (1'b0),
    .time_irq_i  (1'b0),
    .debug_req_i (1'b0),
    .axi_req_o   (axi_req),
    .axi_resp_i  (axi_resp)
  );

  // Bare-metal RV64IMAC program at boot_addr = 0x80000000:
  // 0x80000000: 00500113  addi  x2, x0, 5        (RTID = 5)
  // 0x80000004: 7c211073  csrrw x0, 0x7c2, x2    (write Servas CSR_E_MSID_0 / RTID = 5)
  // 0x80000008: 7c2021f3  csrrs x3, 0x7c2, x0    (read back CSR_E_MSID_0 into x3)
  // 0x8000000c: 00010237  lui   x4, 0x10         (x4 = 0x00010000)
  // 0x80000010: 00323023  sd    x3, 0(x4)        (store CSR_E_MSID_0 value to AXI4)
  // 0x80000014: 0000006f  jal   x0, 0            (halt loop)
  function automatic logic [63:0] read_mem(input logic [63:0] addr);
    case (addr & 64'hFFFF_FFFF_FFFF_FFF8)
      64'h0000_0000_8000_0000: return {32'h7c21_1073, 32'h0050_0113};
      64'h0000_0000_8000_0008: return {32'h0001_0237, 32'h7c20_21f3};
      64'h0000_0000_8000_0010: return {32'h0000_006f, 32'h0032_3023};
      default:                 return 64'h0000_0013_0000_0013;
    endcase
  endfunction

  logic        ar_active;
  logic [63:0] ar_addr;
  logic [7:0]  ar_len;
  logic [3:0]  ar_id;
  logic [7:0]  ar_beat;

  logic        aw_active;
  logic [63:0] aw_addr;
  logic [3:0]  aw_id;
  logic        b_pending;

  int          ar_count;
  int          aw_count;
  logic [63:0] written_rtid;

  always_comb begin
    axi_resp          = '0;
    axi_resp.ar_ready = !ar_active;
    axi_resp.r_valid  = ar_active;
    axi_resp.r.id     = ar_id;
    axi_resp.r.resp   = 2'b00;
    axi_resp.r.last   = ar_active && (ar_beat == ar_len);
    axi_resp.r.data   = read_mem(ar_addr + {56'd0, ar_beat} * 64'd8);
    axi_resp.aw_ready = !b_pending;
    axi_resp.w_ready  = !b_pending;
    axi_resp.b_valid  = b_pending;
    axi_resp.b.id     = aw_id;
    axi_resp.b.resp   = 2'b00;
  end

  always_ff @(posedge clk_i) begin
    if (!rst_ni) begin
      ar_active    <= 1'b0;
      ar_addr      <= 64'd0;
      ar_len       <= 8'd0;
      ar_id        <= 4'd0;
      ar_beat      <= 8'd0;
      aw_active    <= 1'b0;
      aw_addr      <= 64'd0;
      aw_id        <= 4'd0;
      b_pending    <= 1'b0;
      ar_count     <= 0;
      aw_count     <= 0;
      written_rtid <= 64'd0;
    end else begin
      if (axi_req.ar_valid && axi_resp.ar_ready) begin
        ar_active <= 1'b1;
        ar_addr   <= axi_req.ar.addr;
        ar_len    <= axi_req.ar.len;
        ar_id     <= axi_req.ar.id;
        ar_beat   <= 8'd0;
        ar_count  <= ar_count + 1;
      end else if (ar_active && axi_req.r_ready) begin
        if (ar_beat == ar_len) ar_active <= 1'b0;
        else ar_beat <= ar_beat + 8'd1;
      end

      if (b_pending && axi_req.b_ready) begin
        b_pending <= 1'b0;
      end
      if (axi_req.aw_valid && axi_resp.aw_ready) begin
        aw_active <= 1'b1;
        aw_addr   <= axi_req.aw.addr;
        aw_id     <= axi_req.aw.id;
        aw_count  <= aw_count + 1;
      end
      if (axi_req.w_valid && axi_resp.w_ready) begin
        if (aw_addr == 64'h0000_0000_0001_0000 || (axi_req.aw_valid && axi_req.aw.addr == 64'h0000_0000_0001_0000)) begin
          written_rtid <= axi_req.w.data;
        end
        if (axi_req.w.last) begin
          aw_active <= 1'b0;
          b_pending <= 1'b1;
        end
      end
    end
  end

  initial begin
    rst_ni = 1'b0;
    repeat (10) @(posedge clk_i);
    rst_ni = 1'b1;

    repeat (1000) begin
      @(posedge clk_i);
      if (written_rtid == 64'h5 && !b_pending && aw_count > 0) break;
    end

    $display("======================================================================");
    $display("  Servas! (CVA6 + RVAS) Synopsys VCS Simulation Report");
    $display("======================================================================");
    $display("[TEST]     Bare-metal RV64IMAC boot from 0x80000000 -> csrrw CSR_E_MSID_0 (0x7c2)=0x5 -> csrrs -> sd 0x00010000");
    $display("[OBSERVED] AXI4 reads (AR)=%0d, AXI4 writes (AW)=%0d, Stored RTID (CSR_E_MSID_0) value = 0x%0h",
             ar_count, aw_count, written_rtid);
    if (ar_count > 0 && aw_count > 0 && written_rtid == 64'h5) begin
      $display("[VERDICT]  PASS: Servas! CVA6+RVAS booted, wrote/read CSR_E_MSID_0 (0x7c2), and committed RTID=0x5 via AXI4.");
    end else begin
      $display("[VERDICT]  FAIL: Servas! CVA6+RVAS did not commit expected CSR_E_MSID_0 (0x7c2) value.");
      $fatal(1);
    end
    $display("======================================================================");
    $finish;
  end
endmodule
