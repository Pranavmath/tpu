SIM = verilator 
TOPLEVEL_LANG = verilog
VERILOG_SOURCES = $(PWD)/pe.sv $(PWD)/buffer.sv $(PWD)/accumulator_block.sv $(PWD)/systolic.sv
COCOTB_TOPLEVEL = systolic 
COCOTB_TEST_MODULES = systolic_tests
WAVES = 1
include $(shell cocotb-config --makefiles)/Makefile.sim
