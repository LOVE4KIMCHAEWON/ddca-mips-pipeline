// 256 instruction words. The testbench supplies the program.
module imem (
    input  logic [31:0] A,
    output logic [31:0] RD
);
    logic [31:0] RAM [0:255];

    assign RD = RAM[A[9:2]];
endmodule
