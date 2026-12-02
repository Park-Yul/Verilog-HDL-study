`timescale 1ns / 1ps
module fifo #(
    parameter DATA_WIDTH = 8,
    parameter ADDR_WIDTH = 2,
    parameter ADDR_DEPTH = 2 ** ADDR_WIDTH
) (
    input clk,
    input reset,
    input push,
    input pop,
    input [DATA_WIDTH - 1 : 0] wdata,
    output [DATA_WIDTH - 1 : 0] rdata,
    output full,
    output empty
);

    // wire
    wire full_w, we_w;
    wire [ADDR_WIDTH - 1 : 0] wptr_w, rptr_w;

    // assignment
    assign we_w = (~full_w) & push;
    assign full = full_w;

    // register_file instantiation
    register_file #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH)
    ) U_REGISTER_FILE (
        .clk(clk),
        .wdata(wdata),
        .waddr(wptr_w),
        .raddr(rptr_w),
        .we(we_w),
        .rdata(rdata)
    );

    // control_unit instantiation
    control_unit #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH)
    ) U_CONTROL_UNIT (
        .clk  (clk),
        .reset(reset),
        .push (push),
        .pop  (pop),
        .wptr (wptr_w),
        .rptr (rptr_w),
        .empty(empty),
        .full (full_w)
    );

endmodule

module register_file #(
    parameter DATA_WIDTH = 8,
    parameter ADDR_WIDTH = 2,
    parameter ADDR_DEPTH = 2 ** ADDR_WIDTH
) (
    input clk,
    input [DATA_WIDTH - 1 : 0] wdata,
    input [ADDR_WIDTH - 1 : 0] waddr,
    input [ADDR_WIDTH - 1 : 0] raddr,
    input we,
    output [DATA_WIDTH - 1 : 0] rdata
);

    // ram
    reg [DATA_WIDTH - 1:0] register_file[0:ADDR_DEPTH - 1];

    // SL
    always @(posedge clk) begin
        if (we) begin
            register_file[waddr] <= wdata;
        end
    end

    // CL
    assign rdata = register_file[raddr];
endmodule

//////////

module control_unit #(
    parameter DATA_WIDTH = 8,
    parameter ADDR_WIDTH = 2,
    parameter ADDR_DEPTH = 2 ** ADDR_WIDTH
) (
    input clk,
    input reset,
    input push,
    input pop,
    output [ADDR_WIDTH -1:0] wptr,
    output [ADDR_WIDTH -1:0] rptr,
    output empty,
    output full
);
    // register
    reg [ADDR_WIDTH-1 : 0] wptr_next, wptr_reg;
    reg [ADDR_WIDTH-1 : 0] rptr_next, rptr_reg;
    reg empty_next, empty_reg;
    reg full_next, full_reg;

    // assignment
    assign wptr = wptr_reg;
    assign rptr = rptr_reg;
    assign empty = empty_reg;
    assign full = full_reg;

    // CL
    always @(*) begin
        wptr_next  = wptr_reg;
        rptr_next  = rptr_reg;
        empty_next = empty_reg;
        full_next  = full_reg;
        case ({
            push, pop
        })
            2'b00: ;  // init ;
            2'b10: begin  // push only
                if (!full_reg) begin
                    empty_next = 0;
                    wptr_next  = wptr_reg + 1;
                    if (rptr_reg == wptr_next) full_next = 1;
                end
            end
            2'b01: begin  // pop only
                if (!empty_reg) begin
                    full_next = 0;
                    rptr_next = rptr_reg + 1;
                    if (wptr_reg == rptr_next) empty_next = 1;
                end
            end
            2'b11: begin  // push & pop
                if (empty) begin
                    empty_next = 0;
                    wptr_next  = wptr_reg + 1;
                end else if (full) begin
                    full_next = 0;
                    rptr_next = rptr_reg + 1;
                end else begin
                    wptr_next = wptr_reg + 1;
                    rptr_next = rptr_reg + 1;
                end
            end
        endcase
    end

    // SL
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            wptr_reg  <= 0;
            rptr_reg  <= 0;
            empty_reg <= 1;
            full_reg  <= 0;
        end else begin
            wptr_reg  <= wptr_next;
            rptr_reg  <= rptr_next;
            empty_reg <= empty_next;
            full_reg  <= full_next;
        end
    end


endmodule
