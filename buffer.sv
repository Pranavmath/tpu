// moving buffer from in to out 
// should take L cycles to get from in_wire to out_wire
module buffer #(parameter int W = 8, parameter int L = 2) (
    input wire [W-1:0] in_wire,
    input wire can_move,
    input wire rst,
    output wire [W-1:0] out_wire
);
    logic[W-1:0] internal_array[0:L-1];

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            internal_array[0] <= 1;
        end
        else if (can_move) begin
            internal_array[0] <= in_wire;
            for (int i = 0; i < L-1; i++) begin
                internal_array[i+1] <= internal_array[i];
            end
        end
    end

    assign out_wire = internal_array[L-1];

endmodule
