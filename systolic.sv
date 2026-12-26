module weight_block #(parameter int W = 8, parameter int N = 2) (
    input wire clk,
    output wire [W-1:0] weight_wirebus[N][N]
);
    logic [W-1:0] internal_block[N][N];

    for (genvar r = 0; r < N; r++) begin
        for (genvar c = 0; c < N; c++) begin
            assign weight_wirebus[r][c] = internal_block[r][c];
        end
    end
endmodule


module input_block #(parameter int W = 8, parameter int N = 2) (
    input wire clk,
    input wire [W-1:0] input_row_wires[0:N-1],
    output wire [W-1:0] output_row_wires[0:N-1]
);
    // Necessary column staggering of input matrix
    for (genvar c = 0; c < N; c++) begin : triangular_buffer
        buffer #(.W(W), .L(c)) u_buffer (
            .clk        (clk),
            .in_wire    (input_row_wires[c]),
            .can_move   (1),
            .out_wire   (output_row_wires[c])
        );
    end
endmodule

module systolic #(parameter int W = 8, parameter int N = 3) (
	input logic clk,
	input wire rst,
    input wire rst_accumulators,
    input wire passive_to_active,
    input wire [W-1:0] input_activation_row_to_systolic_wires[0:N-1]
);
    wire [W-1:0] internal_activation_wirebus[0:N][0:N-1]; // top to bottom
    wire [W-1:0] internal_psum_wirebus[0:N-1][0:N]; // left to right
    wire [W-1:0] internal_weight_wirebus[N][N]; // one wire for each pe

    wire [W-1:0] internal_psum_wirebus_last_col[0:N-1];

    generate
        for (genvar r = 0; r < N; r++) begin
            assign internal_psum_wirebus_last_col[r] = internal_psum_wirebus[r][N];
        end
    endgenerate

    input_block #(.W(W), .N(N)) u_input_block(
        .clk              (clk),
        .input_row_wires  (input_activation_row_to_systolic_wires),
        .output_row_wires (internal_activation_wirebus[0])
    );

    weight_block #(.W(W), .N(N)) u_weight_block(
        .clk              (clk),
        .weight_wirebus   (internal_weight_wirebus)
    );

    accumulator_block #(.W(W), .N(N)) u_accumulator_block(
        .clk             (clk),
        .rst             (rst_accumulators),
        .input_col_wires (internal_psum_wirebus_last_col)
    );

	genvar r, c;
	generate
		for (r = 1; r <= N; r++) begin : gen_row
			for (c = 1; c <= N; c++) begin : gen_col
				pe #(.W(W)) u_pe (
					.clk	(clk),
					.rst	(rst),
                    .passive_to_active (passive_to_active),
					.input_activation (internal_activation_wirebus[r-1][c-1]),
					.output_activation (internal_activation_wirebus[r][c-1]),
					.input_passive_weight_wire (internal_weight_wirebus[r-1][c-1]),
					.input_psum (internal_psum_wirebus[r-1][c-1]),
					.output_psum (internal_psum_wirebus[r-1][c])
				);
			end
		end
	endgenerate
endmodule
