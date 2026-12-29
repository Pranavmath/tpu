import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, FallingEdge, Timer
import numpy as np

def read_pe_weights(systolic_array, N):
    passive_weights = np.zeros((N, N))

    for r in range(N):
        for c in range(N):
            passive_weights[r][c] = systolic_array.gen_row[r+1].gen_col[c+1].u_pe.passive_weight_reg.value
    
    return passive_weights

def read_pe_weights_active(systolic_array, N):
    active_weights = np.zeros((N, N))

    for r in range(N):
        for c in range(N):
            active_weights[r][c] = systolic_array.gen_row[r+1].gen_col[c+1].u_pe.active_weight_reg.value
    
    return active_weights

def read_vmem(vmem, N, start_read, end_read): # both start and end inclusive
    output = np.zeros((N, end_read-start_read+1))

    for r in range(N):
        for c in range(0, end_read-start_read+1):
            output[r][c] = int(vmem.internal_ram[r][start_read + c].value)

    return output

@cocotb.test
async def main_test(dut):
    Clock(dut.clk, 10, "ns").start()
    N = 3
    W = np.array([[5, 4, 1], [4, 5, 6], [7, 8, 9]])
    I = np.array([[1, 2, 3], [4, 5, 6], [7, 8, 9]])

    vmem = dut.u_vmem
    cu = dut.u_control_unit
    systolic = dut.systolic_array 
    systolic_bus = dut.u_systolic_bus
    vmem_bus = dut.u_vmem_bus

    start_weight_col = 10
    start_input_col = 20
    end_input_col = start_input_col + (N-1)
    start_write_col = 40

    for c in range(0, N):
        for r in range(N):
            vmem.internal_ram[r][start_weight_col + c].value = int(W[r][c])

    for c in range(0, N):
        for r in range(N):
            vmem.internal_ram[r][start_input_col + c].value = int(I[r][c])

    cu.instruction.value = 1
    cu.arg1.value = start_weight_col
    
    await RisingEdge(dut.clk)
    while (cu.instruction.value != 0):
        await RisingEdge(dut.clk) 
    
    np.testing.assert_equal(read_pe_weights(systolic, N), W)
    
    cu.instruction.value = 2
    cu.arg1.value = start_input_col
    cu.arg2.value = end_input_col
    cu.arg3.value = 0
    cu.arg4.value = start_write_col
    
    for i in range(4*N+1): 
        await RisingEdge(dut.clk)
        
        """
        print()
        print(f"Clock Cycle: {i}")
        print(f"Real Data {[int(i.real_data.value) for i in systolic.u_accumulator_block.register_line]}")
        print(f"Addr {[int(i.addr.value) for i in systolic.u_accumulator_block.register_line]}")
        print(f"Output Psum {[int(i) for i in systolic.u_accumulator_block.input_col_wires.value]}") 
        print(f"Activation Row {[int(i) for i in systolic_bus.input_activation_row_to_systolic_wires.value]}")
        print(f"Move RAM {systolic_bus.move_accumulator_ram.value}")
        print(f"Last Col Idx (rd) {int(systolic_bus.last_accumulator_ram_col_idx_filled.real_data.value)}")
        print(f"Last Col Idx (addr) {int(systolic_bus.last_accumulator_ram_col_idx_filled.addr.value)}")
        print(f"Last Col {[int(i) for i in systolic_bus.last_accumulator_ram_col_filled.value]}")
        """
    await Timer(1, "ns")

    output_matrix = read_vmem(vmem, N, start_write_col, start_write_col + (N-1))
    np.testing.assert_equal(output_matrix, W @ I)
