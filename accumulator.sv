module accumulator #(parameter int W = 8, parameter int N = 2, parameter int T = 0) (
    input wire clk,
    input wire rst_timer,
    input wire [W-1:0] input_col_wires[0:N-1]
);
    logic [W-1:0] accumulator_mem[1000][0:N-1]; // 1000 is abritarity

    logic [2*W-1:0] timer;

    always_ff @(posedge clk or posedge rst_timer) begin
        if (rst_timer) begin
            timer <= '0;
        end
        else begin
            if (timer >= T) begin
                for (int i = 0; i <= timer-T; i++) begin
                    accumulator_mem[i][N-1-((timer-T)-i)] <= input_col_wires[i];
                end
            end
            timer += 1;
        end
    end
endmodule
