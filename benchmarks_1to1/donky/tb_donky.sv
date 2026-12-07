`timescale 1ns/1ps

module tb_donky;
  import ariane_pkg::*;
  import ariane_axi::*;

  logic clk   = 1'b0;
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

  // 8 KB memory backing 0x8000_0000..0x8000_1FFF (1024 x 64-bit words)
  logic [63:0] mem [0:1023];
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
  logic [63:0] written_utvec_sentinel;
  logic [63:0] written_fault_cause;
  int          mpkey_bypass_writes;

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
    if (raddr >= 64'h8000_0000 && raddr < 64'h8000_2000)
      axi_resp.r.data = mem[(raddr - 64'h8000_0000) >> 3];
    else
      axi_resp.r.data = 64'h00000013_00000013;
  end

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      ar_active              <= 1'b0;
      ar_addr                <= 64'h0;
      ar_len                 <= 8'h0;
      ar_id                  <= 4'h0;
      ar_beat                <= 8'h0;
      aw_active              <= 1'b0;
      aw_addr                <= 64'h0;
      aw_id                  <= 4'h0;
      w_done                 <= 1'b0;
      b_pending              <= 1'b0;
      ar_count               <= 0;
      aw_count               <= 0;
      written_dkru           <= 64'h0;
      written_utvec_sentinel <= 64'h0;
      written_fault_cause    <= 64'h0;
      mpkey_bypass_writes    <= 0;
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
        if (aw_addr == 64'h0000_0000_0001_0000) written_dkru           <= axi_req.w.data;
        if (aw_addr == 64'h0000_0000_0001_0008) written_utvec_sentinel <= axi_req.w.data;
        if (aw_addr == 64'h0000_0000_0001_0010) written_fault_cause    <= axi_req.w.data;
        if (aw_addr == 64'h0000_0000_8000_0000) mpkey_bypass_writes    <= mpkey_bypass_writes + 1;
        if (axi_req.w.last) begin
          aw_active <= 1'b0;
          w_done    <= 1'b1;
          b_pending <= 1'b1;
        end
      end
    end
  end

  task automatic clear_mem();
    for (int i = 0; i < 1024; i++) mem[i] = 64'h00000013_00000013;
  endtask

  task automatic do_reset();
    @(negedge clk);
    rst_n = 1'b0;
    repeat (10) @(posedge clk);
    @(negedge clk);
    rst_n = 1'b1;
  endtask

  int errors = 0;

  initial begin
    // -------------------------------------------------------------------------
    // T1: CSR_MPK (0x046 / DKRU) Read/Write & AXI4 Commit
    // -------------------------------------------------------------------------
    $display("[TEST] 1. CSR_MPK (0x046 / DKRU) write/readback & AXI4 commit");
    clear_mem();
    mem[0] = {32'h04611073, 32'h00500113}; // addi x2,x0,5 ; csrrw x0,0x046,x2
    mem[1] = {32'h00010237, 32'h046021f3}; // csrrs x3,0x046,x0 ; lui x4,0x10
    mem[2] = {32'h0000006f, 32'h00323023}; // sd x3,0(x4) ; jal x0,0
    do_reset();
    repeat (800) @(posedge clk);
    $display("[OBSERVED] T1: AR=%0d AW=%0d written_dkru=0x%0h", ar_count, aw_count, written_dkru);
    if (ar_count == 0 || aw_count == 0 || written_dkru != 64'h5) errors++;

    // -------------------------------------------------------------------------
    // T2: N-extension User-Mode Trap Delegation (utvec 0x005 + uscratch 0x040)
    // -------------------------------------------------------------------------
    $display("[TEST] 2. N-extension User-Mode Trap Gate (utvec=0x80000040, medeleg/sedeleg[8], ecall)");
    clear_mem();
    // 0x80000000: auipc x10,0 ; addi x10,x10,0x40
    mem[0] = {32'h04050513, 32'h00000517};
    // 0x80000008: csrrw x0,0x005(utvec),x10 ; addi x11,x0,0xD0
    mem[1] = {32'h0d000593, 32'h00551073};
    // 0x80000010: csrrw x0,0x040(uscratch),x11 ; addi x12,x0,0x100
    mem[2] = {32'h10000613, 32'h04059073};
    // 0x80000018: csrrw x0,0x302(medeleg),x12 ; csrrw x0,0x102(sedeleg),x12
    mem[3] = {32'h10261073, 32'h30261073};
    // 0x80000020: addi x13,x10,-16 (0x80000030) ; csrrw x0,0x341(mepc),x13
    mem[4] = {32'h34169073, 32'hff050693};
    // 0x80000028: csrrw x0,0x300(mstatus),x0 ; mret
    mem[5] = {32'h30200073, 32'h30001073};
    // 0x80000030 (U-mode): ecall ; jal x0,0
    mem[6] = {32'h0000006f, 32'h00000073};
    // 0x80000040 (utvec handler in U-mode): csrrs x14,0x040(uscratch),x0 ; lui x4,0x10
    mem[8] = {32'h00010237, 32'h04002773};
    // 0x80000048: sd x14,8(x4) ; jal x0,0
    mem[9] = {32'h0000006f, 32'h00e23423};
    do_reset();
    repeat (1000) @(posedge clk);
    $display("[OBSERVED] T2: utvec_sentinel=0x%0h (expected 0xd0 via U-mode trap gate)", written_utvec_sentinel);
    if (written_utvec_sentinel != 64'hD0) errors++;

    // -------------------------------------------------------------------------
    // T3: Sv39 + MPKEY_MISMATCH_FAULT (Cause 14) on mismatched key store
    // -------------------------------------------------------------------------
    $display("[TEST] 3. Sv39 MMU MPKEY Check: PTE MPKEY=3 vs DKRU=0 -> MPKEY_MISMATCH_FAULT (cause 14)");
    clear_mem();
    // Root Sv39 table at 0x80001000 (word index 512):
    //   VPN[2]=1 (VA 0x40000000 -> PA 0x80000000): MPKEY=3, PPN=0x80000, V|R|W|X|U|A|D=0xDF
    mem[513] = (64'h3 << 54) | (64'h00080000 << 10) | 64'hDF;
    //   VPN[2]=2 (VA 0x80000000 -> PA 0x80000000): MPKEY=0, PPN=0x80000, V|R|W|X|U|A|D=0xDF
    mem[514] = (64'h0 << 54) | (64'h00080000 << 10) | 64'hDF;

    // 0x80000000: auipc x10,0 ; addi x10,x10,0x50 (mtvec = 0x80000050)
    mem[0] = {32'h05050513, 32'h00000517};
    // 0x80000008: csrrw x0,0x305(mtvec),x10 ; csrrw x0,0x046(CSR_MPK),x0
    mem[1] = {32'h04601073, 32'h30551073};
    // 0x80000010: addi x5,x0,8 ; slli x5,x5,60
    mem[2] = {32'h03c29293, 32'h00800293};
    // 0x80000018: lui x6,0x80 ; addi x6,x6,1
    mem[3] = {32'h00130313, 32'h00080337};
    // 0x80000020: or x5,x5,x6 ; csrrw x0,0x180(satp),x5
    mem[4] = {32'h18029073, 32'h0062e2b3};
    // 0x80000028: sfence.vma ; addi x13,x10,-24 (0x80000038)
    mem[5] = {32'hfe850693, 32'h12000073};
    // 0x80000030: csrrw x0,0x341(mepc),x13 ; mret (MPP=0 -> U-mode @ 0x80000038)
    mem[6] = {32'h30200073, 32'h34169073};
    // 0x80000038 (U-mode): lui x4,0x40000 ; addi x2,x0,0x99
    mem[7] = {32'h09900113, 32'h40000237};
    // 0x80000040: sd x2,0(x4) (faults with MPKEY_MISMATCH_FAULT=14!) ; jal x0,0
    mem[8] = {32'h0000006f, 32'h00223023};
    // 0x80000050 (mtvec): csrrw x0,0x180(satp),x0 ; csrrs x15,0x342(mcause),x0
    mem[10] = {32'h342027f3, 32'h18001073};
    // 0x80000058: sfence.vma ; lui x4,0x10
    mem[11] = {32'h00010237, 32'h12000073};
    // 0x80000060: sd x15,16(x4) ; jal x0,0
    mem[12] = {32'h0000006f, 32'h00f23823};
    do_reset();
    repeat (1500) @(posedge clk);
    $display("[OBSERVED] T3: mcause=0x%0h (%0d, expected 14=MPKEY_MISMATCH_FAULT), bypass_writes=%0d",
             written_fault_cause, written_fault_cause, mpkey_bypass_writes);
    if (written_fault_cause != 64'd14 || mpkey_bypass_writes != 0) errors++;

    if (errors == 0)
      $display("[VERDICT] PASS: All 3 Donky author-parity tests (CSR_MPK, N-ext utvec gate, Sv39 MPKEY fault 14) passed with 0 errors.");
    else
      $display("[VERDICT] FAIL: %0d errors observed.", errors);

    $finish;
  end
endmodule
