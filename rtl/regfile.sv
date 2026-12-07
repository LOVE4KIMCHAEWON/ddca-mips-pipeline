module regfile (
    input  logic        clk, reset, WE3,
    input  logic [4:0]  A1, A2, A3,
    input  logic [31:0] WD3,
    output logic [31:0] RD1, RD2
);
    logic [31:0] rf [0:31];

    // W writes halfway between pipeline edges. D reads before the next rising edge.
    always_ff @(negedge clk) begin
        if (!reset && WE3 && A3 != 5'd0)
            rf[A3] <= WD3;
    end

    assign RD1 = (A1 == 5'd0) ? 32'd0 : rf[A1];
    assign RD2 = (A2 == 5'd0) ? 32'd0 : rf[A2];
endmodule
