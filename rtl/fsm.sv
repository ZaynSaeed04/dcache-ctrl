module fsm(
    input  logic clk,
    input  logic rst_n,
    input  logic cpu_req,
    input  logic cpu_we,
    input  logic cpu_flush,
    input  logic mem_ack,
    input  logic cachehit,
    input  logic dirty_bit,
    input  logic flush_done,
    input  logic flush,

    output logic cpu_ready,
    output logic cpu_flush_done,
    output logic mem_req,
    output logic mem_we,
    output logic wd_sel,
    output logic tag_en,
    output logic valid_en,
    output logic data_en,
    output logic dirty_set,
    output logic dirty_clr,
    output logic flush_set,
    output logic flush_clr
);

    typedef enum logic [2:0] {
        IDLE = 3'd0,
        PR   = 3'd1,
        CA   = 3'd2,
        WB   = 3'd3,
        FL   = 3'd4
    } state_t;

    state_t cs, ns;

    // State register
    always_ff @(posedge clk) begin
        if (!rst_n)
            cs <= IDLE;
        else
            cs <= ns;
    end

    // Next-state logic
    always_comb begin
        ns = cs;

        case (cs)
            IDLE: begin
                if (cpu_flush)
                    ns = FL;
                else if (cpu_req)
                    ns = PR;
            end

            PR: begin
                if (cachehit)
                    ns = IDLE;
                else if (dirty_bit)
                    ns = WB;
                else
                    ns = CA;
            end

            CA: begin
                if (mem_ack)
                    ns = PR;
            end

            WB: begin
                if (mem_ack)
                    ns = flush ? FL : CA;
            end

            FL: begin
                if (flush_done)
                    ns = IDLE;
                else
                    ns = WB;
            end

            default: ns = IDLE;
        endcase
    end

    // Control signals
    logic hit_wr, ca_ack, wb_ack;

    assign hit_wr = (cs == PR) && cachehit && cpu_we;
    assign ca_ack = (cs == CA) && mem_ack;
    assign wb_ack = (cs == WB) && mem_ack;

    assign mem_req         = (cs == CA) || (cs == WB);
    assign mem_we          = (cs == WB);

    assign cpu_ready       = (cs == PR) && cachehit;
    assign cpu_flush_done  = (cs == FL) && flush_done;

    assign wd_sel = (cs == CA);

    assign data_en   = hit_wr || ca_ack;
    assign tag_en    = ca_ack;
    assign valid_en  = ca_ack;

    assign dirty_set = hit_wr;
    assign dirty_clr = ca_ack || wb_ack;

    assign flush_set = (cs == IDLE) && cpu_flush;
    assign flush_clr = (cs == FL) && flush_done;

endmodule



