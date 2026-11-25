module roulette_game_fsm (
    input wire CLOCK_50,
    input wire reset,

    // Keyboard inputs
    input wire command_valid,
    input wire [2:0] command_type,
    input wire [31:0] bet_amount,
    input wire [31:0] player_name,
    input wire [5:0] selected_number,

    // RNG and name input
    input wire [31:0] random_num,
    input wire load_name,

    // From the wheel animation
    input wire spin_done,

    // Saved game information
    output reg [31:0] balance,
    output reg [31:0] saved_name,
    output reg [31:0] wager,
    output reg [ 2:0] bet_type,
    output reg [ 5:0] bet_number,

    // Wheel result
    output reg [5:0] winning_number,

    // Status signals
    output reg invalid_bet,
    output reg result_valid,
    output reg player_won,

    // One-clock-cycle pulse to start the wheel
    output reg spinning
);

    // ------------------------------------------------------------
    // Commands and states
    // ------------------------------------------------------------

    parameter [ 2:0] CMD_RED     = 3'd1, CMD_BLACK = 3'd2, CMD_NUMBER = 3'd3;

    parameter [ 1:0] WAIT_BET    = 2'd0, SPIN = 2'd1, PAY = 2'd2;

    parameter [ 5:0] MAX_NUMBER  = 6'd36;

    parameter [31:0] MAX_BALANCE = 32'hFFFFFFFF;

    reg [1:0] state;
    reg [1:0] next_state;

    // ------------------------------------------------------------
    // Bet validation
    // ------------------------------------------------------------

    wire is_bet_command;

    assign is_bet_command =
        command_valid &&
        ((command_type == CMD_RED) ||
         (command_type == CMD_BLACK) ||
         (command_type == CMD_NUMBER));

    wire valid_bet;

    assign valid_bet =
        (bet_amount != 32'd0) &&
        (bet_amount <= balance) &&
        ((command_type != CMD_NUMBER) ||
         ((selected_number >= 6'd1) &&
          (selected_number <= MAX_NUMBER)));

    // ------------------------------------------------------------
    // Win calculation
    //
    // Custom wheel:
    //   Odd  = red
    //   Even = black
    //   Zero = automatic loss
    // ------------------------------------------------------------

    wire win;

    assign win =
        ((bet_type == CMD_RED) &&
         (winning_number != 6'd0) &&
         winning_number[0]) ||

        ((bet_type == CMD_BLACK) &&
         (winning_number != 6'd0) &&
         !winning_number[0]) ||

        ((bet_type == CMD_NUMBER) &&
         (bet_number == winning_number));

    // ------------------------------------------------------------
    // Payout calculations
    //
    // The wager has already been subtracted from balance.
    // A win returns:
    //   Red/black: 2 times wager
    //   Number:    30 times wager
    // ------------------------------------------------------------

    wire [31:0] remaining_room;

    assign remaining_room = MAX_BALANCE - balance;

    // If wager is greater than this limit, the payout would make
    // the balance exceed the largest unsigned 32-bit value.
    wire colour_overflow;
    wire number_overflow;

    assign colour_overflow = (wager > (remaining_room >> 1)); // div by 2
    assign number_overflow = (wager > (remaining_room / 32'd30)); //div by 30 form roulette rules

    // ------------------------------------------------------------
    // 1. NEXT-STATE LOGIC
    // ------------------------------------------------------------

    always @(*) begin
        next_state = state;

        case (state)

            WAIT_BET: begin
                if (is_bet_command && valid_bet) next_state = SPIN;
            end

            SPIN: begin
                if (spin_done) next_state = PAY;
            end

            PAY: begin
                next_state = WAIT_BET;
            end

            default: begin
                next_state = WAIT_BET;
            end

        endcase
    end

    // ------------------------------------------------------------
    // 2. STATE REGISTER AND GAME ACTIONS
    // ------------------------------------------------------------

    always @(posedge CLOCK_50) begin
        if (reset) begin
            state          <= WAIT_BET;

            balance        <= 32'd1000;
            saved_name     <= "JOHN";
            wager          <= 32'd0;
            bet_type       <= 3'd0;
            bet_number     <= 6'd0;
            winning_number <= 6'd0;

            invalid_bet    <= 1'b0;
            result_valid   <= 1'b0;
            player_won     <= 1'b0;
            spinning       <= 1'b0;

        end else begin
            state <= next_state;

            // Default: no new spin start this cycle.
            spinning <= 1'b0;

            // A submitted name can update in any game state.
            if (load_name) saved_name <= player_name;

            case (state)

                WAIT_BET: begin
                    if (is_bet_command) begin

                        if (valid_bet) begin
                            // Save the bet.
                            wager          <= bet_amount;
                            bet_type       <= command_type;
                            bet_number     <= selected_number;

                            // Subtract the wager.
                            balance        <= balance - bet_amount;

                            // Select a winning number from 0 to 36.
                            winning_number <= random_num % (MAX_NUMBER + 1'b1);

                            // Start pulse. The ball module sees it on
                            // the next clock edge, when the new
                            // winning_number is already available.
                            spinning       <= 1'b1;

                            invalid_bet    <= 1'b0;
                            result_valid   <= 1'b0;

                        end else begin
                            invalid_bet <= 1'b1;
                        end

                    end
                end

                SPIN: begin
                    // Wait for spin_done from the animation.
                end

                PAY: begin
                    player_won   <= win;
                    result_valid <= 1'b1;

                    if (win) begin

                        if (bet_type == CMD_NUMBER) begin
                            if (number_overflow) balance <= MAX_BALANCE;
                            else balance <= balance + (wager * 32'd30);

                        end else begin
                            if (colour_overflow) balance <= MAX_BALANCE;
                            else balance <= balance + (wager << 1);
                        end

                    end
                end

            endcase
        end
    end

endmodule
