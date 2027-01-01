`timescale 1ns/1ps

module tb_spearv;
  import ariane_pkg::*;
  import ariane_axi::*;

  logic clk_i = 1'b0;
  logic rst_ni = 1'b0;

  always #10.0 clk_i = ~clk_i; // 50 MHz (20.0 ns)

  ariane_axi::req_t  axi_req;
  ariane_axi::resp_t axi_resp;

  ariane #(
    .ArianeCfg(ariane_pkg::ArianeDefaultConfig)
  ) dut (
    .clk_i       (clk_i),
    .rst_ni      (rst_ni),
    .boot_addr_i (64'h0000_0000_8000_0000),
    .hart_id_i   (64'd0),
    .irq_i       (2'b00),
    .ipi_i       (1'b0),
    .time_irq_i  (1'b0),
    .debug_req_i (1'b0),
    .axi_req_o   (axi_req),
    .axi_resp_i  (axi_resp)
  );

  // Simple 64-bit AXI4 Slave Memory (64 KiB @ 0x8000_0000)
  localparam int MEM_WORDS = 8192;
  logic [63:0] mem [0:MEM_WORDS-1];

  // AXI Read State
  logic        rd_active;
  logic [63:0] rd_addr;
  logic [7:0]  rd_len;
  logic [3:0]  rd_id;

  // AXI Write State
  logic        aw_seen;
  logic [63:0] wr_addr;
  logic [3:0]  wr_id;
  logic        b_pending;

  assign axi_resp.ar_ready = !rd_active;
  assign axi_resp.r_valid  = rd_active;
  assign axi_resp.r.id     = rd_id;
  assign axi_resp.r.data   = (rd_addr[63:16] == 48'h8000) ? mem[rd_addr[15:3]] : 64'h0;
  assign axi_resp.r.resp   = 2'b00;
  assign axi_resp.r.last   = (rd_len == 8'd0);
  assign axi_resp.r.user   = '0;

  assign axi_resp.aw_ready = !aw_seen && !b_pending;
  assign axi_resp.w_ready  = aw_seen && !b_pending;
  assign axi_resp.b_valid  = b_pending;
  assign axi_resp.b.id     = wr_id;
  assign axi_resp.b.resp   = 2'b00;
  assign axi_resp.b.user   = '0;

  always @(posedge clk_i or negedge rst_ni) begin
    if (!rst_ni) begin
      rd_active <= 1'b0;
      rd_addr   <= 64'd0;
      rd_len    <= 8'd0;
      rd_id     <= 4'd0;
      aw_seen   <= 1'b0;
      wr_addr   <= 64'd0;
      wr_id     <= 4'd0;
      b_pending <= 1'b0;
    end else begin
      if (!rd_active && axi_req.ar_valid) begin
        rd_active <= 1'b1;
        rd_addr   <= axi_req.ar.addr;
        rd_len    <= axi_req.ar.len;
        rd_id     <= axi_req.ar.id;
      end else if (rd_active && axi_req.r_ready) begin
        if (rd_len == 8'd0) begin
          rd_active <= 1'b0;
        end else begin
          rd_len  <= rd_len - 8'd1;
          rd_addr <= rd_addr + 64'd8;
        end
      end

      if (!aw_seen && !b_pending && axi_req.aw_valid) begin
        aw_seen <= 1'b1;
        wr_addr <= axi_req.aw.addr;
        wr_id   <= axi_req.aw.id;
      end
      if (aw_seen && !b_pending && axi_req.w_valid) begin
        if (wr_addr[63:16] == 48'h8000) begin
          for (int b = 0; b < 8; b++) begin
            if (axi_req.w.strb[b])
              mem[wr_addr[15:3]][b*8 +: 8] <= axi_req.w.data[b*8 +: 8];
          end
        end
        wr_addr <= wr_addr + 64'd8;
        if (axi_req.w.last) begin
          aw_seen   <= 1'b0;
          b_pending <= 1'b1;
        end
      end
      if (b_pending && axi_req.b_ready) begin
        b_pending <= 1'b0;
      end
    end
  end

  int pc, cases, errors, writes, walks, tags, faults, target_reads;
  bit distinct_asid;
  int timeouts;
  always @(posedge clk_i) begin
    if (!rst_ni) begin
      writes <= 0;
      faults <= 0;
      target_reads <= 0;
      walks <= 0;
      tags <= 0;
    end else begin
      if (dut.ex_commit.valid) faults <= faults + 1;
      if (axi_req.aw_valid && axi_resp.aw_ready && axi_req.aw.addr[63:12] == 'h80008)
        writes <= writes + 1;
      if (axi_req.ar_valid && axi_resp.ar_ready) begin
        case (axi_req.ar.addr[63:12])
          'h80002,'h80004,'h80006: walks <= walks + 1;
          'h80008: target_reads <= target_reads + 1;
          'h8000a: tags <= tags + 1;
          default: ;
        endcase
      end
    end
  end

  task automatic emit(input logic [31:0] insn);
    mem[pc/2][32*(pc%2) +: 32] = insn;
    pc++;
  endtask

  task automatic csr(input int number, val, offset);
    emit((val << 20) | 'h93); // addi x1,x0,val
    emit((number << 20) | 'h9073); // csrw csr,x1
    emit((number << 20) | 'h2173); // csrr x2,csr
    emit(((offset >> 5) << 25) | 'h253023 | ((offset & 31) << 7)); // sd x2,offset(x10)
  endtask

  task automatic run_case(input int mode, ctrl, input bit store_op,
                          input bit enclave, imm, mutable_pt, input bit deny);
    int stride;
    logic [63:0] expected;
    @(negedge clk_i);
    rst_ni = 0;
    repeat(5) @(negedge clk_i);
    for (int i=0; i<MEM_WORDS; i++) mem[i] = 0;
    // Three Sv39 levels, VA 0x4000 -> PA 0x80008000. A and D set.
    mem['h2000/8] = ('h80004 << 10) | 1;
    mem['h4000/8] = ('h80006 << 10) | 1;
    mem['h6000/8+4] = ('h80008 << 10) | 'hc7;
    mem['h8000/8] = 'h1234;
    stride = (1 << (mode+1));
    if (mode != 0) begin
      // Even page numbers keep 32-bit tags in the low half of a word.
      for (int level=0; level<3; level++)
        mem[('ha000 + (2+2*level)*stride)/8] =
          ((mutable_pt && level==1) ? 0 : 'h800000) | ((2-level)<<20) | 'h30000;
      mem[('ha000 + 8*stride)/8] = (enclave ? 'h10001 : 0) | (imm ? 'h800000 : 0);
    end
    mem[544] = distinct_asid ? 64'h8000000000080002 : 64'h8000100000080002; // Sv39 ASID 0 or 1
    mem[545] = 64'h80000200; // mtvec
    mem[546] = 64'h8000a000; // tag storage
    mem[547] = 64'h80000; // first DRAM PPN
    for (int k=512;k<520;k++) mem[k]='1;
    pc=0;
    emit('h1517); // auipc x10,1
    csr('h067,mode,0);
    emit('h06602173); emit('h00253423); // read size
    csr('h075,ctrl,16);
    emit('h11053083); emit('h06809073); emit('h06802173); emit('h00253c23);
    emit('h11853083); emit('h07609073); emit('h07602173); emit('h02253023);
    emit('hfff00093); emit('h3b009073); // PMP all memory
    emit('h01f00093); emit('h3a009073);
    emit('h10853083); emit('h30509073);
    emit('h10053083); emit('h18009073); emit('h12000073); // satp, sfence.vma
    emit('h000042b7); // x5 = VA
    emit('h05a00393); // x7 = marker
    emit('h00021337); emit('h80030313); // x6 = MPRV | MPP=S
    emit('h30031073);
    emit(store_op ? 32'h0072b023 : 32'h0002b383); // sd or ld x7,0(x5)
    emit('h30001073); // restore physical accesses
    emit('h00000413); // x8 = no trap
    emit((('h208-pc*4)<<20) | 'h6f); // jump to 0x208
    pc='h200/4;
    emit('h30001073);
    emit('h34202473); // x8 = mcause
    emit('h02853423); // result +40
    emit('h02753823); // x7 +48
    emit('h0ff0000f);
    emit('h05500493); emit('h02953c23); // sentinel +56
    emit('h0000006f);
    rst_ni=1;
    repeat (10000) begin
      @(negedge clk_i);
      if (mem[519]=='h55) break;
    end
    repeat(20) @(negedge clk_i);
    cases++;
    expected = (store_op || deny) ? 'h5a : 'h1234;
    $display("mode=%0d ctrl=%h store=%b enclave=%b imm=%b mutable=%b deny=%b cause=%h x7=%h writes=%0d walks=%0d tags=%0d",
             mode,ctrl,store_op,enclave,imm,mutable_pt,deny,mem[517],mem[518],writes,walks,tags);
    if (mem[519] !== 64'h55) timeouts++;
    if (distinct_asid) begin
      $display("ASID0 mode=%0d store=%b enclave=%b completed=%b faults=%0d reads=%0d writes=%0d",
               mode,store_op,enclave,mem[519]=='h55,faults,target_reads,writes);
    end
    if ((deny && target_reads != 0) || mem[519] !== 64'h55 || mem[512] !== mode || mem[513] !== (mode ? 16<<mode : 0) ||
        mem[514] !== ctrl || mem[515] !== mem[546] || mem[516] !== mem[547] ||
        faults != deny || mem[517] !== (deny ? (mutable_pt ? 28 : 26) : 0) || mem[518] !== expected ||
        writes != (store_op && !deny) || mem['h8000/8] !== ((store_op && !deny) ? 'h5a : 'h1234) ||
        walks < 3 || (mode != 0) != (tags > 0)) begin
      $display("FAIL mode/size/control/base/dram/end=%h %h %h %h %h %h",mem[512],mem[513],mem[514],mem[515],mem[516],mem[519]);
      errors++;
    end
  endtask

  initial begin
    cases=0; errors=0; timeouts=0; distinct_asid=0;
    for (int m=0;m<4;m++) begin
      for (int op=0;op<2;op++) begin
        run_case(m,0,op,0,0,0,0);
        run_case(m,0,op,1,0,0,m!=0);
        run_case(m,0,op,0,1,0,m!=0 && op);
      end
    end
    for (int c=1;c<16;c++) run_case(3,c,0,0,0,0,0);
    for (int m=1;m<=3;m++) begin
      for (int op=0;op<2;op++) begin
        run_case(m,0,op,1,0,1,1); // mutable intermediate page table
        run_case(m,1,op,1,0,0,0); // explicit comparison-off control
      end
    end
    $display("ASID1 cases=%0d errors=%0d", cases, errors);
    distinct_asid = 1;
    for (int m=1;m<=3;m++)
      for (int op=0;op<2;op++) run_case(m,0,op,1,0,0,1);
    for (int m=1;m<=3;m++)
      for (int op=0;op<2;op++) run_case(m,0,op,0,0,0,0);
    $display("cases=%0d errors=%0d timeouts=%0d",cases,errors,timeouts);
    if (errors) $fatal(1,"SPEAR-V checks failed");
    $finish;
  end
endmodule
