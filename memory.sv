module vmem #(parameter int W = 8, parameter int N = 3) (
    input logic clk,
    vmem_bus_if.slave vmem_bus
);
    logic [W-1:0] internal_ram[0:N-1][80*N];

    generate
        for (genvar r = 0; r < N; r++) begin : gen_read
            assign vmem_bus.read_col[r] = internal_ram[r][vmem_bus.read_col_idx];
        end
    endgenerate

    always_ff @(posedge clk) begin
        if (vmem_bus.we) begin
            for (int r = 0; r < N; r++) begin
                internal_ram[r][vmem_bus.write_col_idx] <= vmem_bus.write_col[r];
            end
        end
    end
endmodule

module hbm #(parameter int W = 8, parameter int N = 3) (
    input logic clk
);
    logic [W-1:0] internal_ram[1000][1000]; // arbitarily large
endmodule

module vreg #(parameter int W = 8, parameter int N = 3) (
    input logic clk,
    vreg_bus_if.slave vreg_bus
);
    logic [W-1:0] internal_reg[0:N-1][8];

    // Do assign vreg_bus.read_block = internal_reg to get 0 latency + write then read
    always_ff @(posedge clk) begin
        vreg_bus.read_block <= internal_reg;

        if (vmem_bus.we) begin
            vreg_bus.internal_reg <= write_block;
        end
    end
endmodule
