// 256 data words with combinational read and rising-edge write.
module dmem (
    input  logic        clk, reset, WE,
    input  logic [31:0] A, WD,
    output logic [31:0] RD
);
    logic [31:0] RAM [0:255];

    assign RD = RAM[A[9:2]];

    always_ff @(posedge clk) begin
        if (!reset && WE)
            RAM[A[9:2]] <= WD;
    end
endmodule
