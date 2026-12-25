// entire column of accumulator connected to accumulator RAM
module accumulator_block #(parameter int W = 8, parameter int N = 2) (
    input wire clk,
    input wire rst,
    input wire accumulate,
    input wire [W-1:0] input_col_wires[0:N-1] // From last col of systolic array
);
    typedef struct packed {
        logic real_data;
        logic [W-1:0] addr;
    } register_packet_t;

    logic [W-1:0] accumulator_ram[0:N-1][0:N-1];
    // N (0 ... N-1) + N-1 (initial N-1 zeros) + N (rows indexs) + excess
    register_packet_t register_line[0:3*N];

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            for (int i = 0; i <= 3*N; i++) begin
                if (i < N) begin
                    register_line[i] <= '{real_data: 1, addr: W'(i)};
                end
                else begin
                    register_line[i] <= '{real_data: 0, addr: 0};
                end
            end
        end
        if (!rst) begin
            register_line[0] <= '{real_data: 0, addr: 0};
            for (int i = 0; i < 3*N; i++) begin
                register_line[i+1] <= register_line[i];
            end
        end
    end

    generate
        for (genvar r = 0; r < N; r++) begin : accumulators
            always_ff @(posedge clk) begin
                if (!rst) begin
                    if (register_line[N + N-1 + r].real_data) begin
                        accumulator_ram[r][register_line[N + N-1 + r].addr] <= accumulate ?
                            accumulator_ram[r][register_line[N + N-1 + r].addr] + input_col_wires[r] :
                            input_col_wires[r];
                    end
                end
            end
        end
    endgenerate
endmodule
