`timescale 1ns/1ps
// Tag bit 4 selects F (1) or R (0). Only tag 0 is hardwired.
module regfile(
    input clk, reset, we,
    input [4:0] wa, ra, rb,
    input [31:0] wd,
    output [31:0] a, b
);
    reg [31:0] regs [0:31];
    integer i;
    always @(posedge clk) begin
        if (reset) begin
            for (i=0; i<32; i=i+1)
                regs[i] <= 0;
        end else if (we && wa != 0)
            regs[wa] <= wd;
    end

    // Bypass WB to a decode reading the same register on this edge.
    assign a = (ra == 0) ? 0 : (we && wa == ra) ? wd : regs[ra];
    assign b = (rb == 0) ? 0 : (we && wa == rb) ? wd : regs[rb];
endmodule
