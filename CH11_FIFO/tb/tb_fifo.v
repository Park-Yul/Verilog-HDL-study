`timescale 1ns / 1ps
module tb_fifo #(
    parameter DATA_WIDTH = 8,
    parameter ADDR_WIDTH = 2,
    parameter ADDR_DEPTH = 2 ** ADDR_WIDTH
);
    reg                       clk;
    reg                       reset;
    reg                       push;
    reg                       pop;
    reg  [DATA_WIDTH - 1 : 0] wdata;
    wire [DATA_WIDTH - 1 : 0] rdata;
    wire                      full;
    wire                      empty;

    // for random simulation
    reg  [  DATA_WIDTH - 1:0] compare_buffer[0:ADDR_DEPTH - 1];
    reg  [ADDR_WIDTH - 1 : 0] push_cnt;
    reg  [ADDR_WIDTH - 1 : 0] pop_cnt;
    reg full_flag = 0, empty_flag = 1;
    integer pass_count = 0, fail_count = 0;

    // integer declaration
    integer i = 0;

    // delay parameter
    parameter CLK_CYCLE = 10;

    // DUT instantiation
    fifo #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH)
    ) DUT (
        .clk  (clk),
        .reset(reset),
        .push (push),
        .pop  (pop),
        .wdata(wdata),
        .rdata(rdata),
        .full (full),
        .empty(empty)
    );

    // clk generation
    always #5 clk = ~clk;

    // scenario
    initial begin
        clk   = 0;
        reset = 1;
        push  = 0;
        pop   = 0;
        #CLK_CYCLE;

        reset = 0;

        // #1 push only -> push=1, pop=0;
        push  = 1;
        wdata = 8'h0A;
        #CLK_CYCLE;

        wdata = 8'h0B;
        #CLK_CYCLE;

        wdata = 8'h0C;
        #CLK_CYCLE;

        wdata = 8'h0D;
        #CLK_CYCLE;

        wdata = 8'h0E;
        #CLK_CYCLE;

        push = 0;
        #CLK_CYCLE;

        // #2 pop only -> push=0, pop=1;
        pop = 1;
        #CLK_CYCLE;

        #CLK_CYCLE;

        #CLK_CYCLE;

        #CLK_CYCLE;

        #CLK_CYCLE;

        pop = 0;
        #CLK_CYCLE;

        // #3 push & pop -> push=1, pop=1;
        push  = 1;
        pop   = 0;
        wdata = 8'h08;
        #CLK_CYCLE;

        for (i = 0; i < 8; i = i + 1) begin
            push  = 1;
            pop   = 1;
            wdata = i;
            #CLK_CYCLE;
        end

        push = 0;
        pop  = 1;
        #CLK_CYCLE;

        // #4 random test
        $display("%t : RANDOM test start", $time);
        push_cnt = 0;
        pop_cnt  = 0;

        for (i = 0; i < 256; i = i + 1) begin
            @(posedge clk);
            #1;
            push  = $random % 2;
            pop   = $random % 2;
            wdata = $random % 256;
            $display("%t : wdata = %d, push = %d, pop = %d", $time, wdata,
                     push, pop);

            @(negedge clk);
            if (full != full_flag) $display("%t : full bit error", $time);
            if (empty != empty_flag) $display("%t : empty bit error", $time);
            if (!full & push) begin
                compare_buffer[push_cnt] = wdata;
                $display("%t : PUSH!! compare_buffer = %d, push = %d, pop = %d, full = %d",
                         $time, compare_buffer[push_cnt], push, pop, full);
                push_cnt   = push_cnt + 1;
                empty_flag = 0;
                if (pop_cnt == push_cnt) full_flag = 1;
            end
            if (!empty & pop) begin
                if (compare_buffer[pop_cnt] == rdata) begin
                    $display(
                        "%t : POP PASS!! compare_buffer = %d, rdata = %d, pop = %d, empty = %d",
                        $time, compare_buffer[pop_cnt], rdata, pop, empty);
                    pass_count = pass_count + 1;
                end else begin
                    $display(
                        "%t : POP FAIL!! compare_buffer = %d, rdata = %d, pop = %d, empty = %d",
                        $time, compare_buffer[pop_cnt], rdata, pop, empty);
                    fail_count = fail_count + 1;
                end
                pop_cnt = pop_cnt + 1;
                full_flag = 0;
            end
            
        end
        $display("%t : pass _count = %d, fail_count = %d", $time, pass_count,
                 fail_count);

        #100;
        $stop;
    end
endmodule
