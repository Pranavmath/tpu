import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, FallingEdge, Timer

async def set_input(dut, input_object, value):
    input_object.value = value
    await Timer(1, "ns")
    assert input_object.value == value

# assumes we are [0:x] not [x:0] for 1D and 2D arrays
async def load_test_weights(dut, matrix):
    n = len(matrix)

    await FallingEdge(dut.clk)
    # Unfreeze weights
    dut.freeze_weights.value = 0
    
    for col_idx in range(n-1, -1, -1):
        col = [row[col_idx] for row in matrix]
        dut.input_weights.value = col

        await FallingEdge(dut.clk)
    # Using FallingEdge because it takes in input_weights on the rising edge

    # Freeze weights
    dut.freeze_weights.value = 1
    await Timer(1, "ns")

    for r in range(0, n): 
        for c in range(0, n): 
            assert dut.gen_row[r+1].gen_col[c+1].u_pe.internal_reg.value == matrix[r][c]

    # make sure weights still good after many cycles
    await Timer(100, "ns")
    for r in range(0, n): 
        for c in range(0, n): 
            assert dut.gen_row[r+1].gen_col[c+1].u_pe.internal_reg.value == matrix[r][c]

@cocotb.test
async def main_test(dut):
    Clock(dut.clk, 10, "ns").start()

    await load_test_weights(dut, [[1, 2], [3, 4]]) # Matrix [row1, row2, ...]
    await load_test_weights(dut, [[6, 7], [8, 9]])
