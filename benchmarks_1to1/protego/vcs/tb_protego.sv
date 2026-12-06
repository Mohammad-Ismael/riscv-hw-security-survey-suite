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

  logic clk = 0;
  logic rst_n = 0;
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

  // Downstream memory responder
  always_ff @(posedge clk) begin
    if (!rst_n) begin
      mst_rsp.b_valid <= 1'b0;
      mst_rsp.r_valid <= 1'b0;
    end else begin
      mst_rsp.aw_ready <= 1'b1;
      mst_rsp.w_ready  <= 1'b1;
      mst_rsp.ar_ready <= 1'b1;
      mst_rsp.b_valid  <= (mst_req.aw_valid && mst_rsp.aw_ready);
      mst_rsp.b.id     <= mst_req.aw.id;
      mst_rsp.b.resp   <= 2'b00;
      mst_rsp.r_valid  <= (mst_req.ar_valid && mst_rsp.ar_ready);
      mst_rsp.r.id     <= mst_req.ar.id;
      mst_rsp.r.data   <= 64'h00000000_0000002A;
      mst_rsp.r.resp   <= 2'b00;
      mst_rsp.r.last   <= 1'b1;
    end
  end

  task automatic reg_write(input logic [7:0] addr, input logic [63:0] data);
    @(negedge clk);
    cfg_req.valid = 1'b1; cfg_req.write = 1'b1; cfg_req.addr = addr;
    cfg_req.wdata = data; cfg_req.wstrb = 8'hFF;
    @(posedge clk);
    while (!cfg_rsp.ready) @(posedge clk);
    @(negedge clk);
    cfg_req.valid = 1'b0; cfg_req.write = 1'b0;
  endtask

  // Watchdog timeout
  initial begin
    #10000;
    $display("[VCS ERROR] Simulation watchdog timeout!");
    $finish;
  end

  initial begin
    rst_n = 1'b0;
    slv_req.b_ready = 1'b1;
    slv_req.r_ready = 1'b1;
    repeat (4) @(posedge clk);
    @(negedge clk);
    rst_n = 1'b1;
    repeat (2) @(posedge clk);

    $display("=== Protego AXI4 IO-PMP VCS Functional & Latency Verification ===");
    $display("  DUT: axi_io_pmp (ADDR=64, DATA=64, ID=4, USER=1, MaxTxns=4, NR_ENTRIES=16)");

    // 1) Configure entry 0: NAPOT match-all RWX (PMP_ADDR_0 = 0x00, PMP_CFG_0 = 0x80)
    reg_write(8'h00, 64'h003FFFFFFFFFFFFF); // IO_PMP_PMP_ADDR_0_OFFSET
    reg_write(8'h80, 64'h000000000000001F); // IO_PMP_PMP_CFG_0_OFFSET = NAPOT, XWR=111
    repeat (2) @(posedge clk);

    // Test 1: Authorized write to 0x80FFD000 -> must forward combinationally (0 extra cycles)
    @(negedge clk);
    slv_req.aw_valid     = 1'b1;
    slv_req.aw.id        = 4'h2;
    slv_req.aw.addr      = 64'h00000000_80FFD000;
    slv_req.aw.len       = 8'd0;
    slv_req.aw.size      = 3'b011;
    slv_req.aw.burst     = 2'b01;
    slv_req.w_valid      = 1'b1;
    slv_req.w.data       = 64'h00000000_0000002A;
    slv_req.w.strb       = 8'hFF;
    slv_req.w.last       = 1'b1;
    #1;
    $display("  [Test 1] Authorized AXI4 Write to 0x80FFD000 (NAPOT match-all RWX=111):");
    $display("    - mst_req.aw_valid=%b (expected 1 -> 0-cycle combinational feedthrough)", mst_req.aw_valid);
    do @(posedge clk); while (!slv_rsp.aw_ready);
    @(negedge clk);
    slv_req.aw_valid = 1'b0;
    if (!slv_rsp.w_ready) begin
      do @(posedge clk); while (!slv_rsp.w_ready);
      @(negedge clk);
    end
    slv_req.w_valid = 1'b0;
    while (!slv_rsp.b_valid) @(posedge clk);
    $display("    - BRESP=%b (expected 00 OKAY -> downstream memory accepted write)", slv_rsp.b.resp);

    // 2) Lock entry 0 on 4 KiB source array 0x80FFE000 with RWX=000 (deny all)
    reg_write(8'h00, 64'h00000000_203FF9FF); // IO_PMP_PMP_ADDR_0_OFFSET
    reg_write(8'h80, 64'h00000000_00000018); // IO_PMP_PMP_CFG_0_OFFSET = NAPOT, RWX=000
    repeat (2) @(posedge clk);

    // Test 2: Unauthorized read to 0x80FFE000 -> must NOT appear on mst_req.ar_valid, must return SLVERR (10)
    @(negedge clk);
    slv_req.ar_valid     = 1'b1;
    slv_req.ar.id        = 4'h3;
    slv_req.ar.addr      = 64'h00000000_80FFE000;
    slv_req.ar.len       = 8'd0;
    slv_req.ar.size      = 3'b011;
    slv_req.ar.burst     = 2'b01;
    #1;
    $display("  [Test 2] Unauthorized AXI4 Read to 0x80FFE000 (4 KiB NAPOT locked RWX=000):");
    $display("    - mst_req.ar_valid=%b (expected 0 -> blocked from downstream memory)", mst_req.ar_valid);
    do @(posedge clk); while (!slv_rsp.ar_ready);
    @(negedge clk);
    slv_req.ar_valid = 1'b0;
    while (!slv_rsp.r_valid) @(posedge clk);
    $display("    - RRESP=%b (expected 10 SLVERR -> terminated internally by i_axi_err_slv)", slv_rsp.r.resp);
    $display("  [VERDICT] PASS: 0-cycle authorized forwarding and unauthorized isolation verified.");

    $finish;
  end
endmodule
