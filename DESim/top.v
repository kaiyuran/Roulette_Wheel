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
    vga_demo U1 (CLOCK_50, SW, KEY, HEX5, HEX4, HEX3, HEX2, HEX1, HEX0, VGA_X[n-1:0], VGA_Y[n-2:0], VGA_COLOR, plot, , , 1'b0);   // stop_number, land_number unused; start_spin tied low
        // DESim runs far slower than the board, so the spin is sped up here
        defparam U1.SPIN_TICK = 1;
        defparam U1.INITIAL_ACCELERATION = 1;
        defparam U1.JERK_FACTOR = 2;
        defparam U1.JERK_STEPS = 32;
        defparam U1.MAX_ACCELERATION = 64;

endmodule