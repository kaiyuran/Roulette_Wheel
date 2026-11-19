// Copyright (c) 2020 FPGAcademy
// Please see license at https://github.com/fpgacademy/DESim

`timescale 1ns / 1ns
`default_nettype none

`include "resolution.v"

// Displays some rainbow colors one at a time starting from red. Color (24-bit) RGB components
// are shown on the HEX displays. After displaying all colors once, then displays a full 
// rainbow, which is read from a memory.
// To use, first press KEY[0] to reset.
module vga_demo (CLOCK_50, KEY, HEX5, HEX4, HEX3, HEX2, HEX1, HEX0, VGA_X, VGA_Y, VGA_COLOR, plot);

    parameter nX = `ifdef VGA_640_480 10 `elsif VGA_320_240 9 `else 8 `endif ; // VGA x bitwidth
    parameter nY = nX - 1;

    // Number of columns and rows in the video memory
    parameter COLS = `ifdef VGA_640_480 640 `elsif VGA_320_240 320 `else 160 `endif ;
    parameter ROWS = `ifdef VGA_640_480 480 `elsif VGA_320_240 240 `else 120 `endif ;
    // Number of address bits on the video memory
    parameter Mn =   `ifdef VGA_640_480 19  `elsif VGA_320_240 17  `else 15  `endif ;

    parameter STEP = 24'h000011 ;

    input wire CLOCK_50;            // DE-series board 50 MHz Clock
    input wire [3:0] KEY;           // push buttons
    output wire [6:0] HEX5, HEX4, HEX3, HEX2, HEX1, HEX0;   // 7-segment displays
    output wire [nX-1:0] VGA_X;     // VGA column
    output wire [nY-1:0] VGA_Y;     // VGA row
    output wire [23:0] VGA_COLOR;   // VGA pixel colour (24-bit color)
    output wire plot;               // Pixel is drawn plot = 1

    wire Resetn;                    // active-low reset
    assign Resetn = KEY[0];
    assign plot = 1'b1;

    reg [nX-1:0] x_add;     // used when displaying MIF from memory
    reg [nY-1:0] y_add;     // used when displaying MIF from memory
    wire [Mn-1:0] address;  // used when displaying MIF from memory
    wire [8:0] MIF_color;  // used when displaying MIF from memory

    always @(posedge CLOCK_50)
        if(Resetn == 0) begin       // wait until all colors have been drawn once
            x_add <= 'b0;
            y_add <= 'b0;
        end
        else begin                  // generate all VGA (x,y) addresses
            if (x_add < COLS)
                x_add <= x_add + 'b1;
            else
            if (y_add < ROWS) begin
                y_add <= y_add + 'b1;
                x_add <= 'b0;
            end
        end
    
    assign HEX0 = 7'b1111111;
    assign HEX1 = 7'b1111111;
    assign HEX2 = 7'b1111111;
    assign HEX3 = 7'b1111111;
    assign HEX4 = 7'b1111111;
    assign HEX5 = 7'b1111111;

    // ------------------------------------------------------
    // BALL LOGIC
    // ------------------------------------------------------
    localparam BALL_X = 160;
    localparam BALL_Y = 40;
    localparam signed [3:0] R = 3; // radius -> box is (2R+1) x (2R+1) = 7x7
    localparam [23:0] BALL_COLOR = 24'hFFFFF0;

    localparam BG = 2'd0, BALL = 2'd1, DONE = 2'd2;
    reg [1:0] state;

    reg [2:0] bx, by; // ball box counters

    always @(posedge CLOCK_50) begin
        if (Resetn == 0) begin
            state <= BG;
            x_add <= 'b0;
            y_add <= 'b0;
            bx <= 3'd0;
            by <= 3'd0;
        end
        else
            case (state)
                BG: begin
                    if (x_add == COLS-1) begin
                        x_add <= 'b0;
                        if (y_add == ROWS-1)
                            state <= BALL;
                        else
                            y_add <= y_add + 1'b1;
                    end
                    else
                        x_add <= x_add + 1'b1;
                end

                BALL: begin
                    if (bx == 2*R) begin
                        bx <= 3'd0;
                        if (by == 2*R)
                            state <= DONE;
                        else
                            by <= by + 1'b1;
                    end
                    else
                        bx <= bx + 1'b1;
                end

                default: state <= DONE;
            endcase
    end

    // translate (x,y) to a memory address
    address_translator U1 (x_add, y_add, address);
        defparam U1.nX = nX;
        defparam U1.nY = nY;
        defparam U1.Mn = Mn;

    // instantiate the video memory
    object_mem U2 (address, CLOCK_50, MIF_color);
        defparam U2.n = 9;
        defparam U2.Mn = Mn;
        defparam U2.INIT_FILE = "roulette_320_9.mif";
    
    wire [23:0] bg_color = {{MIF_color[8:6], MIF_color[8:6], MIF_color[8:7]}, // R
                            {MIF_color[5:3], MIF_color[5:3], MIF_color[5:4]}, // G
                            {MIF_color[2:0], MIF_color[2:0], MIF_color[2:0]} // B
                            };

    wire [nX-1:0] ball_x = BALL_X - R + bx;
    wire [nY-1:0] ball_y = BALL_Y - R + by;

    wire signed [3:0] dx = $signed({1'b0, bx}) - R;
    wire signed [3:0] dy = $signed({1'b0, by}) - R;
    wire [5:0] d2 = dx*dx + dy*dy;
    wire inside = (d2 <= R*R);

    // ------------------------------------------------------
    // END OF BALL LOGIC

    // display either individual colors, or the MIF rainbow of colors. The MIF has 12-bit
    // colors, so these are converted to 24-bit colors
    // Depending on the state, the VGA colour output will either be from the background
    // stored in memory or from the ball
    assign VGA_X = (state == BG) ? x_add : ball_x;
    assign VGA_Y = (state == BG) ? y_add : ball_y;
    assign VGA_COLOR = (state == BG) ? {{MIF_color[8:6], MIF_color[8:6], MIF_color[8:7]},   // R
                        {MIF_color[5:3], MIF_color[5:3], MIF_color[5:4]},   // G
                        {MIF_color[2:0], MIF_color[2:0], MIF_color[2:1]}}  // B
                        : BALL_COLOR;
    assign plot = (state == BG) | ((state == BALL) & inside);
endmodule

module hex7seg (hex, display);
    input wire [3:0] hex;
    output reg [6:0] display;

    /*
     *       0  
     *      ---  
     *     |   |
     *    5|   |1
     *     | 6 |
     *      ---  
     *     |   |
     *    4|   |2
     *     |   |
     *      ---  
     *       3  
     */
    always @ (hex)
        case (hex)
            4'h0: display = 7'b1000000;
            4'h1: display = 7'b1111001;
            4'h2: display = 7'b0100100;
            4'h3: display = 7'b0110000;
            4'h4: display = 7'b0011001;
            4'h5: display = 7'b0010010;
            4'h6: display = 7'b0000010;
            4'h7: display = 7'b1111000;
            4'h8: display = 7'b0000000;
            4'h9: display = 7'b0011000;
            4'hA: display = 7'b0001000;
            4'hB: display = 7'b0000011;
            4'hC: display = 7'b1000110;
            4'hD: display = 7'b0100001;
            4'hE: display = 7'b0000110;
            4'hF: display = 7'b0001110;
        endcase
endmodule

/* This module converts an (x,y) coordinate into a memory address.
 * The output of the module depends on the resolution.
 */
module address_translator(x, y, mem_address);

    parameter nX = 9, nY = 8, Mn = 17;  // default bit widths
    
	input wire [nX-1:0] x; 
	input wire [nY-1:0] y;	
	output wire [Mn-1:0] mem_address;
	
	/* The basic formula is address = y*WIDTH + x;
	 * For 320x240 resolution we can write 320 as (256 + 64). Memory address becomes
	 * (y*256) + (y*64) + x;
	 * This simplifies multiplication a simple shift and add operation.
	 * A leading 0 bit is added to each operand to ensure that they are treated as unsigned
	 * inputs. By default the use a '+' operator will generate a signed adder.
	 * Similarly, for 160x120 resolution we write 160 as 128+32.
     * For 640 we use 512 + 128
	 */
    assign mem_address = {1'b0, y, {nY{1'b0}}} + {1'b0, y, {nY-2{1'b0}}} + {1'b0, x};
    
endmodule
