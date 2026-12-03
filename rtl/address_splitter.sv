module address_splitter(
    input  logic [31:0] cpu_address,
    output logic [23:0] tag,
    output logic [5:0]  idx
);

    assign tag = cpu_address[31:8];
    assign idx = cpu_address[7:2];

endmodule

