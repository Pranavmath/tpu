module vmem #(parameter int W = 8, parameter int N = 3) (
    input logic clk,
    input wire [W-1:0] read_col_idx,
    input wire [W-1:0] write_col_idx,
    input wire we,
    input logic [W-1:0] write_col[N],
    output logic [W-1:0] read_col[N]
);
    logic [W-1:0] internal_ram[0:N-1][128*N];

    always_ff @(posedge clk) begin
        if (we) begin
            for (int r = 0; r < N; r++) begin
                internal_ram[r][write_col_idx] <= write_col[r];
            end
        end

        for (int r = 0; r < N; r++) begin
            read_col[r] <= internal_ram[r][read_col_idx];
        end
    end
endmodule

module scalar_core
import packet_type_package::*;
#(parameter int W = 8, parameter int N = 3)
(
    input logic clk,
    input logic rst,
    // VMEM
    output wire [W-1:0] read_col_idx,
    output wire [W-1:0] write_col_idx,
    output wire we,
    output logic [W-1:0] write_col[N],
    input logic [W-1:0] read_col[N],
    // Systolic Array
    output wire passive_to_active,
    output wire stop_fill_accumulator_ram,
    output wire accumulate,
    output wire [W-1:0] read_accumulator_ram_col,
    input logic [W-1:0] output_read_accumulator_ram_col[0:N-1],
    output wire [W-1:0] input_weight_wirebus[0:N-1][0:N-1],
    output wire [W-1:0] input_activation_row_to_systolic_wires[0:N-1],
    input register_packet_t last_accumulator_ram_col_filled
);
    logic [W-1:0] instruction;
    logic [W-1:0] arg1, arg2, arg3, arg4, arg5;

    logic [W-1:0] weight_load_curr_col_idx;
    logic [W-1:0] activation_load_curr_col_idx;
    logic activations_done_loading;
    logic [W-1:0] output_load_curr_col_idx;

    always_ff @(posedge clk) begin
        // Weight-load: arg1 - start col in vmem
        if (instruction == 1) begin
            if (weight_load_curr_col_idx > 256) begin
                instruction <= 0;
                passive_to_active <= 1;
            end

            if (weight_load_curr_col_idx == 0) begin
                read_col_idx <= arg1;
                weight_load_curr_col_idx <= 1;
            end

            if (weight_load_curr_col_idx >= 1) begin
                read_col_idx <= weight_load_curr_col_idx + arg1;
                for (int r = 0; r < N; r++) begin
                    // -1 because reading delayed by one cycle (reading last one's col)
                    input_weight_wirebus[r][weight_load_curr_col_idx-1] <= read_col[r];
                end
                weight_load_curr_col_idx <= weight_load_curr_col_idx + 1;
            end
        end

        // Matrix-Mul
        // arg1 - start read col in vmem, arg2 - end read col in vmem, arg3 - accumulate
        // arg4 - start write col for output in vmem
        if (instruction == 2) begin
            accumulate <= arg3;
            stop_fill_accumulator_ram <= activations_done_loading;

            if (activation_load_curr_col_idx == 0) begin
                read_col_idx <= arg1;
                activation_load_curr_col_idx <= arg1 + 1;
                activations_done_loading <= 0;
            end

            if (activation_load_curr_col_idx > arg1 && !activations_done_loading) begin
                read_col_idx <= activation_load_curr_col_idx;
                for (int i = 0; i < N; i++) begin
                    // always one cycle behind.
                    // when curr_col_idx = arg2 + 1 is when we are done
                    input_activation_row_to_systolic_wires[i] <= read_col[i];
                end
                activation_load_curr_col_idx <= activation_load_curr_col_idx + 1;
            end

            if (activation_load_curr_col_idx > arg2) begin
                activations_done_loading <= 1;
            end

            if (last_accumulator_ram_col_filled.real_data) begin
                read_accumulator_ram_col <= last_accumulator_ram_col_filled.addr;
                output_load_curr_col_idx <= arg4 + last_accumulator_ram_col_filled.addr;
            end

            // Fix this later
            write_col_idx <= output_load_curr_col_idx;
            write_col <= output_read_accumulator_ram_col;
        end
    end
endmodule

module tpu
import packet_type_package::*;
#(parameter int W = 8, parameter int N = 3)
(
    input logic clk,
    input logic rst
);
    logic [W-1:0] read_col_idx;
    logic [W-1:0] write_col_idx;
    logic we;
    logic [W-1:0] write_col[N];
    logic [W-1:0] read_col[N];

    vmem #(.W(W), .N(N)) u_vmem (
        .clk    (clk),
        .read_col_idx   (read_col_idx),
        .write_col_idx  (write_col_idx),
        .we (we),
        .write_col  (write_col),
        .read_col    (read_col)
    );

    logic passive_to_active;
    wire [W-1:0] input_weight_wirebus[0:N-1][0:N-1];
    wire [W-1:0] input_activation_row_to_systolic_wires[0:N-1];
    logic stop_fill_accumulator_ram;
    logic accumulate;
    wire [W-1:0] read_accumulator_ram_col_idx;
    register_packet_t last_accumulator_ram_col_filled;
    logic [W-1:0] output_read_accumulator_ram_col[0:N-1];

    systolic #(.W(W), .N(N)) systolic_array (
        .clk    (clk),
        .rst    (rst),
        .passive_to_active  (passive_to_active),
        .stop_fill_accumulator_ram  (stop_fill_accumulator_ram),
        .accumulate (accumulate),
        .read_accumulator_ram_col   (read_accumulator_ram_col_idx),
        .input_weight_wirebus   (input_weight_wirebus),
        .input_activation_row_to_systolic_wires (input_activation_row_to_systolic_wires),
        .last_accumulator_ram_col_filled    (last_accumulator_ram_col_filled),
        .output_read_accumulator_ram_col    (output_read_accumulator_ram_col)
    );

    scalar_core #(.W(W), .N(N)) u_scalar_core (
        .clk    (clk),
        .rst    (rst),

        .read_col_idx   (read_col_idx),
        .write_col_idx  (write_col_idx),
        .we (we),
        .write_col  (write_col),
        .read_col    (read_col),

        .passive_to_active  (passive_to_active),
        .stop_fill_accumulator_ram  (stop_fill_accumulator_ram),
        .accumulate (accumulate),
        .read_accumulator_ram_col   (read_accumulator_ram_col_idx),
        .input_weight_wirebus   (input_weight_wirebus),
        .input_activation_row_to_systolic_wires (input_activation_row_to_systolic_wires),
        .last_accumulator_ram_col_filled    (last_accumulator_ram_col_filled),
        .output_read_accumulator_ram_col    (output_read_accumulator_ram_col)
    );
endmodule
