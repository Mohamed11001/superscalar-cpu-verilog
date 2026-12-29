`include "isa.vh"
`timescale 1ns/1ps

module scalar_cpu #(
    parameter IMEM_FILE = "programs/scalar.hex",
    parameter DMEM_FILE = "programs/data.hex"
)(
    input clk, reset,
    output reg halted,
    output commit,
    output [31:0] commit_pc,
    output [7:0] commit_op,
    output data_stall, flush, issue
);
    // IF
    reg [31:0] pc;
    reg stopped;
    wire [31:0] fetched;
    imem #(.FILE(IMEM_FILE)) rom(pc, fetched);

    // ID: unused sources map to R0 so they cannot cause a stall.
    reg d_valid;
    reg [31:0] d_pc, instr;
    wire [7:0] d_op = instr[31:24];
    wire [3:0] d = instr[23:20];
    wire [3:0] a = instr[19:16];
    wire [3:0] b = instr[15:12];
    wire [31:0] imm = {{20{instr[11]}},instr[11:0]};
    wire d_fp = d_op == `OP_FADD || d_op == `OP_FMUL;
    wire d_int = d_op >= `OP_ADD && d_op <= `OP_MUL;
    wire d_mem = d_op == `OP_LOAD || d_op == `OP_STORE;
    wire d_branch = d_op == `OP_BEQ || d_op == `OP_BGEZ;
    wire [4:0] src1 = (d_int || d_mem || d_branch || d_fp) ? {d_fp,a} : 5'd0;
    wire [4:0] src2 = (d_op == `OP_STORE) ? {instr[15],d} :
                      ((d_int && d_op != `OP_ADDI) || d_fp || d_op == `OP_BEQ)
                      ? {d_fp,b} : 5'd0;
    wire [4:0] dest = (d_int || d_fp || d_op == `OP_LOAD)
                     ? {d_fp || (d_op == `OP_LOAD && instr[15]),d} : 5'd0;

    // Pipeline registers
    reg x_valid, m_valid, w_valid;
    reg [31:0] x_pc, m_pc, w_pc;
    reg [7:0] x_op, m_op, w_op;
    reg [4:0] x_dest, m_dest, w_dest;
    reg [4:0] x_src1, x_src2;
    reg [31:0] x_a, x_b, x_imm, m_result, m_store, w_data;

    // WB
    wire fp_valid;
    wire [31:0] fp_result;
    wire w_fp = w_op == `OP_FADD || w_op == `OP_FMUL;
    wire [31:0] wb = w_fp ? fp_result : w_data;
    assign commit = w_valid && !reset && !halted;
    assign commit_pc = w_pc;
    assign commit_op = w_op;
    wire write_reg = commit && w_dest != 0;
    wire [31:0] read1, read2;
    regfile rf(clk, reset, write_reg, w_dest, src1, src2, wb, read1, read2);

    // EX: the newest producer wins. A late result must wait for WB.
    wire m_late = m_op == `OP_LOAD || m_op == `OP_FADD || m_op == `OP_FMUL;
    wire bypass = m_valid && m_dest != 0 && !m_late;
    wire [31:0] left = (bypass && m_dest == x_src1) ? m_result :
                       (write_reg && w_dest == x_src1) ? wb : x_a;
    wire [31:0] right = (bypass && m_dest == x_src2) ? m_result :
                        (write_reg && w_dest == x_src2) ? wb : x_b;
    wire use_imm = x_op == `OP_ADDI || x_op == `OP_LOAD || x_op == `OP_STORE;
    wire [31:0] result;
    alu integer_unit(x_op, left, use_imm ? x_imm : right, result);
    wire x_fp = x_op == `OP_FADD || x_op == `OP_FMUL;
    fp_alu floating_unit(clk, reset, x_valid && x_fp, x_op == `OP_FMUL,
                         left, right, fp_valid, fp_result);

    assign data_stall = !reset && d_valid && x_valid && (x_op == `OP_LOAD || x_fp)
                      && x_dest != 0 && (x_dest == src1 || x_dest == src2);
    assign flush = !reset && x_valid && (x_op == `OP_JMP ||
                   (x_op == `OP_BEQ && left == right) ||
                   (x_op == `OP_BGEZ && !left[31]));
    wire stop_now = x_valid && x_op == `OP_HALT;
    assign issue = !reset && d_valid && !data_stall && !flush && !stop_now;

    // MEM
    wire [31:0] loaded;
    wire store_en = !reset && m_valid && m_op == `OP_STORE;
    dmem #(.FILE(DMEM_FILE)) ram(clk, store_en, m_result, m_store, loaded);

    always @(posedge clk) begin
        if (reset) begin
            pc <= 0;
            stopped <= 0;
            halted <= 0;
            d_valid <= 0;
            x_valid <= 0;
            m_valid <= 0;
            w_valid <= 0;
        end else if (!halted) begin
            // Older instructions drain even when decode stalls.
            w_valid <= m_valid;
            w_pc <= m_pc;
            w_op <= m_op;
            w_dest <= m_dest;
            w_data <= (m_op == `OP_LOAD) ? loaded : m_result;
            if (w_valid && w_op == `OP_HALT) halted <= 1;

            m_valid <= x_valid;
            m_pc <= x_pc;
            m_op <= x_op;
            m_dest <= x_dest;
            m_result <= result;
            m_store <= right;

            x_valid <= d_valid && !data_stall && !flush && !stop_now;
            x_pc <= d_pc;
            x_op <= d_op;
            x_dest <= dest;
            x_src1 <= src1;
            x_src2 <= src2;
            x_a <= read1;
            x_b <= read2;
            x_imm <= imm;

            if (flush || stop_now) begin
                d_valid <= 0;
                if (flush) pc <= x_pc + 1 + x_imm;
                if (stop_now) stopped <= 1;
            end else if (!data_stall && !stopped) begin
                d_valid <= 1;
                d_pc <= pc;
                instr <= fetched;
                pc <= pc + 1;
            end
        end
    end
endmodule
