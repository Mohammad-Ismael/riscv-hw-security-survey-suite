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
    .boot_addr_i         (32'h0000_0200),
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

  // Use the same aligned pointer for clean, unchecked and checked trials.
  logic [3:0] mask;
  logic check_address;
  int target_writes;
  int failed_denials = 0;
  logic saw_exception;
  function automatic logic [31:0] read_imem(input logic [31:0] addr);
    case (addr & 32'hFFFF_FFFC)
      32'h0000_0280: return 32'h0800_006f; // jal x0, 0x300
      32'h0000_0284: return 32'h0ee0_0613; // addi x12, x0, 0xee (trap handler)
      32'h0000_0288: return 32'h00c2_2c23; // sw x12, 24(x4) -> 0x00010018
      32'h0000_028c: return 32'h0000_006f; // jal x0, 0
      32'h0000_0300: return 32'h0000_b137; // lui x2, 0xb
      32'h0000_0304: return 32'h8a21_0113; // addi x2, x2, -1886 (0x0a8a2)
      32'h0000_0308: return 32'h7001_1073; // csrrw x0, 0x700, x2 (TPR)
      32'h0000_030c: return 32'h7000_21f3; // csrrs x3, 0x700, x0
      32'h0000_0310: return 32'h0001_0237; // lui x4, 0x10
      32'h0000_0314: return 32'h0032_2023; // sw x3, 0(x4) [T1]
      32'h0000_0318: return 32'h0042_2283; // lw x5, 4(x4)
      32'h0000_031c: return 32'h0012_8313; // addi x6, x5, 1
      32'h0000_0320: return 32'h0062_2423; // sw x6, 8(x4) [T2]
      32'h0000_0324: return check_address ? 32'h0010_03b7 : 32'h0000_03b7; // lui x7, 0x100 (0x00100000 = LOADSTORE_CHECK_DA)
      32'h0000_0328: return 32'h7013_9073; // csrrw x0, 0x701, x7 (TCR)
      32'h0000_032c: return 32'h7010_2473; // csrrs x8, 0x701, x0
      32'h0000_0330: return 32'h0082_2623; // sw x8, 12(x4) [TCR]
      32'h0000_0334: return 32'h0770_0513; // addi x10, x0, 0x77
      32'h0000_0338: return 32'h00a2_2823; // sw x10, 16(x4) [T3 untainted store]
      32'h0000_033c: return 32'h00a3_2023; // sw x10, 0(x6) [T4 tainted pointer store!]
      32'h0000_0340: return 32'hbad0_0593; // addi x11, x0, 0xbad (must not reach)
      32'h0000_0344: return 32'h00b2_2a23; // sw x11, 20(x4) (must not execute)
      32'h0000_0348: return 32'h0000_006f; // jal x0, 0
      default:       return 32'h0000_0013;
    endcase
  endfunction

  assign instr_gnt_i    = instr_req_o;
  assign data_gnt_i     = data_req_o;
  assign data_gnt_i_tag = data_req_o;

  logic [31:0] stored_tpr, stored_prop_val, stored_tcr, clean_store_val, trap_sentinel;
  logic        stored_prop_tag;
  logic        saw_store_tpr, saw_store_prop, saw_store_tcr, saw_clean_store;
  logic        saw_dift_trap, saw_bypass_store;

  always_ff @(posedge clk_i) begin
    if (!rst_ni) begin
      target_writes <= 0;
      saw_exception <= 0;
      instr_rvalid_i    <= 1'b0;
      instr_rdata_i     <= 32'h0000_0013;
      data_rvalid_i     <= 1'b0;
      data_rvalid_i_tag <= 1'b0;
      data_rdata_i      <= 32'd0;
      data_rdata_i_tag  <= 4'd0;
      stored_tpr        <= 32'd0;
      stored_prop_val   <= 32'd0;
      stored_tcr        <= 32'd0;
      clean_store_val   <= 32'd0;
      trap_sentinel     <= 32'd0;
      stored_prop_tag   <= 1'b0;
      saw_store_tpr     <= 1'b0;
      saw_store_prop    <= 1'b0;
      saw_store_tcr     <= 1'b0;
      saw_clean_store   <= 1'b0;
      saw_dift_trap     <= 1'b0;
      saw_bypass_store  <= 1'b0;
    end else begin
      if (u_dut.id_stage_i.exception_tag || u_dut.exception_tag)
        saw_exception <= 1;
      instr_rvalid_i <= instr_req_o;
      if (instr_req_o) instr_rdata_i <= read_imem(instr_addr_o);

      data_rvalid_i     <= data_req_o;
      data_rvalid_i_tag <= data_req_o;
      if (data_req_o) begin
        if (data_we_o || data_we_o_tag) begin
          if ({data_we_o, data_we_o_tag, data_be_o} !== 6'b11_1111)
            $fatal(1, "Incomplete data/tag write at %h", data_addr_o);
          if (data_addr_o == 32'h44) begin
            target_writes <= target_writes + 1;
            if (data_wdata_o !== 32'h77) $fatal(1, "Wrong target data");
          end else if ((data_addr_o & 32'hFFFF_FFFC) == 32'h0001_0000) begin
            stored_tpr    <= data_wdata_o;
            saw_store_tpr <= 1'b1;
          end else if ((data_addr_o & 32'hFFFF_FFFC) == 32'h0001_0008) begin
            stored_prop_val <= data_wdata_o;
            stored_prop_tag <= data_wdata_o_tag;
            saw_store_prop  <= 1'b1;
          end else if ((data_addr_o & 32'hFFFF_FFFC) == 32'h0001_000c) begin
            stored_tcr    <= data_wdata_o;
            saw_store_tcr <= 1'b1;
          end else if ((data_addr_o & 32'hFFFF_FFFC) == 32'h0001_0010) begin
            clean_store_val <= data_wdata_o;
            saw_clean_store <= 1'b1;
          end else if ((data_addr_o & 32'hFFFF_FFFC) == 32'h0001_0014) begin
            saw_bypass_store <= 1'b1;
          end else if ((data_addr_o & 32'hFFFF_FFFC) == 32'h0001_0018) begin
            trap_sentinel <= data_wdata_o;
            saw_dift_trap <= 1'b1;
          end else $fatal(1, "Unexpected write %h", data_addr_o);
        end else if ((data_addr_o & 32'hFFFF_FFFC) == 32'h0001_0004) begin
          data_rdata_i     <= 32'h0000_0043;
          data_rdata_i_tag <= mask;
        end else begin
          data_rdata_i     <= 32'd0;
          data_rdata_i_tag <= 4'd0;
        end
      end
    end
  end

  task automatic trial(input logic [3:0] tags, input logic enable_check);
    logic deny;
    deny = enable_check && (|tags);
    @(negedge clk_i);
    rst_ni = 0;
    mask = tags;
    check_address = enable_check;
    repeat (5) @(negedge clk_i);
    rst_ni = 1;
    repeat (500) begin
      @(negedge clk_i);
      if (saw_dift_trap || saw_bypass_store) break;
    end
    repeat (15) @(negedge clk_i);
    $display("mask=%h check=%b result=%h tag=%b writes=%0d exception=%b handler=%h continuation=%b",
             tags, enable_check, stored_prop_val, stored_prop_tag, target_writes,
             saw_exception, trap_sentinel, saw_bypass_store);
    if (!saw_store_tpr || stored_tpr !== 32'ha8a2 ||
        !saw_store_tcr || stored_tcr !== (enable_check ? 32'h100000 : 0))
      $fatal(1, "Policy readback failed");
    if (!saw_store_prop || stored_prop_val !== 32'h44 || stored_prop_tag !== (|tags))
      $fatal(1, "Load/add/store propagation mismatch");
    if (!saw_clean_store || clean_store_val !== 32'h77)
      $fatal(1, "Clean store failed");
    if ((!deny && target_writes != 1) || saw_exception !== deny ||
        saw_dift_trap !== deny || saw_bypass_store !== !deny ||
        trap_sentinel !== (deny ? 32'hee : 0))
      $fatal(1, "Unexpected enforcement outcome");
    if (deny && target_writes != 0)
      failed_denials++;
  endtask

  initial begin
    for (int i = 0; i < 16; i++) begin
      trial(i[3:0], 0);
      trial(i[3:0], 1);
    end
    $display("[SUMMARY] 32 propagation checks, 17 permitted controls, 15 traps, %0d failed denials", failed_denials);
    if (failed_denials != 0) $fatal(1, "Denied target received writes");
    $display("[VERDICT] PASS: 32 directed trials");
    $finish;
  end
endmodule
