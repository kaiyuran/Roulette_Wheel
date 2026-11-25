// Converts PS2 to hex number
module Key_To_Digit (
    key_code,
    digit,
    digit_valid
);

    input [7:0] key_code;
    output reg [3:0] digit;
    output reg digit_valid;

    //Keyboard Key Codes
    parameter [7:0]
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
        digit       = 4'd0;
        digit_valid = 1'b1;

        case (key_code)
            KEY_0: digit = 4'd0;
            KEY_1: digit = 4'd1;
            KEY_2: digit = 4'd2;
            KEY_3: digit = 4'd3;
            KEY_4: digit = 4'd4;
            KEY_5: digit = 4'd5;
            KEY_6: digit = 4'd6;
            KEY_7: digit = 4'd7;
            KEY_8: digit = 4'd8;
            KEY_9: digit = 4'd9;
            KEY_KP_0: digit = 4'd0;
            KEY_KP_1: digit = 4'd1;
            KEY_KP_2: digit = 4'd2;
            KEY_KP_3: digit = 4'd3;
            KEY_KP_4: digit = 4'd4;
            KEY_KP_5: digit = 4'd5;
            KEY_KP_6: digit = 4'd6;
            KEY_KP_7: digit = 4'd7;
            KEY_KP_8: digit = 4'd8;
            KEY_KP_9: digit = 4'd9;

            default: digit_valid = 1'b0;
        endcase
    end

endmodule
