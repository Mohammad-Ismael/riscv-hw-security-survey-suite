package cf_math_pkg;

    function automatic integer ceil_div (input longint dividend, input longint divisor);
        automatic longint remainder;
        remainder = dividend;
        for (ceil_div = 0; remainder > 0; ceil_div++) begin
            remainder = remainder - divisor;
        end
    endfunction

    function automatic integer unsigned idx_width (input integer unsigned num_idx);
        integer unsigned width;
        integer unsigned val;
        if (num_idx <= 32'd1) return 32'd1;
        val = num_idx - 32'd1;
        width = 32'd0;
        while (val > 32'd0) begin
            val = val >> 1;
            width = width + 32'd1;
        end
        return width;
    endfunction

endpackage
