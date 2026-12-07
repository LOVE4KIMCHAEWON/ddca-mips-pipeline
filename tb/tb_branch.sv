`timescale 1ns/1ps
module tb_branch;
    logic clk, reset;
    logic [31:0] PCF, ALUOutM, WriteDataM;
    logic        MemWriteM, expect_stall, expect_redirect;
    logic        last_stall, last_redirect;
    logic [31:0] last_pc, last_instr, last_pc_plus4, last_target;
    integer i, cycle, stalls, taken, fallthroughs, stores;

    top dut (
        .clk(clk), .reset(reset), .PCF(PCF), .ALUOutM(ALUOutM),
        .WriteDataM(WriteDataM), .MemWriteM(MemWriteM)
    );

    wire StallD = dut.core.dp.StallD;
    wire PCSrcD = dut.core.dp.PCSrcD;
    wire ForwardAD = dut.core.dp.ForwardAD;
    wire ForwardBD = dut.core.dp.ForwardBD;
    wire [31:0] InstrD = dut.core.dp.InstrD;
    wire [31:0] PCPlus4D = dut.core.dp.PCPlus4D;
    wire [31:0] PCBranchD = dut.core.dp.PCBranchD;

    initial clk = 1'b0;
    always #5 clk = !clk;

    initial begin
        reset = 1'b1;
        stalls = 0;
        taken = 0;
        fallthroughs = 0;
        stores = 0;
        last_pc = 0;
        last_instr = 0;
        last_pc_plus4 = 0;
        last_target = 0;
        last_stall = 0;
        last_redirect = 0;
        for (i = 0; i < 256; i = i + 1)
            dut.im.RAM[i] = 32'd0;
        $readmemh("tb/branch.hex", dut.im.RAM, 0, 29);
        dut.dm.RAM[1] = 32'd9;
        dut.dm.RAM[4] = 32'h13579bdf;
        dut.dm.RAM[5] = 32'h22222222;
        dut.dm.RAM[6] = 32'h2468ace0;
        $dumpfile("sim/branch.vcd");
        $dumpvars(0, tb_branch);

        @(negedge clk);
        #1;
        reset = 1'b0;
        for (cycle = 1; cycle <= 45; cycle = cycle + 1) begin
            @(negedge clk);
            #1;
            case (cycle)
                7, 11, 16, 17, 21, 22, 27, 32: expect_stall = 1'b1;
                default: expect_stall = 1'b0;
            endcase
            case (cycle)
                12, 23, 29, 33, 39: expect_redirect = 1'b1;
                default: expect_redirect = 1'b0;
            endcase
            if (StallD !== expect_stall || dut.core.dp.StallF !== expect_stall ||
                dut.core.dp.FlushE !== expect_stall || (PCSrcD && !StallD) !== expect_redirect)
                $fatal(1, "Branch cycle %0d has incorrect stall, bubble or redirect", cycle);

            // Check what the previous cycle's decision actually latched.
            if (last_stall) begin
                if (PCF !== last_pc || InstrD !== last_instr || PCPlus4D !== last_pc_plus4 ||
                    dut.core.dp.RegWriteE !== 1'b0 || dut.core.dp.MemWriteE !== 1'b0 ||
                    dut.core.dp.MemtoRegE !== 1'b0)
                    $fatal(1, "Branch cycle %0d must hold F/D and inject an E bubble", cycle);
            end else if (last_redirect) begin
                if (PCF !== last_target || InstrD !== 32'd0 || PCPlus4D !== 32'd0)
                    $fatal(1, "Branch cycle %0d must fetch the target and clear IF/ID", cycle);
            end else begin
                if (PCF !== last_pc + 32'd4 || InstrD !== dut.im.RAM[last_pc[9:2]] ||
                    PCPlus4D !== last_pc + 32'd4)
                    $fatal(1, "Branch cycle %0d must advance the sequential instruction", cycle);
            end

            case (cycle)
                7: if (PCSrcD !== 1'b1 || dut.core.dp.hazards.branchstall !== 1'b1)
                       $fatal(1, "Old equal RF values must leave the branch held in D");
                8: if (ForwardAD !== 1'b1 || PCSrcD !== 1'b0)
                       $fatal(1, "M to comparator A must change the decision to not taken");
                12: if (ForwardBD !== 1'b1 || PCBranchD !== 32'd44)
                        $fatal(1, "M to comparator B must redirect to byte PC 44");
                16: if (dut.core.dp.hazards.lwstall !== 1'b1 ||
                        dut.core.dp.hazards.branchstall !== 1'b1 || PCSrcD !== 1'b1)
                        $fatal(1, "Both stalls must hold the apparently taken branch");
                17: if (ForwardAD !== 1'b1 || ALUOutM !== 32'd4 || PCSrcD !== 1'b1 ||
                        dut.core.dp.MemtoRegM !== 1'b1 || dut.core.dp.hazards.lwstall !== 1'b0)
                        $fatal(1, "The M load address matches, but its branch must still wait");
                18: if (ForwardAD !== 1'b0 || dut.core.dp.RD1D !== 32'd9 || PCSrcD !== 1'b0)
                        $fatal(1, "The W load value must reach the RF before comparison");
                22: if (ForwardBD !== 1'b1 || dut.core.dp.MemtoRegM !== 1'b1 || PCSrcD !== 1'b0)
                        $fatal(1, "The M load address on comparator B must not release the branch");
                23: if (ForwardBD !== 1'b0 || dut.core.dp.RD2D !== 32'd9 || PCBranchD !== 32'd72)
                        $fatal(1, "The W load value on comparator B must redirect to byte PC 72");
                29: if (PCBranchD !== 32'd76)
                        $fatal(1, "Backward target must be 88 + (-3 * 4) = 76");
                33: if (PCBranchD !== 32'd92)
                        $fatal(1, "Loop exit must redirect to byte PC 92");
                39: if (ForwardAD !== 1'b1 || ForwardBD !== 1'b1 || PCBranchD !== 32'd116)
                        $fatal(1, "An ALU producer already in M can feed both D ports without a stall");
                default: begin end
            endcase

            if (dut.core.BranchD) begin
                $display("C%0d D_PC=%0d StallD=%b ForwardAD=%b ForwardBD=%b PCSrcD=%b",
                         cycle, PCPlus4D - 32'd4, StallD, ForwardAD, ForwardBD, PCSrcD);
                if (StallD)
                    stalls = stalls + 1;
                else if (PCSrcD)
                    taken = taken + 1;
                else
                    fallthroughs = fallthroughs + 1;
            end
            if (dut.core.dp.RegWriteW && dut.core.dp.WriteRegW == 5'd20 &&
                dut.core.dp.ResultW !== 32'd77)
                $fatal(1, "A wrong-path register write reached W");
            if (MemWriteM) begin
                stores = stores + 1;
                case (ALUOutM)
                    32'd12: if (WriteDataM !== 32'd33) $fatal(1, "Incorrect fall-through store");
                    32'd20: if (WriteDataM !== 32'd0)  $fatal(1, "Incorrect loop-exit store");
                    default: $fatal(1, "A wrong-path store reached address %h", ALUOutM);
                endcase
            end
            last_pc = PCF;
            last_instr = InstrD;
            last_pc_plus4 = PCPlus4D;
            last_target = PCBranchD;
            last_stall = StallD;
            last_redirect = PCSrcD;
        end
        if (stalls != 8 || taken != 5 || fallthroughs != 4 || stores != 2)
            $fatal(1, "Incorrect number of branch or store events");
        if (dut.core.dp.decode_stage.regs.rf[20] !== 32'd77 ||
            dut.core.dp.decode_stage.regs.rf[10] !== 32'd0 ||
            dut.core.dp.decode_stage.regs.rf[12] !== 32'd23 ||
            dut.dm.RAM[3] !== 32'd33 || dut.dm.RAM[5] !== 32'd0 ||
            dut.dm.RAM[4] !== 32'h13579bdf || dut.dm.RAM[6] !== 32'h2468ace0)
            $fatal(1, "Incorrect branch-path architectural signature");
        $display("PASS branch | %0d held cycles, %0d taken, %0d not taken, %0d stores",
                 stalls, taken, fallthroughs, stores);
        $finish;
    end
endmodule
