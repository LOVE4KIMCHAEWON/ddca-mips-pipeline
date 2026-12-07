module maindec (
    input  logic [5:0] Op,
    output logic       RegWrite, MemtoReg, MemWrite, ALUSrc, RegDst, Branch,
    output logic [1:0] ALUOp
);
    always_comb begin
        RegWrite = 1'b0;
        MemtoReg = 1'b0;
        MemWrite = 1'b0;
        ALUSrc   = 1'b0;
        RegDst   = 1'b0;
        Branch   = 1'b0;
        ALUOp    = 2'b00;

        case (Op)
            6'h00: begin // R-type
                RegWrite = 1'b1;
                RegDst   = 1'b1;
                ALUOp    = 2'b10;
            end
            6'h08: begin // addi
                RegWrite = 1'b1;
                ALUSrc   = 1'b1;
            end
            6'h23: begin // lw
                RegWrite = 1'b1;
                MemtoReg = 1'b1;
                ALUSrc   = 1'b1;
            end
            6'h2b: begin // sw
                MemWrite = 1'b1;
                ALUSrc   = 1'b1;
            end
            6'h04: begin // beq
                Branch = 1'b1;
                ALUOp  = 2'b01;
            end
            default: begin end
        endcase
    end
endmodule
