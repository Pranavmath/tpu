SIM = verilator 
TOPLEVEL_LANG = verilog
VERILOG_SOURCES = $(PWD)/pe.sv $(PWD)/packet_type_package.sv $(PWD)/buffer.sv $(PWD)/accumulator_block.sv $(PWD)/systolic.sv $(PWD)/tpu.sv
COCOTB_TOPLEVEL = tpu 
COCOTB_TEST_MODULES = tpu_tests
WAVES = 1
include $(shell cocotb-config --makefiles)/Makefile.sim
