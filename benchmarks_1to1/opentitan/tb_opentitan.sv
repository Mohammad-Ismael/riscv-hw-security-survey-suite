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

  int slot;
  logic [31:0] target;
  logic [38:0] fault;
  logic is_load;
  // A locked 4 KiB NAPOT range at 0x20000. Reset clears locks between trials.
  function automatic logic [31:0] read_imem(input logic [31:0] addr);
    case (addr & 32'hFFFF_FFFC)
      32'h0000_0080: return 32'h05a0_0113; // addi x2, x0, 0x5A
      32'h0000_0084: return 32'h0001_0237; // lui  x4, 0x10 (0x00010000)
      32'h0000_0088: return 32'h0022_2023; // sw   x2, 0(x4) [T1]
      32'h0000_008c: return 32'h1000_0393; // addi x7, x0, 0x100
      32'h0000_0090: return 32'h3053_9073; // csrrw x0, mtvec, x7
      32'h0000_0094: return 32'h0000_8437; // lui  x8, 0x8 (0x8000 = 0x20000>>2)
      'h98: return 32'h1ff4_0413; // x8 = 0x81ff
      'h9c: return 32'h3b04_1073 | (slot << 20); // pmpaddr[slot]
      'ha0: return 32'h0980_0513; // x10 = locked, NAPOT, no permissions
      'ha4: return 32'h0005_1513 | ((slot % 4) << 23); // shift by 8*byte
      'ha8: return 32'h3a05_1073 | ((slot / 4) << 20); // pmpcfg
      'hac: return ((target + 2048) & 32'hfffff000) | 32'h337;
      'hb0: return (target << 20) | 32'h30313; // addi x6,x6,lo
      'hb4: return is_load ? 32'h0003_2283 : 32'h0023_2023;
      'hb8: return 32'h0042_2283; // monitored read after access or trap
      'hbc: return 32'h0000_006f;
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

  int boots, accesses, traps, reads;
  logic internal_seen, bus_seen;
  logic [31:0] cause;
  always_ff @(posedge clk_i) begin
    if (!rst_ni) begin
      instr_rvalid_i <= 0;
      data_rvalid_i <= 0;
      boots <= 0;
      accesses <= 0;
      traps <= 0;
      reads <= 0;
      cause <= 0;
      internal_seen <= 0;
      bus_seen <= 0;
    end else begin
      instr_rvalid_i <= instr_req_o;
      {instr_rdata_intg_i,instr_rdata_i} <= enc_instr;
      data_rvalid_i <= data_req_o;
      {data_rdata_intg_i,data_rdata_i} <= enc_data;
      if (alert_major_internal_o) internal_seen <= 1;
      if (alert_major_bus_o) begin
        if (!reads) $fatal(1,"Early bus alert");
        bus_seen <= 1;
      end
      if (data_req_o) begin
        if (data_addr_o == target) begin
          if (data_we_o == is_load || (data_we_o && (data_be_o != 15 || data_wdata_o != 'h5a)))
            $fatal(1,"Unexpected target transaction");
          accesses <= accesses + 1;
        end else if (data_we_o && data_addr_o == 'h10000 && data_wdata_o == 'h5a)
          boots <= boots + 1;
        else if (data_we_o && data_addr_o == 'h10008) begin
          if (!reads) begin
            cause <= data_wdata_o;
            traps <= traps + 1;
          end
        end else if (!data_we_o && data_addr_o == 'h10004) begin
          reads <= reads + 1;
          {data_rdata_intg_i,data_rdata_i} <= enc_data ^ fault;
        end else $fatal(1,"Unexpected data request %h",data_addr_o);
      end
    end
  end

  task automatic trial(input int idx, input logic [31:0] addr,
                       input logic load, input logic [38:0] corruption);
    logic denied;
    denied = addr >= 'h20000 && addr < 'h21000;
    @(negedge clk_i);
    rst_ni = 0;
    slot = idx;
    target = addr;
    is_load = load;
    fault = corruption;
    repeat (6) @(negedge clk_i);
    rst_ni = 1;
    repeat (150) @(negedge clk_i);
    if (boots != 1 || reads != 1 || internal_seen || bus_seen != (|fault) ||
        accesses != (denied ? 0 : 1) || traps != (denied ? 1 : 0) ||
        (denied && cause != (load ? 5 : 7)))
      $fatal(1,"slot=%d addr=%h load=%b fault=%h boot=%d read=%d internal=%b bus=%b accesses=%d traps=%d cause=%h",
             slot,target,is_load,fault,boots,reads,internal_seen,bus_seen,accesses,traps,cause);
  endtask

  initial begin
    for (int i=0; i<16; i++) begin
      for (int op=0; op<2; op++) begin
        trial(i,'h1fffc,op[0],0);
        trial(i,'h20000,op[0],0);
        trial(i,'h20ffc,op[0],0);
        trial(i,'h21000,op[0],0);
      end
    end
    $display("PASS PMP: 16 entries, 64 denied and 64 allowed accesses");
    for (int i=0; i<39; i++) begin
      trial(1,'h21000,0,39'b1 << i);
      for (int j=i+1; j<39; j++)
        trial(1,'h21000,0,(39'b1 << i) | (39'b1 << j));
    end
    $display("PASS ECC: 39 single-bit and 741 double-bit alerts");
    trial(1,'h21000,0,0);
    // Perturb a registered shadow comparison input for one sample.
    force u_dut.gen_lockstep.u_ibex_lockstep.shadow_outputs_q = '1;
    #1;
    if (!u_dut.gen_lockstep.u_ibex_lockstep.outputs_mismatch || !alert_major_internal_o)
      $fatal(1,"Missing mismatch alert");
    @(negedge clk_i);
    release u_dut.gen_lockstep.u_ibex_lockstep.shadow_outputs_q;
    repeat (5) @(negedge clk_i);
    if (!internal_seen || alert_major_internal_o || bus_seen) $fatal(1,"Alert recovery");
    $display("PASS lockstep: clean, injected discrepancy and recovery");
    $finish;
  end
endmodule
