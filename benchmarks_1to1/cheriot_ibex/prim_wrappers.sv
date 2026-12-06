// Generic primitive wrappers mapping lowRISC abstract prim_* modules
// to vendor/lowrisc_ip/ip/prim_generic/rtl/prim_generic_* for standalone synthesis/sim.

module prim_buf #(
  parameter int Width = 1
) (
  input        [Width-1:0] in_i,
  output logic [Width-1:0] out_o
);
  prim_generic_buf #(.Width(Width)) u_impl (.in_i(in_i), .out_o(out_o));
endmodule

module prim_flop #(
  parameter int               Width      = 1,
  parameter logic [Width-1:0] ResetValue = 0
) (
  input                    clk_i,
  input                    rst_ni,
  input        [Width-1:0] d_i,
  output logic [Width-1:0] q_o
);
  prim_generic_flop #(.Width(Width), .ResetValue(ResetValue)) u_impl (
    .clk_i(clk_i), .rst_ni(rst_ni), .d_i(d_i), .q_o(q_o)
  );
endmodule

module prim_clock_gating #(
  parameter bit NoFpgaGate = 1'b0,
  parameter bit FpgaBufGlobal = 1'b1
) (
  input        clk_i,
  input        en_i,
  input        test_en_i,
  output logic clk_o
);
  prim_generic_clock_gating #(
    .NoFpgaGate(NoFpgaGate), .FpgaBufGlobal(FpgaBufGlobal)
  ) u_impl (.clk_i(clk_i), .en_i(en_i), .test_en_i(test_en_i), .clk_o(clk_o));
endmodule

module prim_clock_mux2 #(
  parameter bit NoFpgaBufG = 1'b0
) (
  input        clk0_i,
  input        clk1_i,
  input        sel_i,
  output logic clk_o
);
  prim_generic_clock_mux2 #(.NoFpgaBufG(NoFpgaBufG)) u_impl (
    .clk0_i(clk0_i), .clk1_i(clk1_i), .sel_i(sel_i), .clk_o(clk_o)
  );
endmodule
