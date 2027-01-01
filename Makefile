SIM = verilator 
TOPLEVEL_LANG = verilog
VERILOG_SOURCES = $(PWD)/global_package.sv \
				  $(PWD)/global_bus.sv \
				  $(PWD)/pe.sv \
				  $(PWD)/buffer.sv \
				  $(PWD)/accumulator_block.sv \
				  $(PWD)/systolic.sv \
				  $(PWD)/memory.sv \
				  $(PWD)/vpu.sv \
				  $(PWD)/tpu.sv
COCOTB_TOPLEVEL = tpu 
COCOTB_TEST_MODULES = tpu_tests
WAVES = 1
include $(shell cocotb-config --makefiles)/Makefile.sim
