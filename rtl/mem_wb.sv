// MEM/WB pipeline register bank.
module mem_wb (
    input  logic        clk, reset,
    input  logic [31:0] ReadDataM, ALUOutM,
    input  logic [4:0]  WriteRegM,
    input  logic        RegWriteM, MemtoRegM,
    output logic [31:0] ReadDataW, ALUOutW,
    output logic [4:0]  WriteRegW,
    output logic        RegWriteW, MemtoRegW
);
    flopenrc readdataw_reg (
        .clk(clk), .reset(reset), .en(1'b1), .clear(1'b0), .d(ReadDataM), .q(ReadDataW)
    );
    flopenrc aluoutw_reg (
        .clk(clk), .reset(reset), .en(1'b1), .clear(1'b0), .d(ALUOutM), .q(ALUOutW)
    );
    flopenrc #(.WIDTH(5)) writeregw_reg (
        .clk(clk), .reset(reset), .en(1'b1), .clear(1'b0), .d(WriteRegM), .q(WriteRegW)
    );
    flopenrc #(.WIDTH(1)) regwritew_reg (
        .clk(clk), .reset(reset), .en(1'b1), .clear(1'b0), .d(RegWriteM), .q(RegWriteW)
    );
    flopenrc #(.WIDTH(1)) memtoregw_reg (
        .clk(clk), .reset(reset), .en(1'b1), .clear(1'b0), .d(MemtoRegM), .q(MemtoRegW)
    );
endmodule
