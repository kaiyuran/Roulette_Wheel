// FSM for processing keyboard commands for the roulette game

/*
This FSM has the following states:
1. STATE_IDLE:
2. STATE_BET_AMOUNT: Waiting for the user to enter a bet amount (digits only) then move to STATE_SUBMIT
3. STATE_NUMBER_BET: Waiting for the user to enter a number to bet on (1-36) then move to STATE_BET_AMOUNT
4. STATE_ENTER_NAME: take in a 4 character name for the player then move to STATE_SUBMIT
5. STATE_SUBMIT: set command_valid to 1 if everythings fine then go back to STATE_IDLE

*/


module Keyboard_Command_FSM (
    input              CLOCK_50,
    input              reset,               // Active High
    input              unique_key_pressed,
    input       [ 7:0] last_data_received,  // Key Pressed
    output reg         command_valid,
    output reg  [ 2:0] command_type,
    output reg  [31:0] bet_amount,
    output reg  [ 5:0] selected_number,
    output reg  [31:0] player_name,
    output wire [ 1:0] typing_kind,
    output wire [ 2:0] typing_name_length
);

    parameter [7:0]
        KEY_R     = 8'h2D,
        KEY_B     = 8'h32,
        KEY_N     = 8'h31,
        KEY_P  = 8'h4D,
        KEY_ENTER = 8'h5A,
        KEY_BKSP  = 8'h66;


    // FSM States
    parameter [2:0]
        STATE_IDLE       = 3'd0,
        STATE_BET_AMOUNT = 3'd1,
        STATE_NUMBER_BET = 3'd2,
        STATE_ENTER_NAME = 3'd3,
        STATE_SUBMIT     = 3'd4;

    // Command Types
    parameter [2:0]
        CMD_NONE   = 3'd0,
        CMD_RED    = 3'd1,
        CMD_BLACK  = 3'd2,
        CMD_NUMBER = 3'd3,
        CMD_NAME   = 3'd4;


    parameter [5:0] MAX_NUMBER = 6'd36;  // Number of slices on the roulette wheel 0-36

    reg [2:0] state;
    reg [2:0] next_state;
    // 0 = no, 1 = bet amount, 2 = bet number, 3 = name
    assign typing_kind = (state == STATE_BET_AMOUNT) ? 2'd1 :
                         (state == STATE_NUMBER_BET) ? 2'd2 :
                         (state == STATE_ENTER_NAME) ? 2'd3 : 2'd0;
    assign typing_name_length = player_name_tick;

    reg  [2:0] player_name_tick;  // Tick counter for player name max 4
    reg        number_started;
    reg  [7:0] pending_command;  // Store previous command key pressed thats read when enter pressed

    wire [7:0] ascii_char;
    wire       ascii_valid;
    wire [3:0] digit;
    wire       digit_valid;

    // decoders to convert ps2 codes to ascii and digit
    Key_To_ASCII ASCII_Decoder (
        .key_code(last_data_received),
        .ascii_char(ascii_char),
        .ascii_valid(ascii_valid)
    );

    Key_To_Digit Digit_Decoder (
        .key_code(last_data_received),
        .digit(digit),
        .digit_valid(digit_valid)
    );

    // FSM next-state logic
    always @(*) begin
        case (state)
            STATE_IDLE: begin
                if (unique_key_pressed && (last_data_received == KEY_ENTER)) begin
                    case (pending_command)
                        KEY_R:   next_state = STATE_BET_AMOUNT;
                        KEY_B:   next_state = STATE_BET_AMOUNT;
                        KEY_N:   next_state = STATE_NUMBER_BET;
                        KEY_P:   next_state = STATE_ENTER_NAME;
                        default: next_state = STATE_IDLE;
                    endcase
                end else begin
                    next_state = STATE_IDLE;
                end
            end

            STATE_NUMBER_BET: begin
                if (unique_key_pressed && (last_data_received == KEY_ENTER) &&
                    number_started && (selected_number >= 1) &&
                    (selected_number <= MAX_NUMBER)) // Only move to bet amount if a number has been entered
                    next_state = STATE_BET_AMOUNT;
                else next_state = STATE_NUMBER_BET;
            end

            STATE_BET_AMOUNT: begin
                if (unique_key_pressed && (last_data_received == KEY_ENTER) &&
                    (bet_amount != 0)) // Only move to submit if a bet amount has been entered
                    next_state = STATE_SUBMIT;
                else next_state = STATE_BET_AMOUNT;
            end

            STATE_ENTER_NAME: begin  // Only move to submit if 4 characters have been entered
                if (unique_key_pressed && (last_data_received == KEY_ENTER) &&
                    (player_name_tick == 3'd4))
                    next_state = STATE_SUBMIT;
                else next_state = STATE_ENTER_NAME;
            end

            STATE_SUBMIT: next_state = STATE_IDLE;
            default: next_state = STATE_IDLE;
        endcase
    end

    // FSM data logic: update on clock edge
    always @(posedge CLOCK_50) begin
        if (reset) begin
            state            <= STATE_IDLE;
            command_valid    <= 1'b0;
            command_type     <= CMD_NONE;
            bet_amount       <= 32'd0;
            selected_number  <= 6'd0;
            player_name      <= 32'd0;
            player_name_tick <= 3'd0;
            number_started   <= 1'b0;
            pending_command  <= 8'd0;
        end else begin
            state <= next_state;
            command_valid <= 1'b0;

            case (state)
                STATE_IDLE: begin
                    if (unique_key_pressed) begin

                        // Store command
                        pending_command <= last_data_received;

                        // Set command type based on the previous key pressed
                        if (last_data_received == KEY_ENTER) begin
                            case (pending_command)

                                KEY_R: begin
                                    command_type <= CMD_RED;
                                    bet_amount   <= 32'd0;
                                end

                                KEY_B: begin
                                    command_type <= CMD_BLACK;
                                    bet_amount   <= 32'd0;
                                end

                                KEY_N: begin
                                    command_type    <= CMD_NUMBER;
                                    selected_number <= 6'd0;
                                    number_started  <= 1'b0;
                                end

                                KEY_P: begin
                                    command_type     <= CMD_NAME;
                                    player_name      <= 32'd0;
                                    player_name_tick <= 3'd0;
                                end

                                default: begin
                                    command_type <= CMD_NONE;
                                end
                            endcase

                            pending_command <= 8'h00;  // reset pending in case it accidently comes back early
                        end
                    end
                end

                STATE_NUMBER_BET: begin // Ensure number between 1 and MAX_NUMBER is entered and not blank efore moving to the next state
                    if (unique_key_pressed) begin
                        if (last_data_received == KEY_ENTER) begin
                            if (number_started && (selected_number >= 1) &&
                                (selected_number <= MAX_NUMBER)) begin
                                bet_amount <= 32'd0; //reset bet amount to 0 before moving to STATE_BET_AMOUNT
                            end

                        end else if (last_data_received == KEY_BKSP) begin
                            if (number_started) begin
                                if (selected_number < 10) begin  // case where only 1 digit is left, reset to 0 and set number_started to false
                                    selected_number <= 6'd0;
                                    number_started  <= 1'b0;
                                end else begin  // Remove the last decimal digit
                                    selected_number <= selected_number / 6'd10;
                                end
                            end


                        end else if (digit_valid) begin
                            if (!number_started) begin
                                selected_number <= digit;
                                number_started  <= 1'b1;
                            end else if ((selected_number * 10 + digit) <= MAX_NUMBER) begin
                                selected_number <= selected_number * 10 + digit;  //append dec digit
                            end
                        end
                    end
                end

                STATE_BET_AMOUNT: begin // makes sure a bet amount is entered before moving to the next state
                    if (unique_key_pressed) begin
                        if (last_data_received == KEY_BKSP) begin
                            bet_amount <= bet_amount / 32'd10;

                        end else if (digit_valid) begin
                            bet_amount <= bet_amount * 10 + digit;
                        end
                    end
                end

                STATE_ENTER_NAME: begin
                    if (unique_key_pressed && (last_data_received != KEY_ENTER)) begin
                        if (last_data_received == KEY_BKSP) begin
                            if (player_name_tick != 0) begin
                                player_name      <= player_name >> 8;
                                player_name_tick <= player_name_tick - 1'b1;
                            end
                        end else if (ascii_valid && (player_name_tick < 3'd4)) begin
                            player_name <= {player_name[23:0], ascii_char};
                            player_name_tick <= player_name_tick + 1'b1;
                        end
                    end
                end

                STATE_SUBMIT: begin
                    command_valid <= 1'b1;
                end
            endcase
        end
    end

endmodule
