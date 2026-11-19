`timescale 1ns / 1ns      // time unit / precision: "#10" means 10 ns

module tb_vga_demo();     // no ports: the testbench is the whole world

    // ---- 1. Signals ------------------------------------------------------
    reg         CLOCK_50 = 1'b0;
    reg  [3:0]  KEY      = 4'b1111;     // all keys released (keys are active-low)
    wire [6:0]  HEX0, HEX1, HEX2, HEX3, HEX4, HEX5;
    wire [8:0]  VGA_X;                  // 9 bits at 320x240
    wire [7:0]  VGA_Y;                  // 8 bits at 320x240
    wire [23:0] VGA_COLOR;
    wire        plot;

    integer n_plot      = 0;            // cycles with plot == 1
    integer n_undriven  = 0;            // cycles with plot == x or z
    integer n_offscreen = 0;            // plots outside 0..319, 0..239

    // ---- 2. Device under test -------------------------------------------
    vga_demo DUT (
        .CLOCK_50(CLOCK_50), .KEY(KEY),
        .HEX5(HEX5), .HEX4(HEX4), .HEX3(HEX3), .HEX2(HEX2), .HEX1(HEX1), .HEX0(HEX0),
        .VGA_X(VGA_X), .VGA_Y(VGA_Y), .VGA_COLOR(VGA_COLOR), .plot(plot)
    );

    // ---- 3. Clock: flip every 10 ns -> 20 ns period -> 50 MHz -----------
    always #10 CLOCK_50 = ~CLOCK_50;

    // ---- 4. Stimulus ----------------------------------------------------
    initial begin
        KEY[0] = 1'b0;                          // press reset
        repeat (5) @(posedge CLOCK_50);         // hold it for 5 clocks
        KEY[0] = 1'b1;                          // release: drawing starts

        repeat (320*240 + 1000) @(posedge CLOCK_50);   // enough for one full screen

        $display("---------------- summary ----------------");
        $display("plotted pixels    : %0d (expect about %0d)", n_plot, 320*240);
        $display("plot undriven     : %0d cycles (expect 0)", n_undriven);
        $display("off-screen plots  : %0d", n_offscreen);
        $stop;                                  // pause the simulator
    end

    // ---- 5. Checks: run on every clock after reset is released ----------
    always @(posedge CLOCK_50)
        if (KEY[0] == 1'b1) begin
            if (plot !== 1'b0 && plot !== 1'b1)
                n_undriven = n_undriven + 1;
            if (plot === 1'b1) begin
                n_plot = n_plot + 1;
                if (VGA_X >= 320 || VGA_Y >= 240)
                    n_offscreen = n_offscreen + 1;
            end
        end

endmodule