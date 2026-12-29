`timescale 1ns/1ps
// One bit per physical register. P0..31 are integer, P32..63 are FP.
module free_list(
    input clk, reset, recover,
    input [63:0] committed_used,
    input bank0, bank1, alloc0, alloc1,
    output [5:0] new0, new1,
    output available0, available1,
    input release0, release1,
    input [5:0] old0, old1
);
    reg [63:0] free_bits;
    function [4:0] lowest;
        input [31:0] bits;
        integer j;
        begin
            lowest = 0;
            for (j=31; j>=0; j=j-1)
                if (bits[j]) lowest = j;
        end
    endfunction

    wire [31:0] pool0 = bank0 ? free_bits[63:32] : free_bits[31:0];
    assign available0 = |pool0;
    assign new0 = {bank0,lowest(pool0)};
    wire [63:0] take0 = alloc0 ? (64'd1 << new0) : 0;
    wire [63:0] remaining = free_bits & ~take0;
    wire [31:0] pool1 = bank1 ? remaining[63:32] : remaining[31:0];
    assign available1 = |pool1;
    assign new1 = {bank1,lowest(pool1)};
    wire [63:0] take1 = alloc1 ? (64'd1 << new1) : 0;
    wire [63:0] give0 = release0 ? (64'd1 << old0) : 0;
    wire [63:0] give1 = release1 ? (64'd1 << old1) : 0;
    always @(posedge clk) begin
        if (reset) free_bits <= 64'hffff0000ffff0000;
        else if (recover) free_bits <= ~committed_used;
        else free_bits <= (remaining & ~take1) | give0 | give1;
    end
endmodule
