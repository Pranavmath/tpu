module vmem #(parameter int W = 8, parameter int N = 3) (
    input logic clk,
    input wire [W-1:0] read_col_idx,
    input wire [W-1:0] write_col_idx,
    input wire we,
    input logic [W-1:0] write_col[N],
    output logic [W-1:0] read_col[N]
);
    logic [W-1:0] internal_ram[0:N-1][80*N];

    generate
        for (genvar r = 0; r < N; r++) begin : gen_read
            assign read_col[r] = internal_ram[r][read_col_idx];
        end
    endgenerate

    always_ff @(posedge clk) begin
        if (we) begin
            for (int r = 0; r < N; r++) begin
                internal_ram[r][write_col_idx] <= write_col[r];
            end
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
    output wire move_accumulator_ram,
    output wire accumulate,
    input logic [W-1:0] last_accumulator_ram_col_filled[0:N-1],
    output wire [W-1:0] input_weight_wirebus[0:N-1][0:N-1],
    output wire [W-1:0] input_activation_row_to_systolic_wires[0:N-1],
    input register_packet_t last_accumulator_ram_col_idx_filled
);
    logic [W-1:0] instruction;
    logic [W-1:0] arg1, arg2, arg3, arg4, arg5;

    logic [W-1:0] weight_load_curr_col_idx;
    logic [W-1:0] activation_load_curr_col_idx;
    //logic activations_done_loading;
    //logic [W-1:0] output_load_curr_col_idx;

    always_ff @(posedge clk) begin
        // Weight-load: arg1 - start col in vmem
        if (instruction == 1) begin
            if (weight_load_curr_col_idx >= W'(N)) begin
                instruction <= 0;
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
            accumulate <= 1'(arg3);
            input_activation_row_to_systolic_wires <= '{default: '0};
            move_accumulator_ram <= 0;
            we <= 0;

            if (activation_load_curr_col_idx == 0) begin
                read_col_idx <= arg1;
                activation_load_curr_col_idx <= arg1 + 1;
                passive_to_active <= 1;
            end

            /*
            if (activation_load_curr_col_idx >= 0 && activation_load_curr_col_idx <= arg2) begin
                move_accumulator_ram <= 1; // one cycle behind input_activation_row_to_systolic_wires
            end
            */

            if (activation_load_curr_col_idx > arg1 && activation_load_curr_col_idx <= arg2 + 1) begin
                move_accumulator_ram <= 1;
                read_col_idx <= activation_load_curr_col_idx;
                for (int i = 0; i < N; i++) begin
                    // always one cycle behind.
                    // when activation_load_curr_col_idx = read_col_idx = arg2 + 1 is when we are done
                    input_activation_row_to_systolic_wires[i] <= read_col[i];
                end
                activation_load_curr_col_idx <= activation_load_curr_col_idx + 1;
            end

            if (last_accumulator_ram_col_idx_filled.real_data) begin
                write_col_idx <= arg4 + last_accumulator_ram_col_idx_filled.addr;
                we <= 1;
                write_col <= last_accumulator_ram_col_filled;

                if (last_accumulator_ram_col_idx_filled.addr >= arg2-arg1) begin
                    instruction <= 0;
                end
            end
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
    logic move_accumulator_ram;
    logic accumulate;
    logic [W-1:0] last_accumulator_ram_col_filled[0:N-1];
    register_packet_t last_accumulator_ram_col_idx_filled;

    systolic #(.W(W), .N(N)) systolic_array (
        .clk    (clk),
        .rst    (rst),
        .passive_to_active  (passive_to_active),
        .move_accumulator_ram  (move_accumulator_ram),
        .accumulate (accumulate),
        .input_weight_wirebus   (input_weight_wirebus),
        .input_activation_row_to_systolic_wires (input_activation_row_to_systolic_wires),
        .last_accumulator_ram_col_filled        (last_accumulator_ram_col_filled),
        .last_accumulator_ram_col_idx_filled    (last_accumulator_ram_col_idx_filled)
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
        .move_accumulator_ram  (move_accumulator_ram),
        .accumulate (accumulate),
        .input_weight_wirebus   (input_weight_wirebus),
        .input_activation_row_to_systolic_wires (input_activation_row_to_systolic_wires),
        .last_accumulator_ram_col_filled        (last_accumulator_ram_col_filled),
        .last_accumulator_ram_col_idx_filled    (last_accumulator_ram_col_idx_filled)
    );
endmodule
