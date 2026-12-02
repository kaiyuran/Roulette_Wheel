module game_end (
    input CLOCK_50, 
    input Resetn,
    input [1:0] game_over,
    output [9:0] VGA_X, 
    output [8:0] VGA_Y, 
    output [23:0] VGA_COLOR, 
    output reg plot,
    output reg done
    );

    parameter nX = 9;
    parameter nY = nX - 1;
    parameter COLS = 320;
    parameter ROWS = 240;
    parameter Mn = 17;
    parameter LOSE_FILE = "./MIF/game_lose_320_4.mif";
    parameter WIN_FILE = "./MIF/game_win_320_4.mif";
    localparam IDLE = 2'b00, LOSE = 2'b01, WIN = 2'b10;

    wire [Mn - 1:0] address;
    wire [3:0] MIF_LOSE;
    wire [3:0] MIF_WIN;
    reg [8:0] x = 9'b0;
    reg [7:0] y = 8'b0;
    reg [8:0] x_d;
    reg [7:0] y_d;
    reg drawing = 1'b0;
    reg finished = 1'b0;
    reg [1:0] screen = IDLE;
    reg [29:0] delay = 30'b0;

    always @(posedge CLOCK_50) begin
        case (game_over)
            IDLE: begin
                x <= 9'b0;
                y <= 8'b0;
                drawing <= 1'b0;
                finished <= 1'b0;
                screen <= IDLE;
                delay <= 30'b0;
            end

            default: begin
                if (delay != 30'd149999999)
                    delay <= delay + 1;
                else if (!drawing && !finished)
                    drawing <= 1'b1;
                else if (drawing) begin
                    if (x == COLS-1) begin
                        x <= 9'b0;
                        if (y == ROWS-1) begin
                            drawing <= 1'b0;
                            finished <= 1'b1;
                        end
                        else
                            y <= y + 1;
                    end          
                    else
                        x <= x + 1;       
                end
            end
        endcase
    end

    vga_address_translator AT (
        .x(x),
        .y(y),
        .mem_address(address)
    );

    object_mem OBJ_LOSE (
        .address(address),
        .clock(CLOCK_50),
        .q(MIF_LOSE)
    );
        defparam OBJ_LOSE.n = 9;
        defparam OBJ_LOSE.Mn = Mn;
        defparam OBJ_LOSE.INIT_FILE = LOSE_FILE;
        defparam OBJ_LOSE.n = 4;

    object_mem OBJ_WIN (
        .address(address),
        .clock(CLOCK_50),
        .q(MIF_WIN)
    );
        defparam OBJ_WIN.n = 9;
        defparam OBJ_WIN.Mn = Mn;
        defparam OBJ_WIN.INIT_FILE = WIN_FILE;
        defparam OBJ_WIN.n = 4;

    always @(posedge CLOCK_50) begin
        x_d  <= x;
        y_d  <= y;
        plot <= drawing;
        done <= finished;
    end

    // Pick the index for the current screen, then convert it to a 9-bit colour
    wire [3:0] colour_index = (game_over == WIN) ? MIF_WIN : MIF_LOSE;
    wire [8:0] colour;

    palette PAL (
        .index(colour_index),
        .colour(colour)
    );

    assign VGA_COLOR = colour;
    assign VGA_X = x_d;
    assign VGA_Y = y_d;
endmodule

module palette (
    input [3:0] index,
    output reg [8:0] colour
);
    always @(*) begin
        case (index)
            4'd0:  colour = 9'h000;   // black
            4'd1:  colour = 9'h008;   // panel
            4'd2:  colour = 9'h010;   // felt dot
            4'd3:  colour = 9'h011;   // dark felt
            4'd4:  colour = 9'h019;   // felt
            4'd5:  colour = 9'h092;   // dark grey
            4'd6:  colour = 9'h0C0;   // dark red
            4'd7:  colour = 9'h124;   // grey
            4'd8:  colour = 9'h160;   // dark gold
            4'd9:  colour = 9'h180;   // red
            4'd10: colour = 9'h1F0;   // gold
            4'd11: colour = 9'h1FF;   // white
            default: colour = 9'h000;
        endcase
    end
endmodule

