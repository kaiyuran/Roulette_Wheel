`timescale 1ns/1ns

module tb_ball_draw();
    reg CLOCK_50 = 1'b0;
    reg Resetn = 1'b0;
    wire [7:0] VGA_X;
    wire [7:0] VGA_Y;
    wire [7:0] VGA_COLOR;
    wire plot;

    ball_draw TEST (
        .CLOCK_50(CLOCK_50),
        .Resetn(Resetn),
        .VGA_X(VGA_X),
        .VGA_Y(VGA_Y),
        .VGA_COLOR(VGA_COLOR),
        .plot(plot)
    );
        defparam TEST.COLS = 4;
        defparam TEST.ROWS = 3;
    
    always #10 CLOCK_50 = ~CLOCK_50;

    initial begin
        Resetn = 1'b0;
        repeat (3) @(posedge CLOCK_50);
        Resetn = 1'b1;
        repeat (100) @(posedge CLOCK_50);
        $stop;
    end
    
endmodule