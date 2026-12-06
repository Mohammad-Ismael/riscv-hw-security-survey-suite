`timescale 1ns/1ps

module tb_cheriot;
  import ibex_pkg::*;
  import cheri_pkg::*;

  logic clk = 1'b0;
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
  logic [63:0] mmreg_coreout;
  logic        cheri_fatal_err;

  ibex_top #(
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
    .mmreg_corein_i(128'h0),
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

  logic [31:0] imem [0:15];
  logic [32:0] dmem_word;
  int instr_fetches;
  int data_writes;
  int data_reads;
  logic [31:0] written_val;

  initial begin
    for (int i = 0; i < 16; i++) imem[i] = 32'h00000013; // nop
    // Boot at 0x00100080
    imem[0] = 32'h00500093; // addi  x1, x0, 5
    imem[1] = 32'h00708113; // addi  x2, x1, 7
    imem[2] = 32'h00000197; // auipc x3, 0         (valid PCC-derived capability)
    imem[3] = 32'h0001a203; // lw    x4, 0(x3)     (authorized capability load)
    imem[4] = 32'h200102b7; // lui   x5, 0x20010   (untagged integer pointer)
    imem[5] = 32'h0022a023; // sw    x2, 0(x5)     (blocked by CHERIoT tag check)
    imem[6] = 32'h0000006f; // jal   x0, 0
  end

  assign instr_gnt = instr_req;
  assign data_gnt  = data_req;

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      instr_rvalid  <= 1'b0;
      instr_rdata   <= 32'h00000013;
      data_rvalid   <= 1'b0;
      data_rdata    <= 33'h0;
      dmem_word     <= 33'h0;
      instr_fetches <= 0;
      data_writes   <= 0;
      data_reads    <= 0;
      written_val   <= 32'h0;
    end else begin
      instr_rvalid <= instr_req;
      if (instr_req && instr_addr >= 32'h0010_0080 && instr_addr <= 32'h0010_0098)
        instr_rdata <= imem[(instr_addr - 32'h0010_0080) >> 2];
      else
        instr_rdata <= 32'h00000013;

      data_rvalid <= data_req;
      if (data_req && data_we) begin
        dmem_word   <= data_wdata;
        written_val <= data_wdata[31:0];
        data_writes <= data_writes + 1;
      end else if (data_req && !data_we) begin
        data_rdata  <= dmem_word;
        data_reads  <= data_reads + 1;
      end
      if (instr_req) instr_fetches <= instr_fetches + 1;
    end
  end

  initial begin
    rst_n = 1'b0;
    repeat (5) @(posedge clk);
    rst_n = 1'b1;
    repeat (80) @(posedge clk);
    $display("=== CHERIoT-Ibex VCS Spatial Safety & Capability Enforcement Test ===");
    $display("  Test Sequence at 0x00100080 (RV32E=1, CHERIoTEn=1, CheriPPLBC=1, CheriTBRE=1, DataWidth=33):");
    $display("    [1] auipc x3, 0 + lw x4, 0(x3)       -> Authorized load via valid PCC-derived capability");
    $display("    [2] lui x5, 0x20010 + sw x2, 0(x5)   -> Forged untagged integer pointer store (tag=0)");
    $display("  Observed Results:");
    $display("    - Instruction fetches (instr_req_o)  : %0d", instr_fetches);
    $display("    - Authorized data reads (lw via PCC) : %0d (expected >= 1)", data_reads);
    $display("    - Unauthorized data writes (sw tag=0): %0d (expected 0; blocked by capability tag check -> trap)", data_writes);
    $display("    - Data value leaked to memory        : %0d (expected 0), cheri_fatal_err=%b", written_val, cheri_fatal_err);
    if (instr_fetches > 0 && data_reads > 0 && data_writes == 0)
      $display("  [VERDICT] PASS: Valid capability load succeeded and untagged-pointer store was hardware-blocked.");
    else
      $display("  [VERDICT] FAIL: Unexpected memory access behavior.");
    $finish;
  end
endmodule
