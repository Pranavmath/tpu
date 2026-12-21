module pe #(parameter int W = 8) (
	input logic clk,
	input logic [W-1:0] input_activation,
	input logic [W-1:0] input_weight,
	input logic [W-1:0] input_psum,
	input wire freeze_weights,
	output logic [W-1:0] output_weight,
	output logic [W-1:0] output_activation,
	output logic [W-1:0] output_psum,
);
	logic [W-1:0] internal_reg;

	always_ff @(posedge clk) begin
		if (!freeze_weights) begin
			internal_reg <= input_weight;
			output_weight <= input_weight;
		end

		if (freeze_weights) begin
			// No race condition between Left PE -- Right PE since <= is non-blocking
			local_psum <= input_psum
			output_psum <= local_psum + (internal_reg * input_activation);
			output_activation <= input_activation;
		end
	end
endmodule
