`timescale 1ns/1ps
module resource_checker #(parameter POLICY=0)(
    input fp0, fp1, mem0, mem1, older_fp,
    output conflict
);
    // Policy B reserves one of two WB ports for a returning FP result.
    wire wb_full = POLICY == 1 && older_fp && !fp0 && !fp1;
    assign conflict = (fp0 && fp1) || (mem0 && mem1) || wb_full;
endmodule
