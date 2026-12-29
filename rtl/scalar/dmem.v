`timescale 1ns/1ps
module dmem #(parameter FILE = "programs/data.hex")(
    input clk, we,
    input [31:0] address, wd,
    output [31:0] rd
);
    reg [31:0] mem [0:255];
    // The demo testbench initializes this memory.
    assign rd = mem[address[7:0]];
    always @(posedge clk)
        if (we) mem[address[7:0]] <= wd;
endmodule
