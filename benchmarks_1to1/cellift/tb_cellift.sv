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

  logic [31:0] value, labels, keep, index_mask;
  // The program stores a clean word, the sum, the masked sum and a clean
  // payload at a computed address. The last address can alias store three.
  function automatic logic [31:0] rom_word(input logic [31:0] addr);
    case (addr)
      32'h00000080: return 32'h00010137; // lui  x2, 0x10
      32'h00000084: return 32'h05a00093; // addi x1, x0, 0x5A
      32'h00000088: return 32'h00112023; // sw   x1, 0(x2)   [T1]
      32'h0000008c: return 32'h00412183; // lw   x3, 4(x2)
      32'h00000090: return 32'h00118193; // addi x3, x3, 1
      32'h00000094: return 32'h00312423; // sw   x3, 8(x2)   [T2]
      32'h00000098: return 32'h0001f213 | (keep << 20);
      32'h0000009c: return 32'h00412623; // sw   x4, 12(x2)  [T3]
      32'h000000a0: return 32'h0001f213 | (index_mask << 20);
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
        data_rdata_i    <= value;
        data_rdata_i_t0 <= labels;
      end else begin
        data_rdata_i    <= 32'h0;
        data_rdata_i_t0 <= 32'h0;
      end
    end
  end

  int writes, reads;
  logic [31:0] addresses[4], payloads[4], address_tags[4], payload_tags[4];
  always @(posedge clk_i) begin
    if (!rst_ni) begin
      writes <= 0;
      reads <= 0;
    end else if (data_req_o) begin
      if (data_we_o) begin
        if (writes >= 4 || data_be_o !== 4'hf) $fatal(1,"Unexpected store");
        addresses[writes] <= data_addr_o;
        payloads[writes] <= data_wdata_o;
        address_tags[writes] <= data_addr_o_t0;
        payload_tags[writes] <= data_wdata_o_t0;
        writes <= writes + 1;
      end else begin
        if (data_addr_o !== 'h10004) $fatal(1,"Unexpected load");
        reads <= reads + 1;
      end
    end
  end

  int trials = 0, errors = 0;
  task automatic check_store(input int n, input logic [31:0] addr, data, atag, dtag);
    $display("TRACE %0d %0d %h %h %h %h", trials, n, addresses[n],
             payloads[n], address_tags[n], payload_tags[n]);
    if ({addresses[n],payloads[n],address_tags[n],payload_tags[n]} !==
        {addr,data,atag,dtag}) begin
      errors++;
      if (errors <= 10)
        $display("trial=%0d store=%0d input=%h labels=%h expected=%h/%h/%h/%h actual=%h/%h/%h/%h",
                 trials,n,value,labels,addr,data,atag,dtag,
                 addresses[n],payloads[n],address_tags[n],payload_tags[n]);
    end
  endtask

  task automatic trial(input logic [31:0] v, tag, mask, idx);
    logic [31:0] sum, ptr, subset, candidate, sum_tag, ptr_tag;
    if ($countones(tag) > 8 || mask > 'h7ff || (idx & ~32'h7fc) != 0)
      $fatal(1,"Unsupported test vector");
    sum = v + 1;
    ptr = 'h1000c + (sum & idx);
    sum_tag = 0;
    ptr_tag = 0;
    // Enumerate all assignments to the marked input bits. An output bit
    // depends on them iff at least one assignment changes that bit.
    subset = tag;
    do begin
      candidate = ((v & ~tag) | subset) + 1;
      sum_tag |= candidate ^ sum;
      ptr_tag |= ('h1000c + (candidate & idx)) ^ ptr;
      subset = (subset - 1) & tag;
    end while (subset != tag);

    @(negedge clk_i);
    rst_ni = 0;
    value = v;
    labels = tag;
    keep = mask;
    index_mask = idx;
    repeat (5) @(negedge clk_i);
    rst_ni = 1;
    repeat (80) @(negedge clk_i);
    if (reads != 1 || writes != 4) $fatal(1,"Incomplete program");
    trials++;
    check_store(0,'h10000,'h5a,0,0);
    check_store(1,'h10008,sum,0,sum_tag);
    check_store(2,'h1000c,sum & mask,0,sum_tag & mask);
    check_store(3,ptr,'h5a,ptr_tag,0);
    if (trials == 1) $display("Original vector: sum tag=%h address tag=%h",sum_tag,ptr_tag);
  endtask

  initial begin
    trial('h1234,'hff,0,'hc);
    for (int i=0; i<32; i++) begin
      trial(0,1 << i,'h555,'hc);
      trial('1,1 << i,'h2aa,'h3c);
    end
    for (int i=0; i<16; i++) begin
      trial(i,0,'h7ff,'hc);
      trial(i,'hf,i,i << 2);
    end
    $display("Trials=%0d stores=%0d mismatches=%0d",trials,4*trials,errors);
    if (errors) $fatal(1,"Dependency mismatch");
    $display("PASS CellIFT directed checks");
    $finish;
  end
endmodule
