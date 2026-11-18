`timescale 1ns / 1ps

module testbench ();

    parameter CLOCK_PERIOD = 10;

    // Inputs
    reg         CLOCK_50;
    reg         reset;
    reg         unique_key_pressed;
    reg  [ 7:0] last_data_received;

    // Outputs
    wire        command_valid;
    wire [ 2:0] command_type;
    wire [31:0] bet_amount;
    wire [ 5:0] selected_number;
    wire [31:0] player_name;


    //Keyboard Key Codes
    parameter [7:0]
        KEY_KEYUP = 8'hF0,
        KEY_A = 8'h1C,
        KEY_B = 8'h32,
        KEY_C = 8'h21,
        KEY_D = 8'h23,
        KEY_E = 8'h24,
        KEY_F = 8'h2B,
        KEY_G = 8'h34,
        KEY_H = 8'h33,
        KEY_I = 8'h43,
        KEY_J = 8'h3B,
        KEY_K = 8'h42,
        KEY_L = 8'h4B,
        KEY_M = 8'h3A,
        KEY_N = 8'h31,
        KEY_O = 8'h44,
        KEY_P = 8'h4D,
        KEY_Q = 8'h15,
        KEY_R = 8'h2D,
        KEY_S = 8'h1B,
        KEY_T = 8'h2C,
        KEY_U = 8'h3C,
        KEY_V = 8'h2A,
        KEY_W = 8'h1D,
        KEY_X = 8'h22,
        KEY_Y = 8'h35,
        KEY_Z = 8'h1A,
        KEY_ENTER = 8'h5A,
        KEY_BKSP = 8'h66,
        KEY_0 = 8'h45,
        KEY_1 = 8'h16,
        KEY_2 = 8'h1E,
        KEY_3 = 8'h26,
        KEY_4 = 8'h25,
        KEY_5 = 8'h2E,
        KEY_6 = 8'h36,
        KEY_7 = 8'h3D,
        KEY_8 = 8'h3E,
        KEY_9 = 8'h46,
        KEY_KP_0 = 8'h70,
        KEY_KP_1 = 8'h69,
        KEY_KP_2 = 8'h72,
        KEY_KP_3 = 8'h7A,
        KEY_KP_4 = 8'h6B,
        KEY_KP_5 = 8'h73,
        KEY_KP_6 = 8'h74,
        KEY_KP_7 = 8'h6C,
        KEY_KP_8 = 8'h75,
        KEY_KP_9 = 8'h7D;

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




    initial begin
        CLOCK_50 <= 1'b0;
    end

    always begin : Clock_Generator
        #(CLOCK_PERIOD / 2) CLOCK_50 <= ~CLOCK_50;
    end

    // set reset for 1 clock
    initial begin
        reset <= 1'b1;
        #10 reset <= 1'b0;
    end

    /*
    format of clicking a button:

    last_data_received <= KEY_WANTED;
    unique_key_pressed <= 1'b1;
    #10 unique_key_pressed <= 1'b0;
    */
    initial begin
        unique_key_pressed <= 1'b0;
        last_data_received <= 8'h00;

        #20;

        // ************************************************
        // Set player name: KAIY
        // do keys P, Enter, K, A, I, Y, Enter
        // ************************************************
        last_data_received <= KEY_P;
        unique_key_pressed <= 1'b1;
        #10 unique_key_pressed <= 1'b0;

        #10 last_data_received <= KEY_ENTER;
        unique_key_pressed <= 1'b1;
        #10 unique_key_pressed <= 1'b0;

        #10 last_data_received <= KEY_K;
        unique_key_pressed <= 1'b1;
        #10 unique_key_pressed <= 1'b0;

        #10 last_data_received <= KEY_A;
        unique_key_pressed <= 1'b1;
        #10 unique_key_pressed <= 1'b0;

        #10 last_data_received <= KEY_I;
        unique_key_pressed <= 1'b1;
        #10 unique_key_pressed <= 1'b0;

        #10 last_data_received <= KEY_Y;
        unique_key_pressed <= 1'b1;
        #10 unique_key_pressed <= 1'b0;

        #10 last_data_received <= KEY_ENTER;
        unique_key_pressed <= 1'b1;
        #10 unique_key_pressed <= 1'b0;

        #30;

        // ************************************************
        // Red bet: $2026
        // do keys R, Enter, 2, 0, 2, 6, Enter
        // ************************************************
        #10 last_data_received <= KEY_R;
        unique_key_pressed <= 1'b1;
        #10 unique_key_pressed <= 1'b0;

        #10 last_data_received <= KEY_ENTER;
        unique_key_pressed <= 1'b1;
        #10 unique_key_pressed <= 1'b0;

        #10 last_data_received <= KEY_2;
        unique_key_pressed <= 1'b1;
        #10 unique_key_pressed <= 1'b0;

        #10 last_data_received <= KEY_0;
        unique_key_pressed <= 1'b1;
        #10 unique_key_pressed <= 1'b0;

        #10 last_data_received <= KEY_2;
        unique_key_pressed <= 1'b1;
        #10 unique_key_pressed <= 1'b0;

        #10 last_data_received <= KEY_6;
        unique_key_pressed <= 1'b1;
        #10 unique_key_pressed <= 1'b0;

        #10 last_data_received <= KEY_ENTER;
        unique_key_pressed <= 1'b1;
        #10 unique_key_pressed <= 1'b0;

        #30;

        // ************************************************
        // Hard Reset
        // ************************************************
        reset <= 1'b1;
        #10 reset <= 1'b0;

        #20;

        // ************************************************
        // Black bet: $100000
        // Do keys B, Enter, 1, 0, 0, 0, 0, 0, Enter
        // ************************************************
        last_data_received <= KEY_B;
        unique_key_pressed <= 1'b1;
        #10 unique_key_pressed <= 1'b0;

        #10 last_data_received <= KEY_ENTER;
        unique_key_pressed <= 1'b1;
        #10 unique_key_pressed <= 1'b0;

        #10 last_data_received <= KEY_1;
        unique_key_pressed <= 1'b1;
        #10 unique_key_pressed <= 1'b0;

        #10 last_data_received <= KEY_0;
        unique_key_pressed <= 1'b1;
        #10 unique_key_pressed <= 1'b0;

        #10 last_data_received <= KEY_0;
        unique_key_pressed <= 1'b1;
        #10 unique_key_pressed <= 1'b0;

        #10 last_data_received <= KEY_0;
        unique_key_pressed <= 1'b1;
        #10 unique_key_pressed <= 1'b0;

        #10 last_data_received <= KEY_0;
        unique_key_pressed <= 1'b1;
        #10 unique_key_pressed <= 1'b0;

        #10 last_data_received <= KEY_0;
        unique_key_pressed <= 1'b1;
        #10 unique_key_pressed <= 1'b0;

        #10 last_data_received <= KEY_ENTER;
        unique_key_pressed <= 1'b1;
        #10 unique_key_pressed <= 1'b0;

        #30;

        // ************************************************
        // Hard Reset
        // ************************************************
        reset <= 1'b1;
        #10 reset <= 1'b0;

        #20;

        // ************************************************
        // Number bet: $5 on number 15
        // Do keys N, Enter, 1, 5, Enter, 5, Enter
        // ************************************************
        last_data_received <= KEY_N;
        unique_key_pressed <= 1'b1;
        #10 unique_key_pressed <= 1'b0;

        #10 last_data_received <= KEY_ENTER;
        unique_key_pressed <= 1'b1;
        #10 unique_key_pressed <= 1'b0;

        #10 last_data_received <= KEY_1;
        unique_key_pressed <= 1'b1;
        #10 unique_key_pressed <= 1'b0;

        #10 last_data_received <= KEY_5;
        unique_key_pressed <= 1'b1;
        #10 unique_key_pressed <= 1'b0;

        #10 last_data_received <= KEY_ENTER;
        unique_key_pressed <= 1'b1;
        #10 unique_key_pressed <= 1'b0;

        #10 last_data_received <= KEY_5;
        unique_key_pressed <= 1'b1;
        #10 unique_key_pressed <= 1'b0;

        #10 last_data_received <= KEY_ENTER;
        unique_key_pressed <= 1'b1;
        #10 unique_key_pressed <= 1'b0;

        #20;

        // ************************************************************
        // Set player name: KAIU but try add extra letter and backspace
        // do keys P, Enter, K, A, I, Y, U, Bksp, Enter, U, Enter
        // ************************************************************
        last_data_received <= KEY_P;
        unique_key_pressed <= 1'b1;
        #10 unique_key_pressed <= 1'b0;

        #10 last_data_received <= KEY_ENTER;
        unique_key_pressed <= 1'b1;
        #10 unique_key_pressed <= 1'b0;

        #10 last_data_received <= KEY_K;
        unique_key_pressed <= 1'b1;
        #10 unique_key_pressed <= 1'b0;

        #10 last_data_received <= KEY_A;
        unique_key_pressed <= 1'b1;
        #10 unique_key_pressed <= 1'b0;

        #10 last_data_received <= KEY_I;
        unique_key_pressed <= 1'b1;
        #10 unique_key_pressed <= 1'b0;

        #10 last_data_received <= KEY_Y;
        unique_key_pressed <= 1'b1;
        #10 unique_key_pressed <= 1'b0;

        #10 last_data_received <= KEY_U;
        unique_key_pressed <= 1'b1;
        #10 unique_key_pressed <= 1'b0;

        #10 last_data_received <= KEY_BKSP;
        unique_key_pressed <= 1'b1;
        #10 unique_key_pressed <= 1'b0;

        #10 last_data_received <= KEY_ENTER;
        unique_key_pressed <= 1'b1;
        #10 unique_key_pressed <= 1'b0;

        #10 last_data_received <= KEY_U;
        unique_key_pressed <= 1'b1;
        #10 unique_key_pressed <= 1'b0;

        #10 last_data_received <= KEY_ENTER;
        unique_key_pressed <= 1'b1;
        #10 unique_key_pressed <= 1'b0;


        #50;
        $stop;
    end

    Keyboard_Command_FSM U1 (
        .CLOCK_50(CLOCK_50),
        .reset(reset),
        .unique_key_pressed(unique_key_pressed),
        .last_data_received(last_data_received),
        .command_valid(command_valid),
        .command_type(command_type),
        .bet_amount(bet_amount),
        .selected_number(selected_number),
        .player_name(player_name)
    );

endmodule
