module bare_bones_systolic #(parameter int W = 8, parameter int N = 2) (
	input logic clk,
	input wire rst,
	input wire freeze_weights,
	input logic [W-1:0] input_activations[0:N-1],
	input logic [W-1:0] input_weights[0:N-1],
	input logic [W-1:0] input_psums[0:N-1],
	output logic [W-1:0] output_activations[0:N-1],
	output logic [W-1:0] output_weights[0:N-1],
	output logic [W-1:0] output_psums[0:N-1]
);
	wire [W-1:0] internal_activation_wirebus[0:N][0:N-1]; // top to bottom
	wire [W-1:0] internal_psum_wirebus[0:N-1][0:N]; // left to right
	wire [W-1:0] internal_weight_wirebus[0:N-1][0:N]; // left to right

    for (genvar i = 0; i < N; i++) begin : gen_connect
        assign internal_activation_wirebus[0][i] = input_activations[i];
        assign output_activations[i] = internal_activation_wirebus[N][i];
        assign internal_psum_wirebus[i][0] = input_psums[i];
        assign output_psums[i] = internal_psum_wirebus[i][N];
        assign internal_weight_wirebus[i][0] = input_weights[i];
        assign output_weights[i] = internal_weight_wirebus[i][N];
    end

	genvar r, c;
	generate
		for (r = 1; r <= N; r++) begin : gen_row
			for (c = 1; c <= N; c++) begin : gen_col
				pe #(.W(W)) u_pe (
					.clk	(clk),
					.rst	(rst),
					.freeze_weights (freeze_weights),
					.input_activation (internal_activation_wirebus[r-1][c-1]),
					.output_activation (internal_activation_wirebus[r][c-1]),
					.input_weight (internal_weight_wirebus[r-1][c-1]),
					.output_weight (internal_weight_wirebus[r-1][c]),
					.input_psum (internal_psum_wirebus[r-1][c-1]),
					.output_psum (internal_psum_wirebus[r-1][c])
				);
			end
		end
	endgenerate
endmodule
