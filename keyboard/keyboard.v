
module keyboard (
    // Inputs
    input CLOCK_50,

    // Bidirectionals
    inout PS2_CLK,
    inout PS2_DAT,

    // Fsm outputs

    input         reset,
    output        command_valid,
    output [ 2:0] command_type,
    output [31:0] bet_amount,
    output [ 5:0] selected_number,
    output [31:0] player_name,
    output [ 1:0] typing_kind

);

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

    /*****************************************************************************
 *                 Internal Wires and Registers Declarations                 *
 *****************************************************************************/

    // Internal Wires
    wire [7:0] ps2_key_data;
    wire       ps2_key_pressed;
    // Internal Registers
    reg  [7:0] curr_data_recieved;
    reg  [7:0] last_data_received;
    reg        unique_key_pressed;

    /*****************************************************************************
 *                         Finite State Machine(s)                           *
 *****************************************************************************/

    Keyboard_Command_FSM Command_FSM (
        .CLOCK_50(CLOCK_50),
        .reset(reset),
        .unique_key_pressed(unique_key_pressed),
        .last_data_received(last_data_received),
        .command_valid(command_valid),
        .command_type(command_type),
        .bet_amount(bet_amount),
        .selected_number(selected_number),
        .player_name(player_name),
        .typing_kind(typing_kind)
    );

    // only pulses unique_key_pressed for one clock cycle when a key is released, and stores the released key's code in last_data_received
    always @(posedge CLOCK_50) begin
        if (reset) begin
            unique_key_pressed <= 1'b0;
            curr_data_recieved <= 8'h00;
            last_data_received <= 8'h00;
        end else begin
            unique_key_pressed <= 1'b0;  // default: pulse is off

            if (ps2_key_pressed == 1'b1) begin
                // If the previous byte was F0, this byte is the released key.
                if (curr_data_recieved == KEY_KEYUP) begin
                    unique_key_pressed <= 1'b1;
                    last_data_received <= ps2_key_data;
                end

                curr_data_recieved <= ps2_key_data;
            end
        end
    end

    /*****************************************************************************
 *                              Internal Modules                             *
 *****************************************************************************/

    PS2_Controller PS2 (
        // Inputs
        .CLOCK_50(CLOCK_50),
        .reset   (reset),

        // Bidirectionals
        .PS2_CLK(PS2_CLK),
        .PS2_DAT(PS2_DAT),

        // Outputs
        .received_data(ps2_key_data),
        .received_data_en(ps2_key_pressed)
    );

endmodule


// helper modules

module digit_decoder (
    input  wire [7:0] key_code,
    output reg  [3:0] digit
);
    always @(*) begin
        case (key_code)
            8'h45:   digit = 4'd0;
            8'h16:   digit = 4'd1;
            8'h1E:   digit = 4'd2;
            8'h26:   digit = 4'd3;
            8'h25:   digit = 4'd4;
            8'h2E:   digit = 4'd5;
            8'h36:   digit = 4'd6;
            8'h3D:   digit = 4'd7;
            8'h3E:   digit = 4'd8;
            8'h46:   digit = 4'd9;
            default: digit = 4'hF;
        endcase
    end
endmodule


// Convert hex digit to 7-segment display code
module hex_to_7seg (
    input  wire [3:0] hex_value,
    output reg  [6:0] segments
);

    always @(*) begin
        case (hex_value)
            4'h0: segments = 7'b1000000;
            4'h1: segments = 7'b1111001;
            4'h2: segments = 7'b0100100;
            4'h3: segments = 7'b0110000;
            4'h4: segments = 7'b0011001;
            4'h5: segments = 7'b0010010;
            4'h6: segments = 7'b0000010;
            4'h7: segments = 7'b1111000;
            4'h8: segments = 7'b0000000;
            4'h9: segments = 7'b0010000;
            4'hA: segments = 7'b0001000;
            4'hB: segments = 7'b0000011;
            4'hC: segments = 7'b1000110;
            4'hD: segments = 7'b0100001;
            4'hE: segments = 7'b0000110;
            4'hF: segments = 7'b0001110;
            default: segments = 7'b1111111;
        endcase
    end

endmodule



// Converts All PS2 codes to ASCII character.
module ALL_Key_To_ASCII (
    input [7:0] key_code,
    output reg [15:0] ascii_char,
    output reg ascii_valid
);



    //Keyboard Key Codes
    parameter [7:0]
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
        KEY_KP_9 = 8'h7D,
        KEY_ENTER = 8'h5A,
        KEY_BKSP  = 8'h66;

    always @(*) begin
        ascii_char  = 16'h0000;
        ascii_valid = 1'b1;

        case (key_code)
            KEY_A: ascii_char = " A";
            KEY_B: ascii_char = " B";
            KEY_C: ascii_char = " C";
            KEY_D: ascii_char = " D";
            KEY_E: ascii_char = " E";
            KEY_F: ascii_char = " F";
            KEY_0: ascii_char = " 0";
            KEY_1: ascii_char = " 1";
            KEY_2: ascii_char = " 2";
            KEY_3: ascii_char = " 3";
            KEY_4: ascii_char = " 4";
            KEY_5: ascii_char = " 5";
            KEY_6: ascii_char = " 6";
            KEY_7: ascii_char = " 7";
            KEY_8: ascii_char = " 8";
            KEY_9: ascii_char = " 9";
            KEY_KP_0: ascii_char = " 0";
            KEY_KP_1: ascii_char = " 1";
            KEY_KP_2: ascii_char = " 2";
            KEY_KP_3: ascii_char = " 3";
            KEY_KP_4: ascii_char = " 4";
            KEY_KP_5: ascii_char = " 5";
            KEY_KP_6: ascii_char = " 6";
            KEY_KP_7: ascii_char = " 7";
            KEY_KP_8: ascii_char = " 8";
            KEY_KP_9: ascii_char = " 9";
            KEY_ENTER: ascii_char = "E ";
            KEY_BKSP: ascii_char = "B ";

            default: ascii_valid = 1'b0;
        endcase
    end

endmodule


module displayAscii (
    input  wire [7:0] ascii_char,
    output reg  [6:0] HEX0
);
    always @(*) begin
        case (ascii_char)
            "A": HEX0 = 7'b0001000;
            "B": HEX0 = 7'b0000011;
            "C": HEX0 = 7'b1000110;
            "D": HEX0 = 7'b0100001;
            "E": HEX0 = 7'b0000110;
            "F": HEX0 = 7'b0001110;
            "G": HEX0 = 7'b1000010;
            "H": HEX0 = 7'b0001001;
            "I": HEX0 = 7'b1111001;
            "J": HEX0 = 7'b1100001;
            "K": HEX0 = 7'b0001010;
            "L": HEX0 = 7'b1000111;
            "M": HEX0 = 7'b0101010;
            "N": HEX0 = 7'b0101011;
            "O": HEX0 = 7'b1000000;
            "P": HEX0 = 7'b0001100;
            "Q": HEX0 = 7'b0011000;
            "R": HEX0 = 7'b0101111;
            "S": HEX0 = 7'b0010010;
            "T": HEX0 = 7'b0000111;
            "U": HEX0 = 7'b1000001;
            "V": HEX0 = 7'b1100011;
            "W": HEX0 = 7'b1010101;
            "X": HEX0 = 7'b0001001;
            "Y": HEX0 = 7'b0010001;
            "Z": HEX0 = 7'b0100100;
            "0": HEX0 = 7'b1000000;
            "1": HEX0 = 7'b1111001;
            "2": HEX0 = 7'b0100100;
            "3": HEX0 = 7'b0110000;
            "4": HEX0 = 7'b0011001;
            "5": HEX0 = 7'b0010010;
            "6": HEX0 = 7'b0000010;
            "7": HEX0 = 7'b1111000;
            "8": HEX0 = 7'b0000000;
            "9": HEX0 = 7'b0010000;
            default: HEX0 = 7'b1111111;
        endcase
    end
endmodule
