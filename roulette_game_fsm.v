module roulette_game_fsm (
    input wire CLOCK_50,
    input wire [9:0] SW,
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
    output reg [1:0] gameWinState, // 0 = playing, 1 = win, 2 = lose

    // One-clock-cycle pulse to start the wheel
    output reg spinning
);

    // ------------------------------------------------------------
    // Commands and states
    // ------------------------------------------------------------

    parameter [ 2:0] CMD_RED     = 3'd1, CMD_BLACK = 3'd2, CMD_NUMBER = 3'd3;

    parameter [ 1:0] WAIT_BET    = 2'd0, SPIN = 2'd1, PAY = 2'd2, GAME_OVER = 2'd3;

    parameter [ 5:0] MAX_NUMBER  = 6'd36;

    parameter [31:0] MAX_BALANCE = 32'hFFFFFFFF;
    parameter [31:0] WIN_BALANCE = 32'd20000;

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

    // Latest LFSR value in 0->36. The bottom 6 bits are 0->63; values above 36 are
    // skipped
    reg [5:0] rand37;
    always @(posedge CLOCK_50)
        if (reset) rand37 <= 6'd0;
        else if (random_num[5:0] <= MAX_NUMBER) rand37 <= random_num[5:0];

    // ------------------------------------------------------------
    // Win checks
    //
    // Custom wheel:
    //  Red = 1, Black = 0
    // Based on the standard roulette wheel layout, with 0 as green autolose
    //   Zero = automatic loss in out game
    // ------------------------------------------------------------

    reg isRed;
    always @(*) begin
        case (winning_number)
            6'd32: isRed = 1'b1;
            6'd15: isRed = 1'b0;
            6'd19: isRed = 1'b1;
            6'd4: isRed = 1'b0;
            6'd21: isRed = 1'b1;
            6'd2: isRed = 1'b0;
            6'd25: isRed = 1'b1;
            6'd17: isRed = 1'b0;
            6'd34: isRed = 1'b1;
            6'd6: isRed = 1'b0;
            6'd27: isRed = 1'b1;
            6'd13: isRed = 1'b0;
            6'd36: isRed = 1'b1;
            6'd11: isRed = 1'b0;
            6'd30: isRed = 1'b1;
            6'd8: isRed = 1'b0;
            6'd23: isRed = 1'b1;
            6'd10: isRed = 1'b0;
            6'd5: isRed = 1'b1;
            6'd24: isRed = 1'b0;
            6'd16: isRed = 1'b1;
            6'd33: isRed = 1'b0;
            6'd1: isRed = 1'b1;
            6'd20: isRed = 1'b0;
            6'd14: isRed = 1'b1;
            6'd31: isRed = 1'b0;
            6'd9: isRed = 1'b1;
            6'd22: isRed = 1'b0;
            6'd18: isRed = 1'b1;
            6'd29: isRed = 1'b0;
            6'd7: isRed = 1'b1;
            6'd28: isRed = 1'b0;
            6'd12: isRed = 1'b1;
            6'd35: isRed = 1'b0;
            6'd3: isRed = 1'b1;
            6'd26: isRed = 1'b0;
            default: isRed = 1'b0;  // 
        endcase
    end
    wire win;

    assign win =
    (winning_number != 6'd0) &&
    (winning_number <= 6'd36) &&
    (
        ((bet_type == CMD_RED) && isRed) ||

        ((bet_type == CMD_BLACK) && !isRed) ||

        ((bet_type == CMD_NUMBER) &&
        (bet_number == winning_number))
    );


    // ------------------------------------------------------------
    // Payout
    //   Red/black: 2x payout
    //   Number:    30x payout
    // ------------------------------------------------------------

    wire [31:0] remaining_room;

    // The maximum amount that can be added to the balance without overflowing beyonf 32'hFFFFFFFF
    assign remaining_room = MAX_BALANCE - balance;

    // If wager is greater than this limit, the payout would make
    // the balance exceed the largest unsigned 32-bit value.
    wire colour_overflow;
    wire number_overflow;

    assign colour_overflow = (wager > (remaining_room >> 1));  // div by 2
    assign number_overflow = (wager > (remaining_room / 32'd30));  //div by 30 form roulette rules

    // ------------------------------------------------------------
    // Next State Logic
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
                next_state = GAME_OVER;
            end

            GAME_OVER: begin
                // Check the updated balance after PAY. Hold here when finished.
                if (balance == 32'd0 || balance > WIN_BALANCE)
                    next_state = GAME_OVER;
                else
                    next_state = WAIT_BET;
            end

            default: begin
                next_state = WAIT_BET;
            end

        endcase
    end

    // ------------------------------------------------------------
    //  State Logic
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
            gameWinState   <= 2'd0;
            spinning       <= 1'b0;

        end else begin
            state <= next_state;

            // Default: no new spin start this cycle.
            spinning <= 1'b0;

            // update saved name if load_name is high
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
                            winning_number <= (SW[9] && SW[5:0] <= 6'd36) ? SW[5:0] : rand37;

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
                    // do nothing rlly, just wait for spin_done
                end

                GAME_OVER: begin
                    if (balance == 32'd0)
                        gameWinState <= 2'd2;
                    else if (balance > WIN_BALANCE)
                        gameWinState <= 2'd1;
                    else
                        gameWinState <= 2'd0;
                end

                PAY: begin
                    player_won   <= win;
                    result_valid <= 1'b1;

                    if (win) begin

                        if (bet_type == CMD_NUMBER) begin
                            if (number_overflow) balance <= MAX_BALANCE;
                            else
                                balance <= balance + (wager * 32'd31); //31 because return bet amt too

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
