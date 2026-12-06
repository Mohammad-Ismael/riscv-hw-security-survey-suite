module servas_top (
  input  logic               clk_i,
  input  logic               rst_ni,
  input  logic [63:0]        boot_addr_i,
  input  logic [63:0]        hart_id_i,
  output ariane_axi::req_t   axi_req_o,
  input  ariane_axi::resp_t  axi_resp_i
);
  ariane u_ariane (
    .clk_i       (clk_i),
    .rst_ni      (rst_ni),
    .boot_addr_i (boot_addr_i),
    .hart_id_i   (hart_id_i),
    .irq_i       (2'b00),
    .ipi_i       (1'b0),
    .time_irq_i  (1'b0),
    .debug_req_i (1'b0),
    .axi_req_o   (axi_req_o),
    .axi_resp_i  (axi_resp_i)
  );
endmodule
