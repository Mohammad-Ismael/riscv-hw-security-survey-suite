// Blackbox stub for Ariane L1 cache SRAMs (matching FPGA BRAM exclusion in SPEAR-V)
(* blackbox *)
module sram #(
  parameter int DATA_WIDTH  = 64,
  parameter int NUM_WORDS   = 1024,
  parameter int OUT_REGS    = 0,
  parameter int DROMAJO_RAM = 0
) (
  input  logic                          clk_i,
  input  logic                          rst_ni,
  input  logic                          req_i,
  input  logic                          we_i,
  input  logic [$clog2(NUM_WORDS)-1:0]  addr_i,
  input  logic [DATA_WIDTH-1:0]         wdata_i,
  input  logic [(DATA_WIDTH+7)/8-1:0]   be_i,
  output logic [DATA_WIDTH-1:0]         rdata_o
);
endmodule
