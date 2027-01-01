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

  // Machine-mode AXI fixture, no memory encryption engine. Each run resets
  // the core. The first store is inside the programmed MRange. The second
  // store and load are outside it. Bit 0 of the range override selects U.
  logic force_first, force_store, force_load;
  logic [11:0] load_offset;
  logic [63:0] returned_data;
  logic [133:0] outside_user;
  logic got_data;
  // Reference encoding for the published 64-byte line size, U base zero,
  // machine privilege, no SID selector or translated page attributes.
  function automatic logic [133:0] u_tweak(input logic [63:0] addr);
    return {9'b0, addr[38:6], 3'b001, 2'b11, 87'b0};
  endfunction

  function automatic logic [63:0] read_mem(input logic [63:0] addr);
    case (addr & 64'hFFFF_FFFF_FFFF_FFF8)
      64'h0000_0000_8000_0000: return {32'h7c21_1073, 32'h0050_0113}; // addi x2,5; csrrw 0x7c2,x2
      64'h0000_0000_8000_0008: return {32'h0001_0237, 32'h7c20_21f3}; // csrrs x3,0x7c2; lui x4,0x10
      64'h0000_0000_8000_0010: return {32'h7c02_1073, 32'h0032_3023}; // sd x3,0(x4); csrrw 0x7c0,x4
      64'h0000_0000_8000_0018: return {32'hfff2_8293, 32'h0000_12b7}; // lui x5,1; addi x5,x5,-1 (0xfff)
      64'h0000_0000_8000_0020: return {32'h0010_0313, 32'h7c12_9073}; // csrrw 0x7c1,x5; addi x6,1
      64'h0000_0000_8000_0028: return {32'h7d13_d073, 32'h7d03_1073}; // csrrw 0x7d0,x6; csrrwi 0x7d1,7
      64'h0000_0000_8000_0030: return {32'h0000_0013, (force_first ? 32'h7d43_1073 : 32'h7d40_1073)}; // csrrw 0x7d4,x6; nop
      64'h0000_0000_8000_0038: return {32'h0032_3423, 32'h0000_0013}; // nop; sd x3,8(x4) [T2]
      64'h0000_0000_8000_0040: return {32'h0002_0437, (force_store ? 32'h7d43_1073 : 32'h7d40_1073)}; // csrrw 0x7d4,x0; lui x8,0x20
      64'h0000_0000_8000_0048: return {32'h7c63_1073, 32'h0034_3023}; // sd x3,0(x8) [T3]; csrrw 0x7c6,x6
      64'h0000_0000_8000_0050: return {(force_load ? 32'h7ca3_1073 : 32'h7ca0_1073), 32'h7c73_d073}; // csrrwi 0x7c7,7; csrrw 0x7ca,x6
      64'h0000_0000_8000_0058: return {{load_offset,20'h43483}, 32'h0000_0013}; // nop; ld x9,0(x8) [T4]
      64'h0000_0000_8000_0060: return {32'h0aa0_0513, 32'h0092_3823}; // sd x9,16(x4); addi x10,x0,0xaa
      64'h0000_0000_8000_0068: return {32'h0000_006f, 32'h00a2_3c23}; // sd x10,24(x4); j .
      64'h20000, 64'h20040, 64'h20200: return 64'hCAFE_BABE_1234_5678;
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

  logic [63:0]  written_rtid;
  logic [63:0]  written_tweak_val;
  logic [63:0]  done_sentinel;
  logic [133:0] captured_aw_user;
  logic [133:0] captured_ar_user;
  logic         got_t1, got_t2, got_t3, got_t4;
  int           err_cnt, passed;

  always_comb begin
    axi_resp          = '0;
    axi_resp.ar_ready = !ar_active;
    axi_resp.r_valid  = ar_active;
    axi_resp.r.id     = ar_id;
    axi_resp.r.resp   = 2'b00;
    axi_resp.r.last   = ar_active && (ar_beat == ar_len);
    axi_resp.r.data   = read_mem(ar_addr + {56'd0, ar_beat} * 64'd8);
    axi_resp.aw_ready = !b_pending && !aw_active;
    axi_resp.w_ready  = aw_active && !b_pending;
    axi_resp.b_valid  = b_pending;
    axi_resp.b.id     = aw_id;
    axi_resp.b.resp   = 2'b00;
  end

  always_ff @(posedge clk_i) begin
    if (!rst_ni) begin
      got_data <= 0;
      returned_data <= 0;
      outside_user <= 0;
      ar_active          <= 1'b0;
      ar_addr            <= 64'd0;
      ar_len             <= 8'd0;
      ar_id              <= 4'd0;
      ar_beat            <= 8'd0;
      aw_active          <= 1'b0;
      aw_addr            <= 64'd0;
      aw_id              <= 4'd0;
      b_pending          <= 1'b0;
      written_rtid       <= 64'd0;
      written_tweak_val  <= 64'd0;
      done_sentinel      <= 64'd0;
      captured_aw_user   <= '0;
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
        if (axi_req.ar.addr == 64'h20000 + load_offset) begin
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
        if (axi_req.aw.addr == 64'h0000_0000_0001_0008) begin
          captured_aw_user   <= axi_req.aw.user;
        end else if (axi_req.aw.addr == 64'h0000_0000_0002_0000) begin
          outside_user <= axi_req.aw.user;
          got_t3           <= 1'b1;
        end
      end
      if (axi_req.w_valid && axi_resp.w_ready) begin
        logic [63:0] cur_aw_addr;
        cur_aw_addr = aw_addr;
        if (cur_aw_addr == 64'h0000_0000_0001_0000) begin
          written_rtid <= axi_req.w.data;
          got_t1       <= 1'b1;
        end else if (cur_aw_addr == 64'h0000_0000_0001_0008) begin
          written_tweak_val <= axi_req.w.data;
          got_t2            <= 1'b1;
        end else if (cur_aw_addr == 64'h10010) begin
          returned_data <= axi_req.w.data;
          got_data <= 1;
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

  task automatic probe(input bit first, input bit store_en, input bit load_en,
                       input logic [11:0] delta);
    int before_checks;
    before_checks = err_cnt;
    @(negedge clk_i);
    rst_ni = 0;
    force_first = first;
    force_store = store_en;
    force_load = load_en;
    load_offset = delta;
    repeat (10) @(negedge clk_i);
    rst_ni = 1;
    repeat (4000) begin
      @(negedge clk_i);
      if (done_sentinel == 64'haa && !b_pending) break;
    end
    $display("case=%b%b%b delta=%h CSR=%h first=%h store=%h load=%h data=%h done=%h flags=%b",
             first,store_en,load_en,delta,written_rtid,captured_aw_user,outside_user,
             captured_ar_user,returned_data,done_sentinel,{got_t1,got_t2,got_t3,got_t4,got_data});
    if ({got_t1,got_t2,got_t3,got_t4,got_data} !== 5'b11111 ||
        written_rtid !== 5 || written_tweak_val !== 5 || done_sentinel !== 64'haa ||
        returned_data !== 64'hCAFE_BABE_1234_5678) err_cnt++;
    if (captured_aw_user !== (first ? u_tweak(64'h10008) : {42'b0,3'b100,2'b11,87'b0})) err_cnt++;
    if (outside_user !== (store_en ? u_tweak(64'h20000) : '0)) err_cnt++;
    if (captured_ar_user !== (load_en ? u_tweak(64'h20000 + delta) : '0)) err_cnt++;
    if (before_checks == err_cnt) passed++;
    $display("case result=%s", before_checks == err_cnt ? "PASS" : "FAIL");
  endtask

  initial begin
    err_cnt = 0;
    passed = 0;
    probe(0,0,0,0);
    probe(1,0,0,0);
    probe(1,1,0,0);
    probe(1,0,1,0);
    probe(1,0,1,64);
    probe(1,0,1,512);
    $display("[SUMMARY] %0d/6 cases passed", passed);
    if (err_cnt != 0) $fatal(1,"[VERDICT] FAIL: %0d checks",err_cnt);
    $display("[VERDICT] PASS: six AXI cases");
    $finish;
  end
endmodule
