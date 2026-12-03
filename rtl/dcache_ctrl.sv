module dcache_ctrl(
    input  logic        clk,
    input  logic        rst_n,

    // CPU interface
    input  logic        cpu_req,
    input  logic        cpu_we,
    input  logic [31:0] cpu_addr,
    input  logic [31:0] cpu_wdata,
    output logic [31:0] cpu_rdata,
    output logic        cpu_ready,

    // Flush interface
    input  logic        cpu_flush,
    output logic        cpu_flush_done,

    // Memory interface
    output logic        mem_req,
    output logic        mem_we,
    output logic [31:0] mem_addr,
    output logic [31:0] mem_wdata,
    input  logic [31:0] mem_rdata,
    input  logic        mem_ack
);

    // Address splitter
    logic [23:0] tag;
    logic [5:0]  idx;

    assign tag = cpu_addr[31:8];
    assign idx = cpu_addr[7:2];

    // Datapath wires
    logic [5:0]  wb_idx;
    logic [5:0]  flush_idx;

    logic [63:0] line_sel;
    logic [63:0] dirty_vec;

    logic [23:0] tag_rd;
    logic [31:0] data_rd;
    logic [31:0] data_wd;

    logic valid_rd;
    logic dirty_rd;

    logic tag_match;
    logic cachehit;

    logic any_dirty;
    logic flush_done;
    logic flush;

    // FSM control wires
    logic wd_sel;
    logic tag_en;
    logic valid_en;
    logic data_en;

    logic dirty_set;
    logic dirty_clr;

    logic flush_set;
    logic flush_clr;

    // Writeback index MUX
    wb_idx_mux u_wbmux (
        .idx      (idx),
        .flush_idx(flush_idx),
        .flush    (flush),
        .wb_idx   (wb_idx)
    );

    // Index decoder
    index_decoder u_dec (
        .wb_idx  (wb_idx),
        .line_sel(line_sel)
    );

    // Tag array
    tag_array u_tag (
        .clk    (clk),
        .tag_en (tag_en),
        .line_sel(line_sel),
        .wb_idx (wb_idx),
        .tag    (tag),
        .tag_rd (tag_rd)
    );

    // Data array
    data_array u_data (
        .clk    (clk),
        .data_en(data_en),
        .line_sel(line_sel),
        .wb_idx (wb_idx),
        .data_wd(data_wd),
        .data_rd(data_rd)
    );

    // Valid array
    valid_array u_valid (
        .clk     (clk),
        .rst_n   (rst_n),
        .valid_en(valid_en),
        .line_sel(line_sel),
        .wb_idx  (wb_idx),
        .valid_rd(valid_rd)
    );

    // Dirty array
    dirty_array u_dirty (
        .clk      (clk),
        .rst_n    (rst_n),
        .dirty_set(dirty_set),
        .dirty_clr(dirty_clr),
        .line_sel (line_sel),
        .wb_idx   (wb_idx),
        .dirty_rd (dirty_rd),
        .dirty_vec(dirty_vec)
    );

    // Write-data MUX
    wd_mux u_wdmux (
        .cpu_wdata(cpu_wdata),
        .mem_rdata(mem_rdata),
        .wd_sel   (wd_sel),
        .data_wd  (data_wd)
    );

    // Hit logic
    hit_logic u_hit (
        .tag_rd   (tag_rd),
        .tag      (tag),
        .valid_rd (valid_rd),
        .tag_match(tag_match),
        .cachehit (cachehit)
    );

    // Memory address MUX
    mem_addr_mux u_amux (
        .cpu_addr(cpu_addr),
        .tag_rd  (tag_rd),
        .wb_idx  (wb_idx),
        .mem_we  (mem_we),
        .mem_addr(mem_addr)
    );

    // Flush logic
    flush_logic u_fl (
        .dirty_vec(dirty_vec),
        .flush_idx(flush_idx),
        .any_dirty(any_dirty),
        .flush_done(flush_done)
    );

    // Flush flag register
    flush_flag u_ff (
        .clk     (clk),
        .rst_n   (rst_n),
        .flush_set(flush_set),
        .flush_clr(flush_clr),
        .flush   (flush)
    );

    // FSM
    fsm u_fsm (
        .clk           (clk),
        .rst_n         (rst_n),
        .cpu_req       (cpu_req),
        .cpu_we        (cpu_we),
        .cpu_flush     (cpu_flush),
        .mem_ack       (mem_ack),
        .cachehit      (cachehit),
        .dirty_bit     (dirty_rd),
        .flush_done    (flush_done),
        .flush         (flush),

        .cpu_ready     (cpu_ready),
        .cpu_flush_done(cpu_flush_done),
        .mem_req       (mem_req),
        .mem_we        (mem_we),

        .wd_sel        (wd_sel),
        .tag_en        (tag_en),
        .valid_en      (valid_en),
        .data_en       (data_en),

        .dirty_set     (dirty_set),
        .dirty_clr     (dirty_clr),
        .flush_set     (flush_set),
        .flush_clr     (flush_clr)
    );

    // Direct outputs
    assign cpu_rdata = data_rd;
    assign mem_wdata = data_rd;

endmodule

