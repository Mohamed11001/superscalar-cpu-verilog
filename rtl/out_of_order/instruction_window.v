`timescale 1ns/1ps
// The eight window positions share the ROB's circular indexing.
module instruction_window(
    input [2:0] head,
    input [7:0] live, waiting, ready, fp, memory, store,
    output reg found0,found1,
    output reg [2:0] slot0,slot1,
    output reg blocked_data, blocked_unit
);
    integer age;
    reg [2:0] s;
    reg older_store;
    always @* begin
        found0 = 0;
        found1 = 0;
        slot0 = 0;
        slot1 = 0;
        older_store = 0;
        blocked_data = 0;
        blocked_unit = 0;
        for (age=0;age<8;age=age+1) begin
            s = head + age[2:0];
            if (live[s] && waiting[s] && !found1) begin
                if (!ready[s] || (memory[s] && older_store))
                    blocked_data = 1;
                else if (!found0) begin
                    slot0 = s;
                    found0 = 1;
                end else if ((fp[slot0] && fp[s]) || (memory[slot0] && memory[s]))
                    blocked_unit = 1;
                else begin
                    slot1 = s;
                    found1 = 1;
                end
            end
            // Older stores must reach RAM before a younger memory access.
            if (live[s] && store[s]) older_store = 1;
        end
    end
endmodule
