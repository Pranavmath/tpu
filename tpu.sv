module vmem #(parameter int W = 8, parameter int N = 3) (
    input logic clk,
    input wire [W-1:0] read_col_idx,
    input wire [W-1:0] write_col_idx,
    input wire we,
    input wire [W-1:0] write_col[N],
    output wire [W-1:0] read_col[N]
);
    logic [W-1:0] internal_ram[0:N-1][128*N];

    always_ff @(posedge clk) begin

    end
endmodule
