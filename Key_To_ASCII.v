// Converts PS2 to ASCII character.
module Key_To_ASCII (
    key_code,
    ascii_char,
    ascii_valid
);

    input [7:0] key_code;
    output reg [7:0] ascii_char;
    output reg ascii_valid;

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
        KEY_KP_9 = 8'h7D;


    always @(*) begin
        ascii_char  = 8'h00;
        ascii_valid = 1'b1;

        case (key_code)
            KEY_A: ascii_char = "A";
            KEY_B: ascii_char = "B";
            KEY_C: ascii_char = "C";
            KEY_D: ascii_char = "D";
            KEY_E: ascii_char = "E";
            KEY_F: ascii_char = "F";
            KEY_G: ascii_char = "G";
            KEY_H: ascii_char = "H";
            KEY_I: ascii_char = "I";
            KEY_J: ascii_char = "J";
            KEY_K: ascii_char = "K";
            KEY_L: ascii_char = "L";
            KEY_M: ascii_char = "M";
            KEY_N: ascii_char = "N";
            KEY_O: ascii_char = "O";
            KEY_P: ascii_char = "P";
            KEY_Q: ascii_char = "Q";
            KEY_R: ascii_char = "R";
            KEY_S: ascii_char = "S";
            KEY_T: ascii_char = "T";
            KEY_U: ascii_char = "U";
            KEY_V: ascii_char = "V";
            KEY_W: ascii_char = "W";
            KEY_X: ascii_char = "X";
            KEY_Y: ascii_char = "Y";
            KEY_Z: ascii_char = "Z";
            KEY_0: ascii_char = "0";
            KEY_1: ascii_char = "1";
            KEY_2: ascii_char = "2";
            KEY_3: ascii_char = "3";
            KEY_4: ascii_char = "4";
            KEY_5: ascii_char = "5";
            KEY_6: ascii_char = "6";
            KEY_7: ascii_char = "7";
            KEY_8: ascii_char = "8";
            KEY_9: ascii_char = "9";
            KEY_KP_0: ascii_char = "0";
            KEY_KP_1: ascii_char = "1";
            KEY_KP_2: ascii_char = "2";
            KEY_KP_3: ascii_char = "3";
            KEY_KP_4: ascii_char = "4";
            KEY_KP_5: ascii_char = "5";
            KEY_KP_6: ascii_char = "6";
            KEY_KP_7: ascii_char = "7";
            KEY_KP_8: ascii_char = "8";
            KEY_KP_9: ascii_char = "9";


            default: ascii_valid = 1'b0;
        endcase
    end

endmodule
