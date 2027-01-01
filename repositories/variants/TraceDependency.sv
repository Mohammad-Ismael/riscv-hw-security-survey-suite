// Relational refinement for an ordered trace of reset-equivalent executions.
// One instance per observed word. Inputs are actual bus values, never oracle data.
module TraceDependency(input logic clk, begin_trace, sample,
    input logic [31:0] word_i, taint_i,
    output logic [31:0] original, conservative, precise,
    output logic missing);
  always_ff @(posedge clk) begin
    if (begin_trace) begin
      original <= word_i;
      conservative <= taint_i;
      precise <= 0;
      missing <= 0;
    end else if (sample) begin
      precise <= precise | (word_i ^ original);
      missing <= missing | (|((word_i ^ original) & ~conservative));
    end
  end
endmodule
