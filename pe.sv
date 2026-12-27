module pe #(parameter int W = 8) (
	input logic clk,
	input logic [W-1:0] input_activation,
	input logic [W-1:0] input_passive_weight_wire,
	input logic [W-1:0] input_psum,
	input logic rst,
    input wire passive_to_active,
	output logic [W-1:0] output_activation,
	output logic [W-1:0] output_psum
);
	logic [W-1:0] passive_weight_reg;
    logic [W-1:0] active_weight_reg;

    assign passive_weight_reg = input_passive_weight_wire;
	
	always_ff @(posedge clk or posedge passive_to_active) begin
        if (passive_to_active) begin
            active_weight_reg <= passive_weight_reg;
        end

        if (rst) begin
            active_weight_reg <= '0;
			output_weight <= '0;
			output_activation <= '0;
			output_psum <= '0;
		end

		if (!rst) begin
			// No race condition between Left PE --> Right PE since <= is non-blocking
			// We need to read output_psum of L into R before L updates it 
			output_psum <= input_psum + (active_weight_reg * input_activation);
			output_activation <= input_activation;
		end
	end
endmodule
