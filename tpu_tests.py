import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, FallingEdge, Timer
import numpy as np

def read_pe_weights(systolic_array, N):
    passive_weights = np.zeros((N, N))

    for r in range(N):
        for c in range(N):
            passive_weights[r][c] = systolic_array.gen_row[r+1].gen_col[c+1].u_pe.passive_weight_reg.value
    
    print(passive_weights)

def read_pe_weights_active(systolic_array, N):
    active_weights = np.zeros((N, N))

    for r in range(N):
        for c in range(N):
            active_weights[r][c] = systolic_array.gen_row[r+1].gen_col[c+1].u_pe.active_weight_reg.value
    
    print(active_weights)

def read_vmem(vmem, N, start_read, end_read): # both start and end inclusive
    output = np.zeros((N, end_read-start_read+1))

    for r in range(N):
        for c in range(0, end_read-start_read+1):
            output[r][c] = int(vmem.internal_ram[r][start_read + c].value)

    print(output)

@cocotb.test
async def main_test(dut):
    Clock(dut.clk, 10, "ns").start()
    N = 3
    W = np.array([[5, 4, 1], [4, 5, 6], [7, 8, 9]])
    I = np.array([[1, 2, 3], [4, 5, 6], [7, 8, 9]])

    vmem = dut.u_vmem
    scalar = dut.u_scalar_core
    systolic = dut.systolic_array 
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

    scalar.instruction.value = 1
    scalar.arg1.value = start_weight_col
    
    await RisingEdge(dut.clk)
    while (scalar.instruction.value != 0):
        await RisingEdge(dut.clk) 
    
    read_pe_weights(systolic, N)
    print(scalar.instruction.value)
    
    scalar.instruction.value = 2
    scalar.arg1.value = start_input_col
    scalar.arg2.value = end_input_col
    scalar.arg3.value = 0
    scalar.arg4.value = start_write_col

    for i in range(4*N): 
        await RisingEdge(dut.clk)
        
        print()
        #print(scalar.write_col_idx.value)
        #print([int(i) for i in scalar.write_col.value])
        
        print(scalar.last_accumulator_ram_col_idx_filled.value)
        print([int(i) for i in scalar.last_accumulator_ram_col_filled.value])

        #print(scalar.input_activation_row_to_systolic_wires.value)
        #print(scalar.stop_fill_accumulator_ram.value)
    
    read_vmem(vmem, N, start_write_col, start_write_col + (N-1))
