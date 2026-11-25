`timescale 1ns / 1ns

module tb_vga_demo();

    // inputs we drive
    reg        CLOCK_50 = 1'b0;
    reg  [3:0] KEY      = 4'b1111;      // released (active-low)
    reg  [9:0] SW       = 10'b0;

    // outputs we watch
    wire [6:0]  HEX0, HEX1, HEX2, HEX3, HEX4, HEX5;
    wire [8:0]  VGA_X;
    wire [7:0]  VGA_Y;
    wire [23:0] VGA_COLOR;
    wire        plot;

    // design under test
    vga_demo DUT (
        .CLOCK_50(CLOCK_50), .SW(SW), .KEY(KEY),
        .HEX5(HEX5), .HEX4(HEX4), .HEX3(HEX3), .HEX2(HEX2), .HEX1(HEX1), .HEX0(HEX0),
        .VGA_X(VGA_X), .VGA_Y(VGA_Y), .VGA_COLOR(VGA_COLOR), .plot(plot)
    );
        defparam DUT.COLS = 8;    
        defparam DUT.ROWS = 6;
        defparam DUT.SPIN_TICK = 10;   
        defparam DUT.SLOW_FACTOR = 1;
        defparam DUT.

    // 50 MHz clock
    always #10 CLOCK_50 = ~CLOCK_50;

    // what a person would do
    initial begin
        KEY[0] = 1'b0;                      // press reset
        repeat (3) @(posedge CLOCK_50);
        KEY[0] = 1'b1;                      // release: background, then ball

        repeat (100) @(posedge CLOCK_50);   // let background + first ball finish
        KEY[1] = 1'b0;                      // start spinning
        repeat (3) @(posedge CLOCK_50);
        KEY[1] = 1'b1;

        repeat (250) @(posedge CLOCK_50);  // watch a few steps
        KEY[2] = 1'b0;                      // stop spinning
        repeat (3) @(posedge CLOCK_50);
        KEY[2] = 1'b1;

        repeat (100) @(posedge CLOCK_50);
        $stop;
    end

endmodule