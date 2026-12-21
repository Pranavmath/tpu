module systolic #(parameter int W = 8, parameter int N = 4) (
	input logic clk,
	input logic wire rst,
	input logic wire freeze_weights,
	input logic [W-1:0] input_activations[N-1:0],
	input logic [W-1:0] input_weights[N-1:0],
	input logic [W-1:0] input_psums[N-1:0],
	output logic [W-1:0] output_activations[N-1:0],
	output logic [W-1:0] output_weights[N-1:0],
	output logic [W-1:0] output_psums[N-1:0]
);
	logic wire [W-1:0] internal_activation_wirebus[N:0][N-1:0]; // top to bottom
	logic wire [W-1:0] internal_psum_wirebus[N-1:0][N:0]; // left to right
	logic wire [W-1:0] internal_weight_wirebus[N-1:0][N:0]; // left to right

	always_comb begin
		for (int i = 0; i < N; i++) begin
			internal_activation_wirebus[0][i] = input_activations[i];
			output_activations[i] = internal_activation_wirebus[N][i];
			internal_psum_wirebus[i][0] = input_psums[i];
			output_psums[i] = internal_psum_wirebus[i][N];
			internal_weight_wirebus[i][0] = input_weights[i];
			ouput_weights[i] = internal_weight_wirebus[i][N];
		end
	end

	genvar r, c;
	generate
		for (r = 1; r <= N; r++) begin : gen_row
			for (c = 1; c <= N; c++) begin : gen_item
				pe #(.WIDTH(WIDTH)) u_pe (
					.clk	(clk),
					.rst	(rst),
					.freeze_weights (freeze_weights),
					.input_activation (internal_activation_wirebus[r-1][c-1]),
					.output_activation (internal_activation_wirebus[r][c-1]),
					.input_weight (internal_weight_wirebus[r-1][c-1]),
					.output_weight (internal_weight_wirebus[r-1][c]),
					.input_psum (internal_psum_wirebus[r-1][c-1]),
					.ouput_psum (internal_psum_wirebus[r-1][c])
				)
			end
		end
	endgenerate
endmodule
