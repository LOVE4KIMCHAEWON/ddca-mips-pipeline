// EX/MEM pipeline register bank.
module ex_mem (
    input  logic        clk, reset,
    input  logic [31:0] ALUOutE, WriteDataE,
    input  logic [4:0]  WriteRegE,
    input  logic        RegWriteE, MemtoRegE, MemWriteE,
    output logic [31:0] ALUOutM, WriteDataM,
    output logic [4:0]  WriteRegM,
    output logic        RegWriteM, MemtoRegM, MemWriteM
);
    flopenrc aluoutm_reg (
        .clk(clk), .reset(reset), .en(1'b1), .clear(1'b0), .d(ALUOutE), .q(ALUOutM)
    );
    flopenrc writedatam_reg (
        .clk(clk), .reset(reset), .en(1'b1), .clear(1'b0), .d(WriteDataE), .q(WriteDataM)
    );
    flopenrc #(.WIDTH(5)) writeregm_reg (
        .clk(clk), .reset(reset), .en(1'b1), .clear(1'b0), .d(WriteRegE), .q(WriteRegM)
    );
    flopenrc #(.WIDTH(1)) regwritem_reg (
        .clk(clk), .reset(reset), .en(1'b1), .clear(1'b0), .d(RegWriteE), .q(RegWriteM)
    );
    flopenrc #(.WIDTH(1)) memtoregm_reg (
        .clk(clk), .reset(reset), .en(1'b1), .clear(1'b0), .d(MemtoRegE), .q(MemtoRegM)
    );
    flopenrc #(.WIDTH(1)) memwritem_reg (
        .clk(clk), .reset(reset), .en(1'b1), .clear(1'b0), .d(MemWriteE), .q(MemWriteM)
    );
endmodule
