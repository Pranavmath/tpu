module pe #(parameter int W = 8) (
	input logic [W-1:0] input_activation,
	input logic [W-1:0] input_psum
	input logic [W-1:0] input_weight
	output logic [W-1:0] output_activation
	output logic [W-1:0] output_psum
);
	
	// Remember to think about overflow. It's not 2*W:...
	always_comb begin
		output_partialsum = input_psum + (input_activation * input_weight);
	end
	
	always_comb begin
		output_activation = input_activation;
	end

endmodule
