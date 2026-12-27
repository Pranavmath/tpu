// entire column of accumulator connected to accumulator RAM
module accumulator_block #(parameter int W = 8, parameter int N = 2) (
    input wire clk,
    input wire stop_fill_ram,
    input wire accumulate,
    input wire [W-1:0] input_col_wires[0:N-1], // From last col of systolic array
    input wire [W-1:0] read_col_idx,
    output wire [W-1:0] last_col_filled, // end_tag
    output logic [W-1:0] output_read_col[0:N-1] // expose accumulator_ram to outside (e.g for VMEM)
);
    typedef struct packed {
        logic real_data;
        logic [W-1:0] addr;
    } register_packet_t;

    logic [W-1:0] accumulator_ram[0:N-1][4*N];
    /*
    * start_tag (ram column to put the systolic's output of the input row that was put in this same clock cycle) +
    * N-1 (delay from putting into input to coming out) +
    * N (rows indexs) +
    * end_tag (latest column done)
    */
    register_packet_t register_line[0:2*N];
    assign last_col_filled = register_line[2*N].addr;

    generate
        for (genvar r = 0; r < N; r++) begin : gen_read
            assign output_read_col[r] = accumulator_ram[r][read_col_idx];
        end
    endgenerate

    always_ff @(posedge clk or negedge stop_fill_ram) begin
        if (stop_fill_ram) begin
            register_line[0] <= '{real_data: 0, addr: W'(0)};
        end
        if (!stop_fill_ram) begin
            // Constantly counts up from 0
            if (register_line[1].real_data == 0) begin
                register_line[0] <= '{real_data: 1, addr: 0};
            end else begin
                register_line[0] <= '{real_data: 1, addr: register_line[1].addr + 1};
            end

            for (int i = 0; i < 2*N; i++) begin
                register_line[i+1] <= register_line[i];
            end
        end
    end

    generate
        for (genvar r = 0; r < N; r++) begin : gen_accumulators
            always_ff @(posedge clk) begin
                // if (!stop_fill_ram) begin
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
