`timescale 1ns/1ps
// POLICY 0=A, 1=B, 2=C. POLICY 3 selects the scalar reference.
module top_cpu #(
    parameter POLICY=0,
    parameter IMEM_FILE="programs/scalar.hex",
    parameter DMEM_FILE="programs/data.hex",
    parameter WINDOW=8
)(
    input clk, reset,
    output halted, commit0, commit1,
    output [31:0] commit_pc0,commit_pc1,
    output [7:0] commit_op0,commit_op1,
    output issue0,issue1,data_stall,resource_stall,flush
);
    generate
        if (POLICY == 3) begin : scalar
            scalar_cpu #(.IMEM_FILE(IMEM_FILE),.DMEM_FILE(DMEM_FILE)) core(
                clk,reset,halted,commit0,commit_pc0,commit_op0,data_stall,flush,issue0);
            assign commit1 = 0;
            assign commit_pc1 = 0;
            assign commit_op1 = 0;
            assign issue1 = 0;
            assign resource_stall = 0;
        end else if (POLICY == 2) begin : ooo
            superscalar_ooo #(.IMEM_FILE(IMEM_FILE),.DMEM_FILE(DMEM_FILE),
                .WINDOW(WINDOW)) core(clk,reset,halted,commit0,commit1,
                commit_pc0,commit_pc1,commit_op0,commit_op1,
                issue0,issue1,data_stall,resource_stall,flush);
        end else begin : ordered
            superscalar_in_order #(.POLICY(POLICY),.IMEM_FILE(IMEM_FILE),
                .DMEM_FILE(DMEM_FILE)) core(clk,reset,halted,commit0,commit1,
                commit_pc0,commit_pc1,commit_op0,commit_op1,
                issue0,issue1,data_stall,resource_stall,flush);
        end
    endgenerate
endmodule
