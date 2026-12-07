// IF/ID pipeline register bank.
module if_id (
    input  logic        clk, reset, StallD, FlushD,
    input  logic [31:0] InstrF, PCPlus4F,
    output logic [31:0] InstrD, PCPlus4D
);
    flopenrc instrd_reg (
        .clk(clk), .reset(reset), .en(!StallD), .clear(FlushD), .d(InstrF), .q(InstrD)
    );
    flopenrc pcplus4d_reg (
        .clk(clk), .reset(reset), .en(!StallD), .clear(FlushD), .d(PCPlus4F), .q(PCPlus4D)
    );
endmodule
