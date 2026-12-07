module hazard (
    input  logic [4:0] RsD, RtD, RsE, RtE,
    input  logic [4:0] WriteRegE, WriteRegM, WriteRegW,
    input  logic       BranchD, RegWriteE, MemtoRegE, RegWriteM, MemtoRegM, RegWriteW,
    output logic       ForwardAD, ForwardBD,
    output logic [1:0] ForwardAE, ForwardBE,
    output logic       StallF, StallD, FlushE
);
    logic lwstall, branchstall;

    // Slide 71. M contains the younger of two matching writers.
    always_comb begin
        if (RsE != 5'd0 && RsE == WriteRegM && RegWriteM)
            ForwardAE = 2'b10;
        else if (RsE != 5'd0 && RsE == WriteRegW && RegWriteW)
            ForwardAE = 2'b01;
        else
            ForwardAE = 2'b00;

        if (RtE != 5'd0 && RtE == WriteRegM && RegWriteM)
            ForwardBE = 2'b10;
        else if (RtE != 5'd0 && RtE == WriteRegW && RegWriteW)
            ForwardBE = 2'b01;
        else
            ForwardBE = 2'b00;
    end

    // Slide 86. Only ALUOutM is wired back to the D comparator.
    assign ForwardAD = (RsD != 5'd0) && (RsD == WriteRegM) && RegWriteM;
    assign ForwardBD = (RtD != 5'd0) && (RtD == WriteRegM) && RegWriteM;

    // Keep the lecture's field comparisons, including their conservative stalls.
    assign lwstall = MemtoRegE && ((RsD == RtE) || (RtD == RtE));

    // An E result is too early for D. A load in M still has only its address on ALUOutM.
    assign branchstall =
        (BranchD && RegWriteE && ((RsD == WriteRegE) || (RtD == WriteRegE))) ||
        (BranchD && MemtoRegM && ((RsD == WriteRegM) || (RtD == WriteRegM)));

    assign StallF = lwstall || branchstall;
    assign StallD = lwstall || branchstall;
    assign FlushE = lwstall || branchstall;
endmodule
