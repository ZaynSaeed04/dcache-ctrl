module index_decoder(
    input  logic [5:0]  wb_idx,
    output logic [63:0] line_sel
);

    always_comb 
    begin
        line_sel = 64'b0;
        line_sel[wb_idx] = 1'b1;
    end

endmodule

