module text_draw #(
    parameter nX = 9, nY = 8,               // 320x240
    parameter COLOR_DEPTH = 9,
    parameter N = 8,                        // Most characters str can hold
    parameter FONT_FILE = "./MIF/font_12x16.mif"
)(
    input wire Clock, Resetn,
    input wire go,                          // 1-clock start pulse
    input wire [nX-1:0] x0,                 // Top-left corner of the string
    input wire [nY-1:0] y0,
    input wire [8*N-1:0] str,               // ASCII, leftmost character in the top bits
    input wire [7:0] len,                   // How many characters to draw (1..N)
    input wire [COLOR_DEPTH-1:0] fg, bg,    // Text colour, background colour
    input wire opaque,                      // 1 = also paint background pixels (erases old text)
    output wire [nX-1:0] VGA_x,
    output wire [nY-1:0] VGA_y,
    output wire [COLOR_DEPTH-1:0] VGA_color,
    output wire VGA_write,
    output wire done
);
    // Character size
    localparam ROM_W = 12, ROM_H = 16;      // Size stored in the font ROM
    localparam CHAR_W = 6, CHAR_H = 8;      // Size drawn (every second ROM pixel)

    // ------------------------------------------------------------
    // 1. Counters: column -> row -> character (like a typewriter)
    // ------------------------------------------------------------
    reg       busy;                         // 1 while drawing
    reg [7:0] char_num;                     // Which character (0 = leftmost)
    reg [3:0] col, row;                     // Pixel inside the character

    wire last_col   = (col == CHAR_W - 1);
    wire last_row   = (row == CHAR_H - 1);
    wire last_char  = (char_num == len - 1);
    wire last_pixel = busy && last_col && last_row && last_char;

    always @(posedge Clock) begin
        if (!Resetn) begin
            busy <= 1'b0;
            char_num <= 8'd0; col <= 4'd0; row <= 4'd0;
        end
        else if (!busy) begin
            if (go) begin                   // Start at the first pixel
                busy <= 1'b1;
                char_num <= 8'd0; col <= 4'd0; row <= 4'd0;
            end
        end
        else if (!last_col)                 // Next column
            col <= col + 4'd1;
        else if (!last_row) begin           // Next row
            col <= 4'd0;
            row <= row + 4'd1;
        end
        else if (!last_char) begin          // Next character
            col <= 4'd0;
            row <= 4'd0;
            char_num <= char_num + 8'd1;
        end
        else begin                          // Finished
            col <= 4'd0;
            row <= 4'd0;
            busy <= 1'b0;
        end
    end

    // ------------------------------------------------------------
    // 2. Which glyph in the font: '0'-'9' -> 0..9, 'A'-'Z' -> 10..35
    // ------------------------------------------------------------
    wire [7:0] ch = str[8*(N-1-char_num) +: 8];     // Current character

    wire is_digit  = (ch >= "0" && ch <= "9");
    wire is_letter = (ch >= "A" && ch <= "Z");
    wire known     = is_digit || is_letter;         // Anything else is drawn blank

    wire [5:0] glyph = is_digit  ? ch - "0" :
                       is_letter ? ch - "A" + 8'd10 : 6'd0;

    // ------------------------------------------------------------
    // 3. Font ROM lookup (1 bit per pixel, 12 x 16 = 192 bits per glyph)
    //    Reading only the odd rows and columns shrinks 12 x 16 to 6 x 8.
    // ------------------------------------------------------------
    wire [3:0]  rom_col = 2*col + 1;
    wire [3:0]  rom_row = 2*row + 1;
    wire [12:0] addr    = glyph * (ROM_W*ROM_H) + rom_row * ROM_W + rom_col;
    wire        font_bit;                           // 1 = part of the letter

    object_mem FONT (.address(addr), .clock(Clock), .q(font_bit));
        defparam FONT.n = 1;
        defparam FONT.Mn = 13;
        defparam FONT.INIT_FILE = FONT_FILE;

    // ------------------------------------------------------------
    // 4. Delay everything by 1 clock: the ROM answers one clock late,
    //    so the position must wait one clock to match its answer.
    // ------------------------------------------------------------
    reg [nX-1:0] x_d;
    reg [nY-1:0] y_d;
    reg          busy_d, known_d, last_d;

    always @(posedge Clock) begin
        x_d     <= x0 + char_num * CHAR_W + col;
        y_d     <= y0 + row;
        known_d <= known;
        busy_d  <= Resetn ? busy       : 1'b0;
        last_d  <= Resetn ? last_pixel : 1'b0;
    end

    // ------------------------------------------------------------
    // 5. Outputs
    // ------------------------------------------------------------
    wire is_text = known_d && font_bit;             // 1 = text pixel, 0 = background

    assign VGA_x     = x_d;
    assign VGA_y     = y_d;
    assign VGA_color = is_text ? fg : bg;
    assign VGA_write = busy_d && (is_text || opaque);
    assign done      = last_d;
endmodule
