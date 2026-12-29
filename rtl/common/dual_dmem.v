`timescale 1ns/1ps
// One new memory instruction per cycle. A prior store can retire concurrently.
module dual_dmem #(parameter FILE="programs/data.hex")(
    input clk, we,
    input [31:0] read_addr, write_addr, wd,
    output [31:0] rd
);
    reg [31:0] mem [0:255];
    // The demo testbench initializes this memory.
    assign rd = mem[read_addr[7:0]];
    always @(posedge clk)
        if (we) mem[write_addr[7:0]] <= wd;
endmodule
