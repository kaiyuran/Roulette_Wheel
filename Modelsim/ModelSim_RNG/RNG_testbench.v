`timescale 1ns / 1ps

module testbench ();

    parameter CLOCK_PERIOD = 10;

    // Inputs
    reg         CLOCK_50;
    reg         reset;
    reg         load_user_seed;
    reg  [31:0] user_seed;

    // Output
    wire [31:0] random_num;


    // ------------------------------------------------------------
    // Clock: 10 ns period
    // ------------------------------------------------------------

    initial begin
        CLOCK_50 <= 1'b0;
    end

    always begin : Clock_Generator
        #(CLOCK_PERIOD / 2) CLOCK_50 <= ~CLOCK_50;
    end


    // ------------------------------------------------------------
    // Reset for one clock cycle
    // ------------------------------------------------------------

    initial begin
        reset <= 1'b1;
        #10 reset <= 1'b0;
    end


    // ------------------------------------------------------------
    // Test inputs
    // ------------------------------------------------------------

    initial begin
        load_user_seed <= 1'b0;
        user_seed <= "KAIY";

        // Simulate "JOHN" for 5 clocks
        #50;

        // Load user seed "KAIY" for one clock cycle.
        load_user_seed <= 1'b1;
        #10 load_user_seed <= 1'b0;

        // run for 5 clocks
        #50;

        // Test another user seed: "ABCD".
        user_seed <= "ABCD";
        load_user_seed <= 1'b1;
        #10 load_user_seed <= 1'b0;

        // run for 5 clocks
        #50;

        $stop;
    end


    // ------------------------------------------------------------
    // Instantiate the LFSR
    // ------------------------------------------------------------

    lfsr_32bit U1 (
        .clk(CLOCK_50),
        .reset(reset),
        .load_user_seed(load_user_seed),
        .user_seed(user_seed),
        .random_num(random_num)
    );

endmodule
