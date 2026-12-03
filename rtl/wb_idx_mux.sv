module wb_idx_mux(
    input  logic [5:0] idx,
    input  logic [5:0] flush_idx,
    input  logic       flush,
    output logic [5:0] wb_idx
);

    assign wb_idx = flush ? flush_idx : idx;

endmodule

