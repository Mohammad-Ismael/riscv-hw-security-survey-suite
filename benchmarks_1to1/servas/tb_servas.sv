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

  // Bare-metal RV64IMAC + RVAS program at boot_addr = 0x80000000:
  // T1: Write/readback CSR_E_MSID_0 (0x7c2 = 0x5) -> store to 0x00010000
  // T2: Configure CSR_E_MRANGE_VBASE (0x7c0 = 0x00010000), CSR_E_MRANGE_VSIZE (0x7c1 = 0xfff),
  //     CSR_E_STWEAK_XRANGE_MAP (0x7d0 = 1), CSR_E_STWEAK_XRANGE_MAP_MASK (0x7d1 = 1),
  //     CSR_E_STWEAK_TWEAK_EN (0x7d4 = 1), then store to 0x00010008 and verify aw.user != 0
  // T3: Disable CSR_E_STWEAK_TWEAK_EN (0x7d4 = 0), store to out-of-range 0x00020000 -> verify aw.user == 0
  // T4: Enable CSR_E_LTWEAK_XRANGE_MAP (0x7c6 = 1), CSR_E_LTWEAK_XRANGE_MAP_MASK (0x7c7 = 1),
  //     CSR_E_LTWEAK_TWEAK_EN (0x7ca = 1), load from 0x00020000 -> verify ar.user != 0,
  //     then store completion sentinel 0xaa to 0x00010018
  function automatic logic [63:0] read_mem(input logic [63:0] addr);
    case (addr & 64'hFFFF_FFFF_FFFF_FFF8)
      64'h0000_0000_8000_0000: return {32'h7c21_1073, 32'h0050_0113}; // addi x2,5; csrrw 0x7c2,x2
      64'h0000_0000_8000_0008: return {32'h0001_0237, 32'h7c20_21f3}; // csrrs x3,0x7c2; lui x4,0x10
      64'h0000_0000_8000_0010: return {32'h7c02_1073, 32'h0032_3023}; // sd x3,0(x4); csrrw 0x7c0,x4
      64'h0000_0000_8000_0018: return {32'hfff2_8293, 32'h0000_12b7}; // lui x5,1; addi x5,x5,-1 (0xfff)
      64'h0000_0000_8000_0020: return {32'h0010_0313, 32'h7c12_9073}; // csrrw 0x7c1,x5; addi x6,1
      64'h0000_0000_8000_0028: return {32'h7d13_1073, 32'h7d03_1073}; // csrrw 0x7d0,x6; csrrw 0x7d1,x6
      64'h0000_0000_8000_0030: return {32'h0000_0013, 32'h7d43_1073}; // csrrw 0x7d4,x6; nop
      64'h0000_0000_8000_0038: return {32'h0032_3423, 32'h0000_0013}; // nop; sd x3,8(x4) [T2]
      64'h0000_0000_8000_0040: return {32'h0002_0437, 32'h7d40_1073}; // csrrw 0x7d4,x0; lui x8,0x20
      64'h0000_0000_8000_0048: return {32'h7c63_1073, 32'h0034_3023}; // sd x3,0(x8) [T3]; csrrw 0x7c6,x6
      64'h0000_0000_8000_0050: return {32'h7ca3_1073, 32'h7c73_1073}; // csrrw 0x7c7,x6; csrrw 0x7ca,x6
      64'h0000_0000_8000_0058: return {32'h0004_3483, 32'h0000_0013}; // nop; ld x9,0(x8) [T4]
      64'h0000_0000_8000_0060: return {32'h00a2_3c23, 32'h0aa0_0513}; // addi x10,x0,0xaa; sd x10,24(x4)
      64'h0000_0000_8000_0068: return {32'h0000_0013, 32'h0000_006f}; // j .; nop
      64'h0000_0000_0002_0000: return 64'hCAFE_BABE_1234_5678;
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

  int           ar_count;
  int           aw_count;
  logic [63:0]  written_rtid;
  logic [63:0]  written_tweak_val;
  logic [63:0]  done_sentinel;
  logic         tweak_aw_user_seen;
  logic [133:0] captured_aw_user;
  logic         oob_aw_user_zero;
  logic         tweak_ar_user_seen;
  logic [133:0] captured_ar_user;
  logic         got_t1, got_t2, got_t3, got_t4;
  int           err_cnt;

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
      ar_active          <= 1'b0;
      ar_addr            <= 64'd0;
      ar_len             <= 8'd0;
      ar_id              <= 4'd0;
      ar_beat            <= 8'd0;
      aw_active          <= 1'b0;
      aw_addr            <= 64'd0;
      aw_id              <= 4'd0;
      b_pending          <= 1'b0;
      ar_count           <= 0;
      aw_count           <= 0;
      written_rtid       <= 64'd0;
      written_tweak_val  <= 64'd0;
      done_sentinel      <= 64'd0;
      tweak_aw_user_seen <= 1'b0;
      captured_aw_user   <= '0;
      oob_aw_user_zero   <= 1'b0;
      tweak_ar_user_seen <= 1'b0;
      captured_ar_user   <= '0;
      got_t1             <= 1'b0;
      got_t2             <= 1'b0;
      got_t3             <= 1'b0;
      got_t4             <= 1'b0;
    end else begin
      if (axi_req.ar_valid && axi_resp.ar_ready) begin
        ar_active <= 1'b1;
        ar_addr   <= axi_req.ar.addr;
        ar_len    <= axi_req.ar.len;
        ar_id     <= axi_req.ar.id;
        ar_beat   <= 8'd0;
        ar_count  <= ar_count + 1;
        if (axi_req.ar.addr == 64'h0000_0000_0002_0000 && axi_req.ar.user != '0) begin
          tweak_ar_user_seen <= 1'b1;
          captured_ar_user   <= axi_req.ar.user;
          got_t4             <= 1'b1;
        end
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
        if (axi_req.aw.addr == 64'h0000_0000_0001_0008 && axi_req.aw.user != '0) begin
          tweak_aw_user_seen <= 1'b1;
          captured_aw_user   <= axi_req.aw.user;
        end else if (axi_req.aw.addr == 64'h0000_0000_0002_0000) begin
          oob_aw_user_zero <= (axi_req.aw.user == '0);
          got_t3           <= 1'b1;
        end
      end
      if (axi_req.w_valid && axi_resp.w_ready) begin
        logic [63:0] cur_aw_addr;
        cur_aw_addr = axi_req.aw_valid ? axi_req.aw.addr : aw_addr;
        if (cur_aw_addr == 64'h0000_0000_0001_0000) begin
          written_rtid <= axi_req.w.data;
          got_t1       <= 1'b1;
        end else if (cur_aw_addr == 64'h0000_0000_0001_0008) begin
          written_tweak_val <= axi_req.w.data;
          got_t2            <= 1'b1;
        end else if (cur_aw_addr == 64'h0000_0000_0001_0018) begin
          done_sentinel <= axi_req.w.data;
        end
        if (axi_req.w.last) begin
          aw_active <= 1'b0;
          b_pending <= 1'b1;
        end
      end
    end
  end

  initial begin
    err_cnt = 0;
    rst_ni  = 1'b0;
    repeat (10) @(posedge clk_i);
    rst_ni  = 1'b1;

    repeat (4000) begin
      @(posedge clk_i);
      if (got_t1 && got_t2 && got_t3 && got_t4 && done_sentinel == 64'haa && !b_pending) break;
    end

    $display("[TEST] 1. CSR_E_MSID_0 (0x7c2) write/readback & AXI4 commit");
    $display("[OBSERVED] T1: AR=%0d AW=%0d written_rtid=0x%0h", ar_count, aw_count, written_rtid);
    if (!got_t1 || written_rtid != 64'h5) err_cnt++;

    $display("[TEST] 2. RVAS MRange + STWEAK AXI4 aw.user tweak emission");
    $display("[OBSERVED] T2: written_tweak_val=0x%0h tweak_aw_user_seen=%0d aw_user=0x%0h",
             written_tweak_val, tweak_aw_user_seen, captured_aw_user);
    if (!got_t2 || written_tweak_val != 64'h5 || !tweak_aw_user_seen) err_cnt++;

    $display("[TEST] 3. Out-of-bounds store (STWEAK=0, 0x00020000) -> aw.user == 0");
    $display("[OBSERVED] T3: got_t3=%0d oob_aw_user_zero=%0d", got_t3, oob_aw_user_zero);
    if (!got_t3 || !oob_aw_user_zero) err_cnt++;

    $display("[TEST] 4. RVAS LTWEAK AXI4 ar.user tweak emission (0x00020000 load)");
    $display("[OBSERVED] T4: got_t4=%0d tweak_ar_user_seen=%0d ar_user=0x%0h done_sentinel=0x%0h",
             got_t4, tweak_ar_user_seen, captured_ar_user, done_sentinel);
    if (!got_t4 || !tweak_ar_user_seen || done_sentinel != 64'haa) err_cnt++;

    if (err_cnt == 0) begin
      $display("[VERDICT] PASS: All 4 Servas! author-parity tests passed with 0 errors.");
    end else begin
      $display("[VERDICT] FAIL: %0d errors in Servas! tests.", err_cnt);
      $fatal(1);
    end
    $finish;
  end
endmodule
