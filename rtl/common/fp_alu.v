`timescale 1ns/1ps
// Signed Q16.16. Stage 1 computes, stage 2 selects and rescales.
module fp_alu(
    input clk, reset, start, multiply,
    input signed [31:0] a, b,
    output reg valid,
    output reg [31:0] result
);
    reg busy1, mul1;
    reg [31:0] sum1;
    reg signed [63:0] product1;
    always @(posedge clk) begin
        if (reset) begin
            busy1 <= 0;
            valid <= 0;
            result <= 0;
        end else begin
            busy1 <= start;
            if (start) begin
                mul1 <= multiply;
                sum1 <= a + b;
                product1 <= a * b;
            end
            valid <= busy1;
            if (busy1)
                result <= mul1 ? product1[47:16] : sum1;
        end
    end
endmodule
