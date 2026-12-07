module \$bwmux #(parameter WIDTH = 1) (
  input  logic [WIDTH-1:0] A,
  input  logic [WIDTH-1:0] B,
  input  logic [WIDTH-1:0] S,
  output logic [WIDTH-1:0] Y
);
  assign Y = (A & ~S) | (B & S);
endmodule

module tc_sram_bb #(
  parameter int unsigned NumWords  = 32'd1024,
  parameter int unsigned DataWidth = 32'd128,
  parameter int unsigned ByteWidth = 32'd8,
  parameter int unsigned NumPorts  = 32'd2,
  parameter int unsigned AddrWidth = (NumWords > 32'd1) ? $clog2(NumWords) : 32'd1,
  parameter int unsigned BeWidth   = (DataWidth + ByteWidth - 32'd1) / ByteWidth
) (
  input  logic                                clk_i,
  input  logic                                rst_ni,
  input  logic [NumPorts-1:0]                 req_i,
  input  logic [NumPorts-1:0]                 we_i,
  input  logic [NumPorts-1:0][AddrWidth-1:0]  addr_i,
  input  logic [NumPorts-1:0][DataWidth-1:0]  wdata_i,
  input  logic [NumPorts-1:0][BeWidth-1:0]    be_i,
  output logic [NumPorts-1:0][DataWidth-1:0]  rdata_o
);
  logic [DataWidth-1:0] mem [0:NumWords-1];

  integer i, b;
  initial begin
    for (i = 0; i < NumWords; i++) mem[i] = '0;
  end

  always @(posedge clk_i or negedge rst_ni) begin
    if (!rst_ni) begin
      rdata_o <= '0;
    end else begin
      for (int p = 0; p < NumPorts; p++) begin
        if (req_i[p]) begin
          if (we_i[p]) begin
            for (b = 0; b < BeWidth; b++) begin
              if (be_i[p][b]) begin
                for (int bit_i = 0; bit_i < ByteWidth; bit_i++) begin
                  if (b * ByteWidth + bit_i < DataWidth)
                    mem[addr_i[p]][b * ByteWidth + bit_i] <= wdata_i[p][b * ByteWidth + bit_i];
                end
              end
            end
          end else begin
            rdata_o[p] <= mem[addr_i[p]];
          end
        end
      end
    end
  end
endmodule
