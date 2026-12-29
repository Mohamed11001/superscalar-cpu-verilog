// Opcode map shared by every core.
`ifndef ECE447_ISA
`define ECE447_ISA
`define OP_NOP    8'h00
`define OP_ADD    8'h01
`define OP_SUB    8'h02
`define OP_AND    8'h03
`define OP_OR     8'h04
`define OP_SLL    8'h05
`define OP_SRL    8'h06
`define OP_ADDI   8'h07
`define OP_MUL    8'h08
`define OP_FADD   8'h09
`define OP_FMUL   8'h0a
`define OP_LOAD   8'h0b
`define OP_STORE  8'h0c
`define OP_BEQ    8'h0d
`define OP_BGEZ   8'h0e
`define OP_JMP    8'h0f
`define OP_HALT   8'h10
`endif
