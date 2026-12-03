module mem_addr_mux (
    input  logic [31:0] cpu_addr,
    input  logic [23:0] tag_rd,
    input  logic [5:0]  wb_idx,
    input  logic        mem_we,
    output logic [31:0] mem_addr
);

    logic [31:0] new_a, old_a;

    assign new_a = {cpu_addr[31:2], 2'b00};
    assign old_a = {tag_rd, wb_idx, 2'b00};

    assign mem_addr = mem_we ? old_a : new_a;

endmodule


