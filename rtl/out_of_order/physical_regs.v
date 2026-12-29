`timescale 1ns/1ps
module physical_regs(
    input clk, reset, recover,
    input alloc0, alloc1,
    input [5:0] new0,new1,
    input write0,write1,fp_write,
    input [5:0] dst0,dst1,fp_dst,
    input [31:0] value0,value1,fp_value,
    input [5:0] a0,b0,a1,b1,
    output [31:0] left0,right0,left1,right1,
    output [63:0] ready
);
    reg [31:0] data [0:63];
    reg [63:0] valid;
    // Bypass a returning FP result to the selector and the consumers together.
    assign ready = valid | (fp_write ? (64'd1 << fp_dst) : 64'd0);
    assign left0 = fp_write && a0 == fp_dst ? fp_value : data[a0];
    assign right0 = fp_write && b0 == fp_dst ? fp_value : data[b0];
    assign left1 = fp_write && a1 == fp_dst ? fp_value : data[a1];
    assign right1 = fp_write && b1 == fp_dst ? fp_value : data[b1];
    integer i;
    always @(posedge clk) begin
        if (reset) begin
            valid <= ~64'd0;
            for (i=0;i<64;i=i+1) data[i] <= 0;
        end else if (recover) begin
            // Surviving committed tags are ready. Allocation clears unused tags.
            valid <= ~64'd0;
        end else begin
            if (write0) begin
                data[dst0] <= value0;
                valid[dst0] <= 1;
            end
            if (write1) begin
                data[dst1] <= value1;
                valid[dst1] <= 1;
            end
            if (fp_write) begin
                data[fp_dst] <= fp_value;
                valid[fp_dst] <= 1;
            end
            if (alloc0) valid[new0] <= 0;
            if (alloc1) valid[new1] <= 0;
        end
    end
endmodule
