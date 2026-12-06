`timescale 1ns/1ps

module tb_dri5cy;
  logic        clk_i = 0;
  logic        rst_ni = 0;
  logic        instr_req_o, instr_gnt_i, instr_rvalid_i;
  logic [31:0] instr_addr_o, instr_rdata_i;
  logic        data_req_o, data_gnt_i, data_rvalid_i, data_we_o;
  logic [3:0]  data_be_o;
  logic [31:0] data_addr_o, data_wdata_o, data_rdata_i;
  logic [3:0]  data_rdata_i_tag;
  logic        data_gnt_i_tag, data_rvalid_i_tag, data_we_o_tag, data_wdata_o_tag;

  always #5 clk_i = ~clk_i;

  riscv_core u_dut (
    .clk_i               (clk_i),
    .rst_ni              (rst_ni),
    .clock_en_i          (1'b1),
    .test_en_i           (1'b0),
    .boot_addr_i         (32'h0000_0000),
    .core_id_i           (4'd0),
    .cluster_id_i        (6'd0),
    .instr_req_o         (instr_req_o),
    .instr_gnt_i         (instr_gnt_i),
    .instr_rvalid_i      (instr_rvalid_i),
    .instr_addr_o        (instr_addr_o),
    .instr_rdata_i       (instr_rdata_i),
    .data_req_o          (data_req_o),
    .data_gnt_i          (data_gnt_i),
    .data_rvalid_i       (data_rvalid_i),
    .data_we_o           (data_we_o),
    .data_be_o           (data_be_o),
    .data_addr_o         (data_addr_o),
    .data_wdata_o        (data_wdata_o),
    .data_rdata_i        (data_rdata_i),
    .data_err_i          (1'b0),
    .irq_i               (32'd0),
    .debug_req_i         (1'b0),
    .debug_gnt_o         (),
    .debug_rvalid_o      (),
    .debug_addr_i        (15'd0),
    .debug_we_i          (1'b0),
    .debug_wdata_i       (32'd0),
    .debug_rdata_o       (),
    .debug_halted_o      (),
    .debug_halt_i        (1'b0),
    .debug_resume_i      (1'b0),
    .fetch_enable_i      (1'b1),
    .core_busy_o         (),
    .ext_perf_counters_i ('0),
    .data_rdata_i_tag    (data_rdata_i_tag),
    .data_gnt_i_tag      (data_gnt_i_tag),
    .data_rvalid_i_tag   (data_rvalid_i_tag),
    .data_we_o_tag       (data_we_o_tag),
    .data_wdata_o_tag    (data_wdata_o_tag)
  );

  function automatic logic [31:0] read_imem(input logic [31:0] addr);
    case (addr & 32'hFFFF_FFFC)
      32'h0000_0080: return 32'h0000_b137; // lui x2, 0xb
      32'h0000_0084: return 32'h8a21_0113; // addi x2, x2, -1886 (x2 = 0x0a8a2 = Table II TPR, EN_SOURCE=1 bit 15)
      32'h0000_0088: return 32'h7001_1073; // csrrw x0, 0x700, x2 (TPR)
      32'h0000_008c: return 32'h7000_21f3; // csrrs x3, 0x700, x0
      32'h0000_0090: return 32'h0001_0237; // lui x4, 0x10
      32'h0000_0094: return 32'h0032_2023; // sw x3, 0(x4)
      32'h0000_0098: return 32'h0042_2283; // lw x5, 4(x4)
      32'h0000_009c: return 32'h0012_8313; // addi x6, x5, 1
      32'h0000_00a0: return 32'h0062_2423; // sw x6, 8(x4)
      32'h0000_00a4: return 32'h0000_006f; // jal x0, 0
      default:       return 32'h0000_0013;
    endcase
  endfunction

  assign instr_gnt_i     = instr_req_o;
  assign data_gnt_i      = data_req_o;
  assign data_gnt_i_tag  = data_req_o;

  logic [31:0] stored_tpr;
  logic [31:0] stored_prop_val;
  logic        stored_prop_tag;
  logic        saw_store_tpr;
  logic        saw_store_prop;

  always_ff @(posedge clk_i) begin
    if (!rst_ni) begin
      instr_rvalid_i    <= 1'b0;
      instr_rdata_i     <= 32'h0000_0013;
      data_rvalid_i     <= 1'b0;
      data_rvalid_i_tag <= 1'b0;
      data_rdata_i      <= 32'd0;
      data_rdata_i_tag  <= 4'd0;
      stored_tpr        <= 32'd0;
      stored_prop_val   <= 32'd0;
      stored_prop_tag   <= 1'b0;
      saw_store_tpr     <= 1'b0;
      saw_store_prop    <= 1'b0;
    end else begin
      instr_rvalid_i <= instr_req_o;
      if (instr_req_o) instr_rdata_i <= read_imem(instr_addr_o);

      data_rvalid_i     <= data_req_o;
      data_rvalid_i_tag <= data_req_o;
      if (data_req_o) begin
        if (data_we_o) begin
          if ((data_addr_o & 32'hFFFF_FFFC) == 32'h0001_0000) begin
            stored_tpr    <= data_wdata_o;
            saw_store_tpr <= 1'b1;
          end else if ((data_addr_o & 32'hFFFF_FFFC) == 32'h0001_0008) begin
            stored_prop_val <= data_wdata_o;
            stored_prop_tag <= data_wdata_o_tag;
            saw_store_prop  <= 1'b1;
          end
        end else if ((data_addr_o & 32'hFFFF_FFFC) == 32'h0001_0004) begin
          data_rdata_i     <= 32'h0000_0041;
          data_rdata_i_tag <= 4'b1111;
        end else begin
          data_rdata_i     <= 32'd0;
          data_rdata_i_tag <= 4'd0;
        end
      end
    end
  end

  initial begin
    rst_ni = 1'b0;
    repeat (5) @(posedge clk_i);
    rst_ni = 1'b1;

    repeat (300) begin
      @(posedge clk_i);
      if (saw_store_tpr && saw_store_prop) break;
    end

    $display("======================================================================");
    $display("  D-RI5CY (PULPino + Hardware DIFT) Synopsys VCS Simulation Report");
    $display("======================================================================");
    $display("[TEST 1]   Write/Read DIFT TPR CSR (0x700) = 0xa8a2 (Table II policy, EN_SOURCE=1) -> store to 0x00010000");
    $display("[TEST 2]   Load tainted word (0x41, tag=0xF) -> addi x6,x5,1 -> store x6 to 0x00010008");
    $display("[OBSERVED] Stored TPR = 0x%0h, Propagated Value = 0x%0h, Output DIFT Tag (data_wdata_o_tag) = %0d",
             stored_tpr, stored_prop_val, stored_prop_tag);
    if (saw_store_tpr && stored_tpr == 32'h0a8a2 && saw_store_prop && stored_prop_val == 32'h42 && stored_prop_tag == 1'b1) begin
      $display("[VERDICT]  PASS: D-RI5CY configured TPR (0x700)=0xa8a2, propagated 1-bit DIFT tag through ALU (0x41->0x42), and emitted data_wdata_o_tag=1.");
    end else begin
      $display("[VERDICT]  FAIL: D-RI5CY did not observe expected TPR or propagated DIFT tag.");
      $fatal(1);
    end
    $display("======================================================================");
    $finish;
  end
endmodule
