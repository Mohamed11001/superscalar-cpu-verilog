`include "isa.vh"
`timescale 1ns/1ps

// Policy C. Dispatch in order, execute ready entries, commit from the head.
module superscalar_ooo #(
    parameter IMEM_FILE="programs/scalar.hex",
    parameter DMEM_FILE="programs/data.hex",
    parameter WINDOW=8
)(
    input clk,reset,
    output reg halted,
    output commit0,commit1,
    output [31:0] commit_pc0,commit_pc1,
    output [7:0] commit_op0,commit_op1,
    output issue0,issue1,data_stall,resource_stall,flush
);
    // Shared ROB and window payload
    reg [31:0] pc [0:7], imm [0:7], store_addr [0:7], store_data [0:7];
    reg [7:0] op [0:7];
    reg [5:0] sa [0:7], sb [0:7], dst [0:7], old [0:7];
    reg [4:0] arch [0:7];
    reg [7:0] waiting, done, redirect, fp, memory, store, stop;
    wire [7:0] live, ready;
    wire [2:0] head,tail;
    wire [2:0] h1 = head + 3'd1;
    wire [2:0] t1 = tail + 3'd1;
    wire [3:0] count;
    wire dispatch0,dispatch1,halt;
    wire recover = flush || halt;
    rob queue(clk,reset,dispatch0,dispatch1,done,redirect,stop,store,
              head,tail,count,live,commit0,commit1,flush,halt);
    assign commit_pc0 = pc[head];
    assign commit_pc1 = pc[h1];
    assign commit_op0 = op[head];
    assign commit_op1 = op[h1];
    wire retire0 = commit0 && arch[head] != 0;
    wire retire1 = commit1 && arch[h1] != 0;
    always @(posedge clk)
        if (reset) halted <= 0;
        else if (halt) halted <= 1;

    // Fetch predicts fall-through until a taken branch retires.
    wire [31:0] fetch_pc,word0,word1;
    wire [31:0] target = pc[head] + 1 + imm[head];
    wire valid;
    wire stop_fetch;
    dual_fetch #(.FILE(IMEM_FILE)) fetch(clk,reset,flush,stop_fetch,target,
        dispatch0,dispatch1,valid,fetch_pc,word0,word1);
    wire [7:0] op0,op1;
    wire [4:0] a0,b0,d0,a1,b1,d1;
    wire [31:0] imm0,imm1;
    wire fp0,fp1,mem0,mem1,ctrl0,ctrl1;
    decode dec0(word0,op0,a0,b0,d0,imm0,fp0,mem0,ctrl0);
    decode dec1(word1,op1,a1,b1,d1,imm1,fp1,mem1,ctrl1);

    // Rename. The second instruction can read the first instruction's new tag.
    wire [5:0] pa0,pb0,old0,new0,pa1,pb1,old1,new1;
    wire [63:0] committed_used, tag_ready;
    wire available0,available1;
    wire active = !reset && !halted && !recover;
    assign dispatch0 = active && valid && count < WINDOW && (d0 == 0 || available0);
    assign dispatch1 = dispatch0 && op0 != `OP_HALT && count < (WINDOW-1) &&
                       (d1 == 0 || available1);
    // A redirect restarts fetch even if a wrong-path HALT stopped it.
    assign stop_fetch = (dispatch0 && op0 == `OP_HALT) ||
                        (dispatch1 && op1 == `OP_HALT);
    wire alloc0 = dispatch0 && d0 != 0;
    wire alloc1 = dispatch1 && d1 != 0;
    rat maps(clk,reset,recover,a0,b0,d0,a1,b1,d1,alloc0,alloc1,new0,new1,
             pa0,pb0,old0,pa1,pb1,old1,retire0,retire1,
             arch[head],arch[h1],dst[head],dst[h1],committed_used);
    free_list pool(clk,reset,recover,committed_used,d0[4],d1[4],alloc0,alloc1,
                   new0,new1,available0,available1,retire0,retire1,old[head],old[h1]);

    // Wakeup and oldest-ready select
    genvar k;
    generate for (k=0;k<8;k=k+1) begin : wakeup
        assign ready[k] = tag_ready[sa[k]] && tag_ready[sb[k]];
    end endgenerate
    wire found0,found1,blocked_data,blocked_unit;
    wire [2:0] s0,s1;
    instruction_window window(head,live,waiting,ready,fp,memory,store,
        found0,found1,s0,s1,blocked_data,blocked_unit);
    assign issue0 = active && found0;
    assign issue1 = active && found1;
    assign data_stall = active && !issue1 && blocked_data;
    assign resource_stall = active && !issue1 && !blocked_data &&
                            (blocked_unit || (valid && !dispatch0));

    // Two integer lanes and one pipelined FP unit
    wire [31:0] l0,r0,l1,r1,alu0,alu1,value0,value1,fp_result;
    wire fast0 = issue0 && !fp[s0];
    wire fast1 = issue1 && !fp[s1];
    wire write0 = fast0 && arch[s0] != 0;
    wire write1 = fast1 && arch[s1] != 0;
    wire fp_lane1 = issue1 && fp[s1];
    wire fp_start = (issue0 && fp[s0]) || fp_lane1;
    wire [2:0] fp_slot = fp_lane1 ? s1 : s0;
    reg [2:0] fp_stage1,fp_stage2;
    wire fp_valid;
    wire fp_write = active && fp_valid;
    always @(posedge clk) begin
        fp_stage1 <= fp_slot;
        fp_stage2 <= fp_stage1;
    end
    fp_alu fpu(clk,reset || recover,fp_start,op[fp_slot] == `OP_FMUL,
               fp_lane1 ? l1 : l0,fp_lane1 ? r1 : r0,fp_valid,fp_result);
    physical_regs prf(clk,reset,recover,alloc0,alloc1,new0,new1,
        write0,write1,fp_write,dst[s0],dst[s1],dst[fp_stage2],value0,value1,fp_result,
        sa[s0],sb[s0],sa[s1],sb[s1],l0,r0,l1,r1,tag_ready);
    alu int0(op[s0],l0,op[s0] == `OP_ADDI ? imm[s0] : r0,alu0);
    alu int1(op[s1],l1,op[s1] == `OP_ADDI ? imm[s1] : r1,alu1);

    // Stores record their address and data at issue. Only commit can write RAM.
    wire mem_lane1 = issue1 && memory[s1];
    wire [31:0] address = mem_lane1 ? l1 + imm[s1] : l0 + imm[s0];
    wire [31:0] loaded;
    wire [2:0] store_slot = commit1 && store[h1] ? h1 : head;
    wire store_en = (commit0 && store[head]) || (commit1 && store[h1]);
    dual_dmem #(.FILE(DMEM_FILE)) ram(clk,store_en,address,
        store_addr[store_slot],store_data[store_slot],loaded);
    assign value0 = op[s0] == `OP_LOAD ? loaded : alu0;
    assign value1 = op[s1] == `OP_LOAD ? loaded : alu1;

    function taken;
        input [7:0] opcode;
        input [31:0] left,right;
        begin
            taken = opcode == `OP_JMP || (opcode == `OP_BEQ && left == right) ||
                    (opcode == `OP_BGEZ && !left[31]);
        end
    endfunction

    // Distinct dispatch, issue and FP return slots can update together.
    always @(posedge clk) begin
        if (reset || recover) begin
            waiting <= 0;
            done <= 0;
            redirect <= 0;
        end else begin
            if (dispatch0) begin
                pc[tail] <= fetch_pc;
                op[tail] <= op0;
                imm[tail] <= imm0;
                sa[tail] <= pa0;
                sb[tail] <= pb0;
                dst[tail] <= alloc0 ? new0 : 0;
                old[tail] <= old0;
                arch[tail] <= d0;
                fp[tail] <= fp0;
                memory[tail] <= mem0;
                store[tail] <= op0 == `OP_STORE;
                stop[tail] <= op0 == `OP_HALT;
                waiting[tail] <= 1;
                done[tail] <= 0;
                redirect[tail] <= 0;
            end
            if (dispatch1) begin
                pc[t1] <= fetch_pc + 1;
                op[t1] <= op1;
                imm[t1] <= imm1;
                sa[t1] <= pa1;
                sb[t1] <= pb1;
                dst[t1] <= alloc1 ? new1 : 0;
                old[t1] <= old1;
                arch[t1] <= d1;
                fp[t1] <= fp1;
                memory[t1] <= mem1;
                store[t1] <= op1 == `OP_STORE;
                stop[t1] <= op1 == `OP_HALT;
                waiting[t1] <= 1;
                done[t1] <= 0;
                redirect[t1] <= 0;
            end
            if (issue0) begin
                waiting[s0] <= 0;
                done[s0] <= fast0;
                redirect[s0] <= taken(op[s0],l0,r0);
                if (store[s0]) begin
                    store_addr[s0] <= address;
                    store_data[s0] <= r0;
                end
            end
            if (issue1) begin
                waiting[s1] <= 0;
                done[s1] <= fast1;
                redirect[s1] <= taken(op[s1],l1,r1);
                if (store[s1]) begin
                    store_addr[s1] <= address;
                    store_data[s1] <= r1;
                end
            end
            if (fp_write) done[fp_stage2] <= 1;
        end
    end
endmodule
