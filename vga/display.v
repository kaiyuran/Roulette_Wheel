module display (
    CLOCK_50,
    SW,
    KEY,
    HEX5,
    HEX4,
    HEX3,
    HEX2,
    HEX1,
    HEX0,
    VGA_R,
    VGA_G,
    VGA_B,
    VGA_HS,
    VGA_VS,
    VGA_BLANK_N,
    VGA_SYNC_N,
    VGA_CLK,
    spinning,
    winning_number,
    spin_done
);
    parameter RESOLUTION = "320x240";  // "640x480" "320x240" "160x120"
    parameter COLOR_DEPTH = 9;  // 9 6 3
    parameter BACKGROUND_IMAGE = "./MIF/roulette_320_9.mif";

    // specify the number of bits needed for an X (column) pixel coordinate on the VGA display
    parameter nX = (RESOLUTION == "640x480") ? 10 : ((RESOLUTION == "320x240") ? 9 : 8);
    // specify the number of bits needed for a Y (row) pixel coordinate on the VGA display
    parameter nY = (RESOLUTION == "640x480") ? 9 : ((RESOLUTION == "320x240") ? 8 : 7);

    input wire CLOCK_50;
    input wire [9:0] SW;
    input wire [3:0] KEY;
    input wire spinning;
    input wire [5:0] winning_number;
    output wire spin_done;


    output [6:0] HEX0, HEX1, HEX2, HEX3, HEX4, HEX5;
    output [7:0] VGA_R;
    output [7:0] VGA_G;
    output [7:0] VGA_B;
    output VGA_HS;
    output VGA_VS;
    output VGA_BLANK_N;
    output VGA_SYNC_N;
    output VGA_CLK;

    // The four signals below are used in demos that actively draw pixels on top of the 
    // background MIF. In this example, only the background is drawn, so these signals are 
    // just used as placeholders in this very simple example.
    wire [COLOR_DEPTH-1:0] color;  // used as placeholder
    wire [         nX-1:0] X;  // used as placeholder
    wire [         nY-1:0] Y;  // used as placeholder
    wire                   write;  // used as placeholder

    ball_draw BD (
        .CLOCK_50(CLOCK_50),
        .Resetn(KEY[0]),
        .SW(SW),
        .KEY(KEY),
        .HEX5(HEX5),
        .HEX4(HEX4),
        .HEX3(HEX3),
        .HEX2(HEX2),
        .HEX1(HEX1),
        .HEX0(HEX0),
        .VGA_X(X),
        .VGA_Y(Y),
        .VGA_COLOR(color),
        .plot(write),

        .start_spin(spinning),
        .winning_number(winning_number),
        .spin_done(spin_done)
    );
    vga_adapter VGA (
        .resetn(KEY[0]),
        .clock(CLOCK_50),
        .color(color),
        .x(X),
        .y(Y),
        .write(write),
        .VGA_R(VGA_R),
        .VGA_G(VGA_G),
        .VGA_B(VGA_B),
        .VGA_HS(VGA_HS),
        .VGA_VS(VGA_VS),
        .VGA_BLANK_N(VGA_BLANK_N),
        .VGA_SYNC_N(VGA_SYNC_N),
        .VGA_CLK(VGA_CLK)
    );
    defparam VGA.RESOLUTION = RESOLUTION; defparam VGA.COLOR_DEPTH = COLOR_DEPTH;
        defparam VGA.BACKGROUND_IMAGE = BACKGROUND_IMAGE;
endmodule
