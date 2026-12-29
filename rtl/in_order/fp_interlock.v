`timescale 1ns/1ps
// One outstanding FP operation per stage. Block reads and overwrites.
module fp_interlock(
    input [4:0] a,b,d,first,second,
    output stall
);
    assign stall = (first != 0 && (first == a || first == b || first == d)) ||
                   (second != 0 && (second == a || second == b || second == d));
endmodule
