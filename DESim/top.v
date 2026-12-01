`include "resolution.v" // determine VGA resolution

// ============================================================================
// DESim top level. Mirrors roulette_main (hardware) with these substitutions:
//   keyboard      -> switch/KEY[3] bet entry (DESim has no PS/2 path)
//   display       -> display_desim (below): same text/ball arbitration as
//                    display.v, but drives DESim VGA_X/VGA_Y/VGA_COLOR/plot
//                    instead of vga_adapter, and gives game_end priority
//   reset         -> active-high, asserted while KEY[0] is pressed
//
// Bet entry:
//   SW[8:7] : 01 = red, 10 = black, 11 = number, 00 = no command
//   SW[6]   : 1 = all-in (wager = balance), 0 = wager 100
//   SW[5:0] : number for a number bet
//   KEY[3]  : press to submit the bet
//   SW[9]   : force winning number = SW[5:0] (from roulette_game_fsm)
//             e.g. red bet + SW[5:0] = 0 + SW[9] -> guaranteed loss
//   KEY[0]  : reset
// ============================================================================
module top (CLOCK_50, SW, KEY, VGA_X, HEX0, HEX1, HEX2, HEX3, HEX4, HEX5, VGA_Y, VGA_COLOR, plot, LEDR);

    input wire CLOCK_50;            // DE-series 50 MHz clock signal
    input wire [3:0] KEY;           // DE-series pushbuttons
    input wire [9:0] SW;

    output wire [6:0] HEX0;         // DE-series HEX displays
    output wire [6:0] HEX1;
    output wire [6:0] HEX2;
    output wire [6:0] HEX3;
    output wire [6:0] HEX4;
    output wire [6:0] HEX5;

    output wire [9:0] VGA_X;
    output wire [8:0] VGA_Y;
    output wire [23:0] VGA_COLOR;
    output wire plot;
    output wire [9:0] LEDR;         // tb.v must connect .LEDR(LEDR) to see these

    parameter [2:0] CMD_RED = 3'd1, CMD_BLACK = 3'd2, CMD_NUMBER = 3'd3, CMD_NAME = 3'd4;

    // ------------------------------------------------------------
    // Reset logic
    // ------------------------------------------------------------
    reg [4:0] reset_counter = 5'd0;
    wire initial_reset = reset_counter[4] & reset_counter[3] & reset_counter[2]
                         & reset_counter[1] & reset_counter[0];
    wire reset = ~KEY[0] | ~initial_reset;     // active-high

    always @(posedge CLOCK_50) begin
        if (!initial_reset) begin
            reset_counter <= reset_counter + 1;
        end
    end

    // ------------------------------------------------------------
    // Game over (latched until reset): 00 none, 01 lose, 10 win
    // ------------------------------------------------------------
    parameter [31:0] WIN_TARGET = 32'd10000;   // DECISION: win rule

    wire [31:0] balance;
    wire result_valid;
    reg  [1:0] game_over;

    always @(posedge CLOCK_50) begin
        if (reset)
            game_over <= 2'b00;
        else if (game_over == 2'b00 && result_valid) begin
            if (balance == 32'd0)            game_over <= 2'b01;
            else if (balance >= WIN_TARGET)  game_over <= 2'b10;
        end
    end

    // ------------------------------------------------------------
    // Bet entry (stands in for the keyboard module)
    // ------------------------------------------------------------
    reg [2:0] key3_sync = 3'b111;
    always @(posedge CLOCK_50)
        key3_sync <= {key3_sync[1:0], KEY[3]};
    wire key3_press = key3_sync[2] & ~key3_sync[1];   // 1 -> 0 = pressed

    wire command_valid = key3_press & (game_over == 2'b00);     // no commands after game over
    wire [2:0] command_type = (SW[8:7] == 2'b01) ? CMD_RED :
                              (SW[8:7] == 2'b10) ? CMD_BLACK :
                              (SW[8:7] == 2'b11) ? CMD_NUMBER : 3'd0;
    wire [31:0] bet_amount = SW[6] ? balance : 32'd100;
    wire [31:0] player_name = 32'd0;                  // no name entry in DESim
    wire [5:0] selected_number = SW[5:0];

    wire [1:0] typing_kind = 2'd0;                    // nothing being typed

    // Temporary values for the future typing display
    wire [31:0] typing_amount = bet_amount;
    wire [5:0] typing_number = selected_number;
    wire [31:0] typing_name = player_name;

    // ------------------------------------------------------------
    // RNG
    // ------------------------------------------------------------
    wire [31:0] random_num;

    wire load_name = command_valid && (command_type == CMD_NAME) && (player_name != 0);

    lfsr_32bit rng (
        .clk(CLOCK_50),
        .reset(reset),
        .load_user_seed(load_name),
        .user_seed(player_name),
        .random_num(random_num)
    );

    // ------------------------------------------------------------
    // Main game FSM
    // ------------------------------------------------------------
    wire [31:0] saved_name;
    wire [31:0] wager;
    wire [2:0] bet_type;
    wire [5:0] bet_number;
    wire [5:0] winning_number;
    wire invalid_bet;
    wire player_won;
    wire spinning;
    wire spin_done;             // driven by the wheel when its animation finishes

    roulette_game_fsm game (
        .CLOCK_50(CLOCK_50),
        .reset(reset),
        .SW(SW),

        .command_valid(command_valid),
        .command_type(command_type),
        .bet_amount(bet_amount),
        .player_name(player_name),
        .selected_number(selected_number),

        .random_num(random_num),
        .load_name(load_name),
        .spin_done(spin_done),

        .balance(balance),
        .saved_name(saved_name),
        .wager(wager),
        .bet_type(bet_type),
        .bet_number(bet_number),

        .winning_number(winning_number),

        .invalid_bet(invalid_bet),
        .result_valid(result_valid),
        .player_won(player_won),
        .spinning(spinning)
    );

    // Debug output on LEDR
    assign LEDR = {invalid_bet, result_valid, player_won, spinning, winning_number};

    // ------------------------------------------------------------
    // Display
    // ------------------------------------------------------------
    display_desim DISPLAY (
        .CLOCK_50(CLOCK_50),
        .Resetn(~reset),
        .SW(SW),
        .KEY(KEY),

        .spinning(spinning),
        .winning_number(winning_number),
        .spin_done(spin_done),
        .game_over(game_over),

        .saved_name(saved_name),
        .balance(balance),
        .result_valid(result_valid),
        .player_won(player_won),
        .invalid_bet(invalid_bet),
        .bet_type(bet_type),
        .bet_number(bet_number),
        .wager(wager),
        .typing_kind(typing_kind),
        .typing_amount(typing_amount),
        .typing_number(typing_number),
        .typing_name(typing_name),

        .VGA_X(VGA_X),
        .VGA_Y(VGA_Y),
        .VGA_COLOR(VGA_COLOR),
        .plot(plot),
        .HEX0(HEX0),
        .HEX1(HEX1),
        .HEX2(HEX2),
        .HEX3(HEX3),
        .HEX4(HEX4),
        .HEX5(HEX5)
    );

endmodule


// ============================================================================
// display_desim: display.v with the vga_adapter replaced by DESim's pixel port.
// Priority: text > game_end > ball. Once game_over is seen, no new HUD text
// redraw or spin may start; game_end is enabled (ge_active) as soon as the
// text writer and ball are idle, so their pixels can never land on top of
// the game-over screen.
// ============================================================================
module display_desim (
    input wire CLOCK_50,
    input wire Resetn,
    input wire [9:0] SW,
    input wire [3:0] KEY,

    input wire spinning,
    input wire [5:0] winning_number,
    output wire spin_done,
    input wire [1:0] game_over,         // 00 none, 01 lose, 10 win

    input wire [31:0] saved_name,       // 4 ASCII characters
    input wire [31:0] balance,
    input wire result_valid, player_won, invalid_bet,
    input wire [2:0] bet_type,          // 1 = red, 2 = black, 3 = number
    input wire [5:0] bet_number,
    input wire [31:0] wager,
    input wire [1:0] typing_kind,       // 0 = none, 1 = bet amount, 2 = bet number, 3 = name
    input wire [31:0] typing_amount,
    input wire [5:0] typing_number,
    input wire [31:0] typing_name,      // 4 ASCII characters

    output wire [9:0] VGA_X,
    output wire [8:0] VGA_Y,
    output wire [23:0] VGA_COLOR,
    output wire plot,
    output wire [6:0] HEX0, HEX1, HEX2, HEX3, HEX4, HEX5
);
    parameter COLOR_DEPTH = 9;
    parameter nX   = `ifdef VGA_640_480 10  `elsif VGA_320_240 9   `else 8   `endif ;
    parameter nY   = nX - 1;
    parameter COLS = `ifdef VGA_640_480 640 `elsif VGA_320_240 320 `else 160 `endif ;
    parameter ROWS = `ifdef VGA_640_480 480 `elsif VGA_320_240 240 `else 120 `endif ;
    parameter Mn   = `ifdef VGA_640_480 19  `elsif VGA_320_240 17  `else 15  `endif ;

    // ------------------------------------------------------------
    // Ball Draw and Text Drawing Alternation
    // ------------------------------------------------------------
    wire [COLOR_DEPTH-1:0] b_color, t_color, ge_color;
    wire [nX-1:0] b_x, t_x, ge_x;
    wire [nY-1:0] b_y, t_y, ge_y;
    wire b_write, t_write, ge_write;
    wire ball_idle;                     // ball_draw is in DONE (not drawing)

    reg spin_pending, spin_running;
    reg refresh_req;                    // A text redraw is wanted
    reg tbusy;                          // Text redraw in progress
    reg ge_active;                      // game_end owns the screen
    wire ge_done;                       // game_end finished drawing its MIF
    reg  ge_done_q;

    wire any_over     = |game_over;
    wire end_mode     = ge_active & ge_done;        // text now draws end-screen fields
    wire ge_done_rise = ge_done & ~ge_done_q;

    wire spin_go = spin_pending & ~tbusy & ~refresh_req & ~any_over;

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

    always @(posedge CLOCK_50)
        if (!Resetn) begin
            ge_active <= 1'b0;
            ge_done_q <= 1'b0;
        end
        else begin
            ge_done_q <= ge_done;
            if (any_over && !tbusy && ball_idle && !spin_running)
                ge_active <= 1'b1;
        end

    // ------------------------------------------------------------
    // Text Fields
    // ------------------------------------------------------------
    localparam NF = 8;
    localparam [2:0] CMD_RED = 3'd1, CMD_BLACK = 3'd2, CMD_NUMBER = 3'd3;

    // Numbers -> ASCII
    wire [79:0] bal_str, wager_str, tamt_str;   // 10 right-aligned digits each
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

    reg [2:0] f;                        // Field being drawn
    reg [nX-1:0] tx0;
    reg [nY-1:0] ty0;
    reg [55:0] tstr;                    // Left-justified; only the first tlen characters are drawn
    reg [7:0] tlen;

    // Fields sit in the green corners only (checked against roulette_320_9.mif).
    always @(*)
        if (end_mode)
            case (f)
                3'd0:    begin tx0 = 9'd230; ty0 = 8'd126; tlen = 8'd4; tstr = {saved_name, "   "}; end // Name
                default: begin tx0 = 9'd185; ty0 = 8'd166; tlen = 8'd7; tstr = bal_str[55:0]; end       // Balance
            endcase
        else
        case (f)
            3'd0: begin tx0 = 9'd2;   ty0 = 8'd2;   tlen = 8'd7; tstr = status_str; end              // Status
            3'd1: begin tx0 = 9'd2;   ty0 = 8'd20;  tlen = 8'd4; tstr = {saved_name, "   "}; end     // Name
            3'd2: begin tx0 = 9'd276; ty0 = 8'd2;   tlen = 8'd7; tstr = bal_str[55:0]; end           // Balance
            3'd3: begin tx0 = 9'd282; ty0 = 8'd20;  tlen = 8'd6;                                     // Result
                tstr = result_valid ? {"NUM ", 8'h30 + {4'd0, win_t}, 8'h30 + {4'd0, win_o}, " "} : "       "; end
            3'd4: begin tx0 = 9'd2;   ty0 = 8'd204; tlen = 8'd2; tstr = {kind_str, "     "}; end     // Typing type
            3'd5: begin tx0 = 9'd2;   ty0 = 8'd222; tlen = 8'd7; tstr = typed_str; end               // Typing
            3'd6: begin tx0 = 9'd306; ty0 = 8'd204; tlen = 8'd2; tstr = {bet_type_str, "     "}; end // Bet type
            default: begin tx0 = 9'd276; ty0 = 8'd222; tlen = 8'd7; tstr = wager_str[55:0]; end      // Bet amount
        endcase

    // ------------------------------------------------------------
    // Text Sequencer
    // ------------------------------------------------------------
    reg [19:0] tick;
    reg tgo;
    wire t_done;
    wire can_start = ball_idle & ~spin_running & (~any_over | end_mode);
    wire [2:0] last_f = end_mode ? 3'd1 : NF-1;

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
        defparam TXT.FONT_FILE = "font_12x16.mif";  // run_compile copies ../*.mif into sim/

    // ------------------------------------------------------------
    // Wheel / ball
    // ------------------------------------------------------------
    // KEY[1] (manual spin) is held released after game over
    wire [3:0] ball_key = {KEY[3], KEY[2], KEY[1] | any_over, KEY[0]};

    ball_draw BD (
        .CLOCK_50(CLOCK_50),
        .Resetn(Resetn),
        .SW(SW),
        .KEY(ball_key),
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

        .start_spin(spin_go),           // Gated spin request
        .winning_number(winning_number),
        .spin_done(spin_done),
        .idle(ball_idle)
    );
        defparam BD.nX = nX;
        defparam BD.nY = nY;
        defparam BD.COLS = COLS;
        defparam BD.ROWS = ROWS;
        defparam BD.Mn = Mn;
        // DESim runs far slower than the board, so the spin is sped up here
        defparam BD.SPIN_TICK = 1;
        defparam BD.INITIAL_ACCELERATION = 1;
        defparam BD.MAX_ACCELERATION = 32;

    // ------------------------------------------------------------
    // Game end screen
    // ------------------------------------------------------------
    game_end GE (
        .CLOCK_50(CLOCK_50),
        .Resetn(Resetn),
        .game_over(ge_active ? game_over : 2'b00),          // 00 until the screen is free, then the latched result
        .VGA_X(ge_x),
        .VGA_Y(ge_y),
        .VGA_COLOR(ge_color),
        .plot(ge_write),
        .done(ge_done)
    );

    // ------------------------------------------------------------
    // Pixel mux: text > game_end > ball
    // Text only starts in end mode after game_end is done, and never
    // together with the ball (arbitration above).
    // ------------------------------------------------------------
    wire [COLOR_DEPTH-1:0] color = t_write ? t_color : (ge_active ? ge_color : b_color);
    wire [nX-1:0] X = t_write ? t_x : (ge_active ? ge_x : b_x);
    wire [nY-1:0] Y = t_write ? t_y : (ge_active ? ge_y : b_y);
    wire write = t_write | (ge_active ? ge_write : b_write);

    assign VGA_X = X;                   // zero-extended to the tb's 10/9-bit ports
    assign VGA_Y = Y;
    assign plot  = write;
    // 9-bit RRRGGGBBB -> 24-bit, same expansion as vga_demo
    assign VGA_COLOR = {{color[8:6], color[8:6], color[8:7]},
                        {color[5:3], color[5:3], color[5:4]},
                        {color[2:0], color[2:0], color[2:1]}};

endmodule