module display (
    input wire CLOCK_50,
    input wire [9:0] SW,
    input wire [3:0] KEY,
    output wire [6:0] HEX5,
    output wire [6:0] HEX4,
    output wire [6:0] HEX3,
    output wire [6:0] HEX2,
    output wire [6:0] HEX1,
    output wire [6:0] HEX0,
    output wire [7:0] VGA_R,
    output wire [7:0] VGA_G,
    output wire [7:0] VGA_B,
    output wire VGA_HS,
    output wire VGA_VS,
    output wire VGA_BLANK_N,
    output wire VGA_SYNC_N,
    output wire VGA_CLK,
    input wire spinning,
    input wire [5:0] winning_number,
    output wire spin_done,

    // Game win state, 0 = playing, 1 = win, 2 = lose
    input wire [1:0] gameWinState,

    // Game values shown as text
    input wire [31:0] saved_name, // 4 ASCII characters
    input wire [31:0] balance,
    input wire result_valid,
    input wire player_won,
    input wire invalid_bet,
    input wire [2:0] bet_type, // 1 = red, 2 = black, 3 = number
    input wire [5:0] bet_number,
    input wire [31:0] wager,
    input wire [1:0] typing_kind, // 0 = none, 1 = bet amount, 2 = bet number, 3 = name
    input wire [31:0] typing_amount,
    input wire [5:0] typing_number,
    input wire [31:0] typing_name // 4 ASCII characters
);
    parameter RESOLUTION = "320x240"; // "640x480" "320x240" "160x120"
    parameter COLOR_DEPTH = 9; // 9 6 3
    parameter BACKGROUND_IMAGE = "./MIF/roulette_320_9.mif";

    // Specify the number of bits needed for an X (column) pixel coordinate on the VGA display
    parameter nX = (RESOLUTION == "640x480") ? 10 : ((RESOLUTION == "320x240") ? 9 : 8);
    // Specify the number of bits needed for a Y (row) pixel coordinate on the VGA display
    parameter nY = (RESOLUTION == "640x480") ? 9 : ((RESOLUTION == "320x240") ? 8 : 7);

    wire Resetn = KEY[0];

    // ------------------------------------------------------------
    // Ball Draw and Text Drawing Alternation
    // ------------------------------------------------------------
    wire [COLOR_DEPTH-1:0] b_color, t_color, ge_color;
    wire [nX-1:0] b_x, t_x, ge_x;
    wire [nY-1:0] b_y, t_y, ge_y;
    wire b_write, t_write, ge_write;
    wire ball_idle; // Ball_draw is in DONE (not drawing)

    reg spin_pending, spin_running;
    reg refresh_req; // A text redraw is wanted
    reg tbusy; // Text redraw in progress
    reg ge_active; // Game_end owns the screen
    wire ge_done; // Game_end finished drawing its MIF
    wire game_over = |gameWinState;
    wire spin_go = spin_pending & ~tbusy & ~refresh_req & ~game_over;

    always @(posedge CLOCK_50)
        if (!Resetn)
            ge_active <= 1'b0;
        else if (game_over && !tbusy && ball_idle && !spin_running)
            ge_active <= 1'b1;

    // End-screen text: starts once game_end has finished drawing
    reg ge_done_q;
    always @(posedge CLOCK_50)
        ge_done_q <= Resetn ? ge_done : 1'b0;

    wire end_mode = ge_active & ge_done;
    wire ge_done_rise = ge_done & ~ge_done_q;

    always @(posedge CLOCK_50)
        if (!Resetn) begin
            spin_pending <= 1'b0;
            spin_running <= 1'b0;
        end
        else begin
            if (spinning) spin_pending <= 1'b1;
            else if (spin_go) spin_pending <= 1'b0;

            if (spin_go) spin_running <= 1'b1;
            else if (spin_done) spin_running <= 1'b0;
        end

    // ------------------------------------------------------------
    // Text Fields
    // ------------------------------------------------------------
    localparam NF = 8;
    localparam [2:0] CMD_RED = 3'd1, CMD_BLACK = 3'd2, CMD_NUMBER = 3'd3;

    // Numbers -> ASCII
    wire [79:0] bal_str, wager_str, tamt_str; // 10 right-aligned digits each
    binary_to_ascii_decimal BAL (.binary_value(balance), .ascii_digits(bal_str));
    binary_to_ascii_decimal WAG (.binary_value(wager), .ascii_digits(wager_str));
    binary_to_ascii_decimal TAM (.binary_value(typing_amount), .ascii_digits(tamt_str));

    wire [3:0] win_t, win_o, bn_t, bn_o, tn_t, tn_o;
    bin6_to_bcd TB (winning_number, win_t, win_o);
    bin6_to_bcd BNB (bet_number, bn_t, bn_o);
    bin6_to_bcd TNB (typing_number, tn_t, tn_o);

    // Bet type: "R", "B", or the 2-digit number
    wire [15:0] bet_type_str =
        (bet_type == CMD_RED) ? "R " :
        (bet_type == CMD_BLACK) ? "B " :
        (bet_type == CMD_NUMBER) ? {8'h30 + {4'd0, bn_t}, 8'h30 + {4'd0, bn_o}} : "  ";

    // Current typing type
    wire [15:0] kind_str =
        (typing_kind == 2'd1) ? "BA" :
        (typing_kind == 2'd2) ? "BN" :
        (typing_kind == 2'd3) ? "PN" : "  ";

    // Current typing: 3-to-1 mux
    reg [55:0] typed_str;
    always @(*)
        case (typing_kind)
            2'd1: typed_str = tamt_str[55:0];
            2'd2: typed_str = {"     ", 8'h30 + {4'd0, tn_t}, 8'h30 + {4'd0, tn_o}};
            2'd3: typed_str = {typing_name, "   "};
            default: typed_str = "       ";
        endcase

    wire [55:0] status_str =
        (spin_pending | spin_running) ? "SPIN   " :
        result_valid ? (player_won ? "WIN    " : "LOSE   ") :
        invalid_bet ? "INVALID" : "BET NOW";

    reg [2:0] f; // Field being drawn
    reg [nX-1:0] tx0;
    reg [nY-1:0] ty0;
    reg [55:0] tstr; // Left-justified; only the first tlen characters are drawn
    reg [7:0] tlen;

    // Fields sit in the green corners only (checked against roulette_320_9.mif).
    // Rows at y=2 / y=222 fit 8 characters; rows at y=20 / y=204 fit 6.
    // End screen: name and balance boxes (same position on win and lose screens)
    always @(*)
        if (end_mode)
            case (f)
                3'd0: begin tx0 = 9'd230; ty0 = 8'd126; tlen = 8'd4; tstr = {saved_name, "   "}; end // Name
                default: begin tx0 = 9'd185; ty0 = 8'd166; tlen = 8'd7; tstr = bal_str[55:0]; end // Balance
            endcase
        else
        case (f)
            3'd0: begin tx0 = 9'd2; ty0 = 8'd2; tlen = 8'd7; tstr = status_str; end // Status
            3'd1: begin tx0 = 9'd2; ty0 = 8'd20; tlen = 8'd4; tstr = {saved_name, "   "}; end // Name
            3'd2: begin tx0 = 9'd276; ty0 = 8'd2; tlen = 8'd7; tstr = bal_str[55:0]; end // Balance
            3'd3: begin tx0 = 9'd282; ty0 = 8'd20; tlen = 8'd6; // Result
                tstr = result_valid ? {"NUM ", 8'h30 + {4'd0, win_t}, 8'h30 + {4'd0, win_o}, " "} : "       "; end
            3'd4: begin tx0 = 9'd2; ty0 = 8'd204; tlen = 8'd2; tstr = {kind_str, "     "}; end // Typing type
            3'd5: begin tx0 = 9'd2; ty0 = 8'd222; tlen = 8'd7; tstr = typed_str; end // Typing
            3'd6: begin tx0 = 9'd306; ty0 = 8'd204; tlen = 8'd2; tstr = {bet_type_str, "     "}; end // Bet type
            default: begin tx0 = 9'd276; ty0 = 8'd222; tlen = 8'd7; tstr = wager_str[55:0]; end // Bet amount
        endcase

    // ------------------------------------------------------------
    // Text Sequencer
    // ------------------------------------------------------------
    reg [19:0] tick;
    reg tgo;
    wire t_done;
    wire can_start = ball_idle & ~spin_running & (~game_over | end_mode); // Text again once the end screen is drawn
    wire [2:0] last_f = end_mode ? 3'd1 : NF-1; // End screen has 2 fields, HUD has 8

    always @(posedge CLOCK_50)
        if (!Resetn) begin
            tick <= 20'd0; refresh_req <= 1'b1; tbusy <= 1'b0; tgo <= 1'b0; f <= 3'd0;
        end
        else begin
            tick <= tick + 20'd1;
            tgo <= 1'b0;

            if (tick == 20'd0 || spinning || spin_done || ge_done_rise)
                refresh_req <= 1'b1;

            if (!tbusy) begin
                if (refresh_req && can_start) begin
                    tbusy <= 1'b1; refresh_req <= 1'b0; f <= 3'd0; tgo <= 1'b1;
                end
            end
            else if (t_done) begin
                if (f == last_f) tbusy <= 1'b0;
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
        .KEY({KEY[3], KEY[2], KEY[1] | game_over, KEY[0]}),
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

        .start_spin(spin_go), // Gated spin request
        .winning_number(winning_number),
        .spin_done(spin_done),
        .idle(ball_idle)
    );

    game_end GE (
        .CLOCK_50(CLOCK_50),
        .Resetn(Resetn),
        .game_over(ge_active ? gameWinState : 2'b00),  
        .VGA_X(ge_x),
        .VGA_Y(ge_y),
        .VGA_COLOR(ge_color),
        .plot(ge_write),
        .done(ge_done)
    );

    wire [COLOR_DEPTH-1:0] color = t_write ? t_color : (ge_active ? ge_color : b_color);
    wire [nX-1:0] X = t_write ? t_x : (ge_active ? ge_x : b_x);
    wire [nY-1:0] Y = t_write ? t_y : (ge_active ? ge_y : b_y);
    wire write = t_write | (ge_active ? ge_write : b_write);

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
