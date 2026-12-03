module hit_logic(
    input  logic [23:0] tag_rd,
    input  logic [23:0] tag,
    input  logic        valid_rd,
    output logic        tag_match,
    output logic        cachehit
);

    assign tag_match = (tag_rd == tag);
    assign cachehit  = tag_match && valid_rd;

endmodule


