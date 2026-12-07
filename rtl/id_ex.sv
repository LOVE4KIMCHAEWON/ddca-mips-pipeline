// ID/EX pipeline register bank.
module id_ex (
    input  logic        clk, reset, FlushE,
    input  logic [31:0] RD1D, RD2D, SignImmD,
    input  logic [4:0]  RsD, RtD, RdD,
    input  logic        RegWriteD, MemtoRegD, MemWriteD, ALUSrcD, RegDstD,
    input  logic [2:0]  ALUControlD,
    output logic [31:0] RD1E, RD2E, SignImmE,
    output logic [4:0]  RsE, RtE, RdE,
    output logic        RegWriteE, MemtoRegE, MemWriteE, ALUSrcE, RegDstE,
    output logic [2:0]  ALUControlE
);
    flopenrc rd1e_reg (
        .clk(clk), .reset(reset), .en(1'b1), .clear(FlushE), .d(RD1D), .q(RD1E)
    );
    flopenrc rd2e_reg (
        .clk(clk), .reset(reset), .en(1'b1), .clear(FlushE), .d(RD2D), .q(RD2E)
    );
    flopenrc signimme_reg (
        .clk(clk), .reset(reset), .en(1'b1), .clear(FlushE), .d(SignImmD), .q(SignImmE)
    );
    flopenrc #(.WIDTH(5)) rse_reg (
        .clk(clk), .reset(reset), .en(1'b1), .clear(FlushE), .d(RsD), .q(RsE)
    );
    flopenrc #(.WIDTH(5)) rte_reg (
        .clk(clk), .reset(reset), .en(1'b1), .clear(FlushE), .d(RtD), .q(RtE)
    );
    flopenrc #(.WIDTH(5)) rde_reg (
        .clk(clk), .reset(reset), .en(1'b1), .clear(FlushE), .d(RdD), .q(RdE)
    );
    flopenrc #(.WIDTH(1)) regwritee_reg (
        .clk(clk), .reset(reset), .en(1'b1), .clear(FlushE), .d(RegWriteD), .q(RegWriteE)
    );
    flopenrc #(.WIDTH(1)) memtorege_reg (
        .clk(clk), .reset(reset), .en(1'b1), .clear(FlushE), .d(MemtoRegD), .q(MemtoRegE)
    );
    flopenrc #(.WIDTH(1)) memwritee_reg (
        .clk(clk), .reset(reset), .en(1'b1), .clear(FlushE), .d(MemWriteD), .q(MemWriteE)
    );
    flopenrc #(.WIDTH(3)) alucontrole_reg (
        .clk(clk), .reset(reset), .en(1'b1), .clear(FlushE), .d(ALUControlD), .q(ALUControlE)
    );
    flopenrc #(.WIDTH(1)) alusrce_reg (
        .clk(clk), .reset(reset), .en(1'b1), .clear(FlushE), .d(ALUSrcD), .q(ALUSrcE)
    );
    flopenrc #(.WIDTH(1)) regdste_reg (
        .clk(clk), .reset(reset), .en(1'b1), .clear(FlushE), .d(RegDstD), .q(RegDstE)
    );
endmodule
