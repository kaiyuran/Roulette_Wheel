// text_draw.v - draws an ASCII string into the vga_adapter framebuffer using the
// 12x16 glyph ROM font_12x16.mif (built from MIF/glyph_*.mif by merge_glyphs.py).
// Supports 0-9 and A-Z; any other code (space, 8'h00 padding) is blank.
// Pulse `go` for one cycle; `done` pulses with the last pixel.
// Draw time = N * 192 cycles + 1 (e.g. N = 8: 1537 cycles = 31 us at 50 MHz).

module text_draw #(
    parameter nX = 9, nY = 8,               // 320x240
    parameter COLOR_DEPTH = 9,
    parameter N = 8,                        // number of characters
    parameter FONT_FILE = "./MIF/font_12x16.mif"
)(
    input  wire Clock, Resetn,
    input  wire go,                         // 1-cycle start pulse
    input  wire [nX-1:0] x0,                // top-left corner of the string
    input  wire [nY-1:0] y0,
    input  wire [8*N-1:0] str,              // ASCII; leftmost character in the MSBs
    input  wire [7:0] len,                  // characters to draw (1..N), from the left of str
    input  wire [COLOR_DEPTH-1:0] fg, bg,   // text / background colours
    input  wire opaque,                     // 1: also paint bg pixels (overwrites old text)
    output wire [nX-1:0] VGA_x,
    output wire [nY-1:0] VGA_y,
    output wire [COLOR_DEPTH-1:0] VGA_color,
    output wire VGA_write,
    output wire done
);
    localparam FW = 12, FH = 16;            // glyph size in the font ROM (192 bits per glyph)
    localparam GW = 6,  GH = 8;             // drawn size: every second ROM pixel

    reg        busy;
    reg [7:0]  ci;                          // character index
    reg [3:0]  px, py;                      // pixel position inside the glyph

    // ASCII -> glyph index (0-9 -> 0..9, A-Z -> 10..35)
    wire [7:0] ch = str[8*(N-1-ci) +: 8];
    reg  [5:0] gidx;
    reg        known;
    always @(*) begin
        if (ch >= "0" && ch <= "9")      begin gidx = ch - "0";      known = 1'b1; end
        else if (ch >= "A" && ch <= "Z") begin gidx = ch - "A" + 10; known = 1'b1; end
        else                             begin gidx = 6'd0;          known = 1'b0; end
    end

    // font ROM: 1 bit wide, address = gidx*192 + py*12 + px (13 bits, max 6911)
    wire [12:0] addr = gidx * (FW*FH) + (2*py + 1) * FW + (2*px + 1);
    wire        bit_q;
    object_mem FONT (.address(addr), .clock(Clock), .q(bit_q));
        defparam FONT.n = 1;
        defparam FONT.Mn = 13;
        defparam FONT.INIT_FILE = FONT_FILE;

    // The ROM registers its address, so bit_q belongs to the previous cycle's
    // (ci, px, py). Delay x/y/control by one cycle to stay aligned with it.
    reg [nX-1:0] s_x;
    reg [nY-1:0] s_y;
    reg s_act, s_known, s_last;

    always @(posedge Clock) begin
        if (!Resetn) begin
            busy <= 1'b0; ci <= 8'd0; px <= 4'd0; py <= 4'd0;
            s_act <= 1'b0; s_last <= 1'b0;
        end
        else begin
            s_act   <= busy;
            s_x     <= x0 + ci * GW + px;
            s_y     <= y0 + py;
            s_known <= known;
            s_last  <= busy && ci == len-1 && py == GH-1 && px == GW-1;

            if (!busy) begin
                if (go) begin busy <= 1'b1; ci <= 8'd0; px <= 4'd0; py <= 4'd0; end
            end
            else if (px == GW-1) begin
                px <= 4'd0;
                if (py == GH-1) begin
                    py <= 4'd0;
                    if (ci == len-1) busy <= 1'b0;
                    else           ci   <= ci + 8'd1;
                end
                else py <= py + 4'd1;
            end
            else px <= px + 4'd1;
        end
    end

    wire pix = s_known & bit_q;
    assign VGA_x     = s_x;
    assign VGA_y     = s_y;
    assign VGA_color = pix ? fg : bg;
    assign VGA_write = s_act & (pix | opaque);
    assign done      = s_last;
endmodule
