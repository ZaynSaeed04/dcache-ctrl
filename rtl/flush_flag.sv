module flush_flag (
    input  logic clk,
    input  logic rst_n,
    input  logic flush_set,
    input  logic flush_clr,
    output logic flush
);

    always_ff @(posedge clk) 
    begin
        if (!rst_n)
            flush <= 1'b0;
        else if (flush_set)
            flush <= 1'b1;
        else if (flush_clr)
            flush <= 1'b0;
    end

endmodule

