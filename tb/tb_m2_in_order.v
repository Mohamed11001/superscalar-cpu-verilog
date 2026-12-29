`timescale 1ns/1ps
module tb;
    // POLICY 0 = A, POLICY 1 = B. Both use the same design.
    parameter POLICY = 0;
    reg clk,reset;
    wire halted,commit0,commit1,issue0,issue1,data_stall,resource_stall,flush;
    wire [31:0] pc0,pc1,issue_pc0,issue_pc1;
    wire [7:0] op0,op1;
    superscalar_in_order #(.POLICY(POLICY)) dut(clk,reset,halted,commit0,commit1,
        pc0,pc1,op0,op1,issue0,issue1,data_stall,resource_stall,flush);
    always #5 clk = ~clk;

    reg [31:0] code [0:255], data [0:255], expected [0:287];
    wire [31:0] regs [0:31], memory [0:255];
    wire [31:0] R1=regs[1],R2=regs[2],R3=regs[3],R4=regs[4],
                R5=regs[5],R6=regs[6],R7=regs[7];
    integer cycles,commits,errors,j;
    wire raw = dut.raw;
    wire war = dut.war;
    wire waw = dut.waw;
    wire conflict = dut.conflict;
    genvar k;
    generate
    if (1) begin : view
        integer n;
        initial begin
            #1;
            for (n=0;n<256;n=n+1) begin
                dut.fetch.mem[n] = code[n];
                dut.ram.mem[n] = data[n];
            end
        end
        assign issue_pc0 = dut.pc;
        assign issue_pc1 = dut.pc + 1;
        for(k=0;k<32;k=k+1) begin : rf
            assign regs[k] = dut.regs[k];
        end
        for(k=0;k<256;k=k+1) begin : ram
            assign memory[k] = dut.ram.mem[k];
        end
    end
    endgenerate
    always @(posedge clk) if (!reset && !halted) begin
        cycles = cycles+1;
        commits = commits+commit0+commit1;
        $write("Cycle %0d  issue",cycles);
        if (issue0) $write(" PC%0d",issue_pc0);
        if (issue1) $write(" PC%0d",issue_pc1);
        $write("  | commit");
        if (commit0) $write(" PC%0d",pc0);
        if (commit1) $write(" PC%0d",pc1);
        if (flush) $write("  redirect");
        $display("");
    end
    initial begin
        clk=0; reset=1; cycles=0; commits=0; errors=0;
        $dumpfile("dump.vcd");
        $dumpvars(1,tb);
        for (j=0;j<256;j=j+1) begin
            code[j]=0;
            data[j]=0;
        end
        for (j=0;j<288;j=j+1) expected[j]=0;
        code[0]=32'h0b108000;  // LOAD F1 R0 0
        code[1]=32'h0b208001;  // LOAD F2 R0 1
        code[2]=32'h09312000;  // FADD F3 F1 F2
        code[3]=32'h0710000b;  // ADDI R1 R0 11
        code[4]=32'h07200009;  // ADDI R2 R0 9
        code[5]=32'h07300021;  // ADDI R3 R0 33
        code[6]=32'h0a412000;  // FMUL F4 F1 F2
        code[7]=32'h09512000;  // FADD F5 F1 F2
        code[8]=32'h0b408000;  // LOAD F4 R0 0
        code[9]=32'h0c408006;  // STORE F4 R0 6
        code[10]=32'h0c100007;  // STORE R1 R0 7
        code[11]=32'h0b500006;  // LOAD R5 R0 6
        code[12]=32'h0760000c;  // ADDI R6 R0 12
        code[13]=32'h07600012;  // ADDI R6 R0 18
        code[14]=32'h01761000;  // ADD R7 R6 R1
        code[15]=32'h02621000;  // SUB R6 R2 R1
        code[16]=32'h09812000;  // FADD F8 F1 F2
        code[17]=32'h0b808001;  // LOAD F8 R0 1
        code[18]=32'h0a988000;  // FMUL F9 F8 F8
        code[19]=32'h0c908008;  // STORE F9 R0 8
        code[20]=32'h07a00001;  // ADDI R10 R0 1
        code[21]=32'h0d0aa002;  // BEQ R10 R10 2
        code[22]=32'h0c600009;  // STORE R6 R0 9
        code[23]=32'h10000000;  // HALT
        code[24]=32'h09a12000;  // FADD F10 F1 F2
        code[25]=32'h10000000;  // HALT
        data[0]=32'h00018000;
        data[1]=32'hfffe0000;
        data[5]=32'hdeadbeef;
        data[32]=32'h00000004;
        data[33]=32'hfffffffe;
        data[34]=32'h00000007;
        data[35]=32'h00000007;
        data[36]=32'h00000001;
        data[37]=32'hfffffffb;
        data[38]=32'h00000009;
        data[39]=32'h00000003;
        data[64]=32'hfff80000;
        data[65]=32'hfff84000;
        data[66]=32'hfff88000;
        data[67]=32'hfff8c000;
        data[68]=32'hfff90000;
        data[69]=32'hfff94000;
        data[70]=32'hfff98000;
        data[71]=32'hfff9c000;
        data[72]=32'hfffa0000;
        data[73]=32'hfffa4000;
        data[74]=32'hfffa8000;
        data[75]=32'hfffac000;
        data[76]=32'hfffb0000;
        data[77]=32'hfffb4000;
        data[78]=32'hfffb8000;
        data[79]=32'hfffbc000;
        data[80]=32'hfffc0000;
        data[81]=32'hfffc4000;
        data[82]=32'hfffc8000;
        data[83]=32'hfffcc000;
        data[84]=32'hfffd0000;
        data[85]=32'hfffd4000;
        data[86]=32'hfffd8000;
        data[87]=32'hfffdc000;
        data[88]=32'hfffe0000;
        data[89]=32'hfffe4000;
        data[90]=32'hfffe8000;
        data[91]=32'hfffec000;
        data[92]=32'hffff0000;
        data[93]=32'hffff4000;
        data[94]=32'hffff8000;
        data[95]=32'hffffc000;
        data[97]=32'h00004000;
        data[98]=32'h00008000;
        data[99]=32'h0000c000;
        data[100]=32'h00010000;
        data[101]=32'h00014000;
        data[102]=32'h00018000;
        data[103]=32'h0001c000;
        data[104]=32'h00020000;
        data[105]=32'h00024000;
        data[106]=32'h00028000;
        data[107]=32'h0002c000;
        data[108]=32'h00030000;
        data[109]=32'h00034000;
        data[110]=32'h00038000;
        data[111]=32'h0003c000;
        data[112]=32'h00040000;
        data[113]=32'h00044000;
        data[114]=32'h00048000;
        data[115]=32'h0004c000;
        data[116]=32'h00050000;
        data[117]=32'h00054000;
        data[118]=32'h00058000;
        data[119]=32'h0005c000;
        data[120]=32'h00060000;
        data[121]=32'h00064000;
        data[122]=32'h00068000;
        data[123]=32'h0006c000;
        data[124]=32'h00070000;
        data[125]=32'h00074000;
        data[126]=32'h00078000;
        data[127]=32'h0007c000;
        expected[1]=32'h0000000b;
        expected[2]=32'h00000009;
        expected[3]=32'h00000021;
        expected[5]=32'h00018000;
        expected[6]=32'hfffffffe;
        expected[7]=32'h0000001d;
        expected[10]=32'h00000001;
        expected[17]=32'h00018000;
        expected[18]=32'hfffe0000;
        expected[19]=32'hffff8000;
        expected[20]=32'h00018000;
        expected[21]=32'hffff8000;
        expected[24]=32'hfffe0000;
        expected[25]=32'h00040000;
        expected[26]=32'hffff8000;
        expected[32]=32'h00018000;
        expected[33]=32'hfffe0000;
        expected[37]=32'hdeadbeef;
        expected[38]=32'h00018000;
        expected[39]=32'h0000000b;
        expected[40]=32'h00040000;
        expected[64]=32'h00000004;
        expected[65]=32'hfffffffe;
        expected[66]=32'h00000007;
        expected[67]=32'h00000007;
        expected[68]=32'h00000001;
        expected[69]=32'hfffffffb;
        expected[70]=32'h00000009;
        expected[71]=32'h00000003;
        expected[96]=32'hfff80000;
        expected[97]=32'hfff84000;
        expected[98]=32'hfff88000;
        expected[99]=32'hfff8c000;
        expected[100]=32'hfff90000;
        expected[101]=32'hfff94000;
        expected[102]=32'hfff98000;
        expected[103]=32'hfff9c000;
        expected[104]=32'hfffa0000;
        expected[105]=32'hfffa4000;
        expected[106]=32'hfffa8000;
        expected[107]=32'hfffac000;
        expected[108]=32'hfffb0000;
        expected[109]=32'hfffb4000;
        expected[110]=32'hfffb8000;
        expected[111]=32'hfffbc000;
        expected[112]=32'hfffc0000;
        expected[113]=32'hfffc4000;
        expected[114]=32'hfffc8000;
        expected[115]=32'hfffcc000;
        expected[116]=32'hfffd0000;
        expected[117]=32'hfffd4000;
        expected[118]=32'hfffd8000;
        expected[119]=32'hfffdc000;
        expected[120]=32'hfffe0000;
        expected[121]=32'hfffe4000;
        expected[122]=32'hfffe8000;
        expected[123]=32'hfffec000;
        expected[124]=32'hffff0000;
        expected[125]=32'hffff4000;
        expected[126]=32'hffff8000;
        expected[127]=32'hffffc000;
        expected[129]=32'h00004000;
        expected[130]=32'h00008000;
        expected[131]=32'h0000c000;
        expected[132]=32'h00010000;
        expected[133]=32'h00014000;
        expected[134]=32'h00018000;
        expected[135]=32'h0001c000;
        expected[136]=32'h00020000;
        expected[137]=32'h00024000;
        expected[138]=32'h00028000;
        expected[139]=32'h0002c000;
        expected[140]=32'h00030000;
        expected[141]=32'h00034000;
        expected[142]=32'h00038000;
        expected[143]=32'h0003c000;
        expected[144]=32'h00040000;
        expected[145]=32'h00044000;
        expected[146]=32'h00048000;
        expected[147]=32'h0004c000;
        expected[148]=32'h00050000;
        expected[149]=32'h00054000;
        expected[150]=32'h00058000;
        expected[151]=32'h0005c000;
        expected[152]=32'h00060000;
        expected[153]=32'h00064000;
        expected[154]=32'h00068000;
        expected[155]=32'h0006c000;
        expected[156]=32'h00070000;
        expected[157]=32'h00074000;
        expected[158]=32'h00078000;
        expected[159]=32'h0007c000;
        repeat (2) @(negedge clk);
        reset=0;
        repeat (2000) begin
            @(negedge clk);
            if (halted) begin
                for (j=0;j<32;j=j+1) begin
                    if (regs[j] !== expected[j]) errors=errors+1;
                    if (j<16) $display("R%0d = %0d",j,$signed(regs[j]));
                end
                for (j=0;j<256;j=j+1)
                    if (memory[j] !== expected[32+j]) errors=errors+1;
                if (commits != 24) errors=errors+1;
                if (errors==0) $display("PASS interlocks  POLICY=%0d  cycles=%0d  commits=%0d",POLICY,cycles,commits);
                else $display("FAIL errors=%0d",errors);
                $finish;
            end
        end
        $display("FAIL timeout");
        $finish;
    end
endmodule
