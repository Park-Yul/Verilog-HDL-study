`timescale 1ns / 1ps
module tb_top_dht11;
    reg        i_clk;
    reg        i_reset;
    reg        i_btn_R;
    reg        sw;
    wire       o_done;
    wire       o_valid;
    wire [3:0] fnd_com;
    wire [7:0] fnd_data;
    wire       dht11_io;

    // reg for test
    reg dht11_sensor_io, dht11_sensor_io_control;
    reg [39:0] sensor_data;

    // integer for loop
    integer i;

    // CL
    assign dht11_io = (dht11_sensor_io_control) ? dht11_sensor_io : 1'bz;

    // DUT instantiation
    top_dht11 DUT (
        .i_clk   (i_clk),
        .i_reset (i_reset),
        .i_btn_R (i_btn_R),
        .sw      (sw),
        .o_done  (o_done),
        .o_valid (o_valid),
        .fnd_com (fnd_com),
        .fnd_data(fnd_data),
        .dht11_io(dht11_io)
    );

    // clk generation
    always #5 i_clk = ~i_clk;

    // scenario
    initial begin
        i_clk = 0;
        i_reset = 1;
        i_btn_R=0;
        sw = 0;
        dht11_sensor_io_control = 0;
        dht11_sensor_io = 1;

        @(negedge i_clk);
        i_reset = 0;

        // #1 : IDLE
        @(posedge i_clk) #1;
        i_btn_R = 1;


        // #2 : START
        #(19_090_004);  // 19ms

        // #3 : WAIT
       dht11_sensor_io_control = 1;

        #(30_000);
        dht11_sensor_io = 0;
        
        // #4 : RESPONSE_LOW
        
        #(80_000);  // 80us
        dht11_sensor_io = 1;

        // #5 : RESPONSE_HIGH

        #(80_000)  // 80us
        sensor_data = 40'h19_00_19_01_33;

        // #6 : DATA
        for (i = 0; i < 40; i = i + 1) begin
            dht11_sensor_io = 0;

            #(50_000)  // 50us
            if (sensor_data[39-i]) begin
                dht11_sensor_io = 1;
                #(70_000);
            end else begin
                dht11_sensor_io = 1;
                #(30_000);
            end
        end
        dht11_sensor_io = 0;

        // #7 : END
        #(50_000); // 50us
        dht11_sensor_io_control = 0;

        // #8 : FND verify
        #(10_000_000);
        sw = 1;
        #(10_000_000);
        $stop;


    end

endmodule

/////////

module tb_fsm_dht11;
    reg         i_clk;
    reg         i_reset;
    reg         i_start;
    reg         i_tick_10us;
    reg         i_pos_edge;
    reg         i_neg_edge;
    wire [39:0] o_data;
    wire        o_dht11_io;
    wire        o_dht11_io_control;
    wire        o_done;
    wire        o_valid;

    // reg for test
    reg  [39:0] sensor_data;

    // integer for loop
    integer i = 0, j = 0;

    // DUT instantiation
    fsm_dht11 DUT (
        .i_clk             (i_clk),
        .i_reset           (i_reset),
        .i_start           (i_start),
        .i_tick_10us       (i_tick_10us),
        .i_pos_edge        (i_pos_edge),
        .i_neg_edge        (i_neg_edge),
        .o_data            (o_data),
        .o_dht11_io        (o_dht11_io),
        .o_dht11_io_control(o_dht11_io_control),
        .o_done            (o_done),
        .o_valid           (o_valid)
    );

    // clock generation
    always #5 i_clk = ~i_clk;

    // scenario
    initial begin
        // reset
        i_clk   = 0;
        i_reset = 1;
        @(negedge i_clk) i_reset = 0;

        // #1 : IDLE -> START
        @(posedge i_clk) #1;
        i_start = 1;

        @(posedge i_clk) #1;
        i_start = 0;

        $display("%.3f us : o_dht11_io = %d", $realtime / 1_000, o_dht11_io);


        // #2 : START -> WAIT
        for (i = 0; i < 1900; i = i + 1) begin
            #9_990;
            i_tick_10us = 1;
            @(posedge i_clk) #1;
            i_tick_10us = 0;
            if (o_dht11_io == 1) begin
                $display("%.3f us : o_dht11_io = %d, i = %d",
                         $realtime / 1_000, o_dht11_io, i);
            end
        end

        // #3 : WAIT -> RESPONSE_LOW
        for (i = 0; i < 3; i = i + 1) begin
            #9_990;
            i_tick_10us = 1;
            @(posedge i_clk) #1;
            i_tick_10us = 0;
            if (o_dht11_io == 0) begin
                $display("%.3f us : o_dht11_io = %d, i = %d",
                         $realtime / 1_000, o_dht11_io, i);
            end
        end

        // #4 : RESPONSE_LOW -> RESPONSE_HIGH
        for (i = 0; i < 8; i = i + 1) begin
            #9_990;
            i_tick_10us = 1;
            @(posedge i_clk) #1;
            i_tick_10us = 0;
            $display(
                "%.3f us : state = %d, o_dht11_io = %d, o_dht11_io_control = %d, i = %d",
                $realtime / 1_000, DUT.c_state, o_dht11_io, o_dht11_io_control,
                i);
        end
        #9_990;
        i_pos_edge = 1;

        @(posedge i_clk) #1;
        i_pos_edge = 0;
        $display("%.3f us : state = %d", $realtime / 1_000, DUT.c_state);

        // #5 : RESPONSE_HIGH -> DATA_LOW
        #9_990;
        i_neg_edge = 1;

        @(posedge i_clk) #1;
        i_neg_edge = 0;
        $display("%.3f us : state = %d ", $realtime / 1_000, DUT.c_state);

        // #6 DATA_LOW <-> DATA_HIGH -> END
        sensor_data = 40'h19_00_19_00_32;  // RH : 25%, T = 25 degree Cel,
        for (i = 0; i < 40; i = i + 1) begin
            // 50usec low
            #(50_000);
            if (sensor_data[39-i]) begin
                i_pos_edge = 1;
                @(posedge i_clk) #1;
                i_pos_edge = 0;
                for (j = 0; j < 7; j = j + 1) begin
                    #(10_000);
                    i_tick_10us = 1;
                    @(posedge i_clk) #1;
                    i_tick_10us = 0;
                end
                i_neg_edge = 1;
                @(posedge i_clk) #1;
                i_neg_edge = 0;

            end else begin
                i_pos_edge = 1;
                @(posedge i_clk) #1;
                i_pos_edge = 0;
                for (j = 0; j < 3; j = j + 1) begin
                    #(10_000);
                    i_tick_10us = 1;
                    @(posedge i_clk) #1;
                    i_tick_10us = 0;
                end
                i_neg_edge = 1;
                @(posedge i_clk) #1;
                i_neg_edge = 0;
            end

        end
        $display(
            "%.3f us : state = %d, RH_int_data = 0x%H, RH_dec_data = 0x%H, RH_int_data = 0x%H, RH_dec_data = 0x%H, check_sum = 0x%H"
            , $realtime / 1_000, DUT.c_state, o_data[39:32], o_data[31:24],
            o_data[23:16], o_data[15:8], o_data[7:0]);
        if({o_data[39:32], o_data[31:24],
            o_data[23:16], o_data[15:8], o_data[7:0]} == {sensor_data[39:32], sensor_data[31:24],
            sensor_data[23:16], sensor_data[15:8], sensor_data[7:0]} )
            $display("%.3f us : Data Transfer SUCCESS!!", $realtime / 1_000);
        else $display("%.3f us : Data Transfer FAIL!!", $realtime / 1_000);

        // #7 : END-> IDLE
        #(10_000);
        i_pos_edge = 1;
        @(posedge i_clk) #1;
        i_pos_edge = 0;

        #100;
        $display(
            "%.3f us : state = %d, o_dht11_io = %d, o_dht11_io_control = %d, data = 0x%H, done = %d, valid = %d",
            $realtime / 1_000, DUT.c_state, o_dht11_io, o_dht11_io_control,
            o_data, o_done, o_valid);


        // #1 : IDLE -> START
        #(10_000);
        @(posedge i_clk) #1;
        i_start = 1;

        @(posedge i_clk) #1;
        i_start = 0;

        $display("%.3f us : o_dht11_io = %d, valid = %d", $realtime / 1_000,
                 o_dht11_io, o_valid);

        #100;
        $stop;
    end

endmodule

//////////

module tb_tick_10us;
    reg clk;
    reg reset;
    wire o_tick;

    // integer
    integer i = 0;

    // DUT instantiation
    tick_10us DUT (
        .clk   (clk),
        .reset (reset),
        .o_tick(o_tick)
    );

    // clock generation
    always #5 clk = ~clk;

    // scenario
    initial begin
        // reset
        clk   = 0;
        reset = 1;
        #10;
        reset = 0;

        // start
        for (i = 0; i < 5; i = i + 1) begin
            @(posedge clk) #1;
            @(posedge o_tick);
            $display("%.3f us : tick generated", $realtime / 1000);
        end
        #100;
        $stop;
    end
endmodule

//////////

module tb_edge_detector;
    reg i_clk;
    reg i_reset;
    reg i_dht11_io;
    wire o_pos_edge;
    wire o_neg_edge;

    // integer for loop
    integer i = 0;

    // DUT instantiation
    edge_detector DUT (
        .i_clk(i_clk),
        .i_reset(i_reset),
        .i_dht11_io(i_dht11_io),
        .o_pos_edge(o_pos_edge),
        .o_neg_edge(o_neg_edge)
    );

    // clk generation
    always #5 i_clk = ~i_clk;

    // scenario
    initial begin
        i_clk = 0;
        i_reset = 1;
        i_dht11_io = 1'b0;

        @(negedge i_clk);
        i_reset = 0;

        @(posedge i_clk) #1;
        i_dht11_io = 1;

        // #1 : posedge detect
        for (i = 0; i < 110; i = i + 1) begin
            @(posedge i_clk) #1;
            if (o_pos_edge == 1)
                $display("%.6f ms : Posedge Detected", $realtime / 1_000_000);
        end
        i_dht11_io = 0;

        // #2 : negedge detect
        for (i = 0; i < 110; i = i + 1) begin
            @(posedge i_clk) #1;
            if (o_neg_edge == 1)
                $display("%.6f ms : Negedge Detected", $realtime / 1_000_000);
        end

        // end
        #100;
        $stop;
    end


endmodule
