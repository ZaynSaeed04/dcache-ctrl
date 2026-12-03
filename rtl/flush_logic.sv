module flush_logic(
    input  logic [63:0] dirty_vec,
    output logic [5:0]  flush_idx,
    output logic        any_dirty,
    output logic        flush_done
);

    always_comb 
    begin
        flush_idx = 6'd0;

        for (int k = 63; k >= 0; k = k - 1) 
        begin
            if (dirty_vec[k])
                flush_idx = k;
        end
    end

    assign any_dirty  = |dirty_vec;
    assign flush_done = ~any_dirty;

endmodule


