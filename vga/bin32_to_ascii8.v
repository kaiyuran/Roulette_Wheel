module binary_to_ascii_decimal (
    input wire [31:0] binary_value,

    // Ten ASCII characters, most significant digit first
    output reg [79:0] ascii_digits
);

    reg [31:0] temp;
    reg        blank;
    integer i;

    always @(*) begin
        temp = binary_value;

        // Fill from rightmost digit to leftmost digit.
        for (i = 0; i < 10; i = i + 1) begin
            // ASCII '0' is 8'h30.
            ascii_digits[i * 8 +: 8] = "0" + (temp % 10);
            temp = temp / 10;
        end

        // Replace leading zeros with spaces (the last digit is always kept).
        blank = 1'b1;
        for (i = 9; i > 0; i = i - 1)
            if (blank && ascii_digits[i * 8 +: 8] == "0")
                ascii_digits[i * 8 +: 8] = " ";
            else
                blank = 1'b0;
    end

endmodule