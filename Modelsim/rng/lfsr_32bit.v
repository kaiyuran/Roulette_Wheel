module lfsr_32bit (
    input wire clk,
    input wire reset,
    input wire load_user_seed,
    input wire [31:0] user_seed,

    output reg [31:0] random_num
);

    parameter INITIAL_SEED = "JOHN";
    wire next_bit;

    assign next_bit = ((random_num[31] ^ random_num[21]) ^ random_num[1]) ^ random_num[0];

    always @(posedge clk) begin
        if (reset) begin
            random_num <= INITIAL_SEED;
        end else if (load_user_seed) begin
            random_num <= user_seed;
        end else begin
            // shift LFSR
            random_num <= {random_num[30:0], next_bit};
        end
    end

endmodule
