module datapath (
    input  logic        clk, reset,
    input  logic [31:0] InstrF, ReadDataM,
    output logic [31:0] PCF, ALUOutM, WriteDataM,
    output logic        MemWriteM,
    output logic [5:0]  Op, Funct,
    input  logic        RegWriteD, MemtoRegD, MemWriteD,
    input  logic [2:0]  ALUControlD,
    input  logic        ALUSrcD, RegDstD, BranchD
);
    logic [31:0] PCPlus4F;
    logic [31:0] InstrD, PCPlus4D, PCBranchD, RD1D, RD2D, SignImmD;
    logic [4:0]  RsD, RtD, RdD;
    logic        PCSrcD, ForwardAD, ForwardBD, StallF, StallD, FlushE;

    logic [31:0] RD1E, RD2E, SignImmE, ALUOutE, WriteDataE;
    logic [4:0]  RsE, RtE, RdE, WriteRegE;
    logic        RegWriteE, MemtoRegE, MemWriteE, ALUSrcE, RegDstE;
    logic [2:0]  ALUControlE;
    logic [1:0]  ForwardAE, ForwardBE;

    logic [4:0]  WriteRegM, WriteRegW;
    logic        RegWriteM, MemtoRegM, RegWriteW, MemtoRegW;
    logic [31:0] ReadDataW, ALUOutW, ResultW;

    fetch fetch_stage (
        .clk(clk), .reset(reset), .StallF(StallF), .PCSrcD(PCSrcD),
        .PCBranchD(PCBranchD), .PCF(PCF), .PCPlus4F(PCPlus4F)
    );
    if_id fd (
        .clk(clk), .reset(reset), .StallD(StallD), .FlushD(PCSrcD),
        .InstrF(InstrF), .PCPlus4F(PCPlus4F), .InstrD(InstrD), .PCPlus4D(PCPlus4D)
    );

    decode decode_stage (
        .clk(clk), .reset(reset), .InstrD(InstrD), .PCPlus4D(PCPlus4D),
        .RegWriteW(RegWriteW), .WriteRegW(WriteRegW), .ResultW(ResultW),
        .ALUOutM(ALUOutM), .BranchD(BranchD), .ForwardAD(ForwardAD), .ForwardBD(ForwardBD),
        .Op(Op), .Funct(Funct), .RsD(RsD), .RtD(RtD), .RdD(RdD),
        .RD1D(RD1D), .RD2D(RD2D), .SignImmD(SignImmD), .PCBranchD(PCBranchD), .PCSrcD(PCSrcD)
    );
    id_ex de (
        .clk(clk), .reset(reset), .FlushE(FlushE),
        .RD1D(RD1D), .RD2D(RD2D), .SignImmD(SignImmD), .RsD(RsD), .RtD(RtD), .RdD(RdD),
        .RegWriteD(RegWriteD), .MemtoRegD(MemtoRegD), .MemWriteD(MemWriteD),
        .ALUControlD(ALUControlD), .ALUSrcD(ALUSrcD), .RegDstD(RegDstD),
        .RD1E(RD1E), .RD2E(RD2E), .SignImmE(SignImmE), .RsE(RsE), .RtE(RtE), .RdE(RdE),
        .RegWriteE(RegWriteE), .MemtoRegE(MemtoRegE), .MemWriteE(MemWriteE),
        .ALUControlE(ALUControlE), .ALUSrcE(ALUSrcE), .RegDstE(RegDstE)
    );

    execute execute_stage (
        .RD1E(RD1E), .RD2E(RD2E), .SignImmE(SignImmE), .RtE(RtE), .RdE(RdE),
        .ALUOutM(ALUOutM), .ResultW(ResultW), .ForwardAE(ForwardAE), .ForwardBE(ForwardBE),
        .RegDstE(RegDstE), .ALUSrcE(ALUSrcE), .ALUControlE(ALUControlE),
        .ALUOutE(ALUOutE), .WriteDataE(WriteDataE), .WriteRegE(WriteRegE)
    );
    ex_mem em (
        .clk(clk), .reset(reset),
        .ALUOutE(ALUOutE), .WriteDataE(WriteDataE), .WriteRegE(WriteRegE),
        .RegWriteE(RegWriteE), .MemtoRegE(MemtoRegE), .MemWriteE(MemWriteE),
        .ALUOutM(ALUOutM), .WriteDataM(WriteDataM), .WriteRegM(WriteRegM),
        .RegWriteM(RegWriteM), .MemtoRegM(MemtoRegM), .MemWriteM(MemWriteM)
    );

    // The M-stage data memory sits at the pins of the core.
    mem_wb mw (
        .clk(clk), .reset(reset),
        .ReadDataM(ReadDataM), .ALUOutM(ALUOutM), .WriteRegM(WriteRegM),
        .RegWriteM(RegWriteM), .MemtoRegM(MemtoRegM),
        .ReadDataW(ReadDataW), .ALUOutW(ALUOutW), .WriteRegW(WriteRegW),
        .RegWriteW(RegWriteW), .MemtoRegW(MemtoRegW)
    );
    mux2 writeback (
        .d0(ALUOutW), .d1(ReadDataW), .sel(MemtoRegW), .y(ResultW)
    );

    hazard hazards (
        .RsD(RsD), .RtD(RtD), .RsE(RsE), .RtE(RtE),
        .WriteRegE(WriteRegE), .WriteRegM(WriteRegM), .WriteRegW(WriteRegW),
        .BranchD(BranchD), .RegWriteE(RegWriteE), .MemtoRegE(MemtoRegE),
        .RegWriteM(RegWriteM), .MemtoRegM(MemtoRegM), .RegWriteW(RegWriteW),
        .ForwardAD(ForwardAD), .ForwardBD(ForwardBD), .ForwardAE(ForwardAE), .ForwardBE(ForwardBE),
        .StallF(StallF), .StallD(StallD), .FlushE(FlushE)
    );
endmodule
