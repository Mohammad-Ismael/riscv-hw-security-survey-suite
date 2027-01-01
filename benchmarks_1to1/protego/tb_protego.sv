`timescale 1ns/1ps
`include "axi/typedef.svh"
`include "register_interface/typedef.svh"

module tb_protego;
  localparam int unsigned DATA_WIDTH     = 64;
  localparam int unsigned ADDR_WIDTH     = 64;
  localparam int unsigned STRB_WIDTH     = DATA_WIDTH / 8;
  localparam int unsigned ID_WIDTH       = 4;
  localparam int unsigned USER_WIDTH     = 1;
  localparam int unsigned REG_ADDR_WIDTH = 8;

  typedef logic [REG_ADDR_WIDTH-1:0] reg_addr_t;
  typedef logic [DATA_WIDTH-1:0]     reg_data_t;
  typedef logic [STRB_WIDTH-1:0]     reg_strb_t;
  `REG_BUS_TYPEDEF_ALL(iopmp_reg, reg_addr_t, reg_data_t, reg_strb_t)

  `AXI_TYPEDEF_AW_CHAN_T(iopmp_axi_aw_chan_t, logic[ADDR_WIDTH-1:0], logic[ID_WIDTH-1:0], logic[USER_WIDTH-1:0])
  `AXI_TYPEDEF_W_CHAN_T(iopmp_axi_w_chan_t, logic[DATA_WIDTH-1:0], logic[STRB_WIDTH-1:0], logic[USER_WIDTH-1:0])
  `AXI_TYPEDEF_B_CHAN_T(iopmp_axi_b_chan_t, logic[ID_WIDTH-1:0], logic[USER_WIDTH-1:0])
  `AXI_TYPEDEF_AR_CHAN_T(iopmp_axi_ar_chan_t, logic[ADDR_WIDTH-1:0], logic[ID_WIDTH-1:0], logic[USER_WIDTH-1:0])
  `AXI_TYPEDEF_R_CHAN_T(iopmp_axi_r_chan_t, logic[DATA_WIDTH-1:0], logic[ID_WIDTH-1:0], logic[USER_WIDTH-1:0])
  `AXI_TYPEDEF_REQ_T(iopmp_axi_req_t, iopmp_axi_aw_chan_t, iopmp_axi_w_chan_t, iopmp_axi_ar_chan_t)
  `AXI_TYPEDEF_RESP_T(iopmp_axi_rsp_t, iopmp_axi_b_chan_t, iopmp_axi_r_chan_t)

  logic clk   = 1'b0;
  logic rst_n = 1'b0;
  always #5 clk = ~clk;

  iopmp_axi_req_t slv_req = '0;
  iopmp_axi_rsp_t slv_rsp;
  iopmp_axi_req_t mst_req;
  iopmp_axi_rsp_t mst_rsp;
  iopmp_reg_req_t cfg_req = '0;
  iopmp_reg_rsp_t cfg_rsp;

  axi_io_pmp #(
    .DATA_WIDTH(DATA_WIDTH),
    .ADDR_WIDTH(ADDR_WIDTH),
    .ID_WIDTH(ID_WIDTH),
    .USER_WIDTH(USER_WIDTH),
    .axi_aw_chan_t(iopmp_axi_aw_chan_t),
    .axi_w_chan_t(iopmp_axi_w_chan_t),
    .axi_b_chan_t(iopmp_axi_b_chan_t),
    .axi_ar_chan_t(iopmp_axi_ar_chan_t),
    .axi_r_chan_t(iopmp_axi_r_chan_t),
    .axi_req_t(iopmp_axi_req_t),
    .axi_rsp_t(iopmp_axi_rsp_t),
    .reg_req_t(iopmp_reg_req_t),
    .reg_rsp_t(iopmp_reg_rsp_t),
    .PLEN(56),
    .PMP_LEN(54),
    .NR_ENTRIES(16),
    .MAX_ENTRIES(16),
    .PMPGranularity(10),
    .MaxTxns(4)
  ) u_protego (
    .clk_i(clk),
    .rst_ni(rst_n),
    .slv_req_i(slv_req),
    .slv_rsp_o(slv_rsp),
    .mst_req_o(mst_req),
    .mst_rsp_i(mst_rsp),
    .cfg_req_i(cfg_req),
    .cfg_rsp_o(cfg_rsp),
    .devmode_i(1'b0)
  );

  // Downstream AXI4 RAM responder (supports single & multi-beat bursts + 0x80FFE000/0x80FFD000)
  logic [63:0] ram_low [0:511];
  logic [63:0] dma_src_word;
  logic [63:0] dma_dst_word;

  function automatic logic [63:0] ram_read_word(input logic [63:0] addr);
    if (addr == 64'h00000000_80FFE000) return dma_src_word;
    if (addr == 64'h00000000_80FFD000) return dma_dst_word;
    return ram_low[addr[11:3]];
  endfunction

  task automatic ram_write_word(input logic [63:0] addr, input logic [63:0] data, input logic [7:0] strb);
    logic [63:0] cur;
    cur = ram_read_word(addr);
    for (int b = 0; b < 8; b++) begin
      if (strb[b]) cur[b*8 +: 8] = data[b*8 +: 8];
    end
    if (addr == 64'h00000000_80FFE000) dma_src_word = cur;
    else if (addr == 64'h00000000_80FFD000) dma_dst_word = cur;
    else ram_low[addr[11:3]] = cur;
  endtask

  logic        aw_active;
  logic [63:0] aw_addr_q;
  logic [3:0]  aw_id_q;
  logic        ar_active;
  logic [63:0] ar_addr_q;
  logic [7:0]  ar_len_q;
  logic [3:0]  ar_id_q;

  always_ff @(posedge clk) begin
    if (!rst_n) begin
      mst_rsp.aw_ready <= 1'b1;
      mst_rsp.w_ready  <= 1'b0;
      mst_rsp.b_valid  <= 1'b0;
      mst_rsp.ar_ready <= 1'b1;
      mst_rsp.r_valid  <= 1'b0;
      aw_active        <= 1'b0;
      ar_active        <= 1'b0;
      dma_src_word     <= 64'h00000000_0000002A;
      dma_dst_word     <= 64'h0;
      for (int i = 0; i < 512; i++) ram_low[i] <= 64'h0;
    end else begin
      if (mst_rsp.b_valid && mst_req.b_ready) mst_rsp.b_valid <= 1'b0;

      if (mst_req.aw_valid && mst_rsp.aw_ready) begin
        aw_active        <= 1'b1;
        aw_addr_q        <= mst_req.aw.addr;
        aw_id_q          <= mst_req.aw.id;
        mst_rsp.aw_ready <= 1'b0;
        mst_rsp.w_ready  <= 1'b1;
      end

      if (aw_active && mst_req.w_valid && mst_rsp.w_ready) begin
        ram_write_word(aw_addr_q, mst_req.w.data, mst_req.w.strb);
        aw_addr_q <= aw_addr_q + 64'd8;
        if (mst_req.w.last) begin
          aw_active        <= 1'b0;
          mst_rsp.w_ready  <= 1'b0;
          mst_rsp.aw_ready <= 1'b1;
          mst_rsp.b_valid  <= 1'b1;
          mst_rsp.b.id     <= aw_id_q;
          mst_rsp.b.resp   <= 2'b00;
        end
      end

      if (mst_rsp.r_valid && mst_req.r_ready) begin
        if (ar_len_q == 8'd0) begin
          mst_rsp.r_valid  <= 1'b0;
          ar_active        <= 1'b0;
          mst_rsp.ar_ready <= 1'b1;
        end else begin
          ar_len_q         <= ar_len_q - 8'd1;
          ar_addr_q        <= ar_addr_q + 64'd8;
          mst_rsp.r.data   <= ram_read_word(ar_addr_q + 64'd8);
          mst_rsp.r.last   <= (ar_len_q == 8'd1);
        end
      end else if (mst_req.ar_valid && mst_rsp.ar_ready) begin
        ar_active        <= 1'b1;
        ar_addr_q        <= mst_req.ar.addr;
        ar_len_q         <= mst_req.ar.len;
        ar_id_q          <= mst_req.ar.id;
        mst_rsp.ar_ready <= 1'b0;
        mst_rsp.r_valid  <= 1'b1;
        mst_rsp.r.id     <= mst_req.ar.id;
        mst_rsp.r.data   <= ram_read_word(mst_req.ar.addr);
        mst_rsp.r.resp   <= 2'b00;
        mst_rsp.r.last   <= (mst_req.ar.len == 8'd0);
      end
    end
  end

  int errors = 0;
  // Serialized probes keep the monitor active until after the response.
  bit deny_window;
  int down_aw = 0, down_ar = 0, down_w = 0;
  logic [63:0] read_beats [0:255];
  logic [1:0] read_status [0:255];
  always @(posedge clk) if (rst_n) begin
    if (deny_window && {mst_req.aw_valid,mst_req.w_valid,mst_req.ar_valid} !== 3'b000)
      $fatal(1,"Downstream traffic during denial");
    if (mst_req.aw_valid && mst_rsp.aw_ready) down_aw++;
    if (mst_req.ar_valid && mst_rsp.ar_ready) down_ar++;
    if (mst_req.w_valid && mst_rsp.w_ready) down_w++;
  end

  function automatic logic [7:0] lanes(input logic [63:0] addr, input logic [2:0] size);
    return 8'(((1 << (1 << size))-1) << addr[2:0]);
  endfunction

  task automatic reg_write(input logic [7:0] addr, input logic [63:0] data);
    @(negedge clk);
    cfg_req.valid = 1'b1; cfg_req.write = 1'b1; cfg_req.addr = addr;
    cfg_req.wdata = data; cfg_req.wstrb = 8'hFF;
    @(posedge clk);
    while (!cfg_rsp.ready) @(posedge clk);
    @(negedge clk);
    cfg_req.valid = 1'b0; cfg_req.write = 1'b0;
  endtask

  task automatic reg_read(input logic [7:0] addr, output logic [63:0] data);
    @(negedge clk);
    cfg_req.valid = 1'b1; cfg_req.write = 1'b0; cfg_req.addr = addr;
    cfg_req.wdata = 64'h0; cfg_req.wstrb = 8'h00;
    @(posedge clk);
    while (!cfg_rsp.ready) @(posedge clk);
    data = cfg_rsp.rdata;
    @(negedge clk);
    cfg_req.valid = 1'b0;
  endtask

  task automatic set_pmp_slot_napot(input int slot, input logic [63:0] base, input logic [63:0] length, input logic [2:0] rwx);
    logic [63:0] addr_val, cfg_addr, cfg_cur;
    int byte_idx;
    addr_val = (base + ((length >> 1) - 64'd1)) >> 2;
    reg_write(8'h00 + 8'(slot * 8), addr_val);
    cfg_addr = (slot < 8) ? 8'h80 : 8'h88;
    byte_idx = slot % 8;
    reg_read(cfg_addr, cfg_cur);
    cfg_cur[byte_idx*8 +: 8] = {1'b0, 2'b00, 2'b11, rwx};
    reg_write(cfg_addr, cfg_cur);
  endtask

  task automatic clear_all_pmp();
    reg_write(8'h80, 64'h0);
    reg_write(8'h88, 64'h0);
    for (int s = 0; s < 16; s++) reg_write(8'h00 + 8'(s * 8), 64'h0);
  endtask

  task automatic axi_write(
    input  logic [63:0] addr,
    input  logic [7:0]  len,
    input  logic [2:0]  size,
    input  logic [63:0] data,
    output logic [1:0]  bresp,
    output logic        feedthrough_aw
  );
    @(negedge clk);
    slv_req.aw_valid = 1'b1;
    slv_req.aw.id    = 4'h2;
    slv_req.aw.addr  = addr;
    slv_req.aw.len   = len;
    slv_req.aw.size  = size;
    slv_req.aw.burst = 2'b01;
    #1;
    feedthrough_aw = mst_req.aw_valid;
    do @(posedge clk); while (!slv_rsp.aw_ready);
    @(negedge clk);
    slv_req.aw_valid = 1'b0;

    for (int i = 0; i <= len; i++) begin
      slv_req.w_valid = 1'b1;
      slv_req.w.data  = data + 64'(i);
      slv_req.w.strb  = lanes(addr, size); // multi-beat transfers are full width
      slv_req.w.last  = (i == len);
      do @(posedge clk); while (!slv_rsp.w_ready);
      @(negedge clk);
    end
    slv_req.w_valid = 1'b0;

    while (!slv_rsp.b_valid) @(posedge clk);
    bresp = slv_rsp.b.resp;
    if (slv_rsp.b.id !== 4'h2 || bresp !== (deny_window ? 2'b10 : 2'b00))
      $fatal(1,"Bad write response at %h: %b",addr,bresp);
    @(posedge clk);
  endtask

  task automatic axi_read(
    input  logic [63:0] addr,
    input  logic [7:0]  len,
    input  logic [2:0]  size,
    output logic [1:0]  rresp,
    output logic [63:0] rdata0,
    output logic        feedthrough_ar
  );
    @(negedge clk);
    slv_req.ar_valid = 1'b1;
    slv_req.ar.id    = 4'h3;
    slv_req.ar.addr  = addr;
    slv_req.ar.len   = len;
    slv_req.ar.size  = size;
    slv_req.ar.burst = 2'b01;
    #1;
    feedthrough_ar = mst_req.ar_valid;
    do @(posedge clk); while (!slv_rsp.ar_ready);
    @(negedge clk);
    slv_req.ar_valid = 1'b0;

    rresp  = 2'b00;
    rdata0 = 64'h0;
    for (int i = 0; i <= len; i++) begin
      do @(posedge clk); while (!slv_rsp.r_valid);
      read_beats[i] = slv_rsp.r.data;
      read_status[i] = slv_rsp.r.resp;
      if (slv_rsp.r.id !== 4'h3 || slv_rsp.r.last !== (i == len) ||
          read_status[i] !== (deny_window ? 2'b10 : 2'b00))
        $fatal(1,"Bad read response at %h beat %0d",addr,i);
      if (i == 0) rdata0 = slv_rsp.r.data;
      if (slv_rsp.r.resp != 2'b00) rresp = slv_rsp.r.resp;
    end
  endtask

  initial begin
    #200000;
    $fatal(1,"Watchdog timeout");
  end

  initial begin
    logic [63:0] rval, rdata0;
    logic [1:0]  bresp, rresp;
    logic        ft_aw, ft_ar;
    int          g, zeros, prio_ok, wr_ok;

    rst_n = 1'b0;
    slv_req.b_ready = 1'b1;
    slv_req.r_ready = 1'b1;
    repeat (4) @(posedge clk);
    @(negedge clk);
    rst_n = 1'b1;
    repeat (2) @(posedge clk);

    // -------------------------------------------------------------------------
    // Test 1: run_test_granularity (Author repo test_axi_io_pmp.py)
    // -------------------------------------------------------------------------
    $display("[TEST] 1. run_test_granularity: probe OFF-mode PMP_ADDR_0 LSB zeros");
    clear_all_pmp();
    reg_write(8'h80, 64'h0);
    reg_write(8'h00, 64'hFFFF_FFFF_FFFF_FFFF);
    reg_read(8'h00, rval);
    zeros = 0;
    while ((zeros < 54) && (rval[zeros] == 1'b0)) zeros++;
    g = zeros + 2;
    $display("[OBSERVED] PMP_ADDR_0=0x%016x -> trailing_zeros=%0d -> granularity=2^%0d (%0d B)", rval, zeros, g, (1 << g));
    if (g != 12) errors++;

    // -------------------------------------------------------------------------
    // Test 2: run_test_bounds (Author repo test_axi_io_pmp.py)
    // -------------------------------------------------------------------------
    $display("[TEST] 2. run_test_bounds: 4 KiB NAPOT [0x0000, 0x1000) boundary & crossing checks");
    clear_all_pmp();
    set_pmp_slot_napot(0, 64'h0000, 64'h1000, 3'b011); // RW
    // 2a: base addr
    axi_write(64'h0000, 8'd0, 3'b011, 64'hCAFE_BABE_0000_0001, bresp, ft_aw);
    axi_read (64'h0000, 8'd0, 3'b011, rresp, rdata0, ft_ar);
    $display("[OBSERVED] 2a base(0x0000): bresp=%b rresp=%b data=0x%016x ft_aw=%b", bresp, rresp, rdata0, ft_aw);
    if (bresp != 2'b00 || rresp != 2'b00 || rdata0 != 64'hCAFE_BABE_0000_0001 || !ft_aw) errors++;
    // 2b: highest valid 8B addr (0x0FF8)
    axi_write(64'h0FF8, 8'd0, 3'b011, 64'hDEAD_BEEF_0000_0FF8, bresp, ft_aw);
    axi_read (64'h0FF8, 8'd0, 3'b011, rresp, rdata0, ft_ar);
    $display("[OBSERVED] 2b high_valid(0x0FF8): bresp=%b rresp=%b data=0x%016x", bresp, rresp, rdata0);
    if (bresp != 2'b00 || rresp != 2'b00 || rdata0 != 64'hDEAD_BEEF_0000_0FF8) errors++;
    // 2c: lowest invalid addr (0x1000)
    deny_window = 1;
    axi_write(64'h1000, 8'd0, 3'b011, 64'hBAD0_BAD0_0000_1000, bresp, ft_aw);
    axi_read (64'h1000, 8'd0, 3'b011, rresp, rdata0, ft_ar);
    $display("[OBSERVED] 2c low_invalid(0x1000): bresp=%b rresp=%b ft_aw=%b ft_ar=%b", bresp, rresp, ft_aw, ft_ar);
    if (bresp != 2'b10 || rresp != 2'b10 || ft_aw || ft_ar) errors++;
    // 2d: boundary-crossing 2-beat burst (0x0FF8..0x1007)
    axi_write(64'h0FF8, 8'd1, 3'b011, 64'h1111_2222_3333_4444, bresp, ft_aw);
    axi_read (64'h0FF8, 8'd1, 3'b011, rresp, rdata0, ft_ar);
    $display("[OBSERVED] 2d crossing_burst(0x0FF8+16B): bresp=%b rresp=%b ft_aw=%b ft_ar=%b", bresp, rresp, ft_aw, ft_ar);
    if (bresp != 2'b10 || rresp != 2'b10 || ft_aw || ft_ar) errors++;

    // -------------------------------------------------------------------------
    // Test 3: run_test_prio (Author repo test_axi_io_pmp.py)
    // -------------------------------------------------------------------------
    $display("[TEST] 3. run_test_prio: 16-slot overlapping priority (slot 15 -> slot 0)");
    clear_all_pmp();
    deny_window = 0;
    prio_ok = 0;
    for (int s = 15; s >= 0; s--) begin
      logic expect_block;
      expect_block = ((15 - s) % 2 == 1);
      set_pmp_slot_napot(s, 64'h0000, 64'h1000, expect_block ? 3'b000 : 3'b011);
      deny_window = expect_block;
      axi_read(64'h0000, 8'd0, 3'b011, rresp, rdata0, ft_ar);
      if ((expect_block && rresp == 2'b10 && !ft_ar) || (!expect_block && rresp == 2'b00 && ft_ar)) begin
        prio_ok++;
      end else begin
        errors++;
      end
    end
    $display("[OBSERVED] 16-slot priority checks passed: %0d/16", prio_ok);

    // -------------------------------------------------------------------------
    deny_window = 0;
    // T4: exercise every naturally aligned byte lane, restoring a known
    // background before each pair. Compare all bytes, including untouched ones.
    wr_ok = 0;
    clear_all_pmp();
    for (int sz = 0; sz <= 3; sz++) begin
      for (int lane = 0; lane < 8; lane += (1 << sz)) begin
        logic [63:0] expected, pattern, addr;
        expected = 64'h0123_4567_89ab_cdef;
        pattern = ~expected;
        addr = 64'h100 + lane;
        set_pmp_slot_napot(0,0,4096,3'b011);
        axi_write('h100,0,3,expected,bresp,ft_aw);
        axi_write(addr,0,3'(sz),pattern,bresp,ft_aw);
        for (int j=lane; j<lane+(1<<sz); j++) expected[8*j+:8] = pattern[8*j+:8];
        axi_read(addr,0,3'(sz),rresp,rdata0,ft_ar);
        for (int j=lane; j<lane+(1<<sz); j++)
          if (rdata0[8*j+:8] !== expected[8*j+:8]) $fatal(1,"Narrow read lane %0d",j);
        axi_read('h100,0,3,rresp,rdata0,ft_ar);
        if (rdata0 !== expected) $fatal(1,"Strobe corruption at %h",addr);
        set_pmp_slot_napot(0,0,4096,3'b000);
        deny_window = 1;
        axi_write(addr,0,3'(sz),~pattern,bresp,ft_aw);
        axi_read(addr,0,3'(sz),rresp,rdata0,ft_ar);
        repeat (3) @(posedge clk);
        deny_window = 0;
        if (ram_read_word(addr) !== expected) $fatal(1,"Denied write changed RAM");
        wr_ok++;
      end
    end
    $display("[OBSERVED] lane allow/deny pairs=%0d/15",wr_ok);
    if (wr_ok != 15) errors++;
    for (int beats=2; beats<=16; beats*=2) begin
      logic [63:0] base, seed;
      int aw0, ar0, w0;
      base = 4096 - 8*beats; // last beat ends exactly at the 4 KiB boundary
      seed = 64'h8123_4567_abcd_1000 + beats;
      set_pmp_slot_napot(0,0,4096,3'b011);
      aw0 = down_aw; ar0 = down_ar; w0 = down_w;
      axi_write(base,8'(beats-1),3,seed,bresp,ft_aw);
      axi_read(base,8'(beats-1),3,rresp,rdata0,ft_ar);
      if (down_aw-aw0 != 1 || down_ar-ar0 != 1 || down_w-w0 != beats)
        $fatal(1,"Unexpected downstream handshake counts");
      for (int i=0; i<beats; i++)
        if (read_beats[i] !== seed+i) $fatal(1,"Burst data beat %0d",i);
      set_pmp_slot_napot(0,0,4096,3'b000);
      deny_window = 1;
      axi_write(base,8'(beats-1),3,~seed,bresp,ft_aw);
      axi_read(base,8'(beats-1),3,rresp,rdata0,ft_ar);
      repeat (3) @(posedge clk);
      deny_window = 0;
      for (int i=0; i<beats; i++)
        if (ram_read_word(base+8*i) !== seed+i) $fatal(1,"Denied burst changed beat %0d",i);
      $display("[OBSERVED] %0d-beat INCR allow/deny pair passed",beats);
    end

    // Test 5 & 6: Paper Listing 1 DMA Attack (AXI stimulus only)
    // -------------------------------------------------------------------------
    $display("[TEST] 5. Listing 1 DMA Allow: match-all RWX=111 src(0x80FFE000)->dst(0x80FFD000)");
    clear_all_pmp();
    reg_write(8'h00, 64'h003F_FFFF_FFFF_FFFF);
    reg_write(8'h80, 64'h0000_0000_0000_001F);
    axi_read (64'h80FFE000, 8'd0, 3'b011, rresp, rdata0, ft_ar);
    axi_write(64'h80FFD000, 8'd0, 3'b011, rdata0, bresp, ft_aw);
    $display("[OBSERVED] Listing1 Allow: rresp=%b bresp=%b dst[0]=0x%016x ft_ar=%b ft_aw=%b", rresp, bresp, dma_dst_word, ft_ar, ft_aw);
    if (rresp != 2'b00 || bresp != 2'b00 || dma_dst_word != 64'h2A || !ft_ar || !ft_aw) errors++;

    $display("[TEST] 6. Listing 1 DMA Block: deny 4 KiB src(0x80FFE000) RWX=000");
    // Reset dst via permissive write, then deny src
    axi_write(64'h80FFD000, 8'd0, 3'b011, 64'h0, bresp, ft_aw);
    // A lower-priority permit rule makes an incorrectly targeted deny observable.
    set_pmp_slot_napot(1,64'h80FFC000,64'h4000,3'b011);
    set_pmp_slot_napot(0,64'h80FFE000,4096,3'b000);
    axi_read(64'h80FFD000,0,3,rresp,rdata0,ft_ar);
    if (!ft_ar || rdata0 !== 0) $fatal(1,"Neighboring page was not accessible");
    deny_window = 1;
    axi_read (64'h80FFE000, 8'd0, 3'b011, rresp, rdata0, ft_ar);
    $display("[OBSERVED] Listing1 Block: rresp=%b mst_req.ar_valid=%b dst[0]=0x%016x", rresp, ft_ar, dma_dst_word);
    if (rresp != 2'b10 || ft_ar || dma_dst_word != 64'h0) errors++;

    axi_write(64'h80FFE000,0,3,64'hbad,bresp,ft_aw);
    repeat (4) @(posedge clk);
    if (dma_src_word !== 64'h2a || dma_dst_word !== 0) $fatal(1,"DMA memory changed");
    $display("[OBSERVED] Neighbor allowed, source read/write denied, source and destination preserved");
    if (errors != 0) $fatal(1,"[VERDICT] FAIL: %0d errors",errors);
    $display("[VERDICT] PASS: 6 directed Protego groups");
    $finish;
  end
endmodule
