`timescale 1ns/1ps
// Control for an 8-entry circular ROB. Payload arrays are in the CPU.
module rob(
    input clk, reset, dispatch0, dispatch1,
    input [7:0] done, redirect, stop, store,
    output reg [2:0] head, tail,
    output reg [3:0] count,
    output reg [7:0] live,
    output commit0, commit1, flush, halt
);
    wire [2:0] next_head = head + 3'd1;
    wire [2:0] next_tail = tail + 3'd1;
    assign commit0 = !reset && live[head] && done[head];
    assign flush = commit0 && redirect[head];
    assign halt = commit0 && stop[head];
    // Retire a redirect or HALT alone so recovery sees a settled committed map.
    assign commit1 = commit0 && !flush && !halt && live[next_head] &&
                     done[next_head] && !redirect[next_head] && !stop[next_head] &&
                     !(store[head] && store[next_head]);
    wire [1:0] pushes = {1'b0,dispatch0} + dispatch1;
    wire [1:0] pops = {1'b0,commit0} + commit1;
    always @(posedge clk) begin
        if (reset || flush || halt) begin
            head <= 0;
            tail <= 0;
            count <= 0;
            live <= 0;
        end else begin
            head <= head + pops;
            tail <= tail + pushes;
            count <= count + pushes - pops;
            if (commit0) live[head] <= 0;
            if (commit1) live[next_head] <= 0;
            if (dispatch0) live[tail] <= 1;
            if (dispatch1) live[next_tail] <= 1;
        end
    end
endmodule
