module alu (
    input  logic signed [31:0] SrcA, SrcB,
    input  logic        [2:0]  ALUControl,
    output logic        [31:0] ALUOut
);
    always_comb begin
        case (ALUControl)
            3'b000:  ALUOut = SrcA & SrcB;
            3'b001:  ALUOut = SrcA | SrcB;
            3'b010:  ALUOut = SrcA + SrcB;
            3'b110:  ALUOut = SrcA - SrcB;
            3'b111:  ALUOut = (SrcA < SrcB) ? 32'd1 : 32'd0;
            default: ALUOut = 32'd0;
        endcase
    end
endmodule
