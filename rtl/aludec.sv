module aludec (
    input  logic [1:0] ALUOp,
    input  logic [5:0] Funct,
    output logic [2:0] ALUControl,
    output logic       ALUValid
);
    always_comb begin
        ALUControl = 3'b010;
        ALUValid   = 1'b1;
        case (ALUOp)
            2'b00: ALUControl = 3'b010; // add for an immediate or memory address
            2'b01: ALUControl = 3'b110; // beq itself compares in D
            2'b10: begin
                case (Funct)
                    6'h20:   ALUControl = 3'b010; // add
                    6'h22:   ALUControl = 3'b110; // sub
                    6'h24:   ALUControl = 3'b000; // and
                    6'h25:   ALUControl = 3'b001; // or
                    6'h2a:   ALUControl = 3'b111; // signed slt
                    default: ALUValid = 1'b0;
                endcase
            end
            default: ALUValid = 1'b0;
        endcase
    end
endmodule
