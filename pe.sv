module pe #(parameter int W = 8) (
	input logic clk,
	input logic [W-1:0] input_activation,
	input logic [W-1:0] input_weight,
	input logic [W-1:0] input_psum,
	input logic wire freeze_weights,
	input logic wire rst,
	output logic [W-1:0] output_weight,
	output logic [W-1:0] output_activation,
	output logic [W-1:0] output_psum,
);
	logic [W-1:0] internal_reg;
	logic [W-1:0] local_psum;
	
	always_ff @(posedge clk) begin
		if (rst) begin
			local_psum <= '0;
			internal_reg <= '0;
			output_weight <= '0;
			output_activation <= '0;
			output_psum <= '0;
		end

		if (!freeze_weights) begin
			internal_reg <= input_weight;
			output_weight <= input_weight;
		end

		if (freeze_weights) begin
			// No race condition between Left PE --> Right PE since <= is non-blocking
			// We need to read output_psum of L into R before L updates it 
			local_psum <= input_psum // L's output_psum is wired to R's input_psum
			output_psum <= local_psum + (internal_reg * input_activation);
			output_activation <= input_activation;
		end
	end
endmodule
