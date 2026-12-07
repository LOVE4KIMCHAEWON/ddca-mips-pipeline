module decode (
    input  logic        clk, reset,
    input  logic [31:0] InstrD, PCPlus4D,
    input  logic        RegWriteW,
    input  logic [4:0]  WriteRegW,
    input  logic [31:0] ResultW, ALUOutM,
    input  logic        BranchD, ForwardAD, ForwardBD,
    output logic [5:0]  Op, Funct,
    output logic [4:0]  RsD, RtD, RdD,
    output logic [31:0] RD1D, RD2D, SignImmD, PCBranchD,
    output logic        PCSrcD
);
    logic [31:0] BranchOffsetD, CmpAD, CmpBD;
    logic        EqualD;

    assign Op    = InstrD[31:26];
    assign RsD   = InstrD[25:21];
    assign RtD   = InstrD[20:16];
    assign RdD   = InstrD[15:11];
    assign Funct = InstrD[5:0];

    regfile regs (
        .clk(clk), .reset(reset), .WE3(RegWriteW),
        .A1(RsD), .A2(RtD), .A3(WriteRegW), .WD3(ResultW),
        .RD1(RD1D), .RD2(RD2D)
    );
    signext extend_imm (.a(InstrD[15:0]), .y(SignImmD));
    sl2 word_offset (.a(SignImmD), .y(BranchOffsetD));
    adder branch_target (
        .a(PCPlus4D), .b(BranchOffsetD), .y(PCBranchD)
    );

    // These two muxes feed only the D comparator. ID/EX takes the raw RF ports.
    mux2 branch_a (.d0(RD1D), .d1(ALUOutM), .sel(ForwardAD), .y(CmpAD));
    mux2 branch_b (.d0(RD2D), .d1(ALUOutM), .sel(ForwardBD), .y(CmpBD));
    eqcmp branch_equal (.a(CmpAD), .b(CmpBD), .equal(EqualD));
    assign PCSrcD = BranchD && EqualD;
endmodule
