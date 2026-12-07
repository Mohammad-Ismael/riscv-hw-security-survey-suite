`timescale 1ns/1ps
module tb_cellift;
  logic        clk_i = 1'b0;
  logic        rst_ni = 1'b0;

  // Instruction interface
  logic        instr_req_o;
  logic        instr_gnt_i;
  logic        instr_rvalid_i;
  logic [31:0] instr_addr_o;
  logic [31:0] instr_rdata_i;

  // Data interface
  logic        data_req_o;
  logic        data_gnt_i;
  logic        data_rvalid_i;
  logic        data_we_o;
  logic [3:0]  data_be_o;
  logic [31:0] data_addr_o;
  logic [31:0] data_wdata_o;
  logic [31:0] data_rdata_i;
  logic [31:0] data_rdata_i_t0;
  logic [31:0] data_wdata_o_t0;

  // Unused / tie-off outputs
  logic [1:0]  ram_cfg_icache_tag_o, ram_cfg_icache_data_o;
  logic [6:0]  data_wdata_intg_o, data_wdata_intg_o_t0;
  logic [3:0]  data_tag_o, data_tag_o_t0;
  logic        trvk_revbm_req_o, trvk_revbm_req_o_t0;
  logic [31:0] trvk_revbm_addr_o, trvk_revbm_addr_o_t0;
  logic        scramble_req_o, scramble_req_o_t0;
  logic [159:0] crash_dump_o, crash_dump_o_t0;
  logic        double_fault_seen_o, double_fault_seen_o_t0;
  logic        alert_minor_o, alert_minor_o_t0;
  logic        alert_major_internal_o, alert_major_internal_o_t0;
  logic        alert_major_bus_o, alert_major_bus_o_t0;
  logic        core_sleep_o, core_sleep_o_t0;
  logic        lockstep_cmp_en_o, lockstep_cmp_en_o_t0;
  logic        data_req_shadow_o, data_req_shadow_o_t0;
  logic        data_we_shadow_o, data_we_shadow_o_t0;
  logic [3:0]  data_be_shadow_o, data_be_shadow_o_t0;
  logic [31:0] data_addr_shadow_o, data_addr_shadow_o_t0;
  logic [31:0] data_wdata_shadow_o, data_wdata_shadow_o_t0;
  logic [6:0]  data_wdata_intg_shadow_o, data_wdata_intg_shadow_o_t0;
  logic        instr_req_shadow_o, instr_req_shadow_o_t0;
  logic [31:0] instr_addr_shadow_o, instr_addr_shadow_o_t0;
  logic        trvk_revbm_req_shadow_o, trvk_revbm_req_shadow_o_t0;
  logic [31:0] trvk_revbm_addr_shadow_o, trvk_revbm_addr_shadow_o_t0;
  logic [31:0] data_addr_o_t0, instr_addr_o_t0;
  logic [3:0]  data_be_o_t0;
  logic        data_req_o_t0, data_we_o_t0, instr_req_o_t0;
  logic [1:0]  ram_cfg_icache_tag_o_t0, ram_cfg_icache_data_o_t0;

  always #5 clk_i = ~clk_i;

  ibex_top dut (
    .clk_i                      (clk_i),
    .rst_ni                     (rst_ni),
    .test_en_i                  (1'b0),
    .ram_cfg_icache_tag_i       (10'b0),
    .ram_cfg_icache_tag_o       (ram_cfg_icache_tag_o),
    .ram_cfg_icache_data_i      (10'b0),
    .ram_cfg_icache_data_o      (ram_cfg_icache_data_o),
    .cheriot_enable_i           (1'b0),
    .cheriot_enable_shadow_i    (1'b0),
    .cheriot_enable_cmp_i       (1'b0),
    .hart_id_i                  (32'b0),
    .boot_addr_i                (32'h00000000),
    .trvk_heap_base_addr_i      (32'b0),
    .instr_req_o                (instr_req_o),
    .instr_gnt_i                (instr_gnt_i),
    .instr_rvalid_i             (instr_rvalid_i),
    .instr_addr_o               (instr_addr_o),
    .instr_rdata_i              (instr_rdata_i),
    .instr_rdata_intg_i         (7'b0),
    .instr_err_i                (1'b0),
    .data_req_o                 (data_req_o),
    .data_gnt_i                 (data_gnt_i),
    .data_rvalid_i              (data_rvalid_i),
    .data_we_o                  (data_we_o),
    .data_be_o                  (data_be_o),
    .data_addr_o                (data_addr_o),
    .data_wdata_o               (data_wdata_o),
    .data_wdata_intg_o          (data_wdata_intg_o),
    .data_tag_o                 (data_tag_o),
    .data_rdata_i               (data_rdata_i),
    .data_rdata_intg_i          (7'b0),
    .data_tag_i                 (4'b0),
    .data_err_i                 (1'b0),
    .trvk_revbm_req_o           (trvk_revbm_req_o),
    .trvk_revbm_gnt_i           (1'b0),
    .trvk_revbm_rvalid_i        (1'b0),
    .trvk_revbm_addr_o          (trvk_revbm_addr_o),
    .trvk_revbm_rdata_i         (32'b0),
    .trvk_revbm_rdata_intg_i    (7'b0),
    .trvk_revbm_err_i           (1'b0),
    .irq_software_i             (1'b0),
    .irq_timer_i                (1'b0),
    .irq_external_i             (1'b0),
    .irq_fast_i                 (15'b0),
    .irq_nm_i                   (1'b0),
    .scramble_key_valid_i       (1'b0),
    .scramble_key_i             (128'b0),
    .scramble_nonce_i           (64'b0),
    .scramble_req_o             (scramble_req_o),
    .debug_req_i                (1'b0),
    .crash_dump_o               (crash_dump_o),
    .double_fault_seen_o        (double_fault_seen_o),
    .fetch_enable_i             (4'b0101),
    .mcounteren_writable_i      (1'b1),
    .alert_minor_o              (alert_minor_o),
    .alert_major_internal_o     (alert_major_internal_o),
    .alert_major_bus_o          (alert_major_bus_o),
    .core_sleep_o               (core_sleep_o),
    .scan_rst_ni                (1'b1),
    .lockstep_cmp_en_o          (lockstep_cmp_en_o),
    .data_req_shadow_o          (data_req_shadow_o),
    .data_we_shadow_o           (data_we_shadow_o),
    .data_be_shadow_o           (data_be_shadow_o),
    .data_addr_shadow_o         (data_addr_shadow_o),
    .data_wdata_shadow_o        (data_wdata_shadow_o),
    .data_wdata_intg_shadow_o   (data_wdata_intg_shadow_o),
    .instr_req_shadow_o         (instr_req_shadow_o),
    .instr_addr_shadow_o        (instr_addr_shadow_o),
    .trvk_revbm_req_shadow_o    (trvk_revbm_req_shadow_o),
    .trvk_revbm_addr_shadow_o   (trvk_revbm_addr_shadow_o),
    // CellIFT taint shadow inputs (all 0 except data_rdata_i_t0)
    .boot_addr_i_t0             (32'b0),
    .cheriot_enable_cmp_i_t0    (1'b0),
    .cheriot_enable_i_t0        (1'b0),
    .cheriot_enable_shadow_i_t0 (1'b0),
    .data_err_i_t0              (1'b0),
    .data_gnt_i_t0              (1'b0),
    .data_rdata_i_t0            (data_rdata_i_t0),
    .data_rdata_intg_i_t0       (7'b0),
    .data_rvalid_i_t0           (1'b0),
    .data_tag_i_t0              (4'b0),
    .debug_req_i_t0             (1'b0),
    .fetch_enable_i_t0          (4'b0),
    .hart_id_i_t0               (32'b0),
    .instr_err_i_t0             (1'b0),
    .instr_gnt_i_t0             (1'b0),
    .instr_rdata_i_t0           (32'b0),
    .instr_rdata_intg_i_t0      (7'b0),
    .instr_rvalid_i_t0          (1'b0),
    .irq_external_i_t0          (1'b0),
    .irq_fast_i_t0              (15'b0),
    .irq_nm_i_t0                (1'b0),
    .irq_software_i_t0          (1'b0),
    .irq_timer_i_t0             (1'b0),
    .mcounteren_writable_i_t0   (1'b0),
    .ram_cfg_icache_data_i_t0   (10'b0),
    .ram_cfg_icache_tag_i_t0    (10'b0),
    .scramble_key_i_t0          (128'b0),
    .scramble_key_valid_i_t0    (1'b0),
    .scramble_nonce_i_t0        (64'b0),
    .trvk_heap_base_addr_i_t0   (32'b0),
    .trvk_revbm_err_i_t0        (1'b0),
    .trvk_revbm_gnt_i_t0        (1'b0),
    .trvk_revbm_rdata_i_t0      (32'b0),
    .trvk_revbm_rdata_intg_i_t0 (7'b0),
    .trvk_revbm_rvalid_i_t0     (1'b0),
    // CellIFT taint shadow outputs
    .alert_major_bus_o_t0       (alert_major_bus_o_t0),
    .alert_major_internal_o_t0  (alert_major_internal_o_t0),
    .alert_minor_o_t0           (alert_minor_o_t0),
    .core_sleep_o_t0            (core_sleep_o_t0),
    .crash_dump_o_t0            (crash_dump_o_t0),
    .data_addr_o_t0             (data_addr_o_t0),
    .data_addr_shadow_o_t0      (data_addr_shadow_o_t0),
    .data_be_o_t0               (data_be_o_t0),
    .data_be_shadow_o_t0        (data_be_shadow_o_t0),
    .data_req_o_t0              (data_req_o_t0),
    .data_req_shadow_o_t0       (data_req_shadow_o_t0),
    .data_tag_o_t0              (data_tag_o_t0),
    .data_wdata_intg_o_t0       (data_wdata_intg_o_t0),
    .data_wdata_intg_shadow_o_t0(data_wdata_intg_shadow_o_t0),
    .data_wdata_o_t0            (data_wdata_o_t0),
    .data_wdata_shadow_o_t0     (data_wdata_shadow_o_t0),
    .data_we_o_t0               (data_we_o_t0),
    .data_we_shadow_o_t0        (data_we_shadow_o_t0),
    .double_fault_seen_o_t0     (double_fault_seen_o_t0),
    .instr_addr_o_t0            (instr_addr_o_t0),
    .instr_addr_shadow_o_t0     (instr_addr_shadow_o_t0),
    .instr_req_o_t0             (instr_req_o_t0),
    .instr_req_shadow_o_t0      (instr_req_shadow_o_t0),
    .lockstep_cmp_en_o_t0       (lockstep_cmp_en_o_t0),
    .ram_cfg_icache_data_o_t0   (ram_cfg_icache_data_o_t0),
    .ram_cfg_icache_tag_o_t0    (ram_cfg_icache_tag_o_t0),
    .scramble_req_o_t0          (scramble_req_o_t0),
    .trvk_revbm_addr_o_t0       (trvk_revbm_addr_o_t0),
    .trvk_revbm_addr_shadow_o_t0(trvk_revbm_addr_shadow_o_t0),
    .trvk_revbm_req_o_t0        (trvk_revbm_req_o_t0),
    .trvk_revbm_req_shadow_o_t0 (trvk_revbm_req_shadow_o_t0)
  );

  // Simple instruction ROM (boot at 0x00000080):
  //   T1: 0x80..0x88: sw x1=0x5A -> 0x00010000 (clean store, t0=0)
  //   T2: 0x8c..0x94: lw x3=0x1234(t0=0xFF) -> addi x3,1 -> sw 0x00010008 (carry taint t0=0x1FF)
  //   T3: 0x98..0x9c: andi x4,x3,0 -> sw x4 -> 0x0001000c (bit-level sanitization t0=0)
  //   T4: 0xa0..0xa8: andi x4,x3,0xc -> add x5,x2,x4 -> sw x1,12(x5) -> 0x00010010 (addr_t0!=0, wdata_t0=0)
  function automatic logic [31:0] rom_word(input logic [31:0] addr);
    case (addr)
      32'h00000080: return 32'h00010137; // lui  x2, 0x10
      32'h00000084: return 32'h05a00093; // addi x1, x0, 0x5A
      32'h00000088: return 32'h00112023; // sw   x1, 0(x2)   [T1]
      32'h0000008c: return 32'h00412183; // lw   x3, 4(x2)
      32'h00000090: return 32'h00118193; // addi x3, x3, 1
      32'h00000094: return 32'h00312423; // sw   x3, 8(x2)   [T2]
      32'h00000098: return 32'h0001f213; // andi x4, x3, 0
      32'h0000009c: return 32'h00412623; // sw   x4, 12(x2)  [T3]
      32'h000000a0: return 32'h00c1f213; // andi x4, x3, 0xc
      32'h000000a4: return 32'h004102b3; // add  x5, x2, x4
      32'h000000a8: return 32'h0012a623; // sw   x1, 12(x5)  [T4]
      default:      return 32'h0000006f;
    endcase
  endfunction

  assign instr_gnt_i = instr_req_o;
  assign data_gnt_i  = data_req_o;

  always @(posedge clk_i) begin
    if (!rst_ni) begin
      instr_rvalid_i  <= 1'b0;
      instr_rdata_i   <= 32'h00000013;
      data_rvalid_i   <= 1'b0;
      data_rdata_i    <= 32'h0;
      data_rdata_i_t0 <= 32'h0;
    end else begin
      instr_rvalid_i <= instr_req_o;
      if (instr_req_o) instr_rdata_i <= rom_word(instr_addr_o);

      data_rvalid_i <= data_req_o;
      if (data_req_o && !data_we_o && data_addr_o == 32'h00010004) begin
        data_rdata_i    <= 32'h00001234;
        data_rdata_i_t0 <= 32'h000000ff;
      end else begin
        data_rdata_i    <= 32'h0;
        data_rdata_i_t0 <= 32'h0;
      end
    end
  end

  logic [31:0] clean_val = 32'h0, clean_taint = 32'hFFFFFFFF;
  logic [31:0] taint_val = 32'h0, taint_taint = 32'h0;
  logic [31:0] san_val   = 32'hFFFFFFFF, san_taint = 32'hFFFFFFFF;
  logic [31:0] ptr_val   = 32'h0, ptr_wdata_t0 = 32'hFFFFFFFF, ptr_addr_t0 = 32'h0;
  bit saw_clean = 0, saw_taint = 0, saw_san = 0, saw_ptr = 0;
  int err_cnt = 0;

  always @(posedge clk_i) begin
    if (rst_ni && data_req_o && data_we_o) begin
      if (data_addr_o == 32'h00010000) begin
        clean_val   <= data_wdata_o;
        clean_taint <= data_wdata_o_t0;
        saw_clean   <= 1'b1;
      end else if (data_addr_o == 32'h00010008) begin
        taint_val   <= data_wdata_o;
        taint_taint <= data_wdata_o_t0;
        saw_taint   <= 1'b1;
      end else if (data_addr_o == 32'h0001000c) begin
        san_val   <= data_wdata_o;
        san_taint <= data_wdata_o_t0;
        saw_san   <= 1'b1;
      end else if (data_addr_o == 32'h00010010) begin
        ptr_val      <= data_wdata_o;
        ptr_wdata_t0 <= data_wdata_o_t0;
        ptr_addr_t0  <= data_addr_o_t0;
        saw_ptr      <= 1'b1;
      end
    end
  end

  initial begin
    err_cnt = 0;
    repeat (4) @(posedge clk_i);
    rst_ni = 1'b1;
    repeat (100) begin
      @(posedge clk_i);
      if (saw_clean && saw_taint && saw_san && saw_ptr) break;
    end

    $display("[TEST] 1. Untainted store (sw 0x5A -> 0x00010000) checks zero false taint");
    $display("[OBSERVED] T1: saw=%0d val=0x%08x wdata_t0=0x%08x", saw_clean, clean_val, clean_taint);
    if (!saw_clean || clean_val != 32'h0000005a || clean_taint != 32'h0) err_cnt++;

    $display("[TEST] 2. Tainted lw (0x1234, t0=0xFF) -> addi +1 -> sw 0x00010008 (carry taint)");
    $display("[OBSERVED] T2: saw=%0d val=0x%08x wdata_t0=0x%08x", saw_taint, taint_val, taint_taint);
    if (!saw_taint || taint_val != 32'h00001235 || taint_taint != 32'h000001ff) err_cnt++;

    $display("[TEST] 3. Bit-level sanitization (andi x4,x3,0 -> sw 0x0001000c, expect t0=0)");
    $display("[OBSERVED] T3: saw=%0d val=0x%08x wdata_t0=0x%08x", saw_san, san_val, san_taint);
    if (!saw_san || san_val != 32'h0 || san_taint != 32'h0) err_cnt++;

    $display("[TEST] 4. Tainted pointer store (andi 0xc -> add -> sw x1,12(x5) -> 0x00010010)");
    $display("[OBSERVED] T4: saw=%0d val=0x%08x wdata_t0=0x%08x addr_t0=0x%08x", saw_ptr, ptr_val, ptr_wdata_t0, ptr_addr_t0);
    if (!saw_ptr || ptr_val != 32'h0000005a || ptr_wdata_t0 != 32'h0 || ptr_addr_t0 == 32'h0) err_cnt++;

    if (err_cnt == 0) begin
      $display("[VERDICT] PASS: All 4 CellIFT precision & taint-tracking tests passed with 0 errors.");
    end else begin
      $display("[VERDICT] FAIL: %0d errors in CellIFT tests.", err_cnt);
      $fatal(1);
    end
    $finish;
  end
endmodule
