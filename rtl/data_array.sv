module data_array (
    input  logic        clk,
    input  logic        data_en,
    input  logic [63:0] line_sel,
    input  logic [5:0]  wb_idx,
    input  logic [31:0] data_wd,
    output logic [31:0] data_rd
);

    logic [31:0] m [0:63];

    always_ff @(posedge clk) 
    begin
        for (int i = 0; i < 64; i = i + 1)
        begin
            if (line_sel[i] && data_en)
                m[i] <= data_wd;
        end
    end

    assign data_rd = m[wb_idx];

endmodule


