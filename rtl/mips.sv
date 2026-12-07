module mips (
    input  logic        clk, reset,
    input  logic [31:0] InstrF, ReadDataM,
    output logic [31:0] PCF, ALUOutM, WriteDataM,
    output logic        MemWriteM
);
    logic [5:0] Op, Funct;
    logic       RegWriteD, MemtoRegD, MemWriteD, ALUSrcD, RegDstD, BranchD;
    logic [2:0] ALUControlD;

    controller control (
        .Op(Op), .Funct(Funct), .RegWriteD(RegWriteD), .MemtoRegD(MemtoRegD),
        .MemWriteD(MemWriteD), .ALUSrcD(ALUSrcD), .RegDstD(RegDstD),
        .BranchD(BranchD), .ALUControlD(ALUControlD)
    );
    datapath dp (
        .clk(clk), .reset(reset), .InstrF(InstrF), .ReadDataM(ReadDataM),
        .PCF(PCF), .ALUOutM(ALUOutM), .WriteDataM(WriteDataM), .MemWriteM(MemWriteM),
        .Op(Op), .Funct(Funct), .RegWriteD(RegWriteD), .MemtoRegD(MemtoRegD),
        .MemWriteD(MemWriteD), .ALUSrcD(ALUSrcD), .RegDstD(RegDstD),
        .BranchD(BranchD), .ALUControlD(ALUControlD)
    );
endmodule
