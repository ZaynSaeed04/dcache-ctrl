module dirty_array(
    input  logic        clk,
    input  logic        rst_n,
    input  logic        dirty_set,
    input  logic        dirty_clr,
    input  logic [63:0] line_sel,
    input  logic [5:0]  wb_idx,
    output logic        dirty_rd,
    output logic [63:0] dirty_vec
);

    logic [63:0] d;

    always_ff @(posedge clk) 
    begin
        if (!rst_n)
            d <= 64'b0;
        else
            for (int i = 0; i < 64; i++) 
            begin
                if (line_sel[i] && dirty_set)      d[i] <= 1'b1;
                else if (line_sel[i] && dirty_clr) d[i] <= 1'b0;
            end
    end

    assign dirty_rd  = d[wb_idx];
    assign dirty_vec = d;

endmodule


