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
    spin_done,
    // game values shown as text
    saved_name,
    balance,
    result_valid,
    player_won,
    invalid_bet,
    bet_type,
    bet_number,
    wager,
    typing_kind,
    typing_amount,
    typing_number,
    typing_name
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

    input wire [31:0] saved_name;      // 4 ASCII characters
    input wire [31:0] balance;
    input wire result_valid, player_won, invalid_bet;
    input wire [2:0]  bet_type;        // 1 = red, 2 = black, 3 = number
    input wire [5:0]  bet_number;
    input wire [31:0] wager;
    input wire [1:0]  typing_kind;     // 0 = none, 1 = bet amount, 2 = bet number, 3 = name
    input wire [31:0] typing_amount;
    input wire [5:0]  typing_number;
    input wire [31:0] typing_name;     // 4 ASCII characters

    output [6:0] HEX0, HEX1, HEX2, HEX3, HEX4, HEX5;
    output [7:0] VGA_R;
    output [7:0] VGA_G;
    output [7:0] VGA_B;
    output VGA_HS;
    output VGA_VS;
    output VGA_BLANK_N;
    output VGA_SYNC_N;
    output VGA_CLK;

    wire Resetn = KEY[0];

    // ------------------------------------------------------------
    // Pixel sources: ball_draw (b_*) and text_draw (t_*)
    // ------------------------------------------------------------
    wire [COLOR_DEPTH-1:0] b_color, t_color;
    wire [nX-1:0]          b_x, t_x;
    wire [nY-1:0]          b_y, t_y;
    wire                   b_write, t_write;
    wire                   ball_idle;      // ball_draw is in DONE (not drawing)

    // ------------------------------------------------------------
    // Arbitration. The adapter takes one pixel per clock, so the two
    // drawers take turns:
    //  - text may only draw while ball_draw is idle and no spin is running
    //  - a spin request from the game is held (spin_pending) until any text
    //    redraw finishes, then released to ball_draw as a 1-cycle pulse
    //  - a spin request also triggers one text redraw first, so the new
    //    balance and "SPINNING" appear before the ball starts
    // ------------------------------------------------------------
    reg  spin_pending, spin_running;
    reg  refresh_req;                      // a text redraw is wanted
    reg  tbusy;                            // text redraw in progress
    wire spin_go = spin_pending & ~tbusy & ~refresh_req;

    always @(posedge CLOCK_50)
        if (!Resetn) begin
            spin_pending <= 1'b0;
            spin_running <= 1'b0;
        end
        else begin
            if (spinning)       spin_pending <= 1'b1;
            else if (spin_go)   spin_pending <= 1'b0;

            if (spin_go)        spin_running <= 1'b1;
            else if (spin_done) spin_running <= 1'b0;
        end

    // ------------------------------------------------------------
    // Text fields: 8 fields of 7 characters (84 x 16 px each), two per
    // screen corner, outside the ball's path (radius ~103 px around
    // (160,120)). Unused characters are spaces: drawn as background,
    // which also erases what was there before.
    // ------------------------------------------------------------
    localparam NF = 8;
    localparam [2:0] CMD_RED = 3'd1, CMD_BLACK = 3'd2, CMD_NUMBER = 3'd3;

    // numbers -> ASCII
    wire [79:0] bal_str, wager_str, tamt_str;      // 10 right-aligned digits each
    binary_to_ascii_decimal BAL (.binary_value(balance),       .ascii_digits(bal_str));
    binary_to_ascii_decimal WAG (.binary_value(wager),         .ascii_digits(wager_str));
    binary_to_ascii_decimal TAM (.binary_value(typing_amount), .ascii_digits(tamt_str));

    wire [3:0] win_t, win_o, bn_t, bn_o, tn_t, tn_o;
    bin6_to_bcd TB  (winning_number, win_t, win_o);
    bin6_to_bcd BNB (bet_number,     bn_t,  bn_o);
    bin6_to_bcd TNB (typing_number,  tn_t,  tn_o);

    // bet type: "R", "B", or the 2-digit number
    wire [15:0] bet_type_str =
        (bet_type == CMD_RED)    ? "R " :
        (bet_type == CMD_BLACK)  ? "B " :
        (bet_type == CMD_NUMBER) ? {8'h30 + {4'd0, bn_t}, 8'h30 + {4'd0, bn_o}} : "  ";

    // current typing type
    wire [15:0] kind_str =
        (typing_kind == 2'd1) ? "BA" :
        (typing_kind == 2'd2) ? "BN" :
        (typing_kind == 2'd3) ? "PN" : "  ";

    // current typing: 3-to-1 mux
    reg [55:0] typed_str;
    always @(*)
        case (typing_kind)
            2'd1:    typed_str = tamt_str[55:0];
            2'd2:    typed_str = {"     ", 8'h30 + {4'd0, tn_t}, 8'h30 + {4'd0, tn_o}};
            2'd3:    typed_str = {typing_name, "   "};
            default: typed_str = "       ";
        endcase

    wire [55:0] status_str =
        (spin_pending | spin_running) ? "SPIN   " :
        result_valid ? (player_won ? "WIN    " : "LOSE   ") :
        invalid_bet  ? "INVALID" : "BET NOW";

    reg [2:0]    f;                        // field being drawn
    reg [nX-1:0] tx0;
    reg [nY-1:0] ty0;
    reg [55:0]   tstr;                     // left-justified; only the first tlen characters are drawn
    reg [7:0]    tlen;

    // Fields sit in the green corners only (checked against roulette_320_9.mif).
    // Rows at y=2 / y=222 fit 8 characters; rows at y=20 / y=204 fit 6.
    always @(*)
        case (f)
            3'd0:    begin tx0 = 9'd2;   ty0 = 8'd2;   tlen = 8'd7; tstr = status_str; end                  // status
            3'd1:    begin tx0 = 9'd2;   ty0 = 8'd20;  tlen = 8'd4; tstr = {saved_name, "   "}; end          // name
            3'd2:    begin tx0 = 9'd276; ty0 = 8'd2;   tlen = 8'd7; tstr = bal_str[55:0]; end               // balance
            3'd3:    begin tx0 = 9'd282; ty0 = 8'd20;  tlen = 8'd6;                                         // result
                           tstr = result_valid ? {"NUM ", 8'h30 + {4'd0, win_t}, 8'h30 + {4'd0, win_o}, " "}
                                               : "       "; end
            3'd4:    begin tx0 = 9'd2;   ty0 = 8'd204; tlen = 8'd2; tstr = {kind_str, "     "}; end          // typing type
            3'd5:    begin tx0 = 9'd2;   ty0 = 8'd222; tlen = 8'd7; tstr = typed_str; end                   // typing
            3'd6:    begin tx0 = 9'd306; ty0 = 8'd204; tlen = 8'd2; tstr = {bet_type_str, "     "}; end      // bet type
            default: begin tx0 = 9'd276; ty0 = 8'd222; tlen = 8'd7; tstr = wager_str[55:0]; end            // bet amount
        endcase

    // ------------------------------------------------------------
    // Text sequencer: redraws all fields on request, one field at a time.
    // Requests: reset, every 2^20 cycles (~48 Hz), a spin request, spin end.
    // ------------------------------------------------------------
    reg [19:0] tick;
    reg        tgo;
    wire       t_done;
    wire       can_start = ball_idle & ~spin_running;

    always @(posedge CLOCK_50)
        if (!Resetn) begin
            tick <= 20'd0; refresh_req <= 1'b1; tbusy <= 1'b0; tgo <= 1'b0; f <= 3'd0;
        end
        else begin
            tick <= tick + 20'd1;
            tgo  <= 1'b0;

            if (tick == 20'd0 || spinning || spin_done)
                refresh_req <= 1'b1;

            if (!tbusy) begin
                if (refresh_req && can_start) begin
                    tbusy <= 1'b1; refresh_req <= 1'b0; f <= 3'd0; tgo <= 1'b1;
                end
            end
            else if (t_done) begin
                if (f == NF-1) tbusy <= 1'b0;
                else begin f <= f + 3'd1; tgo <= 1'b1; end
            end
        end

    text_draw TXT (
        .Clock(CLOCK_50), .Resetn(Resetn), .go(tgo),
        .x0(tx0), .y0(ty0), .str(tstr), .len(tlen),
        .fg(9'b111_111_111), .bg(9'b000_011_001), .opaque(1'b1),
        .VGA_x(t_x), .VGA_y(t_y), .VGA_color(t_color),
        .VGA_write(t_write), .done(t_done));
        defparam TXT.nX = nX;
        defparam TXT.nY = nY;
        defparam TXT.COLOR_DEPTH = COLOR_DEPTH;
        defparam TXT.N = 7;

    ball_draw BD (
        .CLOCK_50(CLOCK_50),
        .Resetn(Resetn),
        .SW(SW),
        .KEY(KEY),
        .HEX5(HEX5),
        .HEX4(HEX4),
        .HEX3(HEX3),
        .HEX2(HEX2),
        .HEX1(HEX1),
        .HEX0(HEX0),
        .VGA_X(b_x),
        .VGA_Y(b_y),
        .VGA_COLOR(b_color),
        .plot(b_write),

        .start_spin(spin_go),              // gated spin request
        .winning_number(winning_number),
        .spin_done(spin_done),
        .idle(ball_idle)
    );

    // The arbitration above guarantees b_write and t_write are never 1 together
    wire [COLOR_DEPTH-1:0] color = t_write ? t_color : b_color;
    wire [nX-1:0]          X     = t_write ? t_x     : b_x;
    wire [nY-1:0]          Y     = t_write ? t_y     : b_y;
    wire                   write = t_write | b_write;

    vga_adapter VGA (
        .resetn(Resetn),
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