module display(CLOCK_50, KEY, HEX0, LEDR, VGA_R, VGA_G, VGA_B,
                VGA_HS, VGA_VS, VGA_BLANK_N, VGA_SYNC_N, VGA_CLK);
    parameter RESOLUTION = "320x240"; // "640x480" "320x240" "160x120"
    parameter COLOR_DEPTH = 9; // 9 6 3
	parameter BACKGROUND_IMAGE = "./MIF/roulette_320_9.mif";

    // specify the number of bits needed for an X (column) pixel coordinate on the VGA display
    parameter nX = (RESOLUTION == "640x480") ? 10 : ((RESOLUTION == "320x240") ? 9 : 8);
    // specify the number of bits needed for a Y (row) pixel coordinate on the VGA display
    parameter nY = (RESOLUTION == "640x480") ? 9 : ((RESOLUTION == "320x240") ? 8 : 7);

	input wire CLOCK_50;	
	input wire [3:0] KEY;
	output wire [9:0] LEDR;
    output [6:0] HEX0;
    output [7:0] VGA_R;
    output [7:0] VGA_G;
    output [7:0] VGA_B;
    output VGA_HS;
    output VGA_VS;
    output VGA_BLANK_N;
    output VGA_SYNC_N;
    output VGA_CLK;    

    assign HEX0 = {3'b000, COLOR_DEPTH};

	// The four signals below are used in demos that actively draw pixels on top of the 
    // background MIF. In this example, only the background is drawn, so these signals are 
    // just used as placeholders in this very simple example.
	wire [COLOR_DEPTH-1:0] color;        // used as placeholder
    wire [nX-1:0] X;                     // used as placeholder
    wire [nY-1:0] Y;                     // used as placeholder
    wire write;                          // used as placeholder
    
    // display the color depth
    assign LEDR[3:0] = (COLOR_DEPTH == 9) ? 4'b1001 : ((COLOR_DEPTH == 6) ? 4'b0110 : 4'b0011);

    ball_draw BD (
        .CLOCK_50(CLOCK_50),
        .Resetn(KEY[0]),
        .VGA_X(X),
        .VGA_Y(Y),
        .VGA_COLOR(color),
        .plot(write)
    );
    vga_adapter VGA (
        .resetn(KEY[0]),
        .clock(CLOCK_50),
        .color(color),
        .x(X),
        .y(Y),
        .write(write),
        .VGA_R(VGA_R),
        .VGA_G(VGA_G),
        .VGA_B(VGA_B),
        .VGA_HS(VGA_HS),
        .VGA_VS(VGA_VS),
        .VGA_BLANK_N(VGA_BLANK_N),
        .VGA_SYNC_N(VGA_SYNC_N),
        .VGA_CLK(VGA_CLK)
    );
        defparam VGA.RESOLUTION = RESOLUTION;
        defparam VGA.COLOR_DEPTH = COLOR_DEPTH;
        defparam VGA.BACKGROUND_IMAGE = BACKGROUND_IMAGE;
endmodule

module ball_draw (CLOCK_50, Resetn, VGA_X, VGA_Y, VGA_COLOR, plot);

    parameter nX = 9; // VGA x bitwidth
    parameter nY = nX - 1;

    // Number of columns and rows in the video memory
    parameter COLS = 320;
    parameter ROWS = 240;
    // Number of address bits on the video memory
    parameter Mn = 17;

    input wire CLOCK_50;            // DE-series board 50 MHz Clock
    input Resetn;
    output wire [nX-1:0] VGA_X;     // VGA column
    output wire [nY-1:0] VGA_Y;     // VGA row
    output wire [8:0] VGA_COLOR;   // VGA pixel colour (24-bit color)
    output wire plot;               // Pixel is drawn plot = 1

    reg [nX-1:0] x_add;     // used when displaying MIF from memory
    reg [nY-1:0] y_add;     // used when displaying MIF from memory
    wire [Mn-1:0] address;  // used when displaying MIF from memory
    wire [8:0] MIF_color;  // used when displaying MIF from memory

    // ------------------------------------------------------
    // BALL LOGIC
    // ------------------------------------------------------
    localparam BALL_X = 160;
    localparam BALL_Y = 40;
    localparam signed [3:0] R = 3; // radius -> box is (2R+1) x (2R+1) = 7x7
    localparam [8:0] BALL_COLOR = 9'b111_111_111; // white

    localparam BG = 2'd0, BALL = 2'd1, DONE = 2'd2;
    reg [1:0] state;

    reg [2:0] bx, by; // ball box counters

    always @(posedge CLOCK_50) begin
        if (Resetn == 0) begin
            state <= BG;
            x_add <= 'b0;
            y_add <= 'b0;
            bx <= 3'd0;
            by <= 3'd0;
        end
        else
            case (state)
                BG: begin
                    if (x_add == COLS-1) begin
                        x_add <= 'b0;
                        if (y_add == ROWS-1)
                            state <= BALL;
                        else
                            y_add <= y_add + 1'b1;
                    end
                    else
                        x_add <= x_add + 1'b1;
                end

                BALL: begin
                    if (bx == 2*R) begin
                        bx <= 3'd0;
                        if (by == 2*R)
                            state <= DONE;
                        else
                            by <= by + 1'b1;
                    end
                    else
                        bx <= bx + 1'b1;
                end

                default: state <= DONE;
            endcase
    end

    // translate (x,y) to a memory address
    vga_address_translator U1 (.x(x_add), .y(y_add), .mem_address(address));
        defparam U1.nX = nX;
        defparam U1.nY = nY;
        defparam U1.Mn = Mn;

    // instantiate the video memory
    object_mem U2 (address, CLOCK_50, MIF_color);
        defparam U2.n = 9;
        defparam U2.Mn = Mn;
        defparam U2.INIT_FILE = "./MIF/roulette_320_9.mif";

    wire [nX-1:0] ball_x = BALL_X - R + bx;
    wire [nY-1:0] ball_y = BALL_Y - R + by;

    wire signed [3:0] dx = $signed({1'b0, bx}) - R;
    wire signed [3:0] dy = $signed({1'b0, by}) - R;
    wire [5:0] d2 = dx*dx + dy*dy;
    wire inside = (d2 <= R*R);

    // ------------------------------------------------------
    // END OF BALL LOGIC

    // display either individual colors, or the MIF rainbow of colors. The MIF has 12-bit
    // colors, so these are converted to 24-bit colors
    // Depending on the state, the VGA colour output will either be from the background
    // stored in memory or from the ball
    assign VGA_X = (state == BG) ? x_add : ball_x;
    assign VGA_Y = (state == BG) ? y_add : ball_y;
    assign VGA_COLOR = (state == BG) ? MIF_color : BALL_COLOR;
    assign plot = (state == BG) | ((state == BALL) & inside);

    // // Call animate_ball to get position of ball
    // animate_ball(
    //     .CLOCK_50(CLOCK_50),
    //     .Resetn(Resetn),
    //     .VGA_X(VGA_X),
    //     .VGA_Y(VGA_Y),
    //     .VGA_COLOR(VGA_COLOR),
    //     .plot(plot)
    // );
endmodule

// module animate_ball(CLOCK_50, Resetn, VGA_X, VGA_Y, VGA_COLOR, plot);
//     input CLOCK_50, Resetn;
//     output wire [nX-1:0] VGA_X;     // VGA column
//     output wire [nY-1:0] VGA_Y;     // VGA row
//     output wire [8:0] VGA_COLOR;   // VGA pixel colour (24-bit color)
//     output wire plot;               // Pixel is drawn plot = 1
    
//     parameter nX = 9;
//     parameter nY = nX - 1;


//     // Number of columns and rows in the video memory
//     parameter COLS = 320;
//     parameter ROWS = 240;
//     // Number of address bits on the video memory
//     parameter Mn = 17;

//     reg [nX-1:0] x_add;     // used when displaying MIF from memory
//     reg [nY-1:0] y_add;     // used when displaying MIF from memory
//     wire [Mn-1:0] address;  // used when displaying MIF from memory
//     wire [8:0] MIF_color;  // used when displaying MIF from memory

//     // ----------------------------------------------
//     // BALL ANIMATION LOGIC
//     // ----------------------------------------------
//     reg [1:0] state;
//     localparam signed [3:0] R = 3; // radius -> box is (2R+1) x (2R+1) = 7x7
//     localparam [8:0] BALL_COLOR = 9'b111_111_111; // white

//     localparam IDLE = 2'd0, MOVE = 2'd1, SAVE = 2'd2, DRAW = 2'd3;

//     always @(posedge CLOCK_50) begin
//         if (Resetn == 0) begin
//             state <= IDLE;
//         end
//         else
//             case (state)
//                 IDLE:
                    
//                 MOVE:
//                 SAVE:
//                 DRAW:
//             endcase
//     end
//     // ----------------------------------------------


//     // ----------------------------------------------
//     // HELPERS
//     // ----------------------------------------------

//     // translate (x,y) to a memory address
//     vga_address_translator U1 (.x(x_add), .y(y_add), .mem_address(address));
//         defparam U1.nX = nX;
//         defparam U1.nY = nY;
//         defparam U1.Mn = Mn;

//     // instantiate the video memory
//     object_mem U2 (address, CLOCK_50, MIF_color);
//         defparam U2.n = 9;
//         defparam U2.Mn = Mn;
//         defparam U2.INIT_FILE = "./MIF/roulette_320_9.mif";
//     // ----------------------------------------------

// endmodule