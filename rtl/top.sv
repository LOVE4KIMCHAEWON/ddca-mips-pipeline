module top (
    input  logic        clk, reset,
    output logic [31:0] PCF, ALUOutM, WriteDataM,
    output logic        MemWriteM
);
    logic [31:0] InstrF, ReadDataM;

    mips core (
        .clk(clk), .reset(reset), .InstrF(InstrF), .ReadDataM(ReadDataM),
        .PCF(PCF), .ALUOutM(ALUOutM), .WriteDataM(WriteDataM), .MemWriteM(MemWriteM)
    );
    imem im (.A(PCF), .RD(InstrF));
    dmem dm (
        .clk(clk), .reset(reset), .WE(MemWriteM), .A(ALUOutM),
        .WD(WriteDataM), .RD(ReadDataM)
    );
endmodule
