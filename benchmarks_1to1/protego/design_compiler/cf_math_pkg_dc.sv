// Design Compiler O-2018.06-SP5-3 compatibility shim for cf_math_pkg.sv
// Replaces `$clog2(num_idx)` in `idx_width` (VER-720) with a synthesis-safe loop.
package cf_math_pkg;
    function automatic integer ceil_div (input longint dividend, input longint divisor);
        automatic longint remainder;
        remainder = dividend;
        for (ceil_div = 0; remainder > 0; ceil_div++) begin
            remainder = remainder - divisor;
        end
    endfunction

    function automatic integer unsigned idx_width (input integer unsigned num_idx);
        automatic integer unsigned v;
        automatic integer unsigned w;
        if (num_idx <= 32'd1) begin
            return 32'd1;
        end
        v = num_idx - 32'd1;
        w = 32'd0;
        while (v > 32'd0) begin
            v = v >> 1;
            w = w + 32'd1;
        end
        return w;
    endfunction
endpackage
