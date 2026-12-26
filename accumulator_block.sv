// entire column of accumulator connected to accumulator RAM
module accumulator_block #(parameter int W = 8, parameter int N = 2) (
    input wire clk,
    input wire stop_fill_ram,
    input wire accumulate,
    input wire [W-1:0] input_col_wires[0:N-1], // From last col of systolic array
    output last_column_filled, // end_tag
    output ..., // expose accumulator_ram to outside stuff (e.g. for VMEM)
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
    assign last_column_filled = register_line[2*N];

    always_ff @(posedge clk or negedge stop_fill_ram) begin
        if (stop_fill_ram) begin
            register_line[0] <= '{real_data: 1, addr: W'(0)};
        end
        if (!stop_fill_ram) begin
            // Constantly counts up from 0
            register_line[0] <= '{real_data: 1, addr: register_line[1].addr + 1};

            for (int i = 0; i < 2*N; i++) begin
                register_line[i+1] <= register_line[i];
            end
        end
    end

    generate
        for (genvar r = 0; r < N; r++) begin : gen_accumulators
            always_ff @(posedge clk) begin
                if (!stop_fill_ram) begin
                    if (register_line[1 + N-1 + r].real_data) begin
                        accumulator_ram[r][register_line[1 + N-1 + r].addr] <= accumulate ?
                            accumulator_ram[r][register_line[1 + N-1 + r].addr] + input_col_wires[r] :
                            input_col_wires[r];
                    end
                end
            end
        end
    endgenerate
endmodule
