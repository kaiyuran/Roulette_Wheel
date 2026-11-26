`timescale 1ns / 1ns

// Tests display.v arbitration: text and ball must never write in the same clock
module testbench();

    reg        CLOCK_50 = 0;
    reg  [3:0] KEY      = 4'b1111;
    reg        spinning = 0;
    wire       spin_done;
    wire [6:0] HEX0, HEX1, HEX2, HEX3, HEX4, HEX5;
    wire [7:0] VGA_R, VGA_G, VGA_B;
    wire       VGA_HS, VGA_VS, VGA_BLANK_N, VGA_SYNC_N, VGA_CLK;

    display DUT (
        .CLOCK_50(CLOCK_50), .SW(10'b0), .KEY(KEY),
        .HEX5(HEX5), .HEX4(HEX4), .HEX3(HEX3), .HEX2(HEX2), .HEX1(HEX1), .HEX0(HEX0),
        .VGA_R(VGA_R), .VGA_G(VGA_G), .VGA_B(VGA_B), .VGA_HS(VGA_HS), .VGA_VS(VGA_VS),
        .VGA_BLANK_N(VGA_BLANK_N), .VGA_SYNC_N(VGA_SYNC_N), .VGA_CLK(VGA_CLK),
        .spinning(spinning), .winning_number(6'd17), .spin_done(spin_done),
        .saved_name("CHRI"), .balance(32'd1000), .result_valid(1'b0), .player_won(1'b0),
        .invalid_bet(1'b0), .bet_type(3'd1), .bet_number(6'd0), .wager(32'd50),
        .typing_kind(2'd0), .typing_amount(32'd0), .typing_number(6'd0), .typing_name("    ")
    );
        defparam DUT.BD.COLS = 8;                   // short background sweep
        defparam DUT.BD.ROWS = 6;
        defparam DUT.BD.SPIN_TICK = 10;             // fast spin
        defparam DUT.BD.INITIAL_ACCELERATION = 0;

    always #10 CLOCK_50 = ~CLOCK_50;

    // Checker: both drawers writing in the same clock is an error
    integer errors = 0;
    always @(posedge CLOCK_50)
        if (DUT.t_write && DUT.b_write) begin
            errors = errors + 1;
            $display("ERROR at %0t ns: text and ball wrote together", $time);
        end

    initial begin
        KEY[0] = 0;                                 // reset
        repeat (5) @(posedge CLOCK_50);
        KEY[0] = 1;

        wait (DUT.tbusy);                           // text draws once the ball is idle
        wait (!DUT.tbusy);

        @(negedge CLOCK_50) spinning = 1;           // 1-clock spin request
        @(negedge CLOCK_50) spinning = 0;

        wait (spin_done);                           // ball spins and stops
        wait (DUT.tbusy);                           // text redraws after the spin
        wait (!DUT.tbusy);

        if (errors == 0) $display("PASS: arbitration works");
        else             $display("FAIL: %0d errors", errors);
        $stop;
    end
endmodule
