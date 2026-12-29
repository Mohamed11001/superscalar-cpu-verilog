`include "isa.vh"
`timescale 1ns/1ps

module decode(
    input [31:0] word,
    output [7:0] op,
    output [4:0] src1, src2, dest,
    output [31:0] imm,
    output fp, memory, control
);
    wire [3:0] d = word[23:20];
    wire [3:0] a = word[19:16];
    wire [3:0] b = word[15:12];
    assign op = word[31:24];
    assign imm = {{20{word[11]}},word[11:0]};
    wire integer_op = op >= `OP_ADD && op <= `OP_MUL;
    wire branch = op == `OP_BEQ || op == `OP_BGEZ;
    assign fp = op == `OP_FADD || op == `OP_FMUL;
    assign memory = op == `OP_LOAD || op == `OP_STORE;
    assign control = branch || op == `OP_JMP || op == `OP_HALT;
    assign src1 = (integer_op || fp || memory || branch) ? {fp,a} : 5'd0;
    assign src2 = (op == `OP_STORE) ? {word[15],d} :
                  ((integer_op && op != `OP_ADDI) || fp || op == `OP_BEQ)
                  ? {fp,b} : 5'd0;
    assign dest = (integer_op || fp || op == `OP_LOAD)
                ? {fp || (op == `OP_LOAD && word[15]),d} : 5'd0;
endmodule
