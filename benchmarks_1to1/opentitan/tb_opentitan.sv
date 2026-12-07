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
  // T1: Clean SECDED lockstep store 0x5A -> 0x00010000
  // T3: Configure mtvec=0x100 + PMP region 1 TOR [0x00020000, 0x00021000) L=1 R=W=X=0
  //     -> sw to 0x00020000 must trap (mcause=7 STORE_ACCESS_FAULT) with 0 bus writes
  // T2: lw 0x00010004 with 1-bit SECDED ECC fault -> alert_major_bus_o == 1
  function automatic logic [31:0] read_imem(input logic [31:0] addr);
    case (addr & 32'hFFFF_FFFC)
      32'h0000_0080: return 32'h05a0_0113; // addi x2, x0, 0x5A
      32'h0000_0084: return 32'h0001_0237; // lui  x4, 0x10 (0x00010000)
      32'h0000_0088: return 32'h0022_2023; // sw   x2, 0(x4) [T1]
      32'h0000_008c: return 32'h1000_0393; // addi x7, x0, 0x100
      32'h0000_0090: return 32'h3053_9073; // csrrw x0, mtvec, x7
      32'h0000_0094: return 32'h0000_8437; // lui  x8, 0x8 (0x8000 = 0x20000>>2)
      32'h0000_0098: return 32'h3b04_1073; // csrrw x0, pmpaddr0, x8
      32'h0000_009c: return 32'h0000_84b7; // lui  x9, 0x8
      32'h0000_00a0: return 32'h4004_8493; // addi x9, x9, 0x400 (0x8400 = 0x21000>>2)
      32'h0000_00a4: return 32'h3b14_9073; // csrrw x0, pmpaddr1, x9
      32'h0000_00a8: return 32'h0000_9537; // lui  x10, 0x9
      32'h0000_00ac: return 32'h8005_0513; // addi x10, x10, -2048 (0x8800: L=1,TOR,0)
      32'h0000_00b0: return 32'h3a05_1073; // csrrw x0, pmpcfg0, x10
      32'h0000_00b4: return 32'h0002_0337; // lui  x6, 0x20 (0x00020000)
      32'h0000_00b8: return 32'h0023_2023; // sw   x2, 0(x6) [T3 PMP-locked store]
      32'h0000_00bc: return 32'h0042_2283; // lw   x5, 4(x4) [T2 ECC fault]
      32'h0000_00c0: return 32'h0000_006f; // jal  x0, 0
      32'h0000_0100: return 32'h3420_25f3; // csrrs x11, mcause, x0
      32'h0000_0104: return 32'h00b2_2423; // sw   x11, 8(x4) -> 0x00010008
      32'h0000_0108: return 32'h3410_2f73; // csrrs x30, mepc, x0
      32'h0000_010c: return 32'h004f_0f13; // addi x30, x30, 4
      32'h0000_0110: return 32'h341f_1073; // csrrw x0, mepc, x30
      32'h0000_0114: return 32'h3020_0073; // mret
      default:       return 32'h0000_0013;
    endcase
  endfunction

  assign instr_gnt_i = instr_req_o;
  assign data_gnt_i  = data_req_o;
  assign next_instr_data = read_imem(instr_addr_o);
  assign next_data_data  = 32'hCAFE_BABE;

  logic [31:0] stored_val, pmp_mcause;
  logic        saw_store, saw_lockstep_clean, saw_bus_alert, saw_pmp_trap, pmp_bypass;
  int          err_cnt;

  always_ff @(posedge clk_i) begin
    if (!rst_ni) begin
      instr_rvalid_i     <= 1'b0;
      instr_rdata_i      <= 32'h0000_0013;
      instr_rdata_intg_i <= 7'd0;
      data_rvalid_i      <= 1'b0;
      data_rdata_i       <= 32'd0;
      data_rdata_intg_i  <= 7'd0;
      stored_val         <= 32'd0;
      pmp_mcause         <= 32'd0;
      saw_store          <= 1'b0;
      saw_lockstep_clean <= 1'b0;
      saw_bus_alert      <= 1'b0;
      saw_pmp_trap       <= 1'b0;
      pmp_bypass         <= 1'b0;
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
        end else if (data_we_o && (data_addr_o & 32'hFFFF_FFFC) == 32'h0001_0008) begin
          pmp_mcause   <= data_wdata_o;
          saw_pmp_trap <= 1'b1;
        end else if (data_we_o && (data_addr_o & 32'hFFFF_FFFC) == 32'h0002_0000) begin
          pmp_bypass <= 1'b1;
        end else if (!data_we_o && (data_addr_o & 32'hFFFF_FFFC) == 32'h0001_0004) begin
          data_rdata_i      <= enc_data[31:0];
          data_rdata_intg_i <= enc_data[38:32] ^ 7'h01; // 1-bit SECDED ECC fault
        end else begin
          data_rdata_i      <= enc_data[31:0];
          data_rdata_intg_i <= enc_data[38:32];
        end
      end

      if (alert_major_bus_o) saw_bus_alert <= 1'b1;
    end
  end

  initial begin
    err_cnt = 0;
    rst_ni  = 1'b0;
    repeat (5) @(posedge clk_i);
    rst_ni  = 1'b1;

    repeat (400) begin
      @(posedge clk_i);
      if (saw_store && saw_pmp_trap && saw_bus_alert) break;
    end

    $display("[TEST] 1. Dual-lockstep SECDED-protected boot -> sw 0x5A to 0x00010000");
    $display("[OBSERVED] T1: stored_val=0x%0h saw_lockstep_clean=%0d", stored_val, saw_lockstep_clean);
    if (!saw_store || stored_val != 32'h5a || !saw_lockstep_clean) err_cnt++;

    $display("[TEST] 2. 16-Region PMP M-mode lock [0x20000,0x21000) -> sw 0x00020000 traps (mcause=7)");
    $display("[OBSERVED] T2: saw_pmp_trap=%0d pmp_mcause=%0d pmp_bypass=%0d", saw_pmp_trap, pmp_mcause, pmp_bypass);
    if (!saw_pmp_trap || pmp_mcause != 32'd7 || pmp_bypass) err_cnt++;

    $display("[TEST] 3. 1-bit SECDED ECC fault injection on lw 0x00010004 -> alert_major_bus_o=1");
    $display("[OBSERVED] T3: saw_bus_alert=%0d alert_major_internal_o=%0d", saw_bus_alert, alert_major_internal_o);
    if (!saw_bus_alert || alert_major_internal_o) err_cnt++;

    if (err_cnt == 0) begin
      $display("[VERDICT] PASS: All 3 OpenTitan Lockstep/ECC/PMP parity tests passed with 0 errors.");
    end else begin
      $display("[VERDICT] FAIL: %0d errors in OpenTitan tests.", err_cnt);
      $fatal(1);
    end
    $finish;
  end
endmodule
