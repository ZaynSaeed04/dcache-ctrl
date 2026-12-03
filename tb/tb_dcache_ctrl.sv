`timescale 1ps/1ps

module tb_dcache_ctrl;

    logic clk = 0, rst_n;

    logic cpu_req, cpu_we, cpu_flush;
    logic [31:0] cpu_addr, cpu_wdata, cpu_rdata;
    logic cpu_ready, cpu_flush_done;

    logic mem_req, mem_we, mem_ack;
    logic [31:0] mem_addr, mem_wdata, mem_rdata;

    // Check counters
    int nr = 0;      // total number of checks done (chk increments it)
    int ne = 0;      // number of failed checks (errors)

    // Memory counters
    int nmr = 0;     // memory reads finished (allocates), counted at mem_ack
    int nmw = 0;     // memory writes finished (writebacks), counted at mem_ack

    // RAM model
    int lat = 4;     // memory latency in clocks before mem_ack
    int c = 0;       // RAM model's clock counter while waiting for ack
    bit rnd = 0;     // 1 = RAM picks a new random latency after every transaction

    // Helpers for tests
    int n = 0;       // saved nmr (before an operation, to compare after)
    int m = 0;       // saved nmw (same idea, for writebacks)
    int i = 0;       // loop counter
    int w = 0;       // random word number in test 13
    int e = 0;       // count of mismatching RAM words in test 13

    // Memory arrays
    logic [31:0] ram [0:1023];   // fake RAM, word i starts as A5A5_0000 + i
    logic [31:0] ex [0:1023];    // expected values (answer key), only the TB updates it
    logic [31:0] a, d;           // random address and data in test 13

    dcache_ctrl dut(.*);

    always #5 clk = ~clk;

    initial begin
        for (int i = 0; i < 1024; i++)
            ram[i] = 32'hA5A5_0000 + i;

        #10000000;
        $display("TIMEOUT");
        $finish;
    end

    // RAM model
    assign mem_rdata = ram[mem_addr[11:2]];

    always @(posedge clk) begin
        if (!rst_n) begin
            c <= 0;
            mem_ack <= 0;
        end
        else begin
            mem_ack <= 0;

            if (mem_req && !mem_ack) begin
                if (c >= lat - 1) begin
                    c <= 0;
                    mem_ack <= 1;
                    if (rnd) lat = $urandom_range(1, 8);

                    if (mem_we) begin
                        ram[mem_addr[11:2]] <= mem_wdata;
                        nmw = nmw + 1;
                    end
                    else begin
                        nmr = nmr + 1;
                    end
                end
                else begin
                    c <= c + 1;
                end
            end
        end
    end

    // Check task
    task chk(input logic ok, input string s);
        begin
            nr = nr + 1;

            if (ok)
                $display("PASS %s", s);
            else begin
                ne = ne + 1;
                $display("FAIL %s t=%0t", s, $time);
            end
        end
    endtask

    // Reset task
    task do_reset;
        begin
            @(negedge clk);

            rst_n = 0;
            cpu_req = 0;
            cpu_we = 0;
            cpu_flush = 0;
            cpu_addr = 0;
            cpu_wdata = 0;

            repeat (3) @(posedge clk);

            @(negedge clk);
            rst_n = 1;

            @(posedge clk);
            #1;
        end
    endtask

    // CPU read task
    task cpu_read(input logic [31:0] a,
                  input logic [31:0] exp);
        begin
            @(negedge clk);

            cpu_addr = a;
            cpu_we = 0;
            cpu_req = 1;

            do begin
                @(posedge clk);
                #1;
            end while (cpu_ready !== 1'b1);

            chk(cpu_ready === 1'b1, "CPU ready");
            chk(cpu_rdata === exp, "CPU read data");

            @(negedge clk);
            cpu_req = 0;
        end
    endtask

    // CPU write task
    task cpu_write(input logic [31:0] a, input logic [31:0] d);
	begin
		@(negedge clk);
		cpu_addr = a; 
        cpu_wdata = d; 
        cpu_we = 1; 
        cpu_req = 1;

		do begin @(posedge clk); #1; end while (cpu_ready !== 1'b1);

		chk(cpu_ready === 1'b1, "CPU write ready");

        @(posedge clk);
		@(negedge clk);
		cpu_req = 0; cpu_we = 0;
	end
    endtask

    // wait round task
    task wait_round(input int l, input int k);
    begin
        lat = l;
        do_reset;
        cpu_write(32'h40, 32'h5000 + k);
        cpu_read(32'h140, ex[80]);
        cpu_read(32'h40, 32'h5000 + k);
        chk(ram[16] == 32'h5000 + k, "t8 wb data");
        chk(mem_req == 0, "t8 mem_req low");
    end
    endtask

    // request that does NOT drop cpu_req, for back-to-back
    task rq(input logic we, input logic [31:0] a, input logic [31:0] d, input logic [31:0] x);
    begin
        @(negedge clk);
        cpu_addr = a; cpu_wdata = d; cpu_we = we; cpu_req = 1;
        do begin @(posedge clk); #1; end while (cpu_ready !== 1'b1);
        chk(cpu_ready === 1'b1, "b2b ready");
        if (!we) chk(cpu_rdata === x, "b2b data");
        @(posedge clk);
    end
    endtask

    task cpu_flush_cmd;
    begin
        @(negedge clk);
        cpu_flush = 1;
        do begin @(posedge clk); #1; end while (cpu_flush_done !== 1'b1);
        chk(cpu_flush_done === 1'b1, "flush done");
        @(posedge clk);
        @(negedge clk);
        cpu_flush = 0;
    end
    endtask
        

    initial begin
        $dumpfile("tb_dcache_ctrl.vcd");
        $dumpvars(0, tb_dcache_ctrl);

        rst_n = 1;
        cpu_req = 0;
        cpu_we = 0;
        cpu_flush = 0;
        cpu_addr = 0;
        cpu_wdata = 0;
        mem_ack = 0;

        // TEST 1: RESET
        $display("\nTEST 1: RESET");

        do_reset;

        chk(dut.u_fsm.cs == 0, "t1 FSM idle");
        chk(mem_req == 0, "t1 mem_req low");
        chk(cpu_ready == 0, "t1 cpu_ready low");
        chk(cpu_flush_done == 0, "t1 flush_done low");

        // TEST 2: COLD READ MISS
        $display("\nTEST 2: COLD READ MISS");

        cpu_read(32'h0000_0040, 32'hA5A5_0010);

        chk(nmr == 1, "t2 one memory read");
        chk(nmw == 0, "t2 no memory writeback");

        // TEST 3: READ HIT
        $display("\nTEST 3: READ HIT");

        do_reset;
        cpu_read(32'h0000_0040, 32'hA5A5_0010);
        n = nmr;
        cpu_read(32'h0000_0040, 32'hA5A5_0010);

        chk(nmr == n, "t3 no new mem read");
        chk(nmw == 0, "t3 no mem write");
        chk(mem_req == 0, "t3 mem_req low");

        // TEST 4: WRITE HIT
        $display("\nTEST 4: WRITE HIT");
        do_reset;
        cpu_read(32'h40, 32'hA5A5_0010);
        n = nmr;
        cpu_write(32'h40, 32'hDEAD_BEEF);
        cpu_read(32'h40, 32'hDEAD_BEEF);
        chk(nmr == n, "t4 no mem read");
        chk(nmw == 0, "t4 no mem write");
        chk(ram[16] == 32'hA5A5_0010, "t4 ram old");
        chk(dut.dirty_rd == 1, "t4 dirty set");

        // TEST 5: WRITE MISS (WRITE-ALLOCATE)
        $display("\nTEST 5: WRITE MISS");
        do_reset;
        n = nmr;
        cpu_write(32'h80, 32'hCAFE_F00D);
        chk(nmr == n + 1, "t5 line fetched");
        chk(nmw == 0, "t5 no writeback");
        cpu_read(32'h80, 32'hCAFE_F00D);
        chk(nmr == n + 1, "t5 readback hit");
        chk(dut.dirty_rd == 1, "t5 line dirty");

        // TEST 6: MISS WITH DIRTY VICTIM
        $display("\nTEST 6: DIRTY VICTIM");
        do_reset;
        cpu_write(32'h40, 32'hDEAD_BEEF);
        n = nmr;
        m = nmw;
        cpu_read(32'h140, 32'hA5A5_0050);
        chk(nmw == m + 1, "t6 one writeback");
        chk(nmr == n + 1, "t6 one allocate");
        chk(ram[16] == 32'hDEAD_BEEF, "t6 ram has old data");
        chk(ram[80] == 32'hA5A5_0050, "t6 other word untouched");
        chk(dut.dirty_rd == 0, "t6 new line clean");


        // TEST 7: CONFLICT THRASH
        $display("\nTEST 7: CONFLICT THRASH");
        do_reset;

        for (i = 0; i < 1024; i++) 
            ex[i] = ram[i];

        for (i = 0; i < 20; i++) 
        begin
            cpu_write(32'h40, 32'h1000 + i);
            ex[16] = 32'h1000 + i;
            cpu_write(32'h140, 32'h2000 + i);
            ex[80] = 32'h2000 + i;
        end

        cpu_read(32'h40, ex[16]);
        cpu_read(32'h140, ex[80]);
        chk(ram[16] == ex[16], "t7 ram A");

        // TEST 8: WAIT STATES
        $display("\nTEST 8: WAIT STATES");

        wait_round(1, 1);
        wait_round(4, 2);
        wait_round(8, 3);
        rnd = 1;

        for (i = 0; i < 10; i++) wait_round(1, 10 + i);

        rnd = 0;
        lat = 4;

        // TEST 9: BACK-TO-BACK
        $display("\nTEST 9: BACK-TO-BACK");
        do_reset;
        cpu_read(32'h44, 32'hA5A5_0011);
        cpu_read(32'h48, 32'hA5A5_0012);
        m = nmw;
        rq(1, 32'h40, 32'h1111, 0);
        rq(0, 32'h44, 0, 32'hA5A5_0011);
        rq(1, 32'h48, 32'h2222, 0);
        rq(0, 32'h40, 0, 32'h1111);
        rq(0, 32'h48, 0, 32'h2222);
        rq(0, 32'h4C, 0, 32'hA5A5_0013);
        @(negedge clk);
        cpu_req = 0; cpu_we = 0;
        chk(nmw == m, "t9 no writeback");

        // TEST 10: FLUSH WITH DIRTY LINES
        $display("\nTEST 10: FLUSH SEVERAL");
        do_reset;
        for (i = 0; i < 5; i++) cpu_write(32'h40 + 4*i, 32'hD000 + i);
        chk(ram[16] != 32'hD000, "t10 ram stale");
        m = nmw; n = nmr;
        cpu_flush_cmd;
        chk(nmw == m + 5, "t10 five writebacks");
        for (i = 0; i < 5; i++) chk(ram[16 + i] == 32'hD000 + i, "t10 ram data");
        chk(dut.dirty_vec == 0, "t10 all clean");
        chk(dut.u_fsm.cs == 0, "t10 idle");
        chk(dut.flush == 0, "t10 flag cleared");
        for (i = 0; i < 5; i++) cpu_read(32'h40 + 4*i, 32'hD000 + i);
        chk(nmr == n, "t10 still valid, all hits");

        // TEST 11: FLUSH WITH NONE
        $display("\nTEST 11: FLUSH NONE");
        do_reset;
        m = nmw;
        cpu_flush_cmd;
        chk(nmw == m, "t11 no writeback");
        chk(mem_req == 0, "t11 mem_req low");
        chk(dut.u_fsm.cs == 0, "t11 idle");

        // TEST 12: RESET MID-TRANSACTION
        $display("\nTEST 12: RESET MID-TRANSACTION");
        lat = 8;
        do_reset;
        @(negedge clk);
        cpu_addr = 32'h200; cpu_we = 0; cpu_req = 1;
        do begin @(posedge clk); #1; end while (!mem_req);
        @(posedge clk); #1;
        do_reset;
        chk(dut.u_fsm.cs == 0, "t12a idle");
        chk(mem_req == 0, "t12a mem_req low");
        n = nmr;
        cpu_read(32'h200, 32'hA5A5_0080);
        chk(nmr == n + 1, "t12a line was not filled");
        do_reset;
        cpu_write(32'h40, 32'hBEEF_0001);
        ex[16] = ram[16];
        @(negedge clk);
        cpu_addr = 32'h140; cpu_we = 0; cpu_req = 1;
        do begin @(posedge clk); #1; end while (!mem_we);
        @(posedge clk); #1;
        do_reset;
        chk(dut.u_fsm.cs == 0, "t12b idle");
        chk(mem_req == 0, "t12b mem_req low");
        chk(ram[16] == ex[16], "t12b ram untouched");
        cpu_read(32'h40, ex[16]);
        lat = 4;

        // TEST 13: RANDOM LOOP
        $display("\nTEST 13: RANDOM LOOP");
        do_reset;
        for (i = 0; i < 1024; i++) ex[i] = ram[i];
        for (i = 0; i < 300; i++) begin
        w = $urandom_range(0, 3) * 64 + $urandom_range(0, 15);
        a = w * 4;
        d = $urandom;
        lat = $urandom_range(1, 4);
        if ($urandom_range(0, 1)) begin
            cpu_write(a, d);
            ex[w] = d;
        end
        else cpu_read(a, ex[w]);
        end
        lat = 4;
        cpu_flush_cmd;
        e = 0;
        for (i = 0; i < 1024; i++) if (ram[i] !== ex[i]) e = e + 1;
        chk(e == 0, "t13 ram matches model");


        $display("\n--------------------------");
        $display("TOTAL CHECKS = %0d", nr);
        $display("ERRORS       = %0d", ne);
        $display("--------------------------");



        if (ne == 0)
            $display("ALL TESTS PASSED");
        else
            $display("SOME TESTS FAILED");

        repeat (5) @(posedge clk);

        $finish;
    end

endmodule
