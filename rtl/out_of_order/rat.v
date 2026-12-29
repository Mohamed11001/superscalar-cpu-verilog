`timescale 1ns/1ps
module rat(
    input clk, reset, recover,
    input [4:0] a0,b0,d0,a1,b1,d1,
    input alloc0,alloc1,
    input [5:0] new0,new1,
    output [5:0] pa0,pb0,old0,pa1,pb1,old1,
    input retire0,retire1,
    input [4:0] rd0,rd1,
    input [5:0] tag0,tag1,
    output [63:0] committed_used
);
    reg [5:0] speculative [0:31];
    reg [5:0] committed [0:31];
    assign pa0 = speculative[a0];
    assign pb0 = speculative[b0];
    assign old0 = speculative[d0];
    // Lane 1 sees lane 0's rename, including the old tag on a WAW.
    assign pa1 = alloc0 && a1 == d0 ? new0 : speculative[a1];
    assign pb1 = alloc0 && b1 == d0 ? new0 : speculative[b1];
    assign old1 = alloc0 && d1 == d0 ? new0 : speculative[d1];

    // Rebuild the used-tag bitmap for a precise flush.
    wire [63:0] used [0:32];
    assign used[0] = 0;
    genvar j;
    generate for (j=0;j<32;j=j+1) begin : mask
        assign used[j+1] = used[j] | (64'd1 << committed[j]);
    end endgenerate
    assign committed_used = used[32];
    integer i;
    always @(posedge clk) begin
        if (reset) begin
            for (i=0;i<32;i=i+1) begin
                speculative[i] <= {i[4],1'b0,i[3:0]};
                committed[i] <= {i[4],1'b0,i[3:0]};
            end
        end else if (recover) begin
            for (i=0;i<32;i=i+1) speculative[i] <= committed[i];
        end else begin
            if (alloc0) speculative[d0] <= new0;
            if (alloc1) speculative[d1] <= new1;
            if (retire0) committed[rd0] <= tag0;
            if (retire1) committed[rd1] <= tag1;
        end
    end
endmodule
