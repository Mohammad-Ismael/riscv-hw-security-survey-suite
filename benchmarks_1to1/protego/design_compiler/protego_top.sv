`include "axi/typedef.svh"
`include "register_interface/typedef.svh"

module protego_top #(
    parameter int unsigned DATA_WIDTH     = 64,
    parameter int unsigned ADDR_WIDTH     = 64,
    parameter int unsigned STRB_WIDTH     = (DATA_WIDTH / 8),
    parameter int unsigned ID_WIDTH       = 4,
    parameter int unsigned USER_WIDTH     = 1,
    parameter int unsigned REG_ADDR_WIDTH = 8
) (
    input  logic                      clk_i,
    input  logic                      rst_ni,
    input  logic [REG_ADDR_WIDTH-1:0] cfg_addr_i,
    input  logic                      cfg_write_i,
    input  logic [DATA_WIDTH-1:0]     cfg_wdata_i,
    input  logic [STRB_WIDTH-1:0]     cfg_wstrb_i,
    input  logic                      cfg_valid_i,
    output logic [DATA_WIDTH-1:0]     cfg_rdata_o,
    output logic                      cfg_error_o,
    output logic                      cfg_ready_o,
    input  logic [ID_WIDTH-1:0]       slv_aw_id_i,
    input  logic [ADDR_WIDTH-1:0]     slv_aw_addr_i,
    input  logic [7:0]                slv_aw_len_i,
    input  logic [2:0]                slv_aw_size_i,
    input  logic [1:0]                slv_aw_burst_i,
    input  logic                      slv_aw_valid_i,
    output logic                      slv_aw_ready_o,
    input  logic [DATA_WIDTH-1:0]     slv_w_data_i,
    input  logic [STRB_WIDTH-1:0]     slv_w_strb_i,
    input  logic                      slv_w_last_i,
    input  logic                      slv_w_valid_i,
    output logic                      slv_w_ready_o,
    output logic [ID_WIDTH-1:0]       slv_b_id_o,
    output logic [1:0]                slv_b_resp_o,
    output logic                      slv_b_valid_o,
    input  logic                      slv_b_ready_i,
    input  logic [ID_WIDTH-1:0]       slv_ar_id_i,
    input  logic [ADDR_WIDTH-1:0]     slv_ar_addr_i,
    input  logic [7:0]                slv_ar_len_i,
    input  logic [2:0]                slv_ar_size_i,
    input  logic [1:0]                slv_ar_burst_i,
    input  logic                      slv_ar_valid_i,
    output logic                      slv_ar_ready_o,
    output logic [ID_WIDTH-1:0]       slv_r_id_o,
    output logic [DATA_WIDTH-1:0]     slv_r_data_o,
    output logic [1:0]                slv_r_resp_o,
    output logic                      slv_r_last_o,
    output logic                      slv_r_valid_o,
    input  logic                      slv_r_ready_i,
    output logic [ID_WIDTH-1:0]       mst_aw_id_o,
    output logic [ADDR_WIDTH-1:0]     mst_aw_addr_o,
    output logic [7:0]                mst_aw_len_o,
    output logic [2:0]                mst_aw_size_o,
    output logic [1:0]                mst_aw_burst_o,
    output logic                      mst_aw_valid_o,
    input  logic                      mst_aw_ready_i,
    output logic [DATA_WIDTH-1:0]     mst_w_data_o,
    output logic [STRB_WIDTH-1:0]     mst_w_strb_o,
    output logic                      mst_w_last_o,
    output logic                      mst_w_valid_o,
    input  logic                      mst_w_ready_i,
    input  logic [ID_WIDTH-1:0]       mst_b_id_i,
    input  logic [1:0]                mst_b_resp_i,
    input  logic                      mst_b_valid_i,
    output logic                      mst_b_ready_o,
    output logic [ID_WIDTH-1:0]       mst_ar_id_o,
    output logic [ADDR_WIDTH-1:0]     mst_ar_addr_o,
    output logic [7:0]                mst_ar_len_o,
    output logic [2:0]                mst_ar_size_o,
    output logic [1:0]                mst_ar_burst_o,
    output logic                      mst_ar_valid_o,
    input  logic                      mst_ar_ready_i,
    input  logic [ID_WIDTH-1:0]       mst_r_id_i,
    input  logic [DATA_WIDTH-1:0]     mst_r_data_i,
    input  logic [1:0]                mst_r_resp_i,
    input  logic                      mst_r_last_i,
    input  logic                      mst_r_valid_i,
    output logic                      mst_r_ready_o
);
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

  iopmp_axi_req_t slv_req, mst_req;
  iopmp_axi_rsp_t slv_rsp, mst_rsp;
  iopmp_reg_req_t cfg_req;
  iopmp_reg_rsp_t cfg_rsp;

  always_comb begin
    cfg_req = '0;
    cfg_req.addr = cfg_addr_i; cfg_req.write = cfg_write_i;
    cfg_req.wdata = cfg_wdata_i; cfg_req.wstrb = cfg_wstrb_i; cfg_req.valid = cfg_valid_i;
    cfg_rdata_o = cfg_rsp.rdata; cfg_error_o = cfg_rsp.error; cfg_ready_o = cfg_rsp.ready;

    slv_req = '0;
    slv_req.aw.id = slv_aw_id_i; slv_req.aw.addr = slv_aw_addr_i; slv_req.aw.len = slv_aw_len_i;
    slv_req.aw.size = slv_aw_size_i; slv_req.aw.burst = slv_aw_burst_i; slv_req.aw_valid = slv_aw_valid_i;
    slv_aw_ready_o = slv_rsp.aw_ready;
    slv_req.w.data = slv_w_data_i; slv_req.w.strb = slv_w_strb_i; slv_req.w.last = slv_w_last_i; slv_req.w_valid = slv_w_valid_i;
    slv_w_ready_o = slv_rsp.w_ready;
    slv_b_id_o = slv_rsp.b.id; slv_b_resp_o = slv_rsp.b.resp; slv_b_valid_o = slv_rsp.b_valid; slv_req.b_ready = slv_b_ready_i;
    slv_req.ar.id = slv_ar_id_i; slv_req.ar.addr = slv_ar_addr_i; slv_req.ar.len = slv_ar_len_i;
    slv_req.ar.size = slv_ar_size_i; slv_req.ar.burst = slv_ar_burst_i; slv_req.ar_valid = slv_ar_valid_i;
    slv_ar_ready_o = slv_rsp.ar_ready;
    slv_r_id_o = slv_rsp.r.id; slv_r_data_o = slv_rsp.r.data; slv_r_resp_o = slv_rsp.r.resp;
    slv_r_last_o = slv_rsp.r.last; slv_r_valid_o = slv_rsp.r_valid; slv_req.r_ready = slv_r_ready_i;

    mst_aw_id_o = mst_req.aw.id; mst_aw_addr_o = mst_req.aw.addr; mst_aw_len_o = mst_req.aw.len;
    mst_aw_size_o = mst_req.aw.size; mst_aw_burst_o = mst_req.aw.burst; mst_aw_valid_o = mst_req.aw_valid;
    mst_rsp = '0; mst_rsp.aw_ready = mst_aw_ready_i;
    mst_w_data_o = mst_req.w.data; mst_w_strb_o = mst_req.w.strb; mst_w_last_o = mst_req.w.last; mst_w_valid_o = mst_req.w_valid;
    mst_rsp.w_ready = mst_w_ready_i;
    mst_rsp.b.id = mst_b_id_i; mst_rsp.b.resp = mst_b_resp_i; mst_rsp.b_valid = mst_b_valid_i; mst_b_ready_o = mst_req.b_ready;
    mst_ar_id_o = mst_req.ar.id; mst_ar_addr_o = mst_req.ar.addr; mst_ar_len_o = mst_req.ar.len;
    mst_ar_size_o = mst_req.ar.size; mst_ar_burst_o = mst_req.ar.burst; mst_ar_valid_o = mst_req.ar_valid;
    mst_rsp.ar_ready = mst_ar_ready_i;
    mst_rsp.r.id = mst_r_id_i; mst_rsp.r.data = mst_r_data_i; mst_rsp.r.resp = mst_r_resp_i;
    mst_rsp.r.last = mst_r_last_i; mst_rsp.r_valid = mst_r_valid_i; mst_r_ready_o = mst_req.r_ready;
  end

  axi_io_pmp #(
    .DATA_WIDTH(DATA_WIDTH), .ADDR_WIDTH(ADDR_WIDTH), .ID_WIDTH(ID_WIDTH), .USER_WIDTH(USER_WIDTH),
    .axi_aw_chan_t(iopmp_axi_aw_chan_t), .axi_w_chan_t(iopmp_axi_w_chan_t), .axi_b_chan_t(iopmp_axi_b_chan_t),
    .axi_ar_chan_t(iopmp_axi_ar_chan_t), .axi_r_chan_t(iopmp_axi_r_chan_t),
    .axi_req_t(iopmp_axi_req_t), .axi_rsp_t(iopmp_axi_rsp_t),
    .reg_req_t(iopmp_reg_req_t), .reg_rsp_t(iopmp_reg_rsp_t),
    .PLEN(56), .PMP_LEN(54), .NR_ENTRIES(16), .MAX_ENTRIES(16), .PMPGranularity(10), .MaxTxns(4)
  ) i_axi_io_pmp (
    .clk_i(clk_i), .rst_ni(rst_ni),
    .slv_req_i(slv_req), .slv_rsp_o(slv_rsp),
    .mst_req_o(mst_req), .mst_rsp_i(mst_rsp),
    .cfg_req_i(cfg_req), .cfg_rsp_o(cfg_rsp),
    .devmode_i(1'b0)
  );
endmodule
