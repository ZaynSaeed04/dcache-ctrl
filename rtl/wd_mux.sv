module wd_mux (
    input  logic [31:0] cpu_wdata,
    input  logic [31:0] mem_rdata,
    input  logic        wd_sel,
    output logic [31:0] data_wd
);

    assign data_wd = wd_sel ? mem_rdata : cpu_wdata;

endmodule




