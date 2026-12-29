`timescale 1ns/1ps
// Two read ports. If only slot 0 issues, slide slot 1 down and refill it.
module dual_fetch #(parameter FILE="programs/scalar.hex")(
    input clk, reset, redirect, stop,
    input [31:0] target,
    input issue0, issue1,
    output reg valid,
    output reg [31:0] pc, word0, word1
);
    reg [31:0] mem [0:255];
    reg [31:0] next_pc;
    reg stopped;
    // The demo testbench initializes this memory.
    always @(posedge clk) begin
        if (reset || redirect || stop) begin
            valid <= 0;
            next_pc <= reset ? 0 : target;
            stopped <= !reset && stop;
        end else if (!stopped) begin
            if (!valid || issue1) begin
                valid <= 1;
                pc <= next_pc;
                word0 <= mem[next_pc[7:0]];
                word1 <= mem[next_pc[7:0] + 8'd1];
                next_pc <= next_pc + 2;
            end else if (issue0) begin
                pc <= pc + 1;
                word0 <= word1;
                word1 <= mem[next_pc[7:0]];
                next_pc <= next_pc + 1;
            end
        end
    end
endmodule
