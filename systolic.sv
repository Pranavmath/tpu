module weight_block #(parameter int W = 8, parameter int N = 2) (
    input wire clk,
    input wire can_move,
    output wire [W-1:0] output_col_wires[0:N-1]
);
    logic [W-1:0] internal_block[0:N-1][0:N-1];

    for (genvar r = 0; r < N; r++) begin
        assign output_col_wires[r] = internal_block[r][N-1];
    end

    always_ff @(posedge clk) begin
        if (can_move) begin
            for (int r = 0; r < N; r++) begin
                internal_block[r][0] <= 0;
                for (int c = 0; c < N-1; c++) begin
                    internal_block[r][c+1] <= internal_block[r][c];
                end
            end
        end
    end
endmodule


module input_block #(parameter int W = 8, parameter int N = 2) (
    input wire clk,
    input wire can_move,
    output wire [W-1:0] output_row_wires[0:N-1]
);
    logic [W-1:0] internal_block[0:N-1][0:N-1];

    // Necessary column staggering of input matrix
    for (genvar c = 0; c < N; c++) begin : triangular_buffer
        buffer #(.W(W), .L(c+1)) u_buffer (
            .clk        (clk),
            .in_wire    (internal_block[N-1][c]),
            .can_move   (can_move),
            .out_wire   (output_row_wires[c])
        );
    end

    always_ff @(posedge clk) begin
        if (can_move) begin
            for (int c = 0; c < N; c++) begin
                internal_block[0][c] <= 0;
                for (int r = 0; r < N-1; r++) begin
                    internal_block[r+1][c] <= internal_block[r][c];
                end
            end
        end
    end
endmodule


module output_block #(parameter int W = 8, parameter int N = 2) (
    input wire clk,
    input wire [W-1:0] input_col_wires[0:N-1]
);
    logic [W-1:0] internal_block[0:N-1][0:N-1];

    generate
        for (genvar r = 0; r < N; r++) begin : row_buffers
            buffer #(.W(W), .L(r+N)) u_buffer ( 
                .clk        (clk),
                .in_wire    (internal_block[r][N-1]),
                .out_wire   (),
                .can_move   (1)
            );
        end
    endgenerate

    always_ff @(posedge clk) begin
        for (int r = 0; r < N; r++) begin
            internal_block[r][0] <= input_col_wires[r];
            for (int c = 0; c < N-1; c++) begin
                internal_block[r][c+1] <= internal_block[r][c];
            end
        end
    end
endmodule


module systolic #(parameter int W = 8, parameter int N = 3) (
	input logic clk,
	input wire rst
);
    wire input_can_move;
    wire weight_can_move;

    wire [W-1:0] internal_activation_wirebus[0:N][0:N-1]; // top to bottom
    wire [W-1:0] internal_psum_wirebus[0:N-1][0:N]; // left to right
    wire [W-1:0] internal_weight_wirebus[0:N-1][0:N]; // left to right

    wire [W-1:0] internal_activation_wirebus_first_row[0:N-1];
    wire [W-1:0] internal_weight_wirebus_first_col[0:N-1];
    wire [W-1:0] internal_psum_wirebus_last_col[0:N-1];

    generate
        for (genvar c = 0; c < N; c++) begin 
            assign internal_activation_wirebus[0][c] = internal_activation_wirebus_first_row[c];
        end
    endgenerate

    generate
        for (genvar r = 0; r < N; r++) begin 
            assign internal_weight_wirebus[r][0] = internal_weight_wirebus_first_col[r];
        end
    endgenerate

    generate
        for (genvar r = 0; r < N; r++) begin
            assign internal_psum_wirebus_last_col[r] = internal_psum_wirebus[r][N];
        end
    endgenerate

    input_block #(.W(W), .N(N)) u_input_block(
        .clk              (clk),
        .can_move         (input_can_move),
        .output_row_wires (internal_activation_wirebus_first_row)
    );

    weight_block #(.W(W), .N(N)) u_weight_block(
        .clk              (clk),
        .can_move         (weight_can_move),
        .output_col_wires (internal_weight_wirebus_first_col)
    );

    output_block #(.W(W), .N(N)) u_output_block(
        .clk             (clk),
        .input_col_wires (internal_psum_wirebus_last_col)
    );


	genvar r, c;
	generate
		for (r = 1; r <= N; r++) begin : gen_row
			for (c = 1; c <= N; c++) begin : gen_col
				pe #(.W(W)) u_pe (
					.clk	(clk),
					.rst	(rst),
					.freeze_weights (!weight_can_move),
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
