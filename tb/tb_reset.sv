`timescale 1ns/1ps
module tb_reset;
    logic clk, reset;
    logic [31:0] PCF, ALUOutM, WriteDataM;
    logic        MemWriteM;
    integer i;

    top dut (
        .clk(clk), .reset(reset), .PCF(PCF), .ALUOutM(ALUOutM),
        .WriteDataM(WriteDataM), .MemWriteM(MemWriteM)
    );

    initial clk = 1'b0;
    always #5 clk = !clk;

    initial begin
        reset = 1'b1;
        for (i = 0; i < 256; i = i + 1)
            dut.im.RAM[i] = 32'd0;
        $readmemh("tb/reset.hex", dut.im.RAM, 0, 7);
        dut.dm.RAM[0] = 32'd13;
        dut.dm.RAM[1] = 32'hcafef00d;
        dut.dm.RAM[2] = 32'h12345678;
        $dumpfile("sim/reset.vcd");
        $dumpvars(0, tb_reset);

        @(posedge clk);
        #1;
        if (PCF !== 32'd0 || dut.core.dp.InstrD !== 32'd0 ||
            dut.core.dp.RegWriteE !== 1'b0 || MemWriteM !== 1'b0 || dut.core.dp.RegWriteW !== 1'b0)
            $fatal(1, "Cold reset did not clear the PC and pipeline");
        @(negedge clk);
        #1;
        reset = 1'b0;

        // W has a pending RF write, M a store, E a load and D a waiting branch.
        repeat (6) @(posedge clk);
        #1;
        if (dut.core.dp.decode_stage.regs.rf[3] !== 32'd91 ||
            dut.core.dp.RegWriteW !== 1'b1 || dut.core.dp.WriteRegW !== 5'd3 ||
            dut.core.dp.ResultW !== 32'd44 || MemWriteM !== 1'b1 ||
            ALUOutM !== 32'd4 || WriteDataM !== 32'd12 || dut.core.dp.MemtoRegE !== 1'b1 ||
            dut.core.BranchD !== 1'b1 || dut.core.dp.StallD !== 1'b1)
            $fatal(1, "Warm reset test did not reach its intended pipeline state");
        reset = 1'b1;
        @(negedge clk);
        #1;
        if (dut.core.dp.decode_stage.regs.rf[3] !== 32'd91)
            $fatal(1, "W wrote during reset");
        @(posedge clk);
        #1;
        if (PCF !== 32'd0 || dut.core.dp.InstrD !== 32'd0 || dut.core.dp.PCPlus4D !== 32'd0 ||
            dut.core.dp.RegWriteE !== 1'b0 || dut.core.dp.MemWriteE !== 1'b0 ||
            dut.core.dp.MemtoRegE !== 1'b0 || dut.core.dp.RegWriteM !== 1'b0 ||
            dut.core.dp.MemtoRegM !== 1'b0 || MemWriteM !== 1'b0 ||
            dut.core.dp.RegWriteW !== 1'b0 || dut.core.dp.MemtoRegW !== 1'b0 ||
            dut.core.dp.StallF !== 1'b0 || dut.core.dp.StallD !== 1'b0)
            $fatal(1, "Reset must override the stall and empty every pipeline stage");
        if (dut.dm.RAM[1] !== 32'hcafef00d || dut.dm.RAM[0] !== 32'd13 ||
            dut.core.dp.decode_stage.regs.rf[3] !== 32'd91)
            $fatal(1, "Reset disturbed committed state or allowed the pending store");

        @(negedge clk);
        #1;
        reset = 1'b0;
        repeat (17) @(negedge clk);
        #1;
        if (dut.core.dp.decode_stage.regs.rf[3] !== 32'd44 ||
            dut.core.dp.decode_stage.regs.rf[4] !== 32'd13 ||
            dut.core.dp.decode_stage.regs.rf[5] !== 32'd55 ||
            dut.dm.RAM[1] !== 32'd12 || dut.dm.RAM[2] !== 32'd55)
            $fatal(1, "The restarted program did not complete");
        $display("PASS reset | cold start, stalled warm reset, suppressed W/M writes, restart");
        $display("Restart RAM words 1, 2 = %0d %0d", dut.dm.RAM[1], dut.dm.RAM[2]);
        $finish;
    end
endmodule
