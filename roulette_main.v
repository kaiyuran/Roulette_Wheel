module roulette_main (
    input wire CLOCK_50,
    input wire [9:0] SW,
    input wire [3:0] KEY,

    inout wire PS2_CLK,
    inout wire PS2_DAT,

    // output wire [9:0] LEDR,

    output wire [7:0] VGA_R,
    output wire [7:0] VGA_G,
    output wire [7:0] VGA_B,
    output wire VGA_HS,
    output wire VGA_VS,
    output wire VGA_BLANK_N,
    output wire VGA_SYNC_N,
    output wire VGA_CLK,
    output wire [6:0] HEX0,
    HEX1,
    HEX2,
    HEX3,
    HEX4,
    HEX5
);

    parameter [2:0] CMD_NAME = 3'd4;

    // Keyboard outputs
    wire command_valid;
    wire [2:0] command_type;
    wire [31:0] bet_amount;
    wire [31:0] player_name;
    wire [5:0] selected_number;

    wire [1:0] typing_kind;
    wire [2:0] typing_name_length;

    // Temporary values for the future typing display
    wire [31:0] typing_amount = bet_amount;
    wire [5:0] typing_number = selected_number;
    wire [31:0] typing_name = player_name;

    // Reset logic
    reg [4:0] reset_counter = 5'd0;
    wire initial_reset = reset_counter[4] & reset_counter[3] & reset_counter[2] 
                         & reset_counter[1] & reset_counter[0];
    wire reset = ~KEY[0] | ~initial_reset;

    always @(posedge CLOCK_50) begin
        if (!initial_reset) begin
            reset_counter <= reset_counter + 1;
        end
    end

    // RNG signals
    wire [31:0] random_num;

    wire load_name = command_valid && (command_type == CMD_NAME) && (player_name != 0);

    // Keyboard
    keyboard keys (
        .CLOCK_50(CLOCK_50),
        .SW(SW[3:0]),

        .PS2_CLK(PS2_CLK),
        .PS2_DAT(PS2_DAT),

        .reset(reset),

        .command_valid(command_valid),
        .command_type(command_type),
        .bet_amount(bet_amount),
        .selected_number(selected_number),
        .player_name(player_name),

        .typing_kind(typing_kind),
        .typing_name_length(typing_name_length)
    );

    // Random number generator
    lfsr_32bit rng (
        .clk(CLOCK_50),
        .reset(reset),
        .load_user_seed(load_name),
        .user_seed(player_name),
        .random_num(random_num)
    );

    // Game values
    wire [31:0] balance;
    wire [31:0] saved_name;
    wire [31:0] wager;
    wire [2:0] bet_type;
    wire [5:0] bet_number;

    wire [5:0] winning_number;

    wire invalid_bet;
    wire result_valid;
    wire player_won;
    wire [1:0] gameWinState;  // 0 = playing, 1 = lose, 2 = win
    wire spinning;

    // Driven by the wheel display when its animation finishes.
    wire spin_done;

    // Main game FSM
    roulette_game_fsm game (
        .CLOCK_50(CLOCK_50),
        .reset(reset),
        .SW(SW),

        .command_valid(command_valid & (gameWinState == 2'b00)),
        .command_type(command_type),
        .bet_amount(bet_amount),
        .player_name(player_name),
        .selected_number(selected_number),

        .random_num(random_num),
        .load_name (load_name),
        .spin_done (spin_done),

        .balance(balance),
        .saved_name(saved_name),
        .wager(wager),
        .bet_type(bet_type),
        .bet_number(bet_number),

        .winning_number(winning_number),

        .invalid_bet(invalid_bet),
        .result_valid(result_valid),
        .player_won(player_won),
        .gameWinState(gameWinState),
        .spinning(spinning)
    );

    // // Debug output on ledr
    // assign LEDR = {invalid_bet, result_valid, player_won, spinning, winning_number};

    // Display
    display DISPLAY (
        .CLOCK_50(CLOCK_50),
        .SW(SW),
        .KEY(KEY),

        // For spinning the wheel, spinning is trigger to start, spin done is trigger that it finished
        .spinning(spinning),
        .winning_number(winning_number),
        .spin_done(spin_done),

        // Game win state, 0 = playing, 1 = win, 2 = lose
        .gameWinState(gameWinState),

        // Text box inputs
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

        .VGA_R(VGA_R),
        .VGA_G(VGA_G),
        .VGA_B(VGA_B),
        .VGA_HS(VGA_HS),
        .VGA_VS(VGA_VS),
        .VGA_BLANK_N(VGA_BLANK_N),
        .VGA_SYNC_N(VGA_SYNC_N),
        .VGA_CLK(VGA_CLK),
        .HEX0(HEX0),
        .HEX1(HEX1),
        .HEX2(HEX2),
        .HEX3(HEX3),
        .HEX4(HEX4),
        .HEX5(HEX5)
    );


endmodule
