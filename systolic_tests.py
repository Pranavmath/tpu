import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, FallingEdge, Timer
import numpy as np

@cocotb.test
async def main_test(dut):
    Clock(dut.clk, 10, "ns").start()

    N = 3
    W = np.array([[1, 2, 3], [4, 5, 6], [7, 8, 9]], dtype=np.int8)
    I = np.array([[1, 2, 3], [4, 5, 6], [7, 8, 9]], dtype=np.int8).T

    dut.u_weight_block.internal_block.value = W.tolist()
    dut.weight_can_move.value = 1

    for _ in range(N):
        await RisingEdge(dut.clk)
   
    dut.weight_can_move.value = 0
    
    # give time to do the final move after the Nth rising edge
    await FallingEdge(dut.clk)

    pe_weights = np.zeros((N, N))

    for r in range(N):
        for c in range(N):
            pe_weights[r][c] = dut.gen_row[r+1].gen_col[c+1].u_pe.internal_reg.value

    np.testing.assert_array_equal(W, pe_weights)

    dut.u_input_block.internal_block.value = I.tolist()
    dut.input_can_move.value = 1

    for _ in range(2 * N):
        await RisingEdge(dut.clk)

    # give time to do the final operation 
    await FallingEdge(dut.clk)

    output_matrix = [[int(cell) for cell in row] for row in dut.u_output_block.internal_block.value]
    cocotb.log.info(output_matrix)
