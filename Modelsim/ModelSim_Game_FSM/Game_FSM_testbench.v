`timescale 1ns / 1ps

module testbench ();

    parameter CLOCK_PERIOD = 10;

    // Command types
    parameter [2:0]
        CMD_RED    = 3'd1,
        CMD_BLACK  = 3'd2,
        CMD_NUMBER = 3'd3;

    // Inputs
    reg CLOCK_50;
    reg reset;

    reg command_valid;
    reg [2:0] command_type;
    reg [31:0] bet_amount;
    reg [31:0] player_name;
    reg [5:0] selected_number;

    reg [31:0] random_num;
    reg load_name;
    reg spin_done;

    // Outputs
    wire [31:0] balance;
    wire [31:0] saved_name;
    wire [31:0] wager;
    wire [2:0] bet_type;
    wire [5:0] bet_number;
    wire [5:0] winning_number;

    wire invalid_bet;
    wire result_valid;
    wire player_won;
    wire spinning;
    wire [1:0] gameWinState;


    // ------------------------------------------------------------
    // 10 ns clock
    // ------------------------------------------------------------

    initial begin
        CLOCK_50 <= 1'b0;
    end

    always begin : Clock_Generator
        #(CLOCK_PERIOD / 2) CLOCK_50 <= ~CLOCK_50;
    end


    // ------------------------------------------------------------
    // Tests
    // ------------------------------------------------------------

    initial begin
        reset           <= 1'b1;
        command_valid   <= 1'b0;
        command_type    <= 3'd0;
        bet_amount      <= 32'd0;
        selected_number <= 6'd0;
        player_name     <= "KAIY";
        load_name       <= 1'b0;
        random_num      <= 32'd0;
        spin_done       <= 1'b0;

        // Reset for two clock cycles.
        #20 reset <= 1'b0;

        // --------------------------------------------------------
        // 1: Change player name to KAIY
        // Expected: saved_name becomes "KAIY".
        // --------------------------------------------------------

        #10 load_name <= 1'b1;
        #10 load_name <= 1'b0;

        // --------------------------------------------------------
        // 2: Red, $100, winning number 32
        // 32 is red
        //
        // Expected:
        //   balance: 1000 -> 900 -> 1100
        //   player_won = 1
        // --------------------------------------------------------

        #20 random_num <= 32'd1056;  //32 + 2^10 = 1056

        #20;

        command_type  <= CMD_RED;
        bet_amount    <= 32'd100;
        command_valid <= 1'b1;

        #10 command_valid <= 1'b0;

        // Simulate the wheel finishing its spin after 30 ns.
        #30 spin_done <= 1'b1;
        #10 spin_done <= 1'b0;

        // FSM should go to pay then back to wait_bet
        #30;

        // --------------------------------------------------------
        // 3: Black, $100, winning number 32
        // 32 is red, so lose
        //
        // Expected:
        //   balance: 1100 -> 1000
        //   player_won = 0
        // --------------------------------------------------------

        random_num <= 32'd32;
        #20;

        command_type  <= CMD_BLACK;
        bet_amount    <= 32'd100;
        command_valid <= 1'b1;

        #10 command_valid <= 1'b0;

        #30 spin_done <= 1'b1;
        #10 spin_done <= 1'b0;

        #30;

        // --------------------------------------------------------
        // 4: Number, $10 on 17; winning number 17.
        //
        // Current code returns 31 times the wager.
        // Expected:
        //   balance: 1000 -> 990 -> 1300.
        //   player_won = 1
        // --------------------------------------------------------

        random_num <= 32'd17;
        #20;

        command_type    <= CMD_NUMBER;
        selected_number <= 6'd17;
        bet_amount      <= 32'd10;
        command_valid   <= 1'b1;

        #10 command_valid <= 1'b0;

        #30 spin_done <= 1'b1;
        #10 spin_done <= 1'b0;

        #30;

        // --------------------------------------------------------
        // 5: Red, $100, winning number 0
        // Red bet automatically loses.
        //
        // Expected balance: 1300 -> 1200.
        // --------------------------------------------------------

        random_num <= 32'd0;
        #20;

        command_type  <= CMD_RED;
        bet_amount    <= 32'd100;
        command_valid <= 1'b1;

        #10 command_valid <= 1'b0;

        #30 spin_done <= 1'b1;
        #10 spin_done <= 1'b0;

        #30;

        // --------------------------------------------------------
        // 6: Red, $5000
        // Bet more money than the balance
        //
        // Expected:
        //   invalid_bet = 1
        //   balance remains 1200
        //   no spin
        // --------------------------------------------------------

        command_type  <= CMD_RED;
        bet_amount    <= 32'd5000;
        command_valid <= 1'b1;

        #10 command_valid <= 1'b0;

        #50;
        $stop;
    end


    // ------------------------------------------------------------
    // Run game FSM
    // ------------------------------------------------------------

    roulette_game_fsm U1 (
        .CLOCK_50(CLOCK_50),
        .reset(reset),
        .SW(10'd0),

        .command_valid(command_valid),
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

endmodule
