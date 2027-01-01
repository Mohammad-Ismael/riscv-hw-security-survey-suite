`timescale 1ns/1ps

module tb_cheriot;
  import ibex_pkg::*;
  import cheri_pkg::*;

  logic clk   = 1'b0;
  logic rst_n = 1'b0;
  always #5 clk = ~clk;

  logic        instr_req;
  logic        instr_gnt;
  logic        instr_rvalid;
  logic [31:0] instr_addr;
  logic [31:0] instr_rdata;

  logic        data_req;
  logic        data_is_cap;
  logic        data_gnt;
  logic        data_rvalid;
  logic        data_we;
  logic [3:0]  data_be;
  logic [31:0] data_addr;
  logic [32:0] data_wdata;
  logic [32:0] data_rdata;

  logic        tsmap_cs;
  logic [15:0] tsmap_addr;
  logic [31:0] tsmap_rdata = 32'h0;
  logic [127:0] mmreg_corein = 128'h0;
  logic [63:0] mmreg_coreout;
  logic        cheri_fatal_err;

  ibex_top #(
    .HeapBase(32'h0010_0100), // T3 points to granule zero
    .RV32E(1'b1),
    .RV32M(RV32MFast),
    .RV32B(RV32BNone),
    .WritebackStage(1'b1),
    .CHERIoTEn(1'b1),
    .DataWidth(33),
    .CheriPPLBC(1'b1),
    .CheriTBRE(1'b1)
  ) u_dut (
    .clk_i(clk),
    .rst_ni(rst_n),
    .test_en_i(1'b0),
    .ram_cfg_i('0),
    .cheri_pmode_i(1'b1),
    .cheri_tsafe_en_i(1'b1),
    .hart_id_i(32'h0),
    .boot_addr_i(32'h0010_0000),
    .instr_req_o(instr_req),
    .instr_gnt_i(instr_gnt),
    .instr_rvalid_i(instr_rvalid),
    .instr_addr_o(instr_addr),
    .instr_rdata_i(instr_rdata),
    .instr_rdata_intg_i(7'h0),
    .instr_err_i(1'b0),
    .data_req_o(data_req),
    .data_is_cap_o(data_is_cap),
    .data_gnt_i(data_gnt),
    .data_rvalid_i(data_rvalid),
    .data_we_o(data_we),
    .data_be_o(data_be),
    .data_addr_o(data_addr),
    .data_wdata_o(data_wdata),
    .data_wdata_intg_o(),
    .data_rdata_i(data_rdata),
    .data_rdata_intg_i(7'h0),
    .data_err_i(1'b0),
    .tsmap_cs_o(tsmap_cs),
    .tsmap_addr_o(tsmap_addr),
    .tsmap_rdata_i(tsmap_rdata),
    .mmreg_corein_i(mmreg_corein),
    .mmreg_coreout_o(mmreg_coreout),
    .cheri_fatal_err_o(cheri_fatal_err),
    .irq_software_i(1'b0),
    .irq_timer_i(1'b0),
    .irq_external_i(1'b0),
    .irq_fast_i(15'h0),
    .irq_nm_i(1'b0),
    .scramble_key_valid_i(1'b0),
    .scramble_key_i('0),
    .scramble_nonce_i('0),
    .scramble_req_o(),
    .debug_req_i(1'b0),
    .crash_dump_o(),
    .double_fault_seen_o(),
    .fetch_enable_i(IbexMuBiOn),
    .alert_minor_o(),
    .alert_major_internal_o(),
    .alert_major_bus_o(),
    .core_sleep_o(),
    .scan_rst_ni(1'b1)
  );

  // Unified byte/word instruction & 33-bit tagged data memory
  logic [31:0] imem [0:31];
  logic [32:0] dmem [0:127]; // word-indexed by addr[8:2] around 0x0010_0000..0x0010_01FF
  int instr_fetches;
  int data_reads;
  int data_writes;
  int tsmap_lookups;
  int cap_stores;
  int oob_reads;
  int range_reads;
  int noncap_reads;
  logic tbre_seen_active;

  assign instr_gnt = instr_req;
  assign data_gnt  = data_req;

  logic preload_t3_cap = 1'b0;

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      instr_rvalid     <= 1'b0;
      instr_rdata      <= 32'h0000_0013;
      data_rvalid      <= 1'b0;
      data_rdata       <= 33'h0;
      instr_fetches    <= 0;
      data_reads       <= 0;
      data_writes      <= 0;
      tsmap_lookups    <= 0;
      cap_stores       <= 0;
      oob_reads        <= 0;
      range_reads      <= 0;
      noncap_reads     <= 0;
      tbre_seen_active <= 1'b0;
      for (int i = 0; i < 128; i++) dmem[i] <= 33'h0;
      if (preload_t3_cap) begin
        dmem[64] <= 33'h1_0010_0100; // addr = 0x00100100, tag = 1
        dmem[65] <= {1'b1, 14'h1F80, 9'h180, 9'h100}; // mem-cap-rw, E=0, B=0x100, T=0x180, tag = 1
      end
    end else begin
      instr_rvalid <= instr_req;
      if (instr_req && instr_addr >= 32'h0010_0080 && instr_addr <= 32'h0010_00FC)
        instr_rdata <= imem[(instr_addr - 32'h0010_0080) >> 2];
      else
        instr_rdata <= 32'h0000_006f; // Park trap handler; do not re-enter test code.

      data_rvalid <= data_req;
      if (data_req && data_we) begin
        if ((data_addr & 32'hFFFF_FE00) == 32'h0010_0000)
          dmem[data_addr[8:2]] <= data_wdata;
        data_writes <= data_writes + 1;
        if (data_is_cap) cap_stores <= cap_stores + 1;
      end else if (data_req && !data_we) begin
        if ((data_addr & 32'hFFFF_FE00) == 32'h0010_0000)
          data_rdata <= dmem[data_addr[8:2]];
        else
          data_rdata <= 33'h0;
        data_reads <= data_reads + 1;
        if (!data_is_cap) noncap_reads <= noncap_reads + 1;
        if (data_addr == 32'h0010_0088) oob_reads <= oob_reads + 1;
        if (data_addr >= 32'h0010_0100 && data_addr < 32'h0010_0120) range_reads <= range_reads + 1;
      end
      if (instr_req) instr_fetches <= instr_fetches + 1;
      if (tsmap_cs) tsmap_lookups <= tsmap_lookups + 1;
      if (mmreg_coreout[0]) tbre_seen_active <= 1'b1;
    end
  end

  // Compare the same capability with and without its revocation bit set.
  wire [31:0] mepc = u_dut.u_ibex_core.csr_mepc;
  int faults, clears, target_reads;
  logic fatal_seen;
  wire c6_valid = u_dut.genblk1.register_file_i.rf_cap[6].valid;
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      faults <= 0;
      clears <= 0;
      target_reads <= 0;
      fatal_seen <= 0;
    end else begin
      if (u_dut.u_ibex_core.csr_save_cause &&
          u_dut.u_ibex_core.exc_cause == EXC_CAUSE_CHERI_FAULT)
        faults <= faults + 1;
      if (u_dut.u_ibex_core.rf_trvk_en_o &&
          u_dut.u_ibex_core.rf_trvk_addr_o == 6 &&
          u_dut.u_ibex_core.rf_trvk_clrtag_o)
        clears <= clears + 1;
      if (data_req && !data_we && !data_is_cap && data_addr == 32'h0010_0100)
        target_reads <= target_reads + 1;
      if (cheri_fatal_err) fatal_seen <= 1;
    end
  end

  int errors = 0;

  task automatic clear_imem();
    for (int i = 0; i < 32; i++) imem[i] = 32'h0000_0013;
  endtask

  task automatic do_reset();
    @(negedge clk);
    rst_n        = 1'b0;
    tsmap_rdata  = 32'h0;
    mmreg_corein = 128'h0;
    repeat (5) @(posedge clk);
    @(negedge clk);
    rst_n        = 1'b1;
  endtask

  initial begin
    // -------------------------------------------------------------------------
    // T1: Spatial Safety — Valid PCC capability load vs. Forged untagged store
    // -------------------------------------------------------------------------
    $display("[TEST] 1. Spatial Safety: auipc+lw (valid cap) vs lui+sw (forged tag=0)");
    clear_imem();
    imem[0] = 32'h0050_0093; // addi  x1, x0, 5
    imem[1] = 32'h0070_8113; // addi  x2, x1, 7
    imem[2] = 32'h0000_0197; // auipc c3, 0
    imem[3] = 32'h0001_a203; // lw    x4, 0(c3)
    imem[4] = 32'h2001_02b7; // lui   x5, 0x20010
    imem[5] = 32'h0022_a023; // sw    x2, 0(x5) (traps: tag=0)
    imem[6] = 32'h0000_006f; // jal   x0, 0
    do_reset();
    repeat (60) @(posedge clk);
    $display("[OBSERVED] T1: fetches=%0d data_reads=%0d data_writes=%0d", instr_fetches, data_reads, data_writes);
    $display("CHERI faults=%0d mepc=%h", faults, mepc);
    if (faults != 1 || mepc !== 32'h0010_0094 || instr_fetches < 5 || data_reads < 1 || data_writes != 0) errors++;

    // -------------------------------------------------------------------------
    // T2: Spatial Bounds — CSetBoundsImm 4B: in-bounds +0 allowed, +8 blocked
    // -------------------------------------------------------------------------
    $display("[TEST] 2. Spatial Bounds: csetboundsimm 4B -> lw 0(c6) allowed, lw 8(c6) blocked");
    clear_imem();
    imem[0] = 32'h0000_0197; // auipc         c3, 0        (addr = 0x00100080)
    imem[1] = 32'h0041_a35b; // csetboundsimm c6, c3, 4    (bounds [0x00100080, 0x00100084))
    imem[2] = 32'h0003_2383; // lw            x7, 0(c6)    (in bounds -> reads 0x00100080)
    imem[3] = 32'h0083_2403; // lw            x8, 8(c6)    (out of bounds -> traps)
    imem[4] = 32'h0000_006f; // jal           x0, 0
    do_reset();
    repeat (60) @(posedge clk);
    $display("[OBSERVED] T2: data_reads=%0d oob_reads(0x00100088)=%0d", data_reads, oob_reads);
    $display("CHERI faults=%0d mepc=%h", faults, mepc);
    if (faults != 1 || mepc !== 32'h0010_008c || data_reads < 1 || oob_reads != 0) errors++;

    // -------------------------------------------------------------------------
    // T3: Temporal Safety Load Filter (CheriPPLBC=1) — CLC tag stripping
    // -------------------------------------------------------------------------
    $display("[TEST] 3. Load Filter (CheriPPLBC=1): compare clear and set revocation bit");
    clear_imem();
    imem[0] = 32'h0000_0197; // auipc c3, 0             (PCC cap @ 0x00100080, EX/LD/MC)
    imem[1] = 32'h0801_b303; // clc   c6, 0x80(c3)      (load cap @ 0x00100100)
    imem[2] = 32'h0003_2383; // lw    x7, 0(c6)         (must fault only in revoked case)
    imem[3] = 32'h0000_006f; // jal   x0, 0
    for (int revoked = 0; revoked <= 1; revoked++) begin
      preload_t3_cap = 1'b1;
      do_reset();
      preload_t3_cap = 1'b0;
      tsmap_rdata = revoked;
      repeat (50) @(posedge clk);
      $display("[OBSERVED] T3 revoked=%0d lookups=%0d clears=%0d c6_valid=%b target_reads=%0d faults=%0d mepc=%h",
               revoked, tsmap_lookups, clears, c6_valid, target_reads, faults, mepc);
      if (tsmap_lookups < 1 || data_reads < 2) errors++;
      if (revoked) begin
        if (clears < 1 || c6_valid !== 1'b0 || noncap_reads != 0 || faults != 1 || mepc !== 32'h0010_0088) errors++;
      end else if (clears != 0 || c6_valid !== 1'b1 || target_reads < 1 || faults != 0)
        errors++;
    end

    // -------------------------------------------------------------------------
    // T4: Background Pipelined Revoker (CheriTBRE=1) MMIO sweep
    // -------------------------------------------------------------------------
    $display("[TEST] 4. Background Revoker (CheriTBRE=1): kick sweep [0x00100100, 0x00100120)");
    clear_imem();
    imem[0] = 32'h0000_006f; // jal x0, 0 (main pipeline idle in loop)
    do_reset();
    repeat (6) @(posedge clk);
    @(negedge clk);
    mmreg_corein[31:0]  = 32'h0010_0100; // start_addr
    mmreg_corein[63:32] = 32'h0010_0120; // end_addr
    mmreg_corein[64]    = 1'b1;          // kick
    @(posedge clk);
    @(negedge clk);
    mmreg_corein[64]    = 1'b0;
    repeat (60) @(posedge clk);
    $display("[OBSERVED] T4: tbre_seen_active=%b range_reads=%0d tsmap_lookups=%0d", tbre_seen_active, range_reads, tsmap_lookups);
    if (!tbre_seen_active || range_reads != 8) errors++;

    // -------------------------------------------------------------------------
    // T5: Fetch smoke test with padded author stream (dv/cheriot/run/bin/instr_stream_example.vhx)
    // -------------------------------------------------------------------------
    $display("[TEST] 5. Fetch smoke test with padded author stream: instr_stream_example.vhx (32 instructions)");
    clear_imem();
    imem[0]  = 32'h03d001db; imem[1]  = 32'h200205b7; imem[2]  = 32'hf0058593; imem[3]  = 32'h20b1815b;
    imem[4]  = 32'h03c002db; imem[5]  = 32'h00000317; imem[6]  = 32'h08c3135b; imem[7]  = 32'h206282db;
    imem[8]  = 32'h03c2805b; imem[9]  = 32'h08800293; imem[10] = 32'h3002a073; imem[11] = 32'h00016289;
    imem[12] = 32'h80028293; imem[13] = 32'h3002b073; imem[14] = 32'h03d0055b; imem[15] = 32'h200025b7;
    imem[16] = 32'h00058593; imem[17] = 32'h20002637; imem[18] = 32'h03860613; imem[19] = 32'h00018e0d;
    imem[20] = 32'h20b502db; imem[21] = 32'h10c282db; imem[22] = 32'h00018205; imem[23] = 32'h22c281db;
    imem[24] = 32'h20002637; imem[25] = 32'h03860613; imem[26] = 32'h20c505db; imem[27] = 32'h200026b7;
    imem[28] = 32'h03868693; imem[29] = 32'h40c68633; imem[30] = 32'h000146d1; imem[31] = 32'h00000001;
    do_reset();
    repeat (80) @(posedge clk);
    $display("[OBSERVED] T5: stream_fetches=%0d fatal_seen=%b", instr_fetches, fatal_seen);
    if (instr_fetches < 10 || fatal_seen) errors++;

    if (errors != 0) $fatal(1, "[VERDICT] FAIL: %0d errors", errors);
    $display("[VERDICT] PASS: 5 directed groups including paired T3 controls");
    $finish;
  end
endmodule
