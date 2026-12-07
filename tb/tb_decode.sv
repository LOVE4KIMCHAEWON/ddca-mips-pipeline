`timescale 1ns/1ps
module tb_decode;
    logic [5:0] Op, Funct;
    logic RegWriteD, MemtoRegD, MemWriteD, ALUSrcD, RegDstD, BranchD;
    logic [2:0] ALUControlD, expected_r_control;
    logic known_r, writes_reg;
    integer pair_number, reg_writes, stores, branches;

    controller dut (
        .Op(Op), .Funct(Funct), .RegWriteD(RegWriteD), .MemtoRegD(MemtoRegD),
        .MemWriteD(MemWriteD), .ALUSrcD(ALUSrcD), .RegDstD(RegDstD),
        .BranchD(BranchD), .ALUControlD(ALUControlD)
    );

    initial begin
        reg_writes = 0;
        stores = 0;
        branches = 0;
        for (pair_number = 0; pair_number < 4096; pair_number = pair_number + 1) begin
            Op = pair_number[11:6];
            Funct = pair_number[5:0];
            #1;
            known_r = (Op == 6'h00);
            case (Funct)
                6'h20: expected_r_control = 3'b010;
                6'h22: expected_r_control = 3'b110;
                6'h24: expected_r_control = 3'b000;
                6'h25: expected_r_control = 3'b001;
                6'h2a: expected_r_control = 3'b111;
                default: begin
                    known_r = 1'b0;
                    expected_r_control = 3'b000;
                end
            endcase
            writes_reg = known_r || (Op == 6'h08) || (Op == 6'h23);
            if (RegWriteD !== writes_reg || MemWriteD !== (Op == 6'h2b) ||
                BranchD !== (Op == 6'h04) || MemtoRegD !== (Op == 6'h23))
                $fatal(1, "Unexpected side-effect control for Op=%h Funct=%h", Op, Funct);
            if (known_r && (RegDstD !== 1'b1 || ALUSrcD !== 1'b0 ||
                            ALUControlD !== expected_r_control))
                $fatal(1, "Incorrect R-type control for Funct=%h", Funct);
            if (Op == 6'h08 || Op == 6'h23 || Op == 6'h2b) begin
                if (ALUSrcD !== 1'b1 || ALUControlD !== 3'b010 ||
                    (writes_reg && RegDstD !== 1'b0))
                    $fatal(1, "Incorrect immediate or address control for Op=%h", Op);
            end
            if (RegWriteD) reg_writes = reg_writes + 1;
            if (MemWriteD) stores = stores + 1;
            if (BranchD) branches = branches + 1;
        end
        #1;
        if (reg_writes != 133 || stores != 64 || branches != 64)
            $fatal(1, "Decode totals are %0d register writes, %0d stores, %0d branches",
                   reg_writes, stores, branches);
        $display("PASS decode | 4096 Op/Funct pairs, %0d RF writes, %0d stores, %0d branches",
                 reg_writes, stores, branches);
        $finish;
    end
endmodule
