module vpu
#(parameter int W = 8, parameter int N = 3)
(
    input logic clk
);
    logic [W-1:0] instruction;
    logic [W-1:0] arg1, arg2, arg3, arg4;

    for (genvar i = 0; i < 32; i++) begin : gen_regs
        vreg_bus_if #(.w(w), .n(n)) u_vreg_bus ();
        vreg #(.w(w), .n(n)) u_vreg (
            .clk    (clk),
            .vreg_bus (u_vreg_bus.slave)
        );
    end

    always_ff @(posedge clk) begin
        // Write vreg to vmem
        if (instruction == 1) begin
        end

        // Write vmem to vreg
        if (instruction == 2) begin
        end

        // Add two registers (arg1, arg2) to arg3
        if (instruction == 3) begin
            gen_regs[arg3].u_vreg_bus.slave.we <= 1;
            for (int r = 0; r < N; r++) begin
                for (int c = 0; c < 8; c++) begin
                    gen_regs[arg3].u_vreg_bus.slave.write_block[r][c] <= gen_regs[arg1].u_vreg_bus.slave.read_block[r][c] + gen_regs[arg2].u_vreg_bus.slave.read_block[r][c];
                end
            end
        end

        if (instruction == 4) begin
            gen_regs[arg3].u_vreg_bus.slave.we <= 1;
            for (int r = 0; r < N; r++) begin
                for (int c = 0; c < 8; c++) begin
                    gen_regs[arg3].u_vreg_bus.slave.write_block[r][c] <= gen_regs[arg1].u_vreg_bus.slave.read_block[r][c] * gen_regs[arg2].u_vreg_bus.slave.read_block[r][c];
                end
            end
        end


    end
endmodule
