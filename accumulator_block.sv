// entire column of accumulator connected to accumulator RAM
module accumulator_block
import packet_type_package::*;
#(parameter int W = 8, parameter int N = 2)
(
    input wire clk,
    input wire move_ram,
    input wire accumulate,
    input wire [W-1:0] input_col_wires[0:N-1], // From last col of systolic array
    output logic [W-1:0] last_col_filled[0:N-1],
    output register_packet_t last_col_idx_filled // end_tag
);

    logic [W-1:0] accumulator_ram[0:N-1][4*N];
    /*
    * start_tag (ram column to put the systolic's output of the input row that was put in this same clock cycle) +
    * N-1 (delay from putting into input to coming out) +
    * N (rows indexs) +
    * end_tag (latest column done)
    */
    register_packet_t register_line[0:2*N];

    always_ff @(posedge clk) begin
        last_col_idx_filled <= register_line[2*N];
    end

    for (genvar r = 0; r < N; r++) begin : gen_read
        always_ff @(posedge clk) begin
            if (register_line[2*N].real_data) begin
                last_col_filled[r] <= accumulator_ram[r][register_line[2*N].addr];
            end
        end
    end

    always_ff @(posedge clk) begin
        if (!move_ram) begin
            register_line[0].real_data <= 0;
            register_line[0].addr <= 0;
        end
        if (move_ram) begin
            // Constantly counts up from 0

            if (register_line[0].real_data == 0) begin
                register_line[0] <= '{real_data: 1, addr: 0};
            end else begin
                register_line[0] <= '{real_data: 1, addr: register_line[0].addr + 1};
            end

            // register_line[0] <= '{real_data: 1, addr: register_line[0].addr + 1};
        end
    end

    for (genvar i = 0; i < 2*N; i++) begin
        always_ff @(posedge clk) begin
            register_line[i+1] <= register_line[i];
        end
    end

    generate
        for (genvar r = 0; r < N; r++) begin : gen_accumulators
            always_ff @(posedge clk) begin
                // if (move_ram) begin
                    if (register_line[1 + N-1 + r].real_data) begin
                        accumulator_ram[r][register_line[1 + N-1 + r].addr] <= accumulate ?
                            accumulator_ram[r][register_line[1 + N-1 + r].addr] + input_col_wires[r] :
                            input_col_wires[r];
                    end
                // end
            end
        end
    endgenerate
endmodule
