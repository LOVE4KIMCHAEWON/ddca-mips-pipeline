module execute (
    input  logic [31:0] RD1E, RD2E, SignImmE,
    input  logic [4:0]  RtE, RdE,
    input  logic [31:0] ALUOutM, ResultW,
    input  logic [1:0]  ForwardAE, ForwardBE,
    input  logic        RegDstE, ALUSrcE,
    input  logic [2:0]  ALUControlE,
    output logic [31:0] ALUOutE, WriteDataE,
    output logic [4:0]  WriteRegE
);
    logic [31:0] SrcAE, SrcBE;

    mux3 forward_a (
        .d0(RD1E), .d1(ResultW), .d2(ALUOutM), .sel(ForwardAE), .y(SrcAE)
    );
    mux3 forward_b (
        .d0(RD2E), .d1(ResultW), .d2(ALUOutM), .sel(ForwardBE), .y(WriteDataE)
    );
    // Store data leaves the forwarding mux before the ALU's immediate mux.
    mux2 alu_src_b (
        .d0(WriteDataE), .d1(SignImmE), .sel(ALUSrcE), .y(SrcBE)
    );
    alu main_alu (.SrcA(SrcAE), .SrcB(SrcBE), .ALUControl(ALUControlE), .ALUOut(ALUOutE));
    mux2 #(.WIDTH(5)) dest_reg (
        .d0(RtE), .d1(RdE), .sel(RegDstE), .y(WriteRegE)
    );
endmodule
