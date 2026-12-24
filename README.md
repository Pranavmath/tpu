# TPU declared in SystemVerilog
Design choices:
    - SystermVerilog is chosen over Chisel due to easier testing (can be natively done in python with cocotb)
    - Use staggered write to de-skew output. Use triangular buffer to skew input
