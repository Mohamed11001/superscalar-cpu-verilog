`timescale 1ns/1ps
// The closest older writer wins. Tag zero means no destination.
module forward_operand(
    input [4:0] src,
    input [31:0] original,
    input [4:0] x0,x1,p0,p1,w0,w1,
    input [31:0] xv0,xv1,pv0,pv1,wv0,wv1,
    output [31:0] value
);
    assign value = src == 0 ? 0 :
                   src == x1 ? xv1 : src == x0 ? xv0 :
                   src == p1 ? pv1 : src == p0 ? pv0 :
                   src == w1 ? wv1 : src == w0 ? wv0 : original;
endmodule
