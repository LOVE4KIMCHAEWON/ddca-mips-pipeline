module controller (
    input  logic [5:0] Op, Funct,
    output logic       RegWriteD, MemtoRegD, MemWriteD, ALUSrcD, RegDstD, BranchD,
    output logic [2:0] ALUControlD
);
    logic [1:0] ALUOp;
    logic       RegWrite, ALUValid;

    maindec main_decoder (
        .Op(Op), .RegWrite(RegWrite), .MemtoReg(MemtoRegD), .MemWrite(MemWriteD),
        .ALUSrc(ALUSrcD), .RegDst(RegDstD), .Branch(BranchD), .ALUOp(ALUOp)
    );
    aludec alu_decoder (
        .ALUOp(ALUOp), .Funct(Funct), .ALUControl(ALUControlD), .ALUValid(ALUValid)
    );

    // An unsupported R function, including a cleared instruction word, cannot write.
    assign RegWriteD = RegWrite && ALUValid;
endmodule
