import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, FallingEdge, Timer
import numpy as np

@cocotb.test
async def main_test(dut):
    Clock(dut.clk, 10, "ns").start()


    N = 3
    W = np.array([[1, 2, 3], [4, 5, 6], [7, 8, 9]])
    I = np.array([[1, 2, 3], [4, 5, 6], [7, 8, 9]])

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
    
    # have to tranpose input before putting it in
    dut.u_input_block.internal_block.value = I.T.tolist()
    dut.input_can_move.value = 1
    
    dut.rst_accumulators.value = 1
    await Timer(1, "ns")
    dut.rst_accumulators.value = 0

    for _ in range(3*N):
        await RisingEdge(dut.clk)

    await FallingEdge(dut.clk)

    cocotb.log.info([int(cell.value) for cell in dut.u_accumulator_block.input_col_wires])    
    accumulator_ram = [[int(cell.value) for cell in row] for row in dut.u_accumulator_block.accumulator_ram]
    cocotb.log.info(accumulator_ram)
