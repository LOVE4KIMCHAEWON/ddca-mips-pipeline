module fetch (
    input  logic        clk, reset, StallF, PCSrcD,
    input  logic [31:0] PCBranchD,
    output logic [31:0] PCF, PCPlus4F
);
    logic [31:0] PCNextF;

    adder pc_plus_four (
        .a(PCF), .b(32'd4), .y(PCPlus4F)
    );
    mux2 next_pc (
        .d0(PCPlus4F), .d1(PCBranchD), .sel(PCSrcD), .y(PCNextF)
    );
    flopenrc pc_reg (
        .clk(clk), .reset(reset), .en(!StallF), .clear(1'b0),
        .d(PCNextF), .q(PCF)
    );
endmodule
