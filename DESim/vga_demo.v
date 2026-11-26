// Copyright (c) 2020 FPGAcademy
// Please see license at https://github.com/fpgacademy/DESim

`timescale 1ns / 1ns
`default_nettype none

`include "resolution.v"

module vga_demo (CLOCK_50, SW, KEY, HEX5, HEX4, HEX3, HEX2, HEX1, HEX0, VGA_X, VGA_Y, VGA_COLOR, plot, stop_number, land_number, start_spin);
    // ------------------------------------------------------
    // I/O DECLARATIONS
    // ------------------------------------------------------
    parameter nX = `ifdef VGA_640_480 10 `elsif VGA_320_240 9 `else 8 `endif ; // VGA x bitwidth
    parameter nY = nX - 1;

    // Number of columns and rows in the video memory
    parameter COLS = `ifdef VGA_640_480 640 `elsif VGA_320_240 320 `else 160 `endif ;
    parameter ROWS = `ifdef VGA_640_480 480 `elsif VGA_320_240 240 `else 120 `endif ;
    // Number of address bits on the video memory
    parameter Mn =   `ifdef VGA_640_480 19  `elsif VGA_320_240 17  `else 15  `endif ;

    input wire CLOCK_50;            // DE-series board 50 MHz Clock
    input wire [9:0] SW;
    input wire [3:0] KEY;           // push buttons
    output wire [5:0] stop_number;  // set from SW[5:0] below, so it is an output
    input wire start_spin;
    output wire [6:0] HEX5, HEX4, HEX3, HEX2, HEX1, HEX0;   // 7-segment displays
    output wire [nX-1:0] VGA_X;     // VGA column
    output wire [nY-1:0] VGA_Y;     // VGA row
    output wire [23:0] VGA_COLOR;   // VGA pixel colour (24-bit color)
    output wire plot;               // Pixel is drawn plot = 1
    output wire [5:0] land_number;

    wire Resetn;                    // active-low reset
    assign Resetn = KEY[0];

    reg [nX-1:0] x_add;     // used when displaying MIF from memory
    reg [nY-1:0] y_add;     // used when displaying MIF from memory
    wire [Mn-1:0] address;  // used when displaying MIF from memory
    wire [8:0] MIF_color;  // used when displaying MIF from memory
    wire [3:0] num_tens;
    wire [3:0] num_ones;

    // ------------------------------------------------------

    reg [1:0] draw_state;
    reg [1:0] ani_state;
    
    hex7seg H0 ({2'b0, draw_state}, HEX0);
    hex7seg H1 ({2'b0, ani_state}, HEX1);
    hex7seg H3 (num_ones, HEX3);
    hex7seg H4 (num_tens, HEX4);

    assign HEX2 = 7'b1111111;
    assign stop_number = SW[5:0];
    bin6_to_bcd B1 (stop_number, num_tens, num_ones);


    // Ball animation variable declarations
    reg [7:0] angle = 8'b0;
    assign land_number = angle_to_num(angle);   // moved below the declaration of angle
    wire signed [7:0] radius = 7'd100;
    wire [7:0] angle_cos = angle + 8'd64;      // Add 90-degrees to get cos
    wire signed [9:0] s = sin_lut(angle);        // sin * 256
    wire signed [9:0] c = sin_lut(angle_cos);    // cos * 256
    wire signed [9:0] shift_x = (radius * c) / 256;
    wire signed [9:0] shift_y = (radius * s) / 256;

    // ------------------------------------------------------
    // BALL DRAW
    // ------------------------------------------------------
    localparam BALL_X = 160; // Default centre of ball X
    localparam BALL_Y = 120; // Default centre of ball Y
    localparam signed [3:0] R_ball = 3; // radius -> box is (2R+1) x (2R+1) = 7x7
    localparam [23:0] BALL_COLOR = 24'hFFFFF0;

    localparam BG = 2'd0, BALL = 2'd1, ERASE = 2'd2, DONE = 2'd3;
    localparam IDLE = 2'd0, DRAW = 2'd1; 

    reg [2:0] bx, by; // ball box counters


    always @(posedge CLOCK_50) begin
        if (Resetn == 0) begin
            draw_state <= BG;
            x_add <= 'b0;
            y_add <= 'b0;
            bx <= 3'd0;
            by <= 3'd0;
        end
        else
            case (draw_state)
                BG: begin
                    if (x_add == COLS-1) begin
                        x_add <= 'b0;
                        if (y_add == ROWS-1)
                            draw_state <= BALL;
                        else
                            y_add <= y_add + 1'b1;
                    end
                    else
                        x_add <= x_add + 1'b1;
                end

                BALL: begin
                    if (bx == 2*R_ball) begin
                        bx <= 3'd0;
                        if (by == 2*R_ball) begin
                            by <= 'b0;
                            if (ani_state == IDLE)
                                draw_state <= DONE;
                            else 
                                draw_state <= ERASE;
                        end
                        else
                            by <= by + 1'b1;
                    end
                    else
                        bx <= bx + 1'b1;
                end

                ERASE: begin
                    if (bx == 2*R_ball) begin
                        bx <= 3'd0;
                        if (by == 2*R_ball) begin
                            by <= 'b0;
                            draw_state <= BALL;
                        end
                        else by <= by + 1'b1;
                    end
                    else
                        bx <= bx + 1'b1;
                end

                DONE:
                    if (ani_state == DRAW)
                        draw_state <= ERASE;

                default: draw_state <= DONE;
            endcase
    end
    
    wire [nX-1:0] ball_x = BALL_X - R_ball + bx + shift_x;
    wire [nY-1:0] ball_y = BALL_Y - R_ball + by + shift_y;

    wire signed [3:0] dx = $signed({1'b0, bx}) - R_ball;
    wire signed [3:0] dy = $signed({1'b0, by}) - R_ball;
    wire [5:0] d2 = dx*dx + dy*dy;
    wire inside = (d2 <= R_ball*R_ball);

    // translate (x,y) to a memory address
    address_translator U1 ((draw_state == ERASE) ? ball_x : x_add,
                           (draw_state == ERASE) ? ball_y : y_add,
                           address);
        defparam U1.nX = nX;
        defparam U1.nY = nY;
        defparam U1.Mn = Mn;

    // instantiate the video memory
    object_mem U2 (address, CLOCK_50, MIF_color);
        defparam U2.n = 9;
        defparam U2.Mn = Mn;
        defparam U2.INIT_FILE = "roulette_320_9.mif";

    // Delay position and plot by one clock to line up with the ROM output
    reg [nX-1:0] x_d;
    reg [nY-1:0] y_d;
    reg          plot_d;
    reg          rom_d; 

    always @(posedge CLOCK_50) begin
        x_d    <= (draw_state == BG) ? x_add : ball_x;
        y_d    <= (draw_state == BG) ? y_add : ball_y;
        plot_d <= (Resetn == 0) ? 1'b0 :
                  (draw_state == BG) | ((draw_state == BALL || draw_state == ERASE) & inside);
        rom_d  <= (draw_state == BG || draw_state == ERASE);
    end

    // Depending on the draw_state, the VGA colour output will either be from the background
    // stored in memory or from the ball
    assign VGA_X     = x_d;
    assign VGA_Y     = y_d;
    assign plot      = plot_d;
    assign VGA_COLOR = rom_d ? {{MIF_color[8:6], MIF_color[8:6], MIF_color[8:7]},   // R
                                {MIF_color[5:3], MIF_color[5:3], MIF_color[5:4]},   // G
                                {MIF_color[2:0], MIF_color[2:0], MIF_color[2:1]}}  // B
                             : BALL_COLOR;

    // ------------------------------------------------------
    // END OF BALL DRAW
    // ------------------------------------------------------

    // ------------------------------------------------------
    // BALL ANIMATION LOGIC
    // ------------------------------------------------------

    function signed [9:0] sin_lut;      // sin(2*pi*i/256) * 256
        input [7:0] i;
        case (i)
            8'd0: sin_lut = 10'sd0;
            8'd1: sin_lut = 10'sd6;
            8'd2: sin_lut = 10'sd13;
            8'd3: sin_lut = 10'sd19;
            8'd4: sin_lut = 10'sd25;
            8'd5: sin_lut = 10'sd31;
            8'd6: sin_lut = 10'sd38;
            8'd7: sin_lut = 10'sd44;
            8'd8: sin_lut = 10'sd50;
            8'd9: sin_lut = 10'sd56;
            8'd10: sin_lut = 10'sd62;
            8'd11: sin_lut = 10'sd68;
            8'd12: sin_lut = 10'sd74;
            8'd13: sin_lut = 10'sd80;
            8'd14: sin_lut = 10'sd86;
            8'd15: sin_lut = 10'sd92;
            8'd16: sin_lut = 10'sd98;
            8'd17: sin_lut = 10'sd104;
            8'd18: sin_lut = 10'sd109;
            8'd19: sin_lut = 10'sd115;
            8'd20: sin_lut = 10'sd121;
            8'd21: sin_lut = 10'sd126;
            8'd22: sin_lut = 10'sd132;
            8'd23: sin_lut = 10'sd137;
            8'd24: sin_lut = 10'sd142;
            8'd25: sin_lut = 10'sd147;
            8'd26: sin_lut = 10'sd152;
            8'd27: sin_lut = 10'sd157;
            8'd28: sin_lut = 10'sd162;
            8'd29: sin_lut = 10'sd167;
            8'd30: sin_lut = 10'sd172;
            8'd31: sin_lut = 10'sd177;
            8'd32: sin_lut = 10'sd181;
            8'd33: sin_lut = 10'sd185;
            8'd34: sin_lut = 10'sd190;
            8'd35: sin_lut = 10'sd194;
            8'd36: sin_lut = 10'sd198;
            8'd37: sin_lut = 10'sd202;
            8'd38: sin_lut = 10'sd206;
            8'd39: sin_lut = 10'sd209;
            8'd40: sin_lut = 10'sd213;
            8'd41: sin_lut = 10'sd216;
            8'd42: sin_lut = 10'sd220;
            8'd43: sin_lut = 10'sd223;
            8'd44: sin_lut = 10'sd226;
            8'd45: sin_lut = 10'sd229;
            8'd46: sin_lut = 10'sd231;
            8'd47: sin_lut = 10'sd234;
            8'd48: sin_lut = 10'sd237;
            8'd49: sin_lut = 10'sd239;
            8'd50: sin_lut = 10'sd241;
            8'd51: sin_lut = 10'sd243;
            8'd52: sin_lut = 10'sd245;
            8'd53: sin_lut = 10'sd247;
            8'd54: sin_lut = 10'sd248;
            8'd55: sin_lut = 10'sd250;
            8'd56: sin_lut = 10'sd251;
            8'd57: sin_lut = 10'sd252;
            8'd58: sin_lut = 10'sd253;
            8'd59: sin_lut = 10'sd254;
            8'd60: sin_lut = 10'sd255;
            8'd61: sin_lut = 10'sd255;
            8'd62: sin_lut = 10'sd256;
            8'd63: sin_lut = 10'sd256;
            8'd64: sin_lut = 10'sd256;
            8'd65: sin_lut = 10'sd256;
            8'd66: sin_lut = 10'sd256;
            8'd67: sin_lut = 10'sd255;
            8'd68: sin_lut = 10'sd255;
            8'd69: sin_lut = 10'sd254;
            8'd70: sin_lut = 10'sd253;
            8'd71: sin_lut = 10'sd252;
            8'd72: sin_lut = 10'sd251;
            8'd73: sin_lut = 10'sd250;
            8'd74: sin_lut = 10'sd248;
            8'd75: sin_lut = 10'sd247;
            8'd76: sin_lut = 10'sd245;
            8'd77: sin_lut = 10'sd243;
            8'd78: sin_lut = 10'sd241;
            8'd79: sin_lut = 10'sd239;
            8'd80: sin_lut = 10'sd237;
            8'd81: sin_lut = 10'sd234;
            8'd82: sin_lut = 10'sd231;
            8'd83: sin_lut = 10'sd229;
            8'd84: sin_lut = 10'sd226;
            8'd85: sin_lut = 10'sd223;
            8'd86: sin_lut = 10'sd220;
            8'd87: sin_lut = 10'sd216;
            8'd88: sin_lut = 10'sd213;
            8'd89: sin_lut = 10'sd209;
            8'd90: sin_lut = 10'sd206;
            8'd91: sin_lut = 10'sd202;
            8'd92: sin_lut = 10'sd198;
            8'd93: sin_lut = 10'sd194;
            8'd94: sin_lut = 10'sd190;
            8'd95: sin_lut = 10'sd185;
            8'd96: sin_lut = 10'sd181;
            8'd97: sin_lut = 10'sd177;
            8'd98: sin_lut = 10'sd172;
            8'd99: sin_lut = 10'sd167;
            8'd100: sin_lut = 10'sd162;
            8'd101: sin_lut = 10'sd157;
            8'd102: sin_lut = 10'sd152;
            8'd103: sin_lut = 10'sd147;
            8'd104: sin_lut = 10'sd142;
            8'd105: sin_lut = 10'sd137;
            8'd106: sin_lut = 10'sd132;
            8'd107: sin_lut = 10'sd126;
            8'd108: sin_lut = 10'sd121;
            8'd109: sin_lut = 10'sd115;
            8'd110: sin_lut = 10'sd109;
            8'd111: sin_lut = 10'sd104;
            8'd112: sin_lut = 10'sd98;
            8'd113: sin_lut = 10'sd92;
            8'd114: sin_lut = 10'sd86;
            8'd115: sin_lut = 10'sd80;
            8'd116: sin_lut = 10'sd74;
            8'd117: sin_lut = 10'sd68;
            8'd118: sin_lut = 10'sd62;
            8'd119: sin_lut = 10'sd56;
            8'd120: sin_lut = 10'sd50;
            8'd121: sin_lut = 10'sd44;
            8'd122: sin_lut = 10'sd38;
            8'd123: sin_lut = 10'sd31;
            8'd124: sin_lut = 10'sd25;
            8'd125: sin_lut = 10'sd19;
            8'd126: sin_lut = 10'sd13;
            8'd127: sin_lut = 10'sd6;
            8'd128: sin_lut = 10'sd0;
            8'd129: sin_lut = -10'sd6;
            8'd130: sin_lut = -10'sd13;
            8'd131: sin_lut = -10'sd19;
            8'd132: sin_lut = -10'sd25;
            8'd133: sin_lut = -10'sd31;
            8'd134: sin_lut = -10'sd38;
            8'd135: sin_lut = -10'sd44;
            8'd136: sin_lut = -10'sd50;
            8'd137: sin_lut = -10'sd56;
            8'd138: sin_lut = -10'sd62;
            8'd139: sin_lut = -10'sd68;
            8'd140: sin_lut = -10'sd74;
            8'd141: sin_lut = -10'sd80;
            8'd142: sin_lut = -10'sd86;
            8'd143: sin_lut = -10'sd92;
            8'd144: sin_lut = -10'sd98;
            8'd145: sin_lut = -10'sd104;
            8'd146: sin_lut = -10'sd109;
            8'd147: sin_lut = -10'sd115;
            8'd148: sin_lut = -10'sd121;
            8'd149: sin_lut = -10'sd126;
            8'd150: sin_lut = -10'sd132;
            8'd151: sin_lut = -10'sd137;
            8'd152: sin_lut = -10'sd142;
            8'd153: sin_lut = -10'sd147;
            8'd154: sin_lut = -10'sd152;
            8'd155: sin_lut = -10'sd157;
            8'd156: sin_lut = -10'sd162;
            8'd157: sin_lut = -10'sd167;
            8'd158: sin_lut = -10'sd172;
            8'd159: sin_lut = -10'sd177;
            8'd160: sin_lut = -10'sd181;
            8'd161: sin_lut = -10'sd185;
            8'd162: sin_lut = -10'sd190;
            8'd163: sin_lut = -10'sd194;
            8'd164: sin_lut = -10'sd198;
            8'd165: sin_lut = -10'sd202;
            8'd166: sin_lut = -10'sd206;
            8'd167: sin_lut = -10'sd209;
            8'd168: sin_lut = -10'sd213;
            8'd169: sin_lut = -10'sd216;
            8'd170: sin_lut = -10'sd220;
            8'd171: sin_lut = -10'sd223;
            8'd172: sin_lut = -10'sd226;
            8'd173: sin_lut = -10'sd229;
            8'd174: sin_lut = -10'sd231;
            8'd175: sin_lut = -10'sd234;
            8'd176: sin_lut = -10'sd237;
            8'd177: sin_lut = -10'sd239;
            8'd178: sin_lut = -10'sd241;
            8'd179: sin_lut = -10'sd243;
            8'd180: sin_lut = -10'sd245;
            8'd181: sin_lut = -10'sd247;
            8'd182: sin_lut = -10'sd248;
            8'd183: sin_lut = -10'sd250;
            8'd184: sin_lut = -10'sd251;
            8'd185: sin_lut = -10'sd252;
            8'd186: sin_lut = -10'sd253;
            8'd187: sin_lut = -10'sd254;
            8'd188: sin_lut = -10'sd255;
            8'd189: sin_lut = -10'sd255;
            8'd190: sin_lut = -10'sd256;
            8'd191: sin_lut = -10'sd256;
            8'd192: sin_lut = -10'sd256;
            8'd193: sin_lut = -10'sd256;
            8'd194: sin_lut = -10'sd256;
            8'd195: sin_lut = -10'sd255;
            8'd196: sin_lut = -10'sd255;
            8'd197: sin_lut = -10'sd254;
            8'd198: sin_lut = -10'sd253;
            8'd199: sin_lut = -10'sd252;
            8'd200: sin_lut = -10'sd251;
            8'd201: sin_lut = -10'sd250;
            8'd202: sin_lut = -10'sd248;
            8'd203: sin_lut = -10'sd247;
            8'd204: sin_lut = -10'sd245;
            8'd205: sin_lut = -10'sd243;
            8'd206: sin_lut = -10'sd241;
            8'd207: sin_lut = -10'sd239;
            8'd208: sin_lut = -10'sd237;
            8'd209: sin_lut = -10'sd234;
            8'd210: sin_lut = -10'sd231;
            8'd211: sin_lut = -10'sd229;
            8'd212: sin_lut = -10'sd226;
            8'd213: sin_lut = -10'sd223;
            8'd214: sin_lut = -10'sd220;
            8'd215: sin_lut = -10'sd216;
            8'd216: sin_lut = -10'sd213;
            8'd217: sin_lut = -10'sd209;
            8'd218: sin_lut = -10'sd206;
            8'd219: sin_lut = -10'sd202;
            8'd220: sin_lut = -10'sd198;
            8'd221: sin_lut = -10'sd194;
            8'd222: sin_lut = -10'sd190;
            8'd223: sin_lut = -10'sd185;
            8'd224: sin_lut = -10'sd181;
            8'd225: sin_lut = -10'sd177;
            8'd226: sin_lut = -10'sd172;
            8'd227: sin_lut = -10'sd167;
            8'd228: sin_lut = -10'sd162;
            8'd229: sin_lut = -10'sd157;
            8'd230: sin_lut = -10'sd152;
            8'd231: sin_lut = -10'sd147;
            8'd232: sin_lut = -10'sd142;
            8'd233: sin_lut = -10'sd137;
            8'd234: sin_lut = -10'sd132;
            8'd235: sin_lut = -10'sd126;
            8'd236: sin_lut = -10'sd121;
            8'd237: sin_lut = -10'sd115;
            8'd238: sin_lut = -10'sd109;
            8'd239: sin_lut = -10'sd104;
            8'd240: sin_lut = -10'sd98;
            8'd241: sin_lut = -10'sd92;
            8'd242: sin_lut = -10'sd86;
            8'd243: sin_lut = -10'sd80;
            8'd244: sin_lut = -10'sd74;
            8'd245: sin_lut = -10'sd68;
            8'd246: sin_lut = -10'sd62;
            8'd247: sin_lut = -10'sd56;
            8'd248: sin_lut = -10'sd50;
            8'd249: sin_lut = -10'sd44;
            8'd250: sin_lut = -10'sd38;
            8'd251: sin_lut = -10'sd31;
            8'd252: sin_lut = -10'sd25;
            8'd253: sin_lut = -10'sd19;
            8'd254: sin_lut = -10'sd13;
            8'd255: sin_lut = -10'sd6;
        endcase
    endfunction
    
    function [5:0] angle_to_num;
        input [7:0] i;
        case (i)
            9'd0: angle_to_num = 6'd34;
            9'd1: angle_to_num = 6'd34;
            9'd2: angle_to_num = 6'd34;
            9'd3: angle_to_num = 6'd34;
            9'd4: angle_to_num = 6'd6;
            9'd5: angle_to_num = 6'd6;
            9'd6: angle_to_num = 6'd6;
            9'd7: angle_to_num = 6'd6;
            9'd8: angle_to_num = 6'd6;
            9'd9: angle_to_num = 6'd6;
            9'd10: angle_to_num = 6'd6;
            9'd11: angle_to_num = 6'd27;
            9'd12: angle_to_num = 6'd27;
            9'd13: angle_to_num = 6'd27;
            9'd14: angle_to_num = 6'd27;
            9'd15: angle_to_num = 6'd27;
            9'd16: angle_to_num = 6'd27;
            9'd17: angle_to_num = 6'd27;
            9'd18: angle_to_num = 6'd13;
            9'd19: angle_to_num = 6'd13;
            9'd20: angle_to_num = 6'd13;
            9'd21: angle_to_num = 6'd13;
            9'd22: angle_to_num = 6'd13;
            9'd23: angle_to_num = 6'd13;
            9'd24: angle_to_num = 6'd13;
            9'd25: angle_to_num = 6'd36;
            9'd26: angle_to_num = 6'd36;
            9'd27: angle_to_num = 6'd36;
            9'd28: angle_to_num = 6'd36;
            9'd29: angle_to_num = 6'd36;
            9'd30: angle_to_num = 6'd36;
            9'd31: angle_to_num = 6'd36;
            9'd32: angle_to_num = 6'd11;
            9'd33: angle_to_num = 6'd11;
            9'd34: angle_to_num = 6'd11;
            9'd35: angle_to_num = 6'd11;
            9'd36: angle_to_num = 6'd11;
            9'd37: angle_to_num = 6'd11;
            9'd38: angle_to_num = 6'd11;
            9'd39: angle_to_num = 6'd30;
            9'd40: angle_to_num = 6'd30;
            9'd41: angle_to_num = 6'd30;
            9'd42: angle_to_num = 6'd30;
            9'd43: angle_to_num = 6'd30;
            9'd44: angle_to_num = 6'd30;
            9'd45: angle_to_num = 6'd8;
            9'd46: angle_to_num = 6'd8;
            9'd47: angle_to_num = 6'd8;
            9'd48: angle_to_num = 6'd8;
            9'd49: angle_to_num = 6'd8;
            9'd50: angle_to_num = 6'd8;
            9'd51: angle_to_num = 6'd8;
            9'd52: angle_to_num = 6'd23;
            9'd53: angle_to_num = 6'd23;
            9'd54: angle_to_num = 6'd23;
            9'd55: angle_to_num = 6'd23;
            9'd56: angle_to_num = 6'd23;
            9'd57: angle_to_num = 6'd23;
            9'd58: angle_to_num = 6'd23;
            9'd59: angle_to_num = 6'd10;
            9'd60: angle_to_num = 6'd10;
            9'd61: angle_to_num = 6'd10;
            9'd62: angle_to_num = 6'd10;
            9'd63: angle_to_num = 6'd10;
            9'd64: angle_to_num = 6'd10;
            9'd65: angle_to_num = 6'd10;
            9'd66: angle_to_num = 6'd5;
            9'd67: angle_to_num = 6'd5;
            9'd68: angle_to_num = 6'd5;
            9'd69: angle_to_num = 6'd5;
            9'd70: angle_to_num = 6'd5;
            9'd71: angle_to_num = 6'd5;
            9'd72: angle_to_num = 6'd5;
            9'd73: angle_to_num = 6'd24;
            9'd74: angle_to_num = 6'd24;
            9'd75: angle_to_num = 6'd24;
            9'd76: angle_to_num = 6'd24;
            9'd77: angle_to_num = 6'd24;
            9'd78: angle_to_num = 6'd24;
            9'd79: angle_to_num = 6'd24;
            9'd80: angle_to_num = 6'd16;
            9'd81: angle_to_num = 6'd16;
            9'd82: angle_to_num = 6'd16;
            9'd83: angle_to_num = 6'd16;
            9'd84: angle_to_num = 6'd16;
            9'd85: angle_to_num = 6'd16;
            9'd86: angle_to_num = 6'd16;
            9'd87: angle_to_num = 6'd33;
            9'd88: angle_to_num = 6'd33;
            9'd89: angle_to_num = 6'd33;
            9'd90: angle_to_num = 6'd33;
            9'd91: angle_to_num = 6'd33;
            9'd92: angle_to_num = 6'd33;
            9'd93: angle_to_num = 6'd33;
            9'd94: angle_to_num = 6'd1;
            9'd95: angle_to_num = 6'd1;
            9'd96: angle_to_num = 6'd1;
            9'd97: angle_to_num = 6'd1;
            9'd98: angle_to_num = 6'd1;
            9'd99: angle_to_num = 6'd1;
            9'd100: angle_to_num = 6'd1;
            9'd101: angle_to_num = 6'd20;
            9'd102: angle_to_num = 6'd20;
            9'd103: angle_to_num = 6'd20;
            9'd104: angle_to_num = 6'd20;
            9'd105: angle_to_num = 6'd20;
            9'd106: angle_to_num = 6'd20;
            9'd107: angle_to_num = 6'd20;
            9'd108: angle_to_num = 6'd14;
            9'd109: angle_to_num = 6'd14;
            9'd110: angle_to_num = 6'd14;
            9'd111: angle_to_num = 6'd14;
            9'd112: angle_to_num = 6'd14;
            9'd113: angle_to_num = 6'd14;
            9'd114: angle_to_num = 6'd14;
            9'd115: angle_to_num = 6'd31;
            9'd116: angle_to_num = 6'd31;
            9'd117: angle_to_num = 6'd31;
            9'd118: angle_to_num = 6'd31;
            9'd119: angle_to_num = 6'd31;
            9'd120: angle_to_num = 6'd31;
            9'd121: angle_to_num = 6'd31;
            9'd122: angle_to_num = 6'd9;
            9'd123: angle_to_num = 6'd9;
            9'd124: angle_to_num = 6'd9;
            9'd125: angle_to_num = 6'd9;
            9'd126: angle_to_num = 6'd9;
            9'd127: angle_to_num = 6'd9;
            9'd128: angle_to_num = 6'd9;
            9'd129: angle_to_num = 6'd22;
            9'd130: angle_to_num = 6'd22;
            9'd131: angle_to_num = 6'd22;
            9'd132: angle_to_num = 6'd22;
            9'd133: angle_to_num = 6'd22;
            9'd134: angle_to_num = 6'd22;
            9'd135: angle_to_num = 6'd18;
            9'd136: angle_to_num = 6'd18;
            9'd137: angle_to_num = 6'd18;
            9'd138: angle_to_num = 6'd18;
            9'd139: angle_to_num = 6'd18;
            9'd140: angle_to_num = 6'd18;
            9'd141: angle_to_num = 6'd18;
            9'd142: angle_to_num = 6'd29;
            9'd143: angle_to_num = 6'd29;
            9'd144: angle_to_num = 6'd29;
            9'd145: angle_to_num = 6'd29;
            9'd146: angle_to_num = 6'd29;
            9'd147: angle_to_num = 6'd29;
            9'd148: angle_to_num = 6'd29;
            9'd149: angle_to_num = 6'd7;
            9'd150: angle_to_num = 6'd7;
            9'd151: angle_to_num = 6'd7;
            9'd152: angle_to_num = 6'd7;
            9'd153: angle_to_num = 6'd7;
            9'd154: angle_to_num = 6'd7;
            9'd155: angle_to_num = 6'd7;
            9'd156: angle_to_num = 6'd28;
            9'd157: angle_to_num = 6'd28;
            9'd158: angle_to_num = 6'd28;
            9'd159: angle_to_num = 6'd28;
            9'd160: angle_to_num = 6'd28;
            9'd161: angle_to_num = 6'd28;
            9'd162: angle_to_num = 6'd28;
            9'd163: angle_to_num = 6'd12;
            9'd164: angle_to_num = 6'd12;
            9'd165: angle_to_num = 6'd12;
            9'd166: angle_to_num = 6'd12;
            9'd167: angle_to_num = 6'd12;
            9'd168: angle_to_num = 6'd12;
            9'd169: angle_to_num = 6'd12;
            9'd170: angle_to_num = 6'd35;
            9'd171: angle_to_num = 6'd35;
            9'd172: angle_to_num = 6'd35;
            9'd173: angle_to_num = 6'd35;
            9'd174: angle_to_num = 6'd35;
            9'd175: angle_to_num = 6'd35;
            9'd176: angle_to_num = 6'd35;
            9'd177: angle_to_num = 6'd3;
            9'd178: angle_to_num = 6'd3;
            9'd179: angle_to_num = 6'd3;
            9'd180: angle_to_num = 6'd3;
            9'd181: angle_to_num = 6'd3;
            9'd182: angle_to_num = 6'd3;
            9'd183: angle_to_num = 6'd3;
            9'd184: angle_to_num = 6'd26;
            9'd185: angle_to_num = 6'd26;
            9'd186: angle_to_num = 6'd26;
            9'd187: angle_to_num = 6'd26;
            9'd188: angle_to_num = 6'd26;
            9'd189: angle_to_num = 6'd26;
            9'd190: angle_to_num = 6'd26;
            9'd191: angle_to_num = 6'd0;
            9'd192: angle_to_num = 6'd0;
            9'd193: angle_to_num = 6'd0;
            9'd194: angle_to_num = 6'd0;
            9'd195: angle_to_num = 6'd0;
            9'd196: angle_to_num = 6'd0;
            9'd197: angle_to_num = 6'd0;
            9'd198: angle_to_num = 6'd32;
            9'd199: angle_to_num = 6'd32;
            9'd200: angle_to_num = 6'd32;
            9'd201: angle_to_num = 6'd32;
            9'd202: angle_to_num = 6'd32;
            9'd203: angle_to_num = 6'd32;
            9'd204: angle_to_num = 6'd32;
            9'd205: angle_to_num = 6'd15;
            9'd206: angle_to_num = 6'd15;
            9'd207: angle_to_num = 6'd15;
            9'd208: angle_to_num = 6'd15;
            9'd209: angle_to_num = 6'd15;
            9'd210: angle_to_num = 6'd15;
            9'd211: angle_to_num = 6'd15;
            9'd212: angle_to_num = 6'd19;
            9'd213: angle_to_num = 6'd19;
            9'd214: angle_to_num = 6'd19;
            9'd215: angle_to_num = 6'd19;
            9'd216: angle_to_num = 6'd19;
            9'd217: angle_to_num = 6'd19;
            9'd218: angle_to_num = 6'd4;
            9'd219: angle_to_num = 6'd4;
            9'd220: angle_to_num = 6'd4;
            9'd221: angle_to_num = 6'd4;
            9'd222: angle_to_num = 6'd4;
            9'd223: angle_to_num = 6'd4;
            9'd224: angle_to_num = 6'd4;
            9'd225: angle_to_num = 6'd21;
            9'd226: angle_to_num = 6'd21;
            9'd227: angle_to_num = 6'd21;
            9'd228: angle_to_num = 6'd21;
            9'd229: angle_to_num = 6'd21;
            9'd230: angle_to_num = 6'd21;
            9'd231: angle_to_num = 6'd21;
            9'd232: angle_to_num = 6'd2;
            9'd233: angle_to_num = 6'd2;
            9'd234: angle_to_num = 6'd2;
            9'd235: angle_to_num = 6'd2;
            9'd236: angle_to_num = 6'd2;
            9'd237: angle_to_num = 6'd2;
            9'd238: angle_to_num = 6'd2;
            9'd239: angle_to_num = 6'd25;
            9'd240: angle_to_num = 6'd25;
            9'd241: angle_to_num = 6'd25;
            9'd242: angle_to_num = 6'd25;
            9'd243: angle_to_num = 6'd25;
            9'd244: angle_to_num = 6'd25;
            9'd245: angle_to_num = 6'd25;
            9'd246: angle_to_num = 6'd17;
            9'd247: angle_to_num = 6'd17;
            9'd248: angle_to_num = 6'd17;
            9'd249: angle_to_num = 6'd17;
            9'd250: angle_to_num = 6'd17;
            9'd251: angle_to_num = 6'd17;
            9'd252: angle_to_num = 6'd17;
            9'd253: angle_to_num = 6'd34;
            9'd254: angle_to_num = 6'd34;
            9'd255: angle_to_num = 6'd34;
        endcase
    endfunction

    function [8:0] num_to_angle;
        input [7:0] i;
        case (i)
            6'd34: num_to_angle = 9'd0;
            6'd6: num_to_angle = 9'd7;
            6'd27: num_to_angle = 9'd14;
            6'd13: num_to_angle = 9'd21;
            6'd36: num_to_angle = 9'd28;
            6'd11: num_to_angle = 9'd35;
            6'd30: num_to_angle = 9'd42;
            6'd8: num_to_angle = 9'd48;
            6'd23: num_to_angle = 9'd55;
            6'd10: num_to_angle = 9'd62;
            6'd5: num_to_angle = 9'd69;
            6'd24: num_to_angle = 9'd76;
            6'd16: num_to_angle = 9'd83;
            6'd33: num_to_angle = 9'd90;
            6'd1: num_to_angle = 9'd97;
            6'd20: num_to_angle = 9'd104;
            6'd14: num_to_angle = 9'd111;
            6'd31: num_to_angle = 9'd118;
            6'd9: num_to_angle = 9'd125;
            6'd22: num_to_angle = 9'd131;
            6'd18: num_to_angle = 9'd138;
            6'd29: num_to_angle = 9'd145;
            6'd7: num_to_angle = 9'd152;
            6'd28: num_to_angle = 9'd159;
            6'd12: num_to_angle = 9'd166;
            6'd35: num_to_angle = 9'd173;
            6'd3: num_to_angle = 9'd180;
            6'd26: num_to_angle = 9'd187;
            6'd0: num_to_angle = 9'd194;
            6'd32: num_to_angle = 9'd201;
            6'd15: num_to_angle = 9'd208;
            6'd19: num_to_angle = 9'd214;
            6'd4: num_to_angle = 9'd221;
            6'd21: num_to_angle = 9'd228;
            6'd2: num_to_angle = 9'd235;
            6'd25: num_to_angle = 9'd242;
            6'd17: num_to_angle = 9'd249;
            default: num_to_angle = 9'd0;
        endcase
    endfunction

    reg [31:0] spin_counter = 0;
    reg [3:0]  revolution_counter = 0;
    reg [8:0]  stop_angle;
    reg [5:0]  jerk_count = 0;                // steps since the last jerk
    parameter SPIN_TICK            = 195312;  // ~1 turn/s at the start (board)
    parameter INITIAL_ACCELERATION = 500;     // tune for the board
    parameter JERK_FACTOR          = 2;
    parameter JERK_STEPS           = 32;      // multiply acceleration every 32 steps
    parameter MAX_ACCELERATION     = 50000;   // cap so it can't overflow
    reg [31:0] speed_adj;
    reg [31:0] acceleration;
    
    hex7seg H5 (revolution_counter, HEX5);

    always @(posedge CLOCK_50) begin
        if (Resetn == 0) begin
            angle <= 8'd191;
            ani_state <= IDLE;
            spin_counter <= 0;
            revolution_counter <= 0;
            speed_adj <= 0;
            acceleration <= INITIAL_ACCELERATION;
            jerk_count <= 0;
        end
        else begin
            case(ani_state)
                IDLE: begin 
                    if (KEY[1] == 0 || start_spin) begin
                        ani_state <= DRAW;
                        spin_counter <= 0;
                        revolution_counter <= 0;
                        speed_adj <= 0;
                        acceleration <= INITIAL_ACCELERATION;
                        jerk_count <= 0;
                    end
                end
                DRAW: begin
                    stop_angle <= num_to_angle(stop_number);

                    if (revolution_counter == 5 && angle == stop_angle) begin
                    // if (speed_adj >= STOP_FACTOR * SPIN_TICK) begin
                        ani_state <= IDLE;
                    end
                    else if (spin_counter == SPIN_TICK + speed_adj && draw_state == ERASE
                       && bx == 2*R_ball && by == 2*R_ball) begin
                        spin_counter <= 0;
                        
                        // ----- Acceleration logic ------
                        speed_adj <= speed_adj + acceleration;
                        
                        if (revolution_counter > 4) begin
                            if (jerk_count == JERK_STEPS - 1) begin
                                jerk_count <= 0;
                                if (acceleration < MAX_ACCELERATION)
                                    acceleration <= acceleration * JERK_FACTOR;
                            end
                            else
                                jerk_count <= jerk_count + 1;
                        end
                        // -------------------------------
                        if (angle == 8'd255) 
                            angle <= 8'b0;
                        else if (angle == 8'd190) begin
                            revolution_counter <= revolution_counter + 1;
                            angle <= angle + 1;
                        end
                        else begin
                            angle <= angle + 1;
                        end
                    end
                    // else if (spin_counter != SPIN_TICK)
                    else if (spin_counter != SPIN_TICK + speed_adj)
                        spin_counter <= spin_counter + 1;
                    
                    if (KEY[2] == 0 && draw_state == ERASE && 
                    bx == 2*R_ball && by == 2*R_ball) begin
                        angle <= 8'd191;
                        ani_state <= IDLE;
                        spin_counter <= 0;
                        revolution_counter <= 0;
                        speed_adj <= 0;
                        acceleration <= INITIAL_ACCELERATION;
                    end

                end

                default: ani_state <= IDLE;
            endcase
        end
    end
    // ----------------------------------------------
endmodule