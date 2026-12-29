`timescale 1ns/1ps
module imem #(parameter FILE = "programs/scalar.hex")(
    input [31:0] pc,
    output [31:0] instruction
);
    reg [31:0] mem [0:255];
    // The demo testbench initializes this memory.
    assign instruction = mem[pc[7:0]];
endmodule
