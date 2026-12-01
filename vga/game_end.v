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
    parameter LOSE_FILE = "./MIF/game_lose_320_9.mif";
    parameter WIN_FILE = "./MIF/game_win_320_9.mif";
    localparam IDLE = 2'b00, LOSE = 2'b01, WIN = 2'b10;

    wire [Mn - 1:0] address;
    wire [8:0] MIF_LOSE;
    wire [8:0] MIF_WIN;
    reg [8:0] x = 9'b0;
    reg [7:0] y = 8'b0;
    reg [8:0] x_d;
    reg [7:0] y_d;
    reg drawing = 1'b0;
    reg finished = 1'b0;
    reg [1:0] screen = IDLE;

    always @(posedge CLOCK_50) begin
        case (game_over)
            IDLE: begin
                x <= 9'b0;
                y <= 8'b0;
                drawing <= 1'b0;
                finished <= 1'b0;
                screen <= IDLE;
            end

            default: begin
                if (!drawing && !finished)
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

    object_mem OBJ_WIN (
        .address(address),
        .clock(CLOCK_50),
        .q(MIF_WIN)
    );
        defparam OBJ_WIN.n = 9;
        defparam OBJ_WIN.Mn = Mn;
        defparam OBJ_WIN.INIT_FILE = WIN_FILE;

    always @(posedge CLOCK_50) begin
        x_d  <= x;
        y_d  <= y;
        plot <= drawing;
        done <= finished;
    end
    
    assign VGA_COLOR = (game_over == LOSE) ? MIF_LOSE :
                       (game_over == WIN)  ? MIF_WIN  : 9'b0;
    assign VGA_X = x_d;
    assign VGA_Y = y_d;
endmodule