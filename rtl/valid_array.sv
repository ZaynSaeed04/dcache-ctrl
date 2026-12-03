module valid_array (
    input  logic        clk,
    input  logic        rst_n,
    input  logic        valid_en,
    input  logic [63:0] line_sel,
    input  logic [5:0]  wb_idx,
    output logic        valid_rd
);

    logic [63:0] v;

    always_ff @(posedge clk) 
    begin
        if (!rst_n)
            v <= 64'b0;
        else
            v <= v | (line_sel & {64{valid_en}});
    end

    assign valid_rd = v[wb_idx];

endmodule

