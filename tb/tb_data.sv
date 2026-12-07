`timescale 1ns/1ps
module tb_data;
    logic clk, reset;
    logic [31:0] PCF, ALUOutM, WriteDataM;
    logic        MemWriteM;
    logic [31:0] expected_reg [1:18];
    logic        expect_stall, held;
    logic [31:0] held_pc, held_instr, held_pc_plus4;
    integer i, cycle, stalls, stores;

    top dut (
        .clk(clk), .reset(reset), .PCF(PCF), .ALUOutM(ALUOutM),
        .WriteDataM(WriteDataM), .MemWriteM(MemWriteM)
    );

    wire [1:0] ForwardAE = dut.core.dp.ForwardAE;
    wire [1:0] ForwardBE = dut.core.dp.ForwardBE;
    wire StallD = dut.core.dp.StallD;

    initial clk = 1'b0;
    always #5 clk = !clk;

    initial begin
        reset = 1'b1;
        held = 1'b0;
        stalls = 0;
        stores = 0;
        for (i = 0; i < 256; i = i + 1)
            dut.im.RAM[i] = 32'd0;
        $readmemh("tb/data.hex", dut.im.RAM, 0, 24);
        dut.dm.RAM[7] = 32'h80000000;
        dut.dm.RAM[8] = 32'h7fffffff;
        $dumpfile("sim/data.vcd");
        $dumpvars(0, tb_data);

        @(negedge clk);
        #1;
        reset = 1'b0;
        // Cycle 1 has the first instruction in D. Sample after W has written the RF.
        for (cycle = 1; cycle <= 34; cycle = cycle + 1) begin
            @(negedge clk);
            #1;
            expect_stall = (cycle == 13 || cycle == 17 || cycle == 20 || cycle == 26);
            if (StallD !== expect_stall || dut.core.dp.StallF !== expect_stall ||
                dut.core.dp.FlushE !== expect_stall || dut.core.dp.PCSrcD !== 1'b0)
                $fatal(1, "Data cycle %0d has incorrect stall, bubble or PC control", cycle);
            if (held) begin
                if (PCF !== held_pc || dut.core.dp.InstrD !== held_instr ||
                    dut.core.dp.PCPlus4D !== held_pc_plus4 || dut.core.dp.RegWriteE !== 1'b0 ||
                    dut.core.dp.MemWriteE !== 1'b0 || dut.core.dp.MemtoRegE !== 1'b0)
                    $fatal(1, "Data cycle %0d lost the held instruction or the E bubble", cycle);
            end
            if (StallD)
                stalls = stalls + 1;
            if (MemWriteM)
                stores = stores + 1;
            if (dut.core.dp.MemtoRegM && (ForwardAE == 2'b10 || ForwardBE == 2'b10))
                $fatal(1, "Data cycle %0d consumed a load address in E", cycle);

            case (cycle)
                4: begin // The add reads $1 twice. Both M and W are writing it.
                    if (dut.core.dp.WriteRegM !== 5'd1 || dut.core.dp.WriteRegW !== 5'd1 ||
                        ALUOutM !== 32'd7 || dut.core.dp.ResultW !== 32'd3 ||
                        ForwardAE !== 2'b10 || ForwardBE !== 2'b10 || dut.core.dp.ALUOutE !== 32'd14)
                        $fatal(1, "M must beat W on both E operands");
                end
                5: if (ForwardAE !== 2'b10 || ForwardBE !== 2'b01)
                       $fatal(1, "sub needs A from M and B from W");
                6: begin
                    if (ForwardAE !== 2'b01 || ForwardBE !== 2'b10)
                        $fatal(1, "and needs A from W and B from M");
                    if (dut.core.dp.WriteRegW !== 5'd2 || dut.core.dp.RsD !== 5'd2 ||
                        dut.core.dp.RD1D !== 32'd14)
                        $fatal(1, "D did not read the register written by W in this cycle");
                end
                12: if (ForwardAE !== 2'b10 || dut.core.dp.ALUOutE !== 32'd16 ||
                        dut.core.dp.WriteDataE !== 32'd15)
                        $fatal(1, "Store address must use the forwarded base and negative offset");
                15: if (ForwardAE !== 2'b01 || dut.core.dp.ResultW !== 32'd15)
                        $fatal(1, "Load-use on rs needs W load data");
                16: if (ForwardBE !== 2'b10 || dut.core.dp.WriteDataE !== 32'd16)
                        $fatal(1, "Store data must come from M");
                19: if (ForwardBE !== 2'b01 || dut.core.dp.WriteDataE !== 32'd16)
                        $fatal(1, "Store data after a load must come from W");
                20: if (dut.core.dp.RsD !== 5'd0 || dut.core.dp.RtD !== 5'd13 ||
                        dut.core.dp.hazards.lwstall !== 1'b1)
                        $fatal(1, "Slide 86 compares the rt destination of addi too");
                24: if (dut.core.dp.RegWriteM !== 1'b1 || dut.core.dp.WriteRegM !== 5'd0 ||
                        ForwardAE !== 2'b00 || ForwardBE !== 2'b00 || dut.core.dp.ALUOutE !== 32'd0)
                        $fatal(1, "A pending write to register zero must not forward");
                28: if (ForwardBE !== 2'b01 || dut.core.dp.ResultW !== 32'h7fffffff)
                        $fatal(1, "Load-use on rt needs W load data");
                default: begin end
            endcase
            held = StallD;
            held_pc = PCF;
            held_instr = dut.core.dp.InstrD;
            held_pc_plus4 = dut.core.dp.PCPlus4D;
        end

        expected_reg[1]  = 7;
        expected_reg[2]  = 14;
        expected_reg[3]  = 7;
        expected_reg[4]  = 6;
        expected_reg[5]  = 15;
        expected_reg[6]  = -3;
        expected_reg[7]  = 1;
        expected_reg[8]  = 0;
        expected_reg[9]  = 20;
        expected_reg[10] = 15;
        expected_reg[11] = 16;
        expected_reg[12] = 16;
        expected_reg[13] = 21;
        expected_reg[14] = 0;
        expected_reg[15] = 32'h80000000;
        expected_reg[16] = 32'h7fffffff;
        expected_reg[17] = 1;
        expected_reg[18] = 0;
        for (i = 1; i <= 18; i = i + 1) begin
            if (dut.core.dp.decode_stage.regs.rf[i] !== expected_reg[i])
                $fatal(1, "Register %0d expected %h, got %h", i, expected_reg[i],
                       dut.core.dp.decode_stage.regs.rf[i]);
        end
        if (stalls != 4 || stores != 4 || dut.dm.RAM[4] !== 32'd15 ||
            dut.dm.RAM[5] !== 32'd16 || dut.dm.RAM[6] !== 32'd16 || dut.dm.RAM[9] !== 32'd1)
            $fatal(1, "Incorrect store signature or event count");
        $display("PASS data | 18 registers checked, %0d stalls, %0d stores", stalls, stores);
        $display("RAM words 4, 5, 6, 9 = %0d %0d %0d %0d",
                 dut.dm.RAM[4], dut.dm.RAM[5], dut.dm.RAM[6], dut.dm.RAM[9]);
        $finish;
    end
endmodule
