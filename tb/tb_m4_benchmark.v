`timescale 1ns/1ps
// Five independent copies of top_cpu run the same program together.
// Select a single test by setting FIRST and LAST to the same number.
module tb;
    localparam FIRST=0, LAST=21;
    reg clk,reset;
    reg [31:0] code [0:255], seed [0:255], expected [0:287];
    integer test_id, expected_count, errors, j, elapsed;
    reg [8*20-1:0] test_name;
    wire [4:0] finished;
    always #5 clk=~clk;

    runner #(.POLICY(3)) scalar(clk,reset,finished[0]);
    runner #(.POLICY(0)) coreA(clk,reset,finished[1]);
    runner #(.POLICY(1)) coreB(clk,reset,finished[2]);
    runner #(.POLICY(2)) coreC(clk,reset,finished[3]);
    runner #(.POLICY(2),.WINDOW(4)) coreC4(clk,reset,finished[4]);

    // Convenient EPWave signals for the four main cores.
    wire [31:0] cycles_scalar=scalar.cycles, cycles_A=coreA.cycles;
    wire [31:0] cycles_B=coreB.cycles, cycles_C=coreC.cycles;
    wire [31:0] commits_C=coreC.commits;
    wire issue0=coreC.i0, issue1=coreC.i1;
    wire commit0=coreC.c0, commit1=coreC.c1, flush=coreC.flush;

    task prepare;
        input integer id;
        integer n;
        begin
            for(n=0;n<256;n=n+1) begin
                code[n]=0;
                seed[n]=0;
            end
            seed[0]=32'h00018000;
            seed[1]=32'hfffe0000;
            seed[5]=32'hdeadbeef;
            seed[32]=32'h00000004;
            seed[33]=32'hfffffffe;
            seed[34]=32'h00000007;
            seed[35]=32'h00000007;
            seed[36]=32'h00000001;
            seed[37]=32'hfffffffb;
            seed[38]=32'h00000009;
            seed[39]=32'h00000003;
            for(n=0;n<64;n=n+1) seed[64+n]=(n-32)*16384;
            for(n=0;n<32;n=n+1) expected[n]=0;
            for(n=0;n<256;n=n+1) expected[32+n]=seed[n];
            case(id)
                0: begin
                    test_name="dependency"; expected_count=21;
                    code[0]=32'h07400006; // ADDI R4 R0 6
                    code[1]=32'h07700002; // ADDI R7 R0 2
                    code[2]=32'h07100003; // ADDI R1 R0 3
                    code[3]=32'h07900004; // ADDI R9 R0 4
                    code[4]=32'h07e00007; // ADDI R14 R0 7
                    code[5]=32'h0be08000; // LOAD F14 R0 0
                    code[6]=32'h0bb08001; // LOAD F11 R0 1
                    code[7]=32'h0b708000; // LOAD F7 R0 0
                    code[8]=32'h01447000; // ADD R4 R4 R7
                    code[9]=32'h095eb000; // FADD F5 F14 F11
                    code[10]=32'h01244000; // ADD R2 R4 R4
                    code[11]=32'h07d20ffd; // ADDI R13 R2 -3
                    code[12]=32'h09a57000; // FADD F10 F5 F7
                    code[13]=32'h07340ffb; // ADDI R3 R4 -5
                    code[14]=32'h01f31000; // ADD R15 R3 R1
                    code[15]=32'h0aca5000; // FMUL F12 F10 F5
                    code[16]=32'h01af9000; // ADD R10 R15 R9
                    code[17]=32'h016a9000; // ADD R6 R10 R9
                    code[18]=32'h078e0008; // ADDI R8 R14 8
                    code[19]=32'h07c80fff; // ADDI R12 R8 -1
                    code[20]=32'h10000000; // HALT
                    expected[1]=32'h00000003;
                    expected[2]=32'h00000010;
                    expected[3]=32'h00000003;
                    expected[4]=32'h00000008;
                    expected[6]=32'h0000000e;
                    expected[7]=32'h00000002;
                    expected[8]=32'h0000000f;
                    expected[9]=32'h00000004;
                    expected[10]=32'h0000000a;
                    expected[12]=32'h0000000e;
                    expected[13]=32'h0000000d;
                    expected[14]=32'h00000007;
                    expected[15]=32'h00000006;
                    expected[21]=32'hffff8000;
                    expected[23]=32'h00018000;
                    expected[26]=32'h00010000;
                    expected[27]=32'hfffe0000;
                    expected[28]=32'hffff8000;
                    expected[30]=32'h00018000;
                end
                1: begin
                    test_name="renaming"; expected_count=14;
                    code[0]=32'h07100004; // ADDI R1 R0 4
                    code[1]=32'h07200007; // ADDI R2 R0 7
                    code[2]=32'h07300009; // ADDI R3 R0 9
                    code[3]=32'h07a00003; // ADDI R10 R0 3
                    code[4]=32'h07d00006; // ADDI R13 R0 6
                    code[5]=32'h07510003; // ADDI R5 R1 3
                    code[6]=32'h07750001; // ADDI R7 R5 1
                    code[7]=32'h018d7000; // ADD R8 R13 R7
                    code[8]=32'h01733000; // ADD R7 R3 R3
                    code[9]=32'h07b10007; // ADDI R11 R1 7
                    code[10]=32'h01cba000; // ADD R12 R11 R10
                    code[11]=32'h016c7000; // ADD R6 R12 R7
                    code[12]=32'h07d20042; // ADDI R13 R2 66
                    code[13]=32'h10000000; // HALT
                    expected[1]=32'h00000004;
                    expected[2]=32'h00000007;
                    expected[3]=32'h00000009;
                    expected[5]=32'h00000007;
                    expected[6]=32'h00000020;
                    expected[7]=32'h00000012;
                    expected[8]=32'h0000000e;
                    expected[10]=32'h00000003;
                    expected[11]=32'h0000000b;
                    expected[12]=32'h0000000e;
                    expected[13]=32'h00000049;
                end
                2: begin
                    test_name="bubble"; expected_count=60;
                    code[0]=32'h07100000; // ADDI R1 R0 0
                    code[1]=32'h07200006; // ADDI R2 R0 6
                    code[2]=32'h0b310020; // LOAD R3 R1 32
                    code[3]=32'h0b410021; // LOAD R4 R1 33
                    code[4]=32'h02543000; // SUB R5 R4 R3
                    code[5]=32'h0e050002; // BGEZ R5 2
                    code[6]=32'h0c410020; // STORE R4 R1 32
                    code[7]=32'h0c310021; // STORE R3 R1 33
                    code[8]=32'h07110001; // ADDI R1 R1 1
                    code[9]=32'h07220fff; // ADDI R2 R2 -1
                    code[10]=32'h0e020ff7; // BGEZ R2 -9
                    code[11]=32'h10000000; // HALT
                    expected[1]=32'h00000007;
                    expected[2]=32'hffffffff;
                    expected[3]=32'h00000009;
                    expected[4]=32'h00000003;
                    expected[5]=32'hfffffffa;
                    expected[64]=32'hfffffffe;
                    expected[65]=32'h00000004;
                    expected[67]=32'h00000001;
                    expected[68]=32'hfffffffb;
                    expected[69]=32'h00000007;
                    expected[70]=32'h00000003;
                    expected[71]=32'h00000009;
                end
                3: begin
                    test_name="array"; expected_count=323;
                    code[0]=32'h0b008000; // LOAD F0 R0 0
                    code[1]=32'h0710003f; // ADDI R1 R0 63
                    code[2]=32'h0b118040; // LOAD F1 R1 64
                    code[3]=32'h09110000; // FADD F1 F1 F0
                    code[4]=32'h0c118040; // STORE F1 R1 64
                    code[5]=32'h07110fff; // ADDI R1 R1 -1
                    code[6]=32'h0e010ffb; // BGEZ R1 -5
                    code[7]=32'h10000000; // HALT
                    for(n=0;n<64;n=n+1) expected[96+n]=seed[64+n]+98304;
                    expected[1]=32'hffffffff;
                    expected[16]=32'h00018000;
                    expected[17]=32'hfff98000;
                end
                4: begin
                    test_name="array_x2"; expected_count=259;
                    code[0]=32'h0b008000; // LOAD F0 R0 0
                    code[1]=32'h0710003f; // ADDI R1 R0 63
                    code[2]=32'h0b118040; // LOAD F1 R1 64
                    code[3]=32'h0b21803f; // LOAD F2 R1 63
                    code[4]=32'h09110000; // FADD F1 F1 F0
                    code[5]=32'h09220000; // FADD F2 F2 F0
                    code[6]=32'h0c118040; // STORE F1 R1 64
                    code[7]=32'h0c21803f; // STORE F2 R1 63
                    code[8]=32'h07110ffe; // ADDI R1 R1 -2
                    code[9]=32'h0e010ff8; // BGEZ R1 -8
                    code[10]=32'h10000000; // HALT
                    for(n=0;n<64;n=n+1) expected[96+n]=seed[64+n]+98304;
                    expected[1]=32'hffffffff;
                    expected[16]=32'h00018000;
                    expected[17]=32'hfff9c000;
                    expected[18]=32'hfff98000;
                end
                5: begin
                    test_name="array_x4"; expected_count=227;
                    code[0]=32'h0b008000; // LOAD F0 R0 0
                    code[1]=32'h0710003f; // ADDI R1 R0 63
                    code[2]=32'h0b118040; // LOAD F1 R1 64
                    code[3]=32'h0b21803f; // LOAD F2 R1 63
                    code[4]=32'h0b31803e; // LOAD F3 R1 62
                    code[5]=32'h0b41803d; // LOAD F4 R1 61
                    code[6]=32'h09110000; // FADD F1 F1 F0
                    code[7]=32'h09220000; // FADD F2 F2 F0
                    code[8]=32'h09330000; // FADD F3 F3 F0
                    code[9]=32'h09440000; // FADD F4 F4 F0
                    code[10]=32'h0c118040; // STORE F1 R1 64
                    code[11]=32'h0c21803f; // STORE F2 R1 63
                    code[12]=32'h0c31803e; // STORE F3 R1 62
                    code[13]=32'h0c41803d; // STORE F4 R1 61
                    code[14]=32'h07110ffc; // ADDI R1 R1 -4
                    code[15]=32'h0e010ff2; // BGEZ R1 -14
                    code[16]=32'h10000000; // HALT
                    for(n=0;n<64;n=n+1) expected[96+n]=seed[64+n]+98304;
                    expected[1]=32'hffffffff;
                    expected[16]=32'h00018000;
                    expected[17]=32'hfffa4000;
                    expected[18]=32'hfffa0000;
                    expected[19]=32'hfff9c000;
                    expected[20]=32'hfff98000;
                end
                6: begin
                    test_name="t01_raw"; expected_count=5;
                    code[0]=32'h07100007; // ADDI R1 R0 7
                    code[1]=32'h01211000; // ADD R2 R1 R1
                    code[2]=32'h08321000; // MUL R3 R2 R1
                    code[3]=32'h02432000; // SUB R4 R3 R2
                    code[4]=32'h10000000; // HALT
                    expected[1]=32'h00000007;
                    expected[2]=32'h0000000e;
                    expected[3]=32'h00000062;
                    expected[4]=32'h00000054;
                end
                7: begin
                    test_name="t02_war"; expected_count=6;
                    code[0]=32'h07200008; // ADDI R2 R0 8
                    code[1]=32'h00000000; // NOP
                    code[2]=32'h07120003; // ADDI R1 R2 3
                    code[3]=32'h0720000c; // ADDI R2 R0 12
                    code[4]=32'h01312000; // ADD R3 R1 R2
                    code[5]=32'h10000000; // HALT
                    expected[1]=32'h0000000b;
                    expected[2]=32'h0000000c;
                    expected[3]=32'h00000017;
                end
                8: begin
                    test_name="t03_waw"; expected_count=5;
                    code[0]=32'h07100008; // ADDI R1 R0 8
                    code[1]=32'h07100ff7; // ADDI R1 R0 -9
                    code[2]=32'h07110003; // ADDI R1 R1 3
                    code[3]=32'h01211000; // ADD R2 R1 R1
                    code[4]=32'h10000000; // HALT
                    expected[1]=32'hfffffffa;
                    expected[2]=32'hfffffff4;
                end
                9: begin
                    test_name="t04_zero"; expected_count=7;
                    code[0]=32'h07000007; // ADDI R0 R0 7
                    code[1]=32'h0b000000; // LOAD R0 R0 0
                    code[2]=32'h07100fff; // ADDI R1 R0 -1
                    code[3]=32'h0720001f; // ADDI R2 R0 31
                    code[4]=32'h06312000; // SRL R3 R1 R2
                    code[5]=32'h05432000; // SLL R4 R3 R2
                    code[6]=32'h10000000; // HALT
                    expected[1]=32'hffffffff;
                    expected[2]=32'h0000001f;
                    expected[3]=32'h00000001;
                    expected[4]=32'h80000000;
                end
                10: begin
                    test_name="t05_lsu"; expected_count=7;
                    code[0]=32'h0b100000; // LOAD R1 R0 0
                    code[1]=32'h0b200001; // LOAD R2 R0 1
                    code[2]=32'h0c100007; // STORE R1 R0 7
                    code[3]=32'h0c200008; // STORE R2 R0 8
                    code[4]=32'h0b300008; // LOAD R3 R0 8
                    code[5]=32'h0b400007; // LOAD R4 R0 7
                    code[6]=32'h10000000; // HALT
                    expected[1]=32'h00018000;
                    expected[2]=32'hfffe0000;
                    expected[3]=32'hfffe0000;
                    expected[4]=32'h00018000;
                    expected[39]=32'h00018000;
                    expected[40]=32'hfffe0000;
                end
                11: begin
                    test_name="t06_fp"; expected_count=7;
                    code[0]=32'h0b008000; // LOAD F0 R0 0
                    code[1]=32'h0b108001; // LOAD F1 R0 1
                    code[2]=32'h09210000; // FADD F2 F1 F0
                    code[3]=32'h0a301000; // FMUL F3 F0 F1
                    code[4]=32'h0a423000; // FMUL F4 F2 F3
                    code[5]=32'h0c408009; // STORE F4 R0 9
                    code[6]=32'h10000000; // HALT
                    expected[16]=32'h00018000;
                    expected[17]=32'hfffe0000;
                    expected[18]=32'hffff8000;
                    expected[19]=32'hfffd0000;
                    expected[20]=32'h00018000;
                    expected[41]=32'h00018000;
                end
                12: begin
                    test_name="t07_flush"; expected_count=6;
                    code[0]=32'h07100fff; // ADDI R1 R0 -1
                    code[1]=32'h0e010002; // BGEZ R1 2
                    code[2]=32'h07200001; // ADDI R2 R0 1
                    code[3]=32'h0d022002; // BEQ R2 R2 2
                    code[4]=32'h0c200005; // STORE R2 R0 5
                    code[5]=32'h10000000; // HALT
                    code[6]=32'h0f000001; // JMP 1
                    code[7]=32'h07200037; // ADDI R2 R0 55
                    code[8]=32'h10000000; // HALT
                    expected[1]=32'hffffffff;
                    expected[2]=32'h00000001;
                end
                13: begin
                    test_name="t08_store"; expected_count=8;
                    code[0]=32'h07100009; // ADDI R1 R0 9
                    code[1]=32'h07200008; // ADDI R2 R0 8
                    code[2]=32'h0c120fff; // STORE R1 R2 -1
                    code[3]=32'h0b300007; // LOAD R3 R0 7
                    code[4]=32'h01431000; // ADD R4 R3 R1
                    code[5]=32'h0c400007; // STORE R4 R0 7
                    code[6]=32'h0b500007; // LOAD R5 R0 7
                    code[7]=32'h10000000; // HALT
                    expected[1]=32'h00000009;
                    expected[2]=32'h00000008;
                    expected[3]=32'h00000009;
                    expected[4]=32'h00000012;
                    expected[5]=32'h00000012;
                    expected[39]=32'h00000012;
                end
                14: begin
                    test_name="t09_wb"; expected_count=9;
                    code[0]=32'h0b008000; // LOAD F0 R0 0
                    code[1]=32'h07100002; // ADDI R1 R0 2
                    code[2]=32'h0a100000; // FMUL F1 F0 F0
                    code[3]=32'h07200003; // ADDI R2 R0 3
                    code[4]=32'h01312000; // ADD R3 R1 R2
                    code[5]=32'h08412000; // MUL R4 R1 R2
                    code[6]=32'h0b108001; // LOAD F1 R0 1
                    code[7]=32'h09210000; // FADD F2 F1 F0
                    code[8]=32'h10000000; // HALT
                    expected[1]=32'h00000002;
                    expected[2]=32'h00000003;
                    expected[3]=32'h00000005;
                    expected[4]=32'h00000006;
                    expected[16]=32'h00018000;
                    expected[17]=32'hfffe0000;
                    expected[18]=32'hffff8000;
                end
                15: begin
                    test_name="t10_dual"; expected_count=8;
                    code[0]=32'h07100005; // ADDI R1 R0 5
                    code[1]=32'h0720000c; // ADDI R2 R0 12
                    code[2]=32'h03312000; // AND R3 R1 R2
                    code[3]=32'h04412000; // OR R4 R1 R2
                    code[4]=32'h01543000; // ADD R5 R4 R3
                    code[5]=32'h08634000; // MUL R6 R3 R4
                    code[6]=32'h02765000; // SUB R7 R6 R5
                    code[7]=32'h10000000; // HALT
                    expected[1]=32'h00000005;
                    expected[2]=32'h0000000c;
                    expected[3]=32'h00000004;
                    expected[4]=32'h0000000d;
                    expected[5]=32'h00000011;
                    expected[6]=32'h00000034;
                    expected[7]=32'h00000023;
                end
                16: begin
                    test_name="renamed"; expected_count=14;
                    code[0]=32'h07100004; // ADDI R1 R0 4
                    code[1]=32'h07200007; // ADDI R2 R0 7
                    code[2]=32'h07300009; // ADDI R3 R0 9
                    code[3]=32'h07a00003; // ADDI R10 R0 3
                    code[4]=32'h07d00006; // ADDI R13 R0 6
                    code[5]=32'h07510003; // ADDI R5 R1 3
                    code[6]=32'h07750001; // ADDI R7 R5 1
                    code[7]=32'h018d7000; // ADD R8 R13 R7
                    code[8]=32'h01933000; // ADD R9 R3 R3
                    code[9]=32'h07b10007; // ADDI R11 R1 7
                    code[10]=32'h01cba000; // ADD R12 R11 R10
                    code[11]=32'h016c9000; // ADD R6 R12 R9
                    code[12]=32'h07e20042; // ADDI R14 R2 66
                    code[13]=32'h10000000; // HALT
                    expected[1]=32'h00000004;
                    expected[2]=32'h00000007;
                    expected[3]=32'h00000009;
                    expected[5]=32'h00000007;
                    expected[6]=32'h00000020;
                    expected[7]=32'h00000008;
                    expected[8]=32'h0000000e;
                    expected[9]=32'h00000012;
                    expected[10]=32'h00000003;
                    expected[11]=32'h0000000b;
                    expected[12]=32'h0000000e;
                    expected[13]=32'h00000006;
                    expected[14]=32'h00000049;
                end
                17: begin
                    test_name="scalar"; expected_count=41;
                    code[0]=32'h07100005; // ADDI R1 R0 5
                    code[1]=32'h07210ffe; // ADDI R2 R1 -2
                    code[2]=32'h01312000; // ADD R3 R1 R2
                    code[3]=32'h02431000; // SUB R4 R3 R1
                    code[4]=32'h08534000; // MUL R5 R3 R4
                    code[5]=32'h03653000; // AND R6 R5 R3
                    code[6]=32'h04752000; // OR R7 R5 R2
                    code[7]=32'h05822000; // SLL R8 R2 R2
                    code[8]=32'h07900ff8; // ADDI R9 R0 -8
                    code[9]=32'h06a92000; // SRL R10 R9 R2
                    code[10]=32'h0700002a; // ADDI R0 R0 42
                    code[11]=32'h07b00007; // ADDI R11 R0 7
                    code[12]=32'h07bb0001; // ADDI R11 R11 1
                    code[13]=32'h0cb20fff; // STORE R11 R2 -1
                    code[14]=32'h0bc20fff; // LOAD R12 R2 -1
                    code[15]=32'h01dcb000; // ADD R13 R12 R11
                    code[16]=32'h0be00002; // LOAD R14 R0 2
                    code[17]=32'h0ce00003; // STORE R14 R0 3
                    code[18]=32'h0b008000; // LOAD F0 R0 0
                    code[19]=32'h0b108001; // LOAD F1 R0 1
                    code[20]=32'h0a201000; // FMUL F2 F0 F1
                    code[21]=32'h09320000; // FADD F3 F2 F0
                    code[22]=32'h0c308004; // STORE F3 R0 4
                    code[23]=32'h09400000; // FADD F4 F0 F0
                    code[24]=32'h0a511000; // FMUL F5 F1 F1
                    code[25]=32'h01f00000; // ADD R15 R0 R0
                    code[26]=32'h0d012002; // BEQ R1 R2 2
                    code[27]=32'h0e090002; // BGEZ R9 2
                    code[28]=32'h07ff0002; // ADDI R15 R15 2
                    code[29]=32'h07ff0fff; // ADDI R15 R15 -1
                    code[30]=32'h0e0f0ffe; // BGEZ R15 -2
                    code[31]=32'h0d03b002; // BEQ R3 R11 2
                    code[32]=32'h0c500005; // STORE R5 R0 5
                    code[33]=32'h10000000; // HALT
                    code[34]=32'h0f000002; // JMP 2
                    code[35]=32'h10000000; // HALT
                    code[36]=32'h07100063; // ADDI R1 R0 99
                    code[37]=32'h00000000; // NOP
                    code[38]=32'h0b600003; // LOAD R6 R0 3
                    code[39]=32'h0d06b002; // BEQ R6 R11 2
                    code[40]=32'h07200063; // ADDI R2 R0 99
                    code[41]=32'h0c500005; // STORE R5 R0 5
                    code[42]=32'h10000000; // HALT
                    code[43]=32'h0c500005; // STORE R5 R0 5
                    code[44]=32'h07100063; // ADDI R1 R0 99
                    expected[1]=32'h00000005;
                    expected[2]=32'h00000003;
                    expected[3]=32'h00000008;
                    expected[4]=32'h00000003;
                    expected[5]=32'h00000018;
                    expected[6]=32'h00000008;
                    expected[7]=32'h0000001b;
                    expected[8]=32'h00000018;
                    expected[9]=32'hfffffff8;
                    expected[10]=32'h1fffffff;
                    expected[11]=32'h00000008;
                    expected[12]=32'h00000008;
                    expected[13]=32'h00000010;
                    expected[14]=32'h00000008;
                    expected[15]=32'hffffffff;
                    expected[16]=32'h00018000;
                    expected[17]=32'hfffe0000;
                    expected[18]=32'hfffd0000;
                    expected[19]=32'hfffe8000;
                    expected[20]=32'h00030000;
                    expected[21]=32'h00040000;
                    expected[34]=32'h00000008;
                    expected[35]=32'h00000008;
                    expected[36]=32'hfffe8000;
                end
                18: begin
                    test_name="interlocks"; expected_count=24;
                    code[0]=32'h0b108000; // LOAD F1 R0 0
                    code[1]=32'h0b208001; // LOAD F2 R0 1
                    code[2]=32'h09312000; // FADD F3 F1 F2
                    code[3]=32'h0710000b; // ADDI R1 R0 11
                    code[4]=32'h07200009; // ADDI R2 R0 9
                    code[5]=32'h07300021; // ADDI R3 R0 33
                    code[6]=32'h0a412000; // FMUL F4 F1 F2
                    code[7]=32'h09512000; // FADD F5 F1 F2
                    code[8]=32'h0b408000; // LOAD F4 R0 0
                    code[9]=32'h0c408006; // STORE F4 R0 6
                    code[10]=32'h0c100007; // STORE R1 R0 7
                    code[11]=32'h0b500006; // LOAD R5 R0 6
                    code[12]=32'h0760000c; // ADDI R6 R0 12
                    code[13]=32'h07600012; // ADDI R6 R0 18
                    code[14]=32'h01761000; // ADD R7 R6 R1
                    code[15]=32'h02621000; // SUB R6 R2 R1
                    code[16]=32'h09812000; // FADD F8 F1 F2
                    code[17]=32'h0b808001; // LOAD F8 R0 1
                    code[18]=32'h0a988000; // FMUL F9 F8 F8
                    code[19]=32'h0c908008; // STORE F9 R0 8
                    code[20]=32'h07a00001; // ADDI R10 R0 1
                    code[21]=32'h0d0aa002; // BEQ R10 R10 2
                    code[22]=32'h0c600009; // STORE R6 R0 9
                    code[23]=32'h10000000; // HALT
                    code[24]=32'h09a12000; // FADD F10 F1 F2
                    code[25]=32'h10000000; // HALT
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
                    expected[38]=32'h00018000;
                    expected[39]=32'h0000000b;
                    expected[40]=32'h00040000;
                end
                19: begin
                    test_name="false_deps"; expected_count=9;
                    code[0]=32'h0b108000; // LOAD F1 R0 0
                    code[1]=32'h0b208001; // LOAD F2 R0 1
                    code[2]=32'h0a312000; // FMUL F3 F1 F2
                    code[3]=32'h09431000; // FADD F4 F3 F1
                    code[4]=32'h0a542000; // FMUL F5 F4 F2
                    code[5]=32'h09411000; // FADD F4 F1 F1
                    code[6]=32'h0c50800a; // STORE F5 R0 10
                    code[7]=32'h0c40800b; // STORE F4 R0 11
                    code[8]=32'h10000000; // HALT
                    expected[17]=32'h00018000;
                    expected[18]=32'hfffe0000;
                    expected[19]=32'hfffd0000;
                    expected[20]=32'h00030000;
                    expected[21]=32'h00030000;
                    expected[42]=32'h00030000;
                    expected[43]=32'h00030000;
                end
                20: begin
                    test_name="recovery"; expected_count=8;
                    code[0]=32'h0b108000; // LOAD F1 R0 0
                    code[1]=32'h0a211000; // FMUL F2 F1 F1
                    code[2]=32'h0d000006; // BEQ R0 R0 6
                    code[3]=32'h0710002a; // ADDI R1 R0 42
                    code[4]=32'h0c100005; // STORE R1 R0 5
                    code[5]=32'h0a222000; // FMUL F2 F2 F2
                    code[6]=32'h10000000; // HALT
                    code[7]=32'h0730002f; // ADDI R3 R0 47
                    code[8]=32'h0f000006; // JMP 6
                    code[9]=32'h07100007; // ADDI R1 R0 7
                    code[10]=32'h07110005; // ADDI R1 R1 5
                    code[11]=32'h0c20800a; // STORE F2 R0 10
                    code[12]=32'h0b40000a; // LOAD R4 R0 10
                    code[13]=32'h10000000; // HALT
                    code[14]=32'h0c100001; // STORE R1 R0 1
                    expected[1]=32'h0000000c;
                    expected[4]=32'h00024000;
                    expected[17]=32'h00018000;
                    expected[18]=32'h00024000;
                    expected[42]=32'h00024000;
                end
                21: begin
                    test_name="wrap"; expected_count=284;
                    code[0]=32'h07100027; // ADDI R1 R0 39
                    code[1]=32'h07200000; // ADDI R2 R0 0
                    code[2]=32'h07220001; // ADDI R2 R2 1
                    code[3]=32'h07220002; // ADDI R2 R2 2
                    code[4]=32'h07320001; // ADDI R3 R2 1
                    code[5]=32'h07320002; // ADDI R3 R2 2
                    code[6]=32'h07000003; // ADDI R0 R0 3
                    code[7]=32'h07110fff; // ADDI R1 R1 -1
                    code[8]=32'h0e010ff9; // BGEZ R1 -7
                    code[9]=32'h0c300009; // STORE R3 R0 9
                    code[10]=32'h10000000; // HALT
                    expected[1]=32'hffffffff;
                    expected[2]=32'h00000078;
                    expected[3]=32'h0000007a;
                    expected[41]=32'h0000007a;
                end
                default: begin $display("FAIL invalid test"); $finish; end
            endcase
        end
    endtask

    initial begin
        clk=0; reset=1; errors=0;
        $dumpfile("dump.vcd");
        $dumpvars(1,tb);
        if (FIRST<0 || LAST>21 || FIRST>LAST) begin
            $display("FAIL choose 0 <= FIRST <= LAST <= 21");
            $finish;
        end
        for(test_id=FIRST;test_id<=LAST;test_id=test_id+1) begin
            reset=1;
            prepare(test_id);
            repeat(2) @(negedge clk);
            reset=0;
            elapsed=0;
            while(finished!==5'b11111 && elapsed<3000) begin
                @(negedge clk);
                elapsed=elapsed+1;
            end
            if(finished!==5'b11111) begin
                $display("FAIL timeout %0s",test_name);
                $finish;
            end
            scalar.report("Scalar",scalar.cycles);
            coreA.report("A",scalar.cycles);
            coreB.report("B",scalar.cycles);
            coreC.report("C",scalar.cycles);
            coreC4.report("C4",scalar.cycles);
        end
        if(errors==0) $display("PASS M4 programs=%0d runs=%0d",LAST-FIRST+1,5*(LAST-FIRST+1));
        else $display("FAIL M4 errors=%0d",errors);
        $finish;
    end
endmodule

module runner #(parameter POLICY=0, WINDOW=8)(input clk,reset,output halted);
    wire c0,c1,i0,i1,ds,rs,flush;
    wire [31:0] pc0,pc1;
    wire [7:0] op0,op1,u0,u1;
    top_cpu #(.POLICY(POLICY),.WINDOW(WINDOW)) dut(
        clk,reset,halted,c0,c1,pc0,pc1,op0,op1,i0,i1,ds,rs,flush);
    wire [31:0] regs [0:31], ram [0:255];
    integer cycles,commits,alu0,alu1,fp,lsu,redirects;
    integer data_cycles,resource_cycles,branch_cycles;
    reg recovering;
    genvar k;
    generate
        if (POLICY==3) begin : scalar_view
            integer n;
            always @(posedge clk) if(reset) begin
                for(n=0;n<256;n=n+1) begin
                    dut.scalar.core.rom.mem[n] <= tb.code[n];
                    dut.scalar.core.ram.mem[n] <= tb.seed[n];
                end
            end
            assign u0=dut.scalar.core.d_op;
            assign u1=0;
            for(k=0;k<32;k=k+1) begin : rf_view
                assign regs[k]=dut.scalar.core.rf.regs[k];
            end
            for(k=0;k<256;k=k+1) begin : ram_view
                assign ram[k]=dut.scalar.core.ram.mem[k];
            end
        end
        else if (POLICY==2) begin : ooo_view
            integer n;
            always @(posedge clk) if(reset) begin
                for(n=0;n<256;n=n+1) begin
                    dut.ooo.core.fetch.mem[n] <= tb.code[n];
                    dut.ooo.core.ram.mem[n] <= tb.seed[n];
                end
            end
            assign u0=dut.ooo.core.op[dut.ooo.core.s0];
            assign u1=dut.ooo.core.op[dut.ooo.core.s1];
            for(k=0;k<32;k=k+1) begin : rf_view
                assign regs[k]=dut.ooo.core.prf.data[dut.ooo.core.maps.committed[k]];
            end
            for(k=0;k<256;k=k+1) begin : ram_view
                assign ram[k]=dut.ooo.core.ram.mem[k];
            end
        end
        else begin : ordered_view
            integer n;
            always @(posedge clk) if(reset) begin
                for(n=0;n<256;n=n+1) begin
                    dut.ordered.core.fetch.mem[n] <= tb.code[n];
                    dut.ordered.core.ram.mem[n] <= tb.seed[n];
                end
            end
            assign u0=dut.ordered.core.op[0];
            assign u1=dut.ordered.core.op[1];
            for(k=0;k<32;k=k+1) begin : rf_view
                assign regs[k]=dut.ordered.core.regs[k];
            end
            for(k=0;k<256;k=k+1) begin : ram_view
                assign ram[k]=dut.ordered.core.ram.mem[k];
            end
        end
    endgenerate
    task launch;
        input [7:0] op;
        input lane;
        begin
            if(op>=1 && op<=8) begin
                if(lane) alu1=alu1+1;
                else alu0=alu0+1;
            end else if(op==9 || op==10) fp=fp+1;
            else if(op==11 || op==12) lsu=lsu+1;
        end
    endtask
    always @(posedge clk) begin
        if(reset) begin
            cycles=0; commits=0; alu0=0; alu1=0; fp=0; lsu=0;
            redirects=0; recovering=0;
            data_cycles=0; resource_cycles=0; branch_cycles=0;
        end else if(!halted) begin
            cycles=cycles+1;
            commits=commits+c0+c1;
            if(i0) launch(u0,0);
            if(i1) launch(u1,1);
            if(flush) begin
                redirects=redirects+1;
                recovering=1;
            end
            if(i0) recovering=0;
            if(recovering) branch_cycles=branch_cycles+1;
            else if(ds) data_cycles=data_cycles+1;
            else if(rs) resource_cycles=resource_cycles+1;
        end
    end
    task report;
        input [47:0] name;
        input integer baseline;
        integer j;
        begin
            if(commits!==tb.expected_count) begin
                $display("FAIL %0s commit count",name);
                tb.errors=tb.errors+1;
            end
            for(j=0;j<32;j=j+1) if(regs[j]!==tb.expected[j]) begin
                $display("FAIL %0s register %0d",name,j);
                tb.errors=tb.errors+1;
            end
            for(j=0;j<256;j=j+1) if(ram[j]!==tb.expected[j+32]) begin
                $display("FAIL %0s memory %0d",name,j);
                tb.errors=tb.errors+1;
            end
            $display("%0s %0s cycles=%0d commits=%0d CPI=%.3f IPC=%.3f speedup=%.3f data=%0d resource=%0d branch=%0d redirects=%0d ALU0=%.2f%% ALU1=%.2f%% FP=%.2f%% LSU=%.2f%%",
                tb.test_name,name,cycles,commits,1.0*cycles/commits,1.0*commits/cycles,
                1.0*baseline/cycles,data_cycles,resource_cycles,branch_cycles,redirects,
                100.0*alu0/cycles,100.0*alu1/cycles,100.0*fp/cycles,100.0*lsu/cycles);
        end
    endtask
endmodule
