module vpu
#(parameter int W = 8, parameter int N = 3)
(
    input logic clk,
    vmem_bus_if.master vmem_bus
);
    logic [W-1:0] instruction;
    logic [W-1:0] arg1, arg2, arg3, arg4;

    for (genvar i = 0; i < 32; i++) begin : gen_regs
        vreg_bus_if #(.W(W), .N(N)) u_vreg_bus ();
        vreg #(.W(W), .N(N)) u_vreg (
            .clk    (clk),
            .vreg_bus (u_vreg_bus.c)
        );
    end

    logic [W-1:0] write_col_idx;
    logic [W-1:0] read_col_idx;

    always_ff @(posedge clk) begin
        // Write vreg to vmem. arg1 - which register. arg2 - which starting col in vmem
        if (instruction == 1) begin
            if (write_col_idx >= 0 && write_col_idx <= 7) begin
                vmem_bus.we <= 1;
                vmem_bus.write_col_idx <= arg2 + write_col_idx;
                for (int i = 0; i < N; i++) begin
                    vmem_bus.write_col[i] <= gen_regs[arg1].u_vreg_bus.c.read_block[i][write_col_idx];
                end
                write_col_idx <= write_col_idx + 1;
            end

            if (write_col_idx == 8) begin
                instruction <= 0;
                write_col_idx <= 0;
            end
        end

        // Write vmem to vreg, arg1 - register, arg2 - start col
        if (instruction == 2) begin
            if (read_col_idx == 0) begin
                vmem_bus.read_col_idx <= arg2;
                read_col_idx <= 1;
            end
            if (read_col_idx >= 1 && read_col_idx <= 8) begin
                vmem_bus.read_col_idx <= arg2 + read_col_idx;
                for (int i = 0; i < N; i++) begin
                    gen_regs[arg1].u_vreg_bus.c.write_block[i][read_col_idx-1] <= vmem_bus.read_col[i];
                end
                read_col_idx <= read_col_idx + 1;
            end
            if (read_col_idx == 8) begin
                instruction <= 0;
                read_col_idx <= 0;
            end
        end

        // Add two registers (arg1, arg2) to arg3
        if (instruction == 3) begin
            gen_regs[arg3].u_vreg_bus.c.we <= 1;
            for (int r = 0; r < N; r++) begin
            for (int c = 0; c < 8; c++) begin
            gen_regs[arg3].u_vreg_bus.c.write_block[r][c] <= gen_regs[arg1].u_vreg_bus.c.read_block[r][c] + gen_regs[arg2].u_vreg_bus.c.read_block[r][c];
            end
            end
        end

        // Mul two registers (arg1, arg2) to arg3
        if (instruction == 4) begin
            gen_regs[arg3].u_vreg_bus.c.we <= 1;
            for (int r = 0; r < N; r++) begin
            for (int c = 0; c < 8; c++) begin
            gen_regs[arg3].u_vreg_bus.c.write_block[r][c] <= gen_regs[arg1].u_vreg_bus.c.read_block[r][c] * gen_regs[arg2].u_vreg_bus.c.read_block[r][c];
            end
            end
        end
    end
endmodule
