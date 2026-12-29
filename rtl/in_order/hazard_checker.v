`timescale 1ns/1ps
module hazard_checker(
    input [4:0] a0,b0,d0,a1,b1,d1,
    output raw, war, waw
);
    assign raw = d0 != 0 && (d0 == a1 || d0 == b1);
    assign war = d1 != 0 && (d1 == a0 || d1 == b0);
    assign waw = d0 != 0 && d0 == d1;
endmodule
