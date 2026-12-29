`include "isa.vh"
`timescale 1ns/1ps

// POLICY 0 aligns all completions. POLICY 1 lets fast operations pass FP.
module superscalar_in_order #(
    parameter POLICY=0,
    parameter IMEM_FILE="programs/scalar.hex",
    parameter DMEM_FILE="programs/data.hex"
)(
    input clk, reset,
    output reg halted,
    output commit0, commit1,
    output [31:0] commit_pc0, commit_pc1,
    output [7:0] commit_op0, commit_op1,
    output issue0, issue1, data_stall, resource_stall, flush
);
    wire valid, stop;
    wire [31:0] pc, target, word[0:1];
    dual_fetch #(.FILE(IMEM_FILE)) fetch(
        clk,reset,flush,stop,target,issue0,issue1,valid,pc,word[0],word[1]);

    // Decode and operand capture
    reg [31:0] regs [0:31];
    wire [7:0] op[0:1];
    wire [4:0] a[0:1], b[0:1], d[0:1];
    wire [31:0] imm[0:1], left[0:1], right[0:1];
    wire [1:0] fp, memory, control, pending;
    wire raw, war, waw, conflict;
    hazard_checker hazards(a[0],b[0],d[0],a[1],b[1],d[1],raw,war,waw);

    // X is the current execute pair. P holds fast results and FP metadata.
    reg [1:0] xv, xf, xm, pv, pf, delayed_valid, delayed_fp;
    reg [7:0] xo[0:1];
    reg [31:0] xp[0:1], xa[0:1], xb[0:1], xi[0:1];
    reg [4:0] xd[0:1];
    wire [31:0] alu_result[0:1], result[0:1];
    wire [1:0] taken;
    wire [4:0] x_tag[0:1], p_tag[0:1], w_tag[0:1];
    wire [31:0] p_value[0:1], w_value[0:1];
    wire x_fp = |(xv & xf);
    wire p_fp = |(pv & pf);
    wire [4:0] first = x_fp ? (xf[0] ? xd[0] : xd[1]) : 5'd0;
    wire [4:0] second = p_fp ? (pf[0] ? p_dest[0] : p_dest[1]) : 5'd0;
    resource_checker #(.POLICY(POLICY)) resources(
        fp[0],fp[1],memory[0],memory[1],x_fp,conflict);

    // Slot 1 never skips slot 0. WAR is safe because both reads occur now.
    wire active = valid && !reset && !halted && !flush && !stop;
    assign issue0 = active && !pending[0];
    wire pair_data = raw || waw || pending[1];
    wire pair_control = control[0] || op[1] == `OP_HALT;
    assign issue1 = issue0 && !pair_control && !pair_data && !conflict;
    assign data_stall = active && (pending[0] || (!pair_control && pair_data));
    assign resource_stall = issue0 && !pair_control && !pair_data && conflict;
    wire [1:0] issue = {issue1,issue0};

    // A control transfer is always the last valid instruction of its pair.
    assign flush = !reset && |(xv & taken);
    assign target = taken[0] && xv[0] ? xp[0]+1+xi[0] : xp[1]+1+xi[1];
    assign stop = xv[0] && xo[0] == `OP_HALT;

    wire fp_valid;
    wire [31:0] fp_result;
    wire fp_lane = xv[1] && xf[1];
    fp_alu fpu(clk,reset,x_fp,xo[fp_lane] == `OP_FMUL,
               xa[fp_lane],xb[fp_lane],fp_valid,fp_result);

    // Completion packet = PC, opcode, destination, result/address, store data.
    reg [108:0] packet[0:1], delayed[0:1];
    wire [108:0] aligned[0:1], wb[0:1];
    wire [4:0] p_dest[0:1], w_dest[0:1];
    wire [7:0] p_op[0:1], w_op[0:1];
    wire [31:0] p_pc[0:1], p_store[0:1], w_pc[0:1], w_store[0:1];
    wire [1:0] fast = pv & ~pf;
    wire [1:0] late = delayed_valid & delayed_fp;
    wire returning = |late;
    wire [1:0] write_valid;
    generate
        if (POLICY == 0) begin : ordered
            assign write_valid = delayed_valid;
            assign wb[0] = aligned[0];
            assign wb[1] = aligned[1];
        end else begin : unordered
            // A returning FP result is older than either fast result.
            assign write_valid[0] = returning || (|fast);
            assign write_valid[1] = returning ? (|fast) : (&fast);
            assign wb[0] = returning ? aligned[late[1]] : packet[!fast[0]];
            assign wb[1] = returning ? packet[!fast[0]] : packet[1];
        end
    endgenerate

    // Stores update RAM only on completion. A younger load sees pending stores.
    wire mem_lane = xv[1] && xm[1];
    wire [31:0] address = xa[mem_lane] + xi[mem_lane];
    wire [31:0] ram_data;
    wire [1:0] stores;
    wire store_en = !reset && (|stores);
    wire [31:0] store_addr = w_value[stores[1]];
    wire [31:0] store_data = w_store[stores[1]];
    dual_dmem #(.FILE(DMEM_FILE)) ram(clk,store_en,address,store_addr,store_data,ram_data);
    wire [31:0] load_data = (pv[1] && p_op[1] == `OP_STORE && p_value[1][7:0] == address[7:0]) ? p_store[1] :
                            (pv[0] && p_op[0] == `OP_STORE && p_value[0][7:0] == address[7:0]) ? p_store[0] :
                            (store_en && store_addr[7:0] == address[7:0]) ? store_data : ram_data;

    genvar i;
    generate for (i=0; i<2; i=i+1) begin : lane
        decode dec(word[i],op[i],a[i],b[i],d[i],imm[i],fp[i],memory[i],control[i]);
        fp_interlock interlock(a[i],b[i],d[i],first,second,pending[i]);
        forward_operand fa(a[i],regs[a[i]],x_tag[0],x_tag[1],p_tag[0],p_tag[1],
            w_tag[0],w_tag[1],result[0],result[1],p_value[0],p_value[1],
            w_value[0],w_value[1],left[i]);
        forward_operand fb(b[i],regs[b[i]],x_tag[0],x_tag[1],p_tag[0],p_tag[1],
            w_tag[0],w_tag[1],result[0],result[1],p_value[0],p_value[1],
            w_value[0],w_value[1],right[i]);

        alu integer_unit(xo[i],xa[i],xo[i] == `OP_ADDI ? xi[i] : xb[i],alu_result[i]);
        assign result[i] = xo[i] == `OP_LOAD ? load_data :
                           xo[i] == `OP_STORE ? address : alu_result[i];
        assign taken[i] = xo[i] == `OP_JMP ||
                          (xo[i] == `OP_BEQ && xa[i] == xb[i]) ||
                          (xo[i] == `OP_BGEZ && !xa[i][31]);
        assign x_tag[i] = xv[i] && !xf[i] ? xd[i] : 5'd0;
        assign {p_pc[i],p_op[i],p_dest[i],p_value[i],p_store[i]} = packet[i];
        assign p_tag[i] = fast[i] ? p_dest[i] : 5'd0;
        assign aligned[i] = delayed_fp[i] ?
            {delayed[i][108:64],fp_result,delayed[i][31:0]} : delayed[i];
        assign {w_pc[i],w_op[i],w_dest[i],w_value[i],w_store[i]} = wb[i];
        assign w_tag[i] = write_valid[i] ? w_dest[i] : 5'd0;
        assign stores[i] = write_valid[i] && w_op[i] == `OP_STORE;

        always @(posedge clk) begin
            if (reset) begin
                xv[i] <= 0;
                pv[i] <= 0;
                delayed_valid[i] <= 0;
            end else begin
                xv[i] <= issue[i];
                xp[i] <= pc + i;
                xo[i] <= op[i];
                xf[i] <= fp[i];
                xm[i] <= memory[i];
                xd[i] <= d[i];
                xa[i] <= left[i];
                xb[i] <= right[i];
                xi[i] <= imm[i];

                pv[i] <= xv[i];
                pf[i] <= xf[i];
                packet[i] <= {xp[i],xo[i],xd[i],result[i],xb[i]};
                delayed_valid[i] <= pv[i];
                delayed_fp[i] <= pf[i];
                delayed[i] <= packet[i];
            end
        end
    end endgenerate

    assign commit0 = !reset && write_valid[0];
    assign commit1 = !reset && write_valid[1];
    assign commit_pc0 = w_pc[0];
    assign commit_pc1 = w_pc[1];
    assign commit_op0 = w_op[0];
    assign commit_op1 = w_op[1];
    integer k;
    always @(posedge clk) begin
        if (reset) begin
            halted <= 0;
            for (k=0; k<32; k=k+1) regs[k] <= 0;
        end else begin
            if (w_tag[0] != 0) regs[w_tag[0]] <= w_value[0];
            if (w_tag[1] != 0) regs[w_tag[1]] <= w_value[1];
            if ((commit0 && commit_op0 == `OP_HALT) ||
                (commit1 && commit_op1 == `OP_HALT)) halted <= 1;
        end
    end
endmodule
