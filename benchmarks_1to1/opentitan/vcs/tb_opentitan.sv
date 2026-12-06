`timescale 1ns/1ps

module tb_opentitan;
  import ibex_pkg::*;

  logic        clk_i = 0;
  logic        rst_ni = 0;
  logic        instr_req_o, instr_gnt_i, instr_rvalid_i;
  logic [31:0] instr_addr_o, instr_rdata_i;
  logic [6:0]  instr_rdata_intg_i;
  logic        data_req_o, data_gnt_i, data_rvalid_i, data_we_o;
  logic [3:0]  data_be_o;
  logic [31:0] data_addr_o, data_wdata_o, data_rdata_i;
  logic [6:0]  data_wdata_intg_o, data_rdata_intg_i;
  logic        alert_minor_o, alert_major_internal_o, alert_major_bus_o, double_fault_seen_o;

  always #5 clk_i = ~clk_i;

  // Encode valid 39-bit SECDED ECC for instruction and data words
  logic [31:0] next_instr_data, next_data_data;
  logic [38:0] enc_instr, enc_data;

  prim_secded_inv_39_32_enc u_enc_instr (
    .data_i (next_instr_data),
    .data_o (enc_instr)
  );
  prim_secded_inv_39_32_enc u_enc_data (
    .data_i (next_data_data),
    .data_o (enc_data)
  );

  ibex_top #(
    .BaseIsa        (ibex_pkg::BaseIsaRV32I),
    .PMPEnable      (1'b1),
    .PMPNumRegions  (16),
    .RV32M          (ibex_pkg::RV32MFast),
    .RV32ZC         (ibex_pkg::RV32ZcaZcbZcmp),
    .RegFile        (ibex_pkg::RegFileFF),
    .ICache         (1'b0),
    .SecureIbex     (1'b1),
    .MemECC         (1'b1),
    .ICacheScramble (1'b0)
  ) u_dut (
    .clk_i                  (clk_i),
    .rst_ni                 (rst_ni),
    .test_en_i              (1'b0),
    .ram_cfg_icache_tag_i   ('0),
    .ram_cfg_icache_tag_o   (),
    .ram_cfg_icache_data_i  ('0),
    .ram_cfg_icache_data_o  (),
    .cheriot_enable_i       (IbexMuBiOff),
    .cheriot_enable_shadow_i(IbexMuBiOff),
    .cheriot_enable_cmp_i   (IbexMuBiOff),
    .hart_id_i              (32'd0),
    .boot_addr_i            (32'h0000_0000),
    .trvk_heap_base_addr_i  (32'd0),
    .instr_req_o            (instr_req_o),
    .instr_gnt_i            (instr_gnt_i),
    .instr_rvalid_i         (instr_rvalid_i),
    .instr_addr_o           (instr_addr_o),
    .instr_rdata_i          (instr_rdata_i),
    .instr_rdata_intg_i     (instr_rdata_intg_i),
    .instr_err_i            (1'b0),
    .data_req_o             (data_req_o),
    .data_gnt_i             (data_gnt_i),
    .data_rvalid_i          (data_rvalid_i),
    .data_we_o              (data_we_o),
    .data_be_o              (data_be_o),
    .data_addr_o            (data_addr_o),
    .data_wdata_o           (data_wdata_o),
    .data_wdata_intg_o      (data_wdata_intg_o),
    .data_tag_o             (),
    .data_rdata_i           (data_rdata_i),
    .data_rdata_intg_i      (data_rdata_intg_i),
    .data_tag_i             (IbexMuBiOff),
    .data_err_i             (1'b0),
    .trvk_revbm_req_o       (),
    .trvk_revbm_gnt_i       (1'b0),
    .trvk_revbm_rvalid_i    (1'b0),
    .trvk_revbm_addr_o      (),
    .trvk_revbm_rdata_i     (32'd0),
    .trvk_revbm_rdata_intg_i(7'd0),
    .trvk_revbm_err_i       (1'b0),
    .irq_software_i         (1'b0),
    .irq_timer_i            (1'b0),
    .irq_external_i         (1'b0),
    .irq_fast_i             (15'd0),
    .irq_nm_i               (1'b0),
    .scramble_key_valid_i   (1'b0),
    .scramble_key_i         ('0),
    .scramble_nonce_i       ('0),
    .scramble_req_o         (),
    .debug_req_i            (1'b0),
    .crash_dump_o           (),
    .double_fault_seen_o    (double_fault_seen_o),
    .fetch_enable_i         (IbexMuBiOn),
    .mcounteren_writable_i  (IbexMuBiOn),
    .alert_minor_o          (alert_minor_o),
    .alert_major_internal_o (alert_major_internal_o),
    .alert_major_bus_o      (alert_major_bus_o),
    .core_sleep_o           (),
    .scan_rst_ni            (1'b1)
  );

  // Program at 0x00000080:
  // 0x80: 05a00113  addi x2, x0, 0x5A
  // 0x84: 00010237  lui  x4, 0x10       (x4 = 0x00010000)
  // 0x88: 00222023  sw   x2, 0(x4)      (store 0x5A to 0x00010000)
  // 0x8c: 00422283  lw   x5, 4(x4)      (load 0x00010004 with injected ECC fault)
  // 0x90: 0000006f  jal  x0, 0
  function automatic logic [31:0] read_imem(input logic [31:0] addr);
    case (addr & 32'hFFFF_FFFC)
      32'h0000_0080: return 32'h05a0_0113;
      32'h0000_0084: return 32'h0001_0237;
      32'h0000_0088: return 32'h0022_2023;
      32'h0000_008c: return 32'h0042_2283;
      32'h0000_0090: return 32'h0000_006f;
      default:       return 32'h0000_0013;
    endcase
  endfunction

  assign instr_gnt_i = instr_req_o;
  assign data_gnt_i  = data_req_o;
  assign next_instr_data = read_imem(instr_addr_o);
  assign next_data_data  = 32'hCAFE_BABE;

  logic [31:0] stored_val;
  logic        saw_store;
  logic        saw_lockstep_clean;
  logic        saw_bus_alert;

  always_ff @(posedge clk_i) begin
    if (!rst_ni) begin
      instr_rvalid_i     <= 1'b0;
      instr_rdata_i      <= 32'h0000_0013;
      instr_rdata_intg_i <= 7'd0;
      data_rvalid_i      <= 1'b0;
      data_rdata_i       <= 32'd0;
      data_rdata_intg_i  <= 7'd0;
      stored_val         <= 32'd0;
      saw_store          <= 1'b0;
      saw_lockstep_clean <= 1'b0;
      saw_bus_alert      <= 1'b0;
    end else begin
      instr_rvalid_i <= instr_req_o;
      if (instr_req_o) begin
        instr_rdata_i      <= enc_instr[31:0];
        instr_rdata_intg_i <= enc_instr[38:32];
      end

      data_rvalid_i <= data_req_o;
      if (data_req_o) begin
        if (data_we_o && (data_addr_o & 32'hFFFF_FFFC) == 32'h0001_0000) begin
          stored_val         <= data_wdata_o;
          saw_store          <= 1'b1;
          saw_lockstep_clean <= !alert_major_internal_o && !alert_major_bus_o;
        end else if (!data_we_o && (data_addr_o & 32'hFFFF_FFFC) == 32'h0001_0004) begin
          data_rdata_i      <= enc_data[31:0];
          // Inject 1-bit SECDED ECC corruption on bus read
          data_rdata_intg_i <= enc_data[38:32] ^ 7'h01;
        end else begin
          data_rdata_i      <= enc_data[31:0];
          data_rdata_intg_i <= enc_data[38:32];
        end
      end

      if (alert_major_bus_o) saw_bus_alert <= 1'b1;
    end
  end

  initial begin
    rst_ni = 1'b0;
    repeat (5) @(posedge clk_i);
    rst_ni = 1'b1;

    repeat (300) begin
      @(posedge clk_i);
      if (saw_store && saw_bus_alert) break;
    end

    $display("======================================================================");
    $display("  OpenTitan (Dual-Core Lockstep Ibex + MemECC) Simulation Report");
    $display("======================================================================");
    $display("[TEST 1]   Dual-lockstep SECDED-protected boot -> sw 0x5A to 0x00010000");
    $display("[TEST 2]   Inject 1-bit ECC fault on lw 0x00010004 -> check alert_major_bus_o");
    $display("[OBSERVED] Stored Value = 0x%0h, Lockstep Clean = %0d, Bus Integrity Alert = %0d",
             stored_val, saw_lockstep_clean, saw_bus_alert);
    if (saw_store && stored_val == 32'h5a && saw_lockstep_clean && saw_bus_alert) begin
      $display("[VERDICT]  PASS: OpenTitan Dual-Ibex executed cleanly with lockstep (0x5a) and raised alert_major_bus_o=1 on ECC fault.");
    end else begin
      $display("[VERDICT]  FAIL: OpenTitan Dual-Ibex did not pass expected lockstep/ECC alert checks.");
      $fatal(1);
    end
    $display("======================================================================");
    $finish;
  end
endmodule
