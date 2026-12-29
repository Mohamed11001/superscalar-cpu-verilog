`include "isa.vh"
`timescale 1ns/1ps

module alu(
    input [7:0] op,
    input [31:0] a, b,
    output reg [31:0] result
);
    always @* begin
        case (op)
            `OP_ADD, `OP_ADDI, `OP_LOAD, `OP_STORE: result = a + b;
            `OP_SUB: result = a - b;
            `OP_AND: result = a & b;
            `OP_OR:  result = a | b;
            `OP_SLL: result = a << b[4:0];
            `OP_SRL: result = a >> b[4:0];
            `OP_MUL: result = a * b;
            default: result = 0;
        endcase
    end
endmodule
