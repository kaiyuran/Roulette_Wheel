`timescale 1ns / 1ns

module tb_vga_demo();

    // inputs we drive
    reg        CLOCK_50   = 1'b0;
    reg  [3:0] KEY        = 4'b1111;    // released (active-low)
    reg  [9:0] SW         = 10'd17;     // SW[5:0] = stop_number (17)
    reg        start_spin = 1'b0;       // KEY[1] starts the spin instead

    // outputs we watch
    wire [6:0]  HEX0, HEX1, HEX2, HEX3, HEX4, HEX5;
    wire [8:0]  VGA_X;
    wire [7:0]  VGA_Y;
    wire [23:0] VGA_COLOR;
    wire        plot;
    wire [5:0]  stop_number, land_number;

    // design under test
    vga_demo DUT (
        .CLOCK_50(CLOCK_50), .SW(SW), .KEY(KEY),
        .HEX5(HEX5), .HEX4(HEX4), .HEX3(HEX3), .HEX2(HEX2), .HEX1(HEX1), .HEX0(HEX0),
        .VGA_X(VGA_X), .VGA_Y(VGA_Y), .VGA_COLOR(VGA_COLOR), .plot(plot),
        .stop_number(stop_number), .land_number(land_number), .start_spin(start_spin)
    );
        defparam DUT.COLS = 8;              // small screen so the background takes 48 clocks
        defparam DUT.ROWS = 6;
        defparam DUT.SPIN_TICK = 10;
        defparam DUT.INITIAL_ACCELERATION = 1;
        defparam DUT.JERK_FACTOR = 2;
        defparam DUT.JERK_STEPS = 4;
        defparam DUT.MAX_ACCELERATION = 64;


    // 50 MHz clock
    always #10 CLOCK_50 = ~CLOCK_50;

    // what a person would do
    initial begin
        KEY[0] = 1'b0;                      // press reset
        repeat (3) @(posedge CLOCK_50);
        KEY[0] = 1'b1;                      // release: background, then ball

        repeat (150) @(posedge CLOCK_50);   // background (48) + first ball (49), with margin
        KEY[1] = 1'b0;                      // start spinning
        repeat (3) @(posedge CLOCK_50);
        KEY[1] = 1'b1;

        repeat (500) @(posedge CLOCK_50);   // watch a few steps (~100 clocks per step)
        KEY[2] = 1'b0;                      // stop: hold for one full ERASE + BALL redraw
        repeat (120) @(posedge CLOCK_50);
        KEY[2] = 1'b1;

        repeat (100) @(posedge CLOCK_50);
        $stop;
    end

endmodule