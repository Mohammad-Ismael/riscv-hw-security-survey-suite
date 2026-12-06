module ariane_verilator_wrap (
  input  logic        clk_i,
  input  logic        rst_ni,
  input  logic [63:0] boot_addr_i,
  input  logic [63:0] hart_id_i,
  // AXI4 Master flattened for C++ testbench
  output logic        ar_valid_o,
  output logic [63:0] ar_addr_o,
  output logic [7:0]  ar_len_o,
  output logic [3:0]  ar_id_o,
  input  logic        ar_ready_i,
  input  logic        r_valid_i,
  input  logic [63:0] r_data_i,
  input  logic [3:0]  r_id_i,
  input  logic [1:0]  r_resp_i,
  input  logic        r_last_i,
  output logic        r_ready_o,
  output logic        aw_valid_o,
  output logic [63:0] aw_addr_o,
  output logic [3:0]  aw_id_o,
  input  logic        aw_ready_i,
  output logic        w_valid_o,
  output logic [63:0] w_data_o,
  output logic        w_last_o,
  input  logic        w_ready_i,
  input  logic        b_valid_i,
  input  logic [3:0]  b_id_i,
  input  logic [1:0]  b_resp_i,
  output logic        b_ready_o
);
  ariane_axi::req_t  axi_req;
  ariane_axi::resp_t axi_resp;

  ariane u_ariane (
    .clk_i       (clk_i),
    .rst_ni      (rst_ni),
    .boot_addr_i (boot_addr_i),
    .hart_id_i   (hart_id_i),
    .irq_i       (2'b00),
    .ipi_i       (1'b0),
    .time_irq_i  (1'b0),
    .debug_req_i (1'b0),
    .axi_req_o   (axi_req),
    .axi_resp_i  (axi_resp)
  );

  assign ar_valid_o = axi_req.ar_valid;
  assign ar_addr_o  = axi_req.ar.addr;
  assign ar_len_o   = axi_req.ar.len;
  assign ar_id_o    = axi_req.ar.id;
  assign r_ready_o  = axi_req.r_ready;
  assign aw_valid_o = axi_req.aw_valid;
  assign aw_addr_o  = axi_req.aw.addr;
  assign aw_id_o    = axi_req.aw.id;
  assign w_valid_o  = axi_req.w_valid;
  assign w_data_o   = axi_req.w.data;
  assign w_last_o   = axi_req.w.last;
  assign b_ready_o  = axi_req.b_ready;

  always_comb begin
    axi_resp          = '0;
    axi_resp.ar_ready = ar_ready_i;
    axi_resp.r_valid  = r_valid_i;
    axi_resp.r.data   = r_data_i;
    axi_resp.r.id     = r_id_i;
    axi_resp.r.resp   = r_resp_i;
    axi_resp.r.last   = r_last_i;
    axi_resp.aw_ready = aw_ready_i;
    axi_resp.w_ready  = w_ready_i;
    axi_resp.b_valid  = b_valid_i;
    axi_resp.b.id     = b_id_i;
    axi_resp.b.resp   = b_resp_i;
  end
endmodule
