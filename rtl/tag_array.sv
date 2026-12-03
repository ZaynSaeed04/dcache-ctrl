module tag_array(
    input  logic        clk,
    input  logic        tag_en,
    input  logic [63:0] line_sel,
    input  logic [5:0]  wb_idx,
    input  logic [23:0] tag,
    output logic [23:0] tag_rd
);

    logic [23:0] m [0:63];

    always_ff @(posedge clk) 
    begin
        for (int i = 0; i < 64; i = i + 1) 
        begin
            if (line_sel[i] && tag_en)
                m[i] <= tag;
        end
    end

    assign tag_rd = m[wb_idx];

endmodule


