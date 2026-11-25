`include "resolution.v" // determine VGA resolution

module top (CLOCK_50, SW, KEY, VGA_X, HEX0, HEX1, HEX2, HEX3, HEX4, HEX5, VGA_Y, VGA_COLOR, plot);

    input CLOCK_50;             // DE-series 50 MHz clock signal
    input wire [3:0] KEY;       // DE-series pushbuttons
    input wire [9:0] SW;

    output wire [6:0] HEX0;     // DE-series HEX displays
    output wire [6:0] HEX1;
    output wire [6:0] HEX2;
    output wire [6:0] HEX3;
    output wire [6:0] HEX4;
    output wire [6:0] HEX5;

    output wire [9:0] VGA_X;
    output wire [8:0] VGA_Y;
    output wire [23:0] VGA_COLOR;
    output wire plot;

    parameter n = `ifdef VGA_640_480 10 `elsif VGA_320_240 9 `else 8 `endif ; // VGA x bitwidth
    vga_demo U1 (CLOCK_50, SW, KEY, HEX5, HEX4, HEX3, HEX2, HEX1, HEX0, VGA_X[n-1:0], VGA_Y[n-2:0], VGA_COLOR, plot);
        defparam U1.SPIN_TICK = 28'd1;
        defparam U1.INITIAL_ACCELERATION = 1'd1;
        defparam U1.JERK_FACTOR = 2'd10;
        defparam U1.STOP_FACTOR = 20'd2000;
        // IDEAL RATIO (SPIN_TICK : SLOW_FACTOR : STOP_FACTOR) = 2 : 1 : 750

endmodule

