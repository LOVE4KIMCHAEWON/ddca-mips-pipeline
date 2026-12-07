// Rising-edge register with an enable and synchronous reset and clear.
module flopenrc #(parameter WIDTH = 32) (
    input  logic             clk, reset, en, clear,
    input  logic [WIDTH-1:0] d,
    output logic [WIDTH-1:0] q
);
    always_ff @(posedge clk) begin
        if (reset)
            q <= '0;
        else if (en) begin
            // A disabled IF/ID bank holds a waiting branch, even if clear is high.
            if (clear)
                q <= '0;
            else
                q <= d;
        end
    end
endmodule
